class_name Didacticiel extends Node
## Une partie guidée, sans danger : quatorze leçons où l'on fait chaque chose avant de passer à la suivante.
## Chaque leçon explique à quoi sert ce qu'on apprend, puis attend que ce soit fait. N permet de la passer.
const TOTAL := 14
var partie
var hud
var fiche := Maitre.new()
var cadre := Cadre.new()
var numero := 0
var h: Heros
var moi: Dictionary
var ennemi: Dictionary
var finie := false            # la dernière leçon est faite
var _passer := false
var _valide := false
var _tourne := 0.
var _court := 0.
var _avant_lacet := 0.
var _bois: Dictionary
var _soldat: Unite

func _ready() -> void:
	partie = get_parent(); await partie.get_tree().process_frame
	hud = partie.get_node("HUD"); h = partie.heros[0]; moi = partie.etat[0]; ennemi = partie.etat[1]; _avant_lacet = partie.cam.lacet
	# la vallée est calme : ni raids, ni caravanes, ni renforts
	partie.bot.set_physics_process(false); partie.bot._stop(); partie.quetes.actif = false; partie._t_car = 1e9
	for s in partie.etat: s.levee = 1e9; s.tir = 1e9
	ennemi.res = {"bois": 400, "pierre": 400, "fer": 400, "or": 400}; ennemi.savoirs = ["arpentage"]
	hud._place(fiche, Control.PRESET_TOP_LEFT, Vector2(18, 90)); hud.racine.add_child(cadre); hud.reperes.feuillets.append(fiche)
	await _pause(1.2); await _lecons()

func _process(d: float) -> void:
	if not hud: return
	if partie.fini and not finie: finie = true; Donnees.reglages.appris = 1; Donnees.appliquer()
	fiche.visible = not hud.occupe() and not finie; hud.savoir.modulate.a = 1. if numero >= 11 else 0.
	_tourne += absf(wrapf(partie.cam.lacet - _avant_lacet, -PI, PI)); _avant_lacet = partie.cam.lacet
	if h.course: _court += d
	if moi.pv < 40. and moi.mort <= 0.: moi.pv = 40.      # on ne meurt pas pendant une leçon
	if partie.ciel.heure > .42: partie.ciel.heure = .42
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("passer"): _passer = true
	if e.is_action_pressed("valider"): _valide = true
func _pause(s: float) -> void: await get_tree().create_timer(s, false).timeout
func _donner(c: Dictionary) -> void:
	for k in c: moi.res[k] = maxi(moi.res[k], c[k])
	partie.change.emit()

## Affiche une leçon et attend. Une tâche = [ce qu'il faut faire, fonction qui dit si c'est fait, fonction d'avancement facultative].
func _lecon(titre: String, texte: String, taches: Array) -> void:
	numero += 1; _vus.clear(); _passer = false; _valide = false; fiche.montrer(numero, TOTAL, titre, texte, taches, hud); Sons.ui("panneau", -12.)
	var faits := []; faits.resize(taches.size()); faits.fill(false)
	while faits.has(false) and not _passer and not partie.fini:
		await get_tree().process_frame
		if not is_inside_tree(): return
		var prochain := ""
		for i in taches.size():
			if faits[i]: continue
			if taches[i].size() > 2: fiche.avance(i, clampf(taches[i][2].call(), 0., 1.))
			if (i == 0 or faits[i - 1]) and taches[i][1].call(): faits[i] = true; fiche.cocher(i)      # dans l'ordre, une chose à la fois
			elif prochain == "": prochain = taches[i][0]
		hud.panneau.consigne.text = prochain
	cadre.cible = Callable(); hud.reperes.fixes = []; hud.panneau.consigne.text = "C'est fait : referme avec Échap" if hud.panneau.visible else ""
	if not _passer: Sons.ui("savoir", -9.); await _pause(.9)

# --- Aides -----------------------------------------------------------------------
func _repere(p: Vector3, icone: String, texte := "") -> void: hud.reperes.fixes = [{"pos": p + Vector3(0, 2.2, 0), "image": icone, "texte": texte}]
## Retient qu'une chose passagère (une roulade, un ordre) est arrivée pendant la leçon.
var _vus := {}
func _vu(quoi: String, maintenant: bool) -> bool:
	if maintenant: _vus[quoi] = true
	return _vus.has(quoi)
