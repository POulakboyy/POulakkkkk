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
ENDU = mat("enduit", "platre", "#f2e4cd", .95, sat=.3, taille=3.); LATTE = mat("latte", "chene", "#b98755", .8, grain='z'); TUILE = mat("tuile", "ardoise", "#8f8a92", .9, sat=.3, taille=1.6); LAMBZ = mat('lambrisz', 'noyer', '#a8764c', .7, grain='z'); PORTEV = mat("portevilla", "noyer", "#7fae9d", .6, sat=.1, grain='z')
VITRE = mat("vitrechaude", None, "#ffb566", .2, emit=2.6); VITRF = mat("vitrefroide", None, "#8fd4ff", .2, emit=2.2); NUITV = mat("vitrenoire", None, "#0d1524", .06); BRV = [mat("briqueverre%d" % i, None, c, .15, emit=e) for i, (c, e) in enumerate((("#ffb36a", 1.0), ("#ffc27e", 1.3), ("#f0a058", .8)))]; LEDB = mat("ledblanche", None, "#eef6ff", emit=9.); ROUGE = mat("rougestation", None, "#c62f26", .3); CREM2 = mat("cremestation", None, "#f2e8d2", .35); VERT2 = mat("vertstation", None, "#1f6f66", .35)
FEU = [mat("feuillage%d" % i, None, c, .7) for i, c in enumerate(["#3f6b2c", "#567d35", "#2c5230", "#7a7a35"])]; SOMBRE = mat("feuillesombre", None, "#16240f", 1.); ECORCE = mat("ecorce", "ardoise", "#a58a70", 1., sat=.4, taille=.7); INOX = mat("inoxq", None, "#b9bec4", .3, metal=1.)
POIDS = {"herbe": .34, "asphalte": .9, "gravier": 1.1, "trottoir": .8, "bordure": .4, "ligne": .4, "enduit": .6, "tuile": .3, "carreau": 1.1, "latte": .6}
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
for x0, y0, x1, y1 in ((-88, -84, 88, -84), (88, -84, 88, 17.2), (88, 17.2, 11.05, 17.2), (-11.05, 17.2, -88, 17.2), (-88, 17.2, -88, -84)):   # la colline descend
    dx, dy = x1-x0, y1-y0; L = math.hypot(dx, dy); nx, ny = dy/L, -dx/L; obj([(x0, y0, ZH), (x1, y1, ZH), (x1+nx*16, y1+ny*16, -14), (x0+nx*16, y0+ny*16, -14)], [(0, 3, 2, 1)], HERBE)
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
def feuilles(pts, nor, t, m, r):
    v, f, n = [], [], []
    for p, d in zip(pts, nor):
        p = Vector(p); d = Vector(d).normalized(); a = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.7, .5))); u = (a-d*a.dot(d)*.55).normalized(); w = u.cross(d+Vector((r.uniform(-.7, .7), r.uniform(-.7, .7), r.uniform(-.7, .7)))).normalized(); L = t*r.uniform(.7, 1.35); k = len(v); v += [tuple(p), tuple(p+u*L*.5+w*L*.27+d*L*.05), tuple(p+u*L-d*L*.10), tuple(p+u*L*.5-w*L*.27+d*L*.05)]; f.append((k, k+1, k+2, k+3)); q = (d*1.6+Vector((0, 0, .5))+a*.35).normalized(); n += [tuple(q)]*4
    o = obj(v, f, m); o.data.shade_smooth(); o.data.normals_split_custom_set_from_vertices(n); return o
