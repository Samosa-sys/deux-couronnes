class_name Bot extends Node
## Adversaire : il suit les mêmes règles et les mêmes coûts que le joueur, et passe par les mêmes actions.
var partie; var eq := 1; var h: Heros; var niveau := 1; var alerte := {"pos": Vector3.ZERO, "t": -99.}
var mode := "miner"; var but := Vector3.ZERO; var cible := -1; var route := PackedVector2Array(); var ir := 0; var t_route := 0.; var t_dec := 0.; var t_macro := 4.; var t_coup := 0.; var t_garde := 0.; var t_mode := 0.; var fuite := false; var assaut := false; var bloque := 0.; var _av := Vector3.ZERO; var t_sabot := 55.; var t_piege := 40.; var ecart := 0.; var journal := {}; var t_lim := 0.; var t_defense := 0.; var doctrine := "epee"; var _q := ""; var _veut := false; var t_etude := 0.; var t_repit := 0.; var _car := -1; var _suit := false
## Trois façons de jouer, tirées au sort : l'adversaire ne suit pas le même chemin dans l'arbre à chaque partie.
const DOCTRINES := {
	"epee": ["lames", "cottes", "arpentage", "souffle", "beliers", "marche", "acier", "outils", "garde", "feu", "pieges", "maconnerie", "arcs", "comptoirs", "trebuchet", "espions", "gregeois", "oeil"],
	"siege": ["beliers", "feu", "lames", "maconnerie", "trebuchet", "arpentage", "arcs", "cottes", "gregeois", "outils", "souffle", "pieges", "marche", "comptoirs", "acier", "espions", "garde", "oeil"],
	"ruse": ["arpentage", "outils", "lames", "pieges", "comptoirs", "beliers", "espions", "cottes", "feu", "oeil", "souffle", "maconnerie", "marche", "arcs", "acier", "trebuchet", "garde", "gregeois"]}
## Il ne court pas à chaque alarme : son château toujours, un gisement seulement s'il est proche.
func alerter(e: int, cle: String, p: Vector3) -> void:
	if e != eq or cle == "piege" or (cle in ["pillage", "attaque"] and (t_defense > 0. or p.distance_to(h.position) > 60.)): return
	alerte = {"pos": p, "t": partie.temps}; t_defense = 30.
## Un réglage de l'ordinateur pour son niveau.
func R(k: String) -> float: return Donnees.ORDI[k][niveau]
func preparer(p, e: int, niv := -1) -> void:
	add_to_group("bots"); partie = p; eq = e; h = p.heros[e]; niveau = Donnees.reglages.niveau if niv < 0 else niv; t_sabot = R("paix"); t_piege = R("piege") * .6; _av = h.position; doctrine = DOCTRINES.keys()[(Donnees.reglages.graine + e) % 3]
func _physics_process(d: float) -> void:
	if not partie.lancee or partie.fini: _stop(); return
	t_dec -= d; t_macro -= d; t_coup -= d; t_garde -= d; t_sabot -= d; t_piege -= d; t_mode += d; t_defense -= d; t_etude -= d; t_repit -= d
	if partie.etat[1 - eq].mort > 0.: t_repit = R("repit")      # il a gagné ce duel : il te laisse le temps de revenir
	if t_macro <= 0.: t_macro = R("reflexion"); _macro()
	if partie.etat[eq].mort > 0.: _stop(); mode = "miner"; return
	if t_dec <= 0.: t_dec = R("reaction"); _decider()
	_stop(); _executer(d)
func _stop() -> void: h.entree.merge({"dir": Vector2.ZERO, "courir": false, "garde": false, "agir": false}, true)
func _changer(m: String, p := Vector3.ZERO, c := -1) -> void:
	if m != mode or c != cible: mode = m; cible = c; t_mode = 0.; t_lim = 10. + h.position.distance_to(p) / 4.; route = PackedVector2Array(); journal[m] = journal.get(m, 0) + 1
	but = p
func _res() -> Dictionary: return partie.etat[eq].res

