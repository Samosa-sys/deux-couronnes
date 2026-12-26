"""Château : enceinte (3 niveaux), donjon et bâtiments, portes.  blender -b --python chateau.py -- enceinte_1 ..."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *
R = 19.; N = 8; S = [(R * math.cos(math.pi / 8 + k * math.pi / 4), R * math.sin(math.pi / 8 + k * math.pi / 4)) for k in range(N)]; PORTE = R * math.cos(math.pi / 8); OUV = 4.6
def cotes():
    for k in range(N): yield S[k - 1], S[k], k == 0     # le côté 0 regarde +X : c'est celui de la porte
def fente(f, x, y, z, a, h=1.1): f.boite((x, y, z), (.12, .16, h), 'sombre', a, seg=9)
def creneaux(f, p0, p1, z, ep, mat, pas=1.5, l=.85, h=.95, dec=0.):
    d = Vector((p1[0] - p0[0], p1[1] - p0[1])); L = d.length; d /= L; n = max(1, int(L / pas)); a = math.atan2(d.y, d.x); w = Vector((d.y, -d.x))
    for i in range(n):
        q = Vector(p0) + d * ((i + .5) * L / n) + w * dec; f.boite((q.x, q.y, z), (l, ep, h), mat, a, seg=9); f.boite((q.x, q.y, z + h), (l + .12, ep + .12, .12), 'taille', a, seg=9)
def pan(f, p0, p1, h, ep, mat, hourd=False, chemin=True):
    d = Vector((p1[0] - p0[0], p1[1] - p0[1])); L = d.length; d /= L; a = math.atan2(d.y, d.x); m = (Vector(p0) + Vector(p1)) / 2; w = Vector((d.y, -d.x))
    f.boite((m.x, m.y, -1.5), (L, ep, h + 1.5), mat, a, dessus='taille'); f.boite((m.x + w.x * .16, m.y + w.y * .16, -1.5), (L, ep + .3, 2.3), mat, a, dessus='taille')
    f.boite((m.x + w.x * .1, m.y + w.y * .1, h - .3), (L, ep + .35, .3), 'taille', a, dessous=True)
    f.boite((m.x + w.x * (ep / 2 - .2), m.y + w.y * (ep / 2 - .2), h), (L, .4, .55), mat, a); creneaux(f, p0, p1, h + .55, .42, mat, dec=ep / 2 - .2)
    for i in range(1, int(L / 3.4) + 1): q = Vector(p0) + d * (i * L / (int(L / 3.4) + 1)) + w * (ep / 2 + .02); fente(f, q.x, q.y, h * .5, a + math.pi / 2)
    if hourd:
        o = w * (ep / 2 + .55); f.boite((m.x + o.x, m.y + o.y, h + .1), (L * .72, 1.5, 1.7), 'bois', a, dessous=True, ech=1.8)
        for i in range(5): q = Vector(p0) + d * (L * (.18 + .16 * i)); f.poutre((q.x + w.x * ep / 2, q.y + w.y * ep / 2, h - 1.1), (q.x + w.x * (ep / 2 + 1.2), q.y + w.y * (ep / 2 + 1.2), h + .1), .2, 'bois'); fente(f, q.x + w.x * (ep / 2 + 1.31), q.y + w.y * (ep / 2 + 1.31), h + .7, a + math.pi / 2, .6)
        q0 = m + w * (ep / 2 - .5); nx = L * .75 / 2; dx = Vector((d.x, d.y, 0)); W = Vector((w.x, w.y, 0)); b = Vector((q0.x, q0.y, h + 2.75)); f.nappe(b - dx * nx + W * 2.2 - Vector((0, 0, 1.05)), dx * 2 * nx, -W * 2.2 + Vector((0, 0, 1.05)), 'toit', 2.2); f.nappe(b + dx * nx + W * 2.2 - Vector((0, 0, 1.08)), -dx * 2 * nx, -W * 2.2 + Vector((0, 0, 1.05)), 'bois', 2.2)
def machicoulis(f, p0, p1, z, dep, mat='taille', pas=.95):
    """Corbeaux de pierre sous le parapet : ils portent la galerie d'où l'on tire vers le bas."""
    d = Vector((p1[0] - p0[0], p1[1] - p0[1])); L = d.length; d /= L; n = max(1, int(L / pas)); a = math.atan2(d.y, d.x); w = Vector((d.y, -d.x))
    for i in range(n): q = Vector(p0) + d * ((i + .5) * L / n) + w * dep; f.boite((q.x + w.x * .14, q.y + w.y * .14, z - .28), (.3, .62, .28), mat, a, dessous=True, seg=9); f.boite((q.x, q.y, z - .56), (.3, .34, .28), mat, a, dessous=True, seg=9)
def fleuron(f, x, y, z, k=1.): f.tour((x, y, z), .05 * k, .05 * k, .5 * k, 'or', 6, .5); f.tour((x, y, z + .5 * k), .15 * k, .15 * k, .1 * k, 'or', 8, .5, haut='or', bas=True); f.tour((x, y, z + .6 * k), .11 * k, 0, .55 * k, 'or', 8, .5)
def fanion(f, x, y, z, s=1.):
    """Longue flamme aux couleurs du camp au sommet d'une flèche."""
    f.tour((x, y, z), .045, .03, 1.9 * s, 'fer', 6, .5); q = [Vector((x + .04, y, z + 1.85 * s)), Vector((x + .04, y, z + 1.2 * s)), Vector((x + 2.1 * s, y + .3, z + 1.42 * s))]; f.face(q, [(0, 0), (0, .6), (1.6, .3)], 'camp'); f.face([p + Vector((0, .015, 0)) for p in q[::-1]], [(1.6, .3), (0, .6), (0, 0)], 'camp')