def touffe(c, rx, ry, rz, nb, t, r, mats=(0, 1, 2)):
    v, f = [], []; ico = bmesh.new(); bmesh.ops.create_icosphere(ico, subdivisions=2, radius=1.); 
    for q in ico.verts: k = .80+.13*math.sin(q.co.x*5+c[0])+.10*math.sin(q.co.y*6+c[1]*2)+.08*math.sin(q.co.z*7); v.append((c[0]+q.co.x*rx*k, c[1]+q.co.y*ry*k, c[2]+q.co.z*rz*k))
    f = [[q.index for q in p.verts] for p in ico.faces]; ico.free(); obj(v, f, SOMBRE, smooth=True)
    for i, mi in enumerate(mats):
        pts, nor = [], []
        for _ in range(nb//len(mats)):
            a, z = r.uniform(0, 2*P), r.uniform(-.75, 1.); s = math.sqrt(max(0, 1-z*z)); k = r.uniform(.78, 1.04); pts.append((c[0]+rx*k*s*math.cos(a), c[1]+ry*k*s*math.sin(a), c[2]+rz*k*z)); nor.append((s*math.cos(a)/rx, s*math.sin(a)/ry, z/rz))
        feuilles(pts, nor, t, FEU[mi], r)
def arbre(x, y, h, r0, g):
    r = random.Random(g); k = r.uniform(-.25, .25)
    with props():
        tr = [(x+k*(i/6)**2, y+k*.5*(i/6), h*.62*i/6-.1) for i in range(7)]
        for i in range(6): tube([tr[i], tr[i+1]], .15*r0/1.7*(1-i*.09), ECORCE, 9)
        som = Vector(tr[-1]); boules = [(som+Vector((0, 0, r0*.55)), r0*.82)]
        for i in range(5): a = i*2*P/5+r.uniform(-.3, .3); d = r0*.66; boules.append((som+Vector((d*math.cos(a), d*math.sin(a), r.uniform(-.15, .45)*r0)), r0*r.uniform(.48, .64)))
        for c, q in boules: tube([tuple(som-Vector((0, 0, .5))), tuple(som.lerp(c, .5)+Vector((0, 0, .05))), tuple(c)], .05, ECORCE, 6); touffe(tuple(c), q, q, q*.82, int(210*q*q/.6), .27, r, (0, 1, 2) if g % 4 else (1, 3, 0))
    COL.append([[x, y, 1.4], [.17, .17, 1.4], 0]); ARBRES.append([x, y])
def cypres(x, y, h, g):
    r = random.Random(g)
    with props():
        tube([(x, y, -.1), (x, y, .7)], .10, ECORCE, 8); n = 6
        for i in range(n): t = i/(n-1); q = .62*(1-t)**.75*(.55+.45*min(1, t*5))+.10; touffe((x, y, .55+h*.92*t), q, q, h/n*.85, int(300*q+40), .17, r, (2, 0))
    COL.append([[x, y, 1.], [.35, .35, 1.], 0])
def haie(x0, y0, x1, y1, h, e, g):
    L = math.dist((x0, y0), (x1, y1)); a = math.atan2(y1-y0, x1-x0); r = random.Random(g); c, s = math.cos(a), math.sin(a); mx, my = (x0+x1)/2, (y0+y1)/2
    with props():
        n = max(2, int(L/.8)); v, f = [], []; prof = [(-e*.44, 0), (-e*.46, h*.5), (-e*.36, h*.9), (0, h*.95), (e*.36, h*.9), (e*.46, h*.5), (e*.44, 0)]
        for i in range(n+1):
            for u, z in prof: w = .04*math.sin(i*2.3+z*4+u*9); t = -L/2+L*i/n; v.append((mx+c*t-s*(u+w), my+s*t+c*(u+w), z+w*.8))
        k = len(prof)
        for i in range(n):
            for j in range(k-1): f.append((i*k+j, i*k+j+1, (i+1)*k+j+1, (i+1)*k+j))
        f += [tuple(range(k)), tuple(reversed(range(n*k, n*k+k)))]; o = obj(v, f, SOMBRE, smooth=True)
        for mi in (0, 1, 2):
            pts, nor = [], []
            for _ in range(int(L*(2*h+e)*20)):
                t = r.uniform(-L/2, L/2); q = r.uniform(0, 2*h+e)
                if q < h: u, z, nn = -e/2, q, (0, -1, .15)
                elif q < 2*h: u, z, nn = e/2, q-h, (0, 1, .15)
                else: u, z, nn = q-2*h-e/2, h, (0, 0, 1)
                w = r.uniform(-.05, .03); pts.append((mx+c*t-s*u, my+s*t+c*u, z+w)); nor.append((-s*nn[1], c*nn[1], nn[2]))
            feuilles(pts, nor, .15, FEU[mi], r)
    COL.append([[mx, my, h/2], [L/2, e*.42, h/2], a])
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
    f = FONTE.get(police) or FONTE.setdefault(police, D.fonts.load(sorted(glob.glob(os.path.dirname(os.path.abspath(__file__))+"/../polices/"+police+".ttf"))[0])); c = D.curves.new("t", 'FONT'); c.body = s; c.font = f; c.size = h; c.extrude = ep/2; c.align_x = 'CENTER'; c.align_y = 'CENTER'; c.resolution_u = 3; o = D.objects.new("t", c); scn.collection.objects.link(o); me = D.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); D.objects.remove(o)
    q = D.objects.new("texte", me); q.data.transform(Matrix.Translation(p) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(rx, 4, 'X')); link(q, m); return q
