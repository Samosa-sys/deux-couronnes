class_name Habillage
## L'atelier de l'interface : parchemin, bois, fer forgé, cire et encres.
## Les matières viennent de blender/scripts/interface.py et outils/enluminures.py, les gravures de tests/gravures.gd et outils/gravures.py.
const M := "res://ui/matieres/"
const G := "res://ui/gravures/"
# sur le parchemin
const ENCRE := Color("2b190f"); const SEPIA := Color("6f4f33"); const VERMILLON := Color("9c2b1c"); const SINOPLE := Color("3f5f2c"); const AZUR := Color("264b80"); const OCRE := Color("8a5712")
# sur le bois ou par-dessus la vallée
const CLAIR := Color("f3e6c8"); const OR := Color("e6b95f"); const GRIS := Color("c4b08c")
const CAMP := [Color("9c2b1c"), Color("264b80")]
## Nom : [marges de l'image (gauche, haut, droite, bas), place du contenu à l'écran (idem), débord].
const PIECES := {
	"cadre": [Vector4(250, 250, 250, 250), Vector4(60, 60, 60, 60), 10.], "barre": [Vector4(130, 60, 130, 60), Vector4(34, 11, 34, 11), 14.],
	"bouton": [Vector4(56, 50, 56, 50), Vector4(26, 6, 26, 8), 12.], "bouton_survol": [Vector4(56, 50, 56, 50), Vector4(26, 6, 26, 8), 12.], "bouton_presse": [Vector4(56, 50, 56, 50), Vector4(26, 8, 26, 6), 12.], "bouton_eteint": [Vector4(56, 50, 56, 50), Vector4(26, 6, 26, 8), 12.],
	"onglet": [Vector4(60, 10, 60, 72), Vector4(14, 6, 14, 12), 12.], "onglet_actif": [Vector4(60, 10, 60, 72), Vector4(14, 6, 14, 12), 12.],
	"feuille": [Vector4(56, 56, 56, 60), Vector4(20, 16, 20, 18), 18.], "feuille_b": [Vector4(56, 56, 56, 60), Vector4(20, 16, 20, 18), 18.], "etiquette": [Vector4(44, 40, 44, 44), Vector4(14, 5, 14, 7), 15.],
	"touche": [Vector4(26, 24, 26, 28), Vector4(9, 1, 9, 6), 6.], "banderole": [Vector4(196, 60, 196, 80), Vector4(120, 20, 120, 44), 0.],
	"carte": [Vector4(36, 36, 36, 36), Vector4(16, 12, 16, 12), 0.], "carte_survol": [Vector4(36, 36, 36, 36), Vector4(16, 12, 16, 12), 0.], "carte_eteint": [Vector4(36, 36, 36, 36), Vector4(16, 12, 16, 12), 0.], "carte_fait": [Vector4(36, 36, 36, 36), Vector4(16, 12, 16, 12), 0.],
	"jauge": [Vector4(58, 30, 58, 30), Vector4.ZERO, 6.]}
## Les noms courts utilisés par les règles du jeu, et la gravure qui va avec.
const GRAVURES := {"etendard": "etendard_1", "piege": "piege_1", "palissade": "palissade_1", "tour_guet": "tour_guet_1", "lancier": "lancier_1", "archer": "archer_1", "espion": "espion_1", "ouvrier": "ouvrier_1", "bouclier": "lancier_2", "rempart": "mur_2", "charrette": "charrette_1"}
static var camp := 0             # le camp du joueur : ses gravures portent ses couleurs
static var _cache := {}

static func _garder(c: String) -> Resource:
	if not _cache.has(c): _cache[c] = load(c)
	return _cache[c]
