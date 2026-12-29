import type { Social } from './social/social';
import { openStore } from './storage/openStore';
import { RideController } from './tracking/controller';
import { phoneNotifier, prepareNotifications } from './tracking/notify';
import { listenToLocation, phoneSource } from './tracking/task';

export const store = openStore();
export const rides = new RideController(store, phoneSource, phoneNotifier);

/** Les comptes ouvrent avec le serveur. D'ici là, rien n'est inventé sur le téléphone. */
export const social: Social | null = null as Social | null;

listenToLocation((fixes) => rides.ingest(fixes));
void prepareNotifications().catch(() => {});

export { forgetOpenedRide, useOpenedRide } from './tracking/notify';
