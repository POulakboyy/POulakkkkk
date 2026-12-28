"""Personnages et cosmetiques. Sortie : persos.bin (pieces fusionnees ensuite par le jeu en un seul maillage par joueur)."""
import bpy, bmesh, math, os, sys, json, struct, random
import numpy as np
from mathutils import Vector, Matrix
OUT = os.environ["OUT"]; D = bpy.data
# carrures : ax/az epaule, mb/jb grosseur bras/jambes, jx ecart des jambes, cou, pied, volumes ajoutes au tronc (centre, rayons), k = fondu
MORPHO = {"humain": dict(),
 "ours": dict(ax=.080, az=.020, mb=.034, jb=.034, jx=.040, cou=.045, pied=1.35, tronc=[((0, -.060, 1.04), (.285, .268, .215)), ((0, .010, 1.24), (.232, .178, .190)), ((.115, .010, 1.345), (.125, .110, .090)), ((-.115, .010, 1.345), (.125, .110, .090))]),
 "cochon": dict(ax=.040, az=-.004, mb=.016, jb=.016, jx=.022, cou=.030, pied=1.05, tronc=[((0, -.045, 1.06), (.225, .222, .205)), ((0, .000, 1.24), (.168, .142, .150))]),
 "canard": dict(ax=.004, az=-.012, mb=-.004, jb=-.006, jx=.026, cou=.006, pied=1.22, tronc=[((0, .020, .965), (.208, .192, .150)), ((0, -.030, 1.10), (.170, .155, .160))]),
 "lapin": dict(ax=-.008, az=.004, mb=-.011, jb=-.010, jx=-.006, cou=-.006, pied=1.18, g=-.014, tronc=[]),
 "chat": dict(ax=-.010, az=-.004, mb=-.008, jb=-.007, jx=-.004, cou=-.002, pied=.95, g=-.010, tronc=[((0, .01, .945), (.146, .122, .105))])}
MN = os.environ.get("M", "humain"); MO = dict(dict(ax=0, az=0, mb=0, jb=0, jx=0, cou=0, pied=1., g=0., tronc=[]), **MORPHO[MN]); LJ = {"ours": .66, "cochon": .74, "canard": .60, "chat": .90, "lapin": 1.0}.get(MN, .92); TC = {"ours": .062, "cochon": .045, "canard": .0, "chat": .015}.get(MN, .02)
def tasse(z):
    d = min(max(z-.10, 0), .72)*(1-LJ); t = min(max((z-1.40)/.13, 0), 1); return z-d-TC*t*t*(3-2*t)
AX, AZ, MB, JB, JX = (MO[k] for k in ("ax", "az", "mb", "jb", "jx"))
bpy.ops.wm.read_factory_settings(use_empty=True); scn = bpy.context.scene
SKIN, TOP, BOT, SHOE, HAIR, ACC, DARK, WHITE, HAT, HAT2, GLASS, METAL, TOP2, LIP, IRIS, MUZ, PINK = range(17)
BONES = {  # nom: (parent, tete, bout, rayon)
 "hips": (None, (0, 0, .94), (0, 0, 1.03), .11), "spine": ("hips", (0, 0, 1.05), (0, 0, 1.18), .11), "chest": ("spine", (0, 0, 1.22), (0, 0, 1.38), .13),
 "neck": ("chest", (0, .012, 1.435), (0, .005, 1.49), .05), "head": ("neck", (0, 0, 1.505), (0, 0, 1.70), .09)}
