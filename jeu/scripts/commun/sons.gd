extends Node
## Sons positionnés, variés en hauteur pour ne jamais se répéter, et musique qui suit l'intensité.
const VARIANTES := {"epee": 3, "choc_metal": 3, "choc_chair": 3, "pioche": 3, "hache": 3, "pas": 4}
var cache := {}; var pool: Array[AudioStreamPlayer3D] = []; var i := 0; var calme := AudioStreamPlayer.new(); var combat := AudioStreamPlayer.new(); var ambiances := {}; var tension := 0.; var actif := false; var muet := false      # muet : la cinématique joue sa propre musique
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in 28: var p := AudioStreamPlayer3D.new(); p.unit_size = 7.; p.max_distance = 75.; p.attenuation_filter_cutoff_hz = 9000.; add_child(p); pool.append(p)
	for d in [[calme, "calme"], [combat, "combat"]]: d[0].stream = _boucle("res://assets/musique/%s.ogg" % d[1]); d[0].volume_db = -60.; add_child(d[0]); d[0].play()
	for a in ["vent", "grillons"]: var p := AudioStreamPlayer.new(); p.stream = _boucle("res://assets/sons/%s.ogg" % a); p.volume_db = -60.; add_child(p); p.play(); ambiances[a] = p
func _boucle(c: String) -> AudioStream: var s: AudioStreamOggVorbis = load(c); s.loop = true; return s
func flux(n: String) -> AudioStream:
	var f := n + ("_%d" % (randi() % VARIANTES[n] + 1) if VARIANTES.has(n) else "")
	if not cache.has(f): cache[f] = load("res://assets/sons/%s.wav" % f)
	return cache[f]
func ici(n: String, p: Vector3, db := 0., haut := 1., var_ := .08) -> void:
	i = (i + 1) % pool.size(); var a := pool[i]; a.stream = flux(n); a.global_position = p; a.volume_db = db; a.pitch_scale = maxf(.2, haut + randf_range(-var_, var_)); a.play()
func ui(n: String, db := -6., haut := 1.) -> void:
	var a := AudioStreamPlayer.new(); a.stream = flux(n); a.volume_db = db; a.pitch_scale = haut; add_child(a); a.play(); a.finished.connect(a.queue_free)
func menu() -> void: actif = false; tension = 0.
func _process(d: float) -> void:
	tension = maxf(0., tension - d * .12); var c := clampf(tension, 0., 1.)
	var m := 0. if muet else 1.; calme.volume_db = lerpf(calme.volume_db, linear_to_db(.32 * (1. - c) * m + .0001), d * (5. if muet else 1.5)); combat.volume_db = lerpf(combat.volume_db, linear_to_db(.36 * c * m + .0001), d * 2.5)
func ambiance(nuit: float) -> void: ambiances["vent"].volume_db = lerpf(-19., -23., nuit); ambiances["grillons"].volume_db = lerpf(-60., -26., nuit)
