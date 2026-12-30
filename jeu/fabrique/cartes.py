"""Jeu de 52 cartes de la maison : figures imprimees en trois encres a partir des portraits des habitues. python cartes.py ECRANS POLICES SORTIE"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps
from scipy.ndimage import gaussian_filter
ECR, POL, DST = sys.argv[1:4]; W, H = 192, 268; S = 3; w, h = W*S, H*S; g = np.random.default_rng(5); CO, RA = 8, 7
PAP, ROU, NOI, OR, BLEU = (246, 238, 219), (168, 34, 30), (30, 27, 32), (196, 142, 52), (28, 66, 84)
f = lambda n, t: ImageFont.truetype(f"{POL}/{n}.ttf", int(t*S))
def signe(d, k, x, y, r, c):   # 0 pique 1 coeur 2 carreau 3 trefle, dessines a la main
    x, y, r = x*S, y*S, r*S; P = lambda l: [(x+a*r, y+b*r) for a, b in l]
    if k == 2: t = np.linspace(0, 1, 14); q = []; co = [(0, -1.12), (.80, 0), (0, 1.12), (-.80, 0)]; [q.extend([((1-u)*co[i][0]+u*co[(i+1) % 4][0]-.10*np.sin(np.pi*u)*np.sign(co[i][0]+co[(i+1) % 4][0]), (1-u)*co[i][1]+u*co[(i+1) % 4][1]-.12*np.sin(np.pi*u)*np.sign(co[i][1]+co[(i+1) % 4][1])) for u in t]) for i in range(4)]; d.polygon(P(q), c); return
    if k == 3:
        for a, b in ((0, -.55), (-.52, .18), (.52, .18)): d.ellipse([x+(a-.46)*r, y+(b-.46)*r, x+(a+.46)*r, y+(b+.46)*r], c)
        d.polygon(P([(-.12, -.2), (.12, -.2), (.14, .5), (.40, 1.), (-.40, 1.), (-.14, .5)]), c); return
    t = np.linspace(0, 2*np.pi, 90); a = np.sin(t)**3*.98; b = -(13*np.cos(t)-5*np.cos(2*t)-2*np.cos(3*t)-np.cos(4*t))/15.2
    if k == 1: d.polygon(P(list(zip(a, b))), c)
    else: d.polygon(P(list(zip(a, -b*.92-.12))), c); d.polygon(P([(-.10, .1), (.10, .1), (.14, .55), (.42, 1.05), (-.42, 1.05), (-.14, .55)]), c)
NOMS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "V", "D", "R"]
POS = {2: [(0, -1), (0, 1)], 3: [(0, -1), (0, 0), (0, 1)], 4: [(-1, -1), (1, -1), (-1, 1), (1, 1)], 5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)], 6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)], 7: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1), (0, -.5)], 8: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1), (0, -.5), (0, .5)], 9: [(-1, -1), (1, -1), (-1, -.34), (1, -.34), (-1, .34), (1, .34), (-1, 1), (1, 1), (0, 0)], 10: [(-1, -1), (1, -1), (-1, -.34), (1, -.34), (-1, .34), (1, .34), (-1, 1), (1, 1), (0, -.67), (0, .67)]}
def gravure(nom, encre, cadre):   # portrait en encres pleines + trame de points, comme une carte imprimee
    im = Image.open(f"{ECR}/portrait_{nom}.jpg").convert("RGB"); z = np.asarray(im).astype('f4')/255; yy, xx = np.mgrid[:z.shape[0], :z.shape[1]]/400.-1; T = np.stack([xx**i*yy**j for i in range(5) for j in range(4)], -1); bo = (xx < -.93) & (yy < -.62) | (xx > .52) & (yy < .1) | (yy < -.86); k = np.linalg.lstsq(T[bo], z[bo], rcond=None)[0]; ma = gaussian_filter((np.abs(z-T@k).max(2) > .055).astype('f4'), 2) > .5
    ma = Image.fromarray(ma).convert("L").crop(cadre); im = im.crop(cadre); L = (w-int(74*S), int((h-int(26*S))/2)); im = ImageOps.fit(im, L, Image.LANCZOS, centering=(.5, 0)); ma = np.asarray(ImageOps.fit(ma, L, Image.BILINEAR, centering=(.5, 0))).astype('f4')/255; ma = gaussian_filter(ma, 1.2)[..., None]; a = np.asarray(im).astype('f4')/255; l = a@np.array([.3, .59, .11]); l = (l/np.percentile(l, 98))**.62; l = np.clip((l-gaussian_filter(l, 40)*.18)*1.16, 0, 1); sat = a.max(2)-a.min(2); fond = gaussian_filter(sat, 1)
    y, x = np.mgrid[:L[1], :L[0]]; c, s = np.cos(.5), np.sin(.5); tr = (np.cos((x*c+y*s)*2*np.pi/(2.0*S))*np.cos((-x*s+y*c)*2*np.pi/(2.0*S))+1)/2; n1 = gaussian_filter((l < .20+.0*tr).astype('f4'), .8); n2 = gaussian_filter((l < .22+.36*tr).astype('f4'), .7); teint = gaussian_filter(((a[..., 0]-a[..., 2] > .12) & (l > .16)).astype('f4'), 1.4)
    r = np.ones(L[::-1]+(3,), 'f4')*np.array(PAP)/255; ray = ((np.arctan2(y-L[1]*.5, x-L[0]*.5)*14/np.pi) % 1 > .5)[..., None]; r0 = np.where(ray, r, r*.45+np.array(encre)/255*.55); r = r*(1-teint[..., None]*.85)+np.array(OR)/255*teint[..., None]*.85; r = r*(1-n2[..., None]*.80)+np.array(encre)/255*n2[..., None]*.80; r = r*(1-n1[..., None])+np.array(NOI)/255*n1[..., None]; r = r0*(1-ma)+r*ma; return Image.fromarray((np.clip(r, 0, 1)*255).astype('u1'))
FIG = {"V": ("canard", (55, 195, 385, 535)), "D": ("chat", (110, 140, 420, 480)), "R": ("ours", (70, 125, 420, 485))}
def carte(k, v):
    im = Image.new("RGB", (w, h), PAP); d = ImageDraw.Draw(im); c = ROU if k in (1, 2) else NOI; n = NOMS[v]
    if v == 0: signe(d, k, W/2, H/2, 44, c); signe(d, k, W/2, H/2+1, 30, PAP); signe(d, k, W/2, H/2+1, 25, c)
    elif v < 10:
        for a, b in POS[v+1]:
            t = Image.new("L", (int(44*S), int(44*S)), 0); signe(ImageDraw.Draw(t), k, 22, 22, 15.5, 255); t = t.rotate(180) if b > .01 else t; im.paste(c, (int((W/2+a*34)*S-t.width/2), int((H/2+b*88)*S-t.height/2)), t)
    else:
        p = gravure(*[FIG[n][0], ROU if c == ROU else BLEU, FIG[n][1]]); x0 = (w-p.width)//2; im.paste(p, (x0, h//2-p.height)); im.paste(p.rotate(180), (x0, h//2)); b = Image.new("L", (w, h), 0); e = ImageDraw.Draw(b); e.line([(x0, h/2+20*S), (x0+p.width, h/2-20*S)], 255, int(9*S)); im.paste(c, (0, 0), b); b = Image.new("L", (w, h), 0); e = ImageDraw.Draw(b); [e.line([(x0, h/2+(20+q)*S), (x0+p.width, h/2+(-20+q)*S)], 255, int(1.6*S)) for q in (-2.6, 2.6)]; im.paste(OR, (0, 0), b)
        d.rectangle([x0, h//2-p.height, x0+p.width, h//2+p.height], outline=c, width=int(1.6*S)); signe(d, k, W/2-44+2, 34, 12, c)
    t = Image.new("L", (w, h), 0); e = ImageDraw.Draw(t); fo = f("sansita-noir-italique" if v > 9 else "sansita-gras", 34 if n != "10" else 29); e.text((17*S, 23*S), n, 255, font=fo, anchor="mm"); signe(e, k, 17, 49, 9.5, 255); im.paste(c, (0, 0), t); im.paste(c, (0, 0), t.rotate(180)); return im
def dos():   # vagues de la piscine et initiales de la maison
    im = Image.new("RGB", (w, h), PAP); d = ImageDraw.Draw(im); y, x = np.mgrid[:h, :w]/S; u = (x+3.4*np.sin(y*.21))*.36; v2 = (y*.9+3.*np.sin(x*.25))*.30; a = np.stack([np.full((h, w), q) for q in ROU], 2).astype('f4'); o = np.abs(np.sin(u))*np.abs(np.sin(v2)); a = np.where((o > .80)[..., None], np.array(PAP), a); a = np.where(((o > .42) & (o < .52))[..., None], np.array([214, 120, 88]), a); b = Image.fromarray(a.astype('u1')); m = Image.new("L", (w, h), 0); ImageDraw.Draw(m).rounded_rectangle([10*S, 10*S, w-10*S, h-10*S], 9*S, 255); im.paste(b, (0, 0), m); d.rounded_rectangle([10*S, 10*S, w-10*S, h-10*S], 9*S, outline=NOI, width=int(1.4*S))
    d.ellipse([w/2-37*S, h/2-37*S, w/2+37*S, h/2+37*S], PAP, NOI, int(1.4*S)); d.ellipse([w/2-33*S, h/2-33*S, w/2+33*S, h/2+33*S], ROU); d.text((w/2-1*S, h/2-1*S), "Ct", PAP, font=f("sansita-noir-italique", 40), anchor="mm"); return im
def joker():   # le cochon, seul a sourire
    im = Image.new("RGB", (w, h), PAP); d = ImageDraw.Draw(im); p = gravure("cochon", BLEU, (30, 110, 430, 530)); p2 = ImageOps.fit(p, (int(w*.78), int(h*.56)), Image.LANCZOS); x0, y0 = (w-p2.width)//2, int(h*.17); im.paste(p2, (x0, y0)); d.rectangle([x0, y0, x0+p2.width, y0+p2.height], outline=ROU, width=int(2*S)); d.text((w/2, h*.865), "Joker", ROU, font=f("sansita-noir-italique", 40), anchor="mm"); return im
A = Image.new("RGB", (CO*W, RA*H), PAP); l = [carte(k, v) for k in range(4) for v in range(13)]+[dos(), joker()]
for i, c in enumerate(l): A.paste(c.resize((W, H), Image.LANCZOS), (i % CO*W, i//CO*H))
a = np.asarray(A).astype('f4'); gr = gaussian_filter(g.normal(size=a.shape[:2]), 1.1); a = np.clip(a*(1+.022*(gr/gr.std())[..., None]), 0, 255); A = Image.fromarray(a.astype('u1')); A.save(DST+"/cartes.png"); print(A.size); np.dstack([np.asarray(A), np.full(a.shape[:2], 255, 'u1')]).astype('u1').tofile(f"{DST}/cartes_{A.width}x{A.height}.rgba")