func _montrer(p: Vector3, icone: String, texte: String) -> bool: _repere(p, icone, texte); return true
func _etude_rapide() -> bool: moi.reste = minf(moi.reste, 5.); return "lames" in moi.savoirs
## Garde le repère sur un soldat ; faux quand il est tombé.
func _suivre(id: int) -> bool:
	if not partie.unites.has(id): return false
	return _montrer(partie.unites[id].position, "q_bandits", "Pillard")
func _pris_au_piege(id: int, piege: int) -> bool:
	if _suivre(id) and partie.batiments.has(piege): return false
	if partie.unites.has(id): partie.unites[id].remove_meta("docile")
	return true
func _batis(type: String, eq := 0) -> int: return partie.batiments.values().filter(func(b): return b.type == type and b.eq == eq).size()
func _gisement(type: String, loin := 0.) -> Dictionary:
	var m := {}; var l := 1e9
	for g in partie.carte.gisements:
		var x: float = g.pos.distance_to(h.position)
		if (type == "" or g.type == type) and partie.carte.camp_en(g.pos) == -1 and x > loin and x < l: l = x; m = g
	return m
## Un endroit libre près d'un point.
func _place(p: Vector3, type: String, eq: int, l0: float, l1: float) -> Vector3:
	for k in 60:
		var a := randf() * TAU; var q: Vector3 = partie.carte.sol(p + Vector3(cos(a), 0, sin(a)) * randf_range(l0, l1))
		if partie.carte.libre(q, 1.4) and (eq != 0 or partie.carte.camp_en(q) == 0): return q
	return partie.carte.sol(p + Vector3(l1, 0, 0))
func _batir(type: String, eq: int, p: Vector3) -> void: partie._id += 1; partie.evt("pose", [partie._id, type, eq, p, 0.])
func _soldats(n: int, eq: int, p: Vector3) -> Array:
	var l := []
	for k in n: partie._id += 1; partie.evt("unite", [partie._id, eq, "lancier", partie.carte.sol(p + Vector3((k % 3) * 1.7 - 1.7, 0, int(k / 3.) * 1.7))]); l.append(partie.unites[partie._id])
	return l
func _rect_ligne(nom: String) -> Rect2:
	if not hud.panneau.visible or hud.panneau.onglet != "chateau": return Rect2()
	for b in hud.panneau.pages.chateau.find_children("*", "Button", true, false):
		for l in b.find_children("*", "Label", true, false): if l.text == nom: return b.get_global_rect()
	return Rect2()
func _onglet(o: String) -> bool: return hud.panneau.visible and hud.panneau.onglet == o
func _espions() -> int: return partie.unites.values().filter(func(u): return u.eq == 0 and u.type == "espion").size()

