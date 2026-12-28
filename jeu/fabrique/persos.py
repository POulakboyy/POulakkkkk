"""Les personnages : chaque animal a sa carrure, sa tete et ses habits coupes sur lui. python persos.py espece OUT"""
import sys, json, struct, os, time; from sdf import *
ESP = sys.argv[1]; OUT = sys.argv[2]; t0 = time.time(); Q = float(os.environ.get("QUAL", .6))
SL = ["poil", "poil2", "poil3", "peau", "truffe", "blanc", "iris", "pupille", "bouche", "langue", "dent", "corne", "haut", "haut2", "bord", "bas", "bas2", "metal", "chaus", "semelle", "lacet", "chap", "chap2", "monture", "verre", "or", "mousta", "noir"]; s_ = {n: i for i, n in enumerate(SL)}
G = {  # hauteurs (hanche, epaule, tete), demi-largeurs (hanche, epaule), torse (bassin, ventre, poitrine : rx, rz), bras, jambe, main, pied, bras longueurs, poil corps
 "ours": dict(hy=.60, sy=1.20, ty=1.49, hx=.150, sx=.300, b=(.265, .225), v=(.325, .300), p=(.315, .235), br=(.112, .090), ja=(.140, .112), m=1.42, f=1.40, L=(.29, .27), poil=.026),
 "chat": dict(hy=.45, sy=.815, ty=1.045, hx=.082, sx=.158, b=(.138, .118), v=(.136, .122), p=(.150, .114), br=(.050, .042), ja=(.074, .056), m=.92, f=.95, L=(.200, .185), poil=.015),
 "lapin": dict(hy=.49, sy=.865, ty=1.085, hx=.086, sx=.155, b=(.146, .124), v=(.138, .122), p=(.146, .112), br=(.048, .042), ja=(.080, .056), m=.90, f=1.16, L=(.205, .190), poil=.018),
 "cochon": dict(hy=.45, sy=.98, ty=1.225, hx=.122, sx=.240, b=(.250, .225), v=(.305, .300), p=(.262, .212), br=(.084, .070), ja=(.108, .086), m=1.12, f=1.08, L=(.235, .215), poil=.004),
 "canard": dict(hy=.27, sy=.68, ty=.965, hx=.098, sx=.150, b=(.205, .215), v=(.215, .215), p=(.170, .155), br=(.054, .060), ja=(.046, .036), m=1.10, f=1.0, L=(.180, .175), poil=.010)}[ESP]
hy, sy, ty, hx, sx = [G[k] for k in ("hy", "sy", "ty", "hx", "sx")]; T = V(0, ty, 0); CY = sy+(.02 if ESP != "canard" else -.01)   # col
D1 = V(.74, -.67, .0); D1 /= ln(D1); D2 = V(.70, -.70, .10); D2 /= ln(D2); EP = V(sx, sy-.035, -.005); CO = EP+D1*G["L"][0]; PO = CO+D2*G["L"][1]; GE = V(hx*1.04, hy*.52+.02, .012); CH = V(hx*1.06, .085 if ESP != "canard" else .05, -.008)
BONES = [("hanches", -1, (0, hy, 0)), ("dos", 0, (0, hy+(sy-hy)*.30, 0)), ("poitrine", 1, (0, hy+(sy-hy)*.62, 0)), ("cou", 2, (0, sy+.01, 0)), ("tete", 3, (0, ty-.10, -.01))]
def bone(n, par, p): BONES.append((n, [b[0] for b in BONES].index(par), tuple(float(x) for x in p)))
M_ = lambda p, s: V(p[0]*s, p[1], p[2])
# ---------------------------------------------------------------- mains (repere : d le long, z le pouce, q la paume vers le corps)
mm = G["m"]; q_ = V(-D2[1]*-1, -D2[0], 0); q_ = V(D2[1], -D2[0], 0); q_ /= ln(q_); zz = np.cross(D2, q_); zz = zz if zz[2] > 0 else -zz
def main(p):
    a = V(p_ for p_ in ()) if 0 else None; c = PO+D2*.045*mm; R = np.stack([D2, q_, zz], 1).astype('f4'); o = ell(p, c, (.056*mm, .030*mm, .046*mm), R); rf = .0165*mm
    for i, (dz, L) in enumerate(((-.030, .050), (-.001, .060), (.029, .054))):
        a = c+D2*.036*mm+zz*dz*mm; m = a+D2*L*.55*mm+q_*.006*mm+zz*dz*.18*mm; e = m+D2*L*.42*mm+q_*.020*mm; o = U(o, U(caps(p, a, m, rf*1.04, rf), caps(p, m, e, rf, rf*.86), .008), .010*mm)
    a = c-D2*.012*mm+zz*.036*mm+q_*.004; m = a+zz*.028*mm+D2*.024*mm+q_*.010*mm; e = m+D2*.026*mm+zz*.006*mm+q_*.008*mm; return U(o, U(caps(p, a, m, rf*1.12, rf), caps(p, m, e, rf, rf*.84), .008), .014*mm)
DOIGT = PO+D2*.083*mm; POUCE = PO+D2*.036*mm+zz*.038*mm
for s, n in ((1, "G"), (-1, "D")):
    bone("bras"+n, "poitrine", M_(EP, s)); bone("avant"+n, "bras"+n, M_(CO, s)); bone("main"+n, "avant"+n, M_(PO, s)); bone("doigts"+n, "main"+n, M_(DOIGT, s)); bone("pouce"+n, "main"+n, M_(POUCE, s))
for s, n in ((1, "G"), (-1, "D")): bone("cuisse"+n, "hanches", (s*hx, hy-.02, 0)); bone("tibia"+n, "cuisse"+n, M_(GE, s)); bone("pied"+n, "tibia"+n, M_(CH, s)); bone("orteil"+n, "pied"+n, M_(V(CH[0]*1.08, .02, .075*G["f"]), s))
# ---------------------------------------------------------------- corps
def sym(p): q = p.copy(); q[..., 0] = np.abs(q[..., 0]); return q
def torse(p):
    b, v, c = G["b"], G["v"], G["p"]; h = sy-hy; o = ell(p, (0, hy+.02, -.005), (b[0], .15+h*.12, b[1])); o = U(o, ell(p, (0, hy+h*.36, .02*(v[1] > .2)), (v[0], h*.46, v[1])), .10); o = U(o, ell(p, (0, sy-h*.22, 0), (c[0], h*.36, c[1])), .09); q = sym(p)
    o = U(o, boule(q, EP*V(.86, 1, 1)+V(0, -.01, 0), G["br"][0]*1.12), .09)
    if ESP == "canard": o = U(o, ell(p, (0, hy+.05, -.13), (.15, .12, .14)), .1)
    return o
def bras(p): r = G["br"]; return U(caps(p, EP, CO, r[0], r[1]), caps(p, CO, PO, r[1]*1.03, r[1]*.80), .03)
def jambe(p): r = G["ja"]; return U(caps(p, (hx, hy-.02, 0), GE, r[0], r[1]*1.02), caps(p, GE, CH, r[1]*1.0, r[1]*.80), .03)
def cou(p): r = {"ours": .17, "chat": .078, "lapin": .078, "cochon": .16, "canard": .078}[ESP]; return caps(p, (0, sy-.05, -.012), (0, ty-.07, -.005), r*1.18, r)
def pied(p):
    f = G["f"]; q = p-V(CH[0], 0, 0)
    if ESP == "canard":   # pattes palmees
        o = caps(q, CH*V(0, 1, 1), (0, .022, 0), .03, .028)
        for a in (-.42, 0, .42): e = V(np.sin(a)*.17, .012, np.cos(a)*.17); o = U(o, caps(q, (0, .018, -.005), e, .018, .011), .014)
        w = np.maximum(np.abs(q[..., 1]-.010)-.0045, np.maximum(np.abs(np.arctan2(q[..., 0], q[..., 2]+.02))*.12-.055, ln(q[..., [0, 2]])-.150-.012*np.cos(np.arctan2(q[..., 0], q[..., 2]+.01)*15))); return np.maximum(U(o, w, .012), -q[..., 1])
    L = .085 if ESP != "lapin" else .125; o = ell(q, (0, .040*f, .045*f), (.056*f, .052*f, L*f)); o = U(o, ell(q, (0, .045*f, -.022), (.046*f, .05*f, .05*f)), .03)
    for dx in (-.033, 0, .033): o = U(o, ell(q, (dx*f, .026*f, (L+.030-abs(dx)*.5)*f), (.020*f, .024*f, .028*f)), .010)
    return I(o, -q[..., 1], .012)
# ---------------------------------------------------------------- tetes ; repere local centre tete, z vers l'avant
H = {}
def bouche(q, y0, z0, w, open_=.010, courbe=.018, prof=.10):   # fente de la bouche, legerement souriante
    yy = y0+courbe*(q[..., 0]/w)**2*1.; return np.maximum(np.maximum(np.abs(q[..., 1]-yy)-open_*np.clip(1-(q[..., 0]/w)**2, .0, 1)**.5, np.abs(q[..., 0])-w), z0-q[..., 2])
