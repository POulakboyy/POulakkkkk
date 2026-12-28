export interface LatLon {
  lat: number;
  lon: number;
}

const R = 6_371_000;
const rad = (deg: number) => (deg * Math.PI) / 180;
export const M_PER_DEG = rad(1) * R;

export function distanceM(a: LatLon, b: LatLon): number {
  const dLat = rad(b.lat - a.lat);
  const dLon = rad(b.lon - a.lon);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(rad(a.lat)) * Math.cos(rad(b.lat)) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.asin(Math.min(1, Math.sqrt(h)));
}

/** Cap de `a` vers `b`, en degrés (0 = nord, 90 = est). */
export function bearingDeg(a: LatLon, b: LatLon): number {
  const x = (b.lon - a.lon) * Math.cos(rad((a.lat + b.lat) / 2));
  const y = b.lat - a.lat;
  return ((Math.atan2(x, y) * 180) / Math.PI + 360) % 360;
}

/** Écart signé entre deux caps, de -180 à 180. */
export function turnDeg(from: number, to: number): number {
  return ((to - from + 540) % 360) - 180;
}

export function offset(p: LatLon, northM: number, eastM: number): LatLon {
  return {
    lat: p.lat + northM / M_PER_DEG,
    lon: p.lon + eastM / (M_PER_DEG * Math.cos(rad(p.lat))),
  };
}

export function lerp(a: LatLon, b: LatLon, k: number): LatLon {
  return { lat: a.lat + (b.lat - a.lat) * k, lon: a.lon + (b.lon - a.lon) * k };
}

/** Distance de `p` au segment `a`-`b`, en m. */
export function distanceToSegmentM(p: LatLon, a: LatLon, b: LatLon): number {
  const k = Math.cos(rad(a.lat));
  const bx = (b.lon - a.lon) * k * M_PER_DEG;
  const by = (b.lat - a.lat) * M_PER_DEG;
  const px = (p.lon - a.lon) * k * M_PER_DEG;
  const py = (p.lat - a.lat) * M_PER_DEG;
  const len2 = bx * bx + by * by;
  const u = len2 === 0 ? 0 : Math.max(0, Math.min(1, (px * bx + py * by) / len2));
  return Math.hypot(px - u * bx, py - u * by);
}
