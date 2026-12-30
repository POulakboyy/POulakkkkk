import json, os
# Tout ce qui est pose sur le terrain de monde.py (execute dans son espace de noms) : rubans de route, glissieres, lampadaires, ville, maisons, arbres, carte des lumieres.
from collections import defaultdict
class Tas:   # un maillage : position, normale, metres sur la face, teinte (alpha : hasard), nature
    def __init__(s): s.v, s.n, s.u, s.c, s.d, s.i, s.k = [], [], [], [], [], [], 0
    def plus(s, v, n, u, c, d, i): v = np.asarray(v, 'f8'); m = len(v); s.v.append(v); s.n.append(np.broadcast_to(n, (m, 3))); s.u.append(np.broadcast_to(u, (m, 2))); s.c.append(np.broadcast_to(c, (m, 4))); s.d.append(np.broadcast_to(d, (m, 4))); s.i.append(np.asarray(i)+s.k); s.k += m
    def quad(s, a, b, c, d, col, nat_, u0=0., v0=0., n=None, tr=False):   # a,b en bas ; c,d en haut (sens direct vu de dehors)
        a, b, c, d = map(np.asarray, (a, b, c, d)); m = np.cross(b-a, d-a); L = np.linalg.norm(b-a); L = max(round(L/3), 1)*3. if tr else L; h = np.linalg.norm(d-a); m = m/max(np.linalg.norm(m), 1e-9) if n is None else n; s.plus([a, b, c, d], m, [(u0, v0), (u0+L, v0), (u0+L, v0+h), (u0, v0+h)], col, nat_, [(0, 1, 2), (0, 2, 3)])
    def boite(s, M, c, t, col, nat_, bas=False):   # M : 4x3 (axes x, z du plan et origine), c centre local, t taille
        x, y, z = t[0]/2, t[1]/2, t[2]/2; q = lambda a, b, e: M(c[0]+a*x, c[1]+b*y, c[2]+e*z)
        F = [((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)), ((1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)), ((-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)), ((-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1))]+([((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1))] if bas else [])
        for f in F: s.quad(*[q(*k) for k in f], col, nat_)
    def mets(s, nom):
        if not s.v: return
        B.mets("b_"+nom, v=f4(np.concatenate(s.v)), n=f4(np.concatenate(s.n)), u=f4(np.concatenate(s.u)), c=u1(np.concatenate(s.c)), d=f4(np.concatenate(s.d)@np.array((1, 16, 512, 32768.))), i=np.concatenate(s.i)[:, ::-1].astype('<i4'))
def repere(x, y, z, a):   # local (x a droite, z vers soi) -> monde ; a : cap, 0 = facade vers le sud (+z)
    c, s_ = math.cos(a), math.sin(a); return lambda u, v, w: (x+u*c+w*s_, y+v, z-u*s_+w*c)
