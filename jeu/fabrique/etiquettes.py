"""Emballages du night shop : une planche de 32 etiquettes imprimees (marques inventees). python etiquettes.py SORTIE POLICES
Couleurs premultipliees. Alpha faible = on garde la couleur du carton ou du verre dessous, teintee produit par produit dans le jeu."""
import sys, math, random, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
DST, POL = sys.argv[1], sys.argv[2]; r = random.Random(5); C = 256; planche = Image.new("RGBA", (C*8, C*4))
CREME, NOIR, ROUGE, JAUNE, BLEU, VERT, ROSE, BRUN = "#f6ecd6", "#241a16", "#c8321f", "#f2b632", "#1f5f8f", "#2f7d4c", "#e98aa0", "#7a4526"
def police(n, t): return ImageFont.truetype(f"{POL}/{n}.ttf", t)
def titre(d, txt, x, y, l, h, coul, n="sansita-noir-italique", bord=None):   # le plus grand possible dans la place donnee
    li = txt.split("|"); t = 220
    while t > 12:
        f = police(n, t); b = [d.textbbox((0, 0), s, font=f) for s in li]
        if max(q[2]-q[0] for q in b) <= l and len(li)*t*.92 <= h: break
        t -= 3
    for i, s in enumerate(li): d.text((x, y+(i-(len(li)-1)/2)*t*.92), s, font=f, fill=coul, anchor="mm", stroke_width=int(t*.07) if bord else 0, stroke_fill=bord)
def ic(d, k, x, y, s):
    e = lambda a, b, c, q, f, **o: d.ellipse((x+a*s, y+b*s, x+c*s, y+q*s), fill=f, **o); p = lambda l, f: d.polygon([(x+a*s, y+b*s) for a, b in l], fill=f)
    if k == "chips":
        for a, b in ((-.5, .1), (.1, -.35), (.25, .25)): e(a-.42, b-.3, a+.42, b+.3, "#e2a63a"); e(a-.34, b-.23, a+.34, b+.2, "#f4cf6b"); [e(a+u-.03, b+v-.03, a+u+.03, b+v+.03, "#b87420") for u, v in ((-.15, 0), (.1, -.1), (.12, .1))]
    if k == "poisson": e(-.7, -.33, .45, .33, "#8fb6c4"); p([(.35, 0), (.85, -.35), (.85, .35)], "#6d98a8"); e(-.6, -.3, .3, .02, "#b5d3dc"); e(-.5, -.14, -.34, .02, NOIR)
    if k == "lune": e(-.6, -.6, .6, .6, "#f7dc8a"); e(-.28, -.72, .82, .42, "#1c2748")
    if k == "etoile": p([(math.sin(i*math.pi/5)*(.75 if i % 2 == 0 else .32), -math.cos(i*math.pi/5)*(.75 if i % 2 == 0 else .32)) for i in range(10)], JAUNE)
    if k == "tomate": e(-.6, -.45, .6, .6, ROUGE); e(-.42, -.32, -.05, .02, "#e8694f"); p([(0, -.35), (-.35, -.62), (-.08, -.5), (0, -.78), (.08, -.5), (.35, -.62)], VERT)
    if k == "chat": p([(-.55, -.1), (-.5, -.75), (-.12, -.45)], "#e8963a"); p([(.55, -.1), (.5, -.75), (.12, -.45)], "#e8963a"); e(-.6, -.5, .6, .55, "#e8963a"); e(-.32, -.12, -.12, .12, NOIR); e(.12, -.12, .32, .12, NOIR); p([(-.08, .16), (.08, .16), (0, .26)], ROSE)
    if k == "feu": p([(0, -.85), (.45, -.1), (.5, .35), (.2, .65), (-.2, .65), (-.5, .35), (-.4, -.05), (-.15, -.2)], "#e2541f"); p([(0, -.2), (.25, .25), (.12, .6), (-.12, .6), (-.25, .25)], JAUNE)
    if k == "feuille": p([(0, -.8), (.45, -.3), (.42, .25), (0, .6), (-.42, .25), (-.45, -.3)], VERT); d.line((x, y-.6*s, x, y+.85*s), fill="#1c5230", width=max(2, int(s*.07)))
    if k == "tasse": d.rounded_rectangle((x-.5*s, y-.2*s, x+.35*s, y+.55*s), .14*s, fill=CREME); d.arc((x+.2*s, y-.05*s, x+.65*s, y+.4*s), -90, 90, fill=CREME, width=max(3, int(s*.1))); [d.arc((x+(a-.12)*s, y-.75*s, x+(a+.12)*s, y-.3*s), 90, 270, fill=CREME, width=max(2, int(s*.06))) for a in (-.25, .1)]
    if k == "bulles": [(e(a-q, b-q, a+q, b+q, "#dff1f6"), e(a-q*.5, b-q*.6, a-q*.1, b-q*.2, "#ffffff")) for a, b, q in ((-.3, .15, .38), (.32, -.1, .28), (-.05, -.5, .18), (.35, .42, .17))]
    if k == "citron": e(-.65, -.42, .65, .42, "#f3cf3a"); p([(.5, -.18), (.85, 0), (.5, .18)], "#f3cf3a"); e(-.45, -.3, .1, .02, "#fae58a")
    if k == "raisin": [e(a-.17, b-.17, a+.17, b+.17, "#6d3a86") for a, b in ((-.34, -.2), (0, -.2), (.34, -.2), (-.17, .1), (.17, .1), (0, .4))]; p([(0, -.35), (.35, -.7), (.05, -.72)], VERT)
