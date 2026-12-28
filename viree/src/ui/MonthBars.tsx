import { useState } from 'react';
import { Pressable, StyleSheet, View } from 'react-native';
import { capital, integer, km, monthName } from '../domain/format';
import { fr } from '../i18n/fr';
import { Big, T } from './text';
import { useColors } from './theme';

const H = 96;

/** Km des 12 derniers mois. Toucher un mois affiche sa distance à la place du total. */
export function MonthBars({ months, now }: { months: number[]; now: number }) {
  const c = useColors();
  const [picked, setPicked] = useState<number | null>(null);
  const max = Math.max(...months, 1);
  const names = months.map((_, i) => {
    const d = new Date(now);
    return monthName(new Date(d.getFullYear(), d.getMonth() - 11 + i, 1).getTime());
  });
  const shown = picked === null ? months.reduce((a, b) => a + b, 0) : months[picked];

  return (
    <View>
      <Big size={60} value={integer(shown / 1000)} unit="km" />
      <T soft accessibilityLiveRegion="polite">{picked === null ? fr.profile.year : capital(names[picked])}</T>
      <View style={styles.bars}>
        {months.map((m, i) => {
          const on = picked === i;
          return (
            <Pressable
              key={names[i]}
              accessibilityRole="button"
              accessibilityState={{ selected: on }}
              accessibilityLabel={`${names[i]}, ${km(m)}`}
              onPress={() => setPicked(on ? null : i)}
              style={styles.month}
            >
              <View style={[styles.bar, { height: m > 0 ? Math.max(4, (m / max) * H) : 2, backgroundColor: m === 0 ? c.line : picked === null || on ? c.accent : c.known }]} />
              <T size="small" maxFontSizeMultiplier={1.1} color={on ? c.ink : c.soft} style={styles.initial}>{names[i][0].toUpperCase()}</T>
            </Pressable>
          );
        })}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  bars: { flexDirection: 'row', marginTop: 18, marginHorizontal: -6 },
  month: { flex: 1, height: H + 26, alignItems: 'center', justifyContent: 'flex-end' },
  bar: { width: 12, borderTopLeftRadius: 4, borderTopRightRadius: 4 },
  initial: { marginTop: 5 },
});
