"""Lumiere de la villa. python cuisson.py prep | surf0..2 N | obj0..2 N | sonde N | cube N
Chaque point est eclaire trois fois avec une normale inclinee : on en tire la couleur et la DIRECTION de la lumiere, donc les reliefs reagissent."""
import sys, os, time, math, numpy as np
OUT = os.environ["OUT"]; quoi = sys.argv[1]; t0 = time.time(); RES = 2048
if quoi == "prep":
    sys.argv = ["villa", "rien"]
    SCENE = os.environ.get("SCENE", "villa"); exec("from %s import *" % SCENE); t0 = time.time()
    GX, GY = (np.linspace(-85, 85, 45), np.linspace(-82, 20, 45)) if SCENE == "quartier" else (np.arange(-11, 11.01, .5), np.arange(-5, 17.01, .5))   # grille des sondes
    POIDS = globals().get("POIDS") or {"sol": 1.5, "brique": 1.3, "murvert": .8, "plafond": .35, "poutre": .4, "poutrex": .5, "poutrez": .6, "terrasse": 1.0, "bassin": .45, "facade": .7, "margelle": .8, "feutre": 1.8, "feutrebleu": 1.8, "zinc": 1.5, "barfacade": .8, "lambris": .7, "lambrisx": .8, "lambrisy": .7, "dallebar": .7}
    def joindre(l, nom):
        bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.join(); l[0].name = nom; return l[0]
    # on enleve ce que personne ne peut voir : dessus du toit, dessous des dalles, interieurs
    from mathutils.bvhtree import BVHTree
    rg = random.Random(8); vues = [Vector((rg.uniform(-7.8, 7.8), rg.uniform(-4.85, 4.9), rg.uniform(.15, 3.0))) for _ in range(260)]+[Vector((rg.uniform(-10.9, 10.9), rg.uniform(5.2, 16.9), rg.uniform(.15, 3.2))) for _ in range(260)]+[Vector((rg.uniform(-4.8, 4.8), rg.uniform(9.2, 13.6), rg.uniform(-1.4, 0))) for _ in range(60)]
    V, F = [], []
    for o in STATIC+PROPS: k = len(V); V += [v.co.copy() for v in o.data.vertices]; F += [[i+k for i in p.vertices] for p in o.data.polygons]
    bvh = BVHTree.FromPolygons(V, F); av = ap = 0; DEUX = ("feuille", "carte", "carterouge", "veloursrouge")
    for o in (STATIC+PROPS if SCENE == "villa" else []):   # le quartier est modelise sans faces perdues
        me = o.data; kill = []; ms = [m.name for m in me.materials]
        for p in me.polygons:
            av += 1
            if any(k in ms[p.material_index].lower() for k in DEUX+("leaf", "plant", "leaves", "folia")): continue
            co = [me.vertices[i].co for i in p.vertices]; c = p.center; pts = [c+p.normal*.002]; nb = 24
            if p.area > .02: pts += [c.lerp(q, .8)+p.normal*.002 for q in co]
            if p.area > 1.: pts += [co[0]+(co[1]-co[0])*rg.random()+(co[-1]-co[0])*rg.random()+p.normal*.002 for _ in range(12)]; nb = 60
            vu = False
            for q in pts:
                for v in rg.sample(vues, nb):
                    d = v-q
                    if d.dot(p.normal) <= 0: continue
                    L = d.length
                    if bvh.ray_cast(q, d/L, L)[0] is None: vu = True; break
                if vu: break
            if not vu: kill.append(p.index)
        ap += len(kill)
        if kill:
            bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.faces[i] for i in kill], context='FACES'); bm.to_mesh(me); bm.free()
    STATIC[:] = [o for o in STATIC if len(o.data.polygons)]; PROPS[:] = [o for o in PROPS if len(o.data.polygons)]; print("faces", av, "cachees", ap, time.time()-t0)
    surf = joindre(STATIC, "surfaces"); me = surf.data; me.uv_layers.new(name="lm"); me.uv_layers.active = me.uv_layers["lm"]
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0, area_weight=0, correct_aspect=False, scale_to_bounds=False); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    n = len(me.loops); uv = np.empty(n*2, 'f'); me.uv_layers["lm"].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2); mi = np.empty(len(me.polygons), 'i'); me.polygons.foreach_get("material_index", mi); lt = np.empty(len(me.polygons), 'i'); me.polygons.foreach_get("loop_total", lt)
    uv *= np.repeat(np.array([POIDS.get(m.name, 1.) for m in me.materials], 'f')[mi], lt)[:, None]; me.uv_layers["lm"].data.foreach_set("uv", uv.ravel())
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=.0012, shape_method='AABB'); bpy.ops.object.mode_set(mode='OBJECT')
    obj_ = joindre(PROPS, "objets"); obj_.data.color_attributes.new("lum", 'FLOAT_COLOR', 'CORNER')
    # sondes : a chaque point de la grille, six petites faces regardent les six directions
    V, F = [], []; e = .004
    for z in (.25, 1.0, 1.75, 2.7):
        for y in GY:
            for x in GX:
                for a in range(3):
                    for s in (1, -1):
                        d = np.zeros(3); d[a] = s; u = np.roll(d, 1); w = np.cross(d, u); c = np.array((x, y, z))+d*e; k = len(V); V += [tuple(c+u*e*i+w*e*j) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; F.append((k, k+1, k+2, k+3))
    g = D.meshes.new("sondes"); g.from_pydata(V, [], F); g.materials.append(mat("sonde", None, "#ffffff")); g.color_attributes.new("lum", 'FLOAT_COLOR', 'CORNER'); so = D.objects.new("sondes", g); scn.collection.objects.link(so)
    for k in ("camera", "diffuse", "glossy", "transmission", "volume_scatter", "shadow"): setattr(so, "visible_"+k, False)
    # inclinaisons de normale branchees sur toutes les matieres
    for m in D.materials:
        if not m.use_nodes: continue
        nt = m.node_tree; b = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if not b: continue
        for i in (1, 2):
            G = nt.nodes.new("ShaderNodeNewGeometry"); c = nt.nodes.new("ShaderNodeVectorMath"); c.operation = 'CROSS_PRODUCT'; nt.links.new(G.outputs["Normal"], c.inputs[0]); c.inputs[1].default_value = (.31, .87, .38); T = nt.nodes.new("ShaderNodeVectorMath"); T.operation = 'NORMALIZE'; nt.links.new(c.outputs[0], T.inputs[0]); v = T
            if i == 2: v = nt.nodes.new("ShaderNodeVectorMath"); v.operation = 'CROSS_PRODUCT'; nt.links.new(G.outputs["Normal"], v.inputs[0]); nt.links.new(T.outputs[0], v.inputs[1])
            q = nt.nodes.new("ShaderNodeVectorMath"); q.operation = 'MULTIPLY_ADD'; nt.links.new(v.outputs[0], q.inputs[0]); q.inputs[1].default_value = (.6, .6, .6); nt.links.new(G.outputs["Normal"], q.inputs[2]); nn = nt.nodes.new("ShaderNodeVectorMath"); nn.operation = 'NORMALIZE'; nn.name = "incl%d" % i; nt.links.new(q.outputs[0], nn.inputs[0])
    bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=OUT+"/villa.blend"); print("pret", time.time()-t0); sys.exit()
