import { GlassView, isLiquidGlassAvailable } from 'expo-glass-effect';
import { StyleSheet, View } from 'react-native';
import type { GlassProps } from './glassTypes';
import { Rim } from './Rim';
import { useColors } from './theme';

const real = isLiquidGlassAvailable();

/**
 * Verre liquide d'Apple quand l'iPhone l'a. Ailleurs, un verre fumé avec le même reflet sur la tranche :
 * il ne floute pas ce qui passe derrière, donc il est presque opaque là où du texte défile.
 */
export function Glass({ radius = 28, strong, interactive, style, children, ...rest }: GlassProps) {
  const c = useColors();
  const shape = { borderRadius: radius, overflow: 'hidden' as const };
  if (real) {
    return (
      <GlassView
        glassEffectStyle={strong ? 'regular' : 'clear'}
        tintColor={strong ? c.glassTint : c.glass}
        isInteractive={interactive}
        style={[shape, style]}
        {...rest}
      >
        {children}
      </GlassView>
    );
  }
  return (
    <View style={[shape, { backgroundColor: strong ? c.glassStrong : c.glass }, style]} {...rest}>
      <View pointerEvents="none" style={[StyleSheet.absoluteFill, styles.sheen, { opacity: c.isDark ? 0.5 : 1 }]} />
      {children}
      <Rim radius={radius} />
    </View>
  );
}

const styles = StyleSheet.create({
  sheen: { experimental_backgroundImage: 'linear-gradient(165deg, #FFFFFF26, #FFFFFF05 42%, #FFFFFF00 60%, #FFFFFF14)' },
});
