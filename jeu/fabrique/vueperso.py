import bpy, sys, numpy as np, math
from mathutils import Vector
d, out, W, H, spp, vue = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]), sys.argv[6]
bpy.ops.wm.read_factory_settings(use_empty=True); D = bpy.data; s = bpy.context.scene
lin = lambda h: [((int(h[i:i+2], 16)/255+.055)/1.055)**2.4 for i in (0, 2, 4)]
B = {"ours": ("6e4a30", "b98a5e", "3a2618"), "chat": ("c67a3a", "efe2cf", "7a3f1c"), "lapin": ("a89a8c", "f2ece2", "6b5d52"), "cochon": ("e3a296", "8a5a50", "c98"*2), "canard": ("f3efe4", "e8dcc0", "c9b")}
F = {"poil": "888888", "peau": "d99a92", "truffe": "2a1c1a", "blanc": "f2efe8", "iris": "7a4a20", "pupille": "0a0a0a", "bouche": "5a1c1c", "langue": "c8646a", "dent": "f0e9da", "corne": "f09a2a", "haut": "2f5d8c", "haut2": "e9dfc8", "bord": "23344a", "bas": "33425e", "bas2": "6b7c98", "metal": "c9a24a", "chaus": "e9e4d8", "semelle": "f6f3ea", "lacet": "ffffff", "chap": "9c2f2a", "chap2": "f0e6d0", "monture": "1c1a1a", "verre": "1a2026", "or": "e0aa3a", "mousta": "2a1a12", "noir": "101010"}
SL = ["poil", "poil2", "poil3", "peau", "truffe", "blanc", "iris", "pupille", "bouche", "langue", "dent", "corne", "haut", "haut2", "bord", "bas", "bas2", "metal", "chaus", "semelle", "lacet", "chap", "chap2", "monture", "verre", "or", "mousta", "noir"]
m = D.materials.new("m"); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "c"; nt.links.new(at.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .6
ENS = [("ours", ["h_hoodie", "b_jean", "chaussures", "c_casquette", "a_chaine"], "5b6b3a"), ("chat", ["h_veste", "b_jean", "chaussures", "l_rondes"], "7a2330"), ("lapin", ["h_chemise", "avantbras", "b_short", "mollets", "chaussures", "m_guidon"], "2c7a86"), ("cochon", ["h_tshirt", "avantbras", "b_short", "mollets", "chaussures", "c_feutre", "l_soleil"], "e3a23c"), ("canard", ["h_chemise", "avantbras", "b_short", "mollets", "pieds", "c_bonnet"], "c8443a")]
import os
ys = [0]; x = 0; ez = {}
for i, (e, pc, col) in enumerate(ENS):
    if not os.path.exists(f"{d}/{e}.npz"): continue
    z = np.load(f"{d}/{e}.npz"); pal = {**F, "poil": B[e][0], "poil2": B[e][1], "poil3": (B[e][2]*2)[:6], "haut": col}
    if e == "cochon": pal["truffe"] = "d98a80"
    if e == "canard": pal["truffe"] = "f09a2a"; pal["corne"] = "d9791a"
    if e in ("chat", "lapin"): pal["truffe"] = "c9807a"
    A = np.array([lin(pal[k]) for k in SL]); X = {"ligne": (i-2)*1.02}.get(vue, (i-2)*.86)
    for p in ["tete", "yeux", "mains", "queue"]+pc:
        v, t, o = z[p+"/v"], z[p+"/t"], z[p+"/o"][:, None]; mm = z[p+"/m"][:, None]; c = (A[z[p+"/a"]]*(1-mm)+A[z[p+"/b"]]*mm)*(.35+.65*o)
        if p == 'yeux':
            import struct, json
            h = open(f'{d}/{e}.bin','rb').read(); n0 = struct.unpack('<i', h[:4])[0]; J = json.loads(h[4:4+n0]); q = np.array(J['regard']['G']); nn = z['yeux/n']; dd = np.where((v[:, 0] > 0)[:, None], q, q*[-1, 1, 1]); an = (nn*dd).sum(1); c = np.where((an > .93)[:, None], .003, np.where((an > .68)[:, None], np.array(lin({'chat': '7f9a2e', 'canard': '3b2a1c'}.get(e, '6a3c1a'))), c))
        me = D.meshes.new(p); me.from_pydata([(float(-a[0]), float(-a[2]), float(a[1])) if 0 else (float(a[0]), float(-a[2]), float(a[1])) for a in v], [], t.tolist()); me.shade_smooth(); me.normals_split_custom_set_from_vertices([(float(a[0]), float(-a[2]), float(a[1])) for a in z[p+"/n"]]); ca = me.color_attributes.new("c", 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set("color", np.c_[c, np.ones(len(c))].astype('f').ravel())
        me.materials.append(m); ob = D.objects.new(p, me); s.collection.objects.link(ob); ob.location = (X, 0, 0); ob.rotation_euler = (0, 0, {"ligne": .0, "dos": math.pi*.8, "profil": 1.1}.get(vue, 0.))
bpy.ops.mesh.primitive_plane_add(size=60); g = bpy.context.object; mg = D.materials.new("g"); mg.use_nodes = True; mg.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.12, .11, .11, 1); g.data.materials.append(mg)
def L(p, e, c, sz):
    l = D.lights.new("l", 'AREA'); l.energy = e; l.color = c; l.size = sz; o = D.objects.new("l", l); o.location = p; o.rotation_euler = (Vector((0, 0, 1))-Vector(p)).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(o)
L((-3, -4, 4), 330, (1, .86, .7), 2); L((4, -2, 2.4), 90, (.7, .8, 1), 2); L((2, 4, 3.4), 300, (1, .7, .45), 1.5)
w = D.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.05, .055, .07, 1)
c = D.cameras.new("c"); o = D.objects.new("c", c); s.collection.objects.link(o); s.camera = o; c.lens = 50
P, T = {"ligne": ((0, -7.2, 1.3), (0, 0, .88)), "dos": ((0, -7.2, 1.5), (0, 0, .88)), "profil": ((0, -7.2, 1.3), (0, 0, .88)), "tetes": ((0, -5.4, 1.45), (0, 0, 1.38))}[vue]; o.location = P; o.rotation_euler = (Vector(T)-Vector(P)).to_track_quat('-Z', 'Y').to_euler()
if vue == "tetes": c.lens = 42
s.render.engine = 'CYCLES'; s.cycles.samples = spp; s.cycles.use_denoising = True; s.render.resolution_x, s.render.resolution_y = W, H; s.view_settings.view_transform = 'AgX'; s.render.image_settings.file_format = 'JPEG'; s.render.filepath = out; bpy.ops.render.render(write_still=True)
