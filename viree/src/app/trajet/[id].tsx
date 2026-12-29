import { router, useLocalSearchParams } from 'expo-router';
import { Pressable, ScrollView, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { capital, day, duration, integer, km, kmh, kmhValue, kmValue, time } from '../../domain/format';
import { fr } from '../../i18n/fr';
import { store } from '../../services';
import { confirm } from '../../ui/confirm';
import { Choice, PlainButton } from '../../ui/controls';
import { RoadRibbon } from '../../ui/RoadRibbon';
import { RouteMap } from '../../ui/RouteMap';
import { goBack, Line, PageTitle } from '../../ui/Rows';
import { Big, T } from '../../ui/text';
import { space } from '../../ui/theme';
import { useTrip } from '../../ui/useTrip';

const vehicles = (['moto', 'voiture'] as const).map((value) => ({ value, label: fr.vehicle[value] }));
const back = () => goBack('/trajets');

export default function TripScreen() {
  const insets = useSafeAreaInsets();
  const { id } = useLocalSearchParams<{ id: string }>();
  const { ride, marks, reload } = useTrip(Number(id));

  if (!ride) {
    return (
      <View>
        <PageTitle onBack={back} />
        <T style={{ paddingHorizontal: space.page }}>{fr.trip.missing}</T>
      </View>
    );
  }

  const s = ride.summary;
  const remove = () => {
    store.deleteRide(ride.id);
    back();
  };
  const explore = () => router.push({ pathname: '/carte/[id]', params: { id: ride.id } });

  return (
    <View style={{ flex: 1 }}>
      <PageTitle title={capital(day(s.startedAt))} onBack={back} />
      <ScrollView contentContainerStyle={{ paddingBottom: insets.bottom + 24 }}>
        <View style={{ height: 320 }}>
          <RouteMap still path={s.path} marks={marks} covered={{ top: 0, bottom: 0 }} />
          <Pressable accessible={false} style={StyleSheet.absoluteFill} onPress={explore} />
        </View>
        <View style={styles.body}>
          <View>
            <T soft style={{ marginBottom: 10 }}>De {time(s.startedAt)} à {time(s.endedAt)}</T>
            <Big value={kmValue(s.distanceM)} unit="km" />
            <PlainButton label={fr.trip.map} onPress={explore} />
          </View>

          <RoadRibbon ride={s} />

          <View>
            <Line label={fr.trip.average} value={kmh(s.avgMps)} />
            <Line label={fr.trip.moving} value={duration(s.movingMs)} />
            <Line label={fr.trip.total} value={duration(s.totalMs)} last />
          </View>

          <View>
            <T strong heading style={styles.section}>{fr.trip.top}</T>
            {s.top ? (
              <>
                <Big value={kmhValue(s.top.mps)} unit="km/h" size={56} style={{ marginTop: 6 }} />
                <T soft>{fr.trip.topAt(kmValue(s.top.d), time(s.top.t))}</T>
              </>
            ) : (
              <T soft>{fr.trip.noTop}</T>
            )}
          </View>

          <View>
            <View style={styles.between}>
              <T strong heading style={styles.section}>{fr.trip.points}</T>
              <T size="figure">+{integer(s.points.total)}</T>
            </View>
            <Line label={fr.trip.pointsKm} value={`+${integer(s.points.km)}`} />
            <Line label={fr.trip.pointsNew} value={`+${integer(s.points.newRoad)}`} />
            <Line label={fr.trip.pointsWinding} value={`+${integer(s.points.winding)}`} last />
            {s.points.cappedM > 500 && <T size="small" soft>{fr.trip.capped(km(s.points.cappedM))}</T>}
          </View>

          {s.stops.length > 0 && (
            <View>
              <T strong heading style={styles.section}>{fr.trip.stops}</T>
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
          <View style={{ gap: 10 }}>
            <T strong heading style={styles.section}>{fr.vehicleChoice}</T>
            <Choice
              label={fr.vehicleChoice}
              value={ride.vehicle}
              options={vehicles}
              onChange={(v) => {
                store.setVehicle(ride.id, v);
                reload();
              }}
            />
          </View>
          <PlainButton danger label={fr.trip.remove} onPress={() => confirm(fr.trip.confirmRemove, remove)} />
        </View>
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  body: { padding: space.page, gap: 32 },
  section: { fontSize: 20, lineHeight: 26 },
  between: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
});
