import { fr } from '../i18n/fr';
import type { Person } from '../social/social';
import { useSocial } from '../social/useSocial';
import { Button } from './controls';

/** Suivre demande l'accord de la personne. Toucher à nouveau annule. */
export function FollowButton({ person, short }: { person: Person; short?: boolean }) {
  const social = useSocial();
  const label = {
    none: fr.profile.follow,
    asked: short ? fr.profile.askedShort : fr.profile.asked,
    following: short ? fr.profile.followed : fr.profile.unfollow,
  }[person.relation];
  return <Button compact={short} quiet={person.relation !== 'none'} label={label} onPress={() => social?.toggleFollow(person.id)} />;
}
