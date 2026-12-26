extends Node
## Photographie chaque page du menu principal.
func _ready() -> void:
	Donnees.set_meta("sans_souris", true); var d := "user://"
	for a in OS.get_cmdline_user_args(): if a.begins_with("dossier="): d = a.trim_prefix("dossier=")
	var m: Control = load("res://scenes/menu.tscn").instantiate(); add_child(m); await _p(1.); await _photo(d + "/m_accueil")
	for x in ["_solo", "_creer", "_rejoindre", "_commandes", "_reglages"]: m.call(x); await _p(.4); await _photo(d + "/m" + x)
	get_tree().quit()
func _p(s: float) -> void: await get_tree().create_timer(s).timeout
func _photo(f: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(f + ".jpg", .9)
