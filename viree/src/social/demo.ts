import type { Trace } from '../domain/trace';
import type { Person, SharedRide, Social } from './social';

/** Aperçu dans le navigateur : personnes et trajets inventés, en mémoire. */
export function createDemoSocial(now: number): Social {
  const DAY = 24 * 3_600_000;
  let version = 0;
  const listeners = new Set<() => void>();
  const changed = () => {
    version++;
    for (const fn of listeners) fn();
  };

  const person = (
    id: string, name: string, machine: string, seed: number, relation: Person['relation'], followsMe: boolean,
    followers: number, following: number, monthlyKm: number[],
  ): Person => {
    const km = monthlyKm.reduce((a, b) => a + b, 0);
    return {
      id, name, machine, relation, followsMe, followers, following, trace: road(seed),
      stats: { months: monthlyKm.map((m) => m * 1000), rides: Math.round(km / 58), points: Math.round(km * 2.3), windingM: km * 380 },
    };
  };
  const people: Person[] = [
    person('camille', 'Camille Roche', 'Triumph Street Triple', 3, 'following', true, 64, 51, [40, 0, 210, 380, 520, 690, 840, 760, 590, 410, 180, 96]),
    person('yanis', 'Yanis Benali', 'Yamaha MT-09', 11, 'following', true, 38, 45, [0, 0, 90, 240, 410, 560, 610, 830, 420, 260, 120, 70]),
    person('lea', 'Léa Fontaine', 'Mazda MX-5', 23, 'following', false, 122, 30, [310, 280, 350, 420, 480, 510, 390, 620, 540, 470, 330, 290]),
    person('jules', 'Jules Peeters', 'Kawasaki Z650', 31, 'asked', false, 17, 24, [0, 0, 0, 120, 260, 330, 480, 390, 300, 140, 60, 0]),
    person('nora', 'Nora Lindt', 'Honda CB500X', 47, 'none', true, 29, 33, [60, 40, 180, 260, 340, 420, 700, 910, 380, 220, 90, 40]),
    person('mateo', 'Matéo Garnier', 'BMW R nineT', 59, 'none', true, 86, 40, [20, 0, 160, 310, 450, 620, 590, 540, 610, 330, 140, 30]),
  ];
  const rides: SharedRide[] = (
    [
      ['camille', 1, 142, 0.52, 5, 12], ['lea', 2, 88, 0.34, 71, 9], ['yanis', 4, 63, 0.61, 83, 4],
      ['camille', 8, 97, 0.44, 97, 15], ['nora', 9, 210, 0.47, 113, 6], ['yanis', 15, 118, 0.38, 131, 7],
      ['mateo', 16, 76, 0.55, 149, 11], ['lea', 19, 54, 0.29, 163, 3], ['jules', 38, 41, 0.4, 179, 2],
    ] as const
  ).map(([personId, days, km, winding, seed, cheers]) => ({
    id: `${personId}-${days}`, personId, startedAt: now - days * DAY, distanceM: km * 1000, windingM: km * 1000 * winding,
    trace: road(seed), cheers, cheered: false,
  }));

  return {
    subscribe(fn) {
      listeners.add(fn);
      return () => void listeners.delete(fn);
    },
    version: () => version,
    people: () => people,
    person: (id) => people.find((p) => p.id === id) ?? null,
    rides: (id) => rides.filter((r) => (id ? r.personId === id : people.find((p) => p.id === r.personId)?.relation === 'following')),
    toggleFollow(id) {
      const p = people.find((x) => x.id === id);
      if (!p) return;
      if (p.relation === 'following') p.followers--;
      p.relation = p.relation === 'none' ? 'asked' : 'none';
      changed();
    },
    toggleCheer(id) {
      const r = rides.find((x) => x.id === id);
      if (!r) return;
      r.cheered = !r.cheered;
      r.cheers += r.cheered ? 1 : -1;
      changed();
    },
  };
}

/** Une route plausible : de longues courbes, avec quelques passages serrés. */
function road(seed: number): Trace {
  let n = seed * 7919 + 17;
  const random = () => (n = (n * 48271) % 2147483647) / 2147483647;
  let [x, y, heading, bend] = [0, 0, random() * 6.28, 0];
  const points: [number, number][] = [[0, 0]];
  const drift = (random() < 0.5 ? -1 : 1) * (0.05 + random() * 0.05);
  for (let i = 0; i < 70; i++) {
    const tight = Math.sin(i / 9 + seed) > 0.45;
    bend = bend * 0.55 + (random() - 0.5) * (tight ? 1.7 : 0.45);
    heading += bend + drift;
    x += Math.cos(heading);
    y += Math.sin(heading);
    points.push([x, y]);
  }
  const [xs, ys] = [points.map((p) => p[0]), points.map((p) => p[1])];
  const [x0, y0] = [Math.min(...xs), Math.min(...ys)];
  const size = Math.max(Math.max(...xs) - x0, Math.max(...ys) - y0);
  return points.map(([a, b]) => [(a - x0) / size, (b - y0) / size]);
}
