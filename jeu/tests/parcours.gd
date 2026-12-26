extends Node
## Joue comme une personne : clique dans le vrai menu, puis se sert du clavier et de la souris.
var ko := 0; var n := 0; var dossier := "/tmp"
func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		var c: Node = get_script().new(); get_tree().root.add_child.call_deferred(c); return
	for x in OS.get_cmdline_user_args(): if x.begins_with("dossier="): dossier = x.substr(8)
	Donnees.set_meta("sans_souris", true); AudioServer.set_bus_mute(0, true); await pause(.3); get_tree().change_scene_to_file("res://scenes/menu.tscn"); await pause(1.); await jouer(); print("%d controles, %d echec(s)" % [n, ko]); get_tree().quit()
func pause(s: float) -> void: await get_tree().create_timer(s).timeout
func dit(nom: String, ok: bool, info = "") -> void: n += 1; ko += int(not ok); print("ok     " if ok else "ECHEC  ", nom, "" if ok else "  %s" % str(info))
func photo(f: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dossier, f], .88)
func touche(k: int, s := .08) -> void:
	for p in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = p; Input.parse_input_event(e); if p: await pause(s)
	await pause(.05)
func souris(b: int, pos := Vector2(800, 450), s := .06) -> void:
	var m := InputEventMouseMotion.new(); m.position = pos; m.global_position = pos; Input.parse_input_event(m); await pause(.05)
	for p in [true, false]: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = p; e.position = pos; e.global_position = pos; Input.parse_input_event(e); await pause(s)
func bouton(t: String) -> bool:
	for b in get_tree().root.find_children("*", "Button", true, false):
		var lib: String = b.text; for l in b.find_children("*", "Label", true, false): lib += " " + l.text
		if b.is_visible_in_tree() and lib.strip_edges().begins_with(t): var tr: Transform2D = get_viewport().get_screen_transform() * b.get_global_transform_with_canvas(); await souris(MOUSE_BUTTON_LEFT, tr * (b.size / 2.)); await pause(.25); return true
	print("bouton absent : ", t); return false
func jouer() -> void:
	await photo("menu1"); await bouton("Commandes"); await photo("menu2"); await bouton("Retour"); await bouton("Réglages"); await photo("menu3"); await bouton("Retour"); await bouton("Rejoindre avec"); await photo("menu4"); await bouton("Retour"); await bouton("Créer un duel"); await photo("menu5"); dit("code affiche", Reseau.code.length() == 9); await bouton("Retour"); dit("attente annulee", multiplayer.multiplayer_peer is OfflineMultiplayerPeer); await bouton("Contre l'ordinateur"); await bouton("Facile"); await pause(5.)
	var p = get_tree().current_scene; dit("partie ouverte", p is Partie and p.lancee); if not p is Partie: return
	p.bot.set_physics_process(false); p.bot._stop(); var h: Heros = p.heros[0]; var s: Dictionary = p.etat[0]; var a := h.position; await touche(KEY_W, .8); dit("avancer (Z)", h.position.distance_to(a) > 2., h.position.distance_to(a)); h.position = p.carte.sol(Vector3(-24, 0, 6)); h.lacet = -PI / 2.; a = h.position; await touche(KEY_CTRL); await pause(.6); dit("roulade", h.position.distance_to(a) > 2., h.position.distance_to(a)); await touche(KEY_SPACE, .15); dit("saut", not h.au_sol); await pause(1.)
	await souris(MOUSE_BUTTON_LEFT); dit("attaque", Heros.COUPS.has(h.etat), h.etat); await pause(1.); await souris(MOUSE_BUTTON_MIDDLE); dit("coup lourd", h.etat == "attaque3", h.etat); await pause(1.3); souris(MOUSE_BUTTON_RIGHT, Vector2(800, 450), .5); await pause(.3); dit("garde", h.garde); await pause(.9)
	var g: Dictionary = p.carte.gisements.filter(func(x): return x.type == "bois")[0]; h.position = p.carte.sol(g.pos + Vector3(2.5, 0, 1.5)); p.cam.lacet = atan2(2.5, 1.5); await pause(.3); await photo("parcours_invite"); var b: int = s.res.bois; await touche(KEY_E, 2.); dit("recolte au clavier", s.res.bois > b, s.res.bois - b); await pause(.4)
	p.cam.lacet += PI; p.cam.tangage = -.35; await touche(KEY_1); await pause(.3); await photo("parcours_pose"); var hud = p.get_node("HUD"); dit("apercu", hud.cmd.pose == "etendard", hud.cmd.raison); await souris(MOUSE_BUTTON_LEFT); await pause(.5); dit("etendard bati", p.batiments.size() == 1, hud.cmd.raison); s.res.merge({"bois": 300, "fer": 300, "or": 300, "pierre": 300}, true)
	await touche(KEY_TAB); await pause(.3); dit("chateau ouvert", hud.panneau.visible); await bouton("Guerrier"); await bouton("Guerrier"); await photo("parcours_chateau"); dit("recrutement au clic", p.effectif(0) == 2, p.effectif(0)); await touche(KEY_J); await pause(.2); dit("journal des quetes", hud.panneau.onglet == "journal"); await photo("parcours_journal"); await touche(KEY_T); await pause(.2); dit("arbre des savoirs", hud.panneau.onglet == "arbre"); await bouton("Lames"); await pause(.2); await photo("parcours_arbre"); dit("recherche au clic", s.recherche == "lames", s.recherche); await touche(KEY_ESCAPE); dit("chateau ferme", not hud.panneau.visible); await touche(KEY_H); dit("ordre tenir", s.ordre == "tenir"); await touche(KEY_ESCAPE); await pause(.2); await photo("parcours_pause"); dit("pause", hud.pause.visible and not p.lancee); await bouton("Reprendre"); dit("reprise", p.lancee)
	h.position = p.carte.sol(Vector3(-20, 0, 6)); p.heros[1].position = p.carte.sol(Vector3(-17.8, 0, 6)); p.cam.lacet = -PI / 2.; await pause(.3); var v: float = p.etat[1].pv; for k in 5: await souris(MOUSE_BUTTON_LEFT); await pause(.28); if k == 2: await photo("parcours_combat")
	dit("combo au clic", p.etat[1].pv < v - 25., p.etat[1].pv); p.blesser_donjon(1, 99999.); await pause(2.); await photo("parcours_victoire"); await pause(3.5); await photo("parcours_fin"); await bouton("Rejouer"); await pause(5.); p = get_tree().current_scene; dit("nouvelle manche", p is Partie and p.temps < 8. and p.lancee); await touche(KEY_ESCAPE); await bouton("Abandonner"); await pause(1.); dit("retour au menu", get_tree().current_scene.name == "Menu")
