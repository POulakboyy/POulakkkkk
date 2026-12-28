"""La villa du soir. Usage : python villa.py apercu a b c... | cuire"""
from outils import *
P = math.pi
SOL = mat("sol", "chevron", "#d8b594", .6, sat=.8); BRIQ = mat("brique", "brique", "#c98e78", 1., sat=.75); MURV = mat("murvert", "platre", "#5f9a80", .9, sat=0., taille=3.); PLAF = mat("plafond", "platre", "#a08f7c", 1., sat=0.)
LAMB = mat("lambris", "noyer", "#a5714c", .75, grain='z'); LAMBX = mat("lambrisx", "noyer", "#8a5a3a", .7, grain='x'); LAMBY = mat("lambrisy", "noyer", "#8a5a3a", .7, grain='y'); POUT = mat("poutre", "poutre", "#c9a27c", .9, grain='y'); POUTX = mat("poutrex", "poutre", "#c9a27c", .9, grain='x'); POUTZ = mat("poutrez", "poutre", "#c9a27c", .9, grain='z')
BARF = mat("barfacade", "noyer", "#7c4a2e", .6, grain='z'); ZINC = mat("zinc", "tole", "#cfc6b8", .55, metal=1., sat=.2, taille=1.4); LAITON = mat("laiton", "beton", "#d9a44c", .42, metal=1., sat=0., taille=.6)
FEUT = mat("feutre", "lin", "#1c8f5c", 1., sat=0., taille=.22); FEUTB = mat("feutrebleu", "lin", "#2a62b0", 1., sat=0., taille=.22); CUIR = mat("cuir", "cuir", "#c98a63", .75); CUIRN = mat("cuirnoir", "cuir", "#4a3a34", .7, sat=.3); VELR = mat("veloursrouge", "velours", "#ff9a9a", .9); VELV = mat("veloursvert", "velours", "#2f8f78", .9, sat=0.)
LIN = mat("lin", "lin", "#f3e6cd", 1., sat=.1); TAP = mat("tapis", "laine", "#e08a72", 1.); TAPB = mat("tapisbord", "laine", "#f7dcb0", 1., sat=.5)
TERR = mat("terrasse", "pierre", "#d9cbb6", .8, sat=.7); MARG = mat("margelle", "pierre", "#f2e6d0", .7, sat=.5, taille=1.2); FACA = mat("facade", "briqueblanche", "#e9dcc8", 1., sat=.6); DALB = mat("dallebar", "terrazzo", "#8d8a86", .5, sat=.3)
POT = mat("pot", "argile", "#d98a5c", .9); TRONC = mat("tronc", "ardoise", "#c9a176", 1., taille=.5); FEUIL = mat("feuille", None, "#2f6a2c", .5); NOIR = mat("noir", None, "#141417", .35); NOIRM = mat("metalnoir", None, "#1d1c1e", .45, metal=1.); CREME = mat("creme", None, "#e9dfcc", .6)
CARTE = mat("carte", None, "#f5f2ea", .5); CARTR = mat("carterouge", None, "#a8242a", .5); CH = [mat("jeton%d" % i, None, c, .4) for i, c in enumerate(["#b8242b", "#1b48a4", "#197a42", "#17171b", "#d99a22"])]; IVOIRE = mat("ivoire", None, "#efe6d2", .2)
CHAUD = mat("led", None, "#ffae62", emit=14.); AMP = mat("ampoule", None, "#ffbf7a", emit=45.); ABAT = mat("abatjour", "lin", "#e8b87a", 1., sat=.2); NEONR = mat("neonrose", None, "#ff2a5c", emit=26.); NEONC = mat("neoncyan", None, "#22c8ff", emit=20.); NEONJ = mat("neonjaune", None, "#ffa21e", emit=20.)
JUKJ = mat("jukjaune", None, "#ff9a30", emit=5.); JUKR = mat("jukrose", None, "#ff3a5a", emit=5.)
PEINT = [mat("peint%d" % i, "lin", c, 1., sat=0., taille=.3) for i, c in enumerate(["#d9583b", "#e8b04b", "#2c7a86", "#efe3cd", "#343b58"])]
VERRES = [mat("verre%d" % i, None, c, .08, emit=e) for i, (c, e) in enumerate([("#1f6a30", .12), ("#b85c12", .3), ("#7a1526", .12), ("#cfd9d2", .08), ("#1f5f9a", .12), ("#d9a02a", .25)])]
ETIQ = [mat("etiq%d" % i, "lin", c, .9, sat=0., taille=.3) for i, c in enumerate(["#f1e6cc", "#1c1b20", "#c23a2c", "#e0b04a"])]
H = 3.5
# ---------------------------------------------------------------- piece : x -8..8, y -5..5
box((0, 0, -.1), (16, 10, .2), SOL, 0); box((0, -5.1, H/2), (16.4, .2, H), BRIQ, 0, col=True)
for sx in (-1, 1): box((sx*8.1, 0, H/2), (.2, 10.2, H), MURV, 0, col=True)
box((0, 0, H+.1), (16.4, 10.4, .2), PLAF, 0)
for x in np.arange(-6.6, 7, 2.2): box((x, 0, H-.13), (.22, 10, .26), POUT, .02)
box((0, -4.9, H-.13), (16, .2, .26), POUTX, .02)
def panneau(c, w, h, axe):   # lambris a cadre mouluree
    s = len(STATIC); box((0, 0, 0), (w, .03, h), LAMB, .004); f = .07
    for sx in (-1, 1): box((sx*(w/2-f/2), .022, 0), (f, .03, h), LAMB, .008, seg=2)
    for sz, k in ((-1, .11), (1, f)): box((0, .022, sz*(h/2-k/2)), (w-2*f, .03, k), LAMBX if axe == 'x' else LAMBY, .008, seg=2)
    box((0, .012, .02), (w-2*f-.09, .024, h-.18-.09), LAMB, .012, seg=2)
    M = Matrix.Translation(c) @ (Matrix.Identity(4) if axe == 'x' else Matrix.Rotation(-P/2 if c[0] < 0 else P/2, 4, 'Z'))
    for o in STATIC[s:]: o.data.transform(M)
