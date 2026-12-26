class_name Minicarte extends Control
## Carte de la vallée dessinée à la plume : forêts, chemins, frontières lavées aux couleurs des deux camps. Ton château est toujours à gauche.
const N := 256
var partie
var signaux := []
var fond: TextureRect
var sens := 1.
func preparer(p) -> void:
	partie = p; sens = 1. if p.moi == 0 else -1.; add_to_group("carte_ui"); mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true
	fond = TextureRect.new(); fond.texture = _dessiner(p.carte); fond.set_anchors_preset(PRESET_FULL_RECT); fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; fond.show_behind_parent = true; fond.mouse_filter = MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/minicarte.gdshader"); m.set_shader_parameter("fond", fond.texture); m.set_shader_parameter("frontieres", p.carte.frontieres); m.set_shader_parameter("retourne", float(sens < 0.))
	for e in 2: m.set_shader_parameter("camp%d" % e, Habillage.CAMP[e])
	fond.material = m; add_child(fond)
## Le fond est calculé à moitié de sa taille, puis les arbres et les rochers sont tamponnés dessus.
func _dessiner(c: Carte) -> ImageTexture:
	var n := N / 2; var im := Image.create(n, n, false, Image.FORMAT_RGBA8); var peau := Habillage.matiere("page").get_image(); peau.decompress(); peau.resize(N, N, Image.INTERPOLATE_BILINEAR); var bois := []
	for j in n:
		for i in n:
			var x := ((i + .5) / n * 232. - 116.) * sens; var z := ((j + .5) / n * 232. - 116.) * sens; var k := peau.get_pixel(i + n / 2, j + n / 2) * 1.04; var pente := c.normale(x, z); k = k.lerp(Color(.47, .34, .20), clampf((1. - pente.y) * 2.2 - .06 + pente.x * sens * .28, 0., .62))
			var f := c.foret(x, z); k = k.lerp(Color(.60, .62, .38), f * .42)
			if f > .55: bois.append(Vector2i(i, j))
			var d := c.dist_route(Vector2(x, z)); k = k.lerp(Color(.95, .88, .70), smoothstep(2.6, 1.2, d) * .9).lerp(Color(.34, .21, .11), smoothstep(1.1, .2, absf(d - 2.5)) * .6); k.a = 1.; im.set_pixel(i, j, k)
	im.resize(N, N, Image.INTERPOLATE_CUBIC); var g := RandomNumberGenerator.new(); g.seed = 5; var pris := {}; var sapin := Habillage.matiere("sapin").get_image(); sapin.decompress(); sapin.convert(Image.FORMAT_RGBA8); sapin.resize(13, 13, Image.INTERPOLATE_LANCZOS); bois.sort_custom(func(a, b): return a.y < b.y)
	for b in bois:
		var q := Vector2i(b.x / 4, b.y / 4)
		if pris.has(q): continue
		pris[q] = true; im.blend_rect(sapin, Rect2i(0, 0, 13, 13), Vector2i(b.x * 2 - 6 + g.randi_range(-2, 3), b.y * 2 - 8 + g.randi_range(-1, 2)))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func signaler(p: Vector3, alerte: bool) -> void: signaux.append([p, 5., alerte])
func pt(p: Vector3) -> Vector2: return (Vector2(p.x, p.z) * sens / 196. + Vector2(.5, .5)) * size
func _process(d: float) -> void:
	for s in signaux.duplicate():
		s[1] -= d
		if s[1] <= 0.: signaux.erase(s)
	queue_redraw()
func _pion(q: Vector2, r: float, c: Color) -> void: draw_circle(q, r + 1.3, Habillage.ENCRE); draw_circle(q, r, c)
func _losange(q: Vector2, r: float, c: Color) -> void:
	for d in [[r + 1.6, Habillage.ENCRE], [r, c]]: draw_colored_polygon([q + Vector2(0, -d[0]), q + Vector2(d[0], 0), q + Vector2(0, d[0]), q + Vector2(-d[0], 0)], d[1])
