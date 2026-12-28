"""Les objets qu'on achete et qu'on pose chez soi. Meme repere et meme format que les engins : y=0 au sol, +z devant ; pour le mur, z=0 contre le mur. python mobilier.py SORTIE [nom]"""
from vehicules import *
from vehicules import P, A
m_ = lambda c, r=.5, me=0., k=UNI: (hexa(c), k, r, me)
OR = m_("e0ab3c", .20, 1.); BOIS = m_("6b4026", .45); MARBRE = m_("e9e3d8", .28); TERRE = m_("b8623c", .8)
def bloc(b, f, lo, hi, h, tris, mat, coul=None, d=(.012, .03, .07, .14)): v, t, n = sculpte(f, lo, hi, h, tris); b.plus(v, t, n, mat, ao(f, v, n, d), coul); return v, n
def flamant():   # resine rose, une patte repliee, l'air vexe
    b = Pile(); R = m_("f07f98", .22)
    cou = spline([(0, .98, .20), (0, 1.12, .34), (0, 1.32, .30), (0, 1.46, .16), (0, 1.62, .13), (0, 1.74, .22), (0, 1.75, .33)], 7)
    def corps(p):
        d = U(ell(p, (0, .92, -.02), (.165, .17, .30)), ell(p, (0, .95, -.30), (.09, .09, .22)), .10)
        for a, c in zip(cou[:-1], cou[1:]): d = U(d, caps(p, a, c, .048, .048), .035)
        d = U(d, ell(p, (0, 1.755, .365), (.062, .066, .085)), .03); q = M(p); w = ell(q, (.135, .95, -.09), (.055, .125, .27)); d = U(d, w+.004*np.sin(q[..., 2]*52+q[..., 1]*16), .015); return d
    def c(v, n, c_, r): b_ = v[:, 2] < -.34; c_[b_, :3] = hexa("d95676"); e = (np.abs(v[:, 0]) > .1) & (v[:, 2] < -.18) & (v[:, 1] < .95); c_[e, :3] = hexa("e2607f")
    bloc(b, corps, (-.24, .68, -.56), (.24, 1.86, .50), .0115, 15000, R, c)
    def bec(p): return U(caps(p, (0, 1.75, .43), (0, 1.725, .51), .036, .027), caps(p, (0, 1.725, .51), (0, 1.665, .535), .027, .009), .02)
    bloc(b, bec, (-.06, 1.63, .38), (.06, 1.81, .57), .005, 2200, m_("f3e6d2", .25), lambda v, n, c_, r: c_.__setitem__((v[:, 1] < 1.712, slice(0, 3)), hexa("201b1c")))
    for s in (-1, 1): b.plus(*orienter(*sphere((s*.052, 1.775, .385), .0165)), m_("f6d13a", .1)); b.plus(*orienter(*sphere((s*.061, 1.777, .392), .009)), m_("101010", .05))
    b.plus(*tuyau(spline([(.055, .80, 0), (.05, .46, .02), (.045, .03, 0)], 8), .0135, 10), m_("e8637f", .3)); b.plus(*tuyau(spline([(-.055, .80, 0), (-.05, .55, .10), (-.03, .50, -.12), (.03, .47, -.02)], 8), .0135, 10), m_("e8637f", .3))
    for x, y in ((.05, .455), (-.05, .55)): b.plus(*orienter(*sphere((x, y, .02 if x > 0 else .095), .022)), m_("e8637f", .3))
    v, t, n = tournage([(.24, 0), (.245, .012), (.235, .03), (.19, .042), (.0005, .05)], 40, 'y'); b.plus(v, t, n, m_("2f6d4a", .6)); return {"corps": b}
