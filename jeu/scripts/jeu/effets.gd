class_name Effets extends Node3D
## Étincelles, poussière, chiffres, flèches : tout ce qui rend les coups lisibles et agréables.
static var _rond: Texture2D
static func rond() -> Texture2D:
	if _rond: return _rond
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(.45, Color(1, 1, 1, .55)); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1., .5); t.width = 64; t.height = 64; _rond = t; return t
static func matiere(additif: bool, lum := 1.) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.albedo_texture = rond(); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.albedo_color = Color(lum, lum, lum)
	if additif: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m
static func particules(n: int, vie: float, taille: float, c0: Color, c1: Color, additif: bool, lum := 1.) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = vie; var q := QuadMesh.new(); q.size = Vector2.ONE * taille; q.material = matiere(additif, lum); p.mesh = q; var g := Gradient.new(); g.set_color(0, c0); g.set_color(1, c1); p.color_ramp = g; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return p
## Le feu grégeois brûle vert et longtemps là où il tombe.
func feu_vert(b: Vector3) -> void:
	for k in 7: var a := k * TAU / 7.; var f := flamme(b + Vector3(cos(a), 0, sin(a)) * (2.4 if k else 0.), 1.9, true); add_child(f); get_tree().create_timer(2.6 + k * .15).timeout.connect(func(): f.emitting = false; get_tree().create_timer(1.).timeout.connect(f.queue_free))
static func flamme(pos: Vector3, ech := 1., vert := false) -> CPUParticles3D:
	var p := particules(20, .75, .62 * ech, Color(1, .62, .2, .85) if not vert else Color(.45, 1, .55, .85), Color(.9, .12, .02, 0) if not vert else Color(.02, .6, .3, 0), true, 1.7); p.position = pos; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = .26 * ech; p.direction = Vector3.UP; p.spread = 12.; p.gravity = Vector3(0, 1.6, 0); p.initial_velocity_min = .7 * ech; p.initial_velocity_max = 1.7 * ech; var c := Curve.new(); c.add_point(Vector2(0, .55)); c.add_point(Vector2(.3, 1.)); c.add_point(Vector2(1, .1)); p.scale_amount_curve = c; p.visibility_range_end = 70.; return p
func _tir(p: CPUParticles3D, pos: Vector3, dir: Vector3, v: float, ouv: float, grav := 9.) -> void:
	p.position = pos; p.one_shot = true; p.explosiveness = .95; p.direction = dir; p.spread = ouv; p.gravity = Vector3(0, -grav, 0); p.initial_velocity_min = v * .35; p.initial_velocity_max = v; p.scale_amount_min = .4; p.scale_amount_max = 1.2; add_child(p); p.emitting = true; get_tree().create_timer(p.lifetime + .4).timeout.connect(p.queue_free)