def tourelle(f, x, y, r, h, mat, toit=False, n=14, riche=0):
    if riche:
        k = 14 if r > 1.8 else 10
        for i in range(k): a = 2 * math.pi * i / k; f.boite((x + (r + .12) * math.cos(a), y + (r + .12) * math.sin(a), h - .75), (.42, .26, .55), 'taille', a, dessous=True, seg=9)
        f.tour((x, y, h * .52), r * 1.04, r * 1.04, .22, 'taille', n)
        if toit and riche > 1: fanion(f, x, y, h + 1.5 + r * 2.0)
    f.tour((x, y, -1.5), r * 1.18, r, 3.4, mat, n); f.tour((x, y, 1.9), r, r, h - 1.9, mat, n); f.tour((x, y, h - .5), r, r * 1.2, .5, 'taille', n); f.tour((x, y, h), r * 1.2, r * 1.2, .75, mat, n, haut='taille')
    k = 9
    for i in range(k): a = 2 * math.pi * i / k; f.boite((x + (r * 1.2 - .2) * math.cos(a), y + (r * 1.2 - .2) * math.sin(a), h + .75), (.45, r * .5, .9), mat, a, seg=9)
    for i in range(5): a = 2 * math.pi * i / 5 + math.atan2(y, x); fente(f, x + r * 1.0 * math.cos(a), y + r * 1.0 * math.sin(a), h * .62, a)
    if toit: f.tour((x, y, h + 1.55), r * 1.42, 0, r * 2.1, 'toit', n, 2.2); f.tour((x, y, h + 1.6), r * 1.36, r * .1, .1, 'bois', n, bas=True); f.tour((x, y, h + 1.5 + r * 2.05), .06, .02, 1.3, 'fer', 6)
def enceinte_1():
    f = Forme('enceinte_1'); rg = f.rng
    for p0, p1, pt in cotes():
        d = Vector((p1[0] - p0[0], p1[1] - p0[1])); L = d.length; d /= L; n = int(L / .42)
        for i in range(n):
            t = (i + .5) * L / n
            if pt and abs(t - L / 2) < OUV / 2: continue
            q = Vector(p0) + d * t; h = 3.5 + rg.uniform(-.22, .3); r = .21 + rg.uniform(-.02, .03); f.tour((q.x + rg.uniform(-.04, .04), q.y + rg.uniform(-.04, .04), -1.), r, r * .92, h + 1, 'rondin', 7, 1.3, 2.6); f.tour((q.x, q.y, h), r * .92, 0, .5, 'rondin', 7, 1.3)
        a = math.atan2(d.y, d.x); w = Vector((-d.y, d.x)); m = (Vector(p0) + Vector(p1)) / 2 + w * .32
        for z in (1.1, 2.7):
            if pt:
                for e in (-1, 1): c = m + d * e * (L / 4 + OUV / 4); f.boite((c.x, c.y, z), (L / 2 - OUV / 2, .16, .2), 'bois', a, dessous=True)
            else: f.boite((m.x, m.y, z), (L, .16, .2), 'bois', a, dessous=True)
    def guet(x, y, h=5.2):
        for i in (-1, 1):
            for j in (-1, 1): f.tour((x + i * 1.15, y + j * 1.15, -1), .2, .17, h + 3., 'rondin', 7, 1.3, 3)
        f.boite((x, y, h - .2), (3.2, 3.2, .2), 'bois', dessous=True)
        for i in (-1, 1): f.boite((x + i * 1.5, y, h), (.12, 3.2, 1.), 'bois'); f.boite((x, y + i * 1.5, h), (3.2, .12, 1.), 'bois')
        f.tour((x, y, h + 1.95), 2.7, 0, 1.7, 'toit', 4, 2.2, lisse=False, axe=Matrix.Rotation(math.pi / 4, 3, 'Z'))
        for i in (-1, 1): f.poutre((x - 1.1, y + i * 1.15, 1), (x + 1.1, y + i * 1.15, h - .4), .13, 'bois'); f.poutre((x + i * 1.15, y + 1.1, 1), (x + i * 1.15, y - 1.1, h - .4), .13, 'bois')
    for x, y in S[1:7]: guet(x * .97, y * .97)
    for e in (-1, 1): guet(PORTE, e * (OUV / 2 + 1.45), 4.6)
    for e in (-1, 1): f.nappe((PORTE + 1.64, e * (OUV / 2 + 1.45) - .45, 5.3), (0, .9, 0), (0, 0, -2.3), 'camp', 1, 3)
    f.boite((PORTE, 0, 4.4), (.9, OUV + .4, .5), 'bois', dessous=True); return f
