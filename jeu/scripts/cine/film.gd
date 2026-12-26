class_name Film extends Node
## Le film : des plans tournés dans la vraie vallée du jeu, avec ses châteaux, ses soldats et ses machines, et des dialogues sous-titrés.
## Un seul conducteur : la liste _conduite, [instant, action]. La musique (assets/musique/prelude.ogg) est écrite sur ces instants.
signal finie
const DUREE := 97.
const COUCHANT := Color("ef8a6b"); const LEVANT := Color("8fb8ee"); const NEUTRE := Color("e2c98f")
## Répliques : début, fin, qui, couleur, texte.
const REPLIQUES := [
	[1.6, 5.4, "", NEUTRE, "Vingt ans plus tard."],
	[11.0, 13.2, "Guérin", COUCHANT, "Une charrette n'est pas rentrée."],
	[13.8, 15.2, "Couchant", COUCHANT, "Les hommes ?"],
	[15.9, 19.3, "Guérin", COUCHANT, "Deux. Le plus jeune avait seize ans."],
	[20.8, 23.0, "Couchant", COUCHANT, "Où ont-ils planté leur étendard ?"],
	[23.6, 25.2, "Guérin", COUCHANT, "Au vieux cercle."],
	[26.2, 28.8, "Couchant", COUCHANT, "Alors c'est là que j'irai."],
	[34.4, 37.6, "L'espion", LEVANT, "Ils arment leurs charpentiers. Ils forgent un bélier."],
	[38.2, 40.0, "Levant", LEVANT, "Combien de lances ?"],
	[40.6, 43.0, "L'espion", LEVANT, "Moins que nous. Pour l'instant."],
	[44.0, 46.6, "Levant", LEVANT, "Personne ne dort cette nuit."],
	[48.4, 51.2, "Couchant", COUCHANT, "Le bois, la pierre, le fer. Prenez tout."],
	[52.6, 54.8, "Levant", LEVANT, "Coupez-leur la route."],
	[55.2, 57.6, "Couchant", COUCHANT, "Plantez nos couleurs. Partout."],
	[59.9, 62.2, "Levant", LEVANT, "Ne leur laissez rien."],
	[70.0, 71.8, "Couchant", COUCHANT, "Rends la relique."],
	[72.5, 74.6, "Levant", LEVANT, "Nous ne l'avons jamais eue."],
	[75.3, 77.5, "Couchant", COUCHANT, "Ton père disait la même chose."],
	[78.2, 80.0, "Levant", LEVANT, "Et il disait vrai."],
	[83.6, 85.0, "Couchant et Levant", NEUTRE, "Trahison !"]]
var pl: Plateau; var t := 0.; var actif := true; var rappel := 0.; var _garde := []; var _conduite := []; var _fait := 0; var ui := CanvasLayer.new(); var _bandes := []; var _nom := Label.new(); var _dit := Label.new(); var _voile := ColorRect.new(); var titre: Control; var _suivre := []; var A := {}; var _i := -1
func preparer(p: Plateau) -> void: pl = p
func _ready() -> void:
	ui.layer = 5; add_child(ui); var c := Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(c)
	for k in 2: var b := ColorRect.new(); b.color = Color(.012, .008, .008); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.anchor_right = 1.; b.anchor_top = [0., .87][k]; b.anchor_bottom = [.13, 1.][k]; c.add_child(b)
	_voile.color = Color(.012, .008, .008); _voile.set_anchors_preset(Control.PRESET_FULL_RECT); _voile.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(_voile)
	for l in [[_nom, 25, Habillage.italique(), -112., -76.], [_dit, 35, Habillage.texte_(), -80., -22.]]:
		var x: Label = l[0]; x.add_theme_font_override("font", l[2]); x.add_theme_font_size_override("font_size", l[1]); x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; x.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; x.anchor_right = 1.; x.anchor_top = 1.; x.anchor_bottom = 1.; x.offset_top = l[3]; x.offset_bottom = l[4]; x.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(x)
	_dit.add_theme_color_override("font_color", Color("f6ecd6")); titre = Control.new(); titre.set_anchors_preset(Control.PRESET_FULL_RECT); titre.modulate.a = 0.; c.add_child(titre)
	var ti := Habillage.dessin(Habillage.matiere("titre"), 980, 217); ti.set_anchors_preset(Control.PRESET_CENTER); ti.position = Vector2(-490, -150); titre.add_child(ti); var so := Habillage.label("Une vallée. Une relique perdue. Une couronne de trop.", 30, Habillage.CLAIR, Habillage.italique()); so.set_anchors_preset(Control.PRESET_CENTER); so.position = Vector2(-430, 86); so.size = Vector2(860, 50); so.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; titre.add_child(so)
	for e in 2: pl.partie.etat[e].rempart = 2; pl.partie.chateaux[e].changer(2); pl.partie.chateaux[e].savoirs(["comptoirs", "feu"] if e == 0 else ["comptoirs", "feu", "arcs"], pl.partie)
	for m in ["heros", "lancier_1", "lancier_2", "lancier_3", "archer_1", "archer_2", "espion_2", "ouvrier_1", "ouvrier_2", "charrette_2", "etendard_2", "relique", "piege", "enclume", "exploit_bois_2", "etendard"]: _garde.append(load("res://assets/modeles/%s.glb" % m))      # gardés en mémoire : aucun accroc entre deux plans
	_ecrire(); _poser_ui()
