import { offset, type LatLon } from '../geo';
import type { Fix } from '../types';

/** Petit simulateur de trajets, au milieu de l'océan pour ne désigner aucun lieu réel. */
export class Sim {
  fixes: Fix[] = [];
  t: number;
  pos: LatLon = { lat: 45, lon: -30 };
  heading = 0;
  seg = 0;
  acc = 5;
  noiseM = 0;
  private nx = 0;
  private ny = 0;
  private seed = 1;

  constructor(readonly t0 = Date.UTC(2026, 5, 1, 8)) {
    this.t = t0;
  }

  private rnd() {
    this.seed = (this.seed * 16807) % 2147483647;
    return this.seed / 2147483647 - 0.5;
  }

  private move(m: number) {
    const h = (this.heading * Math.PI) / 180;
    this.pos = offset(this.pos, m * Math.cos(h), m * Math.sin(h));
  }

  emit(speed: number | null, over: Partial<Fix> = {}) {
    // Bruit GPS réaliste : il dérive lentement au lieu de sauter.
    this.nx = this.nx * 0.95 + this.rnd() * this.noiseM * 0.6;
    this.ny = this.ny * 0.95 + this.rnd() * this.noiseM * 0.6;
    const p = offset(this.pos, this.nx, this.ny);
    this.fixes.push({ t: this.t, lat: p.lat, lon: p.lon, acc: this.acc, speed, seg: this.seg, ...over });
    return this;
  }

  /** Roule `seconds` à `kmh`. `turn` : degrés tournés par seconde. */
  drive(kmh: number, seconds: number, turn = 0, silent = false) {
    for (let i = 0; i < seconds; i++) {
      this.t += 1000;
      this.heading += turn;
      this.move(kmh / 3.6);
      if (!silent) this.emit(kmh / 3.6);
    }
    return this;
  }

  /** Roule `meters` sur un arc de rayon `radius` (négatif : à gauche). */
  arc(kmh: number, radius: number, deg: number) {
    const v = kmh / 3.6;
    const perSec = ((v / Math.abs(radius)) * 180) / Math.PI;
    return this.drive(kmh, Math.round(deg / perSec), Math.sign(radius) * perSec);
  }

  straight(kmh: number, meters: number) {
    return this.drive(kmh, Math.round(meters / (kmh / 3.6)));
  }

  still(seconds: number) {
    return this.drive(0, seconds);
  }

  wait(ms: number) {
    this.t += ms;
    return this;
  }
}

export const MIN = 60_000;
