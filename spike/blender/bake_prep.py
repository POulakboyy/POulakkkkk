import sys; sys.argv = ["villa", "none"]
from villa import *
import time
t = time.time()
import numpy as np
IMP = {"floor": 1.7, "stone": .9, "ceiling": .35, "beam": .5, "felt": 1.5, "feltblue": 1.5, "card": 2, "chip0": 1.5, "pooltile": .6, "marble": 1.3, "coping": .8, "trunk": .5, "leaf": .6, "dark": .5, "wall": .6, "wallback": .8, "wainscot": .9}
bpy.ops.object.select_all(action='DESELECT')
for o in STATIC:
    o.select_set(True)
    a = o.data.attributes.new("gloss", 'FLOAT', 'FACE'); a.data.foreach_set("value", [o.data.materials[0]["gloss"]]*len(o.data.polygons))
bpy.context.view_layer.objects.active = STATIC[0]; bpy.ops.object.join(); V = STATIC[0]; V.name = "villa"
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0, area_weight=0, correct_aspect=False, scale_to_bounds=False)
bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
me = V.data; n = len(me.loops); uv = np.empty(n*2, 'f'); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
mi = np.empty(len(me.polygons), 'i'); me.polygons.foreach_get("material_index", mi); lt = np.empty(len(me.polygons), 'i'); me.polygons.foreach_get("loop_total", lt)
w = np.array([IMP.get(m.name, 1.) for m in me.materials], 'f'); uv *= np.repeat(w[mi], lt)[:, None]
me.uv_layers.active.data.foreach_set("uv", uv.ravel())
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=.0007, shape_method='AABB'); bpy.ops.object.mode_set(mode='OBJECT')
print("uv", time.time()-t)
me.uv_layers.active.data.foreach_get("uv", uv.reshape(-1)); tri = uv
ar = 0
for p in me.polygons:
    q = tri[p.loop_start:p.loop_start+p.loop_total]; ar += abs(np.sum(q[:, 0]*np.roll(q[:, 1], -1)-np.roll(q[:, 0], -1)*q[:, 1]))/2
print("remplissage uv", ar, "max", uv.max(), "surface m2", sum(p.area for p in me.polygons))
# deux plans invisibles : lumiere recue vers le haut / vers le bas a 1,2 m (eclairage des persos)
for nm, flip in (("up", 0), ("down", 1)):
    g = D.meshes.new(nm); g.from_pydata([(-11, -5, 1.25), (11, -5, 1.25), (11, 17, 1.25), (-11, 17, 1.25)], [], [(0, 1, 2, 3) if not flip else (3, 2, 1, 0)])
    u = g.uv_layers.new()
    for l in g.loops: c = g.vertices[l.vertex_index].co; u.data[l.index].uv = ((c.x+11)/22, (c.y+5)/22)
    o = D.objects.new(nm, g); scn.collection.objects.link(o); g.materials.append(mat("grid"+nm, "#ffffff"))
    for k in ("camera", "diffuse", "glossy", "transmission", "volume_scatter", "shadow"): setattr(o, "visible_"+k, False)
bpy.ops.wm.save_as_mainfile(filepath=OUT+"/prebake.blend"); print("ok", time.time()-t)