for s, n in ((1, "L"), (-1, "R")):
    BONES.update({"arm"+n: ("chest", ((.128+AX)*s, 0, 1.362+AZ), ((.32+AX)*s, 0, 1.154+AZ), .05+MB), "fore"+n: ("arm"+n, ((.32+AX)*s, 0, 1.154+AZ), ((.48+AX)*s, -.004, .964+AZ), .04+MB), "hand"+n: ("fore"+n, ((.48+AX)*s, -.004, .964+AZ), ((.57+AX)*s, -.01, .864+AZ), .035+MB*.5),
     "thigh"+n: ("hips", ((.092+JX)*s, 0, .90), ((.1+JX)*s, 0, .5), .075+JB), "shin"+n: ("thigh"+n, ((.1+JX)*s, 0, .5), ((.104+JX)*s, .012, .1), .055+JB), "foot"+n: ("shin"+n, ((.104+JX)*s, .012, .09), ((.11+JX)*s, -.13, .03), .045)})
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
from skimage.measure import marching_cubes
def E(c, r): c = np.array(c); r = np.array(r, float); return lambda P: (lambda q: (np.linalg.norm(q/r, axis=-1)-1)*np.linalg.norm(q/r, axis=-1)/np.maximum(np.linalg.norm(q/r**2, axis=-1), 1e-6))(P-c)
def K(a, b, ra, rb, sy=1.):
    a = np.array(a, float); b = np.array(b, float)
    def f(P):
        q = P-a; ab = b-a; t = np.clip((q@ab)/(ab@ab), 0, 1); e = q-t[..., None]*ab; e = e*np.array([1, 1/sy, 1]); t = t*t*(3-2*t); return np.linalg.norm(e, axis=-1)-(ra+(rb-ra)*t)
    return f
def smin(a, b, k): h = np.maximum(k-np.abs(a-b), 0)/k; return np.minimum(a, b)-h*h*h*k/6
def U(fs, k):
    def f(P):
        d = fs[0](P)
        for g in fs[1:]: d = smin(d, g(P), k)
        return d
    return f
def smax(a, b, k): return -smin(-a, -b, k)
def coupe(f, z, up=True, k=.02): return lambda P: smax(f(P), (z-P[..., 2]) if up else (P[..., 2]-z), k)
def plis(f, *L):   # L : (centre, portee, frequence, force, direction)
    def g(P):
        d = f(P)
        for c, w, fr, am, u in L: q = P-np.array(c); m = np.exp(-(q**2).sum(-1)/w**2); d = d+am*m*np.sin(fr*(q@np.array(u))+1.7*np.sin(9*q[..., 0]+7*q[..., 1]))
        return d
    return g
def sculpt(f, lo, hi, h, tris, lisse=2):
    ax = [np.arange(a-h*2, b+h*3, h) for a, b in zip(lo, hi)]; P = np.stack(np.meshgrid(*ax, indexing='ij'), -1); V, F, _, _ = marching_cubes(f(P).astype('f4'), 0., spacing=(h,)*3); V = V+np.array([a[0] for a in ax])
    o = mk(V, [tuple(int(i) for i in t) for t in F]); mod(o, 'SMOOTH', factor=.5, iterations=lisse) if lisse else None; n = len(F); mod(o, 'DECIMATE', ratio=min(1, tris/n)); return o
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
HZ = 1.592  # centre tete
def headfn(p, u):
    z = u.z; x, y = p.x, p.y
    j = max(0, -z); k = 1-.16*j**2.2+.10*math.exp(-((z+.42)/.30)**2); x *= k; y *= 1-.10*j
    if z < 0 and y < 0: y -= .012*j           # menton
    if y > 0: y *= 1.06+.05*max(0, z)          # arriere du crane
    x *= 1-.05*max(0, z)
    if y < 0 and abs(z) < .35: y += .006*(1-abs(z)/.35)  # creux des yeux
    return Vector((x, y, p.z))
