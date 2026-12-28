import { Camera, GeoJSONSource, Layer, Map } from '@maplibre/maplibre-react-native';
import type { ExpressionSpecification } from '@maplibre/maplibre-gl-style-spec';
import { useMemo } from 'react';
import { StyleSheet } from 'react-native';
import { bounds, lines, type RouteMapProps } from './mapTypes';
import { useColors } from './theme';

const STYLE = 'https://tiles.openfreemap.org/styles/';
const round = { 'line-join': 'round', 'line-cap': 'round' } as const;

/** Carte MapLibre, avec les données d'OpenStreetMap servies par OpenFreeMap. */
export function RouteMap({ path, follow, marks = [], covered = { top: 0, bottom: 0 } }: RouteMapProps) {
  const c = useColors();
  const padding = { top: covered.top + 40, right: 40, bottom: covered.bottom + 40, left: 40 };
  const route = useMemo<GeoJSON.Feature>(
    () => ({ type: 'Feature', properties: {}, geometry: { type: 'MultiLineString', coordinates: lines(path) } }),
    [path],
  );
  const points = useMemo<GeoJSON.FeatureCollection>(
    () => ({
      type: 'FeatureCollection',
      features: [...marks, ...(follow ? [{ ...follow, kind: 'me' }] : [])].map((m) => ({
        type: 'Feature',
        properties: { kind: m.kind },
        geometry: { type: 'Point', coordinates: [m.lon, m.lat] },
      })),
    }),
    [marks, follow],
  );

  const gradient: ExpressionSpecification = [
    'interpolate', ['linear'], ['line-progress'],
    0, c.trail[0], 0.33, c.trail[1], 0.66, c.trail[2], 1, c.trail[3],
  ];

  return (
    <Map style={StyleSheet.absoluteFill} mapStyle={STYLE + (c.isDark ? 'dark' : 'liberty')} touchPitch={false} compass={false} logo={false} attribution>
      {follow ? (
        <Camera center={[follow.lon, follow.lat]} zoom={14} padding={padding} duration={900} easing="linear" />
      ) : (
        path.length > 1 && <Camera initialViewState={{ bounds: bounds(path), padding }} />
      )}
      <GeoJSONSource id="route" data={route} lineMetrics>
        <Layer type="line" id="route-glow" layout={round} paint={{ 'line-color': c.trail[1], 'line-width': 22, 'line-blur': 18, 'line-opacity': 0.55 }} />
        <Layer type="line" id="route-line" layout={round} paint={{ 'line-width': 5, 'line-gradient': gradient }} />
      </GeoJSONSource>
      <GeoJSONSource id="points" data={points}>
        <Layer
          type="circle"
          id="points-dot"
          paint={{
            'circle-radius': ['match', ['get', 'kind'], 'me', 10, 7],
            'circle-color': ['match', ['get', 'kind'], 'top', c.trail[0], 'me', c.trail[3], c.ink],
            'circle-stroke-color': c.ground,
            'circle-stroke-width': 3,
          }}
        />
      </GeoJSONSource>
    </Map>
  );
}
