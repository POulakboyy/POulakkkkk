"""Herbes, ble, colza et fougeres en cartes, composees a partir de photos de vraies touffes (LOLIPOP, CC BY 4.0, voir CREDITS). NAT=photos python herbes.py SORTIE -> mat_h_512_6.rgba
0 prairie, 1 herbe haute et seche, 2 ble mur, 3 colza en fleur, 4 jeunes pousses, 5 sous-bois"""
import sys, os, numpy as np, cv2
D, NAT = sys.argv[1], os.environ["NAT"]; P = NAT+"/com.mavrodiev.asset-library/package/Plants/"; R = 512; rg = np.random.default_rng(4); os.makedirs(D, exist_ok=True)
def lit(f): a = cv2.imread(P+f, -1).astype('f4')/255; return a[..., [2, 1, 0, 3]]
G, T, F = lit("Grass/T_Grass_Color.png"), lit("Grass/T_Grass-Tall_Color.png"), lit("Dandelion/T_Dandelion_Color.png")
def rogne(a): y, x = np.nonzero(a[..., 3] > .3); return a[y.min():y.max()+1, x.min():x.max()+1]
touffe = [[rogne(G[int(y0*1024):int(y1*1024), int(x0*1024):int(x1*1024)]) for x0, x1 in ((0, .29), (.36, .65), (.70, 1.))] for y0, y1 in ((.24, .42), (.48, .68), (.72, .98))]
haut = [rogne(T[int(y0*1024):int(y1*1024), int(x0*1024):int(x1*1024)]) for x0, x1, y0, y1 in ((0, .40, 0, .49), (.55, .95, 0, .49), (.05, .44, .5, 1), (.62, .95, .5, 1))]; fleur = [rogne(F[:62, 125:182]), rogne(F[:62, 192:248])]; feuille = rogne(F[0:115, 70:115]); B = lit("Bush/T_Bush-Leaves_Color.png"); branche = [rogne(B[y0:y1, x0:x1]) for x0, x1, y0, y1 in ((0, 490, 560, 1024), (540, 940, 520, 1024), (930, 1020, 850, 1024))]
def teint(a, c, sat=1.): b = a.copy(); g = b[..., :3].mean(2, keepdims=True); b[..., :3] = np.clip((g+(b[..., :3]-g)*sat)*np.array(c), 0, 1); return b
def pose(c, a, x, y, h, an=0., w=1.):   # le pied en (x, y), hauteur h, en pixels
    k = h/a.shape[0]; H, W = a.shape[:2]; m = cv2.getRotationMatrix2D((W/2, H), an, k); m[0] *= 1; m[0, 2] += x-W/2; m[1, 2] += y-H; b = cv2.warpAffine(np.dstack([a[..., :3]*a[..., 3:], a[..., 3]]), m, (R, R), flags=cv2.INTER_AREA if k < 1 else cv2.INTER_LINEAR); al = b[..., 3:]*w; c[..., :3] = c[..., :3]*(1-al)+b[..., :3]*w; c[..., 3:] = c[..., 3:]*(1-al)+al
def fin(c):   # sous les brins, la meme couleur etalee : pas de lisere
    a = c[..., 3]; q = np.dstack([c[..., :3], a]); v = q.copy(); 
    for s in (2, 6, 20, 60): b = cv2.GaussianBlur(q, (0, 0), s); v += b*np.clip(1-v[..., 3:], 0, 1)
    rgb = v[..., :3]/np.maximum(v[..., 3:], 1e-3); return np.dstack([np.clip(rgb, 0, 1), a])
