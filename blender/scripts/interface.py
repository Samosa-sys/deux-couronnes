"""Pièces de l'interface, modelées et rendues en vrai volume : bois, fer forgé, cuir, cire, or.
Usage : blender -b -P blender/scripts/interface.py -- <dossier de sortie> [nom,nom…]
Vue du dessus, orthographique ; 1 mètre = 100 pixels ; tout est rendu deux fois plus grand que dans le jeu."""
import bpy, bmesh, math, os, sys, random
from mathutils import Vector, Matrix, noise
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); TX = os.path.join(R, "jeu/assets/textures")
A = sys.argv[sys.argv.index("--") + 1:]; SORTIE = A[0]; VEUT = A[1].split(",") if len(A) > 1 else []; os.makedirs(SORTIE, exist_ok=True)
RANGS = [(30, 82), (82, 138), (138, 194), (194, 252), (252, 308), (308, 364), (364, 418)]     # planches de la texture (sur 500)
def noeud(nt, t, **e):
    n = nt.nodes.new(t)
    for k, v in e.items(): n.inputs[k].default_value = v
    return n
def matiere(nom, f):
    if nom in bpy.data.materials: return bpy.data.materials[nom]
    m = bpy.data.materials.new(nom); m.use_nodes = True; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); f(nt, b); return m
def image(nt, id, f, lin=False):
    i = nt.nodes.new("ShaderNodeTexImage"); p = os.path.join(TX, id, f + ".jpg"); i.image = bpy.data.images.load(p, check_existing=True)
    if lin: i.image.colorspace_settings.name = "Non-Color"
    return i
def m_bois(clair=1., teinte=(1.18, .96, .74), nom="bois"):
    def f(nt, b):
        c = image(nt, "dark_wooden_planks", "couleur"); h = noeud(nt, "ShaderNodeHueSaturation", Saturation=1.25, Value=1.55 * clair); nt.links.new(c.outputs[0], h.inputs["Color"]); x = nt.nodes.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; x.inputs[0].default_value = 1.; nt.links.new(h.outputs[0], x.inputs[6]); x.inputs[7].default_value = (*teinte, 1); nt.links.new(x.outputs[2], b.inputs["Base Color"])
        n = image(nt, "dark_wooden_planks", "normale", True); q = noeud(nt, "ShaderNodeNormalMap", Strength=1.5); nt.links.new(n.outputs[0], q.inputs["Color"]); nt.links.new(q.outputs[0], b.inputs["Normal"]); b.inputs["Roughness"].default_value = .62
    return matiere(nom, f)
def m_metal(nom, c, rug, relief=.35, ech=9., usure=None):
    def f(nt, b):
        b.inputs["Metallic"].default_value = 1.; b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = rug; co = nt.nodes.new("ShaderNodeNewGeometry")
        v = noeud(nt, "ShaderNodeTexVoronoi", Scale=ech); v.feature = "SMOOTH_F1"; n = noeud(nt, "ShaderNodeTexNoise", Scale=ech * 3.2, Detail=6.); ad = nt.nodes.new("ShaderNodeMath"); ad.operation = "ADD"; nt.links.new(co.outputs["Position"], v.inputs["Vector"]); nt.links.new(co.outputs["Position"], n.inputs["Vector"]); nt.links.new(v.outputs["Distance"], ad.inputs[0]); nt.links.new(n.outputs[0], ad.inputs[1])
        q = noeud(nt, "ShaderNodeBump", Strength=relief, Distance=.05); nt.links.new(ad.outputs[0], q.inputs["Height"]); nt.links.new(q.outputs[0], b.inputs["Normal"])
        if usure: g = nt.nodes.new("ShaderNodeValToRGB"); g.color_ramp.elements[0].position = .44; g.color_ramp.elements[1].position = .58; g.color_ramp.elements[0].color = (*usure, 1); g.color_ramp.elements[1].color = (*c, 1); nt.links.new(co.outputs["Pointiness"], g.inputs[0]); g.color_ramp.elements[0].color, g.color_ramp.elements[1].color = (*c, 1), (*usure, 1); nt.links.new(g.outputs[0], b.inputs["Base Color"])
    return matiere(nom, f)
