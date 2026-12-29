"""Quatre sols de la grande carte dessines par le calcul : rocher, sable, sous-bois, champ. python terre.py SORTIE ; puis outils/compresser.gd -- SORTIE mat_"""
import sys, numpy as np, cv2
from scipy.spatial import cKDTree
R = 1024; D = sys.argv[1]; rg = np.random.default_rng(9)
def bruit(f, g=2., ax=1.):
    s = np.fft.fft2(rg.standard_normal((R, R))); k = np.fft.fftfreq(R)*R; X, Y = np.meshgrid(k, k); q = np.hypot(X*ax, Y); s *= np.exp(-(q/(f*14))**2)*np.where(q > 0, 1/np.maximum(q/f, 1)**g, 0); a = np.fft.ifft2(s).real; return (a-a.mean())/a.std()
def norm(h, f): x = (np.roll(h, -1, 1)-np.roll(h, 1, 1))*f; y = (np.roll(h, -1, 0)-np.roll(h, 1, 0))*f; l = np.sqrt(x*x+y*y+1); return -x/l*.5+.5, y/l*.5+.5
def cell(n):
    p = rg.random((n, 2))*R; P = np.concatenate([p+np.array((i, j))*R for i in (-1, 0, 1) for j in (-1, 0, 1)]); g = np.stack(np.meshgrid(np.arange(R), np.arange(R)), -1).reshape(-1, 2)+0.; w = np.stack([bruit(5).ravel(), bruit(5).ravel()], 1)*9; d, k = cKDTree(P).query(g+w, k=2); return d.reshape(R, R, 2), (k[:, 0] % n).reshape(R, R)
def rocher():
    h = np.zeros((R, R))
    for n, a in ((22, 1.), (90, .5), (420, .22)): d, k = cell(n); t = rg.random(n); sl = rg.normal(0, 1, (n, 2)); h += a*(t[k]+np.clip((d[..., 1]-d[..., 0])/60*np.sqrt(n/22), 0, .55)+.10*bruit(8))
    h += .10*bruit(24); h = (h-h.min())/np.ptp(h); c = np.array((.50, .46, .42))[None, None]*(.62+.62*h[..., None]); m = np.clip(bruit(5)*.5+.1, 0, 1)[..., None]*np.clip(h-.35, 0, 1)[..., None]*1.3; c = c*(1-m)+np.array((.46, .47, .27))*m; c *= (1+.06*bruit(60))[..., None]; return c, h, 26., .9, np.clip(.35+.9*h, 0, 1)
def sable():
    h = .5+.12*np.sin((np.arange(R)[:, None]/R*2*np.pi*26)+2.3*bruit(4, 2.2))+.10*bruit(6)+.03*bruit(120, .6); c = np.array((.80, .68, .50))[None, None]*(.80+.36*h[..., None]); s = rg.random((R, R)) > .9975; h2 = h+cv2.GaussianBlur(s.astype('f4'), (0, 0), 1.3)*1.2; c *= (1+.045*rg.standard_normal((R, R)))[..., None]; return c, h2, 10., .95, .6+.4*h
def sousbois():
    img = np.zeros((R, R, 3), 'f4'); img[:] = (.20, .15, .10); h = np.zeros((R, R), 'f4'); m = bruit(5); pal = np.array([(.46, .30, .15), (.36, .23, .12), (.55, .40, .20), (.30, .28, .14), (.34, .37, .17)])
    for i in range(15000):
        x, y = rg.random(2)*R; a = rg.random()*6.28; L = rg.uniform(7, 17); c = pal[rg.integers(4) if m[int(y), int(x)] < .7 else 4]*rg.uniform(.6, 1.15)*(.5+.5*i/15000)
        for dx in (-R, 0, R):
            for dy in (-R, 0, R):
                if -30 < x+dx < R+30 and -30 < y+dy < R+30: cv2.ellipse(img, (int((x+dx)*8), int((y+dy)*8)), (int(L*8), int(L*3.4)), np.degrees(a), 0, 360, tuple(map(float, c)), -1, cv2.LINE_AA, 3); cv2.ellipse(h, (int((x+dx)*8), int((y+dy)*8)), (int(L*8), int(L*3.4)), np.degrees(a), 0, 360, .2+.8*i/15000, -1, cv2.LINE_AA, 3)
    return img, h, 5., .92, .45+.55*cv2.GaussianBlur(h, (0, 0), 3)
def champ():
    s = .5+.5*np.sin(np.arange(R)[None, :]/R*2*np.pi*8+.30*bruit(5)); h = s*.8+.12*bruit(14); c = np.array((.40, .29, .18))[None, None]*(.55+.55*h[..., None]); v = np.clip((s-.55)*3+.5*bruit(26), 0, 1)[..., None]*.75; c = c*(1-v)+np.array((.42, .50, .20))*v*(.8+.2*bruit(70)[..., None]); return c, h, 16., .92, np.clip(.4+.6*s, 0, 1)
A, B = [], []; q = lambda a: (np.clip(a, 0, 1)*255+.5).astype('u1')
for f in (rocher, sable, sousbois, champ):
    c, h, k, r, ao = f(); nx, ny = norm(cv2.GaussianBlur(np.asarray(h, 'f4'), (0, 0), .8), k); z = lambda a: cv2.resize(a, (512, 512), interpolation=cv2.INTER_AREA); A.append(z(np.dstack([q(c), np.full((R, R), 255, 'u1')]))); B.append(z(np.dstack([q(nx), q(ny), np.full((R, R), int(r*255), 'u1'), q(ao)]))); cv2.imwrite(D+"/_"+f.__name__+".jpg", A[-1][..., 2::-1])
open(D+"/mat_t_512_4.rgba", "wb").write(b"".join(a.tobytes() for a in A)); open(D+"/mat_u_512_4.rgba", "wb").write(b"".join(a.tobytes() for a in B))