## Un premier passage dans le noir, pour que la carte graphique ait déjà tout vu.
func chauffer() -> void:
	for f in [_nuit, _cercle, _cour, _aube]:
		f.call()
		for k in 3: await get_tree().process_frame
	_conduite = []; _ecrire()
func _a(x: float, f: Callable) -> void: _conduite.append([x, f])
## Point dans le repère d'un château : x+ vers la porte.
func C(e: int, x: float, z: float, y := 0.) -> Vector3: var p: Vector3 = pl.partie.chateaux[e].to_global(Vector3(x, 0, z)); p.y = pl.carte.hauteur(p.x, p.z) + y; return p
func S(x: float, z: float, y := 0.) -> Vector3: return pl.sol(x, z, y)
func _son(x: float, n: String, db := -6., h := 1.) -> void: _a(x, func(): Sons.ui(n, db, h))
func _process(d: float) -> void:
	if not actif: return
	t += d + rappel; rappel = 0.; pl.partie.cam.global_position = pl.cam.global_position
	while _fait < _conduite.size() and _conduite[_fait][0] <= t: _fait += 1; _conduite[_fait - 1][1].call()
	for s in _suivre: if is_instance_valid(s[0]): s[0].position += s[1] * d; if s.size() > 2: s[0].position.y = pl.carte.hauteur(s[0].position.x, s[0].position.z) + s[2]
	_poser_ui()
	if t >= DUREE: actif = false; finie.emit()
func _poser_ui() -> void:
	var n := -1
	for i in REPLIQUES.size(): if t >= REPLIQUES[i][0] - .1 and t < REPLIQUES[i][1] + .25: n = i
	if n >= 0:
		var r: Array = REPLIQUES[n]; _nom.text = r[2]; _dit.text = r[4]; _nom.add_theme_color_override("font_color", r[3]); var a := smoothstep(r[0] - .1, r[0] + .15, t) * (1. - smoothstep(r[1], r[1] + .25, t)); _nom.modulate.a = a; _dit.modulate.a = a
	else: _nom.modulate.a = 0.; _dit.modulate.a = 0.
	if n != _i:
		_i = n
		for k in A: if is_instance_valid(A[k]): A[k].parle = 1. if n >= 0 and k in {"Guérin": ["guerin"], "Couchant": ["rouge"], "L'espion": ["espion"], "Levant": ["bleu"], "Couchant et Levant": ["rouge", "bleu"]}.get(REPLIQUES[n][2], []) else 0.
	var noir := 1. - smoothstep(.3, 2.4, t)
	for f in [[8.3, 8.7], [30.2, 31.3], [47.2, 47.95], [66.2, 67.4]]: noir = maxf(noir, smoothstep(f[0], (f[0] + f[1]) / 2., t) * (1. - smoothstep((f[0] + f[1]) / 2., f[1], t)))
	_voile.color.a = 1. if t > 89.75 else noir; titre.modulate.a = smoothstep(90.8, 92.2, t) * (1. - smoothstep(95.9, 96.9, t))
func _neuf(h: float) -> void: pl.ranger(); A = {}; _suivre = []; pl.heure(h); for e in 2: pl.partie.heros[e].position = Vector3(0, -80, 0)
func _porte(e: int) -> void: pl.partie.heros[e].position = pl.partie.pos_porte(e); pl.partie.chateaux[e].set_meta("o", 1.)
func _acteur(cle: String, m: String, eq: int, armes: Array, p: Vector3, v: Vector3, o := [], geste := "") -> Acteur:
	var a := pl.acteur(m, eq, armes, p, v, o); if cle != "": A[cle] = a
	if geste in Acteur.POSES: a.prendre(geste, 1e4)
	elif geste != "": a.jouer(geste, 0.); a.ap.seek(randf() * .6)
	return a

