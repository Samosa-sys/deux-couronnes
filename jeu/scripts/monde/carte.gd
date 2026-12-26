class_name Carte extends Node3D
## Vallée générée à partir d'une graine, symétrique par rotation : aucun camp n'est avantagé.
## Les gisements sont mélangés : chacun trouve chez l'autre une partie de ce qu'il cherche.
const DEMI := 116.0
const PAS := 2.0
const N := 117
const CHATEAUX := [Vector2(-70, 0), Vector2(70, 0)]
const RAYON_MUR := 19.0
const BASES := [["bois", -46, 24], ["bois", -34, -25], ["bois", -8, 38], ["bois", 34, 50], ["pierre", -49, -22], ["pierre", -20, 17], ["pierre", 22, -58],
	["fer", -36, 47], ["fer", 47, -4], ["fer", -14, -30], ["or", -50, -52], ["or", -91, 27], ["or", 40, 27]]
## Les deux cercles de pierres, sur l'axe du milieu : aussi loin de l'un que de l'autre.
const CERCLE := Vector2(3, 65)
const ROUTES := [[Vector2(-50, 0), Vector2(-30, 6), Vector2(-12, 5), Vector2(0, 0), Vector2(12, -5), Vector2(30, -6), Vector2(50, 0)],
	[Vector2(-50, 2), Vector2(-40, 24), Vector2(-26, 38), Vector2(0, 50), Vector2(24, 40), Vector2(38, 22), Vector2(50, 3)]]
var h := PackedFloat32Array()
var cercles_anciens: Array[Vector3] = []
var gisements := []                 # {id, type, pos, reserve, noeud}
var cercles := {}                   # case -> [[x, z, r, hauteur]]
var boites := {}                    # id -> {c, u, hx, hz, ami}
var _cases := {}                    # case de 8 m -> [boîtes qui la touchent]
var grilles: Array[AStarGrid2D] = []
var frontieres := ImageTexture.new()
var sources := [[], []]             # par camp : [Vector3(x, z, rayon)]
var alea := RandomNumberGenerator.new()
var _b1 := FastNoiseLite.new(); var _b2 := FastNoiseLite.new(); var _bf := FastNoiseLite.new()
var mat_herbe: ShaderMaterial
var mat_sol: ShaderMaterial

func construire(graine: int, qualite := 1) -> void:
	alea.seed = graine
	for b in [[_b1, .011, 3], [_b2, .055, 2], [_bf, .021, 2]]: b[0].seed = graine + int(b[1] * 1000); b[0].frequency = b[1]; b[0].fractal_octaves = b[2]
	_hauteurs(); _sol(); _placer_gisements(); _pierres_levees(); _murs(); _vegetation(qualite); _grilles(); maj_frontieres()

func _sym(b: FastNoiseLite, x: float, z: float) -> float: return (b.get_noise_2d(x, z) + b.get_noise_2d(-x, -z)) * .8
func _bord(x: float, z: float) -> float: return pow(pow(absf(x) / 106., 4.) + pow(absf(z) / 82., 4.), .25)
func dist_route(p: Vector2) -> float:
	var m := 999.
	for s in [1., -1.]:
		for r in ROUTES:
			for i in r.size() - 1: m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[i] * s, r[i + 1] * s)))
	return m

func _hauteurs() -> void:
	h.resize(N * N)
	for j in N:
		for i in N:
			var x := i * PAS - DEMI; var z := j * PAS - DEMI; var p := Vector2(x, z)
			var y := 5.2 * _sym(_b1, x, z) + .7 * _sym(_b2, x, z); var e := maxf(0., _bord(x, z) - .9)
			y += pow(e * 5., 1.7) * (11. + 9. * _sym(_b1, x * 2.3, z * 2.3)) + minf(e * 8., 1.) * 3. * _sym(_b2, x * 1.6, z * 1.6)
			for c in CHATEAUX: y = lerpf(1.6, y, smoothstep(22., 40., p.distance_to(c)))
			y = lerpf(.6, y, smoothstep(5., 17., p.length()))
			for g in BASES:
				for s in [1., -1.]: var q = Vector2(g[1], g[2]) * s; y = lerpf(.5 * y + 1.6 * _sym(_b1, q.x, q.y), y, smoothstep(2., 9., p.distance_to(q)))
			for s in [1., -1.]: y = lerpf(1. + .15 * y, y, smoothstep(8.5, 20., p.distance_to(CERCLE * s)))
			h[j * N + i] = y - .28 * smoothstep(3.4, 1.2, dist_route(p)) * float(_bord(x, z) < .95)

