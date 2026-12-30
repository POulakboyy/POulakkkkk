"""La grande carte : 4 km sur 4 autour du quartier. Relief, routes, ville, mer, lac, maisons des amis. python monde.py SORTIE [apercu]
Repere du jeu : x est, z sud, y haut ; le quartier de l'hote est a l'origine, sur sa colline."""
import sys, json, math, struct, numpy as np
from scipy.spatial import cKDTree, Delaunay
from scipy.ndimage import map_coordinates, gaussian_filter
DST = sys.argv[1]; rg = np.random.default_rng(12); P = math.pi
X0, X1, Z0, Z1, PAS = -2240., 1960., -2140., 2060., 4.; MER, PLAINE = -70., -66.
V = lambda *a: np.array(a, 'f8')
def lisse(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def fbm(n, f, g=2.2, graine=0):   # bruit fractal sur la grille ; f : longueur d'onde principale en metres
    r = np.random.default_rng(graine); s = np.fft.fft2(r.standard_normal((n, n))); k = np.fft.fftfreq(n, PAS); q = np.hypot(*np.meshgrid(k, k)); q0 = 1/f; a = np.where(q > 0, (1+(q/q0)**2)**(-g/2-.5), 0); b = np.fft.ifft2(s*a).real; return (b-b.mean())/b.std()
nx, nz = int((X1-X0)/PAS)+1, int((Z1-Z0)/PAS)+1; gx, gz = X0+np.arange(nx)*PAS, Z0+np.arange(nz)*PAS; GX, GZ = np.meshgrid(gx, gz); N = 1100
b1, b2, b3, b4 = [fbm(N, f, g, s)[:nz, :nx] for f, g, s in ((700, 2.4, 1), (260, 2.2, 2), (420, 2.0, 3), (90, 2., 4))]
# ---------------------------------------------------------------- relief naturel
CX, CZ, RX, RZ = 0., 33.4, 88., 50.6
def ecart(x, z): qx, qz = np.abs(x-CX)-RX, np.abs(z-CZ)-RZ; return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0))+np.minimum(np.maximum(qx, qz), 0)
VX0, VX1, VZ0, VZ1 = -460., 160., -1030., -530.   # la ville
def naturel():
    cote = -1690+190*np.sin(GZ/430)+60*np.sin(GZ/170+1)+18*b2; d = GX-cote   # distance a la mer
    h = MER-9+10*lisse(-90, 40, d)+3*lisse(30, 160, d)
    va = np.maximum(np.maximum(VX0-GX, GX-VX1), np.maximum(VZ0-GZ, GZ-VZ1)); hors = lisse(20, 260, va); terre = lisse(60, 420, d)
    h = h+hors*terre*(9+11*b1+4*b2).clip(-3, None)
    # falaises au nord-ouest
    h = h+34*np.exp(-((GX+1330)/190)**2-((GZ+960)/260)**2)*lisse(10, 90, d)*(1+.2*b2)
    # montagnes a l'est
    cr = 1560+110*np.sin(GZ/390); mo = np.exp(-((GX-cr)/330)**2)*lisse(-1500, -700, GZ)*lisse(1250, 650, GZ); h = h+mo*(165+52*b1+22*b2+4*b4)
    # collines boisees entre le quartier et la montagne
    fo = np.exp(-((GX-620)/330)**2-((GZ-120)/420)**2); h = h+fo*(46+13*b1+6*b2)
    # la colline du quartier
    e = ecart(GX, GZ); nord = lisse(.25, .9, (CZ-GZ)/np.maximum(np.hypot(GX-CX, GZ-CZ), 1)); ex = 1.15+.55*nord; t = np.clip(e/300, 0, 1); col = -.35-66*(1-(1-t)**ex)+b2*4*lisse(20, 90, e)*lisse(330, 200, e); k = 9.
    hh = np.maximum(h, col)+k*np.exp(-np.abs(h-col)/k)*.35*lisse(10, 60, e); h = np.where(e < 300, hh, h); h = np.where(e < 2, np.minimum(h, -.35), h)
    # le lac
    l = np.hypot((GX-960)/1.25, GZ-1130)+14*b2; h = np.where(l < 330, h*lisse(150, 330, l)+(-57)*(1-lisse(150, 330, l)), h)-9*lisse(165, 95, l); return h, l, d
