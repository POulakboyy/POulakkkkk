import { useKeepAwake } from 'expo-keep-awake';
import { useEffect, useMemo, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { duration, kmh, kmValue } from '../domain/format';
import { fr } from '../i18n/fr';
import { rides } from '../services';
import type { LiveRide } from '../tracking/controller';
import { HoldButton, LightButton, PlainButton } from './controls';
import { Glass } from './Glass';
import { thin } from './mapTypes';
import { RouteMap } from './RouteMap';
import { T, TrailNumber } from './text';
import { space, tabSpace, useColors } from './theme';
import { isLocked } from './useLive';

export function LiveScreen({ live, onFinish }: { live: LiveRide; onFinish: () => void }) {
  useKeepAwake(undefined, { suppressDeactivateWarnings: true });
  const c = useColors();
  const insets = useSafeAreaInsets();
  const [failed, setFailed] = useState(false);
  const [covered, setCovered] = useState(340);
  const now = usePulse(10_000);

  // Le tracé est redessiné toutes les 5 positions environ : assez fluide, sans vider la batterie.
  const drawn = Math.floor(live.path.length / 5);
  // eslint-disable-next-line react-hooks/exhaustive-deps
  const path = useMemo(() => thin(live.path), [live.id, drawn]);

  const status =
    live.lostSince !== null && live.phase === 'moving' ? fr.live.lost(duration(Math.max(60_000, now - live.lostSince)))
    : live.phase === 'moving' ? null
    : fr.live[live.phase === 'waiting' ? 'waiting' : live.phase === 'paused' ? 'paused' : 'stopped'];
  const elapsed = live.firstMoveAt === null ? 0 : now - live.firstMoveAt;
  const below = isLocked(live) ? Math.max(insets.bottom, 14) : tabSpace(insets.bottom);

  return (
    <View style={{ flex: 1 }}>
      <RouteMap path={path} follow={live.position} covered={{ top: insets.top, bottom: covered + below }} />
      <Glass
        strong
        radius={40}
        style={[styles.panel, { bottom: below }]}
        onLayout={(e) => setCovered(e.nativeEvent.layout.height)}
      >
        {live.interrupted ? (
          <View style={{ gap: space.gap }}>
            <T size="title">{fr.live.interrupted}</T>
            <T>{failed ? fr.failed.body : fr.live.interruptedBody}</T>
            <LightButton label={fr.live.resume} onPress={() => rides.resume().then(() => setFailed(false), () => setFailed(true))} />
            <PlainButton label={fr.live.finish} onPress={onFinish} />
          </View>
        ) : (
          <>
            <TrailNumber solid value={kmValue(live.distanceM)} unit="km" />
            {status && <T strong color={c.light} accessibilityLiveRegion="polite" style={{ marginTop: 6 }}>{status}</T>}
            <View style={styles.row}>
              <Figure label={fr.live.duration} value={duration(elapsed)} />
              <Figure label={fr.live.average} value={live.movingMs > 0 ? kmh(live.avgMps) : '–'} />
            </View>
            <HoldButton label={fr.live.hold} holding={fr.live.holding} onDone={onFinish} />
          </>
        )}
      </Glass>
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

/** L'heure, rafraîchie régulièrement. Prévient aussi le suivi que le temps passe sans GPS. */
function usePulse(every: number) {
  const [now, setNow] = useState(Date.now);
  useEffect(() => {
    const id = setInterval(() => {
      rides.pulse();
      setNow(Date.now());
    }, every);
    return () => clearInterval(id);
  }, [every]);
  return now;
}

const styles = StyleSheet.create({
  panel: { position: 'absolute', left: 12, right: 12, padding: 18, paddingTop: 20 },
  row: { flexDirection: 'row', gap: 20, marginTop: 10, marginBottom: 18 },
});
