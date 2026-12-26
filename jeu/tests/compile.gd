extends Node
func _ready() -> void:
	var n := 0
	for d in ["commun", "monde", "jeu", "ui", "cine"]:
		for f in DirAccess.get_files_at("res://scripts/" + d):
			if f.ends_with(".gd"): var s = load("res://scripts/%s/%s" % [d, f]); n += 1; if s == null or not s.can_instantiate(): print("NON : ", f)
	print("scripts verifies : ", n); get_tree().quit()
