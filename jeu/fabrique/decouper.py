"""Coupe les grands maillages de la villa en morceaux : la carte graphique ne recoit que ce qui est devant la camera. python decouper.py donnees/villa.bin [pas en metres]"""
import sys, json, numpy as np
p = sys.argv[1]; PAS = float(sys.argv[2]) if len(sys.argv) > 2 else 4.; r = open(p, "rb").read(); n = np.frombuffer(r, '<i4', 1)[0]; h = json.loads(r[4:4+n]); out = b''; H = {}
assert not any("_" in k.replace("obj_", "") for k in h), "deja coupe"
for k in h:
    nv, ni = h[k]["nv"], h[k]["ni"]; o = 4+n+h[k]["o"]; cols = [12, 12, 16, 8]+([8] if k == "surf" else [])+[4]+([4] if k == "surf" else [16]); C = []
    for t in cols: C.append(np.frombuffer(r, 'u1', nv*t, o).reshape(-1, t)); o += nv*t
    ix = np.frombuffer(r, '<i4', ni, o).reshape(-1, 3); v = C[0].copy().view('<f4').reshape(-1, 3); c = v[ix].mean(1); q = np.floor(c[:, [0, 2]]/PAS).astype(int); hors = c[:, 2] < -5.12   # dedans et dehors ne se melangent pas
    cle = (q[:, 0]+64)*1000+(q[:, 1]+64)*2+hors
    for j, z in enumerate(np.unique(cle)):
        t = ix[cle == z]; u, inv = np.unique(t, return_inverse=True); H[f"{k}_{j}"] = {"o": len(out), "nv": len(u), "ni": t.size}; out += b''.join(x[u].tobytes() for x in C)+inv.reshape(-1).astype('<i4').tobytes()
t = json.dumps(H).encode(); t += b' '*(-len(t) % 4); open(p, "wb").write(np.array([len(t)], '<i4').tobytes()+t+out); print(len(H), "morceaux", len(out)/1e6, "Mo")
