class_name Marqueurs extends Control
## Médaillons flottants : où est la quête, à quelle distance. Hors de l'écran, le médaillon glisse au bord avec une flèche.
var partie
var messages: Control         # les annonces du haut de l'écran, que les médaillons contournent
var feuillets := []           # quêtes et leçon, en haut à gauche
var fixes := []               # repères du didacticiel : {pos, image (nom de gravure), texte}
const R := 27.

func preparer(p) -> void: partie = p; set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	if not partie or partie.heros.size() < 2 or partie.fini: return
	var v: Dictionary = partie.quetes.vallee
	if not v.is_empty():
		var haut := 2.6 if v.type != "cercle" else 4.2; var c := Habillage.OCRE
		if v.porteur >= 0: c = Habillage.CAMP[v.porteur]
		var p: Vector3 = v.pos
		if v.porteur == partie.moi: p = partie.pos_porte(partie.moi); haut = 5.
		_repere(p + Vector3(0, haut, 0), Habillage.image(Quetes.VALLEE[v.type].icone), c, "Rapporte-la ici" if v.porteur == partie.moi else "")
	for f in fixes: _repere(f.pos, Habillage.image(f.image), Habillage.VERMILLON, f.texte)
## Un médaillon ne passe jamais sous un feuillet ni sur une annonce : il glisse à côté.
func _eviter(q: Vector2) -> Vector2:
	for f in feuillets:
		if f.is_visible_in_tree() and f.modulate.a > .1 and f.get_global_rect().grow(R + 12.).has_point(q): q.x = f.get_global_rect().end.x + R + 14.
	if not messages or messages.get_child_count() == 0: return q
	var r := messages.get_global_rect().grow_individual(60., 30., 60., 46.); return Vector2(q.x, r.end.y) if r.has_point(q) else q
func _repere(p: Vector3, im: Texture2D, c: Color, texte: String) -> void:
	var cam: Camera3D = partie.cam; var l: float = p.distance_to(partie.heros[partie.moi].position); var q := cam.unproject_position(p); var derriere := cam.is_position_behind(p); var marge := Rect2(Vector2(70, 120), size - Vector2(140, 290)); var centre := size / 2.
	var a := clampf(l / 6. - .35, 0., 1.)
	if derriere: q = centre + (centre - q).normalized() * size.length()
	var dehors := derriere or not marge.has_point(q)
	if dehors:
		var d := q - centre
		if d.length() < 1.: d = Vector2.DOWN
		var k := minf((marge.size.x / 2.) / maxf(1., absf(d.x)), (marge.size.y / 2.) / maxf(1., absf(d.y))); q = marge.get_center() + d * k; a = 1.
		q = _eviter(q); var u := d.normalized(); var w := Vector2(-u.y, u.x)
		for z in [[3., Color(.12, .06, .03, .8)], [0., Color("e6b95f")]]: draw_colored_polygon([q + u * (47. + z[0] * 1.6), q + u * (31. - z[0]) + w * (11. + z[0]), q + u * (31. - z[0]) - w * (11. + z[0])], z[1])
	elif a <= 0.: return
	q = _eviter(q)
	var g := R * 132. / 103.; draw_circle(q + Vector2(1, 4), R, Color(0, 0, 0, .35 * a)); draw_texture_rect(Habillage.matiere("fond_clair"), Rect2(q - Vector2.ONE * g, Vector2.ONE * g * 2.), false, Color(1, 1, 1, a))
	if im: draw_texture_rect(im, Rect2(q - Vector2.ONE * R * .8, Vector2.ONE * R * 1.6), false, Color(1, 1, 1, a))
	draw_texture_rect(Habillage.matiere("rond_or"), Rect2(q - Vector2.ONE * g, Vector2.ONE * g * 2.), false, Color(1, 1, 1, a))
	var t := "%d m" % roundi(l) + ("  " + texte if texte != "" else ""); var f := Habillage.gras(); var lt := f.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, 17).x; var o := q + Vector2(-lt / 2., R + 26.)
	draw_style_box(Habillage.piece("etiquette", .3, Color(1, 1, 1, snappedf(a, .1))), Rect2(o + Vector2(-9, -17), Vector2(lt + 18, 24))); draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(c, a))
