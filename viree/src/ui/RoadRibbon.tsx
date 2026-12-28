import { useState } from 'react';
import { StyleSheet, View } from 'react-native';
import Svg, { Path, Rect, Text as SvgText } from 'react-native-svg';
import type { RideSummary } from '../domain/types';
import { fr } from '../i18n/fr';
import { T } from './text';
import { font, useColors } from './theme';

const H = 74;
const MID = 46;
const WAVE = 22; // longueur d'une ondulation, en points
const AMP = 8;

/**
 * Le trajet déroulé de gauche à droite. La ligne ondule là où la route est sinueuse,
 * et change de couleur là où elle n'avait jamais été faite.
 */
export function RoadRibbon({ ride }: { ride: RideSummary }) {
  const c = useColors();
  const [w, setW] = useState(0);
  const pad = 8;
  const x = (m: number) => pad + (m / Math.max(1, ride.distanceM)) * (w - 2 * pad);

  const segments = ride.ranges.map((r) => {
    const from = x(r.fromM);
    const to = x(r.toM);
    let d = `M${from.toFixed(1)} ${MID}`;
    if (r.isWinding) {
      // Assez d'ondulations entières pour finir sur la ligne et se raccorder à la suite.
      const waves = Math.max(1, Math.round((to - from) / WAVE));
      for (let i = 1, n = waves * 10; i <= n; i++) {
        const px = from + ((to - from) * i) / n;
        d += `L${px.toFixed(1)} ${(MID - Math.sin((i / 10) * 2 * Math.PI) * AMP).toFixed(1)}`;
      }
    } else {
      d += `L${to.toFixed(1)} ${MID}`;
    }
    return <Path key={r.fromM} d={d} stroke={r.isNew ? c.fresh : c.road} strokeWidth={5} strokeLinecap="round" strokeLinejoin="round" fill="none" />;
  });

  const topM = ride.top ? distanceAt(ride, ride.top.t) : null;
  return (
    <View>
      <View onLayout={(e) => setW(e.nativeEvent.layout.width)} style={{ height: H }} accessible accessibilityLabel={fr.trip.road}>
        {w > 0 && (
          <Svg width={w} height={H}>
            {segments}
            {ride.stops.map((s) => (
              <StopMark key={s.from} x={x(s.d)} fill={c.sign} text={c.onSign} edge={c.panel} />
            ))}
            {topM !== null && <Path d={`M${x(topM) - 8} 8h16l-8 13z`} fill={c.mark} />}
          </Svg>
        )}
      </View>
      <View style={styles.legend}>
        {ride.newRoadM > 0 && <Key color={c.fresh} label={fr.trip.legendNew} />}
        {ride.newRoadM < ride.distanceM * 0.98 && <Key color={c.road} label={fr.trip.legendKnown} />}
        {ride.windingM > 0 && <Key wave color={c.soft} label={fr.trip.legendWinding} />}
        {ride.stops.length > 0 && (
          <View style={styles.key}>
            <Svg width={18} height={18}><StopMark x={9} y={0} fill={c.sign} text={c.onSign} edge={c.panel} /></Svg>
            <T size="small" soft>{fr.trip.legendStop}</T>
          </View>
        )}
        {topM !== null && (
          <View style={styles.key}>
            <Svg width={16} height={13}><Path d="M0 0h16l-8 13z" fill={c.mark} /></Svg>
            <T size="small" soft>{fr.trip.legendTop}</T>
          </View>
        )}
      </View>
    </View>
  );
}

function StopMark({ x, y = MID - 9, fill, text, edge }: { x: number; y?: number; fill: string; text: string; edge: string }) {
  return (
    <>
      <Rect x={x - 9} y={y} width={18} height={18} rx={3} fill={fill} stroke={edge} strokeWidth={y ? 2 : 0} />
      <SvgText x={x} y={y + 13.5} fontSize={13} fontFamily={font.bold} fill={text} textAnchor="middle">P</SvgText>
    </>
  );
}

function Key({ color, label, wave }: { color: string; label: string; wave?: boolean }) {
  return (
    <View style={styles.key}>
      <Svg width={24} height={14}>
        <Path d={wave ? 'M2 7q5 -9 10 0t10 0' : 'M2 7h20'} stroke={color} strokeWidth={4} strokeLinecap="round" fill="none" />
      </Svg>
      <T size="small" soft>{label}</T>
    </View>
  );
}

/** Distance parcourue à l'instant `t`, d'après le tracé. */
export function distanceAt(ride: RideSummary, t: number): number {
  const i = ride.path.findIndex((p) => p.t >= t);
  if (i <= 0) return i === 0 ? 0 : ride.distanceM;
  const [a, b] = [ride.path[i - 1], ride.path[i]];
  return a.d + ((b.d - a.d) * (t - a.t)) / Math.max(1, b.t - a.t);
}

const styles = StyleSheet.create({
  legend: { flexDirection: 'row', flexWrap: 'wrap', columnGap: 14, rowGap: 4 },
  key: { flexDirection: 'row', alignItems: 'center', gap: 5 },
});
