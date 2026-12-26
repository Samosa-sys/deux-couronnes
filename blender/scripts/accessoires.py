"""Défenses, gisements, chariot et objets.  blender -b --python accessoires.py -- noms..."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import random; from commun import *; from nature import importer, reduire
def tour_guet():
    f = Forme('tour_guet'); h = 6.4
    f.tour((0, 0, -1), 2.1, 1.8, 2., 'pierre', 10, haut='taille')
    for i in (-1, 1):
        for j in (-1, 1): f.poutre((i * 1.25, j * 1.25, .6), (i * 1.05, j * 1.05, h + 2.4), .26, 'rondin')
    for i in (-1, 1):
        for z in (1.1, 3.6): f.poutre((-1.2, i * 1.2, z), (1.15, i * 1.15, z + 2.4), .14, 'bois'); f.poutre((i * 1.2, 1.2, z), (i * 1.15, -1.15, z + 2.4), .14, 'bois')
    f.boite((0, 0, h - .2), (3.3, 3.3, .22), 'bois', dessous=True)
    for i in (-1, 1): f.boite((i * 1.55, 0, h), (.12, 3.3, 1.), 'bois'); f.boite((0, i * 1.55, h), (3.3, .12, 1.), 'bois')
    f.tour((0, 0, h + 2.3), 2.7, 0, 1.8, 'toit', 4, 2.2, lisse=False, axe=Matrix.Rotation(math.pi / 4, 3, 'Z')); f.nappe((1.63, -.5, h + .9), (0, 1, 0), (0, 0, -2.2), 'camp', 1, 3); f.nappe((-1.63, .5, h + .9), (0, -1, 0), (0, 0, -2.2), 'camp', 1, 3); return [f.objet()]
def palissade():
    f = Forme('palissade'); r = f.rng
    for i in range(10): x = -1.9 + i * .42; h = 2.3 + r.uniform(-.2, .2); f.tour((x, r.uniform(-.04, .04), -.9), .2, .185, h + .9, 'rondin', 7, 1.3, 2.); f.tour((x, 0, h), .185, 0, .45, 'rondin', 7, 1.3)
    for z in (.7, 1.7): f.boite((0, -.25, z), (4.1, .14, .18), 'bois', dessous=True)
    for e in (-1.3, 1.3): f.poutre((e, -1.3, -.2), (e, -.2, 1.7), .16, 'rondin')
    return [f.objet()]
def piege():
    f = Forme('piege_base'); f.tour((0, 0, .0), 1.25, 1.2, .06, 'bois', 10, 1.6, haut='bois')
    for i in range(10): a = i * .628; f.boite((1.2 * math.cos(a), 1.2 * math.sin(a), 0), (.16, .5, .14), 'fer', a, seg=9)
    g = Forme('piege_pointes'); r = g.rng
    for i in range(19): a = i * 2.4; d = .26 * math.sqrt(i); q = Matrix.Rotation(r.uniform(-.15, .15), 3, 'X') @ Matrix.Rotation(r.uniform(-.15, .15), 3, 'Y'); g.tour((d * math.cos(a), d * math.sin(a), 0), .05, .035, .55, 'rondin', 5, 1, axe=q); g.tour(Vector((d * math.cos(a), d * math.sin(a), 0)) + q @ Vector((0, 0, .55)), .045, 0, .4, 'fer', 5, 1, axe=q)
    return [f.objet(), g.objet()]
def etendard():
    f = Forme('mat'); f.tour((0, 0, -.5), .62, .5, .85, 'pierre', 9, haut='taille'); f.tour((0, 0, 0), .06, .045, 5., 'rondin', 8, 1); f.tour((0, 0, 5.), .09, 0, .4, 'laiton', 8); f.poutre((-.05, 0, 4.55), (1.55, 0, 4.55), .07, 'rondin'); f.tour((1.55, 0, 4.47), .07, .07, .16, 'laiton', 8, haut='laiton')
    g = Forme('tissu'); n = 10; m = 14
    for i in range(n):
        for j in range(m):
            u = [i / n, (i + 1) / n]; v = [j / m, (j + 1) / m]; P = lambda a, b: Vector((.12 + 1.38 * a, 0, 4.5 - 2.75 * b * (1 - .13 * abs(2 * a - 1) * (b > .99)))); g.face([P(u[0], v[1]), P(u[1], v[1]), P(u[1], v[0]), P(u[0], v[0])], [(u[0], v[1]), (u[1], v[1]), (u[1], v[0]), (u[0], v[0])], 'camp_drapeau', True)
    return [f.objet(), g.objet()]
def etendard_2():
    """Arpentage : grand mât à deux bannières, borne gravée et lanternes ; il porte plus loin."""
    f = Forme('mat'); f.tour((0, 0, -.5), .95, .85, .75, 'pierre2', 8, haut='taille', lisse=False); f.tour((0, 0, .25), .68, .55, .5, 'taille', 8, haut='taille', lisse=False); f.tour((0, 0, .7), .085, .06, 6., 'rondin', 8, 1); f.tour((0, 0, 6.7), .13, .13, .1, 'or', 8, haut='or'); f.tour((0, 0, 6.8), .1, 0, .5, 'or', 8)
    f.poutre((-.95, 0, 6.2), (1.75, 0, 6.2), .085, 'rondin'); [f.tour((x, 0, 6.12), .085, .085, .17, 'or', 8, haut='or', bas=True) for x in (-.95, 1.75)]
    for a in (.6, 2.2, 3.8, 5.4): f.boite((1.05 * math.cos(a), 1.05 * math.sin(a), -.4), (.26, .2, .85), 'taille', a, seg=9)
    for x in (-.8,): f.poutre((x, 0, 6.15), (x, 0, 5.75), .02, 'fer'); f.boite((x, 0, 5.4), (.2, .2, .3), 'fenetre', seg=9, dessous=True); f.tour((x, 0, 5.7), .17, .02, .12, 'fer', 4); f.boite((x, 0, 5.36), (.25, .25, .05), 'fer', seg=9, dessous=True)
    g = Forme('tissu'); n = 12; m = 18
    for i in range(n):
        for j in range(m):
            u = [i / n, (i + 1) / n]; v = [j / m, (j + 1) / m]; P = lambda a, b: Vector((.14 + 1.55 * a, 0, 6.15 - 3.7 * b * (1 - .16 * (1 - abs(2 * a - 1)) * (b > .99)))); g.face([P(u[0], v[1]), P(u[1], v[1]), P(u[1], v[0]), P(u[0], v[0])], [(u[0], v[1]), (u[1], v[1]), (u[1], v[0]), (u[0], v[0])], 'camp_drapeau', True)
    return [f.objet(), g.objet()]
def tour_guet_2():
    """Maçonnerie : la tour passe à la pierre."""
    f = Forme('tour_guet'); h = 6.4; f.tour((0, 0, -1), 2.25, 1.85, 2.4, 'pierre', 12); f.tour((0, 0, 1.4), 1.85, 1.75, h - 2.2, 'pierre', 12); f.tour((0, 0, h - .85), 1.75, 2.15, .75, 'taille', 12); f.tour((0, 0, h - .1), 2.15, 2.15, .55, 'pierre', 12, haut='taille'); f.tour((0, 0, 3.2), 1.86, 1.86, .18, 'taille', 12)
    for i in range(8): a = 2 * math.pi * i / 8; f.boite((1.98 * math.cos(a), 1.98 * math.sin(a), h + .45), (.34, .8, .6), 'pierre', a, seg=9)
    for i in range(4): a = math.pi * (i + .5) / 2; f.poutre((1.35 * math.cos(a), 1.35 * math.sin(a), h + .3), (1.35 * math.cos(a), 1.35 * math.sin(a), h + 2.5), .18, 'rondin')
    f.tour((0, 0, h + 2.4), 2.65, 0, 2.2, 'toit', 12, 2.2, bas=True); f.tour((0, 0, h + 4.5), .07, .02, .8, 'laiton', 6)
    for i in range(4): a = i * math.pi / 2; f.boite((1.82 * math.cos(a), 1.82 * math.sin(a), 3.7), (.14, .2, 1.1), 'sombre', a, seg=9)
    f.boite((0, -1.86, .3), (1., .3, 1.9), 'porte', seg=9)
    for e in (-1, 1): f.nappe((2.0, -.45 * e - (0 if e > 0 else 0), h - .2) if e > 0 else (-2.0, .45, h - .2), (0, .9 * e, 0), (0, 0, -2.2), 'camp', 1, 3)
    return [f.objet()]
def tour_options():
    """Ajouts des tours de guet : baliste (arcs longs) et brasero (flèches de feu)."""
    h = 6.4; b = Forme('opt_arcs'); b.tour((0, 0, h + .35), .3, .2, .55, 'bois', 8); b.poutre((-.55, 0, h + 1.0), (1.15, 0, h + 1.12), .13, 'bois'); n = 8
    for i in range(n): u, v = (i / n - .5) * 2, ((i + 1) / n - .5) * 2; b.poutre((.95 - .32 * u * u, u * 1.05, h + 1.12), (.95 - .32 * v * v, v * 1.05, h + 1.12), .085, 'aubier')
    for e in (-1, 1): b.poutre((.63, e * 1.05, h + 1.12), (-.25, 0, h + 1.12), .025, 'chanvre')
    b.poutre((-.2, 0, h + 1.18), (1.4, 0, h + 1.27), .035, 'rondin'); b.tour((1.38, 0, h + 1.265), .05, 0, .2, 'acier', 5, axe=Matrix.Rotation(math.pi / 2, 3, 'Y'))
    g = Forme('opt_feu')
    for a in (.8, 3.94): x, y = 1.75 * math.cos(a), 1.75 * math.sin(a); g.tour((x, y, h + .4), .07, .06, .75, 'fer', 6); g.tour((x, y, h + 1.1), .12, .24, .22, 'fer', 8, haut='braise')
    return [b.objet(), g.objet()]
def palissade_2():
    """Maçonnerie : muret de pierre sous des pieux ferrés."""
    f = Forme('palissade'); r = f.rng; f.boite((0, 0, -.9), (4.1, .62, 1.9), 'pierre', dessus='taille')
    for i in range(9): x = -1.82 + i * .455; h = 2.65 + r.uniform(-.1, .1); f.tour((x, .02, .9), .19, .18, h - .9, 'rondin', 7, 1.3, 2.); f.tour((x, .02, h), .185, 0, .45, 'fer', 7, 1.3)
    for z in (1.45, 2.2): f.boite((0, -.2, z), (4.1, .1, .16), 'fer', dessous=True)
    for e in (-1.3, 1.3): f.poutre((e, -1.35, -.2), (e, -.3, 1.6), .2, 'rondin')
    return [f.objet()]
def piege_2():
    """Pièges savants : mâchoires d'acier et couronne de lames, tendues par des chaînes."""
    f = Forme('piege_base'); f.tour((0, 0, .0), 1.3, 1.24, .07, 'fer', 12, 1.6, haut='bois')
    for i in range(12): a = i * .5236; f.boite((1.25 * math.cos(a), 1.25 * math.sin(a), 0), (.18, .5, .18), 'fer', a, seg=9)
    for i in range(4): a = i * math.pi / 2 + .4; f.poutre((1.2 * math.cos(a), 1.2 * math.sin(a), .1), (1.75 * math.cos(a), 1.75 * math.sin(a), .02), .05, 'fer')
    g = Forme('piege_pointes'); r = g.rng
    for i in range(16): a = 2 * math.pi * i / 16; d = .95; q = Matrix.Rotation(a, 3, 'Z') @ Matrix.Rotation(-.38, 3, 'Y'); g.tour((d * math.cos(a), d * math.sin(a), 0), .06, 0, 1.0, 'acier', 4, 1, axe=q)
    for i in range(15): a = i * 2.4; d = .2 * math.sqrt(i); g.tour((d * math.cos(a), d * math.sin(a), 0), .045, 0, .95, 'acier', 5, 1)
    return [f.objet(), g.objet()]
