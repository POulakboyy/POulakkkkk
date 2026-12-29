import { Redirect, router } from 'expo-router';
import { useState } from 'react';
import { FlatList, Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Svg, { Path } from 'react-native-svg';
import { capital, day, integer, km } from '../../domain/format';
import { fr } from '../../i18n/fr';
import type { Person, SharedRide } from '../../social/social';
import { useSocial } from '../../social/useSocial';
import { Avatar } from '../../ui/Avatar';
import { TopEdge } from '../../ui/Edges';
import { Rule } from '../../ui/Rows';
import { T } from '../../ui/text';
import { radius, space, tabSpace, useColors } from '../../ui/theme';
import { Trail } from '../../ui/Trail';

/** Les trajets que mes potes ont choisi de partager, du plus récent au plus ancien. */
export default function FriendsScreen() {
  const insets = useSafeAreaInsets();
  const social = useSocial();
  if (!social) return <Redirect href="/" />;
  return (
    <View style={{ flex: 1 }}>
      <FlatList
        data={social.rides()}
        extraData={social.version()}
        keyExtractor={(r) => r.id}
        contentContainerStyle={{ paddingHorizontal: space.page, paddingTop: insets.top + 16, paddingBottom: tabSpace(insets.bottom) + 16 }}
        ListHeaderComponent={<T size="title" style={{ marginBottom: 6 }}>{fr.tabs.friends}</T>}
        ListEmptyComponent={<T soft>{fr.friends.empty}</T>}
        ItemSeparatorComponent={Rule}
        renderItem={({ item }) => <Shared ride={item} person={social.person(item.personId)!} onCheer={() => social.toggleCheer(item.id)} />}
      />
      <TopEdge />
    </View>
  );
}

function Shared({ ride, person, onCheer }: { ride: SharedRide; person: Person; onCheer: () => void }) {
  const c = useColors();
  const [width, setWidth] = useState(0);
  return (
    <View style={styles.ride} onLayout={(e) => setWidth(e.nativeEvent.layout.width)}>
      <Pressable
        accessibilityRole="button"
        onPress={() => router.push({ pathname: '/personne/[id]', params: { id: person.id } })}
        style={({ pressed }) => [styles.who, pressed && { opacity: 0.6 }]}
      >
        <Avatar trace={person.trace} size={42} />
        <View style={{ flex: 1 }}>
          <T strong>{person.name}</T>
          <T size="small" soft>{capital(day(ride.startedAt))}</T>
        </View>
      </Pressable>
      <Trail trace={ride.trace} width={width} height={190} line={4} pad={14} />
      <View style={styles.foot}>
        <View style={{ flex: 1 }}>
          <T size="figure">{km(ride.distanceM)}</T>
          <T size="small" soft>{fr.friends.winding(km(ride.windingM))}</T>
        </View>
        <Pressable
          accessibilityRole="button"
          accessibilityState={{ selected: ride.cheered }}
          accessibilityLabel={`${fr.friends.cheer}, ${integer(ride.cheers)}`}
          onPress={onCheer}
          style={({ pressed }) => [styles.cheer, { backgroundColor: c.line, opacity: pressed ? 0.7 : 1 }]}
        >
          <Svg width={18} height={18}>
            <Path d="M2.5 11.5L9 5l6.5 6.5" stroke={ride.cheered ? c.accent : c.soft} strokeWidth={2.6} strokeLinecap="round" strokeLinejoin="round" fill="none" />
          </Svg>
          <T size="small" strong color={c.ink}>{ride.cheered ? fr.friends.cheered : fr.friends.cheer}</T>
          <T size="small" soft>{integer(ride.cheers)}</T>
        </Pressable>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  ride: { paddingVertical: 16, gap: 8 },
  who: { flexDirection: 'row', alignItems: 'center', gap: 12, minHeight: 48 },
  foot: { flexDirection: 'row', alignItems: 'flex-end', gap: 12 },
  cheer: { flexDirection: 'row', alignItems: 'center', gap: 7, minHeight: 44, paddingHorizontal: 14, borderRadius: radius.control },
});
