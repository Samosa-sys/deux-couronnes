class_name Heros extends Node3D
## Le souverain. Chaque joueur calcule son propre héros (réponse immédiate) ; l'hôte décide des dégâts.
const COUPS := {"attaque1": {"v": 1.22, "touche": .27, "suite": .36, "fin": .6, "elan": 5.2, "cout": 9.}, "attaque2": {"v": 1.22, "touche": .24, "suite": .34, "fin": .6, "elan": 5.2, "cout": 9.}, "attaque3": {"v": 1.12, "touche": .43, "suite": .72, "fin": .92, "elan": 6.4, "cout": 22.}}
var eq := 0; var partie; var carte: Carte; var perso := Personnage.new(); var pilote := false      # pilote : calculé sur cette machine
var lacet := 0.; var vit := Vector3.ZERO; var etat := "libre"; var t := 0.; var garde := false; var course := false; var invuln := false; var endurance := 100.; var _rep := 0.; var au_sol := true
var entree := {"dir": Vector2.ZERO, "courir": false, "sauter": false, "roulade": false, "attaque": false, "lourd": false, "garde": false, "agir": false, "vue": 0.}
var tampon := {}; var gel := 0.; var _touche := false; var dir_action := Vector3.FORWARD; var mine_id := -1; var entrave := 0.; var _pas := 0.; var _chute := 0.; var cible_pos := Vector3.ZERO; var cible_lacet := 0.; var trainee: MeshInstance3D; var _pts := []; var _incl := 0.; var t_garde := 0.; var duree_geste := 0.; var etiquette: Label3D
signal frappe_portee(force: float)
func preparer(e: int, p, c: Carte) -> void:
	eq = e; partie = p; carte = c; add_child(perso); habiller(); trainee = MeshInstance3D.new(); trainee.mesh = ImmediateMesh.new(); trainee.top_level = true; trainee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.vertex_color_use_as_albedo = true; trainee.material_override = m; add_child(trainee); renaitre()
## L'équipement du souverain suit les savoirs de la Forge.
var _tenue := ""; var _outil := "epee"
func habiller() -> void:
	var t: Dictionary = Tenues.de("heros", eq, partie); var cle := str(t)
	if cle == _tenue: return
	var neuf := _tenue != ""; _tenue = cle; var av := perso
	if neuf: perso = Personnage.new(); perso.rotation = av.rotation; add_child(perso)
	perso.preparer("heros", eq, t.armes); perso.options(t.options); outil(_outil)
	if neuf: perso.jouer(av.actuel, 0., av.ap.speed_scale); perso.ap.seek(av.ap.current_animation_position if av.ap.is_playing() else 0.); av.queue_free(); partie.effets.eclat_niveau(position)
func depart() -> Vector3: var q: Vector2 = Carte.CHATEAUX[eq]; return carte.sol(Vector3(q.x + (10.5 if eq == 0 else -10.5), 0, q.y + (2.5 if eq == 0 else -2.5)))
func renaitre() -> void: position = depart(); lacet = -PI / 2. if eq == 0 else PI / 2.; cible_pos = position; cible_lacet = lacet; vit = Vector3.ZERO; etat = "libre"; endurance = 100.; entrave = 0.; outil("epee"); perso.jouer("repos", 0.); if perso.is_inside_tree(): perso.rotation.y = lacet
func avant() -> Vector3: return Vector3(-sin(lacet), 0, -cos(lacet))
func outil(n: String) -> void:
	_outil = n
	for o in ["epee", "pioche", "hache"]: perso.montrer(o, o == n)
	perso.montrer("bouclier", n == "epee")
func vivant() -> bool: return etat != "mort"
func geler(s: float) -> void: gel = maxf(gel, s); perso.ap.speed_scale = .04

func _process(d: float) -> void:
	if not partie: return
	if gel > 0.:
		gel -= d
		if gel <= 0.: perso.ap.speed_scale = COUPS[etat].v if COUPS.has(etat) else 1.
	elif pilote: _piloter(minf(d, .05))
	else: _distant(d)
	perso.rotation.y = lerp_angle(perso.rotation.y, lacet, 1. - exp(-d * 18.)); var vs := lacet - perso.rotation.y; _incl = lerpf(_incl, clampf(wrapf(vs, -PI, PI) * .5, -.2, .2) if course else 0., d * 7.); perso.rotation.z = _incl; _trace(d)

