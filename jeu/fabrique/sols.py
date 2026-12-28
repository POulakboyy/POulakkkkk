"""Trois sols dessines par le calcul : herbe, asphalte, gravier. Ajoutes a la suite des matieres. python sols.py DOSSIER (celui de nettete.py)"""
import sys, glob, numpy as np, cv2, os
R = 1024; D = sys.argv[1]; rg = np.random.default_rng(5)
def bruit(f, g=2.):   # bruit periodique, octave par octave
    s = np.fft.fft2(rg.standard_normal((R, R))); k = np.fft.fftfreq(R)*R; q = np.hypot(*np.meshgrid(k, k)); s *= np.exp(-(q/f)**2)*(q > 0)/np.maximum(q, 1)**(g/2); a = np.fft.ifft2(s).real; return (a-a.mean())/a.std()
def normale(h, f): x = (np.roll(h, -1, 1)-np.roll(h, 1, 1))*f; y = (np.roll(h, -1, 0)-np.roll(h, 1, 0))*f; l = np.sqrt(x*x+y*y+1); return -x/l*.5+.5, y/l*.5+.5
def pose(img, h, p, q, c, e, z):   # un brin, reporte de l'autre cote du bord
    for dx in (-R, 0, R):
        for dy in (-R, 0, R):
            a = (int((p[0]+dx)*8), int((p[1]+dy)*8)); b = (int((q[0]+dx)*8), int((q[1]+dy)*8))
            if max(a[0], b[0]) < -80 or min(a[0], b[0]) > R*8+80 or max(a[1], b[1]) < -80 or min(a[1], b[1]) > R*8+80: continue
            cv2.line(img, a, b, c, e, cv2.LINE_AA, 3); cv2.line(h, a, b, z, e, cv2.LINE_AA, 3)
def herbe():
    m = bruit(6); img = np.zeros((R, R, 3), 'f4'); img[:] = (.17, .19, .10); h = np.zeros((R, R), 'f4'); n = 26000; x, y = rg.random(n)*R, rg.random(n)*R; a = rg.normal(-1.57, .75, n); L = rg.uniform(14, 40, n); t = rg.random(n)
    for i in range(n):
        z = i/n; s = m[int(y[i]), int(x[i])]; v = .45+.55*z; sec = max(0., min(1., .16+.22*s+(t[i]-.5)*.5)); c = np.array((.36, .47, .17))*(1-sec)+np.array((.62, .56, .30))*sec; c = c*v*(.8+.4*t[i])
        b = (x[i]+np.cos(a[i])*L[i], y[i]+np.sin(a[i])*L[i]); pose(img, h, (x[i], y[i]), b, tuple(float(k) for k in c), 2 if z < .8 else 1, .2+.8*z)
    return img, h, 14., np.full((R, R), .92, 'f4'), .45+.55*cv2.GaussianBlur(h, (0, 0), 2)
def cellules(n, al=1.):
    p = rg.random((n, 2))*R; P = np.concatenate([p+np.array((i, j))*R for i in (-1, 0, 1) for j in (-1, 0, 1)]); from scipy.spatial import cKDTree
    g = np.stack(np.meshgrid(np.arange(R), np.arange(R)), -1).reshape(-1, 2); d, k = cKDTree(P).query(g, k=2); return d.reshape(R, R, 2), (k[:, 0] % n).reshape(R, R)
def asphalte():
    d, k = cellules(15000); t = rg.random(15000)[k]; h = np.clip(1-d[..., 0]/(d[..., 1]+1e-3), 0, 1)**.6*(.4+.6*t); base = .40+.10*(t-.5)+.16*(t > .93)-.06*(1-h); base = base*(1+.05*bruit(5)); c = np.stack([base*1.0, base*.985, base*.96], -1)
    d2, _ = cellules(26); w = bruit(40)*2.2; f = np.exp(-((d2[..., 1]-d2[..., 0]+w*.6)/1.6)**2)*(bruit(4) > .4); c *= 1-.55*f[..., None]; h = h-f*1.2; return c.astype('f4'), h, 1.6, np.clip(.86+.10*(h-.5), 0, 1), np.clip(.7+.3*h-.4*f, 0, 1)
def gravier():
    d, k = cellules(5200); t = rg.random(5200)[k]; u = rg.random(5200)[k]; h = np.sqrt(np.clip(1-(d[..., 0]/(d[..., 1]+1e-3))**2.2, 0, 1)); pal = np.array([(.74, .68, .58), (.66, .62, .56), (.80, .75, .66), (.56, .52, .47)], 'f4')[(u*3.99).astype(int)]
    c = pal*(.78+.35*t[..., None])*(.42+.58*h[..., None]); return c, h*(.6+.5*t), 7., np.full((R, R), .88, 'f4'), .35+.65*h
A, B = [], []
for f in (herbe, asphalte, gravier):
    c, h, k, r, ao = f(); nx, ny = normale(cv2.GaussianBlur(h.astype('f4'), (0, 0), .8), k); q = lambda a: (np.clip(a, 0, 1)*255+.5).astype('u1'); A.append(np.dstack([q(c), np.full((R, R), 255, 'u1')])); B.append(np.dstack([q(nx), q(ny), q(r), q(ao)])); cv2.imwrite(D+"/_"+f.__name__+".png", q(c)[..., ::-1])
for nom, L in (("mat_a", A), ("mat_b", B)):
    src = glob.glob(f"{D}/{nom}_{R}_22.rgba")[0]; d = open(src, "rb").read(); os.makedirs(D+"/sols", exist_ok=True); open(f"{D}/sols/{nom}_{R}_25.rgba", "wb").write(d+b"".join(x.tobytes() for x in L))
print("ok", len(A))
T = os.environ["TEX"]
for n, a, b in zip(("herbe", "asphalte", "gravier"), A, B):
    k = f"{T}/sol-{n}__1k_"; cv2.imwrite(k+"diff.png", a[..., 2::-1]); cv2.imwrite(k+"nor.png", np.dstack([np.full((R, R), 255, 'u1'), b[..., 1], b[..., 0]])); cv2.imwrite(k+"arm.png", np.dstack([np.zeros((R, R), 'u1'), b[..., 2], b[..., 3]]))