H, LAC, COTE = naturel(); EAU_LAC = -58.6
def grille(a, p): return map_coordinates(a, [(p[:, 1]-Z0)/PAS, (p[:, 0]-X0)/PAS], order=1, mode='nearest')
def nat(p): p = np.atleast_2d(p); return map_coordinates(H, [(p[:, 1]-Z0)/PAS, (p[:, 0]-X0)/PAS], order=1, mode='nearest')
# ---------------------------------------------------------------- routes : points de passage, largeur, pente permise
def spl(q, pas=3.):
    q = np.array(q, 'f8'); q = np.concatenate([[2*q[0]-q[1]], q, [2*q[-1]-q[-2]]]); o = []
    for i in range(1, len(q)-2):
        a, b, c, d = q[i-1:i+3]; ta, tb, tc = [max(np.linalg.norm(v)**.5, 1e-6) for v in (b-a, c-b, d-c)]   # centripete : pas de boucle dans les epingles
        m1 = tb*((b-a)/ta-(c-a)/(ta+tb))+(c-b); m2 = tb*((d-c)/tc-(d-b)/(tb+tc))+(c-b); t = np.linspace(0, 1, 40, endpoint=False)[:, None]; o.append((2*t**3-3*t**2+1)*b+(t**3-2*t**2+t)*m1+(-2*t**3+3*t**2)*c+(t**3-t**2)*m2)
    o = np.concatenate(o+[q[-2][None]]); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(o, axis=0), axis=1))]); n = max(2, int(round(s[-1]/pas))); u = np.linspace(0, s[-1], n+1); return np.stack([np.interp(u, s, o[:, i]) for i in range(2)], 1)
ROUTES = {
 "corniche": (3.6, .115, [(-88, 70), (-112, 69), (-132, 58), (-140, 36), (-141, -6), (-149, -28), (-166, -30), (-176, -14), (-178, 24), (-184, 52), (-202, 66), (-222, 54), (-230, 20), (-232, -60), (-226, -140), (-214, -230), (-216, -330), (-216, -440), (-211, -533)]),
 "bois": (3.6, .11, [(88, 10), (118, 12), (170, 30), (240, 70), (330, 90), (430, 62), (520, 66), (610, 120), (700, 205), (800, 235), (890, 310), (950, 430), (985, 560), (1060, 690), (1130, 800)]),
 "descente": (3.4, .10, [(-204, 66), (-221, 73), (-239, 98), (-262, 150), (-340, 230), (-450, 300), (-540, 420), (-640, 560), (-720, 730), (-770, 900), (-840, 1050), (-930, 1160)]),
 "littoral": (3.9, .08, [(-462, -780), (-560, -782), (-700, -800), (-850, -850), (-1000, -885), (-1090, -902), (-1170, -902), (-1270, -870), (-1390, -820), (-1450, -740), (-1440, -620), (-1480, -480), (-1560, -330), (-1592, -215), (-1566, -125), (-1500, -98), (-1436, -88), (-1398, -30), (-1410, 80), (-1440, 200), (-1430, 330), (-1450, 480), (-1420, 640), (-1310, 780), (-1220, 900), (-1110, 1030), (-1010, 1120), (-930, 1160)]),
 "plaine": (3.9, .07, [(-930, 1160), (-800, 1225), (-640, 1240), (-480, 1210), (-320, 1235), (-140, 1290), (60, 1300), (260, 1285), (430, 1325), (590, 1395), (780, 1440), (960, 1452), (1140, 1410), (1260, 1300), (1290, 1160), (1240, 1010), (1165, 900), (1130, 800)]),
 "col": (3.6, .115, [(1130, 800), (1190, 760), (1260, 770), (1310, 735), (1300, 680), (1240, 640), (1210, 590), (1240, 545), (1310, 545), (1360, 510), (1350, 450), (1300, 400), (1290, 340), (1330, 280), (1400, 230), (1440, 150), (1450, 40), (1430, -90), (1400, -220), (1330, -330), (1240, -390), (1160, -380), (1090, -420), (1060, -500), (1000, -570), (900, -610), (790, -660), (700, -697), (640, -700), (580, -703), (470, -740), (320, -776), (162, -780)]),
}
TUNNEL = ("col", 90, -150)   # entre ces deux z, la route est sous la montagne
NOEUDS = {}; R = {}
for n, (w, pe, q) in ROUTES.items(): R[n] = {"w": w, "p": spl(q), "pente": pe}
for n, x, z in (("littoral", -1500, -98), ("littoral", -1130, -902), ("littoral", -640, -790), ("plaine", 60, 1300), ("plaine", 960, 1452), ("bois", 520, 66), ("col", 640, -700)):   # devant chaque maison la route est droite, sinon elle mord sur le terrain
    p = R[n]["p"]; i = int(np.argmin(np.hypot(p[:, 0]-x, p[:, 1]-z))); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); c = lisse(78, 21, np.abs(p[:, 0]-x-3))*(np.abs(l-l[i]) < 95); p[:, 1] = p[:, 1]*(1-c)+p[i, 1]*c
