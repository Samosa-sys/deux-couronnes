class_name Partie extends Node3D
## Règles du duel. L'hôte (ou l'ordinateur en solo) fait autorité ; les actions passent toutes par agir().
signal avis(texte: String, genre: String); signal touche_moi(force: float); signal change; signal terminee(gagne: bool)
var carte := Carte.new(); var ciel := Ciel.new(); var effets := Effets.new(); var cam := CameraJeu.new(); var chateaux: Array[Chateau] = []; var heros: Array[Heros] = []; var unites := {}; var batiments := {}; var etat := []; var moi := 0; var serveur := true; var bot: Bot; var quetes := Quetes.new(); var domaine := Domaine.new(); var fini := false; var lancee := false; var temps := 0.
var _id := 1; var _t_res := 3.; var _t_sync := 0.; var _t_inst := 0.; var _t_moi := 0.; var _t_car := 40.; var _alertes := {}; var _coups := [0., 0.]; var hostile := -1; var _dmg_porte := [99., 99.]; var _t_front := 0.; var _sale := false; var _boulets := []; var recharge_avis := {}
func _ready() -> void:
	serveur = multiplayer.is_server(); moi = 0 if serveur else 1; var solo: bool = Donnees.reglages.mode == "bot"
	for n in [ciel, carte, effets, quetes, domaine]: add_child(n)
	carte.construire(Donnees.reglages.graine, Donnees.reglages.qualite)
	for e in 2:
		etat.append({"res": Donnees.DEPART.duplicate(), "rempart": 1, "grade": 1, "savoirs": [], "recherche": "", "reste": 0., "porte": Donnees.PV_PORTE[0], "donjon": Donnees.PV_DONJON, "ordre": "suivre", "pv": 100., "pvmax": 100., "mort": 0., "treb": 0., "tues": 0, "vols": 0, "pilles": 0})
		var c := Chateau.new(); add_child(c); c.preparer(e, carte); chateaux.append(c); var h := Heros.new(); add_child(h); h.preparer(e, self, carte); h.pilote = e == moi or (solo and serveur); heros.append(h)
	quetes.preparer(self); domaine.preparer(self); add_child(cam); cam.suivre(heros[moi], carte); heros[moi].frappe_portee.connect(cam.secouer); _sources()
	if solo:
		bot = Bot.new(); bot.preparer(self, 1); add_child(bot); lancee = true
		if Donnees.reglages.didacticiel: add_child(Didacticiel.new())
	else:
		Reseau.tous_prets.connect(func(): lancee = true; change.emit()); Reseau.charge.rpc()
func demander(a: String, args := [], e := -1) -> void:
	if serveur: agir(moi if e < 0 else e, a, args)
	else: _demande.rpc_id(1, a, args)
@rpc("any_peer", "call_remote", "reliable") func _demande(a: String, args: Array) -> void:
	if serveur and multiplayer.get_remote_sender_id() == Reseau.autre: agir(1, a, args)
func a_savoir(e: int, s: String) -> bool: return e < 2 and s in etat[e].savoirs
func bonus_vie(e: int) -> float: return 1. if e > 1 else (1.3 if a_savoir(e, "cottes") else 1.) * (1. + .25 * (etat[e].grade - 1))
func bonus_degats(e: int) -> float: return 1. if e > 1 else (1.25 if a_savoir(e, "lames") else 1.)
func effectif(e: int) -> int:
	var n := 0
	for u in unites.values(): if u.eq == e and u.soldat(): n += 1
	return n
func places(e: int) -> int: return Donnees.PLACES[etat[e].rempart - 1] + (4 if a_savoir(e, "garde") else 0)
## Portée ajoutée aux archers, aux tours et aux remparts.
func bonus_portee(e: int) -> float: return 5. if a_savoir(e, "arcs") else 0.
## Ce que les murs de ce camp encaissent en plus.
func solidite(e: int) -> float: return 1.4 if a_savoir(e, "maconnerie") else 1.
func refus(e: int, t: String) -> void: evt.rpc("avis", [e, t, "refus"])
func payer(e: int, c: Dictionary) -> bool:
	if not Donnees.peut_payer(etat[e].res, c): refus(e, "Il te manque des ressources"); return false
	for k in c: etat[e].res[k] -= c[k]
	return true
## --- Actions, identiques pour l'hôte, l'invité et le bot ---
func agir(e: int, a: String, x: Array) -> void:
	if fini or (etat[e].mort > 0. and a in ["frapper", "miner", "poser"]): return
	match a:
		"frapper": if x.size() == 3 and x[0] is int and x[1] is Vector3 and x[2] is float: _frapper(e, clampi(x[0], 0, 2), x[1], x[2])
		"fouiller": quetes.fouiller(e)
		"ouvriers", "priorite", "affecter", "ameliorer", "poster": domaine.agir(e, a, x)
		"miner": if x.size() == 1 and x[0] is int and x[0] >= 0 and x[0] < carte.gisements.size(): _miner(e, x[0])
		"poser": if x.size() == 3 and Donnees.POSES.has(x[0]) and x[1] is Vector3 and x[2] is float: _poser(e, x[0], x[1], x[2])
		"recruter": if x.size() == 1 and x[0] in ["lancier", "archer", "espion"]: _recruter(e, x[0])
		"rechercher": if x.size() == 1 and Donnees.SAVOIRS.has(x[0]): _rechercher(e, x[0])
		"rempart":
			var n: int = etat[e].rempart; if n < 3 and payer(e, Donnees.REMPARTS[n]): etat[e].rempart = n + 1; etat[e].porte = Donnees.PV_PORTE[n]; evt.rpc("rempart", [e, n + 1]); quetes.noter(e, "batisseur")
		"grade":
			var n: int = etat[e].grade
			if n < 3 and payer(e, Donnees.GRADES[n]):
				etat[e].grade = n + 1; evt.rpc("grade", [e, n + 1])
				for u in unites.values(): if u.eq == e: var r: float = u.pv / u.pvmax; u.pvmax = Donnees.UNITES[u.type].pv * bonus_vie(e); u.pv = r * u.pvmax
		"ordre":
			if x.size() == 1 and x[0] in ["suivre", "tenir", "assaut"]:
				etat[e].ordre = x[0]; evt.rpc("ordre", [e, x[0]])
				for u in unites.values(): if u.eq == e and u.soldat() and u.poste < 0: u.ancre = u.position; u.route = PackedVector2Array()
		"trebuchet":
			if x.size() == 1 and x[0] is Vector3 and a_savoir(e, "trebuchet"):
				if etat[e].treb > 0.: refus(e, "Le trébuchet recharge encore : %d s" % ceili(etat[e].treb)); return
				etat[e].treb = 20. if a_savoir(e, "gregeois") else 40.; var c: Vector2 = Carte.CHATEAUX[e]; var b := carte.sol(x[0]); _boulets.append([2.6, e, b]); evt.rpc("boulet", [Vector3(c.x, 16, c.y), b, 2.6])