head = ball((0, 0, HZ), (.088, .098, .127), 28, headfn)
nose = ball((0, -.103, HZ-.022), (.0145, .02, .022), 12); bridge = caps((0, -.093, HZ+.014), (0, -.108, HZ-.02), .0085, .0105)
ears = [ball((s*.088, .008, HZ-.008), (.010, .021, .031), 12, None, Matrix.Rotation(-.25*s, 3, 'Z')) for s in (1, -1)]
neck = loft([((0, .012, 1.36), .066, .060), ((0, .012, 1.42), .060, .058), ((0, .010, 1.48), .058, .058), ((0, .006, 1.55), .064, .064)], 18)
brow = [caps((s*.018, -.0905, HZ+.034), (s*.052, -.080, HZ+.032), .0075, .006) for s in (1, -1)]
add("tete_humain", fuse([head, nose, bridge, neck]+ears+brow+[ball((sg*.050, -.058, HZ-.040), (.034, .034, .032), 14) for sg in (1, -1)], 2000, .0055, 6), SKIN, ["neck", "head", "chest"])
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
# bras + mains : avant-bras ronds, grosses mains douces
EP = Vector((.128+AX, 0, 1.362+AZ)); CO = Vector((.32+AX, 0, 1.154+AZ)); PO = Vector((.48+AX, -.004, .964+AZ))
for s in (1, -1):
    m = lambda p: (p[0]*s, p[1], p[2]); d = (PO-CO).normalized(); q = Vector((.766, 0, .643)); y = Vector((0, 1, 0)); w = PO
    F = [K(m(EP+(CO-EP)*.3), m(CO), .040+MB, .034+MB), K(m(CO), m(CO+(PO-CO)*.35), .034+MB, .040+MB), K(m(CO+(PO-CO)*.35), m(PO), .040+MB, .027+MB*.45)]
    H = [E(m(w+d*.052), (.030, .040, .044))]
    main = U([U(F, .03), K(m(w), m(w+d*.05), .026, .031, 1.25)]+H, .03); doigts = []
    for o_, L, rr in ((-.030, .058, .0150), (-.001, .066, .0155), (.028, .054, .0145)): p0 = w+d*.075+y*o_; p1 = p0+d*L*.55+y*o_*.12-q*.004; p2 = p0+d*L+y*o_*.10-q*.018; doigts.append(U([K(m(p0), m(p1), rr*1.02, rr), K(m(p1), m(p2), rr, rr*.93)], .01))
    t0 = w+d*.03-y*.024; t1 = t0+d*.030-y*.026-q*.006; t2 = t1+d*.030-y*.006-q*.008; doigts.append(U([K(m(t0), m(t1), .019, .0165), K(m(t1), m(t2), .0165, .015)], .012))
    f = lambda P, main=main, doigts=doigts: smin(main(P), np.min([g(P) for g in doigts], 0), .016)
    add("body", sculpt(f, (.10 if s > 0 else -.76, -.13, .74), (.76 if s > 0 else -.10, .12, 1.46), .0042, 1500), SKIN, ["chest", "arm"+"RL"[s > 0], "fore"+"RL"[s > 0], "hand"+"RL"[s > 0]])
# ================================================================= tetes d'animaux (meme crane : chapeaux, lunettes et coupes restent compatibles)
def eyes(nm, x=.036, y=-.083, z=.018, r=.0215, lid=.35, iris=.62):
    for s in (1, -1):
        c = Vector((s*x, y, HZ+z)); R = Matrix.Rotation(.30*s, 3, 'Z')
        add(nm, ball(c, (r, r*.72, r*1.08), 16, None, R), WHITE, ["head"]); f = R @ Vector((-.12*r*s, -r*.70, 0))
        add(nm, ball(c+f*.92, (r*iris, r*.16, r*iris*1.12), 14, None, R), DARK, ["head"]); add(nm, ball(c+f*1.10+Vector((-.004, 0, .006)), (r*.2, r*.09, r*.22), 8), WHITE, ["head"])
        add(nm, ball(c+Vector((0, .0006, .001)), (r*1.10, r*.84, r*1.18), 16, lambda p, u: Vector((p.x, p.y, max(p.z, r*lid*(1-.9*abs(p.x)/r*.4)))), R), SKIN, ["head"])
