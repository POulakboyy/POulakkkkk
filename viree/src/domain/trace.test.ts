import { describe, expect, it } from 'vitest';
import { newRide, step } from './ride';
import { Sim } from './testing/simulate';
import { traceOf } from './trace';

const pathOf = (sim: Sim) => {
  const s = newRide(sim.t0);
  for (const f of sim.fixes) step(s, f);
  return s.path;
};

describe('forme du trajet', () => {
  it('tient dans un carré de 0 à 1, avec le nord en haut', () => {
    const sim = new Sim().drive(90, 600);
    const t = traceOf(pathOf(sim)).filter((p) => p !== null);
    expect(t.length).toBeLessThan(90);
    for (const [x, y] of t) {
      expect(x).toBeGreaterThanOrEqual(0);
      expect(x).toBeLessThanOrEqual(1);
      expect(y).toBeGreaterThanOrEqual(0);
      expect(y).toBeLessThanOrEqual(1);
    }
    const [a, b] = [sim.fixes[0], sim.fixes.at(-1)!];
    if (b.lat > a.lat) expect(t.at(-1)![1]).toBeLessThan(t[0][1]);
    else if (b.lat < a.lat) expect(t.at(-1)![1]).toBeGreaterThan(t[0][1]);
  });

  it('marque les coupures', () => {
    const p = (lat: number, d: number, brk?: boolean) => ({ t: d, lat, lon: 0, d, brk });
    expect(traceOf([p(0, 0), p(1, 10), p(2, 10, true), p(3, 20)])).toEqual([[0.5, 1], [0.5, 0.667], null, [0.5, 0.333], [0.5, 0]]);
  });

  it('est vide sans vrai tracé', () => expect(traceOf([])).toEqual([]));
});