if ESP == "ours":
    OEIL, RO = V(.080, .040, .148), .0265; CR = ((0, .03, -.01), (.205, .180, .185))
    def tete(q):
        s = sym(q); o = ell(q, *CR); o = U(o, ell(s, (.118, -.062, .045), (.098, .090, .100)), .07); o = U(o, ell(q, (0, -.055, .165), (.090, .070, .100)), .055); o = U(o, ell(q, (0, -.105, .120), (.066, .036, .090)), .03); o = U(o, ell(s, (.072, .082, .128), (.052, .024, .042)), .045)
        e = ell(s, (.158, .172, -.03), (.072, .074, .034), rot('z', -.5)); e = S(e, ell(s, (.158, .176, .012), (.046, .048, .030), rot('z', -.5)), .012); o = U(o, e, .022); o = S(o, boule(s, OEIL, RO*1.06), .010)
        o = S(o, np.maximum(np.abs(q[..., 0])-.0022, np.maximum(q[..., 1]+.026, -q[..., 1]-.078))+(q[..., 2] < .15)*1., .006); return S(o, bouche(q, -.084, .115, .062), .006)
    TRUF = lambda q: S(ell(q, (0, -.013, .256), (.038, .027, .024)), boule(sym(q), (.017, -.014, .279), .0075), .006); BOU, MACH = (-.084, .062), (0, -.05, .03)
elif ESP == "chat":
    OEIL, RO = V(.066, .012, .112), .0365; CR = ((0, .02, 0), (.170, .142, .150))
    def tete(q):
        s = sym(q); o = ell(q, *CR); o = U(o, ell(s, (.098, -.048, .030), (.070, .058, .075)), .05); o = U(o, ell(s, (.027, -.054, .134), (.036, .028, .030)), .016); o = U(o, ell(q, (0, -.030, .128), (.024, .032, .034)), .024); o = U(o, ell(q, (0, -.086, .112), (.034, .022, .034)), .02)
        a, b = V(.098, .108, -.01), V(.142, .250, -.028); e = capse(s, a, b, .064, .010, (.25, .0, 1), .42); e = S(e, capse(s, a+V(-.004, .02, .026), b+V(-.004, -.030, .020), .044, .006, (.25, 0, 1), .42), .008); o = U(o, e, .022); o = S(o, boule(s, OEIL, RO*1.04), .008)
        o = S(o, np.maximum(np.abs(q[..., 0])-.0016, np.maximum(q[..., 1]+.036, -q[..., 1]-.070))+(q[..., 2] < .13)*1., .005); return S(o, bouche(s, -.074, .098, .040, .0075, -.012), .005)
    TRUF = lambda q: U(ell(sym(q), (.007, -.024, .164), (.0125, .0080, .009)), ell(q, (0, -.031, .163), (.0055, .0065, .007)), .008); BOU, MACH = (-.074, .040), (0, -.05, .02)
elif ESP == "lapin":
    OEIL, RO = V(.092, .020, .095), .0335; CR = ((0, .02, -.005), (.148, .150, .152))
    def tete(q):
        s = sym(q); o = ell(q, *CR); o = U(o, ell(s, (.074, -.055, .045), (.066, .064, .075)), .05); o = U(o, ell(q, (0, -.028, .118), (.054, .052, .060)), .04); o = U(o, ell(s, (.025, -.052, .146), (.034, .030, .034)), .018); o = U(o, ell(q, (0, -.090, .108), (.034, .024, .040)), .02)
        a, b = V(.056, .125, -.03), V(.112, .455, -.075); m = (a+b)/2+V(.006, .02, .0); e = U(capse(s, a, m, .034, .050, (.45, 0, 1), .36), capse(s, m, b, .050, .020, (.45, 0, 1), .36), .02); g = V(.010, 0, .020); e = S(e, U(capse(s, a+g+V(0, .03, 0), m+g, .018, .032, (.45, 0, 1), .36), capse(s, m+g, b+g-V(.002, .03, 0), .032, .008, (.45, 0, 1), .36), .02), .008); o = U(o, e, .020)
        o = S(o, boule(s, OEIL, RO*1.05), .008); o = S(o, np.maximum(np.abs(q[..., 0])-.0018, np.maximum(q[..., 1]+.036, -q[..., 1]-.074))+(q[..., 2] < .14)*1., .005); return S(o, bouche(s, -.076, .098, .036, .009, -.010), .005)
    TRUF = lambda q: U(ell(sym(q), (.0085, -.022, .180), (.0125, .0085, .009)), ell(q, (0, -.031, .179), (.005, .008, .007)), .008); BOU, MACH = (-.076, .036), (0, -.05, .02)
elif ESP == "cochon":
    OEIL, RO = V(.082, .040, .130), .0245; CR = ((0, .025, -.01), (.185, .175, .165))
    def tete(q):
        s = sym(q); o = ell(q, *CR); o = U(o, ell(s, (.112, -.070, .030), (.092, .092, .095)), .07); o = U(o, ell(q, (0, -.112, .070), (.080, .042, .085)), .04); a = V(0, -.020, .11); b = V(0, -.012, .215); c = capse(q, a, b, .078, .068, (0, 1, 0), .82); o = U(o, I(c, q[..., 2]-.228-.05*(q[..., 1]+.01), .016), .035)
        o = U(o, tore(q, (0, -.013, .222), .052, .0125, 1., rot('x', -.05)), .012); o = U(o, ell(s, (.080, .078, .122), (.048, .018, .035)), .035); o = S(o, ell(s, (.0245, -.010, .236), (.0125, .0175, .022)), .006)
        a, m, b = V(.105, .150, -.01), V(.150, .222, .035), V(.176, .165, .105); e = U(capse(s, a, m, .036, .054, (.55, .5, -.6), .26), capse(s, m, b, .054, .010, (.45, .75, .5), .26), .025); o = U(o, e, .016); o = S(o, boule(s, OEIL, RO*1.05), .009); return S(o, bouche(q, -.106, .07, .066, .009, .022), .006)
    TRUF = None; BOU, MACH = (-.106, .066), (0, -.06, .02)
else:
    OEIL, RO = V(.094, .040, .082), .0290; CR = ((0, .015, -.01), (.142, .150, .142))
    def bec(q, haut):
        y = q[..., 1]+.022+.10*np.clip(q[..., 2]-.10, 0, 1)-.22*np.clip(q[..., 2]-.205, 0, 1); z = q[..., 2]; w = np.interp(z, [.06, .12, .19, .26, .30], [.066, .060, .064, .074, .060]); h = np.interp(z, [.06, .11, .17, .24, .30], [.062, .048, .027, .017, .013]) if haut else np.interp(z, [.06, .12, .22, .29], [.026, .022, .013, .010]); x = q[..., 0]
        ends = np.sqrt(np.maximum((x/.074)**2+((z-.232)/.074)**2, 0)); ends = np.where(z > .232, (ends-1)*.074, -1.); u = (y/h) if haut else (-y/h); c = np.sqrt((x/w)**2+np.maximum(u, 0)**2)-1; d = c*np.minimum(w, h)*.8; lo = -y if haut else y; return np.maximum(np.maximum(d, ends), np.maximum(lo-.002, .04-z))
    def tete(q):
        s = sym(q); o = ell(q, *CR); o = U(o, ell(s, (.062, -.045, .045), (.066, .062, .070)), .05)
        for i, (x, a) in enumerate(((0, .0), (.020, -.5), (-.018, .45))): o = U(o, caps(q, (x*.5, .150, -.02), (x*1.6+.0, .215+.02*(i == 0), -.055-.015*i), .022, .007), .016)
        return S(o, boule(s, OEIL, RO*1.05), .008)
    TRUF = None; BOU, MACH = (-.022, .06), (0, -.02, .03)
