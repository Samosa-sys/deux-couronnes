class_name Domaine extends Node
## Le domaine : ouvriers, exploitations et charrettes.
## Un gisement dans ta frontière devient une exploitation. Les ouvriers y travaillent seuls, puis une charrette
## porte la récolte au château : c'est à l'arrivée que les ressources sont à toi. Tout se passe sur le terrain,
## donc tout peut être attaqué, gardé et repris.

const MENACE := 11.0          # un ennemi plus proche que ça fait fuir un ouvrier
const RYTHME := 1.466         # secondes entre deux coups de pioche (deux tours de l'animation)

var partie
var carte: Carte
var decors := {}              # gisement -> Node3D de l'exploitation
var _t := 0.
var _t_plan := 0.
var _t_recrue := [6., 6.]
var _menaces := [[], []]      # par camp : positions de ce qui fait peur à ses ouvriers

func preparer(p) -> void:
	partie = p; carte = p.carte
	for g in carte.gisements: g.merge({"eq": -1, "bati": -1, "niv": 0, "stock": 0., "n": 0, "fixe": -1, "gardes": 0, "char": -1, "t_char": 0., "alarme": 0.}, true)
	for e in 2: partie.etat[e].merge({"voulus": Donnees.OUVRIERS_DEPART, "priorite": ""}, true)
	if partie.serveur:
		for e in 2:
			for k in Donnees.OUVRIERS_DEPART: _embaucher.call_deferred(e)

# --- Ce qu'on peut demander ------------------------------------------------------
func places(e: int) -> int: return Donnees.PLACES_OUVRIERS[partie.etat[e].rempart - 1]
func ouvriers(e: int) -> Array: return partie.unites.values().filter(func(u): return u.eq == e and u.type == "ouvrier" and not u.mort)
func sites(e: int) -> Array: return carte.gisements.filter(func(g): return g.eq == e)
func postes(g: Dictionary) -> int: return Donnees.EXPLOITATION.postes[maxi(1, g.niv) - 1]
## Ce que rapporte un ouvrier, par minute.
func rendement(g: Dictionary, e: int) -> float:
	var r: float = Donnees.RENDEMENT[g.type] * Donnees.EXPLOITATION.rendement[maxi(1, g.niv) - 1] * (1.5 if g.riche else 1.) * (1.35 if partie.a_savoir(e, "outils") else 1.)
	if partie.bot and e == partie.bot.eq: r *= Donnees.ORDI.recolte[Donnees.reglages.niveau]
	return r
func charge_max(g: Dictionary, e: int) -> float: return Donnees.EXPLOITATION.charge[maxi(1, g.niv) - 1] * (1.6 if partie.a_savoir(e, "comptoirs") else 1.)
func prix(g: Dictionary) -> Dictionary: return {} if g.niv >= 3 else Donnees.EXPLOITATION.prix[g.type][maxi(1, g.niv) - 1]

func agir(e: int, a: String, x: Array) -> void:
	match a:
		"ouvriers": if x.size() == 1 and x[0] is int: partie.etat[e].voulus = clampi(x[0], 0, places(e)); _t_recrue[e] = 0.
		"priorite": if x.size() == 1 and (x[0] == "" or x[0] in Donnees.RES): partie.etat[e].priorite = x[0]; _t_plan = 0.
		"affecter":
			var g = _site(e, x)
			if g != null and x.size() == 2 and x[1] is int: g.fixe = clampi(x[1], -1, postes(g)); _t_plan = 0.
		"ameliorer":
			var g = _site(e, x)
			if g != null and g.niv < 3 and partie.payer(e, prix(g)):
				partie.evt.rpc("site", [g.id, e, g.niv + 1, "ameliore"]); partie.quetes.noter(e, "contremaitre"); _t_plan = 0.
		"poster":
			var g = _site(e, x)
			if g != null and x.size() == 2 and x[1] is int: _poster(e, g, clampi(x[1], 0, 6))
func _site(e: int, x: Array):
	if x.is_empty() or not x[0] is int or x[0] < 0 or x[0] >= carte.gisements.size(): return null
	var g: Dictionary = carte.gisements[x[0]]; return g if g.eq == e else null
