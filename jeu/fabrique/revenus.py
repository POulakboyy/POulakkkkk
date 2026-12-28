"""Faces visibles que le nettoyage de cuisson.py avait enlevees a tort (trous de la table de poker...). OUT= TEX= python revenus.py voir K N | prep | cuit 0..2 ECH | fin"""
import sys, os, time, numpy as np; q = sys.argv[1]; t0 = time.time(); OUT = os.environ["OUT"]; sys.orig = A = sys.argv[:]
if q in ("voir", "prep"):
    sys.argv = ["villa", "rien"]
    from villa import *
    import numpy as np; A = sys.orig; OUT = os.environ["OUT"]; q = A[1]; t0 = time.time()   # la villa apporte ses propres noms
    L = STATIC+PROPS; from mathutils.bvhtree import BVHTree; import bmesh
    if q == "voir":
        k, nb = int(A[2]), int(A[3]); cle = lambda c: tuple(int(round(x*500)) for x in c); V, F, C = [], [], []
        for o in L: b = len(V); V += [v.co.copy() for v in o.data.vertices]; F += [[i+b for i in p.vertices] for p in o.data.polygons]
        bvh = BVHTree.FromPolygons(V, F); garde = set()
        with D.libraries.load(OUT+"/villa.blend") as (a, b): b.objects = [x for x in a.objects if x in ("surfaces", "objets")]
        for o in b.objects: garde.update(cle(p.center) for p in o.data.polygons)
        rg = random.Random(77+k); vues = [Vector((rg.uniform(-7.8, 7.8), rg.uniform(-4.85, 4.9), rg.uniform(.25, 2.6))) for _ in range(900)]+[Vector((rg.uniform(-10.9, 10.9), rg.uniform(5.2, 16.9), rg.uniform(.25, 2.8))) for _ in range(900)]; res = []; n = m = 0
        W = np.array([v[:] for v in vues])
        for io, o in enumerate(L):
            me = o.data
            if "dining" in me.materials[0].name.lower(): continue
            for p in me.polygons:
                n += 1
                if n % nb != k or p.area < 4e-6: continue
                c = p.center; g = cle(c)
                if any((g[0]+i, g[1]+j, g[2]+l) in garde for i in (0, -1, 1) for j in (0, -1, 1) for l in (0, -1, 1)): continue
                m += 1; N = np.array(p.normal); d = W-np.array(c); dist = np.linalg.norm(d, axis=1); ok = np.nonzero((d@N > .02*dist) & (dist < 6.))[0]; ok = ok[np.argsort(dist[ok])][::max(1, len(ok)//60)][:60]; co = [me.vertices[i].co for i in p.vertices]; pts = [c+p.normal*.003]+[c.lerp(x, .85)+p.normal*.003 for x in co[:4]]; nv = 0
                for i in ok:
                    v = vues[i]
                    for x in pts:
                        e = v-x; l = e.length
                        if bvh.ray_cast(x, e/l, l)[0] is None: nv += 1; break
                    if nv >= 1: res.append((io, p.index)); break
        np.save(OUT+f"/revenus_{k}.npy", np.array(res, 'i4').reshape(-1, 2)); print("k", k, "absentes", m, "a rendre", len(res), round(time.time()-t0), "s"); sys.exit()
    R = np.concatenate([np.load(OUT+f"/revenus_{k}.npy") for k in range(4)]); objs = []; import collections; compte = collections.Counter()
    for io in np.unique(R[:, 0]):
        o = L[io]; keep = set(R[R[:, 0] == io, 1].tolist()); bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context='FACES'); me = o.data.copy(); bm.to_mesh(me); bm.free(); x = D.objects.new("rv", me); scn.collection.objects.link(x); objs.append(x); compte[me.materials[0].name] += len(keep)
    print(compte.most_common(25)); bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in objs]; bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); r = objs[0]; r.name = "revenus"; bpy.data.libraries.write(OUT+"/revenus.blend", {r}, fake_user=True); print("faces", len(r.data.polygons), round(time.time()-t0), "s"); sys.exit()
import bpy; D = bpy.data; bpy.ops.wm.open_mainfile(filepath=OUT+"/villa.blend"); s = bpy.context.scene
with D.libraries.load(OUT+"/revenus.blend") as (a, b): b.objects = ["revenus"]
r = D.objects["revenus"]; s.collection.objects.link(r)
for i, m in enumerate(r.data.materials):   # memes matieres que la villa deja cuite
    n = m.name.split(".")[0]; x = next((k for k in list(D.objects["surfaces"].data.materials)+list(D.objects["objets"].data.materials) if k.name.split(".")[0] == n), None)
    if x: r.data.materials[i] = x
    else: print("matiere absente", m.name)
if "lum" not in r.data.color_attributes: r.data.color_attributes.new("lum", 'FLOAT_COLOR', 'CORNER')
def choisir(*l): bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in l]; bpy.context.view_layer.objects.active = l[0]
if q == "cuit":
    i = int(A[2]); s.cycles.samples = int(A[3]); s.cycles.use_adaptive_sampling = False; e = next(n for n in s.world.node_tree.nodes if n.type == 'TEX_ENVIRONMENT'); e.image = D.images.load(OUT+"/ciel4k.exr")
    for m in D.materials:
        b = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None) if m.use_nodes else None
        if not b: continue
        for k in ("Metallic", "Normal"):
            for l in list(b.inputs[k].links): m.node_tree.links.remove(l)
        b.inputs["Metallic"].default_value = 0
        if i and "incl%d" % i in m.node_tree.nodes: m.node_tree.links.new(m.node_tree.nodes["incl%d" % i].outputs[0], b.inputs["Normal"])
    r.data.color_attributes.active_color = r.data.color_attributes["lum"]; choisir(r); s.render.bake.target = 'VERTEX_COLORS'; bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, target='VERTEX_COLORS'); d = r.data.color_attributes["lum"].data; a = np.empty(len(d)*4, 'f'); d.foreach_get("color", a); np.save(OUT+f"/rev{i}.npy", a.reshape(-1, 4)[:, :3].astype('f2')); print("cuit", i, a.mean(), round(time.time()-t0), "s")
if q == "fin":
    o = D.objects["objets"]; n0 = len(o.data.loops); choisir(o, r); bpy.ops.object.join(); print(n0, len(o.data.loops))
    for i in range(3):
        a = np.load(OUT+f"/obj{i}.npy")
        if len(a) == n0: np.save(OUT+f"/obj{i}.npy", np.concatenate([a, np.load(OUT+f"/rev{i}.npy")]))
    bpy.ops.wm.save_as_mainfile(filepath=OUT+"/villa.blend")
