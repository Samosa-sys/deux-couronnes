class_name Quetes extends Node3D
## Deux sortes de quêtes.
## Les quêtes de la vallée sont communes : les deux joueurs les voient en même temps, un seul empoche la récompense.
## Les contrats sont personnels : deux à la fois, l'un pour bâtir, l'autre pour aller chercher l'ennemi.
const VALLEE := {
	"bandits": {"nom": "Le repaire des bandits", "icone": "q_bandits", "duree": 120., "gain": {"or": 80, "fer": 60, "bois": 40},
		"but": "Bats les bandits, puis ouvre leur coffre (E)", "aide": "Des bandits montent leur camp. Une fois battus, leur coffre s'ouvre à n'importe qui : même à celui qui a laissé l'autre se battre."},
	"relique": {"nom": "La relique perdue", "icone": "q_relique", "duree": 130., "gain": {},
		"but": "Prends la relique (E) et rapporte-la dans ton château", "aide": "Le porteur est plus lent et visible sur la carte. S'il tombe, la relique reste au sol pour l'autre. Récompense : un savoir offert."},
	"cercle": {"nom": "Le cercle ancien", "icone": "q_cercle", "duree": 110., "gain": {},
		"but": "Tiens le cercle de pierres pendant 20 secondes", "aide": "Toi ou tes soldats devez rester entre les pierres. Si l'ennemi y est aussi, plus rien n'avance. Récompense : trois soldats."}}
const CONTRATS := {
	"frontiere": {"nom": "Frontière", "texte": "Plante deux étendards", "but": 2, "gain": {"bois": 50, "pierre": 30}, "sorte": "royaume", "icone": "etendard"},
	"bucheron": {"nom": "Bûcheron", "texte": "Récolte du bois à la hache", "but": 60, "gain": {"fer": 40, "or": 20}, "sorte": "royaume", "icone": "bois"},
	"carrier": {"nom": "Carrier", "texte": "Récolte de la pierre", "but": 50, "gain": {"or": 45}, "sorte": "royaume", "icone": "pierre"},
	"capitaine": {"nom": "Capitaine", "texte": "Réunis six soldats", "but": 6, "gain": {"bois": 60, "fer": 40}, "sorte": "royaume", "icone": "lancier"},
	"erudit": {"nom": "Érudit", "texte": "Acquiers deux savoirs", "but": 2, "gain": {"or": 60, "fer": 30}, "sorte": "royaume", "icone": "savoirs/arpentage"},
	"sentinelle": {"nom": "Sentinelle", "texte": "Bâtis une tour de guet", "but": 1, "gain": {"bois": 50, "or": 30}, "sorte": "royaume", "icone": "tour_guet"},
	"batisseur": {"nom": "Bâtisseur", "texte": "Améliore tes remparts", "but": 1, "gain": {"pierre": 60, "or": 50}, "sorte": "royaume", "icone": "rempart"},
	"contremaitre": {"nom": "Contremaître", "texte": "Agrandis deux exploitations", "but": 2, "gain": {"or": 60, "fer": 30}, "sorte": "royaume", "icone": "exploit_bois_2"},
	"pillard": {"nom": "Pillard", "texte": "Pille un gisement ennemi", "but": 40, "gain": {"or": 60}, "sorte": "contact", "icone": "or"},
	"demolisseur": {"nom": "Démolisseur", "texte": "Abats un étendard ennemi", "but": 1, "gain": {"bois": 60, "or": 40}, "sorte": "contact", "icone": "savoirs/beliers"},
	"duelliste": {"nom": "Duelliste", "texte": "Terrasse le souverain ennemi", "but": 1, "gain": {"or": 60, "fer": 40}, "sorte": "contact", "icone": "savoirs/lames"},
	"chasseur": {"nom": "Chasseur", "texte": "Élimine quatre soldats ennemis", "but": 4, "gain": {"or": 50, "fer": 40}, "sorte": "contact", "icone": "savoirs/q_bandits"},
	"detrousseur": {"nom": "Détrousseur", "texte": "Arrête deux charrettes ennemies", "but": 2, "gain": {"or": 50, "bois": 50}, "sorte": "contact", "icone": "charrette"},
	"trappeur": {"nom": "Trappeur", "texte": "Prends l'ennemi dans un piège", "but": 1, "gain": {"fer": 50, "or": 30}, "sorte": "contact", "icone": "piege"},
	"voleur": {"nom": "Voleur", "texte": "Réussis un coup d'espion", "but": 1, "gain": {"or": 60, "fer": 30}, "sorte": "contact", "icone": "espion"},
	"convoi": {"nom": "Coupe-route", "texte": "Pille une caravane", "but": 1, "gain": {"bois": 70, "or": 30}, "sorte": "contact", "icone": "coffre"}}
