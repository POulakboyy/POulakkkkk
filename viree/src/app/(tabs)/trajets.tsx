import { router, useFocusEffect } from 'expo-router';
import { useCallback, useMemo, useState } from 'react';
import { FlatList, Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { capital, day, duration, integer, km, kmh, kmValue, plural } from '../../domain/format';
import { computeStats, type Period } from '../../domain/stats';
import type { Vehicle } from '../../domain/types';
import { fr } from '../../i18n/fr';
import { store } from '../../services';
import type { RideRow } from '../../storage/store';
import { Choice } from '../../ui/controls';
import { Night } from '../../ui/Night';
import { T, TrailNumber } from '../../ui/text';
import { space, tabSpace, useColors } from '../../ui/theme';
import { Trail } from '../../ui/Trail';

type Who = Vehicle | 'tous';
const periods = (['month', 'year', 'all'] as const).map((value) => ({ value, label: fr.trips.period[value] }));
const whos: { value: Who; label: string }[] = [
  { value: 'tous', label: fr.trips.allVehicles },
  { value: 'moto', label: fr.vehicle.moto },
  { value: 'voiture', label: fr.vehicle.voiture },
];

export default function TripsScreen() {
  const c = useColors();
  const insets = useSafeAreaInsets();
  const [{ rows, now }, setLoaded] = useState<{ rows: RideRow[]; now: number }>({ rows: [], now: 0 });
  const [period, setPeriod] = useState<Period>('month');
  const [who, setWho] = useState<Who>('tous');
  useFocusEffect(useCallback(() => setLoaded({ rows: store.listRides(), now: Date.now() }), []));

  const { stats, shown } = useMemo(() => {
    const filter = { period, vehicle: who === 'tous' ? undefined : who, now };
    return {
      stats: computeStats(rows, filter),
      shown: rows.filter((r) => computeStats([r], filter).rides === 1),
    };
  }, [rows, now, period, who]);

  return (
    <View style={{ flex: 1 }}>
      <Night />
      <FlatList
        data={shown}
        keyExtractor={(r) => String(r.id)}
        contentContainerStyle={[styles.list, { paddingTop: insets.top + 10, paddingBottom: tabSpace(insets.bottom) + 16 }]}
        ListHeaderComponent={
          <View style={styles.header}>
            <T size="title" style={styles.name}>{fr.tabs.trips}</T>
            <Choice label="Période" value={period} options={periods} onChange={setPeriod} />
            <Choice label="Véhicule" value={who} options={whos} onChange={setWho} />
            {stats.rides > 0 && (
              <View style={styles.stats}>
                <TrailNumber value={kmValue(stats.distanceM)} unit="km" />
                <T size="label" style={{ marginTop: 10, marginBottom: 2 }}>
                  {plural(stats.rides, 'trajet')}, <T size="label" color={c.light}>{plural(stats.points, 'point')}</T>
                </T>
                <T soft>
                  {duration(stats.movingMs)} {fr.trips.moving}, {kmh(stats.avgMps)} {fr.trips.average}, {km(stats.longestM)} {fr.trips.longest}
                </T>
              </View>
            )}
          </View>
        }
        ListEmptyComponent={<T soft style={{ marginTop: 12 }}>{fr.trips.empty}</T>}
        ListFooterComponent={rows.length > 0 ? <T size="small" soft style={styles.note}>{fr.trips.backup}</T> : undefined}
        ItemSeparatorComponent={() => <View style={{ height: 1, backgroundColor: c.line }} />}
        renderItem={({ item }) => (
          <Pressable
            accessibilityRole="button"
            onPress={() => router.push({ pathname: '/trajet/[id]', params: { id: item.id } })}
            style={({ pressed }) => [styles.item, pressed && { opacity: 0.6 }]}
          >
            <Trail trace={item.trace} width={58} height={58} line={2.5} pad={5} />
            <View style={{ flex: 1 }}>
              <T size="label" style={styles.day}>{capital(day(item.startedAt))}</T>
              <T size="small" soft>{fr.vehicle[item.vehicle]}, {duration(item.movingMs)}</T>
            </View>
            <View style={{ alignItems: 'flex-end' }}>
              <T size="label" style={styles.day}>{km(item.distanceM)}</T>
              <T size="small" color={c.light}>+{integer(item.points)}</T>
            </View>
          </Pressable>
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  list: { paddingHorizontal: space.page },
  header: { gap: space.gap },
  name: { fontSize: 38, lineHeight: 46 },
  stats: { paddingVertical: 16 },
  item: { flexDirection: 'row', alignItems: 'center', gap: 14, paddingVertical: 12, minHeight: space.tap },
  day: { fontSize: 18, lineHeight: 25 },
  note: { marginTop: 20 },
});
