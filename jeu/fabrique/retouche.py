"""Chaises de poker remises face a la table, plus fines, et leur lumiere recuite sans refaire toute la villa. python retouche.py prep | cuit 0..2 N | fin"""
import sys, os, math, json, numpy as np, bpy, bmesh
from mathutils import Matrix
OUT, TEX = os.environ["OUT"], os.environ["TEX"]; q = sys.argv[1]; D = bpy.data
bpy.ops.wm.open_mainfile(filepath=OUT+("/villa.blend" if q == "prep" else "/villa_c.blend")); s = bpy.context.scene; o = D.objects["objets"]
def choisir(*l): bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in l]; bpy.context.view_layer.objects.active = l[0]
if q == "prep":
    me = o.data; ids = [i for i, m in enumerate(me.materials) if "dining" in m.name.lower()]; print([me.materials[i].name for i in ids]); mi = np.empty(len(me.polygons), 'i'); me.polygons.foreach_get("material_index", mi); lt = np.empty(len(me.polygons), 'i'); me.polygons.foreach_get("loop_total", lt); ote = np.isin(mi, ids); garde = ~np.repeat(ote, lt); np.save(OUT+"/garde.npy", garde); vi = np.empty(len(me.loops), 'i'); me.loops.foreach_get("vertex_index", vi); co = np.empty(len(me.vertices)*3, 'f'); me.vertices.foreach_get("co", co); av = co.reshape(-1, 3)[vi][garde]
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(ote)[0]], context='FACES'); bm.to_mesh(me); bm.free()
    vi = np.empty(len(me.loops), 'i'); me.loops.foreach_get("vertex_index", vi); co = np.empty(len(me.vertices)*3, 'f'); me.vertices.foreach_get("co", co); ap = co.reshape(-1, 3)[vi]; print("ordre garde", ap.shape == av.shape and np.abs(ap-av).max())
    a = set(D.objects); bpy.ops.import_scene.gltf(filepath=TEX+"/chair_dining.glb"); new = [x for x in D.objects if x not in a]; ms = []
    for x in new:
        if x.type != 'MESH': continue
        m = x.data; m.transform(x.matrix_world); m.uv_layers[0].name = "uv"; m.shade_smooth(); y = D.objects.new("t", m); s.collection.objects.link(y); md = y.modifiers.new("d", 'DECIMATE'); md.ratio = 5200/8000; m2 = D.meshes.new_from_object(y.evaluated_get(bpy.context.evaluated_depsgraph_get())); D.objects.remove(y)
        for i, k in enumerate(m2.materials): base = k.name.split(".")[0]; m2.materials[i] = next(D.objects["objets"].data.materials[j] for j in ids if D.objects["objets"].data.materials[j].name.split(".")[0] == base)
        ms.append(m2)
    for x in new: D.objects.remove(x)
    l = []
    for x, y, f in json.load(open(OUT+"/villa.json"))["seats"]:
        for m in ms: c = m.copy(); c.transform(Matrix.Translation((x, y, 0)) @ Matrix.Rotation(f-math.pi/2, 4, 'Z')); z = D.objects.new("ch", c); s.collection.objects.link(z); l.append(z)
    choisir(*l); bpy.ops.object.join(); l[0].name = "chaises"; l[0].data.color_attributes.new("lum", 'FLOAT_COLOR', 'CORNER'); print("chaises", len(l[0].data.polygons)); bpy.ops.wm.save_as_mainfile(filepath=OUT+"/villa_c.blend")
if q == "cuit":
    i = int(sys.argv[2]); s.cycles.samples = int(sys.argv[3]); s.cycles.use_adaptive_sampling = False; c = D.objects["chaises"]
    nt = s.world.node_tree; e = next(n for n in nt.nodes if n.type == 'TEX_ENVIRONMENT'); e.image = D.images.load(OUT+"/ciel4k.exr")
    for m in D.materials:
        b = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None) if m.use_nodes else None
        if not b: continue
        for k in ("Metallic", "Normal"):
            for l in list(b.inputs[k].links): m.node_tree.links.remove(l)
        b.inputs["Metallic"].default_value = 0
        if i and "incl%d" % i in m.node_tree.nodes: m.node_tree.links.new(m.node_tree.nodes["incl%d" % i].outputs[0], b.inputs["Normal"])
    c.data.color_attributes.active_color = c.data.color_attributes["lum"]; choisir(c); s.render.bake.target = 'VERTEX_COLORS'; bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, target='VERTEX_COLORS'); d = c.data.color_attributes["lum"].data; a = np.empty(len(d)*4, 'f'); d.foreach_get("color", a); np.save(OUT+f"/chaises{i}.npy", a.reshape(-1, 4)[:, :3].astype('f2')); print("cuit", i, a.mean())
if q == "fin":
    g = np.load(OUT+"/garde.npy"); n0 = len(o.data.loops); choisir(o, D.objects["chaises"]); bpy.ops.object.join(); print(n0, g.sum(), len(o.data.loops))
    for i in range(3):
        a = np.load(OUT+f"/obj{i}.npy")
        if len(a) == len(g): np.save(OUT+f"/obj{i}.npy", np.concatenate([a[g], np.load(OUT+f"/chaises{i}.npy")]))
    bpy.ops.wm.save_as_mainfile(filepath=OUT+"/villa.blend"); os.remove(OUT+"/villa_c.blend")
