"""Les arbres : troncs et branches qui se ramifient, couverts de rameaux photographies (feuilles et ecorces : ez-tree, licence MIT). Pour chaque essence : un maillage complet,
un maillage allege et huit vues peintes pour le lointain. NAT=dossier des photos python arbres.py SORTIE   ->  bois.bin, mat_r_1024_9.rgba, imp_*.rgba, imn_*.rgba, apercus"""
import sys, os, json, math, struct, numpy as np, cv2
from scipy.ndimage import gaussian_filter, map_coordinates
D, NAT = sys.argv[1], os.environ["NAT"]; E = NAT+"/_dgreenheck_ez-tree/package/src/lib/assets/"; R = 1024; P = math.pi
from PIL import Image; cv2.setNumThreads(1)
def photo(f, r=R): a = np.asarray(Image.open(f).convert("RGBA").resize((r, r), Image.LANCZOS)).astype('f4')/255; return a
def etale(c, a):   # la couleur des feuilles deborde sous le transparent : pas de lisere au bord
    o, w = c*a[..., None], a.copy(); f, g = o.copy(), w.copy()
    for s in (2, 6, 18, 60): f += gaussian_filter(o, (s, s, 0))*.05*(g < .98)[..., None]; g += gaussian_filter(w, s)*.05*(g < .98)
    q = f/np.maximum(g, 1e-6)[..., None]; m = o.sum((0, 1))/w.sum(); return np.where((g > 1e-5)[..., None], q, m)
def bouquet(src, brins, tige, gain, sat, graine):   # brins : (x, y, angle, taille) du fond vers l'avant, dans un carre de 1, y vers le haut
    s = photo(src); s[..., :3] = np.clip(etale(s[..., :3], s[..., 3]), 0, 1); g = s[..., :3].mean(2, keepdims=True); s[..., :3] = np.clip((g+(s[..., :3]-g)*sat)*np.array(gain), 0, 1); rg = np.random.default_rng(graine); c = np.zeros((R, R, 4), 'f4'); n = len(brins)
    def dessus(o): a = o[..., 3:4]; c[..., :3] = o[..., :3]*a+c[..., :3]*(1-a); c[..., 3:4] = a+c[..., 3:4]*(1-a)
    for i, (x, y, an, t) in enumerate(brins):
        if i == int(n*.45):   # la tige passe au milieu
            l = np.zeros((R, R, 4), 'f4'); l[..., :3] = (.20, .15, .10)
            for (u, v), (w, z), e in tige: cv2.line(l, (int(u*R), int((1-v)*R)), (int(w*R), int((1-z)*R)), (.24, .18, .12, 1.), e, cv2.LINE_AA)
            dessus(l)
        ca, sa = math.cos(an)*t, math.sin(an)*t; f = -1 if rg.random() < .5 else 1; M = np.array([[ca*f, -sa, 0], [sa*f, ca, 0]], 'f4'); M[:, 2] = np.array((x*R, (1-y)*R))-M[:, :2]@np.array((R*.5, R*.97)); q = cv2.warpAffine(s, M, (R, R), flags=cv2.INTER_AREA if t < .5 else cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)); q[..., :3] *= (.46+.60*(i/max(n-1, 1)))*rg.uniform(.9, 1.1); dessus(q)
    a = np.clip(c[..., 3], 0, 1); k = c[..., :3]/np.maximum(a, 1e-3)[..., None]; k = etale(np.clip(k, 0, 1), a); m = np.ones((R, R)); m[:6] = m[-3:] = 0; m[:, :6] = m[:, -6:] = 0; return np.dstack([k, a*m])
def eventail(n, L, ouv, t0, t1, g, axe=.62):   # des brins de part et d'autre d'un axe
    rg = np.random.default_rng(g); o = []
    for i in range(n): u = (i*.618) % 1; s = 1 if i % 2 else -1; y = .03+u*axe; o.append((.5+rg.uniform(-.03, .03), y, s*ouv*(1-.62*u)*rg.uniform(.55, 1.2), rg.uniform(t0, t1)*(1-.25*u)))
    return [(x, y, a, t) for x, y, a, t in o]+[(.5, axe*.9, rg.uniform(-.3, .3), t1*.9), (.5, axe*.7, .5, t1*.8), (.5, axe*.7, -.5, t1*.8)]
