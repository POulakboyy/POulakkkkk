import numpy as np, os
from PIL import Image, ImageDraw, ImageFilter
OUT = os.environ["OUT"]; W, H = 4096, 1024; r = np.random.default_rng(4)   # elevation -15 deg .. +75 deg
el = np.linspace(75, -15, H)[:, None]; az = np.linspace(0, 2*np.pi, W)[None]
def mix(a, b, t): return np.array(a)*(1-t[..., None])+np.array(b)*t[..., None]
t = np.clip(el/60, 0, 1)**.55*np.ones((1, W)); img = mix((58, 52, 92), (9, 14, 36), t)
glow = np.exp(-np.clip(el, 0, 90)/9)*(0.6+.4*np.cos(az-np.pi*.5)); img += glow[..., None]*np.array((92, 44, 30))
n = np.zeros((H, W))
for o in (4, 8, 16, 32, 64):
    k = r.normal(size=(max(2, o//2), o)); n += np.asarray(Image.fromarray(np.concatenate([k, k[:, :1]], 1).astype('f4')).resize((W, H), Image.BICUBIC))/o**.8
c = np.clip(n*2.2+.05-np.abs(el-22)/40, 0, 1); img += c[..., None]*np.array((36, 30, 44))*.8
st = r.random((H, W)) > .9991; b = r.random((H, W))**3*190*np.clip((el-8)/25, 0, 1)*(1-c); img += (st*b)[..., None]
im = Image.fromarray(np.clip(img+r.normal(size=img.shape)*.6, 0, 255).astype('u1')); Y = lambda e: int((75-e)/90*H); d = ImageDraw.Draw(im)
mx, my = 2850, Y(38); g = Image.new('L', (W, H)); gd = ImageDraw.Draw(g); gd.ellipse((mx-30, my-30, mx+30, my+30), fill=150); g = g.filter(ImageFilter.GaussianBlur(38)); im.paste(Image.new('RGB', (W, H), (190, 200, 235)), mask=g); d.ellipse((mx-20, my-20, mx+20, my+20), fill=(240, 236, 222)); 
for a, b_, s in ((-6, -5, 5), (6, 3, 4), (-1, 8, 3), (8, -8, 2)): d.ellipse((mx+a-s, my+b_-s, mx+a+s, my+b_+s), fill=(218, 214, 204))
for layer, (col, lo, hi, lit) in enumerate((((34, 33, 62), 3, 11, .22), ((20, 21, 42), 1.5, 8, .34))):
    x = 0
    while x < W:
        w = int(r.integers(22, 62)); h = r.uniform(lo, hi)*(.55+.45*np.sin(x/W*6.283*2+layer)**2); y = Y(h); d.rectangle((x, y, x+w, H), fill=col)
        if r.random() < .2: d.line((x+w//2, y-r.integers(6, 18), x+w//2, y), fill=col, width=2); d.point((x+w//2, y-12), fill=(255, 70, 60))
        for wy in range(y+4, Y(-2), 6):
            for wx in range(x+3, x+w-3, 5):
                if r.random() < lit: q = r.uniform(.45, 1); cc = ((255, 196, 120), (255, 224, 170), (150, 200, 255))[r.choice(3, p=(.6, .3, .1))]; d.rectangle((wx, wy, wx+1, wy+2), fill=tuple(int(v*q) for v in cc))
        x += w+int(r.integers(-6, 7))
a = np.asarray(im).astype('f4'); f = np.clip((-el-1)/4, 0, 1)*np.ones((1, W)); sea = mix((22, 26, 48), (10, 13, 28), np.clip((-el-1)/12, 0, 1)*np.ones((1, W))); a = a*(1-f[..., None])+sea*f[..., None]
Image.fromarray(a.astype('u1')).save(OUT+"/ciel.png")
N = 256; q = r.random((26, 2)); yy, xx = np.mgrid[0:N, 0:N]/N; D = np.sort(np.stack([np.hypot((xx-a+.5) % 1-.5, (yy-b+.5) % 1-.5) for a, b in q]), 0); e = D[1]-D[0]; k = np.clip(1-e/.09, 0, 1)**2.2
Image.fromarray((k*255).astype('u1')).save(OUT+"/caustique.png")
