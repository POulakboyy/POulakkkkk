import * as SQLite from 'expo-sqlite';
import { createSqlStore } from './sqlStore';
import type { RideStore } from './store';

export function openStore(): RideStore {
  const db = SQLite.openDatabaseSync('viree.db');
  return createSqlStore({
    exec: (sql) => db.execSync(sql),
    run: (sql, params) => ({ lastId: db.runSync(sql, params).lastInsertRowId }),
    all: <T>(sql: string, params: (string | number | null)[]) => db.getAllSync<T>(sql, params),
    transaction: (work) => db.withTransactionSync(work),
  });
}
