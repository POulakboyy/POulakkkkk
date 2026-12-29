import { distanceM, type LatLon } from './geo';
import { S } from './settings';
import type { Fix, PathPoint, Stop } from './types';

export type Phase = 'waiting' | 'moving' | 'stopped' | 'paused' | 'ended';
export type RideEvent = 'askEnd' | 'paused' | 'resumed' | 'autoEnd';

export interface RideState {
  phase: Phase;
  distanceM: number;
  movingMs: number;
  stops: Stop[];
  path: PathPoint[];
  firstMoveAt: number | null;
  lastMoveAt: number | null;
  /** Dernière position fiable. */
  last: Fix | null;

  /** Dernier point dont la distance est comptée. */
  anchor: LatLon | null;
  slowSince: number | null;
  restSince: number;
  restAt: LatLon | null;
  /** Positions rapides en attente de confirmation d'un vrai départ. */
  leaving: Fix[];
  /** Temps passé au-dessus de 20 km/h depuis la pause, et la dernière fois. */
  fastMs: number;
  fastAt: number;
  asked: boolean;
  rejected: number;
  /** Positions des dernières secondes, pour mesurer la vitesse quand le GPS ne la donne pas. */
  recent: Fix[];
  /** Segment en cours et heure de sa première position : reprendre après une coupure relance les délais. */
  seg: number;
  segAt: number;
  /** Le GPS a déjà donné une vraie vitesse : s'il dit zéro, c'est zéro. */
  gauged: boolean;
  /** Où en était le trajet au premier quasi-arrêt depuis qu'on ne dépasse plus l'allure d'un piéton. */
  parked: { t: number; at: LatLon; distanceM: number; movingMs: number; points: number } | null;
}

export function newRide(startedAt: number): RideState {
  return {
    phase: 'waiting',
    distanceM: 0,
    movingMs: 0,
    stops: [],
    path: [],
    firstMoveAt: null,
    lastMoveAt: null,
    last: null,
    anchor: null,
    slowSince: null,
    restSince: startedAt,
    restAt: null,
    leaving: [],
    fastMs: 0,
    fastAt: 0,
    asked: false,
    rejected: 0,
    recent: [],
    seg: 0,
    segAt: 0,
    gauged: false,
    parked: null,
  };
}

function pushPath(s: RideState, f: Fix, brk = false) {
  s.path.push({ t: f.t, lat: f.lat, lon: f.lon, d: s.distanceM, ...(brk ? { brk: true } : {}) });
}

/** Avance jusqu'à `f` en comptant la distance. */
function advance(s: RideState, f: Fix) {
  if (!s.anchor) {
    s.anchor = f;
    pushPath(s, f, s.path.length > 0);
    return;
  }
  const d = distanceM(s.anchor, f);
  if (d < S.minStepM) return;
  s.distanceM += d;
  s.anchor = f;
  pushPath(s, f);
}

function startMoving(s: RideState) {
  s.phase = 'moving';
  s.slowSince = null;
  s.leaving = [];
  s.asked = false;
  s.parked = null;
}

function stopAt(s: RideState, since: number, at: LatLon) {
  s.fastMs = 0;
  s.phase = 'stopped';
  s.restSince = since;
  s.restAt = at;
  s.leaving = [];
  s.slowSince = null;
  s.parked = null;
}

/** On ne sait plus rien depuis `last` : l'arrêt date de là, ou du ralentissement qui l'a précédé. */
function stopAtLast(s: RideState, last: Fix) {
  if (s.parked) return rewindToParked(s, s.parked);
  if (s.slowSince !== null) s.movingMs -= last.t - s.slowSince;
  stopAt(s, s.slowSince ?? last.t, last);
}

/** On s'est garé puis on a marché : revient au moment du quasi-arrêt. */
function rewindToParked(s: RideState, p: NonNullable<RideState['parked']>) {
  s.distanceM = p.distanceM;
  s.movingMs = p.movingMs;
  s.path.length = p.points;
  s.anchor = s.path[p.points - 1] ?? null;
  s.lastMoveAt = p.t;
  stopAt(s, p.t, p.at);
}

