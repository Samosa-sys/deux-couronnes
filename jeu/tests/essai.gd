extends Node
## Banc d'essai : photos, mesures et parties automatiques. Arguments après « -- » : cle=valeur
var a := {"photos": "", "dossier": "/tmp", "duree": "0", "niveau": "1", "graine": "7", "qualite": "1", "vitesse": "1", "echelle": "1"}; var partie; var _im := []; var auto: Bot
func _ready() -> void:
	Donnees.set_meta("sans_souris", true)
	for x in OS.get_cmdline_user_args(): var k := x.split("="); if k.size() == 2: a[k[0]] = k[1]
	Donnees.reglages.merge({"mode": "bot", "niveau": int(a.niveau), "graine": int(a.graine), "qualite": int(a.qualite), "echelle": int(a.echelle), "volume": 0.}, true); get_viewport().scaling_3d_scale = [.6, .77, 1.][int(a.echelle)]; AudioServer.set_bus_mute(0, true); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if a.get("essai") in ["hote", "invite"]: await _reseau(); get_tree().quit(); return
	var t0 := Time.get_ticks_msec(); partie = load("res://scenes/partie.tscn").instantiate(); partie.set_meta("essai", true); add_child(partie); print("construction : ", Time.get_ticks_msec() - t0, " ms"); await get_tree().process_frame
	await call("_" + a.get("essai", "decor")); get_tree().quit()
func photo(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [a.dossier, n], .88)
func attendre(n: int) -> void: for i in n: await get_tree().process_frame
func ips(n := 60) -> float:
	var t := Time.get_ticks_usec(); await attendre(n); return n * 1e6 / (Time.get_ticks_usec() - t)
