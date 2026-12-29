"""Le quartier : la rue en boucle, la station et son night shop, les voisins, l'allee qui mene a la terrasse. La villa sert de decor et de source de lumiere.
SCENE=quartier OUT= TEX= python cuisson.py prep, puis surf/obj/sonde/cube et export.py comme pour la villa."""
import sys, os
_av = sys.argv[:]; sys.argv = ["villa", "rien"]
from villa import *
from villa import P, H
from mathutils.geometry import tessellate_polygon
sys.argv = _av; VILLA = STATIC+PROPS; STATIC.clear(); PROPS.clear(); COL.clear(); GLOW.clear(); R_ = random.Random(21); SOLS = []; ARBRES = []
# deux villa deja faits : on retire du decor ce que le quartier remplace
SRC["uni"] = None; TILES.append("uni")
for k, l in (("herbe", 2.6), ("asphalte", 2.2), ("gravier", 1.5)): SRC[k] = ("sol-"+k, l, 'u'); TILES.append(k)
def dans(o, a, b): c = sum((v.co for v in o.data.vertices), Vector())/max(len(o.data.vertices), 1); return all(a[i] <= c[i] <= b[i] for i in range(3))
for o in list(VILLA):
    m = o.data.materials[0].name if o.data.materials else ""
    if dans(o, (6.4, 10, -.05), (9.2, 12.8, 1.4)) or dans(o, (9.9, 8.4, -.05), (11, 10.2, 1.6)) or dans(o, (10.9, 5.05, .02), (11.1, 13.4, 1.2)) or (m[:4] in ("feui", "tron", "pot") and dans(o, (7.2, 5.4, 0), (12, 9.9, 6))): VILLA.remove(o); D.objects.remove(o)
HERBE = mat("herbe", "herbe", "#b9c493", 1., sat=.8); ASPH = mat("asphalte", "asphalte", "#a7a6ab", .74, sat=.4); GRAV = mat("gravier", "gravier", "#e2d3bb", 1., sat=.7); TROT = mat("trottoir", "dalle", "#c9c2b6", .9, sat=.35, taille=2.); BORD = mat("bordure", "beton", "#cfcac0", .9, sat=.2); LIGNE = mat("ligne", "beton", "#f2eee2", .8, sat=0.)
ENDU = mat("enduit", "platre", "#f2e4cd", .95, sat=.3, taille=3.); LATTE = mat("latte", "chene", "#b98755", .8, grain='z'); TUILE = mat("tuile", "ardoise", "#8f8a92", .9, sat=.3, taille=1.6); TUILES = [TUILE, mat('tuile1', 'ardoise', '#c8674a', .9, sat=.15, taille=1.6), mat('tuile2', 'ardoise', '#a9573f', .9, sat=.15, taille=1.6), mat('tuile3', 'ardoise', '#b98a63', .9, sat=.2, taille=1.6)]; LAMBZ = mat('lambrisz', 'noyer', '#a8764c', .7, grain='z'); PORTEV = mat("portevilla", "noyer", "#7fae9d", .6, sat=.1, grain='z')
VITRE = mat("vitrechaude", None, "#ffb566", .2, emit=2.6); VITRF = mat("vitrefroide", None, "#8fd4ff", .2, emit=2.2); NUITV = mat("vitrenoire", None, "#0d1524", .06); BRV = [mat("briqueverre%d" % i, None, c, .15, emit=e) for i, (c, e) in enumerate((("#ffb36a", 1.0), ("#ffc27e", 1.3), ("#f0a058", .8)))]; LEDB = mat("ledblanche", None, "#eef6ff", emit=9.); ROUGE = mat("rougestation", None, "#c62f26", .3); CREM2 = mat("cremestation", None, "#f2e8d2", .35); VERT2 = mat("vertstation", None, "#1f6f66", .35)
FEU = [mat("feuillage%d" % i, None, c, .7) for i, c in enumerate(["#3f6b2c", "#567d35", "#2c5230", "#7a7a35"])]; SOMBRE = mat("feuillesombre", None, "#16240f", 1.); ECORCE = mat("ecorce", "ardoise", "#a58a70", 1., sat=.4, taille=.7); INOX = mat("inoxq", None, "#b9bec4", .3, metal=1.)
POIDS = {"herbe": .34, "asphalte": .9, "gravier": 1.1, "trottoir": .8, "bordure": .4, "ligne": .4, "enduit": .6, "tuile": .3, "tuile1": .3, "tuile2": .3, "tuile3": .3, "carreau": 1.1, "latte": .6}
# ---------------------------------------------------------------- sols
CX, CY, HX, HY, RC = 0., -38.5, 62., 20., 14.   # axe de la rue : un anneau aux coins ronds
def anneau(e, n=14):
    q = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, P/2), (-1, -1, P), (1, -1, 1.5*P)):
        for i in range(n+1): a = a0+P/2*i/n; q.append((CX+sx*(HX-RC)+(RC+e)*math.cos(a), CY+sy*(HY-RC)+(RC+e)*math.sin(a)))
    r = []   # les cotes droits aussi sont decoupes : la lumiere et les marquages suivent
    for i in range(len(q)):
        a, b = q[i], q[(i+1) % len(q)]; k = max(1, round(math.dist(a, b)/4)) if (i+1) % (n+1) == 0 else 1; r += [(a[0]+(b[0]-a[0])*j/k, a[1]+(b[1]-a[1])*j/k) for j in range(k)]
    return r
def anneaux(*es):   # memes subdivisions pour des rayons differents
    q = [anneau(0)]; base = q[0]; N = len(base); out = []
    for e in es:
        l = []
        for i in range(N):
            a, b = Vector(base[i-1]), Vector(base[(i+1) % N]); t = (b-a).normalized(); l.append((base[i][0]+t.y*e, base[i][1]-t.x*e))
        out.append(l)
    return out
def bande(a, b, za, zb, m, sol=True):
    n = len(a); o = obj([(x, y, za) for x, y in a]+[(x, y, zb) for x, y in b], [(i, (i+1) % n, n+(i+1) % n, n+i)[::-1] for i in range(n)], m); 
    if o.data.polygons[0].normal.z < -.1: o.data.flip_normals()
    if sol: SOLS.append(o)
    return o
Zr = -.10; r0, r1, t0, t1, b0, b1 = anneaux(-3.5, 3.5, -5.3, 5.3, -3.66, 3.66)
bande(r0, r1, Zr, Zr, ASPH)
for a, b, c in ((r0, b0, t0), (r1, b1, t1)): bo = bande(a, a, Zr, .005, BORD, False); a is r0 and bo.data.flip_normals(); bande(a, b, .005, .005, BORD); bande(b, c, 0., 0., TROT)
def polygone(ext, trous, z, m, sol=True):
    l = [[Vector((x, y, 0)) for x, y in p] for p in [ext]+trous]; v = [q for p in l for q in p]; f = [t if (v[t[1]]-v[t[0]]).cross(v[t[2]]-v[t[0]]).z > 0 else t[::-1] for t in tessellate_polygon(l)]; o = obj([(q.x, q.y, z) for q in v], f, m)
    if sol: SOLS.append(o)
    return o
