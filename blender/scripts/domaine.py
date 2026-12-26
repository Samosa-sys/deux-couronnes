"""Le domaine : exploitations (bois, pierre, fer, or ; trois niveaux) et charrettes.  blender -b --python domaine.py -- exploit_bois_1 charrette_1 ...
Le devant regarde +Y (vers le gisement). Emprise au sol : 3,8 m sur 2,8 m."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *; from accessoires import bille
V = Vector; pi = math.pi; sin, cos = math.sin, math.cos
def pan2(f, o, a, b, mat, sous='bois', ep=.09, ech=2.):
    """Pan de toit épais : dessus en « mat », dessous et tranches en bois."""
    o, a, b = V(o), V(a), V(b); n = a.cross(b).normalized() * ep
    f.nappe(o + n, a, b, mat, ech); f.nappe(o + b, a, -b, sous, ech); f.nappe(o, a, n, sous); f.nappe(o + b + a, -a, n, sous); f.nappe(o + a, b, n, sous); f.nappe(o + b, -b, n, sous)
def socle(f, lx=3.8, ly=2.8, h=.16, mat='pierre', x=0., y=0.): f.boite((x, y, -1.3), (lx, ly, 1.3 + h), mat, dessus='taille')
def poteaux(f, X, Y, h, e=.17, mat='rondin', z=-.6):
    for x in X:
        for y in Y: f.poutre((x, y, z), (x, y, h if not callable(h) else h(x, y)), e, mat)
def deux_pans(f, x0, x1, y0, y1, h, t, mat='toit', deb=.35, pignon='bois', sens='x'):
    """Toit à deux pans ; faîtage selon x ou y ; h = haut des murs, t = hauteur du toit."""
    if sens == 'x':
        ym = (y0 + y1) / 2; k = t / ((y1 - y0) / 2); L = x1 - x0 + 2 * deb
        pan2(f, (x0 - deb, y0 - deb, h - deb * k), (L, 0, 0), (0, ym - y0 + deb, t + deb * k), mat); pan2(f, (x1 + deb, y1 + deb, h - deb * k), (-L, 0, 0), (0, ym - y1 - deb, t + deb * k), mat)
        f.face([(x1, y0, h), (x1, y1, h), (x1, ym, h + t)], [(0, 0), (1.2, 0), (.6, .7)], pignon); f.face([(x0, y1, h), (x0, y0, h), (x0, ym, h + t)], [(0, 0), (1.2, 0), (.6, .7)], pignon)
        f.poutre((x0 - deb - .08, ym, h + t + .06), (x1 + deb + .08, ym, h + t + .06), .14, 'rondin')
    else:
        xm = (x0 + x1) / 2; k = t / ((x1 - x0) / 2); L = y1 - y0 + 2 * deb
        pan2(f, (x1 + deb, y0 - deb, h - deb * k), (0, L, 0), (xm - x1 - deb, 0, t + deb * k), mat); pan2(f, (x0 - deb, y1 + deb, h - deb * k), (0, -L, 0), (xm - x0 + deb, 0, t + deb * k), mat)
        f.face([(x1, y1, h), (x0, y1, h), (xm, y1, h + t)], [(0, 0), (1.2, 0), (.6, .7)], pignon); f.face([(x0, y0, h), (x1, y0, h), (xm, y0, h + t)], [(0, 0), (1.2, 0), (.6, .7)], pignon)
        f.poutre((xm, y0 - deb - .08, h + t + .06), (xm, y1 + deb + .08, h + t + .06), .14, 'rondin')
def planches(f, x, y, z, L=1.8, n=4, rot=0., l=.62):
    for i in range(n): f.boite((x + f.rng.uniform(-.04, .04), y + f.rng.uniform(-.03, .03), z + i * .1), (L, l, .075), 'aubier', rot + f.rng.uniform(-.03, .03), ech=1., seg=9, dessous=True)
def grumes(f, x, y, z, L=1.6, rangs=(3, 2, 1), r=.16, rot=0.):
    R = Matrix.Rotation(rot, 3, 'Z') @ Matrix.Rotation(pi / 2, 3, 'Y')
    for j, n in enumerate(rangs):
        for i in range(n): o = Matrix.Rotation(rot, 3, 'Z') @ V((-L / 2, (i - (n - 1) / 2) * r * 2.05, 0)); f.tour((x + o.x, y + o.y, z + r + j * r * 1.75), r, r * .95, L, 'ecorce', 8, .6, 2., haut='aubier', axe=R, bas=True)
def blocs(f, L):
    for x, y, z, a, t in L: f.boite((x, y, z), (.78 * t, .56 * t, .44 * t), 'taille', a, seg=.5, dessous=z > .1)
def roue(f, c, r, axe='Y', e=.09, rais=6, mat='bois', n=14):
    c = V(c); P = (lambda a, q: c + V((q * cos(a), 0, q * sin(a)))) if axe == 'Y' else (lambda a, q: c + V((0, q * cos(a), q * sin(a))))
    for i in range(n): a, b = 2 * pi * i / n, 2 * pi * (i + 1) / n; f.poutre(P(a, r), P(b, r), e, mat)
    for i in range(rais): a = 2 * pi * i / rais; f.poutre(P(a, 0), P(a, r), e * .7, 'rondin')
    R = Matrix.Rotation(pi / 2, 3, 'X') if axe == 'Y' else Matrix.Rotation(pi / 2, 3, 'Y'); f.tour(c - (R @ V((0, 0, 1))) * e, e * 1.2, e * 1.2, e * 2, 'fer', 8, .4, haut='fer', axe=R, bas=True)
def corde(f, a, b, e=.035): f.poutre(a, b, e, 'chanvre')
def banniere(x, y, z, l=.7, h=1.5, face=1, mat=None):
    g = Forme('banniere'); g.poutre((x - l / 2 - .1, y, z), (x + l / 2 + .1, y, z), .06, 'laiton')
    p = [V((x - l / 2, y, z)), V((x + l / 2, y, z)), V((x + l / 2, y, z - h)), V((x, y, z - h - .28)), V((x - l / 2, y, z - h))]; uv = [((q.x - x) / 1., (q.z - z) / 1.) for q in p]
    g.face(p[::-1], uv[::-1], 'camp'); g.face([q + V((0, .012, 0)) for q in p], uv, 'camp'); return g
def oriflamme(x, y, z, h=2.2, L=1.3):
    """Fanion sur hampe : le camp se voit de loin."""
    g = Forme('banniere'); g.tour((x, y, z), .035, .025, h, 'rondin', 6, .5); g.tour((x, y, z + h), .05, 0, .16, 'or', 6, .5); n = 6
    P = lambda i, b: V((x + .03 + L * i / n, y + .09 * sin(i * 1.3) * i / n, z + h - .1 - b * .62 * (1 - .75 * i / n) - .12 * i / n))
    for i in range(n):
        q = [P(i, 1), P(i + 1, 1), P(i + 1, 0), P(i, 0)]; uv = [((v.x - x), v.z - z) for v in q]; g.face(q, uv, 'camp', True); g.face([v + V((0, .01, 0)) for v in q[::-1]], uv[::-1], 'camp', True)
    return g
def guerite(f, x, y, h=4.5, l=1.5):
    """Tourelle de guet des exploitations de troisième niveau."""
    f.boite((x, y, -1.3), (l + .2, l + .2, 2.7), 'pierre2', dessus='taille')
    for i in (-1, 1):
        for j in (-1, 1): f.poutre((x + i * l * .43, y + j * l * .43, 1.2), (x + i * l * .43, y + j * l * .43, h + 1.95), .17, 'rondin')
    for i in (-1, 1): f.poutre((x - l * .43, y + i * l * .43, 1.5), (x + l * .43, y + i * l * .43, h - .3), .1, 'bois'); f.poutre((x + i * l * .43, y + l * .43, 1.5), (x + i * l * .43, y - l * .43, h - .3), .1, 'bois')
    f.boite((x, y, h - .16), (l + .45, l + .45, .16), 'bois', dessous=True); q = l / 2 + .17
    for i in (-1, 1): f.boite((x + i * q, y, h), (.09, l + .45, .8), 'bois'); f.boite((x, y + i * q, h), (l + .45, .09, .8), 'bois')
    f.tour((x, y, h + 1.85), l * 1.02, 0, 1.25, 'toit', 4, 1.6, lisse=False, axe=Matrix.Rotation(pi / 4, 3, 'Z'), bas=True); f.tour((x, y, h + 3.05), .06, 0, .4, 'or', 6, .5)
def echelle(f, a, b, l=.4):
    a, b = V(a), V(b); w = V((l / 2, 0, 0)); f.poutre(a - w, b - w, .06, 'rondin'); f.poutre(a + w, b + w, .06, 'rondin'); n = int((b - a).length / .32)
    for i in range(1, n): p = a.lerp(b, i / n); f.poutre(p - w, p + w, .045, 'rondin')
# --- Bois ---------------------------------------------------------------------------
def scie(f, x, y, z=0.):
    for e in (-.5, .5): f.poutre((x + e, y - .3, z), (x + e, y + .22, z + .85), .08, 'rondin'); f.poutre((x + e, y + .3, z), (x + e, y - .22, z + .85), .08, 'rondin')
    f.tour((x - .85, y, z + .74), .12, .11, 1.7, 'ecorce', 8, .6, haut='aubier', axe=Matrix.Rotation(pi / 2, 3, 'Y'), bas=True)
def exploit_bois_1():
    f = Forme('corps'); r = f.rng; poteaux(f, (-1.6, .5), (-1.1,), 1.75, .15); poteaux(f, (-1.6, .5), (.75,), 2.35, .15)
    pan2(f, (-1.95, -1.45, 1.62), (2.8, 0, 0), (0, 2.6, .78), 'chaume', 'bois', .16); f.poutre((-1.75, -1.1, 1.72), (.65, -1.1, 1.72), .12, 'rondin'); f.poutre((-1.75, .75, 2.3), (.65, .75, 2.3), .12, 'rondin')
    grumes(f, -.6, -.55, 0, 1.9, (4, 3, 2), .15); scie(f, 1.2, .35); f.tour((1.3, -.8, -.2), .3, .27, .62, 'ecorce', 9, .7, haut='aubier'); f.poutre((1.3, -.8, .42), (1.62, -.62, .98), .045, 'rondin'); f.boite((1.29, -.82, .4), (.2, .05, .13), 'fer', .5)
    for i in range(7): f.poutre((-1.3 + r.uniform(-.2, .2) + .3 * (i % 4), .95 + r.uniform(-.1, .2), .06), (-1. + r.uniform(-.2, .2) + .3 * (i % 4), 1.2 + r.uniform(-.2, .1), .07), .09, 'aubier')
    return [f, oriflamme(1.75, -1.2, 0, 2.6, .9)]
def exploit_bois_2():
    f = Forme('corps'); socle(f, 3.8, 2.6); poteaux(f, (-1.75, 0, 1.75), (-1.15, 1.15), 2.35, .2, z=.1); deux_pans(f, -1.85, 1.85, -1.25, 1.25, 2.4, 1.05, 'toit', .4)
    for y in (-1.15, 1.15): f.poutre((-1.95, y, 2.4), (1.95, y, 2.4), .18, 'rondin')
    f.boite((-.85, -1.15, .16), (1.75, .1, 2.2), 'bois'); f.boite((-1.75, 0, .16), (.1, 2.3, 2.2), 'bois'); f.boite((.3, .1, .16), (2.4, .5, .55), 'bois'); f.tour((-.9, .1, .92), .19, .17, 2.3, 'ecorce', 9, .7, haut='aubier', axe=Matrix.Rotation(pi / 2, 3, 'Y'), bas=True)
    f.poutre((.35, -.25, .2), (.35, -.25, 2.), .1, 'rondin'); f.poutre((.35, .45, .2), (.35, .45, 2.), .1, 'rondin'); f.poutre((.35, -.25, 1.95), (.35, .45, 1.95), .1, 'rondin'); f.boite((.35, .1, .75), (.14, .02, 1.15), 'acier', seg=9)
    planches(f, 1.05, -.85, .16, 1.35, 6); grumes(f, -.4, 1.62, 0, 2.2, (3, 2), .16); planches(f, 1.35, 1.6, 0, 1.1, 4, .1); return [f, banniere(0, 1.36, 3.05, .75, 1.)]
def exploit_bois_3():
    f = Forme('corps'); socle(f, 3.8, 2.8, .9); f.boite((-.55, 0, .9), (2.6, 2.6, 1.7), 'bois', ech=1.8); deux_pans(f, -1.95, .85, -1.35, 1.35, 2.6, 1.35, 'toit', .38)
    for x in (-1.85, -.55, .75):
        for y in (-1.33, 1.33): f.poutre((x, y, .8), (x, y, 2.65), .2, 'rondin')
    for y in (-1.33, 1.33): f.poutre((-1.95, y, 2.6), (.85, y, 2.6), .2, 'rondin'); f.poutre((-1.95, y, .95), (.85, y, .95), .16, 'rondin')
    f.boite((-.55, 1.33, .92), (1.3, .08, 1.35), 'sombre', seg=9); roue(f, (-.55, 1.62, 1.55), 1.02, 'Y', .13, 8); f.poutre((-.55, 1.2, 1.55), (-.55, 1.8, 1.55), .14, 'fer')
    for i in range(12): a = 2 * pi * i / 12; f.boite((-.55 + .92 * cos(a), 1.62, 1.55 + .92 * sin(a) - .12), (.3, .34, .05), 'bois', 0, seg=9)
    for u in (-1.3, .2): f.boite((u, -1.33, 1.35), (.55, .08, .7), 'fenetre', seg=9)
    guerite(f, 1.12, -.55, 4.55, 1.45); planches(f, 1.3, .95, .9, 1.1, 8, 0, .7); grumes(f, 1.2, 1.7, -.05, 1.3, (3, 2, 1), .15); return [f, oriflamme(1.12, -.55, 7.6, 1.3, 1.2)]
# --- Pierre -------------------------------------------------------------------------
def exploit_pierre_1():
    f = Forme('corps')
    for a in (.3, 2.4, 4.5): f.poutre((-.5 + 1.15 * cos(a), .1 + 1.15 * sin(a), -.2), (-.5, .1, 2.9), .13, 'rondin')
    f.tour((-.5, .1, 2.42), .16, .16, .12, 'bois', 8, .5, haut='fer', axe=Matrix.Rotation(pi / 2, 3, 'X')); corde(f, (-.5, .1, 2.4), (-.5, .1, 1.35)); corde(f, (-.4, .1, 2.4), (.95, .5, .5)); f.boite((-.5, .1, .92), (.8, .55, .42), 'taille', .3, dessous=True, seg=9)
    blocs(f, [(1.2, -.7, 0, .1, 1), (1.25, .1, 0, -.1, 1), (1.2, -.35, .44, .2, 1), (-1.5, -.9, 0, .8, 1.1), (.3, -1., 0, .2, .9)]); f.boite((1.45, .95, 0), (.9, .5, .6), 'bois', .2); f.poutre((1.3, .95, .6), (1.62, 1.02, .78), .06, 'rondin'); f.boite((1.62, 1.02, .74), (.1, .2, .1), 'fer', .3); return [f, oriflamme(-1.7, .7, 0, 2.5, .9)]
def grue(f, x, y, h=4.3, rot=.5, L=2.4, z=0.):
    d = V((cos(rot), sin(rot), 0)); m = V((x, y, 0)); f.poutre(m + V((0, 0, z - .5)), m + V((0, 0, h)), .24, 'rondin')
    for a in range(4): q = V((cos(a * pi / 2 + .78), sin(a * pi / 2 + .78), 0)); f.poutre(m + q * .9 + V((0, 0, z)), m + V((0, 0, z + 1.5)), .13, 'rondin')
    f.poutre(m + V((0, 0, h - .5)) - d * .9, m + V((0, 0, h + .75)) + d * L, .2, 'rondin'); f.poutre(m + V((0, 0, h - 1.5)), m + V((0, 0, h + .2)) + d * L * .6, .13, 'rondin'); b = m + V((0, 0, h + .7)) + d * L
    corde(f, b, b - V((0, 0, 2.6))); f.boite((b.x, b.y, h - 2.35), (.8, .55, .45), 'taille', rot + .3, dessous=True, seg=9); return m, d
def exploit_pierre_2():
    f = Forme('corps'); socle(f, 3.8, 2.6, .12); grue(f, -.9, -.2, 4.2, .75, 2.5); roue(f, (-.9, -.85, 1.35), 1.0, 'Y', .1, 6); f.poutre((-.9, -.9, 1.35), (-.9, -.1, 1.35), .16, 'rondin')
    poteaux(f, (.35, 1.75), (-1.1, .9), 1.95, .16, z=.1); pan2(f, (.05, -1.4, 1.85), (2., 0, 0), (0, 2.65, .5), 'toit', 'bois', .1); f.boite((1.05, -1.1, .12), (1.5, .1, 1.75), 'bois'); f.boite((1.05, -.2, .12), (1.1, .6, .7), 'bois'); f.boite((1.05, -.2, .82), (.7, .5, .3), 'taille', .2, seg=9)
    blocs(f, [(-1.5, 1.1, .12, .1, 1), (-.65, 1.15, .12, 0, 1), (-1.05, 1.1, .56, .1, 1), (.3, 1.7, 0, .4, 1.1), (1.3, 1.65, 0, 0, 1)]); return [f, banniere(1.05, 1.32, 2.3, .7, .95)]
def exploit_pierre_3():
    f = Forme('corps'); socle(f, 3.8, 2.8, .5); f.boite((.75, .05, .5), (2.2, 2.4, 2.2), 'pierre2'); f.boite((.75, .05, 2.6), (2.35, 2.55, .16), 'taille', dessous=True); deux_pans(f, -.35, 1.85, -1.15, 1.25, 2.72, 1.5, 'toit', .3, 'pierre2', 'y')
    n = 7
    for i in range(n): a = pi * (i + .5) / n; f.boite((.75 + .62 * cos(a), 1.28, 1.72 + .62 * sin(a) - .1), (.3, .2, .24), 'taille', incl=(-(a - pi / 2), 'Y'), dessous=True, seg=9)
    for e in (-1, 1): f.boite((.75 + e * .62, 1.28, .5), (.26, .2, 1.25), 'taille')
    f.boite((.75, 1.24, .5), (1.05, .06, 1.6), 'porte', seg=9); f.tour((.75, 1.26, 2.95), .3, .3, .06, 'fenetre', 12, .5, haut='fenetre', axe=Matrix.Rotation(-pi / 2, 3, 'X'))
    for y in (-.6, .5): f.boite((1.86, y, 1.3), (.08, .5, .9), 'fenetre', seg=9)
    guerite(f, -1.1, -.55, 4.7, 1.4); blocs(f, [(-1.3, .8, .5, .1, 1), (-1.3, .8, .94, .3, .9), (-.7, 1.7, -.05, .4, 1.1), (1.7, 1.75, -.05, .1, 1)]); f.poutre((-1.1, .1, 4.4), (-1.1, 1.75, 4.9), .16, 'rondin'); corde(f, (-1.1, 1.7, 4.85), (-1.1, 1.7, 2.3)); f.boite((-1.1, 1.7, 1.9), (.7, .5, .42), 'taille', .2, dessous=True, seg=9); return [f, oriflamme(-1.1, -.55, 7.7, 1.3, 1.2)]
# --- Fer ----------------------------------------------------------------------------
def butte(f, x, y, rx, ry, h, mat='menhir'):
    r = f.rng; bille(f, (x, y, -.15), (rx, ry, h), mat, 11, 8, .1, 2.); bille(f, (x - rx * .55, y - .2, -.1), (rx * .55, ry * .7, h * .6), mat, 8, 6, .12, 2.); bille(f, (x + rx * .6, y - .1, -.1), (rx * .5, ry * .7, h * .5), mat, 8, 6, .12, 2.)
def galerie(f, x, y, l=1.3, h=1.75, prof=.9):
    f.boite((x, y - .1, 0), (l, .2, h), 'sombre', seg=9)
    for k in range(2):
        q = y + .06 + k * prof * .5
        for e in (-1, 1): f.poutre((x + e * (l / 2 + .12), q, -.4), (x + e * l / 2, q, h + .1), .19, 'rondin')
        f.poutre((x - l / 2 - .35, q, h + .12), (x + l / 2 + .35, q, h + .12), .22, 'rondin')
    for i in range(6): f.boite((x - l / 2 + (i + .5) * l / 6, y + .3, h + .22), (l / 6 - .02, prof, .07), 'bois', f.rng.uniform(-.03, .03), dessous=True, seg=9)
def wagonnet(f, x, y, mat='minerai', rail=2.2):
    for e in (-.27, .27): f.poutre((x + e, y - rail / 2, .06), (x + e, y + rail / 2, .06), .06, 'fer')
    for i in range(5): f.boite((x, y - rail / 2 + (i + .5) * rail / 5, -.02), (.85, .14, .07), 'bois', seg=9)
    f.boite((x, y, .28), (.62, .85, .46), 'bois', dessous=True); f.boite((x, y, .3), (.66, .1, .48), 'fer')
    for i in (-1, 1):
        for j in (-1, 1): f.tour((x + i * .27 - .03, y + j * .27, .17), .13, .13, .06, 'fer', 8, .4, haut='fer', axe=Matrix.Rotation(pi / 2, 3, 'Y'), bas=True)
    r = f.rng
    for i in range(7): bille(f, (x + r.uniform(-.18, .18), y + r.uniform(-.28, .28), .76 + r.uniform(0, .08)), (.12, .12, .1), mat, 6, 4, .2, .5)
def exploit_fer_1():
    f = Forme('corps'); butte(f, 0, -.55, 1.75, 1.05, 2.15); galerie(f, 0, .35); wagonnet(f, 0, 1.35, rail=1.7); f.poutre((1.1, .9, 0), (1.25, .62, 1.05), .05, 'rondin'); f.boite((1.25, .62, 1.0), (.5, .06, .08), 'fer', .3); return [f, oriflamme(-1.45, .6, 0, 2.5, .9)]
def chevalement(f, x, y, h=4.4, l=1.):
    for i in (-1, 1):
        for j in (-1, 1): f.poutre((x + i * l, y + j * l * .75, -.3), (x + i * .22, y + j * .2, h), .17, 'rondin')
    for z, k in ((1.5, .72), (2.9, .47)):
        for i in (-1, 1): f.poutre((x - l * k, y + i * l * k * .72, z), (x + l * k, y + i * l * k * .72, z), .11, 'bois'); f.poutre((x + i * l * k, y - l * k * .72, z), (x + i * l * k, y + l * k * .72, z), .11, 'bois')
    f.boite((x, y, h), (.75, .7, .12), 'bois', dessous=True); roue(f, (x, y, h + .62), .55, 'Y', .09, 6); f.poutre((x - .3, y, h + .1), (x, y, h + .62), .09, 'rondin'); f.poutre((x + .3, y, h + .1), (x, y, h + .62), .09, 'rondin'); corde(f, (x, y - .02, h + .1), (x, y - .02, .7), .05)
def exploit_fer_2():
    f = Forme('corps'); butte(f, -.7, -.5, 1.3, 1.05, 1.9); galerie(f, -.75, .45, 1.15, 1.6, 1.1); wagonnet(f, -.75, 1.5, rail=1.9); f.boite((.95, -.1, -1.3), (1.7, 2.2, 1.42), 'pierre', dessus='taille'); f.boite((.95, -.1, .1), (.8, .8, .06), 'sombre', seg=9); chevalement(f, .95, -.1, 4.1, .82)
    f.boite((1.45, 1.4, 0), (.8, .8, .55), 'bois'); r = f.rng
    for i in range(9): bille(f, (1.45 + r.uniform(-.28, .28), 1.4 + r.uniform(-.28, .28), .58), (.13, .13, .11), 'minerai', 6, 4, .2, .5)
    return [f, banniere(-.75, 1.36, 2.35, .6, .75)]
def exploit_fer_3():
    f = Forme('corps'); socle(f, 3.8, 2.8, .2); f.tour((-1., -.35, .2), .95, .6, 2.9, 'pierre2', 12, 2.); f.tour((-1., -.35, 3.1), .68, .68, .22, 'taille', 12, 1., haut='sombre'); f.tour((-1., -.35, 3.3), .5, .42, 1.3, 'pierre2', 10, 2., haut='sombre'); f.tour((-1., -.35, 1.25), .86, .86, .14, 'fer', 12, 1.)
    f.boite((-1., .5, .2), (.95, .3, 1.15), 'taille'); f.boite((-1., .66, .3), (.55, .05, .7), 'braise', seg=9); f.boite((-1., 1., .2), (.5, .9, .14), 'taille'); f.boite((-1., 1., .34), (.22, .8, .03), 'braise', seg=9)
    bille(f, (-.12, -.75, .75), (.34, .5, .26), 'cuir', 8, 6, 0, .5); f.boite((-.12, -.75, .2), (.5, .9, .35), 'bois')        # soufflet
    guerite(f, 1.12, -.55, 4.7, 1.4); f.tour((.45, .95, .2), .26, .22, .5, 'ecorce', 9, .7, haut='aubier'); f.boite((.45, .95, .7), (.5, .2, .16), 'fer', .3); f.boite((.45, .95, .82), (.62, .16, .07), 'acier', .3)
    for i in range(4): f.boite((1.5, .7 + .2 * i, .2 + (.14 if i % 2 else 0)), (.6, .18, .13), 'acier', .05 * i, seg=9)
    poteaux(f, (.1, 1.75), (1.25,), 2.2, .14, z=.1); pan2(f, (-.15, 1.6, 2.1), (2.1, 0, 0), (0, -1.5, .5), 'toit', 'bois', .1) if False else pan2(f, (1.95, 1.62, 2.12), (-2.1, 0, 0), (0, -1.45, .5), 'toit', 'bois', .1); return [f, oriflamme(1.12, -.55, 7.7, 1.3, 1.2)]
# --- Or -----------------------------------------------------------------------------
def rampe(f, x0, x1, y, z0, z1):
    a, b = V((x0, y, z0)), V((x1, y, z1)); d = b - a; f.nappe(a + V((0, -.26, 0)), d, (0, .52, 0), 'bois'); f.nappe(a + V((0, .26, 0)), d, (0, -.52, 0), 'bois')
    for e in (-1, 1): f.poutre(a + V((0, e * .27, .1)), b + V((0, e * .27, .1)), .1, 'bois')
    f.nappe(a + V((0, -.22, .07)), d, (0, .44, 0), 'eau')
    for i in range(3): p = a.lerp(b, .12 + i * .38); [f.poutre((p.x, y + e * .36, -.3), (p.x, y + e * .24, p.z), .09, 'rondin') for e in (-1, 1)]
def exploit_or_1():
    f = Forme('corps'); rampe(f, -1.75, 1.35, .5, 1.35, .55); f.boite((1.55, .5, 0), (.75, .8, .45), 'bois'); f.nappe((1.23, .16, .4), (.64, 0, 0), (0, .68, 0), 'eau'); poteaux(f, (-1.6, .2), (-1.2,), 1.35, .1); poteaux(f, (-1.6, .2), (-.1,), 1.9, .1)
    pan2(f, (-1.85, -1.4, 1.28), (2.3, 0, 0), (0, 1.5, .62), 'toile_brune', 'toile_brune', .03); f.tour((1.1, -.8, 0), .34, .3, .1, 'bois', 10, .6, haut='sombre'); f.tour((1.5, -.35, 0), .3, .34, .5, 'bois', 10, .6, haut='sombre'); r = f.rng
    for i in range(10): bille(f, (1.1 + r.uniform(-.2, .2), -.8 + r.uniform(-.2, .2), .12), (.045, .045, .035), 'or', 5, 4, .2, .5)
    f.boite((-.7, -.75, 0), (.7, .5, .35), 'bois', .2); return [f, oriflamme(1.7, -1.1, 0, 2.5, .9)]
def exploit_or_2():
    f = Forme('corps'); butte(f, -.75, -.55, 1.25, 1., 1.95); galerie(f, -.8, .42, 1.1, 1.6, 1.); wagonnet(f, -.8, 1.4, 'or', 1.8); f.boite((1., -.35, -1.3), (1.7, 1.9, 1.45), 'pierre', dessus='taille'); poteaux(f, (.3, 1.7), (-1.15, .45), 2., .15, z=.1); deux_pans(f, .22, 1.78, -1.25, .55, 2.05, .8, 'toit', .25)
    f.boite((1., -1.13, .14), (1.4, .08, 1.9), 'bois'); f.boite((1., -.35, .14), (.9, .5, .75), 'bois'); f.boite((1., -.35, .89), (.5, .34, .22), 'coffret'); rampe(f, .1, 1.9, 1.2, 1.05, .5); return [f, banniere(1., .82, 2.55, .65, .85)]
def exploit_or_3():
    f = Forme('corps'); socle(f, 3.8, 2.8, .55, 'pierre2'); f.boite((.65, 0, .55), (2.35, 2.35, 2.6), 'pierre2'); f.boite((.65, 0, 3.05), (2.65, 2.65, .2), 'taille', dessous=True); f.boite((.65, 0, 1.75), (2.45, 2.45, .14), 'taille', dessous=True)
    f.tour((.65, 0, 3.25), 1.95, 0, 1.75, 'toit', 4, 1.8, lisse=False, axe=Matrix.Rotation(pi / 4, 3, 'Z'), bas=True); f.tour((.65, 0, 4.9), .1, .1, .12, 'or', 8, .5); f.tour((.65, 0, 5.), .13, 0, .55, 'or', 8, .5)
    for e in (-1, 1):
        for g in (-1, 1): f.boite((.65 + e * 1.16, g * 1.16, .55), (.3, .3, 2.6), 'taille')
    f.boite((.65, 1.2, .55), (.95, .1, 1.7), 'porte', seg=9)
    for z in (.85, 1.35, 1.85): f.boite((.65, 1.25, z), (1.02, .06, .1), 'fer', seg=9)
    for x in (-.02, 1.32): f.boite((x, 1.2, 2.15), (.4, .08, .65), 'fenetre', seg=9); [f.poutre((x + q, 1.27, 2.12), (x + q, 1.27, 2.84), .03, 'fer') for q in (-.1, 0, .1)]
    f.tour((.65, 1.3, 2.5), .2, .2, .06, 'or', 14, .5, haut='or', axe=Matrix.Rotation(-pi / 2, 3, 'X')); guerite(f, -1.1, -.55, 4.75, 1.4); f.boite((-1.15, .75, .55), (.8, .5, .3), 'coffret'); f.boite((-1.1, 1.75, -.05), (.7, .5, .36), 'coffret', .3); r = f.rng
    for i in range(12): bille(f, (-1.15 + r.uniform(-.3, .3), .75 + r.uniform(-.15, .15), .87), (.06, .06, .045), 'or', 5, 4, .2, .5)
    return [f, oriflamme(-1.1, -.55, 7.75, 1.3, 1.2)]
# --- Charrettes (avancent vers +X ; tirées par un homme) ------------------------------
def charge(nom, dessin): f = Forme(nom); dessin(f); return f
def charrette(k):
    f = Forme('caisse'); L, l = (1.75, 1.05) if k == 1 else (2.35, 1.3); z = .62 if k == 1 else .72; X = -.45
    f.boite((X, 0, z), (L, l, .09), 'bois', dessous=True)
    for e in (-1, 1):
        f.boite((X, e * (l / 2 - .03), z + .09), (L, .06, .38 if k == 1 else .5), 'bois', dessous=True); f.poutre((X + L / 2 - .2, e * (l / 2 - .12), z + .05), (X + L / 2 + 1.45, e * .33, .95), .075, 'rondin')
        for i in range(3): f.poutre((X - L / 2 + .15 + i * (L - .3) / 2, e * (l / 2 + .03), z - .05), (X - L / 2 + .15 + i * (L - .3) / 2, e * (l / 2 + .03), z + (.6 if k == 1 else .72)), .07, 'rondin')
    f.boite((X - L / 2 + .03, 0, z + .09), (.06, l, .38 if k == 1 else .5), 'bois'); f.boite((X + L / 2 - .03, 0, z + .09), (.06, l, .38 if k == 1 else .5), 'bois'); f.poutre((X + L / 2 + 1.35, -.36, .95), (X + L / 2 + 1.35, .36, .95), .06, 'rondin')
    if k == 2:
        for e in (-1, 1): f.poutre((X - L / 2, e * (l / 2 - .02), z + .6), (X + L / 2, e * (l / 2 - .02), z + .6), .08, 'fer'); f.nappe((X - L / 2 + .1, e * (l / 2 + .045) , z + .55) if e < 0 else (X + L / 2 - .1, e * (l / 2 + .045), z + .55), (L - .2, 0, 0) if e < 0 else (-L + .2, 0, 0), (0, 0, -.42), 'camp', .8, 3.); f.nappe((X + L / 2 - .1, e * (l / 2 + .04), z + .55) if e < 0 else (X - L / 2 + .1, e * (l / 2 + .04), z + .55), (-L + .2, 0, 0) if e < 0 else (L - .2, 0, 0), (0, 0, -.42), 'camp', .8, 3.)
        f.tour((X - L / 2 + .1, l / 2, z + .1), .025, .02, 1.7, 'rondin', 6, .5); g = [V((X - L / 2 + .12, l / 2, z + 1.75)), V((X - L / 2 + .12, l / 2, z + 1.3)), V((X - L / 2 - .75, l / 2 + .05, z + 1.5))]; f.face(g, [(0, 0), (0, .4), (.7, .2)], 'camp'); f.face([p + V((0, .01, 0)) for p in g[::-1]], [(0, 0), (0, .4), (.7, .2)], 'camp')
    out = [f]; F = z + .09; r = random.Random(3)
    def bois(g):
        for j, n in enumerate((4, 3, 2) if k == 2 else (3, 2)):
            for i in range(n): g.tour((X - L * .46, (i - (n - 1) / 2) * .27, F + .13 + j * .23), .13, .12, L * .95, 'ecorce', 7, .6, 3., haut='aubier', axe=Matrix.Rotation(pi / 2, 3, 'Y'), bas=True)
    def pierre(g):
        for x, y, zz, a in ((-.45, -.22, 0, .1), (-.45, .24, 0, -.1), (.3, -.2, 0, 0), (.32, .22, 0, .2), (-.1, 0, .36, .1)) + (((.62, 0, .36, .3), (-.7, .05, .36, .2)) if k == 2 else ()): g.boite((X + x, y, F + zz), (.62, .42, .36), 'taille', a, seg=.6)
    def tas(mat):
        def d(g):
            bille(g, (X, 0, F), (L * .44, l * .42, .3), 'menhir' if mat == 'minerai' else 'terre', 10, 6, .08, 1.)
            for i in range(26 if k == 1 else 38): a = r.random() * 6.28; q = math.sqrt(r.random()); x, y = L * .4 * q * cos(a), l * .38 * q * sin(a); bille(g, (X + x, y, F + .3 * math.sqrt(max(0, 1 - q * q * .85)) + .02), (.1, .09, .08) if mat == 'minerai' else (.07, .07, .05), mat, 5, 4, .22, .5)
        return d
    def coffres(g): tas('or')(g) if k == 1 else ([g.boite((X + x, y, F), (.7, .46, .42), 'coffret', a, seg=9) for x, y, a in ((-.55, -.25, 0), (-.5, .28, .1), (.35, 0, .05))], [bille(g, (X + .35 + r.uniform(-.25, .25), r.uniform(-.15, .15), F + .45), (.07, .07, .05), 'or', 5, 4, .2, .5) for _ in range(14)])
    out += [charge('charge_bois', bois), charge('charge_pierre', pierre), charge('charge_fer', tas('minerai')), charge('charge_or', coffres)]; R = .56 if k == 1 else .62; roues = []
    for x in ((X - .1,) if k == 1 else (X - .72, X + .6)):
        for e in (-1, 1): w = Forme('roue'); roue(w, (0, 0, 0), R - .05, 'Y', .1, 7); roues.append((w, (x, e * (l / 2 + .14), R)))
    return out, roues
LISTE = {n: globals()[n] for n in list(globals()) if n.startswith('exploit_')} | {'charrette_1': lambda: charrette(1), 'charrette_2': lambda: charrette(2)}
if __name__ == "__main__":
    for n in args():
        vider(); L = LISTE[n](); roues = []
        if isinstance(L, tuple): L, roues = L
        objs = [f.objet() for f in L]
        for f, p in roues: o = f.objet(); o.location = p; objs.append(o)
        for o in objs: o.data.name = o.name
        if n.startswith('exploit'): ombres(objs[:1], ech=24, dist=2.5, plancher=.3)
        exporter(objs, n); bpy.ops.wm.save_as_mainfile(filepath=f"{RACINE}/blender/batiments/{n}.blend", compress=True)