# --- Royaume : que faire des ressources ------------------------------------
func _macro() -> void:
	var s: Dictionary = partie.etat[eq]; var r: Dictionary = s.res; var n: int = partie.effectif(eq); var tot: float = partie.temps; var mes := 0
	for b in partie.batiments.values():
		if b.eq == eq and b.type == "etendard": mes += 1
	var veut_etendard := mes < R("etendards") + int(tot / R("etendards_plus")) and mes < R("etendards_max") and _site().size() > 0
	var garde_bois := 45 if veut_etendard else 0; var garde_pierre := 22 if veut_etendard else 0
	if s.recherche != "": t_etude = R("etude")
	elif mes >= mini(2, int(R("etendards"))) and t_etude <= 0.:
		for k in DOCTRINES[doctrine]:
			if k in s.savoirs or not Donnees.ouvert(k, s.savoirs): continue
			var c: Dictionary = Donnees.SAVOIRS[k].cout; var ok = Donnees.peut_payer(r, c) and r.bois - c.get("bois", 0) >= garde_bois and r.pierre - c.get("pierre", 0) >= garde_pierre
			if ok and (n >= 3 or tot > 160.): partie.demander("rechercher", [k], eq); return
	if s.treb <= 0. and "trebuchet" in s.savoirs and randf() < R("trebuchet"): _bombarder()
	if _domaine(s, r, n, tot, veut_etendard): return
	if s.rempart < R("rempart_max") and tot > R("rempart") * s.rempart and Donnees.peut_payer(r, Donnees.REMPARTS[s.rempart]) and r.bois - Donnees.REMPARTS[s.rempart].get("bois", 0) >= garde_bois: partie.demander("rempart", [], eq); return
	if s.grade < R("grade_max") and n >= mini(5, int(R("armee_max")) - 1) and tot > R("grade") * s.grade and Donnees.peut_payer(r, Donnees.GRADES[s.grade]): partie.demander("grade", [], eq); return
	if n < mini(partie.places(eq), int(minf(R("armee_max"), R("armee") + tot / R("armee_plus")))) and r.bois >= 35 + garde_bois:
		var ty := "lancier" if n % 3 != 2 else "archer"
		if Donnees.peut_payer(r, Donnees.UNITES[ty].cout): partie.demander("recruter", [ty], eq); return
	if tot > R("espion") and r.or > 95 and randf() < R("envie_espion") * (2. if r.or > 250 else 1.):
		for u in partie.unites.values():
			if u.eq == eq and u.type == "espion": return
		partie.demander("recruter", ["espion"], eq)

## L'intendance : assez d'ouvriers, des exploitations agrandies, et une garde là où il a été attaqué.
func _domaine(s: Dictionary, r: Dictionary, n: int, tot: float, reserve: bool) -> bool:
	var dom: Domaine = partie.domaine; var vises: int = mini(dom.places(eq), 3 + int(tot / R("ouvriers_plus")))
	if s.voulus != vises: partie.demander("ouvriers", [vises], eq)
	var bas := "bois"
	for k in r: if float(r[k]) < float(r[bas]) * .8: bas = k
	var voulue: String = bas if r[bas] < 60 else ""
	if s.rempart < R("rempart_max") and tot > R("rempart") * s.rempart: for k in Donnees.REMPARTS[s.rempart]: if r[k] < Donnees.REMPARTS[s.rempart][k] and (voulue == "" or k == "pierre"): voulue = k
	if s.priorite != voulue: partie.demander("priorite", [voulue], eq)
	if tot > R("agrandir") and not reserve and (s.rempart > 1 or tot < 170. or r.pierre > 230) and randf() < R("envie_agrandir"):
		var m = null; var v := 0.
		for g in dom.sites(eq):
			if g.niv >= 3 or g.n < 1 or not Donnees.peut_payer(r, dom.prix(g)) or (g.niv == 2 and s.rempart < 2): continue
			var x: float = (1.5 if g.riche else 1.) * (2.2 if g.type == bas else 1.) / (1. + g.niv * .7)
			if x > v: v = x; m = g
		if m != null: partie.demander("ameliorer", [m.id], eq); return true
	if n >= 6:
		for g in dom.sites(eq): if g.alarme > 0. and g.gardes < 2 and not assaut: partie.demander("poster", [g.id, 2], eq); return true
	return false
