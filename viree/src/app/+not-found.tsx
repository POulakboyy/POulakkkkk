import { router } from 'expo-router';
import { View } from 'react-native';
import { fr } from '../i18n/fr';
import { PlainButton } from '../ui/controls';
import { PageTitle } from '../ui/Rows';
import { T } from '../ui/text';
import { space } from '../ui/theme';

export default function NotFoundScreen() {
  return (
    <View>
      <PageTitle title={fr.notFound.title} />
      <View style={{ paddingHorizontal: space.page }}>
        <T>{fr.notFound.body}</T>
        <PlainButton label={fr.notFound.home} onPress={() => router.replace('/')} />
      </View>
    </View>
  );
}