func _ecrire() -> void:
	_a(0., _aube)
	_a(8.5, _cour); _a(13.6, _cour_souverain); _a(15.7, _cour_guerin); _a(20.2, _cour_deux); _a(26.0, _cour_reponse); _a(27.6, _cour_depart)
	_a(30.8, _nuit); _a(34.2, _nuit_espion); _a(38.0, _nuit_souverain); _a(40.4, _nuit_espion2); _a(43.6, _nuit_ordre)
	_a(47.6, _recolte); _a(49.9, _charrette); _a(52.2, _guet); _a(54.5, _etendard); _a(56.8, _piege); _a(59.1, _archers); _a(61.4, _trebuchet); _a(63.7, _melee)
	_a(66.8, _cercle); _a(69.8, _rends); _a(72.3, _jamais); _a(75.1, _pere); _a(78.0, _vrai); _a(80.6, _tireur); _a(82.5, _fleche); _a(85.0, _charge); _a(87.0, _temoin); _a(88.8, _choc)
	_son(29.4, "cor_jour", -9.); _son(46.8, "cor_nuit", -9.); _son(90.9, "victoire", -11., .8)
	_conduite.sort_custom(func(a, b): return a[0] < b[0])

## --- Vingt ans plus tard ---
func _aube() -> void:
	_neuf(.03); _porte(0); pl.plan([S(-14, 34, 27), S(-60, 4, 6), 46.], [S(-29, 11, 7.5), S(-62, 0, 6.5), 42.], 9.2)
	for z in [-3.4, 3.4]: _acteur("", "lancier_2", 0, ["lance_2", "ecu_2"], C(0, 20.4, z), C(0, 40, z))
	for i in 3: var o := _acteur("", "ouvrier_1", 0, ["pioche"], S(-38. - i * 2.4, 1.4 - i * .5), S(-20, 4), [], "marche"); o.aller(S(-14. - i * 2.4, 6. - i * .5), 1.5)
func _garder_cour() -> void:
	_porte(0); for z in [-2.9, 2.9]: _acteur("", "lancier_2", 0, ["lance_2", "ecu_2"], C(0, 15.6, z), C(0, 9, z * .4))
	pl.objet("enclume", C(0, 7.6, 7.4), .6); var f := _acteur("", "ouvrier_2", 0, ["marteau"], C(0, 6.75, 7.2), C(0, 7.6, 7.4)); f.jouer("miner", 0.)
func _cour() -> void:
	_neuf(.07); _garder_cour(); var r := _acteur("rouge", "heros", 0, ["epee_roi_2"], C(0, 8.6, 1.2), C(0, 20, .5), ["garde"]); r.jouer("repos", 0.); r.montrer("epee", false)
	var g := _acteur("guerin", "lancier_3", 0, [], C(0, 15.2, .3), C(0, 9, 1.)); g.aller(C(0, 10.5, 1.0), 1.7); r.regard = C(0, 12, .8, 1.6); pl.plan([C(0, 5.4, 3.3, 2.05), C(0, 12, .4, 1.35), 40.], [C(0, 6.0, 2.9, 1.95), C(0, 11.4, .6, 1.4), 37.], 5.4)
func _cour_souverain() -> void: _place_cour(); pl.plan([C(0, 10.7, -.15, 1.72), C(0, 8.6, 1.2, 1.56), 27.], [C(0, 10.5, -.05, 1.72), C(0, 8.6, 1.2, 1.56), 25.], 3.)
func _cour_guerin() -> void: pl.plan([C(0, 8.45, .1, 1.7), C(0, 10.5, 1.0, 1.55), 28.], [C(0, 8.6, .15, 1.7), C(0, 10.5, 1.0, 1.55), 25.], 5.); A.guerin.regard = Vector3.INF; A.guerin.prendre("baisse", 1.6)
func _cour_deux() -> void: A.guerin.prendre("", 3.); A.guerin.regard = C(0, 8.6, 1.2, 1.66); pl.plan([C(0, 9.9, -4.2, 1.35), C(0, 9.5, 1.1, 1.35), 32.], [C(0, 9.3, -4.0, 1.4), C(0, 9.5, 1.1, 1.38), 29.], 6.)
func _cour_reponse() -> void: A.rouge.montrer("epee", true); A.rouge.prendre("epee_basse", 2.5); pl.plan([C(0, 10.6, .1, 1.45), C(0, 8.6, 1.2, 1.62), 25.], [C(0, 10.4, .15, 1.45), C(0, 8.6, 1.2, 1.62), 22.], 2.)
func _place_cour() -> void: A.guerin.but = Vector3.INF; A.guerin.position = C(0, 10.5, 1.0); A.guerin.jouer("repos"); pl.tourner(A.guerin, C(0, 8.6, 1.2)); pl.tourner(A.rouge, C(0, 10.5, 1.0)); A.rouge.regard = C(0, 10.5, 1., 1.6); A.guerin.regard = C(0, 8.6, 1.2, 1.66)
func _cour_depart() -> void:
	A.rouge.position = C(0, 14.5, .3); A.guerin.position = C(0, 12.4, 1.3); A.rouge.regard = Vector3.INF; A.guerin.regard = Vector3.INF; A.rouge.aller(C(0, 26, .2), 2.1); A.guerin.aller(C(0, 26, 1.3), 2.1); for i in 4: _acteur("", "lancier_2", 0, ["lance_2", "ecu_2"], C(0, 10.6 - (i / 2) * 1.4, -.5 + (i % 2) * 1.9), C(0, 26, 0), [], "marche").aller(C(0, 24, -.5 + (i % 2) * 1.9), 2.1)
	pl.plan([C(0, 25.5, -1.5, .75), C(0, 15, .4, 1.75), 40.], [C(0, 25.0, -1.7, .7), C(0, 17, .4, 1.9), 40.], 3.4)