for sx in (-1, 1):
    for i in range(12): panneau((sx*7.985, -4.58+i*.833, .62), .82, 1.0, 'y')
    box((sx*7.95, 0, 1.15), (.12, 10, .05), LAMBY, .012, seg=2); box((sx*7.96, 0, .06), (.09, 10, .13), LAMBY, .012)
box((0, -4.97, .06), (16, .07, .12), LAMBX, .012)
# facade vitree
box((0, 5, H-.2), (16.4, .34, .5), POUTX, .02)
for x in (-8, -4.1, 4.1, 8): box((x, 5, H/2), (.28, .32, H), POUTZ, .02, col=True)
for sx in (-1, 1):
    for k in (.33, .67): box((sx*(4.1+3.9*k), 5, 1.6), (.045, .06, 3.2), NOIRM, .004)
    for z in (.05, 2.35): box((sx*6.05, 5, z), (3.8, .07, .06 if z > 1 else .1), NOIRM, .004)
    COL.append([[sx*6.05, 5, 1.5], [1.95, .06, 1.5], 0])
# rideaux de velours, tires sur les cotes
def rideau(x0, x1, y, m, seed):
    r = random.Random(seed); n = 90; v = []; f = []; zz = np.linspace(.03, H-.45, 10)
    for z in zz:
        k = 1-(z/(H-.45)); 
        for i in range(n+1): t = i/n; a = t*P*2*9; v.append((x0+(x1-x0)*(t+.012*math.sin(a*2+z)), y+(.055+.035*k)*math.sin(a+.6*math.sin(t*7+seed)+.3*k*math.sin(t*23)), z))
    for j in range(len(zz)-1):
        for i in range(n): a = j*(n+1)+i; f.append((a, a+1, a+n+2, a+n+1))
    o = obj(v, f, m, smooth=True); return o
with props():
    for x0, x1, s in ((-7.85, -6.95, 1), (-5.15, -4.35, 2), (4.35, 5.15, 3), (6.95, 7.85, 4)): rideau(x0, x1, 4.72, VELR, s)
    for sx in (-1, 1): tube([(sx*4.2, 4.72, H-.42), (sx*7.9, 4.72, H-.42)], .018, LAITON, 8)
# eclairage indirect le long des poutres
for sx in (-1, 1): box((sx*7.86, 0, H-.36), (.2, 9.6, .04), LAMBY, .008); box((sx*7.9, 0, H-.33), (.03, 9.4, .015), CHAUD, 0)
light('AREA', (-7.8, 0, H-.3), 110, "#ffa25c", .1, (0, P, 0), size_y=9); light('AREA', (7.8, 0, H-.3), 110, "#ffa25c", .1, (0, P, 0), size_y=9)
# ---------------------------------------------------------------- bar
BY0, BY1 = -3.8, 1.4; BM = (BY0+BY1)/2; BL = BY1-BY0
box((-6.7, BM, .012), (2.0, BL+.6, .024), DALB, .004)
box((-5.45, BM, .53), (.6, BL, 1.06), BARF, .01, col=True)
for i in range(int(BL/.075)): box((-5.135, BY0+.05+i*.075, .58), (.045, .05, .84), BARF, .018, seg=2)
box((-5.12, BM, .09), (.07, BL+.02, .18), LAMBY, .015, seg=2); box((-5.12, BM, 1.03), (.09, BL+.02, .05), LAITON, .012, seg=2)
box((-5.42, BM, 1.095), (.88, BL+.3, .05), ZINC, .022, seg=3); 
tube([(-4.96, BY0+.05, .21), (-4.96, BY1-.05, .21)], .024, LAITON, 12)
with props():
    for y in np.linspace(BY0+.3, BY1-.3, 5): tube([(-5.1, y, .13), (-5.0, y, .15), (-4.96, y, .21)], .013, LAITON, 8); lathe((-4.96, y, .175), [(.001, 0), (.03, .01), (.036, .035), (.03, .06), (.001, .07)], LAITON, 12)
box((-5.1, BM, .985), (.015, BL-.1, .015), CHAUD, 0); light('AREA', (-5.04, BM, .98), 22, "#ff9448", .05, (0, P*.93, 0), size_y=BL)
box((-7.7, BM, .48), (.55, BL, .96), BARF, .012, col=True); box((-7.68, BM, .98), (.62, BL+.1, .045), ZINC, .015, seg=2)
box((-7.965, BM, 1.98), (.03, BL, 1.95), LAMB, 0)
for z in (1.42, 1.94, 2.46): box((-7.76, BM, z), (.38, BL-.1, .035), LAMBY, .008); box((-7.93, BM, z+.03), (.015, BL-.2, .015), CHAUD, 0); light('AREA', (-7.9, BM, z+.06), 9, "#ff9a50", .03, (0, P*.75, 0), size_y=BL-.2)
for y in (BY0+.03, BM-.87, BM+.87, BY1-.03): box((-7.76, y, 1.95), (.4, .06, 2.0), LAMB, .012)
box((-7.74, BM, 2.98), (.46, BL+.16, .1), LAMBY, .03, seg=3)
def bouteille(x, y, z, r, m, e):
    k = r.choice(("vin", "whisky", "gin", "longue")); q = lathe
    if k == "vin": p = [(.034, 0), (.037, .008), (.037, .19), (.03, .225), (.0145, .255), (.0135, .30), (.016, .302), (.016, .315)]; h = (.05, .15, .0376)
    elif k == "whisky": p = [(.042, 0), (.045, .01), (.045, .15), (.038, .175), (.016, .19), (.0155, .235), (.02, .237), (.02, .265)]; h = (.03, .13, .0456)
    elif k == "gin": p = [(.04, 0), (.042, .01), (.038, .13), (.044, .165), (.02, .19), (.016, .21), (.022, .212), (.022, .245)]; h = (.03, .11, .0415)
    else: p = [(.03, 0), (.032, .01), (.032, .22), (.013, .28), (.012, .33), (.015, .332), (.015, .35)]; h = (.06, .19, .0326)
    q((x, y, z), p, m, 14); q((x, y, z), [(h[2], h[0]), (h[2]+.0004, h[0]+.001), (h[2]+.0004, h[1]-.001), (h[2], h[1])], e, 14); q((x, y, z), [(p[-1][0]+.0006, p[-2][1]-.02), (p[-1][0]+.0012, p[-1][1]+.001), (.001, p[-1][1]+.002)], r.choice((NOIR, LAITON, CARTR)), 10)
