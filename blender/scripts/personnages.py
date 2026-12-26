"""Personnages en armure : maillage, squelette, animations.  blender -b --python personnages.py -- heros lancier ... [--planche dossier]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *; from accessoires import bille; import troupes
from mathutils import Euler, Quaternion
sin, cos, pi = math.sin, math.cos, math.pi
OS = {  # nom: (parent, tête, queue) ; le personnage regarde +Y, sa droite est +X
 'racine': (None, (0, 0, 0), (0, .25, 0)), 'bassin': ('racine', (0, 0, .95), (0, 0, 1.06)), 'torse': ('bassin', (0, 0, 1.06), (0, 0, 1.27)), 'poitrine': ('torse', (0, 0, 1.27), (0, 0, 1.49)), 'tete': ('poitrine', (0, 0, 1.51), (0, 0, 1.8))}
for c, e in (('d', 1), ('g', -1)):
    OS |= {f'bras_{c}': ('poitrine', (e * .205, 0, 1.44), (e * .245, 0, 1.17)), f'avant_{c}': (f'bras_{c}', (e * .245, 0, 1.17), (e * .27, .01, .93)), f'main_{c}': (f'avant_{c}', (e * .27, .01, .93), (e * .275, .015, .84)),
           f'cuisse_{c}': ('bassin', (e * .1, 0, .93), (e * .11, 0, .5)), f'mollet_{c}': (f'cuisse_{c}', (e * .11, 0, .5), (e * .115, -.01, .1)), f'pied_{c}': (f'mollet_{c}', (e * .115, -.01, .1), (e * .125, .16, .03))}
OS |= {'arme_d': ('main_d', (.278, .02, .865), (.278, .22, .9)), 'arme_g': ('main_g', (-.29, .03, .95), (-.29, .03, 1.15)), 'cape1': ('poitrine', (0, -.13, 1.46), (0, -.17, 1.12)), 'cape2': ('cape1', (0, -.17, 1.12), (0, -.2, .78)), 'cape3': ('cape2', (0, -.2, .78), (0, -.23, .4))}
def anneaux(f, R, mat, n=14, ech=.5, lisse=True, haut=False, bas=False, a0=0., a1=2 * pi, epais=0.):
    """R = [(x, y, z, rx, ry)] ; enveloppe lisse passant par les ellipses."""
    P = lambda r, a: Vector((r[0] + r[3] * cos(a), r[1] + r[4] * sin(a), r[2])); v = 0.; per = 2 * pi * max(max(r[3], r[4]) for r in R); A = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
    for r, s in zip(R, R[1:]):
        dv = (Vector(s[:3]) - Vector(r[:3])).length + abs(s[3] - r[3])
        for i in range(n):
            u0, u1 = per * i / n / ech, per * (i + 1) / n / ech; q = [P(r, A[i]), P(r, A[i + 1]), P(s, A[i + 1]), P(s, A[i])]; uv = [(u0, v / ech), (u1, v / ech), (u1, (v + dv) / ech), (u0, (v + dv) / ech)]
            if s[2] < r[2]: q.reverse(); uv.reverse()
            f.face(q, uv, mat, lisse)
        v += dv
    for ok, r, sens in ((haut, R[-1], 1), (bas, R[0], -1)):
        if ok: f.face([P(r, a) for a in A[:-1]][::sens], [(cos(a) * r[3] / ech, sin(a) * r[4] / ech) for a in A[:-1]][::sens], mat, lisse)
class Corps:
    """Morceaux de maillage pesés sur les os. « opt » range un morceau à part : il devient un objet « opt_nom » que le jeu montre ou cache."""
    def __init__(s, nom): s.nom = nom; s.parts = []; s.opts = {}; s.k = 0
    def piece(s, dessin, poids, opt=None):
        f = Forme(f'{s.nom}_{s.k}'); s.k += 1; dessin(f); o = f.objet(); G = {}
        for v in o.data.vertices:
            for b, w in (poids(v.co) if callable(poids) else {poids: 1.}).items():
                if w > .001: (G.get(b) or G.setdefault(b, o.vertex_groups.new(name=b))).add([v.index], w, 'REPLACE')
        (s.parts if not opt else s.opts.setdefault(opt, [])).append(o); return o
    def souder(s):
        """Un objet pour le corps, puis un par option."""
        r = []
        for nom, L in [(s.nom, s.parts)] + [('opt_' + k, v) for k, v in s.opts.items()]:
            bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in L]; bpy.context.view_layer.objects.active = L[0]
            if len(L) > 1: bpy.ops.object.join()
            o = bpy.context.object if len(L) > 1 else L[0]; o.name = nom; o.data.name = nom; r.append(o)
        return r
def cape_courte(f, mat, bas):
    n, m = 10, 9
    for s in (0, 1):
        P = lambda i, j: (lambda u, v: Vector((sin(u * (1.05 + .1 * v)) * (.2 + .13 * v), -cos(u * 1.05) * (.15 + .1 * v + .035 * math.exp(-((v - .12) / .13) ** 2)) - .03 + .012 * v * sin(u * 9) + .02 - s * .006, 1.5 - (1.5 - bas) * v + .02 * abs(u) * (1 - v))))(((i / n) - .5) * 2.5, j / m)
        for i in range(n):
            for j in range(m): q = [P(i, j), P(i, j + 1), P(i + 1, j + 1), P(i + 1, j)]; uv = [(i / n, 1 - j / m), (i / n, 1 - (j + 1) / m), ((i + 1) / n, 1 - (j + 1) / m), ((i + 1) / n, 1 - j / m)]; f.face(q if s else q[::-1], uv if s else uv[::-1], mat if s else 'doublure', True)
def pente(z, a, b): return max(0., min(1., (z - a) / (b - a)))
def p_tronc(v): t = pente(v.z, 1.0, 1.12); p = pente(v.z, 1.2, 1.34); return {'bassin': 1 - t, 'torse': t * (1 - p), 'poitrine': t * p}
def p_jupe(v):
    k = .62 * pente(v.z, .95, .62); d = pente(v.x, -.09, .09); return {'bassin': 1 - k, 'cuisse_d': k * d, 'cuisse_g': k * (1 - d)}
def p_membre(h, b, z, m=.05): return lambda v: {h: pente(v.z, z - m, z + m), b: 1 - pente(v.z, z - m, z + m)}
def p_cape(v): a = pente(v.z, 1.0, 1.24); b = pente(v.z, .66, .9); c = pente(v.z, 1.38, 1.5); return {'poitrine': c, 'cape1': a * (1 - c), 'cape2': (1 - a) * b, 'cape3': (1 - a) * (1 - b)}
def corps(nom, style):
    C = Corps(nom); O = dict(anneaux=anneaux, pente=pente, p_tronc=p_tronc, p_jupe=p_jupe, p_membre=p_membre, p_cape=p_cape, cape=cape_courte)
    if nom in troupes.NOMS: troupes.troupe(C, nom, O); return C.souder()
    if style == 'heros': troupes.heros_options(C, O)
    H = style == 'heros'; L = style == 'lancier'; A = style == 'archer'; E = style in ('espion', 'marchand'); maille = 'mailles' if H or L else 'etoffe'; plaque = 'acier' if H or L else 'cuir'
    C.piece(lambda f: anneaux(f, [(0, 0, .84, .165, .13), (0, 0, .98, .155, .12), (0, 0, 1.08, .148, .112), (0, .005, 1.2, .172, .125), (0, .008, 1.34, .196, .138), (0, 0, 1.43, .185, .12), (0, -.01, 1.5, .1, .085), (0, 0, 1.55, .075, .075)], maille, 16), p_tronc)
    def tabard(f):
        k = 1.09 if not A else 1.06; anneaux(f, [(0, 0, .63 if not E else .5, .25 if H else .235, .205 if H else .19), (0, 0, .8, .205, .165), (0, 0, .97, .168 * k, .128 * k), (0, 0, 1.06, .158 * k, .12 * k), (0, .008, 1.2, .18 * k, .133 * k), (0, .01, 1.34, .198 * k, .146 * k), (0, 0, 1.44, .17 * k, .122 * k), (0, -.005, 1.5, .112, .095)], 'tabard' if not E else 'etoffe', 18, .6)
    C.piece(tabard, lambda v: p_jupe(v) if v.z < .97 else p_tronc(v))
    if H: C.piece(lambda f: (anneaux(f, [(0, .006, 1.11, .186, .145), (0, .014, 1.22, .212, .164), (0, .016, 1.35, .228, .176), (0, .006, 1.45, .198, .15), (0, 0, 1.5, .132, .115)], 'acier', 18, .8), anneaux(f, [(0, .0, 1.075, .186, .142), (0, .006, 1.13, .194, .152)], 'laiton', 18, .8)), p_tronc)
    C.piece(lambda f: (anneaux(f, [(0, 0, .965, .182, .142), (0, 0, 1.015, .18, .14)], 'cuir', 18, .5), f.boite((0, .148, .955), (.075, .02, .07), 'laiton', seg=9, dessous=True), f.boite((.15, .06, .86), (.08, .07, .11), 'cuir', .4, seg=9, dessous=True)), 'bassin')
    for c, e in (('d', 1), ('g', -1)):
        C.piece(lambda f: anneaux(f, [(e * .1, 0, .95, .098, .105), (e * .105, 0, .75, .086, .094), (e * .11, 0, .55, .066, .072), (e * .11, .004, .5, .062, .068), (e * .112, -.006, .36, .064, .07), (e * .115, -.01, .1, .046, .05)], maille if not A else 'etoffe', 10), p_membre(f'cuisse_{c}', f'mollet_{c}', .5))
        if H or L: C.piece(lambda f: (anneaux(f, [(e * .115, -.008, .08, .058, .064), (e * .112, -.006, .3, .076, .084), (e * .11, .004, .43, .07, .078)], plaque, 12, .6), bille(f, (e * .11, .04, .5), (.066, .06, .075), plaque, 10, 6, ech=.6)), f'mollet_{c}')
        else: C.piece(lambda f: anneaux(f, [(e * .115, -.008, .06, .06, .066), (e * .112, -.006, .3, .078, .084), (e * .11, 0, .42, .08, .086)], 'cuir', 12, .5), f'mollet_{c}')
        if H: C.piece(lambda f: anneaux(f, [(e * .108, .012, .56, .078, .085), (e * .105, .014, .7, .096, .102), (e * .102, .01, .8, .1, .106)], 'acier', 12, .6), f'cuisse_{c}')
        C.piece(lambda f: (bille(f, (e * .12, .055, .045), (.05, .125, .05), plaque if H else 'cuir', 10, 6, ech=.5), bille(f, (e * .117, -.015, .075), (.052, .06, .06), plaque if H else 'cuir', 8, 5, ech=.5)), f'pied_{c}')
        C.piece(lambda f: anneaux(f, [(e * .27, .01, .94, .037, .04), (e * .258, .004, 1.06, .05, .052), (e * .245, 0, 1.17, .05, .053), (e * .235, 0, 1.24, .056, .058), (e * .212, 0, 1.4, .068, .07), (e * .19, 0, 1.47, .05, .055)], maille, 10), p_membre(f'bras_{c}', f'avant_{c}', 1.17, .04))
        C.piece(lambda f: anneaux(f, [(e * .271, .01, .925, .05, .052), (e * .264, .006, 1., .05, .054), (e * .256, .002, 1.1, .061, .064)], plaque, 12, .6), f'avant_{c}')
        if H or L: C.piece(lambda f: bille(f, (e * .25, -.012, 1.17), (.056, .066, .058), plaque, 9, 6, ech=.6), f'avant_{c}')
        C.piece(lambda f: (bille(f, (e * .275, .02, .87), (.036, .05, .055), 'acier' if H else 'cuir', 8, 6, ech=.5), bille(f, (e * .255, .055, .885), (.017, .03, .018), 'acier' if H else 'cuir', 6, 4, ech=.5)), f'main_{c}')
        if H: C.piece(lambda f: [bille(f, (e * (.222 + .014 * k), 0, 1.465 - .047 * k), (.1 - .008 * k, .108 - .008 * k, .062), 'acier', 12, 7, ech=.7) for k in range(3)] and bille(f, (e * .215, 0, 1.51), (.045, .05, .025), 'laiton', 8, 5, ech=.5), lambda v: {f'bras_{c}': .6, 'poitrine': .4})
        elif L: C.piece(lambda f: bille(f, (e * .22, 0, 1.45), (.092, .1, .075), 'cuir', 10, 6, ech=.5), lambda v: {f'bras_{c}': .6, 'poitrine': .4})
    if H:
        def heaume(f):
            anneaux(f, [(0, .005, 1.49, .118, .132), (0, .008, 1.56, .112, .135), (0, .01, 1.655, .114, .138)], 'acier', 18, .8); anneaux(f, [(0, .01, 1.655, .114, .138), (0, .008, 1.735, .116, .134), (0, 0, 1.79, .092, .108), (0, -.004, 1.815, .045, .055), (0, -.005, 1.82, .004, .004)], 'acier', 18, .8)
            f.boite((0, .132, 1.655), (.165, .026, .013), 'sombre', seg=9, dessous=True); f.boite((0, .142, 1.5), (.022, .014, .25), 'laiton', seg=9, dessous=True)
            for e in (-1, 1): f.boite((e * .06, .134, 1.672), (.1, .016, .018), 'laiton', -e * .28, seg=9, dessous=True)
            for i in range(5):
                for e in (-1, 1): f.boite((e * (.035 + .014 * (i % 2)), .136, 1.535 + i * .02), (.007, .014, .008), 'sombre', -e * .2, seg=9)
            anneaux(f, [(0, .008, 1.735, .123, .141), (0, .008, 1.768, .121, .139)], 'or', 18, .5)
            for i in range(10): a = 2 * pi * i / 10 + pi / 2; f.tour((.12 * cos(a), .008 + .138 * sin(a), 1.765), .019 if i % 2 == 0 else .012, 0, .062 if i % 2 == 0 else .036, 'or', 5, .5)
        C.piece(heaume, 'tete'); C.piece(lambda f: anneaux(f, [(0, -.005, 1.43, .165, .13), (0, 0, 1.5, .115, .108), (0, .002, 1.56, .1, .11)], 'mailles', 14), lambda v: {'poitrine': 1 - pente(v.z, 1.47, 1.55), 'tete': pente(v.z, 1.47, 1.55)})
    else:
        C.piece(lambda f: (bille(f, (0, .012, 1.655), (.083, .1, .118), 'peau', 14, 10, ech=.4), bille(f, (0, .113, 1.645), (.013, .02, .025), 'peau', 6, 5, ech=.4), [f.boite((e * .032, .1, 1.664), (.026, .014, .009), 'sombre', -e * .3, seg=9) for e in (-1, 1)], f.boite((0, .098, 1.6), (.05, .014, .01), 'sombre', seg=9)), 'tete')
        if L: C.piece(lambda f: (anneaux(f, [(0, 0, 1.7, .185, .195), (0, 0, 1.718, .105, .12), (0, 0, 1.76, .1, .114), (0, -.002, 1.8, .07, .08), (0, -.003, 1.822, .004, .004)], 'acier', 18, .8), anneaux(f, [(0, 0, 1.697, .185, .195), (0, 0, 1.712, .09, .1)], 'sombre', 18, .8), anneaux(f, [(0, 0, 1.71, .11, .125), (0, 0, 1.732, .108, .122)], 'laiton', 18, .5)), 'tete')
        coif = 'mailles' if L else ('tabard' if A else 'etoffe'); op = 1.0 if L else .92    # capuche ouverte devant
        C.piece(lambda f: (anneaux(f, [(0, -.012, 1.42, .18, .145), (0, -.006, 1.5, .125, .118), (0, -.002, 1.555, .1, .112), (0, .0, 1.6, .096, .112)], coif, 16, .5), anneaux(f, [(0, -.008, 1.6, .098, .11), (0, -.012, 1.68, .104, .118), (0, -.016, 1.75, .09, .108), (0, -.03, 1.79, .05, .075), (0, -.04, 1.805, .004, .01)], coif, 16, .5, a0=pi / 2 + op, a1=2 * pi + pi / 2 - op)), lambda v: {'poitrine': 1 - pente(v.z, 1.47, 1.56), 'tete': pente(v.z, 1.47, 1.56)})
        if A: C.piece(lambda f: (f.tour((.1, -.17, 1.02), .055, .06, .5, 'cuir', 9, .5, haut='sombre', axe=Matrix.Rotation(.32, 3, 'Y')), [f.boite((.1 + .16 + .02 * (i % 3) - .02, -.17 + .022 * (i // 3) - .02, 1.49), (.012, .03, .14), 'plume', i, seg=9) for i in range(7)]), 'poitrine')
    if H or E:
        def cape(f):
            n, m = 10, 12; bas = .3 if H else .42
            for s in (0, 1):
                P = lambda i, j: (lambda u, v: Vector((sin(u * (1.05 + .1 * v)) * (.2 + .16 * v), -cos(u * 1.05) * (.15 + .115 * v + .035 * math.exp(-((v - .12) / .13) ** 2)) - .03 + .012 * v * sin(u * 9) + .02 - s * .006, 1.5 - (1.5 - bas) * v + .02 * abs(u) * (1 - v))))(((i / n) - .5) * 2.5, j / m)
                for i in range(n):
                    for j in range(m): q = [P(i, j), P(i, j + 1), P(i + 1, j + 1), P(i + 1, j)]; uv = [(i / n, 1 - j / m), (i / n, 1 - (j + 1) / m), ((i + 1) / n, 1 - (j + 1) / m), ((i + 1) / n, 1 - j / m)]; f.face(q if s else q[::-1], uv if s else uv[::-1], ('cape' if H else 'etoffe') if s else 'doublure', True)
        C.piece(cape, p_cape)
    return C.souder()
def squelette():
    a = bpy.data.armatures.new('Squelette'); o = bpy.data.objects.new('Squelette', a); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT')
    for n, (p, t, q) in OS.items(): b = a.edit_bones.new(n); b.head, b.tail = t, q; b.parent = a.edit_bones.get(p) if p else None
    bpy.ops.object.mode_set(mode='OBJECT'); [setattr(b, 'rotation_mode', 'QUATERNION') for b in o.pose.bones]; return o
class Anim:
    """Poses en degrés autour des axes du personnage : x+ lève un membre vers l'avant, z+ tourne à gauche, y+ penche à droite."""
    def __init__(s, arm): s.arm = arm; arm.animation_data_create(); s.liste = []; s.r = {b.name: b.matrix_local.to_3x3() for b in arm.data.bones}
    def faire(s, nom, poses):
        """poses = [(image, {os: (x,y,z)}, (dx,dy,dz) du bassin)]"""
        ac = bpy.data.actions.new(nom); ac.use_fake_user = True; s.arm.animation_data.action = ac; prec = {}
        for im, P, dep in poses:
            for b in s.arm.pose.bones:
                q = Euler([math.radians(v) for v in P.get(b.name, (0, 0, 0))], 'XYZ').to_quaternion(); R = s.r[b.name]; q = (R.inverted() @ q.to_matrix() @ R).to_quaternion()
                if b.name in prec and prec[b.name].dot(q) < 0: q.negate()
                prec[b.name] = q.copy(); b.rotation_quaternion = q; b.keyframe_insert('rotation_quaternion', frame=im)
                if b.name == 'bassin': b.location = s.r['bassin'].inverted() @ Vector(dep); b.keyframe_insert('location', frame=im)
        t = s.arm.animation_data.nla_tracks.new(); t.name = nom; st = t.strips.new(nom, 0, ac); t.mute = True; s.arm.animation_data.action = None; s.liste.append((nom, poses[-1][0], ac))
