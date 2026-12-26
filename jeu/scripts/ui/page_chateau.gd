class_name PageChateau extends HBoxContainer
## Page du château : recruter, élever les murs, entraîner les troupes. On voit ce qu'on a, et ce qu'on aura.
var partie
var hud
var _sig := ""

func preparer(p, h) -> void: partie = p; hud = h; add_theme_constant_override("separation", 34)
## Ce qu'on peut payer, ressource par ressource : la page n'est refaite que si cela change.
static func peut(r: Dictionary, c: Dictionary) -> String:
	var t := ""
	for k in c: t += "1" if r[k] >= c[k] else "0"
	return t
func maj() -> void:
	var s: Dictionary = partie.etat[partie.moi]; var sg := str([s.rempart, s.grade, partie.effectif(partie.moi), partie.places(partie.moi), s.savoirs.size(), int(s.porte / 10.), int(s.donjon / 10.), s.ordre])
	for c in [Donnees.REMPARTS[mini(2, s.rempart)], Donnees.GRADES[mini(2, s.grade)]] + Donnees.UNITES.values().map(func(u): return u.cout) + Donnees.POSES.values().map(func(u): return u.cout): sg += peut(s.res, c)
	if sg == _sig or (_sig != "" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)): return      # jamais pendant un clic
	_sig = sg
	for c in get_children(): remove_child(c); c.queue_free()
	_armee(s); _murs(s); _dehors(s)

## Une carte sur laquelle on clique pour acheter : gravure, nom, à quoi ça sert, prix.
func ligne(im: Array, nom: String, desc: String, c: Dictionary, fait: String, bloque: String, f: Callable, haut := 112.) -> Button:
	var r: Dictionary = partie.etat[partie.moi].res; var b := Button.new(); b.focus_mode = FOCUS_NONE; b.custom_minimum_size = Vector2(418, haut); b.disabled = fait != "" or bloque != "" or not Donnees.peut_payer(r, c); b.pressed.connect(func(): f.call()); b.mouse_entered.connect(func(): if not b.disabled: Sons.ui("clic", -20., 1.6))
	for e in [["normal", "carte"], ["hover", "carte_survol"], ["pressed", "carte_survol"], ["disabled", "carte_fait" if fait != "" else "carte_eteint"]]: b.add_theme_stylebox_override(e[0], Habillage.piece(e[1]))
	var h := Habillage.pile(false, 12); h.set_anchors_preset(PRESET_FULL_RECT); h.offset_left = 14; h.offset_right = -14; h.offset_top = 8; h.offset_bottom = -8
	for i in im: i.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(i)
	var v := Habillage.pile(true, 1); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(Habillage.label(nom, 21, Habillage.ENCRE, Habillage.gras())); v.add_child(Habillage.para(desc, 16, Habillage.SEPIA))
	if fait != "": v.add_child(Habillage.label(fait, 17, Habillage.SINOPLE, Habillage.gras()))
	elif bloque != "": v.add_child(Habillage.label(bloque, 16, Habillage.VERMILLON, Habillage.italique()))
	else: v.add_child(Habillage.cout(c, r, 18))
	h.add_child(v); b.add_child(h); return b
## Une grande carte : à gauche ce que tu as, à droite ce que tu auras, encore à l'encre.
func passage(avant: Array, apres: Array, larg: float, haut: float, nom: String, desc: String, c: Dictionary, fait: String, f: Callable) -> Button:
	var b := ligne([], nom, desc, c, fait, "", f, 268.); var h: BoxContainer = b.get_child(0); var v: Control = h.get_child(0); h.remove_child(v); var t := Habillage.pile(true, 4); t.size_flags_horizontal = SIZE_EXPAND_FILL; var im := Habillage.pile(false, 4); im.alignment = BoxContainer.ALIGNMENT_CENTER; im.custom_minimum_size.y = haut
	for n in avant: im.add_child(Habillage.dessin(Habillage.image(n), larg, haut))
	if fait == "":
		var fl := Control.new(); fl.custom_minimum_size = Vector2(42, 30); fl.size_flags_vertical = SIZE_SHRINK_CENTER; fl.mouse_filter = MOUSE_FILTER_IGNORE; im.add_child(fl)
		fl.draw.connect(func(): fl.draw_polyline(PackedVector2Array([Vector2(3, 16), Vector2(15, 14), Vector2(36, 15)]), Habillage.VERMILLON, 3.4, true); fl.draw_polyline(PackedVector2Array([Vector2(26, 6), Vector2(37, 15), Vector2(27, 25)]), Habillage.VERMILLON, 3.4, true))
		for n in apres: im.add_child(Habillage.dessin(Habillage.image(n, -1, true), larg, haut))
	t.add_child(im); t.add_child(v); h.add_child(t); return b