def bete(nm, extra=(), tris=1500, chin=.6):
    def fn(p, u): j = max(0, -u.z); q = headfn(p, u); return Vector((q.x*(1+.10*j*chin), q.y*(1+.05*j), p.z*(1-.12*j)))
    nk = loft([((0, .012, 1.36), .070+MO["cou"], .062+MO["cou"]), ((0, .012, 1.42), .064+MO["cou"], .062+MO["cou"]), ((0, .010, 1.48), .062+MO["cou"]*.9, .062+MO["cou"]*.9), ((0, .006, 1.55), .070+MO["cou"]*.4, .070+MO["cou"]*.4)], 18)
    add(nm, fuse([ball((0, 0, HZ), (.088, .098, .127), 28, fn), nk]+list(extra), tris, .0055, 5), SKIN, ["neck", "head", "chest"])
def queue(nm, pts, r, slot=SKIN):
    dy = max([0]+[c[1]+ra[1]-.118 for c, ra in MO["tronc"][:1]]); pts = [(x, y+dy*.8, z) for x, y, z in pts]; add(nm, tube(pts, r, 9), slot, ["hips"])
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
TB = ["hips", "spine", "chest", "neck", "armL", "armR", "foreL", "foreR"]
def tronc(g, bas, mo=None):
    mo = mo or MO; g = g+mo["g"]; return coupe(U([E((0, .002, .955), (.150+g, .120+g, .150)), E((0, -.004, 1.08), (.148+g, .126+g, .150)), E((0, .0, 1.24), (.140+g, .112+g, .150)), K((-.075, .004, 1.352), (.075, .004, 1.352), .068+g, .068+g), K((0, .010, 1.37), (0, .010, 1.44), .072+g*.7+mo["cou"], .058+g*.7+mo["cou"])]+[E(c, [q+g for q in ra]) for c, ra in mo["tronc"]], .09), bas, True, .025)
STD = dict(MO, g=0., cou=0., tronc=[])
def rayon(f, P, n=140):   # distance axe -> surface, dans la direction de chaque point
    d = P[:, :2]-np.array([0, .004]); L = np.maximum(np.linalg.norm(d, axis=1), 1e-5); u = d/L[:, None]; t = np.linspace(.01, .36, n); Q = np.zeros((len(P), n, 3)); Q[..., 0] = u[:, :1]*t; Q[..., 1] = .004+u[:, 1:]*t; Q[..., 2] = P[:, 2:]; v = f(Q) < 0; return t[np.where(v.any(1), n-1-v[:, ::-1].argmax(1), 0)], u, L
def suivre(o, g=.018):   # plaque un accessoire dessine sur le corps standard contre la carrure voulue
    if MN == "humain": return o
    P = np.array([v.co[:] for v in o.data.vertices]); a, u, L = rayon(tronc(g, .5, STD), P); b, _, _ = rayon(tronc(g, .5), P); R = np.maximum(L+(b-a), .02)
    for i, v in enumerate(o.data.vertices): v.co = (u[i, 0]*R[i], .004+u[i, 1]*R[i], P[i, 2])
    return o
def manche(s, g, n, gonfle=0.):
    g = g+MB
    m = lambda p: (p[0]*s, p[1], p[2]); A = EP+Vector((-.03, 0, .004)); L = [K(m(A), m(EP+(CO-EP)*.5), .064+g, .056+g), K(m(EP+(CO-EP)*.5), m(CO), .056+g, .050+g)]
    if n == 0: return [K(m(A), m(EP+(CO-EP)*.62), .064+g, .060+g)]
    M = CO+(PO-CO)*.55; return L+[K(m(CO), m(M), .050+g, .051+g+gonfle), K(m(M), m(PO-(PO-CO)*.06), .051+g+gonfle, .036+g-MB*.5)]
