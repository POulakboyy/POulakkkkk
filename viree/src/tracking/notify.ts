import * as Notifications from 'expo-notifications';
import { Platform } from 'react-native';
import { fr } from '../i18n/fr';
import type { Notifier } from './controller';

const CHANNEL = 'trajet';
const ID = 'trajet';

export async function prepareNotifications() {
  Notifications.setNotificationHandler({
    handleNotification: async () => ({
      shouldShowBanner: true,
      shouldShowList: true,
      shouldPlaySound: false,
      shouldSetBadge: false,
    }),
  });
  if (Platform.OS === 'android') {
    await Notifications.setNotificationChannelAsync(CHANNEL, {
      name: fr.notify.channel,
      // eslint-disable-next-line import/namespace -- bien exportée, mais le contrôle ne la voit pas
      importance: Notifications.AndroidImportance.DEFAULT,
    });
  }
}

/** Un refus n'empêche rien : le trajet se met en pause et se termine quand même tout seul. */
export async function askNotifications() {
  const { granted, canAskAgain } = await Notifications.getPermissionsAsync();
  if (!granted && canAskAgain) await Notifications.requestPermissionsAsync();
}

function send(content: { title: string; body: string }) {
  Notifications.scheduleNotificationAsync({
    identifier: ID,
    content,
    trigger: Platform.OS === 'android' ? { channelId: CHANNEL } : null,
  }).catch(() => {});
}

export const phoneNotifier: Notifier = {
  askEnd: () => send(fr.notify.askEnd),
  resumed: () => send(fr.notify.resumed),
  autoEnded: () => send(fr.notify.autoEnded),
  clear: () => void Notifications.dismissNotificationAsync(ID).catch(() => {}),
};