TL = {"ours": .19, "chat": .085, "lapin": .09, "cochon": .17, "canard": .085}
bone("machoire", "tete", T+V(*MACH))
for s, n in ((1, "G"), (-1, "D")): bone("oeil"+n, "tete", T+M_(OEIL, s)); bone("paup"+n, "tete", T+M_(OEIL, s)); bone("sous"+n, "tete", T+M_(OEIL, s))
ORE = {"ours": (.15, .13, -.03), "chat": (.10, .11, -.01), "lapin": (.056, .13, -.03), "cochon": (.110, .165, 0), "canard": (.0, .15, -.02)}[ESP]; OREB = {"lapin": (.084, .30, -.05), "cochon": (.150, .222, .035)}.get(ESP)
for s, n in ((1, "G"), (-1, "D")): bone("oreille"+n, "tete", T+M_(V(*ORE), s)); bone("oreilb"+n, "oreille"+n, T+M_(V(*(OREB or ORE))+V(0, .001, 0), s))
def Ftete(p): return U(tete(p-T), cou(p), .05)
# queue
QB = {"ours": [(0, hy+.02, -.235), (0, hy+.030, -.318)], "lapin": [(0, hy+.01, -.135), (0, hy+.020, -.222)], "canard": [(0, hy+.08, -.24), (0, hy+.17, -.35)], "cochon": [(0, hy+.02, -.225), (0, hy+.03, -.31)], "chat": [(0, hy+.01, -.105), (0, hy-.10, -.23), (0, hy-.05, -.38), (0, hy+.13, -.44), (0, hy+.29, -.40)]}[ESP]
for i, p in enumerate(QB[:-1] if len(QB) > 2 else QB[:1]): bone("queue%d" % i, "hanches" if i == 0 else "queue%d" % (i-1), p)
def queue(p):
    if ESP == "ours": return ell(p, QB[1], (.062, .055, .055))
    if ESP == "lapin": return boule(p, QB[1], .058)
    if ESP == "canard":
        o = 9.
        for a in (-.5, -.25, 0, .25, .5): o = U(o, capse(p, (a*.10, hy+.05, -.19), (a*.34, hy+.19-abs(a)*.10, -.36+abs(a)*.05), .040, .018, (0, 1, .7), .45), .012)
        return o
    if ESP == "cochon": th = np.linspace(0, 1, 26); P = [(np.sin(t*11)*.024*min(1, t*4), hy+.02+np.cos(t*11)*.024*min(1, t*4), -.245-t*.085) for t in th]; return np.minimum.reduce([caps(p, P[i], P[i+1], .013-.006*th[i], .013-.006*th[i+1]) for i in range(25)])
    o = 9.; R = [.026, .027, .027, .026, .020]
    P = [V(*x) for x in QB]; C = []
    for i in range(4):
        a, b, c, d = P[max(i-1, 0)], P[i], P[i+1], P[min(i+2, 4)]
        for t in np.linspace(0, 1, 6)[(i > 0):]: C.append((.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3), R[i]+(R[i+1]-R[i])*t))
    return np.minimum.reduce([caps(p, C[i][0], C[i+1][0], C[i][1], C[i+1][1]) for i in range(len(C)-1)])
def corps(p): q = sym(p); o = U(torse(p), bras(q), .05); o = U(o, main(q), .022); o = U(o, jambe(q), .05); return np.minimum(U(o, pied(q), .03), U(Ftete(p), o, .04))
# ---------------------------------------------------------------- vetements : la surface du corps, gonflee, coupee, froissee
def plis(p, k=1.):
    """plis serres aux coudes, a la taille et sous les bras ; tissu presque lisse ailleurs"""
    q = sym(p); u = (q-CO)@((D1+D2)/1.99); co = np.exp(-(u/.075)**2)*lisse(sx*.85, sx*1.15, q[..., 0]); po = np.exp(-(((q-PO)@D2)/.055)**2)*lisse(sx*1.1, sx*1.35, q[..., 0]); ta = np.exp(-((p[..., 1]-(hy+.075))/.075)**2)*lisse(sx*1.35, sx*1.02, q[..., 0]); ai = np.exp(-(ln(q-(EP+V(-.03, -.09, .04)))/.10)**2); ge = np.exp(-((q[..., 1]-GE[1])/.075)**2); ch = np.exp(-((q[..., 1]-CH[1]-.03)/.055)**2)
    w = lambda f, s: 1-np.abs(bruit(p*V(*f)+s))*1.5; d = V(*(D1+D2))/1.99; a = (q@d); lg = np.stack([a*30, (q[..., 2])*10, q[..., 0]*7], -1); dx = lambda x: 1-np.sqrt((bruit(x)*1.5)**2+.05); br = dx(lg+3.1); hz = dx(p*V(7, 27, 7)+5.); dg = dx(np.stack([q[..., 0]*21+q[..., 1]*24, q[..., 1]*6, p[..., 2]*9], -1)+9.)
    return k*(.0080*br*np.maximum(co, po*.8)+.0072*hz*np.maximum(ta, np.maximum(ge*.8, ch))+.0070*dg*ai+.0026*bruit(p*9.))
def haut_corps(p, k=.05): q = sym(p); return U(torse(p), bras(q), k)
rn = {"ours": .185, "chat": .088, "lapin": .088, "cochon": .172, "canard": .090}[ESP]
def vet_haut(p, off, manche, bas, ep=.010, col=.012, nx=1., pl=1., encol=None):
    q = sym(p); d = haut_corps(p, .07)-off; d = d-plis(p, pl); lache = .026*lisse(hy+.24, bas+.03, p[..., 1])*lisse(sx*1.35, sx*1.0, q[..., 0]); d = d-lache
    a, dr = (CO, D1) if manche < 1 else (PO, D2); e = EP+(CO-EP)*manche if manche < 1 else CO+(PO-CO)*(manche-1); pm = (q-e)@dr-3*np.maximum(bras(q)-torse(p)+.012, 0); pb = bas-p[..., 1]; n = rn*nx; pc = -(caps(p, (0, sy-.02, 0), (0, sy+.4, .06), n, n*1.3) if encol is None else encol(p)); bo = np.maximum(np.maximum(pm, pb), pc)
    c = np.maximum(d, -(d+ep)-3*np.maximum(-bo-.045, 0)); c = I(c, pm, .006); c = I(c, pb, .008); return I(c, pc, .008)
BH = hy-.035; 
def bandes(p, off, z, dr, h, serre, n=1):   # bord-cote
    pass
def poignet(p, off, t, larg, serre):
    q = sym(p); e = PO-D2*t; u = (q-e)@D2; r = ln(q-e-u[..., None]*D2); an = np.arctan2((q-e)@zz, (q-e)@q_); d = np.abs(r-(G["br"][1]*.84+off-serre))-.007-.0016*np.cos(an*34); return I(d, np.abs(u)-larg, .006)
def ceinture(p, off, y, larg, serre):
    d = np.abs(haut_corps(p)-off+serre)-.007-.0018*np.cos(np.arctan2(p[..., 0], p[..., 2])*90); return I(np.maximum(d, np.abs(p[..., 0])-sx*1.15), np.abs(p[..., 1]-y)-larg, .006)
def tshirt(p): return vet_haut(p, .017, .72, BH, .008, pl=.75)
def hoodie(p):
    o = vet_haut(p, .030, 1.86, BH+.03, .012, nx=1.10, pl=1.2, encol=lambda p: caps(p, (0, sy+rn*.74, -.012), (0, sy+.5, .06), rn*1.05, rn*1.3)); o = U(o, poignet(p, .026, .020, .026, .008), .010); o = U(o, ceinture(p, .030, BH+.012, .030, .004), .012); e = lisse(.012, 0, np.abs(np.abs(p[..., 0])-.105*sx/.158*.8)); q = sym(p); f = haut_corps(p)-.030-plis(p, 1.2)
    w = sx*.66; y0, y1 = hy+.045, hy+.045+.55*(sy-hy)*.62; m = np.maximum(np.maximum(q[..., 0]-w+.35*np.maximum(p[..., 1]-(y0+y1)/2, 0)*1., y0-p[..., 1]), np.maximum(p[..., 1]-y1, -p[..., 2])); o = U(o, I(np.abs(f-.006)-.007, m, .008), .003)
    c = ell(p, (0, sy+.030, -.05-rn*.55), (rn*1.42, .085+rn*.22, rn*1.05), rot('x', .35)); c = S(c, ell(p, (0, sy+.085+rn*.1, -.030-rn*.35), (rn*1.10, .085+rn*.2, rn*.92), rot('x', .35)), .016); c = c-.006*bruit(p*V(14, 30, 14)); o = U(o, c, .022); t = tore(p, (0, sy+.018, -.01), rn*1.19, .021, .8, rot('x', 1.571-.32)); return U(o, S(t, I(-p[..., 2]*0-1, p[..., 2]*0-1, .1)*0+9, .01), .018)
def veste(p):
    q = sym(p); o = vet_haut(p, .036, 1.84, BH+.05, .014, nx=1.06, pl=1.35); o = S(o, np.maximum(np.abs(p[..., 0])-.0042, -p[..., 2])-.0, .006); o = U(o, poignet(p, .030, .022, .028, .010), .010); o = U(o, ceinture(p, .034, BH+.025, .036, .008), .012)
    co = np.abs(tore(p, (0, sy+.012, -.008), rn*1.12, .0, .34, rot('x', 1.571-.22))-.020)-.007-.0014*np.cos(np.arctan2(p[..., 0], p[..., 2])*70); co = np.maximum(co, -(p[..., 1]-sy+.03)); co = S(co, np.maximum(np.abs(p[..., 0])-.016, -p[..., 2]), .01); return U(o, co, .012)