# --- Les leçons --------------------------------------------------------------------
func _lecons() -> void:
	var p0 := h.position; _tourne = 0.; _court = 0.
	await _lecon("Te déplacer", "Tu es le souverain. Ton but : détruire le donjon du château d'en face, avant que l'autre détruise le tien.\nLa barre dorée, en bas à gauche, est ton endurance : courir, frapper et rouler la vident, attendre la remplit.", [
		["Marche avec Z Q S D", func(): return h.position.distance_to(p0) > 4.],
		["Regarde autour de toi avec la souris", func(): return _tourne > 1.2],
		["Cours en gardant Maj enfoncée", func(): return _court > .9],
		["Fais une roulade avec Ctrl : elle esquive les coups", func(): return _vu("roulade", h.etat == "roulade")]])

	_bois = _gisement("bois"); var b0: int = moi.res.bois; _repere(_bois.pos, "bois", "Bois")
	await _lecon("Récolter", "La vallée est pleine de gisements : bois, pierre, fer et or. Ils sont mélangés partout, même près de l'ennemi.\nTu peux récolter toi-même pour démarrer ; bientôt, des ouvriers le feront à ta place. Suis le médaillon jusqu'aux troncs.", [
		["Approche-toi du bois", func(): return h.position.distance_to(_bois.pos) < 4.5],
		["Maintiens E pour récolter", func(): return moi.res.bois >= b0 + 28, func(): return (moi.res.bois - b0) / 28.]])

	cadre.cible = func(): return hud.res.bois[2].get_parent().get_global_rect()
	await _lecon("Tes réserves", "Elles sont en haut à gauche.\nBois : presque tout ce que tu bâtis, et les archers.\nPierre : étendards, tours et remparts.\nFer : guerriers, pièges et savoirs de la Forge.\nOr : soldats, espions et la plupart des savoirs.\nLe petit chiffre dit ce qui rentre chaque minute sans que tu t'en occupes.", [["Entrée pour continuer", func(): return _valide]])

	_donner({"bois": 130, "pierre": 90}); var e0 := _batis("etendard"); _repere(_bois.pos, "etendard", "Plante-le près d'ici")
	await _lecon("Tracer ta frontière", "Au début, presque rien n'est à personne. Un étendard crée ton territoire autour de lui, et la ligne au sol montre sa limite.\nL'ennemi ne peut plus rien y bâtir, et les gisements qui s'y trouvent deviennent tes exploitations.", [
		["Appuie sur 1 pour prendre un étendard", func(): return hud.cmd.pose == "etendard" or _batis("etendard") > e0],
		["Vise près du bois et clique pour le planter", func(): return _batis("etendard") > e0]])
	if _batis("etendard") <= e0: _batir("etendard", 0, _place(_bois.pos, "etendard", -1, 3., 5.))

	await _ouvriers()

	await _piege_et_combat()

	_donner({"bois": 160, "pierre": 90}); var t0 := _batis("tour_guet"); var m0 := _batis("palissade")
	await _lecon("Protéger ton terrain", "Une palissade bloque un passage : mets-en plusieurs bout à bout.\nUne tour de guet tire toute seule sur les ennemis, et repère leurs espions. Elle garde tes ouvriers et la route de la charrette quand tu es loin.\nTout cela se pose dans ta frontière. La molette fait tourner l'objet, le clic droit annule.", [
		["Pose une palissade avec 3", func(): return _batis("palissade") > m0],
		["Bâtis une tour de guet avec 4", func(): return _batis("tour_guet") > t0]])
	if hud.cmd.pose != "": hud.cmd.choisir("")

	_donner({"bois": 80, "fer": 60, "or": 80}); var n0: int = partie.effectif(0); cadre.cible = func(): return _rect_ligne("Guerrier")
	await _lecon("Ton château", "Pas besoin de rentrer : la touche Tab ouvre ton château de n'importe où.\nTu y recrutes tes soldats et tu y améliores tes remparts. L'image à l'encre montre ce que tu auras : l'enceinte de pierre puis la forteresse, et des guerriers qui deviennent spadassins, puis chevaliers.", [
		["Ouvre ton château avec Tab", func(): return _onglet("chateau") or partie.effectif(0) >= n0 + 2],
		["Clique deux fois sur Guerrier", func(): return partie.effectif(0) >= n0 + 2],
		["Referme avec Échap", func(): return not hud.panneau.visible]])
	if partie.effectif(0) < n0 + 2: _soldats(2, 0, h.position + Vector3(2, 0, 3))
	_fermer()

	for u in partie.unites.values(): if u.eq == 0 and u.position.distance_to(h.position) > 22.: u.position = _place(h.position, "", -1, 9., 13.)
	moi.ordre = "suivre"; cadre.cible = func(): return hud.panneau.domaine.gardes[_bois.id].get_global_rect() if _onglet("domaine") and hud.panneau.domaine.gardes.has(_bois.id) and _bois.gardes == 0 else Rect2()
	await _lecon("Commander tes soldats", "Tes soldats sortent du château et te suivent. Ils attaquent d'eux-mêmes ce qui s'approche.\nFais-les tenir un endroit puis rappelle-les quand tu pars te battre. Tu peux aussi en poster un à une exploitation : il défend les ouvriers et n'en bouge plus. L'assaut, avec X, les envoie sur le château ennemi : garde-le pour la fin.", [
		["Fais-les tenir la position avec H", func(): return _vu("tenir", moi.ordre == "tenir")],
		["Rappelle-les avec F", func(): return moi.ordre == "suivre"],
		["Poste un garde : R, puis + à côté de Gardes", func(): return _bois.gardes > 0 or partie.effectif(0) == 0],
		["Referme avec Échap", func(): return not hud.panneau.visible]])
	moi.ordre = "suivre"; _fermer()

	if moi.recherche != "" and moi.recherche != "lames": moi.reste = .1      # une autre étude était en route
	_donner({"fer": 90, "or": 90}); cadre.cible = func(): return hud.panneau.arbre.noeuds.lames.get_global_rect() if _onglet("arbre") else Rect2()
	await _lecon("L'arbre des savoirs", "Un savoir se paie une fois et dure toute la partie. Trois branches : la Forge rend plus fort, le Siège casse et défend les murs, le Royaume enrichit et ruse.\nChaque savoir ouvre ceux du dessous, et chacun se voit : tes armes, tes soldats ou tes murs changent. Passe la souris dessus pour savoir à quoi t'attendre.", [
		["Ouvre l'arbre avec T", func(): return _onglet("arbre") or "lames" in moi.savoirs],
		["Clique sur Lames trempées", func(): return moi.recherche == "lames" or "lames" in moi.savoirs],
		["Attends la fin de l'étude", _etude_rapide],
		["Referme avec Échap", func(): return not hud.panneau.visible]])
	if not "lames" in moi.savoirs: moi.recherche = ""; partie.acquerir(0, "lames", "trouve")
	_fermer()

	await _chez_l_ennemi()
	await _quetes()
	await _siege()

