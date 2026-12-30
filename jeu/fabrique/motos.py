"""Les deux-roues : scooter, sportive, chopper, et le side-car. python -I motos.py SORTIE nom..."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from engins import *
def aile(z0, y0, a0, a1, w, r0, m, b, dec=None, bomb=.03):   # garde-boue : un arc de tole bombee
    a = np.linspace(a0, a1, 22); x = np.linspace(-1, 1, 9); v = np.array([(w*k, y0+(r0-bomb*k*k)*np.sin(q), z0+(r0-bomb*k*k)*np.cos(q)) for q in a for k in x]); n = np.array([(k*.75, np.sin(q), np.cos(q)) for q in a for k in x]); n /= np.linalg.norm(n, axis=1)[:, None]; t = [(i*9+j, i*9+j+1, (i+1)*9+j+1) for i in range(21) for j in range(8)]+[(i*9+j, (i+1)*9+j+1, (i+1)*9+j) for i in range(21) for j in range(8)]; v2 = v-n*.006; v, t, n = orienter(np.concatenate([v, v2]), np.concatenate([np.array(t), np.array(t)+len(v)]), np.concatenate([n, -n])); b.plus(v-(0 if dec is None else dec), t, n, m)
def cligno(b, p): rond(b, [(.0005, .03), (.022, .02), (.026, 0), (.018, -.02), (.0005, -.026)], 16, 'z', p, FEUO)
def optique(g, c, R, coque_=PEINTURE, prof=.13): k = R/.092; rond(g, [(.0005, -prof), (.05*k, -prof*.92), (.082*k, -prof*.54), (.092*k, 0), (.094*k, .02), (.088*k, .032), (.080*k, .028)], 34, 'z', c, coque_); rond(g, [(.094*k, .014), (.098*k, .024), (.092*k, .036), (.080*k, .030)], 34, 'z', c, CHROME); rond(g, [(.081*k, .028), (.07*k, .045), (.04*k, .056), (.0005, .06)], 34, 'z', c, OPT)
def retro(g, s, a, m, c, R=.046): g.plus(*tuyau([a, m, c], .006, 7), CHROME); rond(g, [(.0005, .015), (R*.65, .012), (R, 0), (R-.001, -.008), (.0005, -.010)], 22, 'z', c, CHROME)
def ressort(b, a, c, r=.034, m=CHROME, tours=9, fil=.0065): a, c = np.array(a), np.array(c); b.plus(*tuyau([a, c], .013, 8), CHROME); b.plus(*tuyau([a+(c-a)*u+r*np.array((np.cos(w), 0, np.sin(w))) for u, w in zip(np.linspace(.22, .92, tours*10), np.linspace(0, tours*2*P, tours*10))], fil, 6), m)
def selle(b, f, lo, hi, m, pas=.075, y=.74, tris=6000): fr = lambda p: f(p)+.005*np.exp(-((((p[..., 2]/pas) % 1)-.5)/.13)**2)*(p[..., 1] > y); v, t, n = sculpte(fr, lo, hi, .0095, tris); b.plus(v, t, n, m, np.clip(ao(f, v, n), .45, 1))
def bloc(b, f, lo, hi, m, h=.010, tris=6000, mi=.5, zones=()):
    v, t, n = sculpte(f, lo, hi, h, tris); v, t, n, z = trancher(v, t, n, zones)
    for i, mt in enumerate([m]+[q[1] for q in zones]):
        q = t[z == i]
        if len(q): u, w = np.unique(q, return_inverse=True); a, k = v[u].astype('f4'), n[u].astype('f4'); b.plus(a, w.reshape(-1, 3), k, mt, np.clip(ao(f, a, k), mi, 1))
def cylindre(b, c, inc, n, r, h, m=ALU):   # ailettes empilees le long d'un axe incline
    R = rot('x', inc)
    for i in range(n): v, t, k = sculpte(lambda p: pave(p, (0, 0, 0), (r, .0060, r*1.05), .0055), (-r-.02, -.02, -r-.03), (r+.02, .02, r+.03), .0078, 380); b.plus((v+(0, i*h, 0))@R.T+np.array(c), t, k@R.T, m)
# ================================================================= scooter
def scooter():
    RW, ZA, ZR = .225, .60, -.56; G = {}; b = Pile()
    cul = lambda p: (lambda q: U(U(ell(q, (0, .50, -.50), (.17, .21, .40)), ell(q, (.10, .44, -.52), (.115, .165, .29)), .05), pave(q, (0, .60, -.34), (.105, .085, .24), .07), .06))(M(p))
    def f(p):
        q = M(p); d = cul(p); d = np.maximum(d, .27-q[..., 1]); d = U(d, pave(q, (0, .235, .02), (.165, .026, .36), .022), .05)
        z = .40+.0*q[..., 1]; t = pave(q, (0, 0, 0), (9, 9, 9), .1); ta = np.abs(q[..., 2]-(.335+.20*np.clip((q[..., 1]-.2)/.62, 0, 1)-.55*q[..., 0]**2*1.6))-.016; larg = q[..., 0]-(.235-.40*np.maximum(q[..., 1]-.62, 0)-.25*np.maximum(.40-q[..., 1], 0)); d = U(d, np.maximum.reduce([ta, larg, q[..., 1]-.86, .22-q[..., 1]])*.8, .05)   # tablier
        return np.maximum(d, -disque(q, (0, RW, ZR), RW+.045, .085, .03))
    bloc(b, f, (-.30, .18, -.96), (.30, .92, .62), PEINTURE, .0105, 20000, .45, [(lambda v, n: np.maximum.reduce([v[:, 1]-.268, np.abs(v[:, 2]-.02)-.32, .5-n[:, 1]]), GOMME)])
    for s in (-1, 1):   # joues chromees, liseré du tablier
        b.plus(*tuyau(ligne(f, [(s*1, .44+.09*np.sin((z+.80)*3.6), z) for z in np.linspace(-.80, -.28, 8)], (-s, 0, 0), 0, .003), .008, 8), CHROME)
        [b.plus(*tuyau(ligne(f, [(s*1, .40+i*.030, -.60), (s*1, .40+i*.030, -.46)], (-s, 0, 0), 0, .001), .007, 6), NOIR) for i in range(3)]
        pts = [(s*(.235-.40*max(y-.62, 0)-.25*max(.40-y, 0)), y, .335+.20*min(max((y-.2)/.62, 0), 1)-.88*(.235-.40*max(y-.62, 0)-.25*max(.40-y, 0))**2) for y in np.linspace(.26, .855, 12)]; b.plus(*tuyau(pts, .012, 8), CHROME)
        cligno(b, (s*.135, .50, -.90)); b.plus(*tuyau([(s*.05, .50, -.86), (s*.13, .50, -.89)], .010, 8), CHROME)
    fs_ = lambda p: U(pave(M(p), (0, .735, -.22), (.125, .050, .20), .045), pave(M(p), (0, .755, -.58), (.120, .055, .19), .045), .05); selle(b, fs_, (-.2, .64, -.82), (.2, .86, .02), FAUVE, .085, .72); b.plus(*tuyau([(s_*.128, .70, z) for s_, z in ((1, -.05), (1, -.4), (1, -.76), (-1, -.76), (-1, -.4), (-1, -.05))], .008, 6), CREME)
    b.plus(*tuyau(spline([(-.13, .72, -.70), (-.125, .84, -.84), (0, .87, -.88), (.125, .84, -.84), (.13, .72, -.70)], 7), .011, 8), CHROME)   # porte-bagages et sa boite a pizza
    pave_(b, (0, .615, -.905), (.055, .030, .030), .02, FEUR, tris=400); pave_(b, (0, .42, -.915), (.075, .050, .006), .005, BLANC, tris=240)
    fm = lambda p: pave(M(p), (0, .27, -.42), (.075, .07, .17), .03); bloc(b, fm, (-.12, .17, -.62), (.12, .37, -.22), ALU, .011, 1600); b.plus(*tuyau([(-.10, .23, -.30), (-.15, .21, -.50), (-.155, .24, -.84)], [.018, .034, .036], 12), CHROME); b.plus(*tuyau([(.03, .24, -.10), (.10, .05, -.16)], .010, 8), INOX)
    b.plus(*tuyau([(0, .46, .33), (0, .86, .44)], .030, 10), PEINTURE); G["caisse"] = b
    g = Pile(); O = np.array((0, .88, .42)); D = np.array((0, RW, ZA))-O; dg = lambda o, m: g.plus(*o, m); dg(tuyau([(0, .02, 0), D*.50], .024, 12), CHROME); dg(tuyau([D*.50, D*.72+(.075, 0, 0), D+(.075, 0, 0)], .020, 10), CHROME); ressort(g, D*.98+np.array((.09, 0, -.02)), D*.60+np.array((.06, 0, -.03)), .024, CHROME, 7, .005)
    tete = lambda p: U(ell(M(p), (0, .10, .06), (.125, .080, .115)), capse(M(p), (0, .115, -.02), (.24, .135, -.09), .040, .024, (0, 1, 0), .9), .05); bloc(g, tete, (-.32, -.02, -.16), (.32, .22, .22), PEINTURE, .010, 5000); optique(g, (0, .10, .145), .078, PEINTURE, .05)
    rond(g, [(.040, -.02), (.042, .010), (.036, .014)], 24, 'y', (0, .172, -.005), CHROME); rond(g, [(.037, .010), (.0005, .0105)], 24, 'y', (0, .172, -.005), CADRAN)
    for s in (-1, 1): dg(tuyau([(s*.235, .135, -.088), (s*.355, .145, -.135)], .020, 12), CREME); dg(tuyau([(s*.24, .13, -.05), (s*.34, .138, -.09)], .006, 7), CHROME); retro(g, s, (s*.16, .15, -.03), (s*.20, .28, -.05), (s*.23, .32, -.05), .050); cligno(g, (s*.155, .09, .09))
    aile(ZA, RW, .10*P, .86*P, .080, RW+.055, PEINTURE, g, O, .045); rond(g, [(.0005, 0), (.02, .01), (.016, .06), (.0005, .085)], 14, 'z', np.array((0, RW+RW+.055, ZA+.01))-O, CHROME); G["fourche"] = g; G["roue"] = jante(RW, .115, "petit", True)
    return G, {"roues": [[0, RW, ZA], [0, RW, ZR]], "rayon": RW, "fourche": O.tolist(), "axe": (-D/np.linalg.norm(D)).tolist(), "mains": [.30, .150, -.11], "pots": [[-.155, .24, -.88]], "phares": [0, .98, .62]}
# ================================================================= sportive
def sportive():
    RW, ZA, ZR = .30, .70, -.66; G = {}; b = Pile()
    flanc = poly([(.92, .74), (.80, .90), (.58, 1.00), (.30, .97), (.16, .84), (.10, .60), (-.12, .42), (-.30, .30), (-.22, .20), (.10, .17), (.36, .24), (.46, .42), (.56, .62), (.80, .66), (.92, .74)], 5); dess = poly([(.95, 0), (.88, .11), (.62, .205), (.3, .215), (0, .19), (-.30, .10), (-.36, 0)], 5, True); fc_ = poly([(0, .14), (.09, .17), (.17, .34), (.215, .62), (.20, .84), (.12, .98), (0, 1.03), (-.12, .98), (-.20, .84), (-.215, .62), (-.17, .34), (-.09, .17), (0, .14)], 5)
    roue_ = lambda q: disque(q, (0, RW, ZA), RW+.05, .10, .03)
    def f(p):
        q = M(p); d = I(I(flanc(q[..., 2], q[..., 1]), dess(q[..., 2], q[..., 0]), .05), fc_(q[..., 0], q[..., 1]), .05); d = S(d, pave(q, (.19, .50, .26), (.05, .045, .10), .02, rot('x', -.5)), .02); d = S(d, pave(q, (0, .95, .32), (.14, .10, .20), .05), .03); return np.maximum(d, -roue_(q))
    bande = lambda v, n: np.abs(v[:, 1]-(.62+.42*(v[:, 2]-.2)))-.045
    bloc(b, f, (-.26, .10, -.42), (.26, 1.08, 1.0), PEINTURE, .0100, 20000, .4, [(bande, CREME, 1), (lambda v, n: v[:, 1]-.27+.10*(v[:, 2]), CARBONE), (lambda v, n: pave(M(v), (.19, .50, .26), (.05, .045, .10), .02, rot('x', -.5))-.004, GRILLE), (lambda v, n: pave(M(v), (0, .95, .32), (.14, .10, .20), .05)-.004, GRILLE), (lambda v, n: roue_(M(v))-.005, MAT_)])
    res = lambda p: (lambda q: S(U(ell(q, (0, .84, .02), (.185, .135, .27)), pave(q, (0, .74, -.10), (.13, .10, .22), .06), .06), ell(q, (.24, .76, -.14), (.09, .12, .17)), .04))(M(p)); bloc(b, res, (-.24, .60, -.36), (.24, 1.0, .34), PEINTURE, .0095, 8000, .5, [(lambda v, n: np.maximum(np.abs(np.abs(v[:, 0])-.055)-.022, .80-v[:, 1]), CREME, 1)]); o = sur(res, (0, 1.3, .10), (0, -1, 0)); rond(b, [(.036, -.01), (.038, .008), (.030, .014), (.0005, .015)], 26, 'y', o, INOX)
    queue = lambda p: (lambda q: U(capse(q, (0, .775, -.34), (0, .925, -1.00), .125, .045, (0, 1, 0), .52), pave(q, (0, .72, -.40), (.095, .06, .14), .04), .05))(M(p)); bloc(b, queue, (-.2, .60, -1.12), (.2, 1.02, -.18), PEINTURE, .0095, 7000, .5, [(lambda v, n: np.abs(np.abs(v[:, 0])-.045)-.018, CREME, 1)])
    s1 = lambda p: pave(M(p), (0, .815, -.33), (.120, .030, .155), .028, rot('x', .10)); s2 = lambda p: pave(M(p), (0, .925, -.70), (.090, .024, .13), .022, rot('x', .22)); selle(b, s1, (-.16, .74, -.54), (.16, .90, -.12), CUIRN, .06, .82, 2600); selle(b, s2, (-.14, .86, -.88), (.14, 1.0, -.52), CUIRN, .06, .93, 2200)
    # deux yeux fendus et une bulle fumee
    for s in (-1, 1):
        g_ = lambda p: I(f(p)-.006, pave(p, (s*.095, .80, .84), (.070, .024, .16), .015, rot('z', -s*.35)), .005); v, t, n = sculpte(g_, (s*.095-.11, .72, .60), (s*.095+.11, .90, 1.0), .006, 1600); k = f(v.astype('f4')) > -.01; t = t[k[t].all(1)]; b.plus(v, t, n, OPT)
        b.plus(*tuyau([(s*.13, .36, -.22), (s*.12, .33, -.40), (s*.10, RW, ZR)], [.030, .028, .024], 10), INOX); b.plus(*tuyau([(s*.11, .30, -.20), (s*.20, .30, -.26)], .012, 8), INOX); b.plus(*tuyau([(s*.10, .56, -.52), (s*.19, .54, -.58)], .011, 8), INOX); b.plus(*tuyau([(s*.09, .70, -.30), (s*.10, .40, -.22)], .022, 10), INOX)
        cligno(b, (s*.12, .80, -.96)); b.plus(*tuyau([(0, .82, -.95), (s*.11, .80, -.955)], .007, 6), NOIR); b.plus(*tuyau([(s*.16, .90, .62), (s*.27, .99, .56)], .009, 7), NOIR); pave_(b, (s*.30, 1.01, .55), (.055, .030, .018), .014, PEINTURE, tris=300)
    ressort(b, (0, .40, -.42), (0, .70, -.36), .042, (hexa("e6b04a"), UNI, .3, 0.), 7, .009); bloc(b, lambda p: pave(M(p), (0, .36, -.10), (.12, .12, .18), .04), (-.16, .20, -.34), (.16, .52, .12), TOLE, .012, 1800)
    b.plus(*tuyau(spline([(-.08, .22, .10), (-.12, .20, -.20), (-.15, .34, -.44), (-.17, .50, -.62)], 6), .026, 10), INOX); b.plus(*tuyau([(-.17, .49, -.58), (-.18, .56, -.76), (-.185, .64, -.98)], [.040, .054, .044], 14), CARBONE); rond(b, [(.040, 0), (.044, -.012), (.032, -.014), (.030, .01)], 18, 'z', (-.186, .645, -.99), INOX)
    pave_(b, (0, .885, -1.045), (.055, .016, .020), .012, FEUR, tris=300); b.plus(*tuyau([(0, .84, -.98), (0, .66, -1.06)], .014, 7), NOIR); pave_(b, (0, .61, -1.075), (.080, .055, .006), .005, BLANC, rot('x', .2), 240); G["caisse"] = b
    n_ = 9; bul = []
    for j in range(8):
        u = j/7; z, y, w = .80-.30*u, .895+.215*u-.05*u*u, .125+.045*np.sin(u*P*.8)
        for i in range(n_): a = (i/(n_-1)-.5)*2; bul.append((w*a, y-.06*a*a*(1-u*.3), z-.10*a*a))
    v = np.array(bul); t = np.array([(j*n_+i, j*n_+i+1, (j+1)*n_+i+1) for j in range(7) for i in range(n_-1)]+[(j*n_+i, (j+1)*n_+i+1, (j+1)*n_+i) for j in range(7) for i in range(n_-1)]); gl = Pile(); nn = v-np.array((0, .80, .40)); gl.plus(*orienter(v, t, nn/np.linalg.norm(nn, axis=1)[:, None]), (hexa("6a7480"), UNI, .04, 0.)); G["vitre"] = gl
    g = Pile(); O = np.array((0, .88, .46)); D = np.array((0, RW, ZA))-O; dg = lambda o, m: g.plus(*o, m)
    for s in (-1, 1):
        x = np.array((s*.095, 0, 0)); dg(tuyau([x+(0, .03, -.015), x+D*.62], .026, 12), (hexa("d8a23a"), UNI, .25, .8)); dg(tuyau([x+D*.55, x+D*1.0], .019, 12), INOX); pave_(g, x+D*.97, (.022, .045, .032), .015, ALU, rot('x', -.40), 300); dg(tuyau([(s*.09, .03, -.02), (s*.20, .035, -.05), (s*.30, .01, -.10)], .013, 9), NOIR); dg(tuyau([(s*.20, .035, -.05), (s*.325, .005, -.115)], .019, 12), GOMME); dg(tuyau([(s*.21, .03, -.01), (s*.31, .005, -.07)], .006, 7), INOX)
    pave_(g, (0, .02, -.01), (.125, .014, .04), .012, INOX, rot('x', -.4), 500); aile(ZA, RW, .24*P, .72*P, .070, RW+.032, PEINTURE, g, O); G["fourche"] = g; G["roue"] = jante(RW, .135, "course"); G["roue2"] = jante(RW, .19, "course")
    return G, {"roues": [[0, RW, ZA], [0, RW, ZR, RW, "roue2"]], "rayon": RW, "fourche": O.tolist(), "axe": (-D/np.linalg.norm(D)).tolist(), "mains": [.265, .018, -.09], "pots": [[-.186, .645, -1.0]], "phares": [0, .80, .95]}
# ================================================================= chopper
def chopper():
    RW, ZA, ZR = .335, 1.08, -.68; G = {}; b = Pile()
    res = lambda p: (lambda q: U(ell(q, (0, .80, .22), (.150, .115, .26)), ell(q, (0, .74, -.02), (.10, .07, .20)), .08))(M(p)); fl = lambda v, n: np.maximum(np.abs(v[:, 1]-(.765+.05*np.sin((v[:, 2]-.05)*9)))-.030*np.clip((v[:, 2]+.05)/.3, 0, 1), .06-np.abs(v[:, 0]))
    bloc(b, res, (-.2, .64, -.26), (.2, .96, .52), PEINTURE, .0090, 8000, .5, [(fl, (hexa("ffae2e"), UNI, .2, 0.), 1)]); o = sur(res, (0, 1.3, .22), (0, -1, 0)); rond(b, [(.034, -.01), (.036, .010), (.028, .016), (.0005, .018)], 24, 'y', o, CHROME); b.plus(*tuyau(ligne(res, [(0, 1.3, z) for z in np.linspace(.10, -.16, 6)], (0, -1, 0), 0, .001), .012, 8), CHROME)
    s1 = lambda p: U(pave(M(p), (0, .665, -.30), (.150, .034, .15), .032), ell(M(p), (0, .73, -.455), (.13, .065, .05)), .06); selle(b, s1, (-.2, .58, -.56), (.2, .84, -.08), CUIRN, .06, .67, 4000); s2 = lambda p: pave(M(p), (0, .765, -.70), (.095, .026, .13), .024, rot('x', .06)); selle(b, s2, (-.14, .7, -.88), (.14, .84, -.52), CUIRN, .06, .77, 2200)
    b.plus(*tuyau(spline([(-.10, .60, -.66), (-.10, .95, -.90), (-.07, 1.30, -.98), (0, 1.38, -.995), (.07, 1.30, -.98), (.10, .95, -.90), (.10, .60, -.66)], 8), .012, 10), CHROME); pave_(b, (0, 1.14, -.925), (.075, .13, .026), .022, CUIRN, rot('x', -.20), 700)   # dossier interminable
    for s in (-1, 1):
        b.plus(*tuyau(spline([(s*.03, .86, .46), (s*.09, .52, .42), (s*.11, .25, .28), (s*.11, .20, -.02), (s*.11, .24, -.34), (s*.12, RW, ZR)], 8), .019, 10), PEINTURE); b.plus(*tuyau([(s*.04, .84, .44), (s*.08, .68, 0), (s*.10, .58, -.32), (s*.12, RW, ZR)], .017, 10), PEINTURE)
        b.plus(*tuyau([(s*.11, .30, .42), (s*.24, .29, .50)], .013, 8), CHROME); b.plus(*tuyau([(s*.17, .295, .455), (s*.29, .285, .53)], .021, 10), GOMME); b.plus(*tuyau([(s*.11, .30, -.36), (s*.22, .30, -.38)], .014, 8), GOMME)
        # sacoches en cuir a franges
        fs_ = lambda p: pave(p, (s*.205, .50, -.72), (.055, .115, .155), .04); bloc(b, fs_, (s*.205-.09, .35, -.92), (s*.205+.09, .65, -.52), FAUVE, .011, 1500); fr = lambda p: pave(p, (s*.212, .56, -.72), (.056, .062, .160), .03); bloc(b, fr, (s*.212-.09, .47, -.92), (s*.212+.09, .65, -.52), (hexa("8a5228"), CUIR, .5, 0.), .011, 1100); [rond(b, [(.012, 0), (.012, s*.008), (.0005, s*.010)], 12, 'x', (s*.268, .53, z), CHROME) for z in (-.80, -.64)]; [b.plus(*tuyau([(s*.262, .50, z), (s*.268, .38-.01*(i % 2), z-.012)], .004, 4), FAUVE) for i, z in enumerate(np.linspace(-.86, -.58, 9))]
        cligno(b, (s*.19, .66, -.96)); b.plus(*tuyau([(0, .67, -.94), (s*.18, .66, -.95)], .007, 6), CHROME)
    fc = lambda p: U(U(disque(M(p), (0, .31, .10), .135, .120, .03), disque(M(p), (0, .33, -.16), .115, .105, .03), .05), pave(p, (0, .25, -.02), (.10, .05, .22), .04), .05); bloc(b, fc, (-.16, .14, -.32), (.16, .50, .28), ALU, .011, 5000); [rond(b, [(.095, s*.115), (.095, s*.132), (.08, s*.140), (.0005, s*.144)], 32, 'x', (0, .31, .10), CHROME) for s in (-1, 1)]
    cylindre(b, (0, .42, .16), .42, 8, .082, .026); cylindre(b, (0, .42, .02), -.40, 8, .082, .026)   # le V
    for a, z in ((.42, .16), (-.40, .02)): R = rot('x', a); pave_(b, R@np.array((0, .235, 0))+np.array((0, .42, z)), (.070, .030, .085), .022, CHROME, R, 700)
    rond(b, [(.0005, -.02), (.05, -.02), (.062, 0), (.062, .03), (.05, .042), (.0005, .045)], 30, 'x', (-.145, .56, .09), CHROME)
    for dy, z0 in ((0, .24), (.065, .0)): b.plus(*tuyau(spline([(-.07, .58, z0), (-.15, .50, z0+.05), (-.17, .30+dy, z0-.02), (-.175, .24+dy, -.30), (-.18, .25+dy, -1.02)], 8), .026, 12), CHROME); rond(b, [(.024, 0), (.0005, .001)], 14, 'z', (-.18, .25+dy, -1.022), NOIR)
    aile(ZR, RW, .28*P, 1.02*P, .125, RW+.05, PEINTURE, b); rond(b, [(.040, .06), (.043, 0), (.040, -.012)], 24, 'z', (0, .60, -1.02), CHROME); rond(b, [(.038, -.006), (.030, -.022), (.0005, -.030)], 24, 'z', (0, .60, -1.02), FEUR); pave_(b, (0, .49, -1.055), (.085, .055, .006), .005, BLANC, tris=240); b.plus(*tuyau([(.05, .24, .02), (.13, .04, -.03)], .011, 8), CHROME); G["caisse"] = b
    g = Pile(); O = np.array((0, .90, .46)); D = np.array((0, RW, ZA))-O; dg = lambda o, m: g.plus(*o, m)
    for s in (-1, 1): x = np.array((s*.095, 0, 0)); dg(tuyau([x+(0, .04, -.03), x+D*.60], .019, 12), CHROME); dg(tuyau([x+D*.52, x+D*1.0], .026, 12), CHROME); dg(tuyau(spline([(s*.05, .05, -.02), (s*.10, .30, -.06), (s*.20, .45, -.12), (s*.30, .46, -.20), (s*.40, .43, -.29)], 7), .0135, 10), CHROME); dg(tuyau([(s*.325, .456, -.222), (s*.42, .425, -.305)], .021, 12), GOMME); [dg(tuyau([np.array((s*.40, .43, -.29))+(s*.018*np.cos(i), 0, .01*np.sin(i)), np.array((s*.415, .30-.02*(i % 2), -.31))+(s*.02*np.cos(i), 0, .012*np.sin(i))], .0035, 4), FAUVE) for i in range(7)]; dg(tuyau([(s*.32, .45, -.17), (s*.40, .42, -.24)], .006, 7), CHROME); retro(g, s, (s*.27, .46, -.17), (s*.29, .56, -.17), (s*.31, .60, -.17), .044); cligno(g, (s*.16, -.02, .16))
    for u in (-.01, .20): pave_(g, D*u, (.125, .014, .035), .013, CHROME, rot('x', -.75), 500)
    optique(g, (0, .02, .17), .095, CHROME, .14); aile(ZA, RW, .30*P, .72*P, .062, RW+.030, PEINTURE, g, O); G["fourche"] = g; G["roue"] = jante(RW, .105, "moto"); G["roue2"] = jante(RW, .22, "large", True)
    return G, {"roues": [[0, RW, ZA], [0, RW, ZR, RW, "roue2"]], "rayon": RW, "fourche": O.tolist(), "axe": (-D/np.linalg.norm(D)).tolist(), "mains": [.372, .44, -.262], "pots": [[-.18, .27, -1.04]], "phares": [0, .92, .72]}
# ================================================================= side-car : la moto du quartier et sa nacelle
def sidecar():
    G = moto(); b = G["caisse"]; X = -.86
    cote = poly([(.86, .44), (.80, .56), (.50, .68), (.18, .74), (-.30, .76), (-.66, .74), (-.86, .60), (-.88, .42), (-.70, .30), (0, .26), (.60, .29), (.80, .36), (.86, .44)]); des = poly([(.88, 0), (.78, .14), (.45, .26), (0, .31), (-.5, .30), (-.80, .22), (-.90, 0)], 6, True); fac = poly([(0, .24), (.20, .27), (.30, .42), (.315, .58), (.27, .72), (.15, .80), (0, .82), (-.15, .80), (-.27, .72), (-.315, .58), (-.30, .42), (-.20, .27), (0, .24)], 5)
    cab = lambda q: pave(q, (0, .95, -.22), (.215, .60, .44), .12)
    f = lambda p: (lambda q: S(I(I(cote(q[..., 2], q[..., 1]), des(q[..., 2], q[..., 0]), .10), fac(q[..., 0], q[..., 1]), .08), cab(q), .03))(np.stack([np.abs(p[..., 0]-X), p[..., 1], p[..., 2]], -1)); L = lambda v: np.stack([np.abs(v[:, 0]-X), v[:, 1], v[:, 2]], -1)
    v, t, n = sculpte(f, (X-.38, .18, -.98), (X+.38, .88, .96), .0115, 16000); Z = [(lambda v, n: cab(L(v))-.006, CUIRR), (lambda v, n: np.maximum(cab(L(v))-.006, v[:, 1]-.385), TAPIS)]; v, t, n, z = trancher(v, t, n, Z)
    for i, m_ in enumerate([PEINTURE]+[q[1] for q in Z]):
        q = t[z == i]
        if len(q): u, w = np.unique(q, return_inverse=True); a, k = v[u].astype('f4'), n[u].astype('f4'); b.plus(a, w.reshape(-1, 3), k, m_, np.clip(ao(f, a, k, (.02, .05, .12)), .35, 1))
    [b.plus(*tuyau(ligne(f, [(X+x*1., y, z) for z in np.linspace(-.70, .70, 14)], (-np.sign(x), 0, 0), 0, .002), .006, 6), CREME) for x in (-1, 1) for y in (.535, .59)]
    baquet_x(b, X, -.36, .19, .04, CUIRR, CREME, .20)
    bd = spline([(X+x, .765, z) for x, z in ((-.20, .16), (-.235, -.05), (-.235, -.45), (-.18, -.65), (0, -.69), (.18, -.65), (.235, -.45), (.235, -.05), (.20, .16), (0, .22))], 6); b.plus(*tuyau(surs(f, bd+np.array((0, .3, 0)), (0, -1, 0))*(1, 0, 1)+np.c_[bd[:, 0]*0, np.full(len(bd), .765), bd[:, 0]*0], .016, 10), CUIRN)
    pb = spline([(X-.20, .745, .20), (X-.19, .90, .13), (X-.12, .975, .10), (X, .99, .092), (X+.12, .975, .10), (X+.19, .90, .13), (X+.20, .745, .20)], 7); b.plus(*tuyau(pb, .009, 8), CHROME); G["vitre"] = verre(pb)
    aile(-.18, RM-.02, -.02*P, 1.02*P, .085, RM+.045, PEINTURE, b, np.array((-(X-.42), .02, 0)), .04)
    b.plus(*tuyau([(X-.42, .315, -.18), (X-.10, .285, -.18)], .022, 10), NOIR)
    for z, y in ((.30, .30), (-.42, .30)): b.plus(*tuyau([(-.10, y+.02, z), (X+.25, y, z)], .020, 10), CHROME)
    b.plus(*tuyau([(-.08, .66, .30), (X+.27, .44, .34)], .014, 8), CHROME); b.plus(*tuyau([(-.09, .66, -.38), (X+.27, .46, -.40)], .014, 8), CHROME); b.plus(*tuyau(spline([(X-.20, .31, .62), (X-.16, .31, .90), (X, .31, .98), (X+.16, .31, .90), (X+.20, .31, .62)], 7), .018, 10), CHROME)
    o = np.array((X-.0, .70, .56)); rond(b, [(.0005, -.10), (.045, -.09), (.066, -.02), (.068, .015), (.060, .022)], 28, 'z', o, CHROME); rond(b, [(.060, .016), (.04, .036), (.0005, .042)], 28, 'z', o, OPT); rond(b, [(.030, .02), (.032, -.01), (.0005, -.022)], 18, 'z', (X-.43, .56, -.50), FEUR); cligno(b, (X-.43, .50, .18))
    # une roue de secours sur le coffre
    w = jante(RM, .115, "moto"); Q = rot('y', P/2)@rot('z', 0); R2 = rot('x', -.35)
    for v, t, n, c, r, a in w.l: b.l.append([(((v*.82)@Q.T)@R2.T+np.array((X, .66, -.93))).astype('f4'), t, ((n@Q.T)@R2.T).astype('f4'), c, r, a])
    D = np.array((0, RM, ZA))-np.array((0, .86, .50)); return G, {"roues": [[0, RM, ZA], [0, RM, ZR], [X-.42, RM, -.18]], "rayon": RM, "fourche": [0, .86, .50], "axe": (-D/np.linalg.norm(D)).tolist(), "pots": [[-.19, .36, -1.02]], "phares": [0, .86, .8]}
def baquet_x(b, x, z, w, dy, m, lis, haut):
    g = lambda p: U(pave(p, (x, .43+dy, z+.06), (w, .055, .24), .045), pave(p, (x, .47+dy+haut, z-.20), (w*.98, haut, .055), .05, rot('x', -.18)), .05); s = lambda p: g(p)+.006*np.exp(-(((np.abs(((p[..., 0]-x)/(w*2/4)+.5) % 1)-.5)/.11)**2)); v, t, n = sculpte(s, (x-w-.05, .32, z-.42), (x+w+.05, .60+dy+haut*2, z+.36), .0115, 3000); b.plus(v, t, n, m, ao(g, v, n)*np.clip((v[:, 1]-.28)/.3, .4, 1))
MOTOS = {"scooter": scooter, "sportive": sportive, "chopper": chopper, "sidecar": sidecar}
if __name__ == "__main__":
    for k in sys.argv[2:]: G, inf = MOTOS[k](); ecrire(k, G, inf, sys.argv[1])
