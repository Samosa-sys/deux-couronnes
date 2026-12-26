"""Les troupes, grade par grade, et leurs pièces d'équipement en plus (objets « opt_… »).
Appelé par personnages.py : blender -b --python personnages.py -- lancier_1 lancier_2 ... ; chaque nom ci-dessous est un modèle."""
from commun import *; from accessoires import bille
sin, cos, pi = math.sin, math.cos, math.pi; V = Vector
NOMS = ('lancier_1', 'lancier_2', 'lancier_3', 'archer_1', 'archer_2', 'archer_3', 'ouvrier_1', 'ouvrier_2', 'espion_2')
def style_anim(nom):
    """Façon de tenir l'arme : lance, épée, arc, arbalète ou mains libres."""
    return {'lancier_1': 'lancier', 'archer_1': 'archer', 'archer_2': 'arbalete', 'archer_3': 'arbalete', 'ouvrier_1': 'ouvrier', 'ouvrier_2': 'ouvrier', 'espion_2': 'espion'}.get(nom, 'epee')
def troupe(C, nom, o):
    """C : corps à remplir ; o : outils de personnages.py (anneaux, poids...)."""
    anneaux, pente, p_tronc, p_jupe, p_membre, p_cape = o['anneaux'], o['pente'], o['p_tronc'], o['p_jupe'], o['p_membre'], o['p_cape']
    L1, L2, L3, A1, A2, A3, O1, O2, E2 = (nom == n for n in NOMS); L = L1 or L2 or L3; A = A1 or A2 or A3; O = O1 or O2; plates = L3 or A3
    tronc = 'mailles' if L2 or L3 or A2 or A3 else ('gambison' if L1 or O2 else 'etoffe'); bras = {'L1': 'gambison'}.get('L1' if L1 else '', 'mailles' if L2 or L3 or A2 or A3 else ('toile' if O else ('gambison' if A1 else 'etoffe'))); peau_bras = O
    haut = lambda v: {'poitrine': 1 - pente(v.z, 1.47, 1.56), 'tete': pente(v.z, 1.47, 1.56)}; tout = lambda v: p_jupe(v) if v.z < .97 else p_tronc(v)
    # --- Torse
    C.piece(lambda f: anneaux(f, [(0, 0, .84, .165, .13), (0, 0, .98, .155, .12), (0, 0, 1.08, .148, .112), (0, .005, 1.2, .172, .125), (0, .008, 1.34, .196, .138), (0, 0, 1.43, .185, .12), (0, -.01, 1.5, .1, .085), (0, 0, 1.55, .075, .075)], tronc, 16), p_tronc)
    if L1 or O2 or A1:                                        # gambison : boudins cousus
        def gamb(f):
            R = []; z0, z1 = .62, 1.45; n = 15
            for i in range(n + 1):
                z = z0 + (z1 - z0) * i / n; k = 1.05 + (.045 if i % 2 else -.02); a, b = [(.215, .175), (.19, .152), (.165, .128), (.168, .126), (.188, .138), (.206, .15), (.2, .138), (.15, .112)][min(7, int((z - z0) / (z1 - z0) * 7.99))]; R.append((0, .006, z, a * k, b * k))
            anneaux(f, R, 'gambison', 16, .5)
        C.piece(gamb, tout)
    def tabard(f, k=1.13, mat='tabard', bas=.6, larg=.235):
        anneaux(f, [(0, 0, bas, larg + .015, larg * .82), (0, 0, .8, .21, .17), (0, 0, .97, .168 * k, .128 * k), (0, 0, 1.06, .158 * k, .12 * k), (0, .008, 1.2, .18 * k, .133 * k), (0, .01, 1.34, .198 * k, .146 * k), (0, 0, 1.44, .17 * k, .122 * k), (0, -.005, 1.5, .112, .095)], mat, 18, .6)
    if L2: C.piece(lambda f: (anneaux(f, [(0, 0, .55, .235, .195), (0, 0, .8, .206, .166), (0, 0, .97, .17, .13)], 'mailles', 16, .6), tabard(f, 1.1, 'tabard', .66, .225), liseré(f, anneaux, .66, .243, .188, 'toile')), tout)
    if L3: C.piece(lambda f: (tabard(f, 1.1, 'tabard', .5, .25), liseré(f, anneaux, .5, .268, .208, 'or')), tout)
    if A2: C.piece(lambda f: (anneaux(f, [(0, 0, .62, .23, .19), (0, 0, .8, .206, .166), (0, 0, .97, .17, .13)], 'gambison', 16, .6), tabard(f, 1.09, 'tabard', .74, .215)), tout)
    if A3: C.piece(lambda f: (tabard(f, 1.09, 'tabard', .5, .245), liseré(f, anneaux, .5, .262, .204, 'or')), tout)
    if O1: C.piece(lambda f: tabard(f, 1.07, 'toile_brune', .62, .225), tout)
    if O2: C.piece(lambda f: anneaux(f, [(0, 0, .97, .186, .146), (0, .006, 1.2, .2, .152), (0, .01, 1.34, .222, .165), (0, 0, 1.43, .19, .14), (0, 0, 1.48, .135, .11)], 'tabard', 16, .6), p_tronc)
    if E2: C.piece(lambda f: tabard(f, 1.08, 'etoffe', .5, .235), tout)
    if O: C.piece(lambda f: anneaux(f, [(0, .012, .56, .225, .19), (0, .012, .8, .205, .17), (0, .012, 1., .185, .146), (0, .016, 1.3, .19, .165), (0, .016, 1.36, .15, .16)], 'cuir', 8, .5, a0=pi * .22, a1=pi * .78), tout)
    if L3 or A3: C.piece(lambda f: (anneaux(f, [(0, .006, 1.11, .19, .148), (0, .016, 1.22, .216, .17), (0, .018, 1.35, .23, .18), (0, .006, 1.45, .2, .152), (0, 0, 1.5, .134, .117)], 'acier', 18, .8), f.boite((0, .19, 1.12), (.02, .02, .33), 'or' if L3 else 'laiton', seg=9, dessous=True)), p_tronc)
    # --- Ceinture
    C.piece(lambda f: (anneaux(f, [(0, 0, .965, .19, .15), (0, 0, 1.015, .188, .148)], 'cuir', 18, .5), f.boite((0, .154, .955), (.075, .02, .07), 'or' if plates else 'laiton', seg=9, dessous=True), f.boite((.16, .06, .86), (.08, .07, .11), 'cuir', .4, seg=9, dessous=True)), 'bassin')
    if L1: C.piece(lambda f: anneaux(f, [(0, 0, 1.02, .182, .142), (0, 0, 1.09, .184, .142)], 'tabard', 16, .5), 'torse')           # écharpe aux couleurs du camp
    for c, e in (('d', 1), ('g', -1)):
        # --- Jambes
        C.piece(lambda f: anneaux(f, [(e * .1, 0, .95, .098, .105), (e * .105, 0, .75, .086, .094), (e * .11, 0, .55, .066, .072), (e * .11, .004, .5, .062, .068), (e * .112, -.006, .36, .064, .07), (e * .115, -.01, .1, .046, .05)], 'mailles' if L2 or L3 or A3 else 'etoffe', 10), p_membre(f'cuisse_{c}', f'mollet_{c}', .5))
        if L2 or L3 or A3: C.piece(lambda f: (anneaux(f, [(e * .115, -.008, .08, .058, .064), (e * .112, -.006, .3, .076, .084), (e * .11, .004, .43, .07, .078)], 'acier', 12, .6), bille(f, (e * .11, .04, .5), (.066, .06, .075), 'acier', 10, 6, ech=.6)), f'mollet_{c}')
        elif L1 or O1:                                                       # bandes molletières
            C.piece(lambda f: [anneaux(f, [(e * .114, -.008, .09 + .05 * i, .052 + .004 * i, .058 + .004 * i), (e * .113, -.007, .137 + .05 * i, .056 + .004 * i, .062 + .004 * i)], 'toile', 10, .5) for i in range(6)], f'mollet_{c}')
        else: C.piece(lambda f: anneaux(f, [(e * .115, -.008, .06, .06, .066), (e * .112, -.006, .3, .078, .084), (e * .11, 0, .42, .08, .086)], 'cuir', 12, .5), f'mollet_{c}')
        if L3: C.piece(lambda f: anneaux(f, [(e * .108, .012, .56, .078, .085), (e * .105, .014, .7, .096, .102), (e * .102, .01, .8, .1, .106)], 'acier', 12, .6), f'cuisse_{c}')
        pied = 'acier' if L3 else 'cuir'; C.piece(lambda f: (bille(f, (e * .12, .055, .045), (.05, .125, .05), pied, 10, 6, ech=.5), bille(f, (e * .117, -.015, .075), (.052, .06, .06), pied, 8, 5, ech=.5)), f'pied_{c}')
        # --- Bras
        C.piece(lambda f: anneaux(f, [(e * .245, 0, 1.17, .054, .057), (e * .235, 0, 1.24, .06, .062), (e * .212, 0, 1.4, .072, .074), (e * .19, 0, 1.47, .05, .055)], bras, 10), f'bras_{c}')
        C.piece(lambda f: anneaux(f, [(e * .27, .01, .94, .036, .039), (e * .258, .004, 1.06, .047, .05), (e * .245, 0, 1.17, .05, .053), (e * .24, 0, 1.21, .048, .05)], 'peau' if peau_bras else bras, 10), p_membre(f'bras_{c}', f'avant_{c}', 1.17, .04))
        if O: C.piece(lambda f: anneaux(f, [(e * .25, .002, 1.13, .062, .064), (e * .243, 0, 1.2, .062, .064)], bras, 10), f'avant_{c}')      # manche retroussée
        if O2 or not O: C.piece(lambda f: anneaux(f, [(e * .271, .01, .925, .05, .052), (e * .264, .006, 1., .05, .054), (e * .256, .002, 1.1, .061, .064)], 'acier' if L2 or L3 or A3 else 'cuir', 12, .6), f'avant_{c}')
        if L2 or L3 or A3: C.piece(lambda f: bille(f, (e * .25, -.012, 1.17), (.056, .066, .058), 'acier', 9, 6, ech=.6), f'avant_{c}')
        main = 'acier' if L3 or A3 else ('peau' if L1 or O1 or A1 else 'cuir'); C.piece(lambda f: (bille(f, (e * .275, .02, .87), (.036, .05, .055), main, 8, 6, ech=.5), bille(f, (e * .255, .055, .885), (.017, .03, .018), main, 6, 4, ech=.5)), f'main_{c}')
        ep = lambda v: {f'bras_{c}': .6, 'poitrine': .4}
        if L3 or A3: C.piece(lambda f: ([bille(f, (e * (.222 + .014 * k), 0, 1.465 - .047 * k), (.102 - .008 * k, .11 - .008 * k, .062), 'acier', 12, 7, ech=.7) for k in range(3)], anneaux(f, [(e * .25, 0, 1.352, .083, .09), (e * .25, 0, 1.37, .083, .09)], 'or', 12, .5)), ep)
        elif L2: C.piece(lambda f: (bille(f, (e * .22, 0, 1.45), (.094, .102, .07), 'acier', 12, 6, ech=.5), bille(f, (e * .235, 0, 1.4), (.084, .092, .06), 'acier', 12, 6, ech=.5)), ep)
        elif L1 or O2: C.piece(lambda f: bille(f, (e * .22, 0, 1.445), (.092, .1, .07), 'cuir', 10, 6, ech=.5), ep)
        elif A2: C.piece(lambda f: bille(f, (e * .22, 0, 1.445), (.094, .102, .072), 'cuir', 10, 6, ech=.5), ep)
    # --- Tête
    def visage(f, barbe=False):
        bille(f, (0, .012, 1.655), (.083, .1, .118), 'peau', 14, 10, ech=.4); bille(f, (0, .113, 1.645), (.013, .02, .025), 'peau', 6, 5, ech=.4); [f.boite((x * .032, .1, 1.664), (.026, .014, .009), 'sombre', -x * .3, seg=9) for x in (-1, 1)]; f.boite((0, .098, 1.6), (.05, .014, .01), 'sombre', seg=9)
        if barbe: bille(f, (0, .05, 1.585), (.075, .075, .062), 'poil', 10, 6, .05, .4); f.boite((0, .112, 1.612), (.07, .02, .014), 'poil', seg=9, dessous=True)
    def coif(f, mat, op, z=1.805): anneaux(f, [(0, -.012, 1.42, .18, .145), (0, -.006, 1.5, .125, .118), (0, -.002, 1.555, .1, .112), (0, .0, 1.6, .096, .112)], mat, 16, .5); anneaux(f, [(0, -.008, 1.6, .098, .11), (0, -.012, 1.68, .104, .118), (0, -.016, 1.75, .09, .108), (0, -.03, 1.79, .05, .075), (0, -.04, z, .004, .01)], mat, 16, .5, a0=pi / 2 + op, a1=2 * pi + pi / 2 - op)
    if not L3: C.piece(lambda f: visage(f, L1 or O), 'tete')
    if L1:
        C.piece(lambda f: anneaux(f, [(0, -.01, 1.42, .17, .135), (0, -.005, 1.49, .125, .115), (0, 0, 1.54, .1, .105)], 'tabard', 14, .5), haut)      # chaperon
        C.piece(lambda f: (anneaux(f, [(0, -.004, 1.672, .104, .118), (0, -.004, 1.73, .1, .114), (0, -.006, 1.785, .07, .082), (0, -.008, 1.81, .004, .004)], 'cuir', 14, .4), anneaux(f, [(0, -.004, 1.67, .11, .124), (0, -.004, 1.7, .109, .123)], 'fer', 14, .4), [f.poutre((cos(a) * .106, -.004 + sin(a) * .12, 1.69), (0, -.008, 1.82), .018, 'fer') for a in (pi / 2, pi * 1.5, 0, pi)]), 'tete')
    if L2:
        C.piece(lambda f: coif(f, 'mailles', 1.0), haut)
        C.piece(lambda f: (anneaux(f, [(0, 0, 1.688, .112, .126), (0, 0, 1.74, .106, .12), (0, -.004, 1.81, .066, .076), (0, -.006, 1.862, .012, .014), (0, -.006, 1.88, .003, .003)], 'acier', 16, .6), anneaux(f, [(0, 0, 1.684, .118, .132), (0, 0, 1.714, .116, .13)], 'laiton', 16, .5), f.boite((0, .128, 1.6), (.024, .016, .1), 'acier', seg=9, dessous=True), [f.boite((x * .058, .122, 1.7), (.085, .012, .012), 'laiton', -x * .42, seg=9, dessous=True) for x in (-1, 1)]), 'tete')
    if L3:
        def heaume(f):
            anneaux(f, [(0, .005, 1.49, .118, .132), (0, .012, 1.56, .112, .14), (0, .014, 1.655, .114, .142), (0, .01, 1.735, .116, .136), (0, 0, 1.8, .098, .114), (0, -.004, 1.83, .05, .06), (0, -.005, 1.838, .004, .004)], 'acier', 18, .8); f.boite((0, .142, 1.655), (.17, .026, .012), 'sombre', seg=9, dessous=True); f.boite((0, .15, 1.5), (.022, .014, .28), 'or', seg=9, dessous=True); f.boite((0, .146, 1.678), (.19, .016, .016), 'or', seg=9, dessous=True)
            for i in range(5):
                for e in (-1, 1): f.boite((e * (.035 + .014 * (i % 2)), .145, 1.535 + i * .02), (.007, .014, .008), 'sombre', -e * .2, seg=9)
            anneaux(f, [(0, .008, 1.742, .122, .142), (0, .006, 1.766, .121, .14)], 'or', 18, .5)
        C.piece(heaume, 'tete'); C.piece(lambda f: panache(f, 'tabard'), 'tete'); C.piece(lambda f: anneaux(f, [(0, -.005, 1.43, .165, .13), (0, 0, 1.5, .115, .108), (0, .002, 1.56, .1, .11)], 'mailles', 14), haut)
    if A1: C.piece(lambda f: coif(f, 'tabard', .92), haut)
    if A2:
        C.piece(lambda f: coif(f, 'mailles', .98), haut)
        C.piece(lambda f: (anneaux(f, [(0, 0, 1.7, .19, .2), (0, 0, 1.72, .108, .122), (0, 0, 1.765, .102, .116), (0, -.002, 1.805, .07, .08), (0, -.003, 1.826, .004, .004)], 'acier', 18, .8), anneaux(f, [(0, 0, 1.697, .19, .2), (0, 0, 1.712, .09, .1)], 'sombre', 18, .8), anneaux(f, [(0, 0, 1.712, .112, .127), (0, 0, 1.734, .11, .124)], 'laiton', 18, .5)), 'tete')
    if A3:
        C.piece(lambda f: coif(f, 'mailles', .98), haut)
        C.piece(lambda f: (anneaux(f, [(0, -.03, 1.6, .135, .175), (0, -.01, 1.66, .114, .138), (0, 0, 1.74, .108, .124), (0, -.004, 1.81, .068, .08), (0, -.005, 1.835, .004, .004)], 'acier', 18, .8, a0=pi / 2 + .75, a1=2 * pi + pi / 2 - .75), anneaux(f, [(0, 0, 1.695, .118, .134), (0, 0, 1.74, .112, .128), (0, -.004, 1.812, .07, .082), (0, -.005, 1.838, .004, .004)], 'acier', 18, .8), anneaux(f, [(0, 0, 1.69, .122, .138), (0, 0, 1.715, .12, .136)], 'or', 18, .5)), 'tete'); C.piece(lambda f: panache(f, 'tabard', .75), 'tete')
    if O1: C.piece(lambda f: (anneaux(f, [(0, 0, 1.7, .235, .245), (0, 0, 1.722, .115, .128), (0, 0, 1.79, .1, .112), (0, 0, 1.815, .004, .004)], 'chaume', 18, .5), anneaux(f, [(0, 0, 1.694, .235, .245), (0, 0, 1.712, .09, .1)], 'chaume', 18, .5), anneaux(f, [(0, 0, 1.724, .118, .131), (0, 0, 1.75, .114, .127)], 'tabard', 18, .5)), 'tete'); C.piece(lambda f: anneaux(f, [(0, -.01, 1.43, .165, .13), (0, -.003, 1.5, .12, .112), (0, .002, 1.55, .09, .098)], 'tabard', 14, .5), haut)
    if O2: C.piece(lambda f: (anneaux(f, [(0, -.004, 1.672, .106, .12), (0, -.004, 1.735, .102, .116), (0, -.006, 1.79, .07, .082), (0, -.008, 1.812, .004, .004)], 'cuir', 14, .4), anneaux(f, [(0, -.004, 1.668, .112, .126), (0, -.004, 1.7, .11, .124)], 'laiton', 14, .4), [anneaux(f, [(x * .1, -.01, 1.6, .02, .05), (x * .104, -.006, 1.69, .016, .05)], 'cuir', 8, .4) for x in (-1, 1)]), 'tete'); C.piece(lambda f: anneaux(f, [(0, -.01, 1.43, .172, .135), (0, -.003, 1.5, .124, .115), (0, .002, 1.56, .096, .102)], 'toile', 14, .5), haut)
    if E2:
        C.piece(lambda f: coif(f, 'etoffe', .92), haut); C.piece(lambda f: (anneaux(f, [(0, .008, 1.55, .09, .108), (0, .012, 1.6, .092, .116), (0, .012, 1.64, .09, .112)], 'tabard', 14, .5), f.boite((0, .122, 1.655), (.15, .02, .012), 'sombre', seg=9)), 'tete')       # masque
        C.piece(lambda f: (f.poutre((-.17, .11, 1.42), (.16, .135, 1.03), .045, 'cuir'), [f.boite((-.12 + .1 * i, .155, 1.33 - .125 * i), (.03, .02, .05), 'or', .5, seg=9, dessous=True) for i in range(3)], f.poutre((.17, .02, 1.0), (.2, -.04, .72), .035, 'cuir'), f.poutre((.168, .03, 1.02), (.158, .05, 1.1), .025, 'or')), lambda v: p_tronc(v))
    # --- Dos
    if A1: C.piece(lambda f: carquois(f, 'plume'), 'poitrine')
    if A2 or A3: C.piece(lambda f: pavois(f, A3), 'poitrine'); C.piece(lambda f: (f.boite((-.2, .03, .74), (.07, .12, .24), 'cuir', .2, seg=9, dessous=True), [f.boite((-.2 + .018 * (i % 3 - 1), .0 + .022 * i, .95), (.008, .014, .06), 'plume', seg=9) for i in range(4)]), 'bassin')
    if E2: C.piece(lambda f: o['cape'](f, 'etoffe', .4), p_cape)
    # --- Pièces ajoutées par les savoirs
    if L or A:
        def cottes(f):
            anneaux(f, [(0, -.004, 1.4, .205, .16), (0, -.002, 1.46, .165, .136), (0, 0, 1.53, .112, .118)], 'mailles' if not plates else 'or', 16, .5)
            if L1 or A1: anneaux(f, [(0, 0, .7, .236, .194), (0, 0, .84, .212, .17), (0, 0, .97, .186, .15)], 'mailles', 16, .6)
            else: anneaux(f, [(0, 0, .84, .235, .19), (0, 0, .92, .212, .17), (0, 0, .99, .196, .157)], 'acier', 16, .6); anneaux(f, [(0, 0, .835, .239, .194), (0, 0, .855, .235, .19)], 'or' if plates else 'laiton', 16, .5)
        C.piece(cottes, lambda v: ({'poitrine': .75, 'tete': .25} if v.z > 1.5 else {'poitrine': 1}) if v.z > 1.3 else p_jupe(v), 'cottes')
        if L1 or A1 or A2:
            for c, e in (('d', 1), ('g', -1)): C.piece(lambda f: anneaux(f, [(e * .243, 0, 1.2, .066, .069), (e * .235, 0, 1.27, .07, .073), (e * .214, 0, 1.39, .08, .083)], 'mailles', 10, .5), f'bras_{c}', 'cottes')
        def marche(f):
            y = -.2 if not (A2 or A3) else .0
            if A2 or A3: f.tour((-.2, -.1, .8), .06, .06, .3, 'toile', 9, .5, haut='toile_brune', bas=True, axe=Matrix.Rotation(1.2, 3, 'X')); return
            f.tour((-.2, y - .02, 1.13), .075, .075, .4, 'toile', 10, .5, haut='toile_brune', bas=True, axe=Matrix.Rotation(pi / 2, 3, 'Y')); [f.tour((x, y - .02, 1.13), .08, .08, .03, 'cuir', 10, .5, haut='cuir', bas=True, axe=Matrix.Rotation(pi / 2, 3, 'Y')) for x in (-.12, .09)]; f.boite((0, y + .03, .98), (.24, .1, .16), 'cuir', seg=9, dessous=True)
        C.piece(marche, 'bassin' if A2 or A3 else 'torse', 'marche')
        C.piece(lambda f: (o['cape'](f, 'cape', .52), ), p_cape, 'garde'); C.piece(lambda f: (anneaux(f, [(0, -.012, 1.44, .19, .15), (0, -.008, 1.475, .17, .138)], 'or', 16, .5), bille(f, (.12, .11, 1.42), (.03, .02, .03), 'or', 8, 5), bille(f, (-.12, .11, 1.42), (.03, .02, .03), 'or', 8, 5)), 'poitrine', 'garde')
        if A: C.piece(lambda f: (f.tour((.2, -.05, .72), .055, .065, .13, 'fer', 9, .5, haut='braise', bas=True), f.tour((.2, -.05, .85), .045, .0, .09, 'braise', 6, .5)), 'bassin', 'feu')
