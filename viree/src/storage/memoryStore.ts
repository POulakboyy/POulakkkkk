import { distanceAt } from '../domain/stats';
import { traceOf } from '../domain/trace';
import type { Fix } from '../domain/types';
import type { ActiveRide, RideStore, SavedRide } from './store';

/** Base en mémoire, pour l'aperçu dans le navigateur. Tout disparaît au rechargement. */
export function createMemoryStore(): RideStore {
  let nextId = 1;
  const active = new Map<number, ActiveRide>();
  const done = new Map<number, SavedRide>();
  const fixes = new Map<number, Map<number, Fix>>();
  const cells = new Map<number, Set<string>>();
  const prefs = new Map<string, string>();

  const rows = () =>
    [...done.values()]
      .map(({ id, vehicle, summary: s }) => ({
        id, vehicle, startedAt: s.startedAt, endedAt: s.endedAt,
        distanceM: s.distanceM, movingMs: s.movingMs, points: s.points.total, windingM: s.windingM,
        trace: traceOf(s.path),
      }))
      .sort((a, b) => b.startedAt - a.startedAt);

  return {
    startRide(vehicle, startedAt) {
      const ride = { id: nextId++, vehicle, startedAt, seg: 0 };
      active.set(ride.id, ride);
      return { ...ride };
    },
    activeRide: () => {
      const ride = [...active.values()].at(-1);
      return ride ? { ...ride } : null;
    },
    bumpSegment: (id) => ++active.get(id)!.seg,
    appendFixes(id, list) {
      const own = fixes.get(id) ?? new Map<number, Fix>();
      fixes.set(id, own);
      for (const f of list) if (!own.has(f.t)) own.set(f.t, f);
    },
    fixesOf: (id) => [...(fixes.get(id)?.values() ?? [])].sort((a, b) => a.t - b.t),
    finishRide(id, summary, list) {
      done.set(id, { id, vehicle: active.get(id)!.vehicle, summary });
      active.delete(id);
      cells.set(id, new Set(list));
    },
    setVehicle(id, vehicle) {
      done.set(id, { ...done.get(id)!, vehicle });
    },
    deleteRide(id) {
      for (const m of [active, done, fixes, cells]) m.delete(id);
    },
    listRides: rows,
    getRide: (id) => done.get(id) ?? null,
    knownCells: (list) => new Set(list.filter((c) => [...cells.values()].some((s) => s.has(c)))),
    distanceBetween: (from, to) =>
      [...done.values()].reduce((s, { summary: { path } }) => s + distanceAt(path, to) - distanceAt(path, from), 0),
    purgeRawFixes(before) {
      for (const r of rows()) if (r.endedAt < before) fixes.delete(r.id);
    },
    getPref: (key) => prefs.get(key) ?? null,
    setPref: (key, value) => void prefs.set(key, value),
  };
}
