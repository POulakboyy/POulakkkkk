import { useLocalSearchParams } from 'expo-router';
import { useMemo } from 'react';
import { Alert, Platform, ScrollView, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { capital, day, duration, integer, km, kmh, kmhValue, kmValue, time } from '../../domain/format';
import { fr } from '../../i18n/fr';
import { store } from '../../services';
import { PlainButton } from '../../ui/controls';
import { distanceAt, RoadRibbon } from '../../ui/RoadRibbon';
import { RouteMap } from '../../ui/RouteMap';
import { BackButton, goBack, Line } from '../../ui/Rows';
import { Big, T } from '../../ui/text';
import { space } from '../../ui/theme';

const back = () => goBack('/trajets');

export default function TripScreen() {
  const insets = useSafeAreaInsets();
  const { id } = useLocalSearchParams<{ id: string }>();
  const ride = useMemo(() => store.getRide(Number(id)), [id]);
  const marks = useMemo(
    () =>
      ride
        ? [
            ...ride.summary.stops.map((s) => ({ lat: s.lat, lon: s.lon, kind: 'stop' as const })),
            ...(ride.summary.top ? [{ lat: ride.summary.top.lat, lon: ride.summary.top.lon, kind: 'top' as const }] : []),
          ]
        : [],
    [ride],
  );

  if (!ride) {
    return (
      <View style={[styles.body, { paddingTop: insets.top + 20 }]}>
        <T>{fr.trip.missing}</T>
        <PlainButton label={fr.trip.back} onPress={back} />
      </View>
    );
  }

  const s = ride.summary;
  const remove = () => {
    store.deleteRide(ride.id);
    back();
  };
  const confirmRemove = () => {
    if (Platform.OS === 'web') {
      if (window.confirm(fr.trip.removeTitle)) remove();
      return;
    }
    Alert.alert(fr.trip.removeTitle, fr.trip.removeBody, [
      { text: fr.trip.cancel, style: 'cancel' },
      { text: fr.trip.confirm, style: 'destructive', onPress: remove },
    ]);
  };

  return (
    <View style={{ flex: 1 }}>
      <ScrollView contentContainerStyle={{ paddingBottom: insets.bottom + 24 }}>
        <View style={{ height: 340 + insets.top }}>
          <RouteMap path={s.path} marks={marks} covered={{ top: insets.top + 20, bottom: 0 }} />
        </View>
        <View style={styles.body}>
          <View>
            <T size="title">{capital(day(s.startedAt))}</T>
            <T soft style={{ marginBottom: 10 }}>{fr.vehicle[ride.vehicle]}, de {time(s.startedAt)} à {time(s.endedAt)}</T>
            <Big value={kmValue(s.distanceM)} unit="km" />
          </View>

          <RoadRibbon ride={s} />

          <View>
            <Line label={fr.trip.average} value={kmh(s.avgMps)} />
            <Line label={fr.trip.moving} value={duration(s.movingMs)} />
            <Line label={fr.trip.total} value={duration(s.totalMs)} last />
          </View>

          <View>
            <T strong style={styles.section}>{fr.trip.top}</T>
            {s.top ? (
              <>
                <Big value={kmhValue(s.top.mps)} unit="km/h" size={56} style={{ marginTop: 6 }} />
                <T soft>{fr.trip.topAt(kmValue(distanceAt(s, s.top.t)), time(s.top.t))}</T>
              </>
            ) : (
              <T soft>{fr.trip.noTop}</T>
            )}
          </View>

          <View>
            <View style={styles.between}>
              <T strong style={styles.section}>{fr.trip.points}</T>
              <T size="figure">+{integer(s.points.total)}</T>
            </View>
            <Line label={fr.trip.pointsKm} value={`+${integer(s.points.km)}`} />
            <Line label={fr.trip.pointsNew} value={`+${integer(s.points.newRoad)}`} />
            <Line label={fr.trip.pointsWinding} value={`+${integer(s.points.winding)}`} last />
            {s.points.cappedM > 500 && <T size="small" soft>{fr.trip.capped(km(s.points.cappedM))}</T>}
          </View>

          {s.stops.length > 0 && (
            <View>
              <T strong style={styles.section}>{fr.trip.stops}</T>
              {s.stops.map((stop, i) => (
                <Line
                  key={stop.from}
                  label={`${fr.trip.stopAt(kmValue(stop.d))}, à ${time(stop.from)}`}
                  value={duration(stop.to - stop.from)}
                  last={i === s.stops.length - 1}
                />
              ))}
            </View>
          )}
          <PlainButton danger label={fr.trip.remove} onPress={confirmRemove} />
        </View>
      </ScrollView>
      <View style={[styles.back, { top: insets.top + 8 }]}>
        <BackButton onPress={back} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  back: { position: 'absolute', left: 16 },
  body: { padding: space.page, gap: 32 },
  section: { fontSize: 20, lineHeight: 26 },
  between: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
});