def belier():
    """Bélier roulant à tête de fer, avance vers +X."""
    f = Forme('caisse_belier'); L = 3.4
    for e in (-1, 1):
        f.poutre((-L / 2, e * .75, .55), (L / 2, e * .75, .55), .2, 'rondin')
        for x in (-1.45, 1.45): f.poutre((x, e * .75, .5), (x, e * .12, 2.5), .16, 'rondin')
        f.nappe((-1.75 * e, -1.0 * e, 1.55), (3.5 * e, 0, 0), (0, 1.0 * e, 1.05), 'cuir', 1.2); f.nappe((1.75 * e, -.98 * e, 1.52), (-3.5 * e, 0, 0), (0, .98 * e, 1.03), 'bois', 1.2)
        for x in (-1.1, 1.1): f.tour((x, e * .98 - .07, .42), .42, .42, .14, 'bois', 12, 1, haut='bois', axe=Matrix.Rotation(-math.pi / 2, 3, 'X'), bas=True)
    f.poutre((-1.8, 0, 2.55), (1.8, 0, 2.55), .16, 'rondin'); g = Forme('tronc'); g.tour((-1.9, 0, 0), .24, .24, 4.1, 'ecorce', 9, 1., 3., haut='aubier', axe=Matrix.Rotation(math.pi / 2, 3, 'Y'), bas=True); g.tour((2.05, 0, 0), .3, .3, .35, 'fer', 9, axe=Matrix.Rotation(math.pi / 2, 3, 'Y'), haut='fer', bas=True); g.tour((2.4, 0, 0), .27, .06, .3, 'fer', 9, axe=Matrix.Rotation(math.pi / 2, 3, 'Y'), haut='fer')
    for x in (-1.2, 1.2): g.poutre((x, .18, .1), (x, .1, 1.3), .035, 'chanvre'); g.poutre((x, -.18, .1), (x, -.1, 1.3), .035, 'chanvre')
    o = g.objet(); o.location = (0, 0, 1.2); return [f.objet(), o]
