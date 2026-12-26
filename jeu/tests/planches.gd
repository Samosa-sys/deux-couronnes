extends Node
## Met en scène les cases de la bande dessinée dans la vallée du jeu et les photographie en passes (couleur, lumière, relief, distance).
## outils/planches.py en tire des gravures coloriées, plan par plan. À lancer avec --rendering-method forward_plus.
## Usage : godot --rendering-method forward_plus res://tests/planches.tscn -- sortie=/dossier [case1,case2]
const T := Vector2i(1600, 900)
const RELIEF := """shader_type spatial; render_mode unshaded, depth_test_disabled, fog_disabled, cull_disabled, shadows_disabled;
uniform sampler2D d : hint_depth_texture, filter_nearest;
void vertex() { POSITION = vec4(VERTEX.xy, 1., 1.); }
void fragment() { float z = texture(d, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., z, 1.); float l = -v.z / v.w; if (z <= 0. || l > 2000.) l = 2000.; ALBEDO = vec3(floor(l), fract(l), 0.); }"""
var pl := Plateau.new(); var v := SubViewport.new(); var c := Camera3D.new(); var q := MeshInstance3D.new(); var e := Environment.new(); var sortie := "/tmp/cases"; var O := Vector3.ZERO; var K := Vector3.ZERO
func _ready() -> void:
	Donnees.set_meta("sans_souris", true); var veut := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sortie="): sortie = a.trim_prefix("sortie=")
		else: veut = Array(a.split(","))
	DirAccess.make_dir_recursive_absolute(sortie); Donnees.reglages.qualite = 1; add_child(pl); pl.ouvrir(); pl.set_process(false); K = pl.carte.cercles_anciens[0]; var noir := Image.create(4, 4, false, Image.FORMAT_RGB8); pl.carte.mat_sol.set_shader_parameter("frontieres", ImageTexture.create_from_image(noir))      # aucune frontière à cette époque
	for m in pl.carte.find_children("*", "MultiMeshInstance3D", true, false): if m.material_override == pl.carte.mat_herbe or (m.multimesh and m.multimesh.mesh and m.multimesh.mesh.get_surface_count() > 0 and m.multimesh.mesh.surface_get_material(0) == pl.carte.mat_herbe): m.visible = false
	v.size = T; v.use_hdr_2d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.positional_shadow_atlas_size = 2048; add_child(v); v.add_child(c); c.environment = e
	var s: Environment = pl.partie.ciel.env; e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e.set_meta("s", s)
	var m := QuadMesh.new(); m.size = Vector2(2, 2); var sm := ShaderMaterial.new(); sm.shader = Shader.new(); sm.shader.code = RELIEF; m.material = sm; q.mesh = m; q.custom_aabb = AABB(Vector3.ONE * -9999., Vector3.ONE * 19999.); q.layers = 1 << 19; q.visible = false; add_child(q)
	for n in ["vallee", "partage", "serment", "veillee", "vol", "accusation", "brisee", "enclume", "rouge", "bleu", "murs", "voleur"]:
		if veut.is_empty() or n in veut: await _case(n)
	get_tree().quit()
func _case(n: String) -> void:
	pl.ranger(); for x in pl.partie.chateaux: x.visible = false
	for x in pl.partie.domaine.decors.values(): x.visible = false
	var d: Dictionary = call("_" + n); pl.heure(d.get("heure", .2)); for x in pl.acteurs: x.set_process(false); x.figer()
	var s: Environment = e.get_meta("s"); e.ambient_light_color = s.ambient_light_color; e.ambient_light_energy = s.ambient_light_energy
	c.look_at_from_position(d.cam[0], d.cam[1], Vector3.UP); c.fov = d.cam[2]; var infos := {"taille": [T.x, T.y], "fov": d.cam[2], "pos": _v(c.position), "x": _v(c.basis.x), "y": _v(c.basis.y), "z": _v(c.basis.z), "couches": []}
	for k in 12: await get_tree().process_frame
	for l in d.couches:
		c.near = l.get("pres", .1); c.far = l.get("loin", 900.); var b := {"nom": l.nom, "images": l.get("images", 1), "loin": l.get("loin", 0.), "pres": l.get("pres", 0.)}; infos.couches.append(b)
		for i in b.images:
			if i > 0: for x in pl.acteurs: for r in 2: x._process(l.get("pas", .1) / 2.)
			if l.has("geste"): l.geste.call(i)
			await _photo("%s/%s_%s_%d" % [sortie, n, l.nom, i], l.get("calque", 1))
	FileAccess.open("%s/%s.json" % [sortie, n], FileAccess.WRITE).store_string(JSON.stringify(infos)); print("case ", n)
