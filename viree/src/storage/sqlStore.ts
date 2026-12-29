import { distanceAt } from '../domain/stats';
import { traceOf, type Trace } from '../domain/trace';
import type { Fix, RideSummary, Vehicle } from '../domain/types';
import type { RideRow, RideStore } from './store';

type Value = string | number | null;

/** Le strict nécessaire d'une base SQLite, pour tourner sur le téléphone comme dans les tests. */
export interface SqlDb {
  exec(sql: string): void;
  run(sql: string, params: Value[]): { lastId: number };
  all<T>(sql: string, params: Value[]): T[];
  transaction(work: () => void): void;
}

const SCHEMA = `
PRAGMA journal_mode = WAL;
CREATE TABLE IF NOT EXISTS rides (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  vehicle TEXT NOT NULL,
  started_at INTEGER NOT NULL,
  seg INTEGER NOT NULL DEFAULT 0,
  ended_at INTEGER,
  distance_m REAL,
  moving_ms INTEGER,
  points INTEGER,
  winding_m REAL,
  trace TEXT,
  summary TEXT
);
CREATE TABLE IF NOT EXISTS fixes (
  ride_id INTEGER NOT NULL,
  t INTEGER NOT NULL,
  lat REAL NOT NULL,
  lon REAL NOT NULL,
  acc REAL,
  speed REAL,
  seg INTEGER NOT NULL,
  PRIMARY KEY (ride_id, t)
) WITHOUT ROWID;
CREATE TABLE IF NOT EXISTS cells (
  cell TEXT NOT NULL,
  ride_id INTEGER NOT NULL,
  PRIMARY KEY (cell, ride_id)
) WITHOUT ROWID;
CREATE INDEX IF NOT EXISTS cells_by_ride ON cells (ride_id);
CREATE TABLE IF NOT EXISTS prefs (key TEXT PRIMARY KEY, value TEXT NOT NULL);
`;
const VERSION = 2;

const chunks = <T>(list: T[], size: number): T[][] =>
  Array.from({ length: Math.ceil(list.length / size) }, (_, i) => list.slice(i * size, (i + 1) * size));

/** La toute première version ne gardait ni la forme du trajet, ni ses km sinueux, ni le km de la pointe. */
function upgradeFrom1(db: SqlDb) {
  const columns = db.all<{ name: string }>('PRAGMA table_info(rides)', []).map((c) => c.name);
  for (const [name, type] of [['winding_m', 'REAL'], ['trace', 'TEXT']]) {
    if (!columns.includes(name)) db.exec(`ALTER TABLE rides ADD COLUMN ${name} ${type}`);
  }
  for (const { id, summary } of db.all<{ id: number; summary: string }>('SELECT id, summary FROM rides WHERE ended_at IS NOT NULL', [])) {
    const s = JSON.parse(summary) as RideSummary;
    if (s.top) s.top.d ??= distanceAt(s.path, s.top.t);
    db.run('UPDATE rides SET winding_m = ?, trace = ?, summary = ? WHERE id = ?', [
      s.windingM, JSON.stringify(traceOf(s.path)), JSON.stringify(s), id,
    ]);
  }
}

