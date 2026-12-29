import { View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Svg, { Defs, LinearGradient, Rect, Stop } from 'react-native-svg';
import { tabSpace, useColors } from './theme';

/** Sous l'heure et la batterie : la liste ne passe pas derrière. */
export function TopEdge() {
  const c = useColors();
  const { top } = useSafeAreaInsets();
  return <View pointerEvents="none" style={{ position: 'absolute', top: 0, left: 0, right: 0, height: top, backgroundColor: c.ground }} />;
}

/** Sous la barre d'onglets : le contenu s'efface au lieu de dépasser de chaque côté. */
export function BottomEdge() {
  const c = useColors();
  const { bottom } = useSafeAreaInsets();
  return (
    <View pointerEvents="none" style={{ position: 'absolute', bottom: 0, left: 0, right: 0, height: tabSpace(bottom) + 16 }}>
      <Svg width="100%" height="100%">
        <Defs>
          <LinearGradient id="edge" x1="0" y1="0" x2="0" y2="1">
            <Stop offset="0" stopColor={c.ground} stopOpacity={0} />
            <Stop offset="0.5" stopColor={c.ground} stopOpacity={0.94} />
            <Stop offset="1" stopColor={c.ground} />
          </LinearGradient>
        </Defs>
        <Rect width="100%" height="100%" fill="url(#edge)" />
      </Svg>
    </View>
  );
}
