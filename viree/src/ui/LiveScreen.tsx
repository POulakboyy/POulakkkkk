import { useKeepAwake } from 'expo-keep-awake';
import { useEffect, useMemo, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { duration, km, kmhValue, kmValue } from '../domain/format';
import { fr } from '../i18n/fr';
import { rides } from '../services';
import type { LiveRide } from '../tracking/controller';
import { Button, HoldButton, PlainButton } from './controls';
import { Glass } from './Glass';
import { thin } from './mapTypes';
import { Notice, noticeOf, type NoticeText } from './Notice';
import { RouteMap } from './RouteMap';
import { Big, T } from './text';
import { radius, space, tabSpace, useColors } from './theme';

export function LiveScreen({ live, onFinish }: { live: LiveRide; onFinish: () => Promise<void> }) {
  useKeepAwake(undefined, { suppressDeactivateWarnings: true });
  const c = useColors();
  const insets = useSafeAreaInsets();
  const [notice, setNotice] = useState<NoticeText | null>(null);
  const [covered, setCovered] = useState(340);
  const now = usePulse(10_000);

  // Le tracé est redessiné toutes les 5 positions environ : assez fluide, sans vider la batterie.
  const drawn = Math.floor(live.path.length / 5);
  // eslint-disable-next-line react-hooks/exhaustive-deps
  const path = useMemo(() => thin(live.path), [live.id, drawn]);

  const lost = live.lostSince !== null;
  const status =
    live.phase === 'waiting' ? (lost || live.position === null ? fr.live.searching : fr.live.waiting)
    : live.phase === 'paused' ? fr.live.paused
    : live.phase === 'stopped' ? fr.live.stopped
    : lost ? fr.live.lost(duration(Math.max(60_000, now - live.lostSince!)))
    : null;
  const resume = () => rides.resume().then(() => setNotice(null), (e) => setNotice(noticeOf(e)));
  const finish = () => void onFinish().catch(() => setNotice(fr.unsaved));
  const elapsed = live.firstMoveAt === null ? 0 : now - live.firstMoveAt;
  // La place de la barre d'onglets reste libre même quand elle est cachée : le panneau ne bouge jamais.
  const below = tabSpace(insets.bottom);

  return (
    <View style={{ flex: 1 }}>
      <RouteMap path={path} follow={live.position} covered={{ top: insets.top, bottom: covered + below }} />
      <Glass
        radius={radius.panel}
        style={[styles.panel, { bottom: below }]}
        onLayout={(e) => setCovered(e.nativeEvent.layout.height)}
      >
        {notice ? (
          <Notice bare notice={notice} onClose={() => setNotice(null)} />
        ) : live.interrupted ? (
          <View style={{ gap: space.gap }}>
            <T size="title">{fr.live.interrupted}</T>
            <T>{fr.live.interruptedBody(km(live.distanceM))}</T>
            <Button big label={fr.live.resume} onPress={resume} />
            <PlainButton label={fr.live.finish} onPress={finish} />
          </View>
        ) : (
          <>
            <Big value={kmValue(live.distanceM)} unit="km" size={92} />
            {status && <T strong color={c.accent} accessibilityLiveRegion="polite" style={styles.status}>{status}</T>}
            <View style={styles.row}>
              <Figure label={fr.live.duration} value={duration(elapsed)} />
              <Figure label={fr.live.average} value={live.movingMs > 0 ? kmhValue(live.avgMps) : '–'} unit="km/h" />
            </View>
            <HoldButton label={fr.live.hold} holding={fr.live.holding} ask={fr.live.end} onDone={finish} />
          </>
        )}
      </Glass>
    </View>
  );
}

function Figure({ label, value, unit }: { label: string; value: string; unit?: string }) {
  return (
    <View style={{ flex: 1 }}>
      <T soft>{label}</T>
      <T size="figure" numberOfLines={1} adjustsFontSizeToFit style={styles.figure}>
        {value}{unit && <T soft> {unit}</T>}
      </T>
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
  status: { marginTop: 6, fontSize: 20, lineHeight: 26 },
  figure: { fontSize: 38, lineHeight: 46 },
  row: { flexDirection: 'row', gap: 20, marginTop: 10, marginBottom: 18 },
});