const TENUE := 20.0           # secondes à tenir dans le cercle
const RAYON_CERCLE := 7.0
const PREMIERE := 65.0        # la première quête commune, en secondes

var partie
var carte: Carte
var vallee := {}              # quête en cours : type, pos, t, phase, porteur, prog, soldats
var actif := true             # coupé par le didacticiel
var attente := PREMIERE
var faites := [0, 0]          # quêtes de la vallée gagnées par camp
var decor: Node3D
var anneau: ShaderMaterial
var _boites := []
var _suite := []
var _relique: Node3D
var _recents := [[], []]
var _t_contrat := 0.

func preparer(p) -> void:
	partie = p; carte = p.carte
	for e in 2: partie.etat[e].contrats = [{"k": "frontiere", "n": 0}, {"k": "pillard", "n": 0}]; partie.etat[e].remplis = 0

# --- Contrats ----------------------------------------------------------------
## Appelé par les règles à chaque fait marquant : « e » vient de faire « quoi », n fois.
func noter(e: int, quoi: String, n := 1) -> void:
	if not partie.serveur or e < 0 or e > 1 or not actif: return
	for c in partie.etat[e].contrats:
		if c.k == quoi and c.n < CONTRATS[quoi].but:
			c.n = mini(CONTRATS[quoi].but, c.n + n)
			if c.n >= CONTRATS[quoi].but: _rempli(e, c)
func _rempli(e: int, c: Dictionary) -> void:
	var g: Dictionary = CONTRATS[c.k].gain
	for r in g: partie.etat[e].res[r] += g[r]
	partie.etat[e].remplis += 1; c.fin = 4.; partie.evt.rpc("contrat", [e, c.k])
func _nouveau(e: int, c: Dictionary) -> void:
	var sorte: String = CONTRATS[c.k].sorte; _recents[e].append(c.k)
	if _recents[e].size() > 7: _recents[e].pop_front()
	var l := []
	for k in CONTRATS: if CONTRATS[k].sorte == sorte and not k in _recents[e] and _possible(e, k): l.append(k)
	if l.is_empty(): _recents[e] = [c.k]; l = ["bucheron"] if sorte == "royaume" else ["pillard"]
	c.k = l.pick_random(); c.n = 0; c.erase("fin")
func _possible(e: int, k: String) -> bool:
	var s: Dictionary = partie.etat[e]
	match k:
		"batisseur": return s.rempart < 3 and partie.temps > 90.
		"capitaine": return partie.effectif(e) < 5
		"erudit": return s.savoirs.size() < Donnees.SAVOIRS.size() - 1
		"voleur": return partie.temps > 100.
	return true

# --- Boucle de l'hôte ----------------------------------------------------------
func avancer(d: float) -> void:
	if not actif: return
	_t_contrat -= d
	if _t_contrat <= 0.:
		_t_contrat = .5
		for e in 2:
			for c in partie.etat[e].contrats:
				if c.has("fin"):
					c.fin -= .5
					if c.fin <= 0.: _nouveau(e, c)
				elif c.k == "capitaine":
					c.n = 0; noter(e, "capitaine", partie.effectif(e))
	if vallee.is_empty():
		attente -= d
		if attente <= 0.: lancer(_prochaine())
		return
	vallee.t -= d
	match vallee.type:
		"bandits":
			if vallee.phase == "combat":
				vallee.soldats = vallee.soldats.filter(func(i): return partie.unites.has(i))
				if vallee.soldats.is_empty(): vallee.phase = "coffre"; vallee.t = maxf(vallee.t, 35.); partie.evt.rpc("quete_info", [-1, "Les bandits sont battus : le coffre est à prendre !"])
		"relique":
			if vallee.porteur >= 0:
				var h: Heros = partie.heros[vallee.porteur]; vallee.pos = h.position; vallee.t = maxf(vallee.t, 25.)
				if partie.etat[vallee.porteur].mort > 0.: vallee.porteur = -1; partie.evt.rpc("quete_info", [-1, "La relique est tombée au sol !"])
				elif Vector2(h.position.x, h.position.z).distance_to(Carte.CHATEAUX[vallee.porteur]) < 15.: _gagner(vallee.porteur); return
		"cercle":
			var la := [_presents(0), _presents(1)]
			for e in 2:
				if la[e] and not la[1 - e]: vallee.prog[e] = minf(TENUE, vallee.prog[e] + d); vallee.prog[1 - e] = maxf(0., vallee.prog[1 - e] - d * .5)
				if vallee.prog[e] >= TENUE: _gagner(e); return
			if la[0] or la[1]: vallee.t = maxf(vallee.t, 5.)
	if vallee.t <= 0.: partie.evt.rpc("quete_fin", [-1, vallee.type, ""]); attente = randf_range(20., 30.)