def coupe_v(o):
    bm = bmesh.new(); bm.from_mesh(o.data)
    for sg in (1, -1):
        no = Vector((sg, 0, -.20)).normalized(); ge = [f for f in bm.faces if f.calc_center_median().y < -.02 and f.calc_center_median().z > 1.06]
        ge = ge+list({e for f in ge for e in f.edges})+list({v for f in ge for v in f.verts}); bmesh.ops.bisect_plane(bm, geom=ge, plane_co=(0, 0, 1.115), plane_no=no, dist=1e-5)
    bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def haut(nm, g, bas, n, tris, gonfle=0., sup=(), pl=(), k=.05, slot=TOP):
    M = [U(manche(s, g*.7, n, gonfle), .03) for s in (1, -1)]; T = tronc(g, bas); f = lambda P: smin(smin(T(P), M[0](P), k), M[1](P), k)
    if sup: f = U([f]+list(sup), .025)
    if pl: f = plis(f, *pl)
    o = sculpt(f, (-.66, -.42, bas-.01), (.66, .30, 1.56), .0068, tris); add(nm, coupe_v(o) if nm == "top_jacket" else o, slot, TB)
co = lambda s: (CO.x*s, 0, CO.z); taille = [((s*.10, -.06, 1.02), .10, 85, .0035, (s*.35, 0, .94)) for s in (1, -1)]; coude = [(co(s), .075, 95, .0038, (.68*s, 0, -.73)) for s in (1, -1)]; aiss = [((s*.13, -.05, 1.27), .07, 80, .0030, (s*.6, 0, .8)) for s in (1, -1)]
def adds(nm, o, *a): add(nm, suivre(o, .004 if nm == "top_tee" else .018), *a)
haut("top_tee", .004, .885, 0, 2300, pl=taille+aiss)
adds("top_tee", tube([(.069*math.cos(a), .010+.064*math.sin(a), 1.437-.014*max(0, -math.sin(a))) for a in [i*math.pi/14 for i in range(28)]], .0085, 8, True), TOP2, ["chest", "neck"])
cap_ = [E((0, .088, 1.405), (.105, .055, .070)), E((.055, .055, 1.445), (.050, .055, .036)), E((-.055, .055, 1.445), (.050, .055, .036)), E((.062, -.012, 1.436), (.034, .058, .028)), E((-.062, -.012, 1.436), (.034, .058, .028)), E((0, -.118, 1.015), (.092, .034, .056))]
haut("top_hoodie", .018, .875, 1, 3200, .012, cap_, taille+coude+aiss)
for s in (1, -1): adds("top_hoodie", tube([(s*.030, -.078, 1.425), (s*.036, -.124, 1.375), (s*.037, -.140, 1.31), (s*.036, -.146, 1.265)], [.0042, .0042, .0042, .0062], 6), TOP2, ["chest"])
haut("top_jacket", .018, .850, 1, 3600, .002, (), coude+taille, .045, lambda c: TOP2 if c.y < -.02 and c.z > 1.115 and abs(c.x) < (c.z-1.115)*.20+1e-4 else TOP)
for s in (1, -1):
    pts = [(s*.004, -.146, 1.115), (s*.030, -.150, 1.20), (s*.054, -.140, 1.29), (s*.070, -.108, 1.375), (s*.074, -.045, 1.432), (s*.060, .035, 1.455), (0, .080, 1.460)]
    adds("top_jacket", tube(pts, [.006, .014, .019, .019, .016, .015, .015], 9), ACC, ["spine", "chest", "neck"])
    adds("top_jacket", tube([(s*.066, -.070, 1.418), (s*.040, -.098, 1.405), (s*.012, -.110, 1.398)], [.011, .012, .006], 8), TOP2, ["chest", "neck"])
