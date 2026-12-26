"""Sapins légers (cartes de branches rendues depuis un sapin scanné), herbe, fougères, rochers."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *
TEX = RACINE + "/jeu/assets/textures/vegetation"; os.makedirs(TEX, exist_ok=True)
def importer(n):
    a = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{BRUT}/{n}/{n}.gltf"); return [o for o in bpy.data.objects if o not in a and o.type == 'MESH']
def photo(fichier, cx, cz, larg, haut, px, py, ech=48):
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = ech; s.cycles.use_denoising = False; s.render.film_transparent = True; s.render.resolution_x, s.render.resolution_y = px, py; s.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND').inputs[0].default_value = (1, 1, 1, 1); next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND').inputs[1].default_value = 1.25
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = max(larg, haut); c.clip_end = 100; o = bpy.data.objects.new('c', c); s.collection.objects.link(o); o.location = (cx, -30, cz); o.rotation_euler = (math.pi / 2, 0, 0); s.camera = o
    s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; s.render.filepath = f"{TEX}/{fichier}.png"; bpy.ops.render.render(write_still=True)
def branche():
    vider(); obs = importer('fir_sapling')
    for o in obs:
        if o.name != 'fir_sapling_a': bpy.data.objects.remove(o)
        else:
            o.scale = (1.15, .25, 1)
            for a, k in ((2.1, 1.05), (4.4, .93)): c = bpy.data.objects.new('c', o.data); bpy.context.scene.collection.objects.link(c); c.data = o.data.copy(); c.data.transform(Matrix.Rotation(a, 4, 'Z')); c.scale = (1.1 * k, .25, k); c.location.y = .2 * k
    photo('branche', 0, .65, .9, 1.32, 350, 512)
def herbe():
    vider(); obs = {o.name[-1]: o for o in importer('grass_medium_02')}; r = random.Random(3)
    for i in range(46):
        k = r.choice('bcdeee'); o = obs[k]; n = bpy.data.objects.new('t', o.data); bpy.context.scene.collection.objects.link(n); s = r.uniform(.95, 1.5); n.scale = (s, s, s * r.uniform(1., 1.4)); mx = sum((Vector(c).x for c in o.bound_box)) / 8; n.rotation_euler.z = r.uniform(-.5, .5); n.location = (r.uniform(-.43, .43) - mx * s, 0, -.02)
    for o in obs.values(): bpy.data.objects.remove(o)
    photo('herbe', 0, .29, 1.16, .58, 512, 256)
def fougere():
    vider(); out = []
    for o in importer('fern_02'):
        if o.name[-1] in 'bd':
            m = o.modifiers.new('d', 'DECIMATE'); m.ratio = .32 if o.name[-1] == 'b' else .6; o.name = 'fougere_' + o.name[-1]; c = [sum(Vector(p)[i] for p in o.bound_box) / 8 for i in (0, 1)]; o.data.transform(Matrix.Translation((-c[0], -c[1], 0))); out.append(o)
    reduire(512); exporter(out, 'fougere')
def reduire(t):
    for i in bpy.data.images:
        if i.size[0] > t: i.scale(t, t)
def sapin(nom, H, R, etages, par, graine):
    vider(); r = random.Random(graine); f = Forme(nom); f.tour((0, 0, -.6), H * .021, .03, H + .1, 'ecorce', 8, .9, 2.2); nor = []; N0 = len(f.f)
    for e in range(etages):
        t = e / (etages - 1); z = H * (.13 + .83 * t ** .92); L = R * (1 - t) ** .82 * r.uniform(.9, 1.08) + .32; n = max(4, round(par * (1 - .4 * t))); a0 = r.random() * 6.28
        for k in range(n):
            a = a0 + 6.283 * k / n + r.uniform(-.2, .2); l = L * r.uniform(.8, 1.12); w = l * .52 + .14; d = Vector((math.cos(a), math.sin(a), 0)); s = Vector((-d.y, d.x, 0)); mont = .30 * t + .06; chute = .20 + .28 * (1 - t); roul = r.uniform(-.35, .35); sv = s * math.cos(roul) + Vector((0, 0, math.sin(roul)))
            p = [Vector((0, 0, z)), Vector((0, 0, z)) + d * l * .5 + Vector((0, 0, l * (mont * .6 - chute * .16))), Vector((0, 0, z)) + d * l + Vector((0, 0, l * (mont * .5 - chute * .75)))]; W = [w * .95, w * 1.05, w * .8]
            for j in range(2): f.face([p[j] - sv * W[j], p[j] + sv * W[j], p[j + 1] + sv * W[j + 1], p[j + 1] - sv * W[j + 1]], [(0, j / 2), (1, j / 2), (1, (j + 1) / 2), (0, (j + 1) / 2)], 'branche', True)
    for k in range(3): a = k * math.pi / 3; s = Vector((math.cos(a), math.sin(a), 0)) * .55; b = Vector((0, 0, H - 1.1)); u = Vector((0, 0, 1.9)); f.face([b - s, b + s, b + s + u, b - s + u], [(0, 0), (1, 0), (1, 1), (0, 1)], 'branche', True)
    o = f.objet(False); me = o.data; ns = []
    for p in me.polygons:
        for li in p.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co; ns.append((p.normal if p.material_index == f.mats.index('ecorce') else (Vector((v.x, v.y, 0)) * .9 + Vector((0, 0, .55 + .25 * v.length / H))).normalized()) if v.xy.length > .001 or p.material_index == 0 else Vector((0, 0, 1)))
    a = me.color_attributes.new("Col", 'BYTE_COLOR', 'CORNER'); me.color_attributes.active_color = a
    for p in me.polygons:
        for li in p.loop_indices: v = me.vertices[me.loops[li].vertex_index].co; q = min(1, v.xy.length / (R * (1 - v.z / H * .8) * .75 + .01)); c = .38 + .62 * q if p.material_index else .75; a.data[li].color = (c, c, c, 1)
    me.normals_split_custom_set(ns); exporter([o], nom)
    br = bpy.data.images.load(f"{TEX}/branche.png"); ec = bpy.data.images.load(RACINE + "/jeu/assets/textures/pine_bark/couleur.jpg")   # photo pour l'arbre lointain
    for m, im in (('branche', br), ('ecorce', ec)):
        m = bpy.data.materials[m]; m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes.new; L = nt.links.new; t = N('ShaderNodeTexImage'); t.image = im; e = N('ShaderNodeEmission'); tr = N('ShaderNodeBsdfTransparent'); mx = N('ShaderNodeMixShader'); sor = N('ShaderNodeOutputMaterial'); vc = N('ShaderNodeVertexColor'); vc.layer_name = 'Col'; mu = N('ShaderNodeMixRGB'); mu.blend_type = 'MULTIPLY'; mu.inputs[0].default_value = 1; L(t.outputs[0], mu.inputs[1]); L(vc.outputs[0], mu.inputs[2]); L(mu.outputs[0], e.inputs[0]); L(tr.outputs[0], mx.inputs[1]); L(e.outputs[0], mx.inputs[2]); L(mx.outputs[0], sor.inputs[0])
        if im == br: L(t.outputs[1], mx.inputs[0])
        else: mx.inputs[0].default_value = 1
    bpy.context.scene.cycles.transparent_max_bounces = 64; photo(nom + '_loin', 0, H / 2 + .2, H * .62, H + 1.2, 320, 512, 32)
def rochers():
    vider(); out = []
    for o in importer('rock_moss_set_01'):
        i = int(o.name[-1]); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = 620 / len(o.data.polygons); mn = [min(Vector(p)[k] for p in o.bound_box) for k in range(3)]; mx = [max(Vector(p)[k] for p in o.bound_box) for k in range(3)]; o.data.transform(Matrix.Translation((-(mn[0] + mx[0]) / 2, -(mn[1] + mx[1]) / 2, 0))); o.name = f'rocher_{i}'; out.append(o)
    exporter(out, 'rochers')
if __name__ == "__main__":
    for n in args(): {'branche': branche, 'herbe': herbe, 'fougere': fougere, 'rochers': rochers, 'sapin_a': lambda: sapin('sapin_a', 12.5, 3.3, 19, 8, 1), 'sapin_b': lambda: sapin('sapin_b', 8.5, 2.7, 15, 8, 5)}[n]()