with props():
    r = random.Random(3)
    for z in (1.4375, 1.9575, 2.4775):
        for a, b in ((BY0+.12, BM-.95), (BM-.79, BM+.79), (BM+.95, BY1-.12)):
            y = a
            while y < b:
                m = r.choice(VERRES); e = r.choice(ETIQ)
                for q in range(r.randint(1, 3)):
                    if y < b: bouteille(-7.73+r.uniform(-.03, .05), y, z, random.Random(int(y*7)), m, e); y += r.uniform(.092, .115)
                y += r.uniform(0, .06)
    # tireuse a biere en laiton
    lathe((-5.5, -.2, 1.12), [(.09, 0), (.09, .015), (.045, .03), (.04, .22), (.06, .25)], LAITON, 20); tube([(-5.5, -.42, 1.42), (-5.5, .02, 1.42)], .048, LAITON, 16); 
    for y in (-.42, .02): lathe((-5.5, y, 1.42), [(.001, -.05), (.05, -.04), (.05, .04), (.001, .05)], LAITON, 14)
    for y, m in ((-.36, CH[0]), (-.2, IVOIRE), (-.04, CH[2])): tube([(-5.44, y, 1.42), (-5.38, y, 1.42), (-5.36, y, 1.36)], .011, LAITON, 8); tube([(-5.45, y, 1.44), (-5.43, y, 1.52)], .009, LAITON, 8); lathe((-5.43, y, 1.5), [(.012, 0), (.02, .03), (.024, .1), (.014, .14), (.001, .15)], m, 12)
    # verres suspendus et verres poses
    PIED = [(.034, 0), (.034, .003), (.005, .008), (.004, .075), (.02, .09), (.036, .12), (.034, .165), (.031, .165), (.033, .12), (.001, .092)]
    for y in (-3.3, -3.18, -3.06, -2.94, .9, 1.02, 1.14): lathe((-7.62, y, 1.004), PIED, VERRES[3], 16)
    for i in range(9): lathe((-7.55+.0*i, -1.7+i*.11, 1.004), [(.03, 0), (.036, .13), (.033, .13), (.028, .01), (.001, .01)], VERRES[3], 14)
    for y in (-2.6, .75): lathe((-5.3, y, 1.121), [(.1, 0), (.045, .004), (.045, .006), (.001, .007)], ETIQ[0], 6) if 0 else None
for y in np.linspace(BY0+.7, BY1-.7, 4):
    modele("light_pendant-modern", (-5.4, y, 1.98), 0, .72, 1400, garde="globe"); light('SPOT', (-5.4, y, 2.02), 62, "#ffb46a", .07, spot=140); light('POINT', (-5.4, y, 2.02), 6, "#ffb46a", .1)
    with props(): lathe((-5.4, y, 2.02), [(.001, 0), (.03, .018), (.036, .045), (.02, .08), (.001, .095)], AMP, 12); cyl((-5.4, y, 2.8), .006, .7, NOIR, 6)
    GLOW.append([[-5.4, y, 2.06], .55, "#ffb06a"])
def tabouret(x, y, a=0.):
    with props():
        lathe((x, y, 0), [(.19, 0), (.2, .01), (.19, .022), (.05, .04), (.028, .07), (.024, .3), (.024, .64), (.05, .67)], LAITON, 28); lathe((x, y, .67), [(.12, 0), (.18, .008), (.19, .02), (.19, .035)], NOIRM, 28)
        lathe((x, y, .70), [(.192, 0), (.202, .02), (.2, .045), (.17, .07), (.08, .078), (.02, .072), (.001, .07)], CUIR, 28); tube([(x+.196*math.cos(t*P/14), y+.196*math.sin(t*P/14), .705) for t in range(28)], .006, LAITON, 6, True)
        tube([(x+.155*math.cos(t*P/10), y+.155*math.sin(t*P/10), .26) for t in range(20)], .011, LAITON, 8, True)
        for t in range(3): q = t*P*2/3; tube([(x+.02*math.cos(q), y+.02*math.sin(q), .26), (x+.155*math.cos(q), y+.155*math.sin(q), .26)], .008, LAITON, 6)
    COL.append([[x, y, .38], [.16, .16, .38], 0])
for y in (-3.3, -2.3, -1.2, -.1, .9): tabouret(-4.55, y)
# ---------------------------------------------------------------- jeux
def jetons(x, y, z, n, c):
    cyl((x, y, z), .0205, .0045*n, c, 18)
    for k in range(n):
        if k % 2: cyl((x, y, z+.0045*k+.0008), .0209, .0026, CARTE, 18)