func _presents(e: int) -> bool:
	if partie.etat[e].mort <= 0. and partie.heros[e].position.distance_to(vallee.pos) < RAYON_CERCLE: return true
	for u in partie.unites.values(): if u.eq == e and u.type != "espion" and not u.mort and u.position.distance_to(vallee.pos) < RAYON_CERCLE: return true
	return false
func _prochaine() -> String:
	if _suite.is_empty(): _suite = VALLEE.keys(); _suite.shuffle()
	return _suite.pop_back()
## Fait apparaître une quête de la vallée, à égale distance des deux châteaux.
func lancer(type: String, ou = null) -> void:
	var p: Vector3 = ou if ou != null else (_clairiere() if type == "bandits" else cercle_libre())
	partie.evt.rpc("quete", [type, p])
	if type == "bandits":
		var ids := []
		for k in 4:
			var a := k * TAU / 4. + .6; partie._id += 1; ids.append(partie._id)
			partie.evt.rpc("unite", [partie._id, 3, "archer" if k == 3 else "lancier", carte.sol(p + Vector3(cos(a), 0, sin(a)) * 3.4)])
			partie.unites[partie._id].pv = 70.; partie.unites[partie._id].pvmax = 70.
		vallee.soldats = ids
func cercle_libre() -> Vector3:
	var a: Vector3 = carte.cercles_anciens[0]; var b: Vector3 = carte.cercles_anciens[1]; return a if randf() < .5 else b
func _clairiere() -> Vector3:
	var mieux := Vector3(0, 0, 24); var note := -99.
	for i in 90:
		var p := carte.sol(Vector3(randf_range(-34., 34.), 0, randf_range(-66., 66.))); var dc := absf(p.distance_to(Vector3(-70, 0, 0)) - p.distance_to(Vector3(70, 0, 0)))
		if carte.camp_en(p) != -1 or not carte.libre(p, 4.6) or carte.normale(p.x, p.z).y < .9: continue
		var n := -dc * .5 - 2. * maxf(0., 26. - minf(p.distance_to(partie.heros[0].position), p.distance_to(partie.heros[1].position)))
		for g in carte.gisements: n -= maxf(0., 10. - g.pos.distance_to(p)) * 6.
		for c in carte.cercles_anciens: n -= maxf(0., 14. - c.distance_to(p)) * 6.
		if n > note: note = n; mieux = p
	return mieux

# --- Le geste du joueur : ouvrir le coffre ou prendre la relique ----------------
## Durée du geste possible ici, ou 0 s'il n'y a rien à faire.
func geste(e: int, p: Vector3) -> float:
	if vallee.is_empty() or p.distance_to(vallee.pos) > 2.9: return 0.
	if vallee.type == "bandits" and vallee.phase == "coffre": return 2.2
	if vallee.type == "relique" and vallee.porteur < 0: return .9
	return 0.
func geste_texte() -> String: return "ouvrir le coffre" if vallee.type == "bandits" else "prendre la relique"
func porte(e: int) -> bool: return not vallee.is_empty() and vallee.type == "relique" and vallee.porteur == e
func fouiller(e: int) -> void:
	if partie.etat[e].mort > 0. or geste(e, partie.heros[e].position.lerp(vallee.get("pos", Vector3.ZERO), .25)) <= 0.: return
	if vallee.type == "bandits": _gagner(e)
	else: vallee.porteur = e; partie.evt.rpc("relique", [e])
