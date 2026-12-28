import { useId, useState } from 'react';
import { Animated, StyleSheet, View } from 'react-native';
import Svg, { Defs, LinearGradient, Path, Stop } from 'react-native-svg';
import { useColors } from './theme';

const Line = Animated.createAnimatedComponent(Path);

/**
 * Une lumière qui fait le tour du bouton. `progress` va de 0 (éteint) à 1 (tour complet),
 * en partant du haut, dans le sens des aiguilles d'une montre.
 */
export function LightRim({ progress, radius, line = 3 }: { progress: Animated.Value; radius: number; line?: number }) {
  const c = useColors();
  const id = useId().replace(/[^a-zA-Z0-9]/g, '');
  const [{ width: w, height: h }, setBox] = useState({ width: 0, height: 0 });
  const i = line / 2 + 0.5;
  const r = Math.min(radius, h / 2) - i;
  const length = 2 * (w - 2 * i - 2 * r) + 2 * (h - 2 * i - 2 * r) + 2 * Math.PI * r;
  const arc = (x: number, y: number) => `A${r} ${r} 0 0 1 ${x} ${y}`;
  const d = [
    `M${w / 2} ${i}H${w - i - r}`, arc(w - i, i + r), `V${h - i - r}`, arc(w - i - r, h - i),
    `H${i + r}`, arc(i, h - i - r), `V${i + r}`, arc(i + r, i), `H${w / 2}`,
  ].join('');
  const offset = progress.interpolate({ inputRange: [0, 1], outputRange: [length + 1, 0] });
  const lit = progress.interpolate({ inputRange: [0, 0.01], outputRange: [0, 1], extrapolate: 'clamp' });
  return (
    <View pointerEvents="none" style={StyleSheet.absoluteFill} onLayout={(e) => setBox(e.nativeEvent.layout)}>
      {w > 0 && (
        <Svg width={w} height={h}>
          <Defs>
            <LinearGradient id={id} x1="1" y1="0" x2="0" y2="1">
              {c.trail.map((color, k) => <Stop key={color} offset={k / (c.trail.length - 1)} stopColor={color} />)}
            </LinearGradient>
          </Defs>
          {[[line * 4, 0.16], [line * 2, 0.24], [line, 1]].map(([width, o]) => (
            <Line
              key={width}
              d={d}
              fill="none"
              stroke={`url(#${id})`}
              strokeWidth={width}
              strokeOpacity={o === 1 ? lit : Animated.multiply(lit, o)}
              strokeDasharray={[length, length + 2]}
              strokeDashoffset={offset}
            />
          ))}
        </Svg>
      )}
    </View>
  );
}