def chemise(p):
    fb = lambda p: U(caps(p, (0, sy-.02, 0), (0, sy+.4, .06), rn*1.02, rn*1.3), ell(p, (0, sy-.01, G["p"][1]+.02), (rn*.42, rn*.95+.04, .10)), .02); o = vet_haut(p, .024, .90, BH-.015, .008, pl=1.25, encol=fb); q = sym(p); y = p[..., 1]-sy
    c = np.abs(tore(p, (0, sy+.018, -.004), rn*1.13, .0, .5, rot('x', 1.571-.30))-.016)-.0055; c = S(c, np.maximum(np.abs(p[..., 0])-rn*.42, -p[..., 2]), .01); f = haut_corps(p, .07)-.034; r = I(np.abs(f)-.0055, np.maximum(np.maximum(np.abs(q[..., 0]-rn*.62-(-y-.02)*-.30)-rn*.30-.01, y-.03), np.maximum(-y-.115, -p[..., 2]+.02)), .008); return U(U(o, c, .012), r, .008)
def bas_corps(p): q = sym(p); return U(np.where(p[..., 1] < hy+.25, torse(p), 9.), jambe(q), .055)
def pantalon(p, off=.018, bas=None, amp=.012, pl=1.):
    q = sym(p); bas = (CH[1]-.030 if ESP != "canard" else .055) if bas is None else bas; of_ = off-(off-.004)*lisse(hy-.07, hy+.05, p[..., 1]); d = bas_corps(p)-of_-amp*lisse(GE[1]+.05, bas, p[..., 1])-plis(p, pl)*lisse(hy+.04, hy-.05, p[..., 1]); d = S(d, np.maximum(np.abs(p[..., 0])-.0045, p[..., 1]-(hy-.13 if ESP != 'canard' else hy-.09)), .010); bo = np.maximum(bas-p[..., 1], p[..., 1]-(hy+.060)); c = np.maximum(d, -(d+.009)-3*np.maximum(-bo-.04, 0)); c = I(c, bas-p[..., 1], .006); c = I(c, p[..., 1]-(hy+.060), .006); en = np.maximum(np.maximum(np.abs(q[..., 0])-.004, p[..., 1]-(hy-.10)), -.2+0*q[..., 0]); return c
YS = GE[1]+.035
def jean(p):
    o = pantalon(p); q = sym(p); b = (CH[1]-.030 if ESP != "canard" else .055)+.018; r = I(np.abs(bas_corps(p)-.018-.018)-.008, np.maximum(np.abs(p[..., 1]-b)-.022, p[..., 1]-GE[1]), .006); return U(o, S(r, np.abs(p[..., 0])-.0045, .008), .006)
def short(p): return pantalon(p, .026, YS, .016, 1.1)
def basket(p):
    f = G["f"]*1.13; q = sym(p)-V(CH[0], 0, 0); L = .085 if ESP != "lapin" else .118; o = ell(q, (0, .048*f, .048*f), (.056*f, .056*f, (L+.012)*f)); o = U(o, ell(q, (0, .048*f, .105*f*L/.085), (.055*f, .047*f, .048*f)), .02); o = U(o, ell(q, (0, .055*f, -.018), (.049*f, .062*f, .056*f)), .03); t = caps(q, (0, .05*f, -.010), (0, .150*f, -.020), .054*f, .056*f); o = U(o, t, .03); l = caps(q, (0, .080*f, .075*f), (0, .150*f, .022*f), .024*f, .023*f); o = U(o, l, .012)
    o = S(o, caps(q, (0, .125*f, -.014), (0, .26, -.02), .042*f, .046*f), .006); o = I(o, q[..., 1]-.140*f, .008); sm = I(np.minimum(ell(q*V(1, 0, 1), (0, 0, .055*f), (.066*f, .1, (L+.034)*f)), 9.), np.abs(q[..., 1]-.017*f)-.017*f, .008); sm = sm-.0012*(np.abs(q[..., 1]-.022*f) < .003); return U(I(o, -q[..., 1]+.012, .004), sm, .004)
CRM = lambda p: ell(p-T, *CR)
yb = CR[0][1]+CR[1][1]*.44   # ligne du bord des chapeaux
def bord(q, p0=.0): return q[..., 1]-yb-.10*q[..., 2]*-1.*0-.12*(-q[..., 2])*0
def casquette(p, arr=False):
    q = p-T; q = q*V(1, 1, -1) if arr else q; cr = ell(q, *CR) if not arr else ell(p-T, *CR); d = cr-.022-.012*lisse(yb, yb+.1, q[..., 1]); an = np.arctan2(q[..., 0], q[..., 2]); d = d+.0022*np.exp(-(np.abs(((an/(np.pi/3)+.5) % 1)-.5)*np.pi/3*ln(q[..., [0, 2]])/.0035)**2); lig = yb-.17*(q[..., 2]*-1.)*0-q[..., 1]+.10*q[..., 2]*0; c = I(np.maximum(d, -(d+.009)), lig, .004); c = np.minimum(c, boule(q, (0, CR[0][1]+CR[1][1]+.030, CR[0][2]), .012))
    w = CR[1][0]*.80; z0 = CR[0][2]+CR[1][2]*.80; x, y, z = q[..., 0], q[..., 1], q[..., 2]; v = np.abs(y-(yb+.004)+.10*np.maximum(z-z0, 0)+.62*x*x/(w*1.6))-.0052; f = np.maximum(ell(q*V(1, 0, 1), (0, 0, z0), (w, .1, .135+CR[1][2]*.25)), -(cr-.012)); return U(c, I(v, np.maximum(f, z0*.35-z), .006), .006)
def bonnet(p):
    q = p-T; d = ell(q, *CR)-.024-.030*lisse(yb+.05, yb+.20, q[..., 1]); an = np.arctan2(q[..., 0], q[..., 2]); d = d-.0032*np.cos(an*44); b = ell(q, *CR)-.036-.0034*np.cos(an*44); y0 = yb-.012; o = I(np.maximum(d, -(d+.012)), y0-q[..., 1], .006); o = U(o, I(np.abs(b+.004)-.011, np.abs(q[..., 1]-y0-.024)-.027, .012), .006); return U(o, boule(q, (0, CR[0][1]+CR[1][1]+.075, CR[0][2]-.01), .040), .012)
def feutre(p):
    q = p-T; a, b, c = CR[1]; y = q[..., 1]-yb; r = np.sqrt((q[..., 0]/(a*1.02))**2+((q[..., 2]-CR[0][2])/(c*1.04))**2); h = .115+CR[1][1]*.25; pr = np.interp(y, [-.01, .0, h*.7, h], [1.0, 1.0, .90, .74]); m = (r-pr)*c; top = y-h+.030*np.exp(-(q[..., 0]/.034)**2)*lisse(-.12, .10, q[..., 2])*1.+.030*np.exp(-(q[..., 0]/.034)**2)*.6; cr = I(m, top, .022); pin = ell(sym(q), (a*.62, yb+h*.86, c*.80), (.050, .060, .040)); cr = S(cr, pin, .03); cr = np.maximum(np.maximum(cr, -(cr+.010)), -y-.004)
    R = np.sqrt((q[..., 0]/(a*1.55))**2+((q[..., 2]-CR[0][2])/(c*1.62))**2); br = np.abs(y+.0-.10*np.maximum(R-.62, 0)**1.5*(1-1.3*lisse(.2, .9, q[..., 2]/(c*1.6)))-.055*(q[..., 0]/(a*1.5))**2)-.0050; br = I(br, np.maximum((R-1)*c*1.55, -(m+.006)), .005); return U(cr, br, .012)
# ---------------------------------------------------------------- assemblage
P = {}; BN = [b[0] for b in BONES]; BP = V(*[b[2] for b in BONES]).reshape(-1, 3)
def seg(p, a, b): ab = b-a; t = np.clip(((p-a)@ab)/max(ab@ab, 1e-9), 0, 1); return ln(p-a-t[:, None]*ab)
EXT = {"hanches": V(0, hy+.05, 0), "tete": T, "machoire": T+V(0, BOU[0], .15), "mainG": DOIGT, "doigtsG": DOIGT+D2*.05*mm, "pouceG": POUCE+D2*.04*mm, "orteilG": V(CH[0]*1.1, .02, .12*G["f"])}
def poids(v, noms, sg=.045):
    D_ = []
    for n in noms:
        i = BN.index(n); a = BP[i]; g = n[:-1]+"G" if n[-1] == "D" and n[:-1]+"G" in EXT else n; ch = [k for k in range(len(BONES)) if BONES[k][1] == i and BN[k][:4] not in ("pouc", "oeil", "paup", "sous", "mach", "orei")]
        b = (M_(EXT[g], -1) if g != n else EXT[g]) if g in EXT else (BP[ch[0]] if ch else a+V(0, .05, 0)); d = seg(v, a, b)
        if n[-1] in "GD" and n[:-1] in ("bras", "avant", "main", "doigts", "pouce", "cuisse", "tibia", "pied", "orteil"): d = d+np.maximum(0, -(v[:, 0]*(1 if n[-1] == "G" else -1))+.0)*6
        r = {"bras": G["br"][0]*.8, "avan": G["br"][1]*.8, "cuis": G["ja"][0]*.85, "tibi": G["ja"][1]*.8, "hanc": G["b"][1]*.8, "dos": G["v"][1]*.85, "poit": G["p"][1]*.95, "cou": rn*.8, "tete": CR[1][2]}.get(n[:4], .015); D_.append(np.maximum(d-r, 0)+d*.12)
    D_ = np.stack(D_, 1); D_ -= D_.min(1, keepdims=True); W = np.exp(-(D_/sg)**2); return _top(W, [BN.index(n) for n in noms])
