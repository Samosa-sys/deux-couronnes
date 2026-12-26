class_name Unite extends Node3D
## Soldat, espion, ouvrier, charrette ou caravane. L'hôte réfléchit ; l'autre joueur reçoit les positions et lisse.
var id := 0; var eq := 0; var type := "lancier"; var partie; var carte: Carte; var perso: Personnage; var chariot: Node3D
var pv := 1.; var pvmax := 1.; var lacet := 0.; var anim := "repos"; var mort := false; var visible_ennemi := true
var cible = null; var ancre := Vector3.ZERO; var place := 0; var route := PackedVector2Array(); var i_route := 0; var but := Vector3.ZERO; var t_route := 0.; var t_pense := 0.; var t_att := 0.; var coup := -1.; var entrave := 0.; var vit := Vector3.ZERO
var phase := "aller"; var attente := 0.; var butin := ""; var repere := 0.; var agresseur := -1; var points := []; var c_pos := Vector3.ZERO; var c_lacet := 0.; var marque: Label3D; var _pas := 0.
var site := -1; var poste := -1; var creneau := 0; var charge := 0.; var info := 1.; var modele := ""; var _t_vue := 0.; var _roues := []; var _charges := []; var _outil := ""
func soldat() -> bool: return type == "lancier" or type == "archer"
func preparer(i: int, e: int, ty: String, p: Vector3, pa) -> void:
	id = i; eq = e; type = ty; partie = pa; carte = pa.carte; position = p; c_pos = p; ancre = p; perso = Personnage.new(); add_child(perso)
	match type:
		"lancier", "archer", "espion", "ouvrier": habiller()
		"charrette":
			habiller(); perso.position = Vector3(0, 0, -1.75)
		"caravane":
			perso.preparer("espion", -1, []); perso.position = Vector3(0, 0, -2.6); chariot = Materiaux.modele("chariot"); chariot.rotation.y = PI / 2.; add_child(chariot)
			_roues = chariot.find_children("roue*", "", true, false)
			for d in [Vector3(-.3, .95, -.3), Vector3(-.4, .95, .5)]: var c := Materiaux.modele("caisse"); c.position = Vector3(d.z, d.y, d.x); chariot.add_child(c)
	if type == "espion" and eq == partie.moi: marque = Label3D.new(); marque.text = "ESPION"; marque.font_size = 40; marque.pixel_size = .004; marque.billboard = BaseMaterial3D.BILLBOARD_ENABLED; marque.no_depth_test = true; marque.position.y = 2.2; marque.modulate = Color(1, .9, .6); add_child(marque)
	pvmax = {"caravane": 170.}.get(type, 0.); if pvmax == 0.: pvmax = Donnees.UNITES[type].pv * partie.bonus_vie(eq)
	pv = pvmax; t_pense = randf() * .3; t_route = randf()
	_loin()
func _loin() -> void: for m in find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 95.
## Donne à l'unité l'allure de son niveau : modèle, armes et marques des savoirs acquis. Rappelé à chaque progrès.
func habiller() -> void:
	var t: Dictionary = Tenues.de(type, eq, partie); var cle := str(t)
	if cle == modele or mort: return
	var neuf := modele != ""; modele = cle; var av := perso
	perso = Personnage.new(); perso.position = av.position; add_child(perso); perso.preparer(t.modele, eq, t.armes); perso.options(t.options); perso.jouer(anim, 0.)
	av.queue_free()
	if type == "charrette":
		if chariot: chariot.queue_free()
		chariot = Materiaux.modele(t.chariot, eq); chariot.rotation.y = PI / 2.; add_child(chariot)
		_charges = chariot.find_children("charge_*", "", true, false); _roues = chariot.find_children("roue*", "", true, false)
		for c in _charges: c.visible = false
	_outil = ""; _loin()
	if neuf and visible: partie.effets.eclat_niveau(position)
func _process(d: float) -> void:
	if mort: return
	if not partie.serveur: var av := position; position = position.lerp(c_pos, 1. - exp(-d * 9.)); vit = (position - av) / maxf(d, .001); lacet = c_lacet
	rotation.y = lerp_angle(rotation.y, lacet, 1. - exp(-d * 9.)); position.y = carte.hauteur(position.x, position.z)
	_t_vue -= d
	if _t_vue <= 0.: _t_vue = .4 + randf() * .1; var pres: bool = partie.cam == null or partie.cam.global_position.distance_squared_to(global_position) < 9400.; perso.ap.active = pres or mort; _t_vue_fait()
	if chariot: var n := carte.normale(position.x, position.z); chariot.rotation.z = lerpf(chariot.rotation.z, asin(clampf(n.dot(Vector3(sin(lacet), 0, cos(lacet))), -.5, .5)) * -1., d * 3.); for r in _roues: r.rotate_z(-vit.length() * d / .75)
	_pas += d * vit.length(); if _pas > 1.6: _pas = 0.; if type != "espion": Sons.ici("pas", position, -20.)
	var vu: bool = eq == partie.moi or eq == 2 or type != "espion" or visible_ennemi; visible = vu