## --- La nuit, au Levant ---
func _nuit() -> void:
	_neuf(.80); _porte(1); for z in [-2.5, 2.5]: _acteur("", "lancier_3", 1, ["lance_2", "ecu_3"], C(1, 19.3, z), C(1, 40, z))
	_acteur("bleu", "heros", 1, ["epee_roi_2"], C(1, 20.3, .1), C(1, 40, 2.), ["garde"]).montrer("epee", false); var s := _acteur("espion", "espion_2", 1, ["dague"], C(1, 34.5, 5.), C(1, 22, .5), [], "course"); s.aller(C(1, 22.5, .5), 4.6)
	pl.lampe(C(1, 21.6, -2.4, 2.6), Color(1, .6, .28), 2.6, 9., true); pl.lampe(C(1, 21.8, 2.6, 2.4), Color(1, .6, .28), 1.8, 8.)
	pl.plan([C(1, 31, -6.4, 1.9), C(1, 21.5, .6, 2.0), 42.], [C(1, 28.4, -4.6, 1.7), C(1, 21.0, .3, 1.7), 38.], 3.6)
	_a_ajouter(33.4, func(): A.espion.prendre("genou", 5.))
## La clairière la plus proche d'un point : r = rayon sans arbre ; route = vrai s'il faut un chemin tout près.
func _clairiere(x: float, z: float, r: float, route := false) -> Vector3:
	for k in 260:
		var p := Vector2(x, z) + Vector2.from_angle(k * 2.4) * sqrt(k) * 1.1
		if route and pl.carte.dist_route(p) > 1.2: continue
		if pl.carte.libre(S(p.x, p.y), r) and pl.carte.normale(p.x, p.y).y > .96: return S(p.x, p.y)
	return S(x, z)
func _a_ajouter(x: float, f: Callable) -> void: _conduite.append([x, f]); _conduite.sort_custom(func(a, b): return a[0] < b[0])
func _nuit_espion() -> void: A.espion.but = Vector3.INF; A.espion.position = C(1, 22.5, .5); A.espion.jouer("repos", 0.); pl.tourner(A.espion, C(1, 20.3, .1)); A.espion.prendre("genou", 1e4); A.bleu.regard = C(1, 22.5, .5, 1.2); pl.plan([C(1, 24.6, 1.75, 1.5), C(1, 20.9, .15, 1.25), 38.], [C(1, 24.2, 1.6, 1.42), C(1, 20.9, .15, 1.3), 35.], 4.2)
func _nuit_souverain() -> void: pl.plan([C(1, 22.9, 1.2, .95), C(1, 20.3, .1, 1.6), 30.], [C(1, 22.7, 1.1, .95), C(1, 20.3, .1, 1.6), 27.], 3.)
func _nuit_espion2() -> void: pl.plan([C(1, 20.2, 2.9, 2.35), C(1, 22.4, .4, .95), 34.], [C(1, 20.5, 2.6, 2.3), C(1, 22.4, .4, .95), 31.], 3.6)
func _nuit_ordre() -> void: A.bleu.regard = C(1, 60, 6., 3.); A.bleu.montrer("epee", true); A.bleu.prendre("epee_basse", 3.); pl.plan([C(1, 22.9, -1.2, 1.5), C(1, 20.3, .1, 1.6), 28.], [C(1, 26.2, -2.6, 1.9), C(1, 20.0, .1, 1.35), 36.], 4.2)
## --- Extraits du jeu ---
func _site(type: String, eq: int, niv: int) -> Dictionary:
	for g in pl.carte.gisements: if g.type == type and (g.pos.x < 0.) == (eq == 0) and absf(g.pos.x) > 20. and absf(g.pos.x) < 56.: g.niv = niv; g.eq = eq; pl.partie.domaine._monter(g, false); return g
	return pl.carte.gisements[0]