func hauteur(x: float, z: float) -> float:
	var fx := clampf((x + DEMI) / PAS, 0., N - 1.001); var fz := clampf((z + DEMI) / PAS, 0., N - 1.001); var i := int(fx); var j := int(fz); fx -= i; fz -= j
	var a := h[j * N + i]; var b := h[j * N + i + 1]; var c := h[(j + 1) * N + i]; var d := h[(j + 1) * N + i + 1]
	return a + (b - a) * fx + (d - b) * fz if fx > fz else a + (d - c) * fx + (c - a) * fz
func sol(p: Vector3) -> Vector3: return Vector3(p.x, hauteur(p.x, p.z), p.z)
func normale(x: float, z: float) -> Vector3: return Vector3(hauteur(x - 1, z) - hauteur(x + 1, z), 2., hauteur(x, z - 1) - hauteur(x, z + 1)).normalized()

func _sol() -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var tg := PackedFloat32Array(); var uv := PackedVector2Array()
	for j in N:
		for i in N:
			var x := i * PAS - DEMI; var z := j * PAS - DEMI; var nn := normale(x, z); v.append(Vector3(x, h[j * N + i], z)); n.append(nn); uv.append(Vector2(x, z) / 3.)
			var ch := smoothstep(3.6, 1.6, dist_route(Vector2(x, z))) * float(_bord(x, z) < .97)
			for q in CHATEAUX: ch = maxf(ch, smoothstep(20., 13., Vector2(x, z).distance_to(q)) * .95)
			for s in [1., -1.]: ch = maxf(ch, smoothstep(8., 4.5, Vector2(x, z).distance_to(CERCLE * s)) * .62)
			for g in BASES:
				for s in [1., -1.]: ch = maxf(ch, smoothstep(5.5, 2.2, Vector2(x, z).distance_to(Vector2(g[1], g[2]) * s)) * .8)
			c.append(Color(ch, foret(x, z), 1., smoothstep(.88, .7, nn.y))); var t := Vector3(1, 0, 0).slide(nn).normalized(); tg.append_array([t.x, t.y, t.z, -1.])
			if i < N - 1 and j < N - 1: var k := j * N + i; ix.append_array([k, k + 1, k + N + 1, k, k + N + 1, k + N])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = v; A[Mesh.ARRAY_NORMAL] = n; A[Mesh.ARRAY_COLOR] = c; A[Mesh.ARRAY_INDEX] = ix; A[Mesh.ARRAY_TANGENT] = tg; A[Mesh.ARRAY_TEX_UV] = uv
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	mat_sol = ShaderMaterial.new(); mat_sol.shader = load("res://shaders/terrain.gdshader"); var T := Materiaux.T
	for k in {"herbe": "leafy_grass/couleur", "herbe_n": "leafy_grass/normale", "foret": "brown_mud_leaves_01/couleur", "chemin": "grass_path_2/couleur", "chemin_n": "grass_path_2/normale", "roche": "rock_face_03/couleur", "roche_n": "rock_face_03/normale"}:
		mat_sol.set_shader_parameter(k, load(T + {"herbe": "leafy_grass/couleur", "herbe_n": "leafy_grass/normale", "foret": "brown_mud_leaves_01/couleur", "chemin": "grass_path_2/couleur", "chemin_n": "grass_path_2/normale", "roche": "rock_face_03/couleur", "roche_n": "rock_face_03/normale"}[k] + ".jpg"))
	var nt := NoiseTexture2D.new(); nt.width = 256; nt.height = 256; nt.seamless = true; nt.generate_mipmaps = true; var fb := FastNoiseLite.new(); fb.frequency = .02; fb.fractal_octaves = 4; nt.noise = fb
	mat_sol.set_shader_parameter("macro", nt); mat_sol.set_shader_parameter("frontieres", frontieres); mat_sol.set_shader_parameter("etendue", DEMI * 2.)
	for e in 2: mat_sol.set_shader_parameter("camp%d" % e, Donnees.COUL_EQ_UI[e])
	var mi := MeshInstance3D.new(); mi.name = "Sol"; mi.mesh = me; mi.material_override = mat_sol; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func foret(x: float, z: float) -> float:
	var f := smoothstep(-.02, .3, _sym(_bf, x, z)); return maxf(f, smoothstep(.9, 1.02, _bord(x, z)))

