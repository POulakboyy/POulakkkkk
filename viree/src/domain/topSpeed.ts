import { distanceM } from './geo';
import { S } from './settings';
import type { Fix, TopSpeed } from './types';

/**
 * Plus haute vitesse réellement tenue. On prend la vitesse mesurée par le GPS, on exige qu'elle
 * dure, et on la compare à la distance parcourue pour écarter les pics inventés.
 */
export function topSpeed(fixes: Fix[]): Omit<TopSpeed, 'd'> | null {
  let best: Omit<TopSpeed, 'd'> | null = null;

  for (let end = S.topMinFixes - 1; end < fixes.length; end++) {
    let start = end;
    let lowest = Infinity;
    let expected = 0;
    let travelled = 0;

    for (; start >= 0; start--) {
      const f = fixes[start];
      if (f.speed === null || f.speed < 0 || f.acc === null || f.acc > S.topAccuracyM) break;
      if (start < end) {
        const next = fixes[start + 1];
        const dt = next.t - f.t;
        if (f.seg !== next.seg || dt <= 0 || dt > S.topMaxStepMs) break;
        expected += ((f.speed + next.speed!) / 2) * (dt / 1000);
        travelled += distanceM(f, next);
      }
      lowest = Math.min(lowest, f.speed);
      if (best && lowest <= best.mps) break;
      if (end - start + 1 < S.topMinFixes || fixes[end].t - f.t < S.topMinSpanMs) continue;

      if (expected > 0 && Math.abs(travelled - expected) <= expected * S.topMaxMismatch) {
        const mid = fixes[(start + end) >> 1];
        best = { mps: lowest, lat: mid.lat, lon: mid.lon, t: mid.t };
      }
      break;
    }
  }
  return best;
}
