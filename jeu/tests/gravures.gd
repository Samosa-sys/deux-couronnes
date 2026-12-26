extends Node
## Photographie les modèles du jeu en « passes » (relief, matières, ombres…) dont outils/gravures.py tire des gravures coloriées à la main.
## Usage : godot res://tests/gravures.tscn -- sortie=/dossier [nom1,nom2]
const N := 768
const PALETTE := {"pierre": Color("cbb98f"), "pierre2": Color("bd8f63"), "taille": Color("dccda4"), "bois": Color("a9723c"), "porte": Color("9a5f30"), "rondin": Color("a06a37"), "ecorce": Color("7d5a35"), "aubier": Color("dcb878"), "toile": Color("e3cf9c"), "toile_brune": Color("a57c4a"), "menhir": Color("b5ae9c"), "etoffe": Color("5b5a5c"), "cuir": Color("8a4a24"),
	"acier": Color("b9c3c6"), "mailles": Color("8f9a9f"), "gambison": Color("d3ac68"), "chaume": Color("d9b050"), "chanvre": Color("b08b4f"), "poil": Color("6b4326"), "hermine": Color("efe6cf"), "terre": Color("8d6239"), "coffret": Color("a56a35"), "rubis": Color("b22a24"), "fer_clair": Color("8d9699"), "acier_vif": Color("cfd9dc"), "acier_damas": Color("9fb7cb"), "braise": Color("e0672a"), "gregeois": Color("4f9a5c"), "vitrail": Color("4c74a8"), "eau": Color("5f8a96"), "or": Color("e2ab35"), "laiton": Color("c79238"), "minerai": Color("bd5a34"), "fer": Color("6c7072"), "peau": Color("e3b68c"), "plume": Color("eee4cc"), "sombre": Color("3a2c22"), "fenetre": Color("d08a3c"), "flamme": Color("f0b73e"), "branche": Color("5d7a3e")}
const CAMP := [Color("b5352a"), Color("33609c")]
const SHADER := """shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
uniform int passe = 0; uniform vec3 teinte = vec3(1.); uniform float num = 0.; uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap; uniform bool a_tex = false; uniform vec3 ech = vec3(1.); uniform bool tri = false; uniform float trait = 1.; uniform float sol = -99.;
varying vec3 w; varying vec3 nn;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; nn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz); }
void fragment() {
	if (w.y < sol) discard;
	vec2 uv = UV * ech.xy; if (tri) { vec3 a = abs(nn); uv = (a.x > a.y && a.x > a.z ? w.zy : (a.y > a.z ? w.xz : w.xy)) * .4; }
	float lum = a_tex ? dot(texture(tex, uv).rgb, vec3(.3, .5, .2)) : .5; vec3 n = NORMAL; if (!FRONT_FACING) n = -n;
	float x = dot(w, normalize(vec3(.42, .86, .3))) * trait; float y = dot(w, normalize(vec3(-.7, .5, .5))) * trait;
	if (passe == 0) ALBEDO = n * .5 + .5; else if (passe == 1) ALBEDO = vec3(-VERTEX.z, num, abs(fract(x) - .5) * 2.); else if (passe == 2) ALBEDO = teinte; else ALBEDO = vec3(abs(fract(y) - .5) * 2., COLOR.r, lum);
}"""
var sortie := ""; var _sh := Shader.new(); var _num := 0; var _sol := -99.; var _tx := {}
func _ready() -> void:
	_sh.code = SHADER; var filtre := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sortie="): sortie = a.trim_prefix("sortie=")
		else: filtre = Array(a.split(","))
	DirAccess.make_dir_recursive_absolute(sortie); var l := _liste(); var n := 0
	for k in l:
		if not filtre.is_empty() and not filtre.any(func(f): return k.begins_with(f)): continue
		for eq in 2:
			if eq == 1 and not l[k].get("camp", false): continue
			await _graver(k, eq, l[k]); n += 1
	print("gravures : ", n); get_tree().quit()

