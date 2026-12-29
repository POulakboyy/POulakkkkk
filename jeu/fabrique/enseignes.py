"""Les enseignes de la ville : seize boutiques, peintes a la main ou en lettres decoupees. python enseignes.py SORTIE -> enseignes_1024x2048.rgba (blanc : lettre ; alpha : lettre)"""
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFont
D = sys.argv[1]; F = os.path.dirname(os.path.abspath(__file__))+"/../polices/"; os.makedirs(D, exist_ok=True)
L = [("Boulangerie Moulin", "sansita-gras"), ("Chez Mireille", "main-pinceau"), ("PRESSING 24H", "sansita-noir-italique"), ("Tabac du Coin", "sansita-gras"), ("Le Canard Boiteux", "main-pinceau"), ("COIFFEUR POUR OURS", "sansita-gras"), ("Pizza Nonna", "sansita-noir-italique"), ("Pharmacie", "sansita"), ("Au Bon Boudin", "sansita-gras"), ("Quincaillerie", "sansita"), ("Bar des Sports", "sansita-noir-italique"), ("La Main Verte", "main-pinceau"), ("Kebab Royal", "sansita-gras"), ("Occasions Marcel", "sansita-noir-italique"), ("Friterie Josiane", "main-pinceau"), ("Librairie", "sansita")]
im = Image.new("L", (1024, 2048), 0); d = ImageDraw.Draw(im)
for i, (t, p) in enumerate(L):
    s = 118
    while True:
        f = ImageFont.truetype(F+p+".ttf", s); b = d.textbbox((0, 0), t, font=f)
        if b[2]-b[0] < 960 and b[3]-b[1] < 104: break
        s -= 2
    d.text((512-(b[0]+b[2])/2, i*128+64-(b[1]+b[3])/2), t, font=f, fill=255)
a = np.array(im); np.dstack([a, a, a, a]).tofile(D+"/enseignes_1024x2048.rgba"); im.save(D+"/enseignes.png")
