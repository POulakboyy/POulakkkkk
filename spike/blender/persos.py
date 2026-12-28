"""Personnages et cosmetiques. Sortie : persos.bin (pieces fusionnees ensuite par le jeu en un seul maillage par joueur)."""
import bpy, bmesh, math, os, sys, json, struct, random
import numpy as np
from mathutils import Vector, Matrix
OUT = os.environ["OUT"]; D = bpy.data
bpy.ops.wm.read_factory_settings(use_empty=True); scn = bpy.context.scene
SKIN, TOP, BOT, SHOE, HAIR, ACC, DARK, WHITE, HAT, HAT2, GLASS, METAL, TOP2, LIP, IRIS, MUZ, PINK = range(17)
BONES = {  # nom: (parent, tete, bout, rayon)
 "hips": (None, (0, 0, .94), (0, 0, 1.03), .11), "spine": ("hips", (0, 0, 1.05), (0, 0, 1.18), .11), "chest": ("spine", (0, 0, 1.22), (0, 0, 1.38), .13),
 "neck": ("chest", (0, .012, 1.46), (0, .005, 1.53), .05), "head": ("neck", (0, 0, 1.55), (0, 0, 1.75), .09)}
for s, n in ((1, "L"), (-1, "R")):
    BONES.update({"arm"+n: ("chest", (.158*s, 0, 1.398), (.35*s, 0, 1.19), .05), "fore"+n: ("arm"+n, (.35*s, 0, 1.19), (.51*s, -.004, 1.0), .04), "hand"+n: ("fore"+n, (.51*s, -.004, 1.0), (.6*s, -.01, .9), .035),
     "thigh"+n: ("hips", (.092*s, 0, .90), (.1*s, 0, .5), .075), "shin"+n: ("thigh"+n, (.1*s, 0, .5), (.104*s, .012, .1), .055), "foot"+n: ("shin"+n, (.104*s, .012, .09), (.11*s, -.13, .03), .045)})
BN = list(BONES)

def mk(v, f, name="o"):
    me = D.meshes.new(name); me.from_pydata([tuple(p) for p in v], [], f); me.update(); o = D.objects.new(name, me); scn.collection.objects.link(o); return o
def loft(rings, n=16, cap=True, p=2.0):
    """rings : (centre, rayon_x, rayon_y[, axe]) ; p = exposant (superellipse)"""
    v, f = [], []; C = [Vector(r[0]) for r in rings]; px = None
    for i, r in enumerate(rings):
        t = (C[min(i+1, len(C)-1)]-C[max(i-1, 0)]).normalized()
        if len(r) > 3: t = Vector(r[3]).normalized()
        x = Vector((1, 0, 0)) if abs(t.x) < .9 else Vector((0, 0, -1)); 
        if px is not None: x = px   # axe transporte : evite les anneaux vrilles
        y = t.cross(x).normalized(); x = y.cross(t).normalized(); px = x
        for k in range(n):
            a = 2*math.pi*k/n; c, s = math.cos(a), math.sin(a)
            v.append(C[i]+x*(r[1]*math.copysign(abs(c)**(2/p), c))+y*(r[2]*math.copysign(abs(s)**(2/p), s)))
    for i in range(len(rings)-1):
        for k in range(n): l = (k+1) % n; f.append((i*n+k, i*n+l, (i+1)*n+l, (i+1)*n+k))
    if cap: f += [tuple(reversed(range(n))), tuple(range(len(v)-n, len(v)))]
    return mk(v, f)
def ball(c, r, seg=16, fn=None, rot=None):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, seg*3//4), radius=1)
    r = (r, r, r) if isinstance(r, (int, float)) else r
    for v in bm.verts:
        p = Vector((v.co.x*r[0], v.co.y*r[1], v.co.z*r[2]))
        if fn: p = fn(p, v.co.copy())
        if rot is not None: p = rot @ p
        v.co = p+Vector(c)
    me = D.meshes.new("b"); bm.to_mesh(me); bm.free(); o = D.objects.new("b", me); scn.collection.objects.link(o); return o
def caps(a, b, ra, rb=None, n=10):
    a, b = Vector(a), Vector(b); rb = rb or ra; t = (b-a).normalized(); R = []
    for k in (-1, -.8, -.45, 0): c = math.sqrt(max(.02, 1-k*k)); R.append((a+t*ra*k, ra*c, ra*c, t))
    for k in (0, .45, .8, 1): c = math.sqrt(max(.02, 1-k*k)); R.append((b+t*rb*k, rb*c, rb*c, t))
    return loft(R, n)
def tube(pts, r, n=6, closed=False):
    P = [Vector(p) for p in pts]; N = len(P); v, f = [], []; up = None
    for i, p in enumerate(P):
        t = ((P[(i+1) % N] if closed or i < N-1 else p)-(P[i-1] if closed or i else p)).normalized()
        u = t.orthogonal().normalized() if up is None else (up-t*up.dot(t)).normalized(); up = u; w = t.cross(u); q = r[i] if isinstance(r, list) else r
        for k in range(n): a = 2*math.pi*k/n; v.append(p+(u*math.cos(a)+w*math.sin(a))*q)
    for i in range(N if closed else N-1):
        for k in range(n): j, l = (i+1) % N, (k+1) % n; f.append((i*n+k, i*n+l, j*n+l, j*n+k))
    if not closed: f += [tuple(reversed(range(n))), tuple(range(len(v)-n, len(v)))]
    return mk(v, f)
def join(obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join() if len(obs) > 1 else None; return obs[0]
def mod(o, t, **k):
    m = o.modifiers.new("m", t)
    for a, b in k.items(): setattr(m, a, b)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier=m.name)