## Les ouvriers : ils travaillent seuls, on n'a qu'à dire combien on en veut et ce qu'on agrandit.
func _ouvriers() -> void:
	_donner({"bois": 200, "pierre": 110, "or": 60}); hud.reperes.fixes = []; var v0: int = mini(moi.voulus + 2, partie.domaine.places(0)); var pd: PageDomaine = hud.panneau.domaine
	cadre.cible = func():
		if not _onglet("domaine"): return Rect2()
		if moi.voulus < v0: return pd.plus.get_global_rect()
		return pd.agrandir[_bois.id].get_global_rect() if _bois.niv < 2 and pd.agrandir.has(_bois.id) else Rect2()
	await _lecon("Tes ouvriers", "Fini de tout ramasser toi-même : tes ouvriers s'installent sur chaque gisement de ta frontière, et une charrette rapporte la récolte au château.\nTu décides combien tu en veux, ce qu'ils récoltent d'abord et ce que tu agrandis. Une exploitation plus grande produit plus et résiste mieux.", [
		["Ouvre ton domaine avec R", func(): return _onglet("domaine") or (moi.voulus >= v0 and _bois.niv >= 2)],
		["Demande deux ouvriers de plus avec +", func(): return moi.voulus >= v0],
		["Agrandis ta coupe de bois", func(): return _bois.niv >= 2],
		["Referme avec Échap", func(): return not hud.panneau.visible]])
	moi.voulus = maxi(moi.voulus, v0); _fermer()

func _fermer() -> void: if hud.panneau.visible: hud.basculer_panneau(hud.panneau.onglet)

func _piege_et_combat() -> void:
	_donner({"bois": 60, "fer": 40}); var g0 := _batis("piege"); var vers: Vector3 = (Vector3.ZERO - _bois.pos).normalized(); var ou: Vector3 = partie.carte.sol(_bois.pos + vers * 6.5)
	if partie.carte.camp_en(ou) != 0 or not partie.carte.libre(ou, 1.4): ou = _place(_bois.pos, "piege", 0, 3.5, 6.5)
	_repere(ou, "pieges", "Pose le piège ici")
	await _lecon("Tendre un piège", "L'ennemi peut venir piller tes gisements. Un piège est presque invisible pour lui : il blesse et bloque celui qui marche dessus.\nPose-le là où l'autre passera forcément, près d'un gisement ou sur un chemin.", [
		["Pose un piège avec 2, puis un clic", func(): return _batis("piege") > g0]])
	if hud.cmd.pose != "": hud.cmd.choisir("")
	if _batis("piege") <= g0: _batir("piege", 0, ou)
	var piege: Dictionary = partie.batiments.values().filter(func(b): return b.type == "piege" and b.eq == 0).back(); ennemi.ordre = "tenir"
	var dep: Vector3 = _place(piege.pos + vers * 17., "", -1, 0., 3.); _soldat = _soldats(1, 1, dep)[0]; _soldat.position = dep; _soldat.c_pos = dep; _soldat.ancre = piege.pos; _soldat.pv = 150.; _soldat.pvmax = 150.; _soldat.set_meta("docile", true)
	hud.message("Un soldat ennemi approche", "alerte"); var id: int = _soldat.id; var pid: int = piege.id
	await _lecon("Te battre", "Un pillard arrive droit sur ton piège. Quand il est bloqué, frappe !\nClic gauche : trois coups qui s'enchaînent.\nClic molette : un coup lourd qui repousse.\nClic droit : ton bouclier arrête presque tout ce qui vient de face.", [
		["Laisse-le marcher sur le piège", func(): return _pris_au_piege(id, pid)],
		["Bats-le", func(): return not _suivre(id)],
		["Lève ton bouclier avec le clic droit", func(): return _vu("garde", h.garde)]])
	if partie.unites.has(id): partie.retirer_unite(id, false)