## Met « n » soldats en faction sur une exploitation : les plus proches y vont, et n'obéissent plus aux ordres de troupe.
func _poster(e: int, g: Dictionary, n: int) -> void:
	var la := []; var libres := []
	for u in partie.unites.values():
		if u.eq != e or not u.soldat() or u.mort: continue
		if u.poste == g.id: la.append(u)
		elif u.poste < 0: libres.append(u)
	while la.size() > n: var u: Unite = la.pop_back(); u.poste = -1; u.ancre = u.position
	libres.sort_custom(func(a, b): return a.position.distance_squared_to(g.pos) < b.position.distance_squared_to(g.pos))
	if la.size() < n and libres.is_empty(): partie.refus(e, "Aucun soldat libre à poster ici")
	while la.size() < n and not libres.is_empty(): var u: Unite = libres.pop_front(); u.poste = g.id; u.route = PackedVector2Array(); la.append(u)
	g.gardes = la.size()

# --- Boucle de l'hôte --------------------------------------------------------------
func avancer(d: float) -> void:
	_t -= d; _t_plan -= d
	for g in carte.gisements: g.alarme = maxf(0., g.alarme - d); g.t_char -= d
	if _t > 0.: return
	_t = .4
	_guetter(); _frontieres()
	for e in 2: _recruter(e, .4)
	if _t_plan <= 0.: _t_plan = 2.; for e in 2: _repartir(e)
	_charrettes()

## Qui fait peur à qui : l'ennemi, ses soldats, et les bandits.
func _guetter() -> void:
	_menaces = [[], []]
	for e in 2:
		if partie.etat[1 - e].mort <= 0.: _menaces[e].append(partie.heros[1 - e].position)
	for u in partie.unites.values():
		if u.mort or not u.soldat(): continue
		if u.eq == 0 or u.eq == 1: _menaces[1 - u.eq].append(u.position)
		elif u.eq == 3: _menaces[0].append(u.position); _menaces[1].append(u.position)
func danger(e: int, p: Vector3, l: float) -> bool:
	for q in _menaces[e]:
		if q.distance_squared_to(p) < l * l: return true
	return false

## Les frontières ont bougé : une exploitation change de mains, et les murs déjà bâtis restent, un peu abîmés.
func _frontieres() -> void:
	for g in carte.gisements:
		var c := carte.camp_en(g.pos)
		if c == g.eq: continue
		var av: int = g.eq
		if av >= 0:
			for u in partie.unites.values():
				if u.eq != av: continue
				if u.type == "ouvrier" and u.site == g.id: u.site = -1
				if u.poste == g.id: u.poste = -1; u.ancre = u.position
		var niv: int = g.niv
		if c >= 0: niv = 1 if niv == 0 else (niv if g.bati == c or g.bati < 0 else maxi(1, niv - 1))
		g.fixe = -1; g.gardes = 0; g.n = 0; g.stock = 0. if c >= 0 and g.bati != c else g.stock
		partie.evt.rpc("site", [g.id, c, niv, "pris" if c >= 0 else "perdu"]); _t_plan = 0.

func _embaucher(e: int) -> void:
	var c: Vector2 = Carte.CHATEAUX[e]; var s := 1. if e == 0 else -1.; partie._id += 1
	partie.evt.rpc("unite", [partie._id, e, "ouvrier", Vector3(c.x + (5. + randf() * 5.) * s, 1.6, c.y + randf_range(3., 6.) * (1. if randf() < .5 else -1.))])
## L'intendant remplace les ouvriers perdus et embauche jusqu'au nombre voulu, dès que le prix est là.
func _recruter(e: int, d: float) -> void:
	_t_recrue[e] -= d
	if _t_recrue[e] > 0. or ouvriers(e).size() >= mini(partie.etat[e].voulus, places(e)): return
	if Donnees.peut_payer(partie.etat[e].res, Donnees.UNITES.ouvrier.cout):
		partie.payer(e, Donnees.UNITES.ouvrier.cout); _embaucher(e); _t_recrue[e] = 4.; _t_plan = minf(_t_plan, .5)

