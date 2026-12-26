class_name Ciel extends Node3D
## Cycle jour, soir, nuit : lumière, brume et ciel changent sans à-coup.
const DUREE := 330.0
var heure := .12                    # 0 = matin, .5 = fin d'après-midi, .6 = couchant, .72 à .94 = nuit
var env := Environment.new(); var soleil := DirectionalLight3D.new(); var mat := ShaderMaterial.new(); var _prochain := 0.; var nuit := 0.
# heure, couleur soleil, force, ambiance, force ambiance, brume, densité, hauteur du soleil
const CLES := [[0., "ffd9ae", 1.5, "9fb0c8", .75, "c3b8a8", .0062, 20.], [.14, "fff0d8", 2.1, "a9bfdc", .8, "b4c4d4", .0036, 46.], [.42, "ffe9c8", 2.1, "a9bcd6", .8, "b9c3cc", .0036, 40.], [.56, "ffbe7c", 2.0, "a99fb4", .75, "c59f86", .0036, 17.], [.64, "ff8d55", 1.35, "8a7f9c", .72, "9a7674", .0052, 7.], [.72, "8ea6d8", .95, "566892", 1.05, "2e3850", .0082, 34.], [.92, "8ea6d8", .95, "566892", 1.05, "2e3850", .0085, 46.], [1., "ffd9ae", 1.5, "9fb0c8", .75, "c3b8a8", .0062, 20.]]
func _ready() -> void:
	mat.shader = load("res://shaders/ciel.gdshader")
	for k in ["jour", "soir", "nuit"]: mat.set_shader_parameter(k, load("res://assets/textures/ciels/%s.hdr" % k))
	mat.set_shader_parameter("g", Vector3(1., .62, .13)); var s := Sky.new(); s.sky_material = mat; s.radiance_size = Sky.RADIANCE_SIZE_64; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY; env.sky = s; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6.; env.tonemap_exposure = 1.05
	env.glow_enabled = true; env.glow_intensity = .55; env.glow_strength = .9; env.glow_bloom = .02; env.glow_hdr_threshold = 1.15; env.fog_enabled = true; env.fog_aerial_perspective = .35; env.fog_sky_affect = 0.; env.fog_sun_scatter = .18
	env.adjustment_enabled = true; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.08
	var w := WorldEnvironment.new(); w.environment = env; add_child(w)
	soleil.shadow_enabled = true; soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; soleil.directional_shadow_max_distance = 75.; soleil.directional_shadow_split_1 = .22; soleil.directional_shadow_blend_splits = true; soleil.shadow_bias = .05; soleil.shadow_normal_bias = 1.4; soleil.light_angular_distance = 0.; add_child(soleil); appliquer()
func avancer(d: float) -> void: heure = fposmod(heure + d / DUREE, 1.)
func _process(_d: float) -> void:
	_prochain -= _d
	if _prochain <= 0.: _prochain = .1; appliquer()
func appliquer() -> void:
	var i := 0
	while i < CLES.size() - 2 and heure >= CLES[i + 1][0]: i += 1
	var a: Array = CLES[i]; var b: Array = CLES[i + 1]; var t := smoothstep(a[0], b[0], heure); var M := func(k: int): return lerpf(a[k], b[k], t)
	var C := func(k: int) -> Color: return Color(a[k]).lerp(Color(b[k]), t)
	soleil.light_color = C.call(1); soleil.light_energy = M.call(2); env.ambient_light_color = C.call(3); env.ambient_light_energy = M.call(4); env.fog_light_color = C.call(5); env.fog_density = M.call(6)
	soleil.rotation = Vector3(-deg_to_rad(M.call(7)), deg_to_rad(38. + 24. * sin(heure * TAU)), 0); nuit = smoothstep(.62, .73, heure) * (1. - smoothstep(.92, 1., heure))
	mat.set_shader_parameter("m_soir", smoothstep(.48, .6, heure) * (1. - smoothstep(.97, 1., heure))); mat.set_shader_parameter("m_nuit", nuit); mat.set_shader_parameter("brume", C.call(5)); env.glow_intensity = lerpf(.5, .95, nuit)
	var f: Material = Materiaux.de("fenetre"); f.emission_energy_multiplier = lerpf(.35, 3.4, smoothstep(.5, .68, heure) * (1. - smoothstep(.94, 1., heure)))
func moment() -> String: return "Nuit" if nuit > .5 else ("Soir" if heure > .5 and heure < .75 else "Jour")