def mix(*D):
    r = {}
    for d in D:
        for k, v in d.items(): r[k] = tuple(a + b for a, b in zip(r.get(k, (0, 0, 0)), v))
    return r
TENUE = {'bras_d': (8, -12, 0), 'avant_d': (48, 0, 12), 'main_d': (0, 0, 0), 'bras_g': (14, 12, 0), 'avant_g': (62, 0, -22), 'cuisse_d': (4, -4, -8), 'cuisse_g': (4, 5, 10), 'mollet_d': (-8, 0, 0), 'mollet_g': (-8, 0, 0), 'pied_d': (4, 0, 0), 'pied_g': (4, 0, 0)}
def allure(n, A, G, coude, pench, reb, tors, cape, base=TENUE, pas=10):
    out = []
    for i in range(pas + 1):
        f = 2 * pi * i / pas; P = {k: v for k, v in base.items() if 'cuisse' not in k and 'mollet' not in k and 'pied' not in k}; j = {}
        for c, d in (('d', 0), ('g', pi)):
            s = sin(f + d); l = max(0, cos(f + d)); j[f'cuisse_{c}'] = (A * s + A * .22, 0, 0); j[f'mollet_{c}'] = (-(10 + G * l ** 1.2 + G * .18 * max(0, -s)), 0, 0); j[f'pied_{c}'] = (-A * .35 * s + 8 * l, 0, 0)
        a = A * .62; P = mix(P, j, {'bras_d': (-a * sin(f), 0, 0), 'bras_g': (a * .7 * sin(f), 0, 0), 'avant_d': (coude, 0, 0), 'avant_g': (coude * .4, 0, 0), 'bassin': (-pench * .35, 0, -tors * .5 * sin(f)), 'torse': (-pench * .4, 0, tors * .5 * sin(f)), 'poitrine': (-pench * .25, 0, tors * sin(f)), 'tete': (pench * .8, 0, -tors * sin(f)), 'cape1': (-cape + 4 * sin(2 * f), 0, 0), 'cape2': (-cape * .35 + 7 * sin(2 * f - .9), 0, 0), 'cape3': (cape * .1 + 9 * sin(2 * f - 1.8), 0, 0)})
        out.append((round(i * n / pas), P, (0, 0, -reb * (.6 + .5 * cos(2 * f)))))
    return out
