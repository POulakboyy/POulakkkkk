import { describe, expect, it } from 'vitest';
import { Sim } from './testing/simulate';
import { topSpeed } from './topSpeed';

const top = (sim: Sim) => {
  const r = topSpeed(sim.fixes);
  return r && r.mps * 3.6;
};

describe('vitesse de pointe', () => {
  it('retient une vitesse tenue 3 s', () => {
    expect(top(new Sim().drive(90, 20).drive(130, 4).drive(90, 20))).toBeCloseTo(130, 1);
  });

  it('ignore un pic isolé', () => {
    const sim = new Sim().drive(90, 20);
    sim.fixes[10].speed = 240 / 3.6;
    expect(top(sim)).toBeCloseTo(90, 1);
  });

  it('ignore un pic de 3 s que la distance parcourue contredit', () => {
    const sim = new Sim().drive(90, 20);
    for (const i of [9, 10, 11]) sim.fixes[i].speed = 240 / 3.6;
    expect(top(sim)).toBeCloseTo(90, 1);
  });

  it('ignore les mesures imprécises', () => {
    const sim = new Sim().drive(90, 20);
    sim.acc = 20;
    sim.drive(150, 5);
    expect(top(sim)).toBeCloseTo(90, 1);
  });

  it('garde la plus basse des mesures de la fenêtre', () => {
    const sim = new Sim().drive(90, 10).drive(120, 1).drive(124, 1).drive(121, 1).drive(90, 10);
    expect(top(sim)).toBeCloseTo(120, 1);
  });

  it("ne raccorde ni deux segments ni la sortie d'un tunnel", () => {
    const cut = new Sim().drive(90, 10).drive(140, 2);
    cut.seg = 1;
    expect(top(cut.drive(140, 1).drive(90, 10))).toBeCloseTo(90, 1);
    const tunnel = new Sim().drive(90, 10).drive(140, 2).drive(140, 20, 0, true).drive(140, 1).drive(90, 10);
    expect(top(tunnel)).toBeCloseTo(90, 1);
  });

  it('situe la pointe et supporte une liste vide ou sans vitesse', () => {
    const sim = new Sim().drive(90, 20).drive(130, 4).drive(90, 5);
    const r = topSpeed(sim.fixes)!;
    expect(sim.fixes.slice(20, 24).map((f) => f.t)).toContain(r.t);
    expect(topSpeed([])).toBeNull();
    expect(topSpeed(sim.fixes.map((f) => ({ ...f, speed: -1 })))).toBeNull();
  });
});
