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
let watched: number;
let cleared: number;
let sim: Sim;
let app: RideController;
/** Avance de l'horloge du téléphone sur celle du GPS. */
let skew: number;

/** Nouvelle ouverture de l'appli, avec la même base. */
function launch() {
  const say = (s: string) => () => void sent.push(s);
  return new RideController(
    store, source,
    { askEnd: say('askEnd'), resumed: say('resumed'), autoEnded: say('autoEnded'), clear: () => void cleared++, watch: () => void watched++, unwatch: () => void (watched = 0) },
    () => sim.t + skew,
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
  watched = 0;
  cleared = 0;
  sim = new Sim();
  skew = 0;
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

  it('continue seul si on roule déjà quand le téléphone relance l’appli, sans compter le trou', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    feed(app);
    sim.drive(90, 4 * 60, 0, true).drive(90, 4000);
    const reborn = launch();
    feed(reborn);
    await reborn.restore();
    expect(reborn.snapshot()!.interrupted).toBe(false);
    const { summary } = store.getRide((await reborn.finish()).id!)!;
    expect(summary.distanceM / 1000).toBeCloseTo(105, 0);
    expect(summary.path.filter((p) => p.brk)).toHaveLength(1);
  });

  it('demande quoi faire si l’appli est relancée à l’arrêt, et « terminer » garde tout', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    const cut = sim.t;
    feed(app);
    sim.wait(4 * MIN).still(30);
    const reborn = launch();
    feed(reborn);
    await reborn.restore();
    expect(reborn.snapshot()!.interrupted).toBe(true);
    expect(store.getRide((await reborn.finish()).id!)!.summary.endedAt).toBe(cut);
  });

  it('ne termine pas un trajet qu’on vient de reprendre', async () => {
    await app.start('moto');
    sim.drive(90, 200).still(50 * 60);
    feed(app);
    source.running = false;
    sim.wait(60 * MIN);
    const reborn = launch();
    await reborn.restore();
    sim.wait(40 * MIN);
    await reborn.resume();
    reborn.pulse();
    expect(reborn.snapshot()).not.toBeNull();
    sim.still(6 * 60).drive(90, 200);
    feed(reborn);
    expect(store.getRide((await reborn.finish()).id!)!.summary.distanceM / 1000).toBeCloseTo(10, 0);
  });

  it.each([-125, -5, 5, 60])('garde tout le trajet si l’horloge du téléphone a %i min d’écart', async (minutes) => {
    skew = minutes * MIN;
    await app.start('moto');
    for (let i = 0; i < 60; i++) {
      sim.drive(60, 10);
      feed(app);
      app.pulse();
    }
    expect(app.snapshot()).toMatchObject({ phase: 'moving', lostSince: null });
    expect(store.getRide((await app.finish()).id!)!.summary.distanceM / 1000).toBeCloseTo(10, 0);
    expect(sent).toEqual([]);
  });

  it('ne perd rien et le dit quand le téléphone est plein', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    feed(app);
    const { appendFixes, finishRide } = store;
    const full = () => { throw new Error('disque plein'); };
    Object.assign(store, { appendFixes: full, finishRide: full });
    sim.drive(90, 200);
    feed(app);
    expect(app.snapshot()!.distanceM).toBeGreaterThan(9_900);
    await expect(app.finish()).rejects.toThrow('disque plein');
    expect(app.snapshot()).not.toBeNull();
    Object.assign(store, { appendFixes, finishRide });
    expect(store.getRide((await app.finish()).id!)!.summary.distanceM).toBeGreaterThan(9_900);
    expect(source.running).toBe(false);
  });

  it('n’annonce pas de bilan quand on n’a jamais roulé', async () => {
    await app.start('moto');
    sim.still(121 * 60);
    feed(app);
    expect(sent).toEqual(['askEnd']);
    expect(app.snapshot()).toBeNull();
    expect(source.running).toBe(false);
  });

  it('fait surveiller le silence du GPS tant que le trajet dure', async () => {
    await app.start('moto');
    sim.drive(90, 60);
    feed(app);
    expect(watched).toBeGreaterThan(1);
    await app.finish();
    expect(watched).toBe(0);
  });

  it('arrête le GPS si on termine pendant que « reprendre » le relance', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    feed(app);
    source.running = false;
    sim.wait(20 * MIN);
    const reborn = launch();
    await reborn.restore();
    let go = () => {};
    source.start = () => new Promise((ok) => (go = () => ((source.running = true), ok())));
    const resuming = reborn.resume();
    await reborn.finish();
    go();
    await resuming;
    expect(source.running).toBe(false);
    expect(reborn.snapshot()).toBeNull();
  });

  it('propose de reprendre si le GPS refuse de repartir', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    feed(app);
    source.running = false;
    source.fail = true;
    sim.wait(20_000);
    const reborn = launch();
    await expect(reborn.restore()).rejects.toThrow('refusé');
    expect(reborn.snapshot()!.interrupted).toBe(true);
    source.fail = false;
    await reborn.resume();
    expect(reborn.snapshot()!.interrupted).toBe(false);
  });

  it.each([-125, -60, -11, 60])('suit une horloge remise à l’heure en route (%i min)', async (minutes) => {
    skew = minutes * MIN;
    await app.start('moto');
    for (let i = 0; i < 90; i++) {
      if (i === 30) skew = 0;
      sim.drive(90, 10);
      feed(app);
      app.pulse();
    }
    expect(sent).toEqual([]);
    expect(app.snapshot()!.distanceM / 1000).toBeCloseTo(22.5, 0);
  });

  it.each([5, 60, 125, -125])('retrouve le trajet malgré une horloge décalée de %i min', async (minutes) => {
    skew = minutes * MIN;
    await app.start('moto');
    sim.drive(90, 200);
    feed(app);
    sim.wait(5000);
    const reborn = launch();
    await reborn.restore();
    expect(reborn.snapshot()).toMatchObject({ interrupted: false, phase: 'moving' });
  });

  it('réessaie la fin automatique quand la place revient', async () => {
    await app.start('moto');
    sim.drive(90, 200).still(119 * 60);
    feed(app);
    const { finishRide } = store;
    store.finishRide = () => { throw new Error('disque plein'); };
    sim.still(3 * 60);
    feed(app);
    expect(app.snapshot()).not.toBeNull();
    store.finishRide = finishRide;
    sim.still(7);
    feed(app);
    expect(app.snapshot()).toBeNull();
    expect(source.running).toBe(false);
    expect(store.listRides()).toHaveLength(1);
  });

  it('retire la question « trajet terminé ? » quand on repart', async () => {
    await app.start('moto');
    sim.drive(90, 200).still(11 * 60).drive(90, 60);
    feed(app);
    expect(sent).toEqual(['askEnd']);
    expect(cleared).toBe(1);
  });

  it('ne crée aucun trajet tant que la localisation n’est pas accordée', async () => {
    source.start = () => new Promise(() => {});
    void app.start('moto');
    await Promise.resolve();
    expect(store.activeRide()).toBeNull();
  });

  it('dit quand le GPS ne donne plus rien, et pose la question à 10 min', async () => {
    await app.start('moto');
    sim.drive(90, 200);
    const last = sim.t;
    feed(app);
    expect(app.snapshot()!.lostSince).toBeNull();
    sim.wait(2 * MIN);
    app.pulse();
    expect(app.snapshot()).toMatchObject({ lostSince: last, phase: 'moving' });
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
