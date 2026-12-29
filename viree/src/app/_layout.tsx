import { InstrumentSans_400Regular } from '@expo-google-fonts/instrument-sans/400Regular';
import { InstrumentSans_600SemiBold } from '@expo-google-fonts/instrument-sans/600SemiBold';
import { useFonts } from 'expo-font';
import { Stack } from 'expo-router';
import * as SplashScreen from 'expo-splash-screen';
import { StatusBar } from 'expo-status-bar';
import { useEffect, useState } from 'react';
import { AppState } from 'react-native';
import { rides } from '../services';
import { useColors } from '../ui/theme';
import VireeTrace from '../../assets/VireeTrace.ttf';

void SplashScreen.preventAutoHideAsync();

export default function Layout() {
  const c = useColors();
  const [fonts, fontError] = useFonts({ InstrumentSans_400Regular, InstrumentSans_600SemiBold, VireeTrace });
  const [restored, setRestored] = useState(false);
  const ready = restored && (fonts || fontError !== null);

  useEffect(() => {
    // Si le GPS ne repart pas, l'écran de route propose de reprendre à la main.
    rides.restore().catch(() => {}).finally(() => setRestored(true));
    const sub = AppState.addEventListener('change', (state) => rides.setVisible(state !== 'background'));
    // Android peut rouvrir l'écran avant qu'on écoute : on lit aussi l'état du moment.
    rides.setVisible(AppState.currentState !== 'background');
    return () => sub.remove();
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