func _piloter(d: float) -> void:
	t += d; entrave = maxf(0., entrave - d); var dir := Vector3(entree.dir.x, 0, entree.dir.y).limit_length(1.)
	for a in ["attaque", "lourd", "roulade", "sauter"]:
		if entree[a]: tampon[a] = .22; entree[a] = false
		elif tampon.has(a): tampon[a] -= d; if tampon[a] <= 0.: tampon.erase(a)
	_rep -= d; if _rep <= 0. and not (course and dir.length() > .1): endurance = minf(100., endurance + d * (14. if garde else 30.) * (1.5 if partie.a_savoir(eq, "souffle") else 1.))
	invuln = etat == "roulade" and t > .04 and t < .46; var voulu := Vector3.ZERO; garde = false
	match etat:
		"libre":
			garde = entree.garde and au_sol; t_garde = t_garde + d if garde else 0.; course = entree.courir and dir.length() > .1 and not garde and endurance > 1. and entrave <= 0.; var v := (2.5 if garde else (7.1 if course else 4.5)) * (0. if entrave > 0. else 1.) * (.84 if partie.quetes.porte(eq) else 1.); voulu = dir * v
			if course: endurance -= d * 7.; _rep = .35
			if garde: lacet = lerp_angle(lacet, entree.vue, 1. - exp(-d * 16.))
			elif dir.length() > .1: lacet = lerp_angle(lacet, atan2(-dir.x, -dir.z), 1. - exp(-d * (11. if course else 15.)))
			if _prend("roulade") and au_sol and endurance > 16. and entrave <= 0.: _roulade(dir)
			elif _prend("lourd") and au_sol and endurance > 10.: _attaque("attaque3", dir)
			elif _prend("attaque") and au_sol and endurance > 4.: _attaque("attaque1", dir)
			elif _prend("sauter") and au_sol and entrave <= 0.: vit.y = 6.6; au_sol = false; perso.jouer("saut", .08); Sons.ici("roulade", position, -12., 1.3)
			elif entree.agir and au_sol: _agir()
			if etat == "libre" and au_sol: _marche_anim(v if dir.length() > .1 else 0.)
		"attaque1", "attaque2", "attaque3":
			var c: Dictionary = COUPS[etat]; var k := 1. - clampf(t / (c.touche + .08), 0., 1.); voulu = dir_action * c.elan * k * k * (1.6 if t > c.touche * .5 else .5)
			if not _touche and t >= c.touche: _touche = true; partie.demander("frapper", [["attaque1", "attaque2", "attaque3"].find(etat), position, lacet], eq)
			if t > c.suite:
				if _prend("roulade") and endurance > 16.: _roulade(dir)
				elif _prend("lourd") and etat != "attaque3" and endurance > 10.: _attaque("attaque3", dir)
				elif _prend("attaque") and endurance > 4.: _attaque({"attaque1": "attaque2", "attaque2": "attaque3", "attaque3": "attaque1"}[etat], dir)
				elif t > c.fin or (dir.length() > .1 and t > c.suite + .1): etat = "libre"
		"roulade":
			voulu = dir_action * lerpf(9.6, 4.2, clampf(t / .6, 0., 1.)); if t > .6: etat = "libre"
		"mine":
			var g: Dictionary = carte.gisements[mine_id]; lacet = lerp_angle(lacet, atan2(-(g.pos.x - position.x), -(g.pos.z - position.z)), d * 12.)
			if t > .5 and not _touche: _touche = true; partie.demander("miner", [mine_id], eq)
			if t > .733: t -= .733; _touche = false
			if not entree.agir or dir.length() > .1 or tampon.has("attaque") or tampon.has("roulade") or partie.fini: etat = "libre"; outil("epee")
		"fouille":
			var q: Vector3 = partie.quetes.vallee.get("pos", position + avant()); lacet = lerp_angle(lacet, atan2(-(q.x - position.x), -(q.z - position.z)), d * 12.)
			if t >= duree_geste: partie.demander("fouiller", [], eq); etat = "libre"
			elif not entree.agir or dir.length() > .1 or partie.quetes.geste(eq, position) <= 0.: etat = "libre"
		"touche":
			voulu = dir_action * 4.5 * maxf(0., 1. - t / .3); if t > .38: etat = "libre"
		"mort": pass
	var acc := 1. - exp(-d * (13. if etat == "libre" else 24.)); vit.x = lerpf(vit.x, voulu.x, acc); vit.z = lerpf(vit.z, voulu.z, acc); if etat == "mort": vit.x = 0.; vit.z = 0.
	var y0 := carte.hauteur(position.x, position.z); position += Vector3(vit.x, 0, vit.z) * d; position = carte.pousser(position, .45, eq); var y := carte.hauteur(position.x, position.z)
	if au_sol: position.y = y if y > y0 - .6 else lerpf(position.y, y, d * 18.)
	else:
		vit.y -= 19. * d; position.y += vit.y * d; _chute = vit.y
		if position.y <= y: position.y = y; au_sol = true; vit.y = 0.; partie.effets.poussiere(position, 6, .5); Sons.ici("pas", position, -2., .8); frappe_portee.emit(clampf(-_chute * .018, 0., .3)); perso.jouer("repos", .1)
	_pas_sons(d)