## Le trébuchet vise la porte pendant un assaut, sinon une tour ou un étendard ennemi.
func _bombarder() -> void:
	var o := 1 - eq
	if assaut: partie.demander("trebuchet", [partie.pos_porte(o) if partie.etat[o].porte > 0. else partie.pos_donjon(o)], eq); return
	var l: Array = partie.batiments.values().filter(func(b): return b.eq == o and b.type in ["tour_guet", "etendard"])
	if not l.is_empty(): partie.demander("trebuchet", [l.pick_random().pos + Vector3(randf_range(-2., 2.), 0, randf_range(-2., 2.))], eq)

# --- Choix du moment --------------------------------------------------------
func _decider() -> void:
	var s: Dictionary = partie.etat[eq]; var o := 1 - eq; var adv: Heros = partie.heros[o]; var vie: float = s.pv / s.pvmax; var da := h.position.distance_to(adv.position); var n: int = partie.effectif(eq); var chez := h.depart()
	if vie < R("fuite"): fuite = true
	if vie > .75: fuite = false
	if assaut and (n < 3 or fuite): assaut = false; partie.demander("ordre", ["suivre"], eq)
	if fuite:
		if da < 3.2 and randf() < .5: _changer("combattre", adv.position); return
		_changer("fuir", chez); return
	if partie.quetes.porte(eq): _changer("rapporter", chez); return
	if partie.etat[o].mort <= 0. and da < (R("vue") if mode != "combattre" else R("vue") + 5.): _changer("combattre", adv.position); return
	for u in partie.unites.values():
		if u.eq != eq and not u.mort and u.eq < 2 and u.position.distance_to(h.position) < 9. and (u.type != "espion" or u.visible_ennemi): _changer("chasser", u.position, u.id); return
	if partie.temps - alerte.t < 14. and h.position.distance_to(alerte.pos) < 95. and h.position.distance_to(alerte.pos) > 5.: _changer("defendre", alerte.pos); return
	if not assaut and t_repit <= 0. and n >= R("assaut_troupes") and partie.temps > R("assaut"): assaut = true; partie.demander("ordre", ["assaut"], eq)
	if assaut: _changer("assaut", partie.but_assaut(eq)); return
	for u in partie.unites.values():
		if u.type != "caravane" or u.mort: continue
		if _car != u.id: _car = u.id; _suit = randf() < R("caravane")
		if _suit and h.position.distance_to(u.position) < 75. and vie > .55: _changer("chasser", u.position, u.id); return
	if _quete(vie, da): return
	if mode == "saboter" and partie.batiments.has(cible) and t_mode < 50.: return
	if mode == "piller" and t_mode < t_lim and partie.carte.camp_en(but) == o: return
	if t_sabot <= 0. and t_repit <= 0. and vie > .55:      # raid chez l'autre : abattre un étendard, sinon piller un gisement
		var m := -1; var dm := 130.; t_sabot = R("raid")
		for b in partie.batiments.values():
			if b.eq == o and b.type == "etendard":
				var x: float = b.pos.distance_to(h.position)
				if x < dm: dm = x; m = b.id
		var ch = null; dm = 95.      # une charrette pleine sur la route vaut mieux qu'un filon
		for u in partie.unites.values():
			if u.eq == o and u.type == "charrette" and not u.mort and u.charge > 12. and u.position.distance_to(h.position) < dm: dm = u.position.distance_to(h.position); ch = u
		if ch != null and randf() < .55: _changer("chasser", ch.position, ch.id); return
		if m >= 0 and randf() < .5: _changer("saboter", partie.batiments[m].pos, m); return
		var v := -1; dm = 1e9
		for g in partie.carte.gisements:
			if partie.carte.camp_en(g.pos) == o:
				var x: float = g.pos.distance_to(h.position) + 40. * minf(2., _res()[g.type] / 150.)
				if x < dm: dm = x; v = g.id
		if v >= 0: _changer("piller", partie.carte.gisements[v].pos, v); return
	if Donnees.peut_payer(s.res, Donnees.POSES.etendard.cout):
		var l := _site()
		if not l.is_empty(): _changer("etendard", l[0], l[1]); return
	if t_piege <= 0. and Donnees.peut_payer(s.res, {"bois": 60, "fer": 25}): _pieger()
	if mode == "miner" and cible >= 0 and t_mode < t_lim + 6.: return
	var g := _gisement(); _changer("miner", partie.carte.gisements[g].pos, g); t_mode = 0.