def liseré(f, anneaux, z, rx, ry, mat): anneaux(f, [(0, 0, z - .004, rx, ry), (0, 0, z + .028, rx - .004, ry - .004)], mat, 18, .5)
def panache(f, mat, k=1.):
    """Plumet : des plumes qui retombent vers l'arrière."""
    for j, (dx, L) in enumerate(((0, .4), (-.035, .33), (.035, .33))):
        P = []; n = 7
        for i in range(n + 1): t = i / n; P.append((dx * (1 + t), -.02 - L * k * (t ** 1.1), 1.83 + .17 * k * sin(t * 2.2) - .2 * k * t * t, .012 + .042 * k * sin(min(1, t * 1.15) * pi * .85)))
        for a, b in zip(P, P[1:]):
            for s in (1, -1): q = [V((a[0] - a[3], a[1], a[2])), V((a[0] + a[3], a[1], a[2])), V((b[0] + b[3], b[1], b[2])), V((b[0] - b[3], b[1], b[2]))]; f.face(q[::s], [(0, 0), (.1, 0), (.1, .1), (0, .1)][::s], mat, True); q = [V((a[0], a[1], a[2] - a[3])), V((a[0], a[1], a[2] + a[3])), V((b[0], b[1], b[2] + b[3])), V((b[0], b[1], b[2] - b[3]))]; f.face(q[::s], [(0, 0), (.1, 0), (.1, .1), (0, .1)][::s], mat, True)