def rayons(d, w, h, x, y, a, n=22): R = w+h; [d.polygon([(x, y), (x+R*math.cos(2*math.pi*i/n), y+R*math.sin(2*math.pi*i/n)), (x+R*math.cos(2*math.pi*(i+.5)/n), y+R*math.sin(2*math.pi*(i+.5)/n))], fill=a) for i in range(n)]
def soleil(d, w, h, t, i, q, a=CREME): rayons(d, w, h, w/2, h*.62, a+"66"); R = min(w, h)*.36; d.ellipse((w/2-R, h*.66-R, w/2+R, h*.66+R), fill=a); ic(d, i, w/2, h*.66, R*.8); titre(d, t, w/2, h*.19, w*.86, h*.30, CREME if a != CREME else NOIR, bord=NOIR if a != CREME else CREME); d.rectangle((0, h*.93, w, h), fill=NOIR); titre(d, q, w/2, h*.965, w*.8, h*.05, CREME, "machine")
def bandeau(d, w, h, t, i, q, a=ROUGE): d.polygon([(0, h*.30), (w, h*.16), (w, h*.50), (0, h*.64)], fill=CREME); d.polygon([(0, h*.27), (w, h*.13), (w, h*.16), (0, h*.30)], fill=a); d.polygon([(0, h*.64), (w, h*.50), (w, h*.53), (0, h*.67)], fill=a); titre(d, t, w/2, h*.40, w*.84, h*.24, a); ic(d, i, w*.5, h*.80, min(w, h)*.20); titre(d, q, w/2, h*.07, w*.7, h*.06, CREME, "machine")
def rayures(d, w, h, t, i, q, a=BLEU):
    for k in range(9): d.rectangle((w*k/9, 0, w*(k+.5)/9, h), fill=CREME)
    d.rounded_rectangle((w*.09, h*.12, w*.91, h*.88), min(w, h)*.06, fill=a, outline=CREME, width=max(3, int(w*.015))); titre(d, t, w/2, h*.33, w*.68, h*.32, CREME); ic(d, i, w/2, h*.65, min(w, h)*.19); titre(d, q, w/2, h*.83, w*.6, h*.05, CREME, "machine")
