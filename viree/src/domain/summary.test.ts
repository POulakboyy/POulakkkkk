import { describe, expect, it } from 'vitest';
import { day, duration, integer, km, plural } from './format';
import { computeStats } from './stats';
import { simplify, summarize } from './summary';
import { MIN, Sim } from './testing/simulate';

const ctx = { knownCells: () => new Set<string>(), riddenBetween: () => 0 };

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

describe('fin et pointe du bilan', () => {
  it('ne compte pas la marche avant d’appuyer sur terminer', () => {
    const sim = new Sim().drive(40, 420).still(40).drive(5, 240);
    const { summary: s } = summarize(sim.fixes, sim.t0, ctx)!;
    expect(s.avgMps * 3.6).toBeCloseTo(40, 0);
    expect(s.movingMs / MIN).toBeCloseTo(7, 0);
  });

  it('place la pointe au bon kilomètre malgré un long arrêt', () => {
    const sim = new Sim().drive(60, 300).still(1800).drive(60, 10).drive(100, 5).drive(60, 300);
    const { summary: s } = summarize(sim.fixes, sim.t0, ctx)!;
    expect(s.top!.d / 1000).toBeCloseTo(5.2, 1);
  });

  it('ne prend pas de pointe hors du trajet', () => {
    const sim = new Sim().drive(60, 1200).still(121 * 60).drive(250, 600);
    expect(summarize(sim.fixes, sim.t0, ctx)!.summary.top!.mps * 3.6).toBeCloseTo(60, 0);
  });
});

describe('plafond de 400 km par jour', () => {
  const at = (h: number, m = 0) => new Date(2026, 5, 10, h, m).getTime();
  it('compte chaque jour à part quand le trajet passe minuit', () => {
    const sim = new Sim(at(22)).drive(100, 4 * 3600);
    // Le 10 juin : 350 km déjà faits. Le 11 : 380 km.
    const riddenBetween = (from: number) => (from === at(0) ? 350_000 : 380_000);
    const { points } = summarize(sim.fixes, sim.t0, { ...ctx, riddenBetween })!.summary;
    expect(points.km).toBe(70);
    expect(points.cappedM / 1000).toBeCloseTo(330, 0);
  });

  it('range un trajet dans le jour où on a vraiment roulé', () => {
    const sim = new Sim(at(23, 58)).still(300).drive(80, 3600);
    const riddenBetween = (from: number) => (from === at(0) ? 400_000 : 0);
    expect(summarize(sim.fixes, sim.t0, { ...ctx, riddenBetween })!.summary.points.km).toBe(80);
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