tg = [((.5, 0), (.5, .35), 9), ((.5, .35), (.5, .66), 5)]
BO = [(E+"leaves/oak_color.png", eventail(16, 1, 1.25, .36, .50, 1), tg, (1.12, 1.10, .92), .78, 1),
     (E+"leaves/ash_color.png", eventail(20, 1, 1.20, .38, .54, 2), tg, (1.16, 1.06, .86), .72, 2),
     (E+"leaves/aspen_color.png", eventail(15, 1, 1.05, .36, .50, 3), tg, (.78, .98, .72), .74, 3),
     (E+"leaves/pine_color.png", [(x, y, a*.85, t) for x, y, a, t in eventail(17, 1, 1.15, .30, .46, 4, .70)], tg, (.86, .98, .90), .62, 4),
     (E+"leaves/pine_color.png", [(.5, .34, a, t) for a, t in zip(np.random.default_rng(6).uniform(-2.0, 2.0, 15), np.random.default_rng(7).uniform(.34, .60, 15))], [((.5, 0), (.5, .4), 12)], (1.0, 1.02, .84), .62, 5)]
from concurrent.futures import ThreadPoolExecutor
CACHE = D+"/_rameaux.npy"   # a effacer si les rameaux changent
if os.path.exists(CACHE): C = list(np.load(CACHE))
else:
    with ThreadPoolExecutor(4) as ex: C = list(ex.map(lambda a: bouquet(*a), BO))
    np.save(CACHE, np.stack(C).astype('f4'))
C[2][..., :3] = np.clip(C[2][..., :3]@np.array([[.62, .22, .05], [.35, .72, .10], [0., .05, .80]], 'f4'), 0, 1)   # le tremble : jaune vert, pas orange
def ecorce(n, sat, gain): a = photo(E+"bark/%s_color_1k.jpg" % n); ao = photo(E+"bark/%s_ao_1k.jpg" % n)[..., :1]; g = a[..., :3].mean(2, keepdims=True); return np.dstack([np.clip((g+(a[..., :3]-g)*sat)*gain*(.35+.65*ao), 0, 1), np.ones((R, R))])
C += [ecorce("willow", .75, .62), ecorce("pine", .70, .85), ecorce("birch", .7, .80), ecorce("oak", .6, .80)]; C = np.stack(C).astype('f4'); o8 = lambda a: (np.clip(a, 0, 1)*255+.5).astype('u1'); o8(C).tofile(D+"/mat_r_%d_%d.rgba" % (R, len(C)))
CH, FR, TR, SA, PI, E0, E1, E2, E3 = range(9)
# ---------------------------------------------------------------- pousser
class Arbre:
    def __init__(s, g, ec, fe): s.rg = np.random.default_rng(g); s.ec, s.fe = ec, fe; s.tubes, s.cartes = [], []
    def rameau(s, o, d, L, r0, r1, n, gn, mont, niv):   # une branche : une ligne qui ondule et remonte vers la lumiere
        p, q = [np.array(o, 'f8')], np.array(d, 'f8')/np.linalg.norm(d); dirs = [q]
        for i in range(n): q = q+s.rg.normal(0, gn, 3)+np.array((0, mont, 0)); q = q/np.linalg.norm(q); p.append(p[-1]+q*L/n); dirs.append(q)
        s.tubes.append((np.array(p), np.linspace(r0, r1, n+1), niv)); return np.array(p), np.array(dirs)
    def le_long(s, p, d, t): i = min(int(t*(len(p)-1)), len(p)-2); f = t*(len(p)-1)-i; return p[i]*(1-f)+p[i+1]*f, d[min(i+1, len(d)-1)]
    def ecarte(s, d, an, az):   # une direction qui s'ecarte de d
        a = np.cross(d, (0, 1, 0)) if abs(d[1]) < .95 else np.cross(d, (1, 0, 0)); a = a/np.linalg.norm(a); b = np.cross(d, a); return d*math.cos(an)+(a*math.cos(az)+b*math.sin(az))*math.sin(an)
    def carte(s, o, d, t, haut=.35, la=1.): s.cartes.append((np.array(o), np.array(d)/np.linalg.norm(d), t, haut, la, s.rg.random()))
