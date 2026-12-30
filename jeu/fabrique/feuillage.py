"""Planche de feuillages dessines feuille par feuille : rameau large, buis, conifere, touffe d'herbe. python feuillage.py SORTIE -> feuil_1024x1024.rgba"""
import sys, math, random, numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
N, SS = 512, 3; T = N*SS
def feuille(dr, dc, x, y, a, L, w, c, nerv=True):   # une feuille pliee : deux moities de teinte differente, une nervure
    ca, sa = math.cos(a), math.sin(a); prof = [(0, 0), (.12, .42), (.32, .92), (.52, 1.), (.72, .74), (.88, .36), (1, 0)]
    p = lambda t, s: (x+ca*t*L-sa*s*w, y+sa*t*L+ca*s*w); haut = [p(t, s) for t, s in prof]; bas = [p(t, -s) for t, s in prof]
    d = tuple(int(v*.74) for v in c); dr.polygon(haut+[p(0, 0)], fill=(*c, 255)); dr.polygon(bas+[p(0, 0)], fill=(*d, 255))
    if nerv:
        n = tuple(min(255, int(v*1.28+10)) for v in c); dr.line([p(0, 0), p(.96, 0)], fill=(*n, 255), width=max(2, int(w*.10)))
        for t in (.25, .42, .58, .74): [dr.line([p(t, 0), p(t+.14, s*.62)], fill=(*tuple(int(v*.94) for v in n), 255), width=max(1, int(w*.05))) for s in (1, -1)]
def teinte(r, base, k): v = r.uniform(-.10, .14); return tuple(int(min(255, max(0, b*(k+v)+r.uniform(-7, 7)))) for b in base)
def rameau(g, base, nb, L0, w0, bois, ouv=1.0, rayon=.44):
    r = random.Random(g); im = Image.new("RGBA", (T, T), (*tuple(int(v*.4) for v in base), 0)); dr = ImageDraw.Draw(im); c = T/2; tiges = []
    for i in range(9): a = i*2*math.pi/9+r.uniform(-.3, .3); l = T*rayon*r.uniform(.7, 1.); tiges.append((a, l)); dr.line([(c, c), (c+math.cos(a)*l*.55, c+math.sin(a)*l*.55+T*.01), (c+math.cos(a+.12)*l, c+math.sin(a+.12)*l)], fill=(*bois, 255), width=int(T*.008))
    for q in range(nb):   # du fond sombre vers le dessus clair
        f = q/nb; a, l = r.choice(tiges); t = r.uniform(.12, 1.02)*(1-.25*f); e = r.uniform(-.16, .16)*T*.55*(1-t*.55); x = c+math.cos(a)*l*t-math.sin(a)*e; y = c+math.sin(a)*l*t+math.cos(a)*e; L = L0*T*r.uniform(.75, 1.2); feuille(dr, None, x, y, a+r.uniform(-ouv, ouv), L, L*w0*r.uniform(.8, 1.1), teinte(r, base, .42+.72*f))
    return im
def conifere(g, base):
    r = random.Random(g); im = Image.new("RGBA", (T, T), (*tuple(int(v*.4) for v in base), 0)); dr = ImageDraw.Draw(im)
    for q in range(330):
        f = q/330; x = T*(.5+r.gauss(0, .125)); y = T*(.93-r.random()**.8*.72); a = -math.pi/2+(x/T-.5)*1.5+r.uniform(-.35, .35); L = T*r.uniform(.10, .19); c = teinte(r, base, .42+.75*f)
        for k in range(13):
            t = k/12; px, py = x+math.cos(a)*L*t, y+math.sin(a)*L*t; l = T*.021*(1-.55*t)
            for s in (1, -1): dr.line([(px, py), (px+math.cos(a+s*.72)*l, py+math.sin(a+s*.72)*l)], fill=(*c, 255), width=int(T*.0062))
        dr.line([(x, y), (x+math.cos(a)*L, y+math.sin(a)*L)], fill=(*tuple(int(v*.8) for v in c), 255), width=int(T*.006))
    return im
def herbe(g, base):
    r = random.Random(g); im = Image.new("RGBA", (T, T), (*tuple(int(v*.5) for v in base), 0)); dr = ImageDraw.Draw(im)
    for q in range(120):
        f = q/120; x = T*r.uniform(.12, .88); h = T*r.uniform(.35, .93)*(1-.35*f)*(1-abs(x/T-.5)*.7); p = r.uniform(-.28, .28)*h; w = T*r.uniform(.007, .013); c = teinte(r, base, .55+.6*f); g_, d_ = [], []
        for k in range(9): t = k/8; cx = x+p*t*t; cy = T-h*t; e = w*(1-t)**.7; g_.append((cx-e, cy)); d_.append((cx+e, cy))
        dr.polygon(g_+d_[::-1], fill=(*c, 255)); dr.line([(x+p*(k/8)**2, T-h*k/8) for k in range(9)], fill=(*tuple(min(255, int(v*1.2)) for v in c), 255), width=max(1, int(w*.35)))
    return im
def etaler(a):   # la couleur deborde sous la transparence : aucun lisere sombre une fois reduit
    c, al = a[..., :3].astype('f4'), a[..., 3:].astype('f4')/255; acc, w = c*al, al.copy(); q, k = acc, w
    for s in (2, 5, 12, 30, 70): f = lambda m: np.dstack([gaussian_filter(m[..., i], s) for i in range(m.shape[2])]); q2, k2 = f(acc), f(w); v = k < .02; q = np.where(v, q2, q); k = np.where(v, k2, k)
    return np.dstack([np.clip(q/np.maximum(k, 1e-4), 0, 255), al*255]).astype('u1')
if __name__ == "__main__":
    P = [rameau(3, (112, 142, 66), 260, .125, .30, (92, 70, 48)), rameau(8, (96, 134, 62), 520, .070, .36, (84, 66, 46), 1.4), conifere(5, (72, 112, 74)), herbe(2, (118, 142, 66))]
    A = [etaler(np.asarray(p.resize((N, N), Image.LANCZOS))) for p in P]; g = np.vstack([np.hstack(A[:2]), np.hstack(A[2:])]); g.tofile(sys.argv[1]+"/feuil_1024x1024.rgba")
    v = Image.new("RGB", (1024, 1024), (60, 50, 80)); i = Image.fromarray(g, "RGBA"); v.paste(i, (0, 0), i); v.save(sys.argv[1]+"/feuil_vue.jpg", quality=90)
