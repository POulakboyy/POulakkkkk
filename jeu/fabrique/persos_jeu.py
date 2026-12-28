"""Met les personnages au format lu directement par le jeu. python persos_jeu.py SOURCE DESTINATION
Par sommet : position f3, normale f3, repos+longueur de poil f4, matieres f1 (5+5+7+7 bits), os i4, poids f4."""
import sys, json, numpy as np
for e in ("ours", "chat", "lapin", "cochon", "canard"):
    r = open(f"{sys.argv[1]}/{e}.bin", "rb").read(); n = np.frombuffer(r, '<i4', 1)[0]; h = json.loads(r[4:4+n]); out = []; o = 0; P = {}
    for k, (d, nv, ni) in h["pieces"].items():
        p = 4+n+d
        def f(t, c):
            global p
            q = np.frombuffer(r, t, nv*c, p).reshape(nv, c); p += q.nbytes; return q
        v, no, s, l, bi, bw = f('<f4', 3), f('<f4', 3), f('u1', 4), f('<f4', 1), f('u1', 4), f('u1', 4); ix = np.frombuffer(r, '<i4', ni, p); s = s.astype('i8'); m = (s[:, 0] << 19)+(s[:, 1] << 14)+((s[:, 2]*127+127)//255 << 7)+(s[:, 3]*127+127)//255; w = bw.astype('f4'); w /= np.maximum(w.sum(1, keepdims=True), 1)
        if k == "tete": yb = h["tete"][1]+h["bouche"][1]; g = (np.abs(v[:, 0]) < .025) & (np.abs(v[:, 1]-yb) < .03); h["levres"] = [0, yb, float(v[g, 2].max())]
        b = b''.join(a.tobytes() for a in (v, no, np.c_[v, l].astype('<f4'), m.astype('<f4'), bi.astype('<i4'), w.astype('<f4'), ix)); P[k] = [o, nv, ni]; out.append(b); o += len(b)
    h["pieces"] = P; t = json.dumps(h).encode(); t += b' '*(-len(t) % 4); open(f"{sys.argv[2]}/{e}.bin", "wb").write(np.array([len(t)], '<i4').tobytes()+t+b''.join(out)); print(e, o//1024, "Ko", h["levres"])