func _recolte() -> void:
	_neuf(.16); var g := _site("bois", 0, 2); var v: Vector3 = (g.pos - g.site) * Vector3(1, 0, 1); v = v.normalized() if v.length() > .3 else Vector3.RIGHT; var w := v.cross(Vector3.UP)
	for k in 3: var p: Vector3 = g.pos + (w * (k - 1) * 1.9 + v * (1.9 if k == 1 else 1.3)); p = S(p.x, p.z); var o := _acteur("", "ouvrier_2", 0, ["hache_2"], p, g.pos, [], "miner"); o.ap.seek(k * .24)
	var c: Vector3 = g.pos + v * 7.; pl.plan([S(c.x + w.x * 3., c.z + w.z * 3., 1.5), g.pos + Vector3(0, 1.1, 0), 40.], [S(c.x + w.x * 1.6, c.z + w.z * 1.6, 1.6), g.pos + Vector3(0, 1.2, 0), 36.], 2.5)
	for i in 3: _a_ajouter(t + .35 + i * .73, func(): Sons.ui("hache", -9.); pl.partie.effets.eclats(g.pos + v * .8 + Vector3(0, .9, 0), Color(.75, .55, .3), 10))
func _attelage(eq: int, p: Vector3, dir: Vector3, vit: float) -> Acteur:
	var a := _acteur("", "ouvrier_1", eq, [], p, p + dir * 5., [], "marche"); a.aller(p + dir * 40., vit); var c := Materiaux.modele("charrette_2", eq); a.add_child(c); c.rotation.y = PI / 2.; c.position = Vector3(0, 0, 1.75)
	for x in c.find_children("charge_*", "", true, false): x.visible = x.name.begins_with("charge_fer")
	for x in c.find_children("roue*", "", true, false): var w := x.create_tween().set_loops(); w.tween_method(func(k: float): x.rotation.z = -k, 0., TAU, TAU * .75 / vit)
	return a
func _charrette() -> void:
	_neuf(.2); var Q := _clairiere(-28, 4, 8.); var p := S(Q.x + 3., Q.z); var a := _attelage(0, p, Vector3(-1, 0, 0), 1.9); a.prendre("porte", 1e4); _acteur("", "lancier_1", 0, ["lance_1", "rondache"], S(Q.x + .2, Q.z + 1.5), S(-90, Q.z), [], "marche").aller(S(Q.x - 40, Q.z + 1.5), 1.9)
	pl.plan([S(Q.x - 3.6, Q.z - 4.6, .95), S(Q.x + 2.6, Q.z, 1.05), 42.], [S(Q.x - 4.4, Q.z - 4.4, 1.0), S(Q.x - 1.4, Q.z, 1.05), 42.], 2.5)
func _guet() -> void:
	_neuf(.57); var Q := _clairiere(-28, 4, 8.); var a := _attelage(0, S(Q.x + 3.6, Q.z - 4.2), Vector3(-1, 0, 0), 1.8); a.prendre("porte", 1e4); var e := _acteur("", "espion_2", 1, ["dague"], S(Q.x + .9, Q.z + 1.5), S(Q.x, Q.z - 4)); e.jouer("discret", 0., .4); e.regard = S(Q.x, Q.z - 4, 1.); var e2 := _acteur("", "espion_2", 1, ["dague"], S(Q.x - 1.7, Q.z + 2.1), S(Q.x - .5, Q.z - 4)); e2.jouer("discret", 0., .37); e2.regard = S(Q.x, Q.z - 4, 1.)
	pl.plan([S(Q.x + .3, Q.z + 5.9, 1.9), S(Q.x, Q.z - 2.4, .95), 40.], [S(Q.x - .5, Q.z + 5.5, 1.75), S(Q.x - .7, Q.z - 2.4, .95), 37.], 2.5)
func _etendard() -> void:
	_neuf(.3); var P := _clairiere(-6, -16, 7.); for i in 5: _acteur("", "lancier_2", 0, ["lance_2", "ecu_2"], S(P.x - 4.2 - (i % 2) * 1.2, P.z - 3. + i * 1.4), S(P.x + 10, P.z), [], "garde")
	_acteur("", "ouvrier_2", 0, ["marteau"], P + Vector3(-1.1, 0, .5), P, [], "miner"); pl.plan([S(P.x + 4.6, P.z + 4.8, .9), P + Vector3(-.9, 1.9, 0), 48.], [S(P.x + 4.1, P.z + 4.4, 1.2), P + Vector3(-.9, 2.2, 0), 47.], 2.5)
	_a_ajouter(t + .35, func(): pl.partie.evt("pose", [90001, "etendard", 0, P, .3]); pl.partie.carte.maj_frontieres(); Sons.ui("construire", -5.))
