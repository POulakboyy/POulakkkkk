"""Rameaux des arbres de la grande carte, petites feuilles : 0 feuillu, 1 buisson, 2 sapin, 3 ecorce. python feuilles.py SORTIE ; puis compresser.gd -- SORTIE ram"""
import sys, numpy as np, cv2
R = 1024; D = sys.argv[1]; rg = np.random.default_rng(4); K = 2; N = R*K//2
def feuille(img, al, x, y, a, L, l, c):
    t = np.linspace(0, 1, 7); w = np.sin(t**.8*np.pi)*l; d = np.array((np.cos(a), np.sin(a))); n = np.array((-d[1], d[0])); p = np.array((x, y)); q = np.concatenate([p+d*(t*L)[:, None]+n*w[:, None], (p+d*(t*L)[:, None]-n*w[:, None])[::-1]]); P = (q*8).astype(int); cv2.fillPoly(img, [P], tuple(map(float, c)), cv2.LINE_AA, 3); cv2.fillPoly(al, [P], 1., cv2.LINE_AA, 3); cv2.line(img, tuple((p*8).astype(int)), tuple(((p+d*L*.9)*8).astype(int)), tuple(map(float, np.asarray(c)*1.25)), 1, cv2.LINE_AA, 3)
def rameau(n, L0, pal, trous):
    img = np.zeros((N, N, 3), 'f4'); img[:] = pal[0]*.6; al = np.zeros((N, N), 'f4'); c = N/2; tou = [(rg.uniform(.25, .75)*N, rg.uniform(.25, .75)*N, rg.uniform(.02, .06)*N) for _ in range(trous)]
    lob = rg.uniform(0, 6.28, 5)
    for i in range(n):
        r = np.sqrt(rg.random()); a = rg.random()*6.28; bo = .40*(1+.10*np.sin(3*a+lob[0])+.07*np.sin(5*a+lob[1])+.05*np.sin(9*a+lob[2])); x, y = c+np.cos(a)*r*bo*N, c+np.sin(a)*r*bo*N
        if any(np.hypot(x-u, y-v) < w for u, v, w in tou) and i < n*.95: continue
        z = i/n; co = pal[rg.integers(len(pal))]*(.42+.62*z)*rg.uniform(.85, 1.15); feuille(img, al, x, y, a+rg.normal(0, .9), L0*rg.uniform(.7, 1.25), L0*.24, co)
    return img, al
def sapin():
    img = np.zeros((N, N, 3), 'f4'); img[:] = (.10, .17, .12); al = np.zeros((N, N), 'f4')
    for k in range(15):
        z = k/14; a0 = -np.pi/2+(((k*7) % 15)/14-.5)*2.1; x, y = N/2+rg.uniform(-.05, .05)*N, N*.95; L = N*rg.uniform(.50, .62)*(1+.32*np.cos(a0+np.pi/2))
        for s in np.linspace(0, 1, 150):
            u, v = x+np.cos(a0)*s*L, y+np.sin(a0)*s*L*(1-.12*s)
            for sg in (-1, 1): a = a0+sg*rg.uniform(.45, .95); l = N*.085*(1-.55*s)*rg.uniform(.7, 1.2); c = np.array((.24, .38, .24) if rg.random() < .7 else (.36, .48, .28))*(.55+.6*z)*rg.uniform(.8, 1.2); p, q = (int(u*8), int(v*8)), (int((u+np.cos(a)*l)*8), int((v+np.sin(a)*l)*8)); cv2.line(img, p, q, tuple(map(float, c)), 3, cv2.LINE_AA, 3); cv2.line(al, p, q, 1., 3, cv2.LINE_AA, 3)
        cv2.line(img, (int(x), int(y)), (int(x+np.cos(a0)*L*.9), int(y+np.sin(a0)*L*.8)), (.26, .19, .13), 4, cv2.LINE_AA)
    return img, al
def ecorce():
    y, x = np.mgrid[0:N, 0:N]/N; w = np.zeros((N, N)); 
    for k in range(1, 7): w += np.sin(2*np.pi*(x*4*k+.25*np.sin(2*np.pi*(y*k*1.0+rg.random()))+rg.random()))/k
    h = (w-w.min())/np.ptp(w); return np.array((.40, .32, .25), 'f4')*(.45+.85*h[..., None]).astype('f4'), np.ones((N, N), 'f4')
v = np.array([(.30, .42, .15), (.38, .50, .18), (.26, .38, .14), (.46, .54, .22), (.34, .44, .20)]); b = np.array([(.26, .38, .16), (.34, .44, .20), (.42, .48, .22)])
T = [rameau(1350, N*.055, v, 5), rameau(900, N*.064, b, 3), sapin(), ecorce()]; im = np.zeros((R*K, R*K, 4), 'f4')
for (c, a), (i, j) in zip(T, ((0, 0), (0, 1), (1, 0), (1, 1))): im[i*N:(i+1)*N, j*N:(j+1)*N] = np.dstack([c, a])
im = cv2.resize(im, (R, R), interpolation=cv2.INTER_AREA); o = (np.clip(im, 0, 1)*255+.5).astype('u1'); open(D+"/ram_1024x1024.rgba", "wb").write(o.tobytes()); f = im[..., 3:]; cv2.imwrite(D+"/_ram.jpg", ((im[..., :3]*f+.6*(1-f))[..., ::-1]*255).astype('u1'))