FER = lambda: m_metal("fer", (.075, .074, .076), .46, .5, 7., (.34, .33, .32))
OR = lambda: m_metal("or", (.95, .60, .17), .26, .22, 8.)
LAITON = lambda: m_metal("laiton", (.50, .30, .085), .38, .35, 9., (.95, .66, .24))
def m_cuir(nom, c):
    def f(nt, b):
        i = image(nt, "brown_leather", "couleur"); g = nt.nodes.new("ShaderNodeRGBToBW"); nt.links.new(i.outputs[0], g.inputs[0]); x = nt.nodes.new("ShaderNodeMath"); x.operation = "MULTIPLY"; x.inputs[1].default_value = 13.; nt.links.new(g.outputs[0], x.inputs[0]); k = nt.nodes.new("ShaderNodeMix"); k.data_type = "RGBA"; k.blend_type = "MULTIPLY"; k.inputs[0].default_value = 1.; nt.links.new(x.outputs[0], k.inputs[6]); k.inputs[7].default_value = (*c, 1); nt.links.new(k.outputs[2], b.inputs["Base Color"])
        n = image(nt, "brown_leather", "normale", True); q = noeud(nt, "ShaderNodeNormalMap", Strength=1.2); nt.links.new(n.outputs[0], q.inputs["Color"]); nt.links.new(q.outputs[0], b.inputs["Normal"]); b.inputs["Roughness"].default_value = .5
    return matiere(nom, f)
def m_cire(nom, c):
    def f(nt, b):
        b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = .3; b.inputs["Subsurface Weight"].default_value = .25; b.inputs["Subsurface Radius"].default_value = (.12, .03, .02); n = noeud(nt, "ShaderNodeTexNoise", Scale=5., Detail=3.); q = noeud(nt, "ShaderNodeBump", Strength=.25, Distance=.05); nt.links.new(n.outputs[0], q.inputs["Height"]); nt.links.new(q.outputs[0], b.inputs["Normal"])
    return matiere(nom, f)
def m_uni(nom, c, rug=.6):
    def f(nt, b): b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = rug
    return matiere(nom, f)
def objet(nom, bm, mat, lisse=False):
    me = bpy.data.meshes.new(nom); bm.to_mesh(me); bm.free(); me.materials.append(mat); o = bpy.data.objects.new(nom, me); bpy.context.scene.collection.objects.link(o)
    if lisse: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    return o