static func matiere(n: String) -> Texture2D: return _garder(M + n + (".jpg" if n == "page" else ".png"))
## Une gravure coloriée aux couleurs d'un camp ; « encre » : le trait seul, pas encore peint.
static func image(n: String, eq := -1, encre := false) -> Texture2D:
	n = n.trim_prefix("savoirs/"); n = GRAVURES.get(n, n); var e := camp if eq < 0 else eq; var fin := "_encre.png" if encre else ".png"
	var c := G + "%s_%d%s" % [n, e, fin]
	if not _cache.has(c) and not ResourceLoader.exists(c): c = G + n + "_0" + fin
	return _garder(c) if _cache.has(c) or ResourceLoader.exists(c) else null
static func titre() -> Font: return _garder("res://ui/polices/Z003-MediumItalic.otf")
static func texte_() -> Font: return _garder("res://ui/polices/P052-Roman.otf")
static func gras() -> Font: return _garder("res://ui/polices/P052-Bold.otf")
static func italique() -> Font: return _garder("res://ui/polices/P052-Italic.otf")

static func piece(n: String, ech := .5, teinte := Color.WHITE, contenu := -1.) -> Piece:
	var cle := "p_%s_%.3f_%s_%.0f" % [n, ech, teinte.to_html(), contenu]
	if _cache.has(cle): return _cache[cle]
	var s := Piece.new(); var d: Array = PIECES[n]; s.image = matiere(n); s.marges = d[0]; s.ech = ech; s.teinte = teinte; s.deborde = d[2]; var c: Vector4 = d[1] if contenu < 0. else Vector4.ONE * contenu
	s.content_margin_left = c.x; s.content_margin_top = c.y; s.content_margin_right = c.z; s.content_margin_bottom = c.w; _cache[cle] = s; return s
static func vide(m := 0.) -> StyleBoxEmpty: var s := StyleBoxEmpty.new(); s.set_content_margin_all(m); return s
## Un support posé à l'écran : feuille, étiquette, planche…
static func support(n: String, ech := .5, teinte := Color.WHITE, contenu := -1.) -> PanelContainer:
	var p := PanelContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", piece(n, ech, teinte, contenu)); return p

static func theme() -> Theme:
	var t := Theme.new(); t.default_font = texte_(); t.default_font_size = 19
	for e in [["normal", "bouton"], ["hover", "bouton_survol"], ["pressed", "bouton_presse"], ["hover_pressed", "bouton_presse"], ["disabled", "bouton_eteint"]]: t.set_stylebox(e[0], "Button", piece(e[1]))
	t.set_stylebox("focus", "Button", vide()); t.set_font("font", "Button", gras()); t.set_font_size("font_size", "Button", 21); t.set_constant("outline_size", "Button", 5)
	for c in [["font_color", CLAIR], ["font_hover_color", Color.WHITE], ["font_pressed_color", OR], ["font_hover_pressed_color", OR], ["font_disabled_color", Color(GRIS, .7)], ["font_outline_color", Color(.06, .03, .015, .85)]]: t.set_color(c[0], "Button", c[1])
	t.set_stylebox("panel", "PanelContainer", piece("feuille")); t.set_color("font_color", "Label", ENCRE); t.set_stylebox("separator", "HSeparator", vide())
	t.set_stylebox("normal", "LineEdit", piece("etiquette", .8, Color.WHITE, 14.)); t.set_stylebox("focus", "LineEdit", vide()); t.set_font("font", "LineEdit", gras()); t.set_font_size("font_size", "LineEdit", 34); t.set_color("font_color", "LineEdit", ENCRE); t.set_color("caret_color", "LineEdit", VERMILLON); t.set_color("font_placeholder_color", "LineEdit", Color(SEPIA, .45))
	var trait_ := StyleBoxFlat.new(); trait_.bg_color = SEPIA; trait_.set_corner_radius_all(2); trait_.content_margin_top = 4.; var plein := trait_.duplicate() as StyleBoxFlat; plein.bg_color = VERMILLON; t.set_stylebox("slider", "HSlider", trait_); t.set_stylebox("grabber_area", "HSlider", plein); t.set_stylebox("grabber_area_highlight", "HSlider", plein)
	var sc := matiere("sceau_rouge").get_image(); sc.decompress(); sc.resize(34, 34, Image.INTERPOLATE_LANCZOS); var s2 := ImageTexture.create_from_image(sc); for n in ["grabber", "grabber_highlight", "grabber_disabled"]: t.set_icon(n, "HSlider", s2)
	var ba := StyleBoxFlat.new(); ba.bg_color = Color(SEPIA, .22); ba.set_corner_radius_all(4); ba.content_margin_left = 5.; ba.content_margin_right = 5.; var po := ba.duplicate() as StyleBoxFlat; po.bg_color = Color(SEPIA, .8); t.set_stylebox("scroll", "VScrollBar", ba)
	for n in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(n, "VScrollBar", po)
	if DisplayServer.get_name() != "headless" and not _cache.has("curseur"): _cache.curseur = true; Input.set_custom_mouse_cursor(matiere("curseur").get_image(), Input.CURSOR_ARROW, Vector2(3, 3))
	return t

