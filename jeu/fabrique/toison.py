"""Refait la fourrure de la tete et du cou a partir de la peau elle-meme : memes points, memes os. L'ancienne, trop grossiere, coupait a travers la nuque quand la tete bougeait. python toison.py donnees"""
import sys, json, numpy as np, bpy, meshoptimizer as mo, alleger
from mathutils import Vector
from mathutils.bvhtree import BVHTree
for nom in ("ours", "lapin", "canard", "cochon", "chat"):
    p = f"{sys.argv[1]}/{nom}.bin"; b = open(p, "rb").read(); n = int(np.frombuffer(b, '<i4', 1)[0]); h = json.loads(b[4:4+n].decode()); o0 = 4+n; data = b[o0:]; cols = (12, 12, 16, 4, 16, 16)
    def lire(q):
        o, nv, ni = h["pieces"][q]; r = []
        for c in cols: r.append(np.frombuffer(data, 'u1', nv*c, o).reshape(nv, c)); o += nv*c
        return r, np.frombuffer(data, '<i4', ni, o).reshape(-1, 3)
    C, t = lire("tete"); F, ft = lire("f_tete"); fl = lambda a, c: np.ascontiguousarray(a).view('<f4').reshape(-1, c).astype('f8'); v, no, c0 = fl(C[0], 3), fl(C[1], 3), fl(C[2], 4); os_ = np.ascontiguousarray(C[4]).view('<i4').reshape(-1, 4); pd = fl(C[5], 4); m = fl(C[3], 1)
    a = BVHTree.FromPolygons([tuple(x) for x in fl(F[0], 3)], [tuple(x) for x in ft.tolist()]); g = v[t].mean(1); ok = np.array([a.find_nearest(Vector(x), .009)[0] is not None for x in g]) & (c0[t, 3].min(1) > 8e-4); t2 = t[ok]
    at = np.c_[no, np.floor(m/16384.), alleger.pose(h, v, os_, pd)]; ix = np.ascontiguousarray(t2.ravel().astype('u4')); d = np.zeros_like(ix)
    k = mo.simplify_with_attributes(d, ix, np.ascontiguousarray(v, 'f4'), np.ascontiguousarray(at, 'f4'), np.array([.006]*3+[.2]+[1.]*12, 'f4'), target_index_count=0, target_error=.0010, options=4); u, inv = np.unique(d[:k], return_inverse=True); o = len(data); data += b''.join(np.ascontiguousarray(c[u]).tobytes() for c in C)+inv.astype('<i4').tobytes(); h["pieces"]["f_tete"] = [o, len(u), int(k)]
    j = json.dumps(h).encode(); j += b' '*(-len(j) % 4); open(p, "wb").write(np.array([len(j)], '<i4').tobytes()+j+data); print(nom, "avant", len(ft), "triangles, maintenant", k//3, "sur", len(t2))