def biseau(o, l=.03, s=3): m = o.modifiers.new("b", "BEVEL"); m.width = l; m.segments = s; m.limit_method = "ANGLE"; o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons)); return o
def planche(x, y, l, h, z=0., ep=.16, rang=0, vert=False, mat=None, irr=.018, bis=.05, dec=0.):
    """Une planche à bords irréguliers, sa texture prise dans une seule planche de l'image."""
    bm = bmesh.new(); n = max(6, int(l / .22)); m = 5; rng = random.Random(f"{x}{y}{l}{rang}"); s = rng.random() * 90; g = []
    for i in range(n + 1):
        g.append([])
        for j in range(m + 1):
            u, v = i / n * l - l / 2, j / m * h - h / 2; e = irr * noise.noise((u * 1.3 + s, j * 3.1, s)) * 2.2 if j in (0, m) else 0; f = irr * noise.noise((j * 1.7 + s, i * .7, s)) * 1.6 if i in (0, n) else 0
            w = .012 * noise.noise((u * .8 + s, v * 2.6, 1.)); g[-1].append(bm.verts.new((u + f, v + e, ep + w)))
    uv = bm.loops.layers.uv.new(); a, b = RANGS[rang % 7]; a += 4; b -= 4
    for i in range(n):
        for j in range(m):
            q = bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
            for lo in q.loops: c = lo.vert.co; lo[uv].uv = ((c.x + l / 2) / 9.6 + s, 1 - (b - (c.y / h + .5) * (b - a)) / 500)
    r = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:]); bmesh.ops.translate(bm, vec=(0, 0, -ep), verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    o = objet("planche", bm, mat or m_bois()); biseau(o, bis, 3); o.location = (x, y, z)
    if vert: o.rotation_euler.z = math.pi / 2
    return o
def plaque(pts, z, ep, mat, bis=.025, lisse=True, trous=()):
    """Forme plate découpée dans la tôle, bords adoucis."""
    cu = bpy.data.curves.new("p", "CURVE"); cu.dimensions = "2D"; cu.fill_mode = "BOTH"; cu.extrude = max(.001, ep / 2 - bis); cu.bevel_depth = bis; cu.bevel_resolution = 3
    for c in (pts, *trous):
        s = cu.splines.new("POLY"); s.points.add(len(c) - 1); s.use_cyclic_u = True
        for i, p in enumerate(c): s.points[i].co = (p[0], p[1], 0, 1)
    o = bpy.data.objects.new("plaque", cu); cu.materials.append(mat); o.location = (0, 0, z + ep / 2); bpy.context.scene.collection.objects.link(o); return o
def clou(x, y, z, r=.075, mat=None):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=8, radius=r); bmesh.ops.scale(bm, vec=(1, 1, .55), verts=bm.verts[:]); o = objet("clou", bm, mat or FER(), True); o.location = (x, y, z); return o
def courbe(P, n=10):
    """Lisse une ligne brisée fermée (Catmull-Rom)."""
    r = []; k = len(P)
    for i in range(k):
        a, b, c, d = [Vector((*P[(i + j) % k][:2], 0)) for j in (-1, 0, 1, 2)]
        if len(P[i]) > 2: r.append((b.x, b.y)); continue       # point anguleux
        for t in range(n): t /= n; q = .5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3); r.append((q.x, q.y))
    return r
def lys(e=1., tige=.0):
    """Demi-profil d'une fleur de lys, pointe vers +x, reflété."""
    d = [(0 - tige, .10, 1), (.02, .10), (.10, .13), (.13, .28), (.26, .40), (.40, .36), (.41, .25), (.33, .22), (.28, .26), (.24, .17), (.30, .11), (.42, .14), (.55, .17), (.70, .10)]
    p = d + [(.88, 0, 1)] + [(x, -y, *r) for x, y, *r in d[::-1]]; return [(x * e, y * e) for x, y in courbe(p, 6)]
def place(P, x, y, a): c, s = math.cos(a), math.sin(a); return [(x + p[0] * c - p[1] * s, y + p[0] * s + p[1] * c) for p in P]
def couronne(l=1.):
    p = [(-.5, -.3), (.5, -.3), (.62, .28), (.33, -.02), (.0, .42), (-.33, -.02), (-.62, .28)]; return [(x * l, y * l) for x, y in p]
def pose_couronne(x, y, z, l, mat, ep=.06):
    plaque([(x + a, y + b) for a, b in couronne(l)], z, ep, mat, .02 * l)
    for a, b in ((-.62, .33), (0, .5), (.62, .33)): clou(x + a * l, y + b * l, z + ep * .6, .1 * l, mat)
    plaque([(x + a * l, y + b * l) for a, b in ((-.54, -.42), (.54, -.42), (.54, -.27), (-.54, -.27))], z, ep * 1.4, mat, .02 * l)