def carte(x, y, z, a, red=False): box((x, y, z), (.063, .088, .0012), CARTR if red else CARTE, 0, a)
def suspension(x, y, w, d, e, z=2.12):
    n = 8; v = []; f = []   # abat-jour de billard : longue cloche de tole laquee, interieur creme
    for (k, h) in ((1., 0), (.93, .05), (.62, .2), (.55, .22)): v += [(-w/2*(.3+.7*k), -d/2*k, h), (w/2*(.3+.7*k), -d/2*k, h), (w/2*(.3+.7*k), d/2*k, h), (-w/2*(.3+.7*k), d/2*k, h)]
    for j in range(3):
        for i in range(4): f.append((j*4+i, j*4+(i+1) % 4, j*4+4+(i+1) % 4, j*4+4+i))
    f.append((12, 13, 14, 15)); xf(obj(v, f, VELV_L), (x, y, z)); xf(obj([(a*.985, b*.985, c-.004) for a, b, c in v], [t[::-1] for t in f], CREME), (x, y, z))
    box((x, y, z+.03), (w*.8, d*.5, .012), CHAUD, 0)
    for sx in (-1, 1): cyl((x+sx*w*.36, y, z+.2), .007, H-z-.2, LAITON, 8)
    light('AREA', (x, y, z+.0), e, "#ffb978", w*.8, size_y=d*.6); GLOW.append([[x, y, z+.02], w*.7, "#ffb06a"])
VELV_L = mat("laque", None, "#0e4434", .22)
PX, PY = 1., -1.7
def ovale(z, a, b, h, m, bv=.02, n=64): return lathe((PX, PY, z), [(1-.02/a, 0), (1, .015), (1, h-.015), (1-.02/a, h)], m, n, a, b)
ovale(.70, 1.42, .82, .05, LAMBX); ovale(.752, 1.3, .7, .012, FEUT)
with props():
    tube([(PX+1.36*math.cos(t*P/32), PY+.76*math.sin(t*P/32), .772) for t in range(64)], .062, CUIR, 12, True); tube([(PX+1.21*math.cos(t*P/32), PY+.61*math.sin(t*P/32), .763) for t in range(64)], .005, LAITON, 5, True)
    for k in range(8): a = k*P/4+.2; lathe((PX+1.3*math.cos(a), PY+.7*math.sin(a), .755), [(.036, .001), (.045, .012), (.048, .013), (.05, .006)], LAITON, 18)
    for sx in (-1, 1):
        lathe((PX+sx*.65, PY, 0), [(.3, 0), (.31, .015), (.3, .035), (.24, .05), (.1, .09), (.075, .14), (.09, .2), (.11, .27), (.085, .36), (.07, .46), (.1, .56), (.16, .66), (.2, .7)], LAMB, 28)
COL.append([[PX, PY, .42], [1.15, .72, .42], 0]); COL.append([[PX, PY, .42], [1.4, .42, .42], 0]); suspension(PX, PY, 1.5, .55, 105)
SEATS = []
for k, a in enumerate((90, 28, -28, -90, -152, 152)):
    t = math.radians(a); x = PX+1.72*math.cos(t); y = PY+1.15*math.sin(t); f = math.atan2(PY-y, PX-x)
    modele("chair_dining", (x, y, 0), f+P/2, 1., 2600); COL.append([[x, y, .4], [.2, .2, .4], f+P/2]); SEATS.append([x, y, f])
    nx, ny = math.cos(f), math.sin(f); cx, cy = PX+1.0*math.cos(t), PY+.47*math.sin(t)
    with props():
        carte(cx, cy, .767, f+.12); carte(cx+.03*-ny, cy+.03*nx, .769, f-.15)
        for j in range(4): jetons(cx-ny*(.12+.05*j)+nx*.02, cy+nx*(.12+.05*j)+ny*.02, .765, random.randint(4, 14), CH[(j+k) % 5])
with props():
    for i in range(5): carte(PX-.18+i*.09, PY, .767, 0)
    for i in range(9): jetons(PX+random.uniform(-.14, .14), PY+.2+random.uniform(-.05, .05), .765, random.randint(1, 5), random.choice(CH))
# blackjack
BX, BY = 5.3, -3.1
def demi(z, r, h, m, n=40):
    p = [(BX+r*math.cos(P*i/n), BY+r*.86*math.sin(P*i/n)) for i in range(n+1)]; v = [(x, y, z) for x, y in p]+[(x, y, z+h) for x, y in p]; k = n+1
    return obj(v, [tuple(reversed(range(k))), tuple(range(k, 2*k))]+[(i, (i+1) % k, k+(i+1) % k, k+i) for i in range(k)], m)
demi(.80, 1.18, .05, LAMBX); demi(.852, 1.05, .012, FEUTB)
with props():
    tube([(BX+1.12*math.cos(P*i/36), BY+.96*math.sin(P*i/36), .872) for i in range(37)], .06, CUIR, 12)
    for sx in (-.5, .5): lathe((BX+sx, BY+.35, 0), [(.26, 0), (.27, .015), (.26, .04), (.1, .08), (.07, .16), (.09, .3), (.07, .5), (.13, .72), (.17, .8)], LAMB, 24)
    tube([(BX+.62*math.cos(P*(.1+.8*i/20)), BY+.5*math.sin(P*(.1+.8*i/20)), .866) for i in range(21)], .004, LIN, 4)
    for i, a in enumerate((25, 62, 118, 155)):
        t = math.radians(a); cx, cy = BX+.8*math.cos(t), BY+.66*math.sin(t); carte(cx, cy, .868, t+1.5); carte(cx+.03, cy+.015, .87, t+1.6); jetons(cx-.09, cy+.05, .865, 7, CH[i])
    for i in range(6): jetons(BX-.2+i*.055, BY+.1, .865, 14, CH[i % 5])
    carte(BX-.05, BY+.25, .868, 0); carte(BX+.03, BY+.25, .868, 0, True)
for a in (25, 62, 118, 155): t = math.radians(a); tabouret(BX+1.55*math.cos(t), BY+1.35*math.sin(t))
COL.append([[BX, BY+.45, .45], [1.1, .5, .45], 0]); suspension(BX, BY+.4, 1.1, .5, 75)
# billard americain : 2,54 x 1,27 m de tapis
QX, QY = -1.0, 2.35; QA, QB = 1.12, .56
box((QX, QY, .775), (QA*2+.06, QB*2+.06, .03), FEUT, 0)
for sy in (-1, 1):
    for sx in (-1, 1): box((QX+sx*QA/2, QY+sy*(QB+.022), .80), (QA-.13, .05, .035), FEUT, .012, seg=2)
    box((QX, QY+sy*(QB+.11), .79), (QA*2+.34, .13, .055), LAMBX, .016, seg=3)
