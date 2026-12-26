class_name Panneau extends PanelContainer
## Le grand livre du royaume : une page de parchemin dans son cadre de bois ferré, et des lanières de cuir pour changer de page.
const ONGLETS := [["chateau", "Château", "Tab"], ["domaine", "Domaine", "R"], ["arbre", "Savoirs", "T"], ["journal", "Quêtes", "J"]]
const TAILLE := Vector2(1364, 680)

var partie
var hud
var onglet := "chateau"
var arbre := ArbreSavoirs.new()
var journal := Journal.new()
var domaine := PageDomaine.new()
var chateau := PageChateau.new()
var consigne := Label.new()    # rappel du didacticiel, sur la traverse du bas
var pages := {}
var boutons := {}
var res := {}
var _t := 0.

func preparer(p, h) -> void:
	partie = p; hud = h; visible = false; mouse_filter = MOUSE_FILTER_STOP
	var s := Piece.new(); var c := Habillage.piece("cadre"); s.image = c.image; s.marges = c.marges; s.deborde = c.deborde; s.fond = Habillage.matiere("page"); s.retrait = 8.
	s.content_margin_left = 98.; s.content_margin_right = 98.; s.content_margin_top = 38.; s.content_margin_bottom = 84.; add_theme_stylebox_override("panel", s)
	var v := Habillage.pile(true, 10); add_child(v); var barre := Habillage.pile(false, 7); barre.custom_minimum_size.y = 58; v.add_child(barre)
	for o in ONGLETS: barre.add_child(_laniere(o))
	var e := Habillage.espace(); e.size_flags_horizontal = SIZE_EXPAND_FILL; barre.add_child(e); var r: Control = hud.rangee_reserves(res); r.size_flags_vertical = SIZE_SHRINK_END; barre.add_child(r)
	var f := Button.new(); f.custom_minimum_size = Vector2(44, 44); f.size_flags_vertical = SIZE_SHRINK_END; f.tooltip_text = "Fermer (Échap)"
	for n in ["normal", "hover", "pressed"]: f.add_theme_stylebox_override(n, Habillage.vide())
	f.draw.connect(func(): f.draw_texture_rect(Habillage.matiere("sceau_rouge"), Rect2(Vector2.ZERO, f.size), false, Color(1.25, 1.2, 1.1) if f.is_hovered() else Color.WHITE); for q in [[7., Color(.2, .02, .01, .8)], [3.6, Habillage.CLAIR]]: for x in [[15, 15, 29, 29], [29, 15, 15, 29]]: f.draw_line(Vector2(x[0], x[1]), Vector2(x[2], x[3]), q[1], q[0], true))
	Habillage._sonner(f, func(): hud.basculer_panneau(onglet)); barre.add_child(f)
	pages.chateau = chateau; chateau.preparer(partie, hud); pages.domaine = domaine; domaine.preparer(partie, hud); pages.arbre = arbre; arbre.preparer(partie); pages.journal = journal; journal.preparer(partie, hud)
	for k in pages: pages[k].custom_minimum_size = TAILLE; pages[k].visible = false; v.add_child(pages[k])
	# la consigne du didacticiel est clouée sur le bois
	var bas := Control.new(); bas.mouse_filter = MOUSE_FILTER_IGNORE; add_child(bas); var et := Habillage.support("etiquette", .46); consigne = Habillage.label("", 19, Habillage.VERMILLON, Habillage.gras()); et.add_child(consigne); bas.add_child(et)
	bas.draw.connect(func(): et.visible = consigne.text != ""; et.reset_size(); et.position = Vector2((bas.size.x - et.size.x) / 2., bas.size.y + 34. + (46. - et.size.y) / 2.)); set_meta("bas", bas)
func _laniere(o: Array) -> Button:
	var b := Button.new(); b.text = o[1]; b.custom_minimum_size = Vector2(158, 58); b.add_theme_font_override("font", Habillage.titre()); b.add_theme_font_size_override("font_size", 26); Habillage._sonner(b, func(): ouvrir(o[0])); boutons[o[0]] = b
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT; var t := Habillage.touche(o[2], 14); b.add_child(t); t.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); t.grow_horizontal = GROW_DIRECTION_BEGIN; t.offset_right = -14; t.offset_left = -14; t.offset_top = -14; t.offset_bottom = -14
	b.draw.connect(func(): b.draw_texture_rect(Habillage.matiere("clou"), Rect2(b.size.x / 2. - 8., -4, 17, 17), false)); return b

func ouvrir(o: String) -> void:
	onglet = o
	for k in pages: pages[k].visible = k == o
	for k in boutons:
		var a: bool = k == o
		for n in ["normal", "hover", "pressed", "hover_pressed"]: boutons[k].add_theme_stylebox_override(n, Habillage.piece("onglet_actif" if a else "onglet", .5, Color(1.3, 1.25, 1.15) if n == "hover" and not a else Color.WHITE))
		boutons[k].add_theme_color_override("font_color", Habillage.OR if a else Habillage.GRIS); boutons[k].custom_minimum_size.y = 58 if a else 50; boutons[k].size_flags_vertical = SIZE_SHRINK_BEGIN
	_t = 0.; maj()
func maj() -> void:
	hud.ecrire_reserves(res)
	if pages[onglet].has_method("maj"): pages[onglet].maj()
func _process(d: float) -> void:
	if not visible: return
	get_meta("bas").queue_redraw(); _t -= d
	if _t <= 0.: _t = .25; maj()