def chene(g, H=11., etale=1., ec=E0, fe=CH, tr=.26, nb=9, ouv=(1.15, .35), taille=2.3, sous=6, r=.30, retombe=0.):
    a = Arbre(g, ec, fe); rg = a.rg; p, d = a.rameau((0, -.3, 0), (rg.normal(0, .05), 1, rg.normal(0, .05)), H*.80, r, r*.20, 9, .055, .03, 0); az = rg.random()*6
    for i in range(nb):
        u = i/(nb-1); t = tr+(.97-tr)*u**.9; o, q = a.le_long(p, d, t); az += 2.4+rg.normal(0, .25); an = ouv[0]*(1-u)+ouv[1]*u+rg.normal(0, .08); L = H*etale*(.47*math.sin(P*(.30+.62*u))**.7)*rg.uniform(.88, 1.1); p1, d1 = a.rameau(o, a.ecarte(q, an, az), L, r*(.42-.25*u), .035, 5, .10, .075-retombe, 1); a2 = rg.random()*6
        for j in range(sous):
            v = .28+.72*(j+.5)/sous; o2, q2 = a.le_long(p1, d1, v); a2 += 2.4; L2 = L*.42*(1.15-.6*v)*rg.uniform(.8, 1.2); p2, d2 = a.rameau(o2, a.ecarte(q2, rg.uniform(.65, 1.05), a2), L2, .032, .010, 3, .12, .06-retombe*1.4, 2)
            for w in ((.30, .68, 1.) if L2 > 1.0 else (.45, 1.)): o3, q3 = a.le_long(p2, d2, w*.92); a.carte(o3-q3*taille*.22, a.ecarte(q3, rg.uniform(.05, .5), rg.random()*6.3), taille*rg.uniform(.78, 1.15), .45)
        a.carte(p1[-1]-d1[-1]*taille*.3, d1[-1], taille*rg.uniform(.9, 1.15), .4)
    for k in range(3): a.carte(p[-1]-np.array((0, taille*.35, 0)), a.ecarte(d[-1], .45*(k > 0), k*2.1), taille, .2)
    return a
def sapin(g, H=13.):   # des branches en spirale, sans etages, qui retombent en bas et se dressent en haut
    a = Arbre(g, E1, SA); rg = a.rg; p, d = a.rameau((0, -.3, 0), (rg.normal(0, .015), 1, rg.normal(0, .015)), H+.2, .20, .012, 8, .010, .02, 0); n = 150; az = 0.
    for i in range(n):
        u = .075+.90*(i/n)**1.10+rg.normal(0, .008); y = u*H; L = (.255*(1-u)**.80+.02)*H*rg.uniform(.74, 1.16); az += 2.39996+rg.normal(0, .22); an = -.42+.95*u+rg.normal(0, .10); q = np.array((math.cos(az)*math.cos(an), math.sin(an), math.sin(az)*math.cos(an))); o = np.array((p[-1][0]*u, y, p[-1][2]*u))
        if u < .45 and i % 2 == 0: a.rameau(o, q, L*.8, .026, .008, 2, .02, .10, 2)
        a.cartes.append((o, q/np.linalg.norm(q), L*1.05, .86, .88 if u < .7 else 1., rg.random()))
    for k in range(3): a.carte((p[-1][0], H*.925, p[-1][2]), (math.cos(k*2.1)*.12, 1, math.sin(k*2.1)*.12), H*.085, 0., .7)
    return a
def pin(g, H=12.):   # tronc nu, plateaux d'aiguilles
    a = Arbre(g, E1, PI); rg = a.rg; p, d = a.rameau((0, -.3, 0), (rg.normal(0, .10), 1, rg.normal(0, .10)), H*.93, .24, .06, 9, .075, .05, 0); az = rg.random()*6
    for i in range(12):
        u = i/11; t = .52+.47*u; o, q = a.le_long(p, d, t); az += 2.4+rg.normal(0, .3); L = H*(.36*math.sin(P*(.34+.56*u))+.03)*rg.uniform(.75, 1.15); p1, d1 = a.rameau(o, a.ecarte(q, 1.35-.75*u, az), L, .075*(1-.5*u), .02, 5, .11, .10, 1); a2 = rg.random()*6
        for j in range(6): v = .40+.60*(j+.5)/6; o2, q2 = a.le_long(p1, d1, v); a2 += 2.4; p2, d2 = a.rameau(o2, a.ecarte(q2, rg.uniform(.5, 1.0), a2)+np.array((0, .3, 0)), L*.26*rg.uniform(.7, 1.2), .018, .008, 2, .1, .12, 2); a.carte(p2[-1]-d2[-1]*.55, d2[-1]+np.array((0, .25, 0)), rg.uniform(1.25, 1.75), .35)
        a.carte(p1[-1]-d1[-1]*.5, d1[-1]+np.array((0, .2, 0)), 1.6, .35)
    return a
