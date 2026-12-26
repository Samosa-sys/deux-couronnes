class_name Plateau extends Node3D
## Le plateau de tournage : la vraie vallée du jeu, vidée de ses joueurs, où l'on place des acteurs, une caméra et une heure.
var partie: Partie; var carte: Carte; var cam := Camera3D.new(); var acteurs := []; var accessoires := []; var _mvt := {}; var tremble := .0; var _t := 0.
func ouvrir(graine := 7) -> void:
	Donnees.reglages.merge({"mode": "bot", "graine": graine, "didacticiel": false}, true); partie = load("res://scenes/partie.tscn").instantiate(); partie.get_node("HUD").free(); add_child(partie); carte = partie.carte
	partie.lancee = false; partie.bot.set_physics_process(false); partie.cam.set_process(false); partie.cam.current = false; partie.quetes.actif = false; partie._t_car = 1e9
	for h in partie.heros: h.visible = false; h.set_process(false); h.position = Vector3(0, -80, 0)
	vider_unites(); add_child(cam); cam.current = true; cam.far = 520.; cam.near = .06; cam.fov = 45.
func vider_unites() -> void: for id in partie.unites.keys(): partie.unites[id].queue_free(); partie.unites.erase(id)
func heure(x: float) -> void: partie.ciel.heure = x; partie.ciel.appliquer()
func sol(x: float, z: float, y := 0.) -> Vector3: return Vector3(x, carte.hauteur(x, z) + y, z)
## Un acteur à sa place, tourné vers un point.
func acteur(modele: String, eq: int, armes: Array, p: Vector3, vers: Vector3, options := []) -> Acteur:
	var a := Acteur.new(); add_child(a); a.preparer(modele, eq, armes); a.options(options); a.position = p; tourner(a, vers); acteurs.append(a); return a
func tourner(a: Node3D, vers: Vector3) -> void: a.rotation.y = atan2(-(vers.x - a.position.x), -(vers.z - a.position.z))
func objet(modele: String, p: Vector3, ang := 0., eq := -1, ech := 1.) -> Node3D: var n := Materiaux.modele(modele, eq); add_child(n); n.position = p; n.rotation.y = ang; n.scale = Vector3.ONE * ech; accessoires.append(n); return n
func ranger() -> void:
	for a in acteurs + accessoires: if is_instance_valid(a): a.queue_free()
	acteurs = []; accessoires = []; _mvt = {}
## Une lumière posée sur le décor : torche, feu, contre-jour.
func lampe(p: Vector3, col: Color, f: float, r := 9., ombre := false) -> OmniLight3D: var o := OmniLight3D.new(); o.light_color = col; o.light_energy = f; o.omni_range = r; o.shadow_enabled = ombre; add_child(o); o.position = p; accessoires.append(o); return o
## Un objet tenu : os « arme_d », « arme_g », « avant_g »…
func tenu(a: Acteur, m: String, dec := Vector3.ZERO, rot := Vector3.ZERO, os := "arme_d", ech := 1.) -> Node3D: var b := BoneAttachment3D.new(); b.bone_name = os; a.sk.add_child(b); var n := Materiaux.modele(m, a.camp); b.add_child(n); n.position = dec; n.rotation = rot; n.scale = Vector3.ONE * ech; return n
## Mouvement de caméra : de [position, cible, ouverture] à [position, cible, ouverture], en douceur.
func plan(de: Array, a: Array, duree: float, doux := true) -> void: _mvt = {"de": de, "a": a, "d": duree, "t": 0., "doux": doux}; _cadrer(0.)
func _cadrer(k: float) -> void:
	var p: Vector3 = _mvt.de[0].lerp(_mvt.a[0], k); var c: Vector3 = _mvt.de[1].lerp(_mvt.a[1], k); var v := Vector3(sin(_t * .9) + sin(_t * 2.1) * .4, sin(_t * 1.3 + 1.) + sin(_t * 2.7) * .4, 0) * (.004 + tremble * .05) * p.distance_to(c)
	cam.look_at_from_position(p, c + v, Vector3.UP); cam.fov = lerpf(_mvt.de[2], _mvt.a[2], k)
func _process(d: float) -> void:
	_t += d; tremble = maxf(0., tremble - d * .9)
	if _mvt.is_empty(): return
	_mvt.t += d; var k := clampf(_mvt.t / _mvt.d, 0., 1.); _cadrer(k * k * (3. - 2. * k) if _mvt.doux else k)
