import type { PathPoint, Vehicle } from './types';

export type Period = 'month' | 'year' | 'all';

export interface RideTotals {
  vehicle: Vehicle;
  startedAt: number;
  distanceM: number;
  movingMs: number;
  points: number;
}

export interface Stats {
  rides: number;
  distanceM: number;
  movingMs: number;
  avgMps: number;
  points: number;
  longestM: number;
}

export function computeStats(
  rides: RideTotals[],
  filter: { vehicle?: Vehicle; period: Period; now: number },
): Stats {
  const now = new Date(filter.now);
  const kept = rides.filter((r) => {
    const d = new Date(r.startedAt);
    if (filter.vehicle && r.vehicle !== filter.vehicle) return false;
    if (filter.period === 'all') return true;
    if (d.getFullYear() !== now.getFullYear()) return false;
    return filter.period === 'year' || d.getMonth() === now.getMonth();
  });
  const sum = (f: (r: RideTotals) => number) => kept.reduce((s, r) => s + f(r), 0);
  const distanceM = sum((r) => r.distanceM);
  const movingMs = sum((r) => r.movingMs);
  return {
    rides: kept.length,
    distanceM,
    movingMs,
    avgMps: movingMs > 0 ? distanceM / (movingMs / 1000) : 0,
    points: sum((r) => r.points),
    longestM: kept.reduce((m, r) => Math.max(m, r.distanceM), 0),
  };
}

/** Distance de chacun des 12 derniers mois, du plus ancien au mois en cours. */
export function lastMonths(rides: Pick<RideTotals, 'startedAt' | 'distanceM'>[], now: number): number[] {
  const index = (t: number) => new Date(t).getFullYear() * 12 + new Date(t).getMonth();
  const months = new Array<number>(12).fill(0);
  for (const r of rides) {
    const i = 11 - (index(now) - index(r.startedAt));
    if (i >= 0 && i < 12) months[i] += r.distanceM;
  }
  return months;
}

export function dayBounds(t: number): [number, number] {
  const d = new Date(t);
  const at = (day: number) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + day).getTime();
  return [at(0), at(1)];
}

/** Distance parcourue à l'instant `t`, d'après le tracé. */
export function distanceAt(path: PathPoint[], t: number): number {
  const i = path.findIndex((p) => p.t >= t);
  if (i === 0 || path.length === 0) return 0;
  if (i < 0) return path[path.length - 1].d;
  const [a, b] = [path[i - 1], path[i]];
  return a.d + ((b.d - a.d) * (t - a.t)) / Math.max(1, b.t - a.t);
}

/** Les jours touchés par un tracé, et la distance atteinte à la fin de chacun. */
export function daysOf(path: PathPoint[]): { from: number; to: number; untilM: number }[] {
  const days = [];
  for (let [from, to] = dayBounds(path[0].t); ; [from, to] = dayBounds(to)) {
    const last = to > path[path.length - 1].t;
    days.push({ from, to, untilM: last ? Infinity : distanceAt(path, to) });
    if (last) return days;
  }
}
