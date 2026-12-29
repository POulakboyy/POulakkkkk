import { describe, expect, it } from 'vitest';
import { offset } from './geo';
import { newRide, step, tick, type RideEvent } from './ride';
import { MIN, Sim } from './testing/simulate';

function run(sim: Sim) {
  const state = newRide(sim.t0);
  const events: RideEvent[] = [];
  for (const f of sim.fixes) events.push(...step(state, f));
  return { state, events };
}
const near = (value: number, target: number, share = 0.01) =>
  expect(Math.abs(value - target)).toBeLessThanOrEqual(target * share);

describe('distance et durée', () => {
  it('mesure une ligne droite', () => {
    const { state } = run(new Sim().drive(90, 400));
    near(state.distanceM, 10_000);
    near(state.movingMs, 400_000);
    expect(state.phase).toBe('moving');
  });

  it('reste juste avec un GPS bruité, en ville', () => {
    const sim = new Sim();
    sim.noiseM = 4;
    near(run(sim.drive(30, 1200)).state.distanceM, 10_000, 0.03);
  });

  it('ignore les positions imprécises', () => {
    const sim = new Sim().drive(90, 100);
    sim.t += 1000;
    sim.fixes.push({ t: sim.t, lat: sim.pos.lat + 0.01, lon: sim.pos.lon, acc: 50, speed: 25, seg: 0 });
    // La toute première seconde n'est jamais mesurée : 25 m d'écart attendus.
    near(run(sim).state.distanceM, 2_475);
  });

  it('ignore les doublons et le désordre', () => {
    const sim = new Sim().drive(90, 100);
    const clean = run(sim).state.distanceM;
    sim.fixes = sim.fixes.flatMap((f, i) => (i > 5 ? [f, f, sim.fixes[i - 4]] : [f]));
    expect(run(sim).state.distanceM).toBeCloseTo(clean, 3);
  });

  it('ignore un saut impossible, puis continue', () => {
    const sim = new Sim().drive(90, 100);
    sim.t += 1000;
    sim.emit(25, { lat: sim.pos.lat + 0.02 });
    near(run(sim.drive(90, 100)).state.distanceM, 5_000, 0.02);
  });

  it('compte un tunnel sans GPS', () => {
    const { state } = run(new Sim().drive(90, 100).drive(90, 80, 0, true).drive(90, 100));
    near(state.distanceM, 7_000);
    near(state.movingMs, 280_000);
  });
});

describe('arrêts', () => {
  it('compte un feu rouge dans le temps de roulage', () => {
    const { state } = run(new Sim().drive(50, 120).still(40).drive(50, 120));
    expect(state.stops).toHaveLength(0);
    near(state.movingMs, 280_000, 0.02);
  });

  it('voit un seul arrêt pendant un plein, même en marchant', () => {
    const sim = new Sim().drive(80, 300).still(120);
    sim.drive(5, 60).still(90).drive(5, 60, 3).still(30);
    const before = 80 / 3.6 * 300;
    const { state } = run(sim.drive(80, 300));
    expect(state.stops).toHaveLength(1);
    near(state.stops[0].to - state.stops[0].from, 6 * MIN, 0.03);
    near(state.movingMs, 600_000, 0.02);
    near(state.distanceM, before * 2, 0.03);
  });

  it("n'affiche pas un arrêt de 2 min, mais l'exclut du roulage", () => {
    const { state } = run(new Sim().drive(80, 120).still(120).drive(80, 120));
    expect(state.stops).toHaveLength(0);
    near(state.movingMs, 240_000, 0.03);
  });

  it("ne compte ni l'attente ni la marche avant le départ", () => {
    const { state } = run(new Sim().still(60).drive(4, 120).drive(80, 100));
    near(state.distanceM, 2_222, 0.03);
    near(state.movingMs, 100_000, 0.05);
    expect(state.stops).toHaveLength(0);
  });
});

describe('suivi coupé', () => {
  it('ne compte ni km ni temps quand le segment change', () => {
    const sim = new Sim().drive(90, 100).drive(90, 60, 0, true);
    sim.seg = 1;
    const { state } = run(sim.drive(90, 100));
    near(state.distanceM, 5_000, 0.02);
    near(state.movingMs, 200_000, 0.02);
    expect(state.path.filter((p) => p.brk)).toHaveLength(1);
  });

  it('fait de même après plus de 5 min sans signal', () => {
    const { state } = run(new Sim().drive(90, 100).drive(90, 400, 0, true).drive(90, 100));
    near(state.distanceM, 5_000, 0.02);
    near(state.movingMs, 200_000, 0.02);
  });

  it("repart si l'appli a été coupée pendant un arrêt et rouverte plus loin", () => {
    const sim = new Sim().drive(90, 100).still(90).drive(90, 60, 0, true);
    sim.seg = 1;
    const { state } = run(sim.drive(90, 100));
    expect(state.phase).toBe('moving');
    near(state.distanceM, 5_000, 0.02);
  });
});