fixe = {(-88, 70): 0., (88, 10): 0., (-211, -533): PLAINE, (-462, -780): PLAINE, (162, -780): PLAINE}
cle = lambda p: (int(round(p[0])), int(round(p[1])))
# la descente part de la corniche : sa hauteur suit
PLATS = {"littoral": [(-1500, -98), (-1130, -880), (-640, -790)], "plaine": [(60, 1300), (960, 1452)], "bois": [(520, 66)], "col": [(640, -700)]}   # la route est droite et plate devant les maisons
def profil(n):
    r = R[n]; p = r["p"]; y = gaussian_filter(nat(p), 9, mode='nearest'); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); a, b = fixe.get(cle(p[0])), fixe.get(cle(p[-1])); m = r["pente"]*.88; y = np.maximum(y, MER+4.5); y = np.maximum(y, EAU_LAC+1.6-14*lisse(330, 480, grille(LAC, p)))   # au bord du lac, la route reste au-dessus de l'eau
    if n == "col": k = (p[:, 1] < TUNNEL[1]+60) & (p[:, 1] > TUNNEL[2]-60) & (p[:, 0] > 1350); y[k] = 44.
    y = gaussian_filter(y, 12, mode='nearest'); PL = [int(np.argmin(np.hypot(p[:, 0]-a, p[:, 1]-b))) for a, b in PLATS.get(n, [])]
    for i in PL: q = slice(i-8, i+9); y[q] = y[q].mean()
    D = np.abs(s[:, None]-s[None])*m
    for f, i in ((a, 0), (b, -1)):
        if f is not None: y = np.clip(y, f-np.abs(s-s[i])*m, f+np.abs(s-s[i])*m)
    y = ((y[None]+D).min(1)+(y[None]-D).max(1))/2
    for i in PL: q = slice(i-8, i+9); c = lisse(70, 22, np.abs(s-s[i])); y = y*(1-c)+y[q].mean()*c
    y2 = gaussian_filter(np.pad(y, 30, mode='reflect', reflect_type='odd'), 4)[30:-30]; c = np.minimum(1, np.minimum(s, s[-1]-s)/20); y = y*(1-c)+y2*c
    r["y"], r["s"] = y, s; print(n, "%.0f m" % s[-1], "pente max %.3f" % (np.abs(np.diff(y))/np.diff(s)).max(), "y %.0f..%.0f" % (y.min(), y.max()))
profil("corniche"); c = R["corniche"]; i = int(np.argmin(np.linalg.norm(c["p"]-V(-204, 66), axis=1))); R["descente"]["p"][0] = c["p"][i]; fixe[cle(c["p"][i])] = c["y"][i]
fixe[(-930, 1160)] = float(max(nat(V(-930, 1160))[0], MER+5)); fixe[(1130, 800)] = float(nat(V(1130, 800))[0])
for n in R:
    if n != "corniche": profil(n)
# ---------------------------------------------------------------- les maisons des amis : la facade regarde le sud, la route passe devant
SITES = []
for nom, n, x in (("La plage", "littoral", -1500), ("La falaise", "littoral", -1130), ("Le port", "littoral", -640), ("L'aérodrome", "plaine", 60), ("Le lac", "plaine", 960), ("Les pins", "bois", 520), ("Les sapins", "col", 640)):
    r = R[n]; k = np.where((np.abs(r["p"][:, 0]-x) < 6) & (r["p"][:, 1] < 1e9 if nom != 'La plage' else np.abs(r["p"][:, 1]+98) < 30))[0]; i = k[np.argmin(np.abs(r["p"][k, 0]-x))]; q = r["p"][i]; t = r["p"][i+3]-r["p"][i-3]; SITES.append([nom, float(round(x)), float(q[1]-18.5), float(r["y"][i]+.10)]); print(nom, "angle %.1f" % (math.degrees(math.atan2(t[1], t[0]))))
print("total %.1f km" % (sum(np.linalg.norm(np.diff(r["p"], axis=0), axis=1).sum() for r in R.values())/1000))
PADS = [[s[1]+3, s[2]-1, 19, 18, s[3]-.05, 26] for s in SITES]+[[40, 1392, 330, 17, None, 60]]   # terrains aplanis : centre, demi-tailles, hauteur, raccord
for q in PADS:
    if q[4] is None: q[4] = float(np.median(nat([(q[0]+u*q[2], q[1]) for u in np.linspace(-1, 1, 9)])))