func etincelles(pos: Vector3, dir := Vector3.UP, n := 16) -> void: _tir(particules(n, .38, .075, Color(1, .85, .5), Color(1, .35, .05, 0), true, 2.6), pos, dir, 8., 55.); _eclair(pos, Color(.8, .55, .28), .3)
func eclats(pos: Vector3, c: Color, n := 12) -> void: _tir(particules(n, .6, .12, c, Color(c, 0), false), pos, Vector3.UP, 5.2, 60., 13.)
func poussiere(pos: Vector3, n := 8, t := .7) -> void: _tir(particules(n, .9, t, Color(.62, .55, .44, .3), Color(.62, .55, .44, 0), false), pos, Vector3.UP, 1.4, 80., -.4)
func impact(pos: Vector3, dir: Vector3) -> void: _tir(particules(12, .42, .1, Color(.42, .03, .02, .95), Color(.25, .01, .01, 0), false), pos, dir, 5., 42., 12.); _eclair(pos, Color(.7, .55, .4), .2)
func _eclair(pos: Vector3, c: Color, t: float) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * t * 2.; var mm := matiere(true, 2.); mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mm.albedo_color = c * 2.; q.material = mm; m.mesh = q; m.position = pos; add_child(m); var w := create_tween().set_parallel(); w.tween_property(m, "scale", Vector3.ONE * 1.7, .1); w.tween_property(mm, "albedo_color", Color(0, 0, 0, 0), .12); w.chain().tween_callback(m.queue_free)
func texte(pos: Vector3, t: String, c: Color, grand := 1.) -> void:
	var l := Label3D.new(); l.text = t; l.font = Habillage.gras(); l.font_size = 64; l.outline_size = 16; l.outline_modulate = Color(0, 0, 0, .75); l.modulate = c; l.pixel_size = .0052 * grand; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position = pos + Vector3(randf_range(-.25, .25), 0, randf_range(-.25, .25)); add_child(l); l.scale = Vector3.ONE * .4
	var w := create_tween(); w.tween_property(l, "scale", Vector3.ONE * 1.15, .09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); w.tween_property(l, "scale", Vector3.ONE, .08); w.parallel().tween_property(l, "position:y", pos.y + 1.1, .7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); w.tween_property(l, "modulate:a", 0., .25); w.parallel().tween_property(l, "outline_modulate:a", 0., .25); w.tween_callback(l.queue_free)
func fleche(a: Vector3, b: Vector3, feu := false) -> void:
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .018; c.bottom_radius = .018; c.height = .85; c.radial_segments = 4; c.rings = 0; c.material = Materiaux.uni(Color(.5, .38, .24)); m.mesh = c; add_child(m); if feu: var f := flamme(Vector3(0, .4, 0), .4); m.add_child(f)
	var d := a.distance_to(b); var h := d * .07; var pas := func(t: float) -> void: var p := a.lerp(b, t) + Vector3.UP * sin(t * PI) * h; var q := a.lerp(b, t + .02) + Vector3.UP * sin((t + .02) * PI) * h; m.position = p; m.basis = Basis(Quaternion(Vector3.UP, (q - p).normalized()))
	pas.call(0.); var w := create_tween(); w.tween_method(pas, 0., 1., d / 34.); w.tween_interval(.8); w.tween_callback(m.queue_free)
func boulet(a: Vector3, b: Vector3, duree: float, vert := false) -> void:
	var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .55; s.height = 1.; s.radial_segments = 9; s.rings = 5; s.material = Materiaux.de("taille"); m.mesh = s; add_child(m); m.add_child(flamme(Vector3.ZERO, 1.5, vert)); var cible := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 4.7; t.outer_radius = 5.; var mt := matiere(true, 1.5); mt.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; mt.albedo_texture = null; mt.albedo_color = Color(1, .25, .08); t.material = mt; cible.mesh = t; cible.position = b + Vector3(0, .15, 0); add_child(cible)
	var w := create_tween(); w.tween_method(func(k: float): m.position = a.lerp(b, k) + Vector3.UP * sin(k * PI) * 32.; m.rotation.x = k * 14.; cible.scale = Vector3(1. + .08 * sin(k * 40.), 1, 1. + .08 * sin(k * 40.)), 0., 1., duree); w.tween_callback(func(): m.queue_free(); cible.queue_free(); explosion(b); if vert: feu_vert(b))
## Gerbe d'or quand une unité ou un bâtiment change de niveau.
func eclat_niveau(pos: Vector3, large := .5) -> void:
	var p := particules(26, .9, .1, Color(1, .85, .4), Color(1, .55, .1, 0), true, 2.2); p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = large; _tir(p, pos + Vector3(0, .5, 0), Vector3.UP, 3.2, 30., -1.5)
func explosion(b: Vector3) -> void:
	poussiere(b + Vector3(0, .5, 0), 22, 2.8); eclats(b + Vector3(0, .4, 0), Color(.4, .33, .26), 34); etincelles(b + Vector3(0, .6, 0), Vector3.UP, 26); Sons.ici("ecroulement", b, 5.)
