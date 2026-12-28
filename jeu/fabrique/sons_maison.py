"""Sons des objets de la maison et klaxons de la boutique. python sons_maison.py DOSSIER [prefixe]"""
import re, os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sons.py")).read(); exec(src[:src.index("for i in range(5):   # pas sur parquet")])
rng = np.random.default_rng(77); W = 2*np.pi
def boucler(x, f=.06): n = int(R*f); a = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n]*np.sqrt(a)+x[-n:]*np.sqrt(1-a); return y
def env(t, a, d): return np.minimum(1, t/a)*np.minimum(1, np.maximum(d-t, 0)/.04)
def glotte(f, t): ph = np.cumsum(f)/R; s = ph % 1.; return np.where(s < .62, np.sin(np.pi*s/.62)**2, 0)-.31, ph
def voyelle(x, fo):   # conduit vocal : trois resonances
    from scipy.signal import lfilter
    y = 0
    for f, b, g in fo: r = np.exp(-np.pi*b/R); y = y+g*lfilter([1-r], [1, -2*r*np.cos(W*f/R), r*r], x)
    return y
A_, O_, I_, OU = [(760, 90, 1.), (1220, 110, .6), (2600, 160, .25)], [(480, 80, 1.), (850, 100, .6), (2500, 160, .15)], [(300, 70, 1.), (2200, 130, .5), (3000, 170, .3)], [(320, 70, 1.), (780, 90, .4), (2300, 160, .1)]
def couac(d, f0, f1, dur=1.):   # nasillard : une anche qui claque
    t = T(d); f = f0+(f1-f0)*(t/d)**.7+14*np.sin(W*31*t); x, _ = glotte(f, t); x = np.sign(x)*np.abs(x)**.5+.12*rng.normal(size=len(t)); return bp(voyelle(x, [(1050, 130, 1.), (1750, 160, .9), (3100, 260, .4)]), 350, 5200)*env(t, .012, d)
def meuh(d): t = T(d); f = 118+34*np.sin(np.pi*np.minimum(t/d*1.15, 1))+3*np.sin(W*5.5*t); x, _ = glotte(f, t); m = np.clip((t-.18)/.35, 0, 1); return (voyelle(x, OU)*(1-m)+voyelle(x, [(620, 90, 1.), (1000, 100, .7), (2400, 180, .3)])*m)*env(t, .09, d)
def trompette(f, d, det=.004): t = T(d); return bp(sum(np.tanh(2.6*np.sin(W*f*k*t+.5*np.sin(W*f*t))) for k in (1-det, 1+det)), 300, 4200)*env(t, .008, d)
def suite(notes, u, son):
    n = int(sum(x[1] for x in notes)*u*R)+R; y = np.zeros(n); o = 0
    for f, l in notes:
        if f: s = son(f, l*u*.93); y[int(o*R):int(o*R)+len(s)] += s
        o += l*u
    return y[:int(o*R)]
m = lambda n: 440*2**((n-69)/12)
q = sys.argv[2] if len(sys.argv) > 2 else ""
def e_(n, x, g):
    if n.startswith(q): ecrire(n, x, g)
for i, (a, b) in enumerate(((210, 118), (240, 140), (190, 104))): e_(f"couac{i}", fin(np.concatenate([couac(.42, a, b), np.zeros(int(.05*R)), couac(.20, b*1.5, b)*.6])), .7)
def prout(d, f0, f1, tr):
    t = T(d); f = f0+(f1-f0)*(t/d)+9*np.sin(W*tr*t)+np.interp(t, np.linspace(0, d, 14), rng.uniform(-14, 14, 14)); ph = np.cumsum(f)/R; x = np.exp(-(ph % 1.)*5)*(.7+.5*rng.uniform(size=len(t))); return bp(x-x.mean(), 70, 1500)*env(t, .012, d)*(1-.4*t/d)
