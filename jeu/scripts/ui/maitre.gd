class_name Maitre extends PanelContainer
## Le feuillet du didacticiel : la leçon, puis les choses à faire que l'on voit se cocher.
const LARG := 430.
var _lignes := []             # [étiquette, jauge ou null, fait, case à cocher]
var _v: BoxContainer
func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; add_theme_stylebox_override("panel", Habillage.piece("feuille", .5, Color.WHITE, 24.))
func montrer(numero: int, total: int, titre: String, texte: String, taches: Array, _hud) -> void:
	if _v: remove_child(_v); _v.queue_free()
	_lignes = []; _v = Habillage.pile(true, 7); _v.custom_minimum_size.x = LARG; add_child(_v)
	_v.add_child(Habillage.entete(titre, "Leçon %d sur %d" % [numero, total], 32))
	for p in texte.split("\n"): _v.add_child(Habillage.para(p, 18, Habillage.ENCRE, LARG))
	_v.add_child(Habillage.filet(300.))
	for t in taches:
		var h := Habillage.pile(false, 8); var c := Habillage.dessin(Habillage.matiere("case"), 24); c.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(c); var l := Habillage.para(t[0], 19, Habillage.VERMILLON, LARG - 34., Habillage.gras()); h.add_child(l); _v.add_child(h); var j: Jauge = null
		if t.size() > 2: j = Jauge.new(300, 9, "bronze"); j.value = 0.; _v.add_child(j)
		_lignes.append([l, j, false, c])
	var b := Habillage.pile(false, 7); b.add_child(Habillage.touche("N", 14)); b.add_child(Habillage.label("passer cette leçon", 16, Habillage.SEPIA, Habillage.italique())); _v.add_child(b); reset_size(); modulate.a = 0.; create_tween().tween_property(self, "modulate:a", 1., .25)
func avance(i: int, part: float) -> void:
	if _lignes[i][1]: _lignes[i][1].value = part
func cocher(i: int) -> void:
	if _lignes[i][2]: return
	_lignes[i][2] = true; _lignes[i][3].texture = Habillage.matiere("coche"); _lignes[i][0].add_theme_color_override("font_color", Habillage.SINOPLE)
	if _lignes[i][1]: _lignes[i][1].visible = false
	Sons.ui("piece", -7., 1.1)
