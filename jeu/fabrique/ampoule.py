"""Ampoule de guirlande pour l'ecran de chargement, allumee et eteinte. python ampoule.py DOSSIER"""
import bpy, sys, math
from mathutils import Vector
D = bpy.data; bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; W, H = 288, 400
def tour(nom, prof, mat, n=64):
    v, f = [], []; k = len(prof)
    for r, z in prof: v += [(r*math.cos(math.tau*i/n), r*math.sin(math.tau*i/n), z) for i in range(n)]
    for j in range(k-1): f += [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for i in range(n)]
    m = D.meshes.new(nom); m.from_pydata(v, [], f); m.shade_smooth(); m.materials.append(mat); o = D.objects.new(nom, m); s.collection.objects.link(o); return o
def mat(nom, **k):
    m = D.materials.new(nom); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    for a, v in k.items(): b.inputs[a.replace("_", " ")].default_value = v
    return m
verre = mat("verre", Base_Color=(1, .93, .8, 1), Roughness=.0, IOR=1.45, Transmission_Weight=1.); noir = mat("noir", Base_Color=(.012, .011, .01, 1), Roughness=.42); lait = mat("laiton", Base_Color=(.7, .45, .18, 1), Metallic=1., Roughness=.25); fil = mat("fil", Base_Color=(.2, .15, .1, 1), Metallic=1., Roughness=.3)
ext = [(.105, -.30), (.108, -.34), (.13, -.40), (.175, -.48), (.215, -.57), (.228, -.65), (.215, -.73), (.175, -.80), (.11, -.85), (.045, -.868), (.0005, -.87)]
def lisse(p, n=8):
    r = []
    for i in range(len(p)-1):
        a, b, c, d = p[max(i-1, 0)], p[i], p[i+1], p[min(i+2, len(p)-1)]
        for j in range(n): t = j/n; r.append(tuple(max(.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t**3), .0005 if q == 0 else -9) for q in (0, 1)))
    return r+[p[-1]]
tour("verre", lisse(ext), verre); tour("dedans", [(max(r-.006, .0004), z+(.006 if z < -.8 else 0)) for r, z in lisse(ext)][::-1], verre)
tour("douille", [(.0005, .02), (.055, .02), (.072, .01), (.078, -.02), (.080, -.10), (.118, -.13), (.124, -.15), (.124, -.27), (.118, -.285), (.10, -.285), (.10, -.2)], noir); tour("culot", [(.098, -.2), (.106, -.29), (.106, -.315), (.098, -.33)], lait)
c = D.curves.new("f", 'CURVE'); c.dimensions = '3D'; c.bevel_depth = .0042; sp = c.splines.new('POLY'); pts = []
for i in range(8): a = i/8*math.tau; pts += [(.045*math.cos(a), .045*math.sin(a), -.44), (.082*math.cos(a+.39), .082*math.sin(a+.39), -.69)]
sp.points.add(len(pts)-1)
for p, q in zip(sp.points, pts): p.co = (*q, 1)
o = D.objects.new("f", c); s.collection.objects.link(o); c.materials.append(fil); tour("tige", [(.012, -.3), (.012, -.5), (.02, -.52), (.0005, -.53)], verre)
s.world = D.worlds.new("w"); s.world.use_nodes = True; s.world.node_tree.nodes["Background"].inputs[0].default_value = (.030, .022, .035, 1); s.world.node_tree.nodes["Background"].inputs[1].default_value = 1.
def L(p, e, col, sz): l = D.lights.new("l", 'AREA'); l.energy = e; l.color = col; l.size = sz; q = D.objects.new("l", l); q.location = p; q.rotation_euler = (Vector((0, 0, -.5))-Vector(p)).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(q)
L((-1.5, -1.2, .4), 14, (1, .75, .5), .5); L((1.6, -.6, -.4), 9, (.6, .65, 1), .4)
cam = D.cameras.new("c"); cam.type = 'ORTHO'; cam.ortho_scale = 1.08; oc = D.objects.new("c", cam); oc.location = (0, -4, -.48); oc.rotation_euler = (math.pi/2, 0, 0); s.collection.objects.link(oc); s.camera = oc
s.render.engine = 'CYCLES'; s.cycles.samples = 160; s.cycles.use_denoising = True; s.render.film_transparent = True; s.cycles.film_transparent_glass = True; s.cycles.film_transparent_roughness = .1; s.render.resolution_x, s.render.resolution_y = W, H; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; s.view_settings.view_transform = 'AgX'; s.render.filepath = sys.argv[1]+"/ampoule_off.png"; bpy.ops.render.render(write_still=True)
b = fil.node_tree.nodes["Principled BSDF"]; b.inputs["Emission Color"].default_value = (1, .50, .14, 1); b.inputs["Emission Strength"].default_value = 260; s.render.filepath = sys.argv[1]+"/ampoule_on.png"; bpy.ops.render.render(write_still=True)
# halo : ajoute autour de l'ampoule allumee
import numpy as np
from PIL import Image, ImageFilter
a = np.asarray(Image.open(sys.argv[1]+"/ampoule_on.png").convert("RGBA"))/255.; y, x = np.mgrid[0:H, 0:W]; r = np.hypot((x-W/2)/(W/2), (y-H*.63)/(W/2)); g = np.clip(1-r, 0, 1)**2.2; ga = g*.62; al = a[..., 3]; A = al+ga*(1-al); C = (a[..., :3]*al[..., None]+np.array([1., .60, .22])*(ga*(1-al))[..., None])/np.maximum(A, 1e-4)[..., None]; C = 1-(1-C)*(1-np.array([1., .55, .2])*(g*.35)[..., None]); Image.fromarray((np.dstack([C, A]).clip(0, 1)*255).astype('u1')).save(sys.argv[1]+"/ampoule_on.png")
