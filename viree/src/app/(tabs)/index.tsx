import { useFocusEffect, router } from 'expo-router';
import { useCallback, useState } from 'react';
import { Linking, Pressable, StyleSheet, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { capital, day, km } from '../../domain/format';
import type { Vehicle } from '../../domain/types';
import { fr } from '../../i18n/fr';
import { askNotifications, rides, store } from '../../services';
import type { SavedRide } from '../../storage/store';
import { LocationDenied, LocationOff } from '../../tracking/controller';
import { Choice, PlainButton, SignButton } from '../../ui/controls';
import { LiveScreen } from '../../ui/LiveScreen';
import { RoadRibbon } from '../../ui/RoadRibbon';
import { T } from '../../ui/text';
import { space, useColors } from '../../ui/theme';
import { useLive } from '../../ui/useLive';

const vehicles = (['moto', 'voiture'] as const).map((value) => ({ value, label: fr.vehicle[value] }));
type Notice = { title?: string; body: string; settings?: boolean };

export default function RideScreen() {
  const c = useColors();
  const live = useLive();
  const [vehicle, setVehicle] = useState<Vehicle>(() => (store.getPref('vehicle') === 'voiture' ? 'voiture' : 'moto'));
  const [last, setLast] = useState<SavedRide | null>(null);
  const [notice, setNotice] = useState<Notice | null>(null);
  const [starting, setStarting] = useState(false);
  const running = live !== null;

  useFocusEffect(
    useCallback(() => {
      const row = running ? undefined : store.listRides()[0];
      setLast(row ? store.getRide(row.id) : null);
    }, [running]),
  );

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
    <SafeAreaView edges={['top']} style={styles.page}>
      <View style={styles.top}>
        <T size="title">{fr.app}</T>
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

      <View style={styles.middle}>
        {notice ? (
          <View accessibilityLiveRegion="polite" style={[styles.panel, { backgroundColor: c.panel }]}>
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
            style={[styles.panel, { backgroundColor: c.panel }]}
          >
            <T size="small" soft>{fr.ride.lastTrip}</T>
            <View style={styles.between}>
              <T strong style={{ flexShrink: 1 }}>{capital(day(last.summary.startedAt))}</T>
              <T strong>{km(last.summary.distanceM)}</T>
            </View>
            <RoadRibbon ride={last.summary} />
          </Pressable>
        ) : (
          <T soft>{fr.ride.empty}</T>
        )}
      </View>

      <SignButton big busy={starting} label={starting ? fr.ride.starting : fr.ride.start} onPress={start} />
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  page: { flex: 1, paddingHorizontal: space.page, paddingBottom: space.page },
  top: { paddingTop: 12, gap: space.gap },
  middle: { flex: 1, justifyContent: 'center' },
  panel: { borderRadius: 14, padding: 18, gap: 6 },
  row: { flexDirection: 'row', gap: 24 },
  between: { flexDirection: 'row', justifyContent: 'space-between', gap: 12 },
});
