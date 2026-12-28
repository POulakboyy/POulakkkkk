import { useFocusEffect, router } from 'expo-router';
import { useCallback, useState } from 'react';
import { Linking, Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { capital, day, kmValue } from '../../domain/format';
import type { Trace } from '../../domain/trace';
import type { Vehicle } from '../../domain/types';
import { fr } from '../../i18n/fr';
import { askNotifications, rides, store } from '../../services';
import type { RideRow } from '../../storage/store';
import { LocationDenied, LocationOff } from '../../tracking/controller';
import { Choice, LightButton, PlainButton } from '../../ui/controls';
import { Glass } from '../../ui/Glass';
import { LiveScreen } from '../../ui/LiveScreen';
import { Night } from '../../ui/Night';
import { T, TrailNumber } from '../../ui/text';
import { space, tabSpace } from '../../ui/theme';
import { Trail } from '../../ui/Trail';
import { useLive } from '../../ui/useLive';

const vehicles = (['moto', 'voiture'] as const).map((value) => ({ value, label: fr.vehicle[value] }));
type Notice = { title?: string; body: string; settings?: boolean };

/** Une route de montagne, tant qu'aucun trajet n'a été fait. */
const FIRST: Trace = [[0.1, 1], [0.16, 0.86], [0.42, 0.8], [0.74, 0.76], [0.8, 0.66], [0.6, 0.58], [0.3, 0.55], [0.2, 0.46], [0.36, 0.37], [0.66, 0.34], [0.78, 0.25], [0.66, 0.15], [0.62, 0]];

export default function RideScreen() {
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
    <View style={{ flex: 1 }}>
      <Night />
      <View style={[styles.page, { paddingTop: insets.top + 10, paddingBottom: tabSpace(insets.bottom) + 4 }]}>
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
          <Trail glow trace={last?.trace ?? FIRST} width={stage.width} height={stage.height} line={5} pad={44} />
        </View>

        {notice ? (
          <Glass strong style={styles.notice} accessibilityLiveRegion="polite">
            {notice.title && <T size="label">{notice.title}</T>}
            <T>{notice.body}</T>
            <View style={styles.row}>
              {notice.settings && <PlainButton label={fr.denied.settings} onPress={() => void Linking.openSettings()} />}
              <PlainButton label={fr.close} onPress={() => setNotice(null)} />
            </View>
          </Glass>
        ) : last ? (
          <Pressable
            accessibilityRole="button"
            onPress={() => router.push({ pathname: '/trajet/[id]', params: { id: last.id } })}
            style={({ pressed }) => [styles.last, pressed && { opacity: 0.7 }]}
          >
            <T soft>{fr.ride.lastTrip}</T>
            <T size="label">{capital(day(last.startedAt))}</T>
            <View style={{ marginTop: 12 }}><TrailNumber value={kmValue(last.distanceM)} unit="km" max={120} /></View>
          </Pressable>
        ) : (
          <T style={styles.last}>{fr.ride.empty}</T>
        )}

        <LightButton big busy={starting} label={starting ? fr.ride.starting : fr.ride.start} onPress={start} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  page: { flex: 1, paddingHorizontal: space.page },
  top: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 16 },
  name: { fontSize: 38, lineHeight: 46 },
  vehicles: { width: 204 },
  stage: { flex: 1, marginHorizontal: -space.page, marginVertical: -8 },
  notice: { padding: 20, paddingBottom: 8, gap: 6, marginBottom: 20 },
  last: { marginBottom: 22 },
  row: { flexDirection: 'row', gap: 24 },
});