def bille(f, c, r, mat, n=9, m=7, jit=.0, ech=1.): 
    G = []
    for i in range(m + 1):
        p = math.pi * i / m; row = []
        for j in range(n): q = 6.2832 * j / n; k = 1 + (f.rng.uniform(-jit, jit) if 0 < i < m else 0); row.append(Vector(c) + Vector((r[0] * math.sin(p) * math.cos(q), r[1] * math.sin(p) * math.sin(q), r[2] * math.cos(p))) * k)
        G.append(row)
    for i in range(m):
        for j in range(n): k = (j + 1) % n; q = [G[i][j], G[i + 1][j], G[i + 1][k], G[i][k]]; f.face(q if 0 < i < m - 1 else ([q[0], q[1], q[2]] if i == 0 else [q[0], q[1], q[3]]), [(p.x / ech, (p.y + p.z) / ech) for p in (q if 0 < i < m - 1 else ([q[0], q[1], q[2]] if i == 0 else [q[0], q[1], q[3]]))], mat, True)
def roche(nom, src, cible, ratio, rot=0.):
    o = [x for x in importer(src)][0]; b = [Vector(p) for p in o.bound_box]; mn = Vector([min(p[k] for p in b) for k in range(3)]); mx = Vector([max(p[k] for p in b) for k in range(3)]); s = cible / max(mx - mn); o.data.transform(Matrix.Rotation(rot, 4, 'Z') @ Matrix.Scale(s, 4) @ Matrix.Translation((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z - .06 / s))); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004); bm.to_mesh(o.data); bm.free(); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = ratio / len(o.data.polygons); o.name = nom; bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d'); return o
