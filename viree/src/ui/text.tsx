import { useId, useState } from 'react';
import { Text, View, type TextProps } from 'react-native';
import Svg, { Defs, LinearGradient, Stop, Text as SvgText } from 'react-native-svg';
import { font, useColors } from './theme';

type Size = 'small' | 'body' | 'label' | 'title' | 'figure' | 'huge';

const sizes: Record<Size, { fontSize: number; lineHeight: number; fontFamily: string }> = {
  small: { fontSize: 15, lineHeight: 21, fontFamily: font.text },
  body: { fontSize: 17, lineHeight: 25, fontFamily: font.text },
  label: { fontSize: 19, lineHeight: 25, fontFamily: font.trace },
  title: { fontSize: 30, lineHeight: 36, fontFamily: font.trace },
  figure: { fontSize: 32, lineHeight: 38, fontFamily: font.trace },
  huge: { fontSize: 108, lineHeight: 112, fontFamily: font.trace },
};

export function T({
  size = 'body', soft, strong, color, style, ...rest
}: TextProps & { size?: Size; soft?: boolean; strong?: boolean; color?: string }) {
  const c = useColors();
  return (
    <Text
      maxFontSizeMultiplier={size === 'huge' ? 1 : size === 'figure' || size === 'title' ? 1.3 : 1.8}
      {...rest}
      style={[
        sizes[size],
        { color: color ?? (soft ? c.soft : c.ink) },
        strong && { fontFamily: font.textStrong },
        style,
      ]}
    />
  );
}

/** Largeur des signes qui ne font pas 620 millièmes du corps, dans chaque police. */
const PHARES: Record<string, number> = { '1': 485, ',': 350, '\u00a0': 240 };
const TRACE: Record<string, number> = { '1': 330, ',': 198, '\u00a0': 230 };
const width = (s: string, of: Record<string, number>) => [...s].reduce((w, ch) => w + (of[ch] ?? 620), 0) / 1000;

/**
 * Un nombre écrit en traînée de phares, aussi grand que la place le permet.
 * `solid` : chiffres pleins, pour les lire d'un coup d'œil en roulant.
 */
export function TrailNumber({ value, unit, max = 132, solid }: { value: string; unit: string; max?: number; solid?: boolean }) {
  const c = useColors();
  const id = useId().replace(/[^a-zA-Z0-9]/g, '');
  const [room, setRoom] = useState(0);
  const unitW = unit.length * 17 + 14;
  const em = width(value, solid ? TRACE : PHARES);
  const size = Math.min(max, (room - unitW - 8) / em);
  const w = em * size + size * 0.08;
  // Aligne le premier chiffre sur le texte autour : le « 1 » commence plus loin que les autres.
  const inset = size * (value[0] === '1' && !solid ? 0.19 : 0.075);
  return (
    <View
      accessible
      accessibilityLabel={`${value} ${unit}`}
      onLayout={(e) => setRoom(e.nativeEvent.layout.width)}
      style={{ height: max * 0.86, flexDirection: 'row', alignItems: 'flex-end' }}
    >
      {room > 0 && (
        <>
          <Svg width={w} height={size * 0.86} style={{ marginLeft: -inset }}>
            <Defs>
              <LinearGradient id={id} x1="0" y1="0" x2={w} y2="0" gradientUnits="userSpaceOnUse">
                {c.digits.map((color, i) => <Stop key={color} offset={i / (c.digits.length - 1)} stopColor={color} />)}
              </LinearGradient>
            </Defs>
            <SvgText x={size * 0.03} y={size * 0.72} fontFamily={solid ? font.trace : font.phares} fontSize={size} fill={`url(#${id})`}>{value}</SvgText>
          </Svg>
          <T size="title" soft maxFontSizeMultiplier={1} style={{ marginBottom: size * 0.14 - 9, marginLeft: 4 }}>{unit}</T>
        </>
      )}
    </View>
  );
}