def vague(d, w, h, t, i, q, a=CREME): d.polygon([(0, h)]+[(w*k/40, h*(.52+.06*math.sin(k/40*7))) for k in range(41)]+[(w, h)], fill=a); d.line([(w*k/40, h*(.50+.06*math.sin(k/40*7))) for k in range(41)], fill=JAUNE, width=int(h*.025)); titre(d, t, w/2, h*.26, w*.86, h*.36, CREME, bord=NOIR); ic(d, i, w/2, h*.77, min(w, h)*.20); titre(d, q, w/2, h*.955, w*.7, h*.05, NOIR, "machine")
def sobre(d, w, h, t, i, q, a=CREME): d.rectangle((0, h*.06, w, h*.94), fill=a); d.rectangle((0, h*.10, w, h*.115), fill=NOIR); d.rectangle((0, h*.885, w, h*.90), fill=NOIR); ic(d, i, w/2, h*.34, min(w, h)*.20); titre(d, t, w/2, h*.66, w*.80, h*.24, NOIR, "sansita-gras"); titre(d, q, w/2, h*.83, w*.7, h*.06, ROUGE, "machine")
E_ = [  # 0-6 : boites hautes | 7-15 : moyennes | 16-22 : larges | 23-31 : bouteilles et bocaux
    (soleil, "Céréales|du soir", "lune", "croquantes", "#1c2748"), (bandeau, "Spaghetti|trop cuits", "tomate", "500 g environ", ROUGE), (rayures, "Biscuits|cassés", "etoile", "déjà faits", BLEU), (vague, "Riz|tout seul", "feuille", "colle bien", CREME), (soleil, "Lessive|du lundi", "bulles", "ou du mardi", CREME), (sobre, "Café|trop fort", "feu", "dort jamais", CREME), (rayures, "Thé|froid", "tasse", "oublié", VERT),
    (soleil, "Chips|molles", "chips", "sachet ouvert", CREME), (bandeau, "Croq'|minou", "chat", "goût voisin", BRUN), (vague, "Lait|en poudre", "etoile", "ça mousse", CREME), (rayures, "Piment|gentil", "feu", "menteur", ROUGE), (sobre, "Savon|sale", "bulles", "lave un peu", CREME), (bandeau, "Tisane|de fête", "feuille", "sachets", VERT), (soleil, "Nuit|blanche", "lune", "24 dragées", "#1c2748"), (rayures, "Purée|vite", "etoile", "3 minutes", BRUN), (vague, "Sel|sucré", "citron", "au choix", CREME),
    (bandeau, "Thon perdu", "poisson", "retrouvé ici", BLEU), (soleil, "Sardines", "poisson", "serrées", CREME), (rayures, "Miettes", "chips", "de quoi ?", ROUGE), (sobre, "Pâté du chef", "chat", "il a goûté", CREME), (vague, "Olives", "feuille", "avec noyaux", CREME), (bandeau, "Mouchoirs", "bulles", "doux et tristes", BLEU), (rayures, "Raviolis", "tomate", "carrés", VERT),
    (sobre, "Sirop|louche", "feuille", "menthe ?", CREME), (vague, "Cola|tiède", "bulles", "secouer fort", CREME), (sobre, "Jus|d'hier", "citron", "pressé", "#f7e6a8"), (rayures, "Limonade|plate", "citron", "sans bulles", BLEU), (sobre, "Rosé|du soir", "raisin", "bien frais", "#f3cbd0"), (bandeau, "Tonic|mou", "bulles", "1 litre", VERT), (soleil, "Huile de|coude", "etoile", "frotter", CREME), (sobre, "Vin de|table basse", "raisin", "mis en verre", CREME), (vague, "Bonbons|durs", "etoile", "très durs", CREME)]
for n, (f, t, i, q, a) in enumerate(E_):
    w, h = (330, 800) if n < 7 else (560, 740) if n < 16 else (840, 630) if n < 23 else (760, 720); im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im, "RGBA"); f(d, w, h, t, i, q, a)
    if f in (bandeau, sobre): x, y = w*.70, h*.955; d.rectangle((x-4, y-h*.03, w*.95, y+h*.025), fill=CREME); [d.rectangle((x+k*w*.012, y-h*.022, x+k*w*.012+r.choice((1, 2, 3)), y+h*.018), fill=NOIR) for k in range(18)]
    planche.paste(im.resize((C, C), Image.LANCZOS), ((n % 8)*C, (n//8)*C))
a = np.asarray(planche).astype("f4"); g = np.random.default_rng(3).normal(0, 1, a.shape[:2]); g = np.asarray(Image.fromarray((g*30+128).clip(0, 255).astype("u1")).filter(ImageFilter.GaussianBlur(1.2))).astype("f4")-128
a[..., :3] = (a[..., :3]*(1+g[..., None]*.004)).clip(0, 255); a[..., :3] *= a[..., 3:]/255; a.astype("u1").tofile(f"{DST}/etiq_2048x1024.rgba"); planche.convert("RGB").save(f"{DST}/etiq.jpg"); print("etiquettes", len(E_))
