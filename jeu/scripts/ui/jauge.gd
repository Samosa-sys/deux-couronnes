class_name Jauge extends ProgressBar
## Une jauge d'émail dans son cadre de fer forgé. Les toutes petites n'ont qu'un filet d'encre.
var email := "sang"
var texte := ""
var retard := -1.                # valeur d'avant, qui rattrape doucement : on voit ce qu'on vient de perdre
func _init(l := 200., h := 20., e := "sang") -> void:
	email = e; show_percentage = false; custom_minimum_size = Vector2(l, h); max_value = 1.; step = .0001; value = 1.; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_horizontal = SIZE_SHRINK_BEGIN; size_flags_vertical = SIZE_SHRINK_CENTER
	for s in ["background", "fill"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
func _draw() -> void:
	var h := size.y; var petit := h < 13.; var k := h / 56.; var r := Rect2(Vector2(25, 11) * k, size - Vector2(50, 22) * k) if not petit else Rect2(Vector2.ONE, size - Vector2(2, 2))
	if not petit: draw_texture_rect(Habillage.matiere("email_fond"), r, false)
	var plein := func(v: float, c: Color, n: String) -> void: if v > .001: draw_texture_rect(Habillage.matiere("email_" + n), Rect2(r.position, Vector2(r.size.x * clampf(v, 0., 1.), r.size.y)), false, c)
	if retard > value: plein.call(retard, Color(1, .95, .85), "ivoire")
	plein.call(value, Color.WHITE, email)
	if petit: draw_rect(Rect2(Vector2.ZERO, size), Habillage.ENCRE, false, 1.6)
	else: draw_style_box(Habillage.piece("jauge", k), Rect2(Vector2.ZERO, size))
	if texte != "":
		var f := Habillage.gras(); var t := int(h * .62); var l := f.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x; var p := Vector2((size.x - l) / 2., h / 2. + t * .35)
		draw_string_outline(f, p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, t, 5, Color(.07, .03, .02, .9)); draw_string(f, p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, t, Habillage.CLAIR)
