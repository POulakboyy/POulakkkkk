import { router, Tabs } from 'expo-router';
import { useEffect, type ComponentProps } from 'react';
import { Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Svg, { Path } from 'react-native-svg';
import { fr } from '../../i18n/fr';
import { Glass } from '../../ui/Glass';
import { T } from '../../ui/text';
import { tabBar, useColors } from '../../ui/theme';
import { isLocked, useLive } from '../../ui/useLive';

const icons: Record<string, string> = {
  index: 'M9 4L4 24M19 4l5 20M14 5v3M14 13v3M14 21v3',
  trajets: 'M4 22c9 0 1-9 10-9s1-8 10-8',
};

export default function TabsLayout() {
  const c = useColors();
  const locked = isLocked(useLive());

  useEffect(() => {
    if (locked) router.dismissTo('/');
  }, [locked]);

  return (
    <Tabs tabBar={(props) => (locked ? null : <Bar {...props} />)} screenOptions={{ headerShown: false, sceneStyle: { backgroundColor: c.ground } }}>
      <Tabs.Screen name="index" options={{ title: fr.tabs.ride }} />
      <Tabs.Screen name="trajets" options={{ title: fr.tabs.trips }} />
    </Tabs>
  );
}

/** Barre d'onglets en verre, posée au-dessus du contenu. */
function Bar({ state, descriptors, emitter, navigateToTab }: Parameters<NonNullable<ComponentProps<typeof Tabs>['tabBar']>>[0]) {
  const c = useColors();
  const { bottom } = useSafeAreaInsets();
  return (
    <View pointerEvents="box-none" style={[styles.place, { bottom: tabBar.below(bottom) }]}>
      <Glass strong radius={tabBar.height / 2} style={styles.bar} accessibilityRole="tablist">
        {state.routes.map((route, i) => {
          const on = state.index === i;
          const press = () => {
            const e = emitter.emit({ type: 'tabPress', target: route.key, canPreventDefault: true });
            if (!on && !e.defaultPrevented) navigateToTab(route.key);
          };
          return (
            <Pressable key={route.key} accessibilityRole="tab" accessibilityState={{ selected: on }} aria-selected={on} onPress={press} style={[styles.tab, on && { backgroundColor: c.line }]}>
              <Svg width={26} height={26} viewBox="0 0 28 28">
                <Path d={icons[route.name]} stroke={on ? c.light : c.soft} strokeWidth={3} fill="none" />
              </Svg>
              <T size="label" maxFontSizeMultiplier={1.2} color={on ? c.ink : c.soft} style={styles.label}>{descriptors[route.key].options.title}</T>
            </Pressable>
          );
        })}
      </Glass>
    </View>
  );
}

const styles = StyleSheet.create({
  place: { position: 'absolute', left: 0, right: 0, alignItems: 'center' },
  bar: { height: tabBar.height, flexDirection: 'row', padding: 6, gap: 4 },
  tab: { flexDirection: 'row', alignItems: 'center', gap: 9, paddingHorizontal: 20, borderRadius: 27 },
  label: { fontSize: 17, lineHeight: 22 },
});