## Répartit les ouvriers : d'abord ce que le joueur a fixé, puis là où la réserve est la plus basse.
func _repartir(e: int) -> void:
	var l := ouvriers(e); var s := sites(e); var voulu := {}; var reste := l.size()
	for g in s:
		if g.fixe >= 0: voulu[g.id] = mini(mini(g.fixe, postes(g)), reste); reste -= voulu[g.id]
		else: voulu[g.id] = 0
	var res: Dictionary = partie.etat[e].res; var pr: String = partie.etat[e].priorite; var maison: Vector2 = Carte.CHATEAUX[e]; var compte := {"bois": 0, "pierre": 0, "fer": 0, "or": 0}
	for g in s: compte[g.type] += voulu[g.id]
	while reste > 0:
		var m = null; var mieux := 0.
		for g in s:
			if g.fixe >= 0 or voulu[g.id] >= postes(g): continue
			var v: float = {"bois": 1.15, "pierre": .85, "fer": .95, "or": 1.}[g.type] * (1.35 if g.riche else 1.) * (1. + .15 * g.niv) / (60. + res[g.type]) / (1. + 1.1 * compte[g.type]) / (1. + Vector2(g.pos.x, g.pos.z).distance_to(maison) / 160.)
			if pr == g.type: v *= 12.
			if g.alarme > 0.: v *= .3
			if v > mieux: mieux = v; m = g
		if m == null: break
		voulu[m.id] += 1; compte[m.type] += 1; reste -= 1
	# on ne déplace que le nécessaire
	var sur := {}
	for g in s: sur[g.id] = []
	var libres := []
	for u in l:
		if u.site >= 0 and sur.has(u.site) and sur[u.site].size() < voulu[u.site]: sur[u.site].append(u)
		else: libres.append(u)
	for g in s:
		while sur[g.id].size() < voulu[g.id] and not libres.is_empty():
			libres.sort_custom(func(a, b): return a.position.distance_squared_to(g.pos) < b.position.distance_squared_to(g.pos))
			var u: Unite = libres.pop_front(); u.site = g.id; u.route = PackedVector2Array(); sur[g.id].append(u)
		for i in sur[g.id].size(): sur[g.id][i].creneau = i
		g.n = sur[g.id].size(); g.gardes = partie.unites.values().filter(func(u): return u.eq == e and u.poste == g.id and not u.mort).size()
	for u in libres: u.site = -1

## Chaque exploitation occupée a sa charrette ; une charrette détruite revient au bout de vingt secondes.
func _charrettes() -> void:
	for g in carte.gisements:
		if g.char >= 0 and not partie.unites.has(g.char): g.char = -1; g.t_char = 20.
		if g.eq >= 0 and g.n > 0 and g.char < 0 and g.t_char <= 0.:
			partie._id += 1; g.char = partie._id; var c: Vector2 = Carte.CHATEAUX[g.eq]
			var p: Vector3 = g.quai if g.stock > 0. else carte.sol(Vector3(c.x + (12. if g.eq == 0 else -12.), 0, c.y + randf_range(-4., 4.)))
			partie.evt.rpc("unite", [g.char, g.eq, "charrette", p]); partie.unites[g.char].site = g.id

# --- Gestes des ouvriers -------------------------------------------------------------
func penser_ouvrier(u: Unite, d: float) -> void:
	u.attente = maxf(0., u.attente - d); u.t_pense -= d
	if u.t_pense <= 0.:
		u.t_pense = .4
		if danger(u.eq, u.position, MENACE):
			if u.phase != "fuite": u.phase = "fuite"; u.route = PackedVector2Array()
			u.attente = 4.
			if u.site >= 0: carte.gisements[u.site].alarme = 6.
	var c: Vector2 = Carte.CHATEAUX[u.eq]; var s := 1. if u.eq == 0 else -1.; var abri := Vector3(c.x + 6. * s, 0, c.y + (u.id % 5 - 2) * 1.6)
	if u.phase == "fuite":
		if u.attente <= 0.: u.phase = "aller"
		else: u._aller(abri, d, u.vitesse() * 1.45, 2.); u._finir(d); return
	if u.site < 0:
		u.phase = "aller"; u._aller(abri, d, u.vitesse(), 1.4); u._finir(d); return
	var g: Dictionary = carte.gisements[u.site]; var p: Vector3 = g.creneaux[u.creneau % g.creneaux.size()]
	if u.phase == "travail" and u.position.distance_to(p) < 1.1:
		u.vit = u.vit.lerp(Vector3.ZERO, d * 10.); u._regarder(g.pos, d); u.coup = 9.; u.anim = "miner"; u.perso.jouer("miner", .15, 1.)
		u.t_att -= d
		if u.t_att <= 0.: u.t_att = RYTHME; _coup(u, g)
		u._finir(d)
	else:
		u.coup = -1.; u.phase = "travail" if u._aller(p, d, u.vitesse(), .75) else "aller"; u._finir(d)