def enceinte_n(nom, h, ep, mat, hourd, toit):
    f = Forme(nom)
    for p0, p1, pt in cotes():
        if pt:
            for y0, y1 in ((p0[1], -OUV / 2 - 2.2), (OUV / 2 + 2.2, p1[1])): pan(f, (PORTE, y0), (PORTE, y1), h, ep, mat)
        else: pan(f, p0, p1, h, ep, mat, hourd)
    riche = 2 if hourd else 1
    for p0, p1, pt in cotes():
        for q0, q1 in (((PORTE, p0[1]), (PORTE, -OUV / 2 - 2.2)), ((PORTE, OUV / 2 + 2.2), (PORTE, p1[1]))) if pt else ((p0, p1),):
            if not hourd or pt: machicoulis(f, q0, q1, h, ep / 2 + .12)
            d = Vector((q1[0] - q0[0], q1[1] - q0[1])); L = d.length; d /= L; w = Vector((d.y, -d.x)); a = math.atan2(d.y, d.x)
            if not pt:
                for t in (.3, .7):                                                     # contreforts et bannières
                    q = Vector(q0) + d * L * t + w * (ep / 2 + .3); f.boite((q.x, q.y, -1.5), (.8, .75, h * .62 + 1.5), mat, a, dessus='taille'); f.boite((q.x - w.x * .12, q.y - w.y * .12, h * .62), (.8, .5, .3), 'taille', a)
                m = Vector(q0) + d * L * .5 + w * (ep / 2 + (.24 if not hourd else 1.33)); z = h - .75 if not hourd else h + .55; f.nappe((m.x - d.x * .5, m.y - d.y * .5, z), (d.x, d.y, 0), (0, 0, -2.3 if not hourd else -1.5), 'camp', 1, 3); f.nappe((m.x + d.x * .5, m.y + d.y * .5, z), (-d.x, -d.y, 0), (0, 0, -2.3 if not hourd else -1.5), 'camp', 1, 3)
    for x, y in S: tourelle(f, x, y, 2.5 if not hourd else 2.8, h + (2.2 if not hourd else 3.4), mat, toit, riche=riche)
    H = h + 1.7
    for e in (-1, 1): tourelle(f, PORTE + .5, e * (OUV / 2 + 1.7), 2., H + .8, mat, toit, riche=riche)
    if hourd:                                                 # châtelet : pignon doré, herse levée, chaînes du pont
        f.face([(PORTE + 1.76, -1.9, H + .1), (PORTE + 1.76, 1.9, H + .1), (PORTE + 1.76, 0, H + 2.6)], [(0, 0), (1.9, 0), (.95, 1.2)], 'taille'); f.face([(PORTE + 1.4, 1.9, H + .1), (PORTE + 1.4, -1.9, H + .1), (PORTE + 1.4, 0, H + 2.6)], [(0, 0), (1.9, 0), (.95, 1.2)], 'taille')
        for e in (-1, 1): f.poutre((PORTE + 1.58, e * 2., H + .05), (PORTE + 1.58, 0, H + 2.7), .42, 'taille'); f.poutre((PORTE + 1.9, e * 2.05, 6.4), (PORTE + 2.05, e * 2.2, 3.2), .07, 'fer')
        fleuron(f, PORTE + 1.58, 0, H + 2.7, 1.4); f.tour((PORTE + 1.78, 0, H + .95), .5, .5, .06, 'or', 16, .5, haut='or', axe=Matrix.Rotation(math.pi / 2, 3, 'Y'))
        for i in range(8): a = i * math.pi / 4; f.poutre((PORTE + 1.8, 0, H + .95), (PORTE + 1.8, .78 * math.cos(a), H + .95 + .78 * math.sin(a)), .09, 'or')
        for i in range(7): f.poutre((PORTE + 1.3, -1.95 + .65 * i, 3.5), (PORTE + 1.3, -1.95 + .65 * i, 4.5), .09, 'fer'); f.tour((PORTE + 1.3, -1.95 + .65 * i, 3.3), .001, .05, .22, 'fer', 4)
        f.poutre((PORTE + 1.3, -2.2, 3.85), (PORTE + 1.3, 2.2, 3.85), .09, 'fer')
    f.boite((PORTE, 0, 4.35), (3.4, OUV + .8, H - 4.35), mat, dessous=True, dessus='taille'); creneaux(f, (PORTE + 1.5, -OUV / 2), (PORTE + 1.5, OUV / 2), H, .42, mat, 1.2, .7); creneaux(f, (PORTE - 1.5, OUV / 2), (PORTE - 1.5, -OUV / 2), H, .42, mat, 1.2, .7)
    n = 9                                                     # arc de la porte
    for i in range(n):
        a = math.pi * (i + .5) / n; y, z = OUV / 2 * math.cos(a), 2.75 + 1.75 * math.sin(a); f.boite((PORTE + 1.72, y, z - .12), (.22, .5, .55), 'taille', incl=(a - math.pi / 2, 'X'), dessous=True, seg=9)
    for e in (-1, 1): f.nappe((PORTE + 1.85, e * 1.55 - .45, 6. if h > 5.5 else 5.4), (0, .9, 0), (0, 0, -2.3), 'camp', 1, 3); f.nappe((PORTE + 1.84, e * 1.55 + .45, 6. if h > 5.5 else 5.4), (0, -.9, 0), (0, 0, -2.3), 'camp', 1, 3)
    return f
