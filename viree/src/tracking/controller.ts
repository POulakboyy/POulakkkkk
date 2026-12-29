import { newRide, step, tick, type Phase, type RideEvent, type RideState } from '../domain/ride';
import { S } from '../domain/settings';
import { summarize } from '../domain/summary';
import type { Fix, PathPoint, Vehicle } from '../domain/types';
import type { ActiveRide, RideStore } from '../storage/store';

/** D'où viennent les positions : le GPS du téléphone, ou une simulation. */
export interface FixSource {
  start(): Promise<void>;
  stop(): Promise<void>;
  isRunning(): Promise<boolean>;
}

/** Position refusée, ou seulement approximative. */
export class LocationDenied extends Error {}
/** Localisation coupée pour tout le téléphone. */
export class LocationOff extends Error {}

export interface Notifier {
  askEnd(): void;
  resumed(): void;
  autoEnded(rideId: number): void;
  clear(): void;
  /** Tout va bien pour l'instant. Sans nouvel appel, le téléphone prévient que le suivi s'est tu. */
  watch(): void;
  unwatch(): void;
}

export interface LiveRide {
  id: number;
  vehicle: Vehicle;
  phase: Phase;
  /** Vrai quand le suivi a été coupé : il faut choisir entre reprendre et terminer. */
  interrupted: boolean;
  firstMoveAt: number | null;
  distanceM: number;
  movingMs: number;
  avgMps: number;
  position: { lat: number; lon: number } | null;
  /** Depuis quand le GPS ne donne plus rien. */
  lostSince: number | null;
  path: PathPoint[];
}

export type FinishResult = { id: number } | { id: null };
export type RawFix = Omit<Fix, 'seg'>;

/** Une position gardée en mémoire par le téléphone peut dater d'avant le départ. */
const EARLY_MS = 10_000;
/** Réglage où l'on garde l'écart d'horloge : une appli relancée en route doit déjà le connaître. */
const CLOCK = 'clock';

export class RideController {
  private ride: ActiveRide | null = null;
  private state: RideState | null = null;
  private interrupted = false;
  /** Retard des positions sur l'horloge du téléphone, au mieux. Au-delà de 10 s, c'est l'horloge qui est fausse. */
  private lag: number | null = null;
  /** Premières positions, trop vieilles pour savoir si le téléphone les avait en mémoire. */
  private held: RawFix[] = [];
  /** Positions pas encore écrites, si le téléphone est plein. */
  private unsaved: Fix[] = [];
  private busy = false;
  private visible = true;
  private live: LiveRide | null = null;
  private listeners = new Set<() => void>();

  constructor(
    private store: RideStore,
    private source: FixSource,
    private notifier: Notifier,
    private now: () => number = Date.now,
  ) {}

  subscribe = (fn: () => void) => {
    this.listeners.add(fn);
    return () => void this.listeners.delete(fn);
  };

  snapshot = (): LiveRide | null => this.live;

  async start(vehicle: Vehicle): Promise<void> {
    if (this.ride || this.busy) return;
    this.busy = true;
    try {
      // Le trajet n'existe qu'une fois la localisation accordée : fermer l'appli avant ne laisse rien.
      await this.source.start();
      try {
        this.ride = this.store.startRide(vehicle, this.now());
      } catch (e) {
        await this.source.stop().catch(() => {});
        throw e;
      }
      this.state = newRide(this.ride.startedAt);
      this.saveClock();
      this.notifier.watch();
      this.publish();
    } finally {
      this.busy = false;
    }
  }

  /** Reçoit des positions, y compris quand le téléphone vient de réveiller l'appli en arrière-plan. */
  ingest(raw: RawFix[]): void {
    if (raw.length === 0) return;
    if (!this.ride) this.load(Math.min(...raw.map((f) => f.t)));
    const { ride, state } = this;
    if (!ride || !state) return;

    const first = this.lag === null;
    const lag = this.now() - Math.max(...raw.map((f) => f.t));
    // Une position à l'heure prouve que l'horloge est juste, ou qu'elle vient d'être remise à l'heure.
    this.lag = Math.abs(lag) <= EARLY_MS ? lag : Math.min(this.lag ?? Infinity, lag);
    this.saveClock();
    if (first && !state.last && this.lag > EARLY_MS) {
      this.held = raw;
      return;
    }
    const from = state.last ? 0 : ride.startedAt - this.skew() - EARLY_MS;
    const fixes = [...this.held, ...raw]
      .filter((f) => f.t >= from)
      .sort((a, b) => a.t - b.t)
      .map((f) => ({ ...f, seg: ride.seg }));
    this.held = [];

    this.unsaved.push(...fixes);
    try {
      this.write(ride);
    } catch {
      // Téléphone plein : on garde tout en mémoire et on réessaie à la prochaine position.
    }
    for (const f of fixes) {
      const asked = state.asked;
      const events = step(state, f);
      // Reparti : la question « Trajet terminé ? » n'a plus lieu d'être.
      if (asked && state.phase === 'moving' && events.length === 0) this.notifier.clear();
      this.react(events);
    }
    // La fin automatique n'avait pas pu être enregistrée, faute de place : on réessaie.
    if (this.ride && state.phase === 'ended') this.react(['autoEnd']);
    if (this.ride) {
      // On roule de nouveau : inutile de demander s'il faut reprendre.
      if (this.interrupted && state.phase === 'moving' && state.last?.seg === ride.seg) this.interrupted = false;
      this.notifier.watch();
    }
    this.publish();
  }

  /**
   * Termine le trajet au dernier mouvement. `id` est nul si on n'a pas vraiment roulé. Si le bilan ne
   * peut pas être enregistré, le trajet reste en cours et l'erreur remonte.
   */
  async finish(): Promise<FinishResult> {
    const id = this.close();
    await this.source.stop().catch(() => {});
    return { id };
  }

