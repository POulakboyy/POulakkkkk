import { router, useLocalSearchParams } from 'expo-router';
import { useState } from 'react';
import { FlatList, Pressable, StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { fr } from '../../i18n/fr';
import { useSocial } from '../../social/useSocial';
import { Avatar } from '../../ui/Avatar';
import { FollowButton } from '../../ui/FollowButton';
import { PageTitle, Rule } from '../../ui/Rows';
import { T } from '../../ui/text';
import { space } from '../../ui/theme';

/** Mes abonnés, ou les gens que je suis. */
export default function PeopleScreen() {
  const insets = useSafeAreaInsets();
  const { liste } = useLocalSearchParams<{ liste: string }>();
  const social = useSocial();
  const mine = liste === 'abonnes';
  // La liste reste la même tant que l'écran est ouvert : arrêter de suivre par erreur se rattrape.
  const [ids] = useState(() => social?.people().filter((p) => (mine ? p.followsMe : p.relation !== 'none')).map((p) => p.id) ?? []);
  const people = ids.map((id) => social!.person(id)).filter((p) => p !== null);

  return (
    <View style={{ flex: 1 }}>
      <PageTitle title={mine ? fr.profile.followersTitle : fr.profile.followingTitle} />
      <FlatList
        data={people}
        extraData={social?.version()}
        keyExtractor={(p) => p.id}
        contentContainerStyle={{ paddingHorizontal: space.page, paddingBottom: insets.bottom + 24 }}
        ListEmptyComponent={<T soft>{fr.profile.noFollowers}</T>}
        ItemSeparatorComponent={Rule}
        renderItem={({ item }) => (
          <View style={styles.row}>
            <Pressable
              accessibilityRole="button"
              onPress={() => router.push({ pathname: '/personne/[id]', params: { id: item.id } })}
              style={({ pressed }) => [styles.who, pressed && { opacity: 0.6 }]}
            >
              <Avatar trace={item.trace} size={46} />
              <View style={{ flex: 1 }}>
                <T strong numberOfLines={1}>{item.name}</T>
                <T size="small" soft numberOfLines={1}>{item.machine}</T>
              </View>
            </Pressable>
            <FollowButton short person={item} />
          </View>
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  row: { flexDirection: 'row', alignItems: 'center', gap: 12, paddingVertical: 11 },
  who: { flex: 1, flexDirection: 'row', alignItems: 'center', gap: 12 },
});
