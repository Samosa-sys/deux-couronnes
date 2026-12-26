class_name Acteur extends Personnage
## Un personnage qui joue la comédie : aux gestes du jeu s'ajoutent des poses, un regard et de petits mouvements quand il parle.
## Les poses sont en degrés autour des axes du personnage, comme dans blender/scripts/personnages.py :
## x+ lève un membre vers l'avant, y+ penche à droite, z+ tourne à gauche. « bas » descend le bassin, en mètres.
const POSES := {
	"": {},
	"genou": {"bas": -.47, "cuisse_g": [92, 0, 8], "mollet_g": [-92, 0, 0], "pied_g": [0, 0, 0], "cuisse_d": [-2, 0, -6], "mollet_d": [-86, 0, 0], "pied_d": [-52, 0, 0], "torse": [-12, 0, 0], "tete": [-26, 0, 0], "bras_g": [34, 6, 0], "avant_g": [46, 0, -10]},
	"offre": {"bras_d": [62, -4, 12], "avant_d": [58, 0, 14], "main_d": [0, 0, 0], "bras_g": [62, 4, -12], "avant_g": [58, 0, -14], "poitrine": [4, 0, 0], "tete": [6, 0, 0]},
	"leve": {"bras_d": [132, -8, 6], "avant_d": [30, 0, 6], "main_d": [0, 0, 0], "bras_g": [132, 8, -6], "avant_g": [30, 0, -6], "torse": [5, 0, 0], "poitrine": [8, 0, 0], "tete": [16, 0, 0]},
	"porte": {"bras_d": [26, -6, 14], "avant_d": [78, 0, 20], "main_d": [0, 0, 0], "bras_g": [26, 6, -14], "avant_g": [78, 0, -20], "torse": [-8, 0, 0], "tete": [4, 0, 0]},
	"pointe": {"bras_d": [84, -4, 0], "avant_d": [6, 0, 0], "main_d": [-4, 0, 0], "torse": [-6, 0, 10], "poitrine": [-4, 0, 8], "tete": [2, 0, -14], "bras_g": [-8, 14, 0], "avant_g": [40, 0, -10], "cuisse_g": [16, 0, 0], "cuisse_d": [-14, 0, 0], "mollet_d": [-6, 0, 0]},
	"gisant": {"bras_d": [22, 6, 0], "avant_d": [92, 0, 62], "main_d": [0, 0, 0], "bras_g": [22, -6, 0], "avant_g": [92, 0, -62], "cuisse_d": [0, 0, 0], "cuisse_g": [0, 0, 0], "mollet_d": [0, 0, 0], "mollet_g": [0, 0, 0], "pied_d": [-10, 0, 0], "pied_g": [-10, 0, 0], "tete": [-10, 0, 0], "torse": [0, 0, 0], "poitrine": [0, 0, 0]},
	"croise": {"bras_d": [26, 8, 10], "avant_d": [84, 0, 58], "main_d": [0, 0, 0], "bras_g": [20, -8, -10], "avant_g": [88, 0, -58], "torse": [2, 0, 0]},
	"couronne": {"bras_d": [118, -34, 20], "avant_d": [92, 0, 24], "main_d": [0, 0, 0], "bras_g": [118, 34, -20], "avant_g": [92, 0, -24], "poitrine": [8, 0, 0], "tete": [4, 0, 0]},
	"baisse": {"tete": [-30, 0, 0], "torse": [-8, 0, 0], "poitrine": [-6, 0, 0], "bras_d": [2, -6, 0], "avant_d": [14, 0, 0], "bras_g": [2, 6, 0], "avant_g": [14, 0, 0]},
	"tend": {"bras_d": [66, -4, 0], "avant_d": [22, 0, 0], "main_d": [18, 0, 0], "torse": [-4, 0, 4], "poitrine": [-4, 0, 4], "tete": [2, 0, -6]},
	"epee_basse": {"bras_d": [14, -16, 0], "avant_d": [8, 0, 0], "main_d": [-18, 0, 0]},
	"vise": {"bassin": [0, 0, -62], "poitrine": [0, 0, -14], "tete": [0, 0, 74], "bras_g": [88, 0, 62], "avant_g": [4, 0, 0], "bras_d": [84, 0, -12], "avant_d": [130, 0, 20], "cuisse_d": [-8, -8, 0], "cuisse_g": [12, 10, 0]},
	"frappe_haut": {"bras_d": [150, -14, 0], "avant_d": [56, 0, 0], "main_d": [10, 0, 0], "bras_g": [44, 6, -16], "avant_g": [40, 0, 0], "torse": [-4, 0, -6], "poitrine": [4, 0, -8], "tete": [-22, 0, 6]},
	"frappe_bas": {"bras_d": [54, -4, 6], "avant_d": [34, 0, 0], "main_d": [-8, 0, 0], "bras_g": [44, 6, -16], "avant_g": [40, 0, 0], "torse": [-18, 0, 4], "poitrine": [-12, 0, 4], "tete": [-6, 0, 0]}}