def fuse(obs, tris, vox=.008, smooth=6):
    o = join(obs); mod(o, 'REMESH', mode='VOXEL', voxel_size=vox); mod(o, 'SMOOTH', factor=.5, iterations=smooth)
    n = sum(len(p.vertices)-2 for p in o.data.polygons); mod(o, 'DECIMATE', ratio=min(1, tris/n)); return o
def mirror(p): return (-p[0], p[1], p[2])

PARTS = {}
def segd(p, a, b): ab = b-a; t = max(0, min(1, (p-a).dot(ab)/ab.length_squared)); return (p-a-ab*t).length
def add(name, o, slot, bones, flat=None):
    """slot : entier ou fonction(position)->slot ; bones : liste candidate"""
    me = o.data; me.shade_smooth()
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    me.shade_smooth()
    if flat: me.set_sharp_from_angle(angle=math.radians(flat))
    vs, idx, key = [], [], {}
    cn = me.corner_normals
    for p in me.polygons:
        ct = p.center; sl = slot(ct) if callable(slot) else slot; tri = []
        for li in p.loop_indices:
            vi = me.loops[li].vertex_index; no = cn[li].vector; k = (vi, sl, round(no.x, 2), round(no.y, 2), round(no.z, 2))
            if k not in key:
                co = me.vertices[vi].co.copy(); ds = []
                for b in bones:
                    if b[-1] in "LR" and b[:-1] in ("thigh", "shin", "foot", "arm", "fore", "hand"):
                        side = co.x*(1 if b[-1] == "L" else -1)
                        if side < (-.02 if b.startswith("thigh") else 0): continue
                    _, h, t, r = BONES[b]; ds.append((max(0, segd(co, Vector(h), Vector(t))-r), b))
                dm = min(d for d, _ in ds); sg = .055 if co.z > 1.28 and abs(co.x) > .09 and name.startswith('top') else .03; w = sorted(((math.exp(-((d-dm)/sg)**2), b) for d, b in ds), reverse=True)[:4]; T = sum(x for x, _ in w)
                w = [(BN.index(b), x/T) for x, b in w]+[(0, 0.)]*(4-len(w)); key[k] = len(vs); vs.append((co, no.copy(), sl, w))
            tri.append(key[k])
        idx += [tri[0], tri[2], tri[1]]   # Godot : sens horaire
    P = PARTS.setdefault(name, {"v": [], "i": []}); b0 = len(P["v"]); P["v"] += vs; P["i"] += [b0+i for i in idx]
    D.objects.remove(o)
def add2(name, obs, slot, bones, flat=None):
    add(name, join(obs), slot, bones, flat)

# ================================================================= corps
HZ = 1.638  # centre tete
def headfn(p, u):
    z = u.z; x, y = p.x, p.y
    j = max(0, -z); k = 1-.30*j**1.6; x *= k; y *= 1-.10*j
    if z < 0 and y < 0: y -= .012*j           # menton
    if y > 0: y *= 1.06+.05*max(0, z)          # arriere du crane
    x *= 1-.05*max(0, z)
    if y < 0 and abs(z) < .35: y += .006*(1-abs(z)/.35)  # creux des yeux
    return Vector((x, y, p.z))
head = ball((0, 0, HZ), (.088, .098, .127), 28, headfn)
nose = ball((0, -.103, HZ-.022), (.0145, .02, .022), 12); bridge = caps((0, -.093, HZ+.014), (0, -.108, HZ-.02), .0085, .0105)
ears = [ball((s*.088, .008, HZ-.008), (.010, .021, .031), 12, None, Matrix.Rotation(-.25*s, 3, 'Z')) for s in (1, -1)]
neck = loft([((0, .014, 1.40), .064, .058), ((0, .014, 1.46), .060, .058), ((0, .012, 1.53), .056, .056), ((0, .006, 1.59), .058, .058)], 18)
brow = [caps((s*.018, -.0905, HZ+.034), (s*.052, -.080, HZ+.032), .0075, .006) for s in (1, -1)]
add("tete_humain", fuse([head, nose, bridge, neck]+ears+brow, 1700, .0055, 5), SKIN, ["neck", "head", "chest"])
for s in (1, -1):
    c = Vector((s*.0345, -.0815, HZ+.012)); R = Matrix.Rotation(.28*s, 3, 'Z')
    add("tete_humain", ball(c, (.0185, .0125, .0125), 14, None, R), WHITE, ["head"])
    add("tete_humain", ball(c+Vector((s*.0015-.0, -.0085, -.0005)), (.0088, .0055, .0095), 12, None, R), IRIS, ["head"])
    add("tete_humain", ball(c+Vector((s*.0015, -.0122, -.0005)), (.0045, .0028, .005), 8, None, R), DARK, ["head"])
    add("tete_humain", ball(c+Vector((s*.0015-.003, -.0142, .004)), (.0016, .0012, .0018), 6), WHITE, ["head"])
    lid = ball(c+Vector((0, .0003, .0012)), (.0205, .0142, .0142), 14, lambda p, u: Vector((p.x, p.y, max(p.z, .0035-.10*abs(p.x)))), R); add("tete_humain", lid, SKIN, ["head"])
    add("tete_humain", tube([c+R @ Vector((x*.0195, -.0125*math.sqrt(max(0, 1-(x*.95)**2))-.0015, .0048-.0022*abs(x))) for x in (-1, -.6, -.2, .2, .6, 1)], [.0008, .0016, .002, .002, .0016, .0008], 5), DARK, ["head"])
    add("brows", tube([(s*x, y, HZ+z) for x, y, z in ((.014, -.1005, .035), (.028, -.1000, .0405), (.043, -.0935, .0405), (.056, -.0835, .034))], [.0032, .005, .0045, .002], 6), HAIR, ["head"])
