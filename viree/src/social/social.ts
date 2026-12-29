import type { Trace } from '../domain/trace';

/** Ce que les autres voient d'un trajet. Ni durée ni moyenne : on en déduirait une vitesse. */
export interface SharedRide {
  id: string;
  personId: string;
  startedAt: number;
  distanceM: number;
  windingM: number;
  trace: Trace;
  cheers: number;
  cheered: boolean;
}

export interface PublicStats {
  /** Distance des 12 derniers mois, du plus ancien au mois en cours. */
  months: number[];
  rides: number;
  points: number;
  windingM: number;
}

export type Relation = 'none' | 'asked' | 'following';

export interface Person {
  id: string;
  name: string;
  machine: string;
  /** Sert de portrait : la forme d'une route qu'il ou elle aime. */
  trace: Trace;
  relation: Relation;
  followsMe: boolean;
  followers: number;
  following: number;
  stats: PublicStats;
}

/** Les comptes et ce qu'ils partagent. Absent tant que les comptes ne sont pas ouverts. */
export interface Social {
  subscribe(fn: () => void): () => void;
  /** Change à chaque modification, pour savoir quand redessiner. */
  version(): number;
  people(): Person[];
  person(id: string): Person | null;
  /** Trajets partagés, du plus récent au plus ancien : ceux d'une personne, ou de toutes celles que je suis. */
  rides(personId?: string): SharedRide[];
  /** Demande à suivre, ou arrête de suivre. */
  toggleFollow(id: string): void;
  toggleCheer(rideId: string): void;
}
