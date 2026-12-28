"""La decapotable et la moto. Repere du jeu : +z devant, +x a gauche du conducteur, y=0 au sol. python -I vehicules.py SORTIE [apercu.png]"""
import sys, os, json, numpy as np; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sdf import *
P = np.pi; A = lambda *a: np.array(a, 'f4')
UNI, PEINT, PHARE, STOP, CLIGN, CUIR = 0, 1, 2, 3, 4, 5
def hexa(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
CHROME = (hexa("d8dade"), UNI, .10, 1.); NOIR = (hexa("17171a"), UNI, .5, 0.); GOMME = (hexa("1d1c1d"), UNI, .85, 0.); PEINTURE = (hexa("ffffff"), PEINT, .22, 0.); CREME = (hexa("efe4cc"), UNI, .25, 0.); FAUVE = (hexa("a8683a"), CUIR, .5, 0.); BLANC = (hexa("ece6da"), UNI, .6, 0.); ALU = (hexa("9a9da2"), UNI, .35, 1.); VERNI = (hexa("6b3f22"), UNI, .2, 0.); TAPIS = (hexa("2b2624"), UNI, .95, 0.)
OPT = (hexa("fff1d0"), PHARE, .08, 0.); FEUR = (hexa("d01818"), STOP, .1, 0.); FEUO = (hexa("ff8a1c"), CLIGN, .1, 0.); CADRAN = (hexa("f3ead4"), UNI, .3, 0.)
class Pile:
    def __init__(s): s.l = []
    def plus(s, v, t, n, mat, ao=None, coul=None):
        v = np.asarray(v, 'f4'); k = len(v); c = np.zeros((k, 4), 'u1'); c[:, :3] = mat[0]; c[:, 3] = mat[1]*40; r = np.tile(A(mat[2], mat[3]), (k, 1)); a = np.ones(k, 'f4') if ao is None else np.asarray(ao, 'f4')
        if coul is not None: coul(v, n, c, r)
        s.l.append([v, np.asarray(t, 'i4'), np.asarray(n, 'f4'), c, r, a])
    def tout(s):
        o = 0; T = []
        for q in s.l: T.append(q[1]+o); o += len(q[0])
        return [np.concatenate([q[i] for q in s.l]) if i != 1 else np.concatenate(T) for i in range(6)]
def tournage(prof, n=32, axe='x', c=(0, 0, 0), dur=38):
    """profil (rayon, avance) tourne autour d'un axe ; aretes vives au-dela de `dur` degres"""
    pr = np.array(prof, 'f8'); d = np.diff(pr, axis=0); sn = np.stack([d[:, 1], -d[:, 0]], 1); sn /= np.maximum(np.linalg.norm(sn, axis=1), 1e-9)[:, None]; an = np.linspace(0, 2*P, n+1); V_, N_, T_ = [], [], []; k = 0
    for i in range(len(pr)-1):
        for e, j in ((0, i-1), (1, i+1)):
            m = sn[i]; 
            if 0 <= j < len(sn) and sn[i]@sn[j] > np.cos(np.radians(dur)): m = sn[i]+sn[j]; m = m/np.linalg.norm(m)
            r, a = pr[i+e]; V_.append(np.stack([np.full(n+1, a), r*np.cos(an), r*np.sin(an)], 1)); N_.append(np.stack([np.full(n+1, m[1]), m[0]*np.cos(an), m[0]*np.sin(an)], 1))
        a = np.arange(n); T_ += [np.stack([k+a, k+a+1, k+n+1+a+1], 1), np.stack([k+a, k+n+1+a+1, k+n+1+a], 1)]; k += 2*(n+1)
    v, m, t = np.concatenate(V_), np.concatenate(N_), np.concatenate(T_); ord_ = {'x': [0, 1, 2], 'y': [2, 0, 1], 'z': [1, 2, 0]}[axe]; v, m = v[:, ord_], m[:, ord_]
    return orienter(v+np.array(c), t, m)
def orienter(v, t, n):
    f = np.cross(v[t[:, 1]]-v[t[:, 0]], v[t[:, 2]]-v[t[:, 0]]); b = np.einsum('ij,ij->i', f, n[t].mean(1)) < 0; t = t.copy(); t[b] = t[b][:, ::-1]; return v, t, n
def tuyau(pts, r, n=10, ferme=False, bouts=True):
    p = np.array(pts, 'f8'); N = len(p); R = np.full(N, r) if np.isscalar(r) else np.array(r); t = np.roll(p, -1, 0)-np.roll(p, 1, 0) if ferme else np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; u = np.cross(t[0], (0, 1, 0) if abs(t[0][1]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); V_, N_ = [], []; a = np.linspace(0, 2*P, n, endpoint=False)
    for i in range(N): u = u-t[i]*(u@t[i]); u /= np.linalg.norm(u); w = np.cross(t[i], u); m = np.cos(a)[:, None]*u+np.sin(a)[:, None]*w; V_.append(p[i]+m*R[i]); N_.append(m)
    v, m, T_ = np.concatenate(V_), np.concatenate(N_), []
    for i in range(N if ferme else N-1):
        for k in range(n): j = (i+1) % N; l = (k+1) % n; T_ += [(i*n+k, i*n+l, j*n+l), (i*n+k, j*n+l, j*n+k)]
    if bouts and not ferme:
        for i, s in ((0, -1), (N-1, 1)): k = len(v); v = np.concatenate([v, [p[i]+t[i]*s*R[i]*.45], V_[i]]); m = np.concatenate([m, [t[i]*s], N_[i]*.6+t[i]*s*.8]); T_ += [(k, k+1+q, k+1+(q+1) % n) for q in range(n)]
    return orienter(v, np.array(T_), m)
def spline(q, n=8):
    q = np.array(q, 'f8'); q = np.concatenate([[2*q[0]-q[1]], q, [2*q[-1]-q[-2]]]); o = []
    for i in range(1, len(q)-2):
        for t in np.linspace(0, 1, n, endpoint=False): o.append(.5*((2*q[i])+(-q[i-1]+q[i+1])*t+(2*q[i-1]-5*q[i]+4*q[i+1]-q[i+2])*t*t+(-q[i-1]+3*q[i]-3*q[i+1]+q[i+2])*t**3))
    return np.array(o+[q[-2]])
def pave(p, c, h, r, R=None): q = p-V(*c); q = q@R if R is not None else q; d = np.abs(q)-(V(*h)-r); return ln(np.maximum(d, 0))+np.minimum(d.max(-1), 0)-r
def disque(p, c, r, h, e=.02): d = np.stack([np.sqrt((p[..., 1]-c[1])**2+(p[..., 2]-c[2])**2)-r+e, np.abs(p[..., 0]-c[0])-h+e], -1); return ln(np.maximum(d, 0))+np.minimum(d.max(-1), 0)-e
def M(q): return np.concatenate([np.abs(q[..., :1]), q[..., 1:]], -1)   # symetrie gauche-droite
def sculpte(f, lo, hi, h, tris): v, t, n = mailler(f, lo, hi, h, tris); return v, t, n
def sur(f, a, d, L=1.2):   # le point de la surface vu depuis a dans la direction d
    d = np.array(d, 'f8'); d /= np.linalg.norm(d); a = np.array(a, 'f8'); s = 0
    for _ in range(60): x = float(f((a+d*s)[None].astype('f4'))[0]); s += x*.8; 
    return a+d*s
def ligne(f, pts, d, r, haut=0.): return np.array([sur(f, p, d)-np.array(d)/np.linalg.norm(d)*haut for p in spline(pts, 10)])
# ================================================================= decapotable
RW, ZW, XW = .335, 1.17, .71   # roue : rayon, essieux, voie
def f_caisse(p):
    q = M(p); x, y, z = q[..., 0], q[..., 1], q[..., 2]
    b = pave(q, (0, .53, -.02), (.80-.0, .235, 1.80), .20); nez = ell(q, (0, .56, 1.42), (.74, .27, .52)); cul = ell(q, (0, .57, -1.40), (.76, .28, .56)); b = U(U(b, nez, .16), cul, .16)
    capot = pave(q, (0, .72, 1.05), (.60, .15, .62), .14); capot = U(capot, ell(q, (0, .70, 1.28), (.58, .20, .52)), .14); b = U(b, capot, .14)
    b = U(b, pave(q, (0, .74, .60), (.74, .16, .20), .13), .12)   # tablier
    coffre = ell(q, (0, .70, -1.36), (.62, .235, .52)); b = U(b, coffre, .14); b = U(b, pave(q, (.70, .72, -.42), (.115, .20, 1.02), .10), .12); b = U(b, pave(q, (0, .74, -1.18), (.74, .16, .16), .12), .1)
    for zz, r in ((ZW, .475), (-ZW, .49)): b = U(b, disque(q, (.735, .37, zz), r, .175, .115), .10)
    b = np.maximum(b, .205-y)
    b = S(b, pave(q, (0, 1.12, -.28), (.625, .80, .80), .10), .045)
    for zz in (ZW, -ZW): b = S(b, disque(q, (.86, .345, zz), RW+.055, .30, .03), .03)
    return b
def c_caisse(v, n, c, r):
    q = np.abs(v[:, 0]); dedans = (q < .655) & (v[:, 2] > -1.12) & (v[:, 2] < .56) & (v[:, 1] < .865) & ((n[:, 1] > .6) & (v[:, 1] < .5) | (np.abs(n[:, 1]) <= .75) & (np.sign(v[:, 0])*n[:, 0] < .25))
    for zz in (ZW, -ZW): d = np.hypot(v[:, 1]-.345, v[:, 2]-zz); puits = (d < RW+.075) & (q < .87) & ((v[:, 1]-.345)*n[:, 1]+(v[:, 2]-zz)*n[:, 2] < .02) & ((np.abs(n[:, 0]) < .8) | (q < .62)); c[puits] = (14, 14, 16, 0); r[puits] = (.9, 0)
    des = v[:, 1] < .225; c[des] = (14, 14, 16, 0); r[des] = (.9, 0); c[dedans] = (*hexa("7d4c2b"), CUIR*40); r[dedans] = (.55, 0); fond = dedans & (n[:, 1] > .7) & (v[:, 1] < .5); c[fond] = (*TAPIS[0], 0); r[fond] = (.95, 0)
def voiture():
    G = {}; b = Pile(); v, t, n = sculpte(f_caisse, (-1.06, .12, -2.1), (1.06, 1.08, 2.1), .0165, 34000); b.plus(v, t, n, PEINTURE, ao(f_caisse, v, n, (.02, .05, .12, .25))*np.clip((v[:, 1]-.05)/.35, .35, 1), c_caisse); f = f_caisse
    def dans(o, m, a=None, c=None): b.plus(*o, m, a, c)
    for s in (-1, 1):
        # joints de porte, ligne de caisse chromee, poignee, bas de caisse
        for q in ([(.0, .80, .44), (.0, .62, .46), (.0, .42, .40), (.0, .33, .28)], [(.0, .33, .28), (.0, .325, -.1), (.0, .33, -.42)], [(.0, .33, -.42), (.0, .5, -.50), (.0, .80, -.50)]): dans(tuyau(ligne(f, [(s*1.3, y, z) for _, y, z in q], (-s, 0, 0), 0, -.001), .0045, 6), NOIR)
        dans(tuyau(ligne(f, [(s*1.3, .665, 1.0+0*z) if 0 else (s*1.3, .655-.02*abs(z), z) for z in np.linspace(.82, -.80, 9)], (-s, 0, 0), 0, .002), .0095, 8), CHROME)
        h = [sur(f, (s*1.3, .735, z), (-s, 0, 0)) for z in (-.24, -.40)]; e = np.array((s*.032, 0, 0)); dans(tuyau(spline([h[0], h[0]+e, h[1]+e, h[1]], 6), .010, 8), CHROME)
        dans(tuyau([(s*.79, .25, .62), (s*.80, .245, 0), (s*.79, .25, -.62)], .035, 10), CHROME)
        # phare bombe, cercle chrome, clignotant ; feux ronds a l'arriere
        o = sur(f, (s*.545, .665, 2.3), (0, 0, -1)); o[2] -= .05; R = rot('x', -.10)
        for prof, m in (([(.142, -.10), (.150, -.02), (.146, .035), (.128, .052), (.118, .046)], CHROME), ([(.120, .040), (.108, .066), (.075, .088), (.035, .099), (.0005, .102)], OPT)): v, t, n = tournage(prof, 36, 'z'); b.plus(v@R.T+o, t, n@R.T, m)
        o = sur(f, (s*.63, .475, 2.4), (0, 0, -1)); v, t, n = tournage([(.046, -.03), (.046, .012), (.036, .026), (.0005, .032)], 22, 'z', o); b.plus(v, t, n, FEUO); v, t, n = tournage([(.052, -.03), (.055, .006), (.048, .012), (.044, .008)], 22, 'z', o); b.plus(v, t, n, CHROME)
        for y, m, r0 in ((.665, FEUR, .070), (.535, FEUO, .045)): o = sur(f, (s*.625, y, -2.4), (0, 0, 1)); o[2] += .012; v, t, n = tournage([(r0, .04), (r0, -.02), (r0*.8, -.04), (r0*.4, -.052), (.0005, -.055)], 26, 'z', o); b.plus(v, t, n, m); v, t, n = tournage([(r0+.012, .04), (r0+.013, -.012), (r0+.002, -.02), (r0-.004, -.014)], 26, 'z', o); b.plus(v, t, n, CHROME)
        # retroviseur
        o = np.array(sur(f, (s*.76, 1.3, .50), (0, -1, 0))); dans(tuyau([o, o+(s*.03, .06, .0), o+(s*.07, .10, -.01)], .009, 8), CHROME); q = o+(s*.10, .125, -.01); v, t, n = tournage([(.0005, .03), (.035, .022), (.058, 0), (.060, -.012), (.054, -.016), (.0005, -.014)], 24, 'z', q); b.plus(v, t, n, CHROME)
    # pare-chocs : une barre galbee et deux butoirs ; calandre qui sourit
    for z0, sg in ((1.955, 1), (-1.975, -1)):
        q = spline([(-.80, .40, z0-sg*.40), (-.70, .40, z0-sg*.10), (-.38, .40, z0), (0, .40, z0+sg*.025), (.38, .40, z0), (.70, .40, z0-sg*.10), (.80, .40, z0-sg*.40)], 8); dans(tuyau(q, .040, 12), CHROME); dans(tuyau(q+(0, -.055, -sg*.01), .018, 8), CHROME)
        for x in (-.30, .30): dans(tuyau([(x, .32, z0+sg*.015), (x, .40, z0+sg*.05), (x, .49, z0+sg*.015)], [.022, .030, .020], 12), CHROME)
        for x in (-.35, .35): dans(tuyau([(x, .40, z0-sg*.02), (x, .40, z0-sg*.25)], .018, 8), NOIR)
    for k, (y, L) in enumerate(((.585, .30), (.545, .345), (.505, .315), (.467, .235))): dans(tuyau(ligne(f, [(x, y+.05*(x/L)**2*(1 if k else .7), 2.4) for x in np.linspace(-L, L, 7)], (0, 0, -1), 0, .004), .0125, 8), CHROME)
    o = sur(f, (0, .675, 2.4), (0, 0, -1)); v, t, n = tournage([(.045, -.02), (.047, .006), (.036, .012), (.030, .010), (.0005, .014)], 30, 'z', o); b.plus(v, t, n, CHROME)
    dans(tuyau(ligne(f, [(0, 1.4, z) for z in np.linspace(.86, 1.62, 6)], (0, -1, 0), 0, .003), .011, 8), CHROME)
    dans(tuyau(ligne(f, [(x, 1.4, .80-.03*(x/.5)**2) for x in np.linspace(-.56, .56, 7)], (0, -1, 0), 0, -.001), .0045, 6), NOIR); [dans(tuyau(ligne(f, [(s*(.55+.02*z), 1.4, z) for z in np.linspace(.80, 1.60, 7)], (0, -1, 0), 0, -.001), .0045, 6), NOIR) for s in (-1, 1)]
    for s in (-1, 1): dans(tuyau(ligne(f, [(s*(.50-.10*abs(z+1.35)), 1.4, z) for z in np.linspace(-1.22, -1.72, 6)], (0, -1, 0), 0, -.001), .0045, 6), NOIR)
    # plaques
    for z0, sg in ((1.985, 1), (-2.0, -1)): v, t, n = sculpte(lambda p: pave(p, (0, .40, z0+sg*.03), (.20, .052, .008), .006), (-.24, .32, z0-.06), (.24, .48, z0+.06), .008, 500); b.plus(v, t, n, BLANC)
    # pare-brise : cadre chrome
    pb = spline([(-.70, .86, .545), (-.685, 1.02, .47), (-.655, 1.17, .395), (-.60, 1.215, .37), (0, 1.235, .355), (.60, 1.215, .37), (.655, 1.17, .395), (.685, 1.02, .47), (.70, .86, .545)], 8); dans(tuyau(pb, .017, 10), CHROME); v, t, n = tuyau([(0, 1.225, .36), (0, 1.17, .34)], .008, 8); b.plus(v, t, n, CHROME); v, t, n = sculpte(lambda p: pave(p, (0, 1.15, .325), (.10, .028, .012), .012), (-.14, 1.1, .28), (.14, 1.2, .37), .008, 600); b.plus(v, t, n, NOIR)
    # planche de bord vernie, cadrans, levier
    fp = lambda p: pave(p, (0, .795, .475), (.62, .085, .055), .045); v, t, n = sculpte(fp, (-.7, .68, .38), (.7, .92, .56), .012, 3000); b.plus(v, t, n, VERNI, ao(fp, v, n))
    for x, r0 in ((.40, .062), (.255, .042), (.545, .042), (0., .035), (-.10, .035)): v, t, n = tournage([(r0+.008, .02), (r0+.009, -.008), (r0, -.012), (r0-.002, -.006)], 26, 'z', (x, .80, .424)); b.plus(v, t, n, CHROME); v, t, n = tournage([(r0, -.006), (.0005, -.0062)], 26, 'z', (x, .80, .424)); b.plus(v, t, n, CADRAN)
    for x in np.linspace(-.52, -.24, 5): dans(tuyau([(x, .76, .43), (x, .84, .427)], .006, 6), CHROME)
    dans(tuyau([(0, .33, .22), (.0, .50, .17), (0, .60, .13)], .010, 8), CHROME); v, t, n = tournage([(.0005, .035), (.02, .03), (.028, .01), (.024, -.012), (.0005, -.018)], 18, 'y', (0, .615, .125)); b.plus(v, t, n, CREME)
    # sieges : deux baquets et une banquette, boudins et passepoil creme
    def siege(x, z, w, m=FAUVE):
        g = lambda p: U(pave(p, (x, .47, z+.03), (w, .085, .25), .075), pave(p, (x, .745, z-.255), (w*.98, .27, .075), .07, rot('x', -.16)), .05)
        rai = lambda p: g(p)+.006*np.exp(-(((np.abs(((p[..., 0]-x)/(w*2/ (5 if w < .4 else 11)))+.5) % 1)-.5)/.11)**2)*(np.abs(p[..., 0]-x) < w*.86)
        v, t, n = sculpte(rai, (x-w-.08, .34, z-.46), (x+w+.08, 1.08, z+.34), .0125, 4200 if w < .4 else 8000); b.plus(v, t, n, m, ao(g, v, n)*np.clip((v[:, 1]-.28)/.3, .4, 1))
        c = spline([(x-w*.9, .60, z-.20), (x-w*.93, .93, z-.262), (x-w*.6, 1.005, z-.275), (x+w*.6, 1.005, z-.275), (x+w*.93, .93, z-.262), (x+w*.9, .60, z-.20)], 7); c = np.array([sur(g, q+np.array((0, 0, .3)), (0, 0, -1)) for q in c]); c = c[np.abs(c[:, 2]-z+.2) < .22]; dans(tuyau(c, .008, 6), CREME)
    siege(.335, -.02, .255); siege(-.335, -.02, .255); siege(0, -.80, .60)
    # capote repliee, porte-bagages, pot
    g = lambda p: U(capse(p, (-.62, .90, -1.10), (.62, .90, -1.10), .075, .075, (0, 1, 0), .8), capse(p, (-.58, .965, -1.13), (.58, .965, -1.13), .05, .05, (0, 1, 0), .8), .04); v, t, n = sculpte(g, (-.78, .78, -1.24), (.78, 1.06, -.98), .013, 3600); b.plus(v, t, n, (hexa("e6d8bb"), CUIR, .8, 0.), ao(g, v, n))
    for x in np.linspace(-.36, .36, 5): dans(tuyau([(x, .955, -1.30), (x, .945, -1.62)], .008, 7), CHROME)
    dans(tuyau(spline([(-.40, .95, -1.28), (.40, .95, -1.28), (.42, .945, -1.45), (.40, .935, -1.66), (-.40, .935, -1.66), (-.42, .945, -1.45), (-.40, .95, -1.28)], 6), .011, 8), CHROME)
    for x in (-.36, .36):
        for z in (-1.33, -1.60): dans(tuyau([(x, .95, z), sur(f, (x, 1.4, z), (0, -1, 0))], .008, 6), CHROME)
    dans(tuyau([(-.45, .27, -1.5), (-.45, .265, -1.98)], .028, 12), CHROME); G["caisse"] = b
    # vitre
    g = Pile(); q = pb; c = q.mean(0); m = len(q); v = np.concatenate([q, [c]]); t = np.array([(i, i+1, m) for i in range(m-1)]+[(m-1, 0, m)]); n = np.tile(A(0, .42, .9), (len(v), 1)); g.plus(v, t, n, (hexa("cfe6ea"), UNI, .04, 0.)); G["vitre"] = g; G["roue"] = roue(RW, .215, True); w = Pile()
    # volant : centre a l'origine, axe z
    v, t, n = tournage([(.165+.014*np.cos(a), .014*np.sin(a)) for a in np.linspace(0, 2*P, 11)], 40, 'z'); w.plus(v, t, n, (hexa("e9dcc0"), UNI, .3, 0.)); [w.plus(*tuyau([(.03*np.cos(a), .03*np.sin(a), .012), (.16*np.cos(a), .16*np.sin(a), 0)], .008, 8), CHROME) for a in (0, P, -P/2)]; v, t, n = tournage([(.045, .03), (.045, -.005), (.034, -.016), (.0005, -.02)], 26, 'z'); w.plus(v, t, n, CHROME); w.plus(*tuyau([(0, 0, .02), (0, 0, .22)], .014, 8), NOIR); G["volant"] = w; return G
def roue(R, L, blanc, moto=False):
    b = Pile(); l = L/2; e = R*.30 if not moto else R*.22; v, t, n = tournage([(R-e, -l*.75), (R-e*.55, -l*.98), (R-e*.18, -l*.92), (R-.006, -l*.62), (R, -l*.3), (R, l*.3), (R-.006, l*.62), (R-e*.18, l*.92), (R-e*.55, l*.98), (R-e, l*.75)], 48, 'x', dur=50); b.plus(v, t, n, GOMME)
    for a in (-.5, 0, .5):   # rainures
        v, t, n = tournage([(R+.0008-.006*abs(a), a*l-.004), (R+.0008-.006*abs(a), a*l+.004)], 48, 'x'); b.plus(v, t, n, (hexa("060606"), UNI, 1., 0.))
    if blanc:
        for s in (-1, 1): v, t, n = tournage([(R-e*.80, s*l*.965), (R-e*.50, s*l*1.0), (R-e*.30, s*l*.985)], 48, 'x'); n[:, 0] = s*np.abs(n[:, 0]); b.plus(*orienter(v, t, n), BLANC)
    if not moto:
        for s in (-1, 1): v, t, n = tournage([(R-e*.98, s*l*.76), (R-e*1.05, s*l*.90), (R-e*1.35, s*l*.86), (R-e*1.5, s*l*.55), (R*.40, s*l*.52), (R*.36, s*l*.82), (R*.24, s*l*1.02), (R*.10, s*l*1.10), (.0005, s*l*1.12)], 40, 'x', dur=45); n = n*np.where((n[:, :1]*s) < -.2, -1, 1); b.plus(*orienter(v, t, n), CHROME)
        for i in range(10): a = 2*P*i/10; [b.plus(*tournage([(.021, s*l*.50), (.021, s*l*.535), (.0005, s*l*.54)], 12, 'x', (0, R*.545*np.cos(a), R*.545*np.sin(a))), NOIR) for s in (-1, 1)]
    else:
        v, t, n = tournage([(R-e*.98, -l*.72), (R-e*1.12, -l*.72), (R-e*1.3, -l*.2), (R-e*1.3, l*.2), (R-e*1.12, l*.72), (R-e*.98, l*.72)], 48, 'x'); n = -n; b.plus(*orienter(v, t, n), CHROME); v, t, n = tournage([(.0005, -.07), (.045, -.07), (.05, -.045), (.03, -.03), (.03, .03), (.05, .045), (.045, .07), (.0005, .07)], 26, 'x'); b.plus(v, t, n, ALU)
        for i in range(28): a = 2*P*i/28; d = .42*(1 if i % 2 else -1); s = 1 if (i//2) % 2 else -1; r2 = R-e*1.25; b.plus(*tuyau([(s*.045, .045*np.cos(a), .045*np.sin(a)), (0, r2*np.cos(a+d), r2*np.sin(a+d))], .0032, 5, bouts=False), CHROME)
        v, t, n = tournage([(.06, -.052), (.13, -.052), (.13, -.057), (.06, -.057)], 32, 'x'); b.plus(v, t, n, ALU)
    return b
# ================================================================= moto
RM, ZA, ZR = .315, .74, -.66
def f_res(p): q = M(p); r = ell(q, (0, .845, .16), (.165, .135, .33)); r = U(r, ell(q, (0, .80, -.06), (.125, .09, .20)), .10); return S(r, ell(q, (.19, .80, -.02), (.055, .10, .17)), .05)
def moto():
    G = {}; b = Pile(); dans = lambda o, m, a=None, c=None: b.plus(*o, m, a, c); v, t, n = sculpte(f_res, (-.22, .66, -.32), (.22, 1.02, .54), .009, 9000); b.plus(v, t, n, PEINTURE, np.clip(ao(f_res, v, n), .5, 1))
    dans(tuyau(ligne(f_res, [(0, 1.3, z) for z in np.linspace(.42, -.12, 7)], (0, -1, 0), 0, .002), .012, 8), CREME); o = sur(f_res, (0, 1.3, .14), (0, -1, 0)); v, t, n = tournage([(.040, -.01), (.042, .012), (.034, .020), (.0005, .022)], 26, 'y', o); b.plus(v, t, n, CHROME)
    for s in (-1, 1): o = sur(f_res, (s*.5, .875, .20), (-s, 0, 0)); v, t, n = tournage([(.042, -s*.015), (.042, s*.006), (.036, s*.009), (.0005, s*.010)], 28, 'x', o); b.plus(v, t, n if (n[-1, 0]*s) > 0 else -n, CREME)
    fs_ = lambda p: U(capse(M(p), (0, .775, -.18), (0, .80, -.74), .125, .105, (0, 1, 0), .46), ell(p, (0, .835, -.80), (.10, .055, .08)), .06); fr = lambda p: fs_(p)+.005*np.exp(-((((p[..., 2]/.075) % 1)-.5)/.13)**2)*(p[..., 1] > .78)
    v, t, n = sculpte(fr, (-.2, .66, -.96), (.2, .94, 0.), .0095, 7000); b.plus(v, t, n, FAUVE, np.clip(ao(fs_, v, n), .45, 1)); dans(tuyau([sur(fs_, (s*.4, .762, z), (-s, 0, 0)) for s in (1,) for z in np.linspace(-.15, -.80, 9)], .006, 6), CREME); dans(tuyau([sur(fs_, (-.4, .762, z), (1, 0, 0)) for z in np.linspace(-.15, -.80, 9)], .006, 6), CREME)
    # cadre
    for s in (-1, 1):
        dans(tuyau(spline([(s*.03, .80, .50), (s*.09, .55, .42), (s*.11, .30, .30), (s*.11, .26, 0), (s*.11, .30, -.22), (s*.10, .56, -.30), (s*.09, .735, -.36)], 7), .017, 10), NOIR); dans(tuyau([(s*.05, .82, .46), (s*.09, .74, -.1), (s*.09, .735, -.86)], .015, 10), NOIR); dans(tuyau([(s*.10, .33, -.16), (s*.115, .325, -.45), (s*.115, RM, ZR)], .021, 10), NOIR)
        a, c = np.array((s*.125, .335, ZR+.03)), np.array((s*.115, .72, -.60)); dans(tuyau([a, c], .013, 8), CHROME); hz = [a+(c-a)*u+.034*np.array((np.cos(w), 0, np.sin(w))) for u, w in zip(np.linspace(.28, .92, 90), np.linspace(0, 9*2*P, 90))]; dans(tuyau(hz, .0065, 6), CHROME)
        dans(tuyau([(s*.11, .29, .02), (s*.25, .285, .02)], .016, 10), GOMME); dans(tuyau([(s*.11, .36, -.34), (s*.24, .36, -.34)], .014, 10), GOMME)
        dans(tuyau(spline([(s*.07, .50, .30), (s*.13, .43, .40), (s*.17, .26, .30), (s*.17, .21, 0), (s*.175, .24, -.35), (s*.18, .30, -.60)], 8), .022, 12), CHROME); q = [(s*.18, .295, -.52), (s*.185, .325, -.72), (s*.19, .355, -1.0)]; dans(tuyau(spline(q, 6), .038, 14), CHROME); v, t, n = tournage([(.030, 0), (.0005, .001)], 16, 'z', (s*.19, .357, -1.018)); b.plus(v, t, -n if n[-1, 2] > 0 else n, NOIR)
    # moteur : carters et cylindre a ailettes
    fc = lambda p: U(U(disque(M(p), (.0, .345, .02), .135, .125, .03), disque(M(p), (.0, .36, -.15), .10, .115, .03), .05), pave(p, (0, .30, -.05), (.10, .06, .20), .04), .05); v, t, n = sculpte(fc, (-.16, .18, -.3), (.16, .52, .2), .011, 5200); b.plus(v, t, n, ALU, ao(fc, v, n)); [dans(tournage([(.085, s*.12), (.085, s*.137), (.075, s*.143), (.0005, s*.146)], 30, 'x', (0, .345, .02)), CHROME) for s in (-1, 1)]
    for i in range(8): y = .475+i*.027; R = rot('x', .16); v, t, n = sculpte(lambda p: pave(p, (0, 0, 0), (.095, .0065, .10), .006), (-.11, -.02, -.12), (.11, .02, .12), .0075, 420); b.plus(v@R.T+(0, y, .04+i*.0045), t, n@R.T, ALU)
    v, t, n = sculpte(lambda p: pave(p, (0, .705, .075), (.075, .03, .085), .025), (-.1, .66, -.03), (.1, .75, .18), .009, 900); b.plus(v, t, n, CHROME)
    fb = lambda p: U(pave(p, (0, .52, -.20), (.095, .10, .075), .03), ell(p, (0, .52, -.20), (.11, .10, .08)), .03); v, t, n = sculpte(fb, (-.14, .4, -.3), (.14, .64, -.1), .0105, 1800); b.plus(v, t, n, PEINTURE, ao(fb, v, n))
    # garde-boue arriere, feu, plaque
    def gb(z0, a0, a1, e, w, r0): a = np.linspace(a0, a1, 22); x = np.linspace(-1, 1, 9); v = np.array([(w*k, RM+(r0-.03*k*k)*np.sin(q), z0+(r0-.03*k*k)*np.cos(q)) for q in a for k in x]); n = np.array([(k*.75, np.sin(q), np.cos(q)) for q in a for k in x]); n /= np.linalg.norm(n, axis=1)[:, None]; t = [(i*9+j, i*9+j+1, (i+1)*9+j+1) for i in range(21) for j in range(8)]+[(i*9+j, (i+1)*9+j+1, (i+1)*9+j) for i in range(21) for j in range(8)]; v2 = v-n*.006; return orienter(np.concatenate([v, v2]), np.concatenate([np.array(t), np.array(t)+len(v)]), np.concatenate([n, -n]))
    b.plus(*gb(ZR, .52*P, 1.10*P, 0, .092, RM+.055), PEINTURE); o = (0, .60, -1.0); v, t, n = tournage([(.045, .06), (.048, 0), (.044, -.012)], 26, 'z', o); b.plus(v, t, n, CHROME); v, t, n = tournage([(.043, -.006), (.036, -.022), (.018, -.03), (.0005, -.032)], 26, 'z', o); b.plus(v, t, n, FEUR); v, t, n = sculpte(lambda p: pave(p, (0, .475, -1.03), (.085, .06, .006), .005), (-.11, .40, -1.06), (.11, .55, -1.0), .007, 300); b.plus(v, t, n, BLANC); [dans(x, m) for s in (-1, 1) for x, m in ((tuyau([(0, .60, -.95), (s*.13, .60, -.97)], .007, 6), CHROME), (tournage([(.0005, .03), (.022, .02), (.026, 0), (.018, -.02), (.0005, -.026)], 16, 'z', (s*.145, .60, -.98)), FEUO))]
    G["caisse"] = b
    # fourche : pivote autour de la colonne ; origine en haut de colonne (0, .86, .50), inclinee
    g = Pile(); O = np.array((0, .86, .50)); D = np.array((0, RM, ZA))-O; tr = lambda q: np.array(q, 'f8')-O; dg = lambda o, m: g.plus(*o, m)
    for s in (-1, 1): x = np.array((s*.085, 0, 0)); dg(tuyau([x+(0, .03, -.015), x+D*.55], .017, 12), CHROME); dg(tuyau([x+D*.45, x+D*.98], .025, 12), ALU); v, t, n = tournage([(.035, .0), (.04, .05), (.04, .1), (.035, .15)], 14, 'y', x+D*.40-(0, .07, 0)); g.plus(v, t, n, GOMME)
    for u in (0., .22): v, t, n = sculpte(lambda p: pave(p, (0, 0, 0), (.12, .016, .035), .014), (-.14, -.03, -.05), (.14, .03, .05), .009, 500); R = rot('x', -.40); g.plus(v@R.T+D*u, t, n@R.T, ALU)
    dg(tuyau(spline([(-.36, .13, -.17), (-.22, .14, -.09), (-.10, .10, .0), (0, .075, .02), (.10, .10, .0), (.22, .14, -.09), (.36, .13, -.17)], 7), .0125, 10), CHROME)
    for s in (-1, 1):
        dg(tuyau([(s*.25, .139, -.106), (s*.375, .129, -.178)], .019, 12), GOMME); dg(tuyau([(s*.24, .135, -.07), (s*.36, .122, -.125)], .006, 7), CHROME); dg(tuyau([(s*.17, .13, -.06), (s*.21, .23, -.08), (s*.24, .27, -.09)], .006, 7), CHROME); v, t, n = tournage([(.0005, .015), (.03, .012), (.046, 0), (.045, -.008), (.0005, -.010)], 22, 'z', (s*.255, .285, -.09)); g.plus(v, t, n, CHROME); dg(tuyau([(s*.06, .0, .12), (s*.15, .0, .13)], .007, 7), CHROME); dg(tournage([(.0005, .03), (.022, .02), (.026, 0), (.018, -.02), (.0005, -.026)], 16, 'z', (s*.165, .0, .13)), FEUO)
    v, t, n = tournage([(.0005, -.13), (.05, -.12), (.082, -.07), (.092, 0), (.094, .02), (.088, .032), (.080, .028)], 34, 'z', (0, .0, .15)); g.plus(v, t, n, PEINTURE); v, t, n = tournage([(.094, .014), (.098, .024), (.092, .036), (.080, .030)], 34, 'z', (0, .0, .15)); g.plus(v, t, n, CHROME); v, t, n = tournage([(.081, .028), (.07, .045), (.04, .056), (.0005, .06)], 34, 'z', (0, .0, .15)); g.plus(v, t, n, OPT)
    v, t, n = tournage([(.038, -.03), (.040, .01), (.034, .014)], 24, 'y', (0, .095, .05)); g.plus(v, t, n, CHROME); v, t, n = tournage([(.035, .012), (.0005, .0125)], 24, 'y', (0, .095, .05)); g.plus(v, t, n, CADRAN)
    v, t, n = gb(ZA, .22*P, .80*P, 0, .078, RM+.045); g.plus(v-O, t, n, PEINTURE); [dg(tuyau([(s*.078, RM+(RM+.02)*np.sin(q)-O[1], ZA+(RM+.02)*np.cos(q)-O[2]), tuple(np.array((s*.085, 0, 0))+D*.97)], .006, 6), CHROME) for s in (-1, 1) for q in (.25*P, .75*P)]
    G["fourche"] = g; G["roue"] = roue(RM, .125, False, True); return G
def ecrire(nom, G, inf, dst):
    H, B = {}, b''
    for k, p in G.items():
        v, t, n, c, r, a = p.tout(); n = n/np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]; H[k] = {"o": len(B), "nv": len(v), "ni": t.size}; B += v.astype('<f4').tobytes()+n.astype('<f4').tobytes()+c.tobytes()+r.astype('<f4').tobytes()+np.stack([a, a], 1).astype('<f4').tobytes()+t[:, ::-1].astype('<i4').tobytes(); print(nom, k, len(v), len(t))
    h = json.dumps({"m": H, **inf}).encode(); h += b' '*(-len(h) % 4); open(f"{dst}/{nom}.bin", "wb").write(np.array([len(h)], '<i4').tobytes()+h+B)
LAITON = (hexa("d9a441"), UNI, .22, 1.)
def porte():   # battant verni : trois panneaux moulures, un hublot cercle de laiton, un heurtoir ; charniere en x=0
    b = Pile(); W, H_, E = 1.0, 2.12, .024; trou = lambda p: np.sqrt((p[..., 0]-W/2)**2+(p[..., 1]-1.62)**2)
    def f(p):
        d = pave(p, (W/2, H_/2+.012, 0), (W/2, H_/2, E), .008)
        for y0, y1 in ((.16, .62), (.74, 1.24)):
            q = np.stack([np.abs(p[..., 0]-W/2)-.36, np.abs(p[..., 1]-(y0+y1)/2)-(y1-y0)/2], -1); r = ln(np.maximum(q, 0))+np.minimum(q.max(-1), 0); az = np.abs(p[..., 2]); creux = np.maximum(np.maximum(r, -(r+.055)), .012-az); d = np.maximum(d, -creux); d = np.minimum(d, np.maximum(np.abs(r+.055)-.008, az-E-.004))
        return np.maximum(d, .205-trou(p))
    v, t, n = sculpte(f, (-.03, -.02, -.06), (1.03, 2.17, .06), .0085, 26000); b.plus(v, t, n, PEINTURE, np.clip(ao(f, v, n, (.01, .025, .05)), .45, 1))
    for s in (-1, 1):
        v, t, n = tournage([(.198, s*.0), (.198, s*.03), (.206, s*.038), (.226, s*.036), (.236, s*.026), (.238, s*.02)], 56, 'z', (W/2, 1.62, 0)); b.plus(v, t, n if (n[100, 2]*s) > 0 else -n, LAITON)
        for i in range(8): a = i*P/4+.39; v, t, n = tournage([(.009, s*.034), (.008, s*.040), (.0005, s*.042)], 10, 'z', (W/2+.218*np.cos(a), 1.62+.218*np.sin(a), 0)); b.plus(v, t, n if n[-1, 2]*s > 0 else -n, LAITON)
        v, t, n = sculpte(lambda p: pave(p, (.915, 1.02, s*.027), (.028, .12, .005), .005), (.87, .88, s*.027-.02), (.96, 1.16, s*.027+.02), .006, 700); b.plus(v, t, n, LAITON)
        b.plus(*tuyau(spline([(.915, 1.05, s*.03), (.915, 1.05, s*.075), (.895, 1.05, s*.088), (.80, 1.045, s*.088)], 8), .0105, 12), LAITON); v, t, n = tournage([(.010, s*.03), (.010, s*.034), (.0005, s*.035)], 12, 'z', (.915, .955, 0)); b.plus(v, t, n if n[-1, 2]*s > 0 else -n, NOIR)
    v, t, n = tournage([(.030, .024), (.030, .034), (.018, .044), (.0005, .046)], 20, 'z', (W/2, 1.31, 0)); b.plus(v, t, n, LAITON); b.plus(*tuyau([(W/2+.055*np.sin(a), 1.262-.055*np.cos(a), .052) for a in np.linspace(0, 2*P, 28, endpoint=False)], .009, 10, True), LAITON)
    v, t, n = sculpte(lambda p: pave(p, (W/2, .075, .027), (.44, .055, .003), .003), (.02, .0, .01), (.98, .15, .045), .009, 500); b.plus(v, t, n, LAITON)
    g = Pile(); a = np.linspace(0, 2*P, 41)[:-1]; v = np.concatenate([np.stack([W/2+.205*np.cos(a), 1.62+.205*np.sin(a), a*0], 1), [[W/2, 1.62, .012]]]); g.plus(v, np.array([(i, (i+1) % 40, 40) for i in range(40)]), np.tile(A(0, 0, 1), (41, 1)), (hexa("cfe6ea"), UNI, .04, 0.)); return {"battant": b, "hublot": g}
if __name__ == "__main__":
    dst = sys.argv[1]; q = sys.argv[2] if len(sys.argv) > 2 else "tout"
    if q in ("tout", "voiture"): ecrire("voiture", voiture(), {"roues": [[XW, RW, ZW], [-XW, RW, ZW], [XW, RW, -ZW], [-XW, RW, -ZW]], "rayon": RW, "volant": [.335, .86, .27]}, dst)
    if q in ("tout", "porte"): ecrire("porte", porte(), {}, dst)
    if q in ("tout", "moto"): ecrire("moto", moto(), {"roues": [[0, RM, ZA], [0, RM, ZR]], "rayon": RM, "fourche": [0, .86, .50]}, dst)