add("tete_humain", tube([(x*.026, -.0975+.010*x*x, HZ-.0635+.0055*x*x) for x in (-1, -.6, -.2, .2, .6, 1)], [.0009, .0026, .0033, .0033, .0026, .0009], 6), LIP, ["head"])
# bras + mains
ARM = []
for s in (1, -1):
    S_ = lambda p: (p[0]*s, p[1], p[2])
    arm = loft([(S_(p), a, b) for p, a, b in (((.235, 0, 1.328), .036, .040), ((.26, 0, 1.298), .040, .044), ((.31, 0, 1.238), .036, .039), ((.35, 0, 1.19), .034, .036), ((.39, 0, 1.143), .036, .037), ((.44, 0, 1.084), .031, .032), ((.5, -.003, 1.012), .022, .026), ((.515, -.004, .994), .022, .027))], 14)
    d = Vector((.643, 0, -.766)); q = Vector((.766, 0, .643)); w = Vector((.515, -.004, .994)); y = Vector((0, 1, 0)); H = [arm]
    H.append(loft([(S_(w+d*t), a, b, S_(d)) for t, a, b in ((0, .016, .026), (.03, .0165, .036), (.06, .016, .041), (.09, .0145, .040), (.1, .012, .036))], 14))
    for i, (o_, L) in enumerate(((-.030, .068), (-.0105, .076), (.0095, .072), (.0285, .058))):
        a = w+d*.09+y*o_; m = a+d*L*.5-q*.006; e = a+d*L-q*.018; H += [caps(S_(a), S_(m), .0098), caps(S_(m), S_(e), .0095, .0082)]
    a = w+d*.02-y*.026-q*.002; m = a+d*.035-y*.024-q*.008; e = m+d*.034-y*.008-q*.006; H += [caps(S_(a), S_(m), .013, .0108), caps(S_(m), S_(e), .0108, .0092)]
    add("body", fuse(H, 900, .0045, 3), SKIN, ["chest", "arm"+"RL"[s > 0], "fore"+"RL"[s > 0], "hand"+"RL"[s > 0]])
# ================================================================= tetes d'animaux (meme crane : chapeaux, lunettes et coupes restent compatibles)
def eyes(nm, x=.036, y=-.083, z=.018, r=.0215, lid=.35, iris=.62):
    for s in (1, -1):
        c = Vector((s*x, y, HZ+z)); R = Matrix.Rotation(.30*s, 3, 'Z')
        add(nm, ball(c, (r, r*.72, r*1.08), 16, None, R), WHITE, ["head"]); f = R @ Vector((-.12*r*s, -r*.70, 0))
        add(nm, ball(c+f*.92, (r*iris, r*.16, r*iris*1.12), 14, None, R), DARK, ["head"]); add(nm, ball(c+f*1.10+Vector((-.004, 0, .006)), (r*.2, r*.09, r*.22), 8), WHITE, ["head"])
        add(nm, ball(c+Vector((0, .0006, .001)), (r*1.10, r*.84, r*1.18), 16, lambda p, u: Vector((p.x, p.y, max(p.z, r*lid*(1-.9*abs(p.x)/r*.4)))), R), SKIN, ["head"])
def bete(nm, extra=(), tris=1500, chin=.6):
    def fn(p, u): j = max(0, -u.z); q = headfn(p, u); return Vector((q.x*(1+.16*j*chin), q.y, p.z*(1-.10*j)))
    nk = loft([((0, .014, 1.40), .066, .060), ((0, .014, 1.46), .062, .060), ((0, .012, 1.53), .058, .058), ((0, .006, 1.59), .062, .062)], 18)
    add(nm, fuse([ball((0, 0, HZ), (.088, .098, .127), 28, fn), nk]+list(extra), tris, .0055, 5), SKIN, ["neck", "head", "chest"])
def queue(nm, pts, r, slot=SKIN): add(nm, tube(pts, r, 9), slot, ["hips"])
# canard
bete("tete_canard", [caps((0, .02, HZ+.12), (.004, .05, HZ+.168), .015, .006), caps((0, .035, HZ+.115), (-.004, .075, HZ+.150), .014, .006)], 1400, .3)
def bec(z0, dz, L, w, t): return loft([((0, y, HZ+z0+zz*dz), w*a, t*h, (0, -1, 0)) for y, a, h, zz in ((-.070, .62, 1.0, 0), (-.095, .66, 1.05, -.1), (-.115, .72, .8, -.55), (-.135, .92, .55, -.95), (-.155*L, 1.04, .42, -1.0), (-.172*L, .92, .32, -.88), (-.181*L, .55, .2, -.75))], 18)
add("tete_canard", fuse([bec(-.018, .020, 1.04, .043, .026)], 420, .004, 2), MUZ, ["head"]); add("tete_canard", fuse([bec(-.046, .006, .97, .037, .013)], 300, .004, 2), MUZ, ["head"])
for s in (1, -1): add("tete_canard", ball((s*.011, -.128, HZ-.0185), (.0028, .006, .003), 8), DARK, ["head"])
eyes("tete_canard", .042, -.074, .030, .024, .30)
queue("tete_canard", [(0, .09, .95), (0, .15, .97), (0, .195, 1.02), (0, .205, 1.075)], [.055, .05, .032, .008])
# museau commun
def museau(nm, y, z, rx, rz, nez, big=1., bouche=True):
    add(nm, fuse([ball((s*rx*.42, y, HZ+z), (rx*.68, .040, rz), 14) for s in (1, -1)]+[ball((0, y+.006, HZ+z-rz*.55), (rx*.62, .030, rz*.62), 12)], 420, .0045, 3), MUZ, ["head"])
    add(nm, ball((0, y-.037, HZ+z+rz*.72), (.0135*big, .010*big, .0095*big), 12), nez, ["head"])
    if bouche: add(nm, tube([(0, y-.0385, HZ+z+rz*.4), (0, y-.040, HZ+z-rz*.15)], .0018, 5), DARK, ["head"]); [add(nm, tube([(0, y-.0395, HZ+z-rz*.15), (s*rx*.35, y-.0395, HZ+z-rz*.52), (s*rx*.75, y-.031, HZ+z-rz*.38)], .0018, 5), DARK, ["head"]) for s in (1, -1)]
