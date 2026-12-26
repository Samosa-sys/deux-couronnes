class_name Cadre extends Control
## Un trait de plume rouge qui bat autour d'un élément de l'écran, pour montrer où regarder ou cliquer.
var cible := Callable()       # renvoie le rectangle à entourer, ou un rectangle vide
func _init() -> void: set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	if not cible.is_valid(): return
	var r: Rect2 = cible.call()
	if r.size.x < 2.: return
	var k := .5 + .5 * sin(Time.get_ticks_msec() * .006); r = r.grow(6. + 4. * k); var c := r.get_center(); var n := 72
	for tour in 2:      # deux passages, comme quand on repasse sur son trait
		var pts := PackedVector2Array()
		for i in n + 1:
			var a := i * TAU / n; var u := Vector2(cos(a), sin(a)); var q := pow(pow(absf(u.x), 5.) + pow(absf(u.y), 5.), -.2); pts.append(c + u * q * (r.size / 2. + Vector2.ONE * (tour * 4. + 1.6 * sin(a * 3. + tour * 2.))))
		draw_polyline(pts, Color(.12, .03, .02, .5), 6., true); draw_polyline(pts, Color(Color("d2402a") if tour == 0 else Color("f0b648"), .75 + .25 * k), 3.2, true)