for sx in (-1, 1): box((QX+sx*(QA+.022), QY, .80), (.05, QB*2-.14, .035), FEUT, .012, seg=2); box((QX+sx*(QA+.11), QY, .79), (.13, QB*2+.1, .055), LAMBY, .016, seg=3)
box((QX, QY-QB-.13, .66), (QA*2+.26, .05, .2), LAMBX, .012); box((QX, QY+QB+.13, .66), (QA*2+.26, .05, .2), LAMBX, .012)
for sx in (-1, 1): box((QX+sx*(QA+.13), QY, .66), (.05, QB*2+.26, .2), LAMBY, .012)
with props():
    for sx in (-1, 0, 1):
        for sy in (-1, 1):
            x, y = QX+sx*(QA+.02), QY+sy*(QB+.02+.025*(sx == 0)); lathe((x, y, .70), [(.001, 0), (.05, .01), (.058, .06), (.06, .112)], NOIR, 20); tube([(x+.063*math.cos(t*P/12), y+.063*math.sin(t*P/12), .815) for t in range(24)], .012, CUIRN, 8, True)
    for sx in (-1, 1):
        for sy in (-1, 1): lathe((QX+sx*(QA-.1), QY+sy*(QB-.02), 0), [(.05, 0), (.07, .02), (.07, .05), (.05, .08), (.06, .14), (.085, .3), (.095, .4), (.07, .47), (.06, .5), (.09, .53), (.09, .62)], LAMB, 24)
    for sy in (-1, 1):
        for i in (-3, -2, -1, 1, 2, 3): lathe((QX+i*QA*2/8, QY+sy*(QB+.11), .8176), [(.007, 0), (.001, .0006)], IVOIRE, 4)
COL.append([[QX, QY, .42], [QA+.17, QB+.17, .42], 0]); suspension(QX, QY, 1.7, .5, 120, 1.98)
# ---------------------------------------------------------------- salon
box((4.7, 2.3, .010), (4.2, 3.3, .02), TAPB, .006); box((4.7, 2.3, .014), (3.9, 3.0, .02), TAP, .004)
for (k, m) in ((1.55, TAPB), (1.47, TAP)): box((4.7, 2.3, .0165+.0005*(k < 1.5)), (k*2.3, k*1.7, .02), m, 0)
modele("sofa_three-seat", (7.05, 2.2, 0), P/2, 1.08, 5200); COL.append([[7.05, 2.2, .4], [.5, 1.45, .45], 0])
modele("chair_lounge-midcentury", (4.0, .85, 0), 2.7, 1., 3400); COL.append([[4.0, .85, .4], [.38, .38, .4], 0]); modele("chair_arm-modern", (5.6, .8, 0), -2.9, 1., 3000); COL.append([[5.6, .8, .4], [.38, .42, .4], 0]); modele("ottoman_round", (3.2, 3.15, .02), .5, .95, 1500); COL.append([[3.2, 3.15, .3], [.36, .3, .3], .5])
modele("table_coffee-round", (4.9, 2.35, .02), .3, .92, 2600); COL.append([[4.9, 2.35, .2], [.5, .5, .22], 0])
modele("decor_books", (4.55, 2.6, .47), .5, .5, 1500); modele("plant_table", (5.2, 2.15, .47), 0, 1., 2200)
with props():
    lathe((4.98, 2.62, .47), [(.05, 0), (.075, .004), (.085, .022), (.08, .024), (.068, .01), (.001, .008)], VERRES[1], 24); lathe((4.7, 2.15, .47), [(.034, 0), (.037, .008), (.037, .19), (.03, .225), (.0145, .255), (.0135, .30), (.016, .302), (.016, .315)], VERRES[0], 16)
    # lampadaire arc
    lathe((7.45, .35, 0), [(.17, 0), (.175, .012), (.17, .03), (.03, .045), (.014, .06), (.014, 1.42)], LAITON, 24); lathe((7.45, .35, 1.4), [(.25, 0), (.17, .3), (.167, .3), (.246, .004)], ABAT, 36); lathe((7.45, .35, 1.48), [(.001, 0), (.045, .04), (.001, .1)], AMP, 12)
light('POINT', (7.45, .35, 1.52), 120, "#ffa65c", .1); GLOW.append([[7.45, .35, 1.58], .75, "#ffa85e"])
modele("cabinet_wood-modern", (7.7, -.95, 0), -P/2, .95, 4000); COL.append([[7.7, -.95, .35], [.26, 1.16, .35], 0])
modele("decor_vase-brass", (7.72, -1.8, .646), 0, .62, 1200); modele("decor_vase-ceramic", (7.7, -.05, .646), 0, .7, 900)
with props():   # platine vinyle
    box((7.68, -.9, .70), (.36, .46, .09), LAMBY, .012, seg=2); lathe((7.68, -.93, .746), [(.15, 0), (.15, .012), (.148, .014), (.05, .014)], NOIR, 48); lathe((7.68, -.93, .7605), [(.05, 0), (.001, .0008)], CARTR, 24); tube([(7.8, -.72, .775), (7.79, -.8, .785), (7.75, -.9, .772)], .005, LAITON, 6)