with props():   # plantes de la cour, boite aux lettres
    for x in (PX-1.9, PX+1.9): lathe((x, -5.95, 0), [(.25, 0), (.29, .02), (.34, .5), (.36, .52), (.36, .56), (.31, .56), (.30, .48), (.001, .48)], POT, 28); COL.append([[x, -5.95, .5], [.33, .33, .5], 0]); touffe((x, -5.95, 1.0), .42, .42, .52, 260, .15, R_, (0, 1))
    box((-9.2, -12.2, .55), (.07, .07, 1.1), NOIRM, .01); box((-9.2, -12.2, 1.2), (.24, .42, .28), ROUGE, .05, seg=4); box((-9.33, -12.2, 1.26), (.012, .26, .03), NOIR, .004)
haie(-9.4, -5.6, -9.4, -11.6, 1.1, .7, 3); haie(17.9, -12.6, 17.9, 14.4, 1.7, .8, 4); haie(1.5, -6.6, 8.2, -6.6, .55, .55, 5); haie(8.6, -4.8, 8.6, 4.6, .8, .5, 6); haie(-24., -12.4, -10.2, -12.4, 1.1, .7, 7)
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
def maison(x, y, a, w, d, st, g):
    r = random.Random(g); s, sp = len(STATIC), len(PROPS); nl = len(GLOW); mur = mat("mur%d" % g, *(("platre", ("#e8c9a4", "#d9a98a", "#c9cfc4", "#e6dcc6")[g % 4], 1.) if g % 3 else ("briqueblanche", "#c9b49a", 1.)), sat=.35, taille=3. if g % 3 else 2.2); POIDS[mur.name] = .32; h = 5.4 if st > 1 else 3.1; M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(a, 4, 'Z')
    box((0, 0, h/2), (w, d, h), mur, 0); box((0, 0, .15), (w+.08, d+.08, .4), BORD, .01)
    hr = d*.36; o = obj([(-w/2-.4, -d/2-.45, h-.12), (w/2+.4, -d/2-.45, h-.12), (w/2+.4, d/2+.45, h-.12), (-w/2-.4, d/2+.45, h-.12), (-w/2-.4, 0, h+hr), (w/2+.4, 0, h+hr)], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 3, 2, 1)], TUILE); obj([(-w/2, -d/2, h), (-w/2, d/2, h), (-w/2, 0, h+hr*.96), (w/2, -d/2, h), (w/2, d/2, h), (w/2, 0, h+hr*.96)], [(0, 2, 1), (3, 4, 5)], mur); box((0, 0, h+hr+.02), (w+.8, .22, .09), TUILE, .02)
    for sy in (-1, 1): box((0, sy*(d/2+.42), h-.1), (w+.8, .12, .14), CREME, .02)
    box((w*.28, d*.12, h+hr*.75), (.6, .6, hr*1.2), BRIQ, .01); allume = []
    def fen(px, pz, fw, fh, on):
        box((px, -d/2-.02, pz), (fw+.16, .08, fh+.16), CREME, .012); box((px, -d/2-.05, pz), (fw, .05, fh), (VITRF if r.random() < .22 else VITRE) if on else NUITV, 0); box((px, -d/2-.085, pz), (.045, .03, fh), CREME, 0); box((px, -d/2-.085, pz+fh*.12), (fw, .03, .045), CREME, 0); box((px, -d/2-.1, pz-fh/2-.1), (fw+.3, .22, .06), CREME, .012)
        for sx in (-1, 1): box((px+sx*(fw/2+.28), -d/2-.05, pz), (.4, .05, fh+.1), (VERT2, ROUGE, LAMBX, NOIRM)[g % 4], .012)
        if on: allume.append((px, pz))
    n = max(2, int(w/2.6)); pe = r.randrange(n)
    for e in range(st):
        for i in range(n):
            px = -w/2+w*(i+.5)/n
            if e == 0 and i == pe: box((px, -d/2-.03, 1.1), (1.1, .1, 2.2), CREME, .012); box((px, -d/2-.07, 1.06), (.94, .06, 2.08), (ROUGE, VERT2, LAMBX, NOIR)[(g+1) % 4], .02, seg=2); box((px, -d/2-.6, .06), (1.6, 1.2, .12), BORD, .02); box((px, -d/2-.5, 2.5), (1.6, 1., .08), TUILE, .01); light('POINT', M @ Vector((px, -d/2-.35, 2.3)), 26, "#ffb067", .06); GLOW.append([list(M @ Vector((px, -d/2-.3, 2.3))), .7, "#ffb067"])
            else: fen(px, 1.55+e*2.55, 1.1, 1.25, r.random() < .62)
    for px, pz in allume[:3]: light('AREA', M @ Vector((px, -d/2-.35, pz)), 12, "#ffb469", 1., (P/2+.3, 0, a))
    for o in STATIC[s:]: o.data.transform(M)
    COL.append([[x, y, h/2], [w/2, d/2, h/2], a])