## d : direction de la caméra ; cadre : ce qu'on garde ; m : liste de [modèle, position, rotation, options] ; p : personnage [modèle, geste, instant, armes, options]
func _liste() -> Dictionary:
	var F := Vector3(1.1, .75, 1.); var l := {}
	var perso := func(m: String, armes: Array, g := "repos", t := .3, o := [], d := {}) -> Dictionary: var r := {"p": [m, g, t, armes, o], "d": Vector3(.42, .12, 1.), "camp": true, "cadre": AABB(Vector3(-.66, -.02, -.3), Vector3(1.32, 2.0, .6))}; r.merge(d, true); return r
	l.lancier_1 = perso.call("lancier_1", ["lance_1", "rondache"]); l.lancier_2 = perso.call("lancier_2", ["epee_1", "ecu_2"]); l.lancier_3 = perso.call("lancier_3", ["epee_2", "ecu_3"])
	l.archer_1 = perso.call("archer_1", ["arc_1"]); l.archer_2 = perso.call("archer_2", ["arbalete_1"]); l.archer_3 = perso.call("archer_3", ["arbalete_2"])
	l.espion_1 = perso.call("espion", []); l.espion_2 = perso.call("espion_2", ["dague"]); l.ouvrier_1 = perso.call("ouvrier_1", ["hache"]); l.ouvrier_2 = perso.call("ouvrier_2", ["hache_2"]); l.heros = perso.call("heros", ["epee", "bouclier"], "repos", .3, ["souffle", "acier", "garde"])
	# savoirs
	l.lames = {"m": [["epee_2", Vector3(-.36, -.42, 0), Vector3(0, 0, -.72)], ["epee_2", Vector3(.36, -.42, -.06), Vector3(0, 0, .72)]], "d": Vector3(.0, .0, 1.)}
	l.cottes = perso.call("lancier_2", [], "repos", .3, ["cottes"], {"cadre": AABB(Vector3(-.42, .82, -.4), Vector3(.84, .98, .8)), "camp": true})
	l.souffle = perso.call("heros", [], "course", .22, ["souffle"], {"d": Vector3(1., .08, .35), "cadre": AABB(Vector3(-.3, 0, -.75), Vector3(.6, 1.95, 1.5))})
	l.marche = perso.call("lancier_1", ["lance_1"], "marche", .2, ["marche"], {"d": Vector3(1., .1, .45), "cadre": AABB(Vector3(-.3, 0, -.7), Vector3(.6, 1.95, 1.4))})
	l.acier = {"m": [["epee_roi_3", Vector3(0, 0, .1), Vector3(0, .3, PI)]], "d": Vector3(0, .0, 1.)}
	l.garde = perso.call("lancier_3", ["epee_3", "ecu_3"], "repos", .3, ["cottes", "garde"], {"d": Vector3(-.55, .1, 1.)})
	l.beliers = {"m": [["belier"]], "d": Vector3(1.3, .5, 1.)}
	l.feu = {"m": [["arc_2", Vector3(-.25, 0, 0), Vector3(0, PI / 2., 0)]], "d": Vector3(.0, .0, 1.), "fleche": "braise"}
	l.maconnerie = {"m": [["tour_guet_2"]], "d": Vector3(.8, .35, 1.), "camp": true}
	l.arcs = {"m": [["baliste"]], "d": Vector3(1., .7, .9)}
	l.trebuchet = {"m": [["trebuchet", Vector3.ZERO, Vector3.ZERO, []]], "d": Vector3(.5, .22, 1.)}
	l.gregeois = {"m": [["foyer"]], "d": Vector3(.7, .55, 1.), "feu": "gregeois"}
	l.arpentage = {"m": [["etendard_2"]], "d": Vector3(.8, .3, 1.), "camp": true}
	l.outils = {"m": [["pioche_2", Vector3(-.3, -.35, 0), Vector3(0, .2, -.7)], ["hache_2", Vector3(.3, -.35, -.05), Vector3(0, -.2, .7)]], "d": Vector3(.0, .0, 1.)}
	l.pieges = {"m": [["piege_2"]], "d": Vector3(.7, .8, 1.)}
	l.comptoirs = {"m": [["charrette_2"]], "d": F, "charge": "or", "camp": true}
	l.espions = perso.call("espion_2", ["dague"], "discret", .3, [], {"d": Vector3(.8, .12, 1.)})
	l.oeil = {"m": [["marques", Vector3.ZERO, Vector3.ZERO, ["oeil"]]], "d": Vector3(.7, .12, 1.)}
	# quêtes
	l.q_bandits = {"m": [["tente"]], "d": Vector3(.9, .45, 1.)}; l.q_relique = {"m": [["relique"]], "d": Vector3(.5, .25, 1.)}; l.q_cercle = {"m": [["cercle"]], "d": Vector3(.7, .55, 1.)}
	l.coffre = {"m": [["coffre", Vector3.ZERO, Vector3(0, .3, 0)]], "d": Vector3(.5, .45, 1.)}
	# constructions
	for k in ["etendard", "piege", "palissade", "tour_guet"]: for i in 2: l["%s_%d" % [k, i + 1]] = {"m": [[k + ("_2" if i else "")]], "d": Vector3(.8, .3 if k != "piege" else .8, 1.) if k != "palissade" else Vector3(.6, .4, 1.), "camp": k in ["etendard", "tour_guet"]}
	for i in [1, 2, 3]: l["mur_%d" % i] = {"m": [["enceinte_%d" % i], ["donjon_%d" % i], ["porte_%d" % i, Vector3(Carte.RAYON_MUR * cos(PI / 8.), 0, 0)]], "d": Vector3(1., .34, .55), "camp": true}
	for t in ["bois", "pierre", "fer", "or"]: for i in [1, 2, 3]: l["exploit_%s_%d" % [t, i]] = {"m": [["exploit_%s_%d" % [t, i]]], "d": Vector3(-.6, .42, -1.), "camp": true}
	l.charrette_1 = {"m": [["charrette_1"]], "d": F, "charge": "bois"}; l.charrette_2 = {"m": [["charrette_2"]], "d": F, "charge": "or", "camp": true}
	for t in ["bois", "pierre", "fer", "or"]: l[t] = {"tas": t, "d": Vector3(.8, .7, 1.)}
	return l

