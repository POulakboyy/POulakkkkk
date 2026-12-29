"""Les ombres du soleil sur toute la carte. Le soleil se couche toujours au meme endroit : pour chaque point du sol on garde la hauteur a partir de laquelle il depasse ce qui le cache (R : tangente / 0,8) et la distance de ce qui le cache (G : racine de d / 300). bords : distance au bord de la route / 8, feuillage.
python ombre.py MONDE donnees   (apres monde.py)   ->  ombre_4096x4096.rgba, puis compresser.gd"""
import sys, json, struct, numpy as np, cv2, os
M, D = sys.argv[1:3]; z = np.load(M+"/reliefs.npz"); X0, X1, Z0, Z1 = z["cadre"]; N = 4096; P = (X1-X0)/N; rg = np.random.default_rng(2)
src = open(os.path.dirname(os.path.abspath(__file__))+"/loin.py").read(); src = "import json, struct, numpy as np\nD = %r\n" % D+src[src.index("def lire(f):"):src.index("def lumiere(f)")]; exec(src)
H = z["H"]; n = H.shape[0]; xs = ((np.arange(N)+.5)*P)/4.; mx, my = np.meshgrid(xs.astype('f4'), xs.astype('f4')); T = cv2.remap(H, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); O = T.copy(); px = lambda x, y: ((x-X0)/P, (y-Z0)/P)
def poser(V, I):   # hauteur la plus haute de chaque triangle, par points semes dessus
    A = V[I]; ai = np.linalg.norm(np.cross((A[:, 1]-A[:, 0])[:, [0, 2]].astype('f8')@np.array([[1, 0, 0], [0, 1, 0]]), (A[:, 2]-A[:, 0])[:, [0, 2]].astype('f8')@np.array([[1, 0, 0], [0, 1, 0]])), axis=1)/2; k = np.minimum(np.ceil(ai/(P*P)*5).astype(int)+2, 4000); t = np.repeat(np.arange(len(A)), k); a, b = rg.random(len(t)), rg.random(len(t)); f = a+b > 1; a[f], b[f] = 1-a[f], 1-b[f]; p = A[t, 0]+(A[t, 1]-A[t, 0])*a[:, None]+(A[t, 2]-A[t, 0])*b[:, None]; i, j = px(p[:, 0], p[:, 2]); np.maximum.at(O, (np.clip(j.astype(int), 0, N-1), np.clip(i.astype(int), 0, N-1)), p[:, 1])
Q = [(r["v"], r["i"]) for k, s, r in pieces("quartier.bin")]; [poser(v, i) for v, i in Q]; Vi = [(r["v"], r["i"]) for k, s, r in pieces("villa.bin")]; Lo = [(r["v"], r["i"]) for k, s, r in pieces("lot.bin")]
def maison(v): g = (np.abs(v[:, 0]) < 14) & (np.abs(v[:, 2]) < 16) & (v[:, 1] < 9); return g
for v, i in Vi:
    i = i[maison(v)[i].all(1)]
    if len(i):
        for s in np.r_[[[0, 0, 0]], z["sites"]]: poser(v+np.array((s[0], s[2], s[1]), 'f4'), i)
for v, i in Lo:
    for s in z["sites"]: poser(v+np.array((s[0], s[2], s[1]), 'f4'), i)
for x, y, zz, a, b, c, an in z["col"]:   # immeubles et maisons
    if b < 1.2: continue
    ca, sa = np.cos(an), np.sin(an); q = np.array([px(x+ca*u+sa*w, zz-sa*u+ca*w) for u, w in ((-a, -c), (a, -c), (a, c), (-a, c))]); m = np.zeros((N, N), 'u1') if False else None; x0, y0 = np.floor(q.min(0)).astype(int)-1; x1, y1 = np.ceil(q.max(0)).astype(int)+2; m = np.zeros((y1-y0, x1-x0), 'u1'); cv2.fillConvexPoly(m, np.round((q-(x0, y0)-.5)*16).astype('i4'), 1, cv2.LINE_8, 4); w = O[y0:y1, x0:x1]; w[m > 0] = np.maximum(w[m > 0], y+b)