func _dans_arc(p: Vector3, y: float, q: Vector3, l: float, r := 0.) -> bool:
	var d := (q - p) * Vector3(1, 0, 1); var n := d.length() - r; if n > l: return false
	return n < .5 or d.normalized().dot(Vector3(-sin(y), 0, -cos(y))) > .3
func _frapper(e: int, k: int, p: Vector3, y: float) -> void:
	if p.distance_to(heros[e].cible_pos if not heros[e].pilote else heros[e].position) > 6. or temps - _coups[e] < .2: return
	_coups[e] = temps; var g: float = [15., 18., 34.][k] * bonus_degats(e); var l: float = [2.5, 2.5, 3.][k]; var lourd: bool = k == 2; var o := 1 - e; var quoi := 0; var h := heros[o]
	if etat[o].mort <= 0. and _dans_arc(p, y, h.position, l, .4): if blesser_heros(o, g, p, lourd, e): quoi = 2
	for u in unites.values(): if u.eq != e and not u.mort and _dans_arc(p, y, u.position, l, 1.1 if u.type == "caravane" else .4): blesser_unite(u, g * 1.35, p, e, lourd); quoi = maxi(quoi, 2)
	for b in batiments.values(): if b.eq != e and b.type != "piege" and _dans_arc(p, y, b.pos, l, 1. if b.type != "palissade" else 1.7): blesser_batiment(b.id, g * (2. if a_savoir(e, "beliers") else 1.), e); quoi = maxi(quoi, 1)
	for b in batiments.values(): if b.eq != e and b.type == "piege" and _dans_arc(p, y, b.pos, l): evt.rpc("detruit", [b.id, e]); quoi = maxi(quoi, 1)
	if etat[o].porte > 0. and _dans_arc(p, y, pos_porte(o), l, 2.2): blesser_porte(o, g * .6 * (2. if a_savoir(e, "beliers") else 1.)); quoi = maxi(quoi, 1)
	elif _dans_arc(p, y, pos_donjon(o), l, 5.6): blesser_donjon(o, g * .6 * (2. if a_savoir(e, "beliers") else 1.)); quoi = maxi(quoi, 1)
	if quoi > 0: evt.rpc("arret", [e, quoi, lourd])
func pos_porte(e: int) -> Vector3: var c: Vector2 = Carte.CHATEAUX[e]; return Vector3(c.x + (17.5 if e == 0 else -17.5), 1.6, c.y)
func pos_donjon(e: int) -> Vector3: var c: Vector2 = Carte.CHATEAUX[e]; return Vector3(c.x + (-6. if e == 0 else 6.), 1.6, c.y)
func _miner(e: int, g: int) -> void:
	var q: Dictionary = carte.gisements[g]; if heros[e].position.distance_to(q.pos) > 6. or temps - _coups[e] < .45: return
	_coups[e] = temps; var n := roundi((8 if not q.riche else 13) * (1.6 if a_savoir(e, "outils") else 1.)); var c := carte.camp_en(q.pos); etat[e].res[q.type] += n; quetes.noter(e, {"bois": "bucheron", "pierre": "carrier"}.get(q.type, ""), n)
	if c == 1 - e: var v: int = mini(n, int(q.stock)); q.stock -= v; v = mini(n - v, etat[c].res[q.type]); etat[c].res[q.type] -= v; etat[e].pilles += n; quetes.noter(e, "pillard", n); alerter(c, "pillage", q.pos, "On pille ton gisement : %s !" % Donnees.NOM_RES[q.type].to_lower())
	evt.rpc("mine", [e, g, n])
func _poser(e: int, ty: String, p: Vector3, a: float) -> void:
	var r := peut_poser(e, ty, p); if r != "": refus(e, r); return
	if payer(e, Donnees.POSES[ty].cout): _id += 1; evt.rpc("pose", [_id, ty, e, carte.sol(p), a]); quetes.noter(e, {"etendard": "frontiere", "tour_guet": "sentinelle"}.get(ty, ""))
func peut_poser(e: int, ty: String, p: Vector3) -> String:
	var c := carte.camp_en(p); if heros[e].position.distance_to(p) > 15.: return "Trop loin"
	if c == 1 - e: return "Ce terrain est à l'ennemi : abats son étendard"
	if ty != "etendard" and c != e: return "Hors de ta frontière : plante d'abord un étendard"
	if carte.gisements.any(func(g): return g.site.distance_to(p) < (3.4 if ty != "palissade" else 2.6) or (ty != "piege" and g.quai.distance_to(p) < 1.6)): return "Garde la place pour l'exploitation"
	if not carte.libre(p, {"palissade": .3, "piege": 1., "etendard": .7, "tour_guet": 1.9}[ty]): return "La place est prise"
	if ty != "palissade":
		for h in heros: if h.position.distance_to(p) < 1.6 and ty != "piege": return "Quelqu'un gêne"
	for b in batiments.values(): if b.pos.distance_to(p) < (11. if ty == "etendard" and b.type == "etendard" else (2.2 if ty != "palissade" else 1.)): return "Trop près d'une autre construction"
	return ""
func _recruter(e: int, ty: String) -> void:
	if ty != "espion" and effectif(e) >= places(e): refus(e, "Caserne pleine : améliore tes remparts"); return
	if payer(e, Donnees.UNITES[ty].cout): var c: Vector2 = Carte.CHATEAUX[e]; var s := 1. if e == 0 else -1.; _id += 1; evt.rpc("unite", [_id, e, ty, Vector3(c.x + (6. + randf() * 3.) * s, 1.6, c.y + randf_range(-4., 4.))])
func _rechercher(e: int, s: String) -> void:
	var d: Dictionary = Donnees.SAVOIRS[s]; if s in etat[e].savoirs: return
	if etat[e].recherche != "": refus(e, "Une recherche est déjà en cours"); return
	for k in d.avant: if not k in etat[e].savoirs: refus(e, "Il faut d'abord : " + Donnees.SAVOIRS[k].nom); return
	if payer(e, d.cout): etat[e].recherche = s; etat[e].reste = d.temps; evt.rpc("avis", [e, "Recherche lancée : " + d.nom, "info"])
