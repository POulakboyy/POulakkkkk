import { lastMonths } from '../domain/stats';
import type { RideRow, RideStore } from '../storage/store';
import type { PublicStats } from './social';

export interface Me {
  name: string;
  machine: string;
}

/** Mon profil, gardé dans le téléphone. */
export const readMe = (store: RideStore): Me => ({ name: store.getPref('name') ?? '', machine: store.getPref('machine') ?? '' });

export function writeMe(store: RideStore, me: Me) {
  store.setPref('name', me.name.trim().slice(0, 40));
  store.setPref('machine', me.machine.trim().slice(0, 40));
}

/** Mes statistiques publiques, sur les mêmes 12 mois que le graphique. Aucune vitesse. */
export function publicStats(rows: Pick<RideRow, 'startedAt' | 'distanceM' | 'points' | 'windingM'>[], now: number): PublicStats {
  const d = new Date(now);
  const from = new Date(d.getFullYear(), d.getMonth() - 11, 1).getTime();
  const kept = rows.filter((r) => r.startedAt >= from);
  const sum = (key: 'points' | 'windingM') => kept.reduce((s, r) => s + r[key], 0);
  return { months: lastMonths(kept, now), rides: kept.length, points: sum('points'), windingM: sum('windingM') };
}
