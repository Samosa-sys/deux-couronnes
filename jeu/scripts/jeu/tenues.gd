class_name Tenues
## L'allure de chaque chose selon le niveau de son camp : aucun progrès ne reste invisible.
## Un seul endroit à lire pour savoir quel modèle, quelles armes et quelles pièces montrer.

static func grade(eq: int, partie) -> int: return partie.etat[eq].grade if eq in [0, 1] else (2 if eq == 2 else 1)
static func a(eq: int, partie, s: String) -> bool: return eq in [0, 1] and partie.a_savoir(eq, s)

static func de(type: String, eq: int, partie) -> Dictionary:
	var g := grade(eq, partie); var opt := []
	for s in ["cottes", "marche", "garde", "feu"]: if a(eq, partie, s): opt.append(s)
	match type:
		"lancier":
			var fin := a(eq, partie, "lames")
			return {"modele": "lancier_%d" % g, "options": opt, "armes": [["lance_2" if fin else "lance_1", "rondache"], ["epee_2" if fin else "epee_1", "ecu_2"], ["epee_3" if fin else "epee_2", "ecu_3"]][g - 1]}
		"archer":
			var long := a(eq, partie, "arcs")
			return {"modele": "archer_%d" % g, "options": opt, "armes": [["arc_2" if long else "arc_1"], ["arbalete_2" if long else "arbalete_1"], ["arbalete_2"]][g - 1]}
		"espion": return {"modele": "espion_2" if a(eq, partie, "espions") else "espion", "options": [], "armes": ["dague"] if a(eq, partie, "espions") else []}
		"ouvrier": return {"modele": "ouvrier_2" if a(eq, partie, "outils") else "ouvrier_1", "options": [], "armes": ["hache_2", "pioche_2"] if a(eq, partie, "outils") else ["hache", "pioche"]}
		"charrette": return {"modele": "ouvrier_2" if a(eq, partie, "outils") else "ouvrier_1", "options": [], "armes": [], "chariot": "charrette_2" if a(eq, partie, "comptoirs") else "charrette_1"}
		"heros":
			for s in ["souffle", "acier"]: if a(eq, partie, s): opt.append(s)
			return {"modele": "heros", "options": opt, "armes": ["epee_roi_3" if a(eq, partie, "acier") else ("epee_roi_2" if a(eq, partie, "lames") else "epee"), "bouclier", "pioche_2" if a(eq, partie, "outils") else "pioche", "hache_2" if a(eq, partie, "outils") else "hache"]}
	return {}

## Le geste d'attaque dépend de l'arme : la lance pique, l'épée tranche, l'arc et l'arbalète tirent.
static func geste(u: Unite) -> String:
	if u.type == "archer": return "tir"
	return "pique" if grade(u.eq, u.partie) == 1 else ("attaque1" if randf() < .5 else "attaque2")

## Constructions : la pierre remplace le bois avec la Maçonnerie, l'acier remplace les pieux avec les Pièges savants.
static func batiment(type: String, eq: int, partie) -> String:
	return type + ("_2" if a(eq, partie, {"tour_guet": "maconnerie", "palissade": "maconnerie", "etendard": "arpentage", "piege": "pieges"}[type]) else "")
static func options_batiment(type: String, eq: int, partie) -> Array:
	return ["arcs", "feu"].filter(func(s): return type == "tour_guet" and a(eq, partie, s))