func acquerir(e: int, s: String, comment: String) -> void:
	if s in etat[e].savoirs: return
	var av := bonus_vie(e); etat[e].savoirs.append(s); quetes.noter(e, "erudit"); evt.rpc("savoir", [e, s, comment]); var k := bonus_vie(e) / av
	if k != 1.: etat[e].pvmax *= k; etat[e].pv *= k; for u in unites.values(): if u.eq == e: u.pvmax *= k; u.pv *= k
	if s == "arpentage": _sources()
## Les unités rangées par cases de trois mètres : chacun ne regarde que ses voisins.
var _cases := {}
func _ranger_voisins() -> void:
	_cases.clear()
	for u in unites.values():
		var k := Vector2i(floori(u.position.x / 3.), floori(u.position.z / 3.))
		if _cases.has(k): _cases[k].append(u)
		else: _cases[k] = [u]
func voisins(p: Vector3) -> Array:
	var l := []; var i := floori((p.x - 1.5) / 3.); var j := floori((p.z - 1.5) / 3.)
	for k in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]: if _cases.has(k): l.append_array(_cases[k])
	return l
## Un camp a progressé : ses gens, ses murs et ses constructions changent d'allure sous les yeux de tous.
func rhabiller(e: int) -> void:
	for u in unites.values(): if u.eq == e: u.habiller()
	heros[e].habiller(); chateaux[e].savoirs(etat[e].savoirs, self)
	for b in batiments.values(): if b.eq == e: _monter_batiment(b, true)
func _monter_batiment(b: Dictionary, neuf := false) -> void:
	var m: String = Tenues.batiment(b.type, b.eq, self); var o: Array = Tenues.options_batiment(b.type, b.eq, self); var cle := m + str(o)
	if b.get("modele", "") == cle: return
	b["modele"] = cle; var av = b.get("noeud"); var n := Materiaux.modele(m, b.eq); n.position = b.pos; n.rotation.y = b.ang; add_child(n); b["noeud"] = n
	if b.type == "tour_guet":
		var x := Materiaux.modele("tour_options", b.eq); Materiaux.options(x, o); n.add_child(x)
		if "feu" in o: for a in [.8, 3.94]: n.add_child(Effets.flamme(Vector3(1.75 * cos(a), 7.75, -1.75 * sin(a)), .55))
	if b.type == "piege": var pt := n.find_child("piege_pointes*", true, false); if pt: pt.position.y = -.92 if not b.get("sorti", false) else 0.
	if av: av.queue_free()
	if neuf and (b.type != "piege" or b.eq == moi): effets.eclat_niveau(b.pos, 1.4); effets.poussiere(b.pos, 8, 1.2)
## --- Espionnage ---
func voler(e: int) -> String:
	var l := []
	for s in etat[1 - e].savoirs: if not s in etat[e].savoirs: l.append(s)
	return l.pick_random() if not l.is_empty() else "or"
func livrer_butin(e: int, b: String) -> void:
	etat[e].vols += 1; quetes.noter(e, "voleur")
	if b != "or" and not b in etat[e].savoirs: acquerir(e, b, "vole"); evt.rpc("avis", [1 - e, "Un espion t'a volé un savoir : " + Donnees.SAVOIRS[b].nom, "alerte"])
	else: var n: int = mini(90, int(etat[1 - e].res.or * .4) + 20); etat[1 - e].res.or = maxi(0, etat[1 - e].res.or - n); etat[e].res.or += n; evt.rpc("avis", [e, "Ton espion rapporte %d or" % n, "bien"]); evt.rpc("avis", [1 - e, "Un espion a vidé un coffre : %d or" % n, "alerte"])
func espion_repere(u: Unite) -> bool:
	var o: int = 1 - u.eq; if a_savoir(o, "oeil"): return true
	if etat[o].mort <= 0. and heros[o].position.distance_to(u.position) < 9.: return true
	for v in unites.values(): if v.eq == o and not v.mort and v.soldat() and v.position.distance_to(u.position) < 5.: return true
	if not a_savoir(u.eq, "espions"): for b in batiments.values(): if b.eq == o and b.type == "tour_guet" and b.pos.distance_to(u.position) < 15.: return true
	return false
## --- Cibles des troupes ---
func chercher_cible(u: Unite):
	var o: String = etat[u.eq].ordre if u.eq < 2 else "garde"; var l: float = {"suivre": 11., "tenir": 13., "assaut": 10., "garde": 12.}[o] + (5. + bonus_portee(u.eq) if u.type == "archer" else 0.); var m = null
	for e in 2: if e != u.eq and etat[e].mort <= 0. and (u.eq < 2 or u.eq == 3 or hostile == e): var d := heros[e].position.distance_to(u.position); if d < l: l = d; m = ["h", e]
	for v in unites.values(): if v.eq != u.eq and not v.mort and (v.type != "espion" or v.repere > 0.) and (v.eq < 2 or v.eq == 3 or hostile == u.eq) and (u.eq < 2 or u.eq == 3 or hostile == v.eq): var d: float = v.position.distance_to(u.position) + (0. if v.soldat() else (8. if o == "assaut" else 4.)); if d < l: l = d; m = ["u", v.id]
	if m != null or u.eq > 1 or u.poste >= 0: return m
	l = 9. if o == "assaut" else (7. if o == "suivre" else 0.)
	for b in batiments.values(): if b.eq != u.eq and b.type != "piege": var d: float = b.pos.distance_to(u.position); if d < l: l = d; m = ["b", b.id]
	if m == null:
		var c := 1 - u.eq
		if etat[c].porte > 0.:
			if u.position.distance_to(pos_porte(c)) < 9. + (8. + bonus_portee(u.eq) if u.type == "archer" else 0.) and o != "tenir": return ["p", c]
		elif o == "assaut" and u.position.distance_to(pos_donjon(c)) < 22.: return ["d", c]
	return m
func but_assaut(e: int) -> Vector3: var p := pos_porte(1 - e); return p + Vector3(4. if e == 0 else -4., 0, 0) * (-1. if etat[1 - e].porte > 0. else 1.) + (Vector3.ZERO if etat[1 - e].porte > 0. else Vector3(4. if e == 0 else -4., 0, 0))
func cible_valide(c) -> bool:
	match c[0]:
		"h": return etat[c[1]].mort <= 0.
		"u": return unites.has(c[1]) and not unites[c[1]].mort
		"b": return batiments.has(c[1])
		"p": return etat[c[1]].porte > 0.
	return true
func cible_pos(c) -> Vector3:
	match c[0]:
		"h": return heros[c[1]].position
		"u": return unites[c[1]].position
		"b": return batiments[c[1]].pos
		"p": return pos_porte(c[1])
	return pos_donjon(c[1])
