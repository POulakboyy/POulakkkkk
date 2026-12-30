"""Tous les sons du jeu, synthetises ici : bruitages, ambiance du soir, morceau du juke-box. python sons.py DOSSIER"""
import numpy as np, wave, sys
DST = sys.argv[1]; R = 44100; rng = np.random.default_rng(8)
def ecrire(nom, x, g, st=False):
    x = np.asarray(x); x = x/np.abs(x).max()*g; w = wave.open(f"{DST}/{nom}.wav", "wb"); w.setnchannels(2 if st else 1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype("<i2").tobytes()); w.close()
T = lambda d: np.arange(int(R*d))/R
def bp(x, lo, hi): F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1/R); return np.fft.irfft(F/(1+(lo/np.maximum(f, 1))**4)/(1+(f/hi)**4), len(x))
def bruit(d, lo, hi, k, a=.001): t = T(d); return (bp(rng.normal(size=len(t)), lo, hi)*np.exp(-t*k)*np.minimum(1, t/a)).view(Onde)
def modes(d, l): t = T(d); return (sum(a*np.sin(2*np.pi*f*t+rng.uniform(0, 6))*np.exp(-t*k) for f, k, a in l)*np.minimum(1, t/.0006)).view(Onde)   # un objet qui resonne
def plus(a, b): n = max(len(a), len(b)); return np.pad(a, (0, n-len(a)))+np.pad(b, (0, n-len(b)))
class Onde(np.ndarray):   # sons de longueurs differentes : on complete par du silence
    def __add__(a, b): return plus(np.asarray(a), np.asarray(b)).view(Onde) if isinstance(b, np.ndarray) and b.ndim == 1 else (np.asarray(a)+b).view(Onde)
def seq(l, d):
    x = np.zeros(int(R*d))
    for t, y, g in l: i = int(t*R); y = y[:len(x)-i]; x[i:i+len(y)] += y*g
    return x
fin = lambda x: x*np.minimum(1, (len(x)-np.arange(len(x)))/(R*.02))
for i in range(5):   # pas sur parquet : talon, puis pointe
    v = rng.uniform(.9, 1.12); tal = modes(.22, [(92*v, 34, 1.), (168*v, 42, .55), (310*v, 60, .25)])+bruit(.22, 160, 1500, 70)*.5; ecrire(f"pas{i}", fin(seq([(0, tal, 1), (.062*v, bruit(.12, 500, 3200, 60)*.5+modes(.12, [(210*v, 60, .3)]), .5)], .26)), .5)
for i in range(5): v = rng.uniform(.9, 1.1); ecrire(f"pas_dehors{i}", fin(seq([(0, modes(.12, [(130*v, 70, .7)])+bruit(.14, 500, 4200, 55), 1), (.055*v, bruit(.14, 1400, 7000, 45), .45)], .22)), .42)
def bulles(d, n, f0, f1):
    l = []
    for _ in range(n): f = np.exp(rng.uniform(np.log(f0), np.log(f1))); dd = rng.uniform(.03, .10); t = T(dd); l.append((rng.uniform(0, 1)**1.6*(d-.12), np.sin(2*np.pi*f*(t+t*t*rng.uniform(1.5, 5)))*np.exp(-t*rng.uniform(25, 60))*np.minimum(1, t/.004), rng.uniform(.2, 1)))
    return seq(l, d)
for i in range(3): ecrire(f"plouf{i}", fin(seq([(0, bruit(1.6, 90, 1800, 5.5, .004), 1.1), (0, modes(.5, [(58, 9, 1.4)]), .8), (.05, bruit(1.4, 1200, 8000, 4.2, .05), .35), (.12, bulles(1.5, 70, 260, 1900), .55)], 1.75)), .8)
for i in range(4): v = rng.uniform(.96, 1.04); ecrire(f"bille{i}", fin(modes(.12, [(2350*v, 95, 1), (3720*v, 130, .7), (5600*v, 170, .4)])+bruit(.12, 1500, 9000, 260)*.5), .7)
for i in range(3): v = rng.uniform(.94, 1.06); ecrire(f"ballon{i}", fin(modes(.4, [(96*v, 13, 1), (188*v, 18, .6), (402*v, 30, .25)])+bruit(.4, 200, 1800, 60)*.35), .6)
for i in range(3): ecrire(f"bousculade{i}", fin(seq([(0, bruit(.25, 90, 900, 22, .005), 1), (0, modes(.3, [(70, 20, .9)]), .8), (.09, bruit(.3, 900, 5000, 16, .02), .22)], .45)), .75)
def dring(d, tr=17.):   # sonnette a marteau : deux timbres frappes en alternance
    l = []; t = 0.
    while t < d: l.append((t, modes(.55, [(1480+30*(len(l) % 2), 6, 1), (3120, 9, .55), (4710, 13, .4), (6900, 22, .2)])+bruit(.02, 2000, 9000, 260)*.6, rng.uniform(.8, 1))); t += 1/tr*rng.uniform(.95, 1.05)
    return seq(l, d+.6)