def ferrure(x, y, sx, sy, l=1.6, w=.36, z=.2):
    """Équerre de coin en fer forgé, terminée par des fleurs de lys, avec ses clous."""
    q = [(-.03, -.03), (l, -.03), (l, -.03 - 0 + w), (w + .14, w), (w, w + .14), (w, l), (-.03, l)]; P = [(x + sx * a, y + sy * b) for a, b in q]; plaque(P if sx * sy > 0 else P[::-1], z, .07, FER(), .022)
    plaque(place(lys(.62, .1), x + sx * l, y + sy * (w / 2 - .015), 0 if sx > 0 else math.pi), z, .07, FER(), .02); plaque(place(lys(.62, .1), x + sx * (w / 2 - .015), y + sy * l, math.pi / 2 * sy), z, .07, FER(), .02)
    for a, b in ((.18, .18), (l * .62, w / 2 - .015), (w / 2 - .015, l * .62)): clou(x + sx * a, y + sy * b, z + .07, .075)
def ruban_fer(x, h, l=.34, z=.2): plaque([(x - l / 2, -h / 2 - .03), (x + l / 2, -h / 2 - .03), (x + l / 2, h / 2 + .03), (x - l / 2, h / 2 + .03)], z, .06, FER(), .02); [clou(x, y, z + .06, .07) for y in (-h * .3, h * .3)]
# --- pièces ------------------------------------------------------------------
def cadre(l, h, e=.92):
    for i, (y, r) in enumerate(((h / 2 - e / 2, 4), (-h / 2 + e / 2, 1))): planche(0, y, l - .1, e, 0, .2, r)
    for i, (x, r) in enumerate(((-l / 2 + e / 2, 2), (l / 2 - e / 2, 5))): planche(x, 0, h - e * 2 + .06, e, 0, .19, r, True)
    for sx in (1, -1):
        for sy in (1, -1): ferrure(-sx * l / 2 + sx * .04, -sy * h / 2 + sy * .04, sx, sy, 1.75, .5)
    r = .045       # filet de laiton au bord du parchemin
    plaque([(-l / 2 + e - r, -h / 2 + e - r), (l / 2 - e + r, -h / 2 + e - r), (l / 2 - e + r, h / 2 - e + r), (-l / 2 + e - r, h / 2 - e + r)], .16, .1, LAITON(), .02, trous=[[(-l / 2 + e + r, -h / 2 + e + r), (-l / 2 + e + r, h / 2 - e - r), (l / 2 - e - r, h / 2 - e - r), (l / 2 - e - r, -h / 2 + e + r)]])
def barre(l, h):
    planche(0, h * .245, l - .08, h * .49, 0, .2, 4); planche(0, -h * .245, l - .1, h * .49, 0, .19, 2)
    for x in (-1, 1): ruban_fer(x * (l / 2 - .42), h); plaque(place(lys(.55, .1), x * (l / 2 - .42 - .17), 0, math.pi if x > 0 else 0), .2, .06, FER(), .02)
def bouton(l, h, bas=False):
    planche(0, 0, l - .08, h - .08, -.1 if bas else 0, .2, 4 if not bas else 3, bis=.07)
    for x in (-1, 1): z = .1 if bas else .2; plaque([(x * (l / 2 - .03), -h / 2 + .02), (x * (l / 2 - .03), h / 2 - .02), (x * (l / 2 - .3), h / 2 - .02), (x * (l / 2 - .22), 0), (x * (l / 2 - .3), -h / 2 + .02)][::-x], z, .055, FER(), .02); clou(x * (l / 2 - .14), h * .27, z + .055, .06); clou(x * (l / 2 - .14), -h * .27, z + .055, .06)
