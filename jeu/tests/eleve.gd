extends "res://tests/parcours.gd"
## Suit tout le didacticiel au clavier et à la souris, comme un joueur, sans jamais passer une leçon.
var p; var hud; var d: Didacticiel; var h: Heros
func leçon_finie(n: int) -> bool: return d.numero > n or p.fini
func attendre_que(f: Callable, s: float) -> bool:
	var t := 0.
	while t < s:
		if f.call(): return true
		await get_tree().process_frame; t += get_process_delta_time()
	return f.call()
func aller(q: Vector3, l: float) -> void:      # se place à l mètres d'un point, face à lui
	var v := (h.position - q) * Vector3(1, 0, 1); v = v.normalized() if v.length() > .1 else Vector3.RIGHT
	h.position = p.carte.sol(p.carte.pousser(q + v * l, .45, 0)); viser(q)
func viser(q: Vector3) -> void: p.cam.lacet = atan2(-(q.x - h.position.x), -(q.z - h.position.z)); h.lacet = p.cam.lacet
func batir(k: int, type: String) -> void:
	var n: int = d._batis(type); await touche(k)
	for i in 24:
		p.cam.lacet += .5; p.cam.tangage = -.4; await pause(.12)
		if hud.cmd.raison == "": await souris(MOUSE_BUTTON_LEFT); await pause(.2)
		if d._batis(type) > n: break
	if hud.cmd.pose != "": await touche(KEY_ESCAPE)
func maintenir(k: int, f: Callable, s: float) -> void:
	for appui in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = appui; Input.parse_input_event(e)
		if appui: await attendre_que(f, s)
func frapper(ou: Callable, fini: Callable, l: float, s: float) -> void:
	var t := 0.
	while not fini.call() and t < s: aller(ou.call(), l); await souris(MOUSE_BUTTON_LEFT, Vector2(800, 450), .04); await pause(.34); t += .5
func jouer() -> void:
	Donnees.reglages.appris = 0; get_tree().reload_current_scene(); await pause(.6); await photo("d_menu"); await bouton("Didacticiel"); await attendre_que(func(): return get_tree().current_scene is Partie, 8.); await pause(1.)
	p = get_tree().current_scene; hud = p.get_node("HUD"); h = p.heros[0]
	for c in p.get_children(): if c is Didacticiel: d = c
	dit("didacticiel lance", d != null); if not d: return
	var t0: float = p.temps
	if "sauter=1" in OS.get_cmdline_user_args():      # quelqu'un de pressé : N à chaque leçon
		var vues := []
		for i in 60:
			if p.fini: break
			if not d.numero in vues: vues.append(d.numero)
			await touche(KEY_N); await pause(.25)
		dit("tout passer mene a la fin", p.fini and vues.size() >= 14, vues); await pause(4.); await photo("d_saut"); return
	for n in range(1, 15):
		await attendre_que(func(): return d.numero >= n or p.fini, 8.); await pause(.5); var t: float = p.temps; await photo("d_%02d" % n); await call("_l%d" % n); await attendre_que(func(): return leçon_finie(n) or (n == 14 and p.fini), 12.); dit("lecon %d (%.0f s)" % [n, p.temps - t], leçon_finie(n), hud.panneau.consigne.text); if d.numero == n and not p.fini: await touche(KEY_N); await pause(1.)
	dit("jamais passee", not d._passer); await pause(.2); dit("didacticiel gagne en %.0f s" % (p.temps - t0), p.fini); dit("retenu comme appris", Donnees.reglages.appris == 1); await pause(5.); await photo("d_fin"); await bouton("Jouer une vraie partie"); await pause(5.); var q = get_tree().current_scene; dit("vraie partie ensuite", q is Partie and q != p and q.quetes.actif and not Donnees.reglages.didacticiel)
	await touche(KEY_ESCAPE); await bouton("Abandonner"); await pause(1.); dit("retour au menu", get_tree().current_scene.name == "Menu")
