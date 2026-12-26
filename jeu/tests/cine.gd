extends Node
## Essais pour la cinématique : planche de poses, puis plans du film.
var a := {"essai": "poses", "dossier": "/tmp"}
var pl := Plateau.new()
func _ready() -> void:
	Donnees.set_meta("sans_souris", true)
	for x in OS.get_cmdline_user_args(): var k := x.split("="); a[k[0]] = k[1]
	if not a.essai in ["bd", "tout"]: add_child(pl); pl.ouvrir()
	await call("_" + a.essai); get_tree().quit()
## Le film, à pas fixe (--fixed-fps 20) : une photo à chaque instant demandé.
func _film() -> void:
	var f := Film.new(); f.preparer(pl); add_child(f); var i := 0
	for x in a.get("temps", "5").split(","):
		while f.t < float(x) and f.actif: await get_tree().process_frame
		await photo("film_%02d" % i); i += 1
## Toute la cinématique en temps réel : durée, fluidité, calage sur la musique, retour au menu. passe=1 : on la passe avec la touche Espace.
func _tout() -> void:
	pl.queue_free(); await get_tree().process_frame; var v := Veilleur.new(); v.passe = a.has("passe"); v.dossier = a.dossier; get_tree().root.add_child(v)
	if a.has("premier"): Donnees.remove_meta("sans_souris"); Donnees.reglages.intro = 0; get_tree().change_scene_to_file("res://scenes/menu.tscn")
	else: get_tree().change_scene_to_file("res://scenes/cinematique.tscn")
	await get_tree().create_timer(400.).timeout
class Veilleur extends Node:
	var passe := false; var dossier := "/tmp"; var t := 0.; var vu := ""; var n := 0; var pire := 0.; var lents := 0; var ecart := 0.; var debut := 0.; var fini := 0.; var ou := 0.
	func _process(d: float) -> void:
		t += d; var c := get_tree().current_scene; var e: String = c.etape if c is Cinematique else ""
		if e != vu:
			if vu != "": print("%s : %.1f s, %d images/s, pire image %.0f ms à %.1f s, %d images de plus de 50 ms, décalage musique max %.2f s" % [vu, t - debut, n / maxf(.01, t - debut), pire * 1000., ou, lents, ecart])
			else: print("prêt après %.1f s, reglages intro=%d" % [t, Donnees.reglages.intro])
			vu = e; debut = t; n = 0; pire = 0.; lents = 0; ecart = 0.
		if e != "":
			n += 1; var x = c.bd if e == "bd" else c.film
			if x and t - debut > 1.:
				if d > pire: pire = d; ou = x.t
				if d > .05: lents += 1
				if c.musique.playing and x.actif: ecart = maxf(ecart, absf(c._tb - x.t))
			if passe and t - debut > 4. and int((t - debut) * 10.) % 10 == 0: var k := InputEventKey.new(); k.keycode = KEY_SPACE; k.pressed = true; Input.parse_input_event(k)
		elif debut > 1. and c and c.scene_file_path.ends_with("menu.tscn"):
			fini += d
			if fini > 1.5: print("retour au menu, mode=%s intro=%d muet=%s 3d coupée=%s" % [Donnees.reglages.mode, Donnees.reglages.intro, Sons.muet, get_viewport().disable_3d]); get_viewport().get_texture().get_image().save_jpg(dossier + "/menu.jpg", .9); get_tree().quit()
## Photos de la bande dessinée aux instants demandés : temps=3,12.5
func _bd() -> void:
	Bd.precharger(); var c := CanvasLayer.new(); add_child(c); var b := Bd.new(); c.add_child(b); b.actif = false; var i := 0
	if a.has("defile"): b.actif = true; await b.finie; print("bande dessinée déroulée en entier"); return
	for x in a.get("temps", "5").split(","): b.aller(float(x)); await get_tree().process_frame; b.aller(float(x)); await photo("bd_%02d" % i); i += 1
func photo(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [a.dossier, n], .9)
func _poses() -> void:
	pl.heure(.24); var c := Vector2(-24, 8); var i := 0
	for n in Acteur.POSES:
		if n == "": continue
		var x := c.x + (i % 7) * 1.7; var z := c.y - (i / 7) * 3.2; var p := pl.sol(x, z); var roi: bool = n in ["leve", "gisant", "couronne", "offre", "porte"]
		var t := pl.acteur("heros" if roi else ["lancier_3", "espion_2", "ouvrier_1", "lancier_1"][i % 4], 2 if roi else i % 2, [] if roi else [["epee_2", "ecu_3"], ["dague"], ["hache"], ["lance_1"]][i % 4], p, p + Vector3(1.2, 0, 3)); t.prendre(n, 1e4); i += 1
	for k in 20: await get_tree().process_frame
	pl.cam.look_at_from_position(pl.sol(-18.8, 15.5, 3.2), pl.sol(-18.8, 6., .9)); pl.cam.fov = 46.; await photo("poses")
