"""Retire de la lumiere cuite les ombres des jetons et cartes qui etaient figes sur les tapis (ils sont maintenant vrais). python tapis.py SOURCES VILLA.bin
Relit lum_2048.rgbah et dir_2048.rgba, ecrit tapis/ avec les versions propres."""
import sys, os, json, numpy as np
from scipy.ndimage import grey_closing, gaussian_filter, binary_erosion
SRC, BIN = sys.argv[1:3]; d = open(BIN, 'rb').read(); n = int.from_bytes(d[:4], 'little'); h = json.loads(d[4:4+n]); s = h['surf']; o = 4+n+int(s['o']); nv, ni = int(s['nv']), int(s['ni'])
P = np.frombuffer(d, 'f4', nv*3, o).reshape(-1, 3); U = np.frombuffer(d, 'f4', nv*2, o+nv*(12+12+16+8)).reshape(-1, 2); I = np.frombuffer(d, 'i4', ni, o+nv*(12+12+16+8+8+4+4)).reshape(-1, 3); R = 2048
L = np.fromfile(SRC+'/lum_2048.rgbah', 'f2').reshape(R, R, 4).astype('f4'); D = np.fromfile(SRC+'/dir_2048.rgba', 'u1').reshape(R, R, 4).astype('f4')
for (cx, cz, a, b, y) in ((1., 1.7, 1.3, .7, .764), (5.3, 3.1, 1.05, .905, .864)):
    p = P[I]; k = (np.abs(p[..., 1]-y) < .003).all(1) & ((((p[..., 0]-cx)/(a+.05))**2+((p[..., 2]-cz)/(b+.05))**2) < 1).all(1); m = np.zeros((R, R), bool); T = U[I[k]]*R; print(k.sum(), 'triangles')
    for t in T:
        x0, y0 = np.floor(t.min(0)).astype(int); x1, y1 = np.ceil(t.max(0)).astype(int); X, Y = np.meshgrid(np.arange(x0, x1+1)+.5, np.arange(y0, y1+1)+.5); e = (t[1, 0]-t[0, 0])*(t[2, 1]-t[0, 1])-(t[1, 1]-t[0, 1])*(t[2, 0]-t[0, 0])
        if abs(e) < 1e-9: continue
        u = ((X-t[0, 0])*(t[2, 1]-t[0, 1])-(Y-t[0, 1])*(t[2, 0]-t[0, 0]))/e; v = ((t[1, 0]-t[0, 0])*(Y-t[0, 1])-(t[1, 1]-t[0, 1])*(X-t[0, 0]))/e; ok = (u > -.01) & (v > -.01) & (u+v < 1.01); m[np.clip(Y[ok].astype(int), 0, R-1), np.clip(X[ok].astype(int), 0, R-1)] = True
    ys, xs = np.where(m); y0, y1, x0, x1 = ys.min(), ys.max()+1, xs.min(), xs.max()+1; M = m[y0:y1, x0:x1]; px = (x1-x0)/(2*a); C = L[y0:y1, x0:x1, :3].copy(); g = C.mean(2); g[~M] = 0; print('zone', C.shape, 'texels par metre', px); r = int(.13*px)|1; W = grey_closing(g, (r, r)); W = np.where(M, W, 0)
    w = lambda q, z: gaussian_filter(np.where(M, q, 0), z)/np.maximum(gaussian_filter(M.astype('f4'), z), 1e-4)
    ombre = M & (g < W*.93); bon = M & ~ombre & binary_erosion(M, iterations=1)
    f = lambda q, z: gaussian_filter(np.where(bon, q, 0), z)/np.maximum(gaussian_filter(bon.astype('f4'), z), 1e-5)
    for c in range(3): C[..., c] = np.where(M, f(L[y0:y1, x0:x1, c], .05*px), C[..., c])
    L[y0:y1, x0:x1, :3] = C; E = D[y0:y1, x0:x1]
    for c in range(4): E[..., c] = np.where(M, f(E[..., c].copy(), .05*px), E[..., c])
    D[y0:y1, x0:x1] = E; print('ombres retirees', ombre.sum()/M.sum())
os.makedirs(SRC+'/tapis', exist_ok=True); L.astype('f2').tofile(SRC+'/tapis/lum_2048.rgbah'); np.clip(D+.5, 0, 255).astype('u1').tofile(SRC+'/tapis/dir_2048.rgba')