def sphere(c, r, n=14): a = np.linspace(-P/2, P/2, n); return tournage([(max(r*np.cos(x), .0004), r*np.sin(x)) for x in a], 2*n, 'y', c)
def canard():   # un metre de caoutchouc jaune ; couine quand on appuie
    b = Pile(); J = m_("f8c51c", .16)
    def f(p): q = M(p); d = U(ell(p, (0, .34, -.03), (.40, .30, .46)), ell(p, (0, .50, -.42), (.17, .13, .20)), .16); d = U(d, boule(p, (0, .82, .16), .255), .09); return U(d, ell(q, (.36, .40, -.07), (.085, .15, .26)), .05)
    bloc(b, f, (-.52, -.01, -.70), (.52, 1.12, .50), .018, 13000, J)
    def bec(p): h = ell(p, (0, .80, .43), (.135, .036, .13)); l = ell(p, (0, .755, .41), (.11, .028, .105)); return U(h, l, .012)
    bloc(b, bec, (-.16, .70, .26), (.16, .86, .58), .008, 3000, m_("ee6b1f", .2))
    for s in (-1, 1): b.plus(*orienter(*sphere((s*.115, .905, .352), .050)), m_("fdfdf8", .08)); b.plus(*orienter(*sphere((s*.121, .908, .380), .030)), m_("121212", .04)); b.plus(*orienter(*sphere((s*.112, .922, .405), .008)), m_("ffffff", .04))
    return {"corps": b}
def nain():   # nain de jardin, tout sourire, un doigt bien leve
    b = Pile(); peau = m_("e9a987", .4)
    def corps(p): q = M(p); d = ell(p, (0, .30, 0), (.165, .20, .145)); d = U(d, ell(p, (0, .16, .01), (.155, .11, .14)), .05); return U(d, caps(q, (.12, .40, .0), (.205, .29, .05), .052, .046), .03)
    def coul(v, n, c_, r): cei = np.abs(v[:, 1]-.235-.0*v[:, 2]) < .024; c_[v[:, 1] < .215, :3] = hexa("35507a"); c_[cei, :3] = hexa("3a2216")
    bloc(b, corps, (-.29, .03, -.2), (.29, .54, .2), .008, 7000, m_("2f7a52", .5), coul)
    v, t, n = sculpte(lambda p: pave(p, (0, .235, .148), (.030, .026, .008), .006), (-.05, .19, .12), (.05, .28, .17), .005, 500); b.plus(v, t, n, OR)
    for s in (-1, 1): bloc(b, lambda p: np.maximum(ell(p, (s*.075, .035, .055), (.062, .05, .115)), -p[..., 1]), (s*.075-.08, -.01, -.08), (s*.075+.08, .10, .19), .008, 1300, m_("4a2c1a", .4))
    bloc(b, lambda p: U(ell(p, (0, .555, .01), (.105, .10, .10)), M(p)[..., 0]*0+ell(M(p), (.104, .55, .0), (.022, .035, .02)), .012), (-.15, .43, -.12), (.15, .67, .13), .006, 3500, peau)
    b.plus(*orienter(*sphere((0, .545, .112), .031)), m_("e58a72", .35))
    def barbe(p): d = ell(p, (0, .455, .075), (.105, .125, .055)); d = U(d, ell(p, (0, .37, .10), (.05, .09, .035)), .05); d = U(d, ell(M(p), (.045, .512, .115), (.05, .021, .024)), .012); return d+.0045*np.sin(p[..., 0]*150+np.sin(p[..., 1]*38)*1.4)
    bloc(b, barbe, (-.13, .26, .0), (.13, .57, .17), .0055, 6500, m_("f2eee4", .75))
    for s in (-1, 1): b.plus(*orienter(*sphere((s*.040, .585, .094), .0165)), m_("fbfaf5", .1)); b.plus(*orienter(*sphere((s*.040, .585, .1055), .0085)), m_("1a2a3a", .05)); b.plus(*tuyau(spline([(s*.062, .606, .087), (s*.040, .617, .098), (s*.018, .609, .102)], 5), .0075, 7), m_("f2eee4", .75))
    def chap(p): d = caps(p, (0, .655, .0), (0, .87, -.02), .105, .035); d = U(d, caps(p, (0, .87, -.02), (.035, .985, -.055), .035, .012), .02); return np.maximum(U(d, tore(p, (0, .628, .0), .100, .022, 1., rot('x', P/2)), .012), .605-p[..., 1])
    bloc(b, chap, (-.15, .59, -.15), (.15, 1.02, .15), .007, 4000, m_("c1301f", .5))
    # main droite levee, majeur tendu ; main gauche sur la hanche
    def mains_(p): d = caps(p, (-.205, .29, .05), (-.225, .42, .135), .042, .036); d = U(d, boule(p, (-.228, .455, .15), .043), .02); return d
    bloc(b, mains_, (-.30, .22, -.02), (-.15, .52, .21), .006, 1800, m_("2f7a52", .5), lambda v, n, c_, r: c_.__setitem__((v[:, 1] > .425, slice(0, 3)), hexa("e9a987")))
    def doigts(p): d = caps(p, (-.232, .46, .165), (-.234, .568, .168), .0145, .0125); 
    dd = lambda p: np.minimum.reduce([caps(p, (-.232, .465, .165), (-.234, .572, .170), .0150, .0125), caps(p, (-.258, .470, .160), (-.262, .488, .186), .0150, .0140), caps(p, (-.206, .470, .160), (-.202, .488, .186), .0150, .0140), caps(p, (-.183, .462, .152), (-.190, .474, .178), .0140, .0130), caps(p, (-.262, .44, .165), (-.236, .452, .196), .0140, .0125)])
    bloc(b, dd, (-.29, .42, .12), (-.16, .60, .22), .004, 2600, peau); b.plus(*orienter(*sphere((.205, .275, .06), .044)), peau); return {"corps": b}