def oreille(c, w, h, d, tilt, n=5):   # oreille pointue
    R = Matrix.Rotation(tilt, 3, 'Y'); return loft([(Vector(c)+R @ Vector((0, 0, h*t)), w*(1-t)**.75+.003, d*(1-t)**.6+.002, R @ Vector((0, 0, 1))) for t in (0, .25, .5, .75, .97)], 14)
bete("tete_chat", [oreille((s*.056, .010, HZ+.082), .036, .092, .016, .30*s) for s in (1, -1)])
for s in (1, -1):
    add("tete_chat", oreille((s*.057, -.004, HZ+.092), .022, .066, .008, .30*s), PINK, ["head"])
    for k in (-1, 0, 1): add("tete_chat", tube([(s*.030, -.116, HZ-.040+.006*k), (s*.075, -.112, HZ-.036+.014*k), (s*.118, -.096, HZ-.040+.022*k)], [.0013, .0011, .0006], 4), WHITE, ["head"])
museau("tete_chat", -.088, -.040, .036, .023, PINK, .85); eyes("tete_chat", .039, -.079, .018, .0235, .42, .72)
queue("tete_chat", [(0, .09, .93), (.02, .17, .87), (.06, .25, .87), (.09, .30, .95), (.08, .32, 1.06), (.05, .31, 1.13)], [.026, .024, .022, .021, .020, .010])
bete("tete_ours", [ball((s*.074, .012, HZ+.098), (.036, .020, .036), 16) for s in (1, -1)], 1500, 1.)
for s in (1, -1): add("tete_ours", ball((s*.075, -.0035, HZ+.099), (.022, .009, .022), 12), MUZ, ["head"])
museau("tete_ours", -.090, -.036, .043, .029, DARK, 1.35); eyes("tete_ours", .036, -.083, .024, .0175, .35, .74); queue("tete_ours", [(0, .10, .98), (0, .135, .985), (0, .15, .985)], [.036, .034, .015])
def lap(s, g=0.): return tube([(s*.034, .012-g, HZ+.095), (s*.042, .018-g, HZ+.17), (s*.054, .026-g*.8, HZ+.25), (s*.062, .038-g*.6, HZ+.315), (s*.064, .046, HZ+.345)], [.022-g*.8, .026-g*.8, .027-g*.8, .020-g*.8, .006], 10)
bete("tete_lapin", [lap(1), lap(-1)], 1700, .8)
for s in (1, -1): add("tete_lapin", lap(s, .013), PINK, ["head"]); add("tete_lapin", box_ if False else ball((s*.0065, -.122, HZ-.074), (.0062, .0035, .012), 8), WHITE, ["head"])
museau("tete_lapin", -.086, -.042, .034, .022, PINK, .8); eyes("tete_lapin", .040, -.078, .022, .0235, .28, .74); queue("tete_lapin", [(0, .10, .98), (0, .14, .985), (0, .165, .985)], [.045, .048, .020], WHITE)
bete("tete_cochon", [oreille((s*.058, -.012, HZ+.085), .034, .072, .012, .75*s) for s in (1, -1)], 1500, 1.2)
add("tete_cochon", loft([((0, -.080, HZ-.028), .036, .030, (0, -1, 0)), ((0, -.112, HZ-.026), .034, .028, (0, -1, 0)), ((0, -.128, HZ-.025), .037, .030, (0, -1, 0)), ((0, -.133, HZ-.025), .031, .025, (0, -1, 0))], 20), MUZ, ["head"])
for s in (1, -1): add("tete_cochon", ball((s*.0125, -.1325, HZ-.025), (.0058, .003, .0095), 10), DARK, ["head"])
add("tete_cochon", tube([(x*.032, -.092+.012*x*x, HZ-.076+.010*x*x) for x in (-1, -.5, 0, .5, 1)], .0022, 5), DARK, ["head"]); eyes("tete_cochon", .038, -.081, .024, .0195, .38, .66)
queue("tete_cochon", [(.022*math.cos(a), .10+.0075*a, .99+.022*math.sin(a)) for a in [i*.7 for i in range(15)]], [.0075]*14+[.003])
# nez rigolos
add("nez_patate", fuse([ball((0, -.121, HZ-.022), (.028, .028, .025), 16), ball((.019, -.108, HZ-.028), (.014, .016, .013), 12), ball((-.019, -.108, HZ-.028), (.014, .016, .013), 12)], 320, .0045, 2), SKIN, ["head"])
add("nez_long", fuse([caps((0, -.095, HZ+.004), (0, -.185, HZ-.030), .013, .0145, 12), ball((0, -.186, HZ-.032), .0165, 12)], 300, .0045, 2), SKIN, ["head"])
add("nez_clown", ball((0, -.128, HZ-.022), .025, 16), LIP, ["head"])
# ================================================================= hauts
def torso(g=0., bottom=.90, n=24):
    R = [(bottom, .150, .112, .002), (.98, .147, .110, 0), (1.06, .142, .106, 0), (1.14, .148, .110, -.002), (1.24, .165, .118, -.004), (1.33, .172, .116, 0), (1.395, .150, .098, .006), (1.425, .122, .086, .010), (1.445, .105, .076, .012), (1.468, .072, .064, .014)]
    return loft([((0, y, z), a+g, b+g) for z, a, b, y in R], n, True, 2.35)
