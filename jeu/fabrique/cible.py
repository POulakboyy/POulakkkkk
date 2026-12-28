"""Cible de flechettes : sisal, fils, chiffres. python cible.py POLICES SORTIE"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter
POL, DST = sys.argv[1:3]; N = 1024; g = np.random.default_rng(3); y, x = np.mgrid[:N*2, :N*2]; P = N*2/.452; X = (x+.5-N)/P; Y = (N-y-.5)/P; r = np.hypot(X, Y); a = np.arctan2(X, Y); k = np.round(a/(2*np.pi/20)).astype(int) % 20; pair = k % 2 == 0
NOI, CRE, ROU, VER = [np.array(c)/255 for c in ((26, 23, 22), (214, 196, 158), (150, 30, 26), (24, 84, 56))]
C = np.where((r < .170)[..., None], np.where(pair[..., None], NOI, CRE), NOI*.75); an = ((r > .099) & (r < .107)) | ((r > .162) & (r < .170)); C = np.where(an[..., None], np.where(pair[..., None], ROU, VER), C); C = np.where((r < .0159)[..., None], VER, C); C = np.where((r < .00635)[..., None], ROU, C)
f = gaussian_filter(g.normal(size=r.shape), 1.3); f /= f.std(); C = C*(1+.10*f[..., None]); u = np.clip(gaussian_filter((g.random(r.shape) > .9994).astype(float), 1.6)*30, 0, .5)*(r < .17); C *= 1-u[..., None]
fil = np.zeros_like(r)
for R in (.00635, .0159, .099, .107, .162, .170): fil = np.maximum(fil, np.clip(1.6-np.abs(r-R)*P/1.5, 0, 1))
d = np.abs(((a/(2*np.pi/20)+.5) % 1+.5) % 1-.5)*(2*np.pi/20)*r; fil = np.maximum(fil, np.clip(1.6-d*P/1.5, 0, 1)*(r > .0159)*(r < .176)); C = C*(1-fil[..., None])+np.array([.62, .62, .60])*fil[..., None]
im = Image.fromarray((np.clip(C, 0, 1)*255).astype('u1')); fo = ImageFont.truetype(POL+"/sansita-gras.ttf", int(.030*P))
for i, n in enumerate([20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]):
    t = Image.new("L", (240, 240), 0); ImageDraw.Draw(t).text((120, 120), str(n), 255, font=fo, anchor="mm"); w = i*18; t = t.rotate(-w if not 90 < w < 270 else 180-w, Image.BICUBIC); q = np.radians(w); im.paste((226, 214, 186), (int(N+np.sin(q)*.193*P-120), int(N-np.cos(q)*.193*P-120)), t)
im = im.resize((N, N), Image.LANCZOS); im.save(DST+"/cible.png"); np.dstack([np.asarray(im), np.full((N, N), 255, 'u1')]).astype('u1').tofile(f"{DST}/cible_{N}.rgba")