for y, m in ((-1.35, "art_frame-portrait"), (-.55, "art_frame-portrait")): modele(m, (7.99, y, 1.95), P/2, 1.05, 600, mur=7.995)
modele("art_frame-landscape", (7.99, 2.2, 1.98), P/2, 2.0, 600, mur=7.995)
modele("shelf_steel-modern", (3.3, -4.72, 0), 0, .92, 3600) if 0 else None
modele("shelf_steel-frame", (-3.75, -4.7, 0), 0, 1., 1800); COL.append([[-3.75, -4.7, 1.], [.32, .26, 1.], 0]); modele("decor_vase-tall", (-3.8, -4.7, 1.72), 0, .8, 700); modele("decor_books", (-3.98, -4.7, 1.3), 0, .8, 1800)
for y in (-.95, 2.2): light('SPOT', (6.9, y, 3.2), 130, "#ffbf85", .06, rot=(0, -P*.2, 0), spot=80)   # projecteurs a tableaux
for x in (-5.6, 5.6, 3.9): light('SPOT', (x, -4.1, 3.2), 70, "#ffb070", .06, rot=(-P*.13, 0, 0), spot=75)   # lumiere rasante sur la brique
light('AREA', (0, 0, H-.35), 190, "#ffd2a8", 12, size_y=8).visible_glossy = False
# neons sur la brique
NY = -4.93
def enseigne(cx, z, s, m, pique):
    p = []
    for i in range(56): t = 2*P*i/56; x = 16*math.sin(t)**3; y = 13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t); p.append((cx+x*s, NY, z+(-y*s if pique else y*s)))
    tube(p, .0125, m, 10, True)
    if pique: tube([(cx-.13, NY, z-.42), (cx-.04, NY, z-.36), (cx-.005, NY, z-.12)], .0125, m, 10); tube([(cx+.13, NY, z-.42), (cx+.04, NY, z-.36), (cx+.005, NY, z-.12)], .0125, m, 10)
with props():
    enseigne(.1, 2.3, .021, NEONC, True); enseigne(1.2, 2.3, .021, NEONR, False); tube([(2.25, NY, 2.68), (2.52, NY, 2.3), (2.25, NY, 1.92), (1.98, NY, 2.3)], .0125, NEONJ, 10, True)
    for x in (.1, 1.2, 2.25):
        for dz in (-.3, .3): cyl((x, 0, 0), .001, .001, NOIR, 3)
for x, c in ((.1, "#22c8ff"), (1.2, "#ff2a5c"), (2.25, "#ffa21e")): light('AREA', (x, -4.7, 2.3), 20, c, .5, (-P/2, 0, 0)); light('POINT', (x, -4.84, 2.3), 9, c, .16); GLOW.append([[x, -4.86, 2.3], .8, c])
# jukebox
with props():
    JX, JY = -2.45, -4.6
    n = 24; prof = [(-.5, 0)]+[(-.5, z) for z in np.linspace(.1, 1.05, 6)]+[(-.5*math.cos(P*i/n), 1.05+.5*math.sin(P*i/n)) for i in range(1, n)]+[(.5, z) for z in np.linspace(1.05, .1, 6)]+[(.5, 0)]
    def extr(pr, y0, y1, m, e=1.): k = len(pr); v = [(JX+x*e, y0, z*e+(1-e)*.7) for x, z in pr]+[(JX+x*e, y1, z*e+(1-e)*.7) for x, z in pr]; return bevel(obj(v, [tuple(range(k)), tuple(reversed(range(k, 2*k)))]+[(i, i+k, (i+1) % k+k, (i+1) % k) for i in range(k)], m), .012, 2)
    extr(prof, -4.9, -4.38, LAMBX, 1.06); extr(prof, -4.4, -4.355, LAMB, .84)
    for e, m in ((.945, JUKJ), (.89, JUKR)): tube([(JX+x*e, -4.365, z*e+(1-e)*.7) for x, z in prof], .017, m, 10)
    for i in range(9): box((JX, -4.35, .2+i*.055), (.66, .02, .022), LAITON, .008, seg=2)
    box((JX, -4.35, .98), (.62, .02, .34), CREME, .01); box((JX, -4.352, 1.3), (.5, .02, .36), LAMB, .02, seg=2)
    for i in range(4):
        for j in (-1, 1): box((JX+j*.155, -4.337, .87+i*.073), (.28, .006, .055), ETIQ[(i+j) % 2*2], .003)
    lathe((JX, -4.36, 1.28), [(.001, 0)], NOIR, 6) if 0 else None
    o = lathe((0, 0, 0), [(.15, 0), (.15, .01), (.05, .012), (.05, .014), (.001, .015)], NOIR, 40); xf(o, (JX, -4.345, 1.3), 0, P/2)
light('AREA', (JX, -4.2, .95), 14, "#ff7a3c", .8, (-P/2, 0, 0)); COL.append([[JX, -4.62, .75], [.5, .28, .75], 0]); GLOW.append([[JX, -4.25, 1.15], .95, "#ff7a3a"])
# cible de flechettes : cadre seulement, la cible est un objet du jeu
for x, y, m, s in ((-7.35, 4.0, "plant_floor-tall", 1.25), (7.3, 4.15, "plant_floor-tall", 1.2), (3.55, -4.45, "plant_floor-02", 1.15), (-7.4, 2.2, "plant_floor-02", 1.), (7.45, -4.45, "plant_floor-tall", 1.3)): modele(m, (x, y, 0), x*3, s, 5200); COL.append([[x, y, .3], [.22, .22, .4], 0])
# ---------------------------------------------------------------- terrasse
PXA, PXB, PYA, PYB = -5., 5., 9., 13.8
for x0, x1, y0, y1 in ((-11, 11, 5, PYA), (-11, PXA, PYA, PYB), (PXB, 11, PYA, PYB), (-11, 11, PYB, 17)): box(((x0+x1)/2, (y0+y1)/2, -.1), (x1-x0, y1-y0, .2), TERR, 0)
W = .34
for c, s in (((0, PYA, .015), (10+W, W, .05)), ((0, PYB, .015), (10+W, W, .05)), ((PXA, (PYA+PYB)/2, .015), (W, PYB-PYA-W, .05)), ((PXB, (PYA+PYB)/2, .015), (W, PYB-PYA-W, .05))): box(c, s, MARG, .018, seg=3)
BAS = mat("bassin", "terrazzo", "#6fd0d6", .4, sat=0.)
box((0, (PYA+PYB)/2, -1.55), (10, PYB-PYA, .1), BAS, 0)
for c, s in (((0, PYA, -.75), (10, .1, 1.5)), ((0, PYB, -.75), (10, .1, 1.5)), ((PXA, (PYA+PYB)/2, -.75), (.1, PYB-PYA, 1.5)), ((PXB, (PYA+PYB)/2, -.75), (.1, PYB-PYA, 1.5))): box(c, s, BAS, 0)
COL.append([[0, (PYA+PYB)/2, .4], [5, (PYB-PYA)/2, .4], 0])
light('AREA', (0, 11.4, -.35), 170, "#4fd4ff", 8, (P, 0, 0), size_y=3.6); light('AREA', (0, 11.4, -.4), 190, "#59dcff", 8, size_y=3.6)
box((0, 5.35, H+.12), (18, 1.1, .16), POUTX, .02)
for x in (-9.6, 9.6): box((x, 5.05, H/2), (3, .2, H), FACA, 0, col=True)
for x in (-9.2, 9.2):   # appliques sur la facade
    with props(): box((x, 5.2, 2.05), (.09, .1, .26), NOIRM, .01); lathe((x, 5.27, 1.95), [(.03, 0), (.045, .01), (.045, .19), (.03, .2)], AMP, 14)
    light('POINT', (x, 5.42, 2.05), 34, "#ffab62", .05); GLOW.append([[x, 5.3, 2.05], .5, "#ffab62"])
