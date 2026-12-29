import { describe, expect, it } from 'vitest';
import { analyseTrack, scorePoints } from './points';
import { newRide, step } from './ride';
import { offset } from './geo';
import { Sim } from './testing/simulate';
import type { PathPoint } from './types';

const never = () => false;
function path(sim: Sim): PathPoint[] {
  const s = newRide(sim.t0);
  for (const f of sim.fixes) step(s, f);
  return s.path;
}
const share = (part: number, p: PathPoint[]) => part / p.at(-1)!.d;

describe('routes jamais faites', () => {
  const road = path(new Sim().drive(80, 450));

  it('compte tout la première fois, rien la deuxième', () => {
    const first = analyseTrack(road, never);
    expect(share(first.newRoadM, road)).toBeGreaterThan(0.99);
    const known = new Set(first.cells);
    expect(analyseTrack(road, (c) => known.has(c)).newRoadM).toBe(0);
  });

  it('reconnaît la route avec un GPS décalé de 10 m', () => {
    const known = new Set(analyseTrack(road, never).cells);
    const shifted = road.map((p) => ({ ...p, ...offset(p, 6, 8) }));
    expect(share(analyseTrack(shifted, (c) => known.has(c)).newRoadM, road)).toBeLessThan(0.02);
  });

  it("ne compte pas le retour d'un aller-retour", () => {
    const p = path(new Sim().drive(80, 450).drive(20, 6, 30).drive(80, 450));
    const s = share(analyseTrack(p, never).newRoadM, p);
    expect(s).toBeGreaterThan(0.45);
    expect(s).toBeLessThan(0.6);
  });
});

describe('routes sinueuses', () => {
  const winding = (p: PathPoint[]) => share(analyseTrack(p, never).windingM, p);
  const bends = (kmh: number, radius: number, noise = 0) => {
    const sim = new Sim();
    sim.noiseM = noise;
    for (let i = 0; i < 20; i++) sim.arc(kmh, i % 2 ? radius : -radius, 70).straight(kmh, 60);
    return path(sim);
  };

  it('voit une suite de virages', () => {
    expect(winding(bends(50, 60))).toBeGreaterThan(0.9);
    expect(winding(bends(50, 120, 3))).toBeGreaterThan(0.9);
  });

  it('voit une route de col en lacets', () => {
    const sim = new Sim();
    for (let i = 0; i < 12; i++) sim.arc(25, i % 2 ? 12 : -12, 180).straight(45, 60).arc(45, i % 2 ? 70 : -70, 40).straight(45, 30);
    expect(winding(path(sim))).toBeGreaterThan(0.8);
  });

  it('ignore une ligne droite, même avec un GPS bruité', () => {
    const sim = new Sim();
    sim.noiseM = 5;
    expect(winding(path(sim.drive(70, 600)))).toBeLessThan(0.05);
  });

  it('ignore une autoroute en grandes courbes', () => {
    const sim = new Sim();
    for (let i = 0; i < 6; i++) sim.arc(120, i % 2 ? 900 : -900, 40);
    expect(winding(path(sim))).toBeLessThan(0.05);
  });

  it('ignore un quadrillage de ville', () => {
    const sim = new Sim();
    for (let i = 0; i < 24; i++) sim.straight(40, 200).arc(18, i % 2 ? 8 : -8, 90);
    expect(winding(path(sim))).toBeLessThan(0.1);
  });

  it('ignore les ronds-points pris tout droit', () => {
    const sim = new Sim();
    for (let i = 0; i < 10; i++) sim.straight(60, 600).arc(25, 20, 45).arc(25, -18, 90).arc(25, 20, 45);
    expect(winding(path(sim))).toBeLessThan(0.1);
  });

  it('donne le même résultat à toutes les vitesses', () => {
    const slow = analyseTrack(bends(40, 80), never);
    const fast = analyseTrack(bends(90, 80), never);
    expect(Math.abs(scorePoints(slow, []).total - scorePoints(fast, []).total)).toBeLessThanOrEqual(1);
  });
});

describe('points', () => {
  const track = analyseTrack(path(new Sim().drive(90, 4_000)), never);

  it('donne 1 par km, plus 1 par km neuf', () => {
    expect(scorePoints(track, [])).toEqual({ km: 100, newRoad: 100, winding: 0, total: 200, cappedM: 0 });
  });

  it('plafonne à 400 km par jour', () => {
    const p = scorePoints(track, [{ untilM: Infinity, leftM: 40_000 }]);
    expect(p.km).toBe(40);
    expect(p.newRoad).toBe(40);
    expect(Math.round(p.cappedM / 1000)).toBe(60);
    expect(scorePoints(track, [{ untilM: Infinity, leftM: -100_000 }]).total).toBe(0);
  });

  it('supporte un tracé vide', () => {
    expect(scorePoints(analyseTrack([], never), []).total).toBe(0);
  });
});
