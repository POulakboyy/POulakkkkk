import { Camera, GeoJSONSource, Layer, Map } from '@maplibre/maplibre-react-native';
import { useMemo } from 'react';
import { StyleSheet } from 'react-native';
import { bounds, lines, type RouteMapProps } from './mapTypes';
import { useColors } from './theme';

const STYLE = 'https://tiles.openfreemap.org/styles/';
const padding = { top: 40, right: 40, bottom: 40, left: 40 };

/** Carte MapLibre, avec les données d'OpenStreetMap servies par OpenFreeMap. */
export function RouteMap({ path, follow, marks = [] }: RouteMapProps) {
  const c = useColors();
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

  return (
    <Map style={StyleSheet.absoluteFill} mapStyle={STYLE + (c.isDark ? 'dark' : 'liberty')} touchPitch={false} compass={false} logo={false} attribution>
      {follow ? (
        <Camera center={[follow.lon, follow.lat]} zoom={14} duration={900} easing="linear" />
      ) : (
        path.length > 1 && <Camera initialViewState={{ bounds: bounds(path), padding }} />
      )}
      <GeoJSONSource id="route" data={route}>
        <Layer type="line" id="route-edge" layout={{ 'line-join': 'round', 'line-cap': 'round' }} paint={{ 'line-color': c.panel, 'line-width': 9 }} />
        <Layer type="line" id="route-line" layout={{ 'line-join': 'round', 'line-cap': 'round' }} paint={{ 'line-color': c.road, 'line-width': 5 }} />
      </GeoJSONSource>
      <GeoJSONSource id="points" data={points}>
        <Layer
          type="circle"
          id="points-dot"
          paint={{
            'circle-radius': ['match', ['get', 'kind'], 'me', 10, 7],
            'circle-color': ['match', ['get', 'kind'], 'top', c.mark, c.sign],
            'circle-stroke-color': '#FFFFFF',
            'circle-stroke-width': 3,
          }}
        />
      </GeoJSONSource>
    </Map>
  );
}