def _top(W, idx):
    idx = np.array(idx); o = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, o, 1); b = idx[o]
    if w.shape[1] < 4: w = np.pad(w, ((0, 0), (0, 4-w.shape[1]))); b = np.pad(b, ((0, 0), (0, 4-b.shape[1])))
    return b.astype('u1'), (w/w.sum(1, keepdims=True)).astype('f4')
COUCHES = ["hanches", "dos", "poitrine"]+[k+s for s in "GD" for k in ("bras", "avant", "cuisse", "tibia")]
def poids_peau(v):
    p = v.astype('f4'); f = lambda p: U(U(torse(p), bras(sym(p)), .05), jambe(sym(p)), .05)
    for _ in range(4): p = p-grad(f, p, .004)*f(p)[:, None]*.9
    return poids(p, COUCHES, .045+.22*G["br"][0])
def rigide(v, n): b = np.zeros((len(v), 4), 'u1'); b[:, 0] = BN.index(n); w = np.zeros((len(v), 4), 'f4'); w[:, 0] = 1; return b, w
def poser(nom, v, t, n, a, b=None, mix=0., poil=0., bw=None, occ=None):
    t = np.asarray(t, 'i4'); fn = np.cross(v[t[:, 1]]-v[t[:, 0]], v[t[:, 2]]-v[t[:, 0]]); t = np.where(((fn*n[t].mean(1)).sum(1) < 0)[:, None], t[:, ::-1], t)
    N = len(v); f = lambda x, ty: np.broadcast_to(np.asarray(x, ty), (N,)).copy(); d = dict(v=v.astype('f4'), n=n.astype('f4'), t=np.asarray(t, 'i4'), a=f(a, 'u1'), b=f(a if b is None else b, 'u1'), m=f(mix, 'f4'), l=f(poil, 'f4'), o=f(1. if occ is None else occ, 'f4'), bi=bw[0], bw=bw[1])
    if nom in P:
        q = P[nom]; k = len(q["v"]); d["t"] = d["t"]+k; P[nom] = {x: np.concatenate([q[x], d[x]]) for x in d}
    else: P[nom] = d
def couper(d, garde):   # morceaux d'un meme maillage : bords parfaitement raccord
    g = garde[d["t"]].any(1); t = d["t"][g]; u, i = np.unique(t, return_inverse=True); r = {k: (x[u] if k != "t" else i.reshape(-1, 3)) for k, x in d.items()}; return r
def sphere(c, r, nu=20, nv=12, z=V(0, 0, 1)):
    v, t = [], []
    for j in range(nv+1):
        for i in range(nu): a, b = np.pi*j/nv, 2*np.pi*i/nu; v.append((np.sin(a)*np.cos(b), np.sin(a)*np.sin(b), np.cos(a)))
    for j in range(nv):
        for i in range(nu): k = (i+1) % nu; t += [(j*nu+i, (j+1)*nu+i, (j+1)*nu+k), (j*nu+i, (j+1)*nu+k, j*nu+k)]
    n = V(*v).reshape(-1, 3); return n*V(*np.broadcast_to(r, 3))+V(*c), np.array(t), n
def tubev(pts, r, k=8, ferme=False):
    X = V(*pts).reshape(-1, 3); N = len(X); v, n, t = [], [], []; up = None; r = np.broadcast_to(r, N)
    for i in range(N):
        d = X[(i+1) % N if ferme else min(i+1, N-1)]-X[(i-1) % N if ferme else max(i-1, 0)]; d = d/ln(d); up = np.cross(d, V(.3, .9, .2)) if up is None else up-d*(up@d); up = up/ln(up); w = np.cross(d, up)
        for j in range(k): a = 2*np.pi*j/k; q = up*np.cos(a)+w*np.sin(a); v.append(X[i]+q*r[i]); n.append(q)
    for i in range(N if ferme else N-1):
        for j in range(k): a, b, c, d = i*k+j, i*k+(j+1) % k, ((i+1) % N)*k+(j+1) % k, ((i+1) % N)*k+j; t += [(a, b, c), (a, c, d)]
    return V(*v).reshape(-1, 3), np.array(t), V(*n).reshape(-1, 3)
tout = lambda p: corps(p)
# --- tete
R = .55 if ESP == "lapin" else .34; hv, ht, hn = mailler(Ftete, (-R*.8, sy-.09, -.32), (R*.8, ty+(.56 if ESP == "lapin" else .34), .34), .0042/Q**.3, 15000*Q); q = hv-T; sq = sym(q); x, y, z = sq.T
o = ao(Ftete, hv, hn); do = ln(sq-OEIL)-RO; yb_ = BOU[0]+(.018*(x/BOU[1])**2 if ESP in ("ours",) else .022*(x/BOU[1])**2 if ESP == "cochon" else -.011*(x/BOU[1])**2); a = np.full(len(hv), 0); b = np.full(len(hv), 1); m = np.zeros(len(hv)); L0 = G["poil"]
fl = np.full(len(hv), L0*.62); fl = fl*(.55+.45*lisse(.0, .10, -z+.10)); jo = np.exp(-(ln(sq-V(CR[1][0]*.82, -.075, .01))/.075)**2); fl = fl+L0*.75*jo; fl = np.where(q[:, 1] < -.13, L0*1.05, fl); fl = fl*lisse(.0015, .020, do)
if ESP == "ours": mz = lisse(.115, .075, ln((sq-V(0, -.060, .175))*V(1, 1.15, .9))); m = mz; ore = lisse(.052, .036, ln(sq-V(.158, .176, .0)))*(hn[:, 2] > .35); m = np.maximum(m, ore*.8); fl = fl*(1-.72*mz)*(1-.5*ore)
if ESP == "chat":
    mz = np.maximum(lisse(.060, .036, ln((sq-V(.022, -.062, .135))*V(1, 1, .8))), lisse(-.080, -.105, q[:, 1])*lisse(-.02, .06, q[:, 2])); ray = lisse(.35, .75, np.sin(x*62+3.0*np.sin(y*22)+1.2))*lisse(.055, .10, y)*(z > -.02)+lisse(.3, .7, np.sin((y*1.0-x*.5)*88+1.))*lisse(.095, .125, x)*(y < .05)*(y > -.09)+lisse(.2, .7, np.sin(z*60))*(z < .0)*lisse(-.02, .05, y); b = np.where(mz > .02, 1, 2); m = np.where(mz > .02, mz, np.clip(ray, 0, 1)*.85); ore = lisse(.62, .80, hn[:, 2])*(y > .125)*(x > .06); a = np.where(ore > .3, 3, a); m = np.where(ore > .3, 0, m); fl = fl*(1-.6*mz)*(1-.75*ore)*(1-.35*(y > .13))
