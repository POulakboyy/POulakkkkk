import { newRide, step, tick, type Phase, type RideEvent, type RideState } from '../domain/ride';
import { S } from '../domain/settings';
import { dayBounds } from '../domain/stats';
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
  autoEnded(): void;
  clear(): void;
}

export interface LiveRide {
  id: number;
  vehicle: Vehicle;
  phase: Phase;
  /** Vrai quand le suivi a été coupé : il faut choisir entre reprendre et terminer. */
  interrupted: boolean;
  startedAt: number;
  firstMoveAt: number | null;
  distanceM: number;
  movingMs: number;
  avgMps: number;
  /** Vitesse du moment, pour adapter l'écran. Jamais affichée. */
  speedMps: number;
  position: { lat: number; lon: number } | null;
  /** Heure de la dernière position, si le GPS ne donne plus rien. */
  lostSince: number | null;
  path: PathPoint[];
}

export type FinishResult = { id: number } | { id: null };
export type RawFix = Omit<Fix, 'seg'>;

/** Une position gardée en cache par le téléphone peut dater d'avant le départ. */
const EARLY_MS = 10_000;

export class RideController {
  private ride: ActiveRide | null = null;
  private state: RideState | null = null;
  private interrupted = false;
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
      this.ride = this.store.startRide(vehicle, this.now());
      this.state = newRide(this.ride.startedAt);
      try {
        await this.source.start();
      } catch (e) {
        this.store.deleteRide(this.ride.id);
        this.forget();
        throw e;
      }
      this.publish();
    } finally {
      this.busy = false;
    }
  }

  /** Reçoit des positions, y compris quand le téléphone vient de réveiller l'appli en arrière-plan. */
  ingest(raw: RawFix[]): void {
    if (!this.ride) this.load(Math.min(...raw.map((f) => f.t)));
    const { ride, state } = this;
    if (!ride || !state) return;
    const fixes = raw
      .filter((f) => f.t >= ride.startedAt - EARLY_MS)
      .sort((a, b) => a.t - b.t)
      .map((f) => ({ ...f, seg: ride.seg }));
    if (fixes.length === 0) return;
    this.store.appendFixes(ride.id, fixes);
    for (const f of fixes) this.react(step(state, f));
    this.publish();
  }

  /**
   * Termine le trajet au dernier mouvement. `id` est nul si on n'a pas vraiment roulé.
   * Après une coupure, « terminer ici » veut dire avant la coupure, sauf si `keepAll`.
   */
  async finish(keepAll = false): Promise<FinishResult> {
    const { ride } = this;
    if (!ride) return { id: null };
    const before = this.interrupted && !keepAll ? ride.seg : Infinity;
    this.forget();
    this.notifier.clear();
    const id = this.save(ride, before) ? ride.id : null;
    this.publish();
    await this.source.stop().catch(() => {});
    return { id };
  }

  /** À l'ouverture de l'appli : retrouve un trajet laissé en cours. */
  async restore(): Promise<void> {
    this.store.purgeRawFixes(this.now() - S.keepRawFixesMs);
    if (this.snapshot()) return;
    this.load(this.now());
    this.publish();
    const running = await this.source.isRunning();
    if (!this.ride) {
      if (running) await this.source.stop();
    } else if (!this.interrupted && !running) {
      await this.source.start();
    }
  }

  /** À appeler régulièrement quand l'écran est allumé : le temps passe même sans nouvelle position. */
  pulse(): void {
    if (!this.state || this.interrupted) return;
    this.react(tick(this.state, this.now()));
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
    if (!this.ride) return;
    await this.source.start();
    this.interrupted = false;
    this.publish();
  }

  /**
   * Retrouve le trajet laissé en cours par une appli fermée. `at` : l'heure, ou celle de la première
   * position reçue, car le téléphone peut en livrer avant que l'écran s'ouvre.
   */
  private load(at: number) {
    const ride = this.store.activeRide();
    if (!ride) return;
    const fixes = this.store.fixesOf(ride.id);
    const state = newRide(ride.startedAt);
    for (const f of fixes) step(state, f);
    this.ride = ride;
    this.state = state;
    const silence = at - (fixes.at(-1)?.t ?? ride.startedAt);
    if (silence > S.autoEndMs || state.phase === 'ended') {
      void this.finish();
    } else if (silence > S.staleMs) {
      ride.seg = this.store.bumpSegment(ride.id);
      this.interrupted = true;
    }
  }

  private forget() {
    this.ride = null;
    this.state = null;
    this.interrupted = false;
  }

  private save(ride: ActiveRide, beforeSeg: number): boolean {
    const fixes = this.store.fixesOf(ride.id).filter((f) => f.seg < beforeSeg);
    const result = summarize(fixes, ride.startedAt, {
      knownCells: (c) => this.store.knownCells(c),
      alreadyTodayM: this.store.distanceBetween(...dayBounds(ride.startedAt)),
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
        void this.finish(true);
        this.notifier.autoEnded();
      }
    }
  }

  private publish() {
    const { ride, state } = this;
    const lastAt = state?.last?.t ?? ride?.startedAt ?? 0;
    const lost = this.now() - lastAt > S.staleMs;
    this.live =
      ride && state
        ? {
            id: ride.id,
            vehicle: ride.vehicle,
            phase: state.phase,
            interrupted: this.interrupted,
            startedAt: ride.startedAt,
            firstMoveAt: state.firstMoveAt,
            distanceM: state.distanceM,
            movingMs: state.movingMs,
            avgMps: state.movingMs > 0 ? state.distanceM / (state.movingMs / 1000) : 0,
            speedMps: lost ? 0 : Math.max(0, state.last?.speed ?? 0),
            lostSince: lost ? lastAt : null,
            position: state.last && { lat: state.last.lat, lon: state.last.lon },
            path: state.path,
          }
        : null;
    if (this.visible) for (const fn of this.listeners) fn();
  }
}
