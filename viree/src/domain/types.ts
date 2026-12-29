export type Vehicle = 'moto' | 'voiture';

/** Une position GPS. `seg` change à chaque reprise du suivi : entre deux segments, on ne sait rien. */
export interface Fix {
  t: number; // ms
  lat: number;
  lon: number;
  acc: number | null; // m
  speed: number | null; // m/s, mesurée par le GPS
  seg: number;
}

export interface PathPoint {
  t: number;
  lat: number;
  lon: number;
  /** Distance parcourue depuis le départ, en m. */
  d: number;
  /** Vrai si le suivi était coupé juste avant ce point. */
  brk?: boolean;
}

export interface Stop {
  from: number;
  to: number;
  lat: number;
  lon: number;
  /** Distance parcourue au moment de l'arrêt, en m. */
  d: number;
}

export interface TopSpeed {
  mps: number;
  lat: number;
  lon: number;
  t: number;
  /** Distance parcourue à cet instant, en m. */
  d: number;
}

export interface Points {
  km: number;
  newRoad: number;
  winding: number;
  total: number;
  /** Mètres du trajet au-delà du plafond quotidien, donc sans points. */
  cappedM: number;
}

export interface RoadRange {
  fromM: number;
  toM: number;
  isNew: boolean;
  isWinding: boolean;
}

export interface RideSummary {
  startedAt: number;
  endedAt: number;
  totalMs: number;
  movingMs: number;
  distanceM: number;
  avgMps: number;
  top: TopSpeed | null;
  stops: Stop[];
  points: Points;
  newRoadM: number;
  windingM: number;
  ranges: RoadRange[];
  path: PathPoint[];
}
