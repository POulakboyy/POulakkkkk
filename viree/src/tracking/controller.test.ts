import { beforeEach, describe, expect, it } from 'vitest';
import { MIN, Sim } from '../domain/testing/simulate';
import { createSqlStore } from '../storage/sqlStore';
import type { RideStore } from '../storage/store';
import { nodeDb } from '../storage/testing';
import { RideController, type FixSource } from './controller';

class FakeSource implements FixSource {
  running = false;
  fail = false;
  async start() {
    if (this.fail) throw new Error('refusé');
    this.running = true;
  }
  async stop() {
    this.running = false;
  }
  isRunning = async () => this.running;
}

let store: RideStore;
let source: FakeSource;
let sent: string[];
let sim: Sim;
let app: RideController;

/** Nouvelle ouverture de l'appli, avec la même base. */
function launch() {
  const say = (s: string) => () => void sent.push(s);
  return new RideController(
    store, source,
    { askEnd: say('askEnd'), resumed: say('resumed'), autoEnded: say('autoEnded'), clear: () => {} },
    () => sim.t,
  );
}
/** Envoie les positions du simulateur par paquets, comme le téléphone. */
function feed(to: RideController) {
  for (let i = 0; i < sim.fixes.length; i += 7) to.ingest(sim.fixes.slice(i, i + 7));
  sim.fixes = [];
}

beforeEach(() => {
  store = createSqlStore(nodeDb());
  source = new FakeSource();
  sent = [];
  sim = new Sim();
  app = launch();
});

describe('contrôleur', () => {
  it('enregistre un trajet complet', async () => {
    let calls = 0;
    app.subscribe(() => calls++);
    await app.start('moto');
    expect(source.running).toBe(true);
    expect(app.snapshot()).toMatchObject({ phase: 'waiting', vehicle: 'moto', distanceM: 0 });
    sim.drive(90, 400);
    feed(app);
    expect(app.snapshot()!.distanceM).toBeGreaterThan(9_900);
    expect(app.snapshot()!.avgMps * 3.6).toBeCloseTo(90, 0);
    const { id } = await app.finish();
    expect(store.getRide(id!)!.summary.points.total).toBe(20);
    expect(source.running).toBe(false);
    expect(app.snapshot()).toBeNull();
    expect(calls).toBeGreaterThan(10);
  });

  it("n'enregistre pas un faux départ", async () => {
    await app.start('moto');
    sim.still(20);
    feed(app);
    expect(await app.finish()).toEqual({ id: null });
    expect(store.listRides()).toEqual([]);
    expect(store.activeRide()).toBeNull();
  });

  it("ne laisse rien derrière si la localisation est refusée, et permet d'essayer encore", async () => {
    source.fail = true;
    await expect(app.start('moto')).rejects.toThrow('refusé');
    expect(store.activeRide()).toBeNull();
    source.fail = false;
    await app.start('moto');
    expect(app.snapshot()).not.toBeNull();
  });

  it('ne démarre pas deux trajets sur un double appui', async () => {
    await Promise.all([app.start('moto'), app.start('moto')]);
    await app.finish();
    expect(store.activeRide()).toBeNull();
  });

  it("ignore une vieille position gardée en cache, et les positions sans trajet", async () => {
    app.ingest(new Sim(sim.t0 - 60 * MIN).drive(90, 5).fixes);
    await app.start('moto');
    app.ingest(new Sim(sim.t0 - 60 * MIN).drive(90, 5).fixes);
    expect(app.snapshot()!.position).toBeNull();
  });

  it('continue sans rien demander si l’appli redémarre en arrière-plan', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    feed(app);
    const reborn = launch();
    sim.drive(90, 200);
    feed(reborn);
    expect(reborn.snapshot()!.distanceM).toBeGreaterThan(9_900);
    await reborn.restore();
    expect(reborn.snapshot()!.interrupted).toBe(false);
  });

  it('propose de reprendre après une coupure, sans compter le trou', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    feed(app);
    source.running = false;
    sim.drive(90, 20 * 60, 0, true);
    const reborn = launch();
    await reborn.restore();
    expect(reborn.snapshot()!.interrupted).toBe(true);
    expect(source.running).toBe(false);
    await reborn.resume();
    expect(reborn.snapshot()!.interrupted).toBe(false);
    sim.drive(90, 200);
    feed(reborn);
    const { summary } = store.getRide((await reborn.finish()).id!)!;
    expect(summary.distanceM / 1000).toBeCloseTo(9.9, 0);
    expect(summary.movingMs / MIN).toBeCloseTo(6.6, 0);
    expect(summary.path.filter((p) => p.brk)).toHaveLength(1);
  });

  it('termine seul un trajet oublié depuis plus de 2 h', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    const end = sim.t;
    feed(app);
    sim.wait(125 * MIN);
    const reborn = launch();
    await reborn.restore();
    expect(reborn.snapshot()).toBeNull();
    expect(store.listRides()[0].endedAt).toBe(end);
    expect(source.running).toBe(false);
  });

  it('prévient à 10 min, puis termine à 2 h et coupe le GPS', async () => {
    await app.start('moto');
    sim.drive(90, 200).still(11 * 60);
    feed(app);
    expect(sent).toEqual(['askEnd']);
    sim.still(110 * 60);
    feed(app);
    await Promise.resolve();
    expect(sent).toEqual(['askEnd', 'autoEnded']);
    expect(source.running).toBe(false);
    expect(store.listRides()).toHaveLength(1);
  });

  it('voit la coupure même si des positions arrivent avant l’ouverture de l’écran', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    const cut = sim.t;
    feed(app);
    sim.drive(90, 4 * 60, 0, true).drive(90, 60);
    const reborn = launch();
    feed(reborn);
    await reborn.restore();
    expect(reborn.snapshot()!.interrupted).toBe(true);
    const { id } = await reborn.finish();
    expect(store.getRide(id!)!.summary.endedAt).toBe(cut);
  });

  it('garde ce qui a été roulé après la coupure si on reprend', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    feed(app);
    sim.drive(90, 4 * 60, 0, true).drive(90, 60);
    const reborn = launch();
    feed(reborn);
    await reborn.resume();
    const { id } = await reborn.finish();
    expect(store.getRide(id!)!.summary.distanceM / 1000).toBeCloseTo(6.5, 0);
  });

  it('dit quand le GPS ne donne plus rien, et pose la question à 10 min', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    const last = sim.t;
    feed(app);
    expect(app.snapshot()!.lostSince).toBeNull();
    sim.wait(2 * MIN);
    app.pulse();
    expect(app.snapshot()).toMatchObject({ lostSince: last, speedMps: 0, phase: 'moving' });
    sim.wait(9 * MIN);
    app.pulse();
    expect(app.snapshot()!.phase).toBe('stopped');
    expect(sent).toEqual(['askEnd']);
  });

  it('n’actualise pas l’écran quand il est éteint', async () => {
    await app.start('moto');
    let calls = 0;
    app.subscribe(() => calls++);
    app.setVisible(false);
    sim.drive(90, 100);
    feed(app);
    expect(calls).toBe(0);
    app.setVisible(true);
    expect(calls).toBeGreaterThan(0);
    expect(app.snapshot()!.distanceM).toBeGreaterThan(2_000);
  });
});
