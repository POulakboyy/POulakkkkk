import { useLocalSearchParams } from 'expo-router';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { RouteMap } from '../../ui/RouteMap';
import { BackButton, goBack } from '../../ui/Rows';
import { space } from '../../ui/theme';
import { useTrip } from '../../ui/useTrip';

/** La carte d'un trajet en grand, à explorer du doigt. */
export default function TripMapScreen() {
  const insets = useSafeAreaInsets();
  const { id } = useLocalSearchParams<{ id: string }>();
  const { ride, marks } = useTrip(Number(id));
  return (
    <View style={StyleSheet.absoluteFill}>
      {ride && <RouteMap path={ride.summary.path} marks={marks} covered={{ top: insets.top + 40, bottom: insets.bottom }} />}
      <View style={{ position: 'absolute', left: space.page, top: insets.top + 8 }}>
        <BackButton onPress={() => goBack('/trajets')} />
      </View>
    </View>
  );
}