def maison(f, x, y, lx, ly, h, rot, mat='pierre', chem=False, etage=True):
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(rot, 4, 'Z'); P = lambda *p: M @ Vector(p); D = lambda *p: M.to_3x3() @ Vector(p); f.boite((x, y, -1), (lx, ly, h * .45 + 1), mat, rot); f.boite((x, y, h * .45), (lx + .25, ly + .25, h * .55), 'bois', rot, dessous=True, ech=1.8)
    X, Y = lx / 2 + .13, ly / 2 + .13
    for i in range(5):
        for e in (-1, 1): u = -X + i * 2 * X / 4; f.poutre(P(u, e * Y, h * .45), P(u, e * Y, h), .2, 'rondin')
    for e in (-1, 1): f.poutre(P(-X, e * Y, h * .47), P(X, e * Y, h * .47), .22, 'rondin'); f.poutre(P(-X, e * Y, h), P(X, e * Y, h), .22, 'rondin')
    t = ly * .62; o = .55; ys = Y + .5; zb = h - .5 * t / Y
    f.nappe(P(-X - o, -ys, zb), D(2 * (X + o), 0, 0), P(-X - o, 0, h + t) - P(-X - o, -ys, zb), 'toit', 2.2); f.nappe(P(X + o, ys, zb), D(-2 * (X + o), 0, 0), P(X + o, 0, h + t) - P(X + o, ys, zb), 'toit', 2.2)
    f.nappe(P(-X - o, -ys, zb - .1), P(-X - o, 0, h + t - .1) - P(-X - o, -ys, zb - .1), D(2 * (X + o), 0, 0), 'bois'); f.nappe(P(X + o, ys, zb - .1), P(X + o, 0, h + t - .1) - P(X + o, ys, zb - .1), D(-2 * (X + o), 0, 0), 'bois')
    for e in (-1, 1): f.face([P(e * X, -Y * e, h), P(e * X, Y * e, h), P(e * X, 0, h + t)], [(0, 0), (Y, 0), (Y / 2, t / 2)], 'bois'); f.poutre(P(e * (X + o), -ys, zb), P(e * (X + o), 0, h + t), .2, 'rondin'); f.poutre(P(e * (X + o), ys, zb), P(e * (X + o), 0, h + t), .2, 'rondin')
    for e in (-1, 1):
        for u in (-.28, .28): q = P(u * lx, e * (Y + .02), h * .62); f.boite(q, (.7, .1, .9), 'fenetre', rot, seg=9)
    q = P(0, -(ly / 2 + .03), 0); f.boite(q, (1.2, .14, 2.1), 'porte', rot, seg=3)
    if chem: c = P(-lx / 2 - .35, 0, 0); f.boite((c.x, c.y, -1), (1.3, 1.5, h + t + 2), 'pierre', rot, dessus='sombre')
def donjon_1():
    """Premier donjon : une grosse tour de pierre trapue, coiffée d'un étage de bois."""
    f = Forme('donjon'); x, lx, ly, h = -6., 10., 9., 7.6; f.boite((x, 0, -1.5), (lx + 1., ly + 1., 3.3), 'pierre', dessus='taille'); f.boite((x, 0, 1.8), (lx, ly, h - 1.8), 'pierre'); f.boite((x, 0, h - .3), (lx + .3, ly + .3, .3), 'taille', dessous=True)
    f.boite((x, 0, h), (lx + 1.3, ly + 1.3, 2.7), 'bois', dessous=True, ech=1.8); X, Y = (lx + 1.3) / 2, (ly + 1.3) / 2
    for i in range(6):
        for e in (-1, 1): u = -X + i * 2 * X / 5; f.poutre((x + u, e * Y, h), (x + u, e * Y, h + 2.7), .24, 'rondin'); f.poutre((x + u * .95, e * (ly / 2), h - 1.1), (x + u * .95, e * Y, h + .05), .2, 'bois')
    for i in range(5):
        for e in (-1, 1): u = -Y + i * 2 * Y / 4; f.poutre((x + e * X, u, h), (x + e * X, u, h + 2.7), .24, 'rondin'); f.poutre((x + e * lx / 2, u * .95, h - 1.1), (x + e * X, u * .95, h + .05), .2, 'bois')
    for i in range(5):
        for e in (-1, 1): u = -X + (i + .5) * 2 * X / 5; f.boite((x + u, e * (Y + .02), h + 1.2), (.5, .1, .8), 'sombre', seg=9)
    for i in range(4):
        for e in (-1, 1): u = -Y + (i + .5) * 2 * Y / 4; f.boite((x + e * (X + .02), u, h + 1.2), (.1, .5, .8), 'sombre', seg=9)
    z = h + 2.7; o = .6; A, B = Vector((x - X * .4, 0, z + 4.2)), Vector((x + X * .4, 0, z + 4.2)); q = [Vector((x - X - o, -Y - o, z - .35)), Vector((x + X + o, -Y - o, z - .35)), Vector((x + X + o, Y + o, z - .35)), Vector((x - X - o, Y + o, z - .35))]
    for pts in ([q[0], q[1], B, A], [q[2], q[3], A, B]): f.face(pts, [(0, 0), (X, 0), (X * .72, 2.8), (X * .28, 2.8)], 'toit')
    for pts in ([q[1], q[2], B], [q[3], q[0], A]): f.face(pts, [(0, 0), (Y, 0), (Y / 2, 2.8)], 'toit')
    f.face([p - Vector((0, 0, .05)) for p in q[::-1]], [(0, 0), (0, 5), (5, 5), (5, 0)], 'bois'); f.poutre(A + Vector((-.2, 0, .05)), B + Vector((.2, 0, .05)), .26, 'rondin'); fanion(f, B.x, 0, B.z)
    for u in (-2.7, 2.7):
        for e in (-1, 1): f.boite((x + u, e * (ly / 2 + .02), 4.3), (.6, .14, 1.4), 'fenetre', seg=9); f.boite((x + u, e * (ly / 2 + .08), 5.7), (1., .3, .25), 'taille', seg=9)
    X = x + lx / 2
    for u in (-2.8, 2.8): f.boite((X + .02, u, 4.3), (.14, .6, 1.4), 'fenetre', seg=9); f.boite((X + .08, u, 5.7), (.3, 1., .25), 'taille', seg=9)
    for i in range(5): f.boite((X + .7 + .38 * (4 - i), 0, -.6), (.5 + .38, 3.4, .6 + .2 * (i + 1)), 'taille', seg=9)
    f.boite((X + .1, 0, .9), (.6, 2.6, 3.3), 'taille', seg=3); f.boite((X + .36, 0, .95), (.16, 1.9, 2.9), 'porte', seg=9); f.nappe((X + .9, -.6, 10.), (0, 1.2, 0), (0, 0, -3.4), 'camp', 1, 5)
    maison(f, 2.5, 10., 8., 5., 4., 0., 'pierre'); maison(f, 2.5, -10., 6.5, 5., 3.6, math.pi, 'pierre', True); tourelle(f, -9.2, -10., 2.3, 5.6, 'pierre', True, 12); return f