ecrire("sonnette", fin(dring(.42)), .55); ecrire("bouton", fin(seq([(0, modes(.05, [(1900, 160, 1), (780, 110, .8)])+bruit(.05, 1500, 8000, 260), 1), (.075, modes(.05, [(1450, 160, .7), (620, 120, .6)]), .7)], .15)), .45)
for i in range(3): ecrire(f"cran{i}", fin(modes(.05, [(1150*rng.uniform(.96, 1.04), 170, 1), (2900, 260, .6)])+bruit(.05, 2500, 9000, 380)*.7), .4)
ecrire("effleure", fin(bruit(.035, 2500, 7000, 160)), .10)
ecrire("gorgee", fin(seq([(i*.23+.02*rng.random(), np.sin(2*np.pi*(170+40*i)*(T(.13)+T(.13)**2*1.5))*np.exp(-T(.13)*22)*np.minimum(1, T(.13)/.012)+bruit(.13, 300, 1400, 30, .01)*.25, 1) for i in range(4)], 1.1)), .4)
ecrire("briquet", fin(seq([(0, bruit(.09, 2600, 11000, 42), 1), (.05, modes(.05, [(3400, 120, .5)]), .6), (.19, bruit(.09, 2600, 11000, 40), 1), (.25, bruit(1., 120, 1300, 3.4, .05), .5)], 1.3)), .42)
t = T(1.5); ecrire("souffle", bp(rng.normal(size=len(t)), 450, 2600)*np.sin(np.pi*np.minimum(t/1.5, 1))**1.4*(1+.2*np.sin(9*t)), .22)
t = T(1.6); ecrire("verse", fin(seq([(0, bp(rng.normal(size=len(t)), 500, 4200)*np.minimum(1, t/.08)*np.minimum(1, (1.6-t)/.25), .3), (0, bulles(1.6, 130, 380, 1700), .5)], 1.7)), .45)
# ---- ambiance du soir : grillons, vent, clapotis (boucles sans couture)
def boucle(x, f=1.2): n = int(R*f); a = np.linspace(0, 1, n); a = a[:, None] if x.ndim == 2 else a; y = x[:-n].copy(); y[:n] = y[:n]*np.sqrt(a)+x[-n:]*np.sqrt(1-a); return y
D = 20.; t = T(D); st = []
for c in range(2):
    x = bp(rng.normal(size=len(t)), 80, 520)*(.7+.3*np.sin(2*np.pi*t/9.+c))*.35
    for k in range(5):
        f = rng.uniform(3900, 5100); p = rng.uniform(.55, 1.1); ph = (t+rng.uniform(0, 3)) % p; stri = np.maximum(0, np.sin(2*np.pi*31*ph))**2*(ph < .19); x += np.sin(2*np.pi*f*t)*stri*rng.uniform(.03, .11)*(.75+.25*np.sin(2*np.pi*t/rng.uniform(5, 12)))
    st.append(x)