describe('fin de trajet', () => {
  it('demande à 10 min, met en pause à 45, repart en véhicule', () => {
    const sim = new Sim().drive(80, 60).still(11 * 60);
    expect(run(sim).events).toEqual(['askEnd']);
    sim.still(36 * 60);
    expect(run(sim).events).toEqual(['askEnd', 'paused']);
    sim.drive(12, 60);
    expect(run(sim).state.phase).toBe('paused');
    const { state, events } = run(sim.drive(60, 60));
    expect(events).toEqual(['askEnd', 'paused', 'resumed']);
    expect(state.phase).toBe('moving');
    expect(state.stops).toHaveLength(1);
  });

  it('se termine seul à 2 h, au dernier mouvement', () => {
    const sim = new Sim().drive(80, 60);
    const lastMove = sim.t;
    const { state, events } = run(sim.still(121 * 60));
    expect(events.at(-1)).toBe('autoEnd');
    expect(state.phase).toBe('ended');
    expect(Math.abs(state.lastMoveAt! - lastMove)).toBeLessThan(5_000);
    const d = state.distanceM;
    step(state, { ...sim.fixes[10], t: sim.t + MIN });
    expect(state.distanceM).toBe(d);
  });

  it('avance avec le temps seul, sans position', () => {
    const { state } = run(new Sim().drive(80, 60).still(90));
    expect(tick(state, state.lastMoveAt! + 46 * MIN)).toEqual(['askEnd', 'paused']);
  });

  describe('garé', () => {
    const blind = (sim: Sim, seconds: number) => {
      const from = sim.fixes.length;
      sim.still(seconds);
      for (const f of sim.fixes.slice(from)) f.speed = -1;
      return sim;
    };

    it.each([2, 3, 5, 8])("s'arrête même sans vitesse GPS, avec un bruit de %i m", (noise) => {
      const sim = new Sim();
      sim.noiseM = noise;
      const s = run(blind(sim.drive(60, 1200).still(30), 3 * 3600)).state;
      expect(s.phase).toBe('ended');
      expect(s.distanceM / 1000).toBeCloseTo(20, 0);
      expect(Math.abs(s.lastMoveAt! - (sim.t0 + 20 * MIN))).toBeLessThan(90_000);
    });

    it('roule normalement sans vitesse GPS', () => {
      const sim = new Sim().drive(30, 600);
      for (const f of sim.fixes) f.speed = null;
      expect(run(sim).state.distanceM).toBeGreaterThan(4_800);
    });

    it('sans signal pendant 50 min au même endroit, finit au bon moment', () => {
      const sim = new Sim().drive(60, 1200).still(30).wait(50 * MIN).still(5);
      const s = run(sim).state;
      expect(s.phase).toBe('paused');
      expect((s.lastMoveAt! - sim.t0) / MIN).toBeCloseTo(20, 0);
      expect(s.movingMs / MIN).toBeCloseTo(20, 0);
    });

    it('demande si c’est fini quand les positions ne sont plus fiables', () => {
      const sim = new Sim().drive(60, 1200);
      sim.acc = 80;
      sim.still(11 * 60);
      const s = newRide(sim.t0);
      const events = sim.fixes.flatMap((f) => step(s, f));
      expect(events).toEqual(['askEnd']);
      expect(s.phase).toBe('stopped');
      expect((s.lastMoveAt! - sim.t0) / MIN).toBeCloseTo(20, 0);
    });

    it('ne compte pas la marche après un arrêt de moins d’une minute', () => {
      const sim = new Sim().drive(60, 1200).still(40).drive(5, 600);
      const s = run(sim).state;
      expect(s.phase).toBe('stopped');
      expect(s.distanceM / 1000).toBeCloseTo(20, 1);
      expect((s.lastMoveAt! - sim.t0) / MIN).toBeCloseTo(20, 0);
      expect(s.distanceM / (s.movingMs / 1000) * 3.6).toBeCloseTo(60, 0);
    });

    it('compte un bouchon', () => {
      const sim = new Sim().drive(60, 600);
      for (let i = 0; i < 20; i++) sim.still(25).drive(6, 30).drive(15, 15);
      sim.drive(60, 600);
      const s = run(sim).state;
      expect(s.stops).toEqual([]);
      expect(s.distanceM).toBeGreaterThan(20_000 + 20 * 100);
    });
  });

  it("n'ajoute pas les km d'une série de fausses positions", () => {
    const sim = new Sim().drive(90, 300);
    for (let i = 0; i < 6; i++) {
      sim.t += 1000;
      sim.emit(25, { lat: sim.pos.lat + 0.05 });
    }
    sim.drive(90, 300);
    expect(run(sim).state.distanceM / 1000).toBeCloseTo(15, 0);
  });
});