func _graver(nom: String, eq: int, d: Dictionary) -> void:
	_sol = -.02 if nom.begins_with("exploit") or nom.begins_with("mur") or nom.begins_with("tour") or nom.begins_with("palis") or nom in ["maconnerie", "bois", "pierre"] else -99.
	var v := SubViewport.new(); v.size = Vector2i(N, N); v.transparent_bg = true; v.own_world_3d = true; v.use_hdr_2d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.positional_shadow_atlas_size = 2048; add_child(v)
	var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .32; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; var w := WorldEnvironment.new(); w.environment = e; v.add_child(w)
	var r := Node3D.new(); v.add_child(r); var dir: Vector3 = d.d.normalized()
	if d.has("p"):
		var p := Personnage.new(); r.add_child(p); p.preparer(d.p[0], eq, d.p[3]); p.options(d.p[4]); p.rotation.y = PI; p.ap.playback_default_blend_time = 0.; p.jouer(d.p[1], 0., 1., true); p.ap.seek(d.p[2], true); p.ap.speed_scale = 0.
		for i in 14: await get_tree().process_frame
	for m in d.get("m", []):
		var n := Materiaux.modele(m[0], eq); r.add_child(n)
		if m.size() > 1: n.position = m[1]
		if m.size() > 2: n.rotation = m[2]
		Materiaux.options(n, m[3] if m.size() > 3 else [])
		if m[0] == "marques": for c in n.find_children("*", "MeshInstance3D", true, false): if not c.name.begins_with("opt_"): c.visible = false
		for c in n.find_children("charge_*", "", true, false): c.visible = c.name.begins_with("charge_" + d.get("charge", ""))
	if d.has("tas"): _tas(r, d.tas)
	if d.has("feu"): _flamme(r, Vector3(0, .1, 0), .62, d.feu, dir)
	if d.has("fleche"): _fleche(r, d.fleche)
	await get_tree().process_frame
	# cadrage orthographique au plus juste dans le plan de la caméra
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; v.add_child(c); c.look_at_from_position(dir * 60., Vector3.ZERO); var q := c.global_transform.affine_inverse(); var b := Rect2(); var pr := true
	var mi := r.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.is_visible_in_tree() and m.mesh)
	if d.has("cadre"): for i in 8: var z: Vector3 = q * d.cadre.get_endpoint(i); b = Rect2(z.x, z.y, 0, 0) if i == 0 else b.expand(Vector2(z.x, z.y))
	else:
		for m in mi:
			if d.has("p") and m.skin:      # corps animé : silhouette réelle prise sur les os
				var os: Skeleton3D = m.get_node(m.skeleton)
				for o in os.get_bone_count(): var z: Vector3 = q * (os.global_transform * os.get_bone_global_pose(o).origin); b = Rect2(z.x, z.y, 0, 0) if pr else b.expand(Vector2(z.x, z.y)); pr = false
				continue
			for f in m.mesh.get_surface_count():
				var ps: PackedVector3Array = m.mesh.surface_get_arrays(f)[Mesh.ARRAY_VERTEX]
				for i in range(0, ps.size(), maxi(1, ps.size() / 4000)):
					var g: Vector3 = m.global_transform * ps[i]; g.y = maxf(g.y, _sol); var z: Vector3 = q * g; b = Rect2(z.x, z.y, 0, 0) if pr else b.expand(Vector2(z.x, z.y)); pr = false
		if d.has("p"): b = b.grow_individual(.12, .12, .12, .26)
	c.size = maxf(b.size.x, b.size.y) * 1.08; c.global_position = c.global_transform * Vector3(b.get_center().x, b.get_center().y, 0.); c.near = 1.; c.far = 140.; c.current = true
	# matières de passe
	var s := DirectionalLight3D.new(); v.add_child(s); s.look_at_from_position(dir.rotated(Vector3.UP, -.95) * 10. + Vector3(0, 9., 0), Vector3.ZERO); s.light_energy = 1.05; s.shadow_enabled = true; s.directional_shadow_max_distance = 140.; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.shadow_blur = .6
	var blanc := StandardMaterial3D.new(); blanc.albedo_color = Color.WHITE; blanc.roughness = 1.; blanc.metallic_specular = 0.; blanc.cull_mode = BaseMaterial3D.CULL_DISABLED; var mats := []; _num = 0
	for m in mi:
		for f in m.mesh.get_surface_count():
			var o: Material = m.get_surface_override_material(f)
			if o == null: o = m.mesh.surface_get_material(f)
			mats.append([m, f, _passe(o, eq, 34. / c.size, m)])
	for k in 5:
		for t in mats:
			if k < 4: t[2].set_shader_parameter("passe", k)
			t[0].set_surface_override_material(t[1], blanc if k == 4 else t[2])
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGBAH); var fi := FileAccess.open("%s/%s_%d.p%d" % [sortie, nom, eq, k], FileAccess.WRITE); fi.store_buffer(im.get_data())
	v.queue_free()