func _coup(u: Unite, g: Dictionary) -> void:
	var plein: float = Donnees.EXPLOITATION.stock[maxi(1, g.niv) - 1]
	g.stock = minf(plein, g.stock + rendement(g, u.eq) * RYTHME / 60.)

func penser_charrette(u: Unite, d: float) -> void:
	var g: Dictionary = carte.gisements[u.site]; var c: Vector2 = Carte.CHATEAUX[u.eq]; var s := 1. if u.eq == 0 else -1.; var cour := Vector3(c.x + 11. * s, 0, c.y + (2.5 if u.site % 2 else -2.5))
	u.attente += d; var pleine := charge_max(g, u.eq); var mienne: bool = g.eq == u.eq
	match u.phase:
		"aller":
			if not mienne: u.phase = "livrer" if u.charge > 0. else "finir"
			elif u._aller(g.quai, d, u.vitesse(), 1.2): u.phase = "charger"; u.attente = 0.
		"charger":
			u.vit = u.vit.lerp(Vector3.ZERO, d * 8.)
			if not mienne: u.phase = "livrer" if u.charge > 0. else "finir"
			else:
				var q: float = minf(minf(pleine - u.charge, g.stock), d * 30.); u.charge += q; g.stock -= q
				if u.charge >= pleine - .5 or (u.attente > 16. and u.charge >= 8.) or (g.alarme > 0. and u.charge >= 8.): u.phase = "livrer"; u.route = PackedVector2Array()
		"livrer":
			if u._aller(cour, d, u.vitesse() * (1.25 if g.alarme > 0. else 1.), 2.):
				var n := roundi(u.charge * (1.15 if partie.a_savoir(u.eq, "comptoirs") else 1.)); u.charge = 0.
				if n > 0: partie.etat[u.eq].res[g.type] += n; partie.evt.rpc("livraison", [u.eq, g.type, n, u.position])
				u.phase = "aller" if mienne and g.n > 0 else "finir"; u.route = PackedVector2Array()
		"finir": partie.retirer_unite(u.id, false); if g.char == u.id: g.char = -1; g.t_char = 1.; return
	u.info = clampf(u.charge / maxf(1., pleine), 0., 1.); u._finir(d)

## Le coup fatal donne la charge à celui qui l'a porté.
func perdue(u: Unite, par: int) -> void:
	var g: Dictionary = carte.gisements[u.site]; var n := roundi(u.charge)
	if par < 2 and par != u.eq:
		partie.quetes.noter(par, "detrousseur")
		if n > 0: partie.etat[par].res[g.type] += n; partie.etat[par].pilles += n; partie.evt.rpc("avis", [par, "Charrette pillée : %d %s" % [n, Donnees.NOM_RES[g.type].to_lower()], "bien"])
	if u.eq < 2: partie.evt.rpc("avis", [u.eq, "Une charrette est perdue" + (" : %d %s" % [n, Donnees.NOM_RES[g.type].to_lower()] if n > 0 else ""), "alerte"])

