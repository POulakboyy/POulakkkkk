import { useState } from 'react';
import { ScrollView, TextInput, View } from 'react-native';
import { fr } from '../i18n/fr';
import { store } from '../services';
import { readMe, writeMe } from '../social/me';
import { Button } from '../ui/controls';
import { goBack, PageTitle } from '../ui/Rows';
import { T } from '../ui/text';
import { font, radius, space, useColors } from '../ui/theme';

export default function EditProfileScreen() {
  const [me, setMe] = useState(() => readMe(store));
  // Enregistré à chaque lettre : revenir en arrière ne perd rien.
  const change = (part: Partial<typeof me>) => {
    const next = { ...me, ...part };
    setMe(next);
    writeMe(store, next);
  };
  const done = () => goBack('/profil');
  return (
    <View style={{ flex: 1 }}>
      <PageTitle title={fr.profile.edit} />
      <ScrollView keyboardShouldPersistTaps="handled">
        <View style={{ paddingHorizontal: space.page, gap: 18, paddingTop: 8 }}>
          <Field label={fr.profile.name} value={me.name} onChange={(name) => change({ name })} onDone={done} complete="name" />
          <Field label={fr.profile.machine} value={me.machine} onChange={(machine) => change({ machine })} onDone={done} />
          <Button label={fr.profile.done} onPress={done} />
        </View>
      </ScrollView>
    </View>
  );
}

function Field({ label, value, onChange, onDone, complete }: {
  label: string; value: string; onChange: (v: string) => void; onDone: () => void; complete?: 'name';
}) {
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
        onSubmitEditing={onDone}
        style={{ minHeight: space.tap, borderRadius: radius.control, borderWidth: 1, borderColor: c.soft, backgroundColor: c.surface, color: c.ink, paddingHorizontal: 14, fontFamily: font.text, fontSize: 17 }}
      />
    </View>
  );
}