def carquois(f, plume): f.tour((.1, -.17, 1.02), .055, .06, .5, 'cuir', 9, .5, haut='sombre', axe=Matrix.Rotation(.32, 3, 'Y')); [f.boite((.1 + .16 + .02 * (i % 3) - .02, -.17 + .022 * (i // 3) - .02, 1.49), (.012, .03, .14), plume, i, seg=9) for i in range(7)]
def pavois(f, riche):
    """Grand bouclier porté dans le dos par les arbalétriers."""
    n = 6; Z0, Z1 = .66, 1.5; P = lambda i, z, d=0.: V((.27 * sin((i / n - .5) * 2.) * 1.1, -.235 - .07 * cos((i / n - .5) * 2.) - d, z))
    for i in range(n):
        for s, d, m in ((1, .0, 'tabard'), (-1, -.02, 'bois')): q = [P(i, Z0, d), P(i, Z1, d), P(i + 1, Z1, d), P(i + 1, Z0, d)]; f.face(q[::s], [(v.x, v.z) for v in q][::s], m, True)
    for z in (Z0, Z1):
        for i in range(n): f.poutre(P(i, z), P(i + 1, z), .028, 'or' if riche else 'fer')
    for i in (0, n): f.poutre(P(i, Z0), P(i, Z1), .028, 'or' if riche else 'fer')
    f.poutre(P(n / 2, Z0, .01), P(n / 2, Z1, .01), .05, 'or' if riche else 'fer'); f.poutre(P(0, 1.12, .01), P(n / 2, 1.12, .012), .04, 'or' if riche else 'fer'); f.poutre(P(n / 2, 1.12, .012), P(n, 1.12, .01), .04, 'or' if riche else 'fer')
def heros_options(C, o):
    """Ce que les savoirs ajoutent à l'armure du souverain."""
    anneaux, pente, p_jupe, p_tronc = o['anneaux'], o['pente'], o['p_jupe'], o['p_tronc']
    C.piece(lambda f: (anneaux(f, [(0, 0, .72, .256, .212), (0, 0, .84, .236, .194), (0, 0, .97, .2, .16)], 'mailles', 18, .6), [f.boite((e * .13, .135 - .0 * k, .86 - .085 * k), (.17, .06, .1), 'acier', -e * .5, seg=9, dessous=True) for e in (-1, 1) for k in range(2)], anneaux(f, [(0, 0, 1.45, .17, .15), (0, .002, 1.5, .142, .142), (0, .004, 1.56, .132, .148)], 'acier', 18, .6), anneaux(f, [(0, .004, 1.55, .138, .154), (0, .004, 1.572, .136, .152)], 'or', 18, .5)), lambda v: {'poitrine': 1} if v.z > 1.3 else p_jupe(v), 'cottes')
    C.piece(lambda f: panache(f, 'tabard', 1.15), 'tete', 'souffle')
    for c, e in (('d', 1), ('g', -1)):
        C.piece(lambda f: ([bille(f, (e * (.235 + .018 * k), 0, 1.475 - .055 * k), (.122 - .008 * k, .128 - .008 * k, .066), 'acier', 12, 7, ech=.7) for k in range(3)], anneaux(f, [(e * .275, 0, 1.335, .1, .108), (e * .275, 0, 1.36, .1, .108)], 'or', 14, .5), [f.tour((e * (.23 + .05 * k), .0, 1.52 - .03 * k), .022, 0, .075, 'or', 6, .5, axe=Matrix.Rotation(e * (.3 + .4 * k), 3, 'Y')) for k in range(3)]), lambda v: {f'bras_{c}': .6, 'poitrine': .4}, 'acier')
        C.piece(lambda f: (anneaux(f, [(e * .271, .01, .93, .058, .06), (e * .262, .005, 1.02, .058, .062), (e * .254, .002, 1.11, .07, .073)], 'acier', 12, .6), anneaux(f, [(e * .254, .002, 1.1, .074, .077), (e * .253, .002, 1.122, .073, .076)], 'or', 12, .5)), f'avant_{c}', 'acier')
    def hermine(f):
        anneaux(f, [(0, -.03, 1.36, .265, .2), (0, -.03, 1.43, .245, .19), (0, -.02, 1.5, .17, .155), (0, -.01, 1.54, .135, .14)], 'hermine', 20, .5); r = f.rng
        for i in range(26): a = 2 * pi * i / 26; z = 1.385 + .055 * (i % 2); k = .27 - .012 * (i % 2); f.boite((k * cos(a), -.03 + (k - .066) * sin(a), z), (.014, .014, .035), 'sombre', a, seg=9, dessous=True)
        f.poutre((-.11, .15, 1.43), (.11, .15, 1.43), .025, 'or'); [bille(f, (x, .155, 1.43), (.032, .02, .032), 'or', 9, 6) for x in (-.11, .11)]
    C.piece(hermine, 'poitrine', 'garde')