for s in (1, -1): adds("top_jacket", ball((s*.026, -.120, 1.392), (.024, .012, .018), 14, lambda p, u: Vector((p.x, p.y, p.z*(.45+.55*abs(u.x))))), HAT, ["chest"])
adds("top_jacket", ball((0, -.127, 1.392), (.009, .009, .010), 10), HAT, ["chest"])
CR = .070+MO["cou"]*.95
add("top_jacket", loft([((0, .010, 1.385), CR+.012, CR+.008), ((0, .010, 1.415), CR+.012, CR+.008), ((0, .010, 1.440), CR+.009, CR+.005), ((0, .010, 1.446), CR+.002, CR-.002), ((0, .010, 1.430), CR-.006, CR-.010)], 30, False), TOP2, ["chest", "neck"])
for z in (1.075, 1.01): adds("top_jacket", ball((.014, -.146, z), (.0105, .006, .0105), 12), METAL, ["spine", "hips"])
def ourlet(nm, z, a_, b_, r, sl): adds(nm, tube([(a_*math.cos(2*math.pi*i/34), .002+b_*math.sin(2*math.pi*i/34), z) for i in range(34)], r, 8, True), sl, ["hips", "spine"])
ourlet("top_tee", .893, .140, .110, .011, TOP); ourlet("top_hoodie", .886, .146, .116, .020, ACC); ourlet("top_jacket", .858, .140, .112, .012, TOP)
for s in (1, -1):
    d = (PO-CO).normalized(); c = PO-d*.012; c = Vector((c.x*s, c.y, c.z)); d = Vector((d.x*s, d.y, d.z))
    for nm, rr, sl in (("top_hoodie", .016, ACC), ("top_jacket", .010, TOP2)): u = Vector((0, 1, 0)); v_ = d.cross(u); add(nm, tube([c+(u*math.cos(a)+v_*math.sin(a))*(.031+MB*.55) for a in [i*math.pi/8 for i in range(16)]], rr, 8, True), sl, ["fore"+"RL"[s > 0]])
# ================================================================= bas
LB = ["hips", "thighL", "thighR", "shinL", "shinR"]
bassin = lambda g_: (lambda g: [E((0, .002, .930), (.142+g, .118+g, .105)), E((0, .022, .895), (.128+g, .104+g, .085))]+[E((c[0], c[1]*.6, min(c[2], .955)), (ra[0]*.94+g, ra[1]*.92+g, .125)) for c, ra in MO["tronc"][:1]])(g_+MO["g"])
def jambe(s, g, fin): g = g+JB; return [K(((.074+JX*.8)*s, .002, .87), ((.098+JX)*s, 0, .52), .088+g, .066+g), K(((.098+JX)*s, 0, .52), ((.104+JX)*s, .010, .30), .066+g, .062+g), K(((.104+JX)*s, .010, .30), ((.104+JX)*s, .010, .10), .062+g, .058+g)][:fin]
gen = [((s*.10, 0, .50), .085, 80, .0036, (0, .2, .97)) for s in (1, -1)]; chev = [((s*.104, 0, .13), .085, 110, .0055, (.1*s, .25, .96)) for s in (1, -1)]
def bas_(nm, g, fin, zlo, tris, pl):
    L = [U(jambe(s, g, fin), .03) for s in (1, -1)]; B = U(bassin(g), .06)
    def f(P): return smin(B(P), np.minimum(L[0](P), L[1](P)), .035)
    add(nm, sculpt(plis(coupe(f, zlo, True, .018), *pl), (-.32, -.28, zlo-.01), (.32, .26, 1.10), .0066, tris), BOT, LB)
