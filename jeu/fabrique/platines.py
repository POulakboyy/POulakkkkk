"""Relief et matieres du menu : platine de sonnettes en laiton brosse, plaque emaillee du titre, papier des etiquettes. python platines.py SORTIE POLICES"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, distance_transform_edt, zoom
DST, POL = sys.argv[1], sys.argv[2]; g = np.random.default_rng(11); PX = 3600
def bruit(h, w, s, a=1.): x = gaussian_filter(g.normal(size=(h, w)), s, mode='wrap'); return x/x.std()*a
def normale(H, px): gy, gx = np.gradient(H*px); return -gx, gy   # H en metres
def rr(X, Y, cx, cy, w, h, r): qx, qy = np.abs(X-cx)-w/2+r, np.abs(Y-cy)-h/2+r; return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0))+np.minimum(np.maximum(qx, qy), 0)-r
sm = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def sauver(nom, a): n = (np.clip(a, 0, 1)*255+.5).astype('u1'); n.tofile(f"{DST}/{nom}_{n.shape[1]}x{n.shape[0]}.rgba"); Image.fromarray(n[..., :3]).save(f"{DST}/{nom}.jpg", quality=92)
W, HT, RO, BA = .27, .088, .058, .024
for n in (4, 6, 7, 5, 8):
    Ht = HT+RO*n+BA; w, h = int(W*PX)//4*4, int(Ht*PX)//4*4; X, Y = np.meshgrid((np.arange(w)+.5)/PX-W/2, (np.arange(h)+.5)/PX); H = np.zeros((h, w)); ao = np.ones((h, w)); ro = np.full((h, w), .30); pat = np.zeros((h, w))
    d = rr(X, Y, 0, Ht/2, W-.012, Ht-.012, .008); H += -.0007*np.exp(-(d/.0009)**2); pat += .5*np.exp(-(d/.0016)**2)   # filet grave
    for sx in (-1, 1):   # quatre vis fendues
        for sy in (.0135, Ht-.0135):
            q = np.hypot(X-sx*(W/2-.0135), Y-sy); a = .5+sx*1.1+sy*9; t = (X-sx*(W/2-.0135))*np.sin(a)-(Y-sy)*np.cos(a); H += .0011*sm(.0052, .0040, q)-.0010*sm(.0009, .0005, np.abs(t))*(q < .0047)-.0004*np.exp(-((q-.0058)/.0006)**2); ao *= 1-.55*np.exp(-((q-.0056)/.0011)**2)-.6*(np.abs(t) < .0006)*(q < .0045); pat += .6*np.exp(-((q-.006)/.0014)**2)
    for i in range(-9, 10):   # grille du haut-parleur
        for j in range(-4, 5):
            x, y = i*.0078+(j % 2)*.0039, .044+j*.0066
            if (x/.074)**2+((y-.044)/.030)**2 > 1: continue
            q = np.hypot(X-x, Y-y); k = sm(.0024, .0016, q); H -= .0016*k; ao *= 1-.96*k; ro += .4*k; pat += .25*np.exp(-((q-.0026)/.0008)**2)
    for i in range(n):
        y = HT+RO*(i+.5); q = rr(X, Y, -.031, y, .176, .046, .003); H += .0010*(sm(.0028, .0012, q)-sm(.0002, -.0012, q)*1.9); ao *= 1-.6*np.exp(-((q-.0030)/.0012)**2); pat += .4*np.exp(-((q-.0032)/.0012)**2)
        q = np.hypot(X-.098, Y-y); H += .0009*(sm(.0225, .0208, q)); ao *= 1-.55*np.exp(-((q-.0232)/.0014)**2); pat += .45*np.exp(-((q-.0236)/.0016)**2)
    br = gaussian_filter(g.normal(size=(h, w)), (.55, 60), mode='wrap'); br /= br.std(); tache = bruit(h, w, 60)*.5+bruit(h, w, 14)*.25; doigt = sm(.6, 1.6, bruit(h, w, 34)); pat = np.clip(pat*(.7+.3*tache)+sm(.7, 2., tache)*.35, 0, 1); H += br*.0000028; ray = sm(3.3, 3.8, gaussian_filter(g.normal(size=(h, w)), (.4, 11), mode='wrap')/gaussian_filter(g.normal(size=(h, w)), (.4, 11)).std()); H -= ray*.00002
    nx, ny = normale(H, PX); sauver(f"plat{n}a", np.dstack([np.clip(nx*.33+.5, 0, 1), np.clip(ny*.33+.5, 0, 1), np.clip(ro+doigt*.10+pat*.22+br*.012, .08, 1), ao])); C = np.array([.86, .63, .30])*(1-pat[..., None]*.72)+np.array([.10, .075, .05])*pat[..., None]*.72; sauver(f"plat{n}b", np.dstack([np.clip(C*(1+.05*br[..., None]*.4), 0, 1)**(1/2.2), 1-pat*.55]))
# plaque de rue emaillee : bleu, lettres creme epaisses, eclats autour des vis
w, h = 1400, 640; P = w/.36; SS = 2; im = Image.new("L", (w*SS, h*SS), 0); d = ImageDraw.Draw(im); f = ImageFont.truetype(POL+"/sansita-noir-italique.ttf", 282*SS); d.text((w*SS//2-10*SS, h*SS//2-8*SS), "Chez toi", 255, font=f, anchor="mm"); let = np.asarray(im.resize((w, h), Image.LANCZOS))/255.
X, Y = np.meshgrid((np.arange(w)+.5-w/2)/P, (np.arange(h)+.5-h/2)/P); hh = h/P; b = rr(X, Y, 0, 0, .36, hh, .012); fil = sm(.0014, .0008, np.abs(b+.0105)-.0012+.0009); ecl = 0; H = -.0022*sm(-.02, .0, b)**2
for sx in (-1, 1): q = np.hypot(X-sx*.158, Y)+bruit(h, w, 7, .0011)+bruit(h, w, 2, .0004); ecl = np.maximum(ecl, sm(.0125, .0118, q)); v = np.hypot(X-sx*.158, Y); a = X-sx*.158; H += .0018*sm(.0068, .0050, v)-.0012*sm(.0012, .0007, np.abs(a*.8+Y*.6))*(v < .0055)
for cx, cy, r in ((.168, .070, .008), (-.171, -.071, .006), (.06, .0815, .004), (-.10, -.082, .0035)): ecl = np.maximum(ecl, sm(r, r*.9, np.hypot(X-cx, Y-cy)+bruit(h, w, 5, .0010)))
cr = np.clip(let+fil, 0, 1); epais = gaussian_filter(cr, 5)*.00050+gaussian_filter(cr, 2)*.00018; H = H+epais*(1-ecl)+bruit(h, w, 26, .00006)-gaussian_filter(ecl, 1.2)*.0007; nx, ny = normale(H, P); mo = bruit(h, w, 40)*.5+bruit(h, w, 9)*.2
bl = np.array([.020, .075, .235])*(1+.10*mo[..., None]); cm = np.array([.88, .83, .69])*(1+.03*mo[..., None]); rouille = np.array([.16, .055, .022])*(1+.45*bruit(h, w, 3)[..., None]*.6); C = bl*(1-cr[..., None])+cm*cr[..., None]; coule = sm(.35, 1.4, gaussian_filter(np.roll(ecl, 26, 0), (26, 3))*3)*.45; C = C*(1-coule[..., None])+np.array([.30, .13, .05])*coule[..., None]; vis = np.maximum.reduce([sm(.0066, .0058, np.hypot(X-s*.158, Y)) for s in (-1, 1)]); C = C*(1-ecl[..., None])+np.clip(rouille, .01, 1)*ecl[..., None]; C = C*(1-vis[..., None])+np.array([.42, .38, .32])*vis[..., None]
sauver("titrea", np.dstack([np.clip(nx*.33+.5, 0, 1), np.clip(ny*.33+.5, 0, 1), np.clip(.10+ecl*.65-vis*.3+.03*mo, .05, 1), np.clip(1-.4*np.exp(-((np.abs(X)-.158)**2+Y**2)/.00012), 0, 1)])); sauver("titreb", np.dstack([np.clip(C, 0, 1)**(1/2.2), 1-vis]))
# papier d'etiquette jauni
w, h = 704, 184; F = sum(gaussian_filter(g.normal(size=(h, w)), s, mode='wrap')*s for s in (.7, 2, 6)); F /= F.std(); X, Y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h)); bo = np.maximum(np.abs(X)**14, np.abs(Y)**6); sauver("papier", np.dstack([np.array([.90, .84, .70])*(1+.022*F[..., None]-.16*bo[..., None])+np.array([.0, -.012, -.05])*sm(.5, 2, bruit(h, w, 30))[..., None], np.ones((h, w))]))
