"""Outils partagés : primitives texturées en mètres, ombres de contact dans les sommets, export."""
import bpy, bmesh, math, os, random, sys
from mathutils import Vector, Matrix
RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SORTIE = os.path.join(RACINE, "jeu/assets/modeles"); BRUT = os.path.join(RACINE, "blender/polyhaven")
def vider(): bpy.ops.wm.read_factory_settings(use_empty=True)
class Forme:
    """Accumule des faces (en mètres) avec UV et matière, puis crée un seul objet."""
    def __init__(s, nom): s.nom = nom; s.v = []; s.f = []; s.uv = []; s.m = []; s.liss = []; s.mats = []; s.rng = random.Random(nom)
    def mat(s, n):
        if n not in s.mats: s.mats.append(n)
        return s.mats.index(n)
    def face(s, pts, uvs, mat, lisse=False):
        i = len(s.v); s.v += [tuple(p) for p in pts]; s.f.append(tuple(range(i, i + len(pts)))); s.uv.append([tuple(u) for u in uvs]); s.m.append(s.mat(mat)); s.liss.append(lisse)
    def nappe(s, o, a, b, mat, ech=2.0, seg=1.6, du=0., dv=0.):
        """Rectangle o + a*u + b*v découpé en carreaux (utile pour les ombres de contact)."""
        o, a, b = Vector(o), Vector(a), Vector(b); la, lb = a.length, b.length; na, nb = max(1, round(la / seg)), max(1, round(lb / seg))
        for i in range(na):
            for j in range(nb):
                u0, u1, v0, v1 = i / na, (i + 1) / na, j / nb, (j + 1) / nb
                s.face([o + a * u0 + b * v0, o + a * u1 + b * v0, o + a * u1 + b * v1, o + a * u0 + b * v1], [((u * la + du) / ech, (v * lb + dv) / ech) for u, v in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))], mat)
    def boite(s, c, t, mat, rot=0., ech=2.0, seg=1.6, dessous=False, dessus=None, incl=None):
        """Boîte centrée en x,y et posée sur z=c.z ; t = (long, large, haut)."""
        M = Matrix.Translation(c) @ Matrix.Rotation(rot, 4, 'Z')
        if incl: M = M @ Matrix.Rotation(incl[0], 4, incl[1])
        x, y, h = t[0] / 2, t[1] / 2, t[2]; P = lambda *p: M @ Vector(p); D = lambda *p: M.to_3x3() @ Vector(p); d = s.rng.random() * 3
        s.nappe(P(-x, -y, 0), D(2 * x, 0, 0), D(0, 0, h), mat, ech, seg, d, c[2]); s.nappe(P(x, y, 0), D(-2 * x, 0, 0), D(0, 0, h), mat, ech, seg, d, c[2])
        s.nappe(P(x, -y, 0), D(0, 2 * y, 0), D(0, 0, h), mat, ech, seg, d + 1, c[2]); s.nappe(P(-x, y, 0), D(0, -2 * y, 0), D(0, 0, h), mat, ech, seg, d + 1, c[2])
        s.nappe(P(-x, -y, h), D(2 * x, 0, 0), D(0, 2 * y, 0), dessus or mat, ech, seg)
        if dessous: s.nappe(P(-x, y, 0), D(2 * x, 0, 0), D(0, -2 * y, 0), mat, ech, seg)
    def tour(s, c, r0, r1, h, mat, n=14, ech=2.0, seg=1.6, haut=None, lisse=True, axe=None, bas=False):
        """Cylindre ou cône ; axe = matrice 3x3 facultative pour l'orienter."""
        c = Vector(c); R = axe or Matrix.Identity(3); k = max(1, round(h / seg)) if r1 > 1e-4 else max(1, round(h / (seg * 1.5))); tr = max(1, round(2 * math.pi * max(r0, r1) / ech)); L = math.hypot(h, r0 - r1)
        A = [2 * math.pi * i / n for i in range(n + 1)]; Q = lambda a, t: c + R @ Vector(((r0 + (r1 - r0) * t) * math.cos(a), (r0 + (r1 - r0) * t) * math.sin(a), h * t))
        for j in range(k):
            t0, t1 = j / k, (j + 1) / k
            for i in range(n):
                u0, u1 = tr * i / n, tr * (i + 1) / n
                if r1 < 1e-4 and j == k - 1: s.face([Q(A[i], t0), Q(A[i + 1], t0), Q(A[i], 1)], [(u0, t0 * L / ech), (u1, t0 * L / ech), ((u0 + u1) / 2, L / ech)], mat, lisse)
                else: s.face([Q(A[i], t0), Q(A[i + 1], t0), Q(A[i + 1], t1), Q(A[i], t1)], [(u0, (t0 * L + c.z) / ech), (u1, (t0 * L + c.z) / ech), (u1, (t1 * L + c.z) / ech), (u0, (t1 * L + c.z) / ech)], mat, lisse)
        if haut and r1 > 1e-4: s.face([Q(a, 1) for a in A[:-1]], [(r1 * math.cos(a) / ech, r1 * math.sin(a) / ech) for a in A[:-1]], haut)
        if bas: s.face([Q(a, 0) for a in A[:-1]][::-1], [(r0 * math.cos(a) / ech, r0 * math.sin(a) / ech) for a in A[:-1]], haut or mat)
    def poutre(s, a, b, e, mat, ech=1.5):
        a, b = Vector(a), Vector(b); d = b - a; q = d.to_track_quat('Z', 'Y').to_matrix(); x, y = q @ Vector((e / 2, 0, 0)), q @ Vector((0, e / 2, 0))
        for p, w in ((-x - y, 2 * x), (x - y, 2 * y), (x + y, -2 * x), (-x + y, -2 * y)): s.nappe(a + p, w, d, mat, ech, 2.5)
        for o, z in ((a, -1), (b, 1)): s.face([o - x - y, o + x - y, o + x + y, o - x + y][::z], [(0, 0), (.1, 0), (.1, .1), (0, .1)], mat)
    def objet(s, soude=True):
        me = bpy.data.meshes.new(s.nom); me.from_pydata(s.v, [], s.f); l = me.uv_layers.new(name="UVMap"); k = 0
        for uvs in s.uv:
            for u in uvs: l.data[k].uv = u; k += 1
        for n in s.mats: me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
        me.polygons.foreach_set("material_index", s.m); me.polygons.foreach_set("use_smooth", s.liss)
        if soude: bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0008); bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new(s.nom, me); bpy.context.scene.collection.objects.link(o); return o