ecrire("nuit", boucle(np.stack(st, 1)), .30, True); D = 9.; t = T(D); ecrire("clapot", boucle(bp(rng.normal(size=len(t)), 150, 900)*(.55+.45*np.sin(2*np.pi*t/2.3)*np.sin(2*np.pi*t/3.7))*.22+bulles(D, 90, 260, 1100)*.5), .4)
# ---- le morceau du juke-box : 24 mesures qui bouclent, piano electrique, contrebasse, balais
B = .74; M = 24; N = int(R*M*4*B); Q = N+int(R*3); L, Dr, env = np.zeros(Q), np.zeros(Q), np.zeros(Q); hz = lambda m: 440*2**((m-69)/12)
def pose(b, a, x, g): i = int(max(a, 0)*R); x = x[:Q-i]; b[i:i+len(x)] += x*g
def rhodes(m, d, v): t = T(d); f = hz(m); mo = np.exp(-t*3.6)*1.25*v; x = np.sin(2*np.pi*f*t+mo*np.sin(2*np.pi*f*t))+.13*v*np.exp(-t*11)*np.sin(2*np.pi*f*7*t); return x*np.exp(-t*1.0)*np.minimum(1, t/.005)*np.minimum(1, (d-t)/.12)*(1+.10*np.sin(2*np.pi*4.4*t))*v
def cbasse(m, d): t = T(d); f = hz(m)*(1+.012*np.exp(-t*30)); return np.tanh(1.3*(np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t)*np.exp(-t*7)+.12*np.sin(6*np.pi*f*t)*np.exp(-t*12)))*np.exp(-t*2.)*np.minimum(1, t/.006)*np.minimum(1, (d-t)/.05)
A = [(41, [56, 60, 63, 67]), (46, [56, 60, 62, 67]), (39, [55, 58, 62, 65]), (44, [55, 60, 63, 67]), (38, [53, 56, 60, 65]), (43, [53, 59, 63, 68]), (36, [55, 58, 62, 63]), (48, [52, 58, 63, 69])]; G = [65, 67, 68, 70, 72, 74, 75, 77, 79, 80, 82]; pos = 5; sw = .16
for m in range(M):
    b, ch = A[m % 8]; z = m*4*B; nx = A[(m+1) % 8][0]
    for t0, d, v in [[(0, 1.4, .9), (1.66, .5, .55), (2.66, 1.1, .7)], [(.66, .9, .75), (2., 1.6, .8)]][m % 2]:
        for i, q in enumerate(ch): h = rng.uniform(0, .012)+i*.007; x = rhodes(q, d*B, v*rng.uniform(.9, 1.05)); pose(L, z+t0*B+h, x, .085+.018*(i % 2)); pose(Dr, z+t0*B+h, x, .10-.018*(i % 2)); pose(env, z+t0*B+h, x, .04)
    for k, n in enumerate([b, b+7 if m % 2 else b+(3 if ch[0]-b < 20 else 4), b+(10 if m % 3 else 12), nx+(1 if nx < b else -1)]): x = cbasse(n-(0 if n < 45 else 12), .95*B); a = z+k*B+rng.uniform(-.006, .008); pose(L, a, x, .30); pose(Dr, a, x, .28)
    for k in range(4):   # balais, ride et charley
        t0 = T(.5*B); x = bp(rng.normal(size=len(t0)), 1800, 7500)*np.sin(np.pi*t0/t0[-1])**2; pose(L, z+k*B, x, .035); pose(Dr, z+(k+.5)*B, x, .030); r = bp(rng.normal(size=int(R*.35)), 5200, 13000)*np.exp(-T(.35)*11)+.10*np.sin(2*np.pi*5230*T(.35))*np.exp(-T(.35)*9); g = .055*rng.uniform(.8, 1.1); pose(Dr, z+k*B, r, g*1.25); pose(L, z+k*B, r, g*.7)
        if k % 2: pose(Dr, z+(k+.5+sw)*B, r, g*.8); pose(L, z+(k+.5+sw)*B, r, g*.5); y = bp(rng.normal(size=int(R*.12)), 900, 6500)*np.exp(-T(.12)*32); pose(L, z+k*B, y, .11); pose(Dr, z+k*B, y, .11)
    if m >= 8:   # phrase qui se promene, avec des silences
        c = 0.
        while c < 3.6:
            d = rng.choice([.5, .5, 1., 1.5]); c1 = c+(sw if (c*2) % 2 == 1 else 0)
            if rng.random() < .62: pos = int(np.clip(pos+rng.choice([-2, -1, -1, 1, 1, 2]), 0, len(G)-1)); q = G[pos]; x = rhodes(q, max(d, .8)*B*1.1, rng.uniform(.55, .85)); pose(L, z+c1*B, x, .060); pose(Dr, z+c1*B, x, .085); pose(env, z+c1*B, x, .07)
            c += d
ir = bp(rng.normal(size=int(R*1.8))*np.exp(-T(1.8)*3.4), 250, 5000); ir /= np.sqrt((ir**2).sum()); rv = np.fft.irfft(np.fft.rfft(env, 2*Q)*np.fft.rfft(ir, 2*Q))[:Q]; X = np.stack([L+rv*.5, Dr+np.roll(rv, 400)*.5], 1); X[:Q-N] += X[N:]; X = np.tanh(X[:N]*1.3); ecrire("jukebox", X, .72, True); print("ok", N/R)
