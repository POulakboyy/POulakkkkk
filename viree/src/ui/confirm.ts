import { Alert, Platform } from 'react-native';
import { fr } from '../i18n/fr';

/** Demande avant un geste qu'on ne peut pas annuler. */
export function confirm(text: { title: string; body: string; yes: string }, onYes: () => void) {
  if (Platform.OS === 'web') {
    if (window.confirm(`${text.title}\n${text.body}`)) onYes();
    return;
  }
  Alert.alert(text.title, text.body, [
    { text: fr.keep, style: 'cancel' },
    { text: text.yes, style: 'destructive', onPress: onYes },
  ]);
}