def hx(h): h = h.lstrip('#'); return np.array([int(h[i:i+2], 16)/255 for i in (0, 2, 4)])
MUR, TOIT, UNI, VERRE, NEONN, PIERRE, BOIS, METAL = range(8)
INFOS = {"mer": MER, "lac": EAU_LAC, "routes": {}, "lampes": [], "sites": SITES, "panneaux": [], "col": [], "ville": [VX0, VX1, VZ0, VZ1], "piste": PISTE[:5], "plaine": PLAINE}
case = lambda x, z: "%04d" % (int((x-X0)//CH)*100+int((z-Z0)//CH))
# ---------------------------------------------------------------- les rubans de route
noeuds = [(-204, 66), (-930, 1160), (1130, 800)]; RU = defaultdict(Tas); GL = defaultdict(Tas); lamp = []; bornes = []; GLC = []
def lampe(x, y, z, a, f=1., b=0.): lamp.append((x, y, z, a, f, b))
PRI = {"plaine": 0., "corniche": 0., "littoral": -.012, "col": -.012, "bois": -.02, "descente": -.02}
for nom, r in R.items():
    p, y, w, s_ = r["p"], r["y"], r["w"], r["s"]; t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; n = np.c_[-t[:, 1], t[:, 0]]; r["n"] = n; m = len(p); co = np.unwrap(np.arctan2(t[:, 1], t[:, 0])); cu = gaussian_filter(np.gradient(co)/np.gradient(s_), 3); r["cu"] = cu; de = np.clip(cu*2.2, -.055, .055)   # devers dans les virages
    dn = np.min([np.hypot(p[:, 0]-a, p[:, 1]-b) for a, b in noeuds], 0); dg = np.minimum(np.hypot(p[:, 0]+88, p[:, 1]-70), np.hypot(p[:, 0]-88, p[:, 1]-10)); de *= lisse(0, 40, np.minimum(np.minimum(dn, dg), np.minimum(s_, s_[-1]-s_))); r["de"] = de
    U = [-w-1.3, -w-.25, -w*.5, 0, w*.5, w+.25, w+1.3]; V_ = np.zeros((m, 7, 3)); 
    for k, u in enumerate(U): h = y-u*de*np.where(abs(u) > w+.3, 1, 1)+(.035*(1-(u/w)**2) if abs(u) <= w+.3 else -.26); q_ = p+n*u; cq = pres(q_); h = h*(1-cq)+(commun(q_)+(0. if abs(u) <= w+.3 else -.26))*cq; V_[:, k] = np.c_[p[:, 0]+n[:, 0]*u, h+PRI[nom], p[:, 1]+n[:, 1]*u]
    for e_, sg in ((0, -1), (-1, 1)):   # aux portes de la ville le ruban glisse sous le pave : il restait une rigole de deux metres
        if fixe.get(cle(p[e_])) == PLAINE: V_[e_, :, 0] += t[e_, 0]*sg*3.6; V_[e_, :, 2] += t[e_, 1]*sg*3.6; V_[e_, :, 1] = np.minimum(V_[e_, :, 1], PLAINE-.02)
    du = np.gradient(V_, axis=1); dv = np.gradient(V_, axis=0); N_ = np.cross(du, dv); N_ *= np.sign(N_[..., 1:2]+1e-9); N_ /= np.linalg.norm(N_, axis=2)[..., None]
    lig = lisse(9, 15, dn)*(lisse(3, 9, np.minimum(s_, s_[-1]-s_))); tun = tunnel(np.c_[p]); r["tun"] = tun
    for a in range(0, m-1, 60):
        b = min(a+60, m-1); k = b-a+1; id_ = np.arange(k*7).reshape(k, 7); f = np.concatenate([np.c_[id_[:-1, :-1].ravel(), id_[1:, :-1].ravel(), id_[1:, 1:].ravel()], np.c_[id_[:-1, :-1].ravel(), id_[1:, 1:].ravel(), id_[:-1, 1:].ravel()]]); v = V_[a:b+1].reshape(-1, 3); g_ = np.cross(v[f[0, 1]]-v[f[0, 0]], v[f[0, 2]]-v[f[0, 0]])[1]; f = f if g_ > 0 else f[:, ::-1]
        uv = np.dstack([np.broadcast_to(np.array(U), (k, 7)), np.broadcast_to(s_[a:b+1, None], (k, 7))]).reshape(-1, 2); c_ = np.zeros((k*7, 4)); c_[:, 0] = np.repeat(lig[a:b+1], 7); c_[:, 1] = w/8.; c_[:, 2] = np.repeat(np.clip(np.abs(cu[a:b+1])*22, 0, 1), 7); RU[case(*p[(a+b)//2])].plus(v, N_[a:b+1].reshape(-1, 3), uv, c_, (0, 0, 0, 0), f)
    # glissieres du cote du vide, balises ailleurs dans les virages
    for sg in (-1, 1):
        q = p+n*sg*(w+6.5); q2 = p+n*sg*(w+13.); vide = np.maximum(y-sol(q, False), (y-sol(q2, False))*.55); on = (vide > 1.9) & (dn > 13) & ~tun & (TOUT.query(p+n*sg*(w+1.))[0] > w+.6) & (np.minimum(s_, s_[-1]-s_) > 6); on = gaussian_filter(on.astype('f8'), 2.2) > .32; on &= (dn > 14) & ~tun & (np.minimum(s_, s_[-1]-s_) > 4)
        for x_ in SITES: on &= ~((np.abs(p[:, 0]-x_[1]-3) < 17) & (np.abs(p[:, 1]-x_[2]-18.5) < 8))
        i = 0
        while i < m:
            if not on[i]: i += 1; continue
            j = i
            while j+1 < m and on[j+1]: j += 1
            if j-i >= 3:
                o = p+n*sg*(w+.75); hy = y-sg*(w+.75)*de+PRI[nom]-.12; run = []
                for k in range(i, j+1):
                    fl = .28 if k in (i, j) else 0.; A_ = np.array([o[k, 0]+n[k, 0]*sg*fl, hy[k]-fl*1.2, o[k, 1]+n[k, 1]*sg*fl]); run.append(A_); T_ = GL[case(*p[k])]; a_ = math.atan2(-t[k, 1], t[k, 0]); M = repere(*A_, a_)
                    T_.boite(M, (0, .30, sg*.10), (.10, .95, .12), (.42, .43, .45, .5), (METAL, 0, 0, 0))
                    if k % 4 == 0: T_.boite(M, (0, .93, sg*.05), (.05, .11, .12), (.95, .55, .12, 1.) if sg > 0 else (.9, .9, .95, 1.), (NEONN, 3, 0, 0))
                    if k > i:
                        for z0, z1, e0, e1 in ((.40, .50, 0, -.055), (.50, .58, -.055, 0), (.58, .66, 0, -.055), (.66, .76, -.055, 0)):
                            f_ = lambda K, h_, e_: run[K]+np.array([n[i+K, 0]*sg*e_, h_, n[i+K, 1]*sg*e_]); a4 = [f_(k-i-1, z0, e0), f_(k-i, z0, e0), f_(k-i, z1, e1), f_(k-i-1, z1, e1)]; T_.quad(*(a4 if sg < 0 else [a4[1], a4[0], a4[3], a4[2]]), (.62, .64, .67, .5), (METAL, 0, 0, 0), s_[k]); T_.quad(*(a4 if sg > 0 else [a4[1], a4[0], a4[3], a4[2]]), (.5, .52, .55, .5), (METAL, 0, 0, 0), s_[k])
                GLC.append(np.round(np.array(run), 2).tolist())
            i = j+1
        for k in range(4, m-4, 8 if np.abs(cu).mean() < .01 else 6):
            if not on[max(k-3, 0):k+4].any() and dn[k] > 16 and not tun[k] and (abs(cu[k]) > .006 or k % 16 == 4): q_ = p[k]+n[k]*sg*(w+1.0); bornes.append((q_[0], y[k]-sg*(w+1.)*de[k]-.16, q_[1], math.atan2(-t[k, 1], t[k, 0]), sg))
    # lampadaires
    pas = {"corniche": 11, "littoral": 15}.get(nom, 0)
    for k in range(6, m-4, pas or 1):
        pr = min(math.hypot(p[k, 0]-x_[1]-3, p[k, 1]-x_[2]-18.5) for x_ in SITES); 
        if tun[k]: continue
        if pas or ((dn[k] < 48 or pr < 40 or min(s_[k], s_[-1]-s_[k]) < 60) and k % 10 == 6):
            sg = 1 if (k//max(pas, 10)) % 2 else -1; o_ = w+1.35; q_ = p[k]+n[k]*sg*o_
            if TOUT.query(q_)[0] > w+.9 and not any(abs(q_[0]-x_[1]-3) < 13 and abs(q_[1]-x_[2]-14) < 5 for x_ in SITES): lampe(q_[0], y[k]-.2, q_[1], math.atan2(-(-n[k, 1]*sg), -n[k, 0]*sg), 1.)
    INFOS["routes"][nom] = {"w": w, "p": np.round(np.c_[p[:, 0], y+PRI[nom], p[:, 1]], 2).tolist(), "de": np.round(de, 4).tolist()}
# ---------------------------------------------------------------- le tunnel : une voute, deux portails de pierre
TU = Tas(); r = R["col"]; k = np.where(r["tun"])[0]; k0, k1 = k[0]-3, k[-1]+3; n = r["n"]; p, y, w = r["p"], r["y"], r["w"]; arc = [(-w-.95, -.4), (-w-.95, .16), (-w-1.9, .20), (-w-1.9, 2.6)]+[(-(w+1.9)*math.cos(a), 2.6+3.4*math.sin(a)) for a in np.linspace(0, P, 13)[1:-1]]+[(w+1.9, 2.6), (w+1.9, .20), (w+.95, .16), (w+.95, -.4)]
pt = lambda i, q: np.array([p[i, 0]+n[i, 0]*q[0], y[i]+q[1], p[i, 1]+n[i, 1]*q[0]])
for i in range(k0, k1):
    for j in range(len(arc)-1):
        a, b, c, d = pt(i, arc[j]), pt(i+1, arc[j]), pt(i+1, arc[j+1]), pt(i, arc[j+1]); ce = np.array([p[i, 0], y[i]+2.5, p[i, 1]]); 
        if np.dot(np.cross(b-a, d-a), ce-a) < 0: a, b, c, d = b, a, d, c
        TU.quad(a, b, c, d, (.62, .58, .52, .5) if arc[j][1] < 1.4 else (.40, .38, .37, .5), (PIERRE, 0, 0, 0), i*3., j*.9)
    if (i-k0) % 5 == 2:
        for sg in (-1, 1): q_ = pt(i, (sg*(w+1.0), 4.7)); TU.boite(repere(*q_, math.atan2(-(p[i+1]-p[i])[1], (p[i+1]-p[i])[0])), (0, 0, 0), (1.5, .10, .28), (1., .62, .25, 1.), (NEONN, 1, 0, 0), True)
for i, sg in ((k0, -1), (k1, 1)):
    ho = [(-14, -3), (-14, 7.5), (-9, 9.2), (9, 9.2), (14, 7.5), (14, -3)]; tg = (p[min(i+1, len(p)-1)]-p[i-1]); tg /= np.linalg.norm(tg); 
    for u0, uu, h0, h1 in [(-14, -w-1.9, -3, 8.2), (w+1.9, 14, -3, 8.2)]+[((-(w+1.9)*math.cos(a)), (-(w+1.9)*math.cos(b)), None, 8.2) for a, b in zip(np.linspace(0, P, 13)[:-1], np.linspace(0, P, 13)[1:])]:
        f_ = lambda u: 2.6+3.4*math.sqrt(max(1-(u/(w+1.9))**2, 0)); a, b, c, d = [pt(i, (u0, h0 if h0 is not None else f_(u0))), pt(i, (uu, h0 if h0 is not None else f_(uu))), pt(i, (uu, h1)), pt(i, (u0, h1))]; o_ = np.array([tg[0], 0, tg[1]])*sg
        if np.dot(np.cross(b-a, d-a), o_) < 0: a, b, c, d = b, a, d, c
        TU.quad(a, b, c, d, (.60, .52, .44, .5), (PIERRE, 1, 0, 0), u0, h0 or 0.)
    TU.boite(repere(p[i, 0], y[i], p[i, 1], math.atan2(-n[i, 1], n[i, 0])), (0, 8.35, 0), (28.6, .5, 1.1), (.72, .66, .56, .5), (UNI, 0, 0, 0), True)
    for q_ in (-1, 1): a_ = pt(i, (q_*(w+3.6), 0.)); lampe(a_[0]+tg[0]*sg*1.2, y[i]-.2, a_[2]+tg[1]*sg*1.2, math.atan2(-tg[1]*sg, tg[0]*sg), 1.)
p_ = p; TU.mets("tunnel"); INFOS["tunnel"] = np.round(np.c_[p[k0:k1+1, 0], y[k0:k1+1], p[k0:k1+1, 1]], 2).tolist()
# ---------------------------------------------------------------- la ville
LX_, LZ_ = [-450., -330., -211., -95., 25., 148.], [-1018., -900., -780., -660., -542.]; DX_ = [4.5, 4.5, 6.5, 4.5, 4.5, 4.5]; DZ_ = [4.5, 4.5, 6.5, 4.5, 4.5]; VI = defaultdict(Tas); SOLV = Tas(); COLV = []; TROTT = 3.4; ya = PLAINE; yt = PLAINE+.13
SOLV.quad((VX0, ya, VZ1), (VX1, ya, VZ1), (VX1, ya, VZ0), (VX0, ya, VZ0), (.0, 0, 0, 0), (0, 0, 0, 0))
MURS = [hx(c) for c in ("#d9b48a", "#c98f6e", "#e6d3b0", "#b9867a", "#a9b0a6", "#cfa46a", "#e0c4b0", "#94A3AD", "#c27a5a", "#d8cbb8")]; ENS = [hx(c) for c in ("#ff5a3c", "#ffb03a", "#4fd0ff", "#ff6fb0", "#7dff9a", "#fff0c8", "#b08bff")]
def immeuble(T_, x, z, a, L, D, et, g, boutique=True, y0=yt, style=None):   # facade vers l'avant (+z local), dos et cotes simples
    r_ = np.random.default_rng(g); M = repere(x, y0, z, a); co = MURS[r_.integers(len(MURS))]*r_.uniform(.85, 1.08); st = r_.integers(0, 4) if style is None else style; H_ = 4.2+3.1*(et-1) if boutique else 3.1*et+.3; c4 = (*co, r_.random()); h0 = 4.2 if boutique else .3; ni = lambda k, e=0: (k, st+(8 if boutique else 0), min(et, 60), e); x0, z0 = L/2, D/2
    for (ax, az), (bx, bz), f in (((-x0, z0), (x0, z0), 1), ((x0, z0), (x0, -z0), 0), ((x0, -z0), (-x0, -z0), 0), ((-x0, -z0), (-x0, z0), 0)): T_.quad(M(ax, -.6, az), M(bx, -.6, bz), M(bx, H_, bz), M(ax, H_, az), c4, (MUR, st+(8 if boutique and f else 0), min(et, 60), f), 0., -.6, None, True)
    cl = (*np.clip(co*1.18+.05, 0, 1), .5)
    if boutique:   # bandeau, store, enseigne lumineuse
        T_.boite(M, (0, 4.10, z0+.12), (L+.1, .20, .30), cl, ni(UNI)); en = ENS[r_.integers(len(ENS))]
        ew = min(L*.62, 5.4)/2; eh = ew*.125*1.12; T_.quad(M(-ew, 3.62-eh, z0+.035), M(ew, 3.62-eh, z0+.035), M(ew, 3.62+eh, z0+.035), M(-ew, 3.62+eh, z0+.035), (*en, c4[3]), (NEONN, 2, int(r_.integers(0, 16)), int(round(ew*20))))
        if r_.random() < .55: q = min(L*.86, 9.); h_ = 3.05; T_.quad(M(-q/2, h_-.45, z0+1.35), M(q/2, h_-.45, z0+1.35), M(q/2, h_+.12, z0+.05), M(-q/2, h_+.12, z0+.05), (*en*.55, .5), (UNI, 2, 0, 0)); T_.quad(M(-q/2, h_-.72, z0+1.35), M(q/2, h_-.72, z0+1.35), M(q/2, h_-.45, z0+1.35), M(-q/2, h_-.45, z0+1.35), (*en*.6, .5), (UNI, 2, 0, 0))
    if st in (0, 2):
        for e in range(1, et): T_.boite(M, (0, h0+3.1*(e-1)+.02 if boutique else .3+3.1*e, z0+.05), (L, .12, .12), cl, ni(UNI))
    if st == 1:   # balcons filants
        for e in range(1, et): yy = h0+3.1*(e-1)+.05 if boutique else .3+3.1*e; T_.boite(M, (0, yy, z0+.45), (L*.9, .10, .95), cl, ni(UNI), True); T_.boite(M, (0, yy+.52, z0+.9), (L*.9, .9, .04), (.10, .11, .13, .5), ni(METAL))
    if st == 3:
        for k in range(int(L/5)+1): T_.boite(M, (-x0+.25+(L-.5)*k/max(int(L/5), 1), H_/2+h0/2, z0+.10), (.34, H_-h0, .22), cl, ni(UNI))
    if et < 9 and st != 1 and r_.random() < .65:   # comble brise
        m_ = 1.5; hh = 2.6; ct = (*hx("#4d5663" if r_.random() < .6 else "#a2583f"), r_.random()); T_.boite(M, (0, H_+.12, 0), (L+.5, .28, D+.5), cl, ni(UNI))
        q = [(-x0, z0), (x0, z0), (x0, -z0), (-x0, -z0)]; q2 = [(np.sign(a_)*(abs(a_)-m_*.7), np.sign(b_)*(abs(b_)-m_)) for a_, b_ in q]
        for i in range(4): a_, b_, c_, d_ = q[i], q[(i+1) % 4], q2[(i+1) % 4], q2[i]; T_.quad(M(a_[0], H_+.26, a_[1]), M(b_[0], H_+.26, b_[1]), M(c_[0], H_+hh, c_[1]), M(d_[0], H_+hh, d_[1]), ct, ni(TOIT))
        T_.quad(*[M(u, H_+hh, v) for u, v in q2], ct, ni(TOIT))
        for k in range(max(1, int(L/4))):
            u = -L/2+L*(k+.5)/max(1, int(L/4)); T_.boite(M, (u, H_+1.25, z0-.62), (1.25, 1.7, 1.3), cl, ni(UNI)); T_.quad(M(u-.45, H_+.6, z0+.04), M(u+.45, H_+.6, z0+.04), M(u+.45, H_+1.85, z0+.04), M(u-.45, H_+1.85, z0+.04), (1., .72, .4, r_.random()), (VERRE, 0, 0, 0))
        T_.boite(M, (L*.3, H_+hh+.5, 0), (.9, 1.6, .6), (.45, .27, .2, .5), ni(UNI)); H_ += hh
    else:
        T_.boite(M, (0, H_+.3, 0), (L+.24, .62, D+.24), cl, ni(UNI)); T_.boite(M, (L*.2, H_+1.3, -D*.1), (3.2, 1.8, 2.8), (.5, .5, .5, .5), ni(UNI))
        if et > 12: T_.boite(M, (0, H_+4, 0), (L*.5, 7, D*.5), c4, (MUR, 0, 60, 0)); T_.boite(M, (0, H_+12, 0), (.25, 10, .25), (.3, .3, .3, .5), ni(METAL)); T_.boite(M, (0, H_+17.2, 0), (.5, .5, .5), (1., .08, .05, 1.), (NEONN, 1, 0, 0), True)
    COLV.append([x, y0+H_/2, z, L/2, H_/2+.5, D/2, a]); return H_
SPEC = {(2, 1): "place", (4, 3): "fete", (0, 3): "parking", (3, 0): "parc"}; g_ = 0; INFOS["blocs"] = {}
def arrondi(x0, x1, z0, z1, r_, n=5): return [(cx+r_*math.cos(a), cz+r_*math.sin(a)) for cx, cz, a0 in ((x1-r_, z1-r_, 0), (x0+r_, z1-r_, P/2), (x0+r_, z0+r_, P), (x1-r_, z0+r_, 1.5*P)) for a in a0+np.linspace(0, P/2, n+1)]
arbres_ville = []
for i in range(5):
    for j in range(4):
        x0, x1, z0, z1 = LX_[i]+DX_[i], LX_[i+1]-DX_[i+1], LZ_[j]+DZ_[j], LZ_[j+1]-DZ_[j+1]; ex, ei = arrondi(x0, x1, z0, z1, 5.), arrondi(x0+.18, x1-.18, z0+.18, z1-.18, 4.82); m = len(ex); T_ = SOLV
        for k in range(m): a, b, c, d = ex[k], ex[(k+1) % m], ei[(k+1) % m], ei[k]; q = [(a[0], ya-.02, a[1]), (b[0], ya-.02, b[1]), (b[0], yt-.02, b[1]), (a[0], yt-.02, a[1])]; T_.quad(*q[::-1] if np.dot(np.cross(np.subtract(q[1], q[0]), np.subtract(q[3], q[0])), (a[0]-(x0+x1)/2, 0, a[1]-(z0+z1)/2)) < 0 else q, (.75, 0, 0, 0), (1, 0, 0, 0)); T_.quad((a[0], yt-.02, a[1]), (b[0], yt-.02, b[1]), (c[0], yt, c[1]), (d[0], yt, d[1]), (.75, 0, 0, 0), (1, 0, 0, 0), n=(0, 1, 0))
        sp = SPEC.get((i, j)); T_.plus([(a, yt, b) for a, b in ei], (0, 1, 0), [(a, b) for a, b in ei], (.8, 0, 0, 0), (2 if sp != "parc" else 2, 0, 0, 0), [(0, k+1, k) for k in range(1, m-1)]); INFOS["blocs"]["%d_%d" % (i, j)] = [x0, x1, z0, z1, sp or ""]; cx, cz = (x0+x1)/2, (z0+z1)/2; T2 = VI["%d" % (i*4+j)]
        COLV.append([cx, yt-1., cz, (x1-x0)/2-.1, 1., (z1-z0)/2-.1, 0.])
        for k, (px, pz, a_) in enumerate([(x0+(x1-x0)*t, z1-.75, 0) for t in (.12, .37, .63, .88)]+[(x0+(x1-x0)*t, z0+.75, P) for t in (.25, .5, .75)]+[(x1-.75, z0+(z1-z0)*t, P/2) for t in (.2, .5, .8)]+[(x0+.75, z0+(z1-z0)*t, -P/2) for t in (.35, .65)]): lampe(px, yt, pz, a_-P/2, 1.05)
        if sp in ("place", "parc"):
            T_.plus([(a, yt+.03, b) for a, b in arrondi(x0+9, x1-9, z0+9, z1-9, 12., 8)], (0, 1, 0), [(a, b) for a, b in arrondi(x0+9, x1-9, z0+9, z1-9, 12., 8)], (.3, 0, 0, 0), (3, 0, 0, 0), [(0, k+1, k) for k in range(1, 35)])
            for k in range(26): a_ = k*2.4; q = 14+36*math.sqrt((k+.5)/26); arbres_ville.append((cx+q*math.cos(a_)*.95, yt, cz+q*math.sin(a_), rg.uniform(7, 11.), int(rg.integers(0, 5))))
            continue
        if sp in ("fete", "parking"): continue
        prox = math.exp(-((cx+35)/210)**2-((cz+790)/170)**2)
        for sd in range(4):
            lo, ho = (x0+TROTT, x1-TROTT) if sd < 2 else (z0+TROTT+13.5, z1-TROTT-13.5); u = lo
            while u < ho-6:
                L = float(rg.uniform(11, 19)); L = ho-u if ho-u-L < 9 else L; g_ += 1
                if rg.random() < .07 and lo+5 < u < ho-22: u += 5.; continue   # une venelle
                D = float(rg.uniform(11, 13.4)); et = int(rg.integers(3, 6)+prox*rg.uniform(0, 5)); 
                if prox > .55 and rg.random() < .22 and L > 13: et = int(rg.integers(13, 24))
                m = u+L/2; x, z, a_ = [(m, z1-TROTT-D/2, 0), (m, z0+TROTT+D/2, P), (x1-TROTT-D/2, m, P/2), (x0+TROTT+D/2, m, -P/2)][sd]; immeuble(T2, x, z, a_, L-.02, D, et, g_, rg.random() < .72); u += L
        for k in range(7): arbres_ville.append((cx+rg.uniform(-26, 26), yt, cz+rg.uniform(-26, 26), rg.uniform(5.5, 9), int(rg.integers(0, 4))))
        if j == 1 or j == 2:   # l'avenue plantee
            zz = z1-1.6 if j == 1 else z0+1.6
            for t in np.linspace(.06, .94, 9): 
                if min(abs(t-q) for q in (.12, .37, .63, .88, .25, .5, .75)) > .035: arbres_ville.append((x0+(x1-x0)*t, yt, zz, rg.uniform(6., 7.5), 4))
# ---------------------------------------------------------------- maisons de campagne, le long des routes
MA_ = defaultdict(Tas); pris = []
def maisonnette(x, z, a, g, y):
    r_ = np.random.default_rng(g); L, D = r_.uniform(8.5, 13), r_.uniform(7, 8.6); et = 1+int(r_.random() < .4); M = repere(x, y, z, a); T_ = MA_[case(x, z)]; co = MURS[r_.integers(len(MURS))]*r_.uniform(.9, 1.1); c4 = (*np.clip(co, 0, 1), r_.random()); H_ = 2.9*et+.3; x0, z0 = L/2, D/2; h_ = D*.36; ct = (*hx(("#a8543a", "#8f4a38", "#5a5f6b", "#b06a45")[r_.integers(4)]), r_.random()); cl = (.85, .82, .75, .5)
    for (ax, az), (bx, bz), f in (((-x0, z0), (x0, z0), 1), ((x0, z0), (x0, -z0), 0), ((x0, -z0), (-x0, -z0), 0), ((-x0, -z0), (-x0, z0), 0)): T_.quad(M(ax, -3, az), M(bx, -3, bz), M(bx, H_, bz), M(ax, H_, az), c4, (MUR, 4, et, f), 0., -3., None, True)
    for s_ in (-1, 1): 
        a_, b_, c_ = M(s_*x0, H_, s_*z0), M(s_*x0, H_, -s_*z0), M(s_*x0, H_+h_, 0); T_.plus([a_, b_, c_], np.array([M(1, 0, 0)[k]-M(0, 0, 0)[k] for k in range(3)])*s_, [(0, 20), (D, 20), (D/2, 20+h_)], c4, (UNI, 0, 0, 0), [(0, 1, 2)])
        e = .5; q = [(-x0-e, H_-.12, s_*(z0+e)), (x0+e, H_-.12, s_*(z0+e)), (x0+e, H_+h_+.12, 0), (-x0-e, H_+h_+.12, 0)]; q = q if s_ > 0 else [q[1], q[0], q[3], q[2]]; T_.quad(*[M(*k) for k in q], ct, (TOIT, 0, 0, 0)); T_.quad(*[M(k[0], k[1]-.10, k[2]) for k in q[::-1]], cl, (UNI, 0, 0, 0)); T_.boite(M, (0, H_-.17, s_*(z0+e)), (L+1.05, .16, .08), cl, (UNI, 0, 0, 0))
    T_.boite(M, (L*.27, H_+h_+.2, D*.08), (.7, 1.9, .6), (.55, .30, .22, .5), (UNI, 0, 0, 0)); T_.boite(M, (0, -.05, z0+1.2), (2.4, .22, 2.3), (.6, .58, .54, .5), (UNI, 0, 0, 0)); T_.boite(M, (0, 2.55, z0+.75), (2.2, .10, 1.5), ct, (TOIT, 0, 0, 0), True)
    for s_ in (-1, 1): T_.boite(M, (s_*.98, 1.25, z0+1.35), (.10, 2.6, .10), cl, (UNI, 0, 0, 0))
    T_.boite(M, (.75, 2.05, z0+.09), (.14, .24, .14), (1., .68, .3, 1.), (NEONN, 1, 0, 0)); u, _, w_ = M(.6, 0, z0+1.4); lueurs.append((u, w_, .55, 5.)); COLV.append([x, y+H_/2, z, L/2, H_/2+1, D/2, a]); pris.append((x, z, 9.5))
lueurs = []; g_ = 5000
for nom, pas_ in (("littoral", 15), ("plaine", 17), ("descente", 26), ("bois", 26), ("col", 36), ("corniche", 14)):
    r = R[nom]; p, n, w = r["p"], r["n"], r["w"]
    for k in range(10, len(p)-10, pas_):
        for sg in (-1, 1):
            g_ += 1
            if rg.random() < (.50 if nom != "col" else .8): continue
            o_ = w+rg.uniform(11, 20); q = p[k]+n[k]*sg*o_
            if TOUT.query(q)[0] < w+9 or any(math.hypot(q[0]-s_[1]-3, q[1]-s_[2]) < 48 for s_ in SITES) or any(math.hypot(q[0]-a, q[1]-b) < c+11 for a, b, c in pris) or ecart(q[0], q[1]) < 26 or foret(q[None])[0] > .75 or (VX0-14 < q[0] < VX1+14 and VZ0-14 < q[1] < VZ1+14) or (abs(q[0]-PISTE[0]) < PISTE[2]+22 and abs(q[1]-PISTE[1]) < PISTE[3]+16): continue
            h = sol(q+np.array([(0, 0), (6, 0), (-6, 0), (0, 6), (0, -6)]), False)
            if np.ptp(h) > 2.4 or grille(COTE, q[None])[0] < 125 or (h.min() < EAU_LAC+1.2 and math.hypot((q[0]-960)/1.25, q[1]-1130) < 330): continue
            maisonnette(q[0], q[1], math.atan2(-n[k, 0]*sg, -n[k, 1]*sg), g_, float(h.max()-.45*np.ptp(h)+.12))
print("maisons", len(pris), "immeubles", len(COLV)-len(pris))
# ---------------------------------------------------------------- arbres
tr = []; PR = cKDTree(np.array([q[:2] for q in pris]))
def semer(n, dens, hmin, hmax, genre, espace):
    q = np.c_[rg.uniform(X0+40, X1-40, n), rg.uniform(Z0+40, Z1-40, n)]; q = q[rg.random(n) < dens(q)]; d, _ = TOUT.query(q); h = rg.uniform(hmin, hmax, len(q)); v, no_ = q, None; y = sol(q, False); y2 = sol(q+(3, 0), False); y3 = sol(q+(0, 3), False); pe = np.hypot(y2-y, y3-y)/3; e = ecart(q[:, 0], q[:, 1])
    ok = (d > 7.5+h*.18) & (grille(COTE, q) > 95+rg.uniform(0, 60, len(q))) & ~((grille(LAC, q) < 230) & (y < EAU_LAC+.8)) & (pe < 1.1) & (e > 5.) & (PR.query(q)[0] > 11.5) & (y < 96) & ~((q[:, 0] > VX0-6) & (q[:, 0] < VX1+6) & (q[:, 1] > VZ0-6) & (q[:, 1] < VZ1+6)) & ~((np.abs(q[:, 0]-PISTE[0]) < PISTE[2]+14) & (np.abs(q[:, 1]-PISTE[1]) < PISTE[3]+12))
    for s_ in SITES: ok &= ~((np.abs(q[:, 0]-s_[1]-3) < 21) & (np.abs(q[:, 1]-s_[2]+1) < 24))
    ok &= ~((np.abs(q[:, 0]) < 34) & (q[:, 1] < -17) & (q[:, 1] > -120) & (rg.random(len(q)) < .93))   # la vue de la terrasse reste ouverte
    q, y, h = q[ok], y[ok], h[ok]; ordre = rg.permutation(len(q)); occ = {}
    for i in ordre:
        a, b = int(q[i, 0]//espace), int(q[i, 1]//espace)
        if any(math.hypot(q[i, 0]-u, q[i, 1]-v_) < espace for da in (-1, 0, 1) for db in (-1, 0, 1) for u, v_ in occ.get((a+da, b+db), ())): continue
        occ.setdefault((a, b), []).append(q[i]); tr.append((q[i, 0], y[i]-.25, q[i, 1], h[i], genre(q[i], y[i])))
# essences : 0 chene, 1 chene haut, 2 frene, 3 tremble, 4 platane, 5 sapin, 6 pin, 7 buisson
def con(q, y):   # les sapins en altitude, les pins au bord de la mer et autour des Pins, ailleurs un melange par bosquets
    b = grille(b4, q[None])[0]+grille(b2, q[None])[0]*.6; t = rg.random()
    if q[0] < -1050 or (380 < q[0] < 680 and -40 < q[1] < 190): return 6 if t < .72 else (0 if t < .9 else 2)
    if y > 14 or b > 1.0: return 5 if t < .82 else 3
    return 3 if b < -1.1 else (5 if t < .16 else (2 if t < .42 else (0 if t < .72 else 1)))
semer(420000, lambda q: foret(q)*.55*(.22+.78*lisse(330, 90, TOUT.query(q)[0])), 6., 12.5, con, 5.2)
semer(34000, lambda q: (1-foret(q))*np.where(champ(q) > 1.5, 0., .16), 5., 9.5, lambda q, y: (6 if q[0] < -1050 else [0, 1, 2, 2, 3, 0][rg.integers(6)]), 9.)
semer(60000, lambda q: lisse(120, 20, TOUT.query(q)[0])*.35*(champ(q) < .5), 1.2, 2.6, lambda q, y: 7, 4.5)
r = R["plaine"]   # la route des platanes
for k in range(30, len(r["p"])-30, 5):
    for sg in (-1, 1):
        q = r["p"][k]+r["n"][k]*sg*(r["w"]+2.7)
        if TOUT.query(q)[0] > r["w"]+2.2 and not any(abs(q[0]-s_[1]-3) < 21 and abs(q[1]-s_[2]) < 30 for s_ in SITES) and PR.query(q)[0] > 9: tr.append((q[0], sol(q, False)[0]-.2, q[1], rg.uniform(9.5, 12.), 4))
q_ = json.load(open(os.path.dirname(os.path.abspath(__file__))+"/../donnees/quartier.json"))["arbres"]   # ceux du quartier
for i, (x, z) in enumerate(q_): tr.append((x, -.05, -z, 5.6+1.9*((i*37) % 11)/10, (2, 4, 0, 1, 3, 2, 1)[i % 7]))
# les haies : au bord de certaines parcelles, des buissons serres et un grand arbre de temps en temps
for a_, b_ in HAIES:
    L_ = float(np.linalg.norm(b_-a_)); n_ = int(L_/1.55); t = (np.arange(n_)+.5)/max(n_, 1); q = a_+(b_-a_)*t[:, None]+rg.normal(0, .22, (n_, 2)); d = TOUT.query(q)[0]; pr_ = PR.query(q)[0]; y = sol(q, False); tro = grille(b4, q)
    for i in range(n_):
        if d[i] < 9 or pr_[i] < 13 or tro[i] > 1.35 or (abs(q[i, 0]-PISTE[0]) < PISTE[2]+14 and abs(q[i, 1]-PISTE[1]) < PISTE[3]+12) or any(abs(q[i, 0]-s_[1]-3) < 23 and abs(q[i, 1]-s_[2]+1) < 26 for s_ in SITES): continue
        tr.append((q[i, 0], y[i]-.12, q[i, 1], rg.uniform(1.5, 2.5), 7))
        if rg.random() < .055: tr.append((q[i, 0], y[i]-.25, q[i, 1], rg.uniform(7, 11.5), [0, 1, 2, 2, 3][rg.integers(5)]))
tr += arbres_ville; tr = np.array(tr, '<f4'); tr_ = tr; B.mets("arbres", v=tr); print("arbres", len(tr))
# ---------------------------------------------------------------- bottes de paille, dans les chaumes
bo_ = []
for q in rg.uniform((X0+100, Z0+100), (X1-100, Z1-100), (60000, 2)):
    c_, bd = champ(q[None])[0], bord(q[None])[0]
    if c_ == 5 and bd > 5 and all((q[0]-u[0])**2+(q[1]-u[2])**2 > 23**2 for u in bo_): y = sol(q[None], False)[0]; bo_.append((q[0], y, q[1], rg.random()*6.28))
B.mets("bottes", v=np.array(bo_, '<f4')); print("bottes", len(bo_))
# ---------------------------------------------------------------- lumieres au sol
NL = 2048; LM = np.zeros((NL, NL), 'f8'); px = (X1-X0)/NL; pz = (Z1-Z0)/NL
def tache(x, z, f, h, R_=34.):
    i, j = (x-X0)/px, (z-Z0)/pz; k = int(R_/px)+1; a, b = int(i), int(j); u, v = np.arange(max(a-k, 0), min(a+k+1, NL)), np.arange(max(b-k, 0), min(b+k+1, NL)); r2 = ((u+.5)*px+X0-x)[None]**2+((v+.5)*pz+Z0-z)[:, None]**2; LM[v[0]:v[-1]+1, u[0]:u[-1]+1] += f*(1/(1+r2/(h*h))**1.5)*lisse(R_*R_, R_*R_*.3, r2)
for x, y_, z, a, f, b in lamp: tache(x+1.5*math.cos(a), z-1.5*math.sin(a), f, 5.4)
for x, z, f, h in lueurs: tache(x, z, f, h, 18)
for s_ in SITES: tache(s_[1]+3, s_[2]+9, .8, 7.); tache(s_[1], s_[2]-10, .5, 7.)
for c in COLV[:0]: pass
LM += 0; lv = np.clip(LM, 0, 4); im_ = np.sqrt(lv/4); 
qx, qz = np.meshgrid((np.arange(NL//4)+.5)*px*4+X0, (np.arange(NL//4)+.5)*pz*4+Z0); qq = np.c_[qx.ravel(), qz.ravel()]; ys = sol(qq, False); import cv2
g4 = lambda a: cv2.resize(a.reshape(NL//4, NL//4).astype('f4'), (NL, NL), interpolation=cv2.INTER_LINEAR); lac_ = grille(LAC, qq) < 300; prof = np.where(lac_, EAU_LAC-ys, MER-ys); TM = np.zeros((NL, NL)); LS = LM; LM = TM
for i in range(k0, k1, 5): tache(p_[i, 0], p_[i, 1], 1.1, 5.5, 14)
TM = LM; LM = LS; dens = np.zeros((NL, NL), 'f4'); np.add.at(dens, (np.clip(((tr_[:, 2]-Z0)/pz).astype(int), 0, NL-1), np.clip(((tr_[:, 0]-X0)/px).astype(int), 0, NL-1)), tr_[:, 3]**2/60); dens = 1-np.exp(-gaussian_filter(dens, 1.5)*2.4)
im4 = np.dstack([im_, dens, np.clip(g4(prof)/12*.5+.5, 0, 1), np.sqrt(np.clip(TM, 0, 4)/4)]); open(DST+"/lampes_%dx%d.rgba" % (NL, NL), "wb").write((np.clip(im4, 0, 1)*255+.5).astype('u1').tobytes())
# ---------------------------------------------------------------- lampadaire et balise : un seul modele chacun, a l'origine, la crosse vers +x
ML = Tas(); M = repere(0, 0, 0, 0); fer = (.13, .17, .17, .5)
def tube(T_, pts_, r0, r1, col, nat_, n=8):
    pts_ = np.array(pts_, 'f8'); m = len(pts_); an = np.arange(n+1)*2*P/n
    for i in range(m-1):
        a, b = pts_[i], pts_[i+1]; d = (b-a)/np.linalg.norm(b-a); x = np.cross(d, (0, 0, 1.)); x = x/np.linalg.norm(x) if np.linalg.norm(x) > .01 else np.array((1., 0, 0)); y = np.cross(d, x); ra, rb = r0+(r1-r0)*i/(m-1), r0+(r1-r0)*(i+1)/(m-1); no_ = np.cos(an)[:, None]*x+np.sin(an)[:, None]*y; v = np.concatenate([a+no_*ra, b+no_*rb]); f = [q for k in range(n) for q in ((k, k+n+1, k+1), (k+1, k+n+1, k+n+2))]; g_ = np.cross(v[f[0][1]]-v[f[0][0]], v[f[0][2]]-v[f[0][0]]); f = f if np.dot(g_, no_[0]) > 0 else [q[::-1] for q in f]; T_.plus(v, np.concatenate([no_, no_]), (0, 0), col, nat_, f)
tube(ML, [(0, -.3, 0), (0, .55, 0)], .105, .10, fer, (METAL, 1, 0, 0)); tube(ML, [(0, .55, 0), (0, 5.1, 0)], .062, .048, fer, (METAL, 1, 0, 0)); tube(ML, [(0, 5.1, 0), (.10, 5.45, 0), (.38, 5.68, 0), (.75, 5.74, 0), (1.12, 5.68, 0)], .04, .032, fer, (METAL, 1, 0, 0)); tube(ML, [(1.35, 5.70, 0), (1.35, 5.58, 0), (1.35, 5.44, 0)], .06, .27, fer, (METAL, 1, 0, 0), 12); tube(ML, [(1.35, 5.44, 0), (1.35, 5.36, 0), (1.35, 5.30, 0)], .20, .05, (1., .74, .40, 1.), (NEONN, 1, 0, 0), 12); ML.mets("m_lampe")
MB = Tas(); tube(MB, [(0, -.3, 0), (0, .92, 0)], .055, .05, (.93, .92, .88, .5), (UNI, 0, 0, 0)); tube(MB, [(0, .92, 0), (0, .98, 0)], .05, .02, (.93, .92, .88, .5), (UNI, 0, 0, 0)); tube(MB, [(0, .66, 0), (0, .80, 0)], .057, .056, (.85, .12, .08, 1.), (NEONN, 3, 0, 0)); MB.mets("m_borne")
# ---------------------------------------------------------------- de quoi rouler dessus : triangles deplies, par case
KF = defaultdict(list); tv = VT[T]; [KF["%04d" % c_].append(tv[ci == c_].reshape(-1, 3)) for c_ in np.unique(ci)]
for k_, t_ in RU.items():
    for v, i in zip(t_.v, t_.i): KF[k_].append(v[np.asarray(i) - np.asarray(i).min()].reshape(-1, 3))
for l_ in GLC:
    a = np.array(l_); q0, q1 = a[:-1], a[1:]; h0, h1 = np.array((0, -.5, 0)), np.array((0, 1.05, 0)); f_ = np.stack([q0+h0, q1+h0, q1+h1, q0+h0, q1+h1, q0+h1], 1)
    for q in f_: KF[case(q[0, 0], q[0, 2])].append(q)
for v, i in zip(TU.v, TU.i): KF["tunnel"].append(v[np.asarray(i)-np.asarray(i).min()].reshape(-1, 3))
z_ = [(VX0, ya, VZ0), (VX1, ya, VZ0), (VX1, ya, VZ1), (VX0, ya, VZ0), (VX1, ya, VZ1), (VX0, ya, VZ1)]; KF["ville"].append(np.array(z_))
for k_, l_ in KF.items(): B.mets("k_"+k_, v=f4(np.concatenate(l_)))
# ---------------------------------------------------------------- on range
for k_, t_ in RU.items(): t_.mets("r"+k_)
for k_, t_ in GL.items(): t_.mets("g"+k_)
for k_, t_ in VI.items(): t_.mets("v"+k_)
for k_, t_ in MA_.items(): t_.mets("m"+k_)
SOLV.mets("sv"); B.mets("lampadaires", v=np.array(lamp, '<f4')); B.mets("bornes", v=np.array(bornes, '<f4')); INFOS["col"] = [[round(float(v), 2) for v in c] for c in COLV]; INFOS["rails"] = GLC; print("lampadaires", len(lamp), "bornes", len(bornes), "glissieres", len(GLC)); json.dump(INFOS, open(DST+"/monde.json", "w"), separators=(',', ':'))

np.savez(DST+"/reliefs.npz", H=sol(np.c_[GX.ravel(), GZ.ravel()], False).reshape(GX.shape).astype('f4'), arbres=tr_, col=np.array(COLV, 'f4'), cadre=np.array((X0, X1, Z0, Z1)), sites=np.array([s_[1:4] for s_ in SITES], 'f4'), lampes=np.array(lamp, 'f4'))
# le relief pour l'herbe en volume : hauteur (2 octets) du maillage exact, densite d'herbe, sous-bois
DT_ = Delaunay(pts); NR = 2048; u_, v_ = np.meshgrid((np.arange(NR)+.5)*(X1-X0)/NR+X0, (np.arange(NR)+.5)*(Z1-Z0)/NR+Z0); q = np.c_[u_.ravel(), v_.ravel()]
def rel_(q):
    t = DT_.find_simplex(q); t = np.maximum(t, 0); A = DT_.transform[t]; b = np.einsum('nij,nj->ni', A[:, :2], q-A[:, 2]); b = np.c_[b, 1-b.sum(1)]; T_ = DT_.simplices[t]; hh = (YS[T_]*b).sum(1); a_ = VS[T_]; n_ = np.cross(a_[:, 1]-a_[:, 0], a_[:, 2]-a_[:, 0]); ny = np.abs(n_[:, 1])/np.maximum(np.linalg.norm(n_, axis=1), 1e-9); m_ = matieres(np.c_[q[:, 0], hh, q[:, 1]], np.c_[ny*0, ny, ny*0]); return hh, m_
YS = sol(pts); VS = np.c_[pts[:, 0], YS, pts[:, 1]]
from concurrent.futures import ThreadPoolExecutor
r_ = list(ThreadPoolExecutor(4).map(rel_, np.array_split(q, 64))); hh = np.concatenate([a[0] for a in r_]); mm_ = np.concatenate([a[1] for a in r_]); d_ = 1-np.clip(np.maximum(mm_[:, 0], mm_[:, 1])*1.6, 0, 1)
hors = lambda x0, x1, z0, z1: (q[:, 0] > x0) & (q[:, 0] < x1) & (q[:, 1] > z0) & (q[:, 1] < z1)
d_[hors(VX0-2, VX1+2, VZ0-2, VZ1+2) | hors(-89, 89, -18.5, 85) | (np.abs(q[:, 0]-PISTE[0]) < PISTE[2]+4) & (np.abs(q[:, 1]-PISTE[1]) < PISTE[3]+4)] = 0
for s_ in SITES: d_[hors(s_[1]-12, s_[1]+18.5, s_[2]-18.5, s_[2]+14.5)] = 0
k_ = np.clip((hh+100)/600*65535, 0, 65535).astype(int); np.stack([k_ >> 8, k_ & 255, (np.clip(d_, 0, 1)*255).astype(int), (np.clip(mm_[:, 2], 0, 1)*255).astype(int)], 1).astype('u1').tofile(DST+"/relief_2048x2048.rgba"); print("relief", hh.min(), hh.max(), "herbe %.2f" % d_.mean())
np.savez(DST+"/routes.npz", p=RP[:, :2], w=RP[:, 3])