ZH = -.05
def rect(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
polygone(t0, [], ZH, HERBE); polygone(rect(-88, -84, 88, -5.15), [t1], ZH, HERBE); polygone(rect(-88, -5.15, -11, 17.2), [], ZH, HERBE); polygone(rect(11, -5.15, 88, 17.2), [], ZH, HERBE); polygone(rect(8.2, -5.15, 11, 5.05), [], ZH, HERBE); polygone(rect(-11, -5.15, -8.2, 5.05), [], ZH, HERBE)
# l'allee : de la rue a la terrasse, avec une cour devant la porte
ALLEE = [(-8.6, -13.2), (17.2, -13.2), (17.2, 14.2), (11., 14.2), (11., -7.4), (-.2, -7.4), (-.2, -5.3), (-2., -5.3), (-2., -7.4), (-8.6, -7.4)]
polygone(ALLEE, [], -.015, GRAV)
for a, b in zip(ALLEE[1:], ALLEE[2:]+ALLEE[:1]):
    if a[0] == b[0] == 11. or b == (17.2, -13.2) or (a[1] == -5.3 and b[1] == -5.3): continue
    L = math.dist(a, b); box(((a[0]+b[0])/2, (a[1]+b[1])/2, 0), (L, .06, .05), NOIRM, 0, math.atan2(b[1]-a[1], b[0]-a[0]))
def bateau(x0, x1, y, s):   # le trottoir s'abaisse
    o = obj([(x0, y, .012), (x1, y, .012), (x1+.3, y+s*.55, Zr+.02), (x0-.3, y+s*.55, Zr+.02)], [(0, 1, 2, 3)], BORD)
    if o.data.polygons[0].normal.z < 0: o.data.flip_normals()
    SOLS.append(o)
bateau(-7.8, 17., -15., -1); bateau(-44, -30, -22., 1); bateau(-24, -12, -22., 1)
# marquages
l0, l1, l2, l3 = anneaux(-.06, .06, -3.3, -3.2)
for i in range(0, len(l0), 2):
    j = (i+1) % len(l0); a, b, c, d = l0[i], l1[i], l1[j], l0[j]; k = .55; mix = lambda p, q: (p[0]+(q[0]-p[0])*k, p[1]+(q[1]-p[1])*k); o = obj([(*a, Zr+.006), (*b, Zr+.006), (*mix(b, c), Zr+.006), (*mix(a, d), Zr+.006)], [(0, 1, 2, 3)], LIGNE)
    if o.data.polygons[0].normal.z < 0: o.data.flip_normals()
for i in range(7): box((-9.8+0*i, -21.4+i*.95, Zr+.004), (2.6, .5, .008), LIGNE, 0)   # passage devant la villa
# ---------------------------------------------------------------- vegetation
VERT = []   # ce que le jeu habille de feuilles : b boule, h haie ou lierre
def touffe(c, rx, ry, rz, nb=0, t=0, r=None, mats=(0,), g=0, coeur=.80):
    v = []; ico = bmesh.new(); bmesh.ops.create_icosphere(ico, subdivisions=2 if rx > .5 else 1, radius=1.)
    for q in ico.verts: k = coeur+.10*math.sin(q.co.x*5+c[0])+.08*math.sin(q.co.y*6+c[1]*2)+.06*math.sin(q.co.z*7); v.append((c[0]+q.co.x*rx*k, c[1]+q.co.y*ry*k, c[2]+q.co.z*rz*k))
    f = [[q.index for q in p.verts] for p in ico.faces]; ico.free(); obj(v, f, SOMBRE, smooth=True); VERT.append(["b", [round(float(k), 3) for k in (*c, rx, ry, rz)], g, mats[0]])
def arbre(x, y, h, r0, g):
    r = random.Random(g); k = r.uniform(-.25, .25)
    with props():
        tr = [(x+k*(i/6)**2, y+k*.5*(i/6), h*.62*i/6-.1) for i in range(7)]
        for i in range(6): tube([tr[i], tr[i+1]], .15*r0/1.7*(1.12-i*.09), ECORCE, 9)
        for i in range(5): a = i*1.256+g; tube([(x+.30*math.cos(a), y+.30*math.sin(a), -.12), (x+.12*math.cos(a), y+.12*math.sin(a), .10), (x+.05*math.cos(a), y+.05*math.sin(a), .45)], .055, ECORCE, 6)
        som = Vector(tr[-1]); boules = [(som+Vector((0, 0, r0*.62)), r0*.80)]
        for i in range(6): a = i*2*P/6+r.uniform(-.35, .35); d = r0*r.uniform(.55, .80); boules.append((som+Vector((d*math.cos(a), d*math.sin(a), r.uniform(-.30, .50)*r0)), r0*r.uniform(.42, .62)))
        for c, q in boules: tube([tuple(som-Vector((0, 0, .6))), tuple(som.lerp(c, .5)+Vector((0, 0, .05))), tuple(c)], .05, ECORCE, 6); touffe(tuple(c), q, q, q*.80, mats=(g % 4,))
    COL.append([[x, y, 1.4], [.17, .17, 1.4], 0]); ARBRES.append([x, y])
def cypres(x, y, h, g):
    with props():
        tube([(x, y, -.1), (x, y, .7)], .10, ECORCE, 8); n = 6
        for i in range(n): t = i/(n-1); q = .62*(1-t)**.75*(.55+.45*min(1, t*5))+.10; touffe((x, y, .55+h*.92*t), q, q, h/n*.85, mats=(g % 3,), g=1)
    COL.append([[x, y, 1.], [.35, .35, 1.], 0])
def haie(x0, y0, x1, y1, h, e, g, z=0., noyau=True):
    L = math.dist((x0, y0), (x1, y1)); a = math.atan2(y1-y0, x1-x0); c, s = math.cos(a), math.sin(a); mx, my = (x0+x1)/2, (y0+y1)/2; VERT.append(["h", [round(float(k), 3) for k in (mx, my, z, L, e, h, a)], 2, g % 4])
    if not noyau: return
    with props():
        n = max(2, int(L/.8)); v, f = [], []; prof = [(-e*.42, 0), (-e*.44, h*.5), (-e*.34, h*.88), (0, h*.93), (e*.34, h*.88), (e*.44, h*.5), (e*.42, 0)]
        for i in range(n+1):
            for u, q in prof: w = .04*math.sin(i*2.3+q*4+u*9); t = -L/2+L*i/n; v.append((mx+c*t-s*(u+w), my+s*t+c*(u+w), z+q+w*.8))
        k = len(prof)
        for i in range(n):
            for j in range(k-1): f.append((i*k+j, i*k+j+1, (i+1)*k+j+1, (i+1)*k+j))
        f += [tuple(range(k)), tuple(reversed(range(n*k, n*k+k)))]; obj(v, f, SOMBRE, smooth=True)
    COL.append([[mx, my, z+h/2], [L/2, e*.42, h/2], a])
for l in D.lights:
    if l.type == "SUN": l.energy = .7
# ---------------------------------------------------------------- lampadaires
def lampadaire(x, y, a, e=430):
    c, s = math.cos(a), math.sin(a)
    with props():
        lathe((x, y, 0), [(.17, 0), (.17, .03), (.10, .07), (.085, .5), (.065, .56), (.05, .9), (.04, 4.3), (.05, 4.32), (.05, 4.36), (.001, 4.4)], NOIRM, 14)
        tube([(x, y, 4.2)]+[(x+c*1.15*math.sin(t*P/2), y+s*1.15*math.sin(t*P/2), 4.2+.42*math.sin(t*P)) for t in np.linspace(.12, 1, 9)], .022, NOIRM, 8); q = (x+c*1.15, y+s*1.15, 3.92); lathe(q, [(.20, .02), (.21, .06), (.10, .2), (.03, .29), (.001, .30)], NOIRM, 18); lathe((q[0], q[1], q[2]-.03), [(.001, -.07), (.09, -.055), (.145, -.01), (.15, .05)], AMP, 16)
    light('SPOT', (q[0], q[1], q[2]-.12), e*6, "#ffb468", .14, spot=150); GLOW.append([[q[0], q[1], q[2]-.06], 1.5, "#ffb060"]); COL.append([[x, y, 1.2], [.1, .1, 1.2], 0])
T1 = anneaux(4.3)[0]; T0 = anneaux(-4.3)[0]; per = [0]
for i in range(len(T1)): per.append(per[-1]+math.dist(anneau(0)[i], anneau(0)[(i+1) % len(T1)]))
def sur(l, d):
    d %= per[-1]; i = max(k for k in range(len(l)) if per[k] <= d); t = (d-per[i])/(per[i+1]-per[i]); a, b = l[i], l[(i+1) % len(l)]; return a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t
NL = 24
for i in range(NL):
    d = per[-1]*(i+.35)/NL; ex = i % 2 == 0; x, y = sur(T1 if ex else T0, d); x2, y2 = sur(T0 if ex else T1, d)
    if -9 < x < 18 and ex and y > -20: x = -9.6 if x < 4 else 18.2
    lampadaire(x, y, math.atan2(y2-y, x2-x))
# ---------------------------------------------------------------- la villa vue de la rue
YF = -5.2; PX, PL, PH = -1.1, 1.12, 2.16   # porte
for x0, x1, z0, z1 in ((-8.32, PX-PL/2, 0, 3.62), (PX+PL/2, 8.32, 0, 3.62), (PX-PL/2, PX+PL/2, PH, 3.62)): box(((x0+x1)/2, YF-.06, (z0+z1)/2), (x1-x0, .12, z1-z0), ENDU, 0)
for s in (-1, 1): box((s*8.26, 0, 1.81), (.12, 10.5, 3.62), ENDU, 0); COL.append([[s*8.26, 0, 1.8], [.08, 5.25, 1.8], 0])
box((0, -.25, 3.72), (18.4, 12.1, .2), LATTE, .01); box((0, -.25, 3.86), (18.5, 12.2, .10), NOIRM, .01)
for i in range(26):
    x = PX-1.52+i*.12
    if abs(x-PX) > PL/2+.02: box((x, YF-.14, 1.81), (.055, .05, 3.6), LATTE, .008)
    else: box((x, YF-.14, (PH+3.62)/2+.03), (.055, .05, 3.62-PH-.06), LATTE, .008)
for s in (-1, 1): box((PX+s*(PL/2-.03), -5.11, PH/2), (.06, .46, PH), NOIRM, .006)   # encadrement, des deux cotes du mur
box((PX, -5.11, PH-.03), (PL, .46, .06), NOIRM, .006); box((PX, -5.12, .004), (PL, .5, .02), MARG, .004); box((PX, -6.05, .01), (2.2, 1.5, .05), MARG, .014, seg=2)
box((PX, -5.95, 2.62), (2.5, 1.3, .09), NOIRM, .01); box((PX, -5.95, 2.565), (2.3, 1.1, .02), CHAUD, 0); light('AREA', (PX, -5.95, 2.54), 60, "#ffb069", 1., size_y=1.); GLOW.append([[PX, -6.0, 2.5], 1.1, "#ffb060"])
# porte de garage et mur de briques de verre
for i in range(5): box((-5.6, YF-.13, .24+i*.47), (4.1, .05, .455), PORTEV, .012, seg=2)
box((-5.6, YF-.12, 2.45), (4.3, .1, .1), NOIRM, .008); [box((-5.6+s*2.12, YF-.12, 1.2), (.1, .1, 2.45), NOIRM, .008) for s in (-1, 1)]
for i in range(16):
    for j in range(7): box((2.3+i*.27, YF-.125, .95+j*.27), (.25, .07, .25), BRV[(i*7+j*3+i*j) % 3], .03, seg=2)
box((4.33, YF-.12, .78), (4.5, .12, .06), NOIRM, .008); box((4.33, YF-.12, 2.76), (4.5, .12, .06), NOIRM, .008); light('AREA', (4.33, YF-.3, 1.8), 34, "#ffb469", 4.2, (P/2, 0, 0), size_y=1.8)
for x in (-7.95, -3.2, 1.2, 7.4):
    with props(): box((x, YF-.17, 2.35), (.1, .1, .3), NOIRM, .012); lathe((x, YF-.20, 2.52), [(.028, 0), (.045, .012), (.045, .10), (.03, .12)], AMP, 12); lathe((x, YF-.20, 2.10), [(.03, 0), (.045, .012), (.045, .07)], AMP, 12)
    light('SPOT', (x, YF-.24, 2.62), 46, "#ffab62", .04, (P-.12, 0, 0), 95); light('SPOT', (x, YF-.24, 2.06), 60, "#ffab62", .04, (.12, 0, 0), 95); GLOW.append([[x, YF-.24, 2.35], .7, "#ffab62"])
FONTE = {}
def texte(s, h, m, p, rz=0., ep=.04, police="sansita-noir-italique", rx=P/2):
    f = FONTE.get(police) or FONTE.setdefault(police, D.fonts.load(sorted(glob.glob(os.path.dirname(os.path.abspath(__file__))+"/../polices/"+police+".ttf"))[0])); c = D.curves.new("t", 'FONT'); c.body = s; c.font = f; c.size = h; c.extrude = ep/2; c.align_x = 'CENTER'; c.align_y = 'CENTER'; c.resolution_u = 3 if police[:4] == 'sans' else 1; o = D.objects.new("t", c); scn.collection.objects.link(o); me = D.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); D.objects.remove(o)
    q = D.objects.new("texte", me); q.data.transform(Matrix.Translation(p) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(rx, 4, 'X')); link(q, m); return q
with props():   # plantes de la cour, boite aux lettres
    for x in (PX-1.9, PX+1.9): lathe((x, -5.95, 0), [(.25, 0), (.29, .02), (.34, .5), (.36, .52), (.36, .56), (.31, .56), (.30, .48), (.001, .48)], POT, 28); COL.append([[x, -5.95, .5], [.33, .33, .5], 0]); touffe((x, -5.95, 1.0), .42, .42, .52, 260, .15, R_, (0, 1))
    box((-9.2, -12.2, .55), (.07, .07, 1.1), NOIRM, .01); box((-9.2, -12.2, 1.2), (.24, .42, .28), ROUGE, .05, seg=4); box((-9.33, -12.2, 1.26), (.012, .26, .03), NOIR, .004)
haie(-9.4, -5.6, -9.4, -11.6, 1.1, .7, 3); haie(17.9, -12.6, 17.9, 14.4, 1.7, .8, 4); haie(1.5, -6.6, 8.2, -6.6, .55, .55, 5); haie(8.62, -4.8, 8.62, 4.6, .8, .5, 6); haie(-24., -12.4, -10.2, -12.4, 1.1, .7, 7)
for y in (-9., -3., 3., 8.6):   # bornes de l'allee
    with props(): lathe((17.05, y, 0), [(.05, 0), (.05, .5), (.001, .52)], NOIRM, 12); lathe((17.05, y, .36), [(.052, 0), (.052, .07)], AMP, 12)
    light('POINT', (16.93, y, .4), 9, "#ffb266", .04); GLOW.append([[17.0, y, .4], .3, "#ffb266"])
for y in (-3.4, 0., 3.4):   # appliques du pignon, cote allee
    with props(): box((8.36, y, 2.3), (.1, .1, .3), NOIRM, .012); lathe((8.40, y, 2.05), [(.03, 0), (.045, .012), (.045, .07)], AMP, 12)
    light('SPOT', (8.46, y, 2.0), 90, "#ffab62", .04, (0, -.25, 0), 120); GLOW.append([[8.46, y, 2.12], .7, "#ffab62"])