/** À la fin du trajet : si on s'était garé, la marche qui suit ne compte pas. */
export function settle(s: RideState) {
  if (s.phase === 'moving' && s.parked) rewindToParked(s, s.parked);
}

/** Vitesse mesurée entre deux positions assez éloignées dans le temps. Sous la précision du GPS, c'est zéro. */
function measuredSpeed(s: RideState, f: Fix): number {
  const ref = s.recent[0];
  const d = distanceM(ref, f);
  return d <= Math.max(ref.acc ?? 0, f.acc ?? 0) ? 0 : d / ((f.t - ref.t) / 1000);
}

/**
 * Vitesse à croire. Absente, on la mesure. Zéro est ambigu : Android le donne aussi quand il ne sait pas.
 * À l'arrêt, la position dérive de quelques mètres : on ne contredit un zéro que si on roule pour de bon.
 */
function speedOf(s: RideState, f: Fix, sparse: boolean): number {
  if (f.speed !== null && f.speed > 0) s.gauged = true;
  if (sparse || f.speed === null || f.speed < 0) return measuredSpeed(s, f);
  if (f.speed > 0 || s.recent.some((r) => r.speed)) return f.speed;
  const v = measuredSpeed(s, f);
  return v >= S.resumeMps || (!s.gauged && s.phase === 'moving') ? v : 0;
}

/** Un trou dans le signal, mais on ressort si loin qu'on a forcément roulé : ce n'était pas un arrêt. */
function rodeThrough(s: RideState, f: Fix): boolean {
  if (s.phase !== 'moving' || !s.last || f.acc === null || f.acc > S.maxAccuracyM) return false;
  const dt = f.t - s.last.t;
  return dt < S.autoEndMs && distanceM(s.last, f) / (dt / 1000) >= S.leaveMps;
}

/** Un pas bien plus long que ce que la vitesse GPS permet : un reflet entre des immeubles, pas du chemin. */
function isJump(prev: Fix, f: Fix, d: number, dt: number): boolean {
  if (d / (dt / 1000) > S.maxPlausibleMps) return true;
  if (dt > S.sparseMs || !f.speed || f.speed < 0 || prev.speed === null) return false;
  return d > S.jumpSpeedFactor * Math.max(f.speed, prev.speed) * (dt / 1000) + S.jumpMarginM;
}

function closeStop(s: RideState, to: number) {
  if (s.phase === 'waiting' || to - s.restSince < S.listedStopMs || !s.restAt) return;
  s.stops.push({ from: s.restSince, to, lat: s.restAt.lat, lon: s.restAt.lon, d: s.distanceM });
}

/** Fait passer le temps, même sans nouvelle position. */
export function tick(s: RideState, now: number): RideEvent[] {
  if (s.phase === 'moving' && s.last && now - Math.max(s.last.t, s.segAt) > S.noFixStopMs) stopAtLast(s, s.last);
  if (s.phase === 'moving' || s.phase === 'ended') return [];
  const events: RideEvent[] = [];
  const rest = now - Math.max(s.restSince, s.segAt);
  if (rest >= S.askEndMs && !s.asked) {
    s.asked = true;
    events.push('askEnd');
  }
  if (rest >= S.pauseMs && s.phase === 'stopped') {
    s.phase = 'paused';
    s.leaving = [];
    events.push('paused');
  }
  const leaving = s.leaving.length > 0 && now - s.fastAt < S.resumeForgetMs;
  if (rest >= S.autoEndMs && !leaving) {
    s.phase = 'ended';
    events.push('autoEnd');
  }
  return events;
}