func _placer_gisements() -> void:
	var k := 0
	for g in BASES:
		for s in [1., -1.]:
			var p := sol(Vector3(g[1] * s, 0, g[2] * s)); _gisement(k, g[0], p, float(k) * 2.4); k += 1
	_gisement(k, "or", sol(Vector3.ZERO), .4)

func _pierres_levees() -> void:
	for s in [1., -1.]:
		var p := sol(Vector3(CERCLE.x * s, 0, CERCLE.y * s)); var n := Materiaux.modele("cercle"); n.position = p; n.rotation.y = 0. if s > 0. else PI; add_child(n); cercles_anciens.append(p); ajouter_cercle(p.x, p.z, .85, 1.)
		for i in 9: var a := TAU * i / 9. + .17; ajouter_cercle(p.x + 6.3 * cos(a) * s, p.z - 6.3 * sin(a) * s, .62, 4.)
		for m in n.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 150.

func _gisement(id: int, type: String, p: Vector3, a: float) -> void:
	var n := Materiaux.modele("gisement_" + type); n.position = p - Vector3(0, .12, 0); n.rotation.y = a; if type == "or" and p.length() < 3.: n.scale = Vector3.ONE * 1.3
	add_child(n); gisements.append({"id": id, "type": type, "pos": p, "noeud": n, "riche": p.length() < 3. or absf(p.x) > 85.}); _exploitation(gisements[-1]); ajouter_cercle(p.x, p.z, 1.45 if type != "bois" else 1.6, 1.6)
	for m in n.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 120.

## Choisit d'avance où s'élèvera l'exploitation : à plat, hors des chemins, et au même endroit des deux côtés de la carte.
func _exploitation(g: Dictionary) -> void:
	var p: Vector3 = g.pos; var s := -1. if g.id % 2 == 1 and g.id < 26 else 1.; var mieux := -1e9; var a := 0.
	for k in 24:
		var t := TAU * k / 24.; var q := p + Vector3(cos(t), 0, sin(t)) * 5.3 * s; var v := minf(6., dist_route(Vector2(q.x, q.z))) * 1.2 - absf(hauteur(q.x, q.z) - p.y) * 3. - (20. if _bord(q.x, q.z) > .93 else 0.)
		for x in [Vector3(1.9, 0, 1.4), Vector3(-1.9, 0, 1.4), Vector3(1.9, 0, -1.4), Vector3(-1.9, 0, -1.4)]: v -= absf(hauteur(q.x + x.x, q.z + x.z) - hauteur(q.x, q.z)) * 2.5
		for c in CHATEAUX: v -= maxf(0., 25. - Vector2(q.x, q.z).distance_to(c)) * 2.
		v -= maxf(0., 13. - minf(Vector2(q.x, q.z).distance_to(CERCLE), Vector2(q.x, q.z).distance_to(-CERCLE))) * 2.
		if v > mieux + .01: mieux = v; a = t
	var d := Vector3(cos(a), 0, sin(a)) * s; var w := Vector3(-d.z, 0, d.x); var site := sol(p + d * 5.3)
	var bas := site.y      # posée au point le plus bas : le socle rattrape la pente
	for x in [-1.9, 1.9]: for z in [-1.4, 1.4]: var q: Vector3 = site + w * x + d * z; bas = minf(bas, hauteur(q.x, q.z))
	site.y = bas; g["site"] = site; g["angle"] = atan2(-d.x, -d.z) + PI; g["quai"] = sol(p + d * 2.6 + w * 3.9); g["creneaux"] = []
	var r: float = 2.35 if g.type != "or" or p.length() > 3. else 2.6
	for k in [-1.15, 1.15, PI, -2.1, 2.1]: g.creneaux.append(sol(p + d.rotated(Vector3.UP, k) * r))
	g["nom"] = {"bois": "La coupe", "pierre": "La carrière", "fer": "La mine de fer", "or": "Le filon d'or"}[g.type]

func ajouter_cercle(x: float, z: float, r: float, haut := 3.) -> void:
	var c := [x, z, r, haut]; var k0 := Vector2i(floori((x - r - 1.) / 8.), floori((z - r - 1.) / 8.)); var k1 := Vector2i(floori((x + r + 1.) / 8.), floori((z + r + 1.) / 8.))
	for i in range(k0.x, k1.x + 1):
		for j in range(k0.y, k1.y + 1):
			var k := Vector2i(i, j)
			if not cercles.has(k): cercles[k] = []
			cercles[k].append(c)