def sleeve(s, end, g, flare=0.):
    P = [((.12, 0, 1.415), .058, .062), ((.17, 0, 1.40), .062, .064), ((.215, 0, 1.352), .056, .059), ((.27, 0, 1.286), .05, .053), ((.31, 0, 1.238), .046, .049), ((.35, 0, 1.19), .043, .046), ((.40, 0, 1.13), .042, .044), ((.45, 0, 1.071), .038, .040), ((.488, -.002, 1.026), .034, .038)][:end]
    return loft([((p[0]*s, p[1], p[2]), a+g+flare*i/len(P), b+g+flare*i/len(P)) for i, (p, a, b) in enumerate(P)], 14)
TB = ["hips", "spine", "chest", "neck", "armL", "armR", "foreL", "foreR"]
add("top_tee", fuse([torso(.004), sleeve(1, 5, .002, .006), sleeve(-1, 5, .002, .006)], 1300, .009, 6), TOP, TB)
add("top_tee", tube([(.066*math.cos(a), .014+.060*math.sin(a), 1.462-.012*max(0, -math.sin(a))) for a in [i*math.pi/10 for i in range(20)]], .0065, 6, True), TOP2, ["chest", "neck"])
add("top_hoodie", fuse([torso(.016, .885), sleeve(1, 9, .008), sleeve(-1, 9, .008), ball((0, .075, 1.44), (.115, .062, .075), 16), tube([(.092*math.cos(a), .018+.082*math.sin(a), 1.455+.022*math.sin(a)) for a in [i*math.pi/10 for i in range(20)]], .027, 8, True), ball((0, -.112, 1.02), (.092, .026, .055), 14)], 1900, .009, 5), TOP, TB)
for s in (1, -1): add("top_hoodie", tube([(s*.03, -.077, 1.435), (s*.034, -.118, 1.39), (s*.034, -.136, 1.30)], .0038, 5), TOP2, ["chest"])
add("top_jacket", fuse([torso(.018, .86), sleeve(1, 9, .007), sleeve(-1, 9, .007), ball((.135, 0, 1.402), (.058, .064, .034), 12), ball((-.135, 0, 1.402), (.058, .064, .034), 12)], 1900, .009, 4),
    lambda c: TOP2 if c.y < -.05 and c.z > 1.13 and abs(c.x) < (c.z-1.13)*.235 else TOP, TB)
for s in (1, -1):
    pts = [(s*.003, -.139, 1.125), (s*.036, -.141, 1.24), (s*.066, -.128, 1.35), (s*.074, -.078, 1.435), (s*.066, .03, 1.475), (0, .078, 1.482)]
    add("top_jacket", tube(pts, [.004, .012, .017, .014, .012, .012], 6), ACC, ["spine", "chest", "neck"])
add("top_jacket", tube([(0, -.128, 1.435), (0, -.143, 1.36), (0, -.148, 1.22), (0, -.147, 1.14)], [.012, .013, .018, .005], 6), HAT, ["spine", "chest"])
for z in (1.09, 1.03): add("top_jacket", ball((.012, -.131, z), (.008, .004, .008), 8), METAL, ["spine", "hips"])
def ourlet(nm, z, g, r, sl, y=.003):
    n = 30; p = 2.35; P = []
    for i in range(n): a = 2*math.pi*i/n; c, q = math.cos(a), math.sin(a); P.append(((.149+g)*math.copysign(abs(c)**(2/p), c), y+(.111+g)*math.copysign(abs(q)**(2/p), q), z))
    add(nm, tube(P, r, 6, True), sl, ["hips", "spine"])
ourlet("top_tee", .912, .002, .0115, TOP); ourlet("top_hoodie", .897, .008, .017, ACC); ourlet("top_jacket", .874, .013, .0125, TOP)
# ================================================================= bas
def leg(s, end, g, flare=0.):
    P = [((.075, .004, .93), .078, .092), ((.086, .004, .86), .085, .092), ((.092, 0, .76), .078, .084), ((.096, 0, .64), .066, .071), ((.1, 0, .52), .056, .061), ((.102, .006, .40), .053, .060), ((.104, .012, .26), .048, .054), ((.104, .013, .13), .046, .052), ((.104, .012, .085), .047, .054)][:end]
    return loft([((p[0]*s, p[1], p[2]), a+g+flare*i/len(P), b+g+flare*i/len(P)) for i, (p, a, b) in enumerate(P)], 16)