def buisson(g, fe, H=2.2):
    a = Arbre(g, E0, fe); rg = a.rg
    for i in range(15):
        az = i*2.4; an = .15+.95*math.sqrt((i+.5)/15); q = np.array((math.sin(an)*math.cos(az), math.cos(an), math.sin(an)*math.sin(az))); p, d = a.rameau((q[0]*.12, -.05, q[2]*.12), q, H*rg.uniform(.50, .72)*(1-.18*an), .018, .006, 3, .08, .05, 2)
        a.carte(p[1]-d[1]*.25, a.ecarte(d[1], .35, rg.random()*6), H*.52, .4); a.carte(p[-1]-d[-1]*.45, d[-1], H*rg.uniform(.45, .58), .4)
    return a
# ---------------------------------------------------------------- maillages
def coudes(o, d, t, haut, la, hz, rg_=None):   # une carte : pliee sur sa nervure, un peu retombante ; repere (o, x, y, n)
    v = np.array((0, 1., 0)); x = np.cross(d, v); x = x/np.linalg.norm(x) if np.linalg.norm(x) > .05 else np.array((1., 0, 0)); n = np.cross(x, d); an = (hz-.5)*2*P*(1-haut)*.5; x, n = x*math.cos(an)+n*math.sin(an), n*math.cos(an)-x*math.sin(an); return x, d, n
def monter(a, H, part=1., gros=1., cotes=(7, 5, 3), nivs=3, deux=True):
    V, N, U, K, I = [], [], [], [], []; nb = 0; ce = np.array([c[0]+c[1]*c[2]*.5 for c in a.cartes]); mi, ma = ce.min(0), ce.max(0); c0 = (mi+ma)/2; c0[1] = mi[1]+(ma[1]-mi[1])*.38; ra = (ma-mi)/2+.4
    # densite du feuillage, puis lumiere du ciel qui le traverse
    G = 40; bas = np.array((mi[0]-1.5, 0., mi[2]-1.5)); pas = (np.array((ma[0]+1.5, ma[1]+1.5, ma[2]+1.5))-bas)/G; den = np.zeros((G, G, G))
    for o, d, t, h, l, z in a.cartes:
        x, y, n = coudes(o, d, t, h, l, z)
        for u in (-.3, 0, .3):
            for w in (.2, .45, .7, .95): q = ((o+x*u*t*l+y*w*t-bas)/pas).astype(int).clip(0, G-1); den[tuple(q)] += t*t*l/12*.62
    den = gaussian_filter(den/np.prod(pas), .8)*.50; di = np.array([(math.sqrt(1-y*y)*math.cos(i*2.4), y, math.sqrt(1-y*y)*math.sin(i*2.4)) for i, y in enumerate(np.linspace(-.15, 1, 22))]); wd = np.clip(di[:, 1]*.7+.45, .1, 1)
    def ciel(p):
        s = np.zeros(len(p))
        for q, w in zip(di, wd):
            t_ = np.zeros(len(p))
            for k in range(1, 15): z = ((p+q*k*.5-bas)/pas-.5).T; t_ += map_coordinates(den, z, order=1, mode='constant')*.5
            s += w*np.exp(-t_)
        return s/wd.sum()
    def plus(v, n, u, k, i): nonlocal nb; V.append(v); N.append(n); U.append(u); K.append(k); I.append(np.asarray(i)+nb); nb += len(v)
    for p, r, niv in a.tubes:
        if niv >= nivs: continue
        m = cotes[niv]; 
        if len(p) > 4 and part < 1: p, r = p[::2] if len(p) % 2 else np.r_[p[::2], p[-1:]], r[::2] if len(r) % 2 else np.r_[r[::2], r[-1:]]
        an = np.arange(m+1)*2*P/m; v, no, uv = [], [], []; dist = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; x = None
        for i in range(len(p)):
            d = p[min(i+1, len(p)-1)]-p[max(i-1, 0)]; d /= np.linalg.norm(d); x = np.cross(d, (0, 0, 1.)) if x is None else x-d*np.dot(x, d); x /= max(np.linalg.norm(x), 1e-6); y = np.cross(d, x); evase = 1+(.55*math.exp(-max(p[i][1], 0)/.30) if niv == 0 else 0); o = np.cos(an)[:, None]*x+np.sin(an)[:, None]*y; pli = 1+.10*np.sin(an*3+1)[:, None]*(niv == 0); v.append(p[i]+o*r[i]*evase*pli); no.append(o); uv.append(np.c_[an/(2*P)*max(1, round(r[0]*2*P/.9)), np.full(m+1, dist[i]/1.1)])
        v = np.concatenate(v); f = [q for i in range(len(p)-1) for j in range(m) for q in ((i*(m+1)+j, i*(m+1)+j+1, (i+1)*(m+1)+j), (i*(m+1)+j+1, (i+1)*(m+1)+j+1, (i+1)*(m+1)+j))]; plus(v, np.concatenate(no), np.concatenate(uv), np.c_[np.full(len(v), a.ec), ciel(v), np.clip(np.linalg.norm(v[:, [0, 2]], axis=1)/ra[0], 0, 1)*.4, np.zeros(len(v))], f)
    rg = np.random.default_rng(3); garde = [c for c in a.cartes if rg.random() < part]; info = []
    for o, d, t, h, l, z in garde:
        t = t*gros; x, y, n = coudes(o, d, t, h, l, z); x = x*t*l*.5; pl = (.34 if a.fe == SA else .16)*t; tb = -.10*t*np.array((0, 1., 0)); pts = [(-1, 0, 0), (0, 0, 0), (1, 0, 0), (-1, 1, 1), (0, 1, 1), (1, 1, 1)]; v = np.array([o+x*u+y*w*t+n*(-pl*abs(u))+tb*q*(1 if h > .2 else 0) for u, w, q in pts]); e = (v-c0)/ra; e /= np.maximum(np.linalg.norm(e, axis=1), 1e-6)[:, None]; nn = n if n[1] >= 0 else -n; no = e*.85+nn*.45+np.array((0, .15, 0)); no /= np.linalg.norm(no, axis=1)[:, None]
        plus(v, no, np.array([(.5+u*.5, 1-w) for u, w, q in pts]), np.c_[np.full(6, a.fe), ciel(v), np.clip(.35+.65*np.linalg.norm((v-c0)/ra, axis=1), 0, 1), np.full(6, .75+.5*z)], [(0, 1, 3), (1, 4, 3), (1, 2, 4), (2, 5, 4)] if deux else [(0, 2, 3), (2, 5, 3)]); info.append((v, no, V[-1]))
    V, N, U, K = [np.concatenate(q) for q in (V, N, U, K)]; I = np.concatenate(I); ao = K[:, 1]; f = K[:, 0] == a.fe; q = np.quantile(ao[f], .97); K[:, 1] = np.clip(ao/q, .10, 1); return V/H, N, U, K, I