for x0, y0, x1, y1 in ((-11, 17, 11, 17), (-11, 5, -11, 17), (11, 5, 11, 17)):
    L = math.hypot(x1-x0, y1-y0); a = math.atan2(y1-y0, x1-x0); mx, my = (x0+x1)/2, (y0+y1)/2; box((mx, my, 1.02), (L, .09, .045), LAMBX if y0 == y1 else LAMBY, .014, a, seg=2); box((mx, my, .1), (L, .04, .03), NOIRM, 0, a); box((mx, my, .9), (L, .03, .03), NOIRM, 0, a)
    k = int(L/.14)
    with props():
        for i in range(k+1): t = i/k; box((x0+(x1-x0)*t, y0+(y1-y0)*t, .5), (.014, .014, .8), NOIRM, 0, a)
    COL.append([[mx, my, 1.], [L/2, .08, 1.], a])
def transat(x, y, a):
    with props():
        s = len(STATIC)
        for sx in (-1, 1): box((sx*.31, -.05, .27), (.05, 1.9, .06), LAMBY, .014, seg=2); [box((sx*.31, y0, .13), (.05, .05, .26), LAMB, .01) for y0 in (-.85, .75)]
        for i in range(12): box((0, -.92+i*.105, .3), (.62, .075, .02), LAMBX, .006)
        for i in range(5): o = box((0, 0, 0), (.62, .27, .11), LIN, .045, seg=4); xf(o, (0, -.82+i*.275, .37))
        for i in range(3): o = box((0, 0, 0), (.62, .27, .11), LIN, .045, seg=4); xf(o, (0, .50+.235*i, .44+.15*i), 0, .57)
        o = box((0, 0, 0), (.44, .2, .12), VELV, .055, seg=4); xf(o, (0, .93, .82), 0, .57)
        M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(a, 4, 'Z')
        for o in STATIC[s:]: o.data.transform(M)
    COL.append([[x, y, .3], [.4, 1., .3], a])
for x in (-3.6, -2.2, 2.2, 3.6): transat(x, 15.3, .06*x)
modele("table_side-low", (-2.9, 15.6, 0), 0, .8, 700); modele("table_side-low", (2.9, 15.6, 0), 0, .8, 700); modele("outdoor_table-set", (-7.6, 6.9, 0), .3, 1.1, 5600); COL.append([[-7.6, 6.9, .4], [.6, 1., .4], .3]); modele("outdoor_table-set", (7.8, 11.4, 0), -.2, 1.1, 5600); COL.append([[7.8, 11.4, .4], [.6, 1., .4], -.2])
for x, y, a in ((-10.5, 9.5, P/2), (-10.5, 12.2, P/2), (10.5, 9.3, P/2), (6.2, 16.5, 0), (-6.2, 16.5, 0)): modele("planter_box-long", (x, y, 0), a, 1., 1400); COL.append([[x, y, .22], [.62, .24, .22], a]); [modele("plant_floor-02", (x+math.cos(a)*d, y+math.sin(a)*d, .12), d*9+x, .95, 2200, garde="leaves") for d in (-.36, .02, .4)]
# palmiers : palmes decoupees en folioles
def palme(base, a, el, L, m, droop, n=17):
    v, f = [], []; p = Vector(base); d = el; tw = random.uniform(-.25, .25)
    for i in range(n+1):
        t = i/n; di = Vector((math.cos(a)*math.cos(d), math.sin(a)*math.cos(d), math.sin(d))); s = Vector((-math.sin(a), math.cos(a), 0)); up = s.cross(di).normalized()*-1 if s.cross(di).z < 0 else s.cross(di).normalized()
        if i > 1:
            ll = L*.36*math.sin(P*min(1, t*.86+.1))**.7
            for sg in (-1, 1):
                w = .019*(1.2-t*.5); q = (s*sg*math.cos(.55)+di*.62+up*(.18-.1*t)).normalized(); tip = p+q*ll+Vector((0, 0, -ll*(.34+.25*t))); mid = p+q*ll*.5+Vector((0, 0, -ll*.06)); k = len(v)
                v += [tuple(p-di*w), tuple(p+di*w), tuple(mid+di*w*1.1), tuple(mid-di*w*1.1), tuple(tip)]; f += [(k, k+1, k+2, k+3), (k+3, k+2, k+4)]
        p = p+di*(L/n); d -= droop/n*(1.2+t)
    obj(v, f, m, smooth=True)
    p = Vector(base); d = el; pts = []
    for i in range(n+1): t = i/n; pts.append(tuple(p)); p = p+Vector((math.cos(a)*math.cos(d), math.sin(a)*math.cos(d), math.sin(d)))*(L/n); d -= droop/n*(1.2+t)
    tube(pts[::2], .011, m, 5)