## Au troisième niveau, un archer veille sur la tourelle.
func defendre(d: float) -> void:
	for g in carte.gisements:
		if g.niv < 3 or g.eq < 0: continue
		g.tir = g.get("tir", 0.) - d
		if g.tir > 0.: continue
		var l: float = 16. + partie.bonus_portee(g.eq); var m = null; var o: int = 1 - g.eq; g.tir = .4
		if partie.etat[o].mort <= 0. and partie.heros[o].position.distance_to(g.site) < l: l = partie.heros[o].position.distance_to(g.site); m = ["h", o]
		for u in partie.unites.values():
			if u.eq != g.eq and u.eq != 2 and not u.mort and (u.type != "espion" or u.repere > 0.) and u.position.distance_to(g.site) < l: l = u.position.distance_to(g.site); m = ["u", u.id]
		if m == null: continue
		g.tir = 2.; var de: Vector3 = g.site + Vector3(0, 5.6, 0); var f := 1.5 if partie.a_savoir(g.eq, "feu") else 1.; partie.evt.rpc("fleche", [de, partie.cible_pos(m) + Vector3(0, 1.1, 0), partie.a_savoir(g.eq, "feu")])
		if m[0] == "h": partie.blesser_heros(o, 7. * f, g.site, false, g.eq)
		else: partie.blesser_unite(partie.unites[m[1]], 11. * f, g.site, g.eq)

# --- Ce que tout le monde voit ----------------------------------------------------------
func evenement(x: Array) -> void:
	var g: Dictionary = carte.gisements[x[0]]; var av: int = g.niv; g.eq = x[1]; g.niv = x[2]
	if x[1] >= 0: g.bati = x[1]
	_monter(g, x[3] == "ameliore" or av == 0)
	if x[3] == "ameliore":
		Sons.ici("construire", g.site, 2.)
		if x[1] == partie.moi: partie.avis.emit("Exploitation agrandie : %s" % Donnees.EXPLOITATION.nom[g.type][x[2] - 1].to_lower(), "savoir")
	elif x[3] == "pris" and x[1] == partie.moi and av > 1: partie.avis.emit("%s est à toi, avec ses installations" % g.nom, "bien")
func _monter(g: Dictionary, anime: bool) -> void:
	if decors.has(g.id): decors[g.id].queue_free(); decors.erase(g.id)
	if g.niv < 1: return
	var n := Materiaux.modele("exploit_%s_%d" % [g.type, g.niv], g.eq if g.eq >= 0 else -1); n.position = g.site; n.rotation.y = g.angle; add_child(n); decors[g.id] = n
	for m in n.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 130.
	for m in n.find_children("banniere*", "", true, false): m.visible = g.eq >= 0
	carte.retirer_boite("site_%d" % g.id); carte.ajouter_boite("site_%d" % g.id, Vector2(g.site.x, g.site.z), -g.angle, 1.9, 1.45, -1, 3.2)
	if anime:
		partie.effets.poussiere(g.site, 18, 2.4); n.scale = Vector3(1, .03, 1); create_tween().tween_property(n, "scale", Vector3.ONE, .6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
## L'autre joueur reçoit l'essentiel cinq fois par seconde.
func instantane() -> Array: return carte.gisements.map(func(g): return [int(g.stock), g.n, g.fixe, g.gardes, int(ceil(g.alarme))])
func recevoir(l: Array) -> void:
	for i in mini(l.size(), carte.gisements.size()): var g: Dictionary = carte.gisements[i]; g.stock = float(l[i][0]); g.n = l[i][1]; g.fixe = l[i][2]; g.gardes = l[i][3]; g.alarme = float(l[i][4])
## Ce que le domaine rapporte par minute, pour chaque ressource.
func revenus(e: int) -> Dictionary:
	var r := {"bois": 20., "pierre": 0., "fer": 0., "or": 20.}; var c := Carte.CHATEAUX[e] as Vector2; var v: float = Donnees.UNITES.charrette.vitesse * (1.2 if partie.a_savoir(e, "comptoirs") else 1.)
	for g in carte.gisements:
		if g.eq != e: continue
		var tour := 2.4 * Vector2(g.pos.x, g.pos.z).distance_to(c) / v + 6.      # la charrette aussi a ses limites
		r[g.type] += minf(rendement(g, e) * g.n, charge_max(g, e) * 60. / tour) * (1.15 if partie.a_savoir(e, "comptoirs") else 1.)
	return r
