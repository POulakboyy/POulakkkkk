import { useState } from 'react';
import { Animated, Pressable, StyleSheet, View } from 'react-native';
import { T } from './text';
import { font, space, useColors } from './theme';

/** Choix exclusif entre quelques options. */
export function Choice<V extends string>({
  value, options, onChange, label,
}: { value: V; options: { value: V; label: string }[]; onChange: (v: V) => void; label: string }) {
  const c = useColors();
  return (
    <View accessibilityRole="radiogroup" accessibilityLabel={label} style={[styles.choice, { borderColor: c.line, backgroundColor: c.panel }]}>
      {options.map((o) => {
        const on = o.value === value;
        return (
          <Pressable
            key={o.value}
            accessibilityRole="radio"
            accessibilityState={{ checked: on }}
            aria-checked={on}
            onPress={() => onChange(o.value)}
            style={[styles.option, on && { backgroundColor: c.ink }]}
          >
            <T strong size="small" numberOfLines={1} color={on ? c.panel : c.soft}>{o.label}</T>
          </Pressable>
        );
      })}
    </View>
  );
}

/** Bouton dessiné comme un panneau de direction. */
export function SignButton({
  label, onPress, big, busy,
}: { label: string; onPress: () => void; big?: boolean; busy?: boolean }) {
  const c = useColors();
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityState={{ busy }}
      disabled={busy}
      onPress={onPress}
      style={({ pressed }) => [styles.sign, { backgroundColor: pressed || busy ? c.signPressed : c.sign }, big && styles.signBig]}
    >
      <View style={[styles.signInner, { borderColor: c.onSign }, big && styles.signInnerBig]}>
        <T color={c.onSign} style={big ? styles.signTextBig : styles.signText} maxFontSizeMultiplier={1.3}>{label}</T>
      </View>
    </Pressable>
  );
}

export function PlainButton({ label, onPress, danger }: { label: string; onPress: () => void; danger?: boolean }) {
  const c = useColors();
  return (
    <Pressable accessibilityRole="button" onPress={onPress} style={({ pressed }) => [styles.plain, pressed && { opacity: 0.6 }]}>
      <T strong color={danger ? c.danger : c.road}>{label}</T>
    </Pressable>
  );
}

const HOLD_MS = 900;

/** Bouton à maintenir : impossible à déclencher en le frôlant. */
export function HoldButton({ label, holding, onDone }: { label: string; holding: string; onDone: () => void }) {
  const c = useColors();
  const fill = useState(() => new Animated.Value(0))[0];
  const [pressed, setPressed] = useState(false);

  const press = () => {
    setPressed(true);
    Animated.timing(fill, { toValue: 1, duration: HOLD_MS, useNativeDriver: false }).start(({ finished }) => {
      if (finished) onDone();
    });
  };
  const release = () => {
    setPressed(false);
    fill.stopAnimation();
    Animated.timing(fill, { toValue: 0, duration: 150, useNativeDriver: false }).start();
  };

  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={label}
      accessibilityActions={[{ name: 'activate' }]}
      onAccessibilityAction={onDone}
      onPressIn={press}
      onPressOut={release}
      style={[styles.hold, { borderColor: c.ink, backgroundColor: c.panel }]}
    >
      <Animated.View
        style={[styles.fill, { backgroundColor: c.line, width: fill.interpolate({ inputRange: [0, 1], outputRange: ['0%', '100%'] }) }]}
      />
      <T strong maxFontSizeMultiplier={1.3}>{pressed ? holding : label}</T>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  choice: { flexDirection: 'row', borderWidth: 1, borderRadius: 8, padding: 3, gap: 3 },
  option: { flex: 1, minHeight: 44, borderRadius: 6, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 8 },
  sign: { borderRadius: 12, padding: 5 },
  signBig: { borderRadius: 20, padding: 8 },
  signInner: { borderWidth: 2, borderRadius: 8, minHeight: space.tap, justifyContent: 'center', paddingHorizontal: 18 },
  signInnerBig: { borderWidth: 4, borderRadius: 13, minHeight: 190, justifyContent: 'flex-end', paddingHorizontal: 22, paddingBottom: 12 },
  signText: { fontFamily: font.bold, fontSize: 20, lineHeight: 26 },
  signTextBig: { fontFamily: font.bold, fontSize: 46, lineHeight: 56 },
  plain: { minHeight: space.tap, justifyContent: 'center' },
  hold: { minHeight: 76, borderWidth: 2, borderRadius: 12, alignItems: 'center', justifyContent: 'center', overflow: 'hidden' },
  fill: { position: 'absolute', left: 0, top: 0, bottom: 0 },
});
