import { useMemo, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import Svg, { Path } from 'react-native-svg';
import { traceOf } from '../domain/trace';
import type { RouteMapProps } from './mapTypes';
import { Night } from './Night';
import { useColors } from './theme';
import { Trail } from './Trail';

/** Aperçu navigateur : le tracé seul, sur une fausse trame de rues. */
export function RouteMap({ path, follow, covered = { top: 0, bottom: 0 } }: RouteMapProps) {
  const c = useColors();
  const [box, setBox] = useState({ width: 0, height: 0 });
  const trace = useMemo(() => traceOf(follow ? path.slice(-160) : path, 160), [path, follow]);
  return (
    <View style={StyleSheet.absoluteFill} onLayout={(e) => setBox(e.nativeEvent.layout)}>
      <Night />
      <Svg style={StyleSheet.absoluteFill} width={box.width} height={box.height}>
        <Path d={streets(box.width, box.height)} stroke={c.line} strokeWidth={2} fill="none" />
      </Svg>
      <View style={{ marginTop: covered.top }}>
        <Trail glow trace={trace} width={box.width} height={box.height - covered.top - covered.bottom} line={5} pad={40} />
      </View>
    </View>
  );
}

function streets(w: number, h: number): string {
  let d = '';
  for (let i = -3; i < 12; i++) {
    d += `M${i * 74} 0q${30 + i * 4} ${h / 2} ${90 - i * 9} ${h}M0 ${i * 92}q${w / 2} ${20 + i * 11} ${w} ${-30 + i * 13}`;
  }
  return d;
}