func _gagner(e: int) -> void:
	var type: String = vallee.type; var s: Dictionary = partie.etat[e]; var plus := ""; faites[e] += 1
	for r in VALLEE[type].gain: s.res[r] += VALLEE[type].gain[r]
	if type == "relique":
		var l := []
		for k in Donnees.SAVOIRS: if not k in s.savoirs and k != s.recherche and Donnees.ouvert(k, s.savoirs): l.append(k)
		if l.is_empty(): s.res.or += 150; plus = "150 or"
		else: l.sort_custom(func(a, b): return Donnees.SAVOIRS[a].rang < Donnees.SAVOIRS[b].rang); plus = l[0]; partie.acquerir(e, plus, "offert"); plus = Donnees.SAVOIRS[plus].nom
	elif type == "cercle":
		for k in 3: partie._id += 1; partie.evt.rpc("unite", [partie._id, e, "lancier", carte.sol(vallee.pos + Vector3(k * 1.6 - 1.6, 0, 2.4))])
	partie.evt.rpc("quete_fin", [e, type, plus]); attente = randf_range(35., 50.)

# --- Ce que tout le monde voit ---------------------------------------------------
func evenement(n: String, x: Array) -> void:
	var moi: int = partie.moi
	match n:
		"contrat":
			if x[0] == moi: partie.avis.emit("Contrat rempli : %s,  +%s" % [CONTRATS[x[1]].nom, Donnees.texte_cout(CONTRATS[x[1]].gain)], "quete")
		"quete":
			vallee = {"type": x[0], "pos": x[1], "t": VALLEE[x[0]].duree, "phase": "combat" if x[0] == "bandits" else "", "porteur": -1, "prog": [0., 0.], "soldats": []}
			_monter(x[0], x[1]); partie.avis.emit("Quête : " + VALLEE[x[0]].nom, "quete"); partie.get_tree().call_group("carte_ui", "signaler", x[1], false); Sons.ui("cor_jour", -13., 1.12)
		"quete_info": if x[0] < 0 or x[0] == moi: partie.avis.emit(x[1], "quete")
		"relique":
			if not vallee.is_empty(): vallee.porteur = x[0]
			partie.avis.emit("Tu portes la relique : file à ton château !" if x[0] == moi else "L'ennemi emporte la relique : arrête-le !", "bien" if x[0] == moi else "alerte"); Sons.ici("savoir", partie.heros[x[0]].position, 2.)
		"quete_fin":
			var nom: String = VALLEE[x[1]].nom
			if x[0] == moi: partie.avis.emit("Quête réussie : %s" % nom + ("  (%s)" % x[2] if x[2] != "" else ""), "quete"); Sons.ui("victoire", -13., 1.35)
			elif x[0] >= 0: partie.avis.emit("L'ennemi remporte la quête : %s" % nom, "alerte")
			else: partie.avis.emit("Quête abandonnée : %s" % nom, "info")
			if not partie.serveur and x[0] >= 0: faites[x[0]] += 1
			vallee = {}; _demonter()
## L'autre joueur reçoit l'état de la quête cinq fois par seconde.
func instantane() -> Dictionary: return {} if vallee.is_empty() else {"pos": vallee.pos, "t": vallee.t, "phase": vallee.phase, "porteur": vallee.porteur, "prog": vallee.prog}
func recevoir(d: Dictionary) -> void: if not vallee.is_empty() and not d.is_empty(): vallee.merge(d, true)

# --- Décor -------------------------------------------------------------------------
func _poser(m: String, p: Vector3, a := 0., boite := Vector2.ZERO) -> Node3D:
	var n := Materiaux.modele(m); var q := carte.sol(decor.position + p); n.position = q - decor.position; n.rotation.y = a; decor.add_child(n)
	if boite != Vector2.ZERO: var id := "quete_%d" % _boites.size(); carte.ajouter_boite(id, Vector2(q.x, q.z), -a, boite.x, boite.y, -1, 2.); _boites.append(id)
	return n
