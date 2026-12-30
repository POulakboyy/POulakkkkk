"""Villa cuite -> fichiers du jeu. python export.py geo|tex|cube|ciel|sonde SORTIE"""
import sys, os, json, math, time, numpy as np
OUT, TEX = os.environ["OUT"], os.environ["TEX"]; quoi, DST = sys.argv[1], sys.argv[2]; os.makedirs(DST, exist_ok=True); t0 = time.time()
lum = lambda c: c@np.array([.2126, .7152, .0722], 'f4'); K = .6/math.sqrt(1.36)
def lire(p): return np.load(p).astype('f4') if os.path.exists(p) else None
if quoi in ("geo", "tex"):
    import bpy; bpy.ops.wm.open_mainfile(filepath=OUT+"/villa.blend"); D = bpy.data
    MOD = []   # modeles photographies : une couche par jeu de textures
    for m in D.objects["objets"].data.materials:
        if "couche" not in m and m.name.split(".")[0] not in [x[0] for x in MOD]:
            im = [n.image for n in m.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image]; g = lambda *k: next((i for i in im if any(x in i.name.lower() for x in k)), None); MOD.append((m.name.split(".")[0], g("diff", "basecolor"), g("rough"), g("nor")))
if quoi == "tex":
    from PIL import Image; from outils_src import SRC
    import glob
    def lin8(a): return (np.clip(a, 0, 1)*255+.5).astype('u1')
    def ecrire(nom, L, R): np.stack(L).tofile(f"{DST}/{nom}_{R}_{len(L)}.rgba")
    A, B = [], []; R = 512
    for k, (d, _, _) in SRC.items():
        f = lambda q: np.asarray(Image.open(glob.glob(f"{TEX}/{d}__*_{q}*.png")[0]).convert("RGB").resize((R, R), Image.LANCZOS)); a, n, r = f("diff"), f("nor"), f("arm"); A.append(np.dstack([a, np.full((R, R), 255, 'u1')])); B.append(np.dstack([n[..., 0], n[..., 1], r[..., 1], r[..., 0]]))
    A.append(np.full((R, R, 4), 255, 'u1')); B.append(np.dstack([np.full((R, R), 128, 'u1'), np.full((R, R), 128, 'u1'), np.full((R, R), 255, 'u1'), np.full((R, R), 255, 'u1')])); ecrire("mat_a", A, R); ecrire("mat_b", B, R)
    A, B = [], []; R = 1024
    def px(im): a = np.empty(im.size[0]*im.size[1]*4, 'f'); im.pixels.foreach_get(a); a = a.reshape(im.size[1], im.size[0], 4)[::-1]; return a if im.size[0] == R else np.asarray([np.asarray(Image.fromarray(a[..., i]).resize((R, R))) for i in range(4)]).transpose(1, 2, 0)
    for nm, d, r, n in MOD:
        a = px(d); b = px(n) if n else np.dstack([np.full((R, R), .5, 'f')]*2+[np.ones((R, R), 'f')]*2); q = px(r) if r else np.full((R, R, 4), .7, 'f'); me = q[..., 2] if r and "metal" in r.name.lower() else np.zeros((R, R), 'f'); A.append(lin8(a)); B.append(lin8(np.dstack([b[..., 0], b[..., 1], q[..., 1], me])))
        print(nm, a[..., 3].min(), me.mean())
    ecrire("mod_a", A, R); ecrire("mod_b", B, R)