L = []
c = np.zeros((R, R, 4), 'f4')
for i in range(16): t = i/15; pose(c, teint(touffe[1+int(rg.random() < .7)][rg.integers(3)], np.array((1., 1., .9))*rg.uniform(.75, 1.05)*(.65+.35*t), .85), rg.uniform(70, 442), R+4, rg.uniform(190, 400)*(1.1-.3*t), rg.normal(0, 8))
L.append(fin(c)); c = np.zeros((R, R, 4), 'f4')
for i in range(10): t = i/9; pose(c, teint(haut[rg.integers(4)], np.array((1.25, 1.15, .85))*(.6+.4*t), .9), rg.uniform(110, 400), R+6, rg.uniform(330, 490)*(1.05-.2*t), rg.normal(0, 6))
for i in range(5): pose(c, teint(touffe[1][rg.integers(3)], np.array((1.25, 1.1, .8))*.9, .8), rg.uniform(90, 420), R+4, rg.uniform(170, 260), rg.normal(0, 8))
L.append(fin(c)); c = np.zeros((R, R, 4), 'f4')
for i in range(26): t = i/25; pose(c, teint(haut[rg.integers(4)], np.array((1.55, 1.18, .72))*(.55+.4*t)*rg.uniform(.85, 1.1), .40), rg.uniform(60, 450), R+8, rg.uniform(420, 505)*(1.-.12*t), rg.normal(0, 4))
def epi(c, x, y, h, an, k):   # un epi : deux rangs de grains et des barbes
    ca, sa = np.cos(an), np.sin(an); s = 8; g = np.zeros((R*2, R*2, 4), 'f4')
    for j in range(9):
        for sg in (-1, 1): u = j/9*h; w = 3.2*np.sin(np.pi*(j+1.2)/10.5)+1.2; q = (x+sa*u+ca*sg*w*.75, y-ca*u+sa*sg*w*.75); col = np.array((.92, .72, .40))*k*(.8+.25*(sg > 0)); cv2.ellipse(g, (int(q[0]*2*s), int(q[1]*2*s)), (int(w*1.5*s), int(4.4*s)), np.degrees(an)+sg*18, 0, 360, (*map(float, col), 1.), -1, cv2.LINE_AA, 3)
        q2 = (x+sa*(j/9*h+h*.75)+ca*rg.normal(0, 5), y-ca*(j/9*h+h*.75)); cv2.line(g, (int((x+sa*j/9*h)*2*s), int((y-ca*j/9*h)*2*s)), (int(q2[0]*2*s), int(q2[1]*2*s)), (.72*k, .55*k, .28*k, 1.), 1, cv2.LINE_AA, 3)
    g = cv2.resize(g, (R, R), interpolation=cv2.INTER_AREA); al = g[..., 3:]; c[..., :3] = c[..., :3]*(1-al)+g[..., :3]; c[..., 3:] = c[..., 3:]*(1-al)+al
for i in range(34): x = rg.uniform(20, 492); epi(c, x, rg.uniform(70, 170), rg.uniform(34, 48), rg.normal(0, .22), rg.uniform(.75, 1.05))
L.append(fin(c)); c = np.zeros((R, R, 4), 'f4')
for i in range(16): t = i/15; pose(c, teint(haut[rg.integers(4)], np.array((.95, 1.25, .8))*(.6+.4*t), .8), rg.uniform(70, 440), R+8, rg.uniform(380, 470), rg.normal(0, 6))
for i in range(12): pose(c, teint(feuille, (.72, .85, .75), .8), rg.uniform(60, 450), rg.uniform(300, 505), rg.uniform(90, 150), rg.normal(0, 50))
for gr in range(46):
  gx, gy = rg.uniform(20, 492), 45+abs(rg.normal(0, 55))
  for i in range(17): x, y = gx+rg.normal(0, 7), gy+rg.normal(0, 13); pose(c, teint(fleur[rg.integers(2)], np.array((1.05, 1.1, .55))*rg.uniform(.7, 1.05)), x, y, rg.uniform(6, 10), rg.uniform(0, 360))
L.append(fin(c)); c = np.zeros((R, R, 4), 'f4')
for i in range(12): t = i/11; pose(c, teint(touffe[2][rg.integers(3)], np.array((.95, 1.12, .9))*(.7+.3*t), .85), rg.uniform(80, 430), R+4, rg.uniform(280, 450), rg.normal(0, 5))
L.append(fin(c)); c = np.zeros((R, R, 4), 'f4')
for i in range(9): pose(c, teint(touffe[rg.integers(2)][rg.integers(3)], np.array((.95, .9, .75))*rg.uniform(.7, 1.), .75), rg.uniform(90, 420), R+4, rg.uniform(150, 260), rg.normal(0, 8))
for i in range(9): pose(c, teint(branche[rg.integers(3)], np.array((.95, 1.05, .8))*rg.uniform(.6, 1.05), .85), rg.uniform(120, 390), R+6, rg.uniform(170, 350), rg.normal(0, 16))
L.append(fin(c)); A = (np.clip(np.stack(L), 0, 1)*255+.5).astype('u1'); A.tofile(D+"/mat_h_512_6.rgba"); v = np.hstack([(l[..., :3]*l[..., 3:]+np.array((.45, .55, .7))*(1-l[..., 3:]))[..., ::-1] for l in L]); cv2.imwrite(D+"/herbes.jpg", (np.clip(v, 0, 1)*255).astype('u1')); print([round(float((l[..., 3] > .5).mean()), 2) for l in L])
