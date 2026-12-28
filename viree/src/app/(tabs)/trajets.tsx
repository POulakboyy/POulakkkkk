import { router, useFocusEffect } from 'expo-router';
import { useCallback, useMemo, useState } from 'react';
import { FlatList, Pressable, StyleSheet, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { capital, day, duration, integer, km, kmh, plural } from '../../domain/format';
import { computeStats, type Period } from '../../domain/stats';
import type { Vehicle } from '../../domain/types';
import { fr } from '../../i18n/fr';
import { store } from '../../services';
import type { RideRow } from '../../storage/store';
import { Choice } from '../../ui/controls';
import { T } from '../../ui/text';
import { font, space, useColors } from '../../ui/theme';

type Who = Vehicle | 'tous';
const periods = (['month', 'year', 'all'] as const).map((value) => ({ value, label: fr.trips.period[value] }));
const whos: { value: Who; label: string }[] = [
  { value: 'tous', label: fr.trips.allVehicles },
  { value: 'moto', label: fr.vehicle.moto },
  { value: 'voiture', label: fr.vehicle.voiture },
];

export default function TripsScreen() {
  const c = useColors();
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
    <SafeAreaView edges={['top']} style={{ flex: 1 }}>
      <FlatList
        data={shown}
        keyExtractor={(r) => String(r.id)}
        contentContainerStyle={styles.list}
        ListHeaderComponent={
          <View style={styles.header}>
            <T size="title">{fr.tabs.trips}</T>
            <Choice label="Période" value={period} options={periods} onChange={setPeriod} />
            <Choice label="Véhicule" value={who} options={whos} onChange={setWho} />
            {stats.rides > 0 && (
              <View style={styles.stats}>
                <T style={styles.total} maxFontSizeMultiplier={1.2} numberOfLines={1} adjustsFontSizeToFit>{km(stats.distanceM)}</T>
                <T>
                  {plural(stats.rides, 'trajet')}, <T strong color={c.fresh}>{plural(stats.points, 'point')}</T>
                </T>
                <T soft>
                  {duration(stats.movingMs)} {fr.trips.moving}, {kmh(stats.avgMps)} {fr.trips.average}, {km(stats.longestM)} {fr.trips.longest}
                </T>
              </View>
            )}
          </View>
        }
        ListEmptyComponent={<T soft>{fr.trips.empty}</T>}
        ItemSeparatorComponent={() => <View style={{ height: 1, backgroundColor: c.line }} />}
        renderItem={({ item }) => (
          <Pressable
            accessibilityRole="button"
            onPress={() => router.push({ pathname: '/trajet/[id]', params: { id: item.id } })}
            style={({ pressed }) => [styles.item, pressed && { opacity: 0.6 }]}
          >
            <View style={{ flex: 1 }}>
              <T strong>{capital(day(item.startedAt))}</T>
              <T size="small" soft>{fr.vehicle[item.vehicle]}, {duration(item.movingMs)}</T>
            </View>
            <View style={{ alignItems: 'flex-end' }}>
              <T strong>{km(item.distanceM)}</T>
              <T size="small" color={c.fresh}>+{integer(item.points)}</T>
            </View>
          </Pressable>
        )}
      />
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  list: { paddingHorizontal: space.page, paddingBottom: 32 },
  header: { paddingTop: 12, gap: space.gap },
  stats: { paddingVertical: 16 },
  total: { fontFamily: font.heavy, fontSize: 56, lineHeight: 64 },
  item: { flexDirection: 'row', gap: 16, paddingVertical: 14, minHeight: space.tap },
});
