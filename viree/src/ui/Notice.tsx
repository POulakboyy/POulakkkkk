import { Linking, Platform, StyleSheet, View } from 'react-native';
import { fr } from '../i18n/fr';
import { LocationDenied, LocationOff } from '../tracking/controller';
import { PlainButton } from './controls';
import { T } from './text';
import { radius, useColors } from './theme';

export interface NoticeText {
  title?: string;
  body: string;
  /** Ouvre les réglages où corriger le problème. */
  fix?: () => void;
}

/** Pourquoi le suivi n'a pas démarré, et comment y remédier. */
export function noticeOf(error: unknown): NoticeText {
  if (error instanceof LocationDenied) return { ...fr.denied, fix: () => void Linking.openSettings() };
  if (error instanceof LocationOff) {
    // L'iPhone ne permet pas d'ouvrir cette page-là : le texte dit où aller.
    const fix = Platform.OS === 'android' ? () => void Linking.sendIntent('android.settings.LOCATION_SOURCE_SETTINGS') : undefined;
    return { ...fr.off, fix };
  }
  return fr.failed;
}

export function Notice({ notice, onClose, bare }: { notice: NoticeText; onClose: () => void; bare?: boolean }) {
  const c = useColors();
  return (
    <View style={[styles.notice, !bare && [styles.box, { backgroundColor: c.surface, borderColor: c.line }]]} accessibilityLiveRegion="polite">
      {notice.title && <T strong>{notice.title}</T>}
      <T>{notice.body}</T>
      <View style={styles.row}>
        {notice.fix && <PlainButton label={fr.settings} onPress={notice.fix} />}
        <PlainButton label={fr.close} onPress={onClose} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  notice: { gap: 6 },
  box: { borderWidth: 1, borderRadius: radius.block, padding: 18, paddingBottom: 8, marginBottom: 20 },
  row: { flexDirection: 'row', flexWrap: 'wrap', columnGap: 24 },
});
