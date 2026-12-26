extends Control
## Menu principal : des planches pendues à leurs chaînes devant la forteresse, et des feuilles de parchemin pour le détail.
var page: Control
var fond: TextureRect
var etat_: Label
var _t := 0.
func _ready() -> void:
	if Donnees.reglages.intro == 0 and not Donnees.has_meta("sans_souris") and DisplayServer.get_name() != "headless": _histoire(); return      # au tout premier lancement, l'histoire d'abord
	theme = Habillage.theme(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Sons.menu(); Sons.ambiance(0.); Habillage.camp = 0
	fond = TextureRect.new()
	if ResourceLoader.exists("res://ui/fond_menu.jpg"): fond.texture = load("res://ui/fond_menu.jpg")
	fond.set_anchors_preset(PRESET_FULL_RECT); fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; add_child(fond)
	var g := Gradient.new(); g.set_color(0, Color(.05, .03, .02, .62)); g.set_color(1, Color(.05, .03, .02, 0.)); g.add_point(.4, Color(.05, .03, .02, .3)); var t := GradientTexture2D.new(); t.gradient = g; var v := TextureRect.new(); v.texture = t; v.set_anchors_preset(PRESET_FULL_RECT); v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v)
	var ti := Habillage.dessin(Habillage.matiere("titre"), 660, 136); add_child(ti); ti.position = Vector2(56, 34)
	Donnees.reglages.didacticiel = false; Reseau.pret.connect(_jouer_duel); Reseau.echec.connect(func(m): _accueil(); _dire(m)); _accueil()
func _histoire() -> void: set_process(false); Reseau.fermer(); get_tree().change_scene_to_file.call_deferred("res://scenes/cinematique.tscn")
func _process(d: float) -> void: _t += d; var k := 1.05 + .035 * sin(_t * .08); fond.pivot_offset = size / 2.; fond.scale = Vector2.ONE * k
func _vider() -> void:
	if page: page.queue_free()
	etat_ = Habillage.label("", 20, Habillage.VERMILLON, Habillage.gras())
func _dire(t: String) -> void: etat_.text = t; etat_.visible = t != ""

## L'accueil : les planches se suivent, reliées par des chaînes.
func _accueil() -> void:
	_vider(); var v := Habillage.pile(true, 0); page = v; add_child(v); v.position = Vector2(112, 182)
	var et := Habillage.support("etiquette", .56, Color.WHITE, 16.); et.add_child(Habillage.para("Une vallée, deux châteaux, aucune frontière. Tout ce dont tu as besoin pousse aussi chez l'autre.", 19, Habillage.ENCRE, 440., Habillage.italique())); v.add_child(et)
	for b in [["Didacticiel" if Donnees.reglages.appris == 1 else "Didacticiel : commence ici", _apprendre], ["Contre l'ordinateur", _solo], ["Créer un duel à deux", _creer], ["Rejoindre avec un code", _rejoindre], ["Revoir l'histoire", _histoire], ["Commandes", _commandes], ["Réglages", _reglages], ["Quitter", func(): get_tree().quit()]]:
		var c := Control.new(); c.custom_minimum_size = Vector2(400, 20); c.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(c); c.draw.connect(func(): for x in [62., 392.]: c.draw_texture_rect_region(Habillage.matiere("chaine"), Rect2(x, -12, 25, 45), Rect2(0, 29, 50, 104)))
		var p := Habillage.bouton(b[0], b[1], 440.); p.custom_minimum_size.y = 53; p.add_theme_font_size_override("font_size", 23); v.add_child(p)
	etat_.add_theme_color_override("font_color", Habillage.CLAIR); Habillage.ombre(etat_, 7); v.add_child(etat_)
## Une feuille de parchemin, avec son titre enluminé.
func _page(titre: String, sous := "", larg := 520.) -> BoxContainer:
	_vider(); var f := Habillage.support("feuille", .8, Color.WHITE, 42.); page = f; add_child(f); f.position = Vector2(76, 176); var v := Habillage.pile(true, 12); v.custom_minimum_size.x = larg; f.add_child(v); v.add_child(Habillage.entete(titre, "", 42))
	if sous != "": v.add_child(Habillage.para(sous, 20, Habillage.ENCRE, larg))
	v.add_child(Habillage.filet(minf(larg, 460.))); return v
func _fin(v: BoxContainer) -> void:
	v.add_child(etat_); etat_.visible = etat_.text != ""; v.add_child(Habillage.bouton("Retour", func(): Reseau.fermer(); _accueil(), 340.))
	for b in v.get_children(): if b is Button: b.size_flags_horizontal = SIZE_SHRINK_BEGIN; b.custom_minimum_size.x = 380
func _apprendre() -> void: Donnees.reglages.merge({"didacticiel": true, "mode": "bot", "graine": 7}, true); Reseau.fermer(); _lancer()
func _solo() -> void:
	var v := _page("Contre l'ordinateur", "Il suit les mêmes règles que toi : il mine, pille, espionne et assiège."); var i := 0
	for n in ["Facile", "Normal", "Difficile"]:
		var k := i; i += 1; v.add_child(Habillage.bouton(n, func(): Donnees.reglages.niveau = k; Donnees.appliquer(); Donnees.reglages.mode = "bot"; Donnees.reglages.graine = randi() % 100000; Reseau.fermer(); _lancer()))
	_fin(v)
func _creer() -> void:
	if not Reseau.heberger(): _dire("Impossible d'ouvrir la partie : une autre tourne déjà sur ce PC."); return
	var v := _page("Ton code", "Donne-le à l'autre joueur. Vous devez être sur le même réseau (même box), ou sur ce même PC."); v.add_child(Habillage.label(Reseau.code, 66, Habillage.VERMILLON, Habillage.gras())); v.add_child(Habillage.bouton("Copier le code", func(): DisplayServer.clipboard_set(Reseau.code); _dire("Code copié"))); _fin(v); _dire("En attente d'un adversaire…")
func _rejoindre() -> void:
	var v := _page("Rejoindre un duel", "Tape le code affiché chez l'autre joueur."); var c := LineEdit.new(); c.placeholder_text = "ABCD-EFGH"; c.max_length = 9; c.custom_minimum_size = Vector2(360, 72); c.size_flags_horizontal = SIZE_SHRINK_BEGIN; v.add_child(c)
	var f := func() -> void:
		if Reseau.rejoindre(c.text): _dire("Connexion…")
		else: _dire("Ce code n'est pas valable, vérifie les lettres."); Sons.ui("refus")
	c.text_submitted.connect(func(_x): f.call()); v.add_child(Habillage.bouton("Rejoindre", f)); _fin(v); c.grab_focus()
func _commandes() -> void: var v := _page("Commandes", "", 860.); v.add_child(Habillage.tableau_touches()); _fin(v)
func _reglages() -> void: var v := _page("Réglages", "", 560.); v.add_child(Habillage.reglages(func(): pass)); _fin(v)
func _jouer_duel() -> void: Donnees.reglages.mode = "duel"; _lancer()
func _lancer() -> void:
	if page: page.queue_free(); page = null
	var b := Habillage.support("banderole", .9); b.add_child(Habillage.label("La vallée s'éveille…", 40, Habillage.VERMILLON, Habillage.titre())); add_child(b); b.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); b.position += Vector2(80, -170); await get_tree().process_frame; await get_tree().process_frame; get_tree().change_scene_to_file("res://scenes/partie.tscn")