func _piege() -> void:
	_neuf(.45); if pl.partie.batiments.has(90001): pl.partie.batiments[90001].noeud.visible = false
	var P := S(12, 9); pl.partie.evt("pose", [90002, "piege", 1, P, 0.]); pl.partie.batiments[90002].noeud.scale = Vector3.ONE; pl.partie.heros[0].position = P; var a := _acteur("", "lancier_1", 0, ["lance_1", "rondache"], P + Vector3(-5.4, 0, .1), P, [], "course"); a.aller(P + Vector3(0, 0, 0), 5.2); var b := _acteur("", "lancier_1", 0, ["lance_1", "rondache"], P + Vector3(-8.2, 0, 1.6), P, [], "course"); b.aller(P + Vector3(-2.6, 0, 1.3), 5.2)
	pl.plan([P + Vector3(2.9, .55, 2.6), P + Vector3(-.8, .85, 0), 46.], [P + Vector3(2.6, .6, 2.5), P + Vector3(-.4, .75, 0), 44.], 2.5)
	_a_ajouter(t + 1.05, func(): pl.partie.evt("piege", [90002, false]); a.but = Vector3.INF; a.jouer("mort", .05); a.flash(); pl.tremble = .8; Sons.ui("piege", -2.); Sons.ui("choc_chair", -6.))
func _archers() -> void:
	_neuf(.86); var l := []; for i in 5: var a := _acteur("", "archer_2", 1, ["arc_2"], S(20., -10. + i * 1.35), S(-10, -10. + i * 1.35)); a.jouer("tir", 0., 1., true); l.append(a)
	for i in 2: var f := Effets.flamme(S(17.4, -9.6 + i * 6., .3), .55); pl.add_child(f); pl.accessoires.append(f); pl.lampe(S(17.4, -9.6 + i * 6., 1.1), Color(1, .55, .22), 3., 9.)
	pl.plan([S(17.2, -12.6, 1.45), S(20.1, -7.6, 1.5), 40.], [S(16.6, -12.0, 1.5), S(20., -7.4, 1.55), 40.], 2.5)
	_a_ajouter(t + .62, func(): Sons.ui("arc", -3., .8); for a in l: pl.partie.effets.fleche(a.position + Vector3(-.6, 1.5, 0), S(-22. + randf() * 6., a.position.z + randf() * 5. - 2.5), true))
func _trebuchet() -> void:
	_neuf(.55); var ch: Chateau = pl.partie.chateaux[1]; pl.partie.etat[1].savoirs = ["comptoirs", "feu", "arcs", "trebuchet"]; ch.savoirs(pl.partie.etat[1].savoirs, pl.partie); var p := ch.treb.global_position
	pl.plan([p + Vector3(6.6, 1.3, 5.6), p + Vector3(0, 4.0, 0), 58.], [p + Vector3(6.2, 1.2, 5.8), p + Vector3(-1., 5.4, 0), 60.], 2.2)
	_a_ajouter(t + .35, func(): var b := S(18, 6); var dep := ch.tirer(b, pl.partie); pl.partie.effets.boulet(dep, b, 1.9); Sons.ui("ecroulement", -8., 1.5); pl.tremble = .5)
## La mêlée : cinq duels en même temps, coups, parades et chutes réglés à l'avance.
func _melee() -> void:
	_neuf(.40); var c := _clairiere(6, 22, 9.)
	for i in 5:
		var p := S(c.x + [-.2, 1.5, -1.8, .5, -2.9][i], c.z + [1.0, -.9, -1.0, -2.9, -3.0][i]); var r := _acteur("", ["lancier_3", "lancier_2"][i % 2], 0, ["epee_2", "ecu_2"], p + Vector3(-.82, 0, .1), p, [], "garde"); var b := _acteur("", ["lancier_2", "lancier_3"][i % 2], 1, ["epee_2", "ecu_3"], p + Vector3(.82, 0, -.1), p, [], "garde")
		var d := i * .19; var duo := [r, b] if i % 2 == 0 else [b, r]
		for k in 4:
			var x: Acteur = duo[k % 2]; var y: Acteur = duo[1 - k % 2]; var fin: bool = k == 3 and i in [0, 2]
			_a_ajouter(t + .02 + d + k * .62, func(): x.jouer(["attaque1", "attaque2", "attaque3"][(k + i) % 3], .06, 1.25, true); y.jouer("garde", .1))
			_a_ajouter(t + .30 + d + k * .62, func(): _touche(x, y, fin))
	for i in 7: var a := _acteur("", "archer_2", i % 2, ["arc_2"], S(c.x + (-8.5 if i % 2 == 0 else 8.5), c.z - 5. + i * 1.1), c, [], "repos"); a.jouer("tir", 0., 1.)
	pl.plan([S(c.x - 2.2, c.z + 5.6, 1.15), c + Vector3(-.2, 1.05, 0), 46.], [S(c.x + 1.6, c.z + 4.5, 1.2), c + Vector3(0, 1.05, 0), 46.], 3.1); pl.tremble = .5