func _l1() -> void:
	await touche(KEY_W, 1.3)
	for i in 12: p.cam.lacet += .14; await pause(.05)      # la souris n'est pas capturée pendant l'essai ; tests/souris.gd vérifie ce lien
	Input.parse_input_event(_t(KEY_W, true)); Input.parse_input_event(_t(KEY_SHIFT, true)); await pause(1.3); Input.parse_input_event(_t(KEY_W, false)); Input.parse_input_event(_t(KEY_SHIFT, false)); await pause(.3); await touche(KEY_CTRL)
func _t(k: int, a: bool) -> InputEventKey: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = a; return e
func _l2() -> void: aller(d._bois.pos, 2.3); await pause(.3); await maintenir(KEY_E, func(): return leçon_finie(2) or hud.panneau.consigne.text == "", 9.)
func _l3() -> void: await touche(KEY_ENTER)
func _l4() -> void: aller(d._bois.pos, 4.); await batir(KEY_1, "etendard")
func _l5() -> void:
	await touche(KEY_R); await pause(.5); await photo("d_05b"); var pd = hud.panneau.domaine
	for k in 6:
		if hud.panneau.consigne.text.begins_with("Demande"): await clic(pd.plus); await pause(.4)
	await pause(.4); await photo("d_05c"); await clic(pd.agrandir[d._bois.id]); await pause(.5); await photo("d_05d"); await touche(KEY_ESCAPE)
func clic(b: Button) -> void: await souris(MOUSE_BUTTON_LEFT, get_viewport().get_screen_transform() * b.get_global_transform_with_canvas() * (b.size / 2.))
func _l6() -> void: aller(hud.reperes.fixes[0].pos, 5.); await batir(KEY_2, "piege")
func _l7() -> void:
	var id: int = d._soldat.id; await attendre_que(func(): return not p.unites.has(id) or not p.unites[id].has_meta("docile"), 25.); await photo("d_07b"); await frapper(func(): return p.unites[id].position, func(): return not p.unites.has(id), 1.7, 20.); await souris(MOUSE_BUTTON_RIGHT, Vector2(800, 450), .5)
func _l8() -> void: aller(d._bois.pos, 5.); await batir(KEY_3, "palissade"); await batir(KEY_4, "tour_guet")
func _l9() -> void: await touche(KEY_TAB); await pause(.4); await photo("d_09b"); await bouton("Guerrier"); await bouton("Guerrier"); await pause(.3); await touche(KEY_ESCAPE)
func _l10() -> void: await touche(KEY_H); await pause(.3); await touche(KEY_F); await pause(.3); await touche(KEY_R); await pause(.5); await photo("d_10b"); await clic(hud.panneau.domaine.gardes[d._bois.id]); await pause(.5); await touche(KEY_ESCAPE)
func _l11() -> void: await touche(KEY_T); await pause(.4); await photo("d_11b"); await bouton("Lames"); await attendre_que(func(): return "lames" in d.moi.savoirs, 9.); await pause(.3); await touche(KEY_ESCAPE)
func _l12() -> void:
	await touche(KEY_TAB); await pause(.3); await bouton("Espion"); await touche(KEY_ESCAPE); await pause(.6); var g: Vector3 = hud.reperes.fixes[0].pos; await photo("d_12b"); aller(g, 2.4); await pause(.3); await maintenir(KEY_E, func(): return d.moi.pilles >= 40 or hud.reperes.fixes[0].texte.begins_with("Étendard"), 10.); await pause(.3); await photo("d_12c")
	var b: Dictionary = p.batiments.values().filter(func(x): return x.eq == 1)[0]; await frapper(func(): return b.pos, func(): return not p.batiments.has(b.id), 1.9, 25.)
func _l13() -> void: await touche(KEY_J); await pause(.4); await photo("d_13j"); await touche(KEY_ESCAPE); await pause(.3); aller(p.quetes.vallee.pos, 1.7); await pause(.4); await photo("d_13b"); await maintenir(KEY_E, func(): return p.quetes.vallee.is_empty(), 4.)
func _l14() -> void:
	await touche(KEY_X); await pause(.4); await frapper(func(): return p.pos_porte(1), func(): return d.ennemi.porte <= 0., 3.3, 60.); await photo("d_14b"); await pause(1.5); await frapper(func(): return p.pos_donjon(1) + Vector3(-1, 0, 0), func(): return p.fini, 7.2, 60.)