func cible_rayon(c) -> float: return {"h": .4, "u": .4, "b": 1.2, "p": 1.6, "d": 5.8}[c[0]]
func cible_proche(h: Heros, dir: Vector3, l: float):
	var m = null; var o := 1 - h.eq
	if etat[o].mort <= 0.: var d := heros[o].position - h.position; if d.length() < l and d.normalized().dot(dir) > .25: l = d.length(); m = heros[o].position
	for u in unites.values(): if u.eq != h.eq and not u.mort and u.visible: var d: Vector3 = u.position - h.position; if d.length() < l and d.normalized().dot(dir) > .25: l = d.length(); m = u.position
	return m
func gisement_proche(p: Vector3) -> int:
	for g in carte.gisements: if g.pos.distance_to(p) < 3.4: return g.id
	return -1
func coup_unite(u: Unite, c) -> void:
	var g: float = Donnees.UNITES[u.type].degats * bonus_degats(u.eq) * (1. + .2 * ((etat[u.eq].grade if u.eq < 2 else 1) - 1)); if u.type == "archer": evt.rpc("fleche", [u.position + Vector3(0, 1.45, 0), cible_pos(c) + Vector3(0, 1.1, 0), a_savoir(u.eq, "feu")]); if a_savoir(u.eq, "feu"): g *= 1.5
	var s := g * (2. if a_savoir(u.eq, "beliers") else 1.) * (.14 if u.type == "archer" else .36)      # les murs résistent bien mieux que les hommes
	match c[0]:
		"h": blesser_heros(c[1], g * .62, u.position, false, u.eq)
		"u": blesser_unite(unites[c[1]], g, u.position, u.eq)
		"b": blesser_batiment(c[1], s, u.eq)
		"p": blesser_porte(c[1], s); if u.type == "lancier" and a_savoir(u.eq, "beliers"): evt.rpc("belier", [c[1]])
		"d": blesser_donjon(c[1], s)
## --- Dégâts (hôte) ---
func blesser_heros(e: int, g: float, src: Vector3, lourd: bool, par: int) -> bool:
	var h := heros[e]; var s: Dictionary = etat[e]; if s.mort > 0. or h.invuln: return false
	var d := (src - h.position) * Vector3(1, 0, 1); var bloque := h.garde and d.normalized().dot(h.avant()) > .2 and not (lourd and par < 2 and a_savoir(par, "acier")); if bloque: g *= .32 if lourd else .1
	if bot and e != bot.eq: g *= Donnees.ORDI.degats[Donnees.reglages.niveau]
	s.pv -= g; s.calme = 0.; evt.rpc("coup_heros", [e, g, src, bloque, lourd])
	if s.pv <= 0.:
		s.pv = 0.; s.mort = 6.; var but := {}
		if par < 2 and par != e: etat[par].tues += 1; quetes.noter(par, "duelliste"); for k in ["fer", "or"]: var n := int(s.res[k] * .25); s.res[k] -= n; etat[par].res[k] += n; but[k] = n
		evt.rpc("mort_heros", [e, par, but])
	return not bloque
func blesser_unite(u: Unite, g: float, src: Vector3, par: int, lourd := false) -> void:
	if u.mort: return
	if u.type == "ouvrier": g *= 1. if u.site < 0 or carte.gisements[u.site].niv < 2 else .5; alerter(u.eq, "ouvriers", u.position, "On attaque tes ouvriers !")
	elif u.type == "charrette": alerter(u.eq, "charrette", u.position, "On attaque ta charrette !")
	if bot and par == bot.eq and u.eq == 1 - par: g *= minf(1., Donnees.ORDI.degats[Donnees.reglages.niveau] + .3)
	u.pv -= g; u.agresseur = par; if u.eq == 2: hostile = par
	var d := (u.position - src) * Vector3(1, 0, 1); if not u.type in ["caravane", "charrette"]: u.vit += d.normalized() * (7. if lourd else 3.5); if lourd: u.entrave = .7; u.coup = -1.
	evt.rpc("coup_unite", [u.id, g, src])
	if u.pv <= 0.:
		if u.eq == 1 - par and u.soldat(): quetes.noter(par, "chasseur")
		if u.type == "charrette": domaine.perdue(u, par)
		if u.type == "caravane" and par < 2: quetes.noter(par, "convoi"); etat[par].res.or += 75; etat[par].res.fer += 30; evt.rpc("avis", [par, "Caravane pillée : 75 or, 30 fer", "bien"]); evt.rpc("avis", [1 - par, "L'ennemi a pillé la caravane", "alerte"])
		elif u.type == "espion" and par < 2: etat[par].res.or += 40; evt.rpc("avis", [par, "Espion éliminé : 40 or", "bien"]); evt.rpc("avis", [u.eq, "Ton espion est mort", "alerte"])
		retirer_unite(u.id, true)
func retirer_unite(id: int, tue: bool) -> void: evt.rpc("fin_unite", [id, tue])
func blesser_batiment(id: int, g: float, par: int) -> void:
	if not batiments.has(id): return
	var b: Dictionary = batiments[id]; b.pv -= g / solidite(b.eq); alerter(b.eq, "attaque", b.pos, "%s attaqué !" % Donnees.POSES[b.type].nom); evt.rpc("coup_bat", [id, b.pv / b.pvmax])
	if b.pv <= 0.: evt.rpc("detruit", [id, par]); if b.type == "etendard": quetes.noter(par, "demolisseur")
## Passé dix minutes, les murs s'usent : une partie finit toujours par se décider.
func usure() -> float: return 1. + maxf(0., temps - 600.) / 150.
## Les murs de l'ordinateur cèdent plus vite aux niveaux faciles ; les tiens résistent mieux.
func _entame(e: int) -> float:
	if not bot or Donnees.reglages.didacticiel: return 1.
	var n: int = Donnees.reglages.niveau; return Donnees.ORDI.usure[n] if e == bot.eq else minf(1., Donnees.ORDI.degats[n] + .3)
func blesser_porte(e: int, g: float) -> void:
	if etat[e].porte <= 0.: return
	g *= usure() / solidite(e) * _entame(e)
	etat[e].porte = maxf(0., etat[e].porte - g); _dmg_porte[e] = 0.; alerter(e, "porte", pos_porte(e), "Ta porte est attaquée !"); evt.rpc("coup_porte", [e, etat[e].porte])
func blesser_donjon(e: int, g: float) -> void:
	if fini: return
	etat[e].donjon -= g * usure() / solidite(e) * _entame(e); alerter(e, "donjon", pos_donjon(e), "Ton donjon est attaqué !"); evt.rpc("coup_donjon", [e]); if etat[e].donjon <= 0.: evt.rpc("fin", [1 - e])