func _touche(x: Acteur, y: Acteur, fin: bool) -> void:
	var p := x.position.lerp(y.position, .62) + Vector3(0, 1.25, 0); pl.tremble = maxf(pl.tremble, .35)
	if fin: y.jouer("mort", .05, 1., true); y.flash(); pl.partie.effets.impact(p, Vector3.UP * .5); Sons.ui("choc_chair", -8.)
	else: pl.partie.effets.etincelles(p, Vector3.UP, 14); Sons.ui("choc_metal", -11.)
func _fin_melee() -> void: for b in pl.partie.batiments.values(): if is_instance_valid(b.noeud): b.noeud.visible = false
## --- Le vieux cercle ---
var K := Vector3.ZERO
func _cercle() -> void:
	_fin_melee(); _neuf(.585); K = pl.carte.cercles_anciens[0]; var M := K + Vector3(0, 0, 3.4)
	var r := _acteur("rouge", "heros", 0, ["epee_roi_2"], M + Vector3(-4.6, 0, .1), M, ["garde", "acier"]); r.aller(M + Vector3(-1.35, 0, 0), 1.35); var b := _acteur("bleu", "heros", 1, ["epee_roi_2"], M + Vector3(4.6, 0, -.1), M, ["garde", "acier"]); b.aller(M + Vector3(1.35, 0, 0), 1.35); r.prendre("epee_basse", 1e4); b.prendre("epee_basse", 1e4); r.regard = M + Vector3(1.35, 1.66, 0); b.regard = M + Vector3(-1.35, 1.66, 0)
	for e in 2:
		var s := -1. if e == 0 else 1.; var et := pl.objet("etendard_2", S(M.x + s * 9.6, M.z - 1.8), 0. if e == 0 else PI, e); et.scale = Vector3.ONE * .9
		for i in 9: var q := S(M.x + s * (7.2 + (i / 3) * 1.3), M.z - 2.4 + (i % 3) * 1.7 + (i / 3) * .3); A["s%d%d" % [e, i]] = _acteur("", ["lancier_2", "lancier_3"][i % 2], e, ["lance_2", "ecu_2"] if i % 2 == 0 else ["epee_2", "ecu_3"], q, M)
	pl.plan([M + Vector3(0, 3.0, 13.5), M + Vector3(0, 1.7, -1.), 44.], [M + Vector3(0, 1.75, 9.4), M + Vector3(0, 1.55, 0), 40.], 3.4)
func _droit() -> void: var M := K + Vector3(0, 0, 3.4); for x in [["rouge", -1.35], ["bleu", 1.35]]: var a: Acteur = A[x[0]]; a.but = Vector3.INF; a.position = M + Vector3(x[1], 0, 0); a.position.y = pl.carte.hauteur(a.position.x, a.position.z); a.jouer("repos"); pl.tourner(a, M)
func _rends() -> void: _droit(); var M := K + Vector3(0, 0, 3.4); pl.plan([M + Vector3(2.05, 1.78, .95), M + Vector3(-1.35, 1.55, 0), 32.], [M + Vector3(1.95, 1.76, .9), M + Vector3(-1.35, 1.56, 0), 29.], 2.8)
func _jamais() -> void: var M := K + Vector3(0, 0, 3.4); pl.plan([M + Vector3(-2.05, 1.78, .95), M + Vector3(1.35, 1.55, 0), 32.], [M + Vector3(-1.95, 1.76, .9), M + Vector3(1.35, 1.56, 0), 29.], 3.)
func _pere() -> void: var M := K + Vector3(0, 0, 3.4); pl.plan([M + Vector3(.75, 1.62, .85), M + Vector3(-1.35, 1.6, 0), 28.], [M + Vector3(.6, 1.62, .8), M + Vector3(-1.35, 1.6, 0), 24.], 3.)
func _vrai() -> void: var M := K + Vector3(0, 0, 3.4); pl.plan([M + Vector3(-.75, 1.62, .85), M + Vector3(1.35, 1.6, 0), 28.], [M + Vector3(-.55, 1.62, .75), M + Vector3(1.35, 1.6, 0), 22.], 2.8)
func _tireur() -> void:
	var P := S(K.x + 7.5, K.z - 9.); var a := _acteur("tireur", "espion_2", 3, ["arc_2"], P, K + Vector3(0, 0, 3.4)); a.prendre("vise", 1e4); pl.tenu(a, "relique", Vector3(0, -.36, .22), Vector3.ZERO, "bassin", .5)
	var d := (K + Vector3(0, 0, 3.4) - P).normalized(); var w := d.cross(Vector3.UP); pl.plan([P - d * 1.9 - w * .75 + Vector3(0, 1.75, 0), P + d * 4. + Vector3(0, 1.25, 0), 40.], [P - d * 1.6 - w * .62 + Vector3(0, 1.72, 0), P + d * 5. + Vector3(0, 1.2, 0), 33.], 2.); _a_ajouter(82.25, func(): Sons.ui("arc", 0., .9); a.prendre("", 9.))
