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
  asked: boolean;
  rejected: number;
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
    asked: false,
    rejected: 0,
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
}

function closeStop(s: RideState, to: number) {
  if (s.phase === 'waiting' || to - s.restSince < S.listedStopMs || !s.restAt) return;
  s.stops.push({ from: s.restSince, to, lat: s.restAt.lat, lon: s.restAt.lon, d: s.distanceM });
}

/** Fait passer le temps, même sans nouvelle position. */
export function tick(s: RideState, now: number): RideEvent[] {
  if (s.phase === 'moving' && s.last && now - s.last.t > S.autoEndMs) {
    s.phase = 'ended';
    return ['autoEnd'];
  }
  if (s.phase === 'moving' || s.phase === 'ended') return [];
  const events: RideEvent[] = [];
  const rest = now - s.restSince;
  if (rest >= S.askEndMs && !s.asked) {
    s.asked = true;
    events.push('askEnd');
  }
  if (rest >= S.pauseMs && s.phase === 'stopped') {
    s.phase = 'paused';
    s.leaving = [];
    events.push('paused');
  }
  if (rest >= S.autoEndMs) {
    s.phase = 'ended';
    events.push('autoEnd');
  }
  return events;
}

/** Prend en compte une position. Modifie `s` et renvoie ce qui vient de se passer. */
export function step(s: RideState, f: Fix): RideEvent[] {
  if (s.phase === 'ended' || (s.last && f.t <= s.last.t)) return [];
  const events = tick(s, f.t);
  if ((s.phase as Phase) === 'ended') return events;
  if (f.acc === null || f.acc > S.maxAccuracyM) return events;

  const prev = s.last;
  if (!prev) {
    s.last = f;
    s.restAt = f;
    if (f.speed !== null && f.speed >= S.leaveMps) s.leaving = [f];
    return events;
  }

  const dt = f.t - prev.t;
  const d = distanceM(prev, f);

  if (f.seg !== prev.seg || dt > S.maxSignalLossMs) {
    s.last = f;
    s.rejected = 0;
    if (s.phase === 'moving') {
      s.anchor = null;
      s.slowSince = null;
      advance(s, f);
      s.lastMoveAt = f.t;
    } else if (s.phase !== 'waiting' && s.restAt && distanceM(s.restAt, f) > S.sameStopM) {
      closeStop(s, prev.t);
      startMoving(s);
      s.anchor = null;
      advance(s, f);
      s.lastMoveAt = f.t;
    } else {
      s.leaving = [];
    }
    return events;
  }

  if (d / (dt / 1000) > S.maxPlausibleMps && ++s.rejected < S.maxRejectedInARow) return events;
  s.rejected = 0;
  s.last = f;

  const sparse = dt > S.sparseMs;
  const v = sparse || f.speed === null || f.speed < 0 ? d / (dt / 1000) : f.speed;

  if (s.phase === 'moving') {
    s.movingMs += dt;
    if (v >= S.slowMps) {
      s.slowSince = null;
      advance(s, f);
      s.lastMoveAt = f.t;
      return events;
    }
    s.slowSince ??= prev.t;
    if (f.t - s.slowSince > S.stopAfterMs) {
      s.movingMs -= f.t - s.slowSince;
      s.phase = 'stopped';
      s.restSince = s.slowSince;
      s.restAt = f;
      s.leaving = [];
    }
    return events;
  }

  const paused = s.phase === 'paused';
  if (v < (paused ? S.resumeMps : S.leaveMps)) {
    s.leaving = [];
    return events;
  }
  if (sparse && s.leaving.length === 0) s.leaving.push(prev);
  s.leaving.push(f);
  const since = s.leaving[0].t;
  if (f.t - since < (paused ? S.resumeHoldMs : S.leaveHoldMs)) return events;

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
