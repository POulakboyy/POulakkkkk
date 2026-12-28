import { useState } from 'react';
import { StyleSheet, View } from 'react-native';
import Svg, { Circle, Path } from 'react-native-svg';
import { bounds, lines, type RouteMapProps } from './mapTypes';
import { useColors } from './theme';

/** Aperçu navigateur : le tracé seul, sans fond de carte. */
export function RouteMap({ path, follow, marks = [] }: RouteMapProps) {
  const c = useColors();
  const [box, setBox] = useState({ width: 0, height: 0 });
  const recent = follow ? path.slice(-160) : path;
  const [w, s, e, n] = bounds(recent);
  const k = Math.cos((((s + n) / 2) * Math.PI) / 180);
  const scale = Math.min((box.width - 60) / ((e - w) * k || 1e-9), (box.height - 60) / (n - s || 1e-9));
  const xy = (lon: number, lat: number) =>
    [box.width / 2 + (lon - (w + e) / 2) * k * scale, box.height / 2 - (lat - (s + n) / 2) * scale] as const;
  const d = lines(recent).map((l) => 'M' + l.map((p) => xy(...p).map((v) => v.toFixed(1)).join(' ')).join('L')).join('');
  return (
    <View style={[StyleSheet.absoluteFill, { backgroundColor: c.line }]} onLayout={(ev) => setBox(ev.nativeEvent.layout)}>
      {box.width > 0 && recent.length > 1 && (
        <Svg width={box.width} height={box.height}>
          <Path d={d} stroke={c.panel} strokeWidth={9} fill="none" strokeLinejoin="round" strokeLinecap="round" />
          <Path d={d} stroke={c.road} strokeWidth={5} fill="none" strokeLinejoin="round" strokeLinecap="round" />
          {marks.map((m, i) => {
            const [x, y] = xy(m.lon, m.lat);
            return <Circle key={i} cx={x} cy={y} r={7} fill={m.kind === 'top' ? c.mark : c.sign} stroke="#fff" strokeWidth={3} />;
          })}
          {follow && <Circle cx={xy(follow.lon, follow.lat)[0]} cy={xy(follow.lon, follow.lat)[1]} r={10} fill={c.sign} stroke="#fff" strokeWidth={3} />}
        </Svg>
      )}
    </View>
  );
}
