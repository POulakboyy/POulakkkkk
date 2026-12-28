import { useKeepAwake } from 'expo-keep-awake';
import { useEffect, useMemo, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { duration, kmh, kmValue } from '../domain/format';
import { fr } from '../i18n/fr';
import { rides } from '../services';
import type { LiveRide } from '../tracking/controller';
import { HoldButton, PlainButton, SignButton } from './controls';
import { thin } from './mapTypes';
import { RouteMap } from './RouteMap';
import { T } from './text';
import { space, useColors } from './theme';

export function LiveScreen({ live, onFinish }: { live: LiveRide; onFinish: () => void }) {
  useKeepAwake(undefined, { suppressDeactivateWarnings: true });
  const c = useColors();
  const insets = useSafeAreaInsets();
  const [failed, setFailed] = useState(false);
  const now = useNow(10_000);

  // Le tracé est redessiné toutes les 5 positions environ : assez fluide, sans vider la batterie.
  const drawn = Math.floor(live.path.length / 5);
  // eslint-disable-next-line react-hooks/exhaustive-deps
  const path = useMemo(() => thin(live.path), [live.id, drawn]);

  const status =
    live.phase === 'waiting' ? fr.live.waiting : live.phase === 'paused' ? fr.live.paused : live.phase === 'stopped' ? fr.live.stopped : null;
  const elapsed = live.firstMoveAt === null ? 0 : now - live.firstMoveAt;

  return (
    <View style={{ flex: 1, paddingBottom: Math.max(insets.bottom, space.page) }}>
      <View style={styles.map}>
        <RouteMap path={path} follow={live.position} />
      </View>

      <View style={styles.data}>
        {live.interrupted ? (
          <View style={{ gap: space.gap, paddingTop: space.page }}>
            <T size="title">{fr.live.interrupted}</T>
            <T>{failed ? fr.failed.body : fr.live.interruptedBody}</T>
            <SignButton label={fr.live.resume} onPress={() => rides.resume().then(() => setFailed(false), () => setFailed(true))} />
            <PlainButton label={fr.live.finish} onPress={onFinish} />
          </View>
        ) : (
          <>
            <View>
              <View style={styles.distance} accessible accessibilityLabel={`${kmValue(live.distanceM)} km`}>
                <T size="huge" numberOfLines={1} adjustsFontSizeToFit style={{ flexShrink: 1 }}>{kmValue(live.distanceM)}</T>
                <T size="figure" soft style={{ marginBottom: 14 }}>km</T>
              </View>
              {status && <T strong color={c.mark}>{status}</T>}
            </View>
            <View style={styles.row}>
              <Figure label={fr.live.duration} value={duration(elapsed)} />
              <Figure label={fr.live.average} value={live.movingMs > 0 ? kmh(live.avgMps) : '–'} />
            </View>
            <HoldButton label={fr.live.hold} holding={fr.live.holding} onDone={onFinish} />
          </>
        )}
      </View>
    </View>
  );
}

function Figure({ label, value }: { label: string; value: string }) {
  return (
    <View style={{ flex: 1 }}>
      <T soft>{label}</T>
      <T size="figure" numberOfLines={1} adjustsFontSizeToFit>{value}</T>
    </View>
  );
}

function useNow(every: number) {
  const [now, setNow] = useState(Date.now);
  useEffect(() => {
    const id = setInterval(() => setNow(Date.now()), every);
    return () => clearInterval(id);
  }, [every]);
  return now;
}

const styles = StyleSheet.create({
  map: { flex: 1, minHeight: 120, overflow: 'hidden' },
  data: { paddingHorizontal: space.page, paddingTop: 6, gap: 18 },
  distance: { flexDirection: 'row', alignItems: 'flex-end', gap: 10 },
  row: { flexDirection: 'row', gap: 20 },
});
