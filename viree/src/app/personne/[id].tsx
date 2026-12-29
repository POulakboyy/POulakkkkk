import { useLocalSearchParams } from 'expo-router';
import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { capital, day, km } from '../../domain/format';
import { fr } from '../../i18n/fr';
import { useSocial } from '../../social/useSocial';
import { FollowButton } from '../../ui/FollowButton';
import { Counts, ProfileHead, PublicFigures, Section } from '../../ui/ProfileHead';
import { PageTitle, RideLine, Rule } from '../../ui/Rows';
import { T } from '../../ui/text';
import { space } from '../../ui/theme';

export default function PersonScreen() {
  const insets = useSafeAreaInsets();
  const { id } = useLocalSearchParams<{ id: string }>();
  const social = useSocial();
  const [now] = useState(Date.now);
  const person = social?.person(id) ?? null;

  if (!person) {
    return (
      <View>
        <PageTitle />
        <T style={{ paddingHorizontal: space.page }}>{fr.profile.missing}</T>
      </View>
    );
  }
  const rides = person.relation === 'following' ? social!.rides(person.id) : null;
  return (
    <View style={{ flex: 1 }}>
      <PageTitle />
      <ScrollView contentContainerStyle={{ paddingBottom: insets.bottom + 24 }}>
        <View style={{ paddingHorizontal: space.page, gap: 20 }}>
          <ProfileHead name={person.name} machine={person.machine} trace={person.trace} badge={person.followsMe ? fr.profile.followsMe : undefined} />
          <Counts followers={person.followers} following={person.following} />
          <FollowButton person={person} />
          <PublicFigures stats={person.stats} now={now} />
          <Section title={fr.profile.theirs}>
            {rides === null ? (
              <T soft>{person.relation === 'asked' ? fr.profile.hidden : fr.profile.followFirst}</T>
            ) : rides.length === 0 ? (
              <T soft>{fr.profile.noRides}</T>
            ) : (
              rides.map((r, i) => (
                <View key={r.id}>
                  {i > 0 && <Rule />}
                  <RideLine trace={r.trace} title={capital(day(r.startedAt))} detail={fr.friends.winding(km(r.windingM))} value={km(r.distanceM)} />
                </View>
              ))
            )}
          </Section>
        </View>
      </ScrollView>
    </View>
  );
}
