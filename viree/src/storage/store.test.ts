/// <reference types="node" />
import { mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { dayBounds } from '../domain/stats';
import { summarize } from '../domain/summary';
import { MIN, Sim } from '../domain/testing/simulate';
import { createMemoryStore } from './memoryStore';
import { createSqlStore } from './sqlStore';
import type { RideStore } from './store';
import { nodeDb } from './testing';

function save(store: RideStore, sim: Sim, vehicle: 'moto' | 'voiture' = 'moto') {
  const ride = store.startRide(vehicle, sim.t0);
  store.appendFixes(ride.id, sim.fixes);
  const r = summarize(store.fixesOf(ride.id), sim.t0, {
    knownCells: (c) => store.knownCells(c),
    alreadyTodayM: store.distanceBetween(...dayBounds(sim.t0)),
  })!;
  store.finishRide(ride.id, r.summary, r.cells);
  return ride.id;
}
const T0 = Date.UTC(2026, 5, 1, 8);

describe.each([
  ['sqlite', () => createSqlStore(nodeDb())],
  ['mémoire', createMemoryStore],
])('base %s', (_, open) => {
  it('garde un trajet en cours, puis son bilan', () => {
    const store = open();
    expect(store.activeRide()).toBeNull();
    const ride = store.startRide('voiture', T0);
    expect(store.activeRide()).toEqual({ id: ride.id, vehicle: 'voiture', startedAt: T0, seg: 0 });
    expect(store.bumpSegment(ride.id)).toBe(1);
    expect(store.activeRide()!.seg).toBe(1);
    store.deleteRide(ride.id);
    expect(store.activeRide()).toBeNull();

    const id = save(store, new Sim(T0).drive(90, 600));
    expect(store.activeRide()).toBeNull();
    const saved = store.getRide(id)!;
    expect(saved.vehicle).toBe('moto');
    expect(Math.round(saved.summary.distanceM / 1000)).toBe(15);
    expect(saved.summary.top!.mps * 3.6).toBeCloseTo(90, 1);
    expect(store.listRides()[0]).toMatchObject({ id, points: saved.summary.points.total, windingM: saved.summary.windingM });
    expect(store.listRides()[0].trace.length).toBeGreaterThan(1);
  });

  it('ne duplique pas une position reçue deux fois et les rend dans l’ordre', () => {
    const store = open();
    const { id } = store.startRide('moto', T0);
    const { fixes } = new Sim(T0).drive(90, 5);
    store.appendFixes(id, [fixes[3], fixes[1]]);
    store.appendFixes(id, fixes);
    expect(store.fixesOf(id)).toEqual(fixes);
  });

  it('une route refaite ne rapporte plus de points « route neuve », sauf si on efface le premier trajet', () => {
    const store = open();
    const day = 24 * 60 * MIN;
    const first = save(store, new Sim(T0).drive(90, 600));
    const again = save(store, new Sim(T0 + day).drive(90, 600));
    expect(store.getRide(first)!.summary.points).toMatchObject({ km: 15, newRoad: 15 });
    expect(store.getRide(again)!.summary.points).toMatchObject({ km: 15, newRoad: 0 });
    store.deleteRide(first);
    store.deleteRide(again);
    expect(store.listRides()).toEqual([]);
    const third = save(store, new Sim(T0 + 2 * day).drive(90, 600));
    expect(store.getRide(third)!.summary.points.newRoad).toBe(15);
  });

  it('efface les positions brutes anciennes mais garde le bilan', () => {
    const store = open();
    const id = save(store, new Sim(T0).drive(90, 600));
    store.purgeRawFixes(T0);
    expect(store.fixesOf(id).length).toBe(600);
    store.purgeRawFixes(T0 + 60 * MIN);
    expect(store.fixesOf(id)).toEqual([]);
    expect(store.getRide(id)!.summary.path.length).toBeGreaterThan(1);
  });

  it('retient les réglages', () => {
    const store = open();
    expect(store.getPref('vehicle')).toBeNull();
    store.setPref('vehicle', 'moto');
    store.setPref('vehicle', 'voiture');
    expect(store.getPref('vehicle')).toBe('voiture');
  });
});

it('retrouve toutes les positions après une coupure', () => {
  const file = join(mkdtempSync(join(tmpdir(), 'viree-')), 'test.db');
  const db = nodeDb(file);
  const store = createSqlStore(db);
  const { id } = store.startRide('moto', T0);
  const { fixes } = new Sim(T0).drive(90, 50);
  store.appendFixes(id, fixes);
  // Pas de fermeture propre : on rouvre pendant que l'autre connexion existe encore.
  const reopened = createSqlStore(nodeDb(file));
  expect(reopened.activeRide()!.id).toBe(id);
  expect(reopened.fixesOf(id)).toEqual(fixes);
  db.close();
});