def donjon_3():
    """Donjon royal : le même, grandi, avec tours élancées, contreforts, verrières et dorures."""
    f = donjon(3); x, lx, ly = -6., 10., 9.
    for sx in (-1, 1):
        for y in (-1.6, 1.6): f.boite((x + sx * 2.7 * 0 + y * 1.0, sx * (ly / 2 + .55), -1.5), (.9, 1.2, 9.), 'pierre', dessus='taille'); f.boite((x + y, sx * (ly / 2 + .4), 7.5), (.9, .8, .5), 'taille'); f.tour((x + y, sx * (ly / 2 + .4), 8.), .36, 0, 1.3, 'taille', 4, 1., lisse=False, axe=Matrix.Rotation(math.pi / 4, 3, 'Z'))
    X = x + lx / 2; f.boite((X + .06, 0, 6.), (.1, 2.2, 4.2), 'vitrail', seg=9)
    for i in range(5): f.boite((X + .12, -1.1 + .55 * i, 6.), (.12, .1, 4.2), 'taille', seg=9)
    for z in (6., 7.4, 8.8, 10.2): f.boite((X + .12, 0, z - .06), (.12, 2.4, .12), 'taille', seg=9)
    f.boite((X + .2, 0, 10.2), (.35, 2.9, .35), 'taille', seg=9, dessous=True); f.boite((X + .2, 0, 5.65), (.45, 2.9, .3), 'taille', seg=9, dessous=True); f.face([(X + .3, -1.45, 10.55), (X + .3, 1.45, 10.55), (X + .3, 0, 12.3)], [(0, 0), (1.4, 0), (.7, .9)], 'taille'); fleuron(f, X + .3, 0, 12.2, 1.1)
    return f
def donjon(niv=2):
    f = Forme('donjon'); x, lx, ly, h = -6., 10., 9., 14.
    f.boite((x, 0, -1.5), (lx + 1., ly + 1., 3.3), 'pierre', dessus='taille'); f.boite((x, 0, 1.8), (lx, ly, h - 1.8), 'pierre')
    for z in (5.6, 9.8, h - .35): f.boite((x, 0, z), (lx + .3, ly + .3, .3), 'taille', dessous=True)
    c = [(x - lx / 2, -ly / 2), (x + lx / 2, -ly / 2), (x + lx / 2, ly / 2), (x - lx / 2, ly / 2)]
    for i in range(4): creneaux(f, c[i], c[(i + 1) % 4], h, .45, 'pierre')
    for i, (px, py) in enumerate(c): g = h + 2.6 if niv == 2 else h + (4.2 if i in (1, 2) else 7.4); tourelle(f, px, py, 1.55 if niv == 2 else 1.75, g, 'pierre', True, 12, riche=niv - 1); (fleuron(f, px, py, g + 1.5 + 1.75 * 2.05, 1.2) if niv == 3 else None)
    X, Y, t = lx / 2 - .9, ly / 2 - .9, 4.4; z = h + .1; A, B = Vector((x - X * .45, 0, z + t)), Vector((x + X * .45, 0, z + t)); q = [Vector((x - X, -Y, z)), Vector((x + X, -Y, z)), Vector((x + X, Y, z)), Vector((x - X, Y, z))]
    for pts in ([q[0], q[1], B, A], [q[2], q[3], A, B]): f.face(pts, [(0, 0), (X, 0), (X * .72, 2.4), (X * .28, 2.4)], 'toit')
    for pts in ([q[1], q[2], B], [q[3], q[0], A]): f.face(pts, [(0, 0), (Y, 0), (Y / 2, 2.6)], 'toit')
    for zz in (6.6, 10.7):
        for e in (-1, 1):
            for u in (-2.7, 0, 2.7): f.boite((x + u, e * (ly / 2 + .02), zz), (.75, .14, 1.7), 'fenetre', seg=9); f.boite((x + u, e * (ly / 2 + .08), zz - .2), (1.15, .3, .2), 'taille', seg=9); f.boite((x + u, e * (ly / 2 + .08), zz + 1.7), (1.15, .3, .25), 'taille', seg=9)
            for u in (-2.4, 2.4): f.boite((x + e * (lx / 2 + .02), u, zz), (.14, .75, 1.7), 'fenetre', seg=9); f.boite((x + e * (lx / 2 + .08), u, zz + 1.7), (.3, 1.15, .25), 'taille', seg=9); f.boite((x + e * (lx / 2 + .08), u, zz - .2), (.3, 1.15, .2), 'taille', seg=9)
    X = x + lx / 2
    for i in range(5): f.boite((X + .7 + .38 * (4 - i), 0, -.6), (.5 + .38, 3.4, .6 + .2 * (i + 1)), 'taille', seg=9)
    f.boite((X + .1, 0, .9), (.6, 2.6, 3.3), 'taille', seg=3); f.boite((X + .36, 0, .95), (.16, 1.9, 2.9), 'porte', seg=9)
    for e in (-1, 1): f.nappe((X + (.24 if niv == 2 else .34), e * (2.4 if niv == 2 else 2.65) - .6, 9.6 if niv == 2 else 13.2), (0, 1.2, 0), (0, 0, -4.4 if niv == 2 else -7.4), 'camp', 1, 5)
    maison(f, 2.5, 10., 8., 5., 4., 0., 'pierre'); maison(f, 2.5, -10., 6.5, 5., 3.6, math.pi, 'pierre', True)
    tourelle(f, -9.2, -10., 2.3, 9.5 if niv == 2 else 12.5, 'pierre2', True, 12, riche=niv - 1)
    for i in range(4): a = i * math.pi / 2 + .6; f.boite((-9.2 + 2.28 * math.cos(a), -10 + 2.28 * math.sin(a), 6.6), (.16, .6, 1.4), 'fenetre', a, seg=9)
    return f
