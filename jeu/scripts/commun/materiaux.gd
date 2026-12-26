class_name Materiaux
## Bibliothèque de matières partagées : une seule copie de chaque texture en mémoire.
const T := "res://assets/textures/"
static var cache := {}

static func pbr(id: String, teinte := Color.WHITE, rug := 1.0, relief := 1.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(T + id + "/couleur.jpg"); m.albedo_color = teinte
	m.normal_enabled = true; m.normal_texture = load(T + id + "/normale.jpg"); m.normal_scale = relief
	m.roughness_texture = load(T + id + "/arm.jpg"); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.roughness = rug
	m.metallic = metal; m.vertex_color_use_as_albedo = true
	return m

static func uni(c: Color, rug := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rug; m.metallic = metal; m.vertex_color_use_as_albedo = true; return m

static func de(nom: String, eq := -1) -> Material:
	var cle := "%s_%d" % [nom, eq if nom in ["camp", "camp_drapeau", "tabard", "cape", "doublure", "toit"] else -1]
	if cache.has(cle): return cache[cle]
	var c: Color = Donnees.COUL_EQ[eq] if eq in [0, 1] else (Color("4d3423") if eq == 3 else Color("8a7a4c"))
	var m: Material
	match nom:
		"pierre": m = pbr("castle_wall_slates", Color(1.08, 1.03, .96))
		"pierre2": m = pbr("castle_brick_01", Color(1.05, 1.03, 1.0))
		"taille": m = pbr("medieval_blocks_03", Color(1.5, 1.44, 1.34))
		"toit": m = pbr("roof_slates_03", Color(.95, .95, 1.).lerp(c.lightened(.25) * 1.5, .42) if eq >= 0 else Color.WHITE)
		"bois": m = pbr("dark_wooden_planks", Color(2.15, 1.9, 1.62))
		"porte": m = pbr("medieval_wood", Color(.92, .92, .9))
		"rondin": m = pbr("wood_trunk_wall", Color(1.9, 1.78, 1.6))
		"ecorce": m = pbr("pine_bark", Color(1.1, 1.05, 1.)); m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; m.distance_fade_min_distance = 2.2; m.distance_fade_max_distance = 5.5
		"aubier": m = pbr("dark_wooden_planks", Color(3.2, 2.5, 1.7))
		"camp": m = pbr("rough_linen", c * 1.15); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"tabard": m = pbr("rough_linen", c * 1.0); m.uv1_scale = Vector3(2, 2, 2)
		"cape": m = pbr("rough_linen", c * .95); m.uv1_scale = Vector3(3, 5, 1)
		"doublure": m = pbr("rough_linen", c.darkened(.62)); m.uv1_scale = Vector3(3, 5, 1)
		"toile": m = pbr("rough_linen", Color(1.12, .98, .74)); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"toile_brune": m = pbr("rough_linen", Color(.72, .55, .38)); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"menhir": m = pbr("rock_face_03", Color(1.02, 1., .95)); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * .42; m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; m.distance_fade_min_distance = 1.6; m.distance_fade_max_distance = 3.6
		"etoffe": m = pbr("rough_linen", Color(.27, .25, .23)); m.uv1_scale = Vector3(2, 2, 2)
		"cuir": m = pbr("brown_leather", Color(1.05, .95, .85)); m.uv1_scale = Vector3(1.5, 1.5, 1)
		"camp_drapeau":
			m = ShaderMaterial.new(); m.shader = load("res://shaders/drapeau.gdshader"); m.set_shader_parameter("couleur", c); m.set_shader_parameter("tissu", load(T + "rough_linen/couleur.jpg")); m.set_shader_parameter("camp", float(eq))
		"acier": m = uni(Color(.62, .64, .67), .36, .92); m.normal_enabled = true; m.normal_texture = bruit_normale(.05, 1.2); m.normal_scale = .35; m.uv1_scale = Vector3(1.5, 1.5, 1)
		"mailles": m = uni(Color(.34, .35, .37), .5, .8); m.normal_enabled = true; m.normal_texture = mailles(); m.uv1_scale = Vector3(9, 9, 1); m.normal_scale = 1.4
		"gambison": m = pbr("rough_linen", Color(.86, .66, .4)); m.uv1_scale = Vector3(2, 2, 2)
		"chaume": m = pbr("rough_linen", Color(1.5, 1.12, .52), 1., 2.2); m.uv1_scale = Vector3(1, 3, 1)
		"chanvre": m = uni(Color(.5, .4, .25), .95)
		"poil": m = uni(Color(.16, .09, .05), .95)
		"hermine": m = uni(Color(.92, .9, .86), 1.)
		"terre": m = uni(Color(.36, .24, .15), .95)
		"coffret": m = pbr("medieval_wood", Color(1.15, .95, .7))
		"rubis": m = uni(Color(.55, .02, .05), .12, .2)
		"fer_clair": m = uni(Color(.42, .43, .45), .5, .85)
		"acier_vif": m = uni(Color(.8, .84, .9), .16, 1.); m.emission_enabled = true; m.emission = Color(.1, .13, .18); m.emission_energy_multiplier = .5
		"acier_damas": m = uni(Color(.6, .7, .86), .14, 1.); m.normal_enabled = true; m.normal_texture = bruit_normale(.03, 1.6); m.normal_scale = .3; m.uv1_scale = Vector3(6, 2, 1); m.emission_enabled = true; m.emission = Color(.12, .22, .42); m.emission_energy_multiplier = .8
		"braise": m = uni(Color(.2, .05, .01), .8); m.emission_enabled = true; m.emission = Color(1., .36, .06); m.emission_energy_multiplier = 2.4
		"gregeois": m = uni(Color(.02, .15, .05), .4); m.emission_enabled = true; m.emission = Color(.2, 1., .42); m.emission_energy_multiplier = 2.2
		"vitrail": m = StandardMaterial3D.new(); m.albedo_texture = vitrail(); m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = .55; m.roughness = .25; m.uv1_scale = Vector3(1., .52, 1.)
		"eau": m = uni(Color(.16, .27, .3), .08, .1)
		"or": m = uni(Color(1., .74, .27), .3, 1.); m.emission_enabled = true; m.emission = Color(.32, .19, .03); m.emission_energy_multiplier = .7
		"laiton": m = uni(Color(.72, .5, .22), .38, .95)
		"minerai": m = uni(Color(.62, .3, .17), .45, .75)
		"fer": m = uni(Color(.17, .17, .18), .55, .8)
		"peau": m = uni(Color(.68, .46, .35), .65)
		"plume": m = uni(Color(.85, .83, .78), .9)
		"sombre": m = uni(Color(.018, .016, .015), .95)
		"fenetre": m = StandardMaterial3D.new(); m.albedo_texture = carreaux(); m.albedo_color = Color(.5, .42, .36); m.uv1_scale = Vector3(4.2, 4.2, 1); m.emission_enabled = true; m.emission = Color(1., .56, .2); m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = .5; m.roughness = .3
		"branche": m = feuillage("branche.png", 0.)
		_: return null
	if m: m.resource_name = nom
	cache[cle] = m
	return m

static func feuillage(tex: String, loin: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/feuillage.gdshader"); m.set_shader_parameter("tex", load(T + "vegetation/" + tex)); m.set_shader_parameter("loin", loin); return m

static func bruit_normale(f: float, force: float) -> NoiseTexture2D:
	var n := FastNoiseLite.new(); n.frequency = f; n.fractal_octaves = 4
	var t := NoiseTexture2D.new(); t.width = 256; t.height = 256; t.seamless = true; t.as_normal_map = true; t.bump_strength = force * 6.; t.noise = n; t.generate_mipmaps = true; return t

static func mailles() -> ImageTexture:
	if cache.has("_mailles"): return cache["_mailles"]
	var n := 64; var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	var haut := func(x: float, y: float) -> float:
		var v := 0.
		for d in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(.5, .5)]:
			var r = (Vector2(x, y) - d).length(); v = maxf(v, exp(-pow((r - .36) / .09, 2.)))
		return v
	for i in n:
		for j in n:
			var x := (i + .5) / n; var y := (j + .5) / n; var e := 1. / n
			var g := Vector3((haut.call(x - e, y) - haut.call(x + e, y)) * 2.2, (haut.call(x, y + e) - haut.call(x, y - e)) * 2.2, 1.).normalized()
			im.set_pixel(i, j, Color(g.x * .5 + .5, g.y * .5 + .5, g.z * .5 + .5))
	im.generate_mipmaps(true); cache["_mailles"] = ImageTexture.create_from_image(im); return cache["_mailles"]

## Petits carreaux sertis de plomb, chacun d'une teinte un peu différente.
static func carreaux() -> ImageTexture:
	var n := 64; var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	for i in n:
		for j in n:
			var u := (i + j) / 32.; var v := (i - j + n) / 32.; var plomb := minf(minf(fposmod(u, 1.), 1. - fposmod(u, 1.)), minf(fposmod(v, 1.), 1. - fposmod(v, 1.))) < .1; var t := .62 + .38 * fposmod(sin(int(u) * 12.9 + int(v) * 78.2) * 43758.5, 1.)
			im.set_pixel(i, j, Color(.05, .045, .04) if plomb else Color(t, t * .92, t * .78))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
## Verrière du donjon royal : losanges de couleur sertis de plomb.
static func vitrail() -> ImageTexture:
	var n := 96; var im := Image.create(n, n, false, Image.FORMAT_RGB8); var pal := [Color(.75, .12, .08), Color(.1, .22, .7), Color(.95, .68, .16), Color(.12, .5, .28), Color(.55, .16, .5), Color(.95, .88, .7)]
	for i in n:
		for j in n:
			var u := (i + j) / 16.; var v := (i - j + n) / 16.; var plomb := minf(minf(fposmod(u, 1.), 1. - fposmod(u, 1.)), minf(fposmod(v, 1.), 1. - fposmod(v, 1.))) < .09
			im.set_pixel(i, j, Color(.03, .03, .035) if plomb else pal[(int(u) * 7 + int(v) * 3 + int(u) * int(v)) % 6])
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)

## Montre, parmi les objets « opt_… », ceux dont le savoir est acquis.
static func options(n: Node, l: Array) -> void:
	for c in n.find_children("opt_*", "", true, false): c.visible = c.name.trim_prefix("opt_").get_slice("_", 0) in l

## Remplace les matières d'une scène importée par celles de la bibliothèque (d'après leur nom).
static func habiller(n: Node, eq := -1) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var o: Material = n.mesh.surface_get_material(i); var m := de(o.resource_name, eq) if o else null
			if m: n.set_surface_override_material(i, m)
	for c in n.get_children(): habiller(c, eq)

static func modele(nom: String, eq := -1) -> Node3D:
	var s: Node3D = load("res://assets/modeles/%s.glb" % nom).instantiate(); habiller(s, eq); return s

static func premier_maillage(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D: return n
	for c in n.get_children():
		var r := premier_maillage(c)
		if r: return r
	return null