def pepites(f, o, mat, n, t0, t1, haut=.25):
    r = f.rng; ps = [p for p in o.data.polygons if p.center.z > haut and p.normal.z > -.3]; g = [r.choice(ps) for _ in range(6)]
    for i in range(n):
        c = r.choice(g); p = min(r.sample(ps, 40), key=lambda q: (q.center - c.center).length); t = r.uniform(t0, t1); bille(f, p.center, (t * r.uniform(.8, 1.5), t * r.uniform(.7, 1.2), t * r.uniform(.7, 1.2)), mat, 6, 4, .22)
def gisement_or(): o = roche('gisement_or', 'rock_09', 2.9, 1300); f = Forme('filon_or'); pepites(f, o, 'or', 62, .05, .15); return [o, f.objet()]
def gisement_fer(): o = roche('gisement_fer', 'boulder_01', 2.9, 1500); f = Forme('filon_fer'); pepites(f, o, 'minerai', 48, .06, .17); return [o, f.objet()]
def gisement_pierre():
    o = roche('gisement_pierre', 'rock_07', 2.3, 900); f = Forme('blocs'); r = f.rng
    for x, y, z, a in ((1.5, .5, 0, .3), (1.6, -.6, 0, -.2), (1.5, 0, .55, .1), (-1.5, .7, 0, 1.2), (-1.1, -1.4, 0, .6), (.5, 1.6, 0, .9)): f.boite((x, y, z - .05), (.95, .7, .56), 'taille', a, seg=.5)
    return [o, f.objet()]