if quoi == "geo":
    def lire_maillage(o, lm):
        me = o.data; me.calc_loop_triangles(); L = len(me.loops); T = len(me.loop_triangles); g = lambda c, a, n, t='f': (lambda b: (c.foreach_get(a, b), b)[1])(np.empty(n, t)); vi = g(me.loops, "vertex_index", L, 'i'); co = g(me.vertices, "co", len(me.vertices)*3).reshape(-1, 3)[vi]; no = g(me.corner_normals, "vector", L*3).reshape(-1, 3); uv = g(me.uv_layers["uv"].data, "uv", L*2).reshape(-1, 2); tri = g(me.loop_triangles, "loops", T*3, 'i').reshape(-1, 3); mt = g(me.loop_triangles, "material_index", T, 'i'); u2 = g(me.uv_layers["lm"].data, "uv", L*2).reshape(-1, 2) if lm else None
        return me, vi, co, no, uv, u2, tri, mt
    def percer(d, noms, lo, hi):   # retire d'un mur tout ce qui tombe dans la boite, en recoupant les faces : la porte d'entree, l'ouverture du garde-corps
        me, vi, co, no, uv, u2, tri, mt = d; ids = [i for i, m in enumerate(me.materials) if m.name.split(".")[0] in noms]; X = np.c_[co, no, uv, u2] if u2 is not None else np.c_[co, no, uv]; lo, hi = np.array(lo, 'f4'), np.array(hi, 'f4'); a, b = co[tri].min(1), co[tri].max(1); m = np.isin(mt, ids) & (b > lo).all(1) & (a < hi).all(1); neufs, mats = [], []
        for t, k in zip(tri[m], mt[m]):
            P = X[t]
            for ax in range(3):
                for sg, lim in ((-1, lo[ax]), (1, hi[ax])):
                    f = (P[:, ax]-lim)*sg; dehors, reste = [], []
                    for i in range(len(P)):
                        j = (i+1) % len(P); (dehors if f[i] > 0 else reste).append(P[i])
                        if (f[i] > 0) != (f[j] > 0): q = P[i]+(P[j]-P[i])*(f[i]/(f[i]-f[j])); dehors.append(q); reste.append(q)
                    if len(dehors) > 2: [(neufs.append([dehors[0], dehors[i], dehors[i+1]]), mats.append(k)) for i in range(1, len(dehors)-1)]
                    P = np.array(reste) if len(reste) > 2 else np.zeros((0, X.shape[1]))
                    if not len(P): break
                if not len(P): break
        print("perce", noms, m.sum(), "->", len(neufs)); n = np.array(neufs, 'f4').reshape(-1, X.shape[1]); L = len(vi); tri = np.concatenate([tri[~m], L+np.arange(len(n)).reshape(-1, 3)]); mt = np.concatenate([mt[~m], np.array(mats, 'i')]); vi = np.concatenate([vi, vi.max()+1+np.arange(len(n))]).astype('i'); X = np.concatenate([X, n]).astype('f4'); return me, vi, X[:, :3], X[:, 3:6], X[:, 6:8], X[:, 8:10] if u2 is not None else None, tri, mt
    def oter(d, garde):   # retire des objets entiers
        me, vi, co, no, uv, u2, tri, mt = d; c = co[tri].mean(1); N_ = np.array([m.name.split(".")[0] for m in me.materials])[mt]; m = garde(c, N_); print("retire", m.sum()); return me, vi, co, no, uv, u2, tri[~m], mt[~m]
    VILLA = os.environ.get("SCENE", "villa") == "villa"
    def tangentes(co, no, uv, tri):
        e1, e2 = co[tri[:, 1]]-co[tri[:, 0]], co[tri[:, 2]]-co[tri[:, 0]]; d1, d2 = uv[tri[:, 1]]-uv[tri[:, 0]], uv[tri[:, 2]]-uv[tri[:, 0]]; r = d1[:, 0]*d2[:, 1]-d2[:, 0]*d1[:, 1]; sg = np.sign(r); sg[sg == 0] = 1; t = (e1*d2[:, 1:2]-e2*d1[:, 1:2])*sg[:, None]; t /= np.maximum(np.linalg.norm(t, axis=1), 1e-12)[:, None]; T = np.zeros_like(co)
        for k in range(3): np.add.at(T, tri[:, k], t)
        S_ = np.zeros(len(co)); [np.add.at(S_, tri[:, k], sg) for k in range(3)]; T -= no*(T*no).sum(1)[:, None]; l = np.linalg.norm(T, axis=1); m = l < 1e-6; T[m] = np.cross(no[m], (.31, .87, .38)); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]; return np.c_[T, np.where(S_ < 0, -1, 1)].astype('f4')
    def attributs(me, mt, tri, L):
        mats = me.materials; mc = np.zeros(L, 'i'); [mc.__setitem__(tri[:, k], mt) for k in range(3)]; tab = np.zeros((len(mats), 8), 'f4'); kind = np.zeros(len(mats), 'i'); names = [m.name for m in MOD_]; 
        for i, m in enumerate(mats):
            if "couche" in m: c = m["couche"]; tab[i] = [*[min(1, x)**(1/2.2) for x in m["tint"]], min(1., m["emit"]/50.), 21 if c < 0 else c, min(1, m["rough"]), m["metal"], m["sat"]]
            else: kind[i] = 1; tab[i] = [1, 1, 1, 0, names.index(m.name.split('.')[0]), 1, 1, 1]
        return tab[mc], kind[mt]
    class N: pass
    MOD_ = [type("x", (), {"name": m[0]}) for m in MOD]; g2 = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1); bin_ = b''; H = {}
    def sortir(nom, sel_tri, tri, cols):
        global bin_
        t = tri[sel_tri]; u = np.unique(t); X = np.concatenate([np.round(c[u]*s).astype('i8') if s else c[u].view('i4').astype('i8') for c, s in cols], 1); _, first, inv = np.unique(X, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); mp = np.full(len(tri)*3+int(tri.max())+1, -1, 'i8'); mp[u] = inv; ix = mp[t][:, [0, 2, 1]].astype('<i4'); H[nom] = {"o": len(bin_), "nv": len(first), "ni": ix.size}; s = u[first]
        for c, _ in cols: bin_ += np.ascontiguousarray(c[s]).tobytes()
        bin_ += ix.tobytes(); print(nom, "sommets", len(first), "tris", len(ix))
    d = lire_maillage(D.objects["surfaces"], True)
    if VILLA: d = percer(d, ("brique", "lambrisx"), (-1.66, -5.1, -.01), (-.54, -4.9, 2.16)); d = percer(d, ("lambrisy", "metalnoir"), (10.9, 4.9, .02), (11.1, 16.94, 1.2))
    me, vi, co, no, uv, u2, tri, mt = d
    if not VILLA:   # la bordure interieure de la rue regarde la chaussee
        c = co[tri].mean(1); w = np.maximum(np.abs(c[:, 0])-48, 0), np.maximum(np.abs(c[:, 1]+38.5)-6, 0); e = np.hypot(*w)+np.minimum(np.maximum(np.abs(c[:, 0])-48, np.abs(c[:, 1]+38.5)-6), 0)-14; ext = np.stack([np.sign(c[:, 0])*w[0], np.sign(c[:, 1]+38.5)*w[1]], 1)
        m = (np.abs(e+3.5) < .1) & (c[:, 2] > -.1) & (c[:, 2] < .004) & (np.abs(no[tri[:, 0], 2]) < .1) & ((no[tri[:, 0], :2]*ext).sum(1) < 0); print("bordure retournee", m.sum()); no = no.copy(); no[np.unique(tri[m])] *= -1; tri = tri.copy(); tri[m] = tri[m][:, ::-1]
    at, kd = attributs(me, mt, tri, len(vi)); tg = tangentes(co, no, uv, tri); tg3 = np.c_[g2(tg[:, :3]), tg[:, 3]].astype('<f4')
    c8 = np.c_[at[:, :4]*255+.5].astype('u1'); k8 = np.c_[at[:, 4], at[:, 5:]*255+.5].astype('u1'); uv_ = uv*[1, -1]; u2_ = u2*[1, -1]+[0, 1]
    P = lambda *a: list(a); sortir("surf", np.ones(len(tri), bool), tri, P((g2(co).astype('<f4'), 2000), (g2(no).astype('<f4'), 200), (tg3, 50), (uv_.astype('<f4'), 4000), (u2_.astype('<f4'), 20000), (c8, 1), (k8, 1)))
    d = lire_maillage(D.objects["objets"], False)
    if VILLA: d = oter(d, lambda c, n: (n == "metalnoir") & (c[:, 0] > 10.85) & (c[:, 1] > 5.05) & (c[:, 1] < 16.9) & (c[:, 2] < 1.) | np.isin(n, ("tronc", "feuille", "pot", "planter_box_02", "potted_plant_02_leaves")) & (c[:, 0] > 7.2) & (c[:, 1] > 5.3) & (c[:, 1] < 11.2) | np.char.startswith(n, "outdoor_table_chair") & (np.hypot(c[:, 0]-7.8, c[:, 1]-11.4) < 1.8))
    else: d = oter(d, lambda c, n: n == "flaque")   # les flaques vivent dans le jeu : decor/ambiance.gd
    me, vi, co, no, uv, _, tri, mt = d; at, kd = attributs(me, mt, tri, len(vi)); tg = tangentes(co, no, uv, tri); tg3 = np.c_[g2(tg[:, :3]), tg[:, 3]].astype('<f4')
    E = [lire(OUT+f"/obj{i}.npy") for i in range(3)]; E = [E[0] if e is None else e for e in E]
    key = np.c_[vi, np.round(no*4).astype(int)]; _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel(); n = inv.max()+1; cnt = np.bincount(inv, minlength=n); mo = lambda a: np.stack([np.bincount(inv, a[:, k], n)/cnt for k in range(a.shape[1])], 1); E = [mo(e) for e in E]; nn = mo(no)
    ed = np.concatenate([inv[tri[:, [0, 1]]], inv[tri[:, [1, 2]]], inv[tri[:, [2, 0]]]]); ed = np.concatenate([ed, ed[:, ::-1]]); ok = (nn[ed[:, 0]]*nn[ed[:, 1]]).sum(1) > .75; ed = ed[ok]
    for it in range(4):   # les coins caches dans un autre objet prennent la lumiere de leurs voisins, et le bruit s'estompe
        noir = lum(E[0]) < 2e-4; w = np.where(noir[ed[:, 1]], 0, 1.); s = np.bincount(ed[:, 0], w, n); 
        for i in range(3): m = np.stack([np.bincount(ed[:, 0], w*E[i][ed[:, 1], k], n) for k in range(3)], 1)/np.maximum(s, 1e-9)[:, None]; a = np.where(noir, 1., .35 if it < 2 else 0.)*(s > 0); E[i] = E[i]*(1-a)[:, None]+m*a[:, None]
    l0 = np.maximum(lum(E[0]), 1e-4); gt, gb = [np.clip((lum(E[i])/l0-1)/K, -1.6, 1.6) for i in (1, 2)]; l1 = np.c_[E[0], gt][inv].astype('<f2'); l2 = np.c_[gb, gb*0][inv].astype('<f2'); c8 = np.c_[at[:, :4]*255+.5].astype('u1'); k8 = np.c_[at[:, 4], at[:, 5:]*255+.5].astype('u1'); uv_ = uv*[1, -1]; cols = P((g2(co).astype('<f4'), 1000), (g2(no).astype('<f4'), 12), (tg3, 2), (uv_.astype('<f4'), 500), (c8, 1), (k8, 1), (l1, 20), (l2, 5))
    if VILLA: sortir("obj_mat", kd == 0, tri, cols); sortir("obj_mod", kd == 1, tri, cols)
    else:   # le quartier en morceaux : la carte graphique n'en recoit que ce qui est devant la camera
        c = co[tri].mean(1); ce = np.clip(((c[:, 0]+90)/30).astype(int), 0, 5)*4+np.clip(((c[:, 1]+88)/27).astype(int), 0, 3)
        for z in np.unique(ce):
            for j, nm in ((0, "obj_mat"), (1, "obj_mod")):
                if ((ce == z) & (kd == j)).any(): sortir(f"{nm}{z}", (ce == z) & (kd == j), tri, cols)
    h = json.dumps(H).encode(); h += b' '*(-len(h) % 4); open(DST+"/villa.bin", "wb").write(np.array([len(h)], '<i4').tobytes()+h+bin_); J = json.load(open(OUT+"/villa.json")); json.dump(J, open(DST+"/villa.json", "w"))
