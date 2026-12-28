"""Versions allegees de tous les maillages lourds, choisies toutes seules par le moteur selon la distance : personnages, engins, villa, quartier. python alleger.py donnees [noms...]
Ecrit <nom>.lod : entete JSON {maillage: [[erreur en metres, debut, nombre d'indices], ...]}, puis les indices. Les sommets restent ceux du maillage d'origine."""
import sys, json, numpy as np, meshoptimizer as mo
from concurrent.futures import ProcessPoolExecutor
import ctypes as C; from meshoptimizer import simplifier as _s
_u, _f, _z = C.POINTER(C.c_uint), C.POINTER(C.c_float), C.c_size_t   # la bibliotheque Python n'annonce pas les types de cette fonction
_s.lib.meshopt_simplifyWithAttributes.argtypes = [_u, _u, _z, _f, _z, _z, _f, _z, _f, _z, C.POINTER(C.c_ubyte), _z, C.c_float, C.c_uint, _f]; _s.lib.meshopt_simplifyWithAttributes.restype = _z
D = sys.argv[1]
def entete(b): n = int(np.frombuffer(b, '<i4', 1)[0]); return json.loads(b[4:4+n].decode()), 4+n
def niveaux(v, at, w, ix, errs):
    v = np.ascontiguousarray(v, 'f4'); at = np.ascontiguousarray(at, 'f4'); ix = np.ascontiguousarray(ix, 'u4').ravel(); r = []; der = len(ix)
    if len(ix) < 900: return r
    for e in errs:
        d = np.zeros_like(ix); n = mo.simplify_with_attributes(d, ix, v, at, np.array(w, 'f4'), target_index_count=0, target_error=e, options=4)
        if 0 < n < der*.80: r.append((e, d[:n].astype('<i4'))); der = n
    return r
def pose(h, v, os_, pd):   # la peau pliee : tete baissee, levee, tournee, penchee, membres flechis. Un triangle trop grand y couperait a travers le corps.
    out = []; B = [(o[0], o[1], np.array(o[2])) for o in h["os"]]
    for ax, a in ((0, .55), (0, -.45), (1, .8), (2, .4)):
        c, s = np.cos(a), np.sin(a); R = {0: [[1, 0, 0], [0, c, -s], [0, s, c]], 1: [[c, 0, s], [0, 1, 0], [-s, 0, c]], 2: [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[ax]; R = np.array(R); M = []
        for nom, pe, q in B:
            L = R if nom in ("tete", "dos", "avantG", "avantD", "tibiaG", "tibiaD", "mainG", "mainD", "piedG", "piedD") else np.eye(3); Rp, tp = M[pe] if pe >= 0 else (np.eye(3), np.zeros(3)); Rn = Rp@L; M.append((Rn, Rp@q+tp-Rn@q))
        p = np.zeros_like(v, 'f8')
        for k in range(4): RR = np.array([m[0] for m in M])[os_[:, k]]; TT = np.array([m[1] for m in M])[os_[:, k]]; p += pd[:, k:k+1]*(np.einsum('nij,nj->ni', RR, v)+TT)
        out.append(p)
    return np.hstack(out)
def un(nom):
    b = open(f"{D}/{nom}.bin", "rb").read(); h, o0 = entete(b); f4 = lambda o, n, c: np.frombuffer(b, '<f4', n*c, o0+o).reshape(n, c); H = {}; out = b''; av = ap = 0
    def poser(k, l, ix):
        nonlocal out, av, ap
        av += len(ix); ap += len(l[-1][1]) if l else len(ix); H[k] = []
        for e, i in l: H[k].append([e, len(out), len(i)]); out += i.tobytes()
    if "pieces" in h:
        for k, d in h["pieces"].items():
            o, nv, ni = d[0], d[1], d[2]; v = f4(o, nv, 3); n = f4(o+nv*12, nv, 3); m = f4(o+nv*40, nv, 1); ix = np.frombuffer(b, '<i4', ni, o0+o+nv*(44+32)); mt = np.floor(m/16384.)   # la matiere compte comme un relief : la frontiere entre deux tissus ne bouge pas
            os_ = np.frombuffer(b, '<i4', nv*4, o0+o+nv*44).reshape(nv, 4); pd = f4(o+nv*60, nv, 4)
            poser(k, niveaux(v, np.c_[n, mt, pose(h, v, os_, pd)], [.012]*3+[.2]+[.7]*12, ix, (.0012, .004, .011)), ix)
    elif "m" in h:
        for k, d in h["m"].items():
            o, nv, ni = d["o"], d["nv"], d["ni"]; v = f4(o, nv, 3); n = f4(o+nv*12, nv, 3); c = np.frombuffer(b, 'u1', nv*4, o0+o+nv*24).reshape(nv, 4)/255.; ix = np.frombuffer(b, '<i4', ni, o0+o+nv*44); poser(k, niveaux(v, np.c_[n, c], [.008]*3+[.03]*4, ix, (.0015, .006, .02)), ix)
    else:
        for k, d in h.items():
            if k.startswith("surf"): continue
            o, nv, ni = d["o"], d["nv"], d["ni"]
            if not nv: continue
            v = f4(o, nv, 3); n = f4(o+nv*12, nv, 3); uv = f4(o+nv*40, nv, 2); c = np.frombuffer(b, 'u1', nv*4, o0+o+nv*48).reshape(nv, 4)/255.; q = f4(o+nv*52, nv, 4); ix = np.frombuffer(b, '<i4', ni, o0+o+nv*68); l = np.frombuffer(q[:, 1:].astype('<f4').tobytes(), '<f2').reshape(nv, 6).astype('f4'); l = np.nan_to_num(l); lu = np.log2(np.maximum(l[:, :3], .002)); mt = np.floor(q[:, :1]/524288.)
            poser(k, niveaux(v, np.c_[n, c, lu, l[:, 3:], uv, mt], [.008]*3+[.03]*4+[.010]*3+[.006]*3+[.02]*2+[.3], ix, (.003, .012, .04)), ix)
    t = json.dumps(H).encode(); t += b' '*(-len(t) % 4); open(f"{D}/{nom}.lod", "wb").write(np.array([len(t)], '<i4').tobytes()+t+out); return f"{nom:10s} {av//3:7d} -> {ap//3:7d} triangles au loin, {len(out)/1e6:.1f} Mo"
if __name__ == "__main__":
    with ProcessPoolExecutor(4) as p: [print(x) for x in p.map(un, sys.argv[2:] or ["ours", "lapin", "canard", "cochon", "chat", "voiture", "moto", "villa", "quartier"])]
