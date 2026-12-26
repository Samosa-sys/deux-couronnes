class_name CameraJeu extends Camera3D
## Caméra d'épaule : lissée, évite les murs, secoue selon l'impact et s'élargit en course.
var cible: Heros; var carte: Carte; var lacet := 0.; var tangage := -.22; var trauma := 0.; var dist := 4.3; var foc := Vector3.ZERO; var recul := 0.; var _t := 0.
func suivre(h: Heros, c: Carte) -> void: cible = h; carte = c; lacet = h.lacet; foc = h.position + Vector3(0, 1.62, 0); far = 520.; near = .08; fov = 66.; current = true
func secouer(f: float) -> void: trauma = minf(1., trauma + f)
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = .0024 * Donnees.reglages.sensibilite; lacet = wrapf(lacet - e.relative.x * s, -PI, PI); tangage = clampf(tangage - e.relative.y * s, -1.15, .62)
func _process(d: float) -> void:
	if not cible: return
	_t += d; trauma = maxf(0., trauma - d * 1.7); recul = lerpf(recul, 0., d * 9.)
	var v := cible.position + Vector3(0, 1.62 if cible.etat != "mort" else .8, 0); foc = foc.lerp(v, 1. - exp(-d * 17.)); foc.y = lerpf(foc.y, v.y, 1. - exp(-d * 9.))
	var b := Basis.from_euler(Vector3(tangage, lacet, 0)); var ep := b.x * .95; var vise := 4.4 + (.55 if cible.course else 0.) - (.8 if cible.garde else 0.); var l := .5
	while l < vise:
		if carte.dans_mur(foc + ep * minf(1., l) + b.z * (l + .3), .22): break
		l += .22
	dist = lerpf(dist, l, 1. - exp(-d * (22. if l < dist else 4.5))); var s := trauma * trauma; var br := Vector3(sin(_t * 47.) + sin(_t * 31.3), sin(_t * 53.) + sin(_t * 28.1), sin(_t * 39.)) * .5
	position = foc + ep * minf(1., dist) + b.z * (dist + recul) + b * br * s * .16; position.y = maxf(position.y, carte.hauteur(position.x, position.z) + .25); basis = b * Basis.from_euler(br * s * Vector3(.035, .035, .06)); fov = lerpf(fov, 74. if cible.course else 66., 1. - exp(-d * 5.))
func vise_sol(maxi := 60.) -> Vector3:
	var o := position; var dir := -basis.z; var l := 1.5
	while l < maxi:
		var p := o + dir * l
		if p.y < carte.hauteur(p.x, p.z): return carte.sol(p)
		l += .35
	var p := o + dir * maxi; return carte.sol(p)
