import { Text, type TextProps } from 'react-native';
import { font, useColors } from './theme';

type Size = 'body' | 'small' | 'title' | 'figure' | 'huge';

const sizes: Record<Size, { fontSize: number; lineHeight: number; fontFamily: string }> = {
  small: { fontSize: 15, lineHeight: 21, fontFamily: font.regular },
  body: { fontSize: 18, lineHeight: 26, fontFamily: font.regular },
  title: { fontSize: 24, lineHeight: 30, fontFamily: font.bold },
  figure: { fontSize: 32, lineHeight: 38, fontFamily: font.bold },
  huge: { fontSize: 104, lineHeight: 112, fontFamily: font.heavy },
};

export function T({
  size = 'body', soft, strong, color, style, ...rest
}: TextProps & { size?: Size; soft?: boolean; strong?: boolean; color?: string }) {
  const c = useColors();
  return (
    <Text
      maxFontSizeMultiplier={size === 'huge' ? 1 : size === 'figure' ? 1.3 : 1.8}
      {...rest}
      style={[
        sizes[size],
        { color: color ?? (soft ? c.soft : c.ink), fontVariant: ['tabular-nums'] },
        strong && { fontFamily: font.semi },
        style,
      ]}
    />
  );
}
