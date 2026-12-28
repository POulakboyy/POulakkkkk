import * as Haptics from 'expo-haptics';
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { Animated, Easing, Pressable, StyleSheet, View } from 'react-native';
import { Glass } from './Glass';
import { LightRim } from './LightRim';
import { T } from './text';
import { space, useColors } from './theme';
import { useReducedMotion } from './useReducedMotion';

const buzz = () => void Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success).catch(() => {});

/** Choix exclusif entre quelques options. La pastille glisse vers l'option choisie. */
export function Choice<V extends string>({
  value, options, onChange, label,
}: { value: V; options: { value: V; label: string }[]; onChange: (v: V) => void; label: string }) {
  const c = useColors();
  const reduced = useReducedMotion();
  const index = options.findIndex((o) => o.value === value);
  const [at] = useState(() => new Animated.Value(index));
  const [width, setWidth] = useState(0);
  const step = (width - 8) / options.length;

  useEffect(() => {
    if (reduced) at.setValue(index);
    else Animated.spring(at, { toValue: index, useNativeDriver: false, speed: 22, bounciness: 5 }).start();
  }, [at, index, reduced]);

  return (
    <Glass radius={26} accessibilityRole="radiogroup" accessibilityLabel={label}>
      <View style={styles.choice} onLayout={(e) => setWidth(e.nativeEvent.layout.width)}>
        {width > 0 && (
          <Animated.View style={[styles.thumb, { width: step, backgroundColor: c.ink, transform: [{ translateX: Animated.multiply(at, step) }] }]} />
        )}
        {options.map((o) => {
          const on = o.value === value;
          return (
            <Pressable
              key={o.value}
              accessibilityRole="radio"
              accessibilityState={{ checked: on }}
              aria-checked={on}
              onPress={() => onChange(o.value)}
              style={styles.option}
            >
              <T size="label" numberOfLines={1} adjustsFontSizeToFit maxFontSizeMultiplier={1.2} color={on ? c.ground : c.ink} style={styles.optionText}>
                {o.label}
              </T>
            </Pressable>
          );
        })}
      </View>
    </Glass>
  );
}

/** Bouton principal : du verre, et la lumière en fait le tour. Elle tourne tant que le GPS cherche. */
export function LightButton({ label, onPress, busy, big }: { label: string; onPress: () => void; busy?: boolean; big?: boolean }) {
  const reduced = useReducedMotion();
  const [lap] = useState(() => new Animated.Value(0));
  const [scale] = useState(() => new Animated.Value(1));
  const press = (to: number) => Animated.spring(scale, { toValue: to, useNativeDriver: false, speed: 40, bounciness: 6 }).start();

  useEffect(() => {
    if (reduced) {
      lap.setValue(1);
      return;
    }
    lap.setValue(0);
    const once = Animated.timing(lap, { toValue: 1, duration: busy ? 900 : 1400, easing: Easing.inOut(Easing.cubic), useNativeDriver: false });
    const run = busy ? Animated.loop(once) : once;
    run.start();
    return () => run.stop();
  }, [busy, lap, reduced]);

  return (
    <Animated.View style={{ transform: [{ scale }] }}>
      <Pressable
        accessibilityRole="button"
        accessibilityState={{ busy }}
        disabled={busy}
        onPressIn={() => press(0.97)}
        onPressOut={() => press(1)}
        onPress={() => {
          buzz();
          onPress();
        }}
      >
        <Glass radius={big ? 46 : 30} interactive style={[styles.light, big && styles.lightBig]}>
          <T size={big ? 'title' : 'label'} maxFontSizeMultiplier={1.2} style={big && styles.lightText}>{label}</T>
          <LightRim progress={lap} radius={big ? 46 : 30} />
        </Glass>
      </Pressable>
    </Animated.View>
  );
}

export function PlainButton({ label, onPress, danger }: { label: string; onPress: () => void; danger?: boolean }) {
  const c = useColors();
  return (
    <Pressable accessibilityRole="button" onPress={onPress} style={({ pressed }) => [styles.plain, pressed && { opacity: 0.6 }]}>
      <T strong color={danger ? c.danger : c.light}>{label}</T>
    </Pressable>
  );
}

/** Petit bouton rond en verre, posé sur la carte. */
export function RoundButton({ label, onPress, children }: { label: string; onPress: () => void; children: ReactNode }) {
  return (
    <Pressable accessibilityRole="button" accessibilityLabel={label} hitSlop={6} onPress={onPress} style={({ pressed }) => pressed && { transform: [{ scale: 0.94 }] }}>
      <Glass strong interactive radius={26} style={styles.round}>{children}</Glass>
    </Pressable>
  );
}

const HOLD_MS = 900;

/** Bouton à maintenir : la lumière fait le tour, et le trajet se termine quand elle est revenue. */
export function HoldButton({ label, holding, onDone }: { label: string; holding: string; onDone: () => void }) {
  const [lap] = useState(() => new Animated.Value(0));
  const [pressed, setPressed] = useState(false);
  const done = useRef(false);

  const press = () => {
    done.current = false;
    setPressed(true);
    Animated.timing(lap, { toValue: 1, duration: HOLD_MS, easing: Easing.linear, useNativeDriver: false }).start(({ finished }) => {
      if (!finished || done.current) return;
      done.current = true;
      buzz();
      onDone();
    });
  };
  const release = () => {
    setPressed(false);
    if (done.current) return;
    lap.stopAnimation();
    Animated.timing(lap, { toValue: 0, duration: 220, useNativeDriver: false }).start();
  };

  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={label}
      accessibilityActions={[{ name: 'activate' }]}
      onAccessibilityAction={onDone}
      onPressIn={press}
      onPressOut={release}
    >
      <Glass radius={38} style={styles.hold}>
        <T size="label" maxFontSizeMultiplier={1.3}>{pressed ? holding : label}</T>
        <LightRim progress={lap} radius={38} line={4} />
      </Glass>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  choice: { flexDirection: 'row', padding: 4 },
  thumb: { position: 'absolute', left: 4, top: 4, bottom: 4, borderRadius: 22 },
  option: { flex: 1, minHeight: 44, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 6 },
  optionText: { fontSize: 17, lineHeight: 22 },
  light: { minHeight: 60, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 24 },
  lightBig: { minHeight: 92 },
  lightText: { fontSize: 34, lineHeight: 42 },
  plain: { minHeight: space.tap, justifyContent: 'center' },
  round: { width: 52, height: 52, alignItems: 'center', justifyContent: 'center' },
  hold: { minHeight: 76, alignItems: 'center', justifyContent: 'center' },
});
