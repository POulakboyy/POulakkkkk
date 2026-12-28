"""Sons de la vie dehors : canards, friterie, petanque, feux d'artifice. python sons_dehors.py DOSSIER"""
import re, os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sons.py")).read(); exec(src[:src.index("for i in range(5):   # pas sur parquet")])
rng = np.random.default_rng(33)
def boucler(x, f=.25): n = int(R*f); a = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n]*np.sqrt(a)+x[-n:]*np.sqrt(1-a); return y
def coin(f, d, rauque):   # une anche qui grince dans un tube ouvert
    t = T(d); h = f*(1.12-.30*t/d)*(1+.02*np.sin(2*np.pi*31*t)); ph = 2*np.pi*np.cumsum(h)/R; x = np.tanh(4*np.sin(ph)+2.2*np.sin(2*ph+.4))*(1+.5*np.sign(np.sin(2*np.pi*rauque*t))); x = bp(x, 700, 1500)*1.4+bp(x, 2200, 3600)*.8+bp(rng.normal(size=len(t)), 900, 3000)*.12; return x*np.minimum(1, t/.012)*np.clip((d-t)/.05, 0, 1)
for i in range(4): v = rng.uniform(.93, 1.07); ecrire(f"coin{i}", fin(seq([(k*.21*v, coin(255*v*(1-.05*k), .15*v, 62), 1.-.22*k) for k in range(1+i % 3)], .75)), .5)
for i in range(4): v = rng.uniform(.9, 1.1); ecrire(f"coin_petit{i}", fin(seq([(k*.12*v, np.sin(2*np.pi*(2700*v*T(.07)+2600*T(.07)**2*(1-T(.07)*9)))*np.exp(-T(.07)*34)*np.minimum(1, T(.07)/.006), rng.uniform(.5, 1.)) for k in range(2+i)], .7)), .3)
t = T(3.2); cr = np.zeros(len(t))
for q in rng.integers(0, len(t)-900, 900): n = int(rng.integers(60, 420)); cr[q:q+n] += rng.normal(size=n)*np.exp(-np.arange(n)/n*5)*rng.uniform(.1, 1.)**2
ecrire("friture", boucler(bp(cr, 1400, 9000)*.8+bp(rng.normal(size=len(t)), 2500, 8000)*.16, .3), .4)
t = T(1.9); cr = np.zeros(len(t))
for q in rng.integers(0, len(t)-700, 1600): n = int(rng.integers(50, 380)); cr[q:q+n] += rng.normal(size=n)*np.exp(-np.arange(n)/n*5)*rng.uniform(.1, 1.)**2
ecrire("friture_vif", fin((bp(cr, 1200, 9000)+bp(rng.normal(size=len(t)), 1800, 7000)*.4)*np.minimum(1, t/.08)*np.exp(-t*1.5)), .55)
for i in range(4): v = rng.uniform(.9, 1.1); ecrire(f"croque{i}", fin(seq([(k*.13*v+rng.uniform(0, .02), bruit(.06, 900*v, 5200, 60, .001)+.4*bruit(.05, 250, 900, 70), rng.uniform(.5, 1.)) for k in range(4)], .7)), .45)
for i in range(5):   # acier creux contre acier creux
    v = rng.uniform(.94, 1.06); ecrire(f"boule{i}", fin(seq([(0, modes(.5, [(1720*v, 16, 1.), (2890*v, 20, .8), (4310*v, 26, .5), (6120*v, 34, .3), (820*v, 30, .5)]), 1.), (0, bruit(.02, 1500, 9000, 260, .0004), .8)], .5)), .55)
    ecrire(f"boule_sol{i}", fin(seq([(0, bruit(.12, 60, 420, 34, .001), 1.2), (.004, bruit(.10, 900*v, 5200, 46), .5)]+[(.03+.02*k, bruit(.04, 1800, 6500, 95), rng.uniform(.1, .4)) for k in range(4)], .35)), .5)
t = T(1.35); f = 700+2300*np.minimum(1, t/.9)**.7; x = np.sin(2*np.pi*np.cumsum(f*(1+.02*np.sin(2*np.pi*27*t)))/R)*.35+bp(rng.normal(size=len(t)), 1500, 7000)*.5; ecrire("fusee", fin(x*np.minimum(1, t/.03)*np.exp(-t*1.5)), .45)
for i in range(3):   # le coup dans le ventre, l'echo de la vallee, puis le gresillement
    d = 2.9; t = T(d); v = rng.uniform(.9, 1.1); cr = np.zeros(len(t))
    for q in rng.integers(int(.35*R), int(2.2*R), 260): n = int(rng.integers(40, 260)); cr[q:q+n] += rng.normal(size=n)*np.exp(-np.arange(n)/n*5)*rng.uniform(.1, 1.)
    x = seq([(0, bruit(.5, 35, 260*v, 9, .001), 2.2), (0, bruit(.09, 300, 3500, 42, .0006), .9), (.21*v, bruit(.6, 40, 300, 7, .02), .6), (.47*v, bruit(.8, 40, 220, 5, .05), .35)], d); m = min(len(x), len(cr)); ecrire(f"feu{i}", fin(x[:m]+bp(cr, 1800, 8000)[:m]*.28*np.exp(-t[:m]*1.1)), .85)
    ecrire(f"feu_loin{i}", fin(seq([(0, bruit(1.1, 32, 150*v, 4.5, .012), 1.6), (.34*v, bruit(1.2, 32, 120, 3.4, .06), .8), (.8*v, bruit(1.2, 30, 100, 3., .1), .4)], 2.6)), .7)