def buste():   # notre ours en empereur, marbre blanc, laurier d'or
    b = Pile()
    v, t, n = tournage([(.17, 0), (.17, .03), (.15, .04), (.14, .07), (.135, .60), (.15, .63), (.17, .645), (.17, .68), (.0005, .68)], 4, 'y', dur=20); a = P/4; R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); b.plus(v*(1.3, 1, 1.3)@R.T, t, n@R.T, m_("3b4a44", .25))
    def f(p):
        q = M(p); d = ell(p, (0, .92, 0), (.24, .17, .14)); d = U(d, caps(p, (0, .95, 0), (0, 1.12, .01), .085, .085), .05); d = U(d, ell(p, (0, 1.22, .01), (.135, .135, .13)), .04); d = U(d, ell(p, (0, 1.185, .115), (.065, .052, .065)), .03); d = U(d, tore(q, (.108, 1.335, -.01), .028, .020), .02); d = U(d, boule(q, (.108, 1.335, -.018), .03), .01)
        d = U(d, ell(p, (0, 1.212, .172), (.024, .017, .016)), .006); d = S(d, boule(q, (.052, 1.245, .128), .0145), .008); d = U(d, ell(q, (.05, 1.272, .118), (.03, .009, .014)), .008)
        for k in range(5): d = U(d, caps(p, (-.24+.03*k, .98-.035*k, .06), (.10+.03*k, .86-.045*k, .135-.012*k), .013, .013), .012)
        return np.maximum(d, .72-p[..., 1]*1.)
    bloc(b, f, (-.30, .68, -.2), (.30, 1.42, .24), .0085, 15000, MARBRE)
    for s in (-1, 1):
        for i in range(9): u = i/8; an = s*(.25+u*2.35); c = np.array((.140*np.sin(an), 1.285-.012*u, .012-.0+.135*np.cos(an)*-1)); d = np.array((s*np.cos(an)*.9, .55, np.sin(abs(an))*.9)); d /= np.linalg.norm(d); e = c+d*.05; bloc(b, lambda p: capse(p, c, e, .013, .003, (np.sin(an), 0, -np.cos(an)), .35), c-.07, c+.07, .006, 220, OR)
    return {"corps": b}