pel = lambda g: loft([((0, .004, z), a+g, b+g) for z, a, b in ((.84, .10, .085), (.87, .145, .108), (.93, .155, .114), (.98, .147, .108), (1.0, .144, .106))], 22, True, 2.3)
LB = ["hips", "thighL", "thighR", "shinL", "shinR"]
add("bot_pants", fuse([pel(0), leg(1, 9, .004), leg(-1, 9, .004)], 1500, .009, 5), BOT, LB)
add("bot_shorts", fuse([pel(.002), leg(1, 5, .008, .012), leg(-1, 5, .008, .012)], 1100, .009, 5), BOT, LB)
for s in (1, -1): add("bot_shorts", fuse([loft([((s*.098, 0, .62), .053, .057), ((s*.1, 0, .52), .047, .052), ((s*.102, .006, .42), .046, .054), ((s*.104, .014, .32), .043, .052), ((s*.104, .014, .2), .031, .037), ((s*.104, .012, .07), .031, .038)], 14)], 420, .008, 3), SKIN, ["thigh"+"RL"[s > 0], "shin"+"RL"[s > 0]])
for s in (1, -1):
    F = ["shin"+"RL"[s > 0], "foot"+"RL"[s > 0]]; x = s*.107
    up = fuse([loft([((x, .062, .045), .034, .034, (0, -1, 0)), ((x, .03, .058), .042, .05, (0, -1, 0)), ((x, -.02, .056), .044, .05, (0, -1, 0)), ((x+s*.003, -.075, .046), .048, .036, (0, -1, 0)), ((x+s*.004, -.125, .038), .046, .027, (0, -1, 0)), ((x+s*.002, -.158, .032), .030, .018, (0, -1, 0))], 16), loft([((x, .014, .05), .042, .05), ((x, .014, .105), .04, .046)], 14)], 520, .007, 3)
    add("shoes", up, SHOE, F)
    pr = [(.036, .07), (.044, .03), (.043, -.03), (.052, -.09), (.050, -.135), (.028, -.172), (0, -.178)]
    ring = [(x+a, y) for a, y in pr]+[(x-a, y) for a, y in reversed(pr[:-1])]; n = len(ring)
    add("shoes", mk([(a, b, z) for z in (.0, .026) for a, b in ring], [tuple(range(n)), tuple(range(n, 2*n))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)]), WHITE, F, 40)
    for i in range(3): add("shoes", tube([(x-.02, -.052-.02*i, .083-.0075*i), (x, -.054-.02*i, .089-.008*i), (x+.02, -.052-.02*i, .083-.0075*i)], .0035, 5), WHITE, F)
# ================================================================= cheveux
C = Vector((0, .006, HZ+.004)); random.seed(3)
def cut(o, fn):
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not fn(v.co)], context='VERTS'); bm.to_mesh(o.data); bm.free(); return o
def scalp(g, line=.052, back=-.045, top=0.):
    """calotte : suit le crane, s'arrete a la ligne frontale et a la nuque"""
    def fn(p, u): q = headfn(Vector((p.x, p.y, p.z)), u); q.z += top*max(0, u.z)**2; return q
    o = ball((0, 0, HZ), (.088+g, .098+g, .127+g), 32, fn)
    return cut(o, lambda c: (c.z-HZ) > (line-.02*(abs(c.x)/.08)**2 if c.y < -.045 else line-.02-(c.y+.045)/.075*(line-.02-back) if c.y < .03 else back))
def shell(o, t): mod(o, 'SOLIDIFY', thickness=t, offset=-1); return o
HB = ["head", "neck"]
add("hair_ras", shell(scalp(.0055), .007), HAIR, ["head"])
def locks(n, fn, tris, base, sm=3): return fuse([base]+[fn(i) for i in range(n)], tris, .006, sm)
def quiff(i):
    x = -.062+.124*(i % 9)/8; r = i//9; y = -.075+.036*r; z = HZ+.108-abs(x)*.35+(.012 if r == 1 else 0)
    return caps((x, y, z), (x*1.15+.012, y+.028, z+.040-.007*r-abs(x)*.25), .019, .010)
add("hair_banane", locks(36, quiff, 1300, shell(scalp(.007), .012), 2), HAIR, ["head"])
def curl(i):
    a = i*2.39996; t = (i+.5)/120; z = 1-1.25*t; r = math.sqrt(max(0, 1-z*z)); d = Vector((r*math.cos(a), r*math.sin(a), z))
    p = Vector((d.x*.104, d.y*.108+.012, d.z*.128))+C
    if p.y < -.035 and p.z < HZ+.075: p = Vector((0, .02, HZ+.10))
    return ball(p, random.uniform(.021, .028), 8)
add("hair_boucles", locks(120, curl, 1700, shell(scalp(.007), .012), 1), HAIR, ["head"])
def longl(i):
    s = 1 if i % 2 else -1; k = i//2; a = .15+k*.24; x = s*.095*math.cos(a-.15); y = .012+.088*math.sin(a-.15)
    return tube([(x*.55, y*.4, HZ+.118), (x*1.0, y*.95, HZ+.06), (x*1.12, y*1.06, HZ-.03), (x*1.12, y*1.1+.004, HZ-.12), (x*.98, y*1.12+.008, HZ-.215-.02*(k % 2))], [.018, .025, .024, .022, .010], 8)
add("hair_long", locks(14, longl, 1400, shell(scalp(.010, .055), .014), 3), HAIR, HB)
add("hair_chignon", fuse([shell(scalp(.007, .054), .012), ball((0, .085, HZ+.115), (.045, .043, .042), 16), tube([(.028*math.cos(a), .066+.018*math.sin(a), HZ+.098+.014*math.cos(a+1)) for a in [i*math.pi/6 for i in range(12)]], .011, 6, True)], 1000, .006, 3), HAIR, ["head"])
# ================================================================= chapeaux (dome un peu plus grand que hair_ras)
def dome(g, zcut, seg=26, top=0., k=1.):
    o = ball((0, .003, HZ), (.088+g, .100+g, .127+g), seg, lambda p, u: Vector((p.x*k, p.y*1.04, p.z+top*max(0, u.z)**2))); return cut(o, lambda c: c.z-HZ > zcut)
