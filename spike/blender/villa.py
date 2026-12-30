"""Scene test : modelise la villa. Usage : python villa.py preview|bake"""
import bpy, math, random, json, sys, os
from mathutils import Vector, Matrix
random.seed(7)
OUT = os.environ.get("OUT", "/tmp/out")
D = bpy.data
bpy.ops.wm.read_factory_settings(use_empty=True)
scn = bpy.context.scene
COL = []      # collisions (centre, demi-tailles, rotation z)
STATIC = []   # objets a cuire
GLOW = []     # halos : (pos, rayon, couleur)

# ---------------------------------------------------------------- materiaux
def srgb(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return tuple(((x+.055)/1.055)**2.4 if x > .04045 else x/12.92 for x in c)+(1,)
MATS = {}
def mat(name, color, rough=.6, gloss=0., emit=0., tex=None, c2=None, scale=1., metal=0.):
    if name in MATS: return MATS[name]
    m = D.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes.get("Principled BSDF"); L = nt.links
    c = srgb(color); b.inputs["Base Color"].default_value = c
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = c
        b.inputs["Emission Strength"].default_value = emit
    if tex:
        g = nt.nodes.new("ShaderNodeNewGeometry"); mp = nt.nodes.new("ShaderNodeMapping")
        L.new(g.outputs["Position"], mp.inputs["Vector"])
        ramp = nt.nodes.new("ShaderNodeValToRGB"); d = srgb(c2 or color)
        ramp.color_ramp.elements[0].color = c; ramp.color_ramp.elements[1].color = d
        ramp.color_ramp.elements[0].position = .3; ramp.color_ramp.elements[1].position = .72
        n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Detail"].default_value = 6
        L.new(mp.outputs["Vector"], n.inputs["Vector"])
        out = ramp.outputs["Color"]
        L.new(n.outputs[0], ramp.inputs["Fac"])
        if tex.startswith("wood"):
            s = {"x": (.7, 14, 14), "y": (14, .7, 14), "z": (14, 14, .7)}[tex[-1]]
            mp.inputs["Scale"].default_value = [k*scale for k in s]; n.inputs["Scale"].default_value = 1.6
        else:
            n.inputs["Scale"].default_value = 6*scale
        if tex in ("woodfloor_x", "tiles", "mosaic"):
            br = nt.nodes.new("ShaderNodeTexBrick"); L.new(g.outputs["Position"], br.inputs["Vector"])
            if tex == "mosaic":   # (x+y, z) sur les parois, (x, y) au fond
                a = nt.nodes.new("ShaderNodeSeparateXYZ"); L.new(g.outputs["Position"], a.inputs[0]); q = nt.nodes.new("ShaderNodeCombineXYZ")
                for i, ops in ((0, ("X", "Y", 1.)), (1, ("Z", "Y", 1.))):
                    ad = nt.nodes.new("ShaderNodeMath"); L.new(a.outputs[ops[0]], ad.inputs[0])
                    if i == 0: ad.inputs[1].default_value = 0
                    else: L.new(a.outputs["Y"], ad.inputs[1])
                    L.new(ad.outputs[0], q.inputs[i])
                L.new(q.outputs[0], br.inputs["Vector"])
            br.inputs["Scale"].default_value = 1.; br.inputs["Mortar Size"].default_value = .004 if tex != "tiles" else .008
            if tex == "mosaic":
                br.offset = 0; br.inputs["Brick Width"].default_value = .25; br.inputs["Row Height"].default_value = .25
            elif tex == "tiles":
                br.offset = .5; br.inputs["Brick Width"].default_value = 1.2; br.inputs["Row Height"].default_value = .6
            else:
                br.offset = .37; br.inputs["Brick Width"].default_value = 1.9; br.inputs["Row Height"].default_value = .16
            br.inputs["Color1"].default_value = (.62, .62, .62, 1); br.inputs["Color2"].default_value = (1.15, 1.15, 1.15, 1)
            br.inputs["Mortar"].default_value = (.18, .18, .18, 1)
            mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'
            mx.inputs[0].default_value = 1; L.new(out, mx.inputs[6]); L.new(br.outputs["Color"], mx.inputs[7]); out = mx.outputs[2]
        L.new(out, b.inputs["Base Color"])
    m["gloss"] = gloss; MATS[name] = m; return m

FLOOR = mat("floor", "#6b4128", gloss=.55, tex="woodfloor_x", c2="#99643c")
WALL = mat("wall", "#1f4a4a", tex="noise", c2="#275656", scale=.4)
WALLB = mat("wallback", "#7a3a30", tex="noise", c2="#874436", scale=.4)
WAIN = mat("wainscot", "#3a2318", tex="wood_z", c2="#573624", gloss=.15)
CEIL = mat("ceiling", "#c9b8a2")
BEAM = mat("beam", "#40281a", tex="wood_y", c2="#5d3c27")
WALN = mat("walnut", "#4a2a19", tex="wood_y", c2="#7a4a2c", gloss=.3)
WALX = mat("walnutx", "#4a2a19", tex="wood_x", c2="#7a4a2c", gloss=.3)
BRASS = mat("brass", "#c8954a", gloss=.6)
FELT = mat("felt", "#14663f", tex="noise", c2="#1a7549", scale=6)
FELTB = mat("feltblue", "#1d4f86", tex="noise", c2="#235b98", scale=6)
LEATH = mat("leather", "#3b1f17", tex="noise", c2="#4c2a1f", scale=3, gloss=.25)
SOFA = mat("sofa", "#b8623a", tex="noise", c2="#c77347", scale=5)
CUSH = mat("cushion", "#e6cfa6", tex="noise", c2="#d8bd90", scale=5)
CUSH2 = mat("cushion2", "#1f5a63", tex="noise", c2="#2a6a72", scale=5)
RUG = mat("rug", "#8f2f35", tex="noise", c2="#a13b3e", scale=4)
RUG2 = mat("rug2", "#e0b978", tex="noise", c2="#d3a964", scale=4)
MARB = mat("marble", "#e4ddd2", tex="noise", c2="#b7aca0", scale=.35, gloss=.6)
STONE = mat("stone", "#8f8577", tex="tiles", c2="#aca191", gloss=.3)
COPING = mat("coping", "#cfc4b2", tex="noise", c2="#bdb19d", scale=1)
POOLT = mat("pooltile", "#5fc4cb", tex="mosaic", c2="#7ed6d8")
LEAF = mat("leaf", "#2f6b34", tex="noise", c2="#4b8a3f", scale=2)
TRUNK = mat("trunk", "#6e5336", tex="noise", c2="#8a6b48", scale=3)
POT = mat("pot", "#c9774d", tex="noise", c2="#b5663f", scale=2)
DARK = mat("dark", "#17181c", gloss=.3)
CREAM = mat("cream", "#e9dfcc")
CARD = mat("card", "#f5f2ea"); CARDR = mat("cardred", "#b3262b")
CH = [mat("chip%d" % i, c) for i, c in enumerate(["#c5282f", "#1f4fb0", "#1f8a4c", "#1b1b1f", "#e2a62b"])]
GLS = [mat("bottle%d" % i, c, emit=e, gloss=.5) for i, (c, e) in enumerate(
    [("#2f7a3c", .5), ("#c96f1a", .9), ("#8a1c2c", .5), ("#d9e3dc", .6), ("#2b6fa8", .6), ("#e2b13a", .8)])]
WARM = mat("warmled", "#ffb469", emit=9.); BULB = mat("bulb", "#ffc98a", emit=22.)
SHADE = mat("shade", "#d8973f", emit=.6); NEONP = mat("neonpink", "#ff3d6e", emit=11.)
NEONC = mat("neoncyan", "#33d6ff", emit=9.); NEONY = mat("neonyellow", "#ffb52e", emit=9.)
PAINT = [mat("paint%d" % i, c) for i, c in enumerate(["#d9583b", "#e8b04b", "#22606b", "#efe3cd", "#2a2f45"])]

# ---------------------------------------------------------------- formes
def link(o, m, static=True):
    if o.name not in scn.collection.objects: scn.collection.objects.link(o)
    o.data.materials.clear(); o.data.materials.append(m)
    if static: STATIC.append(o)
    return o
def obj(verts, faces, m, name="o", smooth=False):
    me = D.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    if smooth: me.shade_smooth()
    return link(D.objects.new(name, me), m)
def xf(o, p=(0, 0, 0), rz=0., rx=0., ry=0.):
    o.data.transform(Matrix.Translation(p) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(ry, 4, 'Y') @ Matrix.Rotation(rx, 4, 'X')); return o
def bevel(o, w, seg=2):
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.bevel(bm, geom=bm.edges[:]+bm.verts[:], offset=w, segments=seg, affect='EDGES', profile=.5, clamp_overlap=True)
    bm.to_mesh(o.data); bm.free(); o.data.shade_smooth(); 
    try: o.data.set_sharp_from_angle(angle=math.radians(50))
    except Exception: pass
    return o
def box(c, s, m, bv=.012, rz=0., col=False, seg=1):
    x, y, z = [k/2 for k in s]
    v = [(a*x, b*y, d*z) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    o = obj(v, f, m)
    if bv: bevel(o, min(bv, min(s)*.45), seg)
    if col: COL.append([list(c), [x, y, z], rz])
    return xf(o, c, rz)
def lathe(c, prof, m, n=20, sx=1., sy=1., smooth=True):
    v, f = [], []
    for r, z in prof:
        for i in range(n):
            a = 2*math.pi*i/n; v.append((r*math.cos(a)*sx, r*math.sin(a)*sy, z))
    for j in range(len(prof)-1):
        for i in range(n):
            k = (i+1) % n; f.append((j*n+i, j*n+k, (j+1)*n+k, (j+1)*n+i))
    if prof[0][0] > 1e-4: f.append(tuple(reversed(range(n))))
    if prof[-1][0] > 1e-4: f.append(tuple(range((len(prof)-1)*n, len(prof)*n)))
    o = obj(v, f, m, smooth=smooth)
    if smooth:
        try: o.data.set_sharp_from_angle(angle=math.radians(40))
        except Exception: pass
    return xf(o, c)
def cyl(c, r, h, m, n=20): return lathe(c, [(r, 0), (r, h)], m, n)
def tube(pts, r, m, n=6, closed=False):
    pts = [Vector(p) for p in pts]; v, f = [], []; N = len(pts)
    for i, p in enumerate(pts):
        a = pts[(i-1) % N] if closed or i else p; b = pts[(i+1) % N] if closed or i < N-1 else p
        t = (b-a).normalized(); u = t.orthogonal().normalized() if abs(t.y) > .95 else t.cross(Vector((0, 1, 0))).normalized(); w = t.cross(u)
        for k in range(n):
            q = 2*math.pi*k/n; v.append(p+(u*math.cos(q)+w*math.sin(q))*r)
    for i in range(N if closed else N-1):
        for k in range(n):
            j = (i+1) % N; l = (k+1) % n; f.append((i*n+k, i*n+l, j*n+l, j*n+k))
    return obj([tuple(p) for p in v], f, m, smooth=True)
def light(kind, p, e, color, size=.3, rot=(0, 0, 0), spot=None, size_y=None):
    l = D.lights.new("l", kind); l.energy = e; l.color = srgb(color)[:3]
    if kind == 'AREA':
        l.size = size
        if size_y: l.shape = 'RECTANGLE'; l.size_y = size_y
    elif kind != 'SUN': l.shadow_soft_size = size
    if spot: l.spot_size = math.radians(spot); l.spot_blend = .7
    o = D.objects.new("l", l); o.location = p; o.rotation_euler = rot; scn.collection.objects.link(o); return o

# ---------------------------------------------------------------- piece : x -8..8, y -5..5
H = 3.5
box((0, 0, -.1), (16, 10, .2), FLOOR, 0)
box((0, -5.1, H/2), (16.4, .2, H), WALLB, 0, col=True)
box((-8.1, 0, H/2), (.2, 10.2, H), WALL, 0, col=True)
box((8.1, 0, H/2), (.2, 10.2, H), WALL, 0, col=True)
box((0, 0, H+.1), (16.4, 10.4, .2), CEIL, 0)
for x in range(-6, 8, 3): box((x, 0, H-.1), (.2, 10, .22), BEAM, .015)
for sx in (-1, 1):
    for i in range(12): box((sx*7.975, -4.58+i*.833, .55), (.05, .79, 1.0), WAIN, .02)
    box((sx*7.96, 0, 1.09), (.09, 10, .06), WALN, .01); box((sx*7.96, 0, .06), (.09, 10, .12), WALN, .01)
for i in range(19): box((-7.58+i*.842, -4.975, .55), (.8, .05, 1.0), WAIN, .02)
box((0, -4.96, 1.09), (16, .09, .06), WALX, .01); box((0, -4.96, .06), (16, .09, .12), WALX, .01)
# facade ouverte sur la terrasse : poteaux, linteau, vitrages lateraux
box((0, 5, H-.2), (16.4, .32, .5), BEAM, .02)
for x in (-8, -4.1, 4.1, 8): box((x, 5, H/2), (.26, .3, H), BEAM, .02, col=True)
for sx in (-1, 1):
    for k in (.33, .67): box((sx*(4.1+3.9*k), 5, 1.6), (.05, .06, 3.2), DARK, 0)
    box((sx*6.05, 5, .05), (3.8, .08, .1), DARK, 0); COL.append([[sx*6.05, 5, 1.5], [1.95, .06, 1.5], 0])
# corniche lumineuse
for y in (-4.86,): box((0, y, H-.32), (15.6, .16, .05), CREAM, .01); box((0, y-.03, H-.28), (15.4, .05, .02), WARM, 0)
for sx in (-1, 1): box((sx*7.88, 0, H-.32), (.16, 9.6, .05), CREAM, .01); box((sx*7.91, 0, H-.28), (.05, 9.4, .02), WARM, 0)
light('AREA', (0, -4.75, H-.28), 60, "#ffb27a", 15, (math.radians(150), 0, 0), size_y=.1)
light('AREA', (-7.75, 0, H-.28), 32, "#ffb27a", .1, (0, math.radians(-150), 0), size_y=9)
light('AREA', (7.75, 0, H-.28), 32, "#ffb27a", .1, (0, math.radians(150), 0), size_y=9)

# ---------------------------------------------------------------- bar (mur gauche)
box((-5.45, -1.2, .53), (.62, 5.2, 1.06), WALN, .02, col=True)
for i in range(13): box((-5.125, -3.6+i*.4, .55), (.03, .34, .82), WAIN, .012)
box((-5.42, -1.2, 1.1), (.86, 5.5, .07), MARB, .025, seg=2)
tube([(-4.98, -3.7, .22), (-4.98, 1.3, .22)], .022, BRASS, 8)
for y in (-3.4, -1.2, 1.): tube([(-5.12, y, .22), (-4.98, y, .22)], .014, BRASS, 6)
box((-5.13, -1.2, 1.035), (.02, 5.1, .02), WARM, 0); light('AREA', (-5.06, -1.2, 1.03), 16, "#ff9d5a", .05, (0, math.radians(-20), 0), size_y=5)
box((-7.7, -1.2, .48), (.55, 5.2, .96), WALN, .02, col=True); box((-7.7, -1.2, .98), (.6, 5.3, .05), MARB, .015)
box((-7.93, -1.2, 2.0), (.06, 5.2, 2.0), WAIN, .01)
for z in (1.42, 1.92, 2.42):
    box((-7.72, -1.2, z), (.36, 5.1, .04), WALN, .008); box((-7.885, -1.2, z+.035), (.02, 5.0, .02), WARM, 0)
    y = -3.6
    while y < 1.2:
        h = random.uniform(.22, .33); r = random.uniform(.032, .045); g = random.choice(GLS)
        lathe((-7.7+random.uniform(-.04, .06), y, z+.02), [(r, 0), (r, h*.6), (r*.35, h*.76), (r*.35, h), (r*.42, h), (r*.42, h+.02)], g, 10)
        y += random.uniform(.11, .19)
light('AREA', (-7.5, -1.2, 2.75), 40, "#ff9d55", .2, (0, math.radians(20), 0), size_y=5)
for y in (-3.85, 1.45): box((-7.72, y, 1.75), (.4, .07, 2.5), WALN, .012)
for y in (-2.9, -1.2, .5):
    lathe((-5.4, y, 2.35), [(.02, .3), (.05, .27), (.17, .03), (.18, 0), (.16, .02), (.04, .24)], BRASS, 20); cyl((-5.4, y, 2.62), .008, .9, DARK, 6)
    lathe((-5.4, y, 2.36), [(.001, 0), (.045, .03), (.05, .07), (.001, .11)], BULB, 10); GLOW.append([[-5.4, y, 2.38], .5, "#ffb877"])
    light('SPOT', (-5.4, y, 2.36), 75, "#ffb877", .06, spot=120)
def stool(x, y):
    lathe((x, y, 0), [(.2, 0), (.2, .02), (.03, .05), (.028, .68)], BRASS, 18); lathe((x, y, .68), [(.1, 0), (.185, .015), (.2, .05), (.185, .09), (.001, .1)], LEATH, 20)
    tube([(x+.15*math.cos(a*math.pi/6), y+.15*math.sin(a*math.pi/6), .28) for a in range(12)], .01, BRASS, 6, True)
    COL.append([[x, y, .38], [.16, .16, .38], 0])
for y in (-3.3, -2.3, -1.2, -.1, .9): stool(-4.55, y)
for y in (-2.6, -.4, .2):
    lathe((-5.35, y, 1.135), [(.035, 0), (.006, .01), (.006, .08), (.05, .12), (.058, .19)], GLS[3], 12)

# ---------------------------------------------------------------- tables
def chair(x, y, a):
    s = len(STATIC)
    box((0, 0, .45), (.46, .46, .09), LEATH, .035, seg=2); box((0, .22, .76), (.44, .07, .52), LEATH, .03, seg=2)
    for sx in (-1, 1):
        for sy in (-1, 1): tube([(sx*.18, sy*.18, .42), (sx*.21, sy*.21, 0)], .017, WALN, 6)
        tube([(sx*.235, .2, .64), (sx*.25, -.12, .64), (sx*.235, -.16, .42)], .016, WALN, 6)
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(a, 4, 'Z')
    for o in STATIC[s:]: o.data.transform(M)
    COL.append([[x, y, .4], [.2, .2, .4], a])
def chips(x, y, z, n, c):
    for i in range(1): cyl((x, y, z), .021, .0045*n, c, 12)
    for k in range(1, n, 2): cyl((x, y, z+.0045*k), .0216, .002, CARD, 12)
def card(x, y, z, a, red=False):
    box((x, y, z), (.063, .088, .0015), CARDR if red else CARD, 0, a)
def pendant(x, y, w, d, e):
    box((x, y, 2.2), (w, d, .16), SHADE, .03); box((x, y, 2.118), (w*.86, d*.8, .01), WARM, 0); box((x, y, 2.29), (w+.04, d+.04, .03), BRASS, .008)
    for sx in (-1, 1): cyl((x+sx*w*.35, y, 2.3), .008, H-2.3, DARK, 6)
    light('AREA', (x, y, 2.1), e, "#ffc68d", w*.86, size_y=d*.8); GLOW.append([[x, y, 2.1], w*.75, "#ffb469"])
PX, PY = 1., -1.7
def oval(z, a, b, h, m, bv=.02, n=40):
    o = lathe((PX, PY, z), [(1-.02/a, 0), (1, .015/1), (1, h-.015), (1-.02/a, h)], m, n, a, b); return o
oval(.70, 1.42, .82, .05, WALN); oval(.752, 1.28, .68, .012, FELT)
tube([(PX+1.36*math.cos(t*math.pi/24), PY+.76*math.sin(t*math.pi/24), .775) for t in range(48)], .062, LEATH, 10, True)
tube([(PX+1.2*math.cos(t*math.pi/24), PY+.6*math.sin(t*math.pi/24), .762) for t in range(48)], .006, BRASS, 4, True)
for sx in (-1, 1): lathe((PX+sx*.65, PY, 0), [(.3, 0), (.3, .04), (.1, .1), (.08, .4), (.14, .7)], WALN, 20)
COL.append([[PX, PY, .42], [1.15, .72, .42], 0]); COL.append([[PX, PY, .42], [1.4, .42, .42], 0])
pendant(PX, PY, 1.5, .5, 95)
SEATS = []
for k, a in enumerate((90, 28, -28, -90, -152, 152)):
    t = math.radians(a); x = PX+1.72*math.cos(t); y = PY+1.15*math.sin(t); f = math.atan2(PY-y, PX-x)
    chair(x, y, f+math.pi/2); SEATS.append([x, y, f])
    nx, ny = math.cos(f), math.sin(f); cx, cy = PX+1.0*math.cos(t), PY+.47*math.sin(t)
    card(cx, cy, .767, f+.12); card(cx+.03*-ny, cy+.03*nx, .769, f-.15)
    for j in range(4): chips(cx-ny*(.12+.05*j)+nx*.02, cy+nx*(.12+.05*j)+ny*.02, .765, random.randint(4, 14), CH[(j+k) % 5])
for i in range(5): card(PX-.18+i*.09, PY, .767, 0)
for i in range(9): chips(PX+random.uniform(-.14, .14), PY+.2+random.uniform(-.05, .05), .765, random.randint(1, 5), random.choice(CH))
# blackjack en demi-lune
BX, BY = 5.3, -3.1
def half(z, r, h, m, inset=0):
    n = 26; p = [(BX+r*math.cos(math.pi*i/n), BY+r*.86*math.sin(math.pi*i/n)-inset*0) for i in range(n+1)]
    v = [(x, y, z) for x, y in p]+[(x, y, z+h) for x, y in p]; k = n+1
    f = [tuple(reversed(range(k))), tuple(range(k, 2*k))]+[(i, (i+1) % k, k+(i+1) % k, k+i) for i in range(k)]
    return obj(v, f, m)
half(.80, 1.18, .05, WALN); half(.852, 1.05, .012, FELTB)
tube([(BX+1.12*math.cos(math.pi*i/26), BY+.96*math.sin(math.pi*i/26), .872) for i in range(27)], .06, LEATH, 10)
for sx in (-.5, .5): lathe((BX+sx, BY+.35, 0), [(.26, 0), (.26, .04), (.08, .1), (.07, .5), (.13, .8)], WALN, 20)
tube([(BX+.62*math.cos(math.pi*(.1+.8*i/20)), BY+.5*math.sin(math.pi*(.1+.8*i/20)), .866) for i in range(21)], .005, CUSH, 4)
COL.append([[BX, BY+.45, .45], [1.1, .5, .45], 0]); pendant(BX, BY+.4, 1.1, .42, 70)
for i, a in enumerate((25, 62, 118, 155)):
    t = math.radians(a); x, y = BX+1.55*math.cos(t), BY+1.35*math.sin(t); stool(x, y)
    cx, cy = BX+.8*math.cos(t), BY+.66*math.sin(t); card(cx, cy, .868, t+1.5); card(cx+.03, cy+.015, .87, t+1.6); chips(cx-.09, cy+.05, .865, 7, CH[i])
for i in range(6): chips(BX-.2+i*.055, BY+.1, .865, 14, CH[i % 5])
card(BX-.05, BY+.25, .868, 0); card(BX+.03, BY+.25, .868, 0, True)

# ---------------------------------------------------------------- salon
box((4.9, 2.2, .012), (4.0, 3.2, .024), RUG, .008); box((4.9, 2.2, .02), (3.7, 2.9, .012), RUG2, .004); box((4.9, 2.2, .024), (3.5, 2.7, .012), RUG, .004)
def sofa(cx, cy, w, a):
    s = len(STATIC); n = round(w/.85)
    box((0, 0, .2), (w, .95, .24), SOFA, .05, seg=3); box((0, .4, .55), (w, .2, .62), SOFA, .08, seg=3)
    for sx in (-1, 1): box((sx*(w/2-.09), 0, .4), (.2, .95, .5), SOFA, .08, seg=3)
    iw = (w-.4)/n
    for i in range(n):
        x = -w/2+.2+iw*(i+.5); box((x, -.08, .4), (iw-.02, .78, .19), SOFA, .06, seg=3); box((x, .24, .66), (iw-.03, .2, .44), SOFA, .08, seg=3)
    for i, (x, m) in enumerate([(-w/2+.42, CUSH), (w/2-.45, CUSH2), (w/2-.78, CUSH)]):
        o = box((0, 0, 0), (.4, .13, .38), m, .06, seg=3); xf(o, (x, .06, .69), .2*(-1)**i, -.25)
    M = Matrix.Translation((cx, cy, 0)) @ Matrix.Rotation(a, 4, 'Z')
    for o in STATIC[s:]: o.data.transform(M)
    COL.append([[cx, cy, .4], [w/2, .47, .4], a])
sofa(7.0, 2.2, 2.9, -math.pi/2); sofa(4.9, .75, 2.1, math.pi)
lathe((4.9, 2.4, 0), [(.3, 0), (.3, .02), (.05, .05), (.05, .36)], BRASS, 24); lathe((4.9, 2.4, .36), [(.55, 0), (.58, .015), (.58, .035), (.56, .045)], MARB, 32); COL.append([[4.9, 2.4, .2], [.42, .42, .2], 0])
for x, y, g in ((4.7, 2.3, 1), (5.1, 2.6, 0)): lathe((x, y, .405), [(.036, 0), (.036, .13), (.012, .19), (.012, .25)], GLS[g], 10)
lathe((5.05, 2.2, .405), [(.05, 0), (.13, .05), (.14, .06), (.12, .045), (.001, .02)], BRASS, 20)
lathe((7.35, .35, 0), [(.16, 0), (.16, .02), (.015, .04), (.015, 1.5)], BRASS, 16); lathe((7.35, .35, 1.45), [(.24, 0), (.15, .32)], SHADE, 24)
lathe((7.35, .35, 1.5), [(.001, 0), (.06, .05), (.001, .12)], BULB, 8); light('POINT', (7.35, .35, 1.48), 45, "#ffb06a", .08); GLOW.append([[7.35, .35, 1.6], .7, "#ffb06a"])

# tableaux
def frame(x, y, z, w, h, side, seed):
    r = random.Random(seed); s = len(STATIC)
    box((0, 0, 0), (w+.08, .05, h+.08), BRASS, .01); box((0, .02, 0), (w, .04, h), PAINT[3], 0)
    for i in range(5):
        k = r.uniform(.12, .3)*min(w, h); m = PAINT[r.choice((0, 1, 2, 4))]
        px, pz = r.uniform(-w/2+k, w/2-k), r.uniform(-h/2+k, h/2-k)
        if r.random() < .55: o = lathe((0, 0, 0), [(k, 0), (k, .004)], m, 28); xf(o, (px, .042+.004*i, pz), 0, -math.pi/2)
        else: box((px, .042+.004*i, pz), (k*2, .004, k*r.uniform(.4, 2)), m, 0)
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(side, 4, 'Z')
    for o in STATIC[s:]: o.data.transform(M)
frame(7.96, 2.2, 1.95, 1.7, 1.1, math.pi/2, 3); frame(7.96, -1.4, 1.95, .8, 1.1, math.pi/2, 5); frame(7.96, -2.6, 1.95, .8, 1.1, math.pi/2, 11)
frame(5.3, -4.96, 1.95, 1.5, .9, 0, 21)
# neon : pique, coeur, et une vague
def suit(cx, z, s, m, spade):
    p = []
    for i in range(40):
        t = 2*math.pi*i/40; x = 16*math.sin(t)**3; y = 13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
        p.append((cx+x*s, -4.88, z+(y*s if not spade else -y*s)))
    tube(p, .018, m, 8, True)
    if spade: tube([(cx-.13, -4.88, z-.42), (cx-.02, -4.88, z-.3), (cx, -4.88, z-.1)], .018, m, 8); tube([(cx+.13, -4.88, z-.42), (cx+.02, -4.88, z-.3), (cx, -4.88, z-.1)], .018, m, 8)
suit(.2, 2.25, .021, NEONC, True); suit(1.25, 2.25, .021, NEONP, False)
def dia(cx, z, w, h, m): tube([(cx, -4.88, z+h), (cx+w, -4.88, z), (cx, -4.88, z-h), (cx-w, -4.88, z)], .018, m, 8, True)
dia(2.2, 2.25, .27, .38, NEONY)
for x, c in ((.2, "#33d6ff"), (1.25, "#ff3d6e"), (2.2, "#ffb52e")): light('AREA', (x, -4.7, 2.25), 14, c, .5, (math.radians(-90), 0, 0)); light('AREA', (x, -4.86, 2.25), 5, c, .6, (math.radians(90), 0, 0)); GLOW.append([[x, -4.82, 2.25], .75, c])
# etagere / jukebox
box((-2.6, -4.6, .75), (1.0, .6, 1.5), WALX, .06, col=True, seg=3); box((-2.6, -4.29, 1.0), (.8, .03, .5), DARK, .01)
tube([(-3.03, -4.28, .1), (-3.03, -4.28, 1.25), (-2.9, -4.28, 1.44), (-2.6, -4.28, 1.5), (-2.3, -4.28, 1.44), (-2.17, -4.28, 1.25), (-2.17, -4.28, .1)], .022, NEONY, 8)
for i in range(6): box((-2.6, -4.29, .18+i*.085), (.72, .03, .035), BRASS, .008)
box((-2.6, -4.275, 1.12), (.7, .02, .14), NEONP, .005); light('AREA', (-2.6, -4.1, .9), 10, "#ff8a4a", .7, (math.radians(-90), 0, 0)); GLOW.append([[-2.6, -4.2, 1.1], .8, "#ff8a4a"])

# ---------------------------------------------------------------- plantes
def leaf(base, a, el, L, w, m, droop=.6):
    v, f = [], []; n = 6; p = Vector(base); d = el
    for i in range(n+1):
        t = i/n; ww = w*math.sin(math.pi*min(1, .12+t*.88))**.8*(1-t*.2)
        dirv = Vector((math.cos(a)*math.cos(d), math.sin(a)*math.cos(d), math.sin(d))); s = Vector((-math.sin(a), math.cos(a), 0))
        v += [tuple(p-s*ww+Vector((0, 0, ww*.35))), tuple(p), tuple(p+s*ww+Vector((0, 0, ww*.35)))]
        p = p+dirv*(L/n); d -= droop/n*2
    for i in range(n):
        for k in (0, 1): f.append((i*3+k, i*3+k+1, i*3+k+4, i*3+k+3))
    obj(v, f, m, smooth=True)
def plant(x, y, s=1., n=13):
    lathe((x, y, 0), [(.17*s, 0), (.24*s, .4*s), (.26*s, .42*s), (.23*s, .42*s), (.22*s, .36*s), (.001, .36*s)], POT, 20)
    for i in range(n): leaf((x, y, .36*s), i*2.4, random.uniform(.8, 1.4), random.uniform(.7, 1.1)*s, .09*s, LEAF, random.uniform(.5, .9))
    COL.append([[x, y, .3*s], [.22*s, .22*s, .3*s], 0])
plant(-7.3, 4.3, 1.3); plant(7.3, 4.35, 1.2); plant(3.2, -4.4, 1.1); plant(-4.4, -4.5, 1.1); plant(7.4, -4.4, 1.2)

# ---------------------------------------------------------------- terrasse
PXA, PXB, PYA, PYB = -5., 5., 9., 13.8
for x0, x1, y0, y1 in ((-11, 11, 5, PYA), (-11, PXA, PYA, PYB), (PXB, 11, PYA, PYB), (-11, 11, PYB, 17)):
    box(((x0+x1)/2, (y0+y1)/2, -.1), (x1-x0, y1-y0, .2), STONE, 0)
W = .3
for c, s in (((0, PYA, .02), (10+W, W, .06)), ((0, PYB, .02), (10+W, W, .06)), ((PXA, (PYA+PYB)/2, .02), (W, PYB-PYA-W, .06)), ((PXB, (PYA+PYB)/2, .02), (W, PYB-PYA-W, .06))): box(c, s, COPING, .015)
box((0, (PYA+PYB)/2, -1.45), (10, PYB-PYA, .1), POOLT, 0)
for c, s in (((0, PYA, -.7), (10, .1, 1.4)), ((0, PYB, -.7), (10, .1, 1.4)), ((PXA, (PYA+PYB)/2, -.7), (.1, PYB-PYA, 1.4)), ((PXB, (PYA+PYB)/2, -.7), (.1, PYB-PYA, 1.4))): box(c, s, POOLT, 0)
COL.append([[0, (PYA+PYB)/2, .4], [5, (PYB-PYA)/2, .4], 0])
light('AREA', (0, 11.4, -.35), 210, "#59dcff", 8, (math.pi, 0, 0), size_y=3.6); light('AREA', (0, 11.4, -.4), 190, "#59dcff", 8, size_y=3.6)
# exterieur de la villa vu de la terrasse
box((0, 5.35, H+.12), (18, 1.1, .16), BEAM, .02)
for x in (-9.6, 9.6): box((x, 5.05, H/2), (3, .2, H), COPING, 0, col=True)
# garde-corps
for x0, y0, x1, y1 in ((-11, 17, 11, 17), (-11, 5, -11, 17), (11, 5, 11, 17)):
    L = math.hypot(x1-x0, y1-y0); a = math.atan2(y1-y0, x1-x0); mx, my = (x0+x1)/2, (y0+y1)/2
    box((mx, my, 1.0), (L, .08, .05), WALN, .01, a); box((mx, my, .1), (L, .05, .04), DARK, 0, a)
    k = int(L/.5)
    for i in range(k+1): t = i/k; box((x0+(x1-x0)*t, y0+(y1-y0)*t, .53), (.025, .025, .92), DARK, 0, a)
    COL.append([[mx, my, 1.], [L/2, .08, 1.], a])
def lounger(x, y, a):
    s = len(STATIC); box((0, 0, .3), (.7, 1.3, .1), CUSH, .04, seg=2); o = box((0, 0, 0), (.7, .8, .1), CUSH, .04, seg=2); xf(o, (0, .93, .5), 0, .65)
    box((0, .2, .22), (.74, 1.8, .05), WALN, .01)
    for sx in (-1, 1):
        for y0 in (-.6, .95): box((sx*.32, y0, .1), (.05, .05, .2), WALN, 0)
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(a, 4, 'Z')
    for o in STATIC[s:]: o.data.transform(M)
    COL.append([[x, y, .3], [.4, 1., .3], a])
for x in (-3.4, -1.7, 1.7, 3.4): lounger(x, 15.2, 0)
def palm(x, y, h, bend):
    pts = [(x+bend*(i/8)**2, y, h*i/8) for i in range(9)]; s = [(.17-.07*i/8) for i in range(9)]
    for i in range(8): lathe((pts[i][0], y, pts[i][2]), [(s[i], 0), (s[i]*1.12, h/8*.92), (s[i+1], h/8)], TRUNK, 10)
    top = (pts[-1][0], y, h)
    for i in range(15):
        a = i*2.4; el = random.uniform(.1, .9); L = random.uniform(1.6, 2.2)
        leaf(top, a, el, L, .24, LEAF, random.uniform(.8, 1.2))
    lathe((x, y, 0), [(.5, 0), (.62, .45), (.66, .5), (.58, .5), (.55, .4), (.001, .4)], COPING, 20); COL.append([[x, y, .5], [.5, .5, .5], 0])
palm(-9.2, 14.8, 4.6, .7); palm(9.3, 15.2, 5.0, -.8); palm(-9.6, 7.6, 3.9, .4); palm(9.6, 8.2, 4.2, -.3)
# guirlandes
for y0, xa, xb in ((7.0, -8., 8.), (15.6, -9., 9.)):
    pts = []
    for i in range(33):
        t = i/32; u = (t*4) % 1; pts.append((xa+(xb-xa)*t, y0+.4*math.sin(t*9), 3.2-.45*4*u*(1-u)))
    tube(pts, .008, DARK, 4)
    for i in range(2, 32, 2):
        p = pts[i]; lathe((p[0], p[1], p[2]-.09), [(.001, 0), (.032, .025), (.032, .05), (.012, .09)], BULB, 8); GLOW.append([[p[0], p[1], p[2]-.05], .26, "#ffbf80"])
        if i % 4 == 0: light('POINT', (p[0], p[1], p[2]-.16), 22, "#ffb877", .05)
    for x in (xa, 0, xb): cyl((x, y0+.4*math.sin((x-xa)/(xb-xa)*9), 0), .03, 3.2, DARK, 8) if y0 > 10 else None
light('SUN', (0, 0, 10), .22, "#8fb4ff", rot=(math.radians(40), math.radians(15), 0))
scn.world = D.worlds.new("w"); scn.world.use_nodes = True
bg = scn.world.node_tree.nodes.get("Background") or scn.world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs[0].default_value = (.02, .035, .075, 1); bg.inputs[1].default_value = 1.

json.dump({"col": COL, "glow": GLOW, "seats": SEATS}, open(OUT+"/villa.json", "w"))
print("objets", len(STATIC), "tris", sum(len(p.vertices)-2 for o in STATIC for p in o.data.polygons))
scn.render.engine = 'CYCLES'; scn.cycles.device = 'CPU'
scn.cycles.max_bounces = 5; scn.cycles.diffuse_bounces = 4; scn.cycles.sample_clamp_indirect = 4; scn.cycles.caustics_reflective = False; scn.cycles.caustics_refractive = False
def camera(p, t, lens=20):
    c = D.cameras.new("c"); c.lens = lens; o = D.objects.new("c", c); o.location = p
    o.rotation_euler = (Vector(t)-Vector(p)).to_track_quat('-Z', 'Y').to_euler(); scn.collection.objects.link(o); scn.camera = o; return o
if __name__ == "__main__" and sys.argv[1] == "preview":
    scn.render.resolution_x, scn.render.resolution_y = 800, 450; scn.cycles.samples = 24; scn.cycles.use_denoising = True
    scn.view_settings.view_transform = 'AgX'; scn.view_settings.exposure = .6
    V = {"a": ((-3.2, 4.4, 1.9), (2.2, -3, 1.1)), "b": ((6.8, 4.2, 2.0), (-5, -2, 1.0)), "c": ((-6.5, 6.6, 2.1), (2.5, 14, .3)), "d": ((2, 16, 2.2), (-1, 2, 1.2))}
    for k in sys.argv[2:]:
        camera(*V[k]); scn.render.filepath = f"{OUT}/prev_{k}.png"; bpy.ops.render.render(write_still=True)