export function createSqlStore(db: SqlDb): RideStore {
  const one = <T>(sql: string, params: Value[]) => db.all<T>(sql, params)[0] ?? null;
  const from = one<{ user_version: number }>('PRAGMA user_version', [])!.user_version;
  db.exec(SCHEMA);
  db.transaction(() => {
    if (from === 1) upgradeFrom1(db);
    db.exec(`PRAGMA user_version = ${VERSION}`);
  });

  const store: RideStore = {
    startRide(vehicle, startedAt) {
      const { lastId } = db.run('INSERT INTO rides (vehicle, started_at) VALUES (?, ?)', [vehicle, startedAt]);
      return { id: lastId, vehicle, startedAt, seg: 0 };
    },

    activeRide: () =>
      one(
        `SELECT id, vehicle, started_at AS startedAt, seg FROM rides
         WHERE ended_at IS NULL ORDER BY id DESC LIMIT 1`,
        [],
      ),

    bumpSegment(id) {
      db.run('UPDATE rides SET seg = seg + 1 WHERE id = ?', [id]);
      return one<{ seg: number }>('SELECT seg FROM rides WHERE id = ?', [id])!.seg;
    },

    appendFixes(id, fixes) {
      if (fixes.length === 0) return;
      db.transaction(() => {
        for (const f of fixes) {
          db.run('INSERT OR IGNORE INTO fixes VALUES (?, ?, ?, ?, ?, ?, ?)', [
            id, f.t, f.lat, f.lon, f.acc, f.speed, f.seg,
          ]);
        }
      });
    },

    fixesOf: (id) =>
      db.all<Fix>('SELECT t, lat, lon, acc, speed, seg FROM fixes WHERE ride_id = ? ORDER BY t', [id]),

    finishRide(id, summary, cells) {
      db.transaction(() => {
        db.run(
          `UPDATE rides SET started_at = ?, ended_at = ?, distance_m = ?, moving_ms = ?, points = ?, winding_m = ?, trace = ?, summary = ?
           WHERE id = ?`,
          [
            summary.startedAt, summary.endedAt, summary.distanceM, summary.movingMs,
            summary.points.total, summary.windingM, JSON.stringify(traceOf(summary.path)), JSON.stringify(summary), id,
          ],
        );
        for (const part of chunks(cells, 200)) {
          db.run(
            `INSERT OR IGNORE INTO cells (cell, ride_id) VALUES ${part.map(() => '(?, ?)').join(',')}`,
            part.flatMap((c) => [c, id]),
          );
        }
      });
    },

    setVehicle(id, vehicle) {
      db.run('UPDATE rides SET vehicle = ? WHERE id = ?', [vehicle, id]);
    },

    deleteRide(id) {
      db.transaction(() => {
        db.run('DELETE FROM fixes WHERE ride_id = ?', [id]);
        db.run('DELETE FROM cells WHERE ride_id = ?', [id]);
        db.run('DELETE FROM rides WHERE id = ?', [id]);
      });
    },

    listRides: () =>
      db
        .all<Omit<RideRow, 'trace'> & { trace: string }>(
          `SELECT id, vehicle, started_at AS startedAt, ended_at AS endedAt, distance_m AS distanceM,
             moving_ms AS movingMs, points, winding_m AS windingM, trace
           FROM rides WHERE ended_at IS NOT NULL ORDER BY started_at DESC`,
          [],
        )
        .map((r) => ({ ...r, trace: JSON.parse(r.trace) as Trace })),

    getRide(id) {
      const row = one<{ vehicle: Vehicle; summary: string }>(
        'SELECT vehicle, summary FROM rides WHERE id = ? AND ended_at IS NOT NULL',
        [id],
      );
      return row && { id, vehicle: row.vehicle, summary: JSON.parse(row.summary) as RideSummary };
    },

    knownCells(candidates) {
      const known = new Set<string>();
      for (const part of chunks(candidates, 500)) {
        const rows = db.all<{ cell: string }>(
          `SELECT DISTINCT cell FROM cells WHERE cell IN (${part.map(() => '?').join(',')})`,
          part,
        );
        for (const r of rows) known.add(r.cell);
      }
      return known;
    },

    distanceBetween: (from, to) =>
      db
        .all<{ startedAt: number; endedAt: number; m: number; id: number }>(
          `SELECT id, started_at AS startedAt, ended_at AS endedAt, distance_m AS m
           FROM rides WHERE ended_at >= ? AND started_at < ?`,
          [from, to],
        )
        .reduce((sum, r) => {
          if (r.startedAt >= from && r.endedAt < to) return sum + r.m;
          const { path } = store.getRide(r.id)!.summary;
          return sum + distanceAt(path, to) - distanceAt(path, from);
        }, 0),

    purgeRawFixes(before) {
      db.run('DELETE FROM fixes WHERE ride_id IN (SELECT id FROM rides WHERE ended_at < ?)', [before]);
    },

    getPref: (key) => one<{ value: string }>('SELECT value FROM prefs WHERE key = ?', [key])?.value ?? null,

    setPref(key, value) {
      db.run('INSERT OR REPLACE INTO prefs (key, value) VALUES (?, ?)', [key, value]);
    },
  };
  return store;
}