def visor(L, w, z0, dz, s=1):
    v, f = [], []; n = 12
    for j in range(5):
        t = j/4
        for i in range(n+1):
            a = math.pi*(i/n); e = .102+L*t*math.sin(a)**.6
            v.append((w*math.cos(a)*(1+.04*t), .003-s*e*math.sin(a)**.75, HZ+z0+dz*t*math.sin(a)-.020*math.cos(a)**2*t))
    for j in range(4):
        for i in range(n): f.append((j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i))
    o = mk(v, f); mod(o, 'SOLIDIFY', thickness=.006, offset=0); return o
for nm, s in (("hat_casquette", 1), ("hat_casquette_envers", -1)):
    add(nm, shell(dome(.014, .044), .006), HAT, ["head"]); add(nm, visor(.082, .094, .050, -.014, s), HAT2, ["head"])
    add(nm, ball((0, .003, HZ+.141), (.009, .009, .005), 8), HAT2, ["head"])
add("hat_bob", shell(dome(.014, .04, 24, -.006), .006), HAT, ["head"])
def cone(r0, r1, z0, z1, sy=1.1, n=28, wave=0.): v = [(r*math.cos(a), .003+r*sy*math.sin(a), HZ+z+wave*math.cos(2*a)*(r == r1)) for r, z in ((r0, z0), ((r0+r1)/2, (z0*.55+z1*.45)), (r1, z1)) for a in [i*2*math.pi/n for i in range(n)]]; o = mk(v, [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in (0, 1) for i in range(n)]); mod(o, 'SOLIDIFY', thickness=.006, offset=0); return o
add("hat_bob", cone(.100, .148, .058, .018), HAT, ["head"]); add("hat_bob", tube([(.1025*math.cos(a), .003+.1145*math.sin(a), HZ+.062) for a in [i*math.pi/12 for i in range(24)]], .0045, 5, True), HAT2, ["head"])
add("hat_bonnet", shell(dome(.018, .03, 26, .016), .006), HAT, ["head"]); add("hat_bonnet", tube([(.103*math.cos(a), .003+.117*math.sin(a), HZ+.046+.008*math.sin(a)) for a in [i*math.pi/14 for i in range(28)]], .017, 8, True), HAT2, ["head"]); add("hat_bonnet", fuse([ball(Vector((0, .006, HZ+.182))+Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()*.018, .017, 8) for i in range(24)], 260, .006, 1), HAT2, ["head"])
add("hat_cowboy", shell(dome(.016, .05, 26, .022, .97), .006), HAT, ["head"]); add("hat_cowboy", cone(.098, .205, .058, .062, 1.0, 32, -.038), HAT, ["head"]); add("hat_cowboy", tube([(.1025*math.cos(a), .003+.1145*math.sin(a), HZ+.068) for a in [i*math.pi/12 for i in range(24)]], .008, 6, True), HAT2, ["head"])
add("hat_haut", loft([((0, .003, HZ+.052), .099, .111), ((0, .003, HZ+.12), .096, .107), ((0, .003, HZ+.235), .106, .117), ((0, .003, HZ+.238), .100, .111)], 28), HAT, ["head"], 45); add("hat_haut", cone(.098, .155, .055, .060, 1.08, 30, -.014), HAT, ["head"]); add("hat_haut", loft([((0, .003, HZ+.060), .1015, .1135), ((0, .003, HZ+.092), .1005, .1125)], 28), HAT2, ["head"], 45)
def crown():
    n = 40; v = []
    for z, r in ((.062, .100), (0, .108)):
        for i in range(n): a = 2*math.pi*i/n; k = abs(((i/n*8) % 1)*2-1); v.append((r*math.cos(a), .003+r*1.1*math.sin(a), HZ+(z if z else .092+.05*k)))
    o = mk(v, [(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)]); mod(o, 'SOLIDIFY', thickness=.005, offset=0); return o
add("hat_couronne", crown(), METAL, ["head"], 40)
for i in range(8): a = 2*math.pi*i/8; add("hat_couronne", ball((.108*math.cos(a), .003+.119*math.sin(a), HZ+.147), .0085, 8), HAT2, ["head"])
# ================================================================= visage
EY = HZ+.012
def arms_(nm, x0=.064, y0=-.094, sl=METAL):
    for s in (1, -1): add(nm, tube([(s*x0, y0, EY+.005), (s*.090, y0+.022, EY+.006), (s*.097, .005, EY+.006), (s*.096, .03, EY-.012)], .0024, 5), sl, ["head"])
def disc(c, rx, rz, rot, n=18, sq=2.): v = [(0, 0, 0)]+[(rx*math.copysign(abs(math.cos(a))**(2/sq), math.cos(a)), 0, rz*math.copysign(abs(math.sin(a))**(2/sq), math.sin(a))) for a in [2*math.pi*i/n for i in range(n)]]; M = Matrix.Rotation(rot, 3, 'Z'); return mk([Vector(c)+M @ Vector(p) for p in v], [(0, i+1, (i+1) % n+1) for i in range(n)]), [Vector(c)+M @ Vector(p) for p in v[1:]]
for nm, rx, rz, sq, r, sl, lens in (("eye_rondes", .023, .023, 2., .0022, METAL, None), ("eye_soleil", .029, .021, 3., .0036, DARK, GLASS), ("eye_aviateur", .029, .024, 2.3, .0016, METAL, GLASS), ("eye_epaisses", .0265, .020, 3.2, .0042, HAT, None)):
    for s in (1, -1):
        o, ring = disc((s*.036, -.1085, EY-(.003 if sq > 2 else 0)), rx, rz, .2*s, 20, sq)
        if lens is not None: mod(o, 'SOLIDIFY', thickness=.002, offset=0); add(nm, o, lens, ["head"])
        else: D.objects.remove(o)
        add(nm, tube(ring, r, 5, True), sl, ["head"])
    add(nm, tube([(-.013, -.1125, EY+.006), (0, -.1175, EY+.010), (.013, -.1125, EY+.006)], max(r*.8, .0018), 5), sl, ["head"]); arms_(nm, .062, -.102, sl)