func _prend(a: String) -> bool:
	if tampon.has(a): tampon.erase(a); return true
	return false
func _marche_anim(v: float) -> void:
	var r := Vector2(vit.x, vit.z).length()
	if garde: perso.jouer("garde_marche" if r > .5 else "garde", .14, clampf(r / 2.2, .6, 1.3) if r > .5 else 1.)
	elif r > 5.6: perso.jouer("course", .16, r / 6.6)
	elif r > .6: perso.jouer("marche", .16, r / 2.5)
	else: perso.jouer("repos", .22)
func _pas_sons(d: float) -> void:
	var r := Vector2(vit.x, vit.z).length()
	if au_sol and r > 1. and etat == "libre":
		_pas += d * r; var l := 2.35 if r > 5.6 else 1.35
		if _pas > l: _pas = 0.; Sons.ici("pas", position, -13. + r * .9, 1., .15); if r > 5.6: partie.effets.poussiere(position, 3, .34)
func _attaque(n: String, dir: Vector3) -> void:
	etat = n; t = 0.; _touche = false; endurance = maxf(0., endurance - COUPS[n].cout); _rep = .75; outil("epee"); dir_action = dir.normalized() if dir.length() > .1 else Vector3(-sin(entree.vue), 0, -cos(entree.vue))
	var c = partie.cible_proche(self, dir_action, 4.6); if c != null: dir_action = (c - position) * Vector3(1, 0, 1); var l := dir_action.length(); dir_action = dir_action.normalized() * clampf((l - 1.5) / 1.6, 0., 1.); lacet = atan2(-(c.x - position.x), -(c.z - position.z))
	else: lacet = atan2(-dir_action.x, -dir_action.z); dir_action *= .8
	perso.jouer(n, .07, COUPS[n].v, true); _son_coup(n); _pts.clear()
func _son_coup(n: String) -> void: get_tree().create_timer(COUPS[n].touche * .55).timeout.connect(func(): Sons.ici("epee", position + Vector3.UP, 0. if n != "attaque3" else 3., .8 if n == "attaque3" else 1.))
func _roulade(dir: Vector3) -> void: etat = "roulade"; t = 0.; endurance -= 16.; _rep = .6; dir_action = dir.normalized() if dir.length() > .1 else avant(); lacet = atan2(-dir_action.x, -dir_action.z); outil("epee"); perso.jouer("roulade", .06, 1.2, true); Sons.ici("roulade", position, 0.); partie.effets.poussiere(position, 7, .5)
func _agir() -> void:
	duree_geste = partie.quetes.geste(eq, position)
	if duree_geste > 0.: etat = "fouille"; t = 0.; perso.jouer("discret", .15, .3, true); Sons.ici("panneau", position, -2.)
	else: _miner()
