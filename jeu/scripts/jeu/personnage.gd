class_name Personnage extends Node3D
## Corps animé : modèle Blender, armes attachées aux mains, éclat blanc quand il est touché.
const BOUCLES := ["repos", "marche", "course", "discret", "garde", "garde_marche", "miner", "victoire"]
static var _flash: StandardMaterial3D
var ap: AnimationPlayer; var sk: Skeleton3D; var corps: MeshInstance3D; var outils := {}; var actuel := ""; var _fl := 0.; var ecu: Node3D; var pieces := []; var camp := -1; var poignet: BoneAttachment3D; var _ang := .9
func preparer(modele: String, eq: int, armes := []) -> void:
	camp = eq; var s: Node3D = load("res://assets/modeles/%s.glb" % modele).instantiate(); add_child(s); Materiaux.habiller(s, eq); ap = s.find_children("*", "AnimationPlayer", true, false)[0]; sk = s.find_children("*", "Skeleton3D", true, false)[0]; pieces = s.find_children("*", "MeshInstance3D", true, false)
	for m in pieces: if not m.name.begins_with("opt_"): corps = m; break
	options([])
	for a in ap.get_animation_list(): ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in BOUCLES else Animation.LOOP_NONE
	for a in armes: _armer(a)
	ap.playback_default_blend_time = .12; jouer("repos"); ap.seek(randf() * 2.)
func _armer(a: String) -> void:
	var b := BoneAttachment3D.new(); var genre := a.get_slice("_", 0); b.bone_name = "arme_g" if genre in ["bouclier", "arc", "rondache", "ecu"] else "arme_d"; sk.add_child(b); var n: Node3D
	n = Materiaux.modele(a, camp)
	if genre in ["bouclier", "rondache", "ecu"]: ecu = Node3D.new(); add_child(ecu); ecu.add_child(n); n.rotation.y = PI; n.position = Vector3(0, 0, -.09); poignet = b; outils["bouclier"] = ecu; return
	b.add_child(n); outils[genre] = b
## Pièces d'équipement en plus, portées selon les savoirs acquis : « opt_cottes », « opt_garde »…
func options(l: Array) -> void: for m in pieces: if m.name.begins_with("opt_"): m.visible = m.name.trim_prefix("opt_").get_slice("_", 0) in l
func montrer(a: String, o: bool) -> void: if outils.has(a): outils[a].visible = o
func jouer(a: String, fondu := .12, v := 1., force := false) -> void:
	if a == actuel and not force: ap.speed_scale = v; return
	actuel = a; ap.speed_scale = v; if force: ap.stop(true)
	ap.play(a, fondu)
func flash(c := Color(1, .93, .85, .26)) -> void:
	if not _flash: _flash = StandardMaterial3D.new(); _flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _flash.albedo_color = c
	corps.material_overlay = _flash; _fl = .06
## Le bouclier suit la main, mais reste droit et tourné vers l'extérieur : face à l'ennemi en garde.
func _bouclier(d: float) -> void:
	var g := poignet.global_transform; var l := global_transform.affine_inverse() * g; ecu.position = l.origin
	if actuel in ["mort", "roulade"]: ecu.basis = ecu.basis.orthonormalized().slerp(l.basis.orthonormalized(), minf(1., d * 12.)); return
	var garde := actuel in ["garde", "garde_marche"]; _ang = lerpf(_ang, -.05 if garde else (1.25 if actuel.begins_with("attaque") else .85), minf(1., d * 14.)); var b := Basis.from_euler(Vector3(-.06 if garde else .1, _ang, 0. if garde else -.12)); ecu.basis = ecu.basis.orthonormalized().slerp(b, minf(1., d * 16.))
func _process(d: float) -> void:
	if ecu: _bouclier(d)
	if _fl > 0.: _fl -= d; if _fl <= 0.: corps.material_overlay = null
