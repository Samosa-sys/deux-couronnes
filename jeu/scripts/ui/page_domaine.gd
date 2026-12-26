class_name PageDomaine extends HBoxContainer
## Page du domaine : combien d'ouvriers, où ils travaillent, qui les garde, et ce qu'on agrandit.
## Sans rien toucher, tout tourne seul ; chaque réglage est facultatif.
var partie
var hud
var _g := Habillage.pile(true, 8)
var _grille := GridContainer.new()
var _vide: Label
var _cartes := {}             # gisement -> {carte, stock, ...}
var _sig := ""
var _revenus := {}
var plus: Button              # le bouton « + » des ouvriers, que le didacticiel montre
var agrandir := {}            # gisement -> bouton Agrandir
var gardes := {}              # gisement -> bouton + des gardes

func preparer(p, h) -> void:
	partie = p; hud = h; add_theme_constant_override("separation", 34); _g.custom_minimum_size.x = 336; add_child(_g)
	var v := Habillage.pile(true, 8); v.size_flags_horizontal = SIZE_EXPAND_FILL; add_child(v); v.add_child(Habillage.entete("Exploitations", "Un gisement dans ta frontière, et tes ouvriers s'y mettent. La charrette rapporte la récolte au château.", 36))
	_vide = Habillage.para("Tu n'as pas encore d'exploitation. Plante un étendard (1) près d'un gisement.", 20, Habillage.VERMILLON, 700.); v.add_child(_vide)
	var s := ScrollContainer.new(); s.size_flags_vertical = SIZE_EXPAND_FILL; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(s); _grille.columns = 2; _grille.size_flags_horizontal = SIZE_EXPAND_FILL; _grille.add_theme_constant_override("h_separation", 12); _grille.add_theme_constant_override("v_separation", 10); s.add_child(_grille)
func maj() -> void:
	var D: Domaine = partie.domaine; var e: int = partie.moi; var s: Dictionary = partie.etat[e]; var l: Array = D.sites(e); l.sort_custom(func(a, b): return _loin(a) < _loin(b))
	var sg := str([s.voulus, s.priorite, D.ouvriers(e).size(), s.rempart, "outils" in s.savoirs, partie.effectif(e) > 0, PageChateau.peut(s.res, Donnees.UNITES.ouvrier.cout)])
	for g in l: sg += str([g.id, g.niv, g.n, g.fixe, g.gardes, g.alarme > 0., PageChateau.peut(s.res, D.prix(g))])
	if sg != _sig and (_sig == "" or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)): _sig = sg; _ouvriers(s); _exploitations(l)
	for g in l:
		if _cartes.has(g.id):
			var c: Array = _cartes[g.id]; var m: float = Donnees.EXPLOITATION.stock[maxi(1, g.niv) - 1]; c[0].value = g.stock / m; c[0].texte = "%d / %d" % [g.stock, m]; c[0].queue_redraw(); c[1].text = "+%d par minute" % roundi(D.rendement(g, e) * g.n)
	var rev: Dictionary = D.revenus(e)
	for k in _revenus: _revenus[k].text = "+%d" % roundi(rev[k])
func _loin(g: Dictionary) -> float: var c: Vector2 = Carte.CHATEAUX[partie.moi]; return Vector2(g.pos.x, g.pos.z).distance_to(c)