## Les quêtes de la vallée : il décide une fois par quête s'il y va, plus souvent quand il est fort.
func _quete(vie: float, da: float) -> bool:
	var v: Dictionary = partie.quetes.vallee
	if v.is_empty(): _q = ""; return false
	if _q != v.type: _q = v.type; _veut = randf() < R("quete")
	if not _veut or vie < .5: return false
	if v.type == "relique" and v.porteur == 1 - eq: if da < 90.: _changer("combattre", partie.heros[1 - eq].position); return true
	if h.position.distance_to(v.pos) > 125. or (v.type == "bandits" and v.phase == "combat" and partie.effectif(eq) < 2 and vie < .8): return false
	_changer("quete", v.pos); return true
func _site() -> Array:
	var m := []; var dm := 1e9
	for g in partie.carte.gisements:
		if partie.carte.camp_en(g.pos) != -1: continue
		var x: float = g.pos.distance_to(h.position) * .5 + g.pos.distance_to(h.depart()) * .6 + 45. * minf(2., _res()[g.type] / 150.) - (14. if g.riche else 0.)
		if x < dm and partie.temps > g.get("rate", -99.): dm = x; m = [g.pos, g.id]
	return m
func _gisement() -> int:
	var r := _res(); var m := 0; var dm := 1e9; var vises := {"bois": 150., "pierre": 120., "fer": 110., "or": 130.}
	for g in partie.carte.gisements:
		var c: int = partie.carte.camp_en(g.pos); var x: float = h.position.distance_to(g.pos) * .9 + 60. * minf(2.5, r[g.type] / vises[g.type]) - (12. if g.riche else 0.) + (R("respect") if c == 1 - eq else 0.) + (12. if c == -1 else 0.)
		if x < dm: dm = x; m = g.id
	return m
func _pieger() -> void:
	t_piege = R("piege")
	for g in partie.carte.gisements:
		if partie.carte.camp_en(g.pos) == eq and g.pos.distance_to(h.position) < 11.:
			var a := randf() * TAU; var p: Vector3 = g.pos + Vector3(cos(a), 0, sin(a)) * randf_range(2.8, 4.2)
			if partie.peut_poser(eq, "piege", p) == "": partie.demander("poser", ["piege", p, 0.], eq); return

