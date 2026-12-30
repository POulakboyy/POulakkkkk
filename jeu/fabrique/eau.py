"""Eau : houle repetable (pentes + hauteur) et caustiques obtenues en suivant la lumiere a travers cette houle. python eau.py SORTIE"""
import sys, numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
DST = sys.argv[1]; N = 512; g = np.random.default_rng(4); L = 2.4   # metres couverts par la tuile
k = np.fft.fftfreq(N, L/N)*2*np.pi; kx, ky = np.meshgrid(k, k); K = np.hypot(kx, ky); K[0, 0] = 1
def houle(k0, larg, p): return np.fft.ifft2(np.fft.fft2(g.normal(size=(N, N)))*np.exp(-((np.log(K/k0))/larg)**2)*K**-p*(K > 1.1)).real
h = houle(11, .55, 1.); h /= h.std(); h2 = houle(26, .5, 1.); h2 /= h2.std(); H = h*.0062+h2*.0011
gy, gx = np.gradient(np.pad(H, 2, mode='wrap'), L/N); gx, gy = gx[2:-2, 2:-2], gy[2:-2, 2:-2]; print("pente", gx.std(), gx.max())
np.dstack([np.clip(gx*3+.5, 0, 1), np.clip(gy*3+.5, 0, 1), np.clip(H/.05+.5, 0, 1), np.ones((N, N))]).__mul__(255).astype('u1').tofile(DST+"/houle_512.rgba")
C = np.zeros((N, N, 3)); M = 3; yy, xx = np.mgrid[0:N*M, 0:N*M]/M; prof = 1.45
for c, ind in enumerate((.327, .335, .345)):   # chaque couleur devie un peu differemment
    d = prof*ind*N/L*1.9; X = xx-map_coordinates(gx, [yy, xx], order=1, mode='grid-wrap')*d; Y = yy-map_coordinates(gy, [yy, xx], order=1, mode='grid-wrap')*d; b, _, _ = np.histogram2d((Y % N).ravel(), (X % N).ravel(), bins=N, range=((0, N), (0, N))); C[..., c] = gaussian_filter(b/M**2, .8, mode='wrap')
print("caustiques", C.mean(), np.percentile(C, [5, 50, 95, 99.5])); np.dstack([np.clip(C/4.5, 0, 1)**.5, np.ones((N, N))]).__mul__(255).astype('u1').tofile(DST+"/caustique_512.rgba")
from PIL import Image; Image.fromarray(np.hstack([(np.clip(C/3, 0, 1)**.6*255).astype('u1'), (np.dstack([np.clip(gx*3+.5, 0, 1), np.clip(gy*3+.5, 0, 1), np.ones((N, N))])*255).astype('u1')])).save(DST+"/eau.jpg")