func _v(x: Vector3) -> Array: return [x.x, x.y, x.z]
func _photo(f: String, calque: int) -> void:
	for p in [["c", Viewport.DEBUG_DRAW_UNSHADED], ["l", Viewport.DEBUG_DRAW_LIGHTING], ["n", Viewport.DEBUG_DRAW_NORMAL_BUFFER], ["d", Viewport.DEBUG_DRAW_DISABLED]]:
		v.debug_draw = p[1]; q.visible = p[0] == "d"; c.cull_mask = calque | (1 << 19 if q.visible else 0)
		for k in 3: await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image(); if im.get_format() != Image.FORMAT_RGBAH: im.convert(Image.FORMAT_RGBAH)
		FileAccess.open(f + "." + p[0], FileAccess.WRITE).store_buffer(im.get_data())
## Range un acteur ou un objet sur un calque : 1 = décor, 2, 3… = plans séparés.
func _sur(n: Node, k: int) -> Node:
	for m in n.find_children("*", "VisualInstance3D", true, false): m.layers = 1 << (k - 1)
	return n
func _lampe(p: Vector3, col: Color, f: float, r := 9.) -> void: var o := OmniLight3D.new(); o.light_color = col; o.light_energy = f; o.omni_range = r; o.shadow_enabled = true; pl.add_child(o); o.position = p; pl.accessoires.append(o)
func _tenu(a: Acteur, m: String, dec: Vector3, rot := Vector3.ZERO, os := "arme_d") -> Node3D: var b := BoneAttachment3D.new(); b.bone_name = os; a.sk.add_child(b); var n := Materiaux.modele(m); b.add_child(n); n.position = dec; n.rotation = rot; return n
func S(x: float, z: float, y := 0.) -> Vector3: return pl.sol(x, z, y)

func _vallee() -> Dictionary:
	return {"heure": .05, "cam": [S(-104, 34, 30), S(-10, 0, 0), 48.], "couches": [{"nom": "loin", "pres": 40.}, {"nom": "pres", "loin": 46.}]}
func _partage() -> Dictionary:
	var g := S(-22, 12); var k := 0
	for m in pl.carte.gisements: if m.type == "bois" and absf(m.pos.x + 8.) < 3. and m.pos.z > 0.: g = m.pos
	var a: Acteur = _sur(pl.acteur("ouvrier_1", 0, ["hache"], g + Vector3(2.0, 0, 2.0), g + Vector3(.4, 0, .6)), 2); a.jouer("miner", 0.)
	var b: Acteur = _sur(pl.acteur("ouvrier_1", 1, ["hache"], g + Vector3(-1.9, 0, 2.1), g + Vector3(-.2, 0, .6)), 2); b.jouer("miner", 0.); b.ap.seek(.35, true)
	_sur(pl.objet("charrette_1", g + Vector3(-4.6, 0, -1.6), .9, 0), 1)
	for f in pl.accessoires[0].find_children("charge_*", "", true, false): f.visible = f.name.begins_with("charge_bois")
	return {"heure": .16, "cam": [g + Vector3(.1, 1.75, 7.4), g + Vector3(.0, 1.2, 0), 41.], "couches": [{"nom": "fond"}, {"nom": "gens", "calque": 2, "images": 8, "pas": .11}]}
func _serment() -> Dictionary:
	var P := K + Vector3(0, .86, .1); var r: Acteur = _sur(pl.acteur("heros", 2, [], P, K + Vector3(0, 0, 9), ["garde"]), 2); r.prendre("leve", 1e4); var i := 0
	_sur(pl.objet("relique", P + Vector3(0, 2.02, .5), 0., -1, 1.25), 2)
	for p in [[-1.9, 3.3], [-3.0, 2.2], [-1.0, 4.6], [1.9, 3.3], [3.0, 2.2], [1.0, 4.6]]:
		var a: Acteur = _sur(pl.acteur(["lancier_1", "ouvrier_1", "archer_1"][i % 3], 0 if p[0] < 0 else 1, [], K + Vector3(p[0], 0, p[1]), K), 3); a.prendre("genou", 1e4); a.regard = P + Vector3(0, 1.8, 0); i += 1
	return {"heure": .1, "cam": [K + Vector3(.0, 1.25, 8.2), K + Vector3(0, 1.95, 0), 40.], "couches": [{"nom": "fond"}, {"nom": "roi", "calque": 2, "images": 6, "pas": .22}, {"nom": "peuple", "calque": 4, "images": 1}]}