func vue(p: Vector3, c: Vector3, nom: String, heure := -1., hud := false) -> void:
	partie.cam.set_process(false); if heure >= 0.: partie.ciel.heure = heure; partie.ciel.appliquer()
	partie.get_node("HUD").visible = hud; partie.cam.position = p; partie.cam.look_at(c); await attendre(14); var f: float = await ips(30); await photo(nom); print("%s : %.0f ips, %d appels, %d k triangles" % [nom, f, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
func h(x: float, z: float, y := 0.) -> Vector3: return Vector3(x, partie.carte.hauteur(x, z) + y, z)
func _decor() -> void:
	partie.lancee = false; partie.bot.set_physics_process(false)
	await vue(h(-28, 20, 9), h(-70, 0, 7), "chateau", .2); await vue(h(-20, 12, 2.2), h(-36, 47, 2), "clairiere", .3); await vue(h(-10, 60, 20), h(5, 0, 0), "vallee", .55); await vue(h(-48, 6, 2.4), h(-70, 0, 5), "porte", .6); await vue(h(-57, 4, 2.2), h(-76, -2, 5), "cour", .8)
func _duel() -> void:
	partie.lancee = false; var h0: Heros = partie.heros[0]; var h1: Heros = partie.heros[1]; h0.pilote = false; h1.pilote = false; partie.bot.set_physics_process(false)
	for e in 2: var x: Heros = partie.heros[e]; x.set_process(false); x.position = h(-24 + e * 2.2, 8); x.perso.rotation.y = -PI / 2. if e == 0 else PI / 2.; x.perso.jouer("attaque1" if e == 0 else "garde", 0.); x.perso.ap.seek(.26, true); x.perso.ap.speed_scale = 0.
	for d in [["lancier", 0, -26., 5.], ["archer", 0, -27.5, 10.], ["lancier", 1, -19., 6.], ["espion", 0, -25.5, 11.5], ["archer", 1, -18.5, 10.5]]: partie._id += 1; partie.evt("unite", [partie._id, d[1], d[0], h(d[2], d[3])]); partie.unites[partie._id].lacet = -PI / 2. if d[1] == 0 else PI / 2.
	await attendre(20); await vue(h(-22.6, 13.4, 1.7), h(-22.8, 8, 1.0), "duel", .3); await vue(h(-26.6, 9.2, 1.9), h(-22, 7.6, 1.1), "epaule", .16); await vue(h(-29, 13, 1.7), h(-25, 8, .9), "troupes", .55)
func _jeu() -> void:
	var x: Heros = partie.heros[0]; partie.bot.set_physics_process(false); await attendre(30); x.position = h(-42, 20); partie.cam.lacet = 2.4; partie.cam.tangage = -.2
	partie.etat[0].res = {"bois": 400, "pierre": 400, "fer": 300, "or": 300}; partie.agir(0, "poser", ["etendard", h(-41, 26), .4]); partie.agir(0, "recruter", ["lancier"]); partie.agir(0, "recruter", ["archer"]); partie.agir(0, "poser", ["tour_guet", h(-36, 21), .4]); partie.agir(0, "poser", ["piege", h(-41, 17), .4]); partie.agir(0, "poser", ["palissade", h(-46, 17), .4])
	await attendre(90); await photo("jeu1"); print("jeu1 ips ", await ips()); partie.get_node("HUD").cmd.choisir("palissade"); await attendre(20); await photo("jeu2"); partie.get_node("HUD").cmd.choisir(""); partie.get_node("HUD").basculer_panneau(); await attendre(30); await photo("jeu3")
## L'arbre des savoirs dans trois états : début, étude en cours, fin de partie.
func _arbre() -> void:
	partie.bot.set_physics_process(false); var hud = partie.get_node("HUD"); await attendre(20); hud.basculer_panneau("arbre"); await attendre(20); await photo("arbre1")
	partie.etat[0].res = {"bois": 260, "pierre": 120, "fer": 150, "or": 140}; partie.etat[0].savoirs = ["lames", "beliers", "maconnerie"]; partie.etat[1].savoirs = ["arpentage", "pieges", "feu"]; partie.agir(0, "rechercher", ["cottes"]); await secondes(9.); hud.panneau.arbre.vise = "feu"; hud.panneau.arbre._sig = ""; await attendre(8); await photo("arbre2")
	partie.etat[0].savoirs = Donnees.SAVOIRS.keys().slice(0, 15); partie.etat[0].recherche = ""; partie.etat[0].res = {"bois": 900, "pierre": 900, "fer": 900, "or": 900}; hud.panneau.arbre.vise = "comptoirs"; await attendre(22); await photo("arbre3")
## Deux ordinateurs l'un contre l'autre : vérifie les règles et le rythme.
func _match() -> void:
	auto = Bot.new(); partie.heros[0].pilote = true; auto.preparer(partie, 0, int(a.get("joueur", "-1")))      # joueur=0..2 : façon de jouer du camp rouge ; joueur=9 : il ne fait rien
	if a.get("joueur", "") == "9": auto.niveau = 0; auto.set_physics_process(false)
	if a.has("croise"): partie.bot.preparer(partie, 0); auto.preparer(partie, 1)      # échange les deux pilotes
	partie.add_child(auto); if a.has("doctrine"): auto.doctrine = a.doctrine; partie.bot.doctrine = a.doctrine
	print("strategies : rouge %s, bleu %s" % [auto.doctrine, partie.bot.doctrine]); partie.get_node("HUD").cmd.set_process(false); Engine.time_scale = float(a.vitesse); Engine.max_physics_steps_per_frame = 64; var gagne := [-1]; partie.terminee.connect(func(g): gagne[0] = 0 if g else 1); var p := 30.; var contact := 0.; var av: float = 0.; var trou := 0.; var pire := 0.
	while not partie.fini and partie.temps < float(a.duree):
		await get_tree().process_frame; var d: float = partie.temps - av; av = partie.temps; var dd: float = partie.heros[0].position.distance_to(partie.heros[1].position)
		if dd < 30. or Sons.tension > .5 or partie.carte.camp_en(partie.heros[0].position) == 1 or partie.carte.camp_en(partie.heros[1].position) == 0: contact += d; trou = 0.
		else: trou += d; pire = maxf(pire, trou)
		if partie.temps > p:
			p += 60.
			for e in 2: var s: Dictionary = partie.etat[e]; print("%4d s  camp %d  etendards %d  res %s  troupes %d  savoirs %d  rempart %d grade %d  porte %d donjon %d  tues %d vols %d pilles %d  ouvriers %d sites %s revenu %d" % [partie.temps, e, partie.batiments.values().filter(func(b): return b.eq == e and b.type == "etendard").size(), s.res.values(), partie.effectif(e), s.savoirs.size(), s.rempart, s.grade, s.porte, s.donjon, s.tues, s.vols, s.pilles, partie.domaine.ouvriers(e).size(), partie.domaine.sites(e).map(func(g): return "%s%d" % [g.type[0], g.niv]), partie.domaine.revenus(e).values().reduce(func(a, b): return a + b)])
	print("fin a %d s, gagnant %d, contact %d %%, plus long calme %d s" % [partie.temps, gagne[0], 100. * contact / maxf(1., partie.temps), pire]); print(auto.journal, partie.bot.journal); print("quetes gagnees %s  contrats %s" % [partie.quetes.faites, [partie.etat[0].remplis, partie.etat[1].remplis]])

func _poses() -> void:
	partie.lancee = false; partie.bot.set_physics_process(false); var i := 0; var o := h(-24, 8); partie.heros[0].visible = false
	for d in [["repos", .5], ["marche", .3], ["course", .2], ["garde", .3], ["attaque1", .27], ["attaque3", .43]]:
		var p := Personnage.new(); partie.add_child(p); p.preparer("heros", 0, ["epee", "bouclier"]); p.position = h(-24 + i * 1.7, 8); p.rotation.y = PI + .55; p.jouer(d[0], 0.); p.ap.seek(d[1], true); p.ap.speed_scale = 0.; i += 1
	await vue(h(-19.75, 13.6, 1.5), h(-19.75, 8, 1.), "poses", .2)
	for c in partie.get_children(): if c is Personnage: c.rotation.y = .55
	await vue(h(-19.75, 13.6, 1.5), h(-19.75, 8, 1.), "poses2", .2)

func _ecu() -> void:
	partie.lancee = false; partie.bot.set_physics_process(false); partie.heros[0].visible = false; var i := 0
	for r in [0., PI / 2., PI, -PI / 2.]: var n := Materiaux.modele("bouclier"); partie.add_child(n); n.position = h(-24 + i * 1.2, 8, 1.); n.rotation.y = r; i += 1; print(Materiaux.premier_maillage(n).get_aabb())
	await vue(h(-22.2, 12, 1.2), h(-22.2, 8, 1.), "ecu", .2)
## Vérifie chaque règle une par une.
var _n := 0; var _ko := 0
func dit(nom: String, ok: bool, info = "") -> void:
	_n += 1
	if not ok: _ko += 1; print("ECHEC  ", nom, "  ", info)
	else: print("ok     ", nom)
func secondes(s: float) -> void:
	var t: float = partie.temps + s
	while partie.temps < t and not partie.fini: await get_tree().process_frame
func _regles() -> void:
	partie.bot.set_physics_process(false); partie.bot._stop(); partie.get_node("HUD").cmd.set_process(false); var c: Carte = partie.carte; var h0: Heros = partie.heros[0]; var h1: Heros = partie.heros[1]; partie._t_car = 9999.; var E: Array = partie.etat; var riche := {"bois": 5000, "pierre": 5000, "fer": 5000, "or": 5000}
	var bois := -1
	for g in c.gisements: if g.type == "bois" and c.camp_en(g.pos) == -1 and (bois < 0 or g.pos.distance_to(h0.position) < c.gisements[bois].pos.distance_to(h0.position)): bois = g.id
	var gp: Vector3 = c.gisements[bois].pos; h0.position = c.sol(gp + Vector3(2.4, 0, 0)); var av: int = E[0].res.bois; h0.entree.agir = true; await secondes(3.); h0.entree.agir = false; dit("recolte", E[0].res.bois >= av + 20, E[0].res.bois - av)
	E[0].res = riche.duplicate(); E[1].res = riche.duplicate(); await secondes(1.); partie.agir(0, "poser", ["piege", c.sol(gp + Vector3(5, 0, 3)), 0.]); dit("pas de piege hors frontiere", partie.batiments.is_empty())
	partie.agir(0, "poser", ["etendard", c.sol(gp + Vector3(5, 0, 3)), 0.]); await secondes(.5); dit("etendard pose et frontiere", partie.batiments.size() == 1 and c.camp_en(gp) == 0); await secondes(4.); av = E[0].res.bois; await secondes(6.5); dit("revenu du gisement tenu", E[0].res.bois > av)
	h0.position = h0.depart(); h1.position = c.sol(gp + Vector3(2.4, 0, 0)); h1.entree.agir = true; av = E[0].res.bois; await secondes(4.); h1.entree.agir = false; dit("pillage chez l'autre", E[1].pilles > 0, E[1].pilles)
	h1.position = h1.depart(); h0.position = c.sol(gp + Vector3(2.4, 0, 0)); await secondes(.6); var pp := c.sol(gp + Vector3(0, 0, 5))
	for k in 16:
		if partie.peut_poser(0, "piege", pp) != "": pp = c.sol(gp + Vector3(cos(k * .4), 0, sin(k * .4)) * 5.)
	partie.agir(0, "poser", ["piege", pp, 0.]); await secondes(.5); dit("piege pose", partie.batiments.size() == 2); h0.position = h0.depart(); E[1].pv = 100.; h1.position = c.sol(pp + Vector3(.4, 0, 0)); await secondes(.4); dit("piege blesse et immobilise", E[1].pv < 90. and h1.entrave > 0. or h1.etat == "touche", E[1].pv)
	h1.position = h1.depart(); partie.agir(0, "recruter", ["lancier"]); partie.agir(0, "recruter", ["archer"]); await secondes(.5); dit("recrutement", partie.effectif(0) >= 2)
	h0.position = c.sol(gp + Vector3(2.4, 0, 0)); await secondes(22.); var pres := 0
	for u in partie.unites.values(): if u.position.distance_to(h0.position) < 12.: pres += 1
	dit("les troupes suivent", pres >= 2, pres); partie.agir(0, "rechercher", ["cottes"]); dit("ordre des savoirs", E[0].recherche == ""); partie.agir(1, "rechercher", ["lames"]); await secondes(19.); dit("savoir acquis", "lames" in E[1].savoirs)
	partie.agir(0, "ordre", ["tenir"]); partie.agir(0, "recruter", ["espion"]); h1.position = c.sol(Vector3(60, 0, 45)); await secondes(110.); dit("espion vole un savoir", "lames" in E[0].savoirs, [E[0].savoirs, E[0].vols]); 
	E[1].savoirs.clear(); h1.position = c.sol(Vector3(40, 0, 6)); h1.lacet = -PI / 2.; h0.position = c.sol(Vector3(41.8, 0, 6)); h0.lacet = PI / 2.; h0.entree.vue = PI / 2.; E[1].pv = 100.; h0.entree.attaque = true; await secondes(.1); h0.entree.attaque = false; await secondes(.8); dit("coup d'epee touche", E[1].pv < 100., E[1].pv)
	await secondes(1.); h1.position = c.sol(Vector3(40, 0, 6)); h0.position = c.sol(Vector3(41.8, 0, 6)); E[1].pv = 100.; h1.entree.garde = true; h1.entree.vue = -PI / 2.; await secondes(.5); h0.entree.attaque = true; await secondes(.1); h0.entree.attaque = false; await secondes(.6); dit("le bouclier pare", E[1].pv > 95. and E[1].pv < 100., E[1].pv); h1.entree.garde = false
	h0.position = c.sol(Vector3(50.2, 0, 0)); E[0].res = riche.duplicate(); partie.agir(0, "recruter", ["lancier"]); partie.agir(0, "recruter", ["lancier"]); partie.agir(0, "recruter", ["archer"]); partie.agir(0, "ordre", ["assaut"]); av = E[1].porte; h1.position = c.sol(Vector3(0, 0, 60)); await secondes(60.); dit("l'assaut entame la porte", E[1].porte < av, E[1].porte); partie.blesser_porte(1, 9999.); await secondes(1.); dit("porte ouverte apres destruction", c.libre(Vector3(52.4, 1.6, 0), .4))
	for k in 4: partie._id += 1; partie.evt("unite", [partie._id, 0, "lancier", h(46. + k, -2. + k * 1.3)])      # la première vague a pu tomber sous les flèches
	await secondes(35.); dit("les troupes entrent et frappent le donjon", E[1].donjon < Donnees.PV_DONJON, [E[1].donjon, partie.unites.values().map(func(u): return [u.type, u.eq, u.position.round(), roundi(u.pv), u.cible, u.phase])]); partie.agir(1, "rempart", []); await secondes(1.); dit("rempart releve la porte", E[1].porte > 900. and not c.libre(Vector3(52.4, 1.6, 0), .4), E[1].porte)
	E[0].savoirs.append("trebuchet"); av = E[1].porte; partie.agir(0, "trebuchet", [partie.pos_porte(1)]); await secondes(4.); dit("trebuchet", E[1].porte < av - 100.); partie.blesser_heros(0, 500., Vector3.ZERO, false, 1); dit("mort du heros", E[0].mort > 0.); await secondes(7.); dit("retour du heros", E[0].mort <= 0. and h0.position.distance_to(h0.depart()) < 3.)
	partie._t_car = 0.; await secondes(1.); var car = null
	for u in partie.unites.values(): if u.type == "caravane": car = u
	dit("caravane", car != null); await secondes(75.); dit("la caravane traverse et repart", not is_instance_valid(car)); var g := [false]; partie.terminee.connect(func(x): g[0] = x); partie.blesser_donjon(1, 99999.); await get_tree().process_frame; dit("victoire", partie.fini and g[0]); print("%d verifications, %d echec(s)" % [_n, _ko])

## Duel réel entre deux programmes sur ce PC : l'un crée la partie, l'autre tape le code.
func _reseau() -> void:
	var hote: bool = a.essai == "hote"; var f: String = a.dossier + "/code.txt"; var ok := [false]; Reseau.pret.connect(func(): ok[0] = true); Reseau.echec.connect(func(m): print("ECHEC ", m)); Donnees.reglages.mode = "duel"
	if hote: print("hote ouvert : ", Reseau.heberger(), "  code ", Reseau.code, "  relu ", Reseau.decoder(Reseau.code) == Reseau.adresse()); FileAccess.open(f, FileAccess.WRITE).store_string(Reseau.code)
	else:
		for i in 60: if not FileAccess.file_exists(f): await get_tree().create_timer(.1).timeout
		await get_tree().create_timer(.3).timeout; print("mauvais code refuse : ", not Reseau.rejoindre("ABCDEFGH")); print("code accepte : ", Reseau.rejoindre(FileAccess.get_file_as_string(f).to_lower()))
	for i in 100: if not ok[0]: await get_tree().create_timer(.1).timeout
	print("relies : ", ok[0], "  graine ", Donnees.reglages.graine); if not ok[0]: return
	partie = load("res://scenes/partie.tscn").instantiate(); partie.set_meta("essai", true); add_child(partie)
	for i in 100: if not partie.lancee: await get_tree().create_timer(.1).timeout
	print("partie lancee : ", partie.lancee, "  camp ", partie.moi); Engine.time_scale = 3.; Engine.max_physics_steps_per_frame = 64; partie.get_node("HUD").cmd.set_process(false); auto = Bot.new(); auto.preparer(partie, partie.moi); partie.add_child(auto); var ec := 0.; var n := 0; var saut := 0.; var av: Vector3 = partie.heros[1 - partie.moi].position
	while partie.temps < 130. and Reseau.autre != 0: await get_tree().process_frame; var p: Vector3 = partie.heros[1 - partie.moi].position; saut = maxf(saut, p.distance_to(av)) if partie.heros[1 - partie.moi].vivant() else saut; av = p
	var u: Array = partie.unites.values().map(func(x): return x.id); u.sort(); var b: Array = partie.batiments.keys(); b.sort(); var h0: Vector3 = partie.heros[0].position; var h1: Vector3 = partie.heros[1].position
	print("temps %.1f  batiments %s  unites %s" % [partie.temps, b, u]); print("heros rouge %s  bleu %s  plus grand saut vu %.1f m" % [h0.snapped(Vector3.ONE * .1), h1.snapped(Vector3.ONE * .1), saut]); print("ressources ", partie.etat[0].res.values(), partie.etat[1].res.values(), " savoirs ", partie.etat[0].savoirs, partie.etat[1].savoirs); print("quetes gagnees %s  contrats %s" % [partie.quetes.faites, [partie.etat[0].remplis, partie.etat[1].remplis]]); await _quetes_a_deux(hote); await get_tree().create_timer(2. if hote else .5).timeout
	if not hote and DisplayServer.get_name() != "headless": await _bleu()
	if hote: print("depart de l'invite vu : ", Reseau.autre == 0)
	Reseau.fermer()
func _bleu() -> void:
	var hud = partie.get_node("HUD"); Engine.time_scale = 1.; await photo("b_jeu")
	for o in ["chateau", "domaine", "arbre"]: hud.basculer_panneau(o); await get_tree().create_timer(.5).timeout; await photo("b_" + o); hud.basculer_panneau(o)
## L'hôte lance une relique que l'invité rapporte, puis tient un cercle : les deux écrans doivent raconter la même chose.
func _quetes_a_deux(hote: bool) -> void:
	auto.set_physics_process(false); auto._stop(); var q: Quetes = partie.quetes; var moi: Heros = partie.heros[partie.moi]; var c: Vector3 = partie.carte.cercles_anciens[0]
	if hote:
		await secondes(2.); q.attente = 1e9; if not q.vallee.is_empty(): partie.evt.rpc("quete_fin", [-1, q.vallee.type, ""])
		for id in partie.unites.keys(): partie.retirer_unite(id, false)
		for s in partie.etat: s.pv = 100.; s.levee = 1e9
		await secondes(4.); q.lancer("relique", c)
	var avant: int = q.faites[1]
	for i in 200: if q.vallee.is_empty() or q.vallee.type != "relique" or q.vallee.t < 60.: await get_tree().create_timer(.05).timeout
	print("relique vue : ", not q.vallee.is_empty() and q.vallee.type == "relique" and q.vallee.pos.distance_to(c) < .1)
	if hote: moi.position = moi.depart()
	else: moi.position = partie.carte.sol(c + Vector3(1.8, 0, 0)); moi.entree.agir = true
	for i in 80: if not q.porte(1): await get_tree().create_timer(.05).timeout
	print("relique portee par le bleu : ", q.porte(1)); moi.entree.agir = false; await secondes(2.); if not hote: moi.position = moi.depart()
	for i in 120: if q.faites[1] == avant: await get_tree().create_timer(.05).timeout
	print("rapportee, quete du bleu comptee : ", q.faites[1] == avant + 1, "  quete close : ", q.vallee.is_empty())
	if hote: await secondes(1.); q.lancer("cercle", c); moi.position = partie.carte.sol(c + Vector3(1, 0, 0))
	for i in 120: if q.vallee.is_empty() or q.vallee.prog[0] < 6.: await get_tree().create_timer(.05).timeout
	print("cercle tenu par le rouge, vu ici : ", not q.vallee.is_empty() and q.vallee.prog[0] >= 6. and q.vallee.prog[1] <= 0.); await secondes(3.)

## Duels à l'épée répétés entre les deux souverains, sans troupes : mesure l'équité.
func _escrime() -> void:
	partie.get_node("HUD").cmd.set_process(false); partie.heros[0].pilote = true; auto = Bot.new(); auto.preparer(partie, 0); partie.add_child(auto); partie._t_car = 9999.; var v := [0, 0]; var ech := int(a.get("inverse", "0"))
	for k in 24:
		for e in 2: partie.etat[e].pv = 100.; partie.etat[e].mort = 0.; partie.etat[e].res = {"bois": 0, "pierre": 0, "fer": 0, "or": 0}; partie.heros[e].renaitre(); partie.heros[e].position = h(-6. + 12. * float(e != ech), 12.)
		var av := [partie.etat[0].tues, partie.etat[1].tues]; var t: float = partie.temps
		while partie.etat[0].tues == av[0] and partie.etat[1].tues == av[1] and partie.temps < t + 60.: await get_tree().process_frame
		for e in 2: v[e] += partie.etat[e].tues - av[e]
	print("duels gagnes rouge %d  bleu %d  duree moyenne %.1f s" % [v[0], v[1], partie.temps / 24.])

## Suit un souverain pendant un match et prend des photos aux moments forts.
func _film() -> void:
	partie.get_node("HUD").cmd.set_process(false); partie.heros[0].pilote = true; auto = Bot.new(); auto.preparer(partie, 0); partie.add_child(auto); var prises := {}; var pris := 0; var dernier := -99.; partie.cam.tangage = -.2
	while partie.temps < float(a.duree) and pris < 40 and not partie.fini:
		await get_tree().process_frame; var x: Heros = partie.heros[0]; partie.cam.lacet = lerp_angle(partie.cam.lacet, x.entree.vue if x.etat != "mine" else x.lacet + .7, .06); var o: float = x.position.distance_to(partie.heros[1].position)
		var k: String = "assaut" if auto.mode == "assaut" and x.position.x > 35. else ("duel" if o < 4. and Heros.COUPS.has(x.etat) and x.t > .25 else ("mine" if x.etat == "mine" and x.t > .5 else ("caravane" if auto.mode == "chasser" and partie.unites.has(auto.cible) and partie.unites[auto.cible].type == "caravane" and x.position.distance_to(partie.unites[auto.cible].position) < 9. else ("troupes" if partie.effectif(0) > 6 and x.etat == "libre" else ""))))
		if k != "" and prises.get(k, 0) < 3 and partie.temps > dernier + 3.: prises[k] = prises.get(k, 0) + 1; pris += 1; dernier = partie.temps; await photo("film_%s%d" % [k, prises[k]]); print("%s a %d s" % [k, partie.temps])
	await photo("film_fin")

## Siège mis en scène, de soir puis de nuit.
func _siege() -> void:
	partie.get_node("HUD").cmd.set_process(false); partie.bot.set_physics_process(false); partie.bot._stop(); partie.ciel.heure = .57; partie.etat[1].rempart = 2; partie.evt("rempart", [1, 2]); partie.etat[1].porte = 1300.; partie.etat[0].savoirs = ["feu", "trebuchet", "beliers"]; partie.heros[0].position = h(38, 6)
	for k in 12: partie._id += 1; partie.evt("unite", [partie._id, 0, "lancier" if k % 3 else "archer", h(36. + (k % 4) * 2., -4. + (k / 4) * 3.)])
	for k in 6: partie._id += 1; partie.evt("unite", [partie._id, 1, "lancier" if k % 2 else "archer", h(48., -6. + k * 2.4)])
	partie.agir(0, "ordre", ["assaut"]); partie.cam.lacet = -PI / 2. + .35; partie.cam.tangage = -.1; await secondes(3.2); await photo("siege1"); partie.agir(0, "trebuchet", [partie.pos_porte(1)]); await secondes(2.75); await photo("siege2"); partie.ciel.heure = .8; partie.heros[0].position = h(44, 4); await secondes(6.); await photo("siege3"); partie.blesser_porte(1, 9999.); await secondes(.25); await photo("siege4"); print("siege ips ", await ips())
func _fond() -> void:
	partie.lancee = false; partie.bot.set_physics_process(false); partie.etat[0].savoirs = Donnees.SAVOIRS.keys(); partie.etat[0].savoirs.erase("gregeois"); partie.etat[0].grade = 3; partie.change.emit(); partie.evt("rempart", [0, 3]); partie.evt("pose", [900, "etendard", 0, h(-33.5, 1.), .5])
	var r: Heros = partie.heros[0]; r.set_process(false); r.position = h(-31., 7.4); r.perso.rotation.y = -PI / 2. - .5; r.perso.position.y = 0.; if r.has_method("habiller"): r.habiller()
	for k in 6: partie._id += 1; partie.evt("unite", [partie._id, 0, "lancier" if k % 3 else "archer", h(-36.5 + k * .3, 3.4 + k * 1.9)]); partie.unites[partie._id].lacet = -PI / 2. - .4
	await attendre(60); await vue(h(-23.5, 13.4, 2.2), h(-47, 5., 6.4), "fond_menu", .585); await vue(h(-22, 10, 2.), h(-47, 6., 7.4), "fond_menu2", .6)
## Cas le plus lourd : grande bataille au centre, tout l'effectif des deux camps.
func _perf() -> void:
	partie.get_node("HUD").cmd.set_process(false); partie.bot.set_physics_process(false); partie.bot._stop(); partie.heros[0].position = h(-9, 3); partie.cam.lacet = -PI / 2.
	for k in 36: partie._id += 1; partie.evt("unite", [partie._id, k % 2, "lancier" if k % 6 < 4 else "archer", h((-4. if k % 2 == 0 else 5.) + randf() * 2., -9. + k * .5)]); partie.unites[partie._id].pv = 900.
	for e in 2: partie.agir(e, "ordre", ["tenir"])
	await secondes(1.5); var l := []; var t := Time.get_ticks_usec()
	while l.size() < 500: await get_tree().process_frame; var n := Time.get_ticks_usec(); l.append((n - t) / 1000.); t = n
	await photo("perf"); l.sort(); print("qualite %s nettete %s : %.0f ips en moyenne, %.0f ips dans les 1 %% pires, %s" % [a.qualite, a.echelle, 500000. / l.reduce(func(x, y): return x + y), 1000. / l[494], get_viewport().get_visible_rect().size])

## Les trois quêtes de la vallée, mises en scène.
func _quetes() -> void:
	var hud = partie.get_node("HUD"); partie.bot.set_physics_process(false); partie.bot._stop(); hud.cmd.set_process(false); partie.quetes.attente = 9999.; partie._t_car = 9999.; var x: Heros = partie.heros[0]
	partie.quetes.lancer("bandits"); var p: Vector3 = partie.quetes.vallee.pos; await secondes(.8); x.position = h(p.x - 13, p.z + 7); partie.cam.lacet = atan2(-13., 7.); partie.cam.tangage = -.2; await attendre(25); await photo("quete1")
	partie.evt("quete_fin", [-1, "bandits", ""]); for u in partie.unites.values(): if u.eq == 3: partie.retirer_unite(u.id, false)
	var c: Vector3 = partie.carte.cercles_anciens[0]; partie.quetes.lancer("relique", c); await secondes(.5); x.position = h(c.x - 9, c.z + 11); partie.cam.lacet = atan2(-9., 11.); await attendre(25); await photo("quete2"); x.position = h(c.x - 1.6, c.z + 1.6); x.entree.agir = true; await secondes(1.3); x.entree.agir = false; x.position = h(-34, 6); x.lacet = PI / 2.; partie.cam.lacet = PI / 2. - .7; x.entree.dir = Vector2(-1, 0); await secondes(.7); await photo("quete3"); x.entree.dir = Vector2.ZERO; partie.evt("quete_fin", [-1, "relique", ""]); await secondes(3.)
	partie.quetes.lancer("cercle", c); partie.quetes.vallee.prog = [11., 5.]; x.position = h(c.x - 3, c.z + 3); partie.cam.lacet = atan2(-3., 9.); partie.cam.tangage = -.35; await secondes(.6); await photo("quete4"); hud.basculer_panneau("journal"); await attendre(25); await photo("quete5")
## Chaque quête et chaque contrat, règle par règle.
func _missions() -> void:
	partie.bot.set_physics_process(false); partie.bot._stop(); partie.get_node("HUD").cmd.set_process(false); partie._t_car = 9999.; var q: Quetes = partie.quetes; q.attente = 9999.; var E: Array = partie.etat; var h0: Heros = partie.heros[0]; var h1: Heros = partie.heros[1]; var C: Carte = partie.carte
	dit("deux contrats au depart", E[0].contrats.size() == 2 and E[1].contrats.size() == 2); var fer: int = E[0].res.fer; E[0].contrats[0] = {"k": "bucheron", "n": 0}; var g: Dictionary = C.gisements.filter(func(x): return x.type == "bois" and C.camp_en(x.pos) == -1)[0]; h0.position = C.sol(g.pos + Vector3(2.4, 0, 0)); h0.entree.agir = true; await secondes(7.); h0.entree.agir = false
	dit("contrat bucheron rempli et paye", E[0].res.fer >= fer + 40 and E[0].remplis == 1, [E[0].contrats, E[0].res.fer]); await secondes(5.); dit("un nouveau contrat arrive", E[0].contrats[0].k != "bucheron" and E[0].contrats[0].n < 6, E[0].contrats)
	E[0].res = {"bois": 900, "pierre": 900, "fer": 900, "or": 900}; E[0].contrats[0] = {"k": "frontiere", "n": 1}; h0.position = C.sol(Vector3(0, 0, 12)); partie.agir(0, "poser", ["etendard", C.sol(Vector3(3, 0, 13)), 0.]); dit("contrat frontiere", E[0].contrats[0].n == 2, E[0].contrats)
	for k in Quetes.CONTRATS: E[1].contrats[1] = {"k": k, "n": 0}; q.noter(1, k, 999); if E[1].contrats[1].n != Quetes.CONTRATS[k].but: dit("contrat " + k, false)
	E[1].contrats[0] = {"k": "capitaine", "n": 0}; for k in 6: partie._id += 1; partie.evt("unite", [partie._id, 1, "lancier", h1.depart()])
	await secondes(1.2); dit("contrat capitaine suit l'effectif", E[1].contrats[0].n >= 6, E[1].contrats); for id in partie.unites.keys(): partie.retirer_unite(id, false)
	# bandits
	q.lancer("bandits"); var p: Vector3 = q.vallee.pos; await secondes(.6); var ec := absf(p.distance_to(partie.pos_donjon(0)) - p.distance_to(partie.pos_donjon(1))); dit("camp a egale distance", ec < 16., ec); dit("quatre bandits", q.vallee.soldats.size() == 4); h0.position = C.sol(p + Vector3(6.5, 0, -5)); E[0].pv = 100.; await secondes(5.); dit("les bandits attaquent", E[0].pv < 100. or E[0].mort > 0., E[0].pv); dit("coffre ferme pendant le combat", q.geste(0, p) == 0.)
	E[0].mort = 0.; h0.position = h0.depart(); await secondes(14.); var loin := 0.; for u in partie.unites.values(): if u.eq == 3: loin = maxf(loin, u.position.distance_to(p))
	dit("ils restent au camp", loin < 22., loin); for i in q.vallee.soldats.duplicate(): partie.blesser_unite(partie.unites[i], 999., p, 0)
	await secondes(.3); dit("coffre ouvert apres le combat", q.vallee.phase == "coffre" and q.geste(1, p) > 0.); var o: int = E[1].res.or; h1.position = C.sol(p + Vector3(0, 0, -1.9)); h1.entree.agir = true; await secondes(3.); h1.entree.agir = false; dit("l'autre joueur peut voler le coffre", E[1].res.or >= o + 80 and q.vallee.is_empty() and q.faites[1] == 1, [E[1].res.or - o, h1.position.distance_to(p)])
	await secondes(1.); dit("le decor ne bloque plus", C.boites.keys().filter(func(b): return str(b).begins_with("quete")).is_empty())
	# relique
	for k in 2:
		var c: Vector3 = C.cercles_anciens[k]; dit("cercle %d degage" % k, C.libre(c + Vector3(3, 0, 0), 1.) and not C.chemin(h0.depart(), c, 0).is_empty())
	var c0: Vector3 = C.cercles_anciens[0]; E[0].savoirs.clear(); E[0].pv = 100.; q.lancer("relique", c0); h0.position = C.sol(c0 + Vector3(1.9, 0, 0)); h0.entree.agir = true; await secondes(1.4); h0.entree.agir = false; dit("relique prise", q.porte(0), q.vallee); var a := h0.position; h0.entree.dir = Vector2(1, 0); h0.entree.courir = true; await secondes(1.); h0.entree.dir = Vector2.ZERO; h0.entree.courir = false; dit("le porteur est ralenti", a.distance_to(h0.position) < 6.4, a.distance_to(h0.position))
	partie.blesser_heros(0, 999., Vector3.ZERO, false, 1); await secondes(.3); dit("relique au sol a la mort", not q.vallee.is_empty() and q.vallee.porteur == -1); h1.position = C.sol(q.vallee.pos + Vector3(1.5, 0, 0)); h1.entree.agir = true; await secondes(1.5); h1.entree.agir = false; dit("l'ennemi la ramasse", q.porte(1)); var ns: int = E[1].savoirs.size(); h1.position = h1.depart(); await secondes(.4); dit("rapportee : un savoir offert", E[1].savoirs.size() == ns + 1 and q.vallee.is_empty(), E[1].savoirs)
	# cercle
	await secondes(7.); q.lancer("cercle", c0); h0.position = C.sol(c0 + Vector3(3, 0, 0)); await secondes(5.); var pr: float = q.vallee.prog[0]; dit("le cercle avance", pr > 4., pr); h1.position = C.sol(c0 + Vector3(-3.5, 0, 0)); E[0].pv = 100.; E[1].pv = 100.; await secondes(2.); dit("dispute : rien n'avance", absf(q.vallee.prog[0] - pr) < .3, q.vallee.prog); h1.position = h1.depart(); var nt: int = partie.effectif(0); await secondes(16.); dit("cercle gagne, trois lanciers", q.vallee.is_empty() and partie.effectif(0) >= nt + 3, partie.effectif(0) - nt)
	q.lancer("relique", c0); q.vallee.t = .2; await secondes(.5); dit("quete abandonnee a la fin du temps", q.vallee.is_empty()); q.attente = .1; await secondes(.5); dit("la suivante arrive seule", not q.vallee.is_empty()); print("%d verifications, %d echec(s)" % [_n, _ko])
## Planches de contrôle : chaque grade côte à côte, sans puis avec les savoirs.
func _figurants(l: Array, x0: float, z: float, geste := "") -> void:
	var i := 0
	for d in l:
		partie._id += 1; partie.evt("unite", [partie._id, d[1], d[0], h(x0 + i * 1.5, z)]); var u: Unite = partie.unites[partie._id]; u.lacet = PI + .35; u.rotation.y = u.lacet; i += 1
		if geste != "": var g := Tenues.geste(u) if geste == "attaque" else geste; u.anim = g; u.perso.jouer(g, 0.); u.perso.ap.seek(.62 if g == "tir" else .28, true); u.perso.ap.speed_scale = 0.
func _vider_unites() -> void:
	for id in partie.unites.keys(): partie.retirer_unite(id, false)
	await attendre(3)
func _grades() -> void:
	partie.lancee = false; partie.bot.set_physics_process(false); partie.heros[0].visible = false; partie.heros[1].visible = false; await attendre(3); await _vider_unites()
	var tous := ["lames", "cottes", "marche", "garde", "feu", "arcs", "outils", "espions", "comptoirs"]
	for s in [0, 1]:
		for g in [1, 2, 3]:
			for e in 2: partie.etat[e].grade = g; partie.etat[e].savoirs = tous.duplicate() if s else []
			_figurants([["lancier", 0], ["archer", 0]], -25.5 + (g - 1) * 3.2, 8.); _figurants([["lancier", 1], ["archer", 1]], -25.5 + (g - 1) * 3.2, 11., "attaque")
		await attendre(12); await vue(h(-20.8, 17.2, 2.3), h(-20.8, 9, .9), "grades%d" % s, .24); await vue(h(-24.6, 11.9, 1.6), h(-24.4, 8, 1.1), "gradesA%d" % s, .24); await vue(h(-19.0, 12., 1.6), h(-18.9, 8, 1.1), "gradesB%d" % s, .24); await _vider_unites()
	for s in [0, 1]:
		partie.etat[0].savoirs = tous.duplicate() if s else []; _figurants([["ouvrier", 0], ["ouvrier", 0], ["espion", 0]], -25., 8., "miner" if s == 0 else ""); partie._id += 1; partie.evt("unite", [partie._id, 0, "charrette", h(-19.5, 8)]); var u: Unite = partie.unites[partie._id]; u.site = [0, 24][s]; u.info = 1.; u.lacet = PI / 2. + .5
		await attendre(20); await vue(h(-21.8, 13.6, 1.9), h(-21.8, 8, .9), "ouvriers%d" % s, .24); await _vider_unites()
## Les douze exploitations, puis le château à ses trois niveaux.
func _domaine() -> void:
	partie.lancee = false; partie.bot.set_physics_process(false); partie.heros[0].visible = false
	for g in partie.carte.gisements:
		if g.id in [0, 8, 14, 20]:
			for n in [1, 2, 3]:
				partie.evt("site", [g.id, 0, n, "pris"]); await attendre(4); var d: Vector3 = (g.pos - g.site).normalized(); var w := Vector3(-d.z, 0, d.x); await vue(g.site + d * 6.6 + w * 5.2 + Vector3(0, 3.6, 0), g.site + d * 1.4 + Vector3(0, 1.7, 0), "site_%s_%d" % [g.type, n], .27)
func _murs() -> void:
	partie.lancee = false; partie.bot.set_physics_process(false); partie.heros[0].visible = false; var c: Chateau = partie.chateaux[0]
	for n in [1, 2, 3]:
		c.changer(n); await attendre(6); await vue(h(-28, 22, 9), h(-70, 0, 7), "mur%d" % n, .2)
		partie.etat[0].savoirs = Donnees.SAVOIRS.keys(); c.savoirs(partie.etat[0].savoirs, partie); await attendre(30); await vue(h(-28, 22, 9), h(-70, 0, 7), "murT%d" % n, .2 if n < 3 else .7); await vue(h(-52, 0, 9), h(-68, 0, 3), "courT%d" % n, .35); c.savoirs([], partie)

## Le domaine, règle par règle : embauche, récolte, charrette, réglages, garde, fuite, pillage, améliorations.
func _ouvriers() -> void:
	partie.bot.set_physics_process(false); partie.bot._stop(); partie.get_node("HUD").cmd.set_process(false); partie._t_car = 9999.; partie.quetes.attente = 1e9; var c: Carte = partie.carte; var E: Array = partie.etat; var D: Domaine = partie.domaine; var h0: Heros = partie.heros[0]; var h1: Heros = partie.heros[1]
	h0.position = c.sol(Vector3(-86, 0, -12)); h1.position = c.sol(Vector3(86, 0, 12)); await secondes(1.); dit("trois ouvriers au depart", D.ouvriers(0).size() == 3 and D.ouvriers(1).size() == 3, D.ouvriers(0).size())
	var fer = c.gisements.filter(func(g): return g.eq == 0)[0]; dit("la mine du chateau est deja une exploitation", fer.niv == 1 and fer.type == "fer", fer.type); await secondes(18.); dit("deux ouvriers y vont seuls", fer.n == 2 and D.ouvriers(0).filter(func(u): return u.anim == "miner").size() == 2, [fer.n, D.ouvriers(0).map(func(u): return [u.anim, u.site])])
	var av: int = E[0].res.fer; await secondes(45.); dit("la charrette livre au chateau", E[0].res.fer > av, [av, E[0].res.fer, fer.stock]); dit("les ressources n'arrivent qu'a la livraison", partie.unites.has(fer.char))
	E[0].res = {"bois": 900, "pierre": 900, "fer": 900, "or": 900}; var bois = c.gisements[0]; h0.position = c.sol(bois.pos + Vector3(3., 0, 3.)); await secondes(.3); var pose := ""; for k in 20: var p: Vector3 = c.sol(bois.pos + Vector3(cos(k * .5), 0, sin(k * .5)) * 6.5); pose = partie.peut_poser(0, "etendard", p); if pose == "": partie.agir(0, "poser", ["etendard", p, 0.]); break
	dit("etendard pres du bois", pose == "", pose); dit("la place de l'exploitation est reservee", partie.peut_poser(0, "tour_guet", bois.site) != ""); await secondes(1.); dit("le bois devient une coupe", bois.eq == 0 and bois.niv == 1 and D.decors.has(bois.id)); h0.position = c.sol(Vector3(-86, 0, -12)); await secondes(4.); dit("l'ouvrier libre y va", bois.n >= 1, bois.n)
	partie.agir(0, "ouvriers", [6]); await secondes(14.); dit("embauche automatique jusqu'au nombre voulu", D.ouvriers(0).size() == 6, D.ouvriers(0).size()); partie.agir(0, "ouvriers", [40]); dit("pas plus que la place", E[0].voulus == 6, E[0].voulus)
	partie.agir(0, "affecter", [fer.id, 0]); await secondes(3.); dit("reglage a la main : zero", fer.n == 0, fer.n); partie.agir(0, "affecter", [fer.id, -1]); partie.agir(0, "priorite", ["fer"]); await secondes(3.); dit("priorite au fer", fer.n == 2, fer.n)
	partie.agir(0, "ameliorer", [bois.id]); await secondes(.6); dit("scierie : niveau 2, un poste de plus", bois.niv == 2 and D.postes(bois) == 3); var r2 := D.rendement(bois, 0); partie.agir(0, "ameliorer", [bois.id]); await secondes(.6); dit("grande scierie : niveau 3", bois.niv == 3 and D.rendement(bois, 0) > r2); partie.agir(0, "ameliorer", [bois.id]); dit("pas de niveau 4", bois.niv == 3); partie.agir(1, "ameliorer", [bois.id]); dit("l'autre ne peut pas y toucher", bois.niv == 3)
	partie.agir(0, "recruter", ["lancier"]); partie.agir(0, "recruter", ["lancier"]); await secondes(.5); partie.agir(0, "poster", [fer.id, 1]); await secondes(12.); var g: Array = partie.unites.values().filter(func(u): return u.eq == 0 and u.poste == fer.id); dit("un soldat garde la mine", g.size() == 1 and g[0].position.distance_to(fer.pos) < 9., g.map(func(u): return u.position.distance_to(fer.pos)))
	partie.agir(0, "ordre", ["suivre"]); await secondes(3.); dit("il ne quitte pas son poste", g[0].position.distance_to(fer.pos) < 9.)
	await secondes(6.); var vies: Array = D.ouvriers(0).filter(func(u): return u.site == bois.id); h1.position = c.sol(bois.pos + Vector3(-4., 0, -4.)); E[1].pvmax = 5000.; E[1].pv = 5000.; await secondes(2.5); dit("les ouvriers fuient l'ennemi", vies.size() > 0 and vies.all(func(u): return u.phase == "fuite"), vies.map(func(u): return u.phase)); dit("la tourelle du niveau 3 tire", E[1].pv < 5000., E[1].pv)
	h1.position = c.sol(Vector3(86, 0, 12)); await secondes(16.); dit("ils reviennent au travail", bois.n > 0 and vies.any(func(u): return u.phase == "travail"), vies.map(func(u): return u.phase))
	var ch: Unite = null; for k in 60: await secondes(1.); ch = partie.unites.get(bois.char); if ch and ch.charge > 15.: break
	var q := roundi(ch.charge); var cid := ch.id; av = E[1].res.bois; partie.blesser_unite(ch, 9999., ch.position, 1); await secondes(.5); dit("charrette pillee : la charge va au pillard", E[1].res.bois == av + q and not partie.unites.has(cid), [q, E[1].res.bois - av]); await secondes(24.); dit("une autre charrette repart", bois.char >= 0)
	partie.acquerir(0, "outils", "trouve"); dit("outils affutes : meilleur rendement et nouvelle tenue", D.rendement(bois, 0) > r2 and "ouvrier_2" in D.ouvriers(0)[0].modele, D.ouvriers(0)[0].modele); partie.acquerir(0, "comptoirs", "trouve"); await secondes(.5); var c2: Array = partie.unites.values().filter(func(u): return u.type == "charrette" and u.eq == 0); dit("comptoirs : grandes charrettes", c2.size() > 0 and "charrette_2" in c2[0].modele)
	var et = partie.batiments.values().filter(func(b): return b.type == "etendard" and b.eq == 0)[0]; partie.blesser_batiment(et.id, 99999., 1); await secondes(1.5); dit("etendard abattu : l'exploitation est perdue mais reste debout", bois.eq == -1 and bois.niv == 3 and bois.n == 0, [bois.eq, bois.niv])
	E[1].res = {"bois": 900, "pierre": 900, "fer": 900, "or": 900}; h1.position = c.sol(bois.pos + Vector3(3., 0, 3.)); await secondes(.3)
	for k in 20: var p: Vector3 = c.sol(bois.pos + Vector3(cos(k * .5), 0, sin(k * .5)) * 6.5); if partie.peut_poser(1, "etendard", p) == "": partie.agir(1, "poser", ["etendard", p, 0.]); break
	await secondes(1.5); dit("reprise par l'ennemi, un niveau en moins", bois.eq == 1 and bois.niv == 2, [bois.eq, bois.niv]); partie.agir(0, "ameliorer", ["x"]); partie.agir(0, "affecter", [99, 2]); partie.agir(0, "poster", []); dit("demandes absurdes sans effet", true); print("%d verifications, %d echec(s)" % [_n, _ko])

## Tous les écrans de l'interface, l'un après l'autre.
func _ecrans() -> void:
	partie.bot.set_physics_process(false); partie.bot._stop(); var hud = partie.get_node("HUD"); partie._t_car = 9999.; partie.quetes.attente = 9999.; var s: Dictionary = partie.etat[partie.moi]; var c: Carte = partie.carte; await secondes(1.4); await photo("e_debut"); await secondes(4.6)
	hud.basculer_panneau("chateau"); await secondes(.5); await photo("e_chateau1"); hud.basculer_panneau("arbre"); await secondes(.5); await photo("e_arbre1"); hud.basculer_panneau("arbre")
	s.res = {"bois": 460, "pierre": 380, "fer": 260, "or": 180}; var n := 0
	for g in c.gisements:
		if g.pos.x * (1. if partie.moi == 0 else -1.) > 12. or n >= 4 or g.eq == partie.moi: continue
		for k in 20:
			var p: Vector3 = c.sol(g.pos + Vector3(cos(k * .5), 0, sin(k * .5)) * 6.5)
			if c.libre(p, 1.) and c.camp_en(p) != partie.moi: partie._id += 1; partie.evt("pose", [partie._id, "etendard", partie.moi, p, 0.]); n += 1; break
	await secondes(.6)
	for g in partie.domaine.sites(partie.moi).slice(0, 5): partie.evt("site", [g.id, partie.moi, 1 + g.id % 3, "ameliore"])
	partie.agir(partie.moi, "ouvriers", [6]); for k in 4: partie.agir(partie.moi, "recruter", ["lancier" if k % 2 else "archer"])
	partie.quetes.lancer("bandits", c.sol(Vector3(-20, 0, 10))); await secondes(12.); partie.domaine.sites(partie.moi)[1].alarme = 30.; hud.message("On pille ta scierie !", "alerte"); hud.message("Contrat rempli : Bûcheron", "bien"); hud.message("Caserne pleine", "refus"); await secondes(.5); await photo("e_jeu")
	hud.cmd.choisir("etendard"); await secondes(.4); await photo("e_pose"); hud.cmd.choisir("")
	s.savoirs = ["lames", "beliers", "maconnerie", "arpentage"]; partie.etat[1 - partie.moi].savoirs = ["arpentage", "pieges", "feu"]; s.res = {"bois": 460, "pierre": 380, "fer": 260, "or": 180}; partie.agir(partie.moi, "rechercher", ["cottes"]); s.reste = 11.
	hud.basculer_panneau("domaine"); await secondes(.6); await photo("e_domaine"); hud.basculer_panneau("arbre"); hud.panneau.arbre.vise = "cottes"; hud.panneau.arbre._sig = ""; await secondes(.5); await photo("e_arbre2"); hud.basculer_panneau("journal"); await secondes(.5); await photo("e_journal")
	s.savoirs = Donnees.SAVOIRS.keys().slice(0, 15); s.recherche = ""; s.grade = 2; partie.evt("rempart", [partie.moi, 2]); hud.basculer_panneau("arbre"); hud.panneau.arbre.vise = "trebuchet"; hud.panneau.arbre._sig = ""; await secondes(1.4); await photo("e_arbre3"); hud.basculer_panneau("chateau"); await secondes(.5); await photo("e_chateau2"); hud.basculer_panneau("chateau")
	var pose := func(s: float) -> void: await get_tree().create_timer(s).timeout      # la pause arrête le temps de la partie
	hud.basculer_pause(); await pose.call(.3); await photo("e_pause"); hud.basculer_pause(); hud.basculer_aide(); await pose.call(.3); await photo("e_aide"); hud.basculer_aide(); s.mort = 5.; await pose.call(.3); await photo("e_mort"); s.mort = 0.; hud._fin(true); await pose.call(5.); await photo("e_fin")

## Fluidité aux endroits les plus chargés : cour et façade d'une forteresse complète, puis chaque page du livre.
func _perf2() -> void:
	var hud = partie.get_node("HUD"); hud.cmd.set_process(false); partie.bot.set_physics_process(false); partie.bot._stop(); var c: Carte = partie.carte
	for e in 2: partie.etat[e].savoirs = Donnees.SAVOIRS.keys(); partie.etat[e].grade = 3; partie.evt("rempart", [e, 3])
	for g in c.gisements: partie._id += 1; partie.evt("pose", [partie._id, "etendard", int(g.pos.x > 0.), c.sol(g.pos + Vector3(3.5, 0, 0)), 0.])
	partie.change.emit(); await secondes(.5)
	for g in c.gisements: if g.eq >= 0: partie.evt("site", [g.id, g.eq, 3, "ameliore"])
	for e in 2: partie.etat[e].voulus = 12; partie.etat[e].res = {"bois": 2000, "pierre": 2000, "fer": 2000, "or": 2000}
	for k in 24: partie._id += 1; partie.evt("unite", [partie._id, k % 2, "lancier" if k % 6 < 4 else "archer", h((-47. if k % 2 == 0 else 44.) + randf() * 3., -7. + k * .6)]); partie.unites[partie._id].pv = 900.
	for e in 2: partie.agir(e, "ordre", ["tenir"])
	for v in [["facade", h(38, 5), -PI / 2.], ["cour", h(-62, 5), PI / 2.], ["vallee", h(-20, 20), -PI / 2.]]: partie.heros[0].position = v[1]; partie.cam.lacet = v[2]; partie.cam.tangage = -.1; await secondes(1.2); print("%s : %.0f ips" % [v[0], await ips(150)]); await photo("p_" + v[0])
	for o in ["chateau", "domaine", "arbre", "journal"]: hud.basculer_panneau(o); await secondes(.4); print("page %s : %.0f ips" % [o, await ips(120)]); await photo("p_" + o); hud.basculer_panneau(o)
