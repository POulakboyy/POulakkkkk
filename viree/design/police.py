"""Dessine les deux polices de l'appli et les écrit dans assets/.

« Virée Trace » sert aux titres et aux boutons. « Virée Phares » n'a que des chiffres, faits de
trois lignes parallèles, comme les feux d'une moto photographiés en pose longue.

Chaque lettre est un tracé de route : une ligne d'épaisseur constante, penchée comme une moto
en virage. Les coins alternent, large à l'extérieur et serré à la corde.

    pip install fonttools shapely
    python design/police.py
"""
import math
import pathlib

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from shapely import affinity
from shapely.geometry import LineString, Polygon, box
from shapely.ops import unary_union

UPM = 1000
W = 106          # épaisseur du trait
LEAN = 8         # degrés
CAP, XH, ASC, DESC = 700, 520, 740, -190
BIG, TIGHT = 224, 40   # rayon des coins, sur l'axe du trait
H = W / 2


def arc(cx, cy, r, a0, a1, n=20):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def path(*pts):
    """Ligne brisée dont les coins (x, y, rayon) sont arrondis."""
    out = []
    for i, p in enumerate(pts):
        if len(p) == 2 or i in (0, len(pts) - 1):
            out.append(p[:2])
            continue
        (x, y, r), a, b = p, pts[i - 1], pts[i + 1]
        ua, ub = [((q[0] - x), (q[1] - y)) for q in (a, b)]
        la, lb = math.hypot(*ua), math.hypot(*ub)
        ua, ub = (ua[0] / la, ua[1] / la), (ub[0] / lb, ub[1] / lb)
        half = math.acos(max(-1, min(1, ua[0] * ub[0] + ua[1] * ub[1]))) / 2
        t = min(r / math.tan(half), la * .98 if i == 1 else la / 2, lb * .98 if i == len(pts) - 2 else lb / 2)
        r = t * math.tan(half)
        p0, p1 = (x + ua[0] * t, y + ua[1] * t), (x + ub[0] * t, y + ub[1] * t)
        bis = (ua[0] + ub[0], ua[1] + ub[1])
        k = math.hypot(*bis)
        d = r / math.sin(half)
        c = (x + bis[0] / k * d, y + bis[1] / k * d)
        a0 = math.degrees(math.atan2(p0[1] - c[1], p0[0] - c[0]))
        a1 = math.degrees(math.atan2(p1[1] - c[1], p1[0] - c[0]))
        while a1 - a0 > 180: a1 -= 360
        while a1 - a0 < -180: a1 += 360
        out += arc(*c, r, a0, a1)
    # Deux points confondus feraient un éclat à cet endroit du trait.
    return [q for i, q in enumerate(out) if i == 0 or math.dist(q, out[i - 1]) > .5]


def ink(*lines, w=W):
    return unary_union([LineString(l).buffer(w / 2, cap_style=2, join_style=2, mitre_limit=2.5, quad_segs=24) for l in lines])


def loop(x0, y0, x1, y1, tl=TIGHT, tr=BIG, br=TIGHT, bl=BIG):
    """Boucle fermée : large en haut à droite et en bas à gauche, serrée ailleurs."""
    m = (y0 + y1) / 2
    ring = path((x0, m), (x0, y1, tl), (x1, y1, tr), (x1, y0, br), (x0, y0, bl), (x0, m))
    p = Polygon(ring)
    return p.buffer(H, join_style=1, quad_segs=24).difference(p.buffer(-H, join_style=1, quad_segs=24))


def clip(shape, lo, hi):
    """Coupe à l'horizontale les bouts des traits obliques."""
    return shape.intersection(box(-400, lo, 1400, hi))


def dot(x, y, s=W * 1.12):
    return box(x - s / 2, y, x + s / 2, y + s)


# Cotes sur l'axe du trait : bas, haut, gauche.
B, T, L = H, CAP - H, H
X = XH - H
G = {}   # nom : (forme, chasse)