## Ce qui peut attendre une demi-seconde : l'outil en main, le tas dans la charrette.
func _t_vue_fait() -> void:
	if type == "ouvrier": _tenir_outil()
	elif type == "charrette": for c in _charges: c.visible = info > .04 and site >= 0 and c.name.begins_with("charge_" + carte.gisements[site].type); c.scale.y = lerpf(.35, 1., info)
func vitesse() -> float:
	if type == "caravane": return 2.5
	if type == "charrette": return Donnees.UNITES.charrette.vitesse * (1.2 if partie.a_savoir(eq, "comptoirs") else 1.)
	if type == "ouvrier": return Donnees.UNITES.ouvrier.vitesse
	return Donnees.UNITES[type].vitesse * (1.35 if type == "espion" and partie.a_savoir(eq, "espions") else 1.) * (1.25 if type != "espion" and partie.a_savoir(eq, "marche") else 1.)
func portee() -> float: return Donnees.UNITES[type].portee + (partie.bonus_portee(eq) if type == "archer" else 0.)
## --- Côté hôte ---
func penser(d: float) -> void:
	t_pense -= d; t_att -= d; entrave = maxf(0., entrave - d); repere = maxf(0., repere - d); visible_ennemi = repere > 0.
	if coup > 0.: coup -= d; if coup <= 0.: _porter()
	if type == "espion": _espion(d); return
	if type == "ouvrier": partie.domaine.penser_ouvrier(self, d); return
	if type == "charrette": partie.domaine.penser_charrette(self, d); return
	if type == "caravane": _caravane(d); return
	if t_pense <= 0.: t_pense = .28; cible = partie.chercher_cible(self); if poste >= 0 and position.distance_to(carte.gisements[poste].pos) > 19.: cible = null; t_pense = 1.5
	if poste >= 0: ancre = _faction()
	if t_pense == .28: if eq == 3 and position.distance_to(ancre) > 17.: cible = null; t_pense = 2.5      # les bandits ne quittent pas leur camp
	if has_meta("docile"): cible = null
	var o: String = partie.etat[eq].ordre if eq < 2 and poste < 0 else "garde"; var voulu := position; var loin := portee(); var stop := .7
	if cible != null and partie.cible_valide(cible):
		var cp: Vector3 = partie.cible_pos(cible); var l = (cp - position).length() - partie.cible_rayon(cible)
		if l < loin: _regarder(cp, d); stop = 99.; if t_att <= 0. and coup <= 0. and entrave <= 0.: t_att = Donnees.UNITES[type].cadence * randf_range(.9, 1.15); coup = .3 if type != "archer" else .68; anim = Tenues.geste(self); perso.jouer(anim, .08, 1.05, true)
		voulu = cp
	elif o == "suivre": var h: Heros = partie.heros[eq]; var a := h.lacet; var rang := place / 5; var col := place % 5; var w := Vector3((col - 2) * 1.5, 0, 2.6 + rang * 1.6).rotated(Vector3.UP, a); voulu = h.position + w if h.vivant() else ancre
	elif o == "assaut": voulu = partie.but_assaut(eq); stop = 1.5
	else: voulu = ancre
	if stop < 90.: _aller(voulu, d, vitesse() * (1.5 if o == "suivre" and cible == null and position.distance_to(voulu) > 7. else 1.), stop)
	else: vit = vit.lerp(Vector3.ZERO, d * 10.)
	_finir(d)
func _porter() -> void:
	if cible == null or not partie.cible_valide(cible): return
	var cp: Vector3 = partie.cible_pos(cible); var l = (cp - position).length() - partie.cible_rayon(cible)
	if l < portee() + .8: partie.coup_unite(self, cible)
func _regarder(p: Vector3, d: float) -> void: lacet = lerp_angle(lacet, atan2(-(p.x - position.x), -(p.z - position.z)), 1. - exp(-d * 9.))
func _aller(p: Vector3, d: float, v: float, stop := .8) -> bool:
	var plat := (p - position) * Vector3(1, 0, 1); var l := plat.length()
	if l < stop or entrave > 0.: vit = vit.lerp(Vector3.ZERO, 1. - exp(-d * 10.)); return l < stop
	t_route -= d; var dir := plat / l
	if l > 5. or not route.is_empty():
		if t_route <= 0. or route.is_empty(): t_route = randf_range(.9, 1.4) + l * .008; route = carte.chemin(position, p, _camp_route()); i_route = 1
		while i_route < route.size() and Vector2(position.x, position.z).distance_to(route[i_route]) < 1.5: i_route += 1
		if i_route < route.size(): dir = Vector3(route[i_route].x - position.x, 0, route[i_route].y - position.z).normalized()
		elif l < 5.: route = PackedVector2Array()
	vit = vit.lerp(dir * v, 1. - exp(-d * 7.)); return false