def gisement_bois():
    f = Forme('gisement_bois'); r = f.rng
    for j, n in enumerate((4, 3, 2)):
        for i in range(n):
            y = (i - (n - 1) / 2) * .56; R = Matrix.Rotation(math.pi / 2 + r.uniform(-.03, .03), 3, 'Y'); q = r.uniform(.24, .28); f.tour((-1.6 + r.uniform(-.2, .2), y, .27 + j * .48), q, q * .94, 3.2, 'ecorce', 9, 1., 3.2, haut='aubier', axe=R, bas=True)
    for x in (-1., 1.): f.poutre((x, -1.35, 0), (x, -1.2, .9), .12, 'rondin'); f.poutre((x, 1.35, 0), (x, 1.2, .9), .12, 'rondin')
    s = roche('souche', 'tree_stump_01', 1.5, 700); s.data.transform(Matrix.Translation((.3, 2.1, -.1))); return [f.objet(), s]
def chariot():
    f = Forme('chariot'); f.boite((0, 0, .85), (2.9, 1.5, .12), 'bois', dessous=True)
    for e in (-1, 1): f.boite((0, e * .74, .95), (2.9, .07, .5), 'bois'); f.poutre((1.4, e * .5, .9), (3.1, e * .42, 1.02), .09, 'rondin')
    f.boite((-1.42, 0, .95), (.07, 1.5, .5), 'bois'); f.boite((1.42, 0, .95), (.07, 1.5, .5), 'bois'); f.poutre((3.05, -.5, 1.02), (3.05, .5, 1.02), .07, 'rondin')
    n = 12; k = 9                                              # bâche
    for i in range(k):
        a0, a1 = math.pi * i / k, math.pi * (i + 1) / k; f.nappe((-1.4, .78 * math.cos(a0), 1.45 + .95 * math.sin(a0)), (2.8, 0, 0), (0, .78 * (math.cos(a1) - math.cos(a0)), .95 * (math.sin(a1) - math.sin(a0))), 'toile', 1.2, 1.); f.nappe((1.38, .76 * math.cos(a0), 1.45 + .93 * math.sin(a0)), (-2.76, 0, 0), (0, .76 * (math.cos(a1) - math.cos(a0)), .93 * (math.sin(a1) - math.sin(a0))), 'toile', 1.2, 1.4)
    out = [f.objet()]
    for e in (-1, 1):
        w = Forme('roue_g' if e < 0 else 'roue_d'); X = Matrix.Rotation(math.pi / 2, 3, 'X'); w.tour((0, .06, 0), .12, .12, .2, 'rondin', 8, 1, haut='fer', axe=X, bas=True)
        for i in range(14): a, b = 6.2832 * i / 14, 6.2832 * (i + 1) / 14; w.poutre((.72 * math.cos(a), 0, .72 * math.sin(a)), (.72 * math.cos(b), 0, .72 * math.sin(b)), .11, 'bois')
        for i in range(7): a = 6.2832 * i / 7; w.poutre((0, 0, 0), (.7 * math.cos(a), 0, .7 * math.sin(a)), .07, 'rondin')
        o = w.objet(); o.location = (-.15, e * .9, .78); out.append(o)
    return out
