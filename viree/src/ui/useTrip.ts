import { useMemo, useState } from 'react';
import { store } from '../services';
import type { SavedRide } from '../storage/store';
import type { RouteMapProps } from './mapTypes';

const marksOf = (ride: SavedRide | null): NonNullable<RouteMapProps['marks']> =>
  ride
    ? [
        ...ride.summary.stops.map((s) => ({ lat: s.lat, lon: s.lon, kind: 'stop' as const })),
        ...(ride.summary.top ? [{ lat: ride.summary.top.lat, lon: ride.summary.top.lon, kind: 'top' as const }] : []),
      ]
    : [];

/** Un trajet enregistré et ses repères sur la carte. `reload` après l'avoir modifié. */
export function useTrip(id: number) {
  const [version, setVersion] = useState(0);
  // eslint-disable-next-line react-hooks/exhaustive-deps
  const ride = useMemo(() => store.getRide(id), [id, version]);
  const marks = useMemo(() => marksOf(ride), [ride]);
  return { ride, marks, reload: () => setVersion((v) => v + 1) };
}
