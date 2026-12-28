"""Sculpture par champs de distance : on melange des volumes comme de la glaise, puis on en tire un maillage propre."""
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification as fs
V = lambda *a: np.array(a, 'f4')
def ln(p): return np.sqrt((p*p).sum(-1))
def ell(p, c, r, R=None):
    q = p-V(*c)
    if R is not None: q = q@R
    r = V(*r); a = ln(q/r); b = ln(q/(r*r)); return a*(a-1)/np.maximum(b, 1e-6)
def boule(p, c, r): return ln(p-V(*c))-r
def caps(p, a, b, ra, rb=None):
    a, b = V(*a), V(*b); ab = b-a; t = np.clip(((p-a)@ab)/(ab@ab), 0, 1); rb = ra if rb is None else rb
    return ln(p-a-t[..., None]*ab)-(ra+(rb-ra)*t)
def capse(p, a, b, ra, rb, axe, k):
    """capsule aplatie : l'axe donne est contracte d'un facteur k"""
    a, b, n = V(*a), V(*b), V(*axe); n = n/ln(n); ab = b-a; q = p-a; t = np.clip((q@ab)/(ab@ab), 0, 1); d = q-t[..., None]*ab; u = d@n; d = d+n*(u*(1/k-1))[..., None]; return (ln(d)-(ra+(rb-ra)*t))*min(1, k*1.6)
def U(a, b, k):
    h = np.maximum(k-np.abs(a-b), 0)/k; return np.minimum(a, b)-h*h*k*.25
def S(a, b, k): return -U(-a, b, k)      # a prive de b
def I(a, b, k): return -U(-a, -b, k)     # intersection
def rot(ax, a):
    c, s = np.cos(a), np.sin(a); return {'x': V([1, 0, 0], [0, c, -s], [0, s, c]), 'y': V([c, 0, s], [0, 1, 0], [-s, 0, c]), 'z': V([c, -s, 0], [s, c, 0], [0, 0, 1])}[ax]
def lisse(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def tore(p, c, R, r, ay=1., Rm=None):
    q = p-V(*c)
    if Rm is not None: q = q@Rm
    a = np.sqrt(q[..., 0]**2+q[..., 1]**2)-R; return np.sqrt(a*a+(q[..., 2]*ay)**2)-r
_g = np.random.default_rng(3).normal(size=(32, 32, 32)).astype('f4')
def bruit(p):
    i = np.floor(p).astype(int); f = p-i; f = f*f*(3-2*f); i %= 32; j = (i+1) % 32; x, y, z = f[..., 0], f[..., 1], f[..., 2]; r = 0
    for a, wx, ix in ((0, 1-x, i[..., 0]), (1, x, j[..., 0])):
        for b, wy, iy in ((0, 1-y, i[..., 1]), (1, y, j[..., 1])): r = r+wx*wy*(_g[ix, iy, i[..., 2]]*(1-z)+_g[ix, iy, j[..., 2]]*z)
    return r
def grad(f, p, e=.0015):
    g = np.stack([f(p+V(*(e*(k == i) for k in range(3))))-f(p-V(*(e*(k == i) for k in range(3)))) for i in range(3)], -1); return g/np.maximum(ln(g), 1e-9)[..., None]
def mailler(f, lo, hi, h, tris, proj=2):
    """maillage de f=0 dans la boite ; calcule seulement pres de la surface"""
    B = 8; lo, hi = V(*lo), V(*hi); n = np.ceil((hi-lo)/h/B).astype(int); ax = [lo[i]+(np.arange(n[i])*B+B/2-.5)*h for i in range(3)]; c = np.stack(np.meshgrid(*ax, indexing='ij'), -1).astype('f4'); d = f(c.reshape(-1, 3)).reshape(n)
    A = np.repeat(np.repeat(np.repeat(np.sign(d)*1., B, 0), B, 1), B, 2).astype('f4'); near = np.argwhere(np.abs(d) < B*h*1.35); o = np.stack(np.meshgrid(*[np.arange(B)]*3, indexing='ij'), -1).reshape(-1, 3)
    for k in range(0, len(near), 3000):
        q = near[k:k+3000]; ij = (q[:, None]*B+o[None]).reshape(-1, 3); A[ij[:, 0], ij[:, 1], ij[:, 2]] = f(lo+ij.astype('f4')*V(h, h, h))
    v, t, _, _ = marching_cubes(A, 0, spacing=(h, h, h)); v = v.astype('f4')+lo
    if len(t) > tris: v, t = fs.simplify(v.astype('f4'), t.astype('i4'), target_count=int(tris), agg=5)
    v = v.astype('f4')
    for _ in range(proj): v = v-grad(f, v)*np.clip(f(v), -.004, .004)[:, None]
    # oriente vers l'exterieur
    fn = np.cross(v[t[:, 1]]-v[t[:, 0]], v[t[:, 2]]-v[t[:, 0]]); c = v[t].mean(1)
    if (np.einsum('ij,ij->i', fn, grad(f, c)) > 0).mean() < .5: t = t[:, ::-1]
    return v, np.asarray(t, 'i4'), grad(f, v)
def ao(f, v, n, d=(.012, .03, .07, .14)):
    o = 0
    for x in d: o = o+np.clip((x-f(v+n*x))/x, 0, 1)/len(d)
    return np.clip(1-o*.95, 0, 1)