func _passe(o: Material, eq: int, finesse: float, m: MeshInstance3D) -> ShaderMaterial:
	var x := ShaderMaterial.new(); x.shader = _sh; _num += 1; x.set_shader_parameter("num", float(_num)); x.set_shader_parameter("trait", finesse); x.set_shader_parameter("sol", _sol); var n: String = o.resource_name if o else ""; var c := Color("b9a27a")
	if n in ["camp", "camp_drapeau", "tabard", "cape", "doublure"]: c = CAMP[eq] if n != "doublure" else CAMP[eq].darkened(.35)
	elif n == "toit": c = CAMP[eq].lerp(Color("8a6a5a"), .35)
	elif PALETTE.has(n): c = PALETTE[n]
	elif o is StandardMaterial3D and o.albedo_texture:
		if not _tx.has(o.albedo_texture): var im: Image = o.albedo_texture.get_image(); im.decompress(); im.resize(1, 1, Image.INTERPOLATE_TRILINEAR); _tx[o.albedo_texture] = im.get_pixel(0, 0)
		c = _tx[o.albedo_texture] * o.albedo_color; c.v = clampf(c.v * 1.9, .35, .88); c.s = minf(1., c.s * 1.25)
	x.set_shader_parameter("teinte", Vector3(c.r, c.g, c.b))
	var t: Texture2D = o.albedo_texture if o is StandardMaterial3D else null
	if n in ["pierre", "pierre2", "taille", "bois", "porte", "toit", "aubier", "rondin", "coffret"] or not PALETTE.has(n) and t and n not in ["camp", "tabard", "cape", "doublure"]: if t: x.set_shader_parameter("a_tex", true); x.set_shader_parameter("tex", t); x.set_shader_parameter("ech", o.uv1_scale)
	if n == "mailles": x.set_shader_parameter("a_tex", true); x.set_shader_parameter("tex", _anneaux()); x.set_shader_parameter("ech", Vector3(9, 9, 1))
	return x