def animations(arm, style):
    a = Anim(arm); T = TENUE
    if style == 'lancier': T = mix(TENUE, {'bras_d': (6, -8, 0), 'avant_d': (-3, 0, -4), 'main_d': (42, 0, 0)})
    if style == 'archer': T = mix(TENUE, {'avant_d': (-26, 0, 0), 'avant_g': (-30, 0, 10)})
    if style == 'arbalete': T = mix(TENUE, {'bras_d': (10, 6, 10), 'avant_d': (22, 0, 28), 'main_d': (-6, 0, 0), 'bras_g': (18, 0, -14), 'avant_g': (8, 0, -14)})
    if style == 'ouvrier': T = mix(TENUE, {'avant_d': (-14, 0, 0), 'avant_g': (-46, 0, 10)})
    if style in ('espion', 'marchand'): T = mix(TENUE, {'avant_d': (-30, 0, 0), 'avant_g': (-46, 0, 10)})
    a.faire('repos', [(i * 12, mix(T, {'torse': (-1.5 * sin(p := i * pi / 3), 0, 0), 'poitrine': (2.2 * sin(p), 0, 1.2 * sin(p + 1)), 'tete': (-1.5 * sin(p), 0, 3 * sin(p + .5)), 'bras_d': (1.6 * sin(p - .6), 0, 0), 'bras_g': (1.6 * sin(p - .8), 0, 0), 'cape1': (-3 + sin(p), 0, 0), 'cape2': (1.5 * sin(p - 1), 0, 0), 'cape3': (2.5 * sin(p - 2), 0, 0)}), (0, 0, -.012 - .005 * sin(p))) for i in range(7)])
    a.faire('marche', allure(30, 25, 48, 0, 4, .022, 7, 9, T)); a.faire('course', allure(20, 46, 92, 22, 17, .055, 12, 13, T)); a.faire('discret', [(i, mix(P, {'torse': (-26, 0, 0), 'tete': (24, 0, 0), 'cuisse_d': (34, 0, 0), 'cuisse_g': (34, 0, 0), 'mollet_d': (-42, 0, 0), 'mollet_g': (-42, 0, 0)}), (0, 0, d[2] - .13)) for i, P, d in allure(28, 24, 34, 0, 4, .015, 6, 6, T)])
    G = mix(TENUE, {'bras_g': (38, -8, -26), 'avant_g': (28, 0, -8), 'bras_d': (-14, -10, 0), 'avant_d': (26, 0, 0), 'bassin': (0, 0, -22), 'poitrine': (-8, 0, 4), 'tete': (4, 0, 18), 'cuisse_d': (-14, 0, 0), 'cuisse_g': (26, 0, 6), 'mollet_d': (-18, 0, 0), 'mollet_g': (-26, 0, 0), 'pied_d': (14, 0, 0)})
    a.faire('garde', [(0, G, (0, 0, -.07)), (15, mix(G, {'poitrine': (1.5, 0, 0)}), (0, 0, -.075)), (30, G, (0, 0, -.07))]); GB = {k: v for k, v in G.items()}
    a.faire('garde_marche', [(i, mix({k: v for k, v in GB.items() if 'cuisse' not in k and 'mollet' not in k and 'pied' not in k and k != 'bassin'}, {k: v for k, v in P.items() if 'cuisse' in k or 'mollet' in k or 'pied' in k or 'cape' in k}), (0, 0, d[2] - .06)) for i, P, d in allure(26, 24, 40, 0, 4, .02, 0, 8, TENUE)])
    fente = lambda k: {'cuisse_g': (30 * k, 0, 6), 'mollet_g': (-34 * k, 0, 0), 'cuisse_d': (-24 * k, 0, 0), 'mollet_d': (-16 * k, 0, 0), 'pied_d': (18 * k, 0, 0)}
    BG = {'bras_g': (-14, 22, 0), 'avant_g': (62, 0, -22)}
    a.faire('attaque1', [(0, TENUE, (0, 0, -.01)), (5, mix(BG, fente(.35), {'bras_d': (58, -78, 40), 'avant_d': (74, 0, 0), 'main_d': (-14, 0, 0), 'bassin': (0, 0, -22), 'torse': (4, 0, -20), 'poitrine': (6, 0, -24), 'tete': (-4, 0, 48)}), (0, -.03, -.03)),
        (8, mix(BG, fente(1), {'bras_d': (76, -14, 22), 'avant_d': (18, 0, 0), 'main_d': (-28, 0, 0), 'bassin': (-4, 0, 14), 'torse': (-8, 0, 18), 'poitrine': (-8, 0, 20), 'tete': (8, 0, -36), 'cape1': (-13, 0, -10)}), (0, .13, -.1)), (11, mix(BG, fente(1), {'bras_d': (56, 34, 52), 'avant_d': (26, 0, 0), 'main_d': (-34, 0, 0), 'bassin': (-6, 0, 28), 'torse': (-10, 0, 26), 'poitrine': (-8, 0, 28), 'tete': (10, 0, -56), 'cape1': (-15, 0, -14), 'cape2': (-10, 0, 0)}), (0, .16, -.12)), (20, mix(TENUE, {'bassin': (0, 0, 4)}), (0, 0, -.01))])
    a.faire('attaque2', [(0, mix(BG, fente(.6), {'bras_d': (56, 34, 52), 'avant_d': (30, 0, 0), 'main_d': (-30, 0, 0), 'bassin': (0, 0, 20), 'torse': (-6, 0, 20), 'poitrine': (-4, 0, 24), 'tete': (6, 0, -44)}), (0, .08, -.06)), (4, mix(BG, fente(.6), {'bras_d': (60, 44, 66), 'avant_d': (58, 0, 0), 'main_d': (-10, 0, 0), 'bassin': (0, 0, 28), 'torse': (0, 0, 26), 'poitrine': (2, 0, 28), 'tete': (0, 0, -60)}), (0, .06, -.05)),
        (7, mix(BG, fente(1), {'bras_d': (78, -20, 14), 'avant_d': (14, 0, 0), 'main_d': (-32, 0, 0), 'bassin': (-4, 0, -6), 'torse': (-8, 0, -10), 'poitrine': (-6, 0, -12), 'tete': (8, 0, 20), 'cape1': (-13, 0, 10)}), (0, .16, -.1)), (10, mix(BG, fente(1), {'bras_d': (62, -72, -22), 'avant_d': (16, 0, 0), 'main_d': (-34, 0, 0), 'bassin': (-4, 0, -24), 'torse': (-8, 0, -24), 'poitrine': (-4, 0, -28), 'tete': (8, 0, 54), 'cape1': (-14, 0, 14)}), (0, .18, -.11)), (20, TENUE, (0, 0, -.01))])
    a.faire('attaque3', [(0, TENUE, (0, 0, -.01)), (8, mix(fente(-.4), {'bras_d': (158, -16, 0), 'avant_d': (62, 0, 0), 'main_d': (24, 0, 0), 'bras_g': (66, 20, 0), 'avant_g': (50, 0, 0), 'bassin': (10, 0, -10), 'torse': (14, 0, -8), 'poitrine': (16, 0, -8), 'tete': (-20, 0, 22), 'cape1': (6, 0, 0)}), (0, -.08, .02)), (10, mix(fente(-.4), {'bras_d': (166, -14, 0), 'avant_d': (70, 0, 0), 'main_d': (30, 0, 0), 'bras_g': (70, 20, 0), 'avant_g': (50, 0, 0), 'bassin': (11, 0, -10), 'torse': (15, 0, -8), 'poitrine': (17, 0, -8), 'tete': (-22, 0, 22)}), (0, -.09, .03)),
        (13, mix(fente(1.4), {'bras_d': (62, 4, 12), 'avant_d': (10, 0, 0), 'main_d': (-26, 0, 0), 'bras_g': (-26, 30, 0), 'avant_g': (40, 0, 0), 'bassin': (-16, 0, 8), 'torse': (-22, 0, 6), 'poitrine': (-18, 0, 8), 'tete': (36, 0, -18), 'cape1': (-14, 0, 0), 'cape2': (-12, 0, 0)}), (0, .24, -.2)), (18, mix(fente(1.4), {'bras_d': (52, 6, 14), 'avant_d': (10, 0, 0), 'main_d': (-24, 0, 0), 'bras_g': (-22, 30, 0), 'avant_g': (44, 0, 0), 'bassin': (-16, 0, 8), 'torse': (-24, 0, 6), 'poitrine': (-20, 0, 8), 'tete': (38, 0, -18), 'cape1': (-6, 0, 0)}), (0, .24, -.21)), (29, TENUE, (0, 0, -.01))])
    BO = {'cuisse_d': (112, 0, 0), 'cuisse_g': (112, 0, 0), 'mollet_d': (-126, 0, 0), 'mollet_g': (-126, 0, 0), 'torse': (-36, 0, 0), 'poitrine': (-34, 0, 0), 'tete': (-34, 0, 0), 'bras_d': (58, 0, 0), 'bras_g': (58, 0, 0), 'avant_d': (84, 0, 0), 'avant_g': (84, 0, 0)}
    a.faire('roulade', [(0, TENUE, (0, 0, -.02))] + [(im, mix(BO, {'bassin': (-t, 0, 0)}), (0, .1, z)) for im, t, z in ((4, 60, -.42), (7, 130, -.52), (10, 210, -.55), (13, 290, -.5))] + [(16, mix({'bassin': (-345, 0, 0), 'cuisse_g': (66, 0, 0), 'mollet_g': (-88, 0, 0), 'cuisse_d': (8, 0, 0), 'mollet_d': (-72, 0, 0), 'torse': (-22, 0, 0), 'tete': (16, 0, 0)}, {k: v for k, v in TENUE.items() if 'bras' in k or 'avant' in k}), (0, .05, -.28)), (21, mix(TENUE, {'bassin': (-360, 0, 0)}), (0, 0, -.02))])
    a.faire('touche', [(0, T, (0, 0, -.01)), (3, mix(T, {'torse': (14, 0, 10), 'poitrine': (16, 0, 14), 'tete': (-20, 0, -12), 'bras_d': (10, -24, 0), 'bras_g': (12, 26, 0), 'cuisse_d': (-12, 0, 0), 'mollet_g': (-14, 0, 0), 'cape1': (12, 0, 0)}), (0, -.07, -.05)), (12, T, (0, 0, -.01))])
    a.faire('mort', [(0, T, (0, 0, 0)), (5, mix(T, {'torse': (16, 0, 0), 'poitrine': (14, 0, 0), 'tete': (-26, 0, 0), 'mollet_d': (-40, 0, 0), 'mollet_g': (-44, 0, 0), 'bras_d': (20, -30, 0), 'bras_g': (20, 30, 0)}), (0, -.05, -.14)), (12, {'bassin': (12, 0, 0), 'cuisse_d': (18, 0, 0), 'cuisse_g': (10, 0, 0), 'mollet_d': (-108, 0, 0), 'mollet_g': (-100, 0, 0), 'pied_d': (-30, 0, 0), 'pied_g': (-30, 0, 0), 'torse': (-14, 0, 0), 'poitrine': (-10, 0, 0), 'tete': (-20, 0, 0), 'bras_d': (4, -14, 0), 'bras_g': (4, 14, 0)}, (0, .02, -.44)),
        (21, {'bassin': (-84, 0, 8), 'cuisse_d': (4, -8, 0), 'cuisse_g': (10, 6, 0), 'mollet_d': (-20, 0, 0), 'mollet_g': (-34, 0, 0), 'pied_d': (-50, 0, 0), 'pied_g': (-50, 0, 0), 'bras_d': (120, -40, 0), 'bras_g': (50, 50, 0), 'avant_d': (30, 0, 0), 'avant_g': (40, 0, 0), 'tete': (6, 0, 50), 'cape1': (4, 0, 0)}, (0, .3, -.8)), (24, {'bassin': (-86, 0, 8), 'cuisse_d': (0, -8, 0), 'cuisse_g': (6, 6, 0), 'mollet_d': (-12, 0, 0), 'mollet_g': (-26, 0, 0), 'pied_d': (-60, 0, 0), 'pied_g': (-60, 0, 0), 'bras_d': (124, -44, 0), 'bras_g': (46, 54, 0), 'avant_d': (26, 0, 0), 'avant_g': (36, 0, 0), 'tete': (2, 0, 56)}, (0, .3, -.82))])
    M0 = mix(fente(.4), {'bras_d': (142, -18, 14), 'avant_d': (58, 0, 0), 'bras_g': (128, 20, -26), 'avant_g': (62, 0, 0), 'bassin': (6, 0, -8), 'torse': (10, 0, -8), 'poitrine': (10, 0, -8), 'tete': (-14, 0, 16)}); M1 = mix(fente(1), {'bras_d': (58, -4, 16), 'avant_d': (18, 0, 0), 'main_d': (-10, 0, 0), 'bras_g': (54, 6, -28), 'avant_g': (30, 0, 0), 'bassin': (-14, 0, 6), 'torse': (-20, 0, 4), 'poitrine': (-16, 0, 4), 'tete': (30, 0, -8), 'cape1': (-14, 0, 0)})
    a.faire('miner', [(0, M1, (0, .06, -.12)), (9, M0, (0, -.04, -.03)), (12, M0, (0, -.05, -.02)), (15, M1, (0, .08, -.14)), (18, mix(M1, {'torse': (2, 0, 0)}), (0, .08, -.135)), (22, M1, (0, .06, -.12))])
    PQ = mix(fente(.5), {'bassin': (0, 0, -34), 'poitrine': (-6, 0, -8), 'tete': (4, 0, 40), 'bras_d': (-6, -30, 0), 'avant_d': (92, 0, 0), 'main_d': (-40, 0, 0), 'bras_g': (54, 0, -30), 'avant_g': (40, 0, 0)}); PF = mix(fente(1.2), {'bassin': (-8, 0, 14), 'poitrine': (-10, 0, 10), 'tete': (12, 0, -22), 'bras_d': (72, -4, 8), 'avant_d': (16, 0, 0), 'main_d': (-62, 0, 0), 'bras_g': (50, 6, -20), 'avant_g': (30, 0, 0)})
    a.faire('pique', [(0, T, (0, 0, -.01)), (6, PQ, (0, -.06, -.05)), (9, PF, (0, .16, -.12)), (12, PF, (0, .17, -.12)), (22, T, (0, 0, -.01))])
    TI = {'bassin': (0, 0, -62), 'poitrine': (0, 0, -14), 'tete': (0, 0, 74), 'bras_g': (88, 0, 62), 'avant_g': (4, 0, 0), 'cuisse_d': (-8, -8, 0), 'cuisse_g': (12, 10, 0), 'mollet_d': (-8, 0, 0), 'mollet_g': (-10, 0, 0)}
    a.faire('tir', [(0, T, (0, 0, -.01)), (6, mix(TI, {'bras_d': (80, 0, 60), 'avant_d': (30, 0, 0)}), (0, 0, -.03)), (16, mix(TI, {'bras_d': (84, 0, -10), 'avant_d': (128, 0, 20)}), (0, -.02, -.04)), (20, mix(TI, {'bras_d': (84, 0, -12), 'avant_d': (130, 0, 20)}), (0, -.02, -.04)), (22, mix(TI, {'bras_d': (84, -10, -34), 'avant_d': (96, 0, 10)}), (0, -.02, -.04)), (32, T, (0, 0, -.01))])
    if style == 'arbalete':
        VI = {'bassin': (0, 0, -34), 'poitrine': (-4, 0, -8), 'tete': (6, 4, 42), 'cuisse_g': (18, 6, 0), 'mollet_g': (-18, 0, 0), 'cuisse_d': (-10, -6, 0), 'mollet_d': (-10, 0, 0)}; JO = {'bras_d': (34, -26, 20), 'avant_d': (96, 0, 24), 'main_d': (-44, 0, 0), 'bras_g': (70, 0, -20), 'avant_g': (30, 0, -24)}
        n0 = a.liste.pop(); a.arm.animation_data.nla_tracks.remove(a.arm.animation_data.nla_tracks['tir']); bpy.data.actions.remove(n0[2])
        a.faire('tir', [(0, T, (0, 0, -.01)), (7, mix(VI, JO), (0, 0, -.05)), (20, mix(VI, JO), (0, 0, -.055)), (22, mix(VI, JO, {'poitrine': (7, 0, 0), 'bras_d': (6, 0, 0), 'bras_g': (6, 0, 0)}), (0, -.03, -.05)), (27, mix(VI, JO), (0, 0, -.05)), (36, T, (0, 0, -.01))])
    a.faire('saut', [(0, mix(T, {'cuisse_d': (44, 0, 0), 'mollet_d': (-62, 0, 0), 'cuisse_g': (-6, 0, 0), 'mollet_g': (-34, 0, 0), 'torse': (-8, 0, 0), 'bras_g': (10, 34, 0), 'bras_d': (-20, -20, 0), 'cape1': (-30, 0, 0), 'cape2': (-16, 0, 0)}), (0, 0, 0)), (10, mix(T, {'cuisse_d': (30, 0, 0), 'mollet_d': (-46, 0, 0), 'cuisse_g': (4, 0, 0), 'mollet_g': (-30, 0, 0), 'torse': (-10, 0, 0), 'bras_g': (16, 44, 0), 'bras_d': (-10, -34, 0), 'cape1': (-36, 0, 0), 'cape2': (-24, 0, 0)}), (0, 0, 0))])
    a.faire('victoire', [(i * 10, mix(T, {'bras_d': (150 + 8 * sin(i * pi / 2), -10, 0), 'avant_d': (-22, 0, 0), 'main_d': (52, 0, 0), 'torse': (6, 0, 0), 'poitrine': (8 + 2 * sin(i * pi / 2), 0, 0), 'tete': (6, 0, 0)}), (0, 0, 0)) for i in range(5)]); return a