def porte(niv=2):
    """1 : rondins ; 2 : chêne bardé de fer ; 3 : chêne clouté d'or."""
    if niv != 2:
        out = []
        for e, n in ((-1, 'battant_g'), (1, 'battant_d')):
            f = Forme(n); L = OUV / 2 - .04
            if niv == 1:
                for i in range(6): f.tour((0, -e * (L * (i + .5) / 6), 0), .19, .18, 3.75 + .12 * (i % 2), 'rondin', 7, 1.3, 2.6); f.tour((0, -e * (L * (i + .5) / 6), 3.75 + .12 * (i % 2)), .18, 0, .4, 'rondin', 7, 1.3)
                for z in (.6, 1.9, 3.2): f.boite((-.2, -e * OUV / 4, z), (.14, L, .24), 'bois', dessous=True)
                f.poutre((-.24, -e * .15, .7), (-.24, -e * (L - .1), 3.2), .16, 'bois')
            else:
                f.boite((0, -e * OUV / 4, 0), (.28, L, 4.3), 'porte', dessous=True, ech=1.6)
                for z in (.35, 1.45, 2.55, 3.65): f.boite((.03, -e * OUV / 4, z), (.34, L - .06, .26), 'fer', dessous=True); [bille_or(f, .22, -e * (.22 + .37 * i), z + .13) for i in range(6)]
                f.poutre((.2, -e * (L - .06), .1), (.2, -e * (L - .06), 4.2), .12, 'or'); f.tour((.18, -e * (L - .5), 2.0), .26, .26, .08, 'or', 14, .5, haut='or', axe=Matrix.Rotation(math.pi / 2, 3, 'Y'))
            o = f.objet(); o.location = (0, e * OUV / 2, 0); out.append(o)
        return out
    out = []
    for e, n in ((-1, 'battant_g'), (1, 'battant_d')):
        f = Forme(n); f.boite((0, -e * OUV / 4, 0), (.24, OUV / 2 - .04, 4.3), 'porte', dessous=True, ech=1.6)
        for z in (.7, 2.1, 3.5): f.boite((.03, -e * OUV / 4, z), (.3, OUV / 2 - .1, .2), 'fer', dessous=True)
        o = f.objet(); o.location = (0, e * OUV / 2, 0); out.append(o)
    return out