func alerter(e: int, cle: String, p: Vector3, t: String) -> void:
	var k := "%d%s" % [e, cle]; if e > 1 or temps - _alertes.get(k, -99.) < 9.: return
	_alertes[k] = temps; evt.rpc("alerte", [e, p, t]); get_tree().call_group("bots", "alerter", e, cle, p)
## --- Boucle ---
func _physics_process(d: float) -> void:
	if fini or not lancee: return
	temps += d; ciel.avancer(d); _t_moi -= d
	if not Donnees.reglages.mode == "bot" and _t_moi <= 0. and Reseau.autre != 0: _t_moi = .033; var h := heros[moi]; _etat_heros.rpc(h.position, h.lacet, h.perso.actuel, h.perso.ap.speed_scale if h.gel <= 0. else 1., h.drapeaux())
	for s in etat:
		s.treb = maxf(0., s.treb - d)
		if s.recherche != "": s.reste = maxf(0., s.reste - d)
	if not serveur: return
	_ranger_voisins()
	for u in unites.values(): u.penser(d)
	for e in 2: _tick_camp(e, d)
	if temps >= 600. and not has_meta("usure"): set_meta("usure", true); for e in 2: evt.rpc("avis", [e, "Les murs s'usent : les sièges frappent de plus en plus fort", "info"])
	quetes.avancer(d); domaine.avancer(d); domaine.defendre(d); _defenses(d); _t_res -= d
	if _t_res <= 0.: _t_res = 3.; _revenus()
	_t_car -= d
	if _t_car <= 0.: _t_car = randf_range(60., 80.); _caravane()
	for b in _boulets.duplicate(): b[0] -= d; if b[0] <= 0.: _boulets.erase(b); _tomber(b[1], b[2])
	if Donnees.reglages.mode != "bot" and Reseau.autre != 0:
		_t_sync -= d; _t_inst -= d
		if _t_sync <= 0.: _t_sync = .2; _etats.rpc(var_to_bytes([etat, ciel.heure, temps, quetes.instantane(), domaine.instantane()]).compress(FileAccess.COMPRESSION_DEFLATE))
		if _t_inst <= 0.:
			_t_inst = .08; var a := PackedFloat32Array()      # par paquets de 40 : ils tiennent dans une trame réseau
			for u in unites.values():
				a.append_array(PackedFloat32Array([u.id, u.position.x, u.position.z, u.lacet, ANIMS.find(u.anim), u.pv / u.pvmax, u.info if u.type == "charrette" else float(u.visible_ennemi)]))
				if a.size() >= 280: _instantane.rpc(a); a = PackedFloat32Array()
			if not a.is_empty(): _instantane.rpc(a)
const ANIMS := ["repos", "marche", "course", "discret", "pique", "tir", "touche", "miner", "attaque1", "attaque2"]
func _tick_camp(e: int, d: float) -> void:
	var s: Dictionary = etat[e]; var h := heros[e]; s.calme = s.get("calme", 9.) + d; _dmg_porte[e] += d
	if s.mort > 0.:
		s.mort -= d
		if s.mort <= 0.: s.mort = 0.; s.pv = s.pvmax; evt.rpc("retour", [e])
	elif s.pv < s.pvmax:
		var r := 0.
		if Vector2(h.position.x, h.position.z).distance_to(Carte.CHATEAUX[e]) < 20.: r = 9. if s.calme > 2. else 3.
		elif s.calme > 7.: r = 3.5 if carte.camp_en(h.position) == e else 1.6
		s.pv = minf(s.pvmax, s.pv + r * d)
	if s.porte > 0. and _dmg_porte[e] > 14.: s.porte = minf(Donnees.PV_PORTE[s.rempart - 1], s.porte + (16. if a_savoir(e, "maconnerie") else 8.) * d)
	if s.recherche != "" and s.reste <= 0.: var r: String = s.recherche; s.recherche = ""; acquerir(e, r, "trouve")
	var i := 0
	for u in unites.values(): if u.eq == e and u.soldat() and u.poste < 0: u.place = i; i += 1
	if a_savoir(e, "garde"):
		for u in unites.values(): if u.eq == e and u.pv < u.pvmax and u.cible == null and carte.camp_en(u.position) == e: u.pv = minf(u.pvmax, u.pv + 5. * d)
func _revenus() -> void:
	for e in 2: etat[e].res.bois += 1; etat[e].res.or += 1
## Les archers du rempart couvrent les abords du château ; plus l'enceinte est haute, plus ils sont nombreux.
func _garnison(e: int, d: float) -> void:
	var s: Dictionary = etat[e]; s.tir = s.get("tir", 0.) - d; s.levee = s.get("levee", 20.) - d
	if s.levee <= 0.:
		s.levee = 18. if not bot or e != bot.eq else Donnees.ORDI.volontaires[Donnees.reglages.niveau]
		if effectif(e) < 3: var c: Vector2 = Carte.CHATEAUX[e]; _id += 1; evt.rpc("unite", [_id, e, "lancier", Vector3(c.x + (8. if e == 0 else -8.), 1.6, c.y + randf_range(-3., 3.))])
	if s.tir > 0.: return
	s.tir = 1.9; var o := 1 - e; var l := []; var p := pos_porte(e)
	if etat[o].mort <= 0. and heros[o].position.distance_to(p) < 24. + bonus_portee(e): l.append(["h", o])
	for u in unites.values(): if u.eq == o and not u.mort and (u.type != "espion" or u.repere > 0.) and u.position.distance_to(p) < 24. + bonus_portee(e): l.append(["u", u.id])
	l.shuffle()
	for i in mini(l.size(), s.rempart + 1):
		var m = l[i]; var dep := p + Vector3(0, 5.5, -4. if i % 2 else 4.); evt.rpc("fleche", [dep, cible_pos(m) + Vector3(0, 1.1, 0), a_savoir(e, "feu")])
		if m[0] == "h": blesser_heros(o, 6., p, false, e)
		else: blesser_unite(unites[m[1]], 13. * (1.5 if a_savoir(e, "feu") else 1.), p, e)
