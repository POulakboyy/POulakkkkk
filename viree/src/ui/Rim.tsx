import { useId, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import Svg, { Defs, LinearGradient, Rect, Stop } from 'react-native-svg';
import { useColors } from './theme';

/** Le reflet qui court sur la tranche du verre : vif en haut à gauche, faible au milieu, repris en bas. */
export function Rim({ radius }: { radius: number }) {
  const c = useColors();
  const id = useId().replace(/[^a-zA-Z0-9]/g, '');
  const [box, setBox] = useState({ width: 0, height: 0 });
  const r = Math.min(radius, box.height / 2);
  return (
    <View pointerEvents="none" style={StyleSheet.absoluteFill} onLayout={(e) => setBox(e.nativeEvent.layout)}>
      {box.width > 0 && (
        <Svg width={box.width} height={box.height}>
          <Defs>
            <LinearGradient id={id} x1="0" y1="0" x2="1" y2="1">
              {c.rim.map((color, i) => <Stop key={i} offset={i / (c.rim.length - 1)} stopColor={color.slice(0, 7)} stopOpacity={parseInt(color.slice(7) || 'ff', 16) / 255} />)}
            </LinearGradient>
          </Defs>
          <Rect x={0.75} y={0.75} width={box.width - 1.5} height={box.height - 1.5} rx={r - 0.75} fill="none" stroke={`url(#${id})`} strokeWidth={1.5} />
        </Svg>
      )}
    </View>
  );
}
