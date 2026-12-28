import { router, Tabs } from 'expo-router';
import { useEffect } from 'react';
import type { ColorValue } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Svg, { Path } from 'react-native-svg';
import { S } from '../../domain/settings';
import { fr } from '../../i18n/fr';
import { font, useColors } from '../../ui/theme';
import { useLive } from '../../ui/useLive';

function Icon({ d, color }: { d: string; color: ColorValue }) {
  return (
    <Svg width={28} height={28} viewBox="0 0 28 28">
      <Path d={d} stroke={color} strokeWidth={3} strokeLinecap="round" strokeLinejoin="round" fill="none" />
    </Svg>
  );
}
const RoadIcon = ({ color }: { color: ColorValue }) => <Icon color={color} d="M10 4L5 24M18 4l5 20M14 5v3M14 13v3M14 21v3" />;
const TripsIcon = ({ color }: { color: ColorValue }) => <Icon color={color} d="M5 22c8 0 1-9 9-9s1-8 9-8" />;

export default function TabsLayout() {
  const c = useColors();
  const { bottom } = useSafeAreaInsets();
  const live = useLive();
  const locked = live?.phase === 'moving' && live.speedMps > S.lockUiMps;

  // En roulant, il n'y a rien d'autre à regarder que la route.
  useEffect(() => {
    if (locked) router.dismissTo('/');
  }, [locked]);

  return (
    <Tabs
      screenOptions={{
        headerShown: false,
        sceneStyle: { backgroundColor: c.ground },
        tabBarActiveTintColor: c.road,
        tabBarInactiveTintColor: c.soft,
        tabBarLabelStyle: { fontFamily: font.semi, fontSize: 13 },
        tabBarStyle: { backgroundColor: c.panel, borderTopColor: c.line, height: 66 + bottom, paddingTop: 6, display: locked ? 'none' : 'flex' },
      }}
    >
      <Tabs.Screen name="index" options={{ title: fr.tabs.ride, tabBarIcon: RoadIcon }} />
      <Tabs.Screen name="trajets" options={{ title: fr.tabs.trips, tabBarIcon: TripsIcon }} />
    </Tabs>
  );
}