func _chez_l_ennemi() -> void:
	var g := _gisement("", 20.); var et := _place(g.pos, "", -1, 3.2, 5.); _batir("etendard", 1, et); var eid: int = partie._id
	_donner({"or": 60}); var s0 := _espions(); var v0: int = moi.vols; var p0: int = moi.pilles; cadre.cible = func(): return _rect_ligne("Espion")
	await _lecon("Voler et piller", "Tu peux t'enrichir sur le dos de l'autre.\nUn espion entre dans son château et te rapporte un savoir déjà étudié, ou de l'or.\nEt rien ne t'empêche de miner chez lui : tu prends dans ses réserves. Il est prévenu, alors fais vite. Abattre son étendard efface sa frontière.", [
		["Recrute un espion : Tab, puis Espion", func(): return _espions() > s0 or moi.vols > v0],
		["Referme avec Échap", func(): return not hud.panneau.visible],
		["Pille le gisement ennemi avec E", func(): return _montrer(g.pos, "%s" % g.type, "Gisement ennemi") and moi.pilles >= p0 + 24, func(): return (moi.pilles - p0) / 24.],
		["Abats son étendard à l'épée", func(): return _montrer(et + Vector3(0, 2.6, 0), "q_bandits", "Étendard ennemi") and not partie.batiments.has(eid)]])
	_fermer(); if partie.batiments.has(eid): partie.evt("detruit", [eid, 0])

func _quetes() -> void:
	var p: Vector3 = _place(h.position, "", -1, 14., 20.); var o0: int = partie.quetes.faites[0]
	for k in 40:
		if partie.carte.libre(p, 4.4): break
		p = _place(h.position, "", -1, 12., 26.)
	partie.quetes.evenement("quete", ["bandits", p]); partie.quetes.vallee.phase = "coffre"; partie.quetes.vallee.t = 5999.; hud.reperes.fixes = []
	await _lecon("Les quêtes", "Toute la partie, des quêtes apparaissent dans la vallée. Vous les voyez tous les deux, mais un seul gagne la récompense : un camp de bandits, une relique à rapporter, un cercle de pierres à tenir.\nTu as aussi deux contrats rien qu'à toi, qui paient à chaque fois. Tout est dans le journal.", [
		["Ouvre le journal avec J", func(): return _onglet("journal")],
		["Referme avec Échap", func(): return not hud.panneau.visible],
		["Ouvre le coffre des bandits avec E", func(): return partie.quetes.faites[0] > o0]])
	_fermer(); if not partie.quetes.vallee.is_empty(): partie.quetes.evenement("quete_fin", [-1, "bandits", ""])

func _siege() -> void:
	partie.quetes.actif = false; var l := _soldats(9, 0, _place(h.position, "", -1, 3., 5.)); for u in l: u.position = partie.carte.pousser(u.position, .4, 0)
	if not "beliers" in moi.savoirs: partie.acquerir(0, "beliers", "offert")
	ennemi.porte = 420.; ennemi.donjon = 800.; ennemi.ordre = "tenir"; partie._dmg_porte[1] = -1e9; _soldats(3, 1, partie.pos_porte(1) + Vector3(-7, 0, -1)); _repere(partie.pos_porte(1) + Vector3(0, 3, 0), "beliers", "Porte ennemie")
	await _lecon("Prendre le château", "Voilà neuf guerriers pour finir. Un siège se fait en deux temps : la porte, puis le donjon.\nLes barres en haut à droite montrent les deux châteaux : la grande est le donjon, la fine est la porte.\nEn vraie partie, étudie Béliers ou le Trébuchet avant d'attaquer, et garde quelques soldats chez toi.", [
		["Lance l'assaut avec X", func(): return moi.ordre == "assaut" or ennemi.porte <= 0.],
		["Brise la porte avec tes soldats", func(): return ennemi.porte <= 0., func(): return 1. - ennemi.porte / 420.],
		["Détruis le donjon", func(): return _montrer(partie.pos_donjon(1) + Vector3(0, 6, 0), "beliers", "Donjon") and partie.fini, func(): return 1. - ennemi.donjon / 800.]])
	if not partie.fini: partie.evt("fin", [0])