/** Prend en compte une position. Modifie `s` et renvoie ce qui vient de se passer. */
export function step(s: RideState, f: Fix): RideEvent[] {
  if (s.phase === 'ended' || (s.last && f.t <= s.last.t)) return [];
  if (f.seg !== s.seg) {
    s.seg = f.seg;
    s.segAt = f.t;
    s.asked = false;
  }
  // L'heure de départ vient du téléphone, celle des positions du GPS : on n'attend qu'à partir d'ici.
  s.segAt ||= f.t;
  const events = rodeThrough(s, f) ? [] : tick(s, f.t);
  if ((s.phase as Phase) === 'ended') return events;
  if (f.acc === null || f.acc > S.maxAccuracyM) return events;

  const prev = s.last;
  if (!prev) {
    s.last = f;
    s.restAt = f;
    s.recent = [f];
    if (f.speed !== null && f.speed >= S.leaveMps) s.leaving = [f];
    return events;
  }

  const dt = f.t - prev.t;
  const d = distanceM(prev, f);

  if (f.seg !== prev.seg || dt > S.maxSignalLossMs) {
    s.last = f;
    s.rejected = 0;
    s.recent = [f];
    if (s.phase === 'moving' && distanceM(prev, f) <= S.sameStopM) {
      stopAtLast(s, prev);
      events.push(...tick(s, f.t));
    } else if (s.phase === 'moving') {
      s.anchor = null;
      s.slowSince = null;
      s.parked = null;
      advance(s, f);
      s.lastMoveAt = f.t;
    } else {
      // Ailleurs ne veut pas dire reparti : on a pu marcher. Le départ se confirme en roulant.
      if (s.restAt && distanceM(s.restAt, f) > S.sameStopM) s.anchor = null;
      s.leaving = [];
    }
    return events;
  }

  if (isJump(prev, f, d, dt)) {
    if (++s.rejected < S.maxRejectedInARow) return events;
    // Le GPS insiste : on repart de là, sans compter le saut.
    s.rejected = 0;
    s.last = f;
    s.recent = [f];
    s.leaving = [];
    if (s.phase === 'moving') {
      s.anchor = null;
      advance(s, f);
    } else if (s.restAt && distanceM(s.restAt, f) > S.sameStopM) s.anchor = null;
    return events;
  }
  s.rejected = 0;
  s.last = f;
  s.recent = s.recent.filter((r) => r === prev || f.t - r.t <= S.speedWindowMs);

  const sparse = dt > S.sparseMs;
  const v = speedOf(s, f, sparse);
  s.recent.push(f);

  if (s.phase === 'moving') {
    s.movingMs += dt;
    if (v >= S.walkMps) s.parked = null;
    else if (s.parked && f.t - s.parked.t > S.parkedAfterMs) {
      rewindToParked(s, s.parked);
      return events;
    }
    if (v >= S.slowMps) {
      s.slowSince = null;
      advance(s, f);
      s.lastMoveAt = f.t;
      return events;
    }
    s.slowSince ??= prev.t;
    const slowFor = f.t - s.slowSince;
    if (slowFor > S.stopAfterMs && s.parked) {
      rewindToParked(s, s.parked);
    } else if (slowFor > S.stopAfterMs) {
      s.movingMs -= slowFor;
      stopAt(s, s.slowSince, f);
    } else if (slowFor >= S.parkedHintMs && !s.parked) {
      s.parked = { t: s.slowSince, at: f, distanceM: s.distanceM, movingMs: s.movingMs - slowFor, points: s.path.length };
    }
    return events;
  }

  const paused = s.phase === 'paused';
  const fast = v >= (paused ? S.resumeMps : S.leaveMps);
  if (fast) {
    if (sparse && s.leaving.length === 0) s.leaving.push(prev);
    s.fastMs += Math.min(dt, S.sparseMs);
    s.fastAt = f.t;
  } else if (!paused || s.leaving.length === 0 || f.t - s.fastAt > S.resumeForgetMs) {
    s.leaving = [];
    s.fastMs = 0;
    return events;
  }
  s.leaving.push(f);
  const since = s.leaving[0].t;
  if (paused ? s.fastMs < S.resumeHoldMs : f.t - since < S.leaveHoldMs) return events;

  closeStop(s, since);
  if (s.phase === 'waiting') s.firstMoveAt = since;
  const confirmed = s.leaving;
  startMoving(s);
  for (const p of confirmed) advance(s, p);
  s.movingMs += f.t - since;
  s.lastMoveAt = f.t;
  if (paused) events.push('resumed');
  return events;
}