def onglet(l, h, c):
    P = [(-l / 2 + .05, h / 2), (-l / 2 + .05, -h / 2 + .3), (-l / 2 + .32, -h / 2 + .05), (l / 2 - .32, -h / 2 + .05), (l / 2 - .05, -h / 2 + .3), (l / 2 - .05, h / 2)]; bm = bmesh.new(); v = [bm.verts.new((*p, .1)) for p in P]; f = bm.faces.new(v); bm.normal_update()
    if f.normal.z < 0: f.normal_flip()
    uv = bm.loops.layers.uv.new()
    for lo in f.loops: lo[uv].uv = (lo.vert.co.x / 3.2, lo.vert.co.y / 3.2)
    r = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, vec=(0, 0, -.1), verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); biseau(objet("cuir", bm, m_cuir("cuir%.2f" % c[0], c)), .05, 4)
    d = .15; Q = [(-l / 2 + .05 + d, h / 2), (-l / 2 + .05 + d, -h / 2 + .36), (-l / 2 + .38, -h / 2 + .05 + d), (l / 2 - .38, -h / 2 + .05 + d), (l / 2 - .05 - d, -h / 2 + .36), (l / 2 - .05 - d, h / 2)]; fil = m_uni("fil", (.62, .47, .24), .8)
    for a, b in zip(Q, Q[1:]):
        a, b = Vector(a), Vector(b); n = max(1, round((b - a).length / .17))
        for i in range(n): p = a.lerp(b, (i + .5) / n); bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=6, radius=1); o = objet("point", bm, fil, True); o.scale = (.055, .02, .02); o.location = (*p, .105); o.rotation_euler.z = math.atan2(b.y - a.y, b.x - a.x)
def jauge(l, h):
    e = .09; plaque([(-l / 2 + .16, -h / 2 + .02), (l / 2 - .16, -h / 2 + .02), (l / 2 - .16, h / 2 - .02), (-l / 2 + .16, h / 2 - .02)], .05, .12, FER(), .03, trous=[[(-l / 2 + .16 + e, -h / 2 + .02 + e), (-l / 2 + .16 + e, h / 2 - .02 - e), (l / 2 - .16 - e, h / 2 - .02 - e), (l / 2 - .16 - e, -h / 2 + .02 + e)]])
    for x in (-1, 1): plaque(courbe([(x * (l / 2 - .3), h * .36), (x * (l / 2 - .02), 0, 1), (x * (l / 2 - .3), -h * .36)][::-x], 6), .06, .16, LAITON(), .03); clou(x * (l / 2 - .22), 0, .24, .055, LAITON())
def ecu(l, c):
    f = lambda k: [(x * k * l, y * k * l) for x, y in courbe([(-.5, .56, 1), (-.25, .52), (0, .57), (.25, .52), (.5, .56, 1), (.5, .1), (.38, -.28), (0, -.68, 1), (-.38, -.28), (-.5, .1)], 8)]
    plaque(f(1.)[::-1], 0, .16, FER() if sum(c) < .3 and c[0] == c[1] else LAITON(), .05); plaque(f(.86)[::-1], .1, .1, m_uni("email%.2f%.2f" % (c[0], c[2]), c, .32), .03); pose_couronne(0, .02 * l, .2, l * .42, OR(), .05)
def sceau(r, c):
    s = sum(c) * 31; P = [((r * (1 + .09 * noise.noise((math.cos(a) * 1.6 + s, math.sin(a) * 1.6, s)) * 2)) * math.cos(a), (r * (1 + .09 * noise.noise((math.cos(a) * 1.6 + s, math.sin(a) * 1.6, s)) * 2)) * math.sin(a)) for a in [i * math.tau / 60 for i in range(60)]]
    m = m_cire("cire%.2f%.2f" % (c[0], c[1]), c); plaque(P, 0, .2, m, .09)
    bm = bmesh.new(); bmesh.ops.create_circle(bm, cap_ends=False, segments=48, radius=r * .72); o = objet("anneau", bm, m); o.location.z = .185; mo = o.modifiers.new("s", "SKIN")
    for v in o.data.skin_vertices[0].data: v.radius = (.05, .05)
    pose_couronne(0, -.02 * r, .16, r * .72, m, .1)
def chaine(h):
    for i in range(5):
        y = -h / 2 + (i + .5) * h / 4 - h / 8 * 0; pl = i % 2 == 0; bpy.ops.mesh.primitive_torus_add(major_radius=.17, minor_radius=.045, major_segments=24, minor_segments=8, location=(0, -h / 2 + i * h / 4, .15)); o = bpy.context.object; o.scale = (.72, 1.28, 1.) if pl else (.18, 1.28, 1.); o.data.materials.append(FER()); o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