static func label(t: String, taille := 19, c := ENCRE, f: Font = null) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", taille); l.add_theme_color_override("font_color", c)
	if f: l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
## Un texte qui passe à la ligne tout seul.
static func para(t: String, taille := 18, c := ENCRE, larg := 0., f: Font = null) -> Label:
	var l := label(t, taille, c, f); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = larg; l.add_theme_constant_override("line_spacing", -1); return l
static func ombre(l: Label, ep := 5) -> Label: l.add_theme_constant_override("outline_size", ep); l.add_theme_color_override("font_outline_color", Color(.05, .025, .015, .8)); return l
static func _sonner(b: Button, f: Callable) -> void:
	b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(func(): Sons.ui("clic", -5.); f.call())
	b.mouse_entered.connect(func(): if not b.disabled: Sons.ui("clic", -20., 1.6))
## Une planche ferrée.
static func bouton(t: String, f: Callable, larg := 0.) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(larg, 52); _sonner(b, f); return b
## Une petite case tracée sur le parchemin : réglages, plus et moins, choix.
static func case_(t: String, f: Callable, larg := 38., haut := 34., coche := false) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(larg, haut); b.toggle_mode = coche; _sonner(b, f)
	for e in [["normal", "carte"], ["hover", "carte_survol"], ["pressed", "carte_survol"], ["hover_pressed", "carte_survol"], ["disabled", "carte_eteint"]]: b.add_theme_stylebox_override(e[0], piece(e[1], .34 if haut >= 48. else .22, Color.WHITE, 5.))
	for c in [["font_color", ENCRE], ["font_hover_color", VERMILLON], ["font_pressed_color", VERMILLON], ["font_hover_pressed_color", VERMILLON], ["font_disabled_color", Color(SEPIA, .5)], ["font_outline_color", Color.TRANSPARENT]]: b.add_theme_color_override(c[0], c[1])
	b.add_theme_font_size_override("font_size", 18); return b
static func dessin(t: Texture2D, larg: float, haut := 0.) -> TextureRect:
	var r := TextureRect.new(); r.texture = t; r.custom_minimum_size = Vector2(larg, haut if haut > 0. else larg); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return r
static func icone(n: String, t := 26.) -> TextureRect: return dessin(image(n) if n != "" else null, t)
static func sceau(c: String, t := 30.) -> TextureRect: return dessin(matiere("sceau_" + c), t)
static func pile(vertical := true, ecart := 8) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new(); b.add_theme_constant_override("separation", ecart); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; return b
static func espace(h := 0., l := 0.) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(l, h); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func filet(larg := 320.) -> TextureRect: return dessin(matiere("filet"), larg, larg * 56. / 900.)
## Une touche du clavier, et ce qu'elle fait.
static func touche(t: String, taille := 17) -> PanelContainer:
	var p := support("touche"); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; var l := label(t, taille, ENCRE, gras()); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size.x = taille * .8; p.add_child(l); return p
