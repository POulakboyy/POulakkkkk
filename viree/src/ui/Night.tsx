import { useId } from 'react';
import { StyleSheet, useWindowDimensions, View } from 'react-native';
import Svg, { Circle, Defs, RadialGradient, Stop } from 'react-native-svg';
import { useColors } from './theme';

/** Le fond : des lumières au loin, floues, que le verre peut attraper. */
export function Night() {
  const c = useColors();
  const { width: w, height: h } = useWindowDimensions();
  const id = useId().replace(/[^a-zA-Z0-9]/g, '');
  const halos = [
    { x: w * 0.02, y: h * 0.86, r: w * 0.85 },
    { x: w * 0.98, y: h * 0.98, r: w * 0.75 },
    { x: w * 0.95, y: h * 0.02, r: w * 0.8 },
  ];
  return (
    <View pointerEvents="none" style={[StyleSheet.absoluteFill, { backgroundColor: c.ground }]}>
      <Svg width={w} height={h}>
        <Defs>
          {halos.map((_, i) => (
            <RadialGradient key={i} id={`${id}-nuit-${i}`}>
              <Stop offset={0} stopColor={c.halo[i]} stopOpacity={c.haloOpacity} />
              <Stop offset={0.5} stopColor={c.halo[i]} stopOpacity={c.haloOpacity * 0.35} />
              <Stop offset={1} stopColor={c.halo[i]} stopOpacity={0} />
            </RadialGradient>
          ))}
        </Defs>
        {halos.map((o, i) => <Circle key={i} cx={o.x} cy={o.y} r={o.r} fill={`url(#${id}-nuit-${i})`} />)}
      </Svg>
    </View>
  );
}