# ---------------------------------------------------------------- vues peintes
VI, T, SS = 8, 256, 2
def peindre(M, cadre):   # de profil, sans perspective, du fond vers l'avant ; 8 azimuts
    V, N, U, K, I = M; Z = T*SS; A_, B_ = [], []; moy = [c[..., :3].mean((0, 1)) for c in C]; petit = [cv2.resize(o8(c), (512, 512), interpolation=cv2.INTER_AREA).astype('f4')/255 for c in C]
    for v in range(VI):
        an = 2*P*v/VI; dr, av = np.array((math.cos(an), 0, -math.sin(an))), np.array((math.sin(an), 0, math.cos(an))); X = ((V@dr)/cadre[0]+.5)*Z; Y = (1-(V[:, 1]-cadre[2])/cadre[1])*Z; F = V@av; ca, cn = np.zeros((Z, Z, 4), 'f4'), np.zeros((Z, Z, 3), 'f4')
        for t in I[np.argsort(F[I].mean(1))]:
            q = np.c_[X[t], Y[t]]; x0, y0 = np.floor(q.min(0)).astype(int)-1; x1, y1 = np.ceil(q.max(0)).astype(int)+2; x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, Z), min(y1, Z)
            if x1-x0 < 2 or y1-y0 < 2 or abs(np.cross(np.r_[q[1]-q[0], 0], np.r_[q[2]-q[0], 0])[2]) < .6: continue
            k = int(K[t[0], 0]); ao = K[t, 1].mean(); n = N[t].mean(0); m = np.zeros((y1-y0, x1-x0), 'f4'); cv2.fillConvexPoly(m, ((q-(x0, y0))*16).round().astype('i4'), 1., cv2.LINE_AA, 4)
            if k < 5: H_ = cv2.getAffineTransform((U[t]*512).astype('f4'), (q-(x0, y0)).astype('f4')); s = cv2.warpAffine(petit[k], H_, (x1-x0, y1-y0), flags=cv2.INTER_LINEAR); m = m*np.clip(s[..., 3]*1.5-.25, 0, 1); c = s[..., :3]
            else: c = moy[k][None, None]*np.ones((y1-y0, x1-x0, 1))
            m = m[..., None]; w = ca[y0:y1, x0:x1]; w[..., :3] = w[..., :3]*(1-m)+c*(.25+.75*ao)*m; w[..., 3:4] = w[..., 3:4]*(1-m)+m; w = cn[y0:y1, x0:x1]; w[:] = w*(1-m)+n*m
        al = ca[..., 3]; c = etale(np.clip(ca[..., :3]/np.maximum(al, 1e-3)[..., None], 0, 1), al); nn = etale(cn/np.maximum(al, 1e-3)[..., None]*.5+.5, al); r = lambda a: cv2.resize(a.astype('f4'), (T, T), interpolation=cv2.INTER_AREA); A_.append(np.dstack([r(c), r(al)])); B_.append(np.dstack([r(nn), np.ones((T, T))]))
    return [np.vstack([np.hstack(q[:4]), np.hstack(q[4:])]) for q in (A_, B_)]