func ajouter_boite(id, c: Vector2, ang: float, hx: float, hz: float, ami := -1, haut := 4.5) -> void:
	boites[id] = {"c": c, "u": Vector2(cos(ang), sin(ang)), "hx": hx, "hz": hz, "ami": ami, "haut": haut}; _ranger(boites[id], true); _salir(id)
func retirer_boite(id) -> void:
	if boites.has(id): var b: Dictionary = boites[id]; boites.erase(id); _ranger(b, false); _refaire_autour(b)
## Les boîtes sont rangées par cases : on ne teste que celles d'à côté.
func _ranger(b: Dictionary, ajoute: bool) -> void:
	var r: float = Vector2(b.hx, b.hz).length() + 1.6
	for i in range(floori((b.c.x - r) / 8.), floori((b.c.x + r) / 8.) + 1):
		for j in range(floori((b.c.y - r) / 8.), floori((b.c.y + r) / 8.) + 1):
			var k := Vector2i(i, j)
			if ajoute:
				if not _cases.has(k): _cases[k] = []
				_cases[k].append(b)
			elif _cases.has(k): _cases[k].erase(b)

func _murs() -> void:
	for e in 2:
		var c: Vector2 = CHATEAUX[e]; var sg := 1. if e == 0 else -1.; var S := []
		for k in 8: var a := PI / 8. + k * PI / 4.; S.append(Vector2(cos(a), sin(a)) * RAYON_MUR)
		for k in 8:
			var p0: Vector2 = S[k - 1]; var p1: Vector2 = S[k]; var m := (p0 + p1) / 2.; var L := p0.distance_to(p1); ajouter_cercle(c.x + p1.x * sg, c.y + p1.y * sg, 2.7, 9.)
			if k == 0:
				for s in [-1., 1.]: ajouter_boite("mur_%d_p%d" % [e, s], c + Vector2(m.x, s * (L / 4. + 1.15 + .35)) * sg, PI / 2., L / 4. - .8, 1.35)
			else: ajouter_boite("mur_%d_%d" % [e, k], c + m * sg, (p1 - p0).angle(), L / 2., 1.2)
		ajouter_boite("porte_%d" % e, c + Vector2(RAYON_MUR * cos(PI / 8.), 0) * sg, PI / 2., 2.6, .55, e)
		ajouter_boite("donjon_%d" % e, c + Vector2(-6, 0) * sg, 0., 5.5, 5., -1, 14.); ajouter_boite("caserne_%d" % e, c + Vector2(2.5, -10) * sg, 0., 4.2, 2.7, -1, 4.); ajouter_boite("forge_%d" % e, c + Vector2(2.8, 10) * sg, 0., 4., 2.7, -1, 4.); ajouter_cercle(c.x - 9.2 * sg, c.y + 10. * sg, 2.7, 9.)

## Repousse un corps rond hors des obstacles ; "eq" traverse ses propres portes.
func pousser(p: Vector3, r: float, eq := -1) -> Vector3:
	var q := Vector2(p.x, p.z)
	for c in cercles.get(Vector2i(floori(q.x / 8.), floori(q.y / 8.)), []):
		var d := q - Vector2(c[0], c[1]); var m: float = c[2] + r; var l := d.length()
		if l < m and l > .001 and p.y < hauteur(c[0], c[1]) + c[3]: q += d / l * (m - l)
	for b in _cases.get(Vector2i(floori(q.x / 8.), floori(q.y / 8.)), []):
		if b.ami >= 0 and (b.ami == eq or eq == 2): continue
		var d: Vector2 = q - b.c
		if d.length_squared() > 140.: continue
		var u: Vector2 = b.u; var w := Vector2(-u.y, u.x); var a := d.dot(u); var o := d.dot(w); var px: float = b.hx + r - absf(a); var pz: float = b.hz + r - absf(o)
		if px > 0. and pz > 0. and p.y < hauteur(b.c.x, b.c.y) + b.haut: q += u * px * signf(a) if px < pz else w * pz * signf(o)
	var e := _bord(q.x, q.y); if e > .985: q *= .985 / e
	return Vector3(q.x, p.y, q.y)

