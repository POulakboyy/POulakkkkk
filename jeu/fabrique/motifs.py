"""Brins de fourrure (volume repetable) et imprime hawaien des chemises. python motifs.py SORTIE"""
import sys, numpy as np
from scipy.spatial import cKDTree
DST = sys.argv[1]; R, C = 64, 15; g = np.random.default_rng(1); G = lambda n: np.stack(np.meshgrid(*[np.arange(n)]*3, indexing='ij'), -1)
p = (G(C)+g.random((C, C, C, 3)))/C; h = .45+.55*g.random((C, C, C)); d, i = cKDTree(p.reshape(-1, 3), boxsize=1).query((G(R).reshape(-1, 3)+.5)/R); v = np.clip(1-(d*C/.80)**1.25, 0, 1)*h.ravel()[i]; (v*255).astype('u1').reshape(R, R, R).tofile(DST+'/fil_64.r8'); print("brins", v.mean())
W = 512; y, x = np.mgrid[0:W, 0:W]/W; F, L, K = [np.zeros((W, W)) for _ in range(3)]; g = np.random.default_rng(11); sm = lambda a, b, v: np.clip((v-a)/(b-a), 0, 1); tor = lambda cx, cy: ((x-cx+.5) % 1-.5, (y-cy+.5) % 1-.5); pts = []
while len(pts) < 8:
    c = g.random(2)
    if all(np.hypot((c[0]-a+.5) % 1-.5, (c[1]-b+.5) % 1-.5) > .27 for a, b in pts): pts.append(c)
for n, (cx, cy) in enumerate(pts):
    a0 = g.random()*6.28; s = g.uniform(.085, .12); nb = 5+2*(n % 2)
    for k in range(nb):
        a = a0+k*6.28/nb+g.uniform(-.2, .2); u, v = tor(cx, cy); al = u*np.cos(a)+v*np.sin(a); ac = -u*np.sin(a)+v*np.cos(a); le = s*2.1; w = np.sin(np.clip(al/le, 0, 1)*np.pi)**.8*le*.17; f = sm(0, .006, w-np.abs(ac))*(al > 0)*(al < le); ner = 1-.75*sm(.004, .0015, np.abs(ac))-.4*sm(.12, 0, np.abs(((al-np.abs(ac)*.9)/le*9) % 1-.5)); L = np.maximum(L, f*np.clip(ner, .25, 1))
for n, (cx, cy) in enumerate(pts):
    a0 = g.random()*6.28; s = g.uniform(.085, .12); u, v = tor(cx+.02, cy); rr = np.hypot(u, v); an = np.arctan2(v, u)-a0; pet = s*(.62+.38*np.abs(np.cos(an*2.5))**.6+.03*np.sin(an*23)); m = sm(0, .008, pet-rr); F = F*(1-m)+m*(.6+.4*np.clip(rr/s, 0, 1))*(1-.35*sm(.12, 0, np.abs(np.cos(an*2.5)))); L = L*(1-m); K = np.maximum(K*(1-m), sm(0, .005, s*.17-rr)); K = np.maximum(K, sm(.006, .002, np.abs(-u*np.sin(a0)+v*np.cos(a0)))*((u*np.cos(a0)+v*np.sin(a0)) > 0)*(rr < s*.62)*m)
(np.dstack([L, F, K, np.ones((W, W))])*255).astype('u1').tofile(DST+'/motif_512.rgba')
from PIL import Image; Image.fromarray(np.dstack([L*90+F*230, L*130+F*70+30, L*70+F*60+60]).clip(0, 255).astype('u1')).save(DST+'/motif.jpg')
