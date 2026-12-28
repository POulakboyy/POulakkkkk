import { dayBounds } from './domain/stats';
import { summarize } from './domain/summary';
import { Sim } from './domain/testing/simulate';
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
    alreadyTodayM: store.distanceBetween(...dayBounds(sim.t0)),
  })!;
  store.finishRide(id, r.summary, r.cells);
}

demo(9, 'voiture', (s) => s.straight(50, 4_000).straight(118, 46_000).still(500).straight(70, 9_000));
demo(4, 'moto', (s) => winding(s.straight(80, 6_000), 60, 62).still(900).straight(88, 12_000));
demo(1, 'moto', (s) => {
  winding(s.straight(50, 3_000).straight(90, 14_000), 90, 66).still(420);
  return winding(s.straight(90, 9_000).straight(112, 1_200).straight(84, 7_000), 70, 70);
});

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
  askEnd: silent, resumed: silent, autoEnded: silent, clear: silent,
});
export async function askNotifications() {}
