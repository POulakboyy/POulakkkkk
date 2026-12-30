"""Un moteur par engin : l'ordre d'allumage de chaque architecture fait le timbre (V8 qui gargouille, bicylindre en V qui boite, deux-temps...). La boucle est periodique par construction : elle ne saute pas. python sons_moteurs.py DOSSIER"""
import os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sons.py")).read(); exec(src[:src.index("for i in range(5):   # pas sur parquet")])
rng = np.random.default_rng(34)
# allumages en degres de vilebrequin sur 720 ; bancs : force de chaque explosion dans le pot qu'on entend ; tr/min de la boucle ; tuyau : longueur d'echappement (m) ; corps : resonances (Hz, largeur, force) ; coupe : le silencieux ; crache : souffle ; claque : bruit de distribution ; inegal : irregularite d'un tour a l'autre
M = {
 "voiture": ([0, 180, 360, 540], [1, .82, .94, .86], 2500, 2.1, [(95, .35, 1.2), (210, .3, .7), (430, .35, .35)], 1500, .30, .05, .05),
 "combi": ([0, 180, 360, 540], [1, .55, .92, .60], 2050, 1.1, [(120, .3, 1.), (330, .25, .8), (760, .3, .45)], 2100, .42, .16, .10),
 "jeep": ([0, 180, 360, 540], [1, .9, .86, .95], 1750, 2.6, [(70, .4, 1.3), (165, .3, .8), (1150, .3, .30)], 1300, .35, .30, .08),
 "muscle": ([0, 90, 180, 270, 360, 450, 540, 630], [1, .34, .38, .92, .40, 1, .95, .36], 1650, 2.4, [(62, .45, 1.5), (128, .35, 1.), (270, .35, .5)], 1400, .34, .03, .09),
 "coin": ([0, 120, 240, 360, 480, 600], [1, .86, .93, .88, .97, .84], 3900, 1.4, [(190, .3, .9), (390, .3, 1.), (980, .3, .55)], 3600, .22, .05, .03),
 "bulle": ([0, 360], [1, .93], 2700, .8, [(140, .3, 1.), (420, .25, .8), (900, .3, .5)], 2400, .45, .18, .14),
 "scooter": ([0, 360], [1, .97], 4300, .55, [(230, .3, .8), (620, .25, 1.), (1500, .3, .7)], 4200, .60, .10, .12),
 "moto": ([0, 270], [1, .9], 2500, 1.3, [(105, .35, 1.2), (260, .3, .8), (620, .3, .4)], 2300, .40, .10, .08),
 "sidecar": ([0, 360], [1, .8], 1900, 1.8, [(82, .35, 1.3), (190, .3, .7), (520, .3, .3)], 1500, .36, .16, .09),
 "chopper": ([0, 315], [1, .88], 1450, 1.0, [(68, .4, 1.5), (150, .3, 1.), (380, .3, .5)], 1900, .50, .08, .13),
 "sportive": ([0, 180, 360, 540], [1, .92, .96, .9], 5200, .9, [(210, .3, .7), (560, .25, .9), (1350, .3, .8)], 5200, .28, .08, .03),
}
def moteur(angles, forces, tr, tuyau, corps, coupe, crache, claque, inegal):
    per = 120/tr; n = max(8, round(1.6/per)); N = int(round(n*per*R)); per = N/R/n; x = np.zeros(N); so = np.zeros(N); cl = np.zeros(N); t = np.arange(int(.05*R))/R
    lent = 1+inegal*.35*np.sin(2*np.pi*np.arange(n)/n+rng.uniform(0, 6))   # il respire un peu, sur toute la boucle
    for k in range(n):
        for a, f in zip(angles, forces):
            i = int((k+a/720)*per*R+rng.normal(0, inegal*.004*per*R)); g = f*lent[k]*(1+rng.normal(0, inegal)); p = np.exp(-t*420)-1.15*np.exp(-t*190)*np.sin(2*np.pi*70*t); q = (i+np.arange(len(t))) % N; x[q] += p*g; so[q] += rng.normal(size=len(t))*np.exp(-t*150)*g
            j = int((k+a/720+.13)*per*R); u = np.arange(int(.006*R))/R; cl[(j+np.arange(len(u))) % N] += rng.normal(size=len(u))*np.exp(-u*900)*rng.uniform(.5, 1)
    f = np.fft.rfftfreq(N, 1/R); X = np.fft.rfft(x)+crache*.55*np.fft.rfft(so); w = 2j*np.pi*f; ret = 2*tuyau/420
    H = (1+.35*np.exp(-w*ret*.31))/(1+.62*np.exp(-w*ret)/(1+(f/1400)**2)); B = .22+sum(g*np.exp(-(np.log(np.maximum(f, 1)/c)/l)**2) for c, l, g in corps); Y = X*H*B/np.sqrt(1+(f/coupe)**4)/(1+(38/np.maximum(f, 1))**4)
    Y += claque*np.fft.rfft(cl)*.9/(1+(1800/np.maximum(f, 1))**4)/(1+(f/6500)**4); Y *= np.sqrt(1+(f/240)**2); Y[0] = 0; y = np.fft.irfft(Y, N); y /= np.sqrt(np.mean(y**2)); y = np.tanh(y*.62); return y-y.mean()
for nom, a in M.items(): ecrire("m_"+nom, moteur(*a), .62)
