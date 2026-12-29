import { GlassView, isLiquidGlassAvailable } from 'expo-glass-effect';
import { View } from 'react-native';
import type { GlassProps } from './glassTypes';
import { useColors } from './theme';

const real = isLiquidGlassAvailable();

/**
 * Pour ce qui flotte au-dessus d'une carte ou d'une liste, et rien d'autre. Liquid Glass d'Apple
 * quand l'iPhone l'a, sinon une surface presque opaque : Android ne floute pas ce qui passe derrière.
 */
export function Glass({ radius = 24, interactive, style, children, ...rest }: GlassProps) {
  const c = useColors();
  const shape = { borderRadius: radius, overflow: 'hidden' as const };
  if (real) {
    return <GlassView glassEffectStyle="regular" isInteractive={interactive} style={[shape, style]} {...rest}>{children}</GlassView>;
  }
  return <View style={[shape, { backgroundColor: c.glass, borderWidth: 1, borderColor: c.line }, style]} {...rest}>{children}</View>;
}
