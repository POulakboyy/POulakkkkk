"""Sous-bocks de la roue : les vraies poses du jeu, imprimees en deux encres sur du carton. python roue.py SORTIE NOM=photo.jpg ...  (photos : outils/studio.tscn, fond vert)"""
import sys, numpy as np; from PIL import Image, ImageFilter
from scipy import ndimage as nd
for a in sys.argv[2:]:
    nom, f = a.split("="); im = np.asarray(Image.open(f).convert("RGB")).astype(float)/255; g = (im[..., 1]-np.maximum(im[..., 0], im[..., 2])); m = 1-np.clip((g-.12)/.35, 0, 1); lab, n = nd.label(m > .5); t = nd.sum(m > .5, lab, range(1, n+1)); m *= nd.binary_dilation(lab == 1+np.argmax(t), iterations=2)
    L = np.minimum(im[..., 1], im.max(-1))*.45+im[..., 0]*.4+im[..., 2]*.15; L = nd.gaussian_filter(L, 1.1); v = L[m > .5]; lo, mi, hi = np.percentile(v, [4, 45, 96]); L = np.clip((L-lo)/(hi-lo), 0, 1)
    y, x = np.nonzero(m > .5); h = im.shape[0]; cx, cy = (x.min()+x.max())/2, (y.min()+min(y.max(), h))/2; r = max(x.max()-x.min(), y.max()-y.min())*.5+14
    N = 384; Y, X = np.mgrid[0:N, 0:N]; u = cx+(X-N/2)/(N/2)*r*1.12; w = cy+(Y-N/2)/(N/2)*r*1.12; pr = lambda c: nd.map_coordinates(c, [w, u], order=1, mode='constant'); M, V = pr(m), pr(L)
    s = lambda e, x, k=.035: np.clip((x-e)/k+.5, 0, 1); d = np.hypot(np.gradient(nd.gaussian_filter(V*M, 1.6))[0], np.gradient(nd.gaussian_filter(V*M, 1.6))[1]); trame = .5+.25*(np.sin((X+Y)*.62)+np.sin((X-Y)*.62))
    encre = np.maximum(1-s(.20, V), s(.050, d, .02))*M; gris = (1-s(.20+.34*trame, V, .10))*M; bord = np.clip(nd.gaussian_filter(M, 2.2)*2.4, 0, 1)*(M < .5); encre = np.maximum(encre, bord*.95*s(.35, nd.gaussian_filter(M, 2.2), .1)); a_ = np.clip(np.maximum(M, encre), 0, 1)
    clair, moyen, noir = np.array([.985, .945, .84]), np.array([.86, .42, .22]), np.array([.22, .055, .05]); c = clair*(1-gris[..., None])+moyen*gris[..., None]; c = c*(1-encre[..., None])+noir*encre[..., None]
    Image.fromarray((np.dstack([c, a_])*255).astype(np.uint8)).resize((192, 192), Image.LANCZOS).save(f"{sys.argv[1]}/{nom}.png")
if len(sys.argv) == 2:   # le carton vierge : bord mou, fibres, deux filets imprimes, une aureole de verre
    N = 512; r = np.random.default_rng(4); Y, X = np.mgrid[0:N, 0:N]; d = np.hypot(X-N/2+.5, Y-N/2+.5)/(N/2); th = np.arctan2(Y-N/2, X-N/2); fib = nd.gaussian_filter(r.normal(size=(N, N)), (.6, 3))+nd.gaussian_filter(r.normal(size=(N, N)), (3, .6)); fib /= fib.std(); gros = nd.gaussian_filter(r.normal(size=(N, N)), 34); gros /= gros.std()
    c = np.array([.905, .815, .640])*(1+.022*fib+.025*gros)[..., None]; bruit = .5+.5*np.clip(nd.gaussian_filter(r.normal(size=(N, N)), 1.1)*2.2+.9, -1, 1)
    for a, l, k in ((.905, .013, .92), (.868, .005, .85)): q = np.clip(1-np.abs(d-a)/l, 0, 1)**.5*bruit*k; c = c*(1-q[..., None])+np.array([.46, .09, .08])*q[..., None]
    q = np.clip(1-np.abs(np.hypot(X-N*.56, Y-N*.47)/(N/2)-.60-.006*np.sin(3*th))/.022, 0, 1)*(.10+.05*np.sin(th*2+1)); c = c*(1-q[..., None])+np.array([.45, .28, .12])*q[..., None]; c *= (1-.30*np.clip((d-.955)/.045, 0, 1)**2)[..., None]; a_ = np.clip((1-d)*N/2, 0, 1)
    Image.fromarray((np.dstack([np.clip(c, 0, 1), a_])*255).astype(np.uint8)).resize((256, 256), Image.LANCZOS).save(f"{sys.argv[1]}/bock.png")