func _colonne(t: String, sous: String) -> BoxContainer: var v := Habillage.pile(true, 9); v.custom_minimum_size.x = 418; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(Habillage.entete(t, sous, 36)); add_child(v); return v

func _armee(s: Dictionary) -> void:
	var n: int = partie.effectif(partie.moi); var plein: bool = n >= partie.places(partie.moi); var g: int = s.grade; var a := _colonne("Armée", "%d soldats sur %d places" % [n, partie.places(partie.moi)])
	for u in ["lancier", "archer", "espion"]:
		var d: Dictionary = Donnees.UNITES[u]; var im := "espion_%d" % (2 if "espions" in s.savoirs else 1) if u == "espion" else "%s_%d" % [u, g]
		a.add_child(ligne([Habillage.dessin(Habillage.image(im), 84, 98)], d.nom if u == "espion" else Donnees.TITRES[u][g - 1], d.aide, d.cout, "", "Caserne pleine : élève tes murs" if plein and u != "espion" else "", func(): partie.demander("recruter", [u]), 116.))
	a.add_child(Habillage.filet(400.))
	for x in [["F", "Suivre : ils marchent derrière toi", "suivre"], ["H", "Tenir : ils gardent l'endroit", "tenir"], ["X", "Assaut : ils foncent sur le château ennemi", "assaut"]]:
		var h := Habillage.pile(false, 10); h.add_child(Habillage.touche(x[0])); h.add_child(Habillage.label(x[1], 18, Habillage.VERMILLON if s.ordre == x[2] else Habillage.ENCRE, Habillage.gras() if s.ordre == x[2] else null)); a.add_child(h)

func _murs(s: Dictionary) -> void:
	var b := _colonne("Murailles", "Si ton donjon tombe, tout est perdu."); var m: int = s.rempart; var g: int = s.grade; var T: Dictionary = Donnees.TITRES
	b.add_child(passage(["mur_%d" % m], ["mur_%d" % mini(3, m + 1)], 168., 132., Donnees.MURS[mini(2, m)] if m < 3 else Donnees.MURS[2], "Porte bien plus solide, plus d'archers aux créneaux, 4 places d'armée et 3 d'ouvriers" if m < 3 else "Tes murs ne peuvent pas être plus hauts.", Donnees.REMPARTS[mini(2, m)], "" if m < 3 else "Achevée", func(): partie.demander("rempart")))
	b.add_child(passage(["lancier_%d" % g, "archer_%d" % g], ["lancier_%d" % mini(3, g + 1), "archer_%d" % mini(3, g + 1)], 84., 140., "%s et %ss" % [T.lancier[mini(2, g)] + "s", T.archer[mini(2, g)].to_lower().replace("maître", "maîtres")] if g < 3 else "Chevaliers et maîtres", "Tous tes soldats changent d'armes et d'armure : plus de vie, plus de force" if g < 3 else "Tes soldats sont les meilleurs qui soient.", Donnees.GRADES[mini(2, g)], "" if g < 3 else "Grade maximal", func(): partie.demander("grade")))
	for x in [["Donjon", s.donjon, Donnees.PV_DONJON, ["sang", "azur"][partie.moi]], ["Porte", s.porte, Donnees.PV_PORTE[m - 1], "bois_clair"]]:
		var j := Jauge.new(418, 22, x[3]); j.size_flags_horizontal = SIZE_EXPAND_FILL; j.value = x[1] / x[2]; j.texte = "%s   %d / %d" % [x[0], maxf(0., x[1]), x[2]]; b.add_child(j)

func _dehors(s: Dictionary) -> void:
	var t := _colonne("Bâtir dehors", "Ferme le livre, puis appuie sur le chiffre."); var i := 0
	for k in Donnees.POSES:
		i += 1; var d: Dictionary = Donnees.POSES[k]; var h := Habillage.pile(false, 12); h.custom_minimum_size.y = 104; h.add_child(Habillage.touche(str(i), 22)); h.add_child(Habillage.icone(hud.nom_gravure(k), 92)); var v := Habillage.pile(true, 1); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(Habillage.label(d.nom, 20, Habillage.ENCRE, Habillage.gras())); v.add_child(Habillage.para(d.aide, 16, Habillage.SEPIA)); v.add_child(Habillage.cout(d.cout, s.res, 17)); h.add_child(v); t.add_child(h)
	t.add_child(Habillage.filet(400.)); t.add_child(Habillage.para("Chaque savoir se voit : avec la Maçonnerie, tes tours et tes palissades passent du bois à la pierre.", 17, Habillage.SEPIA, 400., Habillage.italique()))
