class_name Journal extends HBoxContainer
## Le journal des quêtes : ce qui se passe dans la vallée, tes contrats, et comment marche chaque quête.
var partie
var hud
var _sig := ""
func preparer(p, h) -> void: partie = p; hud = h; add_theme_constant_override("separation", 34)
func _process(_d: float) -> void: if is_visible_in_tree(): maj()
func maj() -> void:
	var v: Dictionary = partie.quetes.vallee; var s: Dictionary = partie.etat[partie.moi]; var sg := str(s.contrats) + str(partie.quetes.faites) + str(s.get("remplis", 0)) + (str([v.type, v.phase, v.porteur, int(v.t), v.prog.map(func(x): return int(x))]) if not v.is_empty() else str(int(partie.quetes.attente)))
	if sg == _sig: return
	_sig = sg
	for c in get_children(): remove_child(c); c.queue_free()
	_vallee(v); _contrats(s); var g := _col("Les trois quêtes", "Elles reviennent tout au long de la partie.")
	for k in Quetes.VALLEE: var q: Dictionary = Quetes.VALLEE[k]; _carte(g, q.icone, q.nom, q.aide, "carte", 84.)
func _vallee(v: Dictionary) -> void:
	var a := _col("Vallée", "Une seule récompense pour vous deux.")
	if v.is_empty(): a.add_child(Habillage.para("Rien pour l'instant. La prochaine quête s'annonce au son du cor.", 20, Habillage.ENCRE, 418.))
	else:
		var q: Dictionary = Quetes.VALLEE[v.type]; a.add_child(Habillage.dessin(Habillage.image(q.icone), 418, 230)); var b := _carte(a, "", q.nom, q.but, "carte_survol", 0.); b.add_child(Habillage.label("Encore %s" % Suivi._duree(v.t), 18, Habillage.SEPIA, Habillage.gras()))
		if v.porteur >= 0: b.add_child(Habillage.label("Tu la portes" if v.porteur == partie.moi else "L'ennemi la porte", 18, Habillage.CAMP[v.porteur], Habillage.gras()))
		if not q.gain.is_empty(): b.add_child(Habillage.cout(q.gain, {}, 19))
		a.add_child(Habillage.para("Suis le médaillon à l'écran, ou la croix sur la carte.", 17, Habillage.SEPIA, 418., Habillage.italique()))
	a.add_child(Habillage.filet(400.)); a.add_child(Habillage.label("Quêtes gagnées", 21, Habillage.ENCRE, Habillage.gras()))
	for e in [partie.moi, 1 - partie.moi]: var h := Habillage.pile(false, 10); h.add_child(Habillage.dessin(Habillage.matiere("ecu_%d" % e), 34, 40)); h.add_child(Habillage.label("%s : %d" % ["Toi" if e == partie.moi else "Ennemi", partie.quetes.faites[e]], 20, Habillage.CAMP[e], Habillage.gras())); a.add_child(h)
func _contrats(s: Dictionary) -> void:
	var b := _col("Contrats", "Rien qu'à toi. L'un rempli, un autre arrive.")
	for c in s.contrats:
		var k: Dictionary = Quetes.CONTRATS[c.k]; var fini: bool = c.n >= k.but; var x := _carte(b, k.icone, k.nom, k.texte, "carte_fait" if fini else "carte", 104.); var j := Jauge.new(262, 22, "sinople" if fini else "bronze"); j.value = float(c.n) / k.but; j.texte = "%d / %d" % [c.n, k.but]; x.add_child(j); var l := Habillage.pile(false, 8); l.add_child(Habillage.label("Paie", 17, Habillage.SEPIA)); l.add_child(Habillage.cout(k.gain, {}, 19)); x.add_child(l)
	b.add_child(Habillage.espace(4)); var h := Habillage.pile(false, 10); h.add_child(Habillage.icone("q_contrat", 60)); h.add_child(Habillage.label("Contrats remplis : %d" % s.get("remplis", 0), 20, Habillage.ENCRE, Habillage.gras())); b.add_child(h)
func _col(t: String, sous: String) -> BoxContainer: var v := Habillage.pile(true, 12); v.custom_minimum_size.x = 418; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(Habillage.entete(t, sous, 36)); add_child(v); return v
func _carte(p: Control, ic: String, nom: String, texte: String, fond: String, grand: float) -> BoxContainer:
	var f := Habillage.support(fond, .5, Color.WHITE, 16.); var h := Habillage.pile(false, 14); var v := Habillage.pile(true, 4); v.size_flags_horizontal = SIZE_EXPAND_FILL
	if ic != "": var i := Habillage.icone(ic, grand); i.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(i)
	v.add_child(Habillage.label(nom, 21, Habillage.VERMILLON, Habillage.gras())); v.add_child(Habillage.para(texte, 17)); h.add_child(v); f.add_child(h); p.add_child(f); return v
