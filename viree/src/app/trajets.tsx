import { router, useFocusEffect } from 'expo-router';
import { useCallback, useMemo, useState } from 'react';
import { FlatList, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { capital, day, duration, km, kmh, kmValue, plural } from '../domain/format';
import { computeStats, type Period } from '../domain/stats';
import type { Vehicle } from '../domain/types';
import { fr } from '../i18n/fr';
import { store } from '../services';
import type { RideRow } from '../storage/store';
import { Choice } from '../ui/controls';
import { PageTitle, RideLine, Rule } from '../ui/Rows';
import { Big, T } from '../ui/text';
import { space } from '../ui/theme';

type Who = Vehicle | 'tous';
const periods = (['month', 'year', 'all'] as const).map((value) => ({ value, label: fr.trips.period[value] }));
const whos: { value: Who; label: string }[] = [
  { value: 'tous', label: fr.trips.allVehicles },
  { value: 'moto', label: fr.vehicle.moto },
  { value: 'voiture', label: fr.vehicle.voiture },
];

export default function TripsScreen() {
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
      <PageTitle title={fr.trips.title} />
      <FlatList
        data={shown}
        keyExtractor={(r) => String(r.id)}
        contentContainerStyle={[styles.list, { paddingBottom: insets.bottom + 24 }]}
        ListHeaderComponent={
          <View style={styles.header}>
            <Choice label="Période" value={period} options={periods} onChange={setPeriod} />
            <Choice label="Véhicule" value={who} options={whos} onChange={setWho} />
            {stats.rides > 0 && (
              <View style={styles.stats}>
                <Big value={kmValue(stats.distanceM)} unit="km" size={64} />
                <T strong>{plural(stats.rides, 'trajet')}, {plural(stats.points, 'point')}</T>
                <T soft>
                  {duration(stats.movingMs)} {fr.trips.moving}, {kmh(stats.avgMps)} {fr.trips.average}, {km(stats.longestM)} {fr.trips.longest}
                </T>
              </View>
            )}
          </View>
        }
        ListEmptyComponent={<T soft style={{ marginTop: 12 }}>{fr.trips.empty}</T>}
        ListFooterComponent={rows.length > 0 ? <T size="small" soft style={styles.note}>{fr.trips.backup}</T> : undefined}
        ItemSeparatorComponent={Rule}
        renderItem={({ item }) => (
          <RideLine
            trace={item.trace}
            title={capital(day(item.startedAt))}
            detail={`${fr.vehicle[item.vehicle]}, ${duration(item.movingMs)}`}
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
  stats: { paddingVertical: 12 },
  note: { marginTop: 20 },
});