func _ouvriers(s: Dictionary) -> void:
	for c in _g.get_children(): _g.remove_child(c); c.queue_free()
	var D: Domaine = partie.domaine; var e: int = partie.moi; var n: int = D.ouvriers(e).size(); var pl: int = D.places(e); _g.add_child(Habillage.entete("Domaine", "Tes ouvriers travaillent seuls.", 36))
	var h := Habillage.pile(false, 12); h.add_child(Habillage.dessin(Habillage.image("ouvrier_2" if "outils" in s.savoirs else "ouvrier_1"), 104, 124)); var v := Habillage.pile(true, 3); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(Habillage.label("%d ouvrier%s" % [n, "s" if n > 1 else ""], 25, Habillage.ENCRE, Habillage.gras()))
	v.add_child(Habillage.label("place pour %d" % pl + (", plus avec de meilleurs murs" if s.rempart < 3 else ""), 15, Habillage.SEPIA, Habillage.italique()))
	var r := Habillage.pile(false, 8); var moins := Habillage.case_("–", func(): partie.demander("ouvriers", [s.voulus - 1]), 40., 38.); moins.disabled = s.voulus <= 0; r.add_child(moins); var x := Habillage.label("en vouloir %d" % s.voulus, 19, Habillage.VERMILLON if s.voulus > n else Habillage.ENCRE, Habillage.gras()); r.add_child(x); plus = Habillage.case_("+", func(): partie.demander("ouvriers", [s.voulus + 1]), 40., 38.); plus.disabled = s.voulus >= pl; r.add_child(plus); v.add_child(r)
	var c := Habillage.pile(false, 6); c.add_child(Habillage.label("chacun coûte", 16, Habillage.SEPIA)); c.add_child(Habillage.cout(Donnees.UNITES.ouvrier.cout, s.res, 16)); v.add_child(c); h.add_child(v); _g.add_child(h)
	_g.add_child(Habillage.para("Les morts sont remplacés dès que tu peux payer.", 16, Habillage.SEPIA, 330., Habillage.italique())); _g.add_child(Habillage.filet(330.))
	_g.add_child(Habillage.label("À récolter d'abord", 20, Habillage.ENCRE, Habillage.gras())); var p := Habillage.pile(false, 6); var gr := ButtonGroup.new()
	for k in [""] + Donnees.RES:
		var b := Habillage.case_("Selon\nle besoin" if k == "" else "", func(): partie.demander("priorite", [k]), 88. if k == "" else 54., 54., true); b.button_group = gr; b.button_pressed = s.priorite == k; b.add_theme_font_size_override("font_size", 15); b.add_theme_constant_override("line_spacing", -4)
		if k != "": var i := Habillage.icone(k, 40); b.add_child(i); i.set_anchors_and_offsets_preset(PRESET_FULL_RECT); b.tooltip_text = Donnees.NOM_RES[k]
		p.add_child(b)
	_g.add_child(p); _g.add_child(Habillage.filet(330.)); _g.add_child(Habillage.label("Ce qui rentre chaque minute", 20, Habillage.ENCRE, Habillage.gras())); var q := Habillage.pile(false, 12); _revenus = {}
	for k in Donnees.RES: var y := Habillage.pile(false, 2); y.add_child(Habillage.icone(k, 34)); var l := Habillage.label("", 19, Habillage.SINOPLE, Habillage.gras()); y.add_child(l); q.add_child(y); _revenus[k] = l
	_g.add_child(q); _g.add_child(Habillage.filet(330.)); _g.add_child(Habillage.para("Une charrette arrêtée en route est perdue, et l'ennemi empoche sa charge. Poste des soldats là où il passe.", 17, Habillage.SEPIA, 330.))

func _exploitations(l: Array) -> void:
	_vide.visible = l.is_empty(); _cartes = {}; agrandir = {}; gardes = {}
	for c in _grille.get_children(): _grille.remove_child(c); c.queue_free()
	for g in l: _grille.add_child(_carte(g))
func _reglage(nom: String, val: String, moins: Callable, plus: Callable, b0: bool, b1: bool) -> BoxContainer:
	var h := Habillage.pile(false, 5); var n := Habillage.label(nom, 17); n.custom_minimum_size.x = 70; h.add_child(n); var a := Habillage.case_("–", moins, 32., 30.); a.disabled = b0; h.add_child(a); var x := Habillage.label(val, 18, Habillage.ENCRE, Habillage.gras()); x.custom_minimum_size.x = 38; x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(x); var b := Habillage.case_("+", plus, 32., 30.); b.disabled = b1; h.add_child(b); return h