def trone():   # pour celui qui recoit : dore, capitonne, beaucoup trop grand
    b = Pile(); VEL = m_("8d1626", .8, 0., CUIR)
    capi = lambda u, w: .010*np.minimum(np.abs(np.sin((u+w)*24)), np.abs(np.sin((u-w)*24)))**.6
    f = lambda p: U(pave(p, (0, .43, .03), (.27, .065, .26), .06), np.maximum(pave(p, (0, .98, -.235), (.25, .46, .045), .04)-capi(p[..., 0], p[..., 1])*(p[..., 2] > -.24), np.sqrt(p[..., 0]**2+(p[..., 1]-1.16)**2)*(p[..., 1] > 1.16)-.27), .02); bloc(b, f, (-.33, .34, -.32), (.33, 1.5, .33), .0105, 15000, VEL)
    def cadre(p):
        q = M(p); d = np.maximum(pave(p, (0, .95, -.265), (.315, .56, .035), .02), -(pave(p, (0, .96, -.2), (.245, .46, .2), .04))); d = np.where(p[..., 1] > 1.2, np.maximum(d, np.sqrt(p[..., 0]**2+(p[..., 1]-1.2)**2)-.315), d); d = np.minimum(d, pave(p, (0, .345, .02), (.31, .045, .295), .02))
        d = U(d, caps(q, (.29, .30, .27), (.30, .02, .29), .034, .024), .03); d = U(d, caps(q, (.29, .30, -.25), (.30, .02, -.29), .034, .024), .03); d = U(d, boule(q, (.302, .035, .295), .042), .01); d = U(d, caps(q, (.30, .66, -.24), (.315, .665, .20), .030, .034), .02); d = U(d, tore(q, (.315, .635, .215), .034, .024, 1., rot('y', P/2)), .015); return U(d, caps(q, (.30, .38, .17), (.312, .62, .19), .024, .022), .03)
    bloc(b, cadre, (-.40, -.02, -.34), (.40, 1.58, .36), .0105, 17000, OR, None, (.01, .03, .06))
    for i, x in enumerate(np.linspace(-.24, .24, 7)): y = 1.2+np.sqrt(max(.315**2-x*x, 0)); h = .11+.09*(1-abs(x)/.24); b.plus(*orienter(*tournage([(.026, -.02), (.020, .02), (.007, h)], 14, 'y', (x, y, -.265))), OR); b.plus(*orienter(*sphere((x, y+h+.012, -.265), .019)), m_(("c02234", "2a5fb0")[i % 2], .05))
    for s in (-1, 1): bloc(b, lambda p: pave(p, (s*.312, .700, -.03), (.030, .014, .17), .013), (s*.312-.05, .67, -.22), (s*.312+.05, .73, .16), .008, 700, VEL)
    return {"corps": b}
def lampe():   # champignon des annees 70, verre laiteux orange
    b = Pile(); g = Pile(); v, t, n = tournage([(.12, 0), (.125, .01), (.115, .022), (.05, .05), (.036, .12), (.036, .34), (.055, .40)], 40, 'y'); b.plus(v, t, n, m_("d9dadc", .12, 1.)); v, t, n = tournage([(.045, .37), (.12, .385), (.215, .405), (.235, .43), (.225, .49), (.18, .55), (.11, .59), (.04, .605), (.0005, .607)], 48, 'y'); g.plus(v, t, n, (hexa("ff8a3c"), PHARE, .1, 0.)); return {"corps": b, "globe": g}
