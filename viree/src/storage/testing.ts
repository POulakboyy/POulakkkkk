/// <reference types="node" />
import { DatabaseSync } from 'node:sqlite';
import type { SqlDb } from './sqlStore';

export function nodeDb(file = ':memory:'): SqlDb & { close(): void } {
  const db = new DatabaseSync(file);
  return {
    exec: (sql) => db.exec(sql),
    run: (sql, params) => ({ lastId: Number(db.prepare(sql).run(...params).lastInsertRowid) }),
    all: <T>(sql: string, params: (string | number | null)[]) =>
      db.prepare(sql).all(...params).map((r) => ({ ...r })) as T[],
    transaction(work) {
      db.exec('BEGIN');
      try {
        work();
        db.exec('COMMIT');
      } catch (e) {
        db.exec('ROLLBACK');
        throw e;
      }
    },
    close: () => db.close(),
  };
}
