import { useSyncExternalStore } from 'react';
import { rides } from '../services';

export const useLive = () => useSyncExternalStore(rides.subscribe, rides.snapshot, rides.snapshot);
