import { useState } from 'react';
import { ScrollView, TextInput, View } from 'react-native';
import { fr } from '../i18n/fr';
import { store } from '../services';
import { readMe, writeMe } from '../social/me';
import { Button } from '../ui/controls';
import { goBack, PageTitle } from '../ui/Rows';
import { T } from '../ui/text';
import { font, space, useColors } from '../ui/theme';

export default function EditProfileScreen() {
  const [me, setMe] = useState(() => readMe(store));
  const save = () => {
    writeMe(store, me);
    goBack('/profil');
  };
  return (
    <ScrollView keyboardShouldPersistTaps="handled">
      <PageTitle title={fr.profile.edit} />
      <View style={{ paddingHorizontal: space.page, gap: 18, paddingTop: 8 }}>
        <Field label={fr.profile.name} value={me.name} onChange={(name) => setMe({ ...me, name })} complete="name" />
        <Field label={fr.profile.machine} value={me.machine} onChange={(machine) => setMe({ ...me, machine })} />
        <Button label={fr.profile.save} onPress={save} />
      </View>
    </ScrollView>
  );
}

function Field({ label, value, onChange, complete }: { label: string; value: string; onChange: (v: string) => void; complete?: 'name' }) {
  const c = useColors();
  return (
    <View style={{ gap: 6 }}>
      <T size="small" soft>{label}</T>
      <TextInput
        accessibilityLabel={label}
        value={value}
        onChangeText={onChange}
        maxLength={40}
        autoComplete={complete ?? 'off'}
        autoCapitalize="words"
        returnKeyType="done"
        style={{ minHeight: space.tap, borderRadius: 12, borderWidth: 1, borderColor: c.known, backgroundColor: c.surface, color: c.ink, paddingHorizontal: 14, fontFamily: font.text, fontSize: 17 }}
      />
    </View>
  );
}
