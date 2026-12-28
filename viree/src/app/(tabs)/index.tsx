import { useFocusEffect, router } from 'expo-router';
import { useCallback, useState } from 'react';
import { Linking, Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { day, kmValue } from '../../domain/format';
import { FIRST_ROAD } from '../../domain/trace';
import type { Vehicle } from '../../domain/types';
import { fr } from '../../i18n/fr';
import { askNotifications, rides, store } from '../../services';
import type { RideRow } from '../../storage/store';
import { LocationDenied, LocationOff } from '../../tracking/controller';
import { Button, Choice, PlainButton } from '../../ui/controls';
import { LiveScreen } from '../../ui/LiveScreen';
import { Big, T } from '../../ui/text';
import { font, space, tabSpace, useColors } from '../../ui/theme';
import { Trail } from '../../ui/Trail';
import { useLive } from '../../ui/useLive';

const vehicles = (['moto', 'voiture'] as const).map((value) => ({ value, label: fr.vehicle[value] }));
type Notice = { title?: string; body: string; settings?: boolean };

export default function RideScreen() {
  const c = useColors();
  const insets = useSafeAreaInsets();
  const live = useLive();
  const [vehicle, setVehicle] = useState<Vehicle>(() => (store.getPref('vehicle') === 'voiture' ? 'voiture' : 'moto'));
  const [last, setLast] = useState<RideRow | null>(null);
  const [notice, setNotice] = useState<Notice | null>(null);
  const [starting, setStarting] = useState(false);
  const [stage, setStage] = useState({ width: 0, height: 0 });
  const running = live !== null;

  useFocusEffect(useCallback(() => setLast(running ? null : (store.listRides()[0] ?? null)), [running]));

  const start = async () => {
    setNotice(null);
    setStarting(true);
    try {
      await rides.start(vehicle);
      await askNotifications().catch(() => {});
    } catch (e) {
      if (e instanceof LocationDenied) setNotice({ ...fr.denied, settings: true });
      else if (e instanceof LocationOff) setNotice(fr.off);
      else setNotice(fr.failed);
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
    <View style={[styles.page, { paddingTop: insets.top + 12, paddingBottom: tabSpace(insets.bottom) + 4 }]}>
        <View style={styles.top}>
          <T size="title" style={styles.name}>{fr.app}</T>
          <View style={styles.vehicles}>
            <Choice
              label={fr.tabs.ride}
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
          <Trail trace={last?.trace ?? FIRST_ROAD} width={stage.width} height={stage.height} line={4} pad={28} />
        </View>

        {notice ? (
          <View style={[styles.notice, { backgroundColor: c.surface, borderColor: c.line }]} accessibilityLiveRegion="polite">
            {notice.title && <T strong>{notice.title}</T>}
            <T>{notice.body}</T>
            <View style={styles.row}>
              {notice.settings && <PlainButton label={fr.denied.settings} onPress={() => void Linking.openSettings()} />}
              <PlainButton label={fr.close} onPress={() => setNotice(null)} />
            </View>
          </View>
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
    </View>
  );
}

const styles = StyleSheet.create({
  page: { flex: 1, paddingHorizontal: space.page },
  top: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 16 },
  name: { fontFamily: font.trace, fontSize: 32, lineHeight: 40, letterSpacing: 0 },
  vehicles: { width: 184 },
  stage: { flex: 1, marginHorizontal: -space.page, marginVertical: 12 },
  notice: { borderWidth: 1, borderRadius: 18, padding: 18, paddingBottom: 8, gap: 6, marginBottom: 20 },
  last: { marginBottom: 22 },
  row: { flexDirection: 'row', gap: 24 },
});