PISTE = PADS[-1]
# ---------------------------------------------------------------- les carrefours : une seule surface pour toutes les routes qui s'y croisent, sinon l'une fait une marche dans l'autre
CARR = [(-204, 66), (-930, 1160), (1130, 800)]
for r in R.values(): p, s = r["p"], r["s"]; t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; r["g"] = t*np.gradient(r["y"], s)[:, None]; r["ab"] = cKDTree(p)
def pres(q): return lisse(46, 30, np.min([np.hypot(q[:, 0]-a, q[:, 1]-b) for a, b in CARR], 0))
def commun(q):   # hauteur de chaussee partagee
    S_, W_ = np.zeros(len(q)), np.zeros(len(q))
    for r in R.values(): d, k = r["ab"].query(q); w = lisse(r["w"]+9, 0, d)**2+1e-9/(1+d*d); S_ += w*(r["y"][k]+((q-r["p"][k])*r["g"][k]).sum(1)); W_ += w
    return S_/W_
# ---------------------------------------------------------------- le terrain epouse les routes
RP = np.concatenate([np.c_[r["p"], r["y"], np.full(len(r["p"]), r["w"])] for r in R.values()]); RT = np.concatenate([np.full(len(r["p"]), i) for i, r in enumerate(R.values())])
def tunnel(p): return (p[:, 0] > 1330) & (p[:, 1] < TUNNEL[0+1]) & (p[:, 1] > TUNNEL[2])
RG = np.concatenate([r["g"] for r in R.values()]); SOUS = tunnel(RP); ARB = cKDTree(RP[~SOUS, :2]); RPO = RP[~SOUS]; RGO = RG[~SOUS]; TOUT = cKDTree(RP[:, :2])
def rout(p):   # distance a la route la plus proche, hauteur et largeur de la route
    d, k = ARB.query(p, k=14); w = np.exp(-(d*d-d[:, :1]**2)/18.); w /= w.sum(1)[:, None]; y = ((RPO[k, 2]+((p[:, None]-RPO[k, :2])*RGO[k]).sum(2).clip(-1.5, 1.5))*w).sum(1); c = pres(p); m = (c > 0) & (d[:, 0] < 40); y[m] = y[m]*(1-c[m])+commun(p[m])*c[m]; return d[:, 0], y, RPO[k[:, 0], 3]
def sol(p, coupe=True):
    p = np.atleast_2d(np.asarray(p, 'f8')); h = nat(p)
    for cx, cz, hx, hz, y, f in PADS: d = np.hypot(np.maximum(np.abs(p[:, 0]-cx)-hx, 0), np.maximum(np.abs(p[:, 1]-cz)-hz, 0)); w = lisse(f, 0, d); h = h*(1-w)+y*w
    d, y, w = rout(p); e = np.maximum(d-w-.9, 0); r = lisse(np.clip(np.abs(h-y)*1.5, 7, 46), 1.2, e); h = h*(1-r)+(y-.07-.10*lisse(1.4, .2, d-w))*r
    if coupe:
        e = ecart(p[:, 0], p[:, 1]); h = np.where(e < 1.2, np.where(e < -.6, -.6, -.075), h)
        for s in SITES: u, v = p[:, 0]-s[1], p[:, 1]-s[2]; h = np.where((u > -11.4) & (u < 17.6) & (v > -17.6) & (v < 13.6), s[3]-.5, h)
        h = np.where((p[:, 0] > VX0+2) & (p[:, 0] < VX1-2) & (p[:, 1] > VZ0+2) & (p[:, 1] < VZ1-2), PLAINE-.5, h)
    return h
# ---------------------------------------------------------------- le maillage : serre pres des routes, large ailleurs
pts = []
for r in R.values():
    p = r["p"]; t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; n = np.c_[-t[:, 1], t[:, 0]]; pts.append(p[::2])
    for o, k in ((.9, 1), (2.4, 2), (5., 2), (9., 3), (15., 4), (24., 5)):
        for sg in (-1, 1): q = p[::k]+n[::k]*sg*(r["w"]+o); d = TOUT.query(q)[0]; pts.append(q[d > r["w"]+o*.86-.1])