func _monter(type: String, p: Vector3) -> void:
	_demonter(true); decor = Node3D.new(); decor.position = p; add_child(decor)
	match type:
		"bandits":
			_poser("coffre", Vector3.ZERO, .3, Vector2(.62, .42))
			for d in [[Vector3(-3.6, 0, 1.7), 1.15], [Vector3(3.3, 0, 2.4), -.95]]: _poser("tente", d[0], d[1], Vector2(1.3, 1.35))
			_poser("foyer", Vector3(.4, 0, -2.5)); var f := Effets.flamme(Vector3(.4, .35, -2.5), 1.1); decor.add_child(f)
			var l := OmniLight3D.new(); l.light_color = Color(1, .58, .25); l.omni_range = 10.; l.light_energy = 1.6; l.position = Vector3(.4, 1.5, -2.5); decor.add_child(l)
			for d in [["tonneau", Vector3(-1.7, 0, 3.1), 0.], ["caisse", Vector3(1.2, 0, 3.4), .5], ["caisse", Vector3(4.7, 0, -.4), 1.1], ["tonneau", Vector3(-4.6, 0, -1.), 0.]]: _poser(d[0], d[1], d[2])
			decor.scale = Vector3(1, .05, 1); create_tween().tween_property(decor, "scale", Vector3.ONE, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); partie.effets.poussiere(p, 20, 2.4)
		"relique":
			_relique = Materiaux.modele("relique"); add_child(_relique); _relique.scale = Vector3.ONE * .95; var l := OmniLight3D.new(); l.light_color = Color(1, .84, .5); l.omni_range = 5.; l.light_energy = 1.3; l.position.y = .7; _relique.add_child(l); _relique.position = p + Vector3(0, .86, 0)
		"cercle":
			var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2.ONE * RAYON_CERCLE * 2.3; q.subdivide_width = 16; q.subdivide_depth = 16; m.mesh = q; anneau = ShaderMaterial.new(); anneau.shader = load("res://shaders/anneau.gdshader"); for e in 2: anneau.set_shader_parameter("camp%d" % e, Donnees.COUL_EQ_UI[e])
			m.material_override = anneau; m.position.y = .16; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; decor.add_child(m)
	if type != "cercle": decor.add_child(_colonne())
## Une lueur haute et légère, pour repérer la quête de loin.
func _colonne() -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.name = "Colonne"; var c := CylinderMesh.new(); c.top_radius = .55; c.bottom_radius = .55; c.height = 26.; c.radial_segments = 12; c.rings = 0; c.cap_top = false; c.cap_bottom = false; m.mesh = c; m.position.y = 13.; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t := ShaderMaterial.new(); t.shader = load("res://shaders/colonne.gdshader"); m.material_override = t; return m
func _demonter(net := false) -> void:
	for b in _boites: carte.retirer_boite(b)
	_boites.clear(); anneau = null
	if _relique: _relique.queue_free(); _relique = null
	if decor:
		var d := decor; decor = null; var c := d.find_child("Colonne", false, false)
		if c: c.queue_free()
		if net: d.queue_free()
		else: var w := create_tween(); w.tween_interval(3.); w.tween_property(d, "position:y", d.position.y - 3., 1.6).set_ease(Tween.EASE_IN); w.tween_callback(d.queue_free)
func _process(d: float) -> void:
	if vallee.is_empty(): return
	if anneau: anneau.set_shader_parameter("part", Vector2(vallee.prog[0], vallee.prog[1]) / TENUE)
	if _relique:
		var but: Vector3 = vallee.pos + Vector3(0, .86 if vallee.pos.distance_to(cercle_proche(vallee.pos)) < 1. else .1, 0); var a := 0.
		if vallee.porteur >= 0: var h: Heros = partie.heros[vallee.porteur]; a = h.perso.rotation.y; but = h.position + Vector3(0, 1.08, .33).rotated(Vector3.UP, a)
		_relique.position = but if vallee.porteur >= 0 else _relique.position.lerp(but, minf(1., d * 9.)); _relique.rotation.y = a if vallee.porteur >= 0 else _relique.rotation.y + d * .5
		if decor: decor.position = vallee.pos; decor.visible = vallee.porteur != partie.moi
func cercle_proche(p: Vector3) -> Vector3: var a: Vector3 = carte.cercles_anciens[0]; var b: Vector3 = carte.cercles_anciens[1]; return a if a.distance_to(p) < b.distance_to(p) else b
