import {
  Overpass_400Regular, Overpass_600SemiBold, Overpass_700Bold, Overpass_800ExtraBold, useFonts,
} from '@expo-google-fonts/overpass';
import { Stack } from 'expo-router';
import * as SplashScreen from 'expo-splash-screen';
import { StatusBar } from 'expo-status-bar';
import { useEffect, useState } from 'react';
import { rides } from '../services';
import { useColors } from '../ui/theme';

void SplashScreen.preventAutoHideAsync();

export default function Layout() {
  const c = useColors();
  const [fonts, fontError] = useFonts({ Overpass_400Regular, Overpass_600SemiBold, Overpass_700Bold, Overpass_800ExtraBold });
  const [restored, setRestored] = useState(false);
  const ready = restored && (fonts || fontError !== null);

  useEffect(() => {
    // Si le GPS ne repart pas, l'écran de route propose de reprendre à la main.
    rides.restore().catch(() => {}).finally(() => setRestored(true));
  }, []);
  useEffect(() => {
    if (ready) void SplashScreen.hideAsync();
  }, [ready]);

  if (!ready) return null;
  return (
    <>
      <StatusBar style="auto" />
      <Stack screenOptions={{ headerShown: false, contentStyle: { backgroundColor: c.ground } }} />
    </>
  );
}