func _draw() -> void:
	if not partie or partie.heros.size() < 2: return
	var moi: int = partie.moi; var h: Heros = partie.heros[moi]; var voit: bool = partie.a_savoir(moi, "oeil"); var vif := [Color("c8402c"), Color("3a6fb4")]
	draw_texture_rect(Habillage.matiere("rose"), Rect2(size.x - 40., 6, 34, 34), false, Color(1, 1, 1, .7))
	for c in partie.carte.cercles_anciens: draw_arc(pt(c), 6., 0, TAU, 12, Color(Habillage.ENCRE, .7), 2.4, true)
	for g in partie.carte.gisements:
		var q := pt(g.pos); _losange(q, 4.6 if g.niv < 2 or g.eq < 0 else 5.6, {"bois": Color("9a6232"), "pierre": Color("d9d2c0"), "fer": Color("75838c"), "or": Color("efb93a")}[g.type])
		if g.eq == moi and g.alarme > 0.: draw_arc(q, 9. + 2. * sin(Time.get_ticks_msec() * .01), 0, TAU, 20, Habillage.VERMILLON, 2.4, true)
	for e in 2: draw_texture_rect(Habillage.matiere("ecu_%d" % e), Rect2(pt(partie.pos_donjon(e)) - Vector2(12, 14), Vector2(24, 28)), false)
	for b in partie.batiments.values():
		if b.type == "piege" and b.eq != moi and not voit: continue
		var q := pt(b.pos)
		if b.type == "etendard": draw_colored_polygon([q + Vector2(-1, -9), q + Vector2(9, -5.5), q + Vector2(-1, -2)], Habillage.ENCRE); draw_colored_polygon([q + Vector2(0, -7.6), q + Vector2(6.6, -5.4), q + Vector2(0, -3.4)], vif[b.eq]); draw_line(q + Vector2(0, -9), q + Vector2(0, 4), Habillage.ENCRE, 1.8)
		else: draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Habillage.ENCRE)
	for u in partie.unites.values():
		if u.eq == 2 and u.type != "caravane": continue
		if u.eq == 3: _pion(pt(u.position), 1.9, Color("4d3423")); continue
		if u.eq == 2: _losange(pt(u.position), 5., Color("ffd45e"))
		elif u.eq == moi or voit or (u.visible and u.position.distance_to(h.position) < 45.) or partie.carte.camp_en(u.position) == moi and u.type != "espion":
			if u.type == "ouvrier": _pion(pt(u.position), 1.2, vif[u.eq].lightened(.45))
			elif u.type == "charrette": draw_rect(Rect2(pt(u.position) - Vector2(3.4, 2.6), Vector2(6.8, 5.2)), Habillage.ENCRE); draw_rect(Rect2(pt(u.position) - Vector2(2.2, 1.4), Vector2(4.4, 2.8)), vif[u.eq].lightened(.3))
			else: _pion(pt(u.position), 2.1, vif[u.eq])
	_quete(partie.quetes.vallee)
	var adv: Heros = partie.heros[1 - moi]
	if adv.vivant(): _pion(pt(adv.position), 4.6, vif[1 - moi].lightened(.15)); draw_circle(pt(adv.position), 1.6, Color("ffe08a"))
	var q := pt(h.position); var a: float = -partie.cam.lacet + (0. if sens > 0. else PI); var f := func(v: Vector2) -> Vector2: return q + v.rotated(a)
	draw_colored_polygon([q, f.call(Vector2(-17, -34)), f.call(Vector2(17, -34))], Color(1, .97, .85, .35))
	for z in [[1.45, Habillage.ENCRE], [1., Color("ffe9a8")]]: draw_colored_polygon([f.call(Vector2(0, -9) * z[0]), f.call(Vector2(6, 6) * z[0]), f.call(Vector2(0, 3) * z[0]), f.call(Vector2(-6, 6) * z[0])], z[1])
	for s in signaux: var t := fmod(s[1] * 1.2, 1.); draw_arc(pt(s[0]), lerpf(24., 5., t), 0, TAU, 24, Color(Habillage.VERMILLON if s[2] else Color("b9801c"), t), 3., true)
## Une croix rouge qui bat, comme sur une carte au trésor.
func _quete(v: Dictionary) -> void:
	if v.is_empty(): return
	var q := pt(v.pos); var r := 7.5 + 1.5 * sin(Time.get_ticks_msec() * .006)
	for z in [[7., Color("f6e7bf")], [4., Color("c02818")]]: for d in [Vector2(1, 1), Vector2(1, -1)]: draw_line(q - d * r, q + d * r, z[1], z[0], true)
