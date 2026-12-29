import { router, Tabs } from 'expo-router';
import { useEffect, type ComponentProps } from 'react';
import { Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Svg, { Path } from 'react-native-svg';
import { km } from '../../domain/format';
import { fr } from '../../i18n/fr';
import { forgetOpenedRide, social, useOpenedRide } from '../../services';
import { BottomEdge } from '../../ui/Edges';
import { Glass } from '../../ui/Glass';
import { T } from '../../ui/text';
import { tabBar, useColors } from '../../ui/theme';
import { isLocked, useLive } from '../../ui/useLive';

const icons: Record<string, string> = {
  index: 'M9 5L5 23M19 5l4 18M14 6v3M14 12.5v3M14 19v3',
  potes: 'M10 13a4 4 0 1 0 0-8a4 4 0 0 0 0 8M3 23c0-4 3-6 7-6s7 2 7 6M18.500 5.500a4 4 0 0 1 0 7M21 17.500c2.500.800 4 2.700 4 5.500',
  profil: 'M14 13a4.500 4.500 0 1 0 0-9a4.500 4.500 0 0 0 0 9M5 24c0-4.500 4-7 9-7s9 2.500 9 7',
};

export default function TabsLayout() {
  const c = useColors();
  const locked = isLocked(useLive());

  useEffect(() => {
    if (locked) router.dismissTo('/');
  }, [locked]);

  // On a touché la notification « Trajet terminé » : elle mène à son bilan.
  const opened = useOpenedRide();
  useEffect(() => {
    if (opened === null) return;
    forgetOpenedRide();
    router.push({ pathname: '/trajet/[id]', params: { id: opened } });
  }, [opened]);

  return (
    <Tabs tabBar={(props) => (locked ? null : <Bar {...props} />)} screenOptions={{ headerShown: false, sceneStyle: { backgroundColor: c.ground } }}>
      <Tabs.Screen name="index" options={{ title: fr.tabs.ride }} />
      <Tabs.Screen name="potes" options={{ title: fr.tabs.friends, href: social ? undefined : null }} />
      <Tabs.Screen name="profil" options={{ title: fr.tabs.me }} />
    </Tabs>
  );
}

/** Barre d'onglets en verre, posée au-dessus du contenu. */
function Bar({ state, descriptors, emitter, navigateToTab }: Parameters<NonNullable<ComponentProps<typeof Tabs>['tabBar']>>[0]) {
  const c = useColors();
  const { bottom } = useSafeAreaInsets();
  const live = useLive();
  return (
    <>
      {state.routes[state.index].name !== 'index' && <BottomEdge />}
      <View pointerEvents="box-none" style={[styles.place, { bottom: tabBar.below(bottom) }]}>
        <Glass radius={tabBar.height / 2} style={styles.bar} accessibilityRole="tablist">
          {state.routes.map((route, i) => {
            // Sans comptes, l'onglet Potes ne mènerait à rien.
            if (route.name === 'potes' && !social) return null;
            const on = state.index === i;
            // Un trajet en cours se voit depuis les autres onglets.
            const ongoing = route.name === 'index' && !on && live ? km(live.distanceM) : null;
            const press = () => {
              const e = emitter.emit({ type: 'tabPress', target: route.key, canPreventDefault: true });
              if (!on && !e.defaultPrevented) navigateToTab(route.key);
            };
            return (
              <Pressable key={route.key} accessibilityRole="tab" accessibilityLabel={ongoing ? fr.ride.ongoing(ongoing) : undefined} accessibilityState={{ selected: on }} aria-selected={on} onPress={press} style={styles.tab}>
                <Svg width={26} height={26} viewBox="0 0 28 28">
                  <Path d={icons[route.name]} stroke={ongoing ? c.accent : on ? c.ink : c.soft} strokeWidth={2.2} strokeLinecap="round" fill="none" />
                </Svg>
                <T size="small" strong={on || ongoing !== null} maxFontSizeMultiplier={1.1} color={ongoing ? c.accent : on ? c.ink : c.soft} style={styles.label}>
                  {ongoing ?? descriptors[route.key].options.title}
                </T>
              </Pressable>
            );
          })}
        </Glass>
      </View>
    </>
  );
}

const styles = StyleSheet.create({
  place: { position: 'absolute', left: 0, right: 0, alignItems: 'center' },
  bar: { height: tabBar.height, flexDirection: 'row', paddingHorizontal: 10 },
  tab: { width: 92, alignItems: 'center', justifyContent: 'center' },
  label: { fontSize: 12, lineHeight: 16 },
});
