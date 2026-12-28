"""La vue depuis la villa : ville en contrebas calculee en 3D, ciel, lune et nuages composes ensuite. Sort ciel.exr (equirectangulaire complet)."""
import bpy, math, random, os, sys, numpy as np
from mathutils import Vector
OUT = os.environ["OUT"]; bpy.ops.wm.read_factory_settings(use_empty=True); D = bpy.data; s = bpy.context.scene; r = random.Random(5); W, H = int(sys.argv[1]), int(sys.argv[1])//2
def noeuds(nom): m = D.materials.new(nom); m.use_nodes = True; nt = m.node_tree; [nt.nodes.remove(n) for n in list(nt.nodes)]; return m, nt, nt.nodes.new, nt.links.new
def math2(N, L, op, a, b): n = N("ShaderNodeMath"); n.operation = op; [L(x, n.inputs[i]) if not isinstance(x, (int, float)) else setattr(n.inputs[i], "default_value", x) for i, x in enumerate((a, b)) if x is not None]; return n.outputs[0]
m, nt, N, L = noeuds("immeuble"); g = N("ShaderNodeNewGeometry"); p = N("ShaderNodeSeparateXYZ"); L(g.outputs["Position"], p.inputs[0]); oi = N("ShaderNodeObjectInfo"); no = N("ShaderNodeSeparateXYZ"); L(g.outputs["Normal"], no.inputs[0]); at = N("ShaderNodeAttribute"); at.attribute_name = "bat"; bt = N("ShaderNodeSeparateColor"); L(at.outputs[0], bt.inputs[0])
h = math2(N, L, 'ADD', p.outputs[0], p.outputs[1]); u = math2(N, L, 'DIVIDE', h, 2.6); v = math2(N, L, 'DIVIDE', p.outputs[2], 3.0); fu, fv = math2(N, L, 'FRACT', u, None), math2(N, L, 'FRACT', v, None); iu, iv = math2(N, L, 'FLOOR', u, None), math2(N, L, 'FLOOR', v, None)
c = N("ShaderNodeCombineXYZ"); L(iu, c.inputs[0]); L(iv, c.inputs[1]); L(bt.outputs[0], c.inputs[2]); wn = N("ShaderNodeTexWhiteNoise"); L(c.outputs[0], wn.inputs[0]); sc = N("ShaderNodeSeparateColor"); L(wn.outputs[1], sc.inputs[0])
cad = math2(N, L, 'MULTIPLY', math2(N, L, 'MULTIPLY', math2(N, L, 'GREATER_THAN', fu, .28), math2(N, L, 'LESS_THAN', fu, .74)), math2(N, L, 'MULTIPLY', math2(N, L, 'GREATER_THAN', fv, .32), math2(N, L, 'LESS_THAN', fv, .74)))
al = math2(N, L, 'LESS_THAN', wn.outputs[0], bt.outputs[1]); mur = math2(N, L, 'LESS_THAN', math2(N, L, 'ABSOLUTE', no.outputs[2], None), .5); f = math2(N, L, 'MULTIPLY', math2(N, L, 'MULTIPLY', cad, al), mur); f = math2(N, L, 'MULTIPLY', f, math2(N, L, 'ADD', .25, sc.outputs[1]))
cr = N("ShaderNodeValToRGB"); el = cr.color_ramp.elements; el[0].color = (1, .52, .2, 1); el[1].color = (.75, .85, 1, 1); el[1].position = 1; e2 = el.new(.6); e2.color = (1, .74, .42, 1); L(sc.outputs[2], cr.inputs[0])
em = N("ShaderNodeEmission"); L(cr.outputs[0], em.inputs[0]); L(math2(N, L, 'MULTIPLY', f, 3.2), em.inputs[1]); df = N("ShaderNodeBsdfDiffuse"); df.inputs[0].default_value = (.10, .10, .14, 1); ad = N("ShaderNodeAddShader"); L(em.outputs[0], ad.inputs[0]); L(df.outputs[0], ad.inputs[1])
def brume(N, L, sh, nt):   # voile de chaleur et de pollution lumineuse
    cd = N("ShaderNodeCameraData"); k = math2(N, L, 'SUBTRACT', 1., math2(N, L, 'EXPONENT', math2(N, L, 'DIVIDE', cd.outputs[2], -3000.), None)); hz = N("ShaderNodeEmission"); hz.inputs[0].default_value = (.30, .17, .16, 1); hz.inputs[1].default_value = .32; mx = N("ShaderNodeMixShader"); L(k, mx.inputs[0]); L(sh, mx.inputs[1]); L(hz.outputs[0], mx.inputs[2]); o = N("ShaderNodeOutputMaterial"); L(mx.outputs[0], o.inputs[0])
