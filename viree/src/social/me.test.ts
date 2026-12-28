import { describe, expect, it } from 'vitest';
import { createMemoryStore } from '../storage/memoryStore';
import { publicStats, readMe, writeMe } from './me';

describe('mon profil', () => {
  it('reste dans le téléphone, sans espaces inutiles', () => {
    const store = createMemoryStore();
    expect(readMe(store)).toEqual({ name: '', machine: '' });
    writeMe(store, { name: '  Alex ', machine: 'MT-07' });
    expect(readMe(store)).toEqual({ name: 'Alex', machine: 'MT-07' });
  });

  it('compte les 12 mois du graphique et ne publie aucune vitesse', () => {
    const ride = (y: number, m: number, d: number) => ({ startedAt: new Date(y, m, d).getTime(), distanceM: 1000, points: 3, windingM: 200 });
    const stats = publicStats([ride(2026, 11, 2), ride(2026, 0, 1), ride(2025, 11, 31)], new Date(2026, 11, 28).getTime());
    expect(stats).toEqual({ months: [1000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1000], rides: 2, points: 6, windingM: 400 });
  });
});