def bille_or(f, x, y, z): f.tour((x, y, z), .055, .0, .07, 'or', 6, .5, axe=Matrix.Rotation(math.pi / 2, 3, 'Y'))
# --- Ce que les savoirs ajoutent (objets « opt_… », montrés par le jeu) -------------------
def marques():
    out = []
    t = Forme('opt_maconnerie')                              # talus de pierre au pied de l'enceinte
    for p0, p1, pt in cotes():
        for q0, q1 in (((PORTE, p0[1]), (PORTE, -OUV / 2 - 3.4)), ((PORTE, OUV / 2 + 3.4), (PORTE, p1[1]))) if pt else ((p0, p1),):
            d = Vector((q1[0] - q0[0], q1[1] - q0[1])); L = d.length; d /= L; w = Vector((d.y, -d.x)); a, b = Vector(q0), Vector(q1); D = Vector((d.x, d.y, 0)); W = Vector((w.x, w.y, 0)); A = Vector((a.x, a.y, 0)); r0, r1, zt = 1.0, 3.0, 1.75
            t.nappe(A + W * r1 - Vector((0, 0, 1.4)), D * L, W * (r0 - r1) + Vector((0, 0, zt + 1.4)), 'pierre'); t.nappe(A + W * r0 + Vector((0, 0, zt)), D * L, -W * .5, 'taille'); m = (a + b) / 2 + w * (r0 + .06); t.boite((m.x, m.y, zt - .12), (L, .3, .2), 'taille', math.atan2(d.y, d.x), dessous=True)
    for x, y in S: t.tour((x, y, -1.4), 4.5, 2.95, 3.3, 'pierre', 12, 2.); t.tour((x, y, 1.75), 3.05, 2.9, .24, 'taille', 12, haut='taille')
    out.append(t)
    f = Forme('opt_lames')                                   # forge en plein air : foyer, enclume, râtelier d'armes
    f.boite((7.4, -8., 0), (1.5, 1.1, .8), 'pierre2', dessus='taille'); f.boite((7.4, -8., .8), (1.1, .7, .06), 'braise', seg=9); f.boite((7.4, -8.7, 0), (1.7, .4, 2.3), 'pierre2'); f.tour((7.4, -8.35, 2.2), 1.05, .35, 1., 'fer', 4, 1., lisse=False, axe=Matrix.Rotation(math.pi / 4, 3, 'Z')); f.tour((7.4, -8.55, 3.1), .3, .26, 1.6, 'pierre2', 8, haut='sombre')
    f.tour((5.9, -7., 0), .3, .26, .55, 'ecorce', 9, .7, haut='aubier'); f.boite((5.9, -7., .55), (.62, .22, .2), 'fer', .3, dessous=True); f.boite((5.9, -7., .7), (.8, .18, .08), 'acier', .3, dessous=True)
    for e in (-1, 1): f.poutre((9.2, -8.1 + e * .9, 0), (9.2, -8.1 + e * .9, 1.5), .11, 'rondin')
    f.poutre((9.2, -9.05, 1.3), (9.2, -7.15, 1.3), .09, 'rondin'); f.poutre((9.2, -9.05, .45), (9.2, -7.15, .45), .09, 'rondin')
    for i in range(5): f.boite((9.32, -8.8 + .35 * i, .25), (.03, .07, 1.15), 'acier', seg=9); f.boite((9.32, -8.8 + .35 * i, 1.3), (.05, .24, .05), 'laiton', seg=9, dessous=True)
    out.append(f)
    g = Forme('opt_comptoirs')                               # deux étals couverts, sacs, tonneaux, balance
    for k, (x, y, rot) in enumerate(((11.2, 6.4, .5), (8.6, 7.2, .1))):
        M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(rot, 4, 'Z'); P = lambda *p: M @ Vector(p); D = lambda *p: M.to_3x3() @ Vector(p)
        for i in (-1, 1): g.poutre(P(i * 1.05, -.6, -.2), P(i * 1.05, -.6, 2.05), .1, 'rondin'); g.poutre(P(i * 1.05, .7, -.2), P(i * 1.05, .7, 2.5), .1, 'rondin')
        for i in range(6): m = 'camp' if i % 2 else 'toile'; g.nappe(P(-1.2 + .4 * i, -.95, 1.92), D(.4, 0, 0), D(0, 1.8, .62), m, 1., 3.); g.nappe(P(-.8 + .4 * i, -.95, 1.92), D(-.4, 0, 0), D(0, 0, -.28), m, 1., 3.); g.nappe(P(-1.2 + .4 * i, -.95, 1.64), D(.4, 0, 0), D(0, 0, .28), m, 1., 3.)
        g.boite(P(0, -.35, 0), (2.1, .7, .85), 'bois', rot); r = g.rng
        for i in range(5): q = P(-.8 + .4 * i, -.35, .85); g.tour((q.x, q.y, q.z), .15, .17, .16, 'bois' if i % 2 else 'cuir', 8, .5, haut=('or', 'minerai', 'chaume', 'tabard', 'or')[i])
        for i in range(3): q = P(-.7 + .6 * i, .5, 0); g.tour((q.x, q.y, 0), .27, .2, .55, 'toile_brune', 8, .5, haut='toile')
    out.append(g)
    v = Forme('opt_oeil'); x = -14.4                          # la vigie : mât-tour, nid et grand fanal
    for i in (-1, 1):
        for j in (-1, 1): v.poutre((x + i * 1.35, j * 1.35, -.5), (x + i * .55, j * .55, 19.), .26, 'rondin')
    for k in range(6):
        z, q0, q1 = 1.5 + 2.9 * k, 1.29 - .125 * k, 1.29 - .125 * (k + 1)
        for i in (-1, 1): v.poutre((x - q0, i * q0, z), (x + q1, i * q1, z + 2.9), .11, 'bois'); v.poutre((x + i * q0, q0, z), (x + i * q1, -q1, z + 2.9), .11, 'bois'); v.poutre((x - q0, i * q0, z), (x + q0, i * q0, z), .12, 'bois'); v.poutre((x + i * q0, q0, z), (x + i * q0, -q0, z), .12, 'bois')
    v.tour((x, 0, 18.8), 1., 1.55, .5, 'bois', 10); v.tour((x, 0, 19.3), 1.55, 1.55, .9, 'bois', 10, haut='bois'); v.tour((x, 0, 20.2), .5, .5, 1.1, 'fenetre', 10); [v.poutre((x + .55 * math.cos(a), .55 * math.sin(a), 20.1), (x + .55 * math.cos(a), .55 * math.sin(a), 21.4), .08, 'laiton') for a in [i * math.pi / 3 for i in range(6)]]
    v.tour((x, 0, 21.3), 1.3, 0, 1.6, 'toit', 10, 1.6, bas=True); fleuron(v, x, 0, 22.8, 1.5)
    for a in (.4, 2.5, 4.6): v.boite((x + 1.5 * math.cos(a), 1.5 * math.sin(a), 20.2), (.34, .1, .16), 'sombre', a, dessous=True, seg=9); v.boite((x + 1.68 * math.cos(a), 1.68 * math.sin(a), 20.3), (.13, .08, .09), 'sombre', a, dessous=True, seg=9)        # corbeaux
    out.append(v)
    s = Forme('opt_garde')                                   # deux chevaliers de bronze au pied des marches, tapis et candélabres
    for e in (-1, 1):
        x, y = 3.1, e * 2.7; s.boite((x, y, -.2), (1.15, 1.15, .5), 'taille'); s.boite((x, y, .3), (.9, .9, .8), 'pierre2', dessus='taille'); z = 1.1
        for q in (-.11, .11): s.tour((x, y + q, z), .09, .1, .75, 'laiton', 8)
        s.tour((x, y, z + .7), .26, .17, .3, 'laiton', 10); s.tour((x, y, z + .95), .17, .25, .45, 'laiton', 10); s.tour((x, y, z + 1.4), .25, .1, .12, 'laiton', 10); s.tour((x, y, z + 1.5), .13, .13, .24, 'laiton', 10); s.tour((x, y, z + 1.74), .13, .0, .1, 'laiton', 10); s.poutre((x + .1, y, z + 1.0), (x + .3, y, z + 1.05), .1, 'laiton'); s.boite((x + .32, y, z + .02), (.03, .1, 1.05), 'laiton', seg=9); s.boite((x + .32, y, z + 1.05), (.05, .34, .06), 'or', seg=9, dessous=True)
        for q in (-.32, .32): s.tour((x, y + q, z + .95), .09, .1, .4, 'laiton', 8)
    s.boite((2.6, 0, -.02), (4.6, 1.5, .05), 'camp', dessous=True); [s.boite((2.6, e * .72, -.01), (4.6, .08, .06), 'or') for e in (-1, 1)]; out.append(s)
    return [q.objet() for q in out]
