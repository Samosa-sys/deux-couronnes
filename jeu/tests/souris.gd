extends Node
## Vérifie que la souris est capturée en jeu, tourne la caméra, et se libère quand un panneau s'ouvre.
func _ready() -> void:
	Donnees.reglages.merge({"mode": "bot", "qualite": 0}, true); AudioServer.set_bus_mute(0, true); var p = load("res://scenes/partie.tscn").instantiate(); add_child(p); await get_tree().create_timer(.6).timeout
	print("capturee : ", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED); var l: float = p.cam.lacet; var t: float = p.cam.tangage; var e := InputEventMouseMotion.new(); e.relative = Vector2(200, 60); p.cam._unhandled_input(e); print("camera tourne a droite : ", p.cam.lacet < l, "  regarde plus bas : ", p.cam.tangage < t)
	p.get_node("HUD").basculer_panneau(); print("liberee dans le chateau : ", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE); get_tree().quit()