func _veillee() -> Dictionary:
	var D := K + Vector3(0, 0, 3.2); _sur(pl.objet("dalle", D, PI / 2.), 1); var r: Acteur = _sur(pl.acteur("heros", 2, ["epee"], D + Vector3(-.95, .98, 0), D + Vector3(-.95, 0, 5), ["garde"]), 1); r.prendre("gisant", 1e4); r.rotation = Vector3(-PI / 2., 0, 0); r.rotation = Vector3(0, 0, 0); r.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)).orthonormalized()
	for p in [Vector3(-1.75, 0, .75), Vector3(1.75, 0, .75), Vector3(1.6, 0, -.8), Vector3(-1.6, 0, -.8)]: _sur(pl.objet("cierges", D + p, p.x), 1)
	_lampe(D + Vector3(-1.5, 1.1, 1.1), Color(1, .62, .28), 3.4, 8.); _lampe(D + Vector3(1.5, 1.1, 1.1), Color(1, .62, .28), 3.4, 8.)
	var a: Acteur = _sur(pl.acteur("lancier_3", 0, ["epee_2"], D + Vector3(-2.5, 0, .3), D + Vector3(-.4, 0, 0), ["garde"]), 2); a.prendre("baisse", 1e4)
	var b: Acteur = _sur(pl.acteur("lancier_3", 1, ["epee_2"], D + Vector3(2.5, 0, .3), D + Vector3(.4, 0, 0), ["garde"]), 2); b.prendre("baisse", 1e4)
	return {"heure": .8, "cam": [D + Vector3(0, 2.15, 6.6), D + Vector3(0, 1.15, 0), 42.], "couches": [{"nom": "fond"}, {"nom": "chefs", "calque": 2, "images": 6, "pas": .25}]}
func _vol() -> Dictionary:
	var P := S(-22, 8); var a: Acteur = _sur(pl.acteur("espion_2", 3, [], P, P + Vector3(6, 0, .6)), 2); a.jouer("course", 0.); _tenu(a, "relique", Vector3(0, .06, .12), Vector3(0, PI / 2., 0), "avant_g").scale = Vector3.ONE * .85
	return {"heure": .82, "cam": [P + Vector3(.5, 1.25, 4.9), P + Vector3(.35, 1.0, 0), 34.], "couches": [{"nom": "fond"}, {"nom": "fuyard", "calque": 2, "images": 8, "pas": .0834}]}
func _accusation() -> Dictionary:
	var a: Acteur = _sur(pl.acteur("lancier_3", 0, [], K + Vector3(-1.05, 0, 3.4), K + Vector3(3, 0, 3.4), ["garde"]), 2); a.prendre("pointe", 1e4); a.parle = 1.
	var b: Acteur = _sur(pl.acteur("lancier_3", 1, [], K + Vector3(1.05, 0, 3.4), K + Vector3(-3, 0, 3.4), ["garde"]), 3); b.prendre("pointe", 1e4); b.parle = 1.
	return {"heure": .02, "cam": [K + Vector3(0, 1.62, 6.6), K + Vector3(0, 1.45, 0), 36.], "couches": [{"nom": "fond"}, {"nom": "a", "calque": 2, "images": 6, "pas": .16}, {"nom": "b", "calque": 4, "images": 6, "pas": .16}]}
func _brisee() -> Dictionary:
	var D := K + Vector3(0, 0, 3.2); _sur(pl.objet("dalle", D, PI / 2.), 1); var y := D.y + .82; var x := .55
	_sur(pl.objet("couronne_g", Vector3(D.x + x - .02, y, D.z), PI / 2. + .1), 2); _sur(pl.objet("couronne_d", Vector3(D.x + x + .02, y, D.z), PI / 2. - .1), 3)
	var ep: Node3D = _sur(pl.objet("epee_2", Vector3(D.x + x + .0, y + .82, D.z), 0.), 4); ep.rotation = Vector3(PI, .25, .06); _lampe(D + Vector3(-.4, 1.9, 1.2), Color(1, .7, .4), 2.4, 6.)
	return {"heure": .02, "cam": [Vector3(D.x + x - .12, y + .62, D.z + 1.45), Vector3(D.x + x, y + .13, D.z), 34.], "couches": [{"nom": "fond"}, {"nom": "g", "calque": 2}, {"nom": "d", "calque": 4}, {"nom": "epee", "calque": 8}]}