func _defenses(d: float) -> void:
	for e in 2: _garnison(e, d)
	for b in batiments.values():
		if b.type == "tour_guet":
			b.t = b.get("t", 0.) - d; if b.t > 0.: continue
			var l := 19. + bonus_portee(b.eq); var m = null; var o: int = 1 - b.eq
			if etat[o].mort <= 0. and heros[o].position.distance_to(b.pos) < l: l = heros[o].position.distance_to(b.pos); m = ["h", o]
			for u in unites.values(): if u.eq == o and not u.mort and (u.type != "espion" or u.repere > 0.) and u.position.distance_to(b.pos) < l: l = u.position.distance_to(b.pos); m = ["u", u.id]
			if m == null: b.t = .3; continue
			b.t = 1.7; var g := 13. * (1.5 if a_savoir(b.eq, "feu") else 1.); evt.rpc("fleche", [b.pos + Vector3(0, 7.2, 0), cible_pos(m) + Vector3(0, 1.1, 0), a_savoir(b.eq, "feu")])
			if m[0] == "h": blesser_heros(m[1], g * .7, b.pos, false, b.eq)
			else: blesser_unite(unites[m[1]], g, b.pos, b.eq)
		elif b.type == "piege":
			b.t = b.get("t", 0.) - d; if b.t > 0.: continue
			var o: int = 1 - b.eq; var fort := 2. if a_savoir(b.eq, "pieges") else 1.; var pris := false
			if etat[o].mort <= 0. and heros[o].position.distance_to(b.pos) < 1.25 and not heros[o].invuln: pris = true; evt.rpc("entrave", [o, 1.5]); blesser_heros(o, 24. * fort, b.pos + Vector3(.01, 0, 0), true, b.eq)
			for u in unites.values(): if u.eq == o and not u.mort and u.position.distance_to(b.pos) < 1.35: pris = true; u.entrave = 2.2; u.repere = 5.; blesser_unite(u, 42. * fort, b.pos, b.eq)
			if pris: b.t = 12.; quetes.noter(b.eq, "trappeur"); evt.rpc("piege", [b.id, a_savoir(b.eq, "pieges")]); alerter(b.eq, "piege", b.pos, "Un piège s'est refermé sur l'ennemi")
func _tomber(e: int, p: Vector3) -> void:
	var o := 1 - e; var gr := a_savoir(e, "gregeois"); var ray := 7.5 if gr else 5.; var f := 1.4 if gr else 1.; if heros[o].position.distance_to(p) < ray: blesser_heros(o, 55. * f, p, true, e)
	for u in unites.values(): if u.eq != e and u.position.distance_to(p) < ray: blesser_unite(u, 95. * f, p, e, true)
	for b in batiments.values(): if b.eq != e and b.pos.distance_to(p) < ray + .5: blesser_batiment(b.id, 170. * f, e)
	if pos_porte(o).distance_to(p) < ray + 1.: blesser_porte(o, 190. * f)
	if pos_donjon(o).distance_to(p) < ray + 4.: blesser_donjon(o, 110. * f)
func _caravane() -> void:
	for u in unites.values(): if u.type == "caravane": return
	var s := 1. if randf() < .5 else -1.; hostile = -1; var pts := [Vector3(18, 0, 74) * s, Vector3(24, 0, 42) * s, Vector3(6, 0, 16) * s, Vector3(-6, 0, -16) * s, Vector3(-24, 0, -42) * s, Vector3(-18, 0, -74) * s]; var p: Vector3 = carte.sol(pts.pop_front()); _id += 1; evt.rpc("unite", [_id, 2, "caravane", p]); unites[_id].points = pts
	for k in [-1., 1.]: _id += 1; evt.rpc("unite", [_id, 2, "lancier", p + Vector3(k * 2.4, 0, 0)]); unites[_id].set_meta("escorte", _id - (1 if k < 0. else 2))
	for e in 2: evt.rpc("alerte_neutre", [e, p, "Une caravane traverse la vallée : premier arrivé, premier servi"])
func _process(_d: float) -> void:
	if serveur:
		for u in unites.values():
			if u.eq != 2 or u.type != "lancier" or u.mort: continue
			var c: int = u.get_meta("escorte", -1)
			if unites.has(c): u.ancre = unites[c].position + Vector3(2.2 if u.id % 2 else -2.2, 0, .5)
			elif not u.has_meta("seul"): u.set_meta("seul", temps); u.ancre = u.position
			elif temps - u.get_meta("seul") > 20.: retirer_unite(u.id, false)
	if carte.mat_herbe:
		var p := []; var i := 0
		for h in heros: p.append(Vector4(h.position.x, h.position.z, 1. if h.vivant() else 0., 0))
		for u in unites.values(): if i < 4 and u.position.distance_to(heros[moi].position) < 14.: p.append(Vector4(u.position.x, u.position.z, .8, 0)); i += 1
		while p.size() < 6: p.append(Vector4.ZERO)
		carte.mat_herbe.set_shader_parameter("pousseurs", p)
	for b in batiments.values(): if b.type == "piege" and b.eq != moi: b.noeud.visible = b.pos.distance_to(heros[moi].position) < 6. or a_savoir(moi, "oeil")
	for e in 2:
		var pr := heros[e].position.distance_to(pos_porte(e))
		for u in unites.values():
			if u.eq == e: pr = minf(pr, u.position.distance_to(pos_porte(e)))
		chateaux[e].set_meta("o", lerpf(chateaux[e].get_meta("o", 0.), smoothstep(7., 4., pr), minf(1., _d * 5.))); chateaux[e].ouvrir(chateaux[e].get_meta("o"))
	Sons.ambiance(ciel.nuit); carte.mat_sol.set_shader_parameter("nuit", ciel.nuit)
	for c in chateaux: c.torches(ciel.nuit)
	if _sale: _sale = false; carte.maj_frontieres()
@rpc("any_peer", "call_remote", "unreliable_ordered") func _etat_heros(p: Vector3, l: float, a: String, v: float, f: int) -> void: if multiplayer.get_remote_sender_id() == Reseau.autre and p.is_finite() and heros.size() > 1: heros[1 - moi].etat_reseau(p, l, a, v, f)
@rpc("authority", "call_remote", "unreliable_ordered") func _etats(paquet: PackedByteArray) -> void:
	var x = bytes_to_var(paquet.decompress_dynamic(65536, FileAccess.COMPRESSION_DEFLATE))
	if not x is Array or x.size() != 5: return
	var h: float = x[1]; etat = x[0]; quetes.recevoir(x[3]); domaine.recevoir(x[4]); temps = x[2]; if absf(ciel.heure - h) > .01: ciel.heure = h
@rpc("authority", "call_remote", "unreliable_ordered") func _instantane(a: PackedFloat32Array) -> void:
	for i in range(0, a.size(), 7): if unites.has(int(a[i])): unites[int(a[i])].etat_reseau(Vector3(a[i + 1], 0, a[i + 2]), a[i + 3], ANIMS[clampi(int(a[i + 4]), 0, ANIMS.size() - 1)], a[i + 5], a[i + 6])
func _sources() -> void:
	for e in 2:
		var l := [Vector3(Carte.CHATEAUX[e].x, Carte.CHATEAUX[e].y, Donnees.RAYON_CHATEAU)]
		for b in batiments.values(): if b.eq == e and b.type == "etendard": l.append(Vector3(b.pos.x, b.pos.z, Donnees.RAYON_ETENDARD * (1.25 if a_savoir(e, "arpentage") else 1.)))
		carte.sources[e] = l
	_sale = true