# (x, y, orientation de la facade : -y local vers la rue)
for i, (x, y, a, w, d, st) in enumerate(((26.5, -34., P, 9., 7., 2), (41., -36., P, 8., 7.5, 1), (12.5, -36.5, P, 8.5, 7., 1), (38, -6.4, 0, 10., 7., 1), (58, -5.6, 0, 9., 7., 2), (-34, -5.6, 0, 11., 7., 2), (-54, -6.4, 0, 8.5, 7., 1),
        (-48, -71., P, 10., 7., 1), (-26, -72., P, 9., 7., 2), (-5, -71., P, 10., 7., 1), (17, -72., P, 9., 7.5, 2), (40, -71., P, 10., 7., 1), (79, -38., -P/2, 9., 7., 2), (-79, -40., P/2, 9., 7., 1))): maison(x, y, a, w, d, st, i+1)
haie(20., -30., 20., -40., 1.2, .7, 11); haie(33.8, -30., 33.8, -40., 1.2, .7, 12); haie(24., -12.4, 48., -12.4, 1.0, .7, 13) if 0 else None
for x0, x1, y in ((-62, -40, -64.6), (-20, -12, -64.6), (3, 11, -64.6), (24, 33, -64.6), (47, 60, -64.6)): haie(x0, y, x1, y, 1., .7, int(x1)+80)
for i, (x, y, h, r0) in enumerate(((-13.5, -10.2, 5.2, 1.7), (21.5, -9.5, 5.6, 1.9), (22., 4., 5., 1.6), (-15, 3., 5.4, 1.8), (-20, 12, 4.8, 1.5), (30, 10, 5.4, 1.8), (-3., -30.5, 5.8, 2.0), (4., -45., 5.4, 1.8), (-4., -51., 5.6, 1.9), (30, -50., 5.8, 2.), (14, -51, 5., 1.6), (46, -48, 5.4, 1.8), (-22, -52, 5.2, 1.7), (-42, -51.5, 5.8, 2.), (48., -27.5, 5.2, 1.6), (70, -22, 5.6, 1.9), (71, -55, 5.4, 1.8), (-70, -24, 5.6, 1.9), (-71, -56, 5., 1.7), (48, -8, 5., 1.6), (-45, -8, 5.2, 1.7), (-37, -73, 6., 2.), (6, -74, 5.8, 1.9), (28.5, -74, 5.6, 1.9), (52, -72, 5.4, 1.8))): arbre(x, y, h, r0, i+1)
for i, (x, y, h) in enumerate(((19.4, -11.5, 3.6), (19.6, 14.8, 4.), (-11.6, 14, 3.8), (-12.2, 9, 4.4), (-12., 4.5, 3.6), (-9.6, -26., 3.4), (-8.6, -34, 4.), (62, 10, 5), (-62, 8, 5), (76, -8, 4.6), (-76, -8, 4.8))): cypres(x, y, h, 40+i)
# glissiere au bout du monde
def glissiere(x0, y0, x1, y1):
    L = math.dist((x0, y0), (x1, y1)); a = math.atan2(y1-y0, x1-x0); n = int(L/3)
    with props():
        for z in (.50, .62): box(((x0+x1)/2, (y0+y1)/2, z), (L, .05, .10), INOX, .02, a, seg=2)
        for i in range(n+1): t = i/n; box((x0+(x1-x0)*t, y0+(y1-y0)*t, .3), (.09, .12, .7), NOIRM, .01, a)
    COL.append([[(x0+x1)/2, (y0+y1)/2, 1.2], [L/2, .12, 1.3], a])