def cactus():   # il a mis ses lunettes de soleil
    b = Pile(); v, t, n = tournage([(.13, 0), (.135, .01), (.165, .20), (.185, .205), (.19, .25), (.175, .255), (.165, .235), (.0005, .235)], 40, 'y'); b.plus(v, t, n, TERRE); v, t, n = tournage([(.165, .236), (.0005, .245)], 30, 'y'); b.plus(v, t, n, m_("5b4632", 1.))
    def f(p):
        q = p; an = np.arctan2(q[..., 0], q[..., 2]); d = caps(p, (0, .22, 0), (0, 1.02, 0), .105, .098)-.010*np.cos(an*12)
        for s, y in ((1, .60), (-1, .46)):
            a = np.arctan2(p[..., 2], p[..., 0]-s*.27); d = U(d, caps(p, (0, y, 0), (s*.25, y+.02, 0), .052, .052), .03); d = U(d, caps(p, (s*.27, y+.03, 0), (s*.275, y+.29, 0), .058, .054)-.006*np.cos(a*9), .03)
        return d
    bloc(b, f, (-.40, .20, -.14), (.40, 1.16, .14), .0095, 12000, m_("3f7f4b", .6)); r = np.random.default_rng(4); q = []
    for k in range(230): a = (round(r.uniform(0, 12))+.5)/12*2*P+P/12; y = r.uniform(.30, 1.05); d = np.array((np.sin(a), .12, np.cos(a))); p0 = np.array((0, y, 0))+d*(.105 if y < 1.02 else .09); q.append((p0, p0+d*.026))
    for p0, p1 in q[:200]: b.plus(*tuyau([p0, p1], [.0022, .0006], 4, bouts=False), m_("f3ecd2", .5))
    for s in (-1, 1): v, t, n = sculpte(lambda p: pave(p, (s*.052, .84, .118), (.042, .030, .008), .008), (s*.052-.06, .79, .09), (s*.052+.06, .89, .14), .005, 700); b.plus(v, t, n, m_("0c0c0f", .03))
    b.plus(*tuyau([(-.02, .852, .124), (.02, .852, .124)], .006, 8), m_("0c0c0f", .1)); [b.plus(*tuyau([(s*.092, .852, .114), (s*.125, .855, .0)], .005, 6), m_("0c0c0f", .1)) for s in (-1, 1)]; b.plus(*tuyau(spline([(-.034, .735, .118), (0, .722, .124), (.036, .742, .117)], 6), .006, 8), m_("16301c", .6))
    for i in range(7): a = i/7*2*P; c = np.array((.035*np.cos(a), 1.125, .035*np.sin(a))); bloc(b, lambda p: ell(p, c, (.024, .012, .024)), c-.04, c+.04, .008, 120, m_("ee5a86", .5))
    b.plus(*orienter(*sphere((0, 1.13, 0), .018)), m_("f4c93a", .6)); return {"corps": b}
def poisson():   # sur sa planche vernie : tete et queue bougent, il chante faux
    s = Pile(); f = lambda p: np.where(np.abs(p[..., 0]) > .24, np.sqrt((np.abs(p[..., 0])-.24)**2+p[..., 1]**2)-.115, np.abs(p[..., 1])-.115); g = lambda p: np.maximum(U(f(p), f(p)*1., .0), np.abs(p[..., 2]-.013)-.013)
    bloc(s, lambda p: pave(p, (0, 0, .014), (.36, .125, .014), .012)+0*p[..., 0], (-.40, -.16, -.01), (.40, .16, .05), .008, 1800, BOIS); v, t, n = sculpte(lambda p: pave(p, (0, -.098, .029), (.085, .014, .002), .002), (-.1, -.12, .02), (.1, -.08, .04), .005, 300); s.plus(v, t, n, OR)
    dos = lambda v, n, c_, r: [c_.__setitem__((v[:, 1] > .022, slice(0, 3)), hexa("3f6a4a")), c_.__setitem__((v[:, 1] < -.022, slice(0, 3)), hexa("e6dfc4"))]
    def corps(p): d = ell(p, (.0, 0, .075), (.21, .066, .045)); e = np.maximum(np.abs(p[..., 2]-.075)-.006, np.maximum(p[..., 1]-.115+np.abs(p[..., 0])*.35, np.abs(p[..., 0])-.09)); return U(d, np.maximum(e, -p[..., 1]), .012)+.0012*np.sin(p[..., 0]*190)*np.sin(p[..., 1]*190)
    C = Pile(); bloc(C, corps, (-.18, -.08, .02), (.13, .13, .13), .005, 7000, m_("7fa06a", .22), dos)
    T_ = Pile()   # origine a l'articulation x=.12
    def tete(p): d = ell(p, (.045, 0, 0), (.10, .064, .046)); d = S(d, ell(p, (.135, -.012, 0), (.055, .024, .06)), .008); return S(d, tore(p, (.0, 0, .0), .05, .0035, .4), .004)
    bloc(T_, tete, (-.04, -.08, -.06), (.16, .08, .06), .0045, 6000, m_("7fa06a", .22), dos); T_.plus(*orienter(*sphere((.055, .022, .040), .0145)), m_("f6e9b0", .06)); T_.plus(*orienter(*sphere((.058, .023, .049), .0075)), m_("0a0a0a", .04))
    Q_ = Pile(); bloc(Q_, lambda p: U(ell(p, (-.03, 0, 0), (.075, .036, .026)), np.maximum(np.abs(p[..., 2])-.006, np.maximum(np.abs(p[..., 1])+p[..., 0]*.75-.0, -p[..., 0]-.155+.05*np.cos(p[..., 1]*24))), .014), (-.19, -.14, -.05), (.06, .14, .05), .005, 3000, m_("7fa06a", .22), dos); return {"socle": s, "corps": C, "tete": T_, "queue": Q_}
