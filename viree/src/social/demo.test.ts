import { describe, expect, it } from 'vitest';
import { createDemoSocial } from './demo';

describe('aperçu des comptes', () => {
  it('ne montre dans le fil que les gens que je suis', () => {
    const social = createDemoSocial(Date.UTC(2026, 11, 28));
    const followed = social.people().filter((p) => p.relation === 'following').map((p) => p.id);
    expect(new Set(social.rides().map((r) => r.personId))).toEqual(new Set(followed));
  });

  it('demande avant de suivre, et retire du fil quand on arrête', () => {
    const social = createDemoSocial(Date.UTC(2026, 11, 28));
    social.toggleFollow('nora');
    expect(social.person('nora')!.relation).toBe('asked');
    social.toggleFollow('nora');
    expect(social.person('nora')!.relation).toBe('none');
    social.toggleFollow('camille');
    expect(social.rides().some((r) => r.personId === 'camille')).toBe(false);
  });

  it('compte un bravo une seule fois par personne', () => {
    const social = createDemoSocial(Date.UTC(2026, 11, 28));
    const { id, cheers } = social.rides()[0];
    social.toggleCheer(id);
    expect(social.rides()[0].cheers).toBe(cheers + 1);
    social.toggleCheer(id);
    expect(social.rides()[0].cheers).toBe(cheers);
  });
});
