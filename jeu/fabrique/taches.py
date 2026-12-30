"""Retire les taches de couleur tombees sur des triangles trop grands dans la nuque : elles y dessinaient des eclats pointus. python taches.py donnees"""
import sys, json, numpy as np
for nom in ("ours", "lapin", "canard", "cochon", "chat"):
    p = f"{sys.argv[1]}/{nom}.bin"; b = bytearray(open(p, "rb").read()); n = int(np.frombuffer(b, '<i4', 1)[0]); h = json.loads(b[4:4+n].decode()); o0 = 4+n; t = h["tete"][1]
    for q in ("tete", "f_tete"):
        o, nv, ni = h["pieces"][q]; v = np.frombuffer(b, '<f4', nv*3, o0+o).reshape(-1, 3); a = o0+o+nv*40; m = np.frombuffer(b, '<f4', nv, a).astype('i8'); k = (((m >> 7) & 127) > 0) & (v[:, 1] < t-.06) & (v[:, 2] < -.02) if nom == "cochon" else np.zeros(nv, bool)
        m = np.where(k, m & ~(127 << 7), m); b[a:a+nv*4] = m.astype('<f4').tobytes(); print(nom, q, int(k.sum()), "sommets")
    open(p, "wb").write(bytes(b))