def semis(pas, a, b):
    u, v = np.meshgrid(np.arange(X0+pas, X1-pas, pas), np.arange(Z0+pas, Z1-pas, pas)); q = np.c_[u.ravel(), v.ravel()]+rg.uniform(-.32, .32, (u.size, 2))*pas; d = TOUT.query(q)[0]; return q[(d > a) & (d <= b)]
pts += [semis(10, 28, 70), semis(17, 70, 190), semis(30, 190, 420), semis(52, 420, 9999)]
for z0, z1, k in ((-RX-.5-CX, RX+.5+CX, 0),):   # le bord du plateau du quartier
    for e in (-1.2, -.3, .4, 1.1, 3.5, 8.):
        x0, x1, y0, y1 = CX-RX-e, CX+RX+e, CZ-RZ-e, CZ+RZ+e; pts += [np.c_[np.arange(x0, x1, 3.), np.full(len(np.arange(x0, x1, 3.)), v)] for v in (y0, y1)]+[np.c_[np.full(len(np.arange(y0, y1, 3.)), v), np.arange(y0, y1, 3.)] for v in (x0, x1)]+[np.array([[x1, y1]])]
def cadre(x0, x1, z0, z1, pas): a, b = np.linspace(x0, x1, int((x1-x0)/pas)+2), np.linspace(z0, z1, int((z1-z0)/pas)+2); return [np.c_[a, np.full(len(a), z0)], np.c_[a, np.full(len(a), z1)], np.c_[np.full(len(b), x0), b], np.c_[np.full(len(b), x1), b]]
for s in SITES:
    for e in (-.25, .12, 4., 9.): pts += cadre(s[1]-11.4-e, s[1]+17.6+e, s[2]-17.6-e, s[2]+13.6+e, 3.)
for e in (-.5, .5, 6., 14.): pts += cadre(VX0+2-e, VX1-2+e, VZ0+2-e, VZ1-2+e, 8.)
for e in (0., 6., 20.): pts += cadre(PISTE[0]-PISTE[2]-e, PISTE[0]+PISTE[2]+e, PISTE[1]-PISTE[3]-e, PISTE[1]+PISTE[3]+e, 12.)
pts += [np.array([(X0, Z0), (X1, Z0), (X0, Z1), (X1, Z1)], 'f8')]; pts = np.concatenate(pts); _, u = np.unique(np.round(pts/.55), axis=0, return_index=True); pts = pts[np.sort(u)]
dedans = (pts[:, 0] > VX0+12) & (pts[:, 0] < VX1-12) & (pts[:, 1] > VZ0+12) & (pts[:, 1] < VZ1-12); pts = pts[~dedans]; e = ecart(pts[:, 0], pts[:, 1]); pts = pts[e > -14]
for s in SITES: u, v = pts[:, 0]-s[1], pts[:, 1]-s[2]; pts = pts[~((u > -11.) & (u < 17.2) & (v > -17.2) & (v < 13.2))]
T = Delaunay(pts).simplices; y = sol(pts); VT = np.c_[pts[:, 0], y, pts[:, 1]]
c = VT[T].mean(1); g = c[:, [0, 2]]; k = (ecart(g[:, 0], g[:, 1]) > -1.4) & ~((g[:, 0] > VX0+6) & (g[:, 0] < VX1-6) & (g[:, 1] > VZ0+6) & (g[:, 1] < VZ1-6))
# l'entree du tunnel : on ouvre la paroi
def perce(tri, marge):   # les faces qui traversent le volume du tunnel
    c = tri.mean(1); r = np.linalg.norm(tri[:, :, [0, 2]]-c[:, None, [0, 2]], axis=2).max(1); d, i = TOUT.query(c[:, [0, 2]]); q = RP[i]; z = np.clip(c[:, 2], TUNNEL[2]-11, TUNNEL[1]+11) == c[:, 2]; return z & (c[:, 0] > 1330) & (d < q[:, 3]+2.+marge) & (tri[:, :, 1].max(1) > q[:, 2]+.5) & (tri[:, :, 1].min(1) < q[:, 2]+6.4+marge)
