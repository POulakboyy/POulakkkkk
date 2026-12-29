import { useSyncExternalStore } from 'react';
import { rides } from '../services';
import type { LiveRide } from '../tracking/controller';

export const useLive = () => useSyncExternalStore(rides.subscribe, rides.snapshot, rides.snapshot);

/**
 * En roulant, l'écran ne montre plus que la route, feux rouges compris : rien ne doit bouger sous le
 * doigt à chaque ralentissement.
 */
export const isLocked = (live: LiveRide | null) => live?.phase === 'moving' && live.lostSince === null;
