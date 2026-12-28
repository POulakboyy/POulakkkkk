import { describe, expect, it } from 'vitest';
import { lastMonths } from './stats';

describe('12 derniers mois', () => {
  it('range chaque trajet dans son mois et oublie les plus anciens', () => {
    const at = (y: number, m: number) => new Date(y, m, 15).getTime();
    const ride = (startedAt: number, distanceM: number) => ({ startedAt, distanceM });
    const months = lastMonths([ride(at(2026, 1), 10), ride(at(2026, 1), 5), ride(at(2025, 2), 7), ride(at(2025, 1), 99)], at(2026, 1));
    expect(months).toEqual([7, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 15]);
  });
});
