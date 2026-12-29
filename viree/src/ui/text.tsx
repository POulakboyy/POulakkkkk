import { Text, View, type StyleProp, type TextProps, type ViewStyle } from 'react-native';
import { font, useColors } from './theme';

type Size = 'small' | 'body' | 'title' | 'number' | 'figure';

const sizes: Record<Size, { fontSize: number; lineHeight: number; fontFamily: string; letterSpacing?: number }> = {
  small: { fontSize: 14, lineHeight: 20, fontFamily: font.text },
  body: { fontSize: 16, lineHeight: 23, fontFamily: font.text },
  title: { fontSize: 28, lineHeight: 34, fontFamily: font.strong, letterSpacing: -0.6 },
  number: { fontSize: 18, lineHeight: 24, fontFamily: font.trace },
  figure: { fontSize: 28, lineHeight: 34, fontFamily: font.trace },
};

export function T({
  size = 'body', soft, strong, color, style, heading = size === 'title', ...rest
}: TextProps & { size?: Size; soft?: boolean; strong?: boolean; color?: string; heading?: boolean }) {
  const c = useColors();
  return (
    <Text
      accessibilityRole={heading ? 'header' : undefined}
      maxFontSizeMultiplier={size === 'figure' || size === 'title' ? 1.3 : 1.8}
      {...rest}
      style={[sizes[size], { color: color ?? (soft ? c.soft : c.ink) }, strong && { fontFamily: font.strong }, style]}
    />
  );
}

/** Un grand nombre et son unité, alignés sur la même ligne. */
export function Big({ value, unit, size = 72, style }: { value: string; unit: string; size?: number; style?: StyleProp<ViewStyle> }) {
  const c = useColors();
  return (
    <View accessible accessibilityLabel={`${value} ${unit}`} style={[{ flexDirection: 'row', alignItems: 'baseline', gap: size / 9 }, style]}>
      <T
        maxFontSizeMultiplier={1.1}
        numberOfLines={1}
        adjustsFontSizeToFit
        style={{ fontFamily: font.trace, fontSize: size, lineHeight: size * 1.05, flexShrink: 1, marginLeft: -size * 0.05 }}
      >
        {value}
      </T>
      <T maxFontSizeMultiplier={1.1} color={c.soft} style={{ fontSize: Math.max(17, size * 0.26), lineHeight: size * 0.4 }}>{unit}</T>
    </View>
  );
}
