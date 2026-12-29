import { bearingDeg, lerp, M_PER_DEG, offset, turnDeg, type LatLon } from './geo';
import { S } from './settings';
import type { PathPoint, Points, RoadRange } from './types';

/** Un tronçon du trajet, d'environ 25 m. */
interface Piece {
  fromM: number;
  toM: number;
  isNew: boolean;
  isWinding: boolean;
}

export interface TrackAnalysis {
  pieces: Piece[];
  newRoadM: number;
  windingM: number;
  /** Cases traversées, à retenir pour les prochains trajets. */
  cells: string[];
}

interface Sample extends LatLon {
  d: number;
}

/** Découpe le tracé en points espacés de 25 m. Une liste par morceau continu. */
function resample(path: PathPoint[]): Sample[][] {
  const parts: Sample[][] = [];
  let part: Sample[] = [];
  let next = 0;
  for (let i = 0; i < path.length; i++) {
    const p = path[i];
    if (i === 0 || p.brk) {
      part = [{ lat: p.lat, lon: p.lon, d: p.d }];
      parts.push(part);
      next = p.d + S.sampleM;
      continue;
    }
    const q = path[i - 1];
    for (; next <= p.d; next += S.sampleM) {
      part.push({ ...lerp(q, p, (next - q.d) / (p.d - q.d)), d: next });
    }
  }
  return parts;
}

const cellDeg = S.cellM / M_PER_DEG;

function cellOf(p: LatLon): string {
  const band = Math.round(p.lat * 10);
  const lonDeg = cellDeg / Math.cos((band * Math.PI) / 1800);
  return `${Math.floor(p.lat / cellDeg)}:${band}:${Math.floor(p.lon / lonDeg)}`;
}

const around = [-S.cellM, 0, S.cellM];
const nearbyCells = (p: LatLon) => around.flatMap((n) => around.map((e) => cellOf(offset(p, n, e))));

/** Toutes les cases dont l'analyse voudra savoir si elles sont connues. */
export function candidateCells(path: PathPoint[]): string[] {
  return [...new Set(resample(path).flatMap((part) => part.flatMap(nearbyCells)))];
}

/** Longueur en virage par tronçon : vrai si le tronçon qui suit le point `i` est dans une courbe. */
function findBends(part: Sample[]): boolean[] {
  const n = part.length;
  const bend = new Array<boolean>(n).fill(false);
  if (n < 5) return bend;

  const headings = (pts: LatLon[]) => pts.slice(1).map((p, i) => bearingDeg(pts[i], p));
  const turns = (pts: LatLon[]) => {
    const h = headings(pts);
    return [0, ...h.slice(1).map((b, i) => turnDeg(h[i], b)), 0];
  };
  const smooth = part.map((p, i) => {
    const a = part[Math.max(0, i - 1)];
    const b = part[Math.min(n - 1, i + 1)];
    return { lat: (a.lat + p.lat + b.lat) / 3, lon: (a.lon + p.lon + b.lon) / 3 };
  });
  const soft = turns(smooth);
  const raw = turns(part);

  for (let i = 1; i < n - 1; ) {
    const sign = Math.sign(soft[i]);
    let end = i;
    let total = 0;
    let sharpest = 0;
    while (end < n - 1 && Math.sign(soft[end]) === sign && Math.abs(soft[end]) >= S.bendMinTurnDeg) {
      total += Math.abs(soft[end]);
      sharpest = Math.max(sharpest, Math.abs(raw[end] + raw[end + 1]), Math.abs(raw[end] + raw[end - 1]));
      end++;
    }
    // Un angle droit net est un carrefour. Un demi-tour serré est une épingle.
    const isCorner = sharpest >= S.cornerTurnDeg && total < S.hairpinTotalDeg;
    if (end > i && total >= S.bendMinTotalDeg && !isCorner) bend.fill(true, i, end);
    i = Math.max(end, i + 1);
  }
  return bend;
}

export function analyseTrack(path: PathPoint[], isKnown: (cell: string) => boolean): TrackAnalysis {
  const pieces: Piece[] = [];
  const seenAt = new Map<string, number>();
  const perBlock = S.windingBlockM / S.sampleM;

  for (const part of resample(path)) {
    const bends = findBends(part);
    const fresh = part.map((p) => {
      const isNew = nearbyCells(p).every((c) => {
        const at = seenAt.get(c);
        return !isKnown(c) && (at === undefined || p.d - at < S.sameTripRepeatM);
      });
      const own = cellOf(p);
      if (!seenAt.has(own)) seenAt.set(own, p.d);
      return isNew;
    });

    for (let b = 0; b < part.length - 1; b += perBlock) {
      const end = Math.min(b + perBlock, part.length - 1);
      const inBend = bends.slice(b, end).filter(Boolean).length;
      const isWinding = inBend / (end - b) >= S.windingShare && inBend >= 4;
      for (let i = b; i < end; i++) {
        pieces.push({ fromM: part[i].d, toM: part[i + 1].d, isNew: fresh[i], isWinding });
      }
    }
  }

  const length = (keep: (p: Piece) => boolean) =>
    pieces.filter(keep).reduce((sum, p) => sum + p.toM - p.fromM, 0);
  return {
    pieces,
    newRoadM: length((p) => p.isNew),
    windingM: length((p) => p.isWinding),
    cells: [...seenAt.keys()],
  };
}

/**
 * Points de route. La vitesse n'y entre jamais. `days` : pour chaque jour du trajet, la distance où il
 * s'achève et ce qui peut encore y rapporter des points.
 */
export function scorePoints(a: TrackAnalysis, days: { untilM: number; leftM: number }[]): Points {
  let day = 0;
  let km = 0;
  let newRoad = 0;
  let winding = 0;
  let cappedM = 0;
  let ridden = 0;
  for (const p of a.pieces) {
    const len = p.toM - p.fromM;
    while (day < days.length - 1 && p.fromM >= days[day].untilM) {
      day++;
      ridden = 0;
    }
    ridden += len;
    if (ridden > (days[day]?.leftM ?? S.dailyCapM)) {
      cappedM += len;
      continue;
    }
    km += len;
    if (p.isNew) newRoad += len;
    if (p.isWinding) winding += len;
  }
  const pts = (m: number) => Math.round(m / 1000);
  const out = { km: pts(km), newRoad: pts(newRoad), winding: pts(winding) };
  return { ...out, total: out.km + out.newRoad + out.winding, cappedM };
}

/** Regroupe les tronçons de même nature, pour l'affichage. */
export function mergeRanges(a: TrackAnalysis): RoadRange[] {
  const out: RoadRange[] = [];
  for (const p of a.pieces) {
    const last = out.at(-1);
    if (last && last.isNew === p.isNew && last.isWinding === p.isWinding && p.fromM - last.toM < 1) {
      last.toM = p.toM;
    } else {
      out.push({ ...p });
    }
  }
  return out;
}

