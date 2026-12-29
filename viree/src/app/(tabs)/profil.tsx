import { router, useFocusEffect } from 'expo-router';
import { useCallback, useState } from 'react';
import { ScrollView, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { capital, day, duration, km } from '../../domain/format';
import { FIRST_ROAD } from '../../domain/trace';
import { fr } from '../../i18n/fr';
import { store } from '../../services';
import { publicStats, readMe } from '../../social/me';
import { useSocial } from '../../social/useSocial';
import { Button, PlainButton } from '../../ui/controls';
import { TopEdge } from '../../ui/Edges';
import { Counts, ProfileHead, PublicFigures, Section } from '../../ui/ProfileHead';
import { RideLine, Rule } from '../../ui/Rows';
import { T } from '../../ui/text';
import { space, tabSpace } from '../../ui/theme';

const load = () => ({ me: readMe(store), rows: store.listRides(), now: Date.now() });

export default function ProfileScreen() {
  const insets = useSafeAreaInsets();
  const social = useSocial();
  const [{ me, rows, now }, setLoaded] = useState(load);
  useFocusEffect(useCallback(() => setLoaded(load()), []));

  // Mon portrait : ma route la plus sinueuse.
  const best = rows.reduce((a, r) => (a && a.windingM >= r.windingM ? a : r), rows[0]);
  const people = social?.people() ?? [];

  return (
    <View style={{ flex: 1 }}>
      <ScrollView contentContainerStyle={{ paddingHorizontal: space.page, paddingTop: insets.top + 16, paddingBottom: tabSpace(insets.bottom) + 16, gap: 20 }}>
        <ProfileHead name={me.name || fr.profile.unnamed} machine={me.machine || fr.profile.unnamedMachine} trace={best?.trace ?? FIRST_ROAD} />
        {social && (
          <Counts
            followers={people.filter((p) => p.followsMe).length}
            following={people.filter((p) => p.relation === 'following').length}
            onPress={(list) => router.push({ pathname: '/personnes/[liste]', params: { liste: list } })}
          />
        )}
        <Button quiet label={fr.profile.edit} onPress={() => router.push('/modifier')} />
        <View>
          {rows.length > 0 ? <PublicFigures stats={publicStats(rows, now)} now={now} /> : <T>{fr.profile.noStats}</T>}
          <T size="small" soft style={{ marginTop: 8 }}>{social ? fr.profile.private : fr.profile.closed}</T>
        </View>
        {rows.length > 0 && (
          <Section title={fr.profile.mine}>
            {rows.slice(0, 3).map((r, i) => (
              <View key={r.id}>
                {i > 0 && <Rule />}
                <RideLine
                  trace={r.trace}
                  title={capital(day(r.startedAt))}
                  detail={`${fr.vehicle[r.vehicle]}, ${duration(r.movingMs)} ${fr.trips.moving}`}
                  value={km(r.distanceM)}
                  onPress={() => router.push({ pathname: '/trajet/[id]', params: { id: r.id } })}
                />
              </View>
            ))}
            <PlainButton label={fr.profile.all} onPress={() => router.push('/trajets')} />
          </Section>
        )}
      </ScrollView>
      <TopEdge />
    </View>
  );
}