func _fleche() -> void:
	var M := K + Vector3(0, 0, 3.4); var f := Node3D.new(); pl.add_child(f); pl.accessoires.append(f)
	for x in [[.012, .8, Color(.5, .38, .24), .4], [.034, .16, Color(.85, .8, .72), .74]]: var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = x[0]; c.bottom_radius = x[0]; c.height = x[1]; c.radial_segments = 5; c.material = Materiaux.uni(x[2]); m.mesh = c; m.position.y = x[3]; f.add_child(m)
	f.scale = Vector3.ONE * 1.35; f.position = M + Vector3(.05, -.12, .35); f.rotation = Vector3(-.42, 0, -.3); pl.partie.effets.poussiere(f.position + Vector3(0, .15, 0), 10, .5); pl.partie.effets.eclats(f.position + Vector3(0, .2, 0), Color(.35, .28, .2), 10); Sons.ui("fleche", 2.); pl.tremble = 1.
	var w := f.create_tween(); w.tween_method(func(k: float): f.rotation.z = -.3 + sin(k * 34.) * .09 * (1. - k), 0., 1., .8); pl.plan([M + Vector3(.55, .72, 2.0), M + Vector3(.0, .5, .3), 42.], [M + Vector3(.35, .75, 3.7), M + Vector3(0, 1.35, 0), 42.], 1.6)
	_a_ajouter(83.1, func(): for k in ["rouge", "bleu"]: A[k].regard = K + Vector3(6, 2, -8)); _a_ajouter(83.6, func(): for k in ["rouge", "bleu"]: A[k].regard = M + Vector3(1.35 if k == "rouge" else -1.35, 1.7, 0); A[k].prendre("frappe_haut", 6.))
func _charge() -> void:
	var M := K + Vector3(0, 0, 3.4); for k in A: if k.begins_with("s"): var a: Acteur = A[k]; var s := -1. if k[1] == "0" else 1.; a.aller(S(M.x - s * 3., a.position.z + randf_range(-.6, .6)), randf_range(4.6, 5.8)); a.montrer("lance", true)
	pl.tremble = .7; Sons.ui("alerte", -8.); pl.plan([M + Vector3(1.6, .75, 7.6), M + Vector3(-3.4, 1.2, 0), 50.], [M + Vector3(-.6, .8, 6.6), M + Vector3(1.2, 1.2, 0), 48.], 2.1); for i in 9: _a_ajouter(85.1 + i * .2, func(): Sons.ui("pas", -7., .8))
func _temoin() -> void:
	var a: Acteur = A.tireur; a.montrer("arc", false); a.prendre("porte", 1e4); pl.tenu(a, "relique", Vector3(0, .08, .14), Vector3.ZERO, "avant_g", .85); var P := a.position; var d := (K + Vector3(0, 0, 3.4) - P).normalized(); var w := d.cross(Vector3.UP)
	pl.plan([P - d * 2.7 + w * .9 + Vector3(0, 1.9, 0), P + d * 5. - w * .4 + Vector3(0, 1.0, 0), 42.], [P - d * 3.1 + w * 1. + Vector3(0, 1.95, 0), P + d * 5. - w * .4 + Vector3(0, 1.1, 0), 42.], 1.9)
	for i in 6: _a_ajouter(87.1 + i * .27, func(): Sons.ui(["choc_metal", "epee", "choc_chair"][i % 3], -13., .9))
func _choc() -> void:
	var M := K + Vector3(0, 0, 3.4); for k in ["rouge", "bleu"]: var a: Acteur = A[k]; var s := -1. if k == "rouge" else 1.; a.position = M + Vector3(s * .82, 0, 0); a.position.y = pl.carte.hauteur(a.position.x, a.position.z); a.prendre("", 30.); a.jouer("attaque1", .05, .62, true); pl.tourner(a, M)
	pl.plan([M + Vector3(.1, 1.25, 2.9), M + Vector3(0, 1.5, 0), 36.], [M + Vector3(0, 1.3, 2.2), M + Vector3(0, 1.55, 0), 32.], 1.); _a_ajouter(89.55, func(): pl.partie.effets.etincelles(M + Vector3(0, 1.55, .1), Vector3.UP, 40); Sons.ui("choc_metal", 3., .75); Sons.ui("parade", 1., .7); pl.tremble = 1.)