def ombres(objs, sol=True, dist=5., ech=24, plancher=.28):
    """Calcule l'occlusion ambiante et la range dans les couleurs de sommets."""
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = ech; sc.cycles.use_denoising = False
    w = bpy.data.worlds.new("w"); sc.world = w; w.light_settings.distance = dist
    if sol: bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0)); s = bpy.context.object
    for o in objs:
        for m in o.data.materials:
            m.use_nodes = True
        a = o.data.color_attributes.new("Col", 'BYTE_COLOR', 'CORNER'); o.data.color_attributes.active_color = a
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.object.bake(type='AO', target='VERTEX_COLORS')
        for d in a.data: v = plancher + (1 - plancher) * min(1., d.color[0] * 1.08); d.color = (v, v, v, 1)
    if sol: bpy.data.objects.remove(s)
def exporter(objs, nom, **k):
    os.makedirs(SORTIE, exist_ok=True); bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    a = dict(filepath=f"{SORTIE}/{nom}.glb", export_format='GLB', use_selection=True, export_apply=True, export_vertex_color='ACTIVE', export_yup=True, export_image_format='JPEG', export_jpeg_quality=88, export_animations=False); a.update(k)
    prop = bpy.ops.export_scene.gltf.get_rna_type().properties.keys(); bpy.ops.export_scene.gltf(**{c: v for c, v in a.items() if c in prop})
    print("EXPORT", nom, sum(len(p.vertices) - 2 for o in objs if o.type == 'MESH' for p in o.data.polygons), "triangles")
def args(): return sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