def sym(pts, r, n=7): return [tube([(s*x, y, HZ+z) for x, y, z in pts], r, n) for s in (1, -1)]
add2("mou_chevron", [fuse(sym([(.001, -.112, -.048), (.012, -.111, -.0475), (.024, -.104, -.053), (.034, -.094, -.061)], [.0075, .009, .0085, .004]), 260, .0035, 2)], HAIR, ["head"])
add2("mou_guidon", [fuse(sym([(.001, -.112, -.047), (.014, -.111, -.049), (.028, -.103, -.055), (.042, -.094, -.053), (.053, -.088, -.041), (.052, -.090, -.031)], [.0062, .008, .0072, .0052, .0035, .0018]), 420, .0032, 1)], HAIR, ["head"])
def beard():
    o = ball((0, 0, HZ), (.0955, .1065, .134), 34, headfn); return shell(cut(o, lambda c: c.y < .012 and c.z-HZ < (-.028 if abs(c.x) > .062 else -.040-.0 if abs(c.x) > .034 else -.074)), .012)
add("mou_barbe", fuse([beard()]+sym([(.001, -.112, -.047), (.014, -.111, -.0485), (.027, -.105, -.054), (.037, -.097, -.066), (.038, -.092, -.082)], [.0068, .0085, .008, .0085, .010]), 900, .0045, 2), HAIR, ["head"])
# accessoires
add("acc_casque", tube([(.108*math.cos(a), .008, HZ-.004+.158*math.sin(a)) for a in [i*math.pi/14 for i in range(15)]], .0085, 7), HAT, ["head"])
for s in (1, -1): add("acc_casque", loft([((s*.092, .008, HZ-.008), .036, .036), ((s*.099, .008, HZ-.008), .040, .040), ((s*.118, .008, HZ-.008), .037, .037), ((s*.124, .008, HZ-.008), .024, .024)], 18), lambda c: HAT2 if abs(c.x) < .104 else HAT, ["head"], 50)
add("acc_chaine", tube([(.076*math.cos(a), -.008+.098*math.sin(a)-.022*max(0, -math.sin(a)), 1.452-.075*max(0, -math.sin(a))**1.3) for a in [i*math.pi/14 for i in range(28)]], .0052, 6, True), METAL, ["chest"]); add("acc_chaine", ball((0, -.1335, 1.362), (.016, .006, .020), 10), METAL, ["chest"])

# ================================================================= occlusion douce par sommet
from mathutils.bvhtree import BVHTree
random.seed(1); DIRS = []
for i in range(40):
    z = 1-2*(i+.5)/40; r = math.sqrt(1-z*z); DIRS.append(Vector((r*math.cos(i*2.39996), r*math.sin(i*2.39996), z)))
def tree(names):
    V, F = [], []
    for n in names:
        P = PARTS[n]; b = len(V); V += [x[0] for x in P["v"]]; F += [tuple(b+j for j in P["i"][k:k+3]) for k in range(0, len(P["i"]), 3)]
    return BVHTree.FromPolygons(V, F)
for k, P in PARTS.items():
    base = ["body", "shoes"]+([k] if k not in ("body", "shoes") else [])+([] if k.startswith("tete") else ["tete_humain"])+([] if k.startswith("top") else ["top_tee"])+([] if k.startswith("bot") else ["bot_pants"])
    T = tree(base); out = []
    for co, no, sl, w in P["v"]:
        o = co+no*.004; h = t = 0.
        for d in DIRS:
            c = d.dot(no)
            if c > .1:
                t += c; q = T.ray_cast(o, d, .22)
                if q[0] is not None: h += c*(1-q[3]/.22)**.7
        v = 1-.85*h/max(t, 1e-6); out.append(max(v, .8) if k.startswith('top') and co.z < .96 and abs(co.x) < .2 else v)
    P["ao"] = out
# ================================================================= export
hdr = {"bones": [[b, BN.index(BONES[b][0]) if BONES[b][0] else -1, [BONES[b][1][0], BONES[b][1][2], -BONES[b][1][1]]] for b in BN], "parts": {}}; blob = b""
for k, P in PARTS.items():
    v = P["v"]; g = lambda a: (a.x, a.z, -a.y)
    pos = np.array([g(x[0]) for x in v], '<f4'); nor = np.array([g(x[1]) for x in v], '<f4'); sl = np.array([x[2] for x in v], '<i4'); bi = np.array([[b for b, _ in x[3]] for x in v], '<i4'); bw = np.array([[w for _, w in x[3]] for x in v], '<f4'); ix = np.array(P["i"], '<i4'); ao = np.array(P['ao'], '<f4')
    hdr["parts"][k] = [len(blob), len(v), len(ix)]
    for a in (pos, nor, sl, bi, bw, ao, ix): blob += a.tobytes()
    print(f"{k:24s} {len(ix)//3:5d} tris")
j = json.dumps(hdr).encode(); open(OUT+"/persos.bin", "wb").write(struct.pack("<i", len(j))+j+blob); 
A = PARTS["top_tee"]["v"]; print("symetrie bras", [round(sum(w for x in A for b, w in x[3] if BN[b] == n), 1) for n in ("armL", "armR")])
print("total", len(blob)//1024, "Ko")