describe('cas de vraie route', () => {
  it('compte un long bouchon qui ne dépasse jamais 10 km/h', () => {
    const sim = new Sim().drive(60, 600);
    for (let i = 0; i < 40; i++) sim.still(25).drive(9, 60);
    const { state } = run(sim.drive(60, 600));
    near(state.distanceM, 26_000);
    expect(state.stops).toEqual([]);
  });

  it('reprend en ville après une longue pause, malgré les feux', () => {
    const sim = new Sim().drive(80, 1800).still(50 * 60);
    for (let i = 0; i < 20; i++) sim.drive(40, 28).still(20);
    const { state, events } = run(sim);
    expect(events).toEqual(['askEnd', 'paused', 'resumed']);
    near(state.distanceM, 46_200);
    expect(state.stops).toHaveLength(1);
  });

  it('reste en pause si le téléphone ne bouge vite qu’un instant', () => {
    const sim = new Sim().drive(80, 600).still(50 * 60);
    for (let i = 0; i < 6; i++) sim.drive(30, 8).still(150);
    expect(run(sim).state.phase).toBe('paused');
  });

  it('ne compte pas une coupure qui suit un feu rouge', () => {
    const sim = new Sim().drive(90, 300).still(30).drive(90, 360, 0, true);
    sim.seg = 1;
    const { state } = run(sim.drive(6, 5).drive(90, 300));
    near(state.distanceM, 15_000);
    expect(state.path.filter((p) => p.brk)).toHaveLength(1);
  });

  it('laisse 2 h de plus quand on reprend après une coupure', () => {
    const sim = new Sim().drive(80, 600).still(100 * 60).wait(15 * MIN);
    sim.seg = 1;
    const { state, events } = run(sim.still(10 * 60).drive(80, 600));
    expect(events).not.toContain('autoEnd');
    expect(state.phase).toBe('moving');
    near(state.distanceM, 26_667);
    expect(Math.round((state.stops[0].to - state.stops[0].from) / MIN)).toBe(125);
  });

  it('ne prend pas une position en intérieur, loin de la moto, pour un départ', () => {
    const sim = new Sim().drive(60, 1200).still(60).drive(5, 200);
    sim.acc = 60;
    sim.still(90 * 60);
    sim.acc = 20;
    const { state } = run(sim.still(3));
    expect((state.lastMoveAt! - sim.t0) / MIN).toBeCloseTo(20, 0);
    expect(state.phase).toBe('paused');
  });

  it('retient un arrêt sans signal même si on ressort plus loin', () => {
    const sim = new Sim().drive(60, 1200).still(100).wait(55 * MIN).drive(30, 30, 0, true);
    const { state } = run(sim.drive(60, 1200));
    expect(state.stops).toHaveLength(1);
    near(state.distanceM, 40_000);
  });

  it('comprend qu’une vitesse à zéro peut vouloir dire « inconnue »', () => {
    const sim = new Sim().drive(50, 600);
    const from = sim.fixes.length;
    sim.drive(50, 300, 0.5);
    for (const f of sim.fixes.slice(from)) f.speed = 0;
    const { state } = run(sim.drive(50, 600));
    near(state.distanceM, 20_833);
    near(state.movingMs, 25 * MIN);
    expect(state.stops).toEqual([]);
  });

  it.each([40, 70])('ignore des sauts isolés de %i m entre les immeubles', (jump) => {
    const sim = new Sim();
    sim.noiseM = 3;
    for (let i = 1; i <= 3600; i++) {
      sim.drive(30, 1);
      if (i % 90 === 0) Object.assign(sim.fixes.at(-1)!, offset(sim.pos, 0, jump));
    }
    near(run(sim).state.distanceM, 30_000, 0.02);
  });

  it('ne compte pas la distance d’une première position fausse', () => {
    const sim = new Sim();
    sim.t += 1000;
    sim.emit(8, offset(sim.pos, 3000, 0));
    near(run(sim.drive(50, 600)).state.distanceM, 8_333, 0.02);
  });

  it.each([15, 20])('ne prend pas la dérive du GPS à l’arrêt pour de la route (bruit de %i m)', (noise) => {
    const sim = new Sim();
    sim.noiseM = noise;
    sim.acc = 10;
    const { state } = run(sim.still(600).drive(60, 300).still(900).drive(60, 300));
    near(state.distanceM, 10_000, 0.05);
    near(state.movingMs, 10 * MIN, 0.05);
    expect(state.stops).toHaveLength(1);
  });

  it('ne compte ni l’aller ni le retour à pied jusqu’au café', () => {
    const sim = new Sim().drive(60, 600).still(40).drive(4, 180).still(1200);
    sim.heading = 180;
    sim.drive(4, 180).heading = 0;
    const { state } = run(sim.still(40).drive(60, 600));
    near(state.distanceM, 20_000);
    near(state.movingMs, 20 * MIN);
    expect((state.stops[0].from - sim.t0) / MIN).toBeCloseTo(10, 0);
  });

  it('ne prend pas 12 min sans signal en roulant pour un arrêt', () => {
    const { state, events } = run(new Sim().drive(90, 300).drive(90, 720, 0, true).drive(90, 300));
    expect(events).toEqual([]);
    expect(state.stops).toEqual([]);
    near(state.distanceM, 15_000);
  });

  it('ne compte pas un saut de position pendant un arrêt', () => {
    const sim = new Sim().drive(60, 300).still(300);
    sim.pos = offset(sim.pos, 0, 800);
    const { state } = run(sim.still(300).drive(60, 300));
    near(state.distanceM, 10_000);
    expect(state.stops).toHaveLength(1);
  });
});
