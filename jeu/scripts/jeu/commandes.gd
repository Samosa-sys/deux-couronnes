class_name Commandes extends Node
## Clavier et souris du joueur local, et aperçu de construction.
var partie; var hud; var pose := ""; var fantome: Node3D; var angle := 0.; var tourne := 0.; var raison := ""; var pos := Vector3.ZERO; var _ok := StandardMaterial3D.new(); var _non := StandardMaterial3D.new()
func _ready() -> void:
	for p in [[_ok, Color(.45, 1., .55, .42)], [_non, Color(1., .3, .2, .42)]]: p[0].shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; p[0].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; p[0].albedo_color = p[1]
func choisir(t: String) -> void:
	if fantome: fantome.queue_free(); fantome = null
	pose = "" if pose == t else t; tourne = 0.
	if pose != "": fantome = Materiaux.modele(Tenues.batiment(pose, partie.moi, partie), partie.moi); partie.add_child(fantome); Sons.ui("clic", -8.)
	hud.maj_barre()
func _peindre(m: Material) -> void:
	for n in fantome.find_children("*", "MeshInstance3D", true, false): n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _unhandled_input(e: InputEvent) -> void:
	if not partie or not partie.lancee or partie.fini: return
	for o in [["panneau", "chateau"], ["domaine", "domaine"], ["savoirs", "arbre"], ["quetes", "journal"]]:
		if e.is_action_pressed(o[0]): hud.basculer_panneau(o[1]); get_viewport().set_input_as_handled(); return
	if e.is_action_pressed("ui_cancel"):
		if pose != "": choisir("")
		elif hud.panneau.visible: hud.basculer_panneau(hud.panneau.onglet)
		else: hud.basculer_pause()
		get_viewport().set_input_as_handled(); return
	if hud.occupe(): return
	for i in 4:
		if e.is_action_pressed("pose%d" % (i + 1)): choisir(Donnees.POSES.keys()[i])
	if pose != "" and e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: tourne += PI / 12.
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: tourne -= PI / 12.
		elif e.button_index == MOUSE_BUTTON_RIGHT: choisir("")
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if raison == "":
				partie.demander("poser", [pose, pos, angle])
				if pose != "palissade" and pose != "piege": choisir("")
			else: hud.message(raison, "refus")
		return
	for o in ["suivre", "tenir", "assaut"]:
		if e.is_action_pressed(o): partie.demander("ordre", [o])
	if e.is_action_pressed("trebuchet"):
		if partie.a_savoir(partie.moi, "trebuchet"): partie.demander("trebuchet", [partie.cam.vise_sol(150.)])
		else: hud.message("Il faut d'abord le savoir : Trébuchet", "refus")
	if e.is_action_pressed("aide"): hud.basculer_aide()
func _process(_d: float) -> void:
	if not partie or partie.heros.size() < 2: return
	var h: Heros = partie.heros[partie.moi]; var e := h.entree; var actif: bool = partie.lancee and not partie.fini and not hud.occupe() and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Donnees.has_meta("sans_souris")); var cam: CameraJeu = partie.cam
	if not actif: e.merge({"dir": Vector2.ZERO, "courir": false, "sauter": false, "roulade": false, "attaque": false, "lourd": false, "garde": false, "agir": false}, true)
	else:
		var v := Input.get_vector("gauche", "droite", "avancer", "reculer"); var w := Vector3(v.x, 0, v.y).rotated(Vector3.UP, cam.lacet); e.dir = Vector2(w.x, w.z); e.vue = cam.lacet; e.courir = Input.is_action_pressed("courir"); e.agir = Input.is_action_pressed("agir")
		e.sauter = Input.is_action_just_pressed("sauter"); e.roulade = Input.is_action_just_pressed("roulade")
		e.attaque = pose == "" and Input.is_action_just_pressed("attaque"); e.garde = pose == "" and Input.is_action_pressed("garde"); e.lourd = pose == "" and Input.is_action_just_pressed("lourd")
	if fantome:
		pos = cam.vise_sol(16.); var d := (pos - h.position) * Vector3(1, 0, 1)
		if d.length() < 2.2: pos = partie.carte.sol(h.position + d.normalized() * 2.2)
		angle = cam.lacet + tourne
		if pose == "palissade": _aimanter()
		fantome.position = pos; fantome.rotation.y = angle; raison = partie.peut_poser(partie.moi, pose, pos)
		if raison == "" and not Donnees.peut_payer(partie.etat[partie.moi].res, Donnees.POSES[pose].cout): raison = "Il te manque des ressources"
		_peindre(_ok if raison == "" else _non)
		if not h.vivant(): choisir("")
func _aimanter() -> void:
	for b in partie.batiments.values():
		if b.type != "palissade" or b.pos.distance_to(pos) > 5.: continue
		var u := Vector3(cos(b.ang), 0, -sin(b.ang)); var s := 1. if (pos - b.pos).dot(u) > 0. else -1.; var bout: Vector3 = b.pos + u * 2. * s
		if bout.distance_to(pos) < 3.2: var w := Vector3(cos(angle), 0, -sin(angle)); var s2 := 1. if w.dot(u * s) >= 0. else -1.; pos = partie.carte.sol(bout + w * 2. * s2); return