def titre(t, taille, police):
    cu = bpy.data.curves.new("t", "FONT"); cu.body = t; cu.font = bpy.data.fonts.load(police); cu.size = taille; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.extrude = .05; cu.bevel_depth = .028; cu.bevel_resolution = 4; cu.materials.append(OR()); o = bpy.data.objects.new("t", cu); o.location.z = .1; bpy.context.scene.collection.objects.link(o)
def pointe():
    plaque([(-.62, .74), (-.62, -.62), (-.27, -.31), (.02, -.86), (.3, -.72), (.03, -.18), (.5, -.16)][::-1], 0, .16, FER(), .05); plaque([(-.53, .52), (-.53, -.38), (-.24, -.12), (.17, -.08)][::-1], .1, .1, LAITON(), .03)
PIECES = {
    "cadre": (11.6, 8.8, lambda: cadre(11.4, 8.6)), "barre": (10., 1.5, lambda: barre(9.8, 1.36)), "bouton": (5., 1.16, lambda: bouton(4.9, 1.06)), "bouton_bas": (5., 1.16, lambda: bouton(4.9, 1.06, True)),
    "onglet_actif": (3.4, 1.4, lambda: onglet(3.3, 1.5, (.33, .035, .02))), "onglet": (3.4, 1.4, lambda: onglet(3.3, 1.5, (.12, .065, .03))), "jauge": (5., .56, lambda: jauge(4.96, .5)),
    "ecu_0": (1.4, 1.6, lambda: ecu(1.18, (.42, .025, .015))), "ecu_1": (1.4, 1.6, lambda: ecu(1.18, (.02, .09, .34))),
    "sceau_rouge": (1.1, 1.1, lambda: sceau(.46, (.38, .012, .01))), "sceau_or": (1.1, 1.1, lambda: sceau(.46, (.55, .27, .035))), "sceau_vert": (1.1, 1.1, lambda: sceau(.46, (.06, .17, .035))), "sceau_brun": (1.1, 1.1, lambda: sceau(.46, (.12, .06, .03))),
    "clou": (.3, .3, lambda: clou(0, 0, .05, .12)), "chaine": (.5, 1.6, lambda: chaine(1.6)), "curseur": (1.4, 1.8, pointe), "couronne": (2., 1.5, lambda: pose_couronne(0, -.05, 0, 1.25, OR(), .14)),
    "titre": (15., 3., lambda: titre("Deux Couronnes", 2.5, "/usr/share/fonts/urw-base35/Z003-MediumItalic.otf"))}
def rendre(nom, l, h, f):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; f(); sc.render.engine = "CYCLES"; sc.cycles.samples = 96; sc.cycles.use_denoising = True; sc.cycles.seed = 3; sc.render.film_transparent = True; sc.render.resolution_x = round(l * 100); sc.render.resolution_y = round(h * 100); sc.view_settings.view_transform = "Standard"; sc.render.threads_mode = "FIXED"; sc.render.threads = 4
    c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); c.data.type = "ORTHO"; c.data.ortho_scale = max(l, h); c.location.z = 20; sc.collection.objects.link(c); sc.camera = c
    s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = 3.1; s.data.angle = .12; s.data.color = (1, .93, .82); s.rotation_euler = (math.radians(-38), math.radians(-34), 0); sc.collection.objects.link(s)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; nt = w.node_tree; b = next(n for n in nt.nodes if n.type == "BACKGROUND"); e = nt.nodes.new("ShaderNodeTexEnvironment"); e.image = bpy.data.images.load(os.path.join(TX, "ciels/soir.hdr")); nt.links.new(e.outputs[0], b.inputs[0]); b.inputs[1].default_value = .75
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.render.filepath = os.path.join(SORTIE, nom + ".png"); bpy.ops.render.render(write_still=True); print("RENDU", nom)
for n, (l, h, f) in PIECES.items():
    if not VEUT or n in VEUT: rendre(n, l, h, f)
