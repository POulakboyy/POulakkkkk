import type { PathPoint } from '../domain/types';

export interface RouteMapProps {
  path: PathPoint[];
  /** Suit cette position. Sinon, tout le tracé est cadré. */
  follow?: { lat: number; lon: number } | null;
  /** Bords cachés par des boutons ou un panneau, en points. */
  covered?: { top: number; bottom: number };
  /** Une vignette dans une page : le doigt fait défiler la page, pas la carte. */
  still?: boolean;
  marks?: { lat: number; lon: number; kind: 'stop' | 'top' }[];
}

type XY = [number, number];

/** Morceaux continus du tracé, séparés là où le suivi était coupé. */
export function lines(path: PathPoint[]): XY[][] {
  const out: XY[][] = [];
  for (const p of path) {
    if (p.brk || out.length === 0) out.push([]);
    out.at(-1)!.push([p.lon, p.lat]);
  }
  return out.filter((l) => l.length > 1);
}

export function bounds(path: PathPoint[]): [number, number, number, number] {
  const box: [number, number, number, number] = [Infinity, Infinity, -Infinity, -Infinity];
  for (const p of path) {
    box[0] = Math.min(box[0], p.lon);
    box[1] = Math.min(box[1], p.lat);
    box[2] = Math.max(box[2], p.lon);
    box[3] = Math.max(box[3], p.lat);
  }
  return box;
}

/** Allège un long tracé en cours, pour ne pas redessiner des milliers de points par seconde. */
export function thin(path: PathPoint[], max = 1500): PathPoint[] {
  const every = Math.ceil(path.length / max);
  return every <= 1 ? path.slice() : path.filter((p, i) => i % every === 0 || p.brk || i === path.length - 1);
}
