import numpy as np, os, sys, shutil
from PIL import Image
OUT = os.environ["OUT"]; G = "../game/data/"; EXP = 1.75
def agx(c):
    M = np.array([[.842479062253094, .0784335999999992, .0792237451477643], [.0423282422610123, .878468636469772, .0791661274605434], [.0423756549057051, .0784336, .879142973793104]], 'f4')
    I = np.array([[1.19687900512017, -.0980208811401368, -.0990297440797205], [-.0528968517574562, 1.15190312990417, -.0989611768448433], [-.0529716355144438, -.0980434501171241, 1.15107367264116]], 'f4')
    c = np.clip(np.log2(np.maximum(c @ M.T, 1e-10)), -12.47393, 4.026069); x = (c+12.47393)/16.5; x2 = x*x; x4 = x2*x2
    x = 15.5*x4*x2-40.14*x4*x+31.96*x4-6.868*x2*x+.4298*x2+.1191*x-.00232
    l = (x @ np.array([.2126, .7152, .0722], 'f4'))[..., None]; x = np.clip(x, 0, 1)**1.12; l = np.clip(l, 0, 1)**1.12; x = l+(x-l)*1.02
    return np.clip(x @ I.T, 0, 1)   # deja en encodage ecran
if __name__ == "__main__":
    import oidn
    L = np.load(OUT+"/b_light.npy").astype('f4').copy(order='C'); print("lum", L.mean(), np.percentile(L, 99))
    L = np.ascontiguousarray(np.clip(L/12, 0, 1)**(1/2.2), 'f4'); res = np.zeros_like(L)
    dv = oidn.NewDevice(); oidn.CommitDevice(dv); f = oidn.NewFilter(dv, "RT"); oidn.SetSharedFilterImage(f, "color", L, oidn.FORMAT_FLOAT3, L.shape[1], L.shape[0]); oidn.SetSharedFilterImage(f, "output", res, oidn.FORMAT_FLOAT3, L.shape[1], L.shape[0]); oidn.CommitFilter(f); oidn.ExecuteFilter(f); print("oidn", oidn.GetDeviceError(dv)); res = np.clip(res, 0, 1)**2.2*12
    C = np.load(OUT+"/b_color.npy", mmap_mode='r'); E = np.load(OUT+"/b_emit.npy", mmap_mode='r'); N = C.shape[0]; out = np.empty((N, N, 3), 'u1'); r = np.random.default_rng(0); S = 256
    up = [np.asarray(Image.fromarray(res[..., i]).resize((N, N), Image.BILINEAR)) for i in range(3)]
    for y in range(0, N, S):
        l = np.stack([u[y:y+S] for u in up], -1); c = agx((l*C[y:y+S]+E[y:y+S].astype('f4'))*EXP); out[y:y+S] = np.clip(c*255+r.random(c.shape), 0, 255)
    Image.fromarray(out).save(OUT+"/atlas8k.png", compress_level=1); Image.fromarray(out).resize((4096, 4096), Image.LANCZOS).save(OUT+"/atlas4k.png", compress_level=1)
    g = [np.load(OUT+f"/b_{k}.npy")*EXP for k in ("up", "down")]
    from PIL import ImageFilter
    for k, a in zip(("up", "down"), g):
        for _ in range(3): p = np.pad(a, ((1, 1), (1, 1), (0, 0)), 'edge'); a = np.maximum(a, 0)*.5+.125*(p[2:, 1:-1]+p[:-2, 1:-1]+p[1:-1, 2:]+p[1:-1, :-2])
        print(k, a.mean(), a.max()); Image.fromarray((np.clip(np.sqrt(a/4), 0, 1)*255).astype('u1')).save(G+f"grille_{k}.png")