func _carte(g: Dictionary) -> Control:
	var D: Domaine = partie.domaine; var s: Dictionary = partie.etat[partie.moi]; var id: int = g.id; var f := Habillage.support("carte_survol" if g.alarme > 0. else "carte", .5, Color.WHITE, 13.); f.custom_minimum_size = Vector2(466, 176); f.mouse_filter = MOUSE_FILTER_PASS; var h := Habillage.pile(false, 10); f.add_child(h)
	var im := Habillage.pile(true, 0); im.alignment = BoxContainer.ALIGNMENT_CENTER; im.add_child(Habillage.dessin(Habillage.image("exploit_%s_%d" % [g.type, maxi(1, g.niv)]), 122, 122)); var ni := Habillage.pile(false, 1); ni.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in 3: ni.add_child(Habillage.dessin(Habillage.matiere("fleur_rouge" if k < g.niv else "fleur_bleue"), 17)); ni.get_child(k).modulate = Color.WHITE if k < g.niv else Color(.7, .6, .5, .35)
	im.add_child(ni); h.add_child(im); var v := Habillage.pile(true, 3); v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v); var t := Habillage.pile(false, 8); t.add_child(Habillage.label(Donnees.EXPLOITATION.nom[g.type][maxi(1, g.niv) - 1], 20, Habillage.ENCRE, Habillage.gras())); t.add_child(Habillage.label("%sà %d m" % ["riche, " if g.riche else "", roundi(_loin(g))], 15, Habillage.SEPIA, Habillage.italique())); v.add_child(t)
	var st := Habillage.pile(false, 8); st.add_child(Habillage.icone(g.type, 28)); var j := Jauge.new(142, 19, "bronze"); st.add_child(j); var q := Habillage.label("", 15, Habillage.SINOPLE, Habillage.gras()); st.add_child(q); v.add_child(st); _cartes[id] = [j, q]
	var o := _reglage("Ouvriers", "%d / %d" % [g.n, D.postes(g)], func(): partie.demander("affecter", [id, maxi(0, (g.n if g.fixe < 0 else g.fixe) - 1)]), func(): partie.demander("affecter", [id, (g.n if g.fixe < 0 else g.fixe) + 1]), g.fixe == 0, g.fixe >= D.postes(g))
	var au := Habillage.case_("auto", func(): partie.demander("affecter", [id, -1]), 54., 30., true); au.add_theme_font_size_override("font_size", 15); au.button_pressed = g.fixe < 0; o.add_child(au); v.add_child(o)
	var ga := _reglage("Gardes", str(g.gardes), func(): partie.demander("poster", [id, g.gardes - 1]), func(): partie.demander("poster", [id, g.gardes + 1]), g.gardes <= 0, false); v.add_child(ga); gardes[id] = ga.get_child(3)
	if g.alarme > 0.: ga.add_child(Habillage.sceau("rouge", 28)); ga.add_child(Habillage.label("Attaquée !", 17, Habillage.VERMILLON, Habillage.gras()))
	if g.niv >= 3: v.add_child(Habillage.label("Elle ne peut pas être plus grande.", 16, Habillage.SINOPLE, Habillage.italique()))
	else:
		var b := Habillage.case_("", func(): partie.demander("ameliorer", [id]), 280., 36.); agrandir[id] = b; b.disabled = not Donnees.peut_payer(s.res, D.prix(g)); var x := Habillage.pile(false, 8); x.alignment = BoxContainer.ALIGNMENT_CENTER; x.add_child(Habillage.label("Agrandir", 17, Habillage.ENCRE if not b.disabled else Habillage.SEPIA, Habillage.gras())); x.add_child(Habillage.cout(D.prix(g), s.res, 16)); b.add_child(x); x.set_anchors_and_offsets_preset(PRESET_FULL_RECT); b.tooltip_text = "%s : plus d'ouvriers, meilleur rendement%s" % [Donnees.EXPLOITATION.nom[g.type][maxi(1, g.niv)], ", et une tourelle qui tire" if g.niv == 2 else ""]; v.add_child(b)
	return f
