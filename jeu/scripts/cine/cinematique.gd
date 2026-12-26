class_name Cinematique extends Node
## L'histoire du jeu : la bande dessinée, puis le film, puis le menu. Espace ou Échap passe la partie en cours.
## Elle se lance seule au premier démarrage, et depuis « Revoir l'histoire » dans le menu.
var pl := Plateau.new(); var bd: Bd; var film: Film; var musique := AudioStreamPlayer.new(); var noir := ColorRect.new(); var aide: Label; var carton: Control; var avant := {}; var etape := ""; var _passe := false; var _couche := CanvasLayer.new(); var _tb := 0.
func _ready() -> void:
	if not Donnees.has_meta("sans_souris"): Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	avant = Donnees.reglages.duplicate(); Donnees.reglages.intro = 1; Donnees.appliquer(); Sons.muet = true; Sons.tension = 0.; Bd.precharger()
	add_child(musique); _couche.layer = 20; add_child(_couche); noir.color = Color(.02, .012, .01); noir.set_anchors_preset(Control.PRESET_FULL_RECT); noir.mouse_filter = Control.MOUSE_FILTER_IGNORE; _couche.add_child(noir)
	carton = Habillage.label("Chronique de la vallée", 74, Habillage.OR, Habillage.titre()); carton.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); carton.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; carton.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _couche.add_child(carton)
	aide = Habillage.label("Espace : passer", 18, Habillage.CLAIR, Habillage.italique()); _couche.add_child(aide); aide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); aide.offset_left = -200; aide.offset_right = -28; aide.offset_top = -42; aide.offset_bottom = -14; aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; aide.modulate.a = 0.
	for k in 3: await get_tree().process_frame
	add_child(pl); pl.ouvrir(); film = Film.new(); film.preparer(pl); film.actif = false; add_child(film); film.ui.visible = false; await film.chauffer()
	_dormir(true); bd = Bd.new(); bd.actif = false; var c := CanvasLayer.new(); c.name = "Planches"; add_child(c); c.add_child(bd); for k in 2: await get_tree().process_frame
	var w := create_tween(); w.tween_property(carton, "modulate:a", 0., .8); await w.finished; carton.visible = false; aide.create_tween().tween_property(aide, "modulate:a", .5, 2.)
	etape = "bd"; noir.modulate.a = 0.; _jouer("chronique"); bd.actif = true; await _fin(bd); bd.actif = false; await _fondre(); c.queue_free(); bd = null
	_dormir(false); film.ui.visible = true; for k in 4: await get_tree().process_frame
	etape = "film"; _passe = false; noir.modulate.a = 0.; _jouer("prelude"); film.actif = true; await _fin(film); film.actif = false; await _fondre(); _quitter()
## Pendant la bande dessinée, la vallée attend sans rien calculer ni dessiner.
func _dormir(o: bool) -> void:
	pl.process_mode = Node.PROCESS_MODE_DISABLED if o else Node.PROCESS_MODE_INHERIT; get_viewport().disable_3d = o
	if o: for a in Sons.ambiances.values(): a.volume_db = -60.
func _jouer(n: String) -> void: musique.stream = load("res://assets/musique/%s.ogg" % n); musique.volume_db = -8.; musique.play()
func _fin(x) -> void: while x.actif and not _passe: await get_tree().process_frame
func _fondre() -> void:
	var w := create_tween().set_parallel(); w.tween_property(noir, "modulate:a", 1., .3); w.tween_property(musique, "volume_db", -50., .45); await w.finished; musique.stop()
## L'image suit la musique : si l'une prend du retard, l'autre la rejoint sans à-coup.
func _process(d: float) -> void:
	var x = bd if etape == "bd" else (film if etape == "film" else null)
	if x == null or not musique.playing or not x.actif: return
	_tb = musique.get_playback_position() + AudioServer.get_time_since_last_mix(); var e: float = _tb - x.t
	if absf(e) > .05 and _tb > .3: x.rappel = e if e > 1. else clampf(e, -.25 * d, .5 * d)
func _input(e: InputEvent) -> void:
	if etape != "" and (e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept")) and not e.is_echo(): _passe = true; get_viewport().set_input_as_handled()
func _quitter() -> void:
	etape = ""
	for k in ["mode", "graine", "didacticiel"]: Donnees.reglages[k] = avant[k]
	Sons.muet = false; get_viewport().disable_3d = false; get_tree().change_scene_to_file("res://scenes/menu.tscn")
