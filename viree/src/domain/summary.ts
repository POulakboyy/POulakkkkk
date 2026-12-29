import { distanceToSegmentM } from './geo';
import { analyseTrack, candidateCells, mergeRanges, scorePoints } from './points';
import { newRide, settle, step } from './ride';
import { S } from './settings';
import { daysOf, distanceAt } from './stats';
import { topSpeed } from './topSpeed';
import type { Fix, PathPoint, RideSummary } from './types';

export interface SummaryContext {
  /** Parmi ces cases, celles déjà traversées lors d'un autre trajet. */
  knownCells: (candidates: string[]) => Set<string>;
  /** Distance des autres trajets entre deux instants, en m. */
  riddenBetween: (from: number, to: number) => number;
}

/** Bilan complet, calculé à partir des positions enregistrées. `null` si on n'a pas vraiment roulé. */
export function summarize(
  fixes: Fix[],
  startedAt: number,
  ctx: SummaryContext,
): { summary: RideSummary; cells: string[] } | null {
  const ride = newRide(startedAt);
  for (const f of fixes) step(ride, f);
  settle(ride);
  if (ride.firstMoveAt === null || ride.lastMoveAt === null || ride.distanceM < S.minRideM) return null;

  const known = ctx.knownCells(candidateCells(ride.path));
  const track = analyseTrack(ride.path, (c) => known.has(c));
  const { firstMoveAt, lastMoveAt } = ride;
  const top = topSpeed(fixes.filter((f) => f.t >= firstMoveAt && f.t <= lastMoveAt));
  const days = daysOf(ride.path).map((d) => ({ untilM: d.untilM, leftM: S.dailyCapM - ctx.riddenBetween(d.from, d.to) }));
  const totalMs = ride.lastMoveAt - ride.firstMoveAt;
  const movingMs = Math.min(ride.movingMs, totalMs);
  return {
    cells: track.cells,
    summary: {
      startedAt: ride.firstMoveAt,
      endedAt: ride.lastMoveAt,
      totalMs,
      movingMs,
      distanceM: ride.distanceM,
      avgMps: movingMs > 0 ? ride.distanceM / (movingMs / 1000) : 0,
      top: top && { ...top, d: distanceAt(ride.path, top.t) },
      stops: ride.stops,
      points: scorePoints(track, days),
      newRoadM: track.newRoadM,
      windingM: track.windingM,
      ranges: mergeRanges(track),
      path: simplify(ride.path),
    },
  };
}

/** Allège le tracé en gardant sa forme à quelques mètres près (Douglas-Peucker). */
export function simplify(path: PathPoint[], toleranceM: number = S.simplifyM): PathPoint[] {
  if (path.length < 3) return path;
  const keep = new Array<boolean>(path.length).fill(false);
  const pauseAfter = (i: number) => path[i + 1].brk || path[i + 1].t - path[i].t > S.keepPauseMs;
  path.forEach((_, i) => {
    if (i === 0 || i === path.length - 1 || pauseAfter(i) || pauseAfter(i - 1)) keep[i] = true;
  });
  const anchors = keep.flatMap((k, i) => (k ? [i] : []));
  const todo: [number, number][] = anchors.slice(1).map((b, i) => [anchors[i], b]);
  while (todo.length) {
    const [a, b] = todo.pop()!;
    let worst = 0;
    let at = -1;
    for (let i = a + 1; i < b; i++) {
      const d = distanceToSegmentM(path[i], path[a], path[b]);
      if (d > worst) [worst, at] = [d, i];
    }
    if (worst > toleranceM) {
      keep[at] = true;
      todo.push([a, at], [at, b]);
    }
  }
  return path.filter((_, i) => keep[i]);
}