for i, a in enumerate(((.55, 92, 70, 17), (.95, 74, 118, 11), (.38, 130, 88, 23))): e_(f"prout{i}", fin(prout(*a)), .55)
e_("fanfare", fin(suite([(m(67), 1), (m(67), .5), (m(67), .5), (m(72), 1.5), (m(67), .5), (m(76), 2.4)], .17, lambda f, d: trompette(f, d)+.6*trompette(f*1.2599, d)+.5*trompette(f/2, d))), .5)
# la chanson du poisson : une rengaine a nous, chantee a cote de la note
L_ = [(64, 1, A_), (67, 1, A_), (69, 2, O_), (67, 1, A_), (64, 1, I_), (62, 2, OU), (62, 1, A_), (65, 1, A_), (67, 2, O_), (65, 1, I_), (62, 1, A_), (60, 2, OU), (64, 1, A_), (67, 1, A_), (72, 3, O_), (71, 1, I_), (69, 1, A_), (67, 1, A_), (65, 1, O_), (62, 1, A_), (60, 3.4, OU)]
u = .235; y = np.zeros(int(R*(sum(x[1] for x in L_)*u+1.2))); o = 0
for k, (n, l, v) in enumerate(L_):
    d = l*u*.95; t = T(d); f = m(n-12+rng.normal()*.22)*(1-.07*np.exp(-t*26))*(1+.017*np.sin(W*5.9*t)*np.minimum(1, t/.18)); x, _ = glotte(f, t); s = voyelle(x+.02*rng.normal(size=len(t)), v)*env(t, .02, d); y[int(o*R):int(o*R)+len(s)] += s; o += l*u
t = T(len(y)/R)[:len(y)]; ac = np.zeros(len(y)); acc = [(48, 55, 64), (48, 55, 64), (50, 57, 65), (55, 59, 65), (48, 55, 64), (53, 57, 60), (55, 59, 62), (48, 55, 64)]
for k in range(int(o/u)):
    c = acc[min(k//4, 7)]; b = c[0]-12 if k % 2 == 0 else None; tt = T(.22)
    s = np.sin(W*m(b)*tt)*np.exp(-tt*11)*1.2 if b else sum(np.sign(np.sin(W*m(n)*tt)) for n in c[1:])*np.exp(-tt*24)*.12; i = int(k*u*R); ac[i:i+len(s)] += s[:len(ac)-i]
e_("chanson", fin(bp(y/np.abs(y).max()+ac*.30, 180, 5200)), .6)
# klaxons de la boutique, en boucle tant qu'on appuie
def repos(d): return np.zeros(int(d*R))
e_("klaxon_canard", np.concatenate([couac(.24, 230, 150), repos(.05), couac(.24, 230, 150), repos(.16)]), .6)
e_("klaxon_vache", np.concatenate([meuh(1.35), repos(.22)]), .7)
e_("klaxon_mexicain", np.concatenate([suite([(m(67), 1), (m(67), 1), (m(67), 1), (m(72), 2.6), (m(76), 1.8), (m(67), 1), (m(67), 1), (m(67), 1), (m(72), 2.6), (m(76), 2.6)], .115, lambda f, d: trompette(f, d, .006)), repos(.35)]), .5)   # air traditionnel
e_("klaxon_camion", boucler(np.tanh(1.6*sum(np.tanh(2.2*np.sin(W*f*T(1.5)+.8*np.sin(W*f*T(1.5))))*g for f, g in ((155.6, 1.), (185, .9), (233, .7), (311, .5))))+.10*bp(rng.normal(size=int(1.5*R)), 300, 2500), .15), .7)
def helico(d): t = T(d); return (np.sin(W*(820+260*np.sin(W*3.1*t))*t*0+np.cumsum(W*(900+430*np.sin(W*2.2*t))/R)))*.8
e_("klaxon_sirene", boucler(bp(np.tanh(2.*helico(1/2.2*2+.06)), 300, 4500), .06), .45)
e_("tirelire", fin(seq([(0, modes(.5, [(2350, 9, 1.), (3140, 12, .7), (4700, 16, .4)]), .9), (.09, modes(.9, [(2790, 6, 1.), (3730, 8, .7), (5580, 12, .4)]), 1.), (.02, bruit(.12, 900, 5000, 40), .5)], 1.)), .5)