for z, w, m in ((1.02, .09, LAMBY), (.9, .03, NOIRM), (.1, .04, NOIRM)): box((11, 15.2, z), (w, 3.7, .045 if m == LAMBY else .03), m, .008)   # garde-corps raccourci : la terrasse s'ouvre sur l'allee
for y in (13.35, 5.12): box((11, y, .55), (.09, .09, 1.1), LAMBZ, .012, seg=2)
COL.append([[11, 15.2, 1.], [.08, 1.85, 1.], 0])
# tremplin de fortune au bord du bassin : deux planches et des casiers a biere
for dy in (-.62, .62): o = box((0, 0, 0), (2.9, .5, .05), POUT, .008); xf(o, (6.85, 11.4+dy, .29), 0, 0, .19); 
for x, h in ((6.0, .42), (6.9, .24)): box((x, 11.4, h/2), (.34, 1.7, h), CARTR, .012)
RAMPE = [[6.85, 11.4, .275], [1.45, .95, .04], .19]
# ---------------------------------------------------------------- station et night shop
SX, SY = -28., -31.
polygone(rect(-46, -45.6, -10, -23.65), [], -.012, mat("dallestation", "beton", "#f3efe8", .8, sat=.2, taille=3.)); POIDS["dallestation"] = .9
def poteau(x, y): box((x, y, 2.2), (.34, .34, 4.4), CREM2, .05, col=True, seg=3); box((x, y, .5), (.36, .36, .9), ROUGE, .05, seg=3); box((x, y, .06), (.9, .9, .14), BORD, .03)
for x in (SX-5, SX+5): poteau(x, SY)
box((SX, SY, 4.62), (17., 8.4, .52), CREM2, .10, seg=3); box((SX, SY, 4.80), (17.06, 8.46, .09), ROUGE, .02); box((SX, SY, 4.44), (17.06, 8.46, .05), LEDB, .01)
for ix in range(5):
    for iy in (-1, 1): box((SX-6.4+ix*3.2, SY+iy*2.1, 4.35), (1.5, .8, .02), LEDB, 0)
for ix in (-1, 1): light('AREA', (SX+ix*4, SY, 4.3), 330, "#e6f1ff", 6, size_y=5)
texte("LE DERNIER PLEIN", .62, ROUGE, (SX, SY+4.27, 4.62), P, .05); texte("LE DERNIER PLEIN", .62, ROUGE, (SX, SY-4.27, 4.62), 0, .05)
def pompe(x, y):
    s = len(STATIC); box((0, 0, .08), (1.7, .9, .16), BORD, .03, seg=2); box((0, 0, .95), (.86, .46, 1.55), CREM2, .07, seg=4); box((0, 0, 1.86), (.92, .52, .3), ROUGE, .09, seg=4)
    for sy in (-1, 1):
        box((0, sy*.232, 1.36), (.6, .02, .34), NOIR, .02, seg=2); box((0, sy*.243, 1.40), (.5, .012, .12), VITRE, .004); box((0, sy*.243, 1.25), (.32, .012, .08), VITRE, .004); box((0, sy*.235, .72), (.6, .02, .55), VERT2, .02, seg=2)
        for k in (-1, 0, 1): box((k*.17, sy*.247, 1.03), (.11, .012, .07), (ROUGE, CREME, VERT2)[k+1], .01)
        box((.47, sy*.12, 1.15), (.08, .10, .26), NOIR, .02, seg=2); tube([(.5, sy*.12, 1.02), (.62, sy*.12, .7), (.60, sy*.14, .38), (.52, sy*.16, .30), (.45, sy*.18, .55)], .014, NOIR, 7)
    for o in STATIC[s:]: xf(o, (x, y, 0))
    COL.append([[x, y, 1.], [.5, .3, 1.], 0]); COL.append([[x, y, .08], [.85, .45, .08], 0])
with props():
    for x in (SX-3.1, SX+3.1): pompe(x, SY)
    # totem
    box((-46.4, -25.4, 2.4), (.5, 1.7, 4.8), CREM2, .08, seg=3); COL.append([[-46.4, -25.4, 2.4], [.25, .85, 2.4], 0])
    for s in (-1, 1):
        a = s*P/2; X = -46.4+s*.27; box((X, -25.4, 4.1), (.03, 1.5, .8), ROUGE, .02); texte("24/24", .42, CREM2, (X+s*.02, -25.4, 4.1), a, .02)
        for i, (n, q) in enumerate((("SUPER", "1.69"), ("MOJITO", "0.95"), ("PIPI", "0.50"))): box((X, -25.4, 3.2-i*.62), (.03, 1.5, .5), NOIR, .02); texte(n, .20, CREME, (X+s*.02, -25.4-s*.36, 3.2-i*.62), a, .01); texte(q, .30, VITRE, (X+s*.02, -25.4+s*.38, 3.2-i*.62), a, .01)
light('AREA', (-46.4, -23.6, 2.6), 30, "#ffd0a0", 1.4, (P/2, 0, 0), size_y=3.)
# boutique : x -36..-20, y -45..-38.4
BX0, BX1, BYA, BYB, BH = -36., -20., -45., -38.4, 3.3; CARR = mat("carreau", "terrazzo", "#dcd6cc", .35, sat=.3); bx, by = (BX0+BX1)/2, (BYA+BYB)/2
o = box((bx, by, -.045), (BX1-BX0, BYB-BYA, .1), CARR, 0); SOLS.append(o)
box((bx, BYA-.1, BH/2), (BX1-BX0+.4, .2, BH), ENDU, 0, col=True); [box((x, by, BH/2), (.2, BYB-BYA+.2, BH), ENDU, 0, col=True) for x in (BX0-.1, BX1+.1)]
box((bx, by, BH+.05), (BX1-BX0+.4, BYB-BYA+.4, .1), ENDU, 0); box((bx, by+.2, BH+.42), (BX1-BX0+.7, BYB-BYA+.8, .66), CREM2, .06, seg=3); box((bx, BYB+.62, BH+.2), (BX1-BX0+.72, .03, .06), LEDB, 0)
texte("NIGHT SHOP", .60, NEONC, (bx-2.6, BYB+.68, BH+.46), P, .05); texte("ouvert la nuit", .34, NEONJ, (bx+3.6, BYB+.68, BH+.44), P, .03); light('AREA', (bx-2.6, BYB+1.0, BH+.4), 36, "#22c8ff", 4., (P/2, 0, 0), size_y=.5); GLOW.append([[bx+2.6, BYB+.8, BH+.46], 1.6, "#22c8ff"])
DX = bx   # entree au milieu, sans porte
for x in np.linspace(BX0, BX1, 9):
    if abs(x-DX) > 1.2: box((x, BYB, BH/2), (.07, .1, BH), NOIRM, .006)
for x0, x1 in ((BX0, DX-1.), (DX+1., BX1)):
    for z in (.16, 2.55): box(((x0+x1)/2, BYB, z), (x1-x0, .1, .07 if z > 1 else .32), NOIRM, .006)
    COL.append([[(x0+x1)/2, BYB, 1.4], [(x1-x0)/2, .06, 1.4], 0])
for x in (DX-1., DX+1.): box((x, BYB, BH/2), (.08, .14, BH), INOX, .008)
box((DX, BYB, 2.7), (2., .14, .1), INOX, .008)
for ix in range(5):
    for iy in (-1, 1): box((BX0+1.8+ix*3.1, by+iy*1.6, BH-.02), (2.2, .24, .03), LEDB, 0)
light('AREA', (bx, by, BH-.08), 520, "#f0f6ff", 14, size_y=5.)
ETIQ = []; R_E = random.Random(9); TEINTES = ["d8432f", "f0b429", "2f7fb5", "3f9a5a", "efe6d6", "8a4fa0", "e8793a", "1d1d22"]   # etiquettes : x, y, z, angle, largeur, hauteur, case de la planche, teinte ; rayon > 0 : enroulee
def etiq(x, y, z, a, w, h, k, t, ray=0.): ETIQ.append([round(v, 4) for v in (x, y, z, a, w, h)]+[k, t, ray])
PROD = [mat("produit%d" % i, None, c, .4) for i, c in enumerate(["#d8432f", "#f0b429", "#2f7fb5", "#3f9a5a", "#efe6d6", "#8a4fa0", "#e8793a", "#1d1d22"])]
def etagere(x, y, L, a, rangs=5, prof=.42, dbl=True):
    s = len(STATIC); box((0, 0, .06), (L, prof*(2 if dbl else 1), .12), NOIR, .01); box((0, 0 if dbl else -prof/2+.02, .9), (L, .03, 1.7), CREM2, .004)
    for k in range(rangs):
        z = .15+k*.36
        for sy in ((-1, 1) if dbl else (1,)):
            y0 = sy*prof/2 if dbl else 0.; box((0, y0, z), (L, prof-.04, .022), CREM2, .003); box((0, y0+sy*(prof/2-.02), z), (L, .012, .05), ROUGE if k % 2 else VERT2, .002); t = -L/2+.05
            while t < L/2-.1:
                w, h = R_.choice(((.09, .22), (.13, .17), (.07, .25), (.16, .12), (.10, .15))); m = R_.choice(PROD); n = R_.randint(2, 5); ka = R_E.randrange(0, 7) if h/w > 2 else R_E.randrange(7, 16) if h > w else R_E.randrange(16, 23); ka = R_E.randrange(23, 31) if h >= .2 else ka
                for i in range(n):
                    if t > L/2-.12: break
                    if R_.random() < .88:
                        q_ = Vector((t+w/2, y0+sy*(prof/2-.10), z+.012)); d_ = Vector((0, sy, 0)); M_ = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(a, 4, "Z"); a_ = a+(P if sy > 0 else 0)
                        if h < .2: e_ = M_ @ (q_+d_*.0658+Vector((0, 0, h/2))); etiq(*e_, a_, w*.90, h*.94, ka, TEINTES[PROD.index(m)])
                        else: e_ = M_ @ (q_+Vector((0, 0, h*.33))); etiq(*e_, a_, 0, h*.50, ka, TEINTES[PROD.index(m)], round(w*.44+.0012, 4))
                        (box((t+w/2, y0+sy*(prof/2-.10), z+.012+h/2), (w*.94, .13, h), m, .012) if h < .2 else lathe((t+w/2, y0+sy*(prof/2-.10), z+.012), [(w*.40, 0), (w*.44, .01), (w*.44, h*.62), (w*.2, h*.8), (w*.18, h), (.001, h)], m, 9))
                    t += w
                t += .02
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(a, 4, 'Z')
    for o in STATIC[s:]: o.data.transform(M)
    COL.append([[x, y, .9], [L/2, prof if dbl else prof/2, .9], a])