## Vrai si un point est dans un mur (caméra, projectiles).
func dans_mur(p: Vector3, marge := 0.) -> bool:
	if p.y < hauteur(p.x, p.z) + marge: return true
	for b in _cases.get(Vector2i(floori(p.x / 8.), floori(p.z / 8.)), []):
		var d: Vector2 = Vector2(p.x, p.z) - b.c
		if d.length_squared() < 140. and p.y < hauteur(b.c.x, b.c.y) + b.haut and absf(d.dot(b.u)) < b.hx + marge and absf(d.dot(Vector2(-b.u.y, b.u.x))) < b.hz + marge: return true
	for c in cercles.get(Vector2i(floori(p.x / 8.), floori(p.z / 8.)), []):
		if c[2] > 2. and p.y < hauteur(c[0], c[1]) + c[3] and Vector2(p.x - c[0], p.z - c[1]).length() < c[2] + marge: return true
	return false

func libre(p: Vector3, r: float) -> bool: var q := pousser(p, r, -1); return Vector2(q.x - p.x, q.z - p.z).length() < .05

# --- Chemins ---------------------------------------------------------------
func _cell(p: Vector3) -> Vector2i: return Vector2i(clampi(roundi(p.x / 2.), -56, 56), clampi(roundi(p.z / 2.), -56, 56))
func _bloque(q: Vector2, eq: int) -> bool:
	if _bord(q.x, q.y) > .97: return true
	for c in cercles.get(Vector2i(floori(q.x / 8.), floori(q.y / 8.)), []):
		if c[2] > .9 and q.distance_to(Vector2(c[0], c[1])) < c[2] + .55: return true
	for b in _cases.get(Vector2i(floori(q.x / 8.), floori(q.y / 8.)), []):
		var d: Vector2 = q - b.c
		if (b.ami < 0 or (b.ami != eq and eq != 2)) and d.length_squared() < 160. and absf(d.dot(b.u)) < b.hx + .6 and absf(d.dot(Vector2(-b.u.y, b.u.x))) < b.hz + .7: return true
	return false
## Une grille par camp, et une troisième pour les espions et la caravane, qui passent toutes les portes.
func _grilles() -> void:
	for e in 3:
		var g := AStarGrid2D.new(); g.region = Rect2i(-57, -57, 115, 115); g.cell_size = Vector2(2, 2); g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; g.update(); grilles.append(g)
		for i in range(-57, 58):
			for j in range(-57, 58):
				if _bloque(Vector2(i, j) * 2., e): g.set_point_solid(Vector2i(i, j))
func _refaire_autour(b: Dictionary) -> void:
	if grilles.is_empty(): return
	var r: int = ceili((maxf(b.hx, b.hz) + 2.) / 2.); var c := Vector2i(roundi(b.c.x / 2.), roundi(b.c.y / 2.))
	for e in 3:
		for i in range(c.x - r, c.x + r + 1):
			for j in range(c.y - r, c.y + r + 1):
				if grilles[e].is_in_boundsv(Vector2i(i, j)): grilles[e].set_point_solid(Vector2i(i, j), _bloque(Vector2(i, j) * 2., e))
func _salir(id) -> void: _refaire_autour(boites[id])
func chemin(de: Vector3, a: Vector3, eq: int) -> PackedVector2Array:
	var g := grilles[eq]; var c0 := _cell(de); var c1 := _cell(a)
	for c in [0, 1]:
		var k: Vector2i = c0 if c == 0 else c1
		if g.is_point_solid(k):
			var mieux := k; var dm := 1e9; var ref := de if c == 0 else a
			for i in range(-3, 4):
				for j in range(-3, 4):
					var q := k + Vector2i(i, j)
					if g.is_in_boundsv(q) and not g.is_point_solid(q): var d := Vector2(q * 2).distance_to(Vector2(ref.x, ref.z)); if d < dm: dm = d; mieux = q
			if c == 0: c0 = mieux
			else: c1 = mieux
	return g.get_point_path(c0, c1, true)

# --- Frontières ------------------------------------------------------------
func influence(e: int, x: float, z: float) -> float:
	var m := 0.
	for s in sources[e]: m = maxf(m, 1. - Vector2(x - s.x, z - s.y).length() / (2. * s.z))
	return m
func camp_en(p: Vector3) -> int:
	var a := influence(0, p.x, p.z); var b := influence(1, p.x, p.z)
	if maxf(a, b) < .5: return -1
	return 0 if a >= b else 1
