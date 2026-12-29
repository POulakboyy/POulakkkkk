"""Sons de la rue : moteurs en boucle, klaxons, crissement, tole, depanneuse. python sons_rue.py DOSSIER"""
import re, os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sons.py")).read(); exec(src[:src.index("for i in range(5):   # pas sur parquet")])
rng = np.random.default_rng(21)
def boucler(x, f=.25): n = int(R*f); a = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n]*np.sqrt(a)+x[-n:]*np.sqrt(1-a); return y
def moteur(cyl, tr, d, grave, clair, souffle, irreg):   # chaque explosion est un coup sourd dans le pot ; les cylindres ne sont pas parfaitement egaux
    n = int(R*d); x = np.zeros(n+R); per = 60/tr*2; q = rng.uniform(1-irreg, 1+irreg, cyl); off = (np.arange(cyl)/cyl if cyl > 2 else np.array([0, .42])); k = 0
    while k*per < d+.5:
        for c in range(cyl):
            i = int((k+off[c])*per*R); t = T(.16); g = q[c]*rng.uniform(.94, 1.06); s = (np.sin(2*np.pi*grave*t*(1+.6*np.exp(-t*60)))*np.exp(-t*34)+.5*np.sin(2*np.pi*clair*t+c)*np.exp(-t*60)+.25*np.sin(2*np.pi*clair*2.3*t)*np.exp(-t*95))*np.minimum(1, t/.0012)+bp(rng.normal(size=len(t)), 300, 2600)*np.exp(-t*70)*souffle
            if i+len(s) < len(x): x[i:i+len(s)] += s*g
        k += 1
    x = x[int(.3*R):int(.3*R)+n]; return np.tanh(x*1.5)
def cale(cyl, tr, tours): return 60/tr*2*tours   # duree d'un nombre entier de cycles : la boucle ne saute pas
for nom, cyl, tr, gr, cl, so, ir in (("voiture", 4, 1500, 74, 190, .5, .10), ("moto", 2, 1300, 62, 260, .8, .22)):
    d = cale(cyl, tr, 20); x = moteur(cyl, tr, d+.12, gr, cl, so, ir); _ = boucler(x, .12)   # les boucles : sons_moteurs.py
    m = np.concatenate([moteur(cyl, tr*.45, .5, gr, cl, so, .3)*.7, moteur(cyl, tr*1.5, .5, gr*1.2, cl*1.2, so, ir), moteur(cyl, tr, .6, gr, cl, so, ir)*np.linspace(1, .5, int(.6*R))]); dem = bp(rng.normal(size=int(.55*R)), 400, 3000)*(1+.8*np.sign(np.sin(2*np.pi*13*T(.55))))*.25+.3*np.sin(2*np.pi*150*T(.55)); ecrire("demarre_"+nom, fin(np.concatenate([dem*(1 if nom == "voiture" else .5), m])), .7)
def trompe(fs, d, rauque): t = T(d); x = sum(np.tanh(3*np.sin(2*np.pi*f*t+.02*np.sin(2*np.pi*5*t)))*(1/(i+1)**.4) for i, f in enumerate(fs)); return bp(x+bp(rng.normal(size=len(t)), 800, 3000)*rauque, 200, 3800)
ecrire("klaxon_voiture", boucler(trompe((392, 494, 587), 1.35, .05), .1), .6); ecrire("klaxon_moto", boucler(trompe((466, 480), 1.35, .15), .1), .55)
t = T(1.7); ecrire("crisse", boucler(bp(rng.normal(size=len(t)), 700, 2400)*.35+np.tanh(2*np.sin(2*np.pi*(870+40*np.sin(2*np.pi*7.3*t)+25*np.sin(2*np.pi*17*t))*t))*.35+np.sin(2*np.pi*1312*t+3*np.sin(2*np.pi*23*t))*.2, .25), .5)
for i in range(3): v = rng.uniform(.9, 1.1); ecrire(f"tole{i}", fin(seq([(0, bruit(.35, 90, 1600, 16, .001), 1.2), (0, modes(.9, [(92*v, 9, 1.), (173*v, 11, .8), (311*v, 14, .6), (587*v, 17, .5), (1130*v, 24, .3), (2210*v, 34, .2)]), 1.), (.07, bruit(.25, 700, 5200, 22), .5), (.18+.05*v, modes(.4, [(1870*v, 15, .5), (2960*v, 21, .4)]), .35)], 1.1)), .85)
t = T(2.2); ecrire("treuil", fin(seq([(0, (np.sin(2*np.pi*118*t)+.5*np.sin(2*np.pi*236*t)+.4*np.sin(2*np.pi*354*t))*(1+.5*np.sin(2*np.pi*9*t))*np.minimum(1, t/.2)*np.minimum(1, (2.2-t)/.3), .4), (0, bp(rng.normal(size=len(t)), 900, 4000)*(.5+.5*np.sign(np.sin(2*np.pi*22*t))), .12), (1.95, modes(.5, [(80, 14, 1.), (160, 20, .7)])+bruit(.3, 200, 2500, 22), 1.)], 2.5)), .5)
for i in range(4): v = rng.uniform(.9, 1.1); ecrire(f"pas_gravier{i}", fin(seq([(.0+.028*k*rng.uniform(.7, 1.3), bruit(.07, 900*v, 6500, 85), rng.uniform(.4, 1.)) for k in range(6)], .28)), .32)
for i in range(2): ecrire(f"portiere{i}", fin(seq([(0, bruit(.06, 400, 3000, 90), .4), (.05, modes(.25, [(88, 26, 1.), (176, 34, .5), (420, 60, .25)])+bruit(.14, 150, 1500, 48), 1.)], .4)), .6)