k &= ~perce(VT[T], 0.); T = T[k]
A = VT[T]; no = np.cross(A[:, 1]-A[:, 0], A[:, 2]-A[:, 0]); s_ = no[:, 1] < 0; T[s_] = T[s_][:, ::-1]; no[s_] *= -1; NO = np.zeros_like(VT); [np.add.at(NO, T[:, i], no) for i in range(3)]; NO /= np.maximum(np.linalg.norm(NO, axis=1), 1e-9)[:, None]
print("terrain : %d sommets, %d triangles" % (len(VT), len(T)))
# ---------------------------------------------------------------- de quoi le sol est fait : roche, sable, sous-bois, culture
def foret(p):   # densite d'arbres, 0 a 1
    x, z = p[:, 0], p[:, 1]; n = grille(b2, p); f = np.exp(-((x-620)/360)**2-((z-90)/440)**2)*1.5+np.exp(-((x-1480)/330)**2-((z-60)/900)**2)*1.25+np.exp(-((x-700)/330)**2-((z+800)/260)**2)*1.1+np.exp(-((x+420)/230)**2-((z-560)/330)**2)*.9+np.exp(-((x+1000)/260)**2-((z+1250)/330)**2)*.9; return lisse(.42, .85, f+n*.22)
def cultivable(p): x, z = p[:, 0], p[:, 1]; f = foret(p); return (lisse(230, 420, z)*lisse(-1290, -1100, x)*(1-lisse(.25, .6, f))+lisse(-1050, -1150, z)*lisse(-900, -700, x)*(1-lisse(.25, .6, f))+lisse(-250, -420, x)*lisse(-420, -300, z)*(1-lisse(.25, .6, f))*lisse(-1290, -1100, x))
# les parcelles : on coupe la campagne en deux, puis chaque moitie, jusqu'a des champs d'un hectare environ ; les coupes suivent a peu pres la meme direction, comme un vrai cadastre
def couper(q, n, an):
    c = q-q.mean(0); ax = np.array((math.cos(an), math.sin(an))); e = [np.ptp(c@ax), np.ptp(c@np.array((-ax[1], ax[0])))]; aire = .5*abs(np.dot(q[:, 0], np.roll(q[:, 1], 1))-np.dot(q[:, 1], np.roll(q[:, 0], 1)))
    if aire < rg.uniform(6500, 21000) or n > 14: return [(q, an+(P/2 if e[1] > e[0] else 0.))]
    d = an+(0. if e[0] > e[1] else P/2)+rg.normal(0, .07); no = np.array((math.cos(d), math.sin(d))); s = c@no; k = s.min()+np.ptp(s)*rg.uniform(.36, .64); A, B_ = [], []
    for i in range(len(q)):
        j = (i+1) % len(q); (A if s[i] < k else B_).append(q[i])
        if (s[i] < k) != (s[j] < k): u = q[i]+(q[j]-q[i])*(k-s[i])/(s[j]-s[i]); A.append(u); B_.append(u)
    an2 = an+rg.normal(0, .10); return couper(np.array(A), n+1, an2)+couper(np.array(B_), n+1, an+rg.normal(0, .10))
import cv2
NT = 2048; TC, TO, TB = np.zeros((NT, NT), 'u1'), np.zeros((NT, NT), 'u1'), np.zeros((NT, NT), 'u1'); PARC = couper(np.array([(X0, Z0), (X1, Z0), (X1, Z1), (X0, Z1)], 'f8'), 0, .22); tx = lambda q: (np.asarray(q)-(X0, Z0))/((X1-X0)/NT); HAIES = []; TT = np.zeros((NT, NT), 'u1')
for q, an in PARC:   # 1 prairie, 2 ble, 3 labour, 4 colza, 5 chaume, 6 jeunes pousses
    ge = 1+int(rg.choice(6, p=(.25, .25, .13, .12, .13, .12))); w = np.round(tx(q)*16).astype('i4'); cv2.fillPoly(TC, [w], ge, cv2.LINE_8, 4); cv2.fillPoly(TO, [w], int((an % P)/P*255), cv2.LINE_8, 4); cv2.fillPoly(TT, [w], int(rg.integers(0, 256)), cv2.LINE_8, 4)
    for i in range(len(q)):
        a_, b_ = q[i], q[(i+1) % len(q)]
        if rg.random() < .20 and np.linalg.norm(b_-a_) > 25: HAIES.append((a_, b_))