## Un titre de page : la première lettre est enluminée, la suite écrite à la plume.
static func entete(t: String, sous := "", taille := 40) -> BoxContainer:
	var h := pile(false, 3); var x := t.substr(0, 1).to_upper(); x = {"É": "E", "È": "E", "À": "A", "Â": "A", "Ç": "C"}.get(x, x); h.add_child(dessin(matiere("lettrine_" + x), taille * 1.5)); var v := pile(true, -6); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(label(t.substr(1), taille, ENCRE, titre())); h.add_child(v)
	if sous != "": v.add_child(label(sous, 17, SEPIA, italique()))
	return h
static func cout(c: Dictionary, res := {}, t := 17) -> HBoxContainer:
	var b := pile(false, 3)
	for k in c:
		b.add_child(icone(k, t * 1.55)); b.add_child(label(str(c[k]), t, ENCRE if res.is_empty() or res.get(k, 0) >= c[k] else VERMILLON, gras())); b.add_child(espace(0., 5.))
	return b
const TOUCHES := [["Z Q S D", "Se déplacer"], ["Maj", "Courir"], ["Espace", "Sauter"], ["Ctrl", "Roulade, pour esquiver"], ["Clic gauche", "Frapper, jusqu'à trois coups"], ["Clic molette", "Coup lourd, brise la garde"], ["Clic droit", "Lever le bouclier"], ["E", "Récolter, piller, ouvrir (maintenir)"], ["1  2  3  4", "Étendard, piège, palissade, tour"], ["Molette", "Tourner la construction"], ["Tab", "Château : armée et remparts"], ["R", "Domaine : ouvriers et exploitations"], ["T", "Arbre des savoirs"], ["J", "Journal des quêtes"], ["F  H  X", "Troupes : suivre, tenir, assaut"], ["G", "Tir de trébuchet, une fois étudié"], ["Échap", "Pause"]]
static func tableau_touches() -> GridContainer:
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 5); var n := ceili(TOUCHES.size() / 2.)
	for i in n:
		for j in [i, i + n]:
			if j < TOUCHES.size(): g.add_child(touche(TOUCHES[j][0], 16)); var l := label(TOUCHES[j][1], 18); l.custom_minimum_size.x = 282; g.add_child(l)
	return g
## Réglages, partagés entre le menu et la pause.
static func reglages(applique: Callable) -> VBoxContainer:
	var v := pile(true, 12) as VBoxContainer; var r: Dictionary = Donnees.reglages
	for d in [["Sensibilité de la souris", "sensibilite", .3, 2.5], ["Volume général", "volume", 0., 1.]]:
		var l := pile(false, 16); var n := label(d[0], 19); n.custom_minimum_size.x = 240; l.add_child(n); var s := HSlider.new(); s.min_value = d[2]; s.max_value = d[3]; s.step = .05; s.value = r[d[1]]; s.custom_minimum_size = Vector2(250, 36); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.focus_mode = Control.FOCUS_NONE; var cle: String = d[1]
		s.value_changed.connect(func(x): r[cle] = x; Donnees.appliquer(); applique.call()); l.add_child(s); v.add_child(l)
	for d in [["Qualité (prochaine partie)", "qualite", ["Légère", "Moyenne", "Haute"]], ["Netteté de la 3D", "echelle", ["60 %", "77 %", "100 %"]], ["Plein écran", "plein", ["Non", "Oui"]]]:
		var l := pile(false, 8); var n := label(d[0], 19); n.custom_minimum_size.x = 248; l.add_child(n); var g := ButtonGroup.new()
		for i in d[2].size():
			var cle: String = d[1]; var b := case_(d[2][i], func(): r[cle] = i; Donnees.appliquer(); applique.call(), 84., 40., true); b.button_group = g; b.button_pressed = r[cle] == i; l.add_child(b)
		v.add_child(l)
	return v
