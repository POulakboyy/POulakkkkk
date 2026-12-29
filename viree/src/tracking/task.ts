import * as Location from 'expo-location';
import * as TaskManager from 'expo-task-manager';
import { fr } from '../i18n/fr';
import { theme } from '../ui/theme';
import { LocationDenied, LocationOff, type FixSource, type RawFix } from './controller';
import { askNotifications } from './notify';

const TASK = 'viree-trajet';

const toFix = ({ timestamp, coords: c }: Location.LocationObject): RawFix => ({
  t: Math.round(timestamp),
  lat: c.latitude,
  lon: c.longitude,
  acc: c.accuracy,
  speed: c.speed,
});

/** À appeler au chargement de l'appli : le téléphone peut la réveiller sans ouvrir d'écran. */
export function listenToLocation(onFixes: (fixes: RawFix[]) => void) {
  TaskManager.defineTask<{ locations?: Location.LocationObject[] }>(TASK, async ({ data, error }) => {
    if (error) {
      console.warn('Suivi interrompu', error.message);
      return;
    }
    onFixes((data?.locations ?? []).map(toFix));
  });
}

/**
 * GPS du téléphone. Le trajet est lancé à la main, écran allumé : l'autorisation « Lorsque l'app est
 * active » suffit alors pour continuer téléphone verrouillé, sur iPhone comme sur Android.
 */
export const phoneSource: FixSource = {
  async start() {
    // En premier : sur iPhone, une localisation coupée partout passe sinon pour un refus.
    if (!(await Location.hasServicesEnabledAsync())) throw new LocationOff();
    const permission = await Location.requestForegroundPermissionsAsync();
    const vague = permission.ios?.accuracy === 'reduced' || permission.android?.accuracy === 'coarse';
    if (!permission.granted || vague) throw new LocationDenied();
    // Avant le départ : Android n'affiche plus la notification de suivi si on l'autorise après.
    await askNotifications().catch(() => {});
    await Location.startLocationUpdatesAsync(TASK, {
      accuracy: Location.Accuracy.BestForNavigation,
      activityType: Location.ActivityType.AutomotiveNavigation,
      timeInterval: 1000,
      distanceInterval: 0,
      // Écran éteint, les positions arrivent par paquets : Android en perd si chacune réveille l'appli.
      deferredUpdatesInterval: 10_000,
      pausesUpdatesAutomatically: false,
      showsBackgroundLocationIndicator: true,
      foregroundService: {
        notificationTitle: fr.tracking.title,
        notificationBody: fr.tracking.body,
        notificationColor: theme.light.trail[1],
      },
    });
  },
  async stop() {
    if (await this.isRunning()) await Location.stopLocationUpdatesAsync(TASK);
  },
  isRunning: () => Location.hasStartedLocationUpdatesAsync(TASK),
};