trou = rg.random((N//2, N//2)).astype('f4'); trou = cv2.resize(cv2.GaussianBlur(trou, (0, 0), .7), (N, N), interpolation=cv2.INTER_CUBIC); trou = (trou-trou.mean())/trou.std()
B0 = O.copy(); LA = [.50, .52, .37, .28, .46, .27, .40, .72]; CY = [.62, .62, .60, .58, .64, .5, .76, .5]   # demi-largeur des couronnes, hauteur du milieu
for x, y, zz, h, g in z["arbres"]:
    g = int(g); r = h*LA[g]; i, j = px(x, zz); k = int(r/P)+2; x0, y0 = int(i)-k, int(j)-k
    if x0 < 0 or y0 < 0 or x0+2*k >= N or y0+2*k >= N: continue
    u = (np.arange(x0, x0+2*k)+.5-i)*P/r; w = (np.arange(y0, y0+2*k)+.5-j)*P/r; d = np.hypot(u[None], w[:, None])+trou[y0:y0+2*k, x0:x0+2*k]*.13; f = np.sqrt(np.clip(1-d*d, 0, 1)) if g != 5 else np.clip(1-d, 0, 1)*2-1; t = y+h*(CY[g]+(1-CY[g])*f) ; q = O[y0:y0+2*k, x0:x0+2*k]; b = d < 1; q[b] = np.maximum(q[b], t[b]); 
    q = O[int(j), int(i)]; O[int(j), int(i)] = max(q, y+h*.9)
di = np.array((-.985, .17)); di /= np.linalg.norm(di); R = np.zeros((N, N), 'f4'); G = np.zeros((N, N), 'f4'); s = 1.3; nb = 0; cv2.setNumThreads(4)
T0 = T+.25; AR = ((O > B0+.05)*255).astype('u1'); F = np.zeros((N, N), 'f4')
while s < 760:   # vers le soleil, a pas de plus en plus longs
    src_ = O if s < 330 else O2; A = np.array([[1, 0, di[0]*s/P], [0, 1, di[1]*s/P]], 'f4'); q = cv2.warpAffine(src_, A, (N, N), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_CONSTANT, borderValue=-500.); q -= T0; q /= s; b = q > R; R[b] = q[b]; G[b] = s; w_ = cv2.warpAffine(AR, A, (N, N), flags=cv2.INTER_NEAREST | cv2.WARP_INVERSE_MAP); F[b] = w_[b]/255.; s += max(.8, s*.028); nb += 1
    if s >= 330 and nb and 'O2' not in globals(): O2 = cv2.dilate(O, np.ones((5, 5)))
R = cv2.GaussianBlur(R, (0, 0), .7); F = cv2.GaussianBlur(F, (0, 0), 1.)
from scipy.spatial import cKDTree
z_ = np.load(M+"/routes.npz"); rp, rw = z_["p"], z_["w"]; ma = np.zeros((N, N), 'u1'); i_ = ((rp-(X0, Z0))/P).astype(int); ma[np.clip(i_[:, 1], 0, N-1), np.clip(i_[:, 0], 0, N-1)] = 1; ma = cv2.dilate(ma, np.ones((33, 33))); yy, xx = np.nonzero(ma); dd, ii = cKDTree(rp).query(np.c_[(xx+.5)*P+X0, (yy+.5)*P+Z0], workers=4); RO = np.full((N, N), 8., 'f4'); RO[yy, xx] = np.clip(dd-rw[ii], 0, 8)
o8 = lambda a: (np.clip(a, 0, 1)*255+.5).astype('u1'); zz = np.zeros((N, N), 'u1'); np.dstack([o8(R/.8), o8(np.sqrt(G/300)), zz, zz+255]).tofile(M+"/ombre_%dx%d.rgba" % (N, N)); np.dstack([o8(RO/8), o8(F), zz, zz+255]).tofile(M+"/bords_%dx%d.rgba" % (N, N)); print("ombres", nb, "pas ; a 13 degres %.0f %% du sol est a l'ombre" % (100*(R > .23).mean()))
v = 255-(R > .23)*170.; c = lambda x, y, r: v[int((y-Z0)/P)-r:int((y-Z0)/P)+r, int((x-X0)/P)-r:int((x-X0)/P)+r]; cv2.imwrite(M+"/ombre.jpg", np.hstack([c(-150, -780, 300), c(0, 30, 300), c(-140, 1290, 300)]))