def put(ch, shape, width, left=52, right=46):
    G[ch] = (affinity.translate(shape, left), width + left + right)


def build():
    # ---- chiffres, de même chasse sauf le 1
    n = 520
    R = n - H
    M = 372
    nums = {
        '0': loop(L, B, R, T),
        '1': ink(path((L + 36, T, 0), (L + 205, T, TIGHT), (L + 205, 0))),
        '2': ink(path((L, T), (R, T, BIG), (R, M, 60), (L, M - 18, BIG), (L, B, TIGHT), (n, B))),
        '3': ink(path((0, T), (R, T, BIG), (R, M, 110), (130, M)), path((130, M), (R, M, 110), (R, B, BIG), (0, B))),
        '4': clip(ink(path((L + 92, CAP + 60), (L, 196, TIGHT), (n + 6, 196)), [(R - 70, 440), (R - 70, 0)]), 0, CAP),
        '5': ink(path((n - 12, T), (L, T, TIGHT), (L, M + 26, TIGHT), (R, M + 26, BIG), (R, B, BIG), (0, B))),
        '6': unary_union([loop(L, B, R, M + 26, tr=170), ink(path((n - 40, T), (L, T, BIG), (L, 200)))]),
        '7': clip(ink(path((0, T), (R, T, TIGHT), (150, -90))), 0, CAP),
        '8': unary_union([loop(L + 16, M, R - 16, T, tl=60, tr=165, br=110, bl=110), loop(L, B, R, M, tl=110, tr=110, br=60, bl=165)]),
        '9': unary_union([loop(L, CAP - M - 26, R, T, bl=170), ink(path((R, 460), (R, B, BIG), (40, B)))]),
    }
    for k, g in nums.items():
        put(k, g, n, 50, 50)
    put('1', affinity.translate(nums['1'], -L - 36), 222, 52, 56)

    # ---- capitales
    n = 530; R = n - H; M = 356
    put('A', ink(path((L, 0), (L, T, BIG), (R, T, TIGHT), (R, 0)), [(L, 250), (R, 250)]), n)
    put('B', unary_union([loop(L, B, R, M, tl=0, tr=70, br=BIG, bl=TIGHT), loop(L, M, R - 26, T, tl=TIGHT, tr=150, br=60, bl=0)]), n)
    put('C', ink(path((n - 14, T), (L, T, TIGHT), (L, B, BIG), (n, B))), n - 10)
    put('D', loop(L, B, R, T, tl=TIGHT, tr=BIG + 30, br=130, bl=TIGHT), n)
    put('E', ink(path((n - 30, T), (L, T, TIGHT), (L, B, BIG), (n - 20, B)), [(L, M), (n - 70, M)]), n - 30)
    put('F', ink(path((n - 30, T), (L, T, TIGHT), (L, 0)), [(L, M - 20), (n - 80, M - 20)]), n - 50)
    put('G', ink(path((n - 30, T), (L, T, TIGHT), (L, B, BIG), (R, B, TIGHT), (R, M - 20, 0), (250, M - 20))), n)
    put('H', ink([(L, 0), (L, CAP)], [(R, 0), (R, CAP)], [(L, M), (R, M)]), n)
    put('I', ink([(L, 0), (L, CAP)]), W)
    put('J', ink(path((R - 60, CAP), (R - 60, B, BIG), (0, B))), n - 60)
    put('K', clip(ink([(L, 0), (L, CAP)], [(R + 40, CAP + 60), (L, 270)], [(210, 410), (R + 40, -60)]), 0, CAP), n + 24, 52, 26)
    put('L', ink(path((L, CAP), (L, B, TIGHT), (n - 40, B))), n - 50)
    m = 700
    put('M', ink(path((L, 0), (L, T, BIG), (m - H, T, TIGHT), (m - H, 0)), [(m / 2, T), (m / 2, 170)]), m)
    put('N', ink(path((L, 0), (L, T, TIGHT), (R, T, BIG), (R, 0))), n)
    put('O', loop(L, B, R + 10, T), n + 10)
    put('P', unary_union([ink([(L, 0), (L, T)]), loop(L, 250, R, T, tl=TIGHT, br=80, bl=0)]), n - 6)
    put('Q', unary_union([loop(L, B, R + 10, T), ink([(300, 190), (R + 60, -60)])]), n + 10)
    put('R', unary_union([ink([(L, 0), (L, T)]), loop(L, 270, R, T, tl=TIGHT, br=70, bl=0), clip(ink([(R - 190, 330), (R + 20, -60)]), 0, 300)]), n + 6)
    put('S', ink(path((n - 20, T), (L, T, TIGHT), (L, M, BIG - 40), (R, M, BIG - 40), (R, B, TIGHT), (6, B))), n - 4)
    put('T', ink([(0, T), (n - 10, T)], [((n - 10) / 2, T), ((n - 10) / 2, 0)]), n - 10, 34, 28)
    put('U', ink(path((L, CAP), (L, B, BIG), (R, B, TIGHT), (R, CAP))), n)
    put('V', clip(ink(path((20, CAP + 60), (n / 2, 30, 8), (n - 20, CAP + 60))), 0, CAP), n, 22, 14)
    put('W', clip(ink(path((20, CAP + 60), (208, 30, 8), (390, CAP - 90, 8), (572, 30, 8), (760, CAP + 60))), 0, CAP), 780, 22, 14)
    put('X', clip(ink([(20, CAP + 60), (n - 20, -60)], [(n - 20, CAP + 60), (20, -60)]), 0, CAP), n, 24, 20)
    put('Y', ink(path((L - 4, CAP), (L + 20, 330, 150), (R, 330)), path((R + 16, CAP), (R, 330, 0), (R - 30, B, BIG), (60, B))), n + 14, 40, 26)
    put('Z', ink(path((10, T), (R + 10, T, TIGHT), (L, B, TIGHT), (n, B))), n)

    # ---- minuscules
    n = 456; R = n - H; r = 172; m = 282
    small = dict(tr=r, bl=r)
    a = unary_union([loop(L, B, R, 300, tl=130, tr=0, br=TIGHT, bl=110), ink(path((40, X), (R, X, r), (R, 0)))])
    e = ink(path((n - 24, B), (L, B, r), (L, X, TIGHT), (R, X, r), (R, m - 40, 0), (L, m - 40)))
    o = loop(L, B, R, X, **small)
    c = ink(path((n - 20, X), (L, X, TIGHT), (L, B, r), (n - 10, B)))
    u = ink(path((L, XH), (L, B, r), (R, B, TIGHT), (R, XH)))
    i = ink([(L, 0), (L, XH)])
    put('a', a, n); put('e', e, n); put('o', o, n); put('c', c, n - 20); put('u', u, n)
    put('ı', i, W)
    put('b', unary_union([ink([(L, ASC), (L, 100)]), loop(L, B, R, X, tl=0, tr=r, br=80, bl=TIGHT)]), n)
    put('d', unary_union([ink([(R, ASC), (R, 0)]), loop(L, B, R, X, tl=80, tr=0, br=TIGHT, bl=r)]), n)
    put('f', ink(path((320, ASC - H), (L + 30, ASC - H, r - 30), (L + 30, 0)), [(0, X), (290, X)]), 310, 26, 22)
    put('g', unary_union([loop(L, B, R, X, tl=80, tr=TIGHT, br=0, bl=r), ink(path((R, 300), (R, DESC + H, r), (40, DESC + H)))]), n)
    put('h', ink([(L, ASC), (L, 0)], path((L, X), (R, X, r), (R, 0))), n)
    put('i', unary_union([i, dot(L, XH + 82)]), W)
    put('j', unary_union([ink(path((150, XH), (150, DESC + H, 120), (0, DESC + H))), dot(150, XH + 82)]), 150 + H, 10, 46)
    put('k', clip(ink([(L, ASC), (L, 0)], [(R + 40, XH + 60), (L, 170)], [(190, 330), (R + 40, -60)]), 0, ASC).difference(box(150, XH, 900, 900)), n + 14, 52, 20)
    put('l', ink(path((L, ASC), (L, B, 70), (190, B))), 184, 52, 26)
    w = 700
    put('m', ink([(L, XH), (L, 0)], path((L, X), (w - H, X, r), (w - H, 0)), [(w / 2, X), (w / 2, 0)]), w)
    put('n', ink([(L, XH), (L, 0)], path((L, X), (R, X, r), (R, 0))), n)
    put('p', unary_union([ink([(L, XH), (L, DESC)]), loop(L, B, R, X, tl=TIGHT, tr=r, br=80, bl=0)]), n)
    put('q', unary_union([ink([(R, XH), (R, DESC)]), loop(L, B, R, X, tl=80, tr=TIGHT, br=0, bl=r)]), n)
    put('r', ink(path((L, 0), (L, X, TIGHT), (300, X))), 296, 52, 22)
    put('s', ink(path((n - 40, X), (L, X, TIGHT), (L, m - 22, 100), (R - 14, m - 22, 100), (R - 14, B, TIGHT), (4, B))), n - 18)
    put('t', ink(path((L + 34, 680), (L + 34, B, r - 30), (330, B)), [(0, X), (310, X)]), 320, 26, 28)
    put('v', clip(ink(path((18, XH + 60), (n / 2, 24, 8), (n - 18, XH + 60))), 0, XH), n, 20, 12)
    put('w', clip(ink(path((18, XH + 60), (178, 24, 8), (330, XH - 60, 8), (482, 24, 8), (642, XH + 60))), 0, XH), 660, 20, 12)
    put('x', clip(ink([(18, XH + 60), (n - 18, -60)], [(n - 18, XH + 60), (18, -60)]), 0, XH), n, 22, 18)
    put('y', ink(path((L, XH), (L, B + 20, r), (R, B + 20, 0)), path((R, XH), (R, DESC + H, r), (40, DESC + H))), n)
    put('z', ink(path((14, X), (R, X, TIGHT), (L, B, TIGHT), (n - 6, B))), n)
    put('œ', unary_union([o, affinity.translate(e, R - H)]), n + R - H)
    put('æ', unary_union([a, affinity.translate(e, R - H)]), n + R - H)

    # ---- accents : des traits vifs, comme une trajectoire
    t = 96
    acute = lambda x, y: ink([(x - 62, y), (x + 74, y + 128)], w=t)
    grave = lambda x, y: ink([(x - 74, y + 128), (x + 62, y)], w=t)
    circ = lambda x, y: ink(path((x - 128, y), (x, y + 112, 12), (x + 128, y)), w=t)
    trema = lambda x, y: unary_union([dot(x - 98, y + 12, 104), dot(x + 98, y + 12, 104)])
    ced = lambda x, y: ink(path((x, 30), (x, -100, 30), (x - 104, -118)), w=84)
    marks = {'acute': acute, 'grave': grave, 'circ': circ, 'trema': trema}
    for ch, base, mk in [('é', 'e', 'acute'), ('è', 'e', 'grave'), ('ê', 'e', 'circ'), ('ë', 'e', 'trema'),
                         ('à', 'a', 'grave'), ('â', 'a', 'circ'), ('ù', 'u', 'grave'), ('û', 'u', 'circ'), ('ü', 'u', 'trema'),
                         ('ô', 'o', 'circ'), ('ö', 'o', 'trema'), ('î', 'ı', 'circ'), ('ï', 'ı', 'trema'),
                         ('É', 'E', 'acute'), ('È', 'E', 'grave'), ('Ê', 'E', 'circ'), ('À', 'A', 'grave'), ('Ç', 'C', None), ('ç', 'c', None),
                         ('Ô', 'O', 'circ'), ('Î', 'I', 'circ')]:
        g, adv = G[base]
        cx = (g.bounds[0] + g.bounds[2]) / 2
        top = (CAP if base.isupper() else XH) + 72
        G[ch] = (unary_union([g, marks[mk](cx, top) if mk else ced(cx + 20, 0)]), adv + (120 if ch in 'îïÎ' else 0))
        if ch in 'îïÎ':
            G[ch] = (affinity.translate(G[ch][0], 60), G[ch][1])

    # ---- ponctuation
    s = W * 1.12
    put('.', dot(s / 2, 0), s)
    put(',', ink([(96, s), (30, -110)], w=W), 130, 34, 34)
    put(':', unary_union([dot(s / 2, 40), dot(s / 2, 330)]), s)
    put("'", ink([(L, CAP), (L - 10, 480)], w=100), W, 40, 30)
    G['’'] = G["'"]
    put('-', ink([(0, 290), (240, 290)]), 240)
    put('–', ink([(0, 290), (380, 290)]), 380)
    put('+', ink([(0, 310), (400, 310)], [(200, 110), (200, 510)]), 400)
    put('/', ink([(20, -40), (300, CAP + 40)]), 320, 20, 20)
    put('?', unary_union([ink(path((0, T), (380, T, BIG), (380, 400, BIG - 60), (190, 340, 60), (190, 210))), dot(190, 0)]), 440)
    put('!', unary_union([ink([(L, CAP), (L, 220)]), dot(L, 0)]), W)
    put('%', unary_union([loop(48, 420, 220, T + 10, 20, 80, 20, 80).buffer(-14), loop(410, 48, 582, 290, 20, 80, 20, 80).buffer(-14), ink([(130, -10), (500, CAP + 10)], w=88)]), 630)
    put('(', ink(path((190, ASC), (L, ASC - 40, BIG), (L, DESC + 60, BIG), (190, DESC))), 190, 46, 10)
    put(')', ink(path((0, ASC), (190 - H, ASC - 40, BIG), (190 - H, DESC + 60, BIG), (0, DESC))), 190, 10, 46)
    put('‹', ink(path((200, 520), (50, 300, 20), (200, 80)), w=96), 230, 30, 20)
    G[' '] = (Polygon(), 230)
    G['\u00a0'] = G[' ']