def objet(nom, src, cible, ratio, tex=512, mat=None):
    obs = importer(src)
    if len(obs) > 1: bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); obs = [obs[0]]
    o = obs[0]; bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.transform_apply(); o.data.transform(Matrix.Scale(cible, 4)); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, ratio / len(o.data.polygons)); o.name = nom; reduire(tex); return [o]
def tente():
    """Tente de bandits : deux pans de toile tendus sur une faîtière, entrée ouverte vers -y."""
    f = Forme('tente'); L = 3.; l = 1.55; h = 2.05; r = f.rng; n = 7; m = 5
    for e in (-1, 1):
        def P(u, v, e=e): return Vector((e * l * v, -L / 2 + L * u, h - (h - .02) * v - .13 * math.sin(math.pi * v) * (.6 + .4 * math.sin(u * 9)) - .07 * math.sin(math.pi * u) * (1 - v)))
        for i in range(n):
            for j in range(m):
                q = [P(i / n, (j + 1) / m), P((i + 1) / n, (j + 1) / m), P((i + 1) / n, j / m), P(i / n, j / m)]; uv = [(p.y / 1.2, (abs(p.x) + p.z) / 1.2) for p in q]
                f.face(q if e < 0 else q[::-1], uv if e < 0 else uv[::-1], 'toile_brune', True)
    for y in (-L / 2, L / 2): f.poutre((-.95, y, -.1), (.1, y, h + .3), .075, 'rondin'); f.poutre((.95, y, -.1), (-.1, y, h + .3), .075, 'rondin')
    f.poutre((0, -L / 2 - .3, h + .02), (0, L / 2 + .3, h + .02), .075, 'rondin')
    f.face([(-l, L / 2 - .02, 0), (0, L / 2 - .02, h), (l, L / 2 - .02, 0)], [(0, 0), (1.2, 1.7), (2.5, 0)], 'toile_brune'); f.face([(l, L / 2 - .02, 0), (0, L / 2 - .02, h), (-l, L / 2 - .02, 0)], [(2.5, 0), (1.2, 1.7), (0, 0)], 'toile_brune')
    f.face([(-l, -L / 2, 0), (-.5, -L / 2 - .12, 0), (-.05, -L / 2, h - .05)], [(0, 0), (.9, 0), (1.2, 1.7)], 'toile_brune'); f.boite((-.5, .3, 0), (.8, 1.9, .14), 'cuir', ech=1.); f.boite((-.5, 1.1, .14), (.6, .3, .12), 'toile_brune', ech=1.)
    return [f.objet()]
