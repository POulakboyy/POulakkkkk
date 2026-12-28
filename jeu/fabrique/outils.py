"""Outils de modelisation de la villa : matieres photographiees (Poly Haven, CC0), formes, modeles importes."""
import bpy, bmesh, math, random, json, sys, os, glob, zlib, numpy as np
from mathutils import Vector, Matrix
random.seed(7)
OUT = os.environ.get("OUT", "/tmp/out"); TEX = os.environ["TEX"]   # TEX : dossier des matieres et modeles decodes
D = bpy.data; bpy.ops.wm.read_factory_settings(use_empty=True); scn = bpy.context.scene
COL, STATIC, PROPS, GLOW = [], [], [], []   # collisions ; grandes surfaces (lumiere en texture) ; objets (lumiere par sommet) ; halos
def srgb(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return tuple(((x+.055)/1.055)**2.4 if x > .04045 else x/12.92 for x in c)+(1,)
MATS = {}; IMGS = {}
# matiere -> dossier Poly Haven, largeur reelle en metres d'une repetition, axe des fibres dans l'image
SRC = {"chevron": ("floor_oak-herringbone", 1.6, 'v'), "chene": ("floor_oak", 1.5, 'u'), "noyer": ("wall_walnut", 1.1, 'v'), "chenegris": ("wall_oak", 1.2, 'v'), "poutre": ("timber_grey-oak", 1.6, 'u'), "parquet": ("floor_walnut", 1.6, 'u'),
       "brique": ("wall_brick-red", 1.5, 'u'), "briqueblanche": ("wall_brick-white", 2.4, 'u'), "platre": ("wall_plaster-white", 2.5, 'u'), "argile": ("wall_plaster-clay", 2.5, 'u'), "beton": ("floor_concrete", 2., 'u'), "tole": ("wall_concrete", 2., 'u'),
       "pierre": ("wall_stone", 2.0, 'u'), "dalle": ("floor_tile", 1.4, 'u'), "terrazzo": ("floor_terrazzo", 1., 'u'), "ardoise": ("floor_stone", 2., 'u'),
       "cuir": ("fabric_leather", .5, 'u'), "velours": ("fabric_velvet", .6, 'u'), "lin": ("fabric_linen", .45, 'u'), "tweed": ("fabric_boucle", .4, 'u'), "laine": ("floor_carpet-wool", .7, 'u')}
TILES = list(SRC)
def image(p, nc=False):
    if p not in IMGS: IMGS[p] = D.images.load(p); IMGS[p].colorspace_settings.name = 'Non-Color' if nc else 'sRGB'
    return IMGS[p]
def mat(name, tex=None, tint="#ffffff", rough=1., metal=0., emit=0., grain=None, sat=1., taille=None, relief=1.):
    """tint multiplie la photo ; grain = axe du monde suivi par les fibres (x, y, z)"""
    if name in MATS: return MATS[name]
    m = D.materials.new(name); m.use_nodes = True; nt = m.node_tree; L = nt.links; b = nt.nodes.get("Principled BSDF"); c = srgb(tint)
    b.inputs["Base Color"].default_value = c; b.inputs["Roughness"].default_value = min(rough, 1.); b.inputs["Metallic"].default_value = metal
    if emit: b.inputs["Emission Color"].default_value = c; b.inputs["Emission Strength"].default_value = emit
    if tex:
        d, tm, g = SRC[tex]; f = lambda k: glob.glob(f"{TEX}/{d}__*_{k}*.png")[0]; uv = nt.nodes.new("ShaderNodeUVMap"); uv.uv_map = "uv"
        def im(k, nc): n = nt.nodes.new("ShaderNodeTexImage"); n.image = image(f(k), nc); L.new(uv.outputs[0], n.inputs[0]); return n
        a = im("diff", 0); hs = nt.nodes.new("ShaderNodeHueSaturation"); hs.inputs["Saturation"].default_value = sat; L.new(a.outputs[0], hs.inputs["Color"])
        mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 1; L.new(hs.outputs[0], mx.inputs[6]); mx.inputs[7].default_value = c; L.new(mx.outputs[2], b.inputs["Base Color"])
        n = im("nor", 1); nm = nt.nodes.new("ShaderNodeNormalMap"); nm.uv_map = "uv"; nm.inputs[0].default_value = relief; L.new(n.outputs[0], nm.inputs[1]); L.new(nm.outputs[0], b.inputs["Normal"])
        r = im("arm", 1); s = nt.nodes.new("ShaderNodeSeparateColor"); L.new(r.outputs[0], s.inputs[0]); q = nt.nodes.new("ShaderNodeMath"); q.operation = 'MULTIPLY'; q.use_clamp = True; q.inputs[1].default_value = rough; L.new(s.outputs[1], q.inputs[0]); L.new(q.outputs[0], b.inputs["Roughness"])
    m["couche"] = TILES.index(tex) if tex else -1; m["tex"] = tex or ""; m["tint"] = c[:3]; m["rough"] = rough; m["metal"] = metal; m["emit"] = emit; m["grain"] = grain or ""; m["sat"] = sat; m["taille"] = taille or (SRC[tex][1] if tex else 1.); m["relief"] = relief
    MATS[name] = m; return m
def deplier(o):
    """projection par face sur l'axe dominant, a l'echelle reelle, fibres dans le bon sens"""
    me = o.data; m = me.materials[0]; T = m["taille"]; g = m["grain"]; fib = SRC[m["tex"]][2] if m["tex"] else 'u'; n = len(me.polygons)
    no = np.empty(n*3, 'f'); me.polygons.foreach_get("normal", no); no = no.reshape(-1, 3); co = np.empty(len(me.vertices)*3, 'f'); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    vi = np.empty(len(me.loops), 'i'); me.loops.foreach_get("vertex_index", vi); lt = np.empty(n, 'i'); me.polygons.foreach_get("loop_total", lt); ax = np.repeat(np.abs(no).argmax(1), lt); p = co[vi]
    A = np.array([[1, 2], [0, 2], [0, 1]]); u = A[ax, 0].copy(); v = A[ax, 1].copy()
    if g:
        k = "xyz".index(g); sw = (v == k) if fib == 'u' else (u == k); u[sw], v[sw] = v[sw].copy(), u[sw].copy()
    r = random.Random(zlib.crc32(o.name.encode())+len(STATIC)); of = (r.random()*T, r.random()*T) if m["tex"] not in ("brique", "chevron", "pierre", "dalle", "terrazzo", "ardoise") else (0, 0); i = np.arange(len(p))
    uv = np.stack([(p[i, u]+of[0])/T, (p[i, v]+of[1])/T], 1).astype('f'); l = me.uv_layers.get("uv") or me.uv_layers.new(name="uv"); l.data.foreach_set("uv", uv.ravel())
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
    bm.to_mesh(o.data); bm.free(); me = o.data; me.shade_smooth(); n = len(me.polygons)   # normale de la plus grande face voisine : grandes faces planes, aretes douces
    vn = np.zeros((len(me.vertices), 3), 'f'); best = np.zeros(len(me.vertices))
    for p in me.polygons:
        for v in p.vertices:
            if p.area > best[v]*1.05: best[v] = p.area; vn[v] = p.normal
    me.normals_split_custom_set_from_vertices(vn.tolist())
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
    l = D.lights.new("l", kind); l.energy = e; c = srgb(color)[:3]; l.color = tuple(a*.5+b*.5 for a, b in zip(c, (1, .74, .50))) if c[0] > .9 and .12 < c[1] < .8 and kind != 'SUN' and c[2] < c[1] else c
    if kind == 'AREA':
        l.size = size
        if size_y: l.shape = 'RECTANGLE'; l.size_y = size_y
    elif kind != 'SUN': l.shadow_soft_size = size
    if spot: l.spot_size = math.radians(spot); l.spot_blend = .7
    o = D.objects.new("l", l); o.location = p; o.rotation_euler = rot; scn.collection.objects.link(o); return o
class props:
    """tout ce qui est modelise dans ce bloc devient un objet eclaire par sommet"""
    def __enter__(s): s.k = len(STATIC)
    def __exit__(s, *a): PROPS.extend(STATIC[s.k:]); del STATIC[s.k:]
MODELES = {}
def modele(nom, p, rz=0., e=1., tris=None, sans=("glass",), garde=None, teinte=None, mur=None):
    """place un modele Poly Haven (simplifie une fois pour toutes a `tris` triangles)"""
    cle = (nom, garde)
    if cle not in MODELES:
        av = set(D.objects); bpy.ops.import_scene.gltf(filepath=f"{TEX}/{nom}.glb"); new = [o for o in D.objects if o not in av]; ms = []
        for o in new:
            if o.type != 'MESH': continue
            me = o.data; me.transform(o.matrix_world); mn = me.materials[0].name if me.materials else ""
            if garde and garde not in mn: continue
            sup = [i for i, m in enumerate(me.materials) if any(k in m.name for k in sans)]
            if sup:   # vitres retirees : elles cacheraient ce qu'il y a derriere
                bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in sup], context='FACES'); bm.to_mesh(me); bm.free()
            if not len(me.polygons): continue
            me["modele"] = nom; ms.append(me)
        tot = sum(len(m.polygons) for m in ms); r = min(1., (tris or tot)/max(tot, 1))
        for i, me in enumerate(ms):
            me.uv_layers[0].name = "uv"; me.shade_smooth()
            if r < .98:
                o = D.objects.new("t", me); scn.collection.objects.link(o); md = o.modifiers.new("d", 'DECIMATE'); md.ratio = r; dg = bpy.context.evaluated_depsgraph_get()
                ms[i] = D.meshes.new_from_object(o.evaluated_get(dg)); ms[i]["modele"] = nom; D.objects.remove(o)
        for o in new: D.objects.remove(o)
        MODELES[cle] = ms
    out = []
    for me in MODELES[cle]:
        c = me.copy(); c.transform(Matrix.Translation(p) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Scale(e, 4)); o = D.objects.new(nom, c); scn.collection.objects.link(o); PROPS.append(o); out.append(o)
    if mur is not None:
        d = mur-max(q.co.x for o in out for q in o.data.vertices)
        for o in out: o.data.transform(Matrix.Translation((d, 0, 0)))
    return out
def camera(p, t, lens=20):
    c = D.cameras.new("c"); c.lens = lens; o = D.objects.new("c", c); o.location = p; o.rotation_euler = (Vector(t)-Vector(p)).to_track_quat('-Z', 'Y').to_euler(); scn.collection.objects.link(o); scn.camera = o; return o