func maj_frontieres() -> void:
	var n := 160; var im := Image.create(n, n, false, Image.FORMAT_RGH)
	if sources[0].size() + sources[1].size() > 0:
		for j in n:
			for i in n:
				var x := (i + .5) / n * DEMI * 2. - DEMI; var z := (j + .5) / n * DEMI * 2. - DEMI; var a := influence(0, x, z); var b := influence(1, x, z)
				if a > .3 or b > .3: im.set_pixel(i, j, Color(minf(a, .5 + (a - b)), minf(b, .5 + (b - a)), 0))
	if frontieres.get_width() == n: frontieres.update(im)
	else: frontieres.set_image(im)

# --- Végétation ------------------------------------------------------------
func _multi(me: Mesh, tr: Array, mats: Array, fin: float, debut := 0., ombre := true, custom := []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = not custom.is_empty(); mm.mesh = me; mm.instance_count = tr.size(); var c := Vector3.ZERO
	for t in tr: c += t.origin
	c /= maxf(1., tr.size())
	for i in tr.size():
		mm.set_instance_transform(i, Transform3D(tr[i].basis, tr[i].origin - c)); if not custom.is_empty(): mm.set_instance_custom_data(i, custom[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = c; n.visibility_range_end = fin; n.visibility_range_begin = debut; n.visibility_range_end_margin = 4.; n.visibility_range_begin_margin = 4.; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mats.size() == 1: n.material_override = mats[0]
	add_child(n); return n

static func croix(l: float, ht: float, n := 2, bas := 0.) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in n:
		var a := PI * k / n; var d := Vector3(cos(a), 0, sin(a)) * l / 2.; var q := [[-d + Vector3(0, bas, 0), Vector2(0, 1)], [d + Vector3(0, bas, 0), Vector2(1, 1)], [d + Vector3(0, ht + bas, 0), Vector2(1, 0)], [-d + Vector3(0, ht + bas, 0), Vector2(0, 0)]]
		for i in [0, 1, 2, 0, 2, 3]: st.set_uv(q[i][1]); st.set_normal(Vector3(0, .8, 0) + Vector3(-d.z, 0, d.x).normalized() * .4); st.add_vertex(q[i][0])
	return st.commit()

func _vegetation(qualite: int) -> void:
	var arbres := {}; var essais := 0; var places := 0
	while places < 330 and essais < 6000:
		essais += 1; var x := alea.randf_range(-DEMI + 2., DEMI - 2.); var z := alea.randf_range(-DEMI + 2., 0.); var p := Vector2(x, z); var f := foret(x, z)
		if f < alea.randf_range(.35, .9) or dist_route(p) < 5.5 or normale(x, z).y < .74: continue
		var ok := true
		for c in CHATEAUX: ok = ok and p.distance_to(c) > 28.
		for g in gisements: ok = ok and p.distance_to(Vector2(g.pos.x, g.pos.z)) > 5. and p.distance_to(Vector2(g.site.x, g.site.z)) > 4.6 and p.distance_to(Vector2(g.quai.x, g.quai.z)) > 3.2
		for c in cercles_anciens: ok = ok and p.distance_to(Vector2(c.x, c.z)) > 11.
		if not ok or cercles.get(Vector2i(floori(x / 8.), floori(z / 8.)), []).any(func(c): return Vector2(c[0], c[1]).distance_to(p) < 2.6): continue
		places += 1; var gd := alea.randf() < .6; var ech := alea.randf_range(.78, 1.3); var rot := alea.randf() * TAU
		for s in [1., -1.]:
			var o := Vector3(x * s, hauteur(x * s, z * s) - .1, z * s); var k := [Vector2i(floori(o.x / 34.), floori(o.z / 34.)), gd]
			if not arbres.has(k): arbres[k] = []
			arbres[k].append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(ech, ech * alea.randf_range(.92, 1.12), ech)), o)); ajouter_cercle(o.x, o.z, .42 * ech, 9.)
	var near := {true: _maillage("sapin_a"), false: _maillage("sapin_b")}; var far := {true: croix(12.5 * .62 * 1.04, 13.7, 3, -.4), false: croix(8.5 * .62 * 1.13, 9.7, 3, -.4)}; var fm := {true: Materiaux.feuillage("sapin_a_loin.png", 1.), false: Materiaux.feuillage("sapin_b_loin.png", 1.)}
	var lim: float = [34., 48., 70.][qualite]
	for k in arbres: _multi(near[k[1]], arbres[k], [], lim); _multi(far[k[1]], arbres[k], [fm[k[1]]], 400., lim, false)
	var roches: Node3D = load("res://assets/modeles/rochers.glb").instantiate(); var types := []
	for m in roches.find_children("*", "MeshInstance3D", true, false): types.append(m.mesh)
	var tas := {}
	for i in 46:
		var x := alea.randf_range(-100., 100.); var z := alea.randf_range(-78., 0.); var p := Vector2(x, z)
		if dist_route(p) < 5. or p.distance_to(CHATEAUX[0]) < 30. or p.distance_to(CHATEAUX[1]) < 30. or gisements.any(func(g): return p.distance_to(Vector2(g.pos.x, g.pos.z)) < 7. or p.distance_to(Vector2(g.site.x, g.site.z)) < 6.) or cercles_anciens.any(func(c): return p.distance_to(Vector2(c.x, c.z)) < 11.): continue
		var t := alea.randi() % types.size(); var ech := alea.randf_range(.45, 1.25); var rot := alea.randf() * TAU
		for s in [1., -1.]:
			if not tas.has(t): tas[t] = []
			tas[t].append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * ech), Vector3(x * s, hauteur(x * s, z * s) - .05, z * s))); ajouter_cercle(x * s, z * s, 1.15 * ech, 1. * ech)
	for t in tas: _multi(types[t], tas[t], [], 150.)
	roches.queue_free()
	var foug: Node3D = load("res://assets/modeles/fougere.glb").instantiate(); var fmesh := []; for m in foug.find_children("*", "MeshInstance3D", true, false): fmesh.append(m.mesh)
	mat_herbe = ShaderMaterial.new(); mat_herbe.shader = load("res://shaders/herbe.gdshader"); mat_herbe.set_shader_parameter("tex", load(Materiaux.T + "vegetation/herbe.png")); var port: float = [28., 42., 58.][qualite]; mat_herbe.set_shader_parameter("portee", port)
	var touffe := croix(.86, .5, 2, -.03); var dens: int = [230, 460, 640][qualite]; var t := 14.
	for ci in range(-8, 8):
		for cj in range(-7, 7):
			var tr := []; var cu := []; var fo := [[], []]
			for k in dens:
				var x := (ci + alea.randf()) * t; var z := (cj + alea.randf()) * t
				if _bord(x, z) > 1.02: continue
				var p := Vector2(x, z); var f := foret(x, z); var dr := dist_route(p)
				if dr < alea.randf_range(1.9, 3.6) or p.distance_to(CHATEAUX[0]) < 21.5 or p.distance_to(CHATEAUX[1]) < 21.5 or minf(p.distance_to(CERCLE), p.distance_to(-CERCLE)) < alea.randf_range(4., 7.): continue
				if f > .5 and alea.randf() < .62:
					if alea.randf() < .06: fo[alea.randi() % 2].append(Transform3D(Basis(Vector3.UP, alea.randf() * TAU).scaled(Vector3.ONE * alea.randf_range(.8, 1.6)), Vector3(x, hauteur(x, z) - .02, z)))
					continue
				if normale(x, z).y < .8: continue
				var ech := alea.randf_range(.65, 1.2) * (1. + .45 * _b2.get_noise_2d(x * 2., z * 2.)); tr.append(Transform3D(Basis(Quaternion(Vector3.UP, normale(x, z))) * Basis(Vector3.UP, alea.randf() * TAU).scaled(Vector3(ech * 1.1, ech, ech * 1.1)), Vector3(x, hauteur(x, z) - .03, z)))
				var g := _b1.get_noise_2d(x * 3., z * 3.) * .5 + .5; cu.append(Color(lerpf(.72, 1.12, g), lerpf(1.02, 1.12, g), lerpf(.48, .56, g)) * alea.randf_range(.85, 1.15))
			if tr.size() > 0: _multi(touffe, tr, [mat_herbe], port + 10., 0., false, cu)
			for k in 2: if fo[k].size() > 0: _multi(fmesh[k], fo[k], [], 46., 0., false)
	foug.queue_free()

func _maillage(nom: String) -> Mesh:
	var s: Node3D = load("res://assets/modeles/%s.glb" % nom).instantiate(); var m: Mesh = Materiaux.premier_maillage(s).mesh.duplicate()
	for i in m.get_surface_count(): m.surface_set_material(i, Materiaux.de(m.surface_get_material(i).resource_name))
	s.queue_free(); return m
