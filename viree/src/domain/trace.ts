import type { PathPoint } from './types';

/** Forme d'un trajet dans un carré de 0 à 1, prête à dessiner. Un `null` marque une coupure. */
export type Trace = ([number, number] | null)[];

/** Réduit un tracé à quelques dizaines de points, centré, le nord en haut. */
export function traceOf(path: PathPoint[], count = 72): Trace {
  if (path.length < 2) return [];
  const total = path[path.length - 1].d || 1;
  const kept = path.filter((p, i) => {
    if (i === 0 || i === path.length - 1 || p.brk || path[i + 1].brk) return true;
    return Math.floor((p.d / total) * count) !== Math.floor((path[i - 1].d / total) * count);
  });
  const k = Math.cos((path[0].lat * Math.PI) / 180);
  const xs = kept.map((p) => p.lon * k);
  const ys = kept.map((p) => -p.lat);
  const [x0, x1, y0, y1] = [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];
  const size = Math.max(x1 - x0, y1 - y0) || 1;
  const at = (v: number, lo: number, hi: number) => Math.round((0.5 + (v - (lo + hi) / 2) / size) * 1000) / 1000;
  return kept.flatMap<[number, number] | null>((p, i) => {
    const xy: [number, number] = [at(xs[i], x0, x1), at(ys[i], y0, y1)];
    return p.brk ? [null, xy] : [xy];
  });
}