import bpy
from mathutils import Vector, Matrix
bpy.ops.wm.open_mainfile(filepath=OUT+"/villa.blend"); D = bpy.data; scn = bpy.context.scene; N = int(sys.argv[2])
if os.path.exists(OUT+"/ciel4k.exr"):
    nt = scn.world.node_tree; e = next((n for n in nt.nodes if n.type == 'TEX_ENVIRONMENT'), None) or nt.nodes.new("ShaderNodeTexEnvironment"); e.image = D.images.load(OUT+"/ciel4k.exr"); nt.links.new(e.outputs[0], next(n for n in nt.nodes if n.type == 'BACKGROUND').inputs[0])
if os.environ.get("SCENE") == "quartier":   # la rue n'est pas encore dans la nuit : le ciel l'eclaire plus qu'il ne se montre
    nt = scn.world.node_tree; bg = next(n for n in nt.nodes if n.type == 'BACKGROUND'); e = next(n for n in nt.nodes if n.type == 'TEX_ENVIRONMENT'); h = nt.nodes.new("ShaderNodeHueSaturation"); h.inputs["Saturation"].default_value = .62; nt.links.new(e.outputs[0], h.inputs["Color"]); nt.links.new(h.outputs[0], bg.inputs[0]); lp = nt.nodes.new("ShaderNodeLightPath"); ma = nt.nodes.new("ShaderNodeMath"); ma.operation = 'MULTIPLY_ADD'; ma.inputs[1].default_value = -3.6; ma.inputs[2].default_value = 4.6; nt.links.new(lp.outputs["Is Camera Ray"], ma.inputs[0]); nt.links.new(ma.outputs[0], bg.inputs[1])