if ESP == "lapin": mz = np.maximum(lisse(.066, .040, ln((sq-V(.018, -.056, .140))*V(1, 1, .8))), lisse(-.085, -.11, q[:, 1])*lisse(-.04, .05, q[:, 2])); mz = np.maximum(mz, lisse(RO*1.0, 0, do)*.9); m = mz; ore = lisse(.45, .75, hn[:, 2]-.25*hn[:, 0]*np.sign(q[:, 0])*0)*(y > .165); a = np.where(ore > .35, 3, a); m = np.where(ore > .35, 0., m); fl = fl*(1-.55*mz)*(1-.8*ore)*(1-.45*(y > .16))
if ESP == "cochon": gr = lisse(.176, .206, z)*(y < .07); a = np.where(gr > .5, 4, 0); ta = lisse(.42, .62, bruit(hv*V(7, 7, 7)+3.)); m = np.where(gr > .5, 0, ta); fl = fl*(1-gr)
if ESP == "canard": m = lisse(-.115, -.150, q[:, 1]+.01*np.sin(np.arctan2(q[:, 0], q[:, 2])*7)); fl = np.where(q[:, 1] < -.10, L0*1.2, fl)
inb = (np.abs(q[:, 1]-yb_) < .016) & (x < BOU[1]*1.02) & (hn[:, 2] < .45) & (q[:, 2] > .06) & (o < .62) & (ESP != "canard"); a = np.where(inb, 8, a); m = np.where(inb, 0, m); fl = np.where(inb, 0, fl*(1 if ESP == "canard" else lisse(.006, .020, np.abs(q[:, 1]-yb_)+np.maximum(x-BOU[1], 0)+(q[:, 2] < .08)*.05)))
bw = poids(hv, ["poitrine", "cou", "tete"], .05); W = np.zeros((len(hv), len(BONES)), 'f4'); np.put_along_axis(W, bw[0].astype(int), bw[1], 1); W[:, BN.index("tete")] += W[:, BN.index("poitrine")]*(q[:, 1] > -.13); W[:, BN.index("poitrine")] *= (q[:, 1] <= -.13); tt = lisse(-.24, -.10, q[:, 1]); W[:, BN.index("tete")] = np.maximum(W[:, BN.index("tete")], tt); W *= np.where(np.arange(len(BONES))[None] == BN.index("tete"), 1, 1-tt[:, None])
if ESP != "canard": j = lisse(.006, -.004, q[:, 1]-yb_)*lisse(-.17, -.125, q[:, 1])*lisse(-.02, .06, q[:, 2])*lisse(BOU[1]*2.1, BOU[1]*.95, x)*(1.); W[:, BN.index("machoire")] = j*W.sum(1)*1.; W[:, BN.index("tete")] *= (1-j)
for s, n in ((1, "G"), (-1, "D")):
    cote = q[:, 0]*s > (.0 if ESP != "canard" else -1); e = V(*ORE); k = lisse(.0, .055, (sq-e)@(V(*(OREB or (ORE[0]*1.1, ORE[1]+.1, ORE[2])))-e)/ln(V(*(OREB or (ORE[0]*1.1, ORE[1]+.1, ORE[2])))-e))*cote*(sq[:, 1] > ORE[1]-.02)
    if ESP == "canard": k = k*(s > 0)
    k2 = lisse(-.03, .06, (sq-V(*OREB))@V(0, 1, 0) if ESP == "lapin" else (sq-V(*OREB))@V(.2, -.4, .9))*k if OREB else 0*k; T_ = W.sum(1); W *= (1-k)[:, None]; W[:, BN.index("oreille"+n)] += (k-k2)*T_; W[:, BN.index("oreilb"+n)] += k2*T_
bw = _top(W, range(len(BONES))); poser("tete", hv, ht, hn, a, b, m, fl, bw, o)
if TRUF: v, t, n = mailler(lambda p: TRUF(p-T), T+V(-.06, -.07, .12), T+V(.06, .04, .31), .0022, 700); poser("tete", v, t, n, 4, bw=rigide(v, "tete"), occ=ao(lambda p: np.minimum(TRUF(p-T), Ftete(p)), v, n, (.006, .015)))
if ESP == "canard":
    for h, bn in ((True, "tete"), (False, "machoire")): v, t, n = mailler(lambda p: bec(p-T, h), T+V(-.10, -.10, .05), T+V(.10, .08, .34), .0032, 1700); u = v-T; poser("tete", v, t, n, 4, 8, lisse(.004, -.002, u[:, 1]+.022+.10*(u[:, 2]-.1)-.004)*(n[:, 1] < -.5 if h else n[:, 1] > .5), bw=rigide(v, bn), occ=ao(lambda p: np.minimum(np.minimum(bec(p-T, True), bec(p-T, False)), Ftete(p)), v, n, (.006, .015, .03)))
else:
    v, t, n = sphere(T+V(0, BOU[0]-.012, .118 if ESP != "ours" else .165), (BOU[1]*.55, .009, .045), 14, 8); poser("tete", v, t, n, 9, bw=rigide(v, "machoire"), occ=.6)
    dents = {"lapin": [(.0095, -.010, .157, .0088, .0185, .004), (-.0095, -.010, .157, .0088, .0185, .004)], "chat": [(.017, -.004, .140, .0035, .010, .0035), (-.017, -.004, .140, .0035, .010, .0035)], "ours": [(.032, -.004, .205, .006, .014, .006), (-.032, -.004, .205, .006, .014, .006)], "cochon": [(.046, .012, .150, .008, .020, .008), (-.046, .012, .150, .008, .020, .008)]}[ESP]
    for dx, dy, dz, ra, rb, rc in dents: v, t, n = sphere(T+V(dx, BOU[0]+dy, dz), (ra, rb, rc), 10, 8); poser("tete", v, t, n, 10, bw=rigide(v, "tete" if ESP != "cochon" else "machoire"), occ=.85)
# yeux : globe, puis paupieres qui tournent autour
for s, n_ in ((1, "G"), (-1, "D")):
    c = T+M_(OEIL, s); v, t, n = sphere(c, RO, 26, 18); d = V(.10*s if ESP != "lapin" else .5*s, .0, 1.); d = d/ln(d) if ESP != "canard" else V(.55*s, 0, .84); an = np.arccos(np.clip(n@d, -1, 1)); poser("yeux", v, t, n, 6, 5, an/np.pi, (n@np.cross(V(0, 1, 0), d))*.02, bw=rigide(v, "oeil"+n_), occ=.35+.65*lisse(-.2, .75, n@(d+V(0, -.12, 0))))
    Rm = np.stack([np.cross(V(0, 1, 0), d)/ln(np.cross(V(0, 1, 0), d)), np.cross(d, np.cross(V(0, 1, 0), d)/ln(np.cross(V(0, 1, 0), d))), d], 1); H.setdefault("regard", {})[n_] = [float(k) for k in d]
    for haut, bn, a0, a1 in ((1, "paup", 0., 1.55), (-1, "sous", 0., 1.5)):
        nu, nv = 18, 8; vv = []; tt_ = []
        for j in range(nv+1):
            for i in range(nu+1):
                th = np.pi*i/nu; ph = a0+(a1-a0)*j/nv; u = V(np.cos(th), 0, 0)+np.sin(th)*V(0, np.sin(ph)*haut, np.cos(ph)); vv.append(u)
        for j in range(nv):
            for i in range(nu): A_, B_ = j*(nu+1)+i, (j+1)*(nu+1)+i; tt_ += [(A_, A_+1, B_+1), (A_, B_+1, B_)] if haut > 0 else [(A_, B_+1, A_+1), (A_, B_, B_+1)]
        u = V(*vv).reshape(-1, 3); ep = 1.055+.03*np.exp(-((np.arange(nv+1).repeat(nu+1))/1.2)**2); v = (u*ep[:, None]*RO)@Rm.T+c; n = u@Rm.T; li = np.arange(nv+1).repeat(nu+1); cil = (li <= 0) & (haut > 0); poser("paupieres", v, np.array(tt_), n, np.where(cil, 27, 3 if ESP in ("cochon",) else 0), bw=rigide(v, bn+n_), occ=.8)
