"""Matieres de la villa en 1024 : le grain fin que la photo n'a plus est repris d'elle-meme, le parquet est reconstruit lame par lame.
TEX=photos python nettete.py SORTIE   (puis outils/compresser.gd)"""
import sys, os, glob, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from outils_src import SRC
TEX, DST = os.environ["TEX"], sys.argv[1]; R = 1024; rg = np.random.default_rng(5)
lire = lambda d, q, r: np.asarray(Image.open(glob.glob(f"{TEX}/{d}__*_{q}*.png")[0]).convert("RGB").resize((r, r), Image.LANCZOS)).astype('f4')/255
G = lambda a, s: gaussian_filter(a, (s, s, 0), mode='wrap')
def grand(a):   # agrandir en respectant le raccord
    p = 16; b = np.pad(a, ((p, p), (p, p), (0, 0)), 'wrap'); k = R//a.shape[0]; return np.stack([np.asarray(Image.fromarray(b[..., i]).resize((b.shape[1]*k, b.shape[0]*k), Image.BICUBIC)) for i in range(a.shape[2])], 2)[p*k:-p*k, p*k:-p*k]
def grain(a, dec):   # les details fins de la photo, a la moitie de leur taille, sans ses joints
    h = a-G(a, 1.6); s = h.std((0, 1))+1e-5; h = np.clip(h, -2.2*s, 2.2*s); return np.roll(np.tile(h, (2, 2, 1)), dec, (0, 1))
SANS = {"brique": "wall_plaster-white", "briqueblanche": "wall_plaster-white", "pierre": "wall_plaster-white", "dalle": "wall_plaster-white", "terrazzo": "wall_plaster-white", "poutre": "floor_oak", "parquet": "floor_oak"}; BOSSE = {"pierre": 1.6, "platre": .9, "dalle": 1.2, "argile": 1.2}   # joints : le grain vient d'une matiere unie
def fin(k, d, force):
    a, n, r = lire(d, "diff", 512), lire(d, "nor", 512), lire(d, "arm", 512); o = []; z = SANS.get(k, d); src = [lire(z, q, 512) for q in ("diff", "nor", "arm")]; n = (n-.5)*(2. if k == "pierre" else 1.)+.5
    if k in BOSSE: h = gaussian_filter(a.mean(2), .7, mode="wrap")*BOSSE[k]; n[..., 0] -= (np.roll(h, -1, 1)-np.roll(h, 1, 1))*.5; n[..., 1] += (np.roll(h, -1, 0)-np.roll(h, 1, 0))*.5
    for x, y, f in ((a, src[0], force), (n, src[1], force*1.1), (r, src[2], force*.8)):
        g = grand(x); e = np.sqrt(G((g-G(g, 4))**2, 10)); e /= e.mean()+1e-5; o.append(g+(g-G(g, 1.4))*.55+grain(y, (137, 291))*(x.mean()/y.mean())*f*np.clip(e, .5, 1.5))
    return o
def parquet():   # point de Hongrie a 45 degres : 90 lames uniques, chanfrein, legere inclinaison de chacune
    W = R/15/np.sqrt(2); y, x = np.mgrid[0:R, 0:R]+.5; i, j = (x+y)/np.sqrt(2)/W, (x-y)/np.sqrt(2)/W; I, J = np.floor(i).astype(int), np.floor(j).astype(int); k = (I-J) % 10; hz = k < 5
    a0 = np.where(hz, I-k, I); b0 = np.where(hz, J, J-(9-k)); u = np.where(hz, i-a0, j-b0); v = np.where(hz, j-b0, i-a0)   # u : le long de la lame (0..5), v : en travers (0..1)
    s, t = (a0+b0) % 30, (a0-b0) % 30; cle = s*31+t+hz*2000; _, idd = np.unique(cle, return_inverse=True); idd = idd.reshape(cle.shape); nb = idd.max()+1; print("lames", nb)
    ph, no, ar = lire("floor_oak", "diff", 512), lire("floor_oak", "nor", 512), lire("floor_oak", "arm", 512); ox, oy = rg.integers(0, 512, nb), rg.integers(0, 512, nb); sens = rg.choice([-1, 1], nb); c = [(oy[idd]+v*W*1.02)%512, (ox[idd]+sens[idd]*u*W*1.02)%512]; P = lambda q: np.stack([map_coordinates(q[..., m], c, order=1, mode='wrap') for m in range(3)], 2)
    a, n, r = P(ph), P(no), P(ar); moy = ph.mean((0, 1)); g = a.mean(2, keepdims=True)/moy.mean(); a = moy*(a/moy)**1.35; ton = np.clip(rg.normal(1., .095, nb), .78, 1.22)[idd][..., None]; te = rg.normal(0, .022, nb)[idd][..., None]; a = a*ton*(1+te*np.array([1., 0., -1.4]))
    bord = np.minimum(np.minimum(v, 1-v), np.minimum(u, 5-u))*W; jo = np.exp(-(bord/1.1)**2)[..., None]; ch = np.exp(-bord/2.2); du = np.where(np.minimum(u, 5-u) < np.minimum(v, 1-v), np.sign(2.5-u), 0.); dv = np.where(du == 0, np.sign(.5-v), 0.)
    tu, tv = rg.normal(0, .022, nb)[idd], rg.normal(0, .035, nb)[idd]; pu = -du*ch*.42+tu+(n[..., 0]-.5)*.9; pv = -dv*ch*.42+tv+(n[..., 1]-.5)*.9; q = 1/np.sqrt(2)
    nx = np.where(hz, pu*q+pv*q, pu*q+pv*q); ny = np.where(hz, pu*q-pv*q, -pu*q+pv*q); a = a*(1-jo*.62); rough = np.clip(r[..., 1]*.9+rg.normal(0, .05, nb)[idd]+jo[..., 0]*.3+(1-g[..., 0])*.35, .2, 1); return a, np.dstack([nx+.5, 1-(ny+.5), n[..., 2]]), np.dstack([1-jo[..., 0]*.5, rough, r[..., 2]])
FORCE = {"brique": 1.25, "platre": 1.3, "pierre": 1.2, "argile": 1.2, "poutre": 1.1}; A, B = [], []; o8 = lambda a: (np.clip(a, 0, 1)*255+.5).astype('u1'); vue = []
for k, (d, _, _) in SRC.items():
    a, n, r = parquet() if k == "chevron" else fin(k, d, FORCE.get(k, 1.)); A.append(o8(np.dstack([a, np.ones((R, R))]))); B.append(o8(np.dstack([n[..., 0], n[..., 1], r[..., 1], r[..., 0]]))); vue.append(np.hstack([o8(a[:420, :420]), o8(np.asarray(Image.fromarray(o8(lire(d, "diff", 512))).resize((R, R), Image.BICUBIC))[:420, :420]/255.), o8(n[:420, :420])]))
A.append(np.full((R, R, 4), 255, 'u1')); B.append(np.dstack([np.full((R, R), 128, 'u1')]*2+[np.full((R, R), 255, 'u1')]*2)); np.stack(A).tofile(f"{DST}/mat_a_{R}_{len(A)}.rgba"); np.stack(B).tofile(f"{DST}/mat_b_{R}_{len(B)}.rgba")
if len(sys.argv) > 2: k = list(SRC); Image.fromarray(np.vstack([np.hstack([vue[k.index(x)] for x in l]) for l in (("chevron", "brique"), ("platre", "pierre"))])).save(sys.argv[2])
