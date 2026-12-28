import { distanceToSegmentM } from './geo';
import { analyseTrack, candidateCells, mergeRanges, scorePoints } from './points';
import { newRide, step } from './ride';
import { S } from './settings';
import { topSpeed } from './topSpeed';
import type { Fix, PathPoint, RideSummary } from './types';

export interface SummaryContext {
  /** Parmi ces cases, celles déjà traversées lors d'un autre trajet. */
  knownCells: (candidates: string[]) => Set<string>;
  /** Distance déjà parcourue le même jour, en m. */
  alreadyTodayM: number;
}

/** Bilan complet, calculé à partir des positions enregistrées. `null` si on n'a pas vraiment roulé. */
export function summarize(
  fixes: Fix[],
  startedAt: number,
  ctx: SummaryContext,
): { summary: RideSummary; cells: string[] } | null {
  const ride = newRide(startedAt);
  for (const f of fixes) step(ride, f);
  if (ride.firstMoveAt === null || ride.lastMoveAt === null || ride.distanceM < S.minRideM) return null;

  const known = ctx.knownCells(candidateCells(ride.path));
  const track = analyseTrack(ride.path, (c) => known.has(c));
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
      top: topSpeed(fixes),
      stops: ride.stops,
      points: scorePoints(track, ctx.alreadyTodayM),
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
  path.forEach((p, i) => {
    if (i === 0 || i === path.length - 1 || p.brk || path[i + 1]?.brk) keep[i] = true;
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
