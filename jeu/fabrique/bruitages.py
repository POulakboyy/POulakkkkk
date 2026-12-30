"""Banque de bruitages a partir d'enregistrements libres (CC0). python bruitages.py DOSSIER_SONS SORTIE
Coupe les silences, aligne les niveaux, adoucit les aigus durs, ajoute un peu de corps aux pas. Voir CREDITS.md."""
import sys, os, subprocess, glob, wave, numpy as np
from scipy.signal import butter, sosfilt
SRC, DST = sys.argv[1], sys.argv[2]; SR = 44100
K, O, F, I, C, R, UI, U = ("casino-audio/", "opengameart/", "freesound/", "impact-sounds/", "casino-audio/", "rpg-audio/", "interface-sounds/", "ui-audio/")
n = lambda b, a, z, f="%d": [b+f % i for i in range(a, z+1)]
# nom : (fichiers, niveau efficace en dB, duree maxi, coupe-haut Hz, coupe-bas Hz)
B = {
 "claque": ([O+"slap-1"]+n(O+"clap-", 1, 3), -13, .5, 11000, 140), "coup_batte": (n(I+"impactPunch_heavy_00", 0, 2)+n(I+"impactWood_heavy_00", 0, 2), -13, .6, 8000, 45), "coup_feu": (n(O+"gunshot-", 1, 4), -11, 1.8, 11000, 40), "recharge": (n(O+"reload-", 1, 4), -21, 1.2, 10000, 120), "clic_vide": (n(I+"impactMetal_light_00", 0, 2), -25, .15, 9000, 700), "stupeur": (n(F+"gasp-", 1, 4), -20, 1.4, 8000, 150), "coup_theatre": (n(O+"sting-", 1, 3), -18, 2.4, 9000, 60), "coup_sourd": (n(I+"impactPunch_medium_00", 0, 4), -16, .4, 6000, 50),
 "pas": (n(I+"footstep_wood_00", 0, 4), -27, .35, 7000, 60), "pas_dehors": (n(I+"footstep_concrete_00", 0, 4), -27, .35, 6500, 60), "pas_tapis": (n(I+"footstep_carpet_00", 0, 4), -28, .35, 5000, 50), "pas_herbe": (n(I+"footstep_grass_00", 0, 4), -28, .4, 8000, 60),
 "bousculade": (n(I+"impactSoft_medium_00", 0, 4), -20, .5, 4500, 45), "chute": (n(I+"impactSoft_heavy_00", 0, 4), -17, .7, 4000, 35), "tissu": (n(R+"cloth", 1, 4), -27, .7, 7500, 90),
 "plouf": (n(O+"splash-", 1, 5), -18, 2.4, 9000, 40), "nage": ([O+"swim-1"], -26, 1.8, 7000, 60),
 "verse": (n(O+"pour-", 1, 2), -24, 2.6, 9000, 90), "gorgee": (n(O+"drink-", 1, 5), -25, 1.4, 6500, 80), "rot": (n(F+"burp-", 1, 4), -20, 1.6, 6000, 60), "glacon": (n(O+"ice-", 1, 4), -26, .9, 11000, 200), "trinque": (n(I+"impactGlass_light_00", 0, 4), -23, .8, 12000, 300), "verre_pose": (n(UI+"glass_00", 1, 6), -26, .5, 9000, 150), "casse": (n(I+"impactGlass_heavy_00", 0, 4), -18, 1.2, 12000, 120),
 "briquet": (n(F+"lighter-", 1, 4), -25, 1.3, 9000, 150), "allumette": (n(F+"matchstick-", 1, 5), -25, 1.6, 9000, 120), "souffle": (n(O+"breath-", 1, 3), -30, 1.6, 6000, 120),
 "carte": (n(C+"card-place-", 1, 4), -23, .4, 10000, 120), "carte_glisse": (n(C+"card-slide-", 1, 8), -25, .45, 10000, 120), "melange": ([C+"card-shuffle", C+"card-fan-1", C+"card-fan-2"], -23, 1.6, 10000, 120), "jeton": (n(C+"chip-lay-", 1, 3), -22, .4, 12000, 200), "jetons": (n(C+"chips-stack-", 1, 6)+n(C+"chips-collide-", 1, 4), -22, .8, 12000, 200), "jetons_gagnes": (n(C+"chips-handle-", 1, 6), -20, 1.4, 12000, 150), "des_secoue": (n(C+"dice-shake-", 1, 3), -21, 1.6, 9000, 120), "des": (n(C+"dice-throw-", 1, 3), -20, 1.2, 10000, 120), "de": (n(C+"die-throw-", 1, 4), -22, .6, 10000, 150), "gobelet": (n(I+"impactWood_light_00", 0, 4), -22, .35, 5000, 90),
 "flechette": (n(O+"arrow-", 1, 2)+n(I+"impactPlank_medium_00", 0, 2), -20, .4, 7000, 90), "lance": (n(O+"whoosh-", 1, 5), -27, .6, 7000, 120), "balle": (n(I+"impactPlate_light_00", 0, 4), -25, .22, 9000, 400), "dans_verre": (n(I+"impactGlass_medium_00", 0, 4), -21, .6, 10000, 250), "bulle": (n(O+"bubbles-", 1, 5), -26, .8, 7000, 120), "goutte": (n(F+"drip-", 1, 4), -27, .6, 9000, 200),
 "meche": (n(O+"hiss-", 1, 4), -29, 1.6, 9000, 400), "boum": (n(O+"ground_slam-", 1, 5), -12, 2.2, 6000, 28), "tic": (n(O+"clock_tick-", 1, 4), -24, .3, 8000, 150), "roulement": ([O+"drumroll-1"], -20, 3., 8000, 60), "petard": (n(F+"firework-", 1, 4), -17, 2.6, 9000, 50),
 "bravo": ([O+"applause-1"], -20, 4.5, 9000, 120), "foule": ([O+"crowd-1"], -28, 9., 6500, 120), "rire": (n(O+"laugh-", 1, 2), -22, 2.4, 8000, 120), "pouce": (n(O+"pop-", 1, 5), -22, .3, 9000, 120), "gagne": (["music-jingles/jingles_STEEL%02d" % i for i in (2, 7, 10, 16)], -21, 2.2, 9000, 100), "perdu": (["music-jingles/jingles_SAX%02d" % i for i in (3, 7, 12)], -22, 2.2, 8000, 90), "clochette": (n(O+"ding-", 1, 4), -24, 1.2, 11000, 250), "caisse": ([O+"cash-1"], -20, 1.4, 11000, 150),
 "voix_canard": (n(F+"duck-", 1, 3), -19, .8, 7000, 150), "voix_chat": (n(O+"cat-", 1, 3), -21, 1.2, 8000, 150), "voix_cochon": (n(F+"pig-", 1, 5), -20, 1.2, 6500, 90), "voix_ours": (n(O+"roar-", 1, 5), -18, 1.5, 4500, 50), "voix_lapin": (n(O+"squish-", 1, 5), -22, .5, 9000, 250),
 "sonnette": ([O+"doorbell-1"], -20, 2.2, 9000, 120), "bouton": (n(U+"switch", 10, 14), -26, .2, 7000, 120), "cran": (n(U+"switch", 1, 6), -29, .15, 7500, 150), "effleure": (n(U+"rollover", 1, 6), -38, .12, 6000, 200), "touche": (n(UI+"tick_00", 1, 2), -30, .15, 8000, 150), "porte": (n(R+"doorOpen_", 1, 2)+n(R+"doorClose_", 1, 4), -22, 1.2, 7000, 60), "frigo": (n(F+"fridge-", 1, 3), -24, 1.5, 7000, 60), "vaisselle": (n(O+"dishes-", 1, 4), -26, 1.2, 10000, 150), "accroche": ([R+"metalLatch", R+"metalClick"], -24, .5, 9000, 120),
}
def lire(f):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True); return np.frombuffer(r.stdout, "f4").astype("f8")
os.makedirs(DST, exist_ok=True); tot = 0
for nom, (l, niv, dmax, haut, bas) in B.items():
    if len(sys.argv) > 3 and nom not in sys.argv[3].split(","): continue
    for f in glob.glob(f"{DST}/{nom}[0-9]*.wav")+glob.glob(f"{DST}/{nom}.wav")+glob.glob(f"{DST}/{nom}[0-9]*.wav.import")+glob.glob(f"{DST}/{nom}.wav.import"): os.remove(f)
    k = 0
    for s in l:
        p = f"{SRC}/{s}.mp3"
        if not os.path.exists(p): print("manque", s); continue
        x = lire(p); e = np.abs(x); m = np.flatnonzero(e > e.max()*.03)
        if len(m) == 0: continue
        x = x[max(m[0]-60, 0):m[-1]+400][:int(dmax*SR)]; x = sosfilt(butter(2, [bas, min(haut, SR*.48)], "band", fs=SR, output="sos"), x); q = min(int(.25*len(x)), int(.35*SR)); x[:44] *= np.linspace(0, 1, 44); x[-q:] *= np.cos(np.linspace(0, np.pi/2, q))**2
        w = max(int(.05*SR), 1); c = np.sqrt(np.convolve(x*x, np.ones(w)/w, "same")); x *= 10**(niv/20)/max(np.percentile(c, 95), 1e-6)*1.6; x = np.tanh(x*1.05)/1.05; pic = np.abs(x).max(); x *= min(1, .89/pic)
        with wave.open(f"{DST}/{nom}{k}.wav", "wb") as h: h.setnchannels(1); h.setsampwidth(2); h.setframerate(SR); h.writeframes((x*32767).astype("<i2").tobytes())
        k += 1; tot += len(x)*2
print(len(B), "familles,", tot//1024, "Ko")
