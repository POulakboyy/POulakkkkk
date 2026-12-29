import { useFocusEffect, router } from 'expo-router';
import { useCallback, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { day, kmValue } from '../../domain/format';
import { FIRST_ROAD } from '../../domain/trace';
import type { Vehicle } from '../../domain/types';
import { fr } from '../../i18n/fr';
import { rides, store } from '../../services';
import type { RideRow } from '../../storage/store';
import { Button, Choice } from '../../ui/controls';
import { LiveScreen } from '../../ui/LiveScreen';
import { Notice, noticeOf, type NoticeText } from '../../ui/Notice';
import { Big, T } from '../../ui/text';
import { font, space, tabSpace } from '../../ui/theme';
import { Trail } from '../../ui/Trail';
import { useLive } from '../../ui/useLive';

const vehicles = (['moto', 'voiture'] as const).map((value) => ({ value, label: fr.vehicle[value] }));

export default function RideScreen() {
  const insets = useSafeAreaInsets();
  const live = useLive();
  const [vehicle, setVehicle] = useState<Vehicle>(() => (store.getPref('vehicle') === 'voiture' ? 'voiture' : 'moto'));
  const [last, setLast] = useState<RideRow | null>(null);
  const [notice, setNotice] = useState<NoticeText | null>(null);
  const [starting, setStarting] = useState(false);
  const [stage, setStage] = useState({ width: 0, height: 0 });
  const running = live !== null;

  useFocusEffect(useCallback(() => setLast(running ? null : (store.listRides()[0] ?? null)), [running]));

  const start = async () => {
    setNotice(null);
    setStarting(true);
    try {
      await rides.start(vehicle);
    } catch (e) {
      setNotice(noticeOf(e));
    } finally {
      setStarting(false);
    }
  };

  const finish = async () => {
    const { id } = await rides.finish();
    if (id === null) setNotice({ body: fr.ride.tooShort });
    else router.push({ pathname: '/trajet/[id]', params: { id } });
  };

  if (live) return <LiveScreen live={live} onFinish={finish} />;

  return (
    <ScrollView alwaysBounceVertical={false} contentContainerStyle={[styles.page, { paddingTop: insets.top + 12, paddingBottom: tabSpace(insets.bottom) + 4 }]}>
      <View style={styles.top}>
        <T size="title" style={styles.name}>{fr.app}</T>
        <View style={styles.vehicles}>
          <Choice
            label={fr.vehicleChoice}
            value={vehicle}
            options={vehicles}
            onChange={(v) => {
              setVehicle(v);
              store.setPref('vehicle', v);
            }}
          />
        </View>
      </View>

      <View style={styles.stage} onLayout={(e) => setStage(e.nativeEvent.layout)}>
        {/* Hors du flux : le dessin prend la place qui reste, sans jamais la fixer. */}
        <View style={StyleSheet.absoluteFill}>
          <Trail trace={last?.trace ?? FIRST_ROAD} width={stage.width} height={stage.height} line={4} pad={28} />
        </View>
      </View>

      {notice ? (
        <Notice notice={notice} onClose={() => setNotice(null)} />
      ) : last ? (
        <Pressable
          accessibilityRole="button"
          onPress={() => router.push({ pathname: '/trajet/[id]', params: { id: last.id } })}
          style={({ pressed }) => [styles.last, pressed && { opacity: 0.7 }]}
        >
          <Big value={kmValue(last.distanceM)} unit="km" size={76} />
          <T soft>{fr.ride.lastTrip}, {day(last.startedAt)}</T>
        </Pressable>
      ) : (
        <T style={styles.last}>{fr.ride.empty}</T>
      )}

      <Button big busy={starting} label={starting ? fr.ride.starting : fr.ride.start} onPress={start} />
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  page: { flexGrow: 1, paddingHorizontal: space.page },
  top: { flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'space-between', gap: 16 },
  name: { fontFamily: font.trace, fontSize: 32, lineHeight: 40, letterSpacing: 0 },
  vehicles: { width: 184 },
  stage: { flex: 1, minHeight: 140, marginHorizontal: -space.page, marginVertical: 12 },
  last: { marginBottom: 22 },
});