# --- corps : un seul maillage, decoupe ensuite selon les habits
lo, hi = (-PO[0]-.22, -.01, -.42), (PO[0]+.22, sy+.02, .34); Fc = lambda p: U(U(U(torse(p), bras(sym(p)), .05), main(sym(p)), .022), U(jambe(sym(p)), pied(sym(p)), .03), .05); cv, ct, cn = mailler(Fc, lo, hi, .0062/Q**.3, 26000*Q); q = sym(cv); oc = ao(tout, cv, cn, (.01, .03, .07))
u1, u2 = (q-EP)@D1/G["L"][0], (q-CO)@D2/G["L"][1]; surbras = (np.minimum(bras(q), main(q)) < torse(cv)-.004) & (u1 > .45); surmain = (u2 > .9) & (q[:, 0] > PO[0]*.8); jam = q[:, 1] < hy-.02; pi = (q[:, 1] < (CH[1]+.03 if ESP != "canard" else .075)) & jam
NB = ["hanches", "dos", "poitrine"]+[k+s for s in "GD" for k in ("bras", "avant", "main", "doigts", "pouce", "cuisse", "tibia", "pied", "orteil")]; bw = poids(cv, NB, .045+.22*G["br"][0])
dg = lisse(.0, .5, ((q-PO)@D2)/(.05*mm)); fl = np.full(len(cv), L0); fl = fl*(1-.72*np.where(surbras, dg, 0)); pau = np.where(surmain, lisse(.35, .75, (cn*V(1, 1, 1)*np.stack([np.sign(cv[:, 0]), np.ones(len(cv)), np.ones(len(cv))], 1))@q_), 0); fl = fl*(1-pau); fl = np.where(pi, L0*.35*(cn[:, 1] > -.3), fl); a = np.zeros(len(cv)); b = np.ones(len(cv)); m = np.zeros(len(cv))
if ESP == "chat": b[:] = 2; m = lisse(.3, .7, np.sin(((q-EP)@D1)*70))*surbras*.8*(u2 < .8)+np.where(jam, lisse(.3, .7, np.sin(q[:, 1]*75)), 0)*.8; b = np.where((u2 > .85) & surbras | pi, 1, b); m = np.where((u2 > .85) & surbras, lisse(.85, 1.05, u2), np.where(pi, .9, m))
if ESP == "cochon": m = lisse(.42, .62, bruit(cv*V(7, 7, 7)+3.)); fl[:] = np.where(pi | surmain, 0, L0)
if ESP == "ours": m = np.zeros(len(cv))
a = np.where(pau > .5, 3, a); m = np.where(pau > .5, 0, m)
if ESP == "canard": pat = q[:, 1] < hy-.10; a = np.where(pat, 4, a); m = np.where(pat, 0, m); fl = np.where(pat, 0, fl)
poser("corps", cv, ct, cn, a, b, m, fl, bw, oc); C = P.pop("corps"); P["mains"] = couper(C, surbras & (u2 > .55)); P["avantbras"] = couper(C, surbras & (u2 <= .62) & (u1 > .60)); P["mollets"] = couper(C, jam & (q[:, 1] < YS+.05) & ~pi); P["pieds"] = couper(C, pi)
v, t, n = mailler(queue, (-.2, hy-.2, -.56), (.2, hy+.40, -.05), .0042, {"chat": 1800, "canard": 1700}.get(ESP, 900)); nq = [b[0] for b in BONES if b[0].startswith("queue")]; m = lisse(.3, .7, np.sin((v[:, 1]-v[:, 2]*1.2)*60)) if ESP == "chat" else np.ones(len(v))*(ESP in ("lapin",)); poser("queue", v, t, n, 3 if ESP == "cochon" else 0, 2 if ESP == "chat" else 1, m, {"ours": .03, "chat": .022, "lapin": .034, "cochon": 0, "canard": .008}[ESP], poids(v, nq, .04) if len(nq) > 1 else rigide(v, nq[0]), ao(lambda p: np.minimum(queue(p), torse(p)-.02), v, n))
# --- habits
def habit(nom, f, lo, hi, tris, slots, noms, h=.0055, vis=None, rig=None, sg=.05, dist=(.012, .03, .06)):
    v, t, n = mailler(f, lo, hi, h/Q**.3, tris*Q*1.5); ng = ao(lambda p: np.minimum(f(p), tout(p)+.004), v, n, dist)
    if vis is not None:   # l'envers du tissu, invisible, est retire
        k = vis(v, n); g = k[t].any(1); t = t[g]; u, i = np.unique(t, return_inverse=True); v, n, ng, t = v[u], n[u], ng[u], i.reshape(-1, 3)
    if len(t) > tris*Q*1.02: pass
    zones = slots if isinstance(slots, list) else [(None, slots, slots, None)]; c = v[t].mean(1); reste = np.ones(len(t), bool)
    for ou, a, b, champ in zones:
        k = reste if ou is None else reste & ou(c); reste = reste & ~k
        if not k.any(): continue
        u, i = np.unique(t[k], return_inverse=True); w = v[u]; poser(nom, w, i.reshape(-1, 3), n[u], a, b, 0. if champ is None else np.clip(.5+champ(w)/.05, 0, 1), bw=rigide(w, rig) if rig else poids_peau(w) if noms in (HB, JB) else poids(w, noms, sg), occ=ng[u])
HB = ["hanches", "dos", "poitrine"]+[k+s for s in "GD" for k in ("bras", "avant")]; JB = ["hanches", "dos"]+[k+s for s in "GD" for k in ("cuisse", "tibia")]; bb = ((-PO[0]-.1, BH-.06, -.46), (PO[0]+.1, sy+.20, .42))
end_ = lambda f: (lambda v, n: (n*grad(f, v, .004)).sum(1) > -.35); ENDH, ENDB = end_(lambda p: haut_corps(p, .07)), end_(bas_corps); ouv_h = lambda v: (np.abs(v[:, 1]-BH) < .05) | (ln(v-V(0, sy, 0)) < rn*1.9) | (((sym(v)-PO)@D2) > -.10); 
MANCH = lambda v: (((sym(v)-CO)@D2) > .01) & (bras(sym(v)) < torse(v)-.004)
habit("h_tshirt", tshirt, *bb, 6500, [(None, 12, 14, lambda v: rn*1.20-ln((v-V(0, sy+.015, 0))*V(1, 1.2, 1)))], HB, vis=lambda v, n: ENDH(v, n) | ouv_h(v) | (np.abs((sym(v)-EP)@D1-G["L"][0]*.72) < .05))
habit("h_hoodie", hoodie, *bb, 9500, [(MANCH, 12, 14, lambda v: ((sym(v)-PO+D2*.02)@D2)+.028), (None, 12, 14, lambda v: .031-np.abs(v[:, 1]-BH-.012))], HB, vis=lambda v, n: ENDH(v, n) | ouv_h(v))
habit("h_veste", veste, *bb, 9500, [(MANCH, 13, 14, lambda v: ((sym(v)-PO+D2*.022)@D2)+.030), (lambda v: v[:, 1] < BH+.10, 12, 14, lambda v: .037-np.abs(v[:, 1]-BH-.025)), (lambda v: ln(v[:, [0, 2]]) < rn*1.34, 12, 14, lambda v: rn*1.25-ln((v-V(0, sy+.02, 0))*V(1, .8, 1))), (None, 12, 13, lambda v: ((sym(v)-EP)@V(.93, .36, 0))+.022)], HB, vis=lambda v, n: ENDH(v, n) | ouv_h(v))
habit("h_chemise", chemise, *bb, 8000, 12, HB, vis=lambda v, n: ENDH(v, n) | ouv_h(v) | (np.abs((sym(v)-EP)@D1-G["L"][0]*.9) < .05))
zf = lambda y, off, x=0.: (lambda z: z)(np.interp(0, *(lambda zs: (haut_corps(np.stack([np.full_like(zs, x), np.full_like(zs, y), zs], 1), .07)-off, zs))(np.linspace(0, .5, 160).astype('f4'))))
ys = np.linspace(sy-.055, BH+.0, 16); v, t, n = tubev([(0, y, zf(y, .034)) for y in ys], .0042, 6); poser("h_veste", v, t, n, 17, bw=poids_peau(v), occ=.9); v, t, n = sphere((0, ys[0]-.012, zf(ys[0]-.012, .040)), (.006, .015, .005), 10, 8); poser("h_veste", v, t, n, 17, bw=poids_peau(v), occ=1.)
for y in np.linspace(sy-.13, BH+.06, 5): v, t, n = sphere((0.004, y, zf(y, .030)), (.0065, .0065, .003), 10, 6); poser("h_chemise", v, t, n, 5, bw=poids_peau(v), occ=1.)
for s in (1, -1):
    x = rn*.34; pts = [(s*x, sy-.012-i*.013, zf(sy-.012-i*.013, .040+.002*i, x)+.004) for i in range(9)]; v, t, n = tubev(pts, .0042, 7); poser("h_hoodie", v, t, n, 5, bw=poids_peau(v), occ=.95)
bj = ((-GE[0]-G["ja"][0]-.12, .0, -.40), (GE[0]+G["ja"][0]+.12, hy+.14, .40)); visb = lambda off, b: (lambda v, n: ENDB(v, n) | (np.abs(v[:, 1]-b) < .05) | (v[:, 1] > hy+.03))
habit("b_jean", jean, *bj, 5200, [(None, 15, 16, lambda v: (CH[1]-.030 if ESP != "canard" else .055)+.040-v[:, 1])], JB, vis=visb(.018, CH[1]-.03 if ESP != "canard" else .055)); habit("b_short", short, *bj, 4200, 15, JB, vis=visb(.026, YS))
if ESP != "canard":
    f = G["f"]*1.13; habit("chaussures", basket, (-CH[0]-.12*f, -.004, -.12*f), (CH[0]+.12*f, .16*f, .24*f), 4200, [(None, 18, 19, lambda v: .0355*f-v[:, 1])], ["piedG", "piedD", "orteilG", "orteilD", "tibiaG", "tibiaD"], .0040, sg=.03)
    for s in (1, -1):
        for i in range(4): yy, z = (.078+i*.017)*f, (.098-i*.0165)*f; v, t, n = tubev([((CH[0]+dx*f)*s, yy+(.007-abs(dx)*.32*.6)*f, z+(.0165-abs(dx)*.55*.55)*f) for dx in (-.034, -.018, 0, .018, .034)], .0036*f, 6); poser("chaussures", v, t, n, 20, bw=rigide(v, "pied"+"GD"[s < 0]), occ=.95)
