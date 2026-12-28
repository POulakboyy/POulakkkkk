"""Ajoute aux mains trois doigts qui se levent seuls (index, majeur, auriculaire). python doigts.py DOSSIER
Repliee, la main garde ses doigts sculptes ; les leves sont caches (echelle nulle) tant qu'un geste ne les demande pas."""
import sys, json, numpy as np; from sdf import *
for e in ("ours", "chat", "lapin", "cochon", "canard"):
    F = f"{sys.argv[1]}/{e}.bin"; r = open(F, "rb").read(); n = int(np.frombuffer(r, '<i4', 1)[0]); h = json.loads(r[4:4+n]); D = r[4+n:]; P = h["pieces"]
    fin = min([P[k][0] for k in ("leves", "f_leves") if k in P] or [len(D)]); D = D[:fin]; P.pop("leves", 0); P.pop("f_leves", 0); h["os"] = [o for o in h["os"] if o[0][:-1] not in ("index", "majeur", "auri")]
    N = {o[0]: i for i, o in enumerate(h["os"])}; mm = h["mesures"]["m"]; D2, q_, zz = V(*h["d2"]), V(*h["q"]), V(*h["z"]); PO = V(*h["os"][N["mainG"]][2]); rf = .0170*mm
    def lire(k):
        o, nv, ni = P[k]; f = lambda t, c, s: np.frombuffer(D, t, nv*c, o+s*nv).reshape(nv, c); return f('<f4', 3, 0), f('<f4', 3, 12), f('<f4', 4, 24), f('<f4', 1, 40)
    neuf = {}
    for nom, dz, L in (("index", .029, .076), ("majeur", -.001, .088), ("auri", -.030, .068)):
        a = PO+D2*.060*mm+zz*dz*mm+q_*.004*mm; b = a+D2*L*.52*mm+zz*dz*.10*mm-q_*.002*mm; c = b+D2*L*.48*mm+zz*dz*.06*mm+q_*.002*mm
        f = lambda p: U(U(caps(p, a, b, rf*1.02, rf*.97), caps(p, b, c, rf*.97, rf*.90), .006), boule(p, b-q_*.002*mm, rf*1.05), .006)
        lo = np.minimum(a, c)-rf*1.8; hi = np.maximum(a, c)+rf*1.8; M = [mailler(f, lo, hi, .0032*mm**.5, x) for x in (380, 130)]
        for s, cote in ((1, "G"), (-1, "D")):
            i = len(h["os"]); h["os"].append([nom+cote, N["main"+cote], [float(a[0]*s), float(a[1]), float(a[2])]]); w = V(s, 1, 1); neuf[nom+cote] = [(v*w, no*w, t if s > 0 else t[:, ::-1], i) for v, t, no in M]
    for j, (k, src) in enumerate((("leves", "mains"), ("f_leves", "f_mains"))):
        if src not in P: continue
        mv, mn, mq, ms = lire(src); dos = ms[(mn*V(*h['d2'])[None]*[[1, 1, 1]]).sum(1) > -9, 0]; u, k_ = np.unique(np.round(dos, 3), return_counts=True); teinte = u[np.argmax(k_)]; V_, N_, Q_, S_, B_, W_, I_ = [], [], [], [], [], [], []; base = 0
        for v, no, t, i in (x[j] for x in neuf.values()):
            loin = ((v[:, None]-mv[None])**2).sum(-1); pres = np.argsort(loin, 1)[:, :6]; lg = mq[pres, 3].mean(1)*.8
            V_.append(v); N_.append(no); Q_.append(np.c_[v, lg]); S_.append(np.full((len(v), 1), teinte, '<f4')); b = np.zeros((len(v), 4), '<i4'); b[:, 0] = i; B_.append(b); g = np.zeros((len(v), 4), '<f4'); g[:, 0] = 1; W_.append(g); I_.append(t+base); base += len(v)
        b = b''.join(np.concatenate(x).astype(ty).tobytes() for x, ty in ((V_, '<f4'), (N_, '<f4'), (Q_, '<f4'), (S_, '<f4'), (B_, '<i4'), (W_, '<f4'), (I_, '<i4'))); P[k] = [len(D), base, sum(len(x)*3 for x in I_)]; D += b
    t = json.dumps(h).encode(); t += b' '*(-len(t) % 4); open(F, "wb").write(np.array([len(t)], '<i4').tobytes()+t+D); print(e, P["leves"][1:], P.get("f_leves", [0, 0, 0])[1:], len(D)//1024, "Ko")
