"""Ce qu'on voit de loin et ce qu'on emporte. lot.bin : le terrain de la villa seul (jardin, allee, mur d'enceinte), pour les maisons des amis. loin.bin : le quartier et une villa en quelques milliers de faces, couleurs et lumiere deja melangees. python loin.py donnees lumq.rgbah lum.rgbah"""
import sys, json, struct, numpy as np
D = sys.argv[1]; BOITE = (-11.4, 17.6, -17.6, 13.6)
def lire(f):
    b = open(D+"/"+f, "rb").read(); n = struct.unpack("<i", b[:4])[0]; return b, json.loads(b[4:4+n]), 4+n
def pieces(f):
    b, h, o = lire(f)
    for k, q in h.items():
        nv, ni = q["nv"], q["ni"]; surf = k.startswith("surf"); p = o+q["o"]; r = {}
        if ni == 0: continue
        for nom, t in [("v", "3f4"), ("n", "3f4"), ("t", "4f4"), ("u", "2f4")]+([("u2", "2f4")] if surf else [])+[("c", "4u1"), ("d", "u4" if surf else "4u4")]:
            a = np.frombuffer(b, "<"+t if t[0] != "4" or t[1] != "u" or t[2] != "1" else t, nv, p); r[nom] = a; p += a.nbytes
        r["i"] = np.frombuffer(b, "<i4", ni, p).reshape(-1, 3); yield k, surf, r
def lumiere(f): a = np.fromfile(f, "<f2").reshape(-1, 4); n = int(round(len(a)**.5)); return a.reshape(n, n, 4)[..., :3].astype("f4")
def demi(u): return np.stack([(u & 0xffff).astype("u2").view("f2"), (u >> 16).astype("u2").view("f2")], -1).astype("f4")
def couleur(surf, r, L):
    t = (r["c"][:, :3]/255.)**2.2; e = r["c"][:, 3]/255.
    if surf: n = L.shape[0]; x = np.clip((r["u2"]*n).astype(int), 0, n-1); l = L[x[:, 1], x[:, 0]]
    else: l = np.c_[demi(r["d"][:, 1]), demi(r["d"][:, 2])[:, :1]]
    return np.c_[np.where(e[:, None] > .003, t*np.minimum(e*50., 6.)[:, None], t*l), t]   # la lumiere du soir, puis la matiere nue pour le soleil du jour
def dans(p, m=0.): return (p[:, 0] > BOITE[0]-m) & (p[:, 0] < BOITE[1]+m) & (p[:, 2] > BOITE[2]-m) & (p[:, 2] < BOITE[3]+m)
# ---- le lot : les faces du quartier dont le centre est sur le terrain
tete = {}; corps = b""
for k, surf, r in pieces("quartier.bin"):
    g = dans(r["v"][r["i"]].mean(1)) & dans(r["v"][r["i"]].reshape(-1, 3), .25).reshape(-1, 3).all(1); i = r["i"][g]
    if len(i) == 0: continue
    u, j = np.unique(i, return_inverse=True); tete[k] = {"o": len(corps), "nv": len(u), "ni": j.size}
    for nom in ["v", "n", "t", "u"]+(["u2"] if surf else [])+["c", "d"]: corps += r[nom][u].tobytes()
    corps += j.astype("<i4").tobytes()
