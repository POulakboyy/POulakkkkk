import { fr } from '../i18n/fr';
import type { Person } from '../social/social';
import { useSocial } from '../social/useSocial';
import { confirm } from './confirm';
import { Button } from './controls';

/** Suivre demande l'accord de la personne. Arrêter aussi se confirme : il faudrait redemander. */
export function FollowButton({ person, short }: { person: Person; short?: boolean }) {
  const social = useSocial();
  const label = {
    none: fr.profile.follow,
    asked: short ? fr.profile.askedShort : fr.profile.asked,
    following: short ? fr.profile.followed : fr.profile.unfollow,
  }[person.relation];
  const toggle = () => social?.toggleFollow(person.id);
  const press = () => (person.relation === 'following' ? confirm(fr.profile.stop(person.name), toggle) : toggle());
  return <Button compact={short} quiet={person.relation !== 'none'} label={label} onPress={press} />;
}
