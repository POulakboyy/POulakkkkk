import type { Fix, RideSummary, Vehicle } from '../domain/types';
import type { RideTotals } from '../domain/stats';
import type { Trace } from '../domain/trace';

export interface ActiveRide {
  id: number;
  vehicle: Vehicle;
  startedAt: number;
  seg: number;
}

export interface RideRow extends RideTotals {
  id: number;
  endedAt: number;
  windingM: number;
  /** Forme du trajet, pour le dessiner en petit sans charger tout le tracé. */
  trace: Trace;
}

export interface SavedRide {
  id: number;
  vehicle: Vehicle;
  summary: RideSummary;
}

export interface RideStore {
  startRide(vehicle: Vehicle, startedAt: number): ActiveRide;
  activeRide(): ActiveRide | null;
  /** Ouvre un nouveau segment après une coupure du suivi, et renvoie son numéro. */
  bumpSegment(id: number): number;
  appendFixes(id: number, fixes: Fix[]): void;
  fixesOf(id: number): Fix[];
  finishRide(id: number, summary: RideSummary, cells: string[]): void;
  setVehicle(id: number, vehicle: Vehicle): void;
  /** Efface un trajet, terminé ou non, avec tout ce qui en dépend. */
  deleteRide(id: number): void;
  /** Trajets terminés, du plus récent au plus ancien. */
  listRides(): RideRow[];
  getRide(id: number): SavedRide | null;
  knownCells(candidates: string[]): Set<string>;
  /** Distance roulée entre deux instants. Un trajet à cheval sur l'un d'eux ne compte qu'en partie. */
  distanceBetween(from: number, to: number): number;
  /** Efface les positions brutes des trajets terminés avant `before`. Les bilans restent. */
  purgeRawFixes(before: number): void;
  getPref(key: string): string | null;
  setPref(key: string, value: string): void;
}
