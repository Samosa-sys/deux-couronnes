"""Accessoires de la cinématique : couronne du vieux roi (entière et brisée), dalle, enclume, marteau, cierges.
Usage : blender --background --python blender/scripts/cinematique.py -- [noms]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *
from math import pi, sin, cos
V = Vector
def anneau(f, a0, a1, r=.125, h=.052, n=40, casse=0.):
    """Bandeau à deux faces, fleurons et rubis, entre deux angles ; « casse » dentelle les bords rompus."""
    k = max(3, round(n * (a1 - a0) / (2 * pi))); R = random.Random(3)
    def P(a, z, e): return V((cos(a) * (r + e), sin(a) * (r + e), z))
    A = [a0 + (a1 - a0) * i / k for i in range(k + 1)]
    for i in range(k):
        for e, s in ((.006, 1), (-.004, -1)): q = [P(A[i], 0, e), P(A[i + 1], 0, e), P(A[i + 1], h, e), P(A[i], h, e)][::s]; f.face(q, [(v.x * 3 + v.y * 3, v.z * 3) for v in q], 'or', True)
        for z in (0, h): q = [P(A[i], z, -.004), P(A[i + 1], z, -.004), P(A[i + 1], z, .006), P(A[i], z, .006)]; f.face(q if z else q[::-1], [(0, 0)] * 4, 'or')
        for z in (.007, h - .007): f.poutre(P(A[i], z, .007), P(A[i + 1], z, .007), .008, 'or')
    if casse:
        for a in (a0, a1): f.face([P(a, 0, -.004), P(a, 0, .006), P(a, h, .006), P(a, h, -.004)], [(0, 0)] * 4, 'or'); f.face([P(a, h, -.004), P(a, h, .006), P(a + (.12 if a == a0 else -.12), h + .03, .001)], [(0, 0)] * 3, 'or')
    for j in range(8):
        a = 2 * pi * (j + .5) / 8
        if not a0 <= a <= a1: continue
        c = P(a, h, .001); d = V((-sin(a), cos(a), 0)); u = V((0, 0, 1)); g = j % 2 == 0; H = .085 if g else .05; w = .03 if g else .02
        for s, e in ((1, .004), (-1, -.004)):
            o = V((cos(a), sin(a), 0)) * e; q = [c - d * w + o, c + d * w + o, c + d * w * .45 + u * H * .55 + o, c + d * w * 1.05 + u * H * .72 + o, c + u * H * 1.3 + o, c - d * w * 1.05 + u * H * .72 + o, c - d * w * .45 + u * H * .55 + o]; f.face(q[::s], [(0, 0)] * 7, 'or')
        f.tour(P(a, h * .5, .004), .011, .003, .009, 'rubis' if g else 'acier_vif', 7, .2, axe=V((cos(a), sin(a), 0)).to_track_quat('Z', 'Y').to_matrix(), haut='rubis' if g else 'acier_vif')
def couronne_roi(): f = Forme('couronne_roi'); anneau(f, 0, 2 * pi); return f
def couronne_g(): f = Forme('couronne_g'); anneau(f, .0, pi, casse=1.); return f
def couronne_d(): f = Forme('couronne_d'); anneau(f, pi, 2 * pi, casse=1.); return f
def dalle():
    f = Forme('dalle'); f.boite((0, 0, 0), (1.5, 2.7, .16), 'taille', dessous=False); f.boite((0, 0, .16), (1.2, 2.35, .52), 'pierre2', ech=1.4); f.boite((0, 0, .68), (1.42, 2.62, .14), 'taille'); f.boite((0, 1.0, .82), (.62, .36, .09), 'toile'); return f
def billot():
    f = Forme('billot'); f.tour((0, 0, 0), .34, .31, .56, 'ecorce', 14, .9, haut='aubier'); f.tour((0, 0, .1), .335, .33, .05, 'fer', 14); f.tour((0, 0, .42), .325, .32, .05, 'fer', 14); return f
def enclume():
    f = Forme('enclume'); f.tour((0, 0, 0), .36, .33, .52, 'ecorce', 14, .9, haut='aubier'); f.tour((0, 0, .08), .355, .35, .05, 'fer', 14); f.tour((0, 0, .4), .34, .335, .05, 'fer', 14)
    f.boite((0, 0, .52), (.3, .24, .07), 'fer'); f.boite((0, 0, .59), (.17, .15, .12), 'fer'); f.boite((.02, 0, .71), (.46, .19, .11), 'fer', dessus='acier', dessous=True); f.tour((-.2, 0, .765), .055, .004, .27, 'fer', 12, axe=Matrix.Rotation(-pi / 2, 3, 'Y')); return f
def marteau():
    f = Forme('marteau'); f.tour((0, 0, -.16), .019, .017, .5, 'bois', 8, .4, haut='bois'); f.boite((0, -.01, .27), (.07, .2, .08), 'fer', dessous=True); f.boite((0, -.115, .262), (.085, .025, .096), 'acier', dessous=True); return f
def cierges():
    f = Forme('cierges'); R = random.Random(2)
    for x, y, h in ((0, 0, .34), (.11, .05, .22), (-.09, .08, .27), (.03, -.1, .16)): f.tour((x, y, 0), .034, .03, h, 'hermine', 10, .3, haut='hermine'); f.tour((x, y, 0), .055, .036, .03, 'hermine', 10, .3); f.poutre((x, y, h), (x, y, h + .02), .006, 'fer')
    return f
LISTE = {n: globals()[n] for n in 'couronne_roi couronne_g couronne_d dalle billot enclume marteau cierges'.split()}
if __name__ == "__main__":
    for n in args() or LISTE: vider(); exporter([LISTE[n]().objet()], n)
