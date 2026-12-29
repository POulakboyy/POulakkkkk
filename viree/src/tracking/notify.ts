import * as Notifications from 'expo-notifications';
import { Platform } from 'react-native';
import { fr } from '../i18n/fr';
import type { Notifier } from './controller';

const CHANNEL = 'trajet';
const ID = 'trajet';
const SILENCE = 'silence';
const SILENCE_S = 15 * 60;
const REARM_MS = 60_000;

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

/** L'une après l'autre : annuler ne doit pas passer devant une programmation encore en cours. */
let queue: Promise<unknown> = Promise.resolve();
const later = (work: () => Promise<unknown>) => {
  queue = queue.then(work).catch(() => {});
};

function send(content: { title: string; body: string }, rideId?: number) {
  later(() =>
    Notifications.scheduleNotificationAsync({
      identifier: ID,
      content: { ...content, data: rideId === undefined ? {} : { rideId } },
      trigger: Platform.OS === 'android' ? { channelId: CHANNEL } : null,
    }),
  );
}

let armedAt = 0;

export const phoneNotifier: Notifier = {
  askEnd: () => send(fr.notify.askEnd),
  resumed: () => send(fr.notify.resumed),
  autoEnded: (rideId) => send(fr.notify.autoEnded, rideId),
  clear: () => later(() => Notifications.dismissNotificationAsync(ID)),
  // Confié au téléphone : l'alerte part même si l'appli a été tuée, tant qu'elle n'est pas repoussée.
  watch() {
    if (Date.now() - armedAt < REARM_MS) return;
    armedAt = Date.now();
    later(() =>
      Notifications.scheduleNotificationAsync({
        identifier: SILENCE,
        content: fr.notify.silence,
        trigger: { type: Notifications.SchedulableTriggerInputTypes.TIME_INTERVAL, seconds: SILENCE_S, channelId: CHANNEL },
      }),
    );
  },
  unwatch() {
    armedAt = 0;
    later(() => Notifications.cancelScheduledNotificationAsync(SILENCE));
    later(() => Notifications.dismissNotificationAsync(SILENCE));
  },
};

/** Le trajet dont on vient de toucher la notification de fin. */
export function useOpenedRide(): number | null {
  const id = Notifications.useLastNotificationResponse()?.notification.request.content.data?.rideId;
  return typeof id === 'number' ? id : null;
}
export const forgetOpenedRide = () => Notifications.clearLastNotificationResponse();
