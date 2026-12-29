import { Pressable, StyleSheet, View } from 'react-native';
import { integer, kmValue } from '../domain/format';
import type { Trace } from '../domain/trace';
import { fr } from '../i18n/fr';
import type { PublicStats } from '../social/social';
import { Avatar } from './Avatar';
import { MonthBars } from './MonthBars';
import { Line } from './Rows';
import { T } from './text';
import { useColors } from './theme';

export function ProfileHead({ name, machine, trace, badge }: { name: string; machine: string; trace: Trace; badge?: string }) {
  return (
    <View style={styles.head}>
      <Avatar trace={trace} size={84} />
      <View style={{ flex: 1 }}>
        <T size="title">{name}</T>
        <T soft>{machine}</T>
        {badge && <T size="small" soft>{badge}</T>}
      </View>
    </View>
  );
}

/** « 64 abonnés », suivi de « 51 abonnements ». Sans `onPress`, ce sont de simples nombres. */
export function Counts({ followers, following, onPress }: {
  followers: number; following: number; onPress?: (list: 'abonnes' | 'abonnements') => void;
}) {
  return (
    <View style={styles.counts}>
      {([['abonnes', followers, fr.profile.followers(followers)], ['abonnements', following, fr.profile.following(following)]] as const).map(([list, n, label]) => (
        <Pressable
          key={list}
          accessible
          accessibilityRole={onPress ? 'button' : undefined}
          disabled={!onPress}
          onPress={() => onPress?.(list)}
          style={({ pressed }) => [styles.count, pressed && { opacity: 0.6 }]}
        >
          <T size="number">{integer(n)}</T>
          <T soft>{label}</T>
        </Pressable>
      ))}
    </View>
  );
}

export function PublicFigures({ stats, now }: { stats: PublicStats; now: number }) {
  return (
    <View style={{ gap: 14 }}>
      <MonthBars months={stats.months} now={now} />
      <View>
        <Line label={fr.profile.rides} value={integer(stats.rides)} />
        <Line label={fr.profile.points} value={integer(stats.points)} />
        <Line label={fr.profile.winding} value={`${kmValue(stats.windingM)} km`} last />
      </View>
    </View>
  );
}

export function Section({ title, children }: { title: string; children: React.ReactNode }) {
  const c = useColors();
  return (
    <View style={[styles.section, { borderTopColor: c.line }]}>
      <T strong heading style={styles.sectionTitle}>{title}</T>
      {children}
    </View>
  );
}

const styles = StyleSheet.create({
  head: { flexDirection: 'row', alignItems: 'center', gap: 16 },
  counts: { flexDirection: 'row', flexWrap: 'wrap', columnGap: 28 },
  count: { flexDirection: 'row', alignItems: 'center', gap: 7, minHeight: 44 },
  section: { paddingTop: 20, borderTopWidth: 1 },
  sectionTitle: { fontSize: 20, lineHeight: 26, marginBottom: 4 },
});
