import { router, useFocusEffect } from 'expo-router';
import { useCallback, useMemo, useState } from 'react';
import { SectionList, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { capital, day, duration, km, kmh, kmValue, monthOf, plural } from '../domain/format';
import { computeStats, type Period } from '../domain/stats';
import type { Vehicle } from '../domain/types';
import { fr } from '../i18n/fr';
import { store } from '../services';
import type { RideRow } from '../storage/store';
import { Choice } from '../ui/controls';
import { PageTitle, RideLine, Rule } from '../ui/Rows';
import { Big, T } from '../ui/text';
import { space, useColors } from '../ui/theme';

type Who = Vehicle | 'tous';
const periods = (['month', 'year', 'all'] as const).map((value) => ({ value, label: fr.trips.period[value] }));
const whos: { value: Who; label: string }[] = [
  { value: 'tous', label: fr.trips.allVehicles },
  { value: 'moto', label: fr.vehicle.moto },
  { value: 'voiture', label: fr.vehicle.voiture },
];

/** Les trajets rangés par mois, avec le bilan de chaque mois. */
function byMonth(rows: RideRow[], now: number) {
  const months: { title: string; data: RideRow[] }[] = [];
  for (const r of rows) {
    const title = capital(monthOf(r.startedAt));
    if (months[months.length - 1]?.title !== title) months.push({ title, data: [] });
    months[months.length - 1].data.push(r);
  }
  return months.map((m) => ({ ...m, stats: computeStats(m.data, { period: 'all', now }) }));
}

export default function TripsScreen() {
  const c = useColors();
  const insets = useSafeAreaInsets();
  const [{ rows, now }, setLoaded] = useState<{ rows: RideRow[]; now: number }>(() => ({ rows: store.listRides(), now: Date.now() }));
  const [period, setPeriod] = useState<Period>('all');
  const [who, setWho] = useState<Who>('tous');
  useFocusEffect(useCallback(() => setLoaded({ rows: store.listRides(), now: Date.now() }), []));

  const { stats, months } = useMemo(() => {
    const filter = { period, vehicle: who === 'tous' ? undefined : who, now };
    const shown = rows.filter((r) => computeStats([r], filter).rides === 1);
    return { stats: computeStats(shown, { period: 'all', now }), months: byMonth(shown, now) };
  }, [rows, now, period, who]);

  if (rows.length === 0) {
    return (
      <View>
        <PageTitle title={fr.trips.title} />
        <T style={styles.list}>{fr.trips.none}</T>
      </View>
    );
  }
  return (
    <View style={{ flex: 1 }}>
      <PageTitle title={fr.trips.title} />
      <SectionList
        sections={months}
        keyExtractor={(r) => String(r.id)}
        stickySectionHeadersEnabled={false}
        contentContainerStyle={[styles.list, { paddingBottom: insets.bottom + 24 }]}
        ListHeaderComponent={
          <View style={styles.header}>
            <Choice label={fr.trips.periodChoice} value={period} options={periods} onChange={setPeriod} />
            <Choice label={fr.vehicleChoice} value={who} options={whos} onChange={setWho} />
            {stats.rides > 0 && (
              <View style={styles.stats}>
                <Big value={kmValue(stats.distanceM)} unit="km" size={64} />
                <T strong>{plural(stats.rides, 'trajet')}, {plural(stats.points, 'point')}</T>
                <T soft>{duration(stats.movingMs)} {fr.trips.moving}, {kmh(stats.avgMps)} {fr.trips.average}</T>
                <T soft>{fr.trips.longest(km(stats.longestM))}</T>
              </View>
            )}
          </View>
        }
        ListEmptyComponent={<T soft style={{ marginTop: 12 }}>{fr.trips.empty}</T>}
        ListFooterComponent={<T size="small" soft style={styles.note}>{fr.trips.backup}</T>}
        ItemSeparatorComponent={Rule}
        renderSectionHeader={({ section }) => (
          <View style={[styles.month, { borderBottomColor: c.line }]}>
            <T strong heading>{section.title}</T>
            <T size="small" soft>{km(section.stats.distanceM)}, {kmh(section.stats.avgMps)} {fr.trips.average}</T>
          </View>
        )}
        renderItem={({ item }) => (
          <RideLine
            trace={item.trace}
            title={capital(day(item.startedAt, now))}
            detail={`${fr.vehicle[item.vehicle]}, ${duration(item.movingMs)} ${fr.trips.moving}`}
            value={km(item.distanceM)}
            note={plural(item.points, 'point')}
            onPress={() => router.push({ pathname: '/trajet/[id]', params: { id: item.id } })}
          />
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  list: { paddingHorizontal: space.page },
  header: { gap: space.gap },
  stats: { paddingTop: 12 },
  month: {
    flexDirection: 'row', flexWrap: 'wrap', alignItems: 'baseline', justifyContent: 'space-between', columnGap: 12,
    paddingTop: 24, paddingBottom: 8, borderBottomWidth: 1,
  },
  note: { marginTop: 20 },
});