var pose := ""; var vivacite := 5.; var regard := Vector3.INF; var parle := 0.; var vitesse_ := 1.; var _os := {}; var _cour := {}; var _bas := 0.; var _tete := Vector2.ZERO; var _p := 0.; var _t := randf() * 9.; var corps_: Node3D; var but := Vector3.INF; var allure := 0.

func preparer(modele: String, eq: int, armes := []) -> void:
	super(modele, eq, armes); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for b in sk.get_bone_count(): _os[sk.get_bone_name(b)] = [b, sk.get_bone_global_rest(b).basis.get_rotation_quaternion(), sk.get_bone_rest(b).basis.get_rotation_quaternion()]
	corps_ = get_child(0)
static func _q(v: Array) -> Quaternion: return Quaternion(Vector3.UP, deg_to_rad(v[2])) * Quaternion(Vector3.FORWARD, deg_to_rad(v[1])) * Quaternion(Vector3.RIGHT, deg_to_rad(v[0]))
## Prend une pose ; v = vivacité du geste (très grand : tout de suite).
func prendre(n: String, v := 5.) -> void: pose = n; vivacite = v
## Marche jusqu'à un point et s'arrête.
func aller(p: Vector3, v := 1.5) -> void: but = p; allure = v; jouer("marche" if v < 3.6 else "course", .2, v / (1.55 if v < 3.6 else 5.4))
func figer() -> void: vivacite = 1e4; _avancer(.0001)
func _process(d: float) -> void: _avancer(d); super(d)
func _avancer(d: float) -> void:
	_t += d; ap.advance(d); var a := 1. - exp(-d * vivacite)
	if but != Vector3.INF:
		var v := (but - position) * Vector3(1, 0, 1)
		if v.length() < .12: but = Vector3.INF; jouer("repos", .25)
		else: position += v.normalized() * minf(v.length(), allure * d); rotation.y = lerp_angle(rotation.y, atan2(-v.x, -v.z), 1. - exp(-d * 7.))
	var P: Dictionary = POSES[pose]; _bas = lerpf(_bas, P.get("bas", 0.), a); _p = lerpf(_p, parle, 1. - exp(-d * 6.))
	for b in P: if b != "bas" and not _cour.has(b): _cour[b] = [_q(P[b]), 0.]
	for b in _cour:
		var c: Array = _cour[b]
		if P.has(b): c[0] = c[0].slerp(_q(P[b]), a if c[1] > .02 else 1.)
		c[1] = lerpf(c[1], 1. if P.has(b) else 0., a); var o: Array = _os[b]; var B: Quaternion = o[1]
		sk.set_bone_pose_rotation(o[0], sk.get_bone_pose_rotation(o[0]).slerp(o[2] * (B.inverse() * c[0] * B), c[1]))
	corps_.position.y = _bas
	var v2 := Vector2.ZERO      # tête tournée vers ce qu'il regarde, sans se tordre le cou
	if regard != Vector3.INF: var l := to_local(regard) - Vector3(0, 1.66, 0); v2 = Vector2(clampf(atan2(-l.x, -l.z), -1.1, 1.1), clampf(atan2(l.y, Vector2(l.x, l.z).length()), -.5, .5))
	_tete = _tete.lerp(v2, 1. - exp(-d * 4.)); var n := _p * (sin(_t * 5.1) * .5 + sin(_t * 8.3 + 1.) * .3 + sin(_t * 2.3) * .5)
	_plus("tete", Quaternion(Vector3.UP, _tete.x * .75 + n * .05) * Quaternion(Vector3.RIGHT, _tete.y * .8 + n * .085)); _plus("poitrine", Quaternion(Vector3.UP, _tete.x * .22) * Quaternion(Vector3.RIGHT, n * .02))
	if _p > .01: var m := _p * (sin(_t * 2.9) * .6 + sin(_t * 4.7 + 2.) * .4); _plus("bras_d", Quaternion(Vector3.RIGHT, _p * .12 + m * .08)); _plus("avant_d", Quaternion(Vector3.RIGHT, _p * .22 + m * .2))
func _plus(b: String, q: Quaternion) -> void: var o: Array = _os[b]; var B: Quaternion = o[1]; sk.set_bone_pose_rotation(o[0], sk.get_bone_pose_rotation(o[0]) * (B.inverse() * q * B))