# --- accessoires, tailles sur la tete de chaque animal
bh = (T+V(-.40, -.02, -.42), T+V(.40, .46, .46))
habit("c_casquette", casquette, *bh, 2600, [(None, 21, 22, lambda v: ln((v-T-V(0, 0, CR[0][2]))[:, [0, 2]]/V(CR[1][0], CR[1][2]))*.15-.15-.027)], None, .0045, rig="tete"); habit("c_envers", lambda p: casquette(p, True), *bh, 2600, [(None, 21, 22, lambda v: ln((v-T-V(0, 0, CR[0][2]))[:, [0, 2]]/V(CR[1][0], CR[1][2]))*.15-.15-.027)], None, .0045, rig="tete")
habit("c_bonnet", bonnet, *bh, 4200, [(None, 21, 22, lambda v: .046-ln(v-T-V(0, CR[0][1]+CR[1][1]+.075, CR[0][2]-.01)))], None, .0045, rig="tete"); habit("c_feutre", feutre, *bh, 7000, [(lambda v: ln((v-T-V(0, 0, CR[0][2]))[:, [0, 2]]/V(CR[1][0], CR[1][2])) > 1.09, 21, 21, None), (None, 21, 22, lambda v: .017-np.abs((v-T)[:, 1]-yb-.024))], None, .0045, rig="tete")
def lunettes(nom, r, ep, form, plein):
    c = OEIL.copy(); cx = max(c[0], r*1.06+.006); zf_ = OEIL[2]+RO*1.12+.006
    for s in (1, -1):
        P_ = [];
        for i in range(30): th = 2*np.pi*i/30; w = form(th); P_.append(T+V(s*(cx+np.cos(th)*r*w), c[1]+np.sin(th)*r*w*(.86 if plein else 1)-(.004 if plein else 0), zf_-.35*max(cx+np.cos(th)*r*w-.05, 0)*(.6 if ESP not in ("lapin", "canard") else 1.1)))
        v, t, n = tubev(P_, ep, 7, True); poser(nom, v, t, n, 23, bw=rigide(v, "tete")); cc = np.mean(P_, 0); v = np.concatenate([V(*P_).reshape(-1, 3), (cc+V(0, 0, .005))[None]]); t = [(i, (i+1) % 30, 30) if s > 0 else ((i+1) % 30, i, 30) for i in range(30)]; n = np.tile(V(s*.12, 0, 1), (31, 1)); n[:30] += (v[:30]-cc)*6; poser(nom, v, np.array(t), n/ln(n)[:, None], 24, bw=rigide(v, "tete"))
        e = P_[0]; w = CR[1][0]*1.06+.008; pts = [e, T+V(s*w, c[1]+.004, .05), T+V(s*w, c[1]+.002, -.03), T+V(s*w*.96, c[1]-.03, -.075)]; pts[1][2] = max(pts[1][2], .02); v, t, n = tubev(pts, ep*1.1, 6); poser(nom, v, t, n, 23, bw=rigide(v, "tete"))
    a = V(cx-r*.98, c[1]+.004, zf_); zn = max(zf_, np.interp(0, *(lambda zs: (tete(np.stack([zs*0, zs*0+c[1]+.008, zs], 1)), zs))(np.linspace(0, .4, 200).astype('f4')))+.006); v, t, n = tubev([T+a, T+V(a[0]*.5, c[1]+.011, (zf_+zn)/2+.002), T+V(0, c[1]+.013, zn), T+V(-a[0]*.5, c[1]+.011, (zf_+zn)/2+.002), T+a*V(-1, 1, 1)], ep*1.15, 7); poser(nom, v, t, n, 23, bw=rigide(v, "tete"))
rl = max(RO*1.32, .040); lunettes("l_rondes", rl, .0026, lambda a: 1., False); lunettes("l_soleil", rl*1.12, .0046, lambda a: 1/(np.abs(np.cos(a))**3.2+np.abs(np.sin(a))**3.2)**(1/3.2), True)
# moustache en guidon, collee sur le museau
def zm(x, y):   # derniere surface rencontree en venant de l'avant
    zs = np.linspace(0, .5, 420).astype('f4'); q = np.stack([zs*0+x, zs*0+y, zs], 1); f = tete(q); f = np.minimum(f, bec(q, True)) if ESP == "canard" else f; i = np.where(f < 0)[0]; return float(zs[i[-1]]) if len(i) else .1
ym = {"ours": -.050, "chat": -.044, "lapin": -.044, "cochon": -.078, "canard": .012}[ESP]; wm = {"ours": .090, "chat": .070, "lapin": .068, "cochon": .092, "canard": .080}[ESP]
for s in (1, -1): X = np.linspace(.002, 1, 12); pts = [T+V(s*u*wm, ym-.012*np.sin(u*np.pi)+.020*max(0, u-.6)/.4, zm(min(u*wm, wm*.62), ym)+.006-.030*max(0, u-.62)) for u in X]; v, t, n = tubev(pts, .0135*np.sin(np.clip(1-X*.96, 0, 1)*np.pi*.5)**.8*(wm/.08)+.0012, 9); poser("m_guidon", v, t, n, 26, poil=.008, bw=rigide(v, "tete"), occ=.95)
# chaine posee sur le vetement
pts = []
for i in range(56):
    a = 2*np.pi*i/56; d = V(np.sin(a), 0, np.cos(a)); y = sy+.030-.150*max(0, np.cos(a))**1.6*(sx/.158)**.4; rr = np.linspace(0, .5, 220).astype('f4'); f_ = haut_corps(rr[:, None]*d+V(0, y, 0), .07); r_ = max(np.interp(.045, f_, rr) if f_[0] < .045 else 0, rn*1.10); lim = rn*1.42/max(abs(np.sin(a)), .05); r_ = min(r_, lim); c = V(0, y, 0)+d*r_; yy = np.linspace(0, .3, 200).astype('f4'); f2 = haut_corps(c+yy[:, None]*V(0, 1, 0), .07); k = np.argmax(f2 > .044); pts.append(c+V(0, yy[k], 0))
v, t, n = tubev(pts, .0062*(sx/.158)**.4, 8, True); poser("a_chaine", v, t, n, 25, bw=poids(v, ["poitrine", "cou"], .05)); v, t, n = sphere(pts[0]+V(0, -.022, .004), (.019, .019, .005), 18, 10); poser("a_chaine", v, t, n, 25, bw=poids(v, ["poitrine"], .05))
if ESP in ("chat", "lapin"):   # moustaches de l'animal
    for s in (1, -1):
        for i in range(3): p0 = T+V(s*.045, -.050-.010*i, .148); v, t, n = tubev([p0+V(s*u*.125, .018*u*(1-i)-.018*u*u, -.045*u) for u in np.linspace(0, 1, 6)], .0011*(1-np.linspace(0, .8, 6)), 4); poser("tete", v, t, n, 5, bw=rigide(v, "tete"))
# ---------------------------------------------------------------- fourrure : un maillage leger, que le jeu empile en couches
from scipy.spatial import cKDTree
for k, nt in (("tete", 3600), ("mains", 900), ("avantbras", 900), ("mollets", 800), ("queue", 700), ("m_guidon", 400)):
    d = P[k]; g = (d["l"][d["t"]].max(1) > .0018)
    if g.sum() < 20: continue
    t = d["t"][g]; u, i = np.unique(t, return_inverse=True); v0, t0_ = d["v"][u], i.reshape(-1, 3).astype('i4'); v, t = (fs.simplify(v0.astype('f4'), t0_, target_count=nt, agg=4) if len(t0_) > nt else (v0, t0_)); _, j = cKDTree(v0).query(v); j = u[j]; P["f_"+k] = dict(v=v.astype('f4'), n=d["n"][j], t=np.asarray(t, 'i4'), a=d["a"][j], b=d["b"][j], m=d["m"][j], l=d["l"][j], o=d["o"][j], bi=d["bi"][j], bw=d["bw"][j])
# ---------------------------------------------------------------- ecriture
H.update(espece=ESP, os=[[b[0], b[1], [float(k) for k in b[2]]] for b in BONES], tete=[float(k) for k in T], mesures={k: (list(x) if isinstance(x, tuple) else x) for k, x in G.items()}, oeil=[float(k) for k in OEIL]+[RO], bouche=[0., float(BOU[0]), float(zm(0, BOU[0]+.012))], d1=[float(k) for k in D1], d2=[float(k) for k in D2], q=[float(k) for k in q_], z=[float(k) for k in zz], mainc=[float(k) for k in PO+D2*.06*mm], crane=[list(map(float, CR[0])), list(map(float, CR[1]))], pieces={}); blob = b''; tot = 0
for k, d in P.items():
    N, I_ = len(d["v"]), d["t"].size; t = d["t"][:, [0, 2, 1]].astype('<i4'); w = np.round(d["bw"]*255).astype(int); w[:, 0] += 255-w.sum(1); c = np.stack([d["a"], d["b"], np.round(d["m"]*255), np.round(d["o"]*255)], 1).astype('u1'); H["pieces"][k] = [len(blob), N, I_]
    blob += d["v"].astype('<f4').tobytes()+d["n"].astype('<f4').tobytes()+c.tobytes()+d["l"].astype('<f4').tobytes()+d["bi"].astype('u1').tobytes()+w.astype('u1').tobytes()+t.tobytes(); tot += len(t)
h = json.dumps(H).encode(); h += b' '*(-len(h) % 4); open(f"{OUT}/{ESP}.bin", "wb").write(struct.pack("<i", len(h))+h+blob); np.savez(f"{OUT}/{ESP}.npz", **{f"{k}/{x}": y for k, d in P.items() for x, y in d.items()}); print(ESP, {k: len(d["t"]) for k, d in P.items()}, tot, "tris", round(time.time()-t0), "s")
