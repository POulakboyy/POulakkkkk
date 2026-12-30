import bpy, sys, os, time, numpy as np
from mathutils import Vector, Matrix
OUT = os.environ["OUT"]; what = sys.argv[1]; t = time.time()
bpy.ops.wm.open_mainfile(filepath=OUT+"/prebake.blend"); scn = bpy.context.scene; D = bpy.data
def bake(name, res, spp, kind, filt=None, margin=8):
    o = D.objects[name]; im = D.images.new("b", res, res, alpha=True, float_buffer=True); im.colorspace_settings.name = 'Linear Rec.709' if 'Linear Rec.709' in [i.identifier for i in im.colorspace_settings.bl_rna.properties['name'].enum_items] else 'Non-Color'
    for m in o.data.materials:
        nt = m.node_tree; n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; nt.nodes.active = n
    for x in scn.objects: x.select_set(False)
    o.select_set(True); bpy.context.view_layer.objects.active = o
    scn.cycles.samples = spp; scn.cycles.use_adaptive_sampling = False; scn.render.bake.margin = margin; scn.render.bake.use_clear = True
    bpy.ops.object.bake(type=kind, **({"pass_filter": filt} if filt else {}))
    a = np.empty(res*res*4, 'f'); im.pixels.foreach_get(a); return a.reshape(res, res, 4)[::-1]
if what == "color": np.save(OUT+"/b_color.npy", bake("villa", 8192, 1, 'DIFFUSE', {'COLOR'})[..., :3].astype('f2'))
if what == "emit": np.save(OUT+"/b_emit.npy", bake("villa", 8192, 1, 'EMIT')[..., :3].astype('f2'))
if what == "light": np.save(OUT+"/b_light.npy", bake("villa", 4096, int(sys.argv[2]), 'DIFFUSE', {'DIRECT', 'INDIRECT'}, 6)[..., :3].astype('f2'))
if what == "grid":
    for k in ("up", "down"): np.save(OUT+f"/b_{k}.npy", bake(k, 88, 512, 'DIFFUSE', {'DIRECT', 'INDIRECT'}, 0)[..., :3])
if what == "cube":
    scn.render.resolution_x = scn.render.resolution_y = 256; scn.cycles.samples = 96; scn.cycles.use_denoising = True
    scn.view_settings.view_transform = 'AgX'; scn.view_settings.exposure = .8
    g2b = lambda v: Vector((v[0], -v[2], v[1]))
    c = D.cameras.new("c"); c.sensor_width = 36; c.lens = 18; o = D.objects.new("c", c); scn.collection.objects.link(o); scn.camera = o
    F = [((1, 0, 0), (0, 1, 0)), ((-1, 0, 0), (0, 1, 0)), ((0, 1, 0), (0, 0, -1)), ((0, -1, 0), (0, 0, 1)), ((0, 0, 1), (0, 1, 0)), ((0, 0, -1), (0, 1, 0))]
    for nm, p in (("in", (.5, 1.2, 1.5)), ("out", (0, 7.2, 1.7))):
        for i, (f, u) in enumerate(F):
            f, u = g2b(f), g2b(u); r = f.cross(u); o.matrix_world = Matrix.Translation(p) @ Matrix((r, u, -f)).transposed().to_4x4()
            scn.render.filepath = f"{OUT}/cube_{nm}_{i}.png"; bpy.ops.render.render(write_still=True)
print("fini", what, time.time()-t)