func _miner() -> void:
	var g: int = partie.gisement_proche(position); if g < 0: return
	mine_id = g; etat = "mine"; t = 0.; _touche = false; outil("hache" if carte.gisements[g].type == "bois" else "pioche"); perso.jouer("miner", .12, 1., true)
## Réaction aux coups, décidée par l'hôte et jouée partout.
func recevoir(src: Vector3, bloque: bool, lourd: bool) -> void:
	var d := (position - src) * Vector3(1, 0, 1); d = d.normalized() if d.length() > .01 else -avant()
	if bloque: vit += d * 3.5; perso.flash(Color(1, .9, .6, .4)); return
	perso.flash()
	# un coup déjà presque porté n'est pas annulé : deux coups simultanés s'échangent
	if COUPS.has(etat) and not lourd and absf(COUPS[etat].touche - t) < .1: return
	if pilote and etat != "mort" and (lourd or etat not in ["attaque3", "roulade"]): etat = "touche"; t = 0.; dir_action = d * (1.9 if lourd else 1.); outil("epee"); perso.jouer("touche", .05, 1., true)
func mourir() -> void: etat = "mort"; t = 0.; garde = false; course = false; perso.jouer("mort", .08, 1., true); Sons.ici("choc_metal", position, 2., .6)
## Héros de l'autre joueur : on rejoint en douceur ce qu'il envoie.
func etat_reseau(p: Vector3, l: float, a: String, v: float, f: int) -> void:
	cible_pos = p; lacet = l; garde = f & 1; invuln = f & 2; course = f & 4; if etat == "mort": return
	if a != perso.actuel or (f & 8): if COUPS.has(a): _son_coup(a); _pts.clear()
	etat = a if COUPS.has(a) else "libre"; outil({1: "epee", 2: "pioche", 3: "hache"}.get(f >> 4, "epee")); perso.jouer(a, .1, v, a != perso.actuel or (f & 8) > 0)
func _distant(d: float) -> void:
	var av := position; position = position.lerp(cible_pos, 1. - exp(-d * 16.)) if position.distance_to(cible_pos) < 8. else cible_pos; vit = (position - av) / maxf(d, .001); t += d; _pas_sons(d)
func drapeaux() -> int: return int(garde) | int(invuln) << 1 | int(course) << 2 | int(t < .05 and etat != "libre") << 3 | ((2 if perso.outils.pioche.visible else (3 if perso.outils.hache.visible else 1)) << 4)
## Traînée de la lame : un ruban fin, arrondi entre deux images pour rester lisse même à 30 images par seconde.
func _trace(_d: float) -> void:
	var im: ImmediateMesh = trainee.mesh; im.clear_surfaces(); var actif: bool = COUPS.has(etat) and t > COUPS[etat].touche * .5 and t < COUPS[etat].touche + .1
	if actif:
		var e: Node3D = perso.outils.epee; var c := position + Vector3(0, 1.2, 0); var p := [e.global_transform * Vector3(0, .62, 0) - c, e.global_transform * Vector3(0, 1.06, 0) - c]
		if not _pts.is_empty():
			var a: Array = _pts.back()
			for k in [.25, .5, .75]: _pts.append([_arc(a[0], p[0], k), _arc(a[1], p[1], k)])
		_pts.append(p)
		while _pts.size() > 22: _pts.pop_front()
	else:
		for k in 5: if not _pts.is_empty(): _pts.pop_front()
	if _pts.size() < 3: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := _pts.size(); var o := position + Vector3(0, 1.2, 0)
	for i in n:
		var a := pow(float(i) / n, 2.2) * .3; var bas: Vector3 = _pts[i][0].lerp(_pts[i][1], .75 * (1. - float(i) / n))
		im.surface_set_color(Color(.6, .72, .9, 0.)); im.surface_add_vertex(bas + o); im.surface_set_color(Color(.9, .95, 1., a)); im.surface_add_vertex(_pts[i][1] + o)
	im.surface_end()
func _arc(a: Vector3, b: Vector3, k: float) -> Vector3: return a.normalized().slerp(b.normalized(), k) * lerpf(a.length(), b.length(), k) if a.normalized().dot(b.normalized()) > -.95 else a.lerp(b, k)
