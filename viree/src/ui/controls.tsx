import * as Haptics from 'expo-haptics';
import { useRef, useState, type ReactNode } from 'react';
import { Animated, Easing, Pressable, StyleSheet, View } from 'react-native';
import { confirm } from './confirm';
import { Glass } from './Glass';
import { T } from './text';
import { radius, space, useColors } from './theme';

const buzz = () => void Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success).catch(() => {});

/** Choix exclusif entre quelques options. */
export function Choice<V extends string>({
  value, options, onChange, label,
}: { value: V; options: { value: V; label: string }[]; onChange: (v: V) => void; label: string }) {
  const c = useColors();
  return (
    <View accessibilityRole="radiogroup" accessibilityLabel={label} style={[styles.choice, { backgroundColor: c.line }]}>
      {options.map((o) => {
        const on = o.value === value;
        return (
          <Pressable
            key={o.value}
            accessibilityRole="radio"
            accessibilityState={{ checked: on }}
            aria-checked={on}
            hitSlop={{ top: 6, bottom: 6 }}
            onPress={() => onChange(o.value)}
            style={[styles.option, on && { backgroundColor: c.isDark ? c.known : c.surface }]}
          >
            <T size="small" strong numberOfLines={1} maxFontSizeMultiplier={1.3} color={on ? c.ink : c.soft}>{o.label}</T>
          </Pressable>
        );
      })}
    </View>
  );
}

/** Bouton plein. `quiet` pour une action secondaire. */
export function Button({ label, onPress, busy, big, quiet, compact }: {
  label: string; onPress: () => void; busy?: boolean; big?: boolean; quiet?: boolean; compact?: boolean;
}) {
  const c = useColors();
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityState={{ busy }}
      disabled={busy}
      onPress={() => {
        if (big) buzz();
        onPress();
      }}
      style={({ pressed }) => [
        styles.button, big && styles.big, compact && styles.compact,
        { backgroundColor: quiet ? c.line : c.ink, opacity: busy ? 0.6 : pressed ? 0.8 : 1 },
      ]}
    >
      <T strong maxFontSizeMultiplier={1.3} color={quiet ? c.ink : c.ground} style={big && styles.bigText}>{label}</T>
    </Pressable>
  );
}

export function PlainButton({ label, onPress, danger }: { label: string; onPress: () => void; danger?: boolean }) {
  const c = useColors();
  return (
    <Pressable accessibilityRole="button" onPress={onPress} style={({ pressed }) => [styles.plain, pressed && { opacity: 0.6 }]}>
      <T strong color={danger ? c.danger : c.accent}>{label}</T>
    </Pressable>
  );
}

/** Petit bouton rond, posé sur la carte. */
export function RoundButton({ label, onPress, children }: { label: string; onPress: () => void; children: ReactNode }) {
  return (
    <Pressable accessibilityRole="button" accessibilityLabel={label} hitSlop={6} onPress={onPress} style={({ pressed }) => pressed && { opacity: 0.7 }}>
      <Glass interactive radius={23} style={styles.round}>{children}</Glass>
    </Pressable>
  );
}

const HOLD_MS = 900;

/**
 * Bouton à maintenir : un trait le traverse, impossible à déclencher en le frôlant. Un lecteur d'écran
 * ne sait pas maintenir : il pose la question `ask` à la place.
 */
export function HoldButton({ label, holding, ask, onDone }: {
  label: string; holding: string; ask: { title: string; body: string; yes: string }; onDone: () => void;
}) {
  const c = useColors();
  const [fill] = useState(() => new Animated.Value(0));
  const [pressed, setPressed] = useState(false);
  const done = useRef(false);

  const press = () => {
    done.current = false;
    setPressed(true);
    Animated.timing(fill, { toValue: 1, duration: HOLD_MS, easing: Easing.linear, useNativeDriver: false }).start(({ finished }) => {
      if (!finished || done.current) return;
      done.current = true;
      buzz();
      onDone();
    });
  };
  const release = () => {
    setPressed(false);
    if (done.current) return;
    fill.stopAnimation();
    Animated.timing(fill, { toValue: 0, duration: 180, useNativeDriver: false }).start();
  };

  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={ask.yes}
      accessibilityActions={[{ name: 'activate' }]}
      onAccessibilityAction={() => confirm(ask, onDone)}
      onPressIn={press}
      onPressOut={release}
      style={[styles.button, styles.hold, { backgroundColor: c.line }]}
    >
      <Animated.View style={[styles.fill, { backgroundColor: c.accent, width: fill.interpolate({ inputRange: [0, 1], outputRange: ['0%', '100%'] }) }]} />
      <T strong maxFontSizeMultiplier={1.3}>{pressed ? holding : label}</T>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  choice: { flexDirection: 'row', borderRadius: radius.control, padding: 3 },
  option: { flex: 1, minHeight: 38, borderRadius: radius.control - 3, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 10 },
  button: { minHeight: 48, borderRadius: radius.control, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 20 },
  big: { minHeight: 68, borderRadius: radius.block },
  compact: { minHeight: 44, minWidth: 96, paddingHorizontal: 14 },
  bigText: { fontSize: 20, lineHeight: 26 },
  plain: { minHeight: space.tap, justifyContent: 'center' },
  round: { width: 46, height: 46, alignItems: 'center', justifyContent: 'center' },
  hold: { minHeight: 68, borderRadius: radius.block, overflow: 'hidden' },
  fill: { position: 'absolute', left: 0, bottom: 0, height: 6 },
});
