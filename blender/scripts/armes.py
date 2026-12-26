"""Armes et boucliers, un modèle par palier.  blender -b --python armes.py -- epee_1 ...
Une arme se tient à l'origine et pointe vers +Z ; un bouclier regarde -Y."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *; from accessoires import bille
V = Vector; pi = math.pi; sin, cos = math.sin, math.cos
def lame(f, z0, L, l, e, mat='acier', pointe=.16, gorge=None):
    """Lame à section en losange, gorge centrale facultative."""
    R = [(z0, l, e), (z0 + L * .5, l * .9, e * .9), (z0 + L - pointe, l * .72, e * .75), (z0 + L, .002, .002)]
    for a, b in zip(R, R[1:]):
        P = lambda r: [V((r[1], 0, r[0])), V((0, r[2], r[0])), V((-r[1], 0, r[0])), V((0, -r[2], r[0]))]; p, q = P(a), P(b)
        for i in range(4): k = (i + 1) % 4; f.face([p[i], p[k], q[k], q[i]], [(0, a[0]), (.1, a[0]), (.1, b[0]), (0, b[0])], mat)
    if gorge: f.boite((0, 0, z0), (l * .35, e * 2.15, L * .62), gorge, seg=9)
def poignee(f, z0, z1, r, mat='cuir', pommeau='fer', rp=.032):
    f.tour((0, 0, z0), r, r, z1 - z0, mat, 8, .2)
    for i in range(5): f.tour((0, 0, z0 + (z1 - z0) * (i + .4) / 5), r * 1.12, r * 1.12, .008, pommeau, 8, .2)
    bille(f, (0, 0, z0 - rp * .7), (rp, rp * .7, rp), pommeau, 10, 6)
def garde(f, z, L, mat, courbe=0., bouts=True):
    for e in (-1, 1):
        f.poutre((0, 0, z), (e * L * .6, 0, z + courbe * .4), .03, mat); f.poutre((e * L * .6, 0, z + courbe * .4), (e * L, 0, z + courbe), .026, mat)
        if bouts: bille(f, (e * L, 0, z + courbe), (.022, .02, .022), mat, 7, 5)
def epee_1(): f = Forme('epee'); poignee(f, -.1, .08, .016); garde(f, .09, .11, 'fer'); lame(f, .1, .72, .026, .007); return f                          # arme de spadassin
def epee_2(): f = Forme('epee'); poignee(f, -.12, .08, .016, 'cuir', 'laiton', .034); garde(f, .09, .13, 'laiton', .03); lame(f, .1, .84, .03, .008, 'acier_vif', .18, 'fer'); return f     # lames trempées
def epee_3(): f = Forme('epee'); poignee(f, -.2, .08, .017, 'cuir', 'or', .036); garde(f, .09, .16, 'or', .04); lame(f, .1, .98, .034, .009, 'acier_vif', .2, 'or'); return f              # chevalier
def epee_roi_2(): f = Forme('epee'); poignee(f, -.14, .08, .018, 'tabard', 'or', .038); garde(f, .09, .15, 'or', .05); bille(f, (0, -.024, .09), (.02, .012, .02), 'rubis', 8, 5); bille(f, (0, .024, .09), (.02, .012, .02), 'rubis', 8, 5); lame(f, .1, .96, .034, .009, 'acier_vif', .2, 'laiton'); return f
def epee_roi_3():
    f = Forme('epee'); poignee(f, -.18, .08, .019, 'tabard', 'or', .044); garde(f, .09, .18, 'or', .07); [bille(f, (0, e * .026, .09), (.026, .014, .026), 'rubis', 8, 5) for e in (-1, 1)]; [f.poutre((e * .02, 0, .1), (e * .07, 0, .2), .02, 'or') for e in (-1, 1)]
    lame(f, .1, 1.06, .044, .011, 'acier_damas', .24, 'or'); return f
def lance(f, L, fer, l, mat, ailes=False):
    f.tour((0, 0, -.8), .021, .017, L, 'rondin', 7, .4); f.tour((0, 0, L - .86), .026, .026, .1, 'laiton' if ailes else 'fer', 7, .3); z = L - .78
    R = [(z, .012, .01), (z + fer * .28, l, .012), (z + fer, .002, .002)]
    for a, b in zip(R, R[1:]):
        P = lambda r: [V((r[1], 0, r[0])), V((0, r[2], r[0])), V((-r[1], 0, r[0])), V((0, -r[2], r[0]))]; p, q = P(a), P(b)
        for i in range(4): k = (i + 1) % 4; f.face([p[i], p[k], q[k], q[i]], [(0, a[0]), (.1, a[0]), (.1, b[0]), (0, b[0])], mat)
    if ailes: [f.poutre((0, 0, z - .04), (e * .1, 0, z + .05), .022, 'laiton') for e in (-1, 1)]
def lance_1(): f = Forme('lance'); lance(f, 2.3, .26, .032, 'fer_clair'); return f
def lance_2(): f = Forme('lance'); lance(f, 2.4, .4, .05, 'acier_vif', True); f.tour((0, 0, 1.38), .05, .035, .14, 'tabard', 8, .3); return f
def ecu(f, C, mat, bord, h0, h1, l, ep=.03, bombe=.09, n=8, m=8):
    """Bouclier découpé : C(t) donne la demi-largeur (t = 0 en bas, 1 en haut)."""
    P = lambda i, j, d=0.: (lambda t, u: V((u * l * C(t), -bombe * (1 - u * u) * (.55 + .45 * C(t)) - d, h0 + (h1 - h0) * t)))(j / m, (i / n - .5) * 2)
    for i in range(n):
        for j in range(m):
            for s, d, mt in ((1, ep, mat), (-1, 0., 'bois')): q = [P(i, j, d), P(i + 1, j, d), P(i + 1, j + 1, d), P(i, j + 1, d)]; f.face(q[::s], [(v.x * 1.3, v.z * 1.3) for v in q][::s], mt, True)
    for j in range(m):
        for i in (0, n): f.poutre(P(i, j, ep / 2), P(i, j + 1, ep / 2), ep * 1.25, bord)
    for i in range(n): f.poutre(P(i, m, ep / 2), P(i + 1, m, ep / 2), ep * 1.25, bord)
    return P
def rondache():
    f = Forme('bouclier'); r = .33; n = 18
    for a in range(n):
        A, B = 2 * pi * a / n, 2 * pi * (a + 1) / n; k = 'tabard' if (a // 3) % 2 else 'aubier'
        for q0, q1, y0, y1 in ((0, .12, -.075, -.07), (.12, r, -.07, -.03)): f.face([(q0 * cos(A), y0, q0 * sin(A)), (q1 * cos(A), y1, q1 * sin(A)), (q1 * cos(B), y1, q1 * sin(B)), (q0 * cos(B), y0, q0 * sin(B))][0 if q0 else 1:], [(q0 * cos(A) * 1.5, q0 * sin(A) * 1.5), (q1 * cos(A) * 1.5, q1 * sin(A) * 1.5), (q1 * cos(B) * 1.5, q1 * sin(B) * 1.5), (q0 * cos(B) * 1.5, q0 * sin(B) * 1.5)][0 if q0 else 1:], k, True)
        f.face([(r * cos(B), -.01, r * sin(B)), (r * cos(A), -.01, r * sin(A)), (0, -.04, 0)], [(cos(B), sin(B)), (cos(A), sin(A)), (0, 0)], 'bois', True); f.poutre((r * cos(A), -.02, r * sin(A)), (r * cos(B), -.02, r * sin(B)), .032, 'cuir')
    bille(f, (0, -.065, 0), (.075, .06, .075), 'fer', 10, 6)
    for a in range(8): bille(f, (.27 * cos(a * pi / 4), -.045, .27 * sin(a * pi / 4)), (.014, .012, .014), 'fer', 6, 4)
    return f
def ecu_2():
    f = Forme('bouclier'); C = lambda t: min(1., .06 + 1.35 * t ** .62) if t < .7 else 1.; P = ecu(f, C, 'tabard', 'fer', -.48, .36, .27); 
    f.poutre(P(4, 1, .04), P(4, 8, .04), .035, 'toile'); f.poutre(P(0, 5, .035), P(4, 5, .042), .035, 'toile'); f.poutre(P(4, 5, .042), P(8, 5, .035), .035, 'toile'); bille(f, P(4, 5, .05), (.05, .035, .05), 'fer', 9, 6); return f
def ecu_3():
    f = Forme('bouclier'); C = lambda t: min(1., .05 + 1.4 * t ** .6) if t < .68 else 1.; P = ecu(f, C, 'tabard', 'or', -.55, .42, .31, .034, .1); bille(f, P(4, 5, .045), (.06, .035, .06), 'or', 10, 6)
    c = P(4, 5, .05)
    for k in range(8): a = k * pi / 4; L = .15 if k % 2 == 0 else .09; f.poutre(c, c + V((L * sin(a), .012, L * cos(a))), .03 if k % 2 == 0 else .02, 'or')                                      # soleil
    for x in (2, 4, 6): f.tour(P(x, 7, .045) - V((0, 0, .02)), .02, 0, .07, 'or', 5, .3); return_ = 0
    return f
def arc(f, L, prof, r, mat, corne, corde='chanvre'):
    n = 12; P = [V((0, -prof * (1 - cos((i / n - .5) * 2.3)) / (1 - cos(1.15)) * -1, L * sin((i / n - .5) * 2.3) / sin(1.15))) for i in range(n + 1)]
    for i, (a, b) in enumerate(zip(P, P[1:])): q = r * (1.25 - abs(i + .5 - n / 2) / n * 1.1); d = b - a; f.tour(a, q, q, d.length * 1.03, mat, 6, .3, axe=d.to_track_quat('Z', 'Y').to_matrix())
    f.tour((0, 0, -.075), r * 1.7, r * 1.7, .15, 'cuir', 8, .2); [f.tour(P[i], r * 1.1, r * .5, .05 * (1 if i else -1), corne, 6, .2) for i in (n,)]; f.poutre(P[0], P[-1], .006, corde)
def arc_1(): f = Forme('arc'); arc(f, .72, .24, .015, 'bois', 'fer'); return f
def arc_2(): f = Forme('arc'); arc(f, .98, .3, .018, 'aubier', 'laiton'); [f.tour((0, .02, e * .34 - .02), .022, .022, .05, 'laiton', 7, .2) for e in (-1, 1)]; return f
def arbalete(f, L, l, mat, orne, k):
    f.poutre((0, 0, -.22), (0, 0, L), .05, mat); f.poutre((0, .015, -.34), (0, .0, -.05), .07, mat); f.boite((0, -.03, .05), (.022, .012, L - .12), orne, seg=9, dessous=True); n = 8; P = [V((l * u, -.012, L - .05 - .13 * u * u)) for u in [(i / n - .5) * 2 for i in range(n + 1)]]
    for i, (a, b) in enumerate(zip(P, P[1:])): f.poutre(a, b, .036 - .012 * abs(i + .5 - n / 2) / (n / 2), 'acier' if k > 1 else 'bois')
    f.poutre(P[0], (0, -.034, .14), .008, 'chanvre'); f.poutre(P[-1], (0, -.034, .14), .008, 'chanvre'); f.poutre((0, .03, -.02), (0, .1, -.1), .016, 'fer'); f.poutre((-.05, 0, L), (-.05, 0, L + .11), .014, 'fer'); f.poutre((.05, 0, L), (.05, 0, L + .11), .014, 'fer'); f.poutre((-.05, 0, L + .11), (.05, 0, L + .11), .014, 'fer')
    f.poutre((0, -.044, .12), (0, -.044, L + .05), .011, 'aubier'); f.tour((0, -.044, L + .05), .013, 0, .06, 'acier', 5, .2)
    if k > 1: bille(f, (0, -.03, .1), (.032, .02, .032), 'or', 8, 5); [f.boite((e * .027, 0, .1 + .12 * i), (.006, .03, .06), 'or', seg=9, dessous=True) for i in range(3) for e in (-1, 1)]
def arbalete_1(): f = Forme('arbalete'); arbalete(f, .5, .34, 'bois', 'fer', 1); return f
def arbalete_2(): f = Forme('arbalete'); arbalete(f, .58, .44, 'porte', 'or', 2); return f
def pioche_2(): f = Forme('pioche'); f.tour((0, 0, -.34), .022, .019, 1.02, 'aubier', 7, .4); f.poutre((-.34, 0, .55), (0, 0, .64), .045, 'acier_vif'); f.poutre((0, 0, .64), (.34, 0, .55), .045, 'acier_vif'); f.tour((-.32, 0, .555), .03, 0, .13, 'acier_vif', 5, .2, axe=Matrix.Rotation(-pi / 2 - .25, 3, 'Y')); f.tour((.32, 0, .555), .03, 0, .13, 'acier_vif', 5, .2, axe=Matrix.Rotation(pi / 2 + .25, 3, 'Y')); f.tour((0, 0, .57), .036, .036, .13, 'laiton', 8, .2, haut='laiton'); return f
def hache_2():
    f = Forme('hache'); f.tour((0, 0, -.38), .022, .019, 1.08, 'aubier', 7, .4); f.boite((0, 0, .53), (.05, .07, .15), 'fer', seg=9, dessous=True)
    for s in (1, -1): q = [V((s * .012, -.03, .55)), V((0, -.25, .46)), V((0, -.25, .74)), V((s * .012, -.03, .67))]; f.face(q[::-s], [(v.y, v.z) for v in q][::-s], 'acier_vif')
    f.boite((0, .045, .55), (.04, .05, .1), 'acier_vif', seg=9, dessous=True); return f
def dague(): f = Forme('dague'); poignee(f, -.06, .05, .014, 'cuir', 'or', .022); garde(f, .06, .06, 'or'); lame(f, .07, .26, .018, .006, 'acier_vif', .1); return f
LISTE = {n: globals()[n] for n in 'epee_1 epee_2 epee_3 epee_roi_2 epee_roi_3 lance_1 lance_2 rondache ecu_2 ecu_3 arc_1 arc_2 arbalete_1 arbalete_2 pioche_2 hache_2 dague'.split()}
if __name__ == "__main__":
    for n in args() or LISTE: vider(); exporter([LISTE[n]().objet()], n)
