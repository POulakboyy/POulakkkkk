import { router, useLocalSearchParams } from 'expo-router';
import { useMemo, type ReactNode } from 'react';
import { Alert, Platform, ScrollView, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Svg, { Path } from 'react-native-svg';
import { capital, day, duration, integer, km, kmh, kmhValue, kmValue, time } from '../../domain/format';
import { fr } from '../../i18n/fr';
import { store } from '../../services';
import { PlainButton, RoundButton } from '../../ui/controls';
import { Glass } from '../../ui/Glass';
import { Night } from '../../ui/Night';
import { distanceAt, RoadRibbon } from '../../ui/RoadRibbon';
import { RouteMap } from '../../ui/RouteMap';
import { T, TrailNumber } from '../../ui/text';
import { space, useColors } from '../../ui/theme';

const back = () => (router.canGoBack() ? router.back() : router.replace('/trajets'));

export default function TripScreen() {
  const c = useColors();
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
      <Night />
      <ScrollView contentContainerStyle={{ paddingBottom: insets.bottom + 24 }}>
        <View style={{ height: 380 + insets.top }}><RouteMap path={s.path} marks={marks} covered={{ top: insets.top + 20, bottom: 34 }} />
          <View pointerEvents="none" style={[styles.fade, { experimental_backgroundImage: `linear-gradient(${c.ground}00, ${c.ground})` }]} />
        </View>
        <View style={styles.body}>
          <View>
            <T size="title">{capital(day(s.startedAt))}</T>
            <T soft style={{ marginBottom: 14 }}>{fr.vehicle[ride.vehicle]}, de {time(s.startedAt)} à {time(s.endedAt)}</T>
            <TrailNumber value={kmValue(s.distanceM)} unit="km" />
          </View>

          <Glass style={styles.panel}><RoadRibbon ride={s} /></Glass>

          <View>
            <Line label={fr.trip.average} value={kmh(s.avgMps)} />
            <Line label={fr.trip.moving} value={duration(s.movingMs)} />
            <Line label={fr.trip.total} value={duration(s.totalMs)} last />
          </View>

          <View>
            <T size="title">{fr.trip.top}</T>
            {s.top ? (
              <>
                <View style={{ marginVertical: 8 }}><TrailNumber value={kmhValue(s.top.mps)} unit="km/h" max={104} /></View>
                <T soft>{fr.trip.topAt(kmValue(distanceAt(s, s.top.t)), time(s.top.t))}</T>
              </>
            ) : (
              <T soft>{fr.trip.noTop}</T>
            )}
          </View>

          <View>
            <View style={styles.between}>
              <T size="title">{fr.trip.points}</T>
              <T size="title" color={c.light}>+{integer(s.points.total)}</T>
            </View>
            <Line label={fr.trip.pointsKm} value={`+${integer(s.points.km)}`} />
            <Line label={fr.trip.pointsNew} value={`+${integer(s.points.newRoad)}`} />
            <Line label={fr.trip.pointsWinding} value={`+${integer(s.points.winding)}`} last />
            {s.points.cappedM > 500 && <T size="small" soft>{fr.trip.capped(km(s.points.cappedM))}</T>}
          </View>

          {s.stops.length > 0 && (
            <View>
              <T size="title">{fr.trip.stops}</T>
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
        <RoundButton label={fr.trip.back} onPress={back}>
          <Svg width={24} height={24}><Path d="M15 4L7 12l8 8" stroke={c.ink} strokeWidth={3} fill="none" /></Svg>
        </RoundButton>
      </View>
    </View>
  );
}

function Line({ label, value, last }: { label: ReactNode; value: string; last?: boolean }) {
  const c = useColors();
  return (
    <View accessible style={[styles.line, !last && { borderBottomWidth: 1, borderBottomColor: c.line }]}>
      <T style={{ flex: 1 }}>{label}</T>
      <T size="label">{value}</T>
    </View>
  );
}

const styles = StyleSheet.create({
  fade: { position: 'absolute', left: 0, right: 0, bottom: 0, height: 90 },
  back: { position: 'absolute', left: 16 },
  body: { padding: space.page, gap: 32 },
  panel: { padding: 18, marginHorizontal: -4 },
  line: { flexDirection: 'row', gap: 16, paddingVertical: 11 },
  between: { flexDirection: 'row', justifyContent: 'space-between' },
});
