import type { Vehicle } from './types';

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

export function dayBounds(t: number): [number, number] {
  const d = new Date(t);
  const at = (day: number) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + day).getTime();
  return [at(0), at(1)];
}
