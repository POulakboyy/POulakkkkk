import { openStore } from './storage/openStore';
import { RideController } from './tracking/controller';
import { askNotifications, phoneNotifier, prepareNotifications } from './tracking/notify';
import { listenToLocation, phoneSource } from './tracking/task';

export const store = openStore();
export const rides = new RideController(store, phoneSource, phoneNotifier);

listenToLocation((fixes) => rides.ingest(fixes));
void prepareNotifications().catch(() => {});

export { askNotifications };