scn.cycles.samples = N; scn.cycles.use_adaptive_sampling = False
def incliner(i):
    for m in D.materials:
        if not m.use_nodes: continue
        nt = m.node_tree; b = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if not b: continue
        for s in ("Metallic",):
            for l in list(b.inputs[s].links): nt.links.remove(l)
            b.inputs[s].default_value = 0
        for l in list(b.inputs["Normal"].links): nt.links.remove(l)
        if i: nt.links.new(nt.nodes["incl%d" % i].outputs[0], b.inputs["Normal"])
def choisir(o): [x.select_set(False) for x in scn.objects]; o.select_set(True); bpy.context.view_layer.objects.active = o
if quoi[:4] == "surf":
    i = int(quoi[4]); incliner(i); o = D.objects["surfaces"]; o.data.uv_layers.active = o.data.uv_layers["lm"]; im = D.images.new("b", RES, RES, alpha=True, float_buffer=True)
    for m in o.data.materials: nt = m.node_tree; n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; nt.nodes.active = n
    choisir(o); scn.render.bake.margin = 6; bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, uv_layer="lm"); a = np.empty(RES*RES*4, 'f'); im.pixels.foreach_get(a); np.save(OUT+f"/{quoi}.npy", a.reshape(RES, RES, 4)[::-1].astype('f2'))
if quoi[:3] == "obj" or quoi == "sonde":
    if quoi != "sonde": incliner(int(quoi[3]))
    else: incliner(0)
    o = D.objects["sondes" if quoi == "sonde" else "objets"]; o.data.color_attributes.active_color = o.data.color_attributes["lum"]; choisir(o); scn.render.bake.target = 'VERTEX_COLORS'; bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, target='VERTEX_COLORS'); d = o.data.color_attributes["lum"].data; a = np.empty(len(d)*4, 'f'); d.foreach_get("color", a); np.save(OUT+f"/{quoi}.npy", a.reshape(-1, 4)[:, :3].astype('f2'))
if quoi == "cube":
    R = 256; scn.render.resolution_x = scn.render.resolution_y = R; scn.cycles.use_denoising = True; scn.render.image_settings.file_format = 'OPEN_EXR'; scn.render.image_settings.color_depth = '16'; c = D.cameras.new("c"); c.sensor_width = 36; c.lens = 18; c.clip_start = .02; o = D.objects.new("c", c); scn.collection.objects.link(o); scn.camera = o
    g2b = lambda v: Vector((v[0], -v[2], v[1])); FA = [((1, 0, 0), (0, 1, 0)), ((-1, 0, 0), (0, 1, 0)), ((0, 1, 0), (0, 0, -1)), ((0, -1, 0), (0, 0, 1)), ((0, 0, 1), (0, 1, 0)), ((0, 0, -1), (0, 1, 0))]
    for nm, p in (("rue", (4., -17.5, 1.6)),) if os.environ.get("SCENE") == "quartier" else (("salon", (2.9, .6, 1.45)), ("bar", (-3.7, -1.2, 1.5)), ("dehors", (0, 7.4, 1.6))):
        for i, (f, u) in enumerate(FA): f, u = g2b(f), g2b(u); r = f.cross(u); o.matrix_world = Matrix.Translation(p) @ Matrix((r, u, -f)).transposed().to_4x4(); scn.render.filepath = f"{OUT}/cube_{nm}_{i}.exr"; bpy.ops.render.render(write_still=True)
print("fini", quoi, time.time()-t0)