def cercle():
    """Cercle ancien : neuf pierres levées, deux linteaux et une table de pierre au centre."""
    s = roche('menhir', 'boulder_01', 1., 420); r = random.Random(11); out = []
    b = [Vector(p) for p in s.bound_box]; t = [max(p[k] for p in b) - min(p[k] for p in b) for k in range(3)]
    def pierre(x, y, z, dim, rot, pench=0.):
        o = s.copy(); o.data = s.data.copy(); bpy.context.scene.collection.objects.link(o)
        o.data.transform(Matrix.Translation((x, y, z)) @ Matrix.Rotation(rot, 4, 'Z') @ Matrix.Rotation(pench, 4, 'X') @ Matrix.Diagonal((dim[0] / t[0], dim[1] / t[1], dim[2] / t[2], 1))); out.append(o)
    for i in range(9):
        a = 6.2832 * i / 9 + .17; H = 2.95 if i in (2, 3, 6, 7) else r.uniform(2., 3.1); pierre(6.3 * math.cos(a), 6.3 * math.sin(a), -.25, (1.25, .8, H), a + math.pi / 2 + r.uniform(-.2, .2), r.uniform(-.05, .05))
    for i in (2, 6): a = 6.2832 * (i + .5) / 9 + .17; pierre(5.92 * math.cos(a), 5.92 * math.sin(a), 2.42, (5.3, 1., .72), a + math.pi / 2)
    pierre(0, 0, -.1, (1.9, 1.35, .95), .4); bpy.data.objects.remove(s)
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in out]; bpy.context.view_layer.objects.active = out[0]; bpy.ops.object.join(); o = out[0]; o.name = 'cercle'; bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); o.data.materials.clear(); o.data.materials.append(bpy.data.materials.new('menhir')); return [o]
def relique():
    """Châsse dorée en forme de petite église, posée sur un pied."""
    f = Forme('relique'); f.boite((0, 0, 0), (.62, .34, .05), 'or', ech=.5, dessous=True); f.boite((0, 0, .05), (.54, .27, .2), 'laiton', ech=.5)
    for x in (-.27, .27):
        for y in (-.135, .135): f.tour((x, y, .04), .026, .026, .24, 'or', 8, .3); f.tour((x, y, .28), .034, 0, .07, 'or', 8, .3)
    for e in (-1, 1): f.nappe((-.29 * e, -.165 * e, .25), (.58 * e, 0, 0), (0, .165 * e, .17), 'or', .5, .2); f.face([(.27 * e, -.135 * e, .25), (.27 * e, .135 * e, .25), (.27 * e, 0, .41)], [(0, 0), (.5, 0), (.25, .3)], 'laiton')
    f.poutre((-.31, 0, .42), (.31, 0, .42), .035, 'or'); f.tour((0, 0, .42), .014, .014, .15, 'or', 6, .3); f.poutre((-.05, 0, .52), (.05, 0, .52), .024, 'or')
    for x in (-.16, 0, .16):
        for e in (-1, 1): bille(f, (x, .138 * e, .15), (.032, .016, .045), 'or', 8, 5)
    return [f.objet()]
LISTE = dict(etendard_2=etendard_2, tour_guet_2=tour_guet_2, tour_options=tour_options, palissade_2=palissade_2, piege_2=piege_2, belier=belier, tente=tente, cercle=cercle, relique=relique, tour_guet=tour_guet, palissade=palissade, piege=piege, etendard=etendard, gisement_or=gisement_or, gisement_fer=gisement_fer, gisement_pierre=gisement_pierre, gisement_bois=gisement_bois, chariot=chariot,
    epee=lambda: objet('epee', 'antique_estoc', .82, 900), bouclier=lambda: objet('bouclier', 'kite_shield', .85, 900), pioche=lambda: objet('pioche', 'picke_dirty_01', 1., 700), hache=lambda: objet('hache', 'wooden_axe_03', 1.7, 700),
    coffre=lambda: objet('coffre', 'treasure_chest', 1., 1800), caisse=lambda: objet('caisse', 'wooden_crate_02', 1., 700), tonneau=lambda: objet('tonneau', 'wine_barrel_01', 1., 700), foyer=lambda: objet('foyer', 'stone_fire_pit', 1., 900))
if __name__ == "__main__":
    for n in args():
        vider(); objs = LISTE[n]()
        if n in ('tour_guet', 'palissade', 'piege', 'chariot', 'gisement_bois', 'tente', 'cercle', 'tour_guet_2', 'palissade_2', 'piege_2', 'belier'): ombres(objs, ech=20)
        for o in objs:
            if 'gisement' in n and n != 'gisement_bois': reduire(1024)
        exporter(objs, n)
