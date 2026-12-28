import { useSyncExternalStore } from 'react';
import { social } from '../services';
import type { Social } from './social';

const never = () => () => {};
const zero = () => 0;

/** Les comptes, ou `null` s'ils ne sont pas ouverts. Redessine l'écran à chaque changement. */
export function useSocial(): Social | null {
  useSyncExternalStore(social?.subscribe ?? never, social?.version ?? zero, social?.version ?? zero);
  return social;
}