for q in ((-86, -82, 86, -82), (86, -82, 86, 15.8), (86, 15.8, 11.4, 15.8), (-11.4, 15.8, -86, 15.8), (-86, 15.8, -86, -82)): glissiere(*q)
for o in STATIC+PROPS: deplier(o)
sol = []
for o in SOLS:
    me = o.data; me.calc_loop_triangles(); sol += [[round(c, 3) for c in me.vertices[i].co] for t in me.loop_triangles if t.normal.z > .3 for i in t.vertices]
json.dump({"col": COL, "glow": GLOW, "sol": sol, "rampe": RAMPE, "porte": [PX, PL, PH], "arbres": ARBRES, "etiq": ETIQ, "axe": [[round(a, 2), round(b, 2)] for a, b in anneau(0)]}, open(OUT+"/villa.json", "w"))
print("QUARTIER surfaces", len(STATIC), tr(STATIC), "objets", len(PROPS), tr(PROPS), "sols", len(sol)//3, "col", len(COL))
if __name__ == "__main__" and sys.argv[1] == "apercu":
    scn.render.resolution_x, scn.render.resolution_y = 720, 405; scn.cycles.samples = 12; scn.cycles.use_denoising = True; scn.view_settings.view_transform = 'AgX'; scn.view_settings.look = 'AgX - Medium High Contrast'; scn.view_settings.exposure = .7; scn.cycles.max_bounces = 3
    V = {"a": ((6, -24, 1.9), (-1.5, -5, 1.6)), "b": ((-14, -23, 2.2), (-31, -38, 1.8)), "c": ((-28, -35.6, 1.7), (-27, -44, 1.1)), "d": ((14.5, -12, 2.), (10.5, 9, 1.)), "e": ((30, -58.5, 1.8), (-20, -61, 1.5)), "f": ((0, -110, 60), (0, -35, 0)), "g": ((15, 12.5, 1.9), (4, 11, .2)), "h": ((-30, -17.5, 1.8), (30, -12, 1.4))}
    for k in sys.argv[2:]: camera(*V[k]); scn.render.filepath = f"{OUT}/ap_{k}.jpg"; scn.render.image_settings.file_format = 'JPEG'; bpy.ops.render.render(write_still=True)