def pouf():
    b = Pile(); 
    def f(p): r = np.sqrt(p[..., 0]**2+p[..., 2]**2); an = np.arctan2(p[..., 0], p[..., 2]); d = np.stack([r-.30, np.abs(p[..., 1]-.20)-.10], -1); return ln(np.maximum(d, 0))+np.minimum(d.max(-1), 0)-.10+.012*np.abs(np.cos(an*6))**6-.02*np.exp(-r*r/.01)*(p[..., 1] > .2)*-1
    bloc(b, f, (-.44, -.02, -.44), (.44, .44, .44), .013, 9000, m_("c9793a", .6, 0., CUIR)); b.plus(*orienter(*sphere((0, .292, 0), .026)), m_("8d4a20", .5, 0., CUIR)); return {"corps": b}
def pompe_():   # une vieille pompe a biere-lampe de garage : distributeur de cacahuetes geant
    b = Pile(); v, t, n = tournage([(.20, 0), (.21, .02), (.19, .05), (.07, .10), (.05, .16), (.05, .62), (.09, .68), (.15, .70), (.16, .74), (.155, .90), (.13, .94)], 40, 'y'); b.plus(v, t, n, m_("bf2a22", .15)); g = Pile(); v, t, n = tournage([(.12, .93), (.19, 1.00), (.215, 1.10), (.19, 1.21), (.10, 1.29)], 40, 'y'); g.plus(v, t, n, m_("dfeaea", .03)); v, t, n = tournage([(.11, 1.285), (.12, 1.30), (.10, 1.34), (.03, 1.37), (.0005, 1.372)], 32, 'y'); b.plus(v, t, n, m_("bf2a22", .15)); b.plus(*orienter(*sphere((0, 1.385, 0), .022)), CHROME)
    r = np.random.default_rng(2)
    for k in range(240): a, h, q = r.uniform(0, 2*P), r.uniform(.965, 1.12), r.uniform(.2, 1)**.5; R = np.interp(h, [.93, 1., 1.1, 1.21], [.10, .165, .19, .165]); b.plus(*orienter(*sphere((R*q*np.cos(a), h, R*q*np.sin(a)), .021, 6)), m_(("e2482f", "f4b52a", "3f86c4", "3d9b57", "f2ede0")[k % 5], .12))
    v, t, n = sculpte(lambda p: pave(p, (0, .82, .150), (.055, .065, .014), .008), (-.07, .74, .12), (.07, .90, .18), .006, 800); b.plus(v, t, n, CHROME); v, t, n = tournage([(.030, .16), (.030, .185), (.0005, .188)], 20, 'z', (0, .845, 0)); b.plus(v, t, n, OR); b.plus(*tuyau([(-.024, .845, .195), (.024, .845, .195)], .008, 8), CHROME); return {"corps": b, "globe": g}
def tableau():   # liege encadre de noyer : les photos des soirees s'y punaisent
    b = Pile(); W, H = .74, .48
    bloc(b, lambda p: np.maximum(pave(p, (0, 0, .020), (W, H, .020), .008), -pave(p, (0, 0, .05), (W-.055, H-.055, .045), .004)), (-.80, -.54, -.01), (.80, .54, .06), .009, 2600, BOIS)
    v, t, n = sculpte(lambda p: pave(p, (0, 0, .010), (W-.05, H-.05, .006), .002), (-.75, -.49, 0), (.75, .49, .03), .012, 900); b.plus(v, t, n, m_("b98a55", .95, 0., CUIR)); return {"corps": b}
L = {"tableau": tableau, "flamant": flamant, "canard": canard, "nain": nain, "buste": buste, "trone": trone, "lampe": lampe, "cactus": cactus, "poisson": poisson, "pouf": pouf, "bonbons": pompe_}
if __name__ == "__main__":
    for k in (sys.argv[2:] or L): ecrire("m_"+k, L[k](), {}, sys.argv[1])
