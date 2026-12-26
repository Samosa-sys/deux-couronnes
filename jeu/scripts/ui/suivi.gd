class_name Suivi extends PanelContainer
## Le feuillet des quêtes, cloué en haut à gauche : la quête de la vallée en cours et les deux contrats.
var partie
var hud
var _v := VBoxContainer.new()
var _t := 0.
var _sig := ""
var _temps: Label
var _barres := []

func preparer(p, h) -> void:
	partie = p; hud = h; mouse_filter = MOUSE_FILTER_IGNORE; add_theme_stylebox_override("panel", Habillage.piece("feuille", .4, Color(1, 1, 1, .96), 16.)); _v.add_theme_constant_override("separation", 8); _v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_v)
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c); c.draw.connect(func(): for x in [2., c.size.x - 16.]: c.draw_texture_rect(Habillage.matiere("clou"), Rect2(x, -9, 17, 17), false))
func _process(d: float) -> void:
	_t -= d
	if _t > 0. or not partie or partie.etat.size() < 2: return
	_t = .15; var v: Dictionary = partie.quetes.vallee; var co: Array = partie.etat[partie.moi].get("contrats", []); var sg := str(co) + (str([v.type, v.phase, v.porteur]) if not v.is_empty() else "") + str(partie.quetes.actif)
	if sg != _sig: _sig = sg; _refaire(v, co)
	if _temps and not v.is_empty(): _temps.text = _duree(v.t); _temps.add_theme_color_override("font_color", Habillage.VERMILLON if v.t < 20. else Habillage.SEPIA)
	if not v.is_empty() and v.type == "cercle" and _barres.size() == 2: for e in 2: _barres[e].value = v.prog[e] / Quetes.TENUE
static func _duree(t: float) -> String: return "%d:%02d" % [int(maxf(0., t)) / 60, int(maxf(0., t)) % 60]
func _refaire(v: Dictionary, co: Array) -> void:
	for c in _v.get_children(): _v.remove_child(c); c.queue_free()
	_temps = null; _barres = []; self_modulate.a = 1. if partie.quetes.actif else 0.; modulate.a = self_modulate.a
	if not partie.quetes.actif: return
	if not v.is_empty():
		var q: Dictionary = Quetes.VALLEE[v.type]; var texte: String = q.but
		if v.type == "bandits" and v.phase == "coffre": texte = "Ouvre le coffre avant l'autre (E)"
		elif v.porteur == partie.moi: texte = "Rapporte la relique dans ton château"
		elif v.porteur >= 0: texte = "L'ennemi porte la relique : fais-le tomber"
		var b := _ligne(q.icone, q.nom, texte, 20, Habillage.VERMILLON, 52.); _temps = Habillage.label("", 18, Habillage.SEPIA, Habillage.gras()); b.get_child(0).add_child(_temps)
		if v.type == "cercle":
			for e in 2: var j := Jauge.new(230, 9, ["sang", "azur"][e]); j.value = 0.; b.add_child(j); _barres.append(j)
	for c in co:
		var k: Dictionary = Quetes.CONTRATS[c.k]; var fini: bool = c.n >= k.but
		var b := _ligne(k.icone, k.nom, "" if fini else k.texte, 18, Habillage.SINOPLE if fini else Habillage.ENCRE, 40.)
		b.get_child(0).add_child(Habillage.dessin(Habillage.matiere("coche"), 20) if fini else Habillage.label("%d / %d" % [c.n, k.but], 16, Habillage.SEPIA, Habillage.gras()))
		if not fini and k.but > 2: var j := Jauge.new(200, 8, "bronze"); j.value = float(c.n) / k.but; b.add_child(j)
	reset_size()
func _ligne(ic: String, titre: String, texte: String, t: int, c: Color, grand: float) -> BoxContainer:
	var h := Habillage.pile(false, 9); var i := Habillage.icone(ic, grand); i.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(i); var v := Habillage.pile(true, 0); v.alignment = BoxContainer.ALIGNMENT_CENTER; var l := Habillage.pile(false, 12); l.add_child(Habillage.label(titre, t, c, Habillage.gras())); v.add_child(l)
	if texte != "": v.add_child(Habillage.label(texte, 16))
	h.add_child(v); _v.add_child(h); return v
