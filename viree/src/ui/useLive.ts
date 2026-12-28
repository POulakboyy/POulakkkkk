import { useSyncExternalStore } from 'react';
import { S } from '../domain/settings';
import { rides } from '../services';
import type { LiveRide } from '../tracking/controller';

export const useLive = () => useSyncExternalStore(rides.subscribe, rides.snapshot, rides.snapshot);

/** En roulant, l'écran ne montre plus que la route. */
export const isLocked = (live: LiveRide | null) => live?.phase === 'moving' && live.speedMps > S.lockUiMps;