  private close(): number | null {
    const { ride } = this;
    if (!ride) return null;
    this.write(ride);
    const id = this.save(ride) ? ride.id : null;
    this.forget();
    this.notifier.clear();
    this.notifier.unwatch();
    this.publish();
    return id;
  }

  /** À l'ouverture de l'appli : retrouve un trajet laissé en cours. */
  async restore(): Promise<void> {
    try {
      this.store.purgeRawFixes(this.now() - S.keepRawFixesMs);
    } catch {
      // Un ménage raté ne doit pas empêcher de retrouver le trajet.
    }
    if (this.snapshot()) return;
    this.load(null);
    this.publish();
    const running = await this.source.isRunning();
    if (!this.ride) {
      if (running) await this.source.stop();
    } else if (!this.interrupted && !running) {
      try {
        await this.source.start();
      } catch (e) {
        this.interrupt();
        this.publish();
        throw e;
      }
    }
  }

  /** À appeler régulièrement quand l'écran est allumé : le temps passe même sans nouvelle position. */
  pulse(): void {
    if (!this.state || this.interrupted) return;
    this.react(tick(this.state, this.now() - this.skew()));
    this.publish();
  }

  /** Écran éteint, on continue d'enregistrer mais on ne redessine plus rien. */
  setVisible(visible: boolean): void {
    this.visible = visible;
    if (visible) {
      this.pulse();
      this.publish();
    }
  }

  /** Reprend un trajet interrompu. */
  async resume(): Promise<void> {
    if (!this.ride || !this.state) return;
    await this.source.start();
    // Terminé pendant que le GPS démarrait.
    if (!this.ride || !this.state) return this.source.stop();
    this.interrupted = false;
    this.state.seg = this.ride.seg;
    this.state.segAt = this.now() - this.skew();
    this.state.asked = false;
    this.notifier.watch();
    this.publish();
  }

  /**
   * Retrouve le trajet laissé en cours par une appli fermée. `at` : l'heure de la première
   * position reçue, s'il y en a une, car le téléphone peut en livrer avant que l'écran s'ouvre.
   */
  private load(at: number | null) {
    const ride = this.store.activeRide();
    if (!ride) return;
    const fixes = this.store.fixesOf(ride.id);
    const state = newRide(ride.startedAt);
    for (const f of fixes) step(state, f);
    this.ride = ride;
    this.state = state;
    this.lag = Number(this.store.getPref(CLOCK)) || null;
    const last = fixes.at(-1);
    const silence = last ? (at ?? this.now() - this.skew()) - last.t : this.now() - ride.startedAt;
    if (silence > S.autoEndMs || state.phase === 'ended') {
      void this.finish().catch(() => {});
    } else if (silence > S.staleMs) {
      this.interrupt();
    }
  }

  private interrupt() {
    if (!this.ride) return;
    this.ride.seg = this.store.bumpSegment(this.ride.id);
    this.interrupted = true;
  }

  private saveClock() {
    const skew = this.skew();
    if (Math.abs(skew - Number(this.store.getPref(CLOCK))) <= EARLY_MS) return;
    try {
      this.store.setPref(CLOCK, String(skew));
    } catch {
      // Téléphone plein : l'écart ne servirait qu'après une relance.
    }
  }

  private forget() {
    this.ride = null;
    this.state = null;
    this.interrupted = false;
    this.lag = null;
    this.held = [];
    this.unsaved = [];
  }

  /** Avance de l'horloge du téléphone sur celle du GPS, si elle est vraiment déréglée. */
  private skew(): number {
    return this.lag !== null && Math.abs(this.lag) > EARLY_MS ? this.lag : 0;
  }

  private write(ride: ActiveRide) {
    this.store.appendFixes(ride.id, this.unsaved);
    this.unsaved = [];
  }

  private save(ride: ActiveRide): boolean {
    const result = summarize(this.store.fixesOf(ride.id), ride.startedAt, {
      knownCells: (c) => this.store.knownCells(c),
      riddenBetween: (from, to) => this.store.distanceBetween(from, to),
    });
    if (result) this.store.finishRide(ride.id, result.summary, result.cells);
    else this.store.deleteRide(ride.id);
    return result !== null;
  }

  private react(events: RideEvent[]) {
    for (const e of events) {
      if (e === 'askEnd') this.notifier.askEnd();
      if (e === 'resumed') this.notifier.resumed();
      if (e === 'autoEnd') {
        try {
          const id = this.close();
          if (id !== null) this.notifier.autoEnded(id);
          void this.source.stop().catch(() => {});
        } catch {
          // Le bilan n'a pas pu être écrit : le trajet reste là, à terminer à la main.
        }
      }
    }
  }

  private publish() {
    const { ride, state } = this;
    const skew = this.skew();
    const lastAt = state?.last ? state.last.t + skew : (ride?.startedAt ?? 0);
    const lost = this.now() - lastAt > S.staleMs;
    this.live =
      ride && state
        ? {
            id: ride.id,
            vehicle: ride.vehicle,
            phase: state.phase,
            interrupted: this.interrupted,
            firstMoveAt: state.firstMoveAt && state.firstMoveAt + skew,
            distanceM: state.distanceM,
            movingMs: state.movingMs,
            avgMps: state.movingMs > 0 ? state.distanceM / (state.movingMs / 1000) : 0,
            lostSince: lost ? lastAt : null,
            position: state.last && { lat: state.last.lat, lon: state.last.lon },
            path: state.path,
          }
        : null;
    if (this.visible) for (const fn of this.listeners) fn();
  }
}