# --- Gestes -------------------------------------------------------------------
func _executer(d: float) -> void:
	var e := h.entree; var adv: Heros = partie.heros[1 - eq]
	match mode:
		"combattre": _duel(adv.position, d, adv)
		"chasser":
			if partie.unites.has(cible): _duel(partie.unites[cible].position, d, null)
			else: mode = ""; t_dec = 0.
		"fuir": _aller(but, 2., true, d)
		"defendre", "assaut":
			if mode == "assaut" and partie.etat[1 - eq].porte <= 0.: but = partie.pos_donjon(1 - eq); _cogner(but, 7.4, d)
			elif mode == "assaut": _cogner(partie.pos_porte(1 - eq), 3.6, d)
			else: _aller(but, 4., true, d)
		"saboter":
			if partie.batiments.has(cible): _cogner(but, 2.2, d)
			else: mode = ""; t_dec = 0.
		"etendard":
			if _aller(but, 6., h.position.distance_to(but) > 16., d):
				var fait := false
				for k in 10:
					var a := randf() * TAU; var p: Vector3 = but + Vector3(cos(a), 0, sin(a)) * randf_range(3., 6.)
					if partie.peut_poser(eq, "etendard", p) == "": partie.demander("poser", ["etendard", p, randf() * TAU], eq); fait = true; break
				if not fait: partie.carte.gisements[cible]["rate"] = partie.temps + 60.
				mode = ""; t_dec = 0.
		"rapporter": var c: Vector2 = Carte.CHATEAUX[eq]; _aller(Vector3(c.x + (9. if eq == 0 else -9.), 0, c.y), 3., h.endurance > 20., d)
		"quete":
			var v: Dictionary = partie.quetes.vallee
			if v.is_empty(): mode = ""; t_dec = 0.
			elif v.type == "bandits" and v.phase == "combat":
				var m = null; var l := 1e9
				for u in partie.unites.values(): if u.eq == 3 and not u.mort and u.position.distance_to(h.position) < l: l = u.position.distance_to(h.position); m = u
				if m: _duel(m.position, d, null)
				else: _aller(v.pos, 4., true, d)
			elif v.type == "cercle": _aller(v.pos + Vector3(2.2, 0, 0), 2., h.position.distance_to(v.pos) > 14., d)
			elif _aller(v.pos, 2.2, h.position.distance_to(v.pos) > 10., d): e.agir = true; e.dir = Vector2.ZERO
		"miner", "piller":
			if _aller(but, 2.6, h.position.distance_to(but) > 18. and h.endurance > 30., d): e.agir = true; e.dir = Vector2.ZERO
func _cogner(p: Vector3, l: float, d: float) -> void:
	if _aller(p, l, false, d): _regarder(p); if t_coup <= 0.: h.entree.attaque = true; t_coup = R("coup") * .94
func _regarder(p: Vector3) -> void: h.entree.vue = atan2(-(p.x - h.position.x), -(p.z - h.position.z))
func _duel(p: Vector3, d: float, adv: Heros) -> void:
	var l := h.position.distance_to(p); var e := h.entree; _regarder(p)
	if l > 4.5: t_coup = maxf(t_coup, randf() * .5)
	if l > 5.5: _aller(p, 2., l > 9. and h.endurance > 35., d); return
	var vers := Vector2(p.x - h.position.x, p.z - h.position.z).normalized(); var cote := Vector2(-vers.y, vers.x) * (1. if sin(partie.temps * .7 + eq) > 0. else -1.)
	if adv and Heros.COUPS.has(adv.etat) and adv.t < .3 and l < 3.8 and t_garde < -1.4:
		if randf() < R("parade"): t_garde = .5
		else: t_garde = 0.
	if t_garde > 0.: e.garde = true; return
	if h.endurance < 22.: e.dir = -vers; e.garde = l < 4.; return
	if l > 2.3: e.dir = vers + cote * .25
	elif t_coup > 0.: e.dir = cote * .8
	if l < 2.7 and t_coup <= 0.:
		if adv and adv.garde and randf() < .55: e.lourd = true
		else: e.attaque = true
		t_coup = randf_range(R("coup"), R("coup_max"))
func _aller(p: Vector3, stop: float, courir: bool, d: float) -> bool:
	var plat := (p - h.position) * Vector3(1, 0, 1); var l := plat.length()
	if l < stop: route = PackedVector2Array(); return true
	t_route -= d; var dir := Vector2(plat.x, plat.z) / l
	if l > 4.:
		if t_route <= 0. or route.is_empty(): t_route = 1.2; route = partie.carte.chemin(h.position, p, eq); ir = 1
		while ir < route.size() and Vector2(h.position.x, h.position.z).distance_to(route[ir]) < 1.4: ir += 1
		if ir < route.size(): dir = (route[ir] - Vector2(h.position.x, h.position.z)).normalized()
	bloque = bloque + d if h.position.distance_to(_av) < .6 * d else maxf(0., bloque - d * 2.)
	if bloque > .7: ecart = .6; bloque = 0.; t_route = 0.
	_av = h.position; ecart -= d; if ecart > 0.: dir = dir.rotated(1.4 if fmod(partie.temps, 4.) < 2. else -1.4)
	h.entree.dir = dir; h.entree.courir = courir and h.endurance > 12.; h.entree.vue = atan2(-dir.x, -dir.y); return false
