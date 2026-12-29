import type { RideSummary } from './domain/types';
import { summarize } from './domain/summary';
import { Sim } from './domain/testing/simulate';
import { createDemoSocial } from './social/demo';
import { writeMe } from './social/me';
import type { Social } from './social/social';
import { createMemoryStore } from './storage/memoryStore';
import { RideController, type FixSource } from './tracking/controller';

/** Aperçu dans le navigateur : trajets inventés, GPS simulé et accéléré. Rien n'est réel. */
export const store = createMemoryStore();

function winding(sim: Sim, bends: number, kmh: number) {
  for (let i = 0; i < bends; i++) {
    sim.arc(kmh, (i % 2 ? 1 : -1) * (60 + ((i * 37) % 90)), 40 + ((i * 53) % 60)).straight(kmh, 40 + ((i * 71) % 140));
  }
  return sim;
}

function demo(daysAgo: number, vehicle: 'moto' | 'voiture', ride: (s: Sim) => Sim) {
  const at = new Date();
  at.setDate(at.getDate() - daysAgo);
  at.setHours(9, 12, 0, 0);
  const sim = new Sim(at.getTime());
  sim.pos = { lat: 45, lon: -30 + daysAgo / 50 };
  sim.noiseM = 2;
  ride(sim);
  const { id } = store.startRide(vehicle, sim.t0);
  const r = summarize(sim.fixes, sim.t0, {
    knownCells: (c) => store.knownCells(c),
    riddenBetween: (from, to) => store.distanceBetween(from, to),
  })!;
  store.finishRide(id, r.summary, r.cells);
}

demo(9, 'voiture', (s) => s.straight(50, 3_000).arc(70, 900, 70).straight(118, 21_000).arc(118, -9_000, 60).straight(118, 12_000).still(500).arc(70, 1_500, 80).straight(70, 7_000));
demo(4, 'moto', (s) => winding(winding(s.straight(80, 4_000), 26, 62).arc(80, 1_800, 130), 34, 62).still(900).arc(88, -2_600, 95).straight(88, 6_000));
demo(1, 'moto', (s) => {
  winding(s.straight(50, 2_000).arc(90, 3_200, 100).straight(90, 3_000), 40, 66).arc(80, -2_200, 150).still(420);
  winding(s.straight(112, 1_200), 44, 70).arc(84, 2_600, 165).straight(84, 4_000);
  return winding(s, 40, 70).arc(84, -3_000, 110).straight(84, 2_500);
});

// Le reste de l'année : ces trois trajets, redatés.
const templates = [1, 2, 3].map((id) => store.getRide(id)!);
[6, 0, 2, 5, 7, 9, 12, 11, 8, 5, 3].forEach((count, month) => {
  for (let i = 0; i < count; i++) {
    const { vehicle, summary } = templates[(i * 2 + month) % 3];
    const at = new Date();
    at.setMonth(at.getMonth() - 11 + month, 2 + i * 2);
    at.setHours(9 + (i % 6), (i * 17) % 60, 0, 0);
    const by = at.getTime() - summary.startedAt;
    store.finishRide(store.startRide(vehicle, at.getTime()).id, moved(summary, by), []);
  }
});

function moved(s: RideSummary, by: number): RideSummary {
  return {
    ...s,
    startedAt: s.startedAt + by,
    endedAt: s.endedAt + by,
    top: s.top && { ...s.top, t: s.top.t + by },
    stops: s.stops.map((x) => ({ ...x, from: x.from + by, to: x.to + by })),
    path: s.path.map((p) => ({ ...p, t: p.t + by })),
  };
}

writeMe(store, { name: 'Alex Morel', machine: 'Yamaha MT-07' });
export const social: Social | null = createDemoSocial(Date.now()) as Social | null;

const SPEEDUP = 20;
let timer: ReturnType<typeof setInterval> | null = null;
let sim: Sim;

const source: FixSource = {
  async start() {
    sim = new Sim(Date.now());
    sim.noiseM = 2;
    let i = 0;
    timer = setInterval(() => {
      const before = sim.fixes.length;
      if (i++ % 9 < 5) winding(sim, 1, 68);
      else sim.straight(84, 420);
      rides.ingest(sim.fixes.slice(before));
    }, 20_000 / SPEEDUP);
  },
  async stop() {
    if (timer) clearInterval(timer);
    timer = null;
  },
  isRunning: async () => timer !== null,
};

const silent = () => {};
export const rides = new RideController(store, source, {
  askEnd: silent, resumed: silent, autoEnded: silent, clear: silent, watch: silent, unwatch: silent,
});
export const useOpenedRide = (): number | null => null;
export const forgetOpenedRide = silent;
