import bpy, os, json, struct, numpy as np
OUT = os.environ["OUT"]; bpy.ops.wm.open_mainfile(filepath=OUT+"/prebake.blend"); me = bpy.data.objects["villa"].data; me.calc_loop_triangles()
n = len(me.loops); T = len(me.loop_triangles)
uv = np.empty(n*2, 'f'); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
no = np.empty(n*3, 'f'); me.corner_normals.foreach_get("vector", no); no = no.reshape(-1, 3)
co = np.empty(len(me.vertices)*3, 'f'); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
lv = np.empty(n, 'i'); me.loops.foreach_get("vertex_index", lv); tl = np.empty(T*3, 'i'); me.loop_triangles.foreach_get("loops", tl); tl = tl.reshape(-1, 3)
tp = np.empty(T, 'i'); me.loop_triangles.foreach_get("polygon_index", tp); mi = np.empty(len(me.polygons), 'i'); me.polygons.foreach_get("material_index", mi)
names = [m.name for m in me.materials]; gl = np.array([m["gloss"] for m in me.materials], 'f'); tm = mi[tp]; ctr = co[lv[tl]].mean(1)
leaf = np.array([m == "leaf" for m in names])[tm]; g = gl[tm] > 0; outd = ctr[:, 1] > 5.05
hidden = ctr[:, 2] < -.15; hidden &= ~(np.array([m == "pooltile" for m in names])[tm])   # dessous des sols : jamais vus
hdr, blob = {}, b""
for k, sel in {"mat": ~g & ~leaf, "leaf": leaf, "gloss_in": g & ~outd, "gloss_out": g & outd}.items():
    L = tl[sel & ~hidden]; mt = tm[sel & ~hidden]; l = L.ravel()
    p = co[lv[l]]; key = np.concatenate([p, no[l].round(2), uv[l], np.repeat(gl[mt], 3)[:, None]], 1).astype('f4'); u, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.reshape(-1, 3)[:, [0, 2, 1]]
    pos = np.stack([u[:, 0], u[:, 2], -u[:, 1]], 1); nor = np.stack([u[:, 3], u[:, 5], -u[:, 4]], 1); t = np.stack([u[:, 6], 1-u[:, 7]], 1)
    hdr[k] = [len(blob), len(u), inv.size]
    for a in (pos.astype('<f4'), nor.astype('<f4'), t.astype('<f4'), u[:, 8].astype('<f4'), inv.astype('<i4')): blob += a.tobytes()
    print(k, len(u), "sommets", len(inv), "tris")
j = json.dumps(hdr).encode(); open(OUT+"/villa.bin", "wb").write(struct.pack("<i", len(j))+j+blob)
