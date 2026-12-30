"""Le reste du parc : pot de yaourt, grosse americaine, coin des annees 80, tout-terrain, combi. Memes conventions que vehicules.py. python -I engins.py SORTIE nom..."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vehicules import *
CARBONE = (hexa("202124"), UNI, .32, 0.); INOX = (hexa("b9bdc4"), UNI, .22, 1.); CUIRN = (hexa("2a2624"), CUIR, .5, 0.); CUIRR = (hexa("8e2a22"), CUIR, .45, 0.); CUIRB = (hexa("e2d6bd"), CUIR, .5, 0.); TOILE = (hexa("8a7a55"), CUIR, .9, 0.); TOLE = (hexa("3a3b3e"), UNI, .55, .4); BOIS = (hexa("9a6638"), UNI, .5, 0.); NICKEL = (hexa("c9b48a"), UNI, .2, 1.); FEUJ = (hexa("ffd27a"), PHARE, .08, 0.)
# ----------------------------------------------------------------- outils
def surs(f, a, d):   # comme sur(), tous les points d'un coup
    d = np.array(d, 'f8'); d /= np.linalg.norm(d); a = np.array(a, 'f8').reshape(-1, 3); s = np.zeros(len(a))
    for _ in range(60): s += f((a+d*s[:, None]).astype('f4'))*.8
    return a+d*s[:, None]
def sur(f, a, d): return surs(f, a, d)[0]
def ligne(f, pts, d, r, haut=0.): q = surs(f, spline(pts, 6), d); q = q[np.abs(f(q.astype('f4'))) < .02]; return q-np.array(d)/np.linalg.norm(d)*haut   # les points qui ratent la carrosserie sont laisses
def poly(pts, lisse=6, sym=False):
    """contour ferme (a, b) -> distance signee ; lisse par spline, symetrique en b si demande"""
    q = np.array(pts, 'f8')
    if lisse: q = spline(np.c_[q, q[:, :1]*0], lisse)[:, :2]
    if sym: q = np.concatenate([q, (q*(1, -1))[::-1]])
    a, b = q, np.roll(q, -1, 0); k = np.linalg.norm(b-a, axis=1) > 1e-5; a, b = a[k].astype('f4'), b[k].astype('f4')
    ab = b-a; l2 = (ab*ab).sum(1)
    def f(u, v):
        if u.size < 4000:
            U_, V_ = u.reshape(-1, 1), v.reshape(-1, 1); wx, wy = U_-a[:, 0], V_-a[:, 1]; t = np.clip((wx*ab[:, 0]+wy*ab[:, 1])/l2, 0, 1); d = ((wx-ab[:, 0]*t)**2+(wy-ab[:, 1]*t)**2).min(1); c1, c2, c3 = V_ >= a[:, 1], V_ < b[:, 1], ab[:, 0]*wy > ab[:, 1]*wx; k = ((c1 & c2 & c3) | (~c1 & ~c2 & ~c3)).sum(1) % 2; return (np.sqrt(d)*np.where(k == 1, -1, 1)).reshape(u.shape).astype('f4')
        d = np.full(u.shape, 1e9, 'f4'); s = np.ones(u.shape, 'f4')
        for (ax, ay), (bx, by) in zip(a, b):
            ex, ey = bx-ax, by-ay; wx, wy = u-ax, v-ay; t = np.clip((wx*ex+wy*ey)/(ex*ex+ey*ey), 0, 1); d = np.minimum(d, (wx-ex*t)**2+(wy-ey*t)**2); c1, c2, c3 = v >= ay, v < by, ex*wy > ey*wx; s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
        return s*np.sqrt(d)
    return f
def coque(cote, dessus, face, k=.10, k2=.12):
    """une carrosserie tenue par ses trois vues : de profil (z, y), de dessus (z, x), de face (x, y)"""
    a, b, c = poly(cote), poly(dessus, sym=True), poly(face, 5, False)
    return lambda q: I(I(a(q[..., 2], q[..., 1]), b(q[..., 2], q[..., 0]), k), c(q[..., 0], q[..., 1]), k2)
def patch(b, f, c, h, r, e, m, pas=.011, tris=1400, R=None, a=None):   # une piece qui epouse la carrosserie, en saillie de e
    g = lambda p: I(f(p)-e, pave(p, c, h, r, R), .006); m_ = max(h)+.03 if R is not None else 0; hh = [x+.03 for x in h] if R is None else [m_]*3
    v, t, n = sculpte(g, [c[i]-hh[i] for i in range(3)], [c[i]+hh[i] for i in range(3)], pas, tris*3); d = f(v) > -.02; g_ = d[t].any(1); t = t[g_]; u, t = np.unique(t, return_inverse=True); b.plus(v[u], t.reshape(-1, 3), n[u], m, a)
def trancher(v, t, n, zones):
    """decoupe le maillage le long de s=0 pour chaque zone (s, matiere) : la frontiere de couleur suit la courbe, pas les triangles"""
    v, t, n = np.asarray(v, 'f8'), np.asarray(t, 'i8'), np.asarray(n, 'f8'); z = np.zeros(len(t), 'i4')
    for i, (s, _, *fin) in enumerate(zones):
        for _ in range(4 if fin else 0):   # d'abord affiner autour de la frontiere, sans fissure
            d = np.asarray(s(v.astype('f4'), n.astype('f4')), 'f8'); e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); eu, inv = np.unique(e, axis=0, return_inverse=True); inv = inv.ravel(); L = np.linalg.norm(v[eu[:, 0]]-v[eu[:, 1]], axis=1); mk = (L > .035) & (np.abs(d[eu]).min(1) < L*.75)
            if not mk.any(): break
            idx = np.full(len(eu), -1, 'i8'); idx[mk] = len(v)+np.arange(mk.sum()); v = np.concatenate([v, (v[eu[mk, 0]]+v[eu[mk, 1]])/2]); nn = n[eu[mk, 0]]+n[eu[mk, 1]]; n = np.concatenate([n, nn/np.maximum(np.linalg.norm(nn, axis=1), 1e-9)[:, None]]); m3 = idx[inv].reshape(3, -1).T; nt, nz = [t[(m3 < 0).all(1)]], [z[(m3 < 0).all(1)]]; ex, ez = [], []
            for tr, mm, zz in zip(t[(m3 >= 0).any(1)], m3[(m3 >= 0).any(1)], z[(m3 >= 0).any(1)]):
                poly_ = [x for i_ in range(3) for x in ((tr[i_], mm[i_]) if mm[i_] >= 0 else (tr[i_],))]; k_ = len(poly_)
                if k_ == 6: new = [(tr[0], mm[0], mm[2]), (mm[0], tr[1], mm[1]), (mm[2], mm[1], tr[2]), (mm[0], mm[1], mm[2])]
                else:
                    r0 = next(i_ for i_ in range(k_) if poly_[i_] in mm and poly_[i_] >= 0 and poly_[i_] not in tr); poly_ = poly_[r0:]+poly_[:r0]; new = [(poly_[0], poly_[j_], poly_[j_+1]) for j_ in range(1, k_-1)]
                ex += new; ez += [zz]*len(new)
            t = np.concatenate(nt+[np.array(ex, 'i8')]); z = np.concatenate(nz+[np.array(ez, 'i4')])
        d = np.asarray(s(v.astype('f4'), n.astype('f4')), 'f8'); d[np.abs(d) < 1e-5] = 1e-5; g = d[t] < 0; k = g.sum(1); plein = t[k == 3]; r_t, r_z = [t[k == 0], plein], [z[k == 0], np.full(len(plein), i+1)]; ed = {}; V_, N_ = [], []
        def mil(a, b):
            c = (min(a, b), max(a, b))
            if c not in ed: u = d[a]/(d[a]-d[b]); ed[c] = len(v)+len(V_); V_.append(v[a]+(v[b]-v[a])*u); N_.append(n[a]+(n[b]-n[a])*u)
            return ed[c]
        A_, B_, ZB = [], [], []
        for tr, gg, zz in zip(t[(k == 1) | (k == 2)], g[(k == 1) | (k == 2)], z[(k == 1) | (k == 2)]):
            seul = int(np.argmax(gg)) if gg.sum() == 1 else int(np.argmin(gg)); a, b, c = tr[seul], tr[(seul+1) % 3], tr[(seul+2) % 3]; p, q = mil(a, b), mil(a, c); un, deux = [(a, p, q)], [(p, b, c), (p, c, q)]
            if gg.sum() == 1: A_ += un; B_ += deux; ZB += [zz]*2
            else: A_ += deux; B_ += un; ZB += [zz]
        if A_: r_t += [np.array(A_), np.array(B_)]; r_z += [np.full(len(A_), i+1), np.array(ZB)]; v = np.concatenate([v, V_]); n = np.concatenate([n, N_])
        t, z = np.concatenate(r_t), np.concatenate(r_z)
    return v, t, n, z
def corps(b, f, lo, hi, m, h, tris, zones=(), aos=(.02, .05, .12, .25), bas=.35):
    v, t, n = sculpte(f, lo, hi, h, tris); v, t, n, z = trancher(v, t, n, zones)
    for i, mt in enumerate([m]+[q[1] for q in zones]):
        q = t[z == i]
        if len(q): u, w = np.unique(q, return_inverse=True); a, k = v[u].astype('f4'), n[u].astype('f4'); b.plus(a, w.reshape(-1, 3), k, mt, ao(f, a, k, aos)*np.clip((a[:, 1]-.05)/bas, .35, 1))
MAT_ = (hexa("0e0e10"), UNI, .9, 0.); GRILLE = (hexa("0f0f11"), UNI, .6, 0.)
def dans_(g, e=.006): return lambda v, n: g(v)-e   # ce qu'un outil a creuse
def et(*l): return lambda v, n: np.maximum.reduce([g(v, n) for g in l])
def pave_(b, c, h, r, m, R=None, tris=700, pas=None):   # une boite aux coins doux
    pas = pas or max(max(h)/16, .005); v, t, n = sculpte(lambda p: pave(p, (0, 0, 0), h, min(r, min(h)*.98)), [-x-.02 for x in h], [x+.02 for x in h], pas, tris)
    if R is not None: v, n = v@R.T, n@R.T
    b.plus(v+np.array(c, 'f4'), t, n, m)
def brique(c, h, R=None):
    v, n, t = [], [], []
    for a in range(3):
        for s in (-1, 1):
            e = np.zeros(3); e[a] = s; u, w = np.roll(e, 1), np.roll(e, 2); k = len(v); v += [(e+u*i+w*j)*h for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; n += [e]*4; t += [(k, k+1, k+2), (k, k+2, k+3)]
    v, n = np.array(v), np.array(n)
    if R is not None: v, n = v@R.T, n@R.T
    return orienter(v+np.array(c), np.array(t), n)
def rond(b, prof, n, axe, c, m, R=None):   # tourne, oriente vers l'exterieur du dernier point
    v, t, k = tournage(prof, n, axe)
    if R is not None: v, k = v@R.T, k@R.T
    b.plus(v+np.array(c), t, k, m)
def joint(b, f, pts, d, m=NOIR, r=.0065, haut=.0005): b.plus(*tuyau(ligne(f, pts, d, 0, haut), r, 6), m)
def phare(b, f, x, y, R, m=OPT, tour=CHROME, inc=-.08, rentre=.05, z=2.8):
    o = sur(f, (x, y, z), (0, 0, -1)); o[2] -= rentre; k = R/.12; Q = rot('x', inc)
    rond(b, [(.142*k, -.10*k), (.150*k, -.02), (.146*k, .035), (.128*k, .052), (.118*k, .046)], 36, 'z', o, tour, Q); rond(b, [(.120*k, .040), (.108*k, .066), (.075*k, .088), (.035*k, .099), (.0005, .102)], 36, 'z', o, m, Q); return o
def feu(b, f, x, y, r0, m, tour=CHROME, z=-2.8):
    o = sur(f, (x, y, z), (0, 0, 1)); o[2] += .012-max(abs(x)-.24, 0)*0; rond(b, [(r0, .04), (r0, -.02), (r0*.8, -.04), (r0*.4, -.052), (.0005, -.055)], 26, 'z', o, m); rond(b, [(r0+.012, .04), (r0+.013, -.012), (r0+.002, -.02), (r0-.004, -.014)], 26, 'z', o, tour)
def clignotant(b, f, x, y, r=.036, z=2.8):
    o = sur(f, (x, y, z), (0, 0, -1)); rond(b, [(r+.008, -.03), (r+.010, .006), (r, .012)], 22, 'z', o, CHROME); rond(b, [(r, -.03), (r, .012), (r*.8, .026), (.0005, .032)], 22, 'z', o, FEUO)
def immat(b, f, y, sg, w=.20, h=.052):
    o = sur(f, (0, y, sg*3), (0, 0, -sg)); pave_(b, (0, y, o[2]+sg*.012), (w, h, .009), .006, BLANC, tris=300)
def baquet(b, x, z, w, dy=0., m=FAUVE, lis=CREME, haut=.27, rai=None):   # assise + dossier a boudins, passepoil
    zc = z; h2 = haut; g = lambda p: U(pave(p, (x, .47+dy, zc+.03), (w, .085, .25), .075), pave(p, (x, .475+dy+h2, zc-.255), (w*.98, h2, .075), .07, rot('x', -.16)), .05)
    nb = rai or (5 if w < .4 else 11); s = lambda p: g(p)+.006*np.exp(-(((np.abs(((p[..., 0]-x)/(w*2/nb)+.5) % 1)-.5)/.11)**2))*(np.abs(p[..., 0]-x) < w*.86)
    v, t, n = sculpte(s, (x-w-.08, .34+dy, z-.50), (x+w+.08, .50+dy+h2*2+.1, z+.34), .0125, 3600 if w < .4 else 6500); b.plus(v, t, n, m, ao(g, v, n)*np.clip((v[:, 1]-dy-.28)/.3, .4, 1))
    if lis is None: return
    yt = .47+dy+h2*2; c = spline([(x-w*.9, .60+dy, z-.20), (x-w*.93, yt-.08, z-.262), (x-w*.6, yt-.005, z-.275), (x+w*.6, yt-.005, z-.275), (x+w*.93, yt-.08, z-.262), (x+w*.9, .60+dy, z-.20)], 7); c = surs(g, c+np.array((0, 0, .3)), (0, 0, -1)); c = c[np.abs(g(c.astype('f4'))) < .02]
    if len(c) > 4: b.plus(*tuyau(c, .008, 6), lis)
def cadrans(b, y, z, l):
    for x, r0 in l: rond(b, [(r0+.008, .02), (r0+.009, -.008), (r0, -.012), (r0-.002, -.006)], 26, 'z', (x, y, z), CHROME); rond(b, [(r0, -.006), (.0005, -.0062)], 26, 'z', (x, y, z), CADRAN)
def verre(q, n=(0, .42, .9)):   # pare-brise tendu sur son cadre
    g = Pile(); q = np.array(q); m = len(q); v = np.concatenate([q, [q.mean(0)]]); g.plus(v, np.array([(i, i+1, m) for i in range(m-1)]+[(m-1, 0, m)]), np.tile(A(*n), (len(v), 1)), (hexa("cfe6ea"), UNI, .04, 0.)); return g
def volant(R=.165, m=(hexa("e9dcc0"), UNI, .3, 0.), br=(0, P, -P/2), moyeu=CHROME):
    w = Pile(); w.plus(*tournage([(R+.014*np.cos(a), .014*np.sin(a)) for a in np.linspace(0, 2*P, 11)], 40, 'z'), m); [w.plus(*tuyau([(.03*np.cos(a), .03*np.sin(a), .012), (R*.97*np.cos(a), R*.97*np.sin(a), 0)], .008, 8), CHROME) for a in br]; w.plus(*tournage([(.045, .03), (.045, -.005), (.034, -.016), (.0005, -.02)], 26, 'z'), moyeu); w.plus(*tuyau([(0, 0, .02), (0, 0, .22)], .014, 8), NOIR); return w
def jante(R, L, style, blanc=False):
    b = Pile(); l = L/2; e = R*{"batons": .30, "turbine": .24, "acier": .38, "chrome": .30, "petit": .36, "moto": .24, "large": .30, "course": .22}[style]
    dessin = [(R-e, -l*.75), (R-e*.55, -l*.98), (R-e*.18, -l*.94), (R-.006, -l*.68), (R, -l*.3), (R, l*.3), (R-.006, l*.68), (R-e*.18, l*.94), (R-e*.55, l*.98), (R-e, l*.75)] if style not in ("moto", "large", "course") else [(R-e, -l*.72), (R-e*.60, -l*.98), (R-e*.25, -l*.86), (R-e*.06, -l*.45), (R, 0), (R-e*.06, l*.45), (R-e*.25, l*.86), (R-e*.60, l*.98), (R-e, l*.72)]
    b.plus(*tournage(dessin, 48, 'x', dur=50), GOMME); K = R-e
    if style == "acier":   # crampons
        for i in range(22):
            a = 2*P*i/22
            for s in (-1, 1): Q = rot('x', -(a+s*.07)); b.plus(*brique(Q@np.array((s*l*.52, 0, R+.004)), (l*.36, .034, .013), Q), GOMME); b.plus(*brique(Q@np.array((s*l*.97, 0, R-e*.22)), (.008, .026, e*.14), Q), GOMME)
    else:
        for a in (-.5, 0, .5): b.plus(*tournage([(R+.0008-.006*abs(a), a*l-.004), (R+.0008-.006*abs(a), a*l+.004)], 48, 'x'), (hexa("060606"), UNI, 1., 0.))
    if blanc:
        for s in (-1, 1): v, t, n = tournage([(R-e*.80, s*l*.965), (R-e*.50, s*l*1.0), (R-e*.30, s*l*.985)], 48, 'x'); n[:, 0] = s*np.abs(n[:, 0]); b.plus(*orienter(v, t, n), BLANC)
    if style in ("moto", "large", "course"):
        v, t, n = tournage([(K, -l*.72), (K-.018, -l*.70), (K-.030, -l*.2), (K-.030, l*.2), (K-.018, l*.70), (K, l*.72)], 48, 'x'); b.plus(*orienter(v, t, -n), CHROME if style != "course" else NICKEL); b.plus(*tournage([(.0005, -.07), (.045, -.07), (.05, -.045), (.03, -.03), (.03, .03), (.05, .045), (.045, .07), (.0005, .07)], 26, 'x'), ALU)
        if style == "course":
            for i in range(5):
                a = 2*P*i/5
                for d in (-.16, .16): b.plus(*tuyau([(0, .035*np.cos(a), .035*np.sin(a)), (0, (K-.02)*np.cos(a+d), (K-.02)*np.sin(a+d))], [.016, .011], 8, bouts=False), NICKEL)
        else:
            for i in range(28): a = 2*P*i/28; d = .42*(1 if i % 2 else -1); s = 1 if (i//2) % 2 else -1; b.plus(*tuyau([(s*.045, .045*np.cos(a), .045*np.sin(a)), (0, (K-.026)*np.cos(a+d), (K-.026)*np.sin(a+d))], .0032, 5, bouts=False), CHROME)
        for s in (-1, 1): b.plus(*tournage([(.06, s*.052), (K*.66, s*.052), (K*.66, s*.057), (.06, s*.057)], 32, 'x'), ALU)
        return b
    for s in (-1, 1):
        T = lambda pr, m, n=40: (lambda v, t, k: b.plus(*orienter(v, t, k*np.where(k[:, :1]*s < -.2, -1, 1)), m))(*tournage([(r, s*x) for r, x in pr], n, 'x', dur=45))
        if style == "chrome" or style == "petit": T([(K*1.02, l*.76), (K*.97, l*.90), (K*.85, l*.84), (K*.72, l*.60), (K*.55, l*.62), (K*.42, l*.86), (K*.22, l*1.02), (.0005, l*1.08)], CHROME if style == "chrome" else CREME)
        elif style == "acier":
            T([(K*1.02, l*.76), (K*.97, l*.88), (K*.88, l*.80), (K*.84, l*.35), (K*.50, l*.30), (K*.44, l*.48), (.0005, l*.50)], BLANC)
            for i in range(8): a = 2*P*i/8; b.plus(*tournage([(K*.10, s*l*.32), (K*.10, s*l*.345), (.0005, s*l*.35)], 12, 'x', (0, K*.68*np.cos(a), K*.68*np.sin(a))), NOIR)
        elif style == "batons":
            T([(K*1.02, l*.76), (K*.98, l*.92), (K*.93, l*.90), (K*.90, l*.30), (.0005, l*.18)], CHROME); T([(K*.92, l*.18), (.0005, l*.17)], NOIR)
            for i in range(5):
                a = 2*P*i/5; Q = rot('x', -a); q = lambda p: pave(p, (0, 0, 0), (.020, .034, K*.40), .016); v, t, n = sculpte(q, (-.03, -.05, -K*.42), (.03, .05, K*.42), .010, 260); v[:, 1] *= 1-.32*(v[:, 2]/(K*.4)*-.5+.0); b.plus((v+np.array((s*l*.62, 0, K*.52)))@Q.T, t, n@Q.T, INOX)
            T([(K*.24, l*.50), (K*.22, l*.86), (K*.12, l*.94), (.0005, l*.96)], NOIR, 24)
        elif style == "turbine":
            T([(K*1.02, l*.76), (K*.97, l*.95), (K*.90, l*.92), (K*.86, l*.80), (K*.30, l*.88), (K*.24, l*.96), (.0005, l*.98)], INOX)
            for i in range(18): a = 2*P*i/18; Q = rot('x', -a); b.plus(*brique(Q@np.array((s*l*.835, 0, K*.60)), (.012, .011, K*.22), Q@rot('x', .22)), NOIR)
    return b
# ================================================================= pot de yaourt
def bulle():
    RW, ZW, XW = .235, .73, .50; G = {}; b = Pile()
    base = coque([(1.16, .42), (1.14, .62), (1.0, .78), (.62, .86), (0, .85), (-.55, .84), (-.92, .74), (-1.10, .55), (-1.12, .36), (-.95, .20), (0, .17), (.95, .20), (1.10, .28), (1.16, .42)], [(1.16, 0), (1.12, .30), (.95, .50), (.60, .60), (0, .63), (-.60, .56), (-.98, .40), (-1.12, .22), (-1.14, 0)], [(0, .16), (.50, .18), (.62, .34), (.64, .55), (.58, .78), (.40, .92), (0, .96), (-.40, .92), (-.58, .78), (-.64, .55), (-.62, .34), (-.50, .18), (0, .16)], .16, .14)
    def f(p):
        q = M(p); d = base(q)
        for zz in (ZW, -ZW): d = U(d, ell(q, (.50, .30, zz), (.17, .27, .34)), .07)   # ailes rondes
        return S(S(d, cab(q), .04), pas_(q), .02)
    cab = lambda q: pave(q, (0, 1.05, -.06), (.50, .73, .56), .12); pas_ = lambda q: np.minimum(disque(q, (.62, .24, ZW), RW+.035, .20, .02), disque(q, (.62, .24, -ZW), RW+.035, .20, .02)); Z = [(lambda v, n: v[:, 1]-(.42+.10*np.cos(v[:, 2]*1.4)), CREME), (dans_(cab), CUIRR), (et(dans_(cab), lambda v, n: v[:, 1]-.36), TAPIS), (lambda v, n: pas_(M(v))-.006, MAT_), (lambda v, n: v[:, 1]-.185, MAT_)]
    corps(b, f, (-.86, .10, -1.24), (.86, 1.0, 1.24), PEINTURE, .0125, 24000, Z, bas=.3)
    for s in (-1, 1):
        ys = lambda z: .42+.10*np.cos(z*1.4); joint(b, f, [(s*1.3, ys(z), z) for z in np.linspace(-.92, .92, 13)], (-s, 0, 0), CHROME, .010, .002)
        joint(b, f, [(s*1.3, .80, .42), (s*1.3, .5, .44), (s*1.3, .30, .36)], (-s, 0, 0)); joint(b, f, [(s*1.3, .80, -.34), (s*1.3, .55, -.40), (s*1.3, .30, -.32)], (-s, 0, 0))
        # phares sur pattes, comme des yeux
        o = np.array((s*.47, .735, .93)); b.plus(*tuyau([o+(-s*.10, -.06, -.06), o], .030, 10), PEINTURE); rond(b, [(.0005, -.15), (.05, -.14), (.09, -.08), (.108, 0), (.110, .03), (.100, .044), (.092, .038)], 34, 'z', o, PEINTURE); rond(b, [(.108, .022), (.115, .032), (.108, .048), (.092, .040)], 34, 'z', o, CHROME); rond(b, [(.094, .038), (.082, .060), (.05, .074), (.0005, .080)], 34, 'z', o, OPT)
        clignotant(b, f, s*.27, .36, .026); [rond(b, [(.0005, -.03), (R_*.8, -.026), (R_, -.004), (R_, .03)], 20, 'z', (s*.25, y_, z_), m_) for y_, R_, z_, m_ in ((.53, .046, -1.075, FEUR), (.42, .030, -1.115, FEUO))]
        o = np.array(sur(f, (s*.56, 1.3, .40), (0, -1, 0))); b.plus(*tuyau([o, o+(s*.03, .09, 0), o+(s*.07, .13, -.01)], .008, 8), CHROME); rond(b, [(.0005, .03), (.035, .022), (.052, 0), (.054, -.012), (.048, -.016), (.0005, -.014)], 24, 'z', o+(s*.10, .15, -.01), CHROME)
    # la porte est devant : poignee, charnieres, et un gros nez chrome
    joint(b, f, [(-.24, .79, 2), (-.27, .5, 2), (-.22, .27, 2), (0, .24, 2), (.22, .27, 2), (.27, .5, 2), (.24, .79, 2)], (0, 0, -1)); h = [sur(f, (-.215, y, 2), (0, 0, -1)) for y in (.60, .48)]; e = np.array((0, 0, .032)); b.plus(*tuyau(spline([h[0], h[0]+e, h[1]+e, h[1]], 6), .010, 8), CHROME)
    o = sur(f, (0, .60, 2), (0, 0, -1)); rond(b, [(.085, -.03), (.088, .006), (.070, .014), (.055, .008), (.0005, .016)], 32, 'z', o, CHROME)
    for z0, sg in ((1.20, 1), (-1.17, -1)): b.plus(*tuyau(spline([(-.44, .27, z0-sg*.26), (-.30, .27, z0-sg*.06), (0, .27, z0), (.30, .27, z0-sg*.06), (.44, .27, z0-sg*.26)], 8), .026, 12), CHROME); immat(b, f, .33 if sg < 0 else .345, sg, .13, .036)
    pb = spline([(-.47, .84, .47), (-.45, 1.05, .39), (-.38, 1.17, .335), (0, 1.21, .315), (.38, 1.17, .335), (.45, 1.05, .39), (.47, .84, .47)], 8); b.plus(*tuyau(pb, .014, 10), CHROME); G["vitre"] = verre(pb)
    fp = lambda p: pave(p, (0, .775, .41), (.47, .055, .045), .04); v, t, n = sculpte(fp, (-.52, .70, .34), (.52, .85, .48), .011, 1600); b.plus(v, t, n, PEINTURE, ao(fp, v, n)); cadrans(b, .78, .366, [(.24, .05), (.06, .026)])
    baquet(b, 0, -.28, .47, -.02, CUIRR, CREME, .24, 8)
    g = lambda p: U(capse(p, (-.42, .86, -.66), (.42, .86, -.66), .065, .065, (0, 1, 0), .8), capse(p, (-.38, .92, -.69), (.38, .92, -.69), .042, .042, (0, 1, 0), .8), .04); v, t, n = sculpte(g, (-.56, .76, -.78), (.56, 1.0, -.56), .012, 2400); b.plus(v, t, n, (hexa("e6d8bb"), CUIR, .8, 0.), ao(g, v, n))
    [b.plus(*brique(sur(f, (x, .60+0*x, -2), (0, 0, 1))+np.array((0, 0, 0)), (.010, .055, .008)), NOIR) for x in np.linspace(-.12, .12, 6)]; b.plus(*tuyau([(-.24, .20, -.95), (-.24, .20, -1.20)], .018, 10), CHROME)
    # remontoir geant dans le dos : c'est un jouet et elle le sait
    o = np.array((0, .80, -1.02)); b.plus(*tuyau([o+(0, -.10, .10), o+(0, .06, -.14)], .020, 10), NICKEL); k = o+(0, .06, -.14); [b.plus(*tuyau(np.array([k+(s*(.085+.075*np.cos(a)), .05+.055*np.sin(a), -.03) for a in np.linspace(0, 2*P, 22, endpoint=False)]), .017, 10, True), NICKEL) for s in (-1, 1)]
    G["caisse"] = b; G["roue"] = jante(RW, .13, "petit", True); G["volant"] = volant(.145)
    return G, {"roues": [[XW, RW, ZW], [-XW, RW, ZW], [XW, RW, -ZW], [-XW, RW, -ZW]], "rayon": RW, "volant": [.235, .82, .22], "pots": [[-.24, .20, -1.22]], "phares": [0, .70, 1.0]}
# ================================================================= grosse americaine
def muscle():
    RW, ZA, ZR, XW = .345, 1.38, -1.28, .755; G = {}; b = Pile()
    base = coque([(2.26, .46), (2.27, .64), (2.20, .745), (1.7, .795), (1.0, .845), (.62, .875), (0, .845), (-.55, .865), (-1.05, .925), (-1.65, .915), (-2.08, .945), (-2.17, .93), (-2.13, .70), (-2.06, .44), (-1.75, .30), (0, .225), (1.9, .25), (2.16, .30), (2.26, .46)], [(2.27, 0), (2.25, .55), (2.16, .76), (1.75, .855), (1.3, .885), (.5, .845), (-.25, .845), (-1.15, .915), (-1.75, .875), (-2.10, .78), (-2.17, .55), (-2.17, 0)], [(0, .20), (.70, .21), (.84, .30), (.90, .48), (.905, .62), (.86, .77), (.76, .90), (.45, .985), (0, 1.0), (-.45, .985), (-.76, .90), (-.86, .77), (-.905, .62), (-.90, .48), (-.84, .30), (-.70, .21), (0, .20)], .09, .09)
    def f(p):
        q = M(p); d = base(q); d = U(d, pave(q, (0, .84, 1.12), (.20, .065, .42), .05), .05)   # prise d'air
        for zz, r in ((ZA, .47), (ZR, .485)): d = U(d, disque(q, (.80, .37, zz), r, .125, .06), .07)
        d = np.maximum(d, .235-q[..., 1]); d = S(d, pave(q, (0, .60, 2.36), (.76, .105, .14), .03), .02)   # la gueule, en creux
        d = S(d, pave(q, (0, .72, -2.24), (.74, .095, .12), .03), .02)
        d = S(d, pave(q, (0, .905, 1.56), (.155, .030, .06), .01), .01)
        return S(S(d, cab(q), .04), pas_(q), .02)
    cab = lambda q: pave(q, (0, 1.12, -.28), (.65, .80, .80), .10); pas_ = lambda q: np.minimum(disque(q, (.98, .365, ZA), RW+.055, .32, .03), disque(q, (.98, .365, ZR), RW+.055, .32, .03))
    Z = [(lambda v, n: np.maximum.reduce([np.abs(np.abs(v[:, 0])-.14)-.085, .60-v[:, 1], .2-n[:, 1], np.where(np.abs(v[:, 2]+.28) > .82, -1, 1)]), CREME, 1), (lambda v, n: np.maximum(2.215-v[:, 2]-.12*(np.abs(v[:, 1]-.60) < .1), pave(M(v), (0, .60, 2.3), (.745, .098, .3), .03)), GRILLE), (lambda v, n: pave(M(v), (0, .72, -2.2), (.735, .090, .10), .03), GRILLE), (dans_(cab), CUIRN), (et(dans_(cab), lambda v, n: v[:, 1]-.36), TAPIS), (lambda v, n: pas_(M(v))-.006, MAT_), (lambda v, n: v[:, 1]-.245, MAT_)]
    corps(b, f, (-1.04, .12, -2.3), (1.04, 1.04, 2.4), PEINTURE, .0165, 40000, Z)
    for s in (-1, 1):
        joint(b, f, [(s*1.4, .82, .46), (s*1.4, .62, .48), (s*1.4, .42, .43), (s*1.4, .32, .34)], (-s, 0, 0)); joint(b, f, [(s*1.4, .32, .34), (s*1.4, .315, 0), (s*1.4, .32, -.50)], (-s, 0, 0)); joint(b, f, [(s*1.4, .32, -.50), (s*1.4, .5, -.60), (s*1.4, .82, -.58)], (-s, 0, 0))
        joint(b, f, [(s*1.4, .285, z) for z in np.linspace(.86, -.76, 8)], (-s, 0, 0), CHROME, .014, .003); h = [sur(f, (s*1.4, .72, z), (-s, 0, 0)) for z in (-.32, -.48)]; e = np.array((s*.03, 0, 0)); b.plus(*tuyau(spline([h[0], h[0]+e, h[1]+e, h[1]], 6), .010, 8), CHROME)
        for i in range(3): joint(b, f, [(s*1.4, .60-i*.045, .98), (s*1.4, .60-i*.045, .84)], (-s, 0, 0), CHROME, .009, .002)
        for x, r in ((.63, .080), (.45, .080)): rond(b, [(r*1.18, -.06), (r*1.22, .0), (r*1.10, .020), (r, .012)], 32, 'z', (s*x, .60, 2.235), CHROME); rond(b, [(r, .010), (r*.8, .034), (r*.45, .048), (.0005, .052)], 32, 'z', (s*x, .60, 2.235), OPT)
        for i in range(3): pave_(b, (s*(.20+i*.19), .72, -2.125), (.078, .062, .018), .016, FEUR, tris=260); 
        clignotant(b, f, s*.60, .405, .034); pave_(b, (s*.62, .415, -2.10), (.07, .026, .03), .015, FEUO, tris=200)
        o = np.array(sur(f, (s*.80, 1.4, .46), (0, -1, 0))); b.plus(*tuyau([o, o+(s*.03, .06, 0), o+(s*.05, .08, 0)], .011, 8), CHROME); q = lambda p: ell(p, (s*.10, .10, -.01), (.085, .052, .075)); v, t, n = sculpte(lambda p: np.maximum(q(p), -.05-p[..., 2]), (s*.10-.1, .03, -.1), (s*.10+.1, .17, .08), .009, 700); b.plus(v+o, t, n, PEINTURE)
        for dx in (0, .075): b.plus(*tuyau([(s*(.42+dx), .255, -1.7), (s*(.42+dx), .25, -2.20)], .032, 12), CHROME); rond(b, [(.026, 0), (.0005, .002)], 14, 'z', (s*(.42+dx), .25, -2.202), NOIR)
    for y in (.645, .60, .555): b.plus(*tuyau([(-.33, y, 2.235), (.33, y, 2.235)], .007, 6), CHROME)
    pave_(b, (0, .60, 2.25), (.055, .035, .014), .012, CHROME, tris=300)
    for z0, sg, y in ((2.29, 1, .465), (-2.19, -1, .50)): b.plus(*tuyau(spline([(-.86, y, z0-sg*.42), (-.76, y, z0-sg*.10), (-.4, y, z0), (0, y, z0+sg*.02), (.4, y, z0), (.76, y, z0-sg*.10), (.86, y, z0-sg*.42)], 8), .036, 12), CHROME)
    pave_(b, (0, .385, 2.27), (.20, .050, .009), .006, BLANC, tris=300); pave_(b, (0, .385, -2.10), (.20, .050, .009), .006, BLANC, tris=300)
    joint(b, f, [(x, 1.4, .72) for x in np.linspace(-.66, .66, 8)], (0, -1, 0)); [joint(b, f, [(s*(.64+.03*z), 1.4, z) for z in np.linspace(.74, 2.05, 9)], (0, -1, 0)) for s in (-1, 1)]; [joint(b, f, [(s*.62, 1.4, z) for z in np.linspace(-1.20, -2.02, 6)], (0, -1, 0)) for s in (-1, 1)]; joint(b, f, [(x, 1.4, -1.16) for x in np.linspace(-.62, .62, 8)], (0, -1, 0))
    for s in (-1, 1):   # epingles de capot
        o = sur(f, (s*.44, 1.4, 1.98), (0, -1, 0)); rond(b, [(.028, -.01), (.028, .006), (.010, .010), (.008, .028), (.0005, .030)], 16, 'y', o, CHROME)
    pb = spline([(-.735, .87, .56), (-.70, 1.03, .44), (-.655, 1.16, .345), (-.58, 1.20, .315), (0, 1.22, .295), (.58, 1.20, .315), (.655, 1.16, .345), (.70, 1.03, .44), (.735, .87, .56)], 8); b.plus(*tuyau(pb, .018, 10), CHROME); G["vitre"] = verre(pb); pave_(b, (0, 1.14, .275), (.10, .028, .012), .012, NOIR)
    fp = lambda p: pave(p, (0, .80, .48), (.64, .085, .06), .04); v, t, n = sculpte(fp, (-.72, .68, .38), (.72, .92, .58), .012, 2600); b.plus(v, t, n, CUIRN, ao(fp, v, n)); cadrans(b, .81, .424, [(.44, .058), (.30, .058), (.18, .030), (.05, .030), (-.05, .030)]); b.plus(*tuyau([(-.55, .83, .425), (-.18, .83, .425)], .006, 6), CHROME)
    b.plus(*tuyau([(0, .33, .20), (0, .50, .14), (0, .62, .09)], .011, 8), CHROME); rond(b, [(.0005, .035), (.022, .03), (.030, .006), (.022, -.018), (.0005, -.024)], 18, 'y', (0, .635, .085), NOIR)
    baquet(b, .345, -.02, .265, 0, CUIRN, CREME, .29); baquet(b, -.345, -.02, .265, 0, CUIRN, CREME, .29); baquet(b, 0, -.80, .62, 0, CUIRN, CREME)
    for sg in (1,): v, t, n = sculpte(lambda p: pave(M(p), (.0, .985, -2.06), (.70, .012, .075), .010), (-.76, .94, -2.2), (.76, 1.03, -1.95), .012, 1100); b.plus(v, t, n, CARBONE); [pave_(b, (s*.60, .955, -2.05), (.012, .035, .05), .008, CARBONE, tris=200) for s in (-1, 1)]
    # un blower chrome qui depasse du capot
    pave_(b, (0, .935, 1.12), (.125, .055, .20), .03, INOX, tris=900); [b.plus(*tuyau([(-.12, .99, 1.12+k*.045), (.12, .99, 1.12+k*.045)], .008, 6), INOX) for k in range(-3, 4)]; pave_(b, (0, 1.03, 1.16), (.115, .045, .10), .03, CHROME, tris=900); pave_(b, (0, 1.035, 1.262), (.095, .030, .004), .003, NOIR, tris=200)
    G["caisse"] = b; G["roue"] = jante(RW, .25, "batons"); G["volant"] = volant(.170, (hexa("6b3f22"), UNI, .2, 0.), (P/2+P, P/6, P-P/6))
    return G, {"roues": [[XW, RW, ZA], [-XW, RW, ZA], [XW+.02, RW, ZR], [-XW-.02, RW, ZR]], "rayon": RW, "volant": [.345, .875, .26], "pots": [[-.45, .25, -2.22], [.45, .25, -2.22]], "phares": [0, .60, 2.2]}
# ================================================================= coin des annees 80
def coin():
    RW, ZA, ZR, XW = .325, 1.24, -1.20, .765; G = {}; b = Pile()
    base = coque([(2.14, .36), (2.13, .47), (1.9, .53), (1.2, .665), (.66, .775), (0, .755), (-.60, .775), (-1.05, .86), (-1.6, .885), (-2.0, .875), (-2.04, .80), (-1.98, .50), (-1.80, .33), (-1.4, .225), (0, .18), (1.8, .20), (2.08, .25), (2.14, .36)], [(2.14, 0), (2.12, .60), (2.0, .80), (1.6, .87), (.9, .86), (.1, .84), (-.8, .90), (-1.5, .945), (-1.95, .92), (-2.04, .80), (-2.05, 0)], [(0, .16), (.78, .17), (.90, .27), (.945, .42), (.92, .58), (.84, .76), (.70, .90), (.4, .96), (0, .97), (-.4, .96), (-.70, .90), (-.84, .76), (-.92, .58), (-.945, .42), (-.90, .27), (-.78, .17), (0, .16)], .05, .05)
    def f(p):
        q = M(p); d = base(q)
        for zz, r in ((ZA, .43), (ZR, .46)): d = U(d, disque(q, (.82, .35, zz), r, .125, .04), .06)
        d = np.maximum(d, .19-q[..., 1]); d = S(d, pave(q, (0, .66, -2.10), (.80, .12, .10), .02), .015)
        for i in range(4): d = S(d, pave(q, (.945, .39+i*.062, -.48), (.05, .017, .40), .008), .008)   # branchies
        return S(S(d, cab(q), .03), pas_(q), .015)
    cab = lambda q: pave(q, (0, 1.10, -.16), (.63, .82, .72), .10); pas_ = lambda q: np.minimum(disque(q, (1.0, .345, ZA), RW+.045, .34, .03), disque(q, (1.0, .345, ZR), RW+.045, .34, .03)); ouie = lambda q: np.minimum.reduce([pave(q, (.945, .39+i*.062, -.48), (.05, .017, .40), .008) for i in range(4)])
    Z = [(lambda v, n: v[:, 1]-.285, CARBONE), (lambda v, n: pave(M(v), (0, .66, -2.10), (.80, .12, .10), .02)-.004, GRILLE), (lambda v, n: ouie(M(v))-.003, GRILLE), (dans_(cab), CUIRB), (et(dans_(cab), lambda v, n: v[:, 1]-.32), TAPIS), (lambda v, n: pas_(M(v))-.006, MAT_), (lambda v, n: v[:, 1]-.20, MAT_)]
    corps(b, f, (-1.06, .10, -2.2), (1.06, 1.0, 2.28), PEINTURE, .0160, 40000, Z, bas=.28)
    for s in (-1, 1):
        joint(b, f, [(s*1.4, .74, .52), (s*1.4, .55, .60), (s*1.4, .34, .50)], (-s, 0, 0)); joint(b, f, [(s*1.4, .34, .50), (s*1.4, .325, 0), (s*1.4, .335, -.06)], (-s, 0, 0)); joint(b, f, [(s*1.4, .335, -.06), (s*1.4, .5, -.03), (s*1.4, .74, -.10)], (-s, 0, 0))
        # phares escamotables, sortis pour la nuit
        z0 = 1.50; Q = rot('x', -.03); pave_(b, (s*.52, .685, z0), (.175, .075, .135), .025, PEINTURE, Q, 900); pave_(b, (s*.52, .690, z0+.128), (.155, .058, .012), .010, NOIR, Q, 300); pave_(b, (s*.52, .690, z0+.138), (.140, .044, .012), .012, OPT, Q, 300)
        pave_(b, (s*.62, .425, 2.085), (.14, .026, .05), .012, FEUO, tris=240); pave_(b, (s*.62, .345, 2.085), (.15, .040, .045), .012, FEUJ, tris=240)
        pave_(b, (s*.50, .70, -2.010), (.26, .042, .022), .012, FEUR, tris=300); pave_(b, (s*.50, .61, -2.010), (.26, .026, .022), .012, FEUO, tris=300)
        o = np.array(sur(f, (s*.76, 1.4, .50), (0, -1, 0))); b.plus(*tuyau([o, o+(s*.04, .06, 0), o+(s*.09, .075, 0)], .014, 8), CARBONE); pave_(b, o+(s*.15, .10, -.01), (.085, .045, .035), .025, PEINTURE, tris=400)
        rond(b, [(.055, .06), (.058, -.02), (.048, -.03), (.042, .02)], 24, 'z', (s*.20, .335, -1.83), INOX); rond(b, [(.044, .02), (.0005, .021)], 20, 'z', (s*.20, .335, -1.83), NOIR)
    pave_(b, (0, .66, -2.005), (.20, .050, .012), .008, BLANC, tris=300); [b.plus(*tuyau([(-.24+0*i, .575-i*.022, -2.0), (.24, .575-i*.022, -2.0)], .005, 5), NOIR) for i in range(2)]; pave_(b, (0, .385, 2.11), (.20, .045, .03), .01, NOIR, tris=300); pave_(b, (0, .385, 2.145), (.18, .042, .006), .005, BLANC, tris=300)
    patch(b, f, (0, .30, 2.05), (.80, .035, .20), .02, .035, CARBONE, .013, 1200)   # lame avant
    # persiennes du capot moteur, aileron, arceau targa
    for i in range(6): z0 = -1.02-i*.125; y = float(sur(f, (0, 1.4, z0), (0, -1, 0))[1]); pave_(b, (0, y+.022, z0), (.40, .010, .055), .008, CARBONE, rot('x', .30), 260)
    v, t, n = sculpte(lambda p: pave(M(p), (0, 1.135, -1.92), (.86, .016, .15), .014, rot('x', .10)), (-.92, 1.08, -2.12), (.92, 1.20, -1.72), .0125, 1800); b.plus(v, t, n, PEINTURE)
    for s in (-1, 1): pave_(b, (s*.60, 1.0, -1.88), (.016, .135, .10), .010, CARBONE, tris=300); pave_(b, (s*.862, 1.13, -1.92), (.010, .055, .17), .008, CARBONE, tris=240)
    b.plus(*tuyau(spline([(-.70, .74, -.84), (-.665, 1.02, -.90), (-.58, 1.16, -.93), (0, 1.20, -.94), (.58, 1.16, -.93), (.665, 1.02, -.90), (.70, .74, -.84)], 8), .040, 12), CARBONE)
    joint(b, f, [(x, 1.4, .78) for x in np.linspace(-.66, .66, 8)], (0, -1, 0)); [joint(b, f, [(s*(.70-.02*z), 1.4, z) for z in np.linspace(.80, 1.92, 8)], (0, -1, 0)) for s in (-1, 1)]; joint(b, f, [(x, 1.4, 1.94) for x in np.linspace(-.66, .66, 8)], (0, -1, 0))
    for s in (-1, 1): joint(b, f, [(s*1.5, .325+.0*z, z) for z in np.linspace(.80, -.74, 7)], (-s, 0, 0), CARBONE, .018, .002)
    pb = spline([(-.725, .765, .60), (-.68, .93, .36), (-.63, 1.07, .16), (-.56, 1.11, .11), (0, 1.13, .09), (.56, 1.11, .11), (.63, 1.07, .16), (.68, .93, .36), (.725, .765, .60)], 8); b.plus(*tuyau(pb, .016, 10), CARBONE); G["vitre"] = verre(pb, (0, .8, .6)); pave_(b, (0, 1.06, .09), (.09, .025, .012), .012, NOIR)
    fp = lambda p: U(pave(p, (0, .70, .46), (.62, .07, .09), .03), pave(p, (.315, .755, .43), (.19, .055, .07), .03), .02); v, t, n = sculpte(fp, (-.7, .6, .33), (.7, .85, .58), .012, 2600); b.plus(v, t, n, CUIRN, ao(fp, v, n)); pave_(b, (.315, .755, .362), (.155, .036, .006), .004, (hexa("ff5a1f"), STOP, .2, 0.), tris=200); [pave_(b, (-.20-i*.09, .70, .372), (.032, .020, .006), .004, (hexa("ffb030"), CLIGN, .2, 0.), tris=120) for i in range(3)]
    fc = lambda p: pave(p, (0, .40, -.10), (.085, .12, .50), .03); v, t, n = sculpte(fc, (-.12, .25, -.64), (.12, .55, .44), .012, 1200); b.plus(v, t, n, CUIRN, ao(fc, v, n)); b.plus(*tuyau([(0, .50, .10), (0, .60, .07)], .009, 8), INOX); rond(b, [(.0005, .025), (.020, .02), (.024, 0), (.016, -.014), (.0005, -.018)], 18, 'y', (0, .625, .065), NOIR)
    baquet(b, .335, -.10, .24, -.06, CUIRB, CUIRN, .30); baquet(b, -.335, -.10, .24, -.06, CUIRB, CUIRN, .30)
    G["caisse"] = b; G["roue"] = jante(RW, .27, "turbine"); G["volant"] = volant(.160, NOIR, (0, P, -P/2), NOIR)
    return G, {"roues": [[XW, RW, ZA], [-XW, RW, ZA], [XW+.03, RW, ZR], [-XW-.03, RW, ZR]], "rayon": RW, "volant": [.335, .77, .20], "pots": [[-.20, .30, -2.04], [.20, .30, -2.04]], "phares": [0, .69, 1.66]}
# ================================================================= tout-terrain
def jeep():
    RW, ZA, ZR, XW = .395, 1.13, -1.06, .70; G = {}; b = Pile()
    def f(p):
        q = M(p); d = pave(q, (0, .72, -.62), (.72, .26, 1.02), .05); d = U(d, pave(np.stack([q[..., 0]+.06*np.clip((q[..., 2]-.4)/1.2, 0, 1), q[..., 1], q[..., 2]], -1), (0, .80, .92), (.50, .21, .70), .055), .03); d = U(d, pave(q, (0, .76, .40), (.70, .23, .10), .04), .03)
        ga = pave(q, (.66, .875, 1.12), (.20, .022, .56), .018); de = np.stack([q[..., 0]*0, q[..., 1]-.6, q[..., 2]], -1); ga = np.minimum(ga, pave(q, (.66, .74, .50), (.20, .022, .17), .018, rot('x', .95))); d = np.minimum(d, ga)   # ailes plates
        d = U(d, pave(q, (.70, .84, ZR), (.15, .022, .52), .018), .02)
        d = S(d, cab(q), .015)
        d = S(d, U(pave(q, (.75, 1.10, -.02), (.2, .42, .26), .12), pave(q, (.75, 1.3, -.02), (.2, .40, .34), .08), .05), .012)   # portes echancrees
        d = S(d, pas_(q), .012)
        for i in range(-3, 4): d = S(d, pave(p, (i*.082, .795, 1.64), (.020, .115, .06), .018), .006)
        return d
    cab = lambda q: pave(q, (0, 1.40, -.62), (.655, .90, .95), .05); pas_ = lambda q: np.minimum(disque(q, (.78, .40, ZA), RW+.07, .32, .03), disque(q, (.92, .40, ZR), RW+.07, .30, .03))
    Z = [(dans_(cab), TOILE), (et(dans_(cab), lambda v, n: v[:, 1]-.55), TAPIS), (lambda v, n: pas_(M(v))-.005, MAT_), (lambda v, n: v[:, 1]-.47, MAT_), (lambda v, n: np.minimum.reduce([pave(v, (i*.082, .795, 1.64), (.020, .115, .06), .018) for i in range(-3, 4)])-.004, GRILLE)]
    corps(b, f, (-.94, .40, -1.72), (.94, 1.08, 1.72), PEINTURE, .0145, 34000, Z, bas=.5)
    # chassis, ponts, amortisseurs
    for s in (-1, 1): b.plus(*tuyau([(s*.40, .44, 1.66), (s*.40, .44, -1.60)], .038, 8), NOIR); b.plus(*tuyau([(s*.74, .43, .62), (s*.76, .40, .3), (s*.76, .40, -.42), (s*.74, .43, -.62)], .032, 10), TOLE)
    for z in (ZA, ZR): b.plus(*tuyau([(-.62, .38, z), (.62, .38, z)], .042, 10), NOIR); rond(b, [(.0005, -.12), (.08, -.09), (.11, 0), (.08, .09), (.0005, .12)], 20, 'z', (.10, .38, z), TOLE); [b.plus(*tuyau([(s*.46, .40, z), (s*.42, .74, z-.05)], .026, 8), (hexa("d8a23a"), UNI, .35, 0.)) for s in (-1, 1)]
    for s in (-1, 1):
        o = (s*.375, .845, 1.60); rond(b, [(.118, -.03), (.122, .016), (.110, .028), (.100, .020)], 34, 'z', o, CHROME); rond(b, [(.102, .016), (.085, .042), (.05, .056), (.0005, .062)], 34, 'z', o, OPT); rond(b, [(.040, 0), (.040, .02), (.030, .030), (.0005, .034)], 20, 'z', (s*.70, .905, 1.60), FEUO); rond(b, [(.045, -.02), (.047, .006), (.040, .008)], 20, 'z', (s*.70, .905, 1.60), NOIR)
        pave_(b, (s*.62, .73, -1.66), (.055, .085, .022), .012, FEUR, tris=240); pave_(b, (s*.62, .60, -1.66), (.055, .035, .022), .012, FEUO, tris=200)
        b.plus(*tuyau([(s*.68, .98, .42), (s*.80, 1.10, .40)], .010, 8), NOIR); pave_(b, (s*.83, 1.15, .39), (.065, .085, .018), .014, NOIR, tris=300)
        for z in (.72, 1.30): pave_(b, (s*.47, .93, z), (.014, .035, .014), .006, NOIR, tris=120)
        b.plus(*tuyau([(s*.735, .80, -.40), (s*.755, .80, -.50)], .012, 8), NOIR)
    pave_(b, (0, .50, 1.74), (.72, .065, .055), .012, TOLE, tris=500); pave_(b, (0, .50, -1.72), (.66, .055, .045), .012, TOLE, tris=400); rond(b, [(.0005, -.10), (.055, -.10), (.055, .10), (.0005, .10)], 22, 'x', (0, .575, 1.75), INOX); [rond(b, [(.03, -.10), (.075, -.10), (.075, -.112), (.03, -.112)] if s < 0 else [(.03, .10), (.075, .10), (.075, .112), (.03, .112)], 22, 'x', (0, .575, 1.75), NOIR) for s in (-1, 1)]; b.plus(*tuyau(np.array([(-.02+.028*np.cos(a), .50+.035*np.sin(a), 1.815) for a in np.linspace(.3, 2*P-.6, 14)]), .010, 8), (hexa("c0322a"), UNI, .4, 0.))
    immat(b, lambda p: pave(p, (0, .50, 0), (.66, .06, 1.79), .01), .50, 1, .17, .045); pave_(b, (-.42, .66, -1.655), (.13, .045, .009), .006, BLANC, tris=240)
    joint(b, f, [(x, 1.4, .49) for x in np.linspace(-.46, .46, 6)], (0, -1, 0)); [joint(b, f, [(s*(.455-.05*np.clip((z-.4)/1.2, 0, 1)), 1.4, z) for z in np.linspace(.50, 1.58, 7)], (0, -1, 0)) for s in (-1, 1)]
    # pare-brise droit, arceaux, filet de cordes
    pb = np.array([(-.64, .99, .43), (-.62, 1.42, .33), (-.58, 1.455, .322), (.58, 1.455, .322), (.62, 1.42, .33), (.64, .99, .43)]); b.plus(*tuyau(spline(pb, 6), .022, 10), PEINTURE); b.plus(*tuyau([(-.64, 1.0, .428), (.64, 1.0, .428)], .020, 8), PEINTURE); b.plus(*tuyau([(0, 1.0, .428), (0, 1.455, .322)], .010, 6), NOIR); G["vitre"] = verre(np.concatenate([pb, pb[:1]]), (0, .22, .97)); [b.plus(*tuyau([(s*.10, 1.02, .435), (s*.36, 1.20, .395)], .005, 5), NOIR) for s in (1, -1)]
    for z, zt in ((-.60, -.66), (-1.50, -1.46)): b.plus(*tuyau(spline([(-.66, .92, z), (-.655, 1.42, zt), (-.58, 1.56, zt), (0, 1.58, zt), (.58, 1.56, zt), (.655, 1.42, zt), (.66, .92, z)], 7), .030, 12), NOIR)
    for s in (-1, 1): b.plus(*tuyau([(s*.60, 1.55, -.66), (s*.60, 1.55, -1.46)], .026, 10), NOIR); b.plus(*tuyau([(s*.60, 1.545, -.66), (s*.60, 1.47, .33)], .022, 10), NOIR)
    b.plus(*tuyau([(-.62, 1.62, -.66), (.62, 1.62, -.66)], .018, 8), NOIR)   # rampe de phares
    for x in (-.42, -.14, .14, .42): rond(b, [(.0005, -.07), (.05, -.06), (.082, 0), (.082, .02), (.074, .022)], 26, 'z', (x, 1.715, -.64), NOIR); rond(b, [(.076, .018), (.06, .034), (.0005, .042)], 26, 'z', (x, 1.715, -.64), FEUJ)
    fp = lambda p: pave(p, (0, .90, .34), (.64, .075, .035), .02); v, t, n = sculpte(fp, (-.7, .8, .28), (.7, 1.0, .40), .012, 1600); b.plus(v, t, n, PEINTURE, ao(fp, v, n)); cadrans(b, .905, .298, [(.33, .055), (.17, .034), (.07, .034), (-.03, .034)]); b.plus(*tuyau([(-.24, .93, .29), (-.54, .93, .29)], .012, 8), NOIR)
    b.plus(*tuyau([(0, .52, .12), (.02, .74, .06)], .010, 8), INOX); rond(b, [(.0005, .025), (.022, .02), (.026, 0), (.016, -.014), (.0005, -.018)], 18, 'y', (.02, .755, .055), NOIR); b.plus(*tuyau([(-.07, .52, .10), (-.075, .68, .07)], .008, 8), INOX)
    for x, z in ((.33, -.18), (-.33, -.18)): baquet(b, x, z, .235, .22, TOILE, None, .25, 4)
    baquet(b, 0, -1.06, .56, .22, TOILE, None, .23, 8)
    # roue de secours, jerrican, pelle
    w = jante(RW, .22, "acier"); Q = rot('y', P/2)
    for v, t, n, c, r, a in w.l: b.l.append([(v@Q.T+np.array((.12, .86, -1.80))).astype('f4'), t, (n@Q.T).astype('f4'), c, r, a])
    pave_(b, (-.50, .87, -1.76), (.15, .19, .070), .025, (hexa("6b2a22"), UNI, .5, 0.), tris=700); [b.plus(*tuyau([(-.50+x, 1.07, -1.80), (-.50+x, 1.10, -1.76), (-.50+x, 1.07, -1.72)], .009, 6), NOIR) for x in (-.05, 0, .05)]
    b.plus(*tuyau([(-.745, .90, -1.40), (-.745, .90, -.62)], .014, 8), BOIS); pave_(b, (-.745, .90, -1.50), (.010, .075, .11), .008, TOLE, tris=240); b.plus(*tuyau([(-.35, .40, -1.3), (-.35, .40, -1.78)], .028, 10), TOLE); b.plus(*tuyau([(.62, .95, .58), (.63, 1.7, .52), (.64, 2.25, .44)], [.007, .005, .003], 6), NOIR)
    G["caisse"] = b; G["roue"] = jante(RW, .24, "acier"); G["volant"] = volant(.175, NOIR, (0, P*2/3, P*4/3), NOIR)
    return G, {"roues": [[XW, RW, ZA], [-XW, RW, ZA], [XW, RW, ZR], [-XW, RW, ZR]], "rayon": RW, "volant": [.33, .985, .16], "incl": .55, "pots": [[-.35, .40, -1.80]], "phares": [0, .85, 1.62]}
# ================================================================= combi
def combi():
    RW, ZA, ZR, XW = .325, 1.22, -1.22, .70; G = {}; b = Pile()
    base = coque([(2.10, .44), (2.14, .75), (2.10, 1.10), (1.99, 1.42), (1.86, 1.72), (1.66, 1.90), (1.2, 1.975), (0, 1.99), (-1.3, 1.975), (-1.86, 1.88), (-2.02, 1.62), (-2.09, 1.10), (-2.11, .66), (-2.05, .40), (-1.8, .30), (0, .27), (1.8, .29), (2.04, .34), (2.10, .44)], [(2.14, 0), (2.10, .38), (1.94, .66), (1.62, .80), (1.0, .845), (0, .855), (-1.2, .845), (-1.75, .80), (-2.02, .64), (-2.10, .36), (-2.12, 0)], [(0, .26), (.70, .27), (.82, .38), (.855, .70), (.850, 1.05), (.815, 1.45), (.765, 1.74), (.64, 1.92), (.35, 2.0), (0, 2.01), (-.35, 2.0), (-.64, 1.92), (-.765, 1.74), (-.815, 1.45), (-.850, 1.05), (-.855, .70), (-.82, .38), (-.70, .27), (0, .26)], .16, .12)
    FEN = [(1.20, .30), (.44, .28), (-.28, .28), (-1.0, .28)]
    def f(p):
        q = M(p); d = base(q); cre = base(np.stack([q[..., 0]*1.09, (q[..., 1]-1.1)*1.075+1.1, q[..., 2]*1.032], -1)); d = np.maximum(d, -np.maximum(cre, .50-q[..., 1]))   # l'habitacle
        for z, h in FEN: d = S(d, pave(q, (.85, 1.42, z), (.25, .215, h), .085), .012)
        d = S(d, pave(q, (.29, 1.46, 1.95), (.255, .205, .35), .08), .012); d = S(d, pave(q, (0, 1.46, -2.0), (.50, .19, .30), .09), .012)
        d = S(d, pave(q, (0, 2.05, .10), (.53, .30, 1.44), .10), .015)   # toit de toile, replie
        return S(d, pas_(q), .02)
    cab = lambda q: np.maximum(base(np.stack([q[..., 0]*1.09, (q[..., 1]-1.1)*1.075+1.1, q[..., 2]*1.032], -1)), .50-q[..., 1]); pas_ = lambda q: np.minimum(disque(q, (.90, .345, ZA), RW+.05, .34, .03), disque(q, (.90, .345, ZR), RW+.05, .34, .03)); BOISC = (hexa("7a4a2a"), UNI, .6, 0.); GARN = (hexa("d9c6a0"), CUIR, .8, 0.)
    def haut(v, n): q = np.abs(v[:, 0]); return np.where(v[:, 2] > 1.2, .60+np.clip(q/.66, 0, 1)**1.5*.525, 1.125)-v[:, 1]
    Z = [(haut, CREME), (dans_(cab, .008), GARN), (et(dans_(cab, .008), lambda v, n: v[:, 1]-.53), BOISC), (lambda v, n: pas_(M(v))-.006, MAT_), (lambda v, n: v[:, 1]-.30, MAT_)]
    corps(b, f, (-1.0, .16, -2.26), (1.0, 2.12, 2.28), PEINTURE, .0190, 44000, Z, (.02, .05, .12), .4)
    for s in (-1, 1):
        joint(b, f, [(s*1.4, 1.125, z) for z in np.linspace(1.55, -1.90, 14)], (-s, 0, 0), CHROME, .011, .003); joint(b, f, [(s*.66*t, .60+t**1.5*.525, 3) for t in np.linspace(.0, 1, 9)], (0, 0, -1), CHROME, .011, .003)
        for z in (1.56, .82): joint(b, f, [(s*1.4, 1.10, z), (s*1.4, .8, z), (s*1.4, .42+.18*(z > 1), z)], (-s, 0, 0))
        if s < 0:
            for z in (.08, -.64): joint(b, f, [(s*1.4, 1.10, z), (s*1.4, .8, z), (s*1.4, .42, z)], (-s, 0, 0))
        joint(b, f, [(s*1.4, .37, z) for z in np.linspace(.78, -.78, 8)], (-s, 0, 0), CHROME, .013, .003); h = [sur(f, (s*1.4, 1.02, z), (-s, 0, 0)) for z in (.96, .84)]; e = np.array((s*.03, 0, 0)); b.plus(*tuyau(spline([h[0], h[0]+e, h[1]+e, h[1]], 6), .010, 8), CHROME)
        phare(b, f, s*.535, .80, .105, inc=-.05, rentre=.03); clignotant(b, f, s*.535, 1.02, .030); feu(b, f, s*.60, .82, .050, FEUR); feu(b, f, s*.60, .69, .036, FEUO)
        o = sur(f, (s*1.4, 1.18, 1.56), (-s, 0, 0)); b.plus(*tuyau([o, o+(s*.10, .06, .06), o+(s*.13, .14, .06)], .008, 8), CHROME); rond(b, [(.0005, .02), (.05, .016), (.072, 0), (.072, -.010), (.0005, -.012)], 26, 'z', o+(s*.14, .20, .06), CHROME)
        for i in range(6): zc = -1.42-i*.055; b.plus(*tuyau(ligne(f, [(s*1.4, 1.26, zc), (s*1.4, 1.36, zc-.01)], (-s, 0, 0), 0, .001), .010, 6), NOIR)
    o = sur(f, (0, .92, 3), (0, 0, -1)); rond(b, [(.165, -.03), (.168, .008), (.150, .014), (.142, .008)], 40, 'z', o, CHROME); b.plus(*tuyau(np.array([o+np.array((.105*np.cos(a), .105*np.sin(a), .008)) for a in (P*.5, P*1.3, P*.1, P*.9, P*1.7)]), .010, 6, True), CHROME)   # une etoile, pas de marque
    for z0, sg, y in ((2.20, 1, .47), (-2.18, -1, .47)): b.plus(*tuyau(spline([(-.82, y, z0-sg*.50), (-.74, y, z0-sg*.22), (-.42, y, z0-sg*.03), (0, y, z0), (.42, y, z0-sg*.03), (.74, y, z0-sg*.22), (.82, y, z0-sg*.50)], 8), .042, 12), CREME); [b.plus(*tuyau([(x, .40, z0+sg*.0), (x, .47, z0+sg*.035), (x, .56, z0)], [.020, .026, .018], 10), CHROME) for x in (-.34, .34)]
    pave_(b, (0, .60, 2.155), (.19, .048, .009), .006, BLANC, tris=300); pave_(b, (0, .66, -2.13), (.19, .048, .009), .006, BLANC, tris=300); joint(b, f, [(-.52, 1.18, -3), (-.56, .8, -3), (-.52, .56, -3), (.52, .56, -3), (.56, .8, -3), (.52, 1.18, -3)], (0, 0, 1)); h = [sur(f, (x, .98, -3), (0, 0, 1)) for x in (-.06, .06)]; e = np.array((0, 0, -.03)); b.plus(*tuyau(spline([h[0], h[0]+e, h[1]+e, h[1]], 6), .010, 8), CHROME)
    # montant du pare-brise en deux parties, vitres
    g = Pile()
    for s in (-1, 1):
        q = [(s*.05, 1.27), (s*.53, 1.27), (s*.53, 1.655), (s*.05, 1.655), (s*.05, 1.27)]; pts = np.array([(x, y, 2.055-(y-1.18)*.36-max(abs(x)-.25, 0)**1.6*.42) for x, y in q]); g.l += verre(pts, (0, .3, .95)).l
    G["vitre"] = g
    # toile repliee, galerie, valises
    k = lambda p: U(U(capse(p, (-.55, 2.03, -1.30), (.55, 2.03, -1.30), .06, .06, (0, 1, 0), .8), capse(p, (-.55, 2.06, -1.42), (.55, 2.06, -1.42), .055, .055, (0, 1, 0), .8), .03), capse(p, (-.53, 2.035, -1.53), (.53, 2.035, -1.53), .05, .05, (0, 1, 0), .8), .03); v, t, n = sculpte(k, (-.68, 1.93, -1.64), (.68, 2.16, -1.2), .014, 3000); b.plus(v, t, n, CUIRB, ao(k, v, n))
    for s in (-1, 1): b.plus(*tuyau([(s*.60, 1.985, -1.2), (s*.60, 1.985, 1.36)], .012, 8), CHROME)
    # planche de surf sanglee au cote gauche du toit
    sf = lambda p: ell(p, (.0, .0, .0), (.215, .032, 1.12)); v, t, n = sculpte(sf, (-.25, -.06, -1.2), (.25, .06, 1.2), .014, 1800); Q = rot('z', .95); c0 = np.array((-.86, 1.86, -.1)); ZS = [(lambda v, n: np.abs(v[:, 0])-.03, (hexa("d9572b"), UNI, .2, 0.), 1), (lambda v, n: np.abs(np.abs(v[:, 0])-.072)-.013, (hexa("1f6f66"), UNI, .2, 0.), 1)]; v, t, n, z = trancher(v, t, n, ZS); [b.plus(v@Q.T+c0, t[z == i], n@Q.T, m_) for i, m_ in enumerate([(hexa("ece6da"), UNI, .2, 0.)]+[q[1] for q in ZS])]
    for z in (.45, -.65): b.plus(*tuyau([(-.66, 1.92, z), (-.80, 1.98, z), (-.98, 1.78, z), (-.90, 1.70, z), (-.83, 1.72, z)], .012, 8), NOIR)
    fp = lambda p: pave(p, (0, 1.10, 1.86), (.66, .075, .10), .05); v, t, n = sculpte(fp, (-.74, 1.0, 1.72), (.74, 1.2, 2.0), .013, 2200); b.plus(v, t, n, PEINTURE, ao(fp, v, n)); cadrans(b, 1.11, 1.758, [(.36, .060), (.20, .034)]); b.plus(*tuyau([(-.10, 1.12, 1.755), (-.5, 1.12, 1.755)], .008, 6), CHROME)
    b.plus(*tuyau([(0, .50, 1.55), (0, .86, 1.42)], .010, 8), CHROME); rond(b, [(.0005, .03), (.026, .024), (.030, 0), (.020, -.016), (.0005, -.02)], 18, 'y', (0, .875, 1.415), CREME)
    b.plus(*tuyau([(.36, .52, 1.72), (.36, 1.06, 1.60)], .018, 8), CREME)
    for z in (1.10, .02, -1.02): baquet(b, 0, z, .70, .30, CUIRB, (hexa("1f6f66"), CUIR, .5, 0.), .26, 13)
    b.plus(*tuyau([(-.45, .30, -1.9), (-.45, .29, -2.22)], .028, 12), CHROME)
    # guirlande sous le toit
    for s in (-1, 1): [rond(b, [(.0005, .02), (.016, .008), (.018, -.008), (.0005, -.022)], 10, 'y', (s*.57, 1.80-.02*abs(np.sin(z*5)), z), FEUJ) for z in np.linspace(-1.2, 1.2, 9)]
    G["caisse"] = b; G["roue"] = jante(RW, .19, "chrome", True); G["volant"] = volant(.205, CREME, (0, P))
    return G, {"roues": [[XW, RW, ZA], [-XW, RW, ZA], [XW, RW, ZR], [-XW, RW, ZR]], "rayon": RW, "volant": [.36, 1.10, 1.50], "incl": 1.05, "pots": [[-.45, .29, -2.24]], "phares": [0, .80, 2.12]}
AUTOS = {"bulle": bulle, "muscle": muscle, "coin": coin, "jeep": jeep, "combi": combi}
if __name__ == "__main__":
    for k in sys.argv[2:]: G, inf = AUTOS[k](); ecrire(k, G, inf, sys.argv[1])