bas_("bot_pants", 0, 3, .070, 2600, gen+chev); bas_("bot_shorts", .008, 1, .520, 1700, [((s*.09, -.04, .70), .10, 75, .003, (.3*s, 0, .95)) for s in (1, -1)])
for s in (1, -1): add("bot_shorts", sculpt(U([K((s*(.098+JX), 0, .62), (s*(.1+JX), 0, .49), .054+JB, .046+JB), K((s*(.1+JX), 0, .49), (s*(.103+JX), .014, .34), .046+JB, .049+JB), K((s*(.103+JX), .014, .34), (s*(.104+JX), .010, .08), .049+JB, .032+JB)], .03), (.01 if s > 0 else -.26, -.11, .03), (.26 if s > 0 else -.01, .12, .70), .006, 700), SKIN, ["thigh"+"RL"[s > 0], "shin"+"RL"[s > 0]])
for s in (1, -1):
    F = ["shin"+"RL"[s > 0], "foot"+"RL"[s > 0]]; x = s*.107; X = x+s*.008; lo = (x-.10, -.24, -.01); hi = (x+.10, .12, .17)
    forme = U([E((x, .026, .062), (.050, .062, .060)), E((x+s*.003, -.050, .060), (.054, .080, .050)), E((X, -.120, .056), (.064, .076, .050)), K((x, .016, .07), (x, .014, .118), .046, .045)], .045); semelle = U([E((x, .024, .02), (.057, .070, .05)), E((x+s*.003, -.050, .02), (.058, .085, .05)), E((X, -.120, .02), (.070, .084, .05))], .045)
    add("shoes", sculpt(coupe(forme, .022, True, .01), lo, hi, .0052, 1000), SHOE, F); add("shoes", sculpt(lambda P: smax(smax(semelle(P), P[..., 2]-.036, .012), .0-P[..., 2], .010), lo, hi, .0046, 700), WHITE, F)
    for i in range(3): yy = -.040-.022*i; zz = .1105-.0045*i; add("shoes", tube([(x-.028, yy, zz-.014), (x-.012, yy-.002, zz-.001), (x+.012, yy-.002, zz-.001), (x+.028, yy, zz-.014)], .0052, 7), WHITE, F)
for i, (c, n, sl, w) in enumerate(PARTS["shoes"]["v"]):
    s = 1 if c.x > 0 else -1; q = MO["pied"]; PARTS["shoes"]["v"][i] = (Vector((s*(.107+JX)+(c.x-s*.107)*q, .01+(c.y-.01)*q, c.z*(1+(q-1)*.6))), n, sl, w)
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
add("acc_chaine", suivre(tube([(.076*math.cos(a), -.006+.086*math.sin(a)-.030*max(0, -math.sin(a)), 1.432-.085*max(0, -math.sin(a))**1.3) for a in [i*math.pi/14 for i in range(28)]], .0052, 6, True), .004), METAL, ["chest"]); add("acc_chaine", suivre(ball((0, -.128, 1.338), (.016, .006, .020), 10), .004), METAL, ["chest"])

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
hdr = {"bones": [[b, BN.index(BONES[b][0]) if BONES[b][0] else -1, [BONES[b][1][0], tasse(BONES[b][1][2]), -BONES[b][1][1]]] for b in BN], "parts": {}}; blob = b""
for k, P in PARTS.items():
    v = P["v"]; g = lambda a: (a.x, a.z, -a.y)
    pos = np.array([(x[0].x, tasse(x[0].z), -x[0].y) for x in v], '<f4'); nor = np.array([g(x[1]) for x in v], '<f4'); sl = np.array([x[2] for x in v], '<i4'); bi = np.array([[b for b, _ in x[3]] for x in v], '<i4'); bw = np.array([[w for _, w in x[3]] for x in v], '<f4'); ix = np.array(P["i"], '<i4'); ao = np.array(P['ao'], '<f4')
    hdr["parts"][k] = [len(blob), len(v), len(ix)]
    for a in (pos, nor, sl, bi, bw, ao, ix): blob += a.tobytes()
    print(f"{k:24s} {len(ix)//3:5d} tris")
j = json.dumps(hdr).encode(); open(OUT+"/persos.bin", "wb").write(struct.pack("<i", len(j))+j+blob); 
A = PARTS["top_tee"]["v"]; print("symetrie bras", [round(sum(w for x in A for b, w in x[3] if BN[b] == n), 1) for n in ("armL", "armR")])
print("total", len(blob)//1024, "Ko")