func _anneaux() -> Texture2D:
	if _tx.has("an"): return _tx.an
	var n := 32; var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	for i in n:
		for j in n:
			var d := 9.
			for q in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(.5, .5)]: d = minf(d, absf((Vector2(i + .5, j + .5) / n - q).length() - .33))
			im.set_pixel(i, j, Color.WHITE * (.15 if d < .09 else .62))
	im.generate_mipmaps(); _tx.an = ImageTexture.create_from_image(im); return _tx.an

## Un petit tas de chaque ressource : rondins, blocs, lingots, pièces.
func _tas(r: Node3D, t: String) -> void:
	var piece := func(m: Mesh, mat: String, p: Vector3, a := Vector3.ZERO) -> void: var n := MeshInstance3D.new(); n.mesh = m; n.position = p; n.rotation = a; r.add_child(n); n.set_surface_override_material(0, Materiaux.de(mat))
	match t:
		"bois":
			for p in [[-.31, 0.], [0., 0.], [.31, 0.], [-.155, .27], [.155, .27], [0., .54]]:
				var c := CylinderMesh.new(); c.top_radius = .15; c.bottom_radius = .15; c.height = 1.3; c.radial_segments = 20; c.cap_top = false; piece.call(c, "ecorce", Vector3(p[0], .15 + p[1], 0), Vector3(PI / 2., 0, 0)); var b := CylinderMesh.new(); b.top_radius = .13; b.bottom_radius = .13; b.height = .02; b.radial_segments = 20; piece.call(b, "aubier", Vector3(p[0], .15 + p[1], .655), Vector3(PI / 2., 0, 0)); var k := TorusMesh.new(); k.inner_radius = .05; k.outer_radius = .065; piece.call(k, "bois", Vector3(p[0], .15 + p[1], .665), Vector3(PI / 2., 0, 0))
		"pierre":
			for p in [[-.33, 0., .1, .05], [.34, 0., .06, -.12], [0., 0., -.42, .3], [.0, .36, .02, .18]]: var b := BoxMesh.new(); b.size = Vector3(.6, .36, .44); piece.call(b, "taille", Vector3(p[0], .18 + p[1], p[2]), Vector3(0, p[3], 0))
		"fer":
			for p in [[-.27, 0., 0.], [.0, 0., 0.], [.27, 0., 0.], [-.135, .17, 0.], [.135, .17, 0.], [0., .34, 0.]]: var b := PrismMesh.new(); var c := CylinderMesh.new(); c.radial_segments = 4; c.rings = 1; c.top_radius = .12; c.bottom_radius = .175; c.height = .165; var n := Node3D.new(); n.position = Vector3(p[0], p[1] + .083, 0); n.scale = Vector3(1, 1, 3.6); r.add_child(n); var m := MeshInstance3D.new(); m.mesh = c; m.rotation.y = PI / 4.; n.add_child(m); m.set_surface_override_material(0, Materiaux.de("fer_clair"))
		"or":
			var g := RandomNumberGenerator.new(); g.seed = 4
			for p in [[-.3, .05, 5], [.02, -.12, 8], [.31, .1, 4], [.02, .24, 3], [-.52, .3, 1], [.5, .36, 1]]:
				for i in p[2]: var c := CylinderMesh.new(); c.top_radius = .155; c.bottom_radius = .155; c.height = .058; c.radial_segments = 24; piece.call(c, "or", Vector3(p[0] + g.randf_range(-.018, .018), .03 + i * .062, p[1] + g.randf_range(-.018, .018)))
				var k := TorusMesh.new(); k.inner_radius = .095; k.outer_radius = .11; k.ring_segments = 6; piece.call(k, "laiton", Vector3(p[0], .062 * p[2], p[1]))
