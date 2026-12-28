import { describe, expect, it } from 'vitest';
import { day, duration, integer, km, plural } from './format';
import { computeStats } from './stats';
import { simplify, summarize } from './summary';
import { MIN, Sim } from './testing/simulate';

const ctx = { knownCells: () => new Set<string>(), alreadyTodayM: 0 };

describe('bilan', () => {
  it('résume un trajet avec un arrêt', () => {
    const sim = new Sim().still(120).drive(80, 900).still(6 * 60).drive(80, 900).still(300);
    const { summary: s } = summarize(sim.fixes, sim.t0, ctx)!;
    expect(s.distanceM / 1000).toBeCloseTo(40, 0);
    expect(s.avgMps * 3.6).toBeCloseTo(80, 0);
    expect(Math.round(s.totalMs / MIN)).toBe(36);
    expect(Math.round(s.movingMs / MIN)).toBe(30);
    expect(s.stops).toHaveLength(1);
    expect(s.ranges.at(-1)!.toM).toBeLessThanOrEqual(s.distanceM);
  });

  it('refuse un faux départ', () => {
    expect(summarize([], 0, ctx)).toBeNull();
    const sim = new Sim().still(60).drive(15, 10).still(60);
    expect(summarize(sim.fixes, sim.t0, ctx)).toBeNull();
  });

  it('allège le tracé sans perdre les coupures ni la forme', () => {
    const sim = new Sim().drive(90, 300).drive(90, 60, 0, true);
    sim.seg = 1;
    sim.drive(60, 90, 1);
    const { summary: s } = summarize(sim.fixes, sim.t0, ctx)!;
    expect(s.path.length).toBeLessThan(40);
    expect(s.path.filter((p) => p.brk)).toHaveLength(1);
    expect(simplify([])).toEqual([]);
  });
});

describe('statistiques', () => {
  const now = new Date(2026, 5, 15).getTime();
  const ride = (vehicle: 'moto' | 'voiture', date: Date, distanceM: number) => ({
    vehicle, startedAt: date.getTime(), distanceM, movingMs: distanceM / 20 * 1000, points: distanceM / 1000,
  });
  const rides = [
    ride('moto', new Date(2026, 5, 2), 100_000),
    ride('voiture', new Date(2026, 5, 3), 50_000),
    ride('moto', new Date(2026, 1, 3), 30_000),
    ride('moto', new Date(2025, 5, 3), 20_000),
  ];

  it('filtre par période et par véhicule', () => {
    expect(computeStats(rides, { period: 'month', now }).distanceM).toBe(150_000);
    expect(computeStats(rides, { period: 'month', vehicle: 'moto', now })).toMatchObject({ rides: 1, longestM: 100_000 });
    expect(computeStats(rides, { period: 'year', now }).rides).toBe(3);
    expect(computeStats(rides, { period: 'all', now }).distanceM).toBe(200_000);
    expect(computeStats(rides, { period: 'all', now }).avgMps).toBeCloseTo(20);
    expect(computeStats([], { period: 'all', now }).avgMps).toBe(0);
  });
});

describe('mise en forme', () => {
  const flat = (s: string) => s.replace(/\u00a0/g, ' ');
  it('écrit en français', () => {
    expect(flat(km(7_449))).toBe('7,4 km');
    expect(flat(km(99_960))).toBe('100 km');
    expect(flat(integer(1234567))).toBe('1 234 567');
    expect(flat(duration(59.6 * MIN))).toBe('1 h 00');
    expect(flat(duration(5 * MIN))).toBe('5 min');
    expect(day(new Date(2026, 2, 1).getTime(), new Date(2026, 5, 1).getTime())).toBe('dimanche 1er mars');
    expect(flat(plural(1, 'point'))).toBe('1 point');
    expect(flat(plural(0, 'trajet'))).toBe('0 trajet');
  });
});
