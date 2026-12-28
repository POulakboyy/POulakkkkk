import { View } from 'react-native';
import type { GlassProps } from './glassTypes';
import { useColors } from './theme';

export function Glass({ radius = 24, interactive: _, style, children, ...rest }: GlassProps) {
  const c = useColors();
  return <View style={[{ borderRadius: radius, overflow: 'hidden', backgroundColor: c.glass, borderWidth: 1, borderColor: c.line }, style]} {...rest}>{children}</View>;
}