func _langue(r: Node3D, o: Vector3, l: float, h: float, pli: float, nom: String, dir: Vector3, av: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var u := dir.cross(Vector3.UP).normalized() * -1.; var g := []; var n := 22
	for i in n + 1: var t := float(i) / n; var x := sin(t * 5.2 + pli) * .16 * h * t; var w := l * sin(minf(1., t * 2.3) * PI / 2. * 1. ) * pow(1. - t, .72) if t > 0. else l * .25; g.append([o + dir * av + u * (x - w) + Vector3(0, t * h, 0), o + dir * av + u * (x + w) + Vector3(0, t * h, 0)])
	for i in n: for k in [g[i][0], g[i][1], g[i + 1][1], g[i][0], g[i + 1][1], g[i + 1][0]]: st.set_normal(dir); st.set_color(Color.WHITE); st.add_vertex(k)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var x := StandardMaterial3D.new(); x.resource_name = nom; m.set_surface_override_material(0, x); r.add_child(m)
func _flamme(r: Node3D, o: Vector3, h: float, nom: String, dir: Vector3) -> void:
	var u := Vector3(dir.x, 0, dir.z).normalized(); var w := u.cross(Vector3.UP); var i := 0
	for x in [[-.34, .2, .75, .4], [.36, .19, .8, 2.6], [-.16, .25, 1.15, 1.7], [.17, .25, 1.05, 4.2], [0., .3, 1.5, 3.]]: _langue(r, o + w * x[0] * h * 1.2, x[1] * h * 1.1, x[2] * h * 1.5, x[3], nom, u, .02 * i); i += 1
	for x in [[-.15, .12, .6, 1.7], [.16, .12, .55, 4.2], [0., .15, .85, 3.]]: _langue(r, o + w * x[0] * h * 1.2, x[1] * h * 1.1, x[2] * h * 1.5, x[3], "flamme", u, .02 * i + .05); i += 1
func _fleche(r: Node3D, nom: String) -> void:
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .012; c.bottom_radius = .012; c.height = 1.15; m.mesh = c; m.rotation.z = PI / 2.; m.position = Vector3(.1, 0, .06); r.add_child(m); m.set_surface_override_material(0, Materiaux.de("aubier"))
	_flamme(r, Vector3(.72, -.1, .08), .26, nom, Vector3(0, 0, 1))