def ecrire(f, tete, corps): e = json.dumps(tete).encode(); e += b" "*(-(len(e)) % 4); open(D+"/"+f, "wb").write(struct.pack("<i", len(e))+e+corps)
ecrire("lot.bin", tete, corps); print("lot", sum(q["ni"] for q in tete.values())//3, "triangles", len(corps)>>10, "Ko")
# ---- de loin
def fondre(lots, pas, mini):
    V, C, N, I, o = [], [], [], [], 0
    for v, c, i in lots: V.append(v); C.append(c); I.append(i+o); o += len(v)
    V, C, I = np.concatenate(V), np.concatenate(C), np.concatenate(I); f = np.cross(V[I[:, 1]]-V[I[:, 0]], V[I[:, 2]]-V[I[:, 0]]); a = np.linalg.norm(f, axis=1)/2; f = f/np.maximum(a*2, 1e-9)[:, None]
    q = np.round(V/pas).astype("i8")+4000; cle = q[:, 0]*8000*8000+q[:, 1]*8000+q[:, 2]; u, k = np.unique(cle, return_inverse=True); nb = np.bincount(k); P = np.stack([np.bincount(k, V[:, x])/nb for x in range(3)], 1)
    T = k[I]; ax = np.abs(f).argmax(1); face = ax*2+(f[np.arange(len(f)), ax] > 0); fc = C[I].mean(1)
    kk = (T*6+face[:, None]); w = np.repeat(a, 3); uu, jj = np.unique(kk.ravel(), return_inverse=True); W = np.bincount(jj, w)+1e-9; Cc = np.stack([np.bincount(jj, w*np.repeat(fc[:, x], 3))/W for x in range(6)], 1); T2 = jj.reshape(-1, 3)
    bon = (T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2]); T2, a2 = T2[bon], a[bon]; s = np.sort(T2, 1); _, un = np.unique(s, axis=0, return_index=True); T2 = T2[un]; Pp = P[uu//6]
    aire = np.linalg.norm(np.cross(Pp[T2[:, 1]]-Pp[T2[:, 0]], Pp[T2[:, 2]]-Pp[T2[:, 0]]), axis=1)/2; T2 = T2[aire > mini]; x, y = np.unique(T2, return_inverse=True); return Pp[x], Cc[x], y.reshape(-1, 3)
def boule(c, r, col):   # une couronne d'arbre : 5 anneaux
    v, cc, i = [], [], []
    for a in range(5):
        t = np.pi*a/4
        for b in range(8): p = 2*np.pi*(b+a*.5)/8; d = np.array((np.sin(t)*np.cos(p), np.cos(t), np.sin(t)*np.sin(p))); v.append(c+d*r); o_ = .35+.65*(d[1]*.5+.5); cc.append(np.r_[np.array(col)*o_, np.array(col)*1.5*o_])
    for a in range(4):
        for b in range(8): x, y, z, w = a*8+b, a*8+(b+1) % 8, a*8+8+b, a*8+8+(b+1) % 8; i += [(x, y, w), (x, w, z)]
    return np.array(v), np.array(cc), np.array(i)
LQ, LV = lumiere(sys.argv[2]), lumiere(sys.argv[3]); Q = [(r["v"], couleur(s, r, LQ), r["i"]) for k, s, r in pieces("quartier.bin")]; M = [(r["v"], couleur(s, r, LV), r["i"]) for k, s, r in pieces("villa.bin")]
arbres = [boule(np.array((v[0], v[2], -v[1])), np.array((v[3], v[5], v[4])), (.055, .075, .022)) for t, v, *_ in json.load(open(D+"/quartier.json"))["vert"] if t == "b" and max(v[3:6]) > .7]
def coupe(v, c, i):   # les grandes faces de trottoir et de pelouse depassent du terrain : on les coupe au bord, sinon elles flottent au milieu de la route
    vi = v[i]; tout = dans(vi.reshape(-1, 3), .02).reshape(-1, 3).all(1); hors = (vi[..., 0].max(1) < BOITE[0]) | (vi[..., 0].min(1) > BOITE[1]) | (vi[..., 2].max(1) < BOITE[2]) | (vi[..., 2].min(1) > BOITE[3]); A = [np.c_[v, c]]; I = [i[tout]]; o = len(v)
    for t in i[~tout & ~hors]:
        q = np.c_[v[t], c[t]]
        for ax, b, sg in ((0, BOITE[0], 1), (0, BOITE[1], -1), (2, BOITE[2], 1), (2, BOITE[3], -1)):
            d = (q[:, ax]-b)*sg; r = []
            for x in range(len(q)):
                y = (x+1) % len(q)
                if d[x] >= 0: r.append(q[x])
                if (d[x] >= 0) != (d[y] >= 0): r.append(q[x]+(q[y]-q[x])*d[x]/(d[x]-d[y]))
            q = np.array(r)
            if len(q) < 3: break
        if len(q) >= 3: A.append(q); I.append(np.array([(o, o+x, o+x+1) for x in range(1, len(q)-1)])); o += len(q)
    A = np.concatenate(A); return A[:, :3], A[:, 3:], np.concatenate(I)
def lot(l): return [coupe(*x) for x in l]
def dehors(l): return [(v, c, i[(np.abs(v[i].mean(1)[:, 0]) > 7.4) | (np.abs(v[i].mean(1)[:, 2]) > 4.5) | (v[i].mean(1)[:, 1] > 3.)]) for v, c, i in l]   # pas l'interieur
tete, corps = {}, b""
for nom, l, pas, mini in (("quartier", Q+dehors(M)+arbres, .95, .10), ("villa", lot(Q+dehors(M)+[a for a in arbres]), .22, .008)):
    P, C, I = fondre(l, pas, mini); c = np.c_[np.clip(np.sqrt(np.clip(C[:, :3], 0, 6)/6), 0, 1)*255, np.full(len(C), 255), np.sqrt(np.clip(C[:, 3:], 0, 1))*255, np.full(len(C), 255)].astype("u1"); tete[nom] = {"o": len(corps), "nv": len(P), "ni": I.size}; corps += P.astype("<f4").tobytes()+c[:, :4].tobytes()+c[:, 4:].tobytes()+I.astype("<i4").tobytes(); print("loin", nom, len(I), "triangles")
ecrire("loin.bin", tete, corps)