if __name__ == "__main__":
    A = args(); D = A[A.index('--planche') + 1] if '--planche' in A else None; noms = A[:A.index('--planche')] if D else A
    for nom in noms:
        vider(); bpy.context.scene.render.fps = 30; L = corps(nom, nom); o = L[0]; arm = squelette(); ombres([o], ech=16, dist=.45, plancher=.35); ombres(L[1:], ech=8, dist=.12, plancher=.55, sol=False) if L[1:] else None
        for q in L: q.parent = arm; m = q.modifiers.new('a', 'ARMATURE'); m.object = arm
        an = animations(arm, troupes.style_anim(nom) if nom in troupes.NOMS else nom); print("ANIMS", [(n, f) for n, f, _ in an.liste])
        for t in arm.animation_data.nla_tracks: t.mute = False
        exporter(L + [arm], nom, export_animations=True, export_apply=False, export_animation_mode='NLA_TRACKS', export_force_sampling=True, export_optimize_animation_size=True, export_def_bones=False)
        bpy.ops.wm.save_as_mainfile(filepath=f"{RACINE}/blender/personnages/{nom}.blend", compress=True)
        if D:
            for t in arm.animation_data.nla_tracks: t.mute = True
            coul = dict(acier=(.55, .57, .6), mailles=(.28, .29, .31), tabard=(.55, .1, .04), cuir=(.16, .08, .04), peau=(.6, .38, .27), cape=(.42, .06, .03), doublure=(.2, .05, .03), etoffe=(.12, .11, .1), laiton=(.6, .4, .12), sombre=(.01, .01, .01), plume=(.8, .8, .75)); coul['or'] = (.9, .6, .12)
            coul |= dict(gambison=(.5, .42, .28), toile=(.6, .55, .42), toile_brune=(.3, .2, .12), bois=(.25, .16, .09), fer=(.12, .12, .13), chaume=(.6, .45, .2), poil=(.12, .07, .04), hermine=(.85, .83, .78), braise=(1., .35, .05))
            for n, c in coul.items():
                k = bpy.data.materials.get(n)
                if k: k.use_nodes = True; b = next(x for x in k.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Metallic'].default_value = 1. if n in ('acier', 'or', 'laiton') else 0; b.inputs['Roughness'].default_value = .38 if n in ('acier', 'or', 'laiton') else .8
            s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 14; s.cycles.use_denoising = False; s.render.resolution_x, s.render.resolution_y = 230, 260; w = s.world; w.use_nodes = True; bg = next(x for x in w.node_tree.nodes if x.type == 'BACKGROUND'); bg.inputs[0].default_value = (.55, .62, .75, 1); bg.inputs[1].default_value = .8
            su = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); su.data.energy = 3; su.rotation_euler = (.7, .2, .9); s.collection.objects.link(su); c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); c.data.type = 'ORTHO'; c.data.ortho_scale = 2.5; s.collection.objects.link(c); s.camera = c
            v = A[A.index('--vue') + 1] if '--vue' in A else '3q'; c.location = {'3q': (6, 7, 3.2), 'dos': (4, -7, 3.2)}[v]; c.rotation_euler = (Vector((0, .1, .95)) - c.location).to_track_quat('-Z', 'Y').to_euler(); q = 0
            sel = A[A.index('--sel') + 1].split(',') if '--sel' in A else None
            for n, fin, ac in an.liste:
                if sel and n not in sel: continue
                arm.animation_data.action = ac
                if hasattr(arm.animation_data, 'action_slot') and ac.slots: arm.animation_data.action_slot = ac.slots[0]
                fr = {'attaque1': (5, 8, 11), 'attaque2': (4, 7, 10), 'attaque3': (9, 13), 'roulade': (4, 9, 16), 'miner': (11, 15), 'pique': (6, 10), 'tir': (18,), 'mort': (12, 24), 'course': (0, 5), 'marche': (0, 7)}.get(n, (0,))
                for i in fr: s.frame_set(i); s.render.filepath = f"{D}/{nom}_{q:02d}_{n}_{i}.png"; q += 1; bpy.ops.render.render(write_still=True)