with props():
    etagere(-33.2, -41.0, 3.2, P/2); etagere(-30.6, -41.0, 3.2, P/2); etagere(-34.4, -44.7, 3., 0, dbl=False)
    for i in range(4):   # frigos
        x = -32.1+i*1.22; box((x, -44.62, 1.1), (1.2, .72, 2.2), NOIR, .02); box((x, -44.25, 1.12), (1.06, .02, 1.95), VITRF, 0)
        for k in range(5):
            box((x, -44.22, .22+k*.38), (1.04, .10, .02), INOX, .002)
            for j in range(9):
                m = R_.choice(PROD+VERRES[:3]); lathe((x-.46+j*.115, -44.20, .23+k*.38), [(.036, 0), (.04, .01), (.04, .15), (.018, .2), (.016, .25), (.001, .25)], m, 8)
                etiq(x-.46+j*.115, -44.20, .23+k*.38+.08, P, 0, .105, 23+(i*3+k*2+j//3) % 9, TEINTES[PROD.index(m)] if m in PROD else ("1f6a30", "b85c12", "7a1526")[VERRES.index(m)], .0415)
        box((x+.5, -44.12, 1.1), (.025, .03, .7), INOX, .008)
    COL.append([[-30.3, -44.6, 1.1], [2.46, .38, 1.1], 0])
    box((-22.6, -41.4, .5), (.7, 4., 1.), VERT2, .03, seg=2); box((-22.6, -41.4, 1.03), (.84, 4.1, .06), LAMBX, .02, seg=2); COL.append([[-22.6, -41.4, .5], [.4, 2.05, .55], 0]); box((-22.6, -40.3, 1.16), (.34, .4, .18), NOIR, .03, seg=3); o = box((0, 0, 0), (.02, .36, .24), VITRF, .004); xf(o, (-22.52, -40.3, 1.36), 0, 0, -.25)
    etagere(-20.4, -41.4, 4., P/2, 5, .36, False)   # le mur de tabac, derriere la caisse
    box((-20.5, -41.4, 2.35), (.4, 4., .4), ROUGE, .03, seg=2); texte("TABAC", .3, CREM2, (-20.72, -41.4, 2.35), -P/2, .02)
    for i in range(3): lathe((-22.75, -42.2-i*.28, 1.06), [(.09, 0), (.1, .01), (.1, .16), (.07, .19), (.001, .2)], PROD[i*2], 16); etiq(-22.75, -42.2-i*.28, 1.15, -P/2, 0, .12, (31, 29, 25)[i], TEINTES[i*2], .1015)
light('AREA', (-30.3, -43.9, 1.2), 60, "#9fdcff", 4.4, (-P/2, 0, 0), size_y=1.8)
haie(-46.6, -46.3, -9.6, -46.3, 1.3, .8, 8)
# banc et abri devant la villa, de l'autre cote
with props():
    for k in range(5): box((2., -24.6+k*.11, .46), (2., .085, .035), LAMBX, .01)
    for k in range(3): box((2., -24.72, .62+k*.13), (2., .03, .10), LAMBX, .01)
    for s in (-1, 1): box((2+s*.8, -24.4, .22), (.06, .5, .44), NOIRM, .01)
COL.append([[2., -24.42, .3], [1., .3, .3], 0])
# ---------------------------------------------------------------- les voisins
RIDEAU = [mat("rideau%d" % i, None, c, .9, emit=e) for i, (c, e) in enumerate((("#d98a4e", .55), ("#c9584a", .40), ("#d8c08a", .6), ("#7f8fb0", .35)))]; NOIRV = mat("silhouette", None, "#070504", 1.); PLAST = [mat("plast%d" % i, None, c, .5) for i, c in enumerate(("#2f5a3c", "#3a3d42", "#d6a51f", "#a63a2c", "#3b6fa0", "#e9e4d8"))]; FLAQUE = mat("flaque", None, "#08090c", .05); BLANCB = mat("blancbois", "chene", "#ece6da", .7, sat=.05, grain='z'); GRIS = mat("griszinc", None, "#8b9096", .45, metal=1.)
PLACES = []; FUMEES = []; ENTREES = []; Mx = Matrix; T_ = lambda *p: Mx.Translation(p); Rz = lambda a: Mx.Rotation(a, 4, 'Z')
def ecart(x, y): qx, qy = abs(x-CX)-(HX-RC), abs(y-CY)-(HY-RC); return abs(math.hypot(max(qx, 0), max(qy, 0))+min(max(qx, qy), 0)-RC)
def B(F, c, s, m, bv=.01, rz=0., seg=1): o = box(c, s, m, bv, rz, seg=seg); o.data.transform(F); return o
def TU(F, pts, r, m, n=6): o = tube(pts, r, m, n); o.data.transform(F); return o
def LA(F, c, prof, m, n=14): o = lathe(c, prof, m, n); o.data.transform(F); return o
def chat(F, px, pz):   # il surveille la rue
    q = [(-.13, 0), (.13, 0), (.15, .10), (.10, .24), (.075, .31), (.10, .37), (.105, .50), (.06, .44), (-.02, .44), (-.065, .50), (-.06, .37), (-.05, .31), (-.10, .22), (-.15, .10)]; o = obj([(px+x, -.045, pz+z) for x, z in q], [tuple(range(len(q)))], NOIRV); o.data.transform(F)
    if o.data.polygons[0].normal.dot(F.to_3x3() @ Vector((0, -1, 0))) < 0: o.data.flip_normals()
def maison(x, y, a, w, d, st, g, cote=0):
    TUI = TUILES[(g*5+2) % 4]; r = random.Random(g); s, sp = len(STATIC), len(PROPS); mur = mat("mur%d" % g, *(("platre", ("#ffce86", "#f0936f", "#9fd6cd", "#fff0d0")[g % 4], 1.) if g % 3 else ("briqueblanche", "#f0d3b4", 1.)), sat=.18, taille=3. if g % 3 else 2.2); POIDS[mur.name] = .32; h = 5.4 if st > 1 else 3.1; M = T_(x, y, 0) @ Rz(a); I = Mx.Identity(4)
    FA = [T_(0, -d/2, 0), Rz(P) @ T_(0, -d/2, 0), Rz(-P/2) @ T_(0, -w/2, 0), Rz(P/2) @ T_(0, -w/2, 0)]; cv = (VERT2, ROUGE, LAMBX, NOIRM)[g % 4]; rid = RIDEAU[g % 4]
    box((0, 0, h/2), (w, d, h), mur, 0); box((0, 0, .15), (w+.08, d+.08, .4), BORD, .01); hr = d*.36; obj([(-w/2, -d/2, h), (-w/2, d/2, h), (-w/2, 0, h+hr*.96), (w/2, -d/2, h), (w/2, d/2, h), (w/2, 0, h+hr*.96)], [(0, 2, 1), (3, 4, 5)], mur)
    # toit : des rangs de tuiles qui se recouvrent
    an = math.atan2(hr+.12, d/2+.45); lg = math.hypot(hr+.12, d/2+.45); nr = 9
    for sy in (-1, 1):
        for i in range(nr):
            o = box((0, 0, 0), (w+.84, lg/nr+.07, .055), TUI, 0); xf(o, (0, 0, 0), 0, .05); t = (i+.5)/nr; o.data.transform(T_(0, sy*(d/2+.45)*(1-t), h-.10+(hr+.12)*t+.05) @ (Rz(P) if sy > 0 else I) @ Mx.Rotation(an, 4, 'X'))
        o = box((0, 0, 0), (w+.7, lg, .07), LATTE, 0); o.data.transform(T_(0, sy*(d/2+.45)/2, h-.10+(hr+.12)/2-.02) @ (Rz(P) if sy > 0 else I) @ Mx.Rotation(an, 4, 'X'))
    allume = []; noms = []
    with props():
        n = int((w+.8)/.42)
        for i in range(n): tube([(-w/2-.42+(w+.84)*i/n, 0, h+hr+.05), (-w/2-.42+(w+.84)*(i+1.12)/n, 0, h+hr+.075)], .115, TUI, 8)
        for sx in (-1, 1):   # planches de rive
            for sy in (-1, 1): o = box((0, 0, 0), (.05, lg, .19), BLANCB, .008); o.data.transform(T_(sx*(w/2+.42), sy*(d/2+.45)/2, h-.10+(hr+.12)/2-.02) @ (Rz(P) if sy > 0 else I) @ Mx.Rotation(an, 4, 'X'))
        for sy in (-1, 1):   # gouttieres et descentes
            yy = sy*(d/2+.52); tube([(-w/2-.42, yy, h-.13), (w/2+.42, yy, h-.15)], .065, GRIS, 8); sx = 1 if sy*(g % 2*2-1) > 0 else -1; X = sx*(w/2-.12); tube([(X, yy, h-.16), (X, yy, h-.28), (X, sy*(d/2+.07), h-.62), (X, sy*(d/2+.07), .22), (X, sy*(d/2+.20), .12)], .042, GRIS, 8)
            for z in (h*.3, h*.7): box((X, sy*(d/2+.06), z), (.13, .10, .03), NOIRM, 0)
        cx, cy = w*.28, d*.12; box((cx, cy, h+hr*.80), (.62, .62, hr*1.25), BRIQ, .01); box((cx, cy, h+hr*1.43), (.76, .76, .09), BORD, .015); [lathe((cx+k*.16, cy, h+hr*1.43), [(.10, 0), (.085, .30), (.10, .31), (.10, .34), (.07, .34), (.07, .2)], POT, 12) for k in (-1, 1)]; FUMEES.append([round(k, 2) for k in M @ Vector((cx-.16, cy, h+hr*1.43+.4))])
    def fen(k, px, pz, fw, fh, on, volets=True, fleurs=False):
        F = FA[k]
        with props():
            for sx in (-1, 1): B(F, (px+sx*(fw/2+.05), -.035, pz), (.10, .11, fh+.2), CREME, 0 if k else .012); 
            B(F, (px, -.035, pz+fh/2+.05), (fw+.2, .11, .10), CREME, 0); B(F, (px, -.07, pz-fh/2-.07), (fw+.34, .24, .07), BORD, 0 if k else .012); B(F, (px, -.02, pz+fh/2+.17), (fw+.44, .10, .14), BORD, 0)
            gl = (VITRF if r.random() < .16 else VITRE) if on else NUITV; B(F, (px, -.005, pz), (fw, .02, fh), gl, 0); B(F, (px, -.045, pz), (.045, .04, fh), CREME, 0); B(F, (px, -.045, pz+fh*.14), (fw, .04, .045), CREME, 0)
            if on:
                for sx in (-1, 1):
                    for j in range(3): B(F, (px+sx*(fw/2-.05-j*.075), -.020-.004*(j % 2), pz), (.08, .006, fh), rid, 0)
                B(F, (px, -.026, pz+fh/2-.07), (fw, .006, .15), rid, 0)
                if r.random() < .22: chat(F, px+fw*.2, pz-fh/2)
                elif r.random() < .35: LA(F, (px-fw*.22, -.03, pz-fh/2), [(.05, 0), (.07, .11)], NOIRV, 8); [TU(F, [(px-fw*.22, -.03, pz-fh/2+.1), (px-fw*.22+q*.05, -.03, pz-fh/2+.25), (px-fw*.22+q*.13, -.03, pz-fh/2+.33-.03*q*q)], .012, NOIRV, 4) for q in (-2, -1, 0, 1, 2)]
            if volets:
                for sx in (-1, 1):
                    X = px+sx*(fw/2+.36); B(F, (X, -.05, pz), (.42, .045, fh+.14), cv, .01)
                    for q in np.arange(-fh/2+.06, fh/2, .13): B(F, (X, -.08, pz+q), (.32, .02, .085), cv, 0)
            if fleurs: B(F, (px, -.25, pz-fh/2-.02), (fw+.1, .20, .17), POT, .015)
        if fleurs:
            q0 = len(VERT)
            with props(): [touffe((px+(j-1)*fw*.32, -.26, pz-fh/2+.12), fw*.19, .13, .13, g=3, mats=((g+j) % 4,), coeur=.6) for j in range(3)]
            noms.append((q0, len(VERT), F, len(PROPS)-3))
        if on: allume.append((k, px, pz))
    n = max(2, int(w/2.6)); pe = r.randrange(n); PXD = -w/2+w*(pe+.5)/n
    for e in range(st):
        for i in range(n):
            px = -w/2+w*(i+.5)/n
            if e == 0 and i == pe: continue
            fen(0, px, 1.55+e*2.55, 1.1, 1.25, r.random() < .72, True, r.random() < (.55 if e else .4))
        for k in (2, 3):
            for px in ((-d*.22, d*.22) if r.random() < .6 else (d*.1,)): fen(k, px, 1.6+e*2.5, .85, 1.1, r.random() < .5, False)
        for i in range(n-1): fen(1, -w/2+w*(i+1.)/n, 1.6+e*2.5, 1., 1.1, r.random() < .4, False)
    for k in (2, 3):   # l'oeil-de-boeuf du grenier
        with props(): F = FA[k]; q = [(0, 0)]; o = lathe((0, 0, 0), [(.30, 0), (.30, .06), (.22, .07), (.22, .02)], CREME, 20); o.data.transform(F @ T_(0, -.0, h+hr*.42) @ Mx.Rotation(P/2, 4, 'X')); o = lathe((0, 0, 0), [(.23, .015), (.001, .016)], VITRE if (g+k) % 3 == 0 else NUITV, 16); o.data.transform(F @ T_(0, 0, h+hr*.42) @ Mx.Rotation(P/2, 4, 'X'))
    F = FA[0]
    with props():   # l'entree
        cp = (ROUGE, VERT2, LAMBX, NOIR)[(g+1) % 4]; X = PXD
        for sx in (-1, 1): B(F, (X+sx*.56, -.05, 1.24), (.13, .14, 2.48), CREME, .015)
        B(F, (X, -.05, 2.5), (1.42, .18, .14), CREME, .015); B(F, (X, -.03, 1.06), (.98, .06, 2.08), cp, .015); B(F, (X, -.03, 2.27), (.98, .03, .26), VITRE, 0)
        for px_, pz_, pw, ph in ((-.22, .5, .34, .62), (.22, .5, .34, .62), (-.22, 1.45, .34, .95), (.22, 1.45, .34, .95)): B(F, (X+px_, -.065, pz_), (pw, .03, ph), cp, .012)
        B(F, (X, -.075, 1.0), (.26, .02, .06), LAITON if "LAITON" in globals() else INOX, .006); LA(F, (X+.38, -.11, 1.02), [(.001, -.035), (.035, -.02), (.035, .02), (.001, .035)], INOX, 12); B(F, (X, -.60, .06), (1.7, 1.2, .13), BORD, .02); B(F, (X, -1.35, .02), (1.9, .4, .07), BORD, .015); B(F, (X, -.42, .13), (.72, .44, .02), PLAST[1], .005)
        o = B(F, (0, 0, 0), (1.9, 1.05, .06), TUI, .01); o.data.transform(F.inverted()); o.data.transform(F @ T_(X, -.52, 2.86) @ Mx.Rotation(.22, 4, 'X'))
        for sx in (-1, 1): TU(F, [(X+sx*.8, -.04, 2.35), (X+sx*.8, -.45, 2.60), (X+sx*.8, -.95, 2.72)], .028, NOIRM, 6); LA(F, (X+sx*.86, -.13, 1.86), [(.05, 0), (.075, .02), (.075, .20), (.04, .26)], AMP, 10); B(F, (X+sx*.86, -.08, 1.97), (.10, .14, .34), NOIRM, .01)
        o = texte(str(g*2+(1 if y > CY else 0)), .19, CREME, (0, 0, 0), 0, .012); o.data.transform(F @ T_(X+.86, -.035, 1.55))
        for sx in (-1, 1):
            if r.random() < .7: LA(F, (X+sx*1.12, -.55, 0), [(.15, 0), (.20, .03), (.23, .34), (.25, .35), (.25, .39), (.20, .39), (.19, .32), (.001, .32)], POT, 18); q0 = len(VERT); touffe((X+sx*1.12, -.55, .62), .28, .28, .30, g=3 if r.random() < .5 else 2, mats=(g % 4,)); noms.append((q0, len(VERT), F, len(PROPS)))
        if g % 3 == 1: o = lathe((0, 0, 0), [(.001, 0), (.18, .03), (.30, .10), (.36, .17), (.355, .175), (.29, .11), (.001, .02)], PLAST[5], 20); o.data.transform(FA[2+g % 2] @ T_(d*.3, -.28, h+.5) @ Mx.Rotation(1.0, 4, 'X')); TU(FA[2+g % 2], [(d*.3, 0, h+.3), (d*.3, -.26, h+.45)], .02, NOIRM); 
        if g % 4 == 2: F2 = FA[3]; B(F2, (-d*.36, -.24, 2.5), (.85, .34, .62), PLAST[5], .03); o = lathe((0, 0, 0), [(.23, .0), (.20, .02), (.001, .02)], PLAST[1], 18); o.data.transform(F2 @ T_(-d*.42, -.415, 2.5) @ Mx.Rotation(P/2, 4, 'X'))
    light('POINT', M @ F @ Vector((X, -.75, 2.2)), 34, "#ffb067", .06); GLOW.append([list(M @ F @ Vector((X+.86, -.2, 1.98))), .5, "#ffb067"]); GLOW.append([list(M @ F @ Vector((X-.86, -.2, 1.98))), .5, "#ffb067"])
    if st == 1 and g % 2:   # une lucarne
        for lx in ((0.,) if w < 9 else (-w*.24, w*.24)):
            zb = h+hr*.30; yb = -d/2*.62; box((lx, yb+.55, zb+.45), (1.25, 1.3, 1.15), mur, 0)
            for sx in (-1, 1): o = box((0, 0, 0), (.92, 1.75, .06), TUI, 0); o.data.transform(T_(lx+sx*.37, yb+.50, zb+1.24) @ Mx.Rotation(sx*.62, 4, 'Y'))
            obj([(lx-.62, yb-.10, zb+1.02), (lx+.62, yb-.10, zb+1.02), (lx, yb-.10, zb+1.46)], [(0, 1, 2)], mur); FA.append(T_(0, yb-.10, 0)); fen(4 if lx <= 0 else 5, lx, zb+.52, .72, .82, r.random() < .8, False)
    for k, px, pz in [q for q in allume if q[0] == 0][:3]+[q for q in allume if q[0] in (2, 3)][:1]:
        q = M @ FA[k] @ Vector((px, -.35, pz)); light('AREA', q, 14, "#ffb469", 1., (P/2+.3, 0, a+(0, P, -P/2, P/2)[k]))
    for q0, q1, F, _ in noms:   # les fleurs suivent leur facade
        for v in VERT[q0:q1]: c = M @ F @ Vector(v[1][:3]); k = abs(math.sin(a)) > .5; v[1] = [round(q, 3) for q in (*c, v[1][4 if k else 3], v[1][3 if k else 4], v[1][5])]
    dep = {}
    for o in PROPS[sp:]:
        if o.data.materials[0].name == "feuillesombre": dep[o] = 1
    if noms:   # coeurs des fleurs : crees en repere de facade
        co = [o for o in PROPS[sp:] if o in dep]; i = 0
        for q0, q1, F, _ in noms:
            for _k in range(q1-q0): co[i].data.transform(F); i += 1
    for o in STATIC[s:]+PROPS[sp:]: o.data.transform(M)
    COL.append([[x, y, h/2], [w/2, d/2, h/2], a]); q = M @ Vector((PXD, -d/2-.6, .06)); COL.append([list(q), [.85, .6, .065], a])
    if g % 5 == 0 or g % 5 == 3:   # du lierre sur un pignon
        k = 2 if g % 2 else 3; q = [M @ FA[k] @ Vector((v, -.03, 0)) for v in (-d*.42, d*.10)]; haie(q[0].x, q[0].y, q[1].x, q[1].y, h*r.uniform(.65, .95), .10, g, 0., False)
    # le jardin de devant, jusqu'au trottoir
    dj = 0.
    while dj < 16 and ecart(*(M @ Vector((PXD, -d/2-dj, 0))).xy) > 5.42: dj += .05
    y0 = -d/2; y1 = -d/2-dj+.12; bx = w/2+1.4
    with props():
        n = int((dj-1.6)/.62)
        for i in range(n): B(M, (PXD+.05*math.sin(i*2.1), y0-1.75-i*.62, -.035), (1.05+.12*math.sin(i*3.7), .52, .06), TROT, .012, .05*math.sin(i*1.7))
        def cloture(ax, ay, bx_, by_):
            L = math.dist((ax, ay), (bx_, by_)); an_ = math.atan2(by_-ay, bx_-ax); K = M @ T_((ax+bx_)/2, (ay+by_)/2, 0) @ Rz(an_)
            if L < .3: return
            if g % 3 == 0:
                for i in range(int(L/.15)+1): X_ = -L/2+L*i/max(int(L/.15), 1); hh = .82+.07*math.sin(i*.55); B(K, (X_, 0, hh/2), (.085, .022, hh), BLANCB, 0)
                for z in (.26, .66): B(K, (0, .03, z), (L, .03, .07), BLANCB, 0)
            elif g % 3 == 1: B(K, (0, 0, .24), (L, .22, .56), BRIQ, .01); B(K, (0, 0, .55), (L+.06, .30, .06), BORD, .012)
            else:
                B(K, (0, 0, .12), (L, .20, .34), mur if g % 3 else BORD, .01); B(K, (0, 0, .30), (L+.04, .26, .05), BORD, .012)
                for i in range(int(L/.13)+1): B(K, (-L/2+L*i/max(int(L/.13), 1), 0, .66), (.018, .018, .72), NOIRM, 0)
                for z in (.42, .92): B(K, (0, 0, z), (L, .03, .025), NOIRM, 0)
            q = K @ Vector((0, 0, .45)); COL.append([list(q), [L/2, .12, .45], a+an_])
        cloture(-bx, y1, PXD-.72, y1); cloture(PXD+.72, y1, bx, y1); cloture(-bx, y1, -bx, y0+.6); cloture(bx, y1, bx, y0+.6)
        for sx in (-1, 1): B(M, (PXD+sx*.74, y1, .52), (.17, .17, 1.10), BORD if g % 3 else BLANCB, .015); LA(M, (PXD+sx*.74, y1, 1.07), [(.12, 0), (.12, .04), (.05, .06), (.085, .13), (.06, .20), (.001, .22)], BORD if g % 3 else BLANCB, 12)
        q = (PXD+1.12, y1-.02); B(M, (*q, .55), (.05, .05, 1.1), NOIRM, .005); B(M, (q[0], q[1], 1.17), (.36, .24, .25), PLAST[(g*3) % 6], .05, seg=3); B(M, (q[0], q[1]-.123, 1.21), (.24, .01, .03), NOIR, 0); B(M, (q[0]+.19, q[1], 1.26), (.015, .16, .10), ROUGE, 0)
        bs = -1 if PXD > 0 else 1
        for i in range(2):   # les poubelles, sorties ou pas
            q = (bs*(w/2-.5-i*.62), y0-.55) if g % 3 else (bs*(bx-.5-i*.62), y1-.42); B(M, (*q, .52), (.48, .52, .88), PLAST[i], .05, .04*(i*2-1), 2); B(M, (q[0], q[1], .985), (.54, .60, .07), PLAST[i], .025, .04*(i*2-1), 2)
            c = M @ Vector((*q, .5)); COL.append([list(c), [.26, .28, .5], a])
    G = [M @ Vector((v, y0-.42, 0)) for v in (-w/2+.3, w/2-.3)]; pm = M @ Vector((PXD, y0-.42, 0)); 
    for A_, B_ in ((G[0], pm+(G[0]-pm).normalized()*1.4), (pm+(G[1]-pm).normalized()*1.4, G[1])):   # massifs au pied du mur
        L = (B_-A_).length
        if L > .8 and (A_-pm).dot(B_-pm) > 0:
            n = max(1, int(L/.75))
            with props(): [touffe((*A_.lerp(B_, (i+.5)/n).xy, .20+.08*math.sin(i*5+g)), .42, .36, .30+.10*math.sin(i*3+g), g=3 if (i+g) % 2 else 2, mats=((i+g) % 4,)) for i in range(n)]
    if g % 3 == 1:
        for sx in (-1, 1): q = [M @ Vector((sx*(bx-.42), v, 0)) for v in (y1+.5, y0-.9)]; haie(q[0].x, q[0].y, q[1].x, q[1].y, .95, .5, g+sx)
    if cote:   # une place de parking a cote de la maison
        q = [M @ Vector((cote*(bx+v), z, 0)) for v, z in ((.25, y1-.10), (3.35, y1-.10), (3.35, y0+4.2), (.25, y0+4.2))]; polygone([(v.x, v.y) for v in q], [], -.018, GRAV); c = M @ Vector((cote*(bx+1.8), y0+.8, 0)); PLACES.append([round(c.x, 2), round(c.y, 2), round(a, 4), g]); e = M @ Vector((cote*(bx+1.8), y1, 0)); ENTREES.append((e.x, e.y))
        i0, i1 = [M @ Vector((cote*(bx+v), y1-.08, 0)) for v in (.35, 3.25)]; nrm = (M.to_3x3() @ Vector((0, -1, 0))); j0, j1 = i0+nrm*1.62, i1+nrm*1.62; k0, k1 = j0+nrm*.5, j1+nrm*.5; o = obj([(j0.x, j0.y, .012), (j1.x, j1.y, .012), (k1.x, k1.y, Zr+.02), (k0.x, k0.y, Zr+.02)], [(0, 1, 2, 3)], BORD); o.data.polygons[0].normal.z < 0 and o.data.flip_normals(); SOLS.append(o)
        q = [M @ Vector((cote*(bx+3.75), v, 0)) for v in (y1+.4, y0+4.)]; haie(q[0].x, q[0].y, q[1].x, q[1].y, 1.25, .6, g+3)
# (x, y, orientation de la facade : -y local vers la rue)
for i, (x, y, a, w, d, st, co_) in enumerate(((26.5, -34., P, 9., 7., 2, 0), (41., -36., P, 8., 7.5, 1, -1), (12.5, -36.5, P, 8.5, 7., 1, 0), (38, -6.4, 0, 10., 7., 1, 1), (58, -5.6, 0, 9., 7., 2, 1), (-34, -5.6, 0, 11., 7., 2, 1), (-54, -6.4, 0, 8.5, 7., 1, -1),
        (-48, -71., P, 10., 7., 1, 1), (-26, -72., P, 9., 7., 2, 0), (-5, -71., P, 10., 7., 1, -1), (17, -72., P, 9., 7.5, 2, 0), (40, -71., P, 10., 7., 1, -1), (79, -38., -P/2, 9., 7., 2, 0), (-79, -40., P/2, 9., 7., 1, 0), (28., -44.5, 0, 9., 6.5, 1, 0), (60, -72., P, 8.5, 7., 2, 0))): maison(x, y, a, w, d, st, i+1, co_)
for i, (x, y, h, r0) in enumerate(((-13.5, -10.2, 5.2, 1.7), (21.5, -8.2, 5.6, 1.9), (22., 4., 5., 1.6), (-15, 3., 5.4, 1.8), (-20, 12, 4.8, 1.5), (30, 10, 5.4, 1.8), (4.5, -32.5, 5.8, 2.0), (6., -47., 5.4, 1.8), (-7., -49., 5.6, 1.9), (40, -46., 5.8, 2.), (16, -45, 5., 1.6), (48, -46, 5.4, 1.8), (-22, -50, 5.2, 1.7), (-42, -49.8, 5.8, 2.), (51.5, -29.5, 5.2, 1.6), (73, -20, 5.6, 1.9), (73, -57, 5.4, 1.8), (-74, -22, 5.6, 1.9), (-74, -58, 5., 1.7), (70, -3, 5., 1.6), (-45, -5, 5.2, 1.7), (-37, -73, 6., 2.), (7, -75, 5.8, 1.9), (28.5, -74, 5.6, 1.9), (51., -76, 5.4, 1.8), (-64, -74, 5.6, 2.), (-17, -77, 5.2, 1.8), (46, 8, 5.8, 2.), (-30, 9, 5.6, 1.9), (-50, 6, 5.2, 1.7), (-70, -4, 5.6, 1.9), (80, -66, 5.6, 1.9))): arbre(x, y, h, r0, i+1)
for i, (x, y, h) in enumerate(((19.4, -11.5, 3.6), (19.6, 14.8, 4.), (-11.6, 14, 3.8), (-12.2, 9, 4.4), (-12., 4.5, 3.6), (-9.3, -30., 3.4), (-9.2, -40, 4.), (62, 10, 5), (-62, 8, 5), (79, -1, 4.6), (-78, -10, 4.8), (-9.2, -44, 3.8), (8.6, -43.5, 3.9))): cypres(x, y, h, 40+i)
haie(20.2, -40.2, 34.6, -40.2, 1.3, .6, 11); haie(35., -40.6, 35., -47., 1.3, .6, 12); haie(-46., -46.6, -10.6, -46.6, 1.5, .7, 13)
# ---------------------------------------------------------------- la friterie, juste en face de chez soi
FX, FY = -4.6, -27.3
with props():
    K = T_(FX, FY, 0); CARO = mat("caroteal", None, "#2f8f86", .28); box_ = lambda *k, **q: B(K, *k, **q)
    box_((0, 0, 1.42), (4.4, .04, 1.9), CARO, .0) if 0 else None
    for c, s_ in (((0, -1.0, 1.42), (4.4, .08, 1.95)), ((-2.18, 0, 1.42), (.08, 2.0, 1.95)), ((2.18, 0, 1.42), (.08, 2.0, 1.95)), ((0, 1.0, .82), (4.4, .08, .76)), ((-1.85, 1.0, 1.80), (.74, .08, 1.2)), ((1.85, 1.0, 1.80), (.74, .08, 1.2)), ((0, 1.0, 2.30), (3.1, .08, .2))): box_(c, s_, CARO, .02, seg=2)
    box_((0, 0, 2.47), (4.6, 2.2, .16), CREM2, .07, seg=4); box_((0, 0, .44), (4.4, 2.0, .06), INOX, .01); box_((0, 1.045, .72), (4.42, .02, .16), CREM2, .005); box_((0, 1.32, 1.18), (3.0, .56, .05), INOX, .015); box_((0, -.92, 1.4), (4.2, .02, 1.8), CREM2, 0)
    for i in range(12): o = box((0, 0, 0), (.28, 1.15, .04), ROUGE if i % 2 else CREM2, .006); o.data.transform(K @ T_(-1.54+i*.28, 1.52, 2.24) @ Mx.Rotation(-.30, 4, 'X')); o = lathe((0, 0, 0), [(.14, 0), (.14, .035)], ROUGE if i % 2 else CREM2, 14); o.data.transform(K @ T_(-1.54+i*.28, 2.05, 2.08) @ Mx.Rotation(P/2, 4, 'X'))
    for sx in (-1, 1): TU(K, [(sx*1.6, 1.03, 1.5), (sx*1.6, 1.95, 2.05)], .018, INOX); 
    for sx in (-1.25, 1.25):
        for sy in (-.98, .98): o = lathe((0, 0, 0), [(.001, -.09), (.12, -.09), (.19, -.07), (.33, -.07), (.35, -.04), (.35, .04), (.33, .07), (.19, .07), (.12, .09), (.001, .09)], NOIR, 22); o.data.transform(K @ T_(sx, sy, .33) @ Mx.Rotation(P/2, 4, 'X')); o = lathe((0, 0, 0), [(.19, -.095), (.17, -.08), (.05, -.10), (.001, -.10)], INOX, 18); o.data.transform(K @ T_(sx, sy, .33) @ Mx.Rotation(P/2 if sy > 0 else -P/2, 4, 'X'))
    # derriere le comptoir : friteuses, sauces, hotte
    box_((-.4, -.60, .92), (2.4, .56, .9), INOX, .02); [box_((-1.1+i*.62, -.60, 1.38), (.5, .42, .03), NOIRM, .01) for i in range(3)]; [box_((-1.1+i*.62, -.42, 1.50), (.10, .30, .03), NOIR, .005) for i in range(3)]; box_((-.4, -.68, 2.15), (2.2, .5, .32), INOX, .03)
    for i, c in enumerate(("#e9d9a0", "#c8321e", "#e3b22c", "#8a4a1c", "#f0ead8")): m_ = mat("sauce%d" % i, None, c, .35); LA(K, (.55+i*.17, 1.40, 1.205), [(.05, 0), (.055, .02), (.055, .17), (.02, .21), (.012, .27), (.001, .275)], m_, 12)
    box_((-1.1, 1.36, 1.30), (.34, .26, .18), LAMBX, .01); box_((1.2, -.5, .9), (.7, .7, .85), INOX, .02); LA(K, (1.2, -.5, 1.33), [(.24, 0), (.24, .3), (.22, .3), (.21, .05), (.001, .05)], INOX, 20)
    box_((-1.83, 1.055, 1.80), (.62, .02, .98), NOIR, .01)
    for i, (n_, q_) in enumerate((("frites", "3"), ("fricadelle", "4"), ("mitraillette", "7"), ("sauce andalouse", "1"))): o = texte(n_, .075, CREME, (0, 0, 0), 0, .004, "main-feutre"); o.data.transform(K @ T_(-1.86, 1.068, 2.15-i*.17) @ Rz(P) @ Mx.Rotation(0, 4, 'X')); o = texte(q_, .10, NEONJ, (0, 0, 0), 0, .004, "main-feutre"); o.data.transform(K @ T_(-1.60, 1.068, 2.00-i*.17+.07) @ Rz(P))
    ENSJ = mat("enseignejaune", None, "#ffa21e", emit=3.2); ENSC = mat("enseignecyan", None, "#3ad0ff", emit=2.6)
    o = texte("FRITERIE", .42, ENSJ, (0, 0, 0), 0, .06); o.data.transform(K @ T_(.42, .95, 3.06) @ Rz(P)); o = texte("chez Gustave", .20, ENSC, (0, 0, 0), 0, .04); o.data.transform(K @ T_(.42, .97, 2.72) @ Rz(P))
    for sx in (-1.25, 1.25): TU(K, [(sx+.42, .92, 2.5), (sx+.42, .92, 2.90)], .015, NOIRM)
    # un cornet de frites geant sur le toit
    o = lathe((0, 0, 0), [(.10, 0), (.36, .85), (.34, .85), (.10, .1)], ROUGE, 24); o.data.transform(K @ T_(-1.72, -.2, 2.55) @ Mx.Rotation(.12, 4, 'Y')); r = random.Random(5); FRITE = mat("frite", None, "#f0b93a", .55, emit=.25)
    for i in range(26): u, v = r.uniform(-.26, .26), r.uniform(-.26, .26); o = box((0, 0, .32), (.075, .075, .72+r.uniform(-.1, .2)), FRITE, .012); o.data.transform(K @ T_(-1.65+u*.7, -.2+v*.7, 3.12+r.uniform(-.05, .1)) @ Mx.Rotation(u*1.1, 4, 'Y') @ Mx.Rotation(-v*1.1, 4, 'X'))
    # mange-debout et guirlande
    for tx in (-2.9, 2.6):
        LA(K, (tx, 3.0, 0), [(.26, 0), (.26, .03), (.035, .06), (.035, 1.04), (.10, 1.06), (.36, 1.07), (.37, 1.10), (.001, 1.105)], NOIRM, 22); COL.append([[FX+tx, FY+3., .55], [.2, .2, .55], 0])
    for A_, B_ in (((-2.3, 1.05, 2.5), (-4.4, 3.2, 2.9)), ((2.3, 1.05, 2.5), (4.4, 3.2, 2.9)), ((-4.4, 3.2, 2.9), (4.4, 3.2, 2.9))):
        pts = [tuple(Vector(A_).lerp(Vector(B_), t)-Vector((0, 0, .45*4*t*(1-t)*(math.dist(A_, B_)/9)))) for t in np.linspace(0, 1, 15)]; TU(K, pts, .008, NOIRM, 4)
        for q in pts[1:-1:2]: LA(K, (q[0], q[1], q[2]-.10), [(.001, 0), (.028, .02), (.034, .045), (.015, .085)], AMP, 8); GLOW.append([[FX+q[0], FY+q[1], q[2]-.06], .32, "#ffb867"])
    for sx in (-1, 1): TU(K, [(sx*4.4, 3.2, 0), (sx*4.4, 3.2, 2.95)], .03, NOIRM, 8)
    B(K, (3.3, .2, .45), (.55, .55, .9), PLAST[0], .04, seg=2); B(K, (3.3, .2, .93), (.6, .6, .06), PLAST[1], .02)
light('AREA', (FX, FY+.3, 2.34), 90, "#ffd9a0", 2.6, (0, 0, 0), size_y=1.); light('AREA', (FX, FY+3.1, 2.55), 46, "#ffb867", 6., (0, 0, 0), size_y=.4); GLOW.append([[FX, FY+1.05, 2.86], 2.2, "#ffd24a"])
COL.append([[FX, FY, 1.3], [2.25, 1.05, 1.3], 0]); COL.append([[FX, FY+1.32, 1.18], [1.5, .28, .04], 0]); COL.append([[FX+3.3, FY+.2, .5], [.3, .3, .5], 0])
polygone(rect(FX-4.8, FY-1.4, FX+4.9, -23.80), [], -.020, GRAV)
# ---------------------------------------------------------------- le boulodrome
QBX, QBY, QBW, QBL = -1.2, -38.6, 4., 12.5; polygone(rect(QBX-QBW/2, QBY-QBL/2, QBX+QBW/2, QBY+QBL/2), [], -.022, mat("boulodrome", "gravier", "#efdcb4", 1., sat=.75, taille=1.1)); POIDS["boulodrome"] = 1.1
with props():
    for sx in (-1, 1): box((QBX+sx*(QBW/2+.07), QBY, .05), (.14, QBL+.28, .22), LATTE, .015); COL.append([[QBX+sx*(QBW/2+.07), QBY, .05], [.07, QBL/2+.14, .11], 0])
    for sy in (-1, 1): box((QBX, QBY+sy*(QBL/2+.07), .05), (QBW, .14, .22), LATTE, .015); COL.append([[QBX, QBY+sy*(QBL/2+.07), .05], [QBW/2, .07, .11], 0])
    for sx in (-1, 1):
        for y in (QBY-3, QBY+3):
            X = QBX+sx*(QBW/2+1.); [box((X+sx*k*.11, y, .46), (.085, 1.9, .035), LAMBX, .01) for k in (-1.5, -.5, .5, 1.5)]; [box((X+sx*.30, y, .64+k*.13), (.03, 1.9, .10), LAMBX, .01) for k in range(3)]; [box((X, y+q, .22), (.44, .06, .44), NOIRM, .01) for q in (-.75, .75)]; COL.append([[X, y, .3], [.3, .95, .3], 0])
    PO = [(QBX+sx*(QBW/2+.45), QBY+sy*(QBL/2+.3)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for x, y in PO: tube([(x, y, 0), (x, y, 3.3)], .045, LAMBX, 8); COL.append([[x, y, 1.2], [.07, .07, 1.2], 0])
    for A_, B_ in ((PO[0], PO[2]), (PO[1], PO[3]), (PO[0], PO[3]), (PO[1], PO[2])):
        pts = [(*Vector(A_).lerp(Vector(B_), t), 3.22-.62*4*t*(1-t)) for t in np.linspace(0, 1, 21)]; tube(pts, .008, NOIRM, 4)
        for q in pts[1:-1:2]: lathe((q[0], q[1], q[2]-.10), [(.001, 0), (.028, .02), (.034, .045), (.015, .085)], AMP, 8); GLOW.append([[q[0], q[1], q[2]-.06], .34, "#ffb867"])
    box((QBX+3.6, QBY+4.82, .9), (.08, .08, 1.8), LAMBX, .01); box((QBX+3.6, QBY+4.9, 1.75), (1.1, .06, .8), NOIR, .02); o = texte("PÉTANQUE", .17, CREME, (0, 0, 0), 0, .006, "main-feutre"); o.data.transform(T_(QBX+3.6, QBY+4.94, 1.98) @ Rz(P)); o = texte("le dernier paie\nles frites", .12, NEONJ, (0, 0, 0), 0, .006, "main-feutre"); o.data.transform(T_(QBX+3.6, QBY+4.94, 1.66) @ Rz(P))
for dy in (-4., 0., 4.): light('AREA', (QBX, QBY+dy, 2.75), 30, "#ffb867", 2.6, (0, 0, 0), size_y=1.2)
with props():   # pas japonais entre la rue, la friterie et le terrain
    for i in range(12): t = i/11; box((2.0-1.6*t+.12*math.sin(i*2.), -25.4-6.4*t, -.035), (.75, .46, .06), TROT, .015, .2*math.sin(i*1.9))
# ---------------------------------------------------------------- l'arret de bus
AX, AY = 26., -12.25
polygone(rect(AX-2.1, AY-1.05, AX+2.1, AY+.85), [], -.004, TROT)
with props():
    for x in (AX-1.9, AX, AX+1.9): box((x, AY+.62, 1.2), (.07, .07, 2.4), NOIRM, .01)
    for x in (AX-1.9, AX+1.9): box((x, AY-.55, 1.2), (.06, .06, 2.4), NOIRM, .01)
    o = box((AX, AY+.02, 2.46), (4.3, 1.75, .09), CREM2, .03, seg=2); box((AX, AY-.86, 2.44), (4.3, .05, .17), CARO, .01); [box((AX+q, AY+.62, z), (1.84, .03, .04), NOIRM, 0) for q in (-.95, .95) for z in (.35, 1.2, 2.1)]
    [box((AX-.7+k*0, AY+.30+j*.10, .47), (2.2, .08, .035), LAMBX, .008) for k in (0,) for j in range(4)]; [box((AX-.7+q, AY+.42, .23), (.05, .4, .46), NOIRM, .008) for q in (-.9, .9)]
    box((AX+1.9, AY+.05, 1.25), (.13, 1.15, 1.75), NOIRM, .02); [box((AX+1.9+q*.07, AY+.05, 1.28), (.01, 1.02, 1.58), mat("affichebus", None, "#e8b04a", .4, emit=.9), 0) for q in (-1, 1)]
    for q in (-1, 1): o = texte("RENTRE\nPAS\nSEUL", .27, NOIR, (0, 0, 0), 0, .004); o.data.transform(T_(AX+1.9+q*.078, AY+.05, 1.35) @ Rz(q*P/2))
    o = texte("TERMINUS", .13, NOIR, (0, 0, 0), 0, .006); o.data.transform(T_(AX, AY-.888, 2.44))
    tube([(AX-2.6, AY-.7, 0), (AX-2.6, AY-.7, 2.6)], .03, NOIRM, 8); box((AX-2.6, AY-.7, 2.5), (.46, .04, .46), CARO, .02); o = texte("BUS", .15, CREME, (0, 0, 0), 0, .01); o.data.transform(T_(AX-2.6, AY-.73, 2.55))
light('AREA', (AX, AY+.0, 2.38), 26, "#fff0d8", 3., (0, 0, 0), size_y=.6); COL.append([[AX, AY+.62, 1.2], [1.95, .06, 1.2], 0]); COL.append([[AX+1.9, AY+.05, 1.2], [.08, .6, 1.2], 0]); COL.append([[AX-.7, AY+.42, .24], [1.1, .24, .24], 0])
# ---------------------------------------------------------------- poteaux et fils, plaques, flaques, panneaux
TP = anneaux(5.0)[0]; PT = []; NP = 13
with props():
    for i in range(NP):
        d = per[-1]*(i+.62)/NP
        for _ in range(30):
            x, y = sur(TP, d)
            if any(math.dist((x, y), e) < 2.9 for e in ENTREES) or (-9 < x < 18.5 and y > -20) or (AX-3.2 < x < AX+3. and y > -20): d += .8
            else: break
        x2, y2 = sur(T0, d); a = math.atan2(y2-y, x2-x); PT.append((x, y, a)); lathe((x, y, -.05), [(.13, 0), (.12, 3.), (.095, 7.3), (.001, 7.33)], LATTE, 10); c, s_ = math.cos(a), math.sin(a)
        for z in (6.95, 6.45): box((x, y, z), (1.5 if z > 6.5 else 1.0, .09, .10), LATTE, .008, a+P/2*0); [lathe((x+c*q, y+s_*q, z+.05), [(.025, 0), (.045, .02), (.03, .05), (.045, .08), (.001, .11)], PLAST[5], 8) for q in ((-.66, 0.3, .66) if z > 6.5 else (-.42, .42))]
        if i % 4 == 1: lathe((x+c*.32, y+s_*.32, 5.2), [(.20, 0), (.22, .05), (.22, .62), (.18, .70), (.001, .72)], GRIS, 16)
        COL.append([[x, y, 1.5], [.12, .12, 1.5], 0])
    for i in range(NP):
        (xa, ya, aa), (xb, yb, ab) = PT[i], PT[(i+1) % NP]; L = math.dist((xa, ya), (xb, yb))
        for q, z in ((-.66, 7.10), (.3, 7.10), (.66, 7.10), (-.42, 6.60)):
            A_, B_ = Vector((xa+math.cos(aa)*q, ya+math.sin(aa)*q, z)), Vector((xb+math.cos(ab)*q, yb+math.sin(ab)*q, z)); tube([tuple(A_.lerp(B_, t)-Vector((0, 0, L*.045*4*t*(1-t)))) for t in np.linspace(0, 1, 11)], .011, NOIRV, 3)
    for i in range(16):   # plaques d'egout et avaloirs
        d = per[-1]*(i+.1)/16; x, y = sur(anneaux(1.6 if i % 2 else -1.4)[0], d); lathe((x, y, Zr-.01), [(.36, 0), (.36, .014), (.31, .016), (.30, .010), (.22, .012), (.21, .018), (.10, .018), (.09, .012), (.001, .012)], GRIS, 24)
        x, y = sur(anneaux(3.38 if i % 2 else -3.38)[0], d+6); x2, y2 = sur(anneaux(0.)[0], d+6); a = math.atan2(y2-y, x2-x)+P/2; box((x, y, Zr+.004), (.62, .26, .016), NOIRM, 0, a); [box((x+math.cos(a)*q, y+math.sin(a)*q, Zr+.014), (.03, .24, .01), GRIS, 0, a) for q in np.linspace(-.26, .26, 7)]
    PAN = mat("panneaublanc", None, "#f1eee6", .5)
    def panneau(x, y, a, t, rond=True, h=2.3):
        tube([(x, y, 0), (x, y, h+.1)], .03, GRIS, 8); K = T_(x, y, h) @ Rz(a)
        if rond: o = lathe((0, 0, 0), [(.32, 0), (.32, .02), (.25, .021), (.001, .021)], ROUGE, 28); o.data.transform(K @ T_(0, -.03, 0) @ Mx.Rotation(P/2, 4, 'X')); o = lathe((0, 0, 0), [(.245, .0), (.245, .024), (.001, .024)], PAN, 28); o.data.transform(K @ T_(0, -.03, 0) @ Mx.Rotation(P/2, 4, 'X')); o = texte(t, .24, NOIR, (0, 0, 0), 0, .006); o.data.transform(K @ T_(0, -.056, 0))
        else: B(K, (0, -.03, 0), (.94, .03, .56), PLAST[2], .03, seg=2); o = texte(t, .115, NOIR, (0, 0, 0), 0, .006); o.data.transform(K @ T_(0, -.05, 0))
        COL.append([[x, y, 1.1], [.06, .06, 1.1], 0])
    panneau(-22., -13.6, P/2, "30"); panneau(33., -23.6, -P/2, "30"); panneau(20.6, -13.6, -P/2, "ATTENTION\nCANARDS\nIVRES", False); panneau(-6., -63.4, P/2, "SENS\nINTERDIT\nDE S'ENNUYER", False); panneau(66.9, -40., P, "RALENTIR\nOU PAS", False)
for i, (x, y, rx, ry) in enumerate(((9.5, -17.2, 1.7, .55), (-19., -20.3, 2.2, .6), (33., -16.4, 1.5, .5), (54., -28.5, .7, 1.8), (-58., -47., .8, 2.1), (-15., -57.2, 2.4, .7), (22., -59.6, 1.8, .6), (45., -57., 1.4, .5), (-34., -26.5, 1.9, .9), (-1.5, -21.3, 1.1, .4))):
    r = random.Random(i); z = (Zr+.004) if abs(ecart(x, y)) < 3.5 else -.008; v = [(x+rx*math.cos(t)*(1+.22*math.sin(t*3+i)+.10*math.sin(t*5+i*2)), y+ry*math.sin(t)*(1+.2*math.sin(t*2+i*3)), z) for t in np.linspace(0, 2*P, 40)[:-1]]
    with props(): o = obj(v, [tuple(range(len(v)))], FLAQUE)
    if o.data.polygons[0].normal.z < 0: o.data.flip_normals()
with props():   # des vies derriere les maisons : linge, trampoline, balancoire
    for x, y, L, a in ((-36., 3.5, 5., 0.), (38.5, 2.5, 4.5, .1), (-3., -79., 5., 0.)):
        K = T_(x, y, 0) @ Rz(a); [TU(K, [(s_*L/2, 0, 0), (s_*L/2, 0, 2.0)], .035, GRIS, 8) for s_ in (-1, 1)]; [B(K, (s_*L/2, 0, 1.95), (.05, 1.1, .05), GRIS, .005) for s_ in (-1, 1)]; r = random.Random(int(x))
        for yy in (-.45, .45):
            TU(K, [(-L/2+L*t, yy, 1.97-.10*4*t*(1-t)) for t in np.linspace(0, 1, 9)], .006, PLAST[5], 3)
            for i in range(5): B(K, (-L/2+.5+i*(L-1)/4, yy, 1.87-.42), (r.uniform(.4, .7), .012, r.uniform(.6, .95)), PLAST[(i*2+int(yy > 0)) % 6], 0)
    x, y = -52., 4.; lathe((x, y, 0), [(1.45, .72), (1.55, .74), (1.55, .80), (1.40, .80), (1.38, .76), (.001, .74)], PLAST[4], 32); lathe((x, y, 0), [(1.38, .775), (.001, .77)], NOIR, 32); [tube([(x+1.45*math.cos(i*P/3), y+1.45*math.sin(i*P/3), 0), (x+1.45*math.cos(i*P/3), y+1.45*math.sin(i*P/3), .75)], .03, GRIS, 6) for i in range(6)]; COL.append([[x, y, .4], [1.3, 1.3, .38], 0])
# glissiere au bout du monde
def glissiere(x0, y0, x1, y1):
    L = math.dist((x0, y0), (x1, y1)); a = math.atan2(y1-y0, x1-x0); n = int(L/3)
    with props():
        for z in (.50, .62): box(((x0+x1)/2, (y0+y1)/2, z), (L, .05, .10), INOX, .02, a, seg=2)
        for i in range(n+1): t = i/n; box((x0+(x1-x0)*t, y0+(y1-y0)*t, .3), (.09, .12, .7), NOIRM, .01, a)
    COL.append([[(x0+x1)/2, (y0+y1)/2, 1.2], [L/2, .12, 1.3], a])
for q in ((-86, -82, 86, -82), (86, -82, 86, -14.6), (86, -5.4, 86, 15.8), (86, 15.8, 11.4, 15.8), (-11.4, 15.8, -86, 15.8), (-86, 15.8, -86, -65.4), (-86, -74.6, -86, -82)): glissiere(*q)
# les deux bretelles vers la corniche : elles passent par-dessus le trottoir, comme les entrees de garage
def bretelle(cx, cy, a0, pts, sens):
    e = lambda t: Vector((math.cos(a0+t), math.sin(a0+t), 0)); lig = []; L = [Vector((*q, 0)) for q in pts]; sp = []
    for i in range(1, len(L)-2):
        for t in np.linspace(0, 1, 9)[:-1]: p, q, r, w = L[i-1:i+3]; sp.append(.5*(2*q+(r-p)*t+(2*p-5*q+4*r-w)*t*t+(3*q-p-3*r+w)*t**3))
    sp.append(L[-2]); U = np.linspace(-1, 1, 9)
    for R, z, w in ((RC+2.95, Zr+.02, 5.4), (RC+3.55, .014, 5.0)): lig.append([(cx, cy, z)+(0,) if 0 else (cx+R*math.cos(a0+u*w/R), cy+R*math.sin(a0+u*w/R), z) for u in U])
    for i, p in enumerate(sp):
        d = (sp[min(i+1, len(sp)-1)]-sp[max(i-1, 0)]).normalized(); n = Vector((-d.y, d.x, 0)); dd = (p-sp[0]).length; w = 3.3+1.5*math.exp(-(dd/2.4)**2); lig.append([(p.x+n.x*u*w, p.y+n.y*u*w, .012 if dd < 2.4 else 0.) for u in U])
    for r_, m_ in ((range(0, 1), BORD), (range(1, len(lig)-1), ASPH)):
        v = [q for l in lig for q in l]; f = [(i*9+k, i*9+k+1, (i+1)*9+k+1, (i+1)*9+k) for i in r_ for k in range(8)]; o = obj(v, f, m_)
        if o.data.polygons[0].normal.z < 0: o.data.flip_normals()
        SOLS.append(o)
    for i in range(3, len(lig)-1):
        for k, s_ in ((0, -1), (8, 1)):
            A_, B_ = Vector(lig[i][k]), Vector(lig[i+1][k]); 
            if (A_-B_).length > .2: box(tuple((A_+B_)/2+Vector((0, 0, -.02))), ((A_-B_).length+.05, .16, .10), BORD, .01, math.atan2(B_.y-A_.y, B_.x-A_.x))
    x = pts[-2][0]-sens*4.; y = pts[-2][1]; AR = mat("arche", "chene", "#7d4f33", .7, grain='z')
    with props():
        for q in (-1, 1): box((x, y+q*4.25, 2.6), (.34, .34, 5.2), AR, .03, seg=2); box((x, y+q*4.25, .25), (.62, .62, .5), mat("socle", "pierre", "#d8cbb5", .9), .03); COL.append([[x, y+q*4.25, 2.], [.3, .3, 2.], 0])
        box((x, y, 5.05), (.26, 9.3, .30), AR, .03, seg=2); box((x, y, 4.05), (.12, 6.6, 1.25), NOIRM, .03, seg=2); [tube([(x, y+q*2.9, 4.6), (x, y+q*2.9, 5.0)], .02, NOIRM, 6) for q in (-1, 1)]
        texte("LA CORNICHE", .78, ENSJ, (x-sens*.075, y, 4.18), -sens*P/2, .05); texte("virages serrés, belle vue", .24, ENSC, (x-sens*.075, y, 3.63), -sens*P/2, .03)
        texte("CHEZ NOUS", .78, ENSJ, (x+sens*.075, y, 4.18), sens*P/2, .05); texte("essuie tes pneus", .24, ENSC, (x+sens*.075, y, 3.63), sens*P/2, .03)
        for q in range(9): box((x, y-4.1+q*1.025, 4.86), (.10, .10, .10), AMP, .02)
    for s_ in (-1, 1): light('AREA', (x+s_*.5, y, 3.9), 34, "#ffb050", 5.5, (0, 0, 0), size_y=.5); GLOW.append([[x+s_*.1, y, 4.1], 3.2, "#ff9a30"])
bretelle(-48., -44.5, 1.25*P, [(-57.9, -54.4), (-62.2, -58.7), (-68., -64.), (-76., -68.8), (-84., -70.), (-90., -70.), (-96., -70.)], -1)
bretelle(48., -32.5, .25*P, [(57.9, -22.6), (62.2, -18.3), (68., -13.6), (76., -10.7), (84., -10.), (90., -10.), (96., -10.)], 1)
lampadaire(-67.5, -58.4, -2.2); lampadaire(-80., -74.2, P/2); lampadaire(66.8, -19.2, 2.2); lampadaire(80., -5.6, -P/2)
for o in STATIC+PROPS: deplier(o)
from mathutils.bvhtree import BVHTree   # ou pousse l'herbe : la ou, vu d'en haut, le sol est encore de l'herbe
V_, F_, G_ = [], [], []
for o in STATIC+PROPS:
    m = o.data.materials[0].name
    if m in ("feuillesombre", "ecorce"): continue
    k = len(V_); V_ += [v.co.copy() for v in o.data.vertices]; F_ += [[i+k for i in p.vertices] for p in o.data.polygons]; G_ += [m == "herbe"]*len(o.data.polygons)
bv = BVHTree.FromPolygons(V_, F_); gz = np.zeros((405, 704), 'u1')
for j in range(405):
    for i in range(704):
        r = bv.ray_cast(Vector((-88+(i+.5)*.25, 17.2-(j+.5)*.25, .75)), Vector((0, 0, -1)), 2.); gz[j, i] = 255 if r[0] is not None and G_[r[2]] else 0
from PIL import Image as Img; Img.fromarray(gz).save(OUT+"/gazon.png")
sol = []
for o in SOLS:
    me = o.data; me.calc_loop_triangles(); sol += [[round(c, 3) for c in me.vertices[i].co] for t in me.loop_triangles if t.normal.z > .3 for i in t.vertices]
json.dump({"col": COL, "glow": GLOW, "sol": sol, "rampe": RAMPE, "porte": [PX, PL, PH], "arbres": ARBRES, "vert": VERT, "places": PLACES, "fumees": FUMEES, "etiq": ETIQ, "axe": [[round(a, 2), round(b, 2)] for a, b in anneau(0)]}, open(OUT+"/villa.json", "w"))
print("QUARTIER surfaces", len(STATIC), tr(STATIC), "objets", len(PROPS), tr(PROPS), "sols", len(sol)//3, "col", len(COL))
if __name__ == "__main__" and sys.argv[1] == "apercu":
    scn.render.resolution_x, scn.render.resolution_y = 720, 405; scn.cycles.samples = 12; scn.cycles.use_denoising = True; scn.view_settings.view_transform = 'AgX'; scn.view_settings.look = 'AgX - Medium High Contrast'; scn.view_settings.exposure = .7; scn.cycles.max_bounces = 3; bg.inputs[1].default_value = 3.; bg.inputs[0].default_value = (.045, .042, .070, 1)
    V = {"i": ((27., -19., 2.0), (36., -6., 1.8)), "j": ((-1, -20., 1.8), (-4.5, -28, 1.4)), "k": ((5, -36, 2.2), (-2., -41, .6)), "l": ((-60., -60., 2.), (-48., -70., 1.6)), "m": ((30, -57.5, 1.8), (17., -70., 1.8)), "a": ((6, -24, 1.9), (-1.5, -5, 1.6)), "b": ((-14, -23, 2.2), (-31, -38, 1.8)), "c": ((-28, -35.6, 1.7), (-27, -44, 1.1)), "d": ((14.5, -12, 2.), (10.5, 9, 1.)), "e": ((30, -58.5, 1.8), (-20, -61, 1.5)), "f": ((0, -110, 60), (0, -35, 0)), "g": ((15, 12.5, 1.9), (4, 11, .2)), "h": ((-30, -17.5, 1.8), (30, -12, 1.4))}
    for k in sys.argv[2:]: camera(*V[k]); scn.render.filepath = f"{OUT}/ap_{k}.jpg"; scn.render.image_settings.file_format = 'JPEG'; bpy.ops.render.render(write_still=True)
