"""Les deux sorties du quartier passent par des jardins : on y enleve clotures, haies et plantes, a l'image comme dans les collisions. A relancer apres chaque export du quartier, avant alleger.py et loin.py. python degager.py donnees"""
import sys, json, struct, numpy as np
D = sys.argv[1]
AXES = [[(57.9, 22.6), (62, 17), (66, 14), (69, 13.2), (72, 11.8), (75, 11), (81, 10.2), (88, 10)], [(-57.9, 54.4), (-62, 60), (-66, 62.9), (-69, 64.6), (-72, 66.6), (-75, 68.4), (-81, 69.8), (-88, 70)]]
def ecart(p):   # distance a l'axe d'une sortie ; p : (n, 2) en x, z
    p = np.asarray(p, float).reshape(-1, 2); m = np.full(len(p), 1e9)
    for l in AXES:
        for a, b in zip(l, l[1:]):
            a, b = np.array(a), np.array(b); t = np.clip(((p-a)@(b-a))/((b-a)@(b-a)), 0, 1); m = np.minimum(m, np.linalg.norm(p-(a+t[:, None]*(b-a)), axis=1))
    return m
LARGE = 3.75
q = json.load(open(D+"/quartier.json")); col = []; n = [0, 0, 0]
def couper(c, L, a):   # ce qui reste d'un segment (centre c en x, y de Blender) hors du passage
    d = np.array((np.cos(a), np.sin(a))); t = np.arange(-L, L+1e-6, .05); p = np.array(c)+t[:, None]*d; ok = ecart(np.c_[p[:, 0], -p[:, 1]]) > LARGE; r = []; i = 0
    if ok.all(): return None
    while i < len(t):
        if not ok[i]: i += 1; continue
        j = i
        while j+1 < len(t) and ok[j+1]: j += 1
        if t[j]-t[i] > .3: m = (t[i]+t[j])/2; r.append((np.array(c)+m*d, (t[j]-t[i])/2))
        i = j+1
    return r
for c, s, a in q["col"]:
    if abs(c[0]) < 50 or c[2]-s[2] > 2.: col.append([c, s, a]); continue
    y = s[1] > s[0]; r = couper(c[:2], max(s[:2]), a+(np.pi/2 if y else 0))
    if r is None: col.append([c, s, a]); continue
    n[0] += 1; col += [[[float(m[0]), float(m[1]), c[2]], [s[0], float(L), s[2]] if y else [float(L), s[1], s[2]], a] for m, L in r]
vert = []
for e in q["vert"]:
    t, v = e[0], e[1]
    if t == "b":
        if abs(v[0]) > 50 and v[2] < 2. and ecart([(v[0], -v[1])])[0] < LARGE+v[3]*.5: n[1] += 1; continue
        vert.append(e); continue
    r = couper(v[:2], v[3]/2, v[6]) if abs(v[0]) > 50 else None
    if r is None: vert.append(e); continue
    n[1] += 1; vert += [[t, [float(m[0]), float(m[1]), v[2], 2*float(L), *v[4:]]]+e[2:] for m, L in r]
# les arbres du quartier sont maintenant de vrais arbres (monde/bois.gd) : ici on enleve les anciennes couronnes et les anciens troncs
AR = np.array([(a[0], -a[1]) for a in q["arbres"]]); pres = lambda p: np.linalg.norm(np.asarray(p, float).reshape(-1, 1, 2)-AR[None], axis=2).min(1)
CY = np.array([(e[1][0], -e[1][1]) for e in vert if e[0] == 'b' and e[2] == 1]); cypr = lambda p: np.linalg.norm(np.asarray(p, float).reshape(-1, 1, 2)-CY[None], axis=2).min(1)
nb = len(vert); vert = [e for e in vert if not (e[0] == "b" and e[2] == 0 and e[1][2] > 1.6 and pres((e[1][0], -e[1][1]))[0] < 3.4)]; print("couronnes enlevees", nb-len(vert))
q["col"], q["vert"] = col, vert
b = open(D+"/quartier.bin", "rb").read(); k0 = struct.unpack("<i", b[:4])[0]; h = json.loads(b[4:4+k0]); o0 = 4+k0; sortie = bytearray(b); f = lambda o, m: np.frombuffer(b, "<f4", m*3, o0+o).reshape(-1, 3)
for k, d in h.items():
    if d["ni"] == 0: continue
    nv, ni = d["nv"], d["ni"]; v = f(d["o"], nv); fin = d["o"]+nv*(12+12+16+8+(8 if k.startswith("surf") else 0)+4+(4 if k.startswith("surf") else 16)); i = np.frombuffer(b, "<i4", ni, o0+fin).reshape(-1, 3); T = v[i]; c = T.mean(1); hors = (np.abs(c[:, 0]) > 50) & (T[:, :, 1].max(1) > .09) & (c[:, 1] < 2.2); g = np.where(hors)[0]; g = g[ecart(c[g][:, [0, 2]]) < LARGE]
    if not k.startswith('surf'): co = np.frombuffer(b, 'u1', nv*4, o0+d['o']+nv*48).reshape(-1, 4)[i[:, 0], :3]; t_ = np.where((np.abs(co.astype(int)-(164, 137, 111)).max(1) < 2) & (pres(c[:, [0, 2]]) < 2.6))[0]; g = np.union1d(g, t_); co = np.abs(co.astype(int)-(28, 41, 22)).max(1) < 2; g = np.union1d(g, np.where(co & (c[:, 1] > 1.9) & (pres(c[:, [0, 2]]) < 4.4) & (cypr(c[:, [0, 2]]) > 1.))[0])
    if len(g) == 0: continue
    j = i.copy(); j[g] = j[g][:, :1]; n[2] += len(g); sortie[o0+fin:o0+fin+ni*4] = j.astype("<i4").tobytes()   # triangles reduits a rien : la mise en page du fichier ne bouge pas
open(D+"/quartier.bin", "wb").write(sortie); json.dump(q, open(D+"/quartier.json", "w"), separators=(",", ":")); print("degage : %d obstacles, %d plantes, %d triangles" % tuple(n))