def trebuchet():
    """Grand trébuchet de la cour : le bras pivote, le contrepoids pend. Tire vers +X."""
    f = Forme('chassis'); A = 3.6
    for e in (-1, 1):
        f.poutre((-2.6, e * 1.1, .2), (2.6, e * 1.1, .2), .34, 'rondin')
        for x in (-1.7, 1.7): f.poutre((x, e * 1.1, .2), (0, e * .75, A + .1), .28, 'rondin')
        f.poutre((-.95, e * .95, 1.7), (.95, e * .95, 1.7), .2, 'bois'); f.poutre((0, e * 1.1, .3), (0, e * .75, A), .2, 'bois'); f.tour((0, e * .75 - .16, A + .12), .22, .22, .32, 'fer', 10, .5, haut='fer', axe=Matrix.Rotation(-math.pi / 2, 3, 'X'), bas=True)
    for x in (-2.4, 0, 2.4): f.poutre((x, -1.3, .15), (x, 1.3, .15), .28, 'rondin')
    for x, y in ((-3.3, .7), (-3.55, .1), (-3.2, -.6)): f.tour((x, y, 0), .34, .34, .02, 'taille', 8); f.boite((x, y, 0), (.5, .5, .46), 'taille', x, seg=9)
    b = Forme('bras'); b.poutre((-4.6, 0, 0), (0, 0, 0), .2, 'rondin'); b.poutre((-1.6, 0, 0), (1.7, 0, 0), .36, 'rondin'); b.poutre((0, -.75, 0), (0, .75, 0), .18, 'fer'); [b.boite((x, 0, -.2), (.12, .44, .44), 'fer', dessous=True, seg=9) for x in (-1.2, -.5, .6, 1.4)]
    b.poutre((-4.55, 0, 0), (-3.4, 0, -.95), .05, 'chanvre'); b.poutre((-4.55, .05, 0), (-3.2, .1, -.9), .05, 'chanvre'); b.boite((-3.3, 0, -1.05), (.5, .4, .08), 'cuir', dessous=True, seg=9)
    c = Forme('poids'); c.poutre((0, -.35, 0), (0, -.35, -.8), .1, 'fer'); c.poutre((0, .35, 0), (0, .35, -.8), .1, 'fer'); c.boite((0, 0, -1.95), (1.15, 1.05, 1.15), 'bois', dessous=True); [c.boite((0, 0, -1.9 + z), (1.22, 1.12, .12), 'fer', dessous=True) for z in (.05, .85)]; c.boite((0, 0, -.8), (1., .9, .12), 'pierre')
    g = Forme('opt_gregeois')
    for x, y in ((2.9, 1.9), (3.3, 1.4), (3.4, 2.1)): g.tour((x, y, 0), .2, .32, .35, 'terre', 10, .6); g.tour((x, y, .35), .32, .14, .28, 'terre', 10, .6, haut='gregeois'); g.tour((x, y, .63), .17, .17, .07, 'laiton', 10, .6)
    for e in (-1, 1): g.tour((2.2, e * 1.75, 0), .07, .06, 1.2, 'fer', 6); g.tour((2.2, e * 1.75, 1.2), .16, .32, .26, 'fer', 9, haut='gregeois')
    a, b2, c2, d = f.objet(), b.objet(), c.objet(), g.objet(); b2.location = (0, 0, A + .12); c2.parent = b2; c2.location = (1.55, 0, 0); return [a, b2, c2, d]
def baliste():
    """Baliste des tours de la porte (arcs longs), tirant vers +X."""
    f = Forme('baliste'); f.tour((0, 0, 0), .42, .3, .6, 'bois', 8, haut='bois'); f.poutre((-.8, 0, .75), (1.5, 0, .9), .17, 'bois'); n = 8
    for i in range(n): u, v = (i / n - .5) * 2, ((i + 1) / n - .5) * 2; f.poutre((1.2 - .4 * u * u, u * 1.35, .9), (1.2 - .4 * v * v, v * 1.35, .9), .11, 'aubier')
    for e in (-1, 1): f.poutre((.8, e * 1.35, .9), (-.45, 0, .88), .03, 'chanvre'); f.boite((1.15, e * .2, .72), (.2, .12, .4), 'fer', seg=9, dessous=True)
    f.poutre((-.4, 0, .97), (1.75, 0, 1.08), .05, 'rondin'); f.tour((1.72, 0, 1.075), .07, 0, .26, 'acier', 5, axe=Matrix.Rotation(math.pi / 2, 3, 'Y')); return [f.objet()]
if __name__ == "__main__":
    for n in args():
        vider()
        if n in ('marques', 'trebuchet', 'baliste'): objs = globals()[n]()
        elif n.startswith('porte'): objs = porte(int(n[-1]))
        else: objs = [{'enceinte_1': enceinte_1, 'donjon_1': donjon_1, 'donjon_2': donjon, 'donjon_3': donjon_3, 'enceinte_2': lambda: enceinte_n('enceinte_2', 4.8, 1.9, 'pierre', False, False), 'enceinte_3': lambda: enceinte_n('enceinte_3', 6.3, 2.3, 'pierre2', True, True)}[n]().objet()]
        ombres(objs); exporter(objs, n)
        bpy.ops.wm.save_as_mainfile(filepath=f"{RACINE}/blender/batiments/{n}.blend", compress=True)