func _enclume() -> Dictionary:
	var P := S(-24, 8); _sur(pl.objet("enclume", P, 0.), 1); _sur(pl.objet("billot", P + Vector3(1.5, 0, -1.1), 0.), 1); _sur(pl.objet("tonneau", P + Vector3(-1.9, 0, -1.4), 0.), 1); _sur(pl.objet("couronne_g", P + Vector3(.02, .825, 0), .4), 1)
	var a: Acteur = _sur(pl.acteur("ouvrier_2", 0, ["marteau"], P + Vector3(-.95, 0, -.25), P), 2); a.prendre("frappe_haut", 1e4); _lampe(P + Vector3(1.2, .9, .9), Color(1, .5, .18), 5., 7.)
	var geste := func(i: int) -> void: a.prendre("frappe_haut" if i < 3 or i > 5 else "frappe_bas", 26. if i in [3, 4] else 9.); for r in 3: a._process(.03)
	return {"heure": .84, "cam": [P + Vector3(.35, 1.45, 2.9), P + Vector3(-.12, 1.12, 0), 38.], "couches": [{"nom": "fond"}, {"nom": "forgeron", "calque": 2, "images": 8, "pas": .02, "geste": geste}]}
func _roi(eq: int) -> Dictionary:
	var s := -1. if eq == 0 else 1.; var P := S(-20., 8.); var a: Acteur = _sur(pl.acteur("heros", eq, ["epee_roi_2"], P, P + Vector3(-s * 3., 0, 2.6), ["garde", "acier"]), 2); a.prendre("epee_basse", 1e4)
	var f: Node3D = _sur(pl.objet("etendard_2", P + Vector3(s * 1.15, -1.95, -.9), 0. if eq == 0 else PI, eq), 3); f.scale = Vector3.ONE * 1.0; _lampe(P + Vector3(-s * 1.6, 3., 3.4), Color(1, .93, .8), 5., 12.); _lampe(P + Vector3(s * .6, 2.6, 1.6), Color(1, .95, .86), 3., 7.)
	return {"heure": .16, "cam": [P + Vector3(-s * .3, 1.2, 3.1), P + Vector3(s * .12, 1.58, 0), 33.], "couches": [{"nom": "banniere", "calque": 4, "images": 6, "pas": .28}, {"nom": "roi", "calque": 2, "images": 6, "pas": .28}]}
func _rouge() -> Dictionary: return _roi(0)
func _bleu() -> Dictionary: return _roi(1)
func _murs() -> Dictionary:
	pl.partie.chateaux[0].visible = true; var P := S(-40, 4); var i := 0
	for x in [-3.9, .1, 4.1]: _sur(pl.objet("palissade", S(P.x + .2 * x, P.z + x), PI / 2. + .05), 1)
	for p in [[2.2, 2.6, 0], [1.9, -1.9, 0]]: var a: Acteur = _sur(pl.acteur("ouvrier_1", p[2], ["marteau"], S(P.x + p[0], P.z + p[1]), S(P.x, P.z + p[1])), 2); a.jouer("miner", 0.); a.ap.seek(.3 * i, true); i += 1
	_sur(pl.acteur("lancier_1", 0, ["lance_1", "rondache"], S(P.x + 2.7, P.z + 4.1), S(P.x + 20, P.z + 4)), 3)
	return {"heure": .5, "cam": [S(P.x + 9.5, P.z + 1.6, 2.1), S(P.x - 9., P.z - .2, 2.7), 44.], "couches": [{"nom": "fond"}, {"nom": "ouvriers", "calque": 2, "images": 8, "pas": .1}, {"nom": "garde", "calque": 4}]}
func _voleur() -> Dictionary:
	for x in pl.partie.chateaux: x.visible = true
	var C := S(-104, 34, 30); var V := (S(-10, 0) - C).normalized(); var D := V.cross(Vector3.UP).normalized(); var P := C + V * 3.1 + D * .75 - Vector3.UP * 1.55; var a: Acteur = _sur(pl.acteur("espion_2", 3, [], P, P + V * 5.), 2); a.prendre("porte", 1e4); a.rotation.y -= .5
	_tenu(a, "relique", Vector3(.0, .08, .14), Vector3.ZERO, "avant_g").scale = Vector3.ONE * .85; for x in pl.partie.chateaux: _lampe(x.position + Vector3(0, 9, 0), Color(1, .55, .2), 9., 34.)
	return {"heure": .8, "cam": [C, S(-10, 0), 48.], "couches": [{"nom": "fond"}, {"nom": "voleur", "calque": 2, "images": 6, "pas": .28}]}