brume(N, L, ad.outputs[0], nt)
Z = -105.; vs, fs, col = [], [], []
def bloc(x, y, w, d, z0, z1, a, lit):
    k = len(vs); ca, sa = math.cos(a), math.sin(a); vs.extend([(x+ca*i*w/2-sa*j*d/2, y+sa*i*w/2+ca*j*d/2, z) for z in (z0, z1) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); fs.extend([(k, k+1, k+5, k+4), (k+1, k+2, k+6, k+5), (k+2, k+3, k+7, k+6), (k+3, k, k+4, k+7), (k+4, k+5, k+6, k+7)]); col.extend([(r.random(), lit, 0, 1)]*8)
pts = []
for gx in range(-70, 71):
    for gy in range(-70, 71):
        x, y = gx*62+r.uniform(-6, 6), gy*62+r.uniform(-6, 6); q = math.hypot(x, y)
        if q < 430+120*math.sin(math.atan2(y, x)*5) or q > 4300: continue
        dc = math.hypot(x+420, y-1500); dc2 = math.hypot(x-1500, y-1100); dc3 = math.hypot(x+2100, y-500); t = math.exp(-(dc/330)**2)+.5*math.exp(-(dc2/230)**2)+.4*math.exp(-(dc3/300)**2)
        for _ in range(3 if q < 1500 else 2):
            hh = r.uniform(6, 17)+(r.random() < .08)*r.uniform(8, 25)+t*r.uniform(30, 250)*(r.random()**.7); w, d = r.uniform(10, 26)+t*8, r.uniform(10, 26)+t*8; a = r.choice((0, .3, -.2, .7)); bx, by = x+r.uniform(-14, 14), y+r.uniform(-14, 14); bloc(bx, by, w, d, Z, Z+hh, a, r.choice((.02, .05, .09, .16))+t*.22)
            if hh > 70: bloc(bx, by, w*.7, d*.7, Z+hh, Z+hh*1.16, a, .3); pts.append((bx, by, Z+hh*1.2, 2.4, 2))
        for i in range(4): pts.append((x+31, y-31+i*17, Z+9, .55+q/2600, r.choice((0, 0, 0, 0, 0, 1)))); pts.append((x-31+i*17, y+31, Z+9, .55+q/2600, 0))
me = D.meshes.new("v"); me.from_pydata(vs, [], fs); ca = me.color_attributes.new("bat", 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set("color", np.array(col, 'f').ravel()); me.materials.append(m); s.collection.objects.link(D.objects.new("v", me))
for kk, (cc, e) in enumerate((((1, .5, .16), 9), ((.8, .9, 1), 8), ((1, .05, .03), 16))):
    q = [p for p in pts if p[4] == kk]; V, F = [], []
    for x, y, z, sz, _ in q: k = len(V); V += [(x-sz, y, z), (x, y-sz, z), (x+sz, y, z), (x, y+sz, z), (x, y, z+sz), (x, y, z-sz)]; F += [(k+a, k+b, k+c) for a, b, c in ((0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5))]
    m2, nt2, N, L = noeuds("p%d" % kk); em = N("ShaderNodeEmission"); em.inputs[0].default_value = (*cc, 1); em.inputs[1].default_value = e; brume(N, L, em.outputs[0], nt2); me = D.meshes.new("p"); me.from_pydata(V, [], F); me.materials.append(m2); s.collection.objects.link(D.objects.new("p", me))
m3, nt3, N, L = noeuds("sol"); g = N("ShaderNodeNewGeometry"); n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = .004; L(g.outputs["Position"], n.inputs[0]); cr = N("ShaderNodeValToRGB"); cr.color_ramp.elements[0].color = (.012, .013, .022, 1); cr.color_ramp.elements[1].color = (.055, .03, .018, 1); L(n.outputs[0], cr.inputs[0]); em = N("ShaderNodeEmission"); L(cr.outputs[0], em.inputs[0]); em.inputs[1].default_value = .8; brume(N, L, em.outputs[0], nt3)
bpy.ops.mesh.primitive_plane_add(size=60000, location=(0, 0, Z)); bpy.context.object.data.materials.append(m3)
# collines au loin
V, F = [], []; n = 720
for i in range(n): a = 2*math.pi*i/n; hh = 60+70*math.sin(a*3+1)*math.sin(a*2)+38*math.sin(a*7+2)+14*math.sin(a*19)+6*math.sin(a*47); V += [(6500*math.cos(a), 6500*math.sin(a), Z), (6500*math.cos(a), 6500*math.sin(a), Z+110+hh*2.2)]; F.append((2*i, 2*((i+1) % n), 2*((i+1) % n)+1, 2*i+1))
m4, nt4, N, L = noeuds("coll"); em = N("ShaderNodeEmission"); em.inputs[0].default_value = (.055, .045, .085, 1); em.inputs[1].default_value = .75; o = N("ShaderNodeOutputMaterial"); L(em.outputs[0], o.inputs[0]); me = D.meshes.new("c"); me.from_pydata(V, [], F); me.materials.append(m4); s.collection.objects.link(D.objects.new("c", me))
w = D.worlds.new("w"); s.world = w; w.use_nodes = True; b = w.node_tree.nodes.get("Background"); b.inputs[0].default_value = (0, 0, 0, 1)
c = D.cameras.new("c"); c.type = 'PANO'; o = D.objects.new("c", c); s.collection.objects.link(o); s.camera = o; o.rotation_euler = (math.pi/2, 0, math.pi/2); c.clip_end = 1e5
try: c.panorama_type = 'EQUIRECTANGULAR'
except Exception: c.cycles.panorama_type = 'EQUIRECTANGULAR'
s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = 24; s.cycles.max_bounces = 0; s.render.film_transparent = True; s.render.resolution_x, s.render.resolution_y = W, H; s.render.use_border = True; s.render.border_min_x, s.render.border_max_x, s.render.border_min_y, s.render.border_max_y = 0, 1, .32, .56; s.render.use_crop_to_border = False
s.render.image_settings.file_format = 'OPEN_EXR'; s.render.image_settings.color_mode = 'RGBA'; s.render.image_settings.color_depth = '16'; s.render.filepath = OUT+"/ville.exr"; bpy.ops.render.render(write_still=True)
im = D.images.load(OUT+"/ville.exr"); A = np.empty(W*H*4, 'f'); im.pixels.foreach_get(A); A = A.reshape(H, W, 4)[::-1]
q = np.random.default_rng(4); el = np.linspace(90, -90, H)[:, None]*np.ones((1, W)); az = 360*(1-(np.arange(W)[None]+.5)/W)*np.ones((H, 1))   # meme convention que l'environnement de Blender ; 90 = +y, vers la terrasse
mix = lambda a, b, t: np.array(a)*(1-t[..., None])+np.array(b)*t[..., None]
t = np.clip(el/70, 0, 1)**.5; S = mix((.095, .062, .115), (.0055, .010, .034), t); dd = np.abs((az-103+180) % 360-180); S += (np.exp(-np.clip(el, 0, 90)/7.)*(.35+.65*np.exp(-(dd/55)**2)))[..., None]*np.array((.30, .125, .075))
from PIL import Image
def bruit(sx, sy, seed):
    g = np.random.default_rng(seed); n = np.zeros((H, W))
    for o in range(6): k = g.normal(size=(sy*2**o, sx*2**o)); n += np.asarray(Image.fromarray(np.concatenate([k, k, k], 1).astype('f4')).resize((3*W, H), Image.BICUBIC))[:, W:2*W]*.55**o   # trois tours cote a cote : aucune couture
    return n
n = bruit(9, 22, 2); cl = np.clip(n*.55+.18-np.abs(el-19)/38, 0, 1)**1.3; ecl = np.exp(-((el-8)/16)**2)
lune = (62., 33.); dl = np.degrees(np.arccos(np.clip(np.sin(np.radians(el))*np.sin(np.radians(lune[1]))+np.cos(np.radians(el))*np.cos(np.radians(lune[1]))*np.cos(np.radians(az-lune[0])), -1, 1)))
S += cl[..., None]*(np.array((.05, .045, .075))+ecl[..., None]*np.array((.10, .045, .05))+np.exp(-dl/11)[..., None]*np.array((.24, .25, .30)))
st = np.zeros((H, W)); k = int(5200*(W/4096)**.3); ys = (np.arccos(q.uniform(0, 1, k))/np.pi*H).astype(int); xs = q.integers(0, W, k); st[ys, xs] = q.random(k)**7*2.2+.03; S += (st*np.clip((el-9)/22, 0, 1)*(1-cl)**2)[..., None]*np.array((.9, .95, 1.1))
S += (np.exp(-(dl/1.9)**1.1)*.22+np.exp(-dl/9)*.045)[..., None]*np.array((.8, .86, 1.)); R = .62; dis = np.clip((R-dl)/.05, 0, 1); mare = .82+.18*np.tanh(bruit(300, 150, 9)*1.5); S = S*(1-dis[..., None])+dis[..., None]*np.array((2.3, 2.2, 2.0))*mare[..., None]
C = A[..., :3]+S*(1-A[..., 3:]); C = np.concatenate([C, np.ones((H, W, 1))], 2)[::-1].astype('f'); im = D.images.new("ciel", W, H, float_buffer=True); im.pixels.foreach_set(C.ravel()); im.filepath_raw = OUT+"/ciel.exr"; im.file_format = 'OPEN_EXR'; im.save()
x = np.clip(C[::-1][int(H*.25):int(H*.62), :, :3]*2.2, 0, None); x = x/(1+x); Image.fromarray((np.clip(x, 0, 1)**(1/2.2)*255).astype('u1')).save(OUT+"/ciel_vue.jpg", quality=90)
