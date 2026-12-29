import { router } from 'expo-router';
import type { ReactNode } from 'react';
import { Pressable, StyleSheet, useWindowDimensions, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Svg, { Path } from 'react-native-svg';
import type { Trace } from '../domain/trace';
import { fr } from '../i18n/fr';
import { RoundButton } from './controls';
import { T } from './text';
import { space, useColors } from './theme';
import { Trail } from './Trail';

/** Revient en arrière, ou à `otherwise` si on est arrivé ici directement. */
export const goBack = (otherwise: '/trajets' | '/profil' = '/profil') =>
  router.canGoBack() ? router.back() : router.replace(otherwise);

export function BackButton({ onPress = () => goBack() }: { onPress?: () => void }) {
  const c = useColors();
  return (
    <RoundButton label={fr.back} onPress={onPress}>
      <Svg width={22} height={22}><Path d="M13.5 4L6.5 11l7 7" stroke={c.ink} strokeWidth={2.4} strokeLinecap="round" strokeLinejoin="round" fill="none" /></Svg>
    </RoundButton>
  );
}

/** Haut d'une page ouverte par-dessus les onglets. */
export function PageTitle({ title, onBack }: { title?: string; onBack?: () => void }) {
  const { top } = useSafeAreaInsets();
  return (
    <View style={[styles.pageTitle, { paddingTop: top + 8 }]}>
      <BackButton onPress={onBack} />
      {title && <T size="title" numberOfLines={1} adjustsFontSizeToFit style={{ flex: 1 }}>{title}</T>}
    </View>
  );
}

/** Un libellé à gauche, sa valeur à droite. */
export function Line({ label, value, last }: { label: ReactNode; value: string; last?: boolean }) {
  const c = useColors();
  return (
    <View accessible style={[styles.line, !last && { borderBottomWidth: 1, borderBottomColor: c.line }]}>
      <T style={{ flex: 1 }}>{label}</T>
      <T size="number">{value}</T>
    </View>
  );
}

/** Un trajet dans une liste. */
export function RideLine({ trace, title, detail, value, note, onPress }: {
  trace: Trace; title: string; detail: string; value: string; note?: string; onPress?: () => void;
}) {
  const { fontScale } = useWindowDimensions();
  return (
    <Pressable
      accessible
      accessibilityRole={onPress ? 'button' : undefined}
      disabled={!onPress}
      onPress={onPress}
      style={({ pressed }) => [styles.ride, pressed && { opacity: 0.6 }]}
    >
      {fontScale < 1.4 && <Trail trace={trace} width={48} height={48} line={2.2} pad={4} />}
      <View style={{ flex: 1 }}>
        <T strong>{title}</T>
        <T size="small" soft>{detail}</T>
      </View>
      <View style={{ alignItems: 'flex-end' }}>
        <T size="number">{value}</T>
        {note && <T size="small" soft>{note}</T>}
      </View>
    </Pressable>
  );
}

export function Rule() {
  const c = useColors();
  return <View style={{ height: 1, backgroundColor: c.line }} />;
}

const styles = StyleSheet.create({
  pageTitle: { flexDirection: 'row', alignItems: 'center', gap: 14, paddingBottom: 12, paddingHorizontal: space.page },
  line: { flexDirection: 'row', alignItems: 'center', gap: 16, paddingVertical: 11 },
  ride: { flexDirection: 'row', alignItems: 'center', gap: 14, paddingVertical: 12, minHeight: space.tap },
});