if quoi == "geo":   # empaquete : matiere en 24 bits dans un flottant, lumiere en paires de demi-flottants (meme poids, lisible partout)
    r = open(DST+"/villa.bin", "rb").read(); n = np.frombuffer(r, '<i4', 1)[0]; h = json.loads(r[4:4+n]); out = b''; H2 = {}
    for k in h:
        nv, ni = h[k]["nv"], h[k]["ni"]; o = 4+n+h[k]["o"]; f = 12+12+16+8+(8 if k == "surf" else 0)+4; q = np.frombuffer(r, 'u1', nv*4, o+f*nv).reshape(-1, 4).astype('i8'); p = ((q[:, 0] << 19)+((q[:, 1]*127+127)//255 << 12)+((q[:, 2]*31+127)//255 << 7)+(q[:, 3]*127+127)//255).astype('<f4'); H2[k] = {"o": len(out), "nv": nv, "ni": ni}; e = o+(f+4)*nv; out += r[o:o+f*nv]
        if k == "surf": out += p.tobytes()
        else:
            a = np.frombuffer(r, '<f2', nv*4, e).reshape(-1, 4).astype('f4'); b = np.frombuffer(r, '<f2', nv*2, e+8*nv).reshape(-1, 2).astype('f4'); e += 12*nv; sur = lambda x: np.where(np.abs(x) < 1e-4, 1e-4, x)
            P2 = lambda x, y: np.stack([sur(x), sur(y)], 1).astype('<f2').copy().view('<f4')[:, 0]; out += np.stack([p, P2(a[:, 0], a[:, 1]), P2(a[:, 2], a[:, 3]), P2(b[:, 0], b[:, 0])], 1).astype('<f4').tobytes()
        out += r[e:e+4*ni]
    t = json.dumps(H2).encode(); t += b' '*(-len(t) % 4); open(DST+"/villa.bin", "wb").write(np.array([len(t)], '<i4').tobytes()+t+out)
if quoi == "lum":   # lumiere des surfaces : couleur HDR + direction, debruitee
    from scipy.ndimage import distance_transform_edt, median_filter; import oidn
    E = [lire(OUT+f"/surf{i}.npy") for i in range(3)]; ok = E[0][..., 3] > .5; A = [e[..., :3] if e is not None else E[0][..., :3] for e in E]; R = ok.shape[0]
    d, ix = distance_transform_edt(~ok, return_indices=True); A = [np.nan_to_num(a)[ix[0], ix[1]] for a in A]
    def debruite(a):
        dev = oidn.NewDevice(); oidn.CommitDevice(dev); f = oidn.NewFilter(dev, "RTLightmap"); a = np.ascontiguousarray(a, 'f4'); r = np.zeros_like(a); oidn.SetSharedFilterImage(f, "color", a, oidn.FORMAT_FLOAT3, R, R); oidn.SetSharedFilterImage(f, "output", r, oidn.FORMAT_FLOAT3, R, R); oidn.CommitFilter(f); oidn.ExecuteFilter(f); return r
    A = [debruite(a) for a in A]; l0 = np.maximum(lum(A[0]), 1e-4); g = [np.clip((lum(a)/l0-1)/K, -1.6, 1.6) for a in A[1:]]; np.dstack([A[0], np.ones((R, R), 'f4')]).astype('<f2').tofile(f"{DST}/lum_{R}.rgbah"); (np.dstack([g[0]/3.2+.5, g[1]/3.2+.5, g[0]*0, g[0]*0+1])*255+.5).astype('u1').tofile(f"{DST}/dir_{R}.rgba"); print("lum", np.percentile(l0[ok], [5, 50, 95, 99.9]))
if quoi == "sonde":
    a = lire(OUT+"/sonde.npy").reshape(4, 45, 45, 3, 2, -1, 3).mean(5); 
    a = a[:, ::-1]   # y Blender -> -z Godot
    ax = [a[..., 0, :, :], a[..., 2, :, :], a[..., 1, ::-1, :]]; L0 = sum(x[..., 0, :]+x[..., 1, :] for x in ax)/6; L1 = [(x[..., 0, :]-x[..., 1, :])/2 for x in ax]; noir = lum(L0) < 1.5e-3
    from scipy.ndimage import distance_transform_edt
    _, ix = distance_transform_edt(noir, return_indices=True, sampling=(1.5, 1, 1)); L0 = L0[tuple(ix)]; L1 = [x[tuple(ix)] for x in L1]
    for c in range(3): np.stack([L0[..., c]]+[x[..., c] for x in L1], -1).astype('<f2').tofile(f"{DST}/sonde{c}.rgbah")
    print("sondes", noir.mean(), np.percentile(lum(L0), [5, 50, 95]))
if quoi in ("cube", "ciel"):
    import bpy
    def exr(p): im = bpy.data.images.load(p); w, h = im.size; a = np.empty(w*h*4, 'f'); im.pixels.foreach_get(a); bpy.data.images.remove(im) if 0 else None; return a.reshape(h, w, 4)[::-1, :, :3]
if quoi == "cube":
    F = [((1, 0, 0), (0, 0, -1)), ((-1, 0, 0), (0, 0, 1)), ((0, 1, 0), (1, 0, 0)), ((0, -1, 0), (1, 0, 0)), ((0, 0, 1), (1, 0, 0)), ((0, 0, -1), (-1, 0, 0))]   # axe, droite de l'image
    BAS_ = [(0, -1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1), (0, -1, 0), (0, -1, 0)]
    def dirs(R): u = (np.arange(R)+.5)/R*2-1; X, Y = np.meshgrid(u, u); return np.stack([np.array(f, 'f4')+X[..., None]*np.array(r, 'f4')+Y[..., None]*np.array(b, 'f4') for (f, r), b in zip(F, BAS_)])
    def lire_cube(C, d):   # direction -> texel (bilineaire simple)
        a = np.abs(d); ax = a.argmax(-1); s = np.take_along_axis(d, ax[..., None], -1)[..., 0]; f = ax*2+(s < 0); m = np.abs(s); R = C.shape[1]; r = np.array([x[1] for x in F], 'f4')[f]; b = np.array(BAS_, 'f4')[f]; x = np.clip((((d*r).sum(-1)/m+1)*R/2-.5), 0, R-1.001); y = np.clip((((d*b).sum(-1)/m+1)*R/2-.5), 0, R-1.001); i, j = x.astype(int), y.astype(int); u, v = (x-i)[..., None], (y-j)[..., None]; return (C[f, j, i]*(1-u)+C[f, j, i+1]*u)*(1-v)+(C[f, j+1, i]*(1-u)+C[f, j+1, i+1]*u)*v
    for nm in [x for x in ("salon", "bar", "dehors", "rue") if os.path.exists(f"{OUT}/cube_{x}_0.exr")]:
        C = np.stack([exr(f"{OUT}/cube_{nm}_{i}.exr") for i in range(6)]); C = np.minimum(C, 40.)
        # les rendus sont faits droite = f x haut : on remet chaque face dans la convention du cube
        up = [(0, 1, 0), (0, 1, 0), (0, 0, -1), (0, 0, 1), (0, 1, 0), (0, 1, 0)]; G = []
        for i in range(6): f = np.array(F[i][0]); r = np.cross(f, up[i]); G.append(C[i] if np.dot(r, F[i][1]) > 0 else C[i][:, ::-1])
        C = np.stack(G); niv = [C]; pyr = [C]
        while pyr[-1].shape[1] > 1: q = pyr[-1]; R = q.shape[1]//2; pyr.append(q.reshape(6, R, 2, R, 2, 3).mean((2, 4)))
        for l in range(1, 9):
            R = 256 >> l; ro = min(1., l/6); al = ro*ro; n = dirs(R); n /= np.linalg.norm(n, axis=-1, keepdims=True); up_ = np.where(np.abs(n[..., 1:2]) < .9, [[0, 1, 0]], [[1, 0, 0]]); t = np.cross(up_, n); t /= np.linalg.norm(t, axis=-1, keepdims=True); b = np.cross(n, t); so = 0; w = 0; M = 96; S_ = pyr[min(max(l-1, 0), 4)]
            for k in range(M): u1 = (k+.5)/M; u2 = (k*.61803399) % 1; ct = math.sqrt((1-u1)/(1+(al*al-1)*u1)); st = math.sqrt(1-ct*ct); h = n*ct+(t*math.cos(2*math.pi*u2)+b*math.sin(2*math.pi*u2))*st; L = 2*ct*h-n; nl = 2*ct*ct-1; 
            # deuxieme passe pour vectoriser proprement
            for k in range(M):
                u1 = (k+.5)/M; u2 = (k*.61803399) % 1; ct = math.sqrt((1-u1)/(1+(al*al-1)*u1)); st = math.sqrt(1-ct*ct); nl = 2*ct*ct-1
                if nl <= 0: continue
                h = n*ct+(t*math.cos(2*math.pi*u2)+b*math.sin(2*math.pi*u2))*st; so = so+lire_cube(S_, 2*ct*h-n)*nl; w += nl
            niv.append(so/w)
        np.concatenate([np.concatenate([np.concatenate([x[f].astype('<f2'), np.ones(x[f].shape[:2]+(1,), '<f2')], 2).astype('<f2').ravel() for x in niv]) for f in range(6)]).tofile(f"{DST}/cube_{nm}_256.rgbah"); print(nm, time.time()-t0)
if quoi == "ciel":
    from PIL import Image
    a = exr(OUT+"/ciel.exr"); H_, W = a.shape[:2]; y0, y1 = int(H_*(90-14)/180), int(H_*(90+37)/180); h = (y1-y0)//4*4; b = a[y0:y0+h]; b = np.minimum(b, 12.); np.dstack([b, np.ones(b.shape[:2], 'f4')]).astype('<f2').tofile(f"{DST}/ville_{W}x{h}.rgbah"); k = W//2048; c = a.reshape(H_//k, k, 2048, k, 3).mean((1, 3)); np.dstack([c, np.ones(c.shape[:2], 'f4')]).astype('<f2').tofile(f"{DST}/ciel_2048x1024.rgbah"); json.dump({"haut": 90-y0/H_*180, "bas": 90-(y0+h)/H_*180, "w": W, "h": h}, open(DST+"/ciel.json", "w")); print("ciel", W, h, a.max())
print(quoi, "ok", round(time.time()-t0, 1), "s")