def phares():
    """Les chiffres à trois lignes. Un trait qui en croise un autre passe au-dessus, comme un pont."""
    w, line = 190, 30
    h = w / 2
    n = 560
    l, r, b, t, m = h, n - h, h, CAP - h, CAP / 2
    tight = h + 6
    big = 236

    def stack(*strokes):
        out = Polygon()
        for s in strokes:
            ls = LineString(s)
            band = lambda d: ls.buffer(d, cap_style=2, join_style=1, quad_segs=24)
            lines = band(h).difference(band(h - line)).union(band(line / 2))
            out = out.difference(band(h + 16)).union(lines)
        return out

    def ring(x0, y0, x1, y1, *c):
        k = (y0 + y1) / 2
        p = Polygon(path((x0, k), (x0, y1, c[0]), (x1, y1, c[1]), (x1, y0, c[2]), (x0, y0, c[3]), (x0, k)))
        e = lambda d: p.buffer(d, join_style=1, quad_segs=24)
        lines = e(h).difference(e(h - line)).union(e(line / 2).difference(e(-line / 2))).union(e(-h + line).difference(e(-h)))
        return lines, e(h + 16).difference(e(-h - 16))

    top, _ = ring(l + 14, m, r - 14, t, tight, 180, 150, 150)
    low, over = ring(l, b, r, m, 150, 150, tight, 180)
    f = {
        '0': ring(l, b, r, t, tight, big, tight, big)[0],
        '1': stack(path((110, t), (330, t, tight), (330, 0))),
        '2': stack(path((0, t), (r, t, big), (r, m, tight), (l, m, big), (l, b, tight), (n, b))),
        '3': stack(path((0, t), (r, t, big), (r, m, tight), (150, m)), path((150, m), (r, m, big), (r, b, big), (0, b))),
        '4': stack(path((l, CAP), (l, 230, tight), (r - 30, 230)), [(r - 30, CAP), (r - 30, 0)]),
        '5': stack(path((n, t), (l, t, tight), (l, m, tight), (r, m, big), (r, b, big), (0, b))),
        '6': stack(path((n - 20, t), (l, t, big), (l, b, big), (r, b, tight), (r, m, big), (l + h, m))),
        '7': stack(path((0, t), (r, t, tight), (r, m, big), (220, m - 60, 160), (220, 0))),
        '8': top.difference(over).union(low),
        '9': stack(path((20, b), (r, b, big), (r, t, big), (l, t, tight), (l, m, big), (r - h, m))),
        ',': stack([(h + 50, 150), (h + 20, -90)]),
        '.': stack([(h, 150), (h, 0)]),
        '-': stack([(0, m), (300, m)]),
    }
    return {k: (affinity.translate(g, 34), {'1': 425, ',': w + 100, '.': w, '-': 300}.get(k, n) + 60) for k, g in f.items()} | {' ': (Polygon(), 240), '\u00a0': (Polygon(), 240)}