for q, an in PARC: cv2.polylines(TB, [np.round(tx(q)*16).astype('i4')], True, 1, 1, cv2.LINE_8, 4)
u_, v_ = np.meshgrid((np.arange(NT//2)+.5)*(X1-X0)/NT*2+X0, (np.arange(NT//2)+.5)*(Z1-Z0)/NT*2+Z0); qt = np.c_[u_.ravel(), v_.ravel()]; g_ = np.gradient(gaussian_filter(H, 2), PAS); pe_ = np.hypot(*g_); ok = (cultivable(qt) > .5) & (grille(pe_, qt) < .34) & (grille(COTE, qt) > 170) & (TOUT.query(qt)[0] > 8.) & ~((np.abs(qt[:, 0]-PISTE[0]) < PISTE[2]+20) & (np.abs(qt[:, 1]-PISTE[1]) < PISTE[3]+16)) & ~((grille(LAC, qt) < 260))
for s_ in SITES: ok &= ~((np.abs(qt[:, 0]-s_[1]-3) < 27) & (np.abs(qt[:, 1]-s_[2]+1) < 29))
ok = cv2.resize(ok.reshape(NT//2, NT//2).astype('u1'), (NT, NT), interpolation=cv2.INTER_NEAREST); ok = cv2.morphologyEx(ok, cv2.MORPH_OPEN, np.ones((9, 9), 'u1')); TD = np.minimum(cv2.distanceTransform(1-TB, cv2.DIST_L2, 5), cv2.distanceTransform(ok, cv2.DIST_L2, 5))*(X1-X0)/NT; TD = np.minimum(TD, 20)*ok; TC = TC*ok
ident = lambda p: (np.clip(((p[:, 1]-Z0)/(Z1-Z0)*NT).astype(int), 0, NT-1), np.clip(((p[:, 0]-X0)/(X1-X0)*NT).astype(int), 0, NT-1))
def champ(p): return TC[ident(np.atleast_2d(p))]
def bord(p): return TD[ident(np.atleast_2d(p))]
HAIES = [h for h in HAIES if champ((h[0]+h[1])/2+rg.normal(0, 6, (8, 2))).any()]; print("parcelles", len(PARC), "haies", len(HAIES), "cultive %.0f %%" % (100*ok.mean()))
def matieres(v, n):
    p = v[:, [0, 2]]; pe = 1-n[:, 1]; ro = lisse(.16, .34, pe+.05*grille(b4, p))+lisse(70, 110, v[:, 1])*.6; sa = np.maximum(lisse(150, 70, grille(COTE, p)+14*grille(b4, p)), lisse(EAU_LAC+1.6, EAU_LAC+.5, v[:, 1])*(grille(LAC, p) < 300)); return np.clip(np.c_[ro, sa, foret(p), lisse(1.2, 0, TOUT.query(p)[0]-rout(p)[2]-.9)], 0, 1)
MA = matieres(VT, NO)
# ---------------------------------------------------------------- fichiers
class Boite:
    def __init__(s): s.h, s.b, s.n = {}, [], 0
    def mets(s, nom, **k):
        d = {}
        for a, v in k.items():
            if isinstance(v, np.ndarray): q = v.tobytes(); d[a] = [s.n, len(q)]; s.b.append(q); s.n += len(q)
            else: d[a] = v
        s.h[nom] = d
    def ecris(s, f): h = json.dumps(s.h).encode(); h += b' '*(-len(h) % 4); open(f, "wb").write(struct.pack("<i", len(h))+h+b''.join(s.b)); print(f, "%.1f Mo" % ((s.n+len(h))/1e6))
B = Boite(); f4 = lambda a: np.asarray(a, '<f4'); u1 = lambda a: (np.clip(a, 0, 1)*255+.5).astype('u1')
CH = 280.; ci = np.floor((VT[T].mean(1)[:, 0]-X0)/CH).astype(int)*100+np.floor((VT[T].mean(1)[:, 2]-Z0)/CH).astype(int)
for c_ in np.unique(ci): t = T[ci == c_]; u, i = np.unique(t, return_inverse=True); B.mets("t%04d" % c_, v=f4(VT[u]), n=f4(NO[u]), c=u1(MA[u]), i=i.reshape(-1, 3)[:, ::-1].astype('<i4'))
# de loin : une grille large, un peu enfoncee
def glisser(h, a, b, m=8):   # pres d'une falaise, la grille large coupait la vallee en biais, par-dessus la route : on l'enfonce jusqu'a ce qu'elle passe sous le vrai sol partout
    t = (np.arange(m)+.5)/m; fx, fz = np.meshgrid(t, t); gx = X0-900+pl*(np.arange(b-1)[None, :, None, None]+fx); gz = Z0-900+pl*(np.arange(a-1)[:, None, None, None]+fz); gx, gz = np.broadcast_arrays(gx, gz)
    vrai = sol(np.c_[np.clip(gx.ravel(), X0, X1), np.clip(gz.ravel(), Z0, Z1)], False).reshape(gx.shape)-1.; h = h.reshape(a, b).copy(); bas = fz > fx   # deux triangles par case
    P = np.stack([np.where(bas, 1-fz, 1-fx), np.where(bas, 0, fx-fz), np.minimum(fx, fz), np.where(bas, fz-fx, 0)])   # poids des quatre coins : (0,0) (0,1) (1,1) (1,0)
    for tour in range(60):
        c = np.stack([h[:-1, :-1], h[:-1, 1:], h[1:, 1:], h[1:, :-1]]); ex = np.maximum(np.einsum('kij,kab->abij', P, c)-vrai, 0)
        if ex.max() < .05: break
        d = np.zeros_like(h); w = (P[:, None, None]*ex[None]/(P*P).sum(0)).max((3, 4))
        for k, (i, j) in enumerate(((0, 0), (0, 1), (1, 1), (1, 0))): np.maximum.at(d, (slice(i, a-1+i), slice(j, b-1+j)), w[k])
        h -= d
    print("grille large : %d tours, depasse encore de %.2f m" % (tour, ex.max())); return h.ravel()
pl = 56.; u, v = np.meshgrid(np.arange(X0-900, X1+900+pl, pl), np.arange(Z0-900, Z1+900+pl, pl)); q = np.c_[u.ravel(), v.ravel()]; qc = np.c_[np.clip(q[:, 0], X0, X1), np.clip(q[:, 1], Z0, Z1)]; h = np.min([sol(qc+o, False) for o in ((0, 0), (20, 0), (-20, 0), (0, 20), (0, -20))], 0)-2.2; e = ecart(q[:, 0], q[:, 1]); h = np.where(e < 40, h-6, h); h = np.where((q[:, 0] > VX0-60) & (q[:, 0] < VX1+60) & (q[:, 1] > VZ0-60) & (q[:, 1] < VZ1+60), h-5, h); h = np.where(grille(LAC, qc) < 300, h-4, h); a, b = u.shape; h = glisser(h, a, b); vl = np.c_[q[:, 0], h, q[:, 1]]; id_ = np.arange(a*b).reshape(a, b); tl = np.concatenate([np.c_[id_[:-1, :-1].ravel(), id_[:-1, 1:].ravel(), id_[1:, 1:].ravel()], np.c_[id_[:-1, :-1].ravel(), id_[1:, 1:].ravel(), id_[1:, :-1].ravel()]]); tl = tl[~perce(vl[tl], 60.)]; hh = h.reshape(a, b); g0, g1 = np.gradient(hh, pl); nl = np.dstack([-g1, np.ones_like(hh), -g0]).reshape(-1, 3); nl /= np.linalg.norm(nl, axis=1)[:, None]
B.mets("loin", v=f4(vl), n=f4(nl), c=u1(matieres(vl, nl)), i=tl.astype('<i4'))
exec(open(__file__.replace("monde.py", "monde_choses.py")).read())
B.ecris(DST+"/monde.bin")
np.dstack([TC*32, TO, (TD/20*255+.5).astype("u1"), TT]).astype("u1").tofile(DST+"/terres_2048x2048.rgba"); cv2.imwrite(DST+"/terres.png", np.dstack([TC*36, TO, (TD*12).astype("u1")]))
if len(sys.argv) > 2:
    import cv2; g = np.gradient(H, PAS); om = np.clip(.62-.9*(g[1]*.6+g[0]*.6), 0, 1.3); c = np.stack([.45+.004*(H+70)]*3, -1); c = np.where((H < MER)[..., None], [.7, .45, .25], c); c = np.where(((LAC < 165) & (H < EAU_LAC))[..., None], [.7, .5, .3], c); im = (np.clip(c*om[..., None], 0, 1)*255).astype('u1').copy(); f = lambda p: tuple(int(v) for v in ((p[0]-X0)/PAS, (p[1]-Z0)/PAS))
    for r in R.values(): cv2.polylines(im, [np.array([f(p) for p in r["p"]])], False, (60, 220, 255), 2)
    cv2.rectangle(im, f((VX0, VZ0)), f((VX1, VZ1)), (90, 90, 255), 2); cv2.rectangle(im, f((-88, -17)), f((88, 84)), (90, 255, 90), 2)
    for s in SITES: cv2.rectangle(im, f((s[1]-22, s[2]-22)), f((s[1]+22, s[2]+22)), (255, 60, 255), 2); cv2.putText(im, s[0].encode('ascii', 'ignore').decode(), f((s[1]+30, s[2])), 0, .5, (255, 255, 255), 1)
    cv2.imwrite(DST+"/carte.jpg", im)
