"""La carte routiere en papier : relief, bois, champs, routes, ville, pliures. python carte.py MONDE SORTIE.jpg (MONDE : dossier rempli par monde.py)"""
import sys, json, math, numpy as np, cv2
from scipy.ndimage import gaussian_filter, map_coordinates
from PIL import Image, ImageDraw, ImageFont
M, DST = sys.argv[1:3]; ICI = __file__.rsplit("/", 2)[0]; z = np.load(M+"/reliefs.npz"); X0, X1, Z0, Z1 = z["cadre"]; H = z["H"]; J = json.load(open(ICI+"/donnees/monde.json")); R = {k: np.array(v["p"], 'f8')[:, [0, 2]] for k, v in J["routes"].items()}; rg = np.random.default_rng(5)
N = 2048; Q = 2; G = N*Q; ech = G/(X1-X0); px = lambda q: np.round((np.atleast_2d(q)-(X0, Z0))*ech*16).astype('i4'); pt = lambda x, y: (float((x-X0)*ech), float((y-Z0)*ech))
v, u = np.mgrid[0:G, 0:G].astype('f4')*(H.shape[0]-1)/(G-1); h = gaussian_filter(H, 2.2); HH = cv2.resize(h, (G, G), interpolation=cv2.INTER_CUBIC); lisse = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
rgb = lambda t: np.array([int(t[i:i+2], 16) for i in (0, 2, 4)], 'f4'); im = np.ones((G, G, 3), 'f4')*rgb("f1e8cd"); mel = lambda a, c, k: a+(rgb(c)-a)*np.clip(k, 0, 1)[..., None]
bruit = lambda s, g: (lambda b: (b-b.mean())/b.std())(cv2.resize(gaussian_filter(np.random.default_rng(g).standard_normal((G//8, G//8)), s), (G, G), interpolation=cv2.INTER_CUBIC))
# altitude : du vert pale de la plaine a l'ocre des sommets
for a, b, c, k in ((-66, -40, "e6e3bd", .9), (-40, 5, "ecdcae", .85), (5, 90, "e2c694", .8), (90, 200, "cfa878", .75)): im = mel(im, c, lisse(a, b, HH)*k)
# les champs, a peine teintes
T = np.fromfile(M+"/terres_2048x2048.rgba", 'u1').reshape(N, N, 4); C = cv2.resize(T[..., 0], (G, G), interpolation=cv2.INTER_NEAREST)//32
for i, c in ((1, "cfd8a0"), (2, "ecd98e"), (3, "d9c4a0"), (4, "f0dd6e"), (5, "e8d8a4"), (6, "c4d69a")): im = mel(im, c, (C == i)*.55)
tb = cv2.morphologyEx(C, cv2.MORPH_GRADIENT, np.ones((3, 3), 'u1')) > 0; im = mel(im, "a89a64", cv2.GaussianBlur(tb.astype('f4'), (0, 0), .8)*.35)
# les bois : densite des vrais arbres, puis un semis de petits feuillus dessines
A = z["arbres"]; ax = ((A[:, 0]-X0)*ech).astype(int).clip(0, G-1); az = ((A[:, 2] if A[:, 2].min() < -200 else A[:, 1])-Z0)*ech; az = az.astype(int).clip(0, G-1); D = np.zeros((G//4, G//4), 'f4'); np.add.at(D, (az//4, ax//4), 1); D = (gaussian_filter(D, 5) > .045).astype('u1'); D = cv2.morphologyEx(cv2.morphologyEx(D, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (47, 47))); D = cv2.resize(gaussian_filter(D.astype('f4'), 3), (G, G), interpolation=cv2.INTER_CUBIC); bois = lisse(.44, .56, D); im = mel(im, "a9c48a", bois*.9); lb = cv2.morphologyEx((bois > .5).astype('u1'), cv2.MORPH_GRADIENT, np.ones((3, 3), 'u1')).astype('f4'); im = mel(im, "6f9058", cv2.GaussianBlur(lb, (0, 0), 1.)*.8)
# ombre du relief, lumiere au nord-ouest
gy, gx = np.gradient(HH, 1/ech); o = (-gx*-.7-gy*-.7); o = o/np.sqrt(1+gx**2+gy**2); im *= (1+np.clip(o, -.55, .5)*np.where(o < 0, .75, .30))[..., None]
# la mer et le lac : bleu imprime, liseres
X, Z = np.meshgrid(np.linspace(X0, X1, G), np.linspace(Z0, Z1, G)); mer = (HH < J["mer"]) & (X < -900); lac = (HH < J["lac"]) & (((X-960)/1.25)**2+(Z-1130)**2 < 296**2); eau = (mer | lac).astype('u1'); d = cv2.distanceTransform(eau, cv2.DIST_L2, 5)/Q
im = np.where(eau[..., None] > 0, rgb("b9d6dc")-(rgb("b9d6dc")-rgb("8fbccb"))*lisse(10, 220, d)[..., None], im)
for k in (3, 9, 17, 27, 40): im = mel(im, "4d86a0", np.exp(-((d-k)/.9)**2)*eau*(.75-.013*k))
bd = cv2.morphologyEx(eau, cv2.MORPH_GRADIENT, np.ones((3, 3), 'u1')).astype('f4'); im = mel(im, "2f5f78", cv2.GaussianBlur(bd, (0, 0), 1.2)*1.6)
# les courbes de niveau, tous les 10 m, une maitresse tous les 50
g = np.hypot(gx, gy)/ech+1e-5
for pas, ep, k in ((10, 1.0, .50), (50, 1.9, .75)): e = np.abs((HH+pas/2) % pas-pas/2)/g; im = mel(im, "a8703c", np.clip(ep+.5-e, 0, 1)*k*(1-eau)*lisse(.012, .05, np.hypot(gx, gy)))
im = im.clip(0, 255).astype('u1').copy(); rnd = np.random.default_rng(4)
for i in rnd.permutation(len(ax))[:9000]:
    x, y = ax[i], az[i]
    if bois[y, x] < .75 or rnd.random() < .35: continue
    r = rnd.uniform(4.5, 7); q = (int(x*16), int(y*16)); cv2.circle(im, (q[0]+20, q[1]+24), int(r*16), (120, 150, 96), -1, cv2.LINE_AA, 4); cv2.circle(im, q, int(r*16), (150, 182, 118), -1, cv2.LINE_AA, 4); cv2.ellipse(im, q, (int(r*16), int(r*16)), 0, 0, 180, (72, 104, 58), 2, cv2.LINE_AA, 4)
trait = lambda q, c, w: cv2.polylines(im, [px(q)], False, tuple(int(k) for k in rgb(c)), int(round(w)), cv2.LINE_AA, 4)
# la ville : pates de maisons rosees, rues blanches
a, b, c_, d_ = J["ville"]; cv2.rectangle(im, tuple(px((a-14, c_-14))[0]), tuple(px((b+14, d_+14))[0]), (233, 214, 190), -1, cv2.LINE_AA, 4)
for q in J["blocs"].values(): q = [q[0]+3, q[1]-3, q[2]+3, q[3]-3, q[4]]; cv2.rectangle(im, tuple(px((q[0], q[2]))[0]), tuple(px((q[1], q[3]))[0]), (214, 148, 122) if q[4] == '' else (168, 196, 138), -1, cv2.LINE_AA, 4); cv2.rectangle(im, tuple(px((q[0], q[2]))[0]), tuple(px((q[1], q[3]))[0]), (120, 66, 52), 2, cv2.LINE_AA, 4)
for q in J["col"]:   # chaque batiment a sa vraie place
    if not (a < q[0] < b and c_ < q[2] < d_) and q[3] < 60 and q[5] < 60 and min(q[3], q[5]) > 2.5: cv2.fillPoly(im, [px([(q[0]+sx*q[3]*math.cos(q[6])+sy*q[5]*math.sin(q[6]), q[2]-sx*q[3]*math.sin(q[6])+sy*q[5]*math.cos(q[6])) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))])], (96, 52, 44), cv2.LINE_AA, 4)
p = J["piste"]; w = np.array([(p[0]-p[2], p[1]-p[3]), (p[0]+p[2], p[1]-p[3]), (p[0]+p[2], p[1]+p[3]), (p[0]-p[2], p[1]+p[3])]); cv2.fillPoly(im, [px(w)], (186, 180, 170), cv2.LINE_AA, 4); cv2.polylines(im, [px(w)], True, (70, 64, 60), 3, cv2.LINE_AA, 4)
for i in np.arange(p[0]-p[2]+20, p[0]+p[2]-20, 34): trait([(i, p[1]), (i+18, p[1])], "ffffff", 4)
# les routes : filet sombre, couleur dedans ; la grande boucle en rouge, le reste en jaune
sys.path.insert(0, ICI+"/fabrique"); rue = []; HX, HY, RC, CX, CZ = 62., 20., 14., 0., 38.5
for i in range(97):
    t = i/96*2*math.pi; x, y = math.cos(t), math.sin(t); n = 6; k = (abs(x)**n+abs(y)**n)**(-1/n); rue.append((CX+x*k*HX, CZ+y*k*HY))
R["rue"] = np.array(rue); R["e"] = np.array([(57.9, 22.6), (69, 13.2), (88, 10)]); R["o"] = np.array([(-57.9, 54.4), (-69, 64.6), (-88, 70)]); GR = ("littoral", "plaine", "col"); sous = np.array([(q[0], q[2]) for q in J["tunnel"]]); K = [(k, "d8492e", 13) if k in GR else (k, "f2c230", 10) for k in R]
for k, c, l in K: trait(R[k], "3a2a24", l+6)
for k, c, l in K: trait(R[k], c, l)
for k, c, l in K:
    if k in GR: trait(R[k], "f3b49a", 3)
trait(sous, "f1e4c8", 14)
for i in range(0, len(sous)-3, 6): trait(sous[i:i+4], "d8492e", 6)
for e, n in ((sous[0], sous[1]-sous[0]), (sous[-1], sous[-2]-sous[-1])): n = n/np.linalg.norm(n); n = np.array((-n[1], n[0])); trait([e-n*13, e+n*13], "2a1c18", 7)
for s in J["sites"]: x, y = pt(s[1]+3, s[2]-1); cv2.rectangle(im, (int(x-11), int(y-10)), (int(x+11), int(y+10)), (160, 38, 26), -1, cv2.LINE_AA); cv2.rectangle(im, (int(x-11), int(y-10)), (int(x+11), int(y+10)), (50, 20, 16), 3, cv2.LINE_AA)
# ---------------------------------------------------------------- les lettres
I = Image.fromarray(im); dr = ImageDraw.Draw(I); po = lambda n, t: ImageFont.truetype(ICI+"/polices/"+n+".ttf", t)
def mot(x, y, t, f, c, an=0., ha="m", halo=(244, 236, 212)):
    a = dr.textbbox((0, 0), t, font=f, stroke_width=7); w, h_ = a[2]-a[0]+20, a[3]-a[1]+34; k = Image.new("RGBA", (w, h_), (0, 0, 0, 0)); ImageDraw.Draw(k).text((10-a[0], 10-a[1]), t, font=f, fill=c+(255,), stroke_width=7 if halo else 0, stroke_fill=(halo or c)+(215 if halo else 0,)); ImageDraw.Draw(k).text((10-a[0], 10-a[1]), t, font=f, fill=c+(255,)); k = k.rotate(an, Image.BICUBIC, True); ox = {"m": k.width/2, "l": 0, "r": k.width}[ha]; I.paste(k, (int(x-ox), int(y-k.height/2)), k)
F = po("sansita-gras", 82); PL = {"La plage": (60, -2, "l"), "La falaise": (0, -76, "m"), "Le port": (-20, 72, "m"), "L'aérodrome": (0, -78, "m"), "Le lac": (0, 72, "m"), "Les pins": (10, -76, "m"), "Les sapins": (30, -74, "m")}
for s in J["sites"]: x, y = pt(s[1], s[2]); a = PL.get(s[0], (0, -74, "m")); mot(x+a[0], y+a[1], s[0], F, (58, 26, 20), 0, a[2])
x, y = pt(-150, -1085); mot(x, y, "La ville", po("sansita-gras", 116), (40, 20, 16)); x, y = pt(0, 122); mot(x, y, "Le quartier", po("sansita-gras", 88), (40, 20, 16))
bl = (38, 92, 120); f = po("sansita-noir-italique", 118); mot(*pt(-1985, 330), "La mer", f, bl, 78, halo=None); mot(*pt(960, 1112), "Le lac", po("sansita-noir-italique", 72), bl, 0, halo=None)
br = (122, 74, 34); mot(*pt(1640, -330), "Les hauteurs", po("sansita-noir-italique", 92), br, -78, halo=(226, 200, 158)); ve = (52, 92, 44); mot(*pt(770, 300), "Bois des pins", po("sansita-noir-italique", 76), ve, -22, halo=(178, 204, 148)); mot(*pt(-420, 600), "Bois du bas", po("sansita-noir-italique", 70), ve, 34, halo=(178, 204, 148)); mot(*pt(650, -930), "Les grands sapins", po("sansita-noir-italique", 70), ve, 8, halo=(178, 204, 148)); q = sous[len(sous)//2]; mot(*pt(q[0]+48, q[1]), "tunnel", po("sansita", 56), (58, 26, 20), 0, "l")
# titre, echelle, rose des vents
x, y = pt(-2120, 1500); dr.rounded_rectangle((x, y, x+920, y+470), 14, (246, 238, 214), (58, 26, 20), 7); dr.rounded_rectangle((x+16, y+16, x+904, y+454), 8, None, (58, 26, 20), 2); t = po("sansita-noir-italique", 116); dr.text((x+460, y+100), "Les environs", font=t, fill=(168, 40, 28), anchor="mm"); dr.text((x+460, y+196), "Carte routière et des fêtes", font=po("sansita", 52), fill=(58, 26, 20), anchor="mm")
l = 250*ech; a, b = x+460-l, y+330
for i in range(4): dr.rectangle((a+i*l/2, b, a+(i+1)*l/2, b+18), (58, 26, 20) if i % 2 == 0 else (246, 238, 214), (58, 26, 20), 3)
for i, s in enumerate(("0", "250 m", "500 m")): dr.text((a+i*l, b+54), s, font=po("sansita", 40), fill=(58, 26, 20), anchor="mm")
x, y = pt(-1930, -1720); r = 190; dr.ellipse((x-r*.62, y-r*.62, x+r*.62, y+r*.62), None, bl, 4); dr.ellipse((x-r*.56, y-r*.56, x+r*.56, y+r*.56), None, bl, 2)
for i in list(range(1, 8, 2))+[0, 2, 4, 6]:
    a = i*math.pi/4-math.pi/2; l = r*(1. if i % 2 == 0 else .58); w = r*.13; b_, c1, c2 = (x+math.cos(a)*l, y+math.sin(a)*l), (x+math.cos(a-math.pi/4)*w, y+math.sin(a-math.pi/4)*w), (x+math.cos(a+math.pi/4)*w, y+math.sin(a+math.pi/4)*w); dr.polygon((b_, c1, (x, y)), (168, 40, 28) if i == 0 else bl); dr.polygon((b_, c2, (x, y)), (246, 238, 214), bl)
dr.text((x, y-r-46), "N", font=po("sansita-gras", 76), fill=(168, 40, 28), anchor="mm")
# ---------------------------------------------------------------- le papier : marge, pliures, usure
im = cv2.resize(np.asarray(I), (N, N), interpolation=cv2.INTER_AREA).astype('f4'); m = 34; e = np.minimum.reduce([np.arange(N)[None].repeat(N, 0), np.arange(N)[::-1][None].repeat(N, 0), np.arange(N)[:, None].repeat(N, 1), np.arange(N)[::-1][:, None].repeat(N, 1)]).astype('f4')
im = np.where((e < m)[..., None], rgb("f4ecd6"), im); im = mel(im, "3a1a14", ((np.abs(e-m) < 2.2) | (np.abs(e-m+8) < .8))*1.)
b1 = cv2.resize(gaussian_filter(rg.standard_normal((N//2, N//2)), 1.), (N, N)); b2 = cv2.resize(gaussian_filter(rg.standard_normal((N//8, N//8)), 9.), (N, N), interpolation=cv2.INTER_CUBIC); im *= (1+b1/b1.std()*.012+b2/b2.std()*.022)[..., None]
xs = np.arange(N, dtype='f4'); pli = np.zeros((N, N), 'f4'); us = np.zeros((N, N), 'f4')
for ax_, n in ((1, 6), (0, 4)):
    for i in range(1, n):
        o_ = N*i/n; w = gaussian_filter(rg.standard_normal(N), 60)*14; d = (xs[None]-o_-w[:, None]*.3) if ax_ == 1 else (xs[:, None]-o_-w[None]*.3); s = 1 if i % 2 else -1; pli += s*(np.exp(-((d-5)/9)**2)*.10-np.exp(-((d+5)/9)**2)*.09)+np.sign(d)*s*np.exp(-np.abs(d)/95)*.045; us = np.maximum(us, np.exp(-(d/1.7)**2)*(.35+.45*(b1/b1.std() > .1)))
im *= (1+pli)[..., None]; im = mel(im, "fbf4e2", us)
for i in range(1, 6):
    for j in range(1, 4): d = np.hypot(xs[None]-N*i/6, xs[:, None]-N*j/4); im = mel(im, "fdf8ea", np.exp(-(d/7)**2)*.9)
cx, cy, r = N*.80, N*.115, 92; d = np.hypot(xs[None]-cx, xs[:, None]-cy); im *= (1-np.exp(-((d-r)/3.2)**2)*np.clip(.55+b2/b2.std()*.28, 0, 1)*.30-(d < r)*.03)[..., None]**np.array((.7, 1., 1.6))   # une tasse est passee par la
cv2.imwrite(DST, im.clip(0, 255).astype('u1')[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 88]); print("carte", im.shape, len(A), "arbres")