func _camp_route() -> int: return 2 if type == "espion" or eq > 1 else eq
func _finir(d: float) -> void:
	for u in partie.voisins(position):
		if u != self and not u.mort: var e = position - u.position; var l2 = e.x * e.x + e.z * e.z; var m := 1. if not u.chariot and not chariot else 4.; if l2 < m and l2 > .0001: var l := sqrt(l2); vit += Vector3(e.x, 0, e.z) / l * (sqrt(m) - l) * 5. * (.1 if chariot else 1.) * (.25 if u.type == "ouvrier" or type == "ouvrier" else 1.)
	position += vit * d; position = carte.pousser(position, .38, _camp_route()); var r := vit.length()
	if r > .5 and coup <= 0.: if cible == null or r > 1.5: lacet = lerp_angle(lacet, atan2(-vit.x, -vit.z), 1. - exp(-d * 8.))
	if coup <= 0. and t_att < Donnees.UNITES.get(type, {"cadence": 9.}).cadence - .75 or r > 1.5: anim = ("discret" if type == "espion" else ("course" if r > 5.2 else "marche")) if r > .55 else "repos"; perso.jouer(anim, .18, clampf(r / (6.2 if anim == "course" else (3. if anim == "marche" else 2.8)), .6, 1.7) if r > .55 else 1.)
## Un soldat posté fait face au dehors, sur un cercle autour de l'exploitation.
func _faction() -> Vector3:
	var g: Dictionary = carte.gisements[poste]; var a := id * 2.399; return carte.sol(g.pos + Vector3(cos(a), 0, sin(a)) * 6.2)
## Pioche ou hache selon ce qu'il récolte ; rien dans les mains quand il fuit.
func _tenir_outil() -> void:
	var o := ""
	if anim == "miner" or anim == "marche":
		var m := 1e9
		for g in carte.gisements: var l: float = g.pos.distance_squared_to(position); if l < m: m = l; o = "hache" if g.type == "bois" else "pioche"
	if o == _outil: return
	_outil = o; for x in ["hache", "pioche"]: perso.montrer(x, x == o)
func _espion(d: float) -> void:
	var c: Vector2 = Carte.CHATEAUX[1 - eq]; var sg := 1. if eq == 1 else -1.; var cible_p := Vector3(c.x - 5.4 * sg, 0, c.y + 11.5 * sg); var maison: Vector2 = Carte.CHATEAUX[eq]
	if partie.espion_repere(self): repere = 2.5; if attente == 0. and not get_meta("vu", false): set_meta("vu", true); partie.evt.rpc("espion_vu", [1 - eq, position])
	match phase:
		"aller": if _aller(cible_p, d, vitesse(), 1.6): phase = "voler"; attente = 8. if not partie.a_savoir(eq, "espions") else 5.; partie.evt.rpc("avis", [eq, "Ton espion fouille la bibliothèque ennemie", "info"])
		"voler": attente -= d; vit = Vector3.ZERO; if attente <= 0.: phase = "retour"; attente = 0.; butin = partie.voler(eq); partie.evt.rpc("avis", [eq, "Butin en main, ton espion rentre", "bien"])
		"retour": if _aller(Vector3(maison.x + 8. * -sg, 0, maison.y), d, vitesse() * 1.1, 4.): partie.livrer_butin(eq, butin); partie.retirer_unite(id, false)
	_finir(d)
func _caravane(d: float) -> void:
	if points.is_empty(): partie.retirer_unite(id, false); return
	if _aller(points[0], d, vitesse() * (1.35 if agresseur >= 0 else 1.), 3.): points.pop_front()
	_finir(d)
func etat_reseau(p: Vector3, l: float, a: String, r: float, vu: float) -> void:
	c_pos = p; c_lacet = l; pv = r * pvmax; visible_ennemi = vu > .5; info = vu
	if a != anim or a in ["pique", "tir", "attaque1", "attaque2"] and not perso.ap.is_playing(): anim = a; perso.jouer(a, .15, 1., true)
func mourir() -> void:
	mort = true; visible = true; if marque: marque.queue_free()
	if chariot: partie.effets.explosion(position); queue_free(); return
	perso.jouer("mort", .08, 1.1, true); Sons.ici("choc_chair", position, 0., .8); var w := create_tween(); w.tween_interval(5.); w.tween_property(self, "position:y", position.y - 1.2, 1.6); w.tween_callback(queue_free)