def palmier(x, y, h, bend):
    pts = [(x+bend*(i/12)**2, y, h*i/12) for i in range(13)]
    with props():
        for i in range(12):
            r0 = .15-.055*i/12+.07*math.exp(-i*1.2); a, b = pts[i], pts[i+1]; o = lathe((0, 0, 0), [(r0*.92, 0), (r0*1.1, h/12*.8), (r0*1.14, h/12*.95), (r0*.9, h/12)], TRONC, 12); o.data.transform(Matrix.Translation(a) @ Matrix.Rotation(math.atan2(b[0]-a[0], h/12), 4, 'Y'))
        for i in range(19): palme((pts[-1][0]+.05*math.cos(i*2.4), y+.05*math.sin(i*2.4), h), i*2.4, random.uniform(-.1, 1.15), random.uniform(1.5, 2.1), FEUIL, random.uniform(.9, 1.5))
        lathe((x, y, 0), [(.42, 0), (.5, .03), (.6, .45), (.65, .47), (.65, .53), (.58, .53), (.56, .42), (.001, .42)], POT, 36)
    COL.append([[x, y, .5], [.5, .5, .5], 0])
palmier(-9.2, 14.8, 4.4, .7); palmier(9.3, 15.2, 4.8, -.8); palmier(-9.9, 7.6, 3.7, .4); palmier(9.7, 7.6, 4.0, -.3)
for y0, xa, xb in ((7.0, -8., 8.), (15.6, -9., 9.)):
    pts = []
    for i in range(65): t = i/64; u = (t*4) % 1; pts.append((xa+(xb-xa)*t, y0+.4*math.sin(t*9), 3.2-.45*4*u*(1-u)))
    with props():
        tube(pts, .007, NOIR, 5)
        for i in range(4, 64, 4):
            p = pts[i]; lathe((p[0], p[1], p[2]-.05), [(.014, 0), (.014, .045)], NOIR, 8); lathe((p[0], p[1], p[2]-.125), [(.001, 0), (.024, .014), (.031, .035), (.026, .06), (.013, .08)], AMP, 12); GLOW.append([[p[0], p[1], p[2]-.09], .28, "#ffb878"])
            if i % 8 == 0: light('POINT', (p[0], p[1], p[2]-.2), 24, "#ffb06a", .04)
        for x in (xa, 0, xb):
            if y0 > 10: cyl((x, y0+.4*math.sin((x-xa)/(xb-xa)*9), 0), .025, 3.2, NOIRM, 10)
light('SUN', (0, 0, 10), .16, "#7fa4ff", rot=(math.radians(40), math.radians(15), 0))
scn.world = D.worlds.new("w"); scn.world.use_nodes = True; nt = scn.world.node_tree
bg = nt.nodes.get("Background") or nt.nodes.new("ShaderNodeBackground"); ow = nt.nodes.get("World Output") or nt.nodes.new("ShaderNodeOutputWorld"); nt.links.new(bg.outputs[0], ow.inputs[0]); bg.inputs[0].default_value = (.016, .026, .062, 1); bg.inputs[1].default_value = 1.
for o in STATIC+PROPS:
    if "modele" not in o.data: deplier(o)
json.dump({"col": COL, "glow": GLOW, "seats": SEATS, "billard": [QX, QY, .79, QA, QB]}, open(OUT+"/villa.json", "w"))
tr = lambda l: sum(len(p.vertices)-2 for o in l for p in o.data.polygons)
print("surfaces", len(STATIC), tr(STATIC), "objets", len(PROPS), tr(PROPS))
scn.render.engine = 'CYCLES'; scn.cycles.device = 'CPU'; scn.cycles.max_bounces = 6; scn.cycles.diffuse_bounces = 5; scn.cycles.sample_clamp_indirect = 6; scn.cycles.caustics_reflective = False; scn.cycles.caustics_refractive = False
if os.path.exists(OUT+"/ciel.exr"):
    e = nt.nodes.new("ShaderNodeTexEnvironment"); e.image = D.images.load(OUT+"/ciel.exr"); nt.links.new(e.outputs[0], bg.inputs[0])
if __name__ == "__main__" and sys.argv[1] == "apercu":
    scn.render.resolution_x, scn.render.resolution_y = 800, 450; scn.cycles.samples = 12; scn.cycles.use_denoising = True; scn.view_settings.view_transform = 'AgX'; scn.view_settings.look = 'AgX - Medium High Contrast'; scn.view_settings.exposure = .5
    V = {"a": ((-3.0, 4.6, 1.8), (1.6, -3.4, 1.05)), "b": ((6.4, 4.3, 1.8), (-5.4, -1.8, 1.1)), "c": ((-2.6, -2.8, 1.5), (-6.6, -.4, 1.25)), "d": ((3, 16.6, 1.9), (-1.2, 3, 1.1)), "e": ((2.2, 4.6, 1.6), (7, .6, .8)), "f": ((-7.5, 5.8, 1.8), (3.5, 14, .4)), "h": ((3.4, 1.6, 1.7), (8, 1.2, 1.2)), "i": ((4.4, -.6, 1.6), (8, -.9, 1.1)), "j": ((-8.4, 11, 1.4), (-10.5, 9.5, .3)), "g": ((-3.4, .6, 1.5), (0, -5, 1.5))}
    for k in sys.argv[2:]: camera(*V[k]); scn.render.filepath = f"{OUT}/ap_{k}.jpg"; scn.render.image_settings.file_format = 'JPEG'; bpy.ops.render.render(write_still=True)