def write(glyph_set, family, file):
    names, cmap, glyphs, metrics = ['.notdef'], {}, {}, {}
    glyphs['.notdef'], metrics['.notdef'] = TTGlyphPen(None).glyph(), (500, 0)
    slant = math.tan(math.radians(LEAN))
    for ch, (shape, adv) in glyph_set.items():
        name = f'uni{ord(ch):04X}'
        names.append(name)
        cmap[ord(ch)] = name
        shape = affinity.affine_transform(shape, [1, slant, 0, 1, -slant * XH / 2, 0]).simplify(.35)
        pen = TTGlyphPen(None)
        polys = [] if shape.is_empty else getattr(shape, 'geoms', [shape])
        for p in polys:
            if p.geom_type != 'Polygon' or p.area < 40:
                continue
            for k, ring in enumerate([p.exterior, *p.interiors]):
                pts = [(round(x), round(y)) for x, y in ring.coords[:-1]]
                pts = [q for i, q in enumerate(pts) if q != pts[i - 1]]
                if len(pts) < 3:
                    continue
                if ring.is_ccw == (k == 0):
                    pts.reverse()
                pen.moveTo(pts[0])
                for q in pts[1:]:
                    pen.lineTo(q)
                pen.closePath()
        glyphs[name], metrics[name] = pen.glyph(), (round(adv), 0)
    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder(names)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    for g in names:
        metrics[g] = (metrics[g][0], getattr(fb.font['glyf'][g], 'xMin', 0) or 0)
    ps = family.replace(' ', '')
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=930, descent=-230)
    fb.setupNameTable({'familyName': family, 'styleName': 'Regular', 'psName': ps, 'fullName': family, 'uniqueFontIdentifier': ps})
    fb.setupOS2(sTypoAscender=930, sTypoDescender=-230, usWinAscent=1000, usWinDescent=260, sxHeight=XH, sCapHeight=CAP)
    fb.setupPost()
    out = pathlib.Path(__file__).parent.parent / 'assets' / file
    fb.save(out)
    print(out.name, len(names) - 1, 'signes,', out.stat().st_size // 1024, 'Ko')


build()
write(G, 'Viree Trace', 'VireeTrace.ttf')
write(phares(), 'Viree Phares', 'VireePhares.ttf')