ESS = {"chene": (lambda: chene(11, nb=12, sous=7, taille=1.9), 11.), "chene2": (lambda: chene(27, 11., .92, nb=11, sous=7, taille=1.9, ouv=(1.05, .3)), 11.), "frene": (lambda: chene(5, 13., .72, E3, FR, .20, 14, (.98, .25), 1.85, 6, .22), 13.), "tremble": (lambda: chene(8, 13., .46, E2, TR, .17, 16, (.95, .25), 1.45, 5, .14), 13.),
       "platane": (lambda: chene(33, 11., .84, E2, CH, .33, 12, (1.05, .3), 1.9, 7, .25), 11.), "sapin": (lambda: sapin(4), 13.), "pin": (lambda: pin(9), 12.), "buisson": (lambda: buisson(6, FR), 2.2)}
if __name__ == "__main__":
    from multiprocessing import Pool
    def un(k):
        f, H = ESS[k]; a = f(); G_, P_ = monter(a, H), monter(a, H, .34 if k != "buisson" else .55, 1.55 if k != "sapin" else 1.25, (5, 3, 3), 2, False); la = 2.04*np.abs(G_[0][:, [0, 2]]).max(); ha = G_[0][:, 1].max()*1.02+.02; cadre = (la, ha, -.02); return k, G_, P_, cadre, peindre(G_, cadre)
    globals()["un"] = un
    with Pool(4) as po: L = po.map(un, list(ESS), chunksize=1)
    h, b, n, inf = {}, [], 0, []; f4 = lambda a: np.asarray(a, '<f4')
    for i, (k, G_, P_, ca, im) in enumerate(L):
        print("%-9s %5d triangles, allege %4d, cadre %.2f x %.2f" % (k, len(G_[4]), len(P_[4]), ca[0], ca[1])); inf.append({"nom": k, "cadre": [round(float(x), 4) for x in ca]})
        for s, M in (("g", G_), ("p", P_)): 
            h[k+"_"+s] = d = {}
            for q, v in zip("vnudi", (f4(M[0]), f4(M[1]), f4(M[2]), f4(M[3]), M[4][:, ::-1].astype('<i4'))): t = v.tobytes(); d[q] = [n, len(t)]; b.append(t); n += len(t)
    h["essences"] = inf; j = json.dumps(h).encode(); j += b' '*(-len(j) % 4); open(D+"/bois.bin", "wb").write(struct.pack("<i", len(j))+j+b''.join(b)); A_, B_ = [np.vstack([l[4][q] for l in L]) for q in (0, 1)]; print("vues", A_.shape)
    for s, q in (("imp", A_), ("imn", B_)): o8(q).tofile(D+"/%s_%dx%d.rgba" % (s, q.shape[1], q.shape[0]))
    fond = np.array((.55, .66, .80)); v = lambda a: cv2.cvtColor(o8(a[..., :3]*a[..., 3:4]+fond*(1-a[..., 3:4])), cv2.COLOR_RGB2BGR); cv2.imwrite(D+"/vues.jpg", v(np.vstack([np.hstack([A_[i*512:i*512+256, :512], A_[(i+4)*512:(i+4)*512+256, :512]]) for i in range(4)]))); cv2.imwrite(D+"/rameaux.jpg", v(np.hstack([cv2.resize(c, (400, 400)) for c in C[:5]])))