## --- Ce que tout le monde voit ---
@rpc("authority", "call_local", "reliable") func evt(n: String, x: Array) -> void:
	match n:
		"avis": if x[0] == moi: avis.emit(x[1], x[2])
		"contrat", "quete", "quete_info", "quete_fin", "relique": quetes.evenement(n, x)
		"site": domaine.evenement(x)
		"livraison":
			if x[0] == moi:
				get_tree().call_group("hud", "gain", x[1])
				if u_proche(x[3]): effets.texte(x[3] + Vector3(0, 2.2, 0), "+%d" % x[2], Donnees.COUL_RES[x[1]], .9); Sons.ici("piece", x[3], -4.)
		"alerte", "alerte_neutre": if x[0] == moi: avis.emit(x[2], "alerte" if n == "alerte" else "info"); change.emit(); get_tree().call_group("carte_ui", "signaler", x[1], n == "alerte")
		"pose":
			var b := {"id": x[0], "type": x[1], "eq": x[2], "pos": x[3], "ang": x[4], "pv": Donnees.POSES[x[1]].pv, "pvmax": Donnees.POSES[x[1]].pv}; batiments[x[0]] = b; _monter_batiment(b); var m: Node3D = b.noeud
			if x[1] == "palissade": carte.ajouter_boite(x[0], Vector2(x[3].x, x[3].z), -x[4], 2.05, .3, -1, 2.6)
			elif x[1] == "tour_guet": carte.ajouter_boite(x[0], Vector2(x[3].x, x[3].z), -x[4], 1.5, 1.5, -1, 7.)
			if x[1] == "etendard": _sources()
			m.scale = Vector3(1., .02, 1.); create_tween().tween_property(m, "scale", Vector3.ONE, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if x[1] != "piege" or x[2] == moi: effets.poussiere(x[3], 12, 1.2); Sons.ici("construire", x[3], 0.); if x[1] == "etendard": Sons.ici("cor_jour", x[3], -8., 1.2); 
			if x[1] == "etendard" and x[2] != moi: avis.emit("L'ennemi plante un étendard", "alerte"); get_tree().call_group("carte_ui", "signaler", x[3], true)
		"coup_bat": if batiments.has(x[0]): var b: Dictionary = batiments[x[0]]; b.pv = x[1] * b.pvmax; effets.eclats(b.pos + Vector3(0, 1.1, 0), Color(.42, .3, .2)); Sons.ici("hache", b.pos, 0.); var w := create_tween(); w.tween_property(b.noeud, "rotation:z", .05, .04); w.tween_property(b.noeud, "rotation:z", 0., .18).set_trans(Tween.TRANS_ELASTIC)
		"detruit":
			if batiments.has(x[0]):
				var b: Dictionary = batiments[x[0]]; batiments.erase(x[0]); carte.retirer_boite(x[0]); effets.poussiere(b.pos + Vector3(0, .5, 0), 14, 1.6); effets.eclats(b.pos + Vector3(0, 1, 0), Color(.4, .29, .19), 22); Sons.ici("ecroulement", b.pos, -4., 1.25); var w := create_tween().set_parallel(); w.tween_property(b.noeud, "rotation:x", 1.2, .5).set_ease(Tween.EASE_IN); w.tween_property(b.noeud, "position:y", b.pos.y - 2.5, .7).set_ease(Tween.EASE_IN); w.chain().tween_callback(b.noeud.queue_free)
				if b.type == "etendard": _sources(); avis.emit("Étendard perdu" if b.eq == moi else "Étendard ennemi abattu", "alerte" if b.eq == moi else "bien")
		"piege":
			if batiments.has(x[0]):
				var b: Dictionary = batiments[x[0]]; var pt = b.noeud.find_child("piege_pointes*", true, false); b.noeud.visible = true; Sons.ici("piege", b.pos, 3.); effets.poussiere(b.pos, 8, .8); var w := create_tween(); w.tween_property(pt, "position:y", 0., .07); w.tween_interval(1.4); w.tween_property(pt, "position:y", -.82, .5)
				if not x[1]: batiments.erase(x[0]); w.tween_callback(b.noeud.queue_free)
		"entrave": heros[x[0]].entrave = x[1]
		"unite": var u := Unite.new(); unites[x[0]] = u; add_child(u); u.preparer(x[0], x[1], x[2], x[3], self); if x[1] == moi and x[2] in ["lancier", "archer", "espion"]: Sons.ui("clic", -4.)
		"fin_unite":
			if unites.has(x[0]):
				var u: Unite = unites[x[0]]; unites.erase(x[0])
				if x[1]: u.mourir()
				else: u.queue_free()
		"coup_unite":
			if unites.has(x[0]): var u: Unite = unites[x[0]]; u.perso.flash(); var p := u.position + Vector3(0, 1.2, 0); effets.impact(p, ((p - x[2]) * Vector3(1, 0, 1)).normalized() + Vector3(0, .4, 0)); Sons.ici("choc_chair", p, -1.); if randf() < .5: Sons.ici("choc_metal", p, -7.); if u.coup <= 0. and not u.type in ["caravane", "charrette"]: u.perso.jouer("touche", .05, 1.3, true)
			if unites.has(x[0]) and u_proche(unites[x[0]].position): effets.texte(unites[x[0]].position + Vector3(0, 1.9, 0), str(roundi(x[1])), Color(1, .93, .8), .55); Sons.tension = maxf(Sons.tension, .8)
		"coup_heros":
			var h := heros[x[0]]; var p := h.position + Vector3(0, 1.25, 0); var dir: Vector3 = ((x[2] - p) * Vector3(1, 0, 1)).normalized(); h.recevoir(x[2], x[3], x[4]); Sons.tension = 1.4
			if x[3]: effets.etincelles(p + dir * .55, dir + Vector3(0, .5, 0), 20); Sons.ici("parade", p, 1.)
			else: effets.impact(p + dir * .25, -dir + Vector3(0, .4, 0)); Sons.ici("choc_metal", p, -2.); Sons.ici("choc_chair", p, 1.); effets.texte(p + Vector3(0, .9, 0), str(roundi(x[1])), Color(1, .4, .3) if x[0] == moi else Color(1, .86, .5), 1.1)
			if x[0] == moi: cam.secouer(.2 if x[3] else (.62 if x[4] else .42)); if not x[3]: touche_moi.emit(x[1])
		"arret": var h := heros[x[0]]; h.geler([0., .045, .07][x[1]] * (1.6 if x[2] else 1.)); if x[0] == moi: cam.secouer((.38 if x[2] else .2) * (1. if x[1] == 2 else .8)); cam.recul = -.12 if not x[2] else -.25
		"mort_heros":
			heros[x[0]].mourir(); var t := "Tu es tombé" if x[0] == moi else "Le souverain ennemi est à terre"; if not x[2].is_empty(): t += " : %d fer et %d or %s" % [x[2].fer, x[2].or, "perdus" if x[0] == moi else "gagnés"]
			avis.emit(t, "alerte" if x[0] == moi else "bien"); effets.poussiere(heros[x[0]].position, 14, 1.2); if x[0] == moi: cam.secouer(.9)
		"retour": heros[x[0]].renaitre(); if x[0] == moi: cam.lacet = heros[moi].lacet; Sons.ui("cor_jour", -12.)
		"mine":
			var g: Dictionary = carte.gisements[x[1]]; var c: Color = Donnees.COUL_RES[g.type]; var p: Vector3 = g.pos.lerp(heros[x[0]].position, .42) + Vector3(0, .8, 0); effets.eclats(p, c, 9); if g.type != "bois": effets.etincelles(p, Vector3.UP, 7)
			Sons.ici("hache" if g.type == "bois" else "pioche", p, 0.); var w := create_tween(); w.tween_property(g.noeud, "scale", g.noeud.scale * Vector3(1.03, .95, 1.03), .04); w.tween_property(g.noeud, "scale", Vector3.ONE * (1.3 if g.id == carte.gisements.size() - 1 else 1.), .22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			if x[0] == moi: effets.texte(p + Vector3(0, .7, 0), "+%d" % x[2], c, .95); cam.secouer(.13); heros[moi].geler(.04); Sons.ui("piece", -17., 1. if g.type != "or" else 1.15); get_tree().call_group("hud", "gain", g.type)
		"fleche": effets.fleche(x[0], x[1], x[2]); Sons.ici("arc", x[0], -5.); get_tree().create_timer(x[0].distance_to(x[1]) / 34.).timeout.connect(func(): Sons.ici("fleche", x[1], -4.))
		"boulet":
			var ct: int = 0 if x[0].x < 0. else 1; var dep: Vector3 = chateaux[ct].tirer(x[1], self); effets.boulet(dep, x[1], x[2], a_savoir(ct, "gregeois")); Sons.ici("arc", x[0], 6., .4); get_tree().create_timer(x[2]).timeout.connect(func(): cam.secouer(clampf(1.2 - cam.position.distance_to(x[1]) / 45., 0., 1.)))
		"rempart":
			etat[x[0]].rempart = x[1]; chateaux[x[0]].changer(x[1]); chateaux[x[0]].savoirs(etat[x[0]].savoirs, self); for k in 8: effets.poussiere(chateaux[x[0]].to_global(Vector3(cos(k * PI / 4.) * 19., 1., sin(k * PI / 4.) * 19.)), 14, 3.4)
			effets.eclat_niveau(pos_donjon(x[0]) + Vector3(0, 8, 0), 5.); Sons.ici("construire", pos_porte(x[0]), 6., .8); avis.emit(["", "Tes murs sont maintenant de pierre", "Ton château est devenu une forteresse royale"][x[1] - 1] if x[0] == moi else "L'ennemi renforce ses remparts", "savoir" if x[0] == moi else "alerte")
			if not chateaux[x[0]].porte.visible: _porte_debout(x[0])
		"coup_porte":
			effets.eclats(pos_porte(x[0]) + Vector3(0, 1.4, 0), Color(.4, .28, .18), 14); Sons.ici("hache", pos_porte(x[0]), 4., .65); if x[1] <= 0.: chateaux[x[0]].porte.visible = false; carte.retirer_boite("porte_%d" % x[0]); effets.explosion(pos_porte(x[0])); cam.secouer(.4); avis.emit("Ta porte a cédé !" if x[0] == moi else "La porte ennemie a cédé : au donjon !", "alerte" if x[0] == moi else "bien")
		"belier": chateaux[x[0]].belier(1 - x[0])
		"coup_donjon": var p := pos_donjon(x[0]) + Vector3(5.6 if x[0] == 0 else -5.6, 1.5, randf_range(-2., 2.)); effets.eclats(p, Color(.6, .57, .5), 14); Sons.ici("pioche", p, 3., .6)
		"grade":
			etat[x[0]].grade = x[1]; rhabiller(x[0]); Sons.ici("epee", pos_donjon(x[0]), 0.)
			if x[0] == moi: avis.emit("Tes guerriers deviennent %s, tes archers %s" % [["", "spadassins", "chevaliers"][x[1] - 1], ["", "arbalétriers", "maîtres arbalétriers"][x[1] - 1]], "savoir")
			else: avis.emit("L'ennemi aligne maintenant des %s" % ["", "spadassins", "chevaliers"][x[1] - 1], "alerte")
		"savoir":
			if not x[1] in etat[x[0]].savoirs: etat[x[0]].savoirs.append(x[1])
			rhabiller(x[0])
			if x[0] == moi: avis.emit({"trouve": "Savoir acquis : ", "vole": "Savoir volé : ", "offert": "Savoir offert : "}[x[2]] + Donnees.SAVOIRS[x[1]].nom, "savoir")
			if x[1] == "arpentage" and not serveur: _sources()
		"espion_vu": if x[0] == moi: avis.emit("Un espion rôde, là !", "alerte"); get_tree().call_group("carte_ui", "signaler", x[1], true)
		"ordre": if x[0] == moi: Sons.ici("alerte" if x[1] == "assaut" else "cor_jour", heros[moi].position, -5., 1.25); avis.emit({"suivre": "Troupes : avec moi !", "tenir": "Troupes : tenez la position !", "assaut": "Troupes : à l'assaut du château !"}[x[1]], "info")
		"fin": fini = true; var d: int = 1 - x[0]; for k in 7: get_tree().create_timer(k * .35).timeout.connect(func(): effets.explosion(pos_donjon(d) + Vector3(randf_range(-5, 5), randf_range(1, 11), randf_range(-5, 5))); cam.secouer(.4)); create_tween().tween_property(chateaux[d], "position:y", -4.5, 3.2).set_ease(Tween.EASE_IN); if heros[x[0]].vivant(): heros[x[0]].perso.jouer("victoire", .3); terminee.emit(x[0] == moi)
	change.emit()
func u_proche(p: Vector3) -> bool: return p.distance_to(heros[moi].position) < 24.
func _porte_debout(e: int) -> void: chateaux[e].porte.visible = true; carte.ajouter_boite("porte_%d" % e, Vector2(pos_porte(e).x, pos_porte(e).z), PI / 2., 2.6, .55, e)
