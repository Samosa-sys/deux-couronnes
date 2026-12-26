extends CanvasLayer
## Interface de jeu : une planche pour les réserves, des feuillets de parchemin pour le reste.
var partie
var cmd := Commandes.new()
var racine := Control.new()
var res := {}                    # ressource -> [nombre, revenu, étiquette, éclat]
var reserves: Control
var msgs: VBoxContainer
var pv: Jauge
var end: Jauge
var vie: Control
var barre: HBoxContainer
var invite: Label
var invite_boite: Control
var invite_touche: Control
var geste: Jauge
var mini := Minicarte.new()
var mini_boite: Control
var vign: ColorRect
var sieges := []                 # [jauge du donjon, jauge de la porte, camp]
var sieges_boite: Control
var moment: Label
var astre: TextureRect
var troupe: Label
var savoir: Label
var bas_droite: Control
var panneau := Panneau.new()
var pause: PanelContainer
var aide: PanelContainer
var viseur: Control
var suivi := Suivi.new()
var reperes := Marqueurs.new()
var mort: Label
var mort_boite: Control
var adv_vie: Jauge
var adv_boite: Control
var attente: Control
var fini_ := false
var _coup := 0.
var _t := 0.
var _maj := 0.
var _bat := 0.
var _sig := ""

func _ready() -> void:
	partie = get_parent(); layer = 5; add_to_group("hud"); racine.set_anchors_preset(Control.PRESET_FULL_RECT); racine.theme = Habillage.theme(); racine.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(racine)
	if not partie.is_node_ready(): await partie.ready
	Habillage.camp = partie.moi; _construire(); cmd.partie = partie; cmd.hud = self; add_child(cmd); partie.avis.connect(message); partie.touche_moi.connect(func(g): _coup = clampf(.35 + g / 60., .4, 1.)); partie.terminee.connect(_fin); partie.change.connect(func(): _maj = 0.)
	Reseau.perdu.connect(_perdu)
	if DisplayServer.get_name() != "headless" and not Donnees.has_meta("sans_souris"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Donnees.reglages.didacticiel: _titre("Didacticiel", "Apprends à régner, une chose à la fois.", 1.6)
	else: _titre("Deux Couronnes", "Aucune frontière n'existe encore. Trace la tienne.", 3.6)

## Ancré sur un point, l'élément grandit vers l'intérieur de l'écran selon son contenu.
func _place(c: Control, p: int, o: Vector2, parent: Control = racine) -> Control:
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if p in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_RIGHT] else (Control.GROW_DIRECTION_BOTH if p in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER] else Control.GROW_DIRECTION_END)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if p in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM] else (Control.GROW_DIRECTION_BOTH if p == Control.PRESET_CENTER else Control.GROW_DIRECTION_END)
	parent.add_child(c); c.set_anchors_preset(p); c.offset_left = o.x; c.offset_right = o.x; c.offset_top = o.y; c.offset_bottom = o.y; return c
func _jauge(l: float, h: float, email := "bronze") -> Jauge: return Jauge.new(l, h, email)

## Les quatre réserves, chacune sur son étiquette clouée. Sert en jeu et en haut du grand panneau.
func rangee_reserves(d: Dictionary) -> BoxContainer:
	var l := Habillage.pile(false, 9)
	for k in Donnees.RES:
		var e := Habillage.support("etiquette", .42); var b := Habillage.pile(false, 5); b.add_child(Habillage.icone(k, 38)); var n := Habillage.label("0", 24, Habillage.ENCRE, Habillage.gras()); n.custom_minimum_size.x = 44; b.add_child(n)
		var g := Habillage.label("", 15, Habillage.SEPIA, Habillage.italique()); g.custom_minimum_size.x = 38; g.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.add_child(g); e.add_child(b); l.add_child(e); d[k] = [n, g, e, 0.]
	return l

func _construire() -> void:
	vign = ColorRect.new(); vign.set_anchors_preset(Control.PRESET_FULL_RECT); vign.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/vignette.gdshader"); vign.material = m; racine.add_child(vign)
	reserves = Habillage.support("barre"); reserves.add_child(rangee_reserves(res)); _place(reserves, Control.PRESET_TOP_LEFT, Vector2(16, 12))
	reperes.preparer(partie); racine.add_child(reperes); suivi.preparer(partie, self); _place(suivi, Control.PRESET_TOP_LEFT, Vector2(18, 88))
	_construire_sieges()
	msgs = Habillage.pile(true, 4) as VBoxContainer; msgs.custom_minimum_size.x = 620; _place(msgs, Control.PRESET_CENTER_TOP, Vector2(0, 96)); reperes.messages = msgs; reperes.feuillets = [suivi]
	# vie et endurance, à côté de l'écu du royaume
	var vb := Habillage.pile(false, 4); vb.add_child(Habillage.dessin(Habillage.matiere("ecu_%d" % partie.moi), 84, 92)); var vj := Habillage.pile(true, 1); vj.alignment = BoxContainer.ALIGNMENT_CENTER; pv = _jauge(316, 32, "sang"); vj.add_child(pv); end = _jauge(246, 20, "bronze"); vj.add_child(end); vb.add_child(vj); _place(vb, Control.PRESET_BOTTOM_LEFT, Vector2(16, -14)); vie = vb
	barre = Habillage.pile(false, 6) as HBoxContainer; _place(barre, Control.PRESET_CENTER_BOTTOM, Vector2(0, -10)); maj_barre()
	# ce que la touche E ferait ici
	invite_boite = Habillage.support("etiquette", .5); var ib := Habillage.pile(false, 9); invite_touche = Habillage.touche("E", 19); ib.add_child(invite_touche); invite = Habillage.label("", 20, Habillage.ENCRE, Habillage.gras()); ib.add_child(invite); invite_boite.add_child(ib); _place(invite_boite, Control.PRESET_CENTER_BOTTOM, Vector2(0, -164))
	geste = _jauge(280, 18, "bronze"); geste.visible = false; _place(geste, Control.PRESET_CENTER_BOTTOM, Vector2(0, -144))
	_construire_carte()
	viseur = Control.new(); viseur.set_anchors_preset(Control.PRESET_CENTER); viseur.mouse_filter = Control.MOUSE_FILTER_IGNORE; viseur.draw.connect(func(): viseur.draw_circle(Vector2.ZERO, 3.4, Color(0, 0, 0, .45)); viseur.draw_circle(Vector2.ZERO, 2.1, Color(1, 1, 1, .8))); racine.add_child(viseur)
	var o: int = 1 - partie.moi; adv_boite = Habillage.support("etiquette", .5); var ab := Habillage.pile(false, 8); ab.add_child(Habillage.dessin(Habillage.matiere("ecu_%d" % o), 34, 38)); var av := Habillage.pile(true, 0); av.add_child(Habillage.label(Donnees.NOM_EQ[o], 19, Habillage.CAMP[o], Habillage.gras())); adv_vie = _jauge(300, 18, ["sang", "azur"][o]); av.add_child(adv_vie); ab.add_child(av); adv_boite.add_child(ab); _place(adv_boite, Control.PRESET_CENTER_BOTTOM, Vector2(0, -214)); adv_boite.visible = false
	mort_boite = Habillage.support("banderole", .8); mort = Habillage.label("", 38, Habillage.VERMILLON, Habillage.titre()); mort.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; mort_boite.add_child(mort); _place(mort_boite, Control.PRESET_CENTER, Vector2(0, 40)); mort_boite.visible = false
	attente = Habillage.support("etiquette", .7, Color.WHITE, 14.); attente.add_child(Habillage.label("En attente de l'autre joueur…", 24, Habillage.ENCRE, Habillage.gras())); _place(attente, Control.PRESET_CENTER, Vector2(0, 150))
	panneau.preparer(partie, self); _place(panneau, Control.PRESET_CENTER, Vector2.ZERO)
	pause = _feuillet("Pause"); var p: BoxContainer = pause.get_meta("v"); p.add_child(Habillage.reglages(func(): pass)); p.add_child(Habillage.espace(4)); p.add_child(Habillage.bouton("Reprendre", basculer_pause)); p.add_child(Habillage.bouton("Commandes", func(): basculer_pause(); basculer_aide())); p.add_child(Habillage.bouton("Abandonner la partie", _menu))
	aide = _feuillet("Commandes"); var a: BoxContainer = aide.get_meta("v"); a.add_child(Habillage.tableau_touches()); a.add_child(Habillage.bouton("Fermer", basculer_aide))
## Une grande feuille au milieu de l'écran, avec son titre enluminé.
func _feuillet(t: String) -> PanelContainer:
	var f := Habillage.support("feuille_b", .8, Color.WHITE, 44.); f.mouse_filter = Control.MOUSE_FILTER_STOP; var v := Habillage.pile(true, 12); v.add_child(Habillage.entete(t)); f.add_child(v); f.set_meta("v", v); f.visible = false; _place(f, Control.PRESET_CENTER, Vector2.ZERO); return f

## Les deux châteaux face à face, le tien à gauche, et l'astre du moment entre les deux.
func _construire_sieges() -> void:
	sieges_boite = Habillage.support("barre", .5, Color.WHITE); var h := Habillage.pile(false, 8)
	for i in 2:
		var e: int = partie.moi if i == 0 else 1 - partie.moi; var v := Habillage.pile(true, 0); v.alignment = BoxContainer.ALIGNMENT_CENTER; var d := _jauge(178, 22, ["sang", "azur"][e]); d.texte = "Donjon"; var q := _jauge(178, 18, "bois_clair"); q.texte = "Porte"; v.add_child(d); v.add_child(q); var b := Habillage.dessin(Habillage.matiere("ecu_%d" % e), 42, 48)
		if i == 0: h.add_child(b); h.add_child(v)
		else: h.add_child(v); h.add_child(b)
		sieges.append([d, q, e])
		if i == 0:
			var c := Habillage.pile(true, -5); astre = Habillage.dessin(Habillage.matiere("soleil"), 34); astre.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; c.add_child(astre); moment = Habillage.label("Jour", 17, Habillage.OR, Habillage.titre()); moment.custom_minimum_size.x = 44; moment.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(moment); h.add_child(c)
	sieges_boite.add_child(h); _place(sieges_boite, Control.PRESET_TOP_RIGHT, Vector2(-16, 12))
func _construire_carte() -> void:
	mini.preparer(partie); mini_boite = Control.new(); mini_boite.mouse_filter = Control.MOUSE_FILTER_IGNORE; racine.add_child(mini_boite); mini_boite.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); mini_boite.offset_left = -270; mini_boite.offset_top = -270; mini_boite.offset_right = -14; mini_boite.offset_bottom = -14
	mini_boite.add_child(mini); mini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mini.offset_left = 17; mini.offset_top = 17; mini.offset_right = -17; mini.offset_bottom = -17
	var c := Panel.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_theme_stylebox_override("panel", Habillage.piece("cadre", .22)); mini_boite.add_child(c); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vt := Habillage.pile(true, 0); savoir = Habillage.label("", 17, Habillage.VERMILLON, Habillage.gras()); troupe = Habillage.label("", 17, Habillage.ENCRE, Habillage.gras())
	for x in [savoir, troupe]: var e := Habillage.support("etiquette", .4); e.size_flags_horizontal = Control.SIZE_SHRINK_END; e.add_child(x); vt.add_child(e)
	_place(vt, Control.PRESET_BOTTOM_RIGHT, Vector2(-16, -272)); bas_droite = vt

func occupe() -> bool: return (panneau and panneau.visible) or (pause and pause.visible) or (aide and aide.visible) or fini_
func _souris() -> void:
	if not Donnees.has_meta("sans_souris"): Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if occupe() else Input.MOUSE_MODE_CAPTURED
func basculer_pause() -> void:
	pause.visible = not pause.visible; panneau.visible = false; aide.visible = false; _souris(); Sons.ui("panneau", -8.)
	if Donnees.reglages.mode == "bot": partie.lancee = not pause.visible
func basculer_aide() -> void:
	aide.visible = not aide.visible; pause.visible = false; panneau.visible = false; _souris()
	if Donnees.reglages.mode == "bot": partie.lancee = not aide.visible
## La même touche ouvre et ferme ; une autre touche change d'onglet.
func basculer_panneau(o := "chateau") -> void:
	if fini_ or pause.visible: return
	var etait: bool = panneau.visible; panneau.visible = not etait or panneau.onglet != o; aide.visible = false; Sons.ui("panneau", -6.)
	if panneau.visible: panneau.ouvrir(o)
	if panneau.visible and not etait: panneau.modulate.a = 0.; create_tween().tween_property(panneau, "modulate:a", 1., .12)
	_souris()
## Grand panneau ouvert : le reste de l'écran s'efface.
func _alleger() -> void:
	var v: bool = not panneau.visible
	for c in [barre, suivi, reperes, vie, mini_boite, bas_droite, reserves, sieges_boite]: c.visible = v
	invite_boite.visible = v and invite.text != ""; savoir.get_parent().visible = savoir.text != "" and savoir.modulate.a > .5

## Les quatre constructions, sur des feuillets cloués.
func maj_barre() -> void:
	for c in barre.get_children(): c.queue_free()
	var i := 0; var r: Dictionary = partie.etat[partie.moi].res if partie.etat.size() else {}
	for k in Donnees.POSES:
		i += 1; var choisi: bool = cmd.pose == k; var p := Habillage.support("feuille_b", .34, Color(1.08, 1.02, .82) if choisi else Color.WHITE, 9.); p.custom_minimum_size = Vector2(146, 116); var v := Habillage.pile(true, -2); var h := Habillage.pile(false, 6); h.alignment = BoxContainer.ALIGNMENT_CENTER; var t := Habillage.touche(str(i), 18); t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; h.add_child(t); h.add_child(Habillage.icone(nom_gravure(k), 58)); h.add_child(Habillage.espace(0, 16)); v.add_child(h)
		var l := Habillage.label(Donnees.POSES[k].nom, 17, Habillage.VERMILLON if choisi else Habillage.ENCRE, Habillage.gras()); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); var c := Habillage.cout(Donnees.POSES[k].cout, r, 16); c.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(c)
		if choisi:
			var s := Habillage.support("carte_survol", .4, Color.WHITE, 2.); s.add_child(v); p.add_child(s)
		else: p.add_child(v)
		barre.add_child(p)
## La gravure d'une construction telle qu'elle sera bâtie avec les savoirs acquis.
func nom_gravure(k: String) -> String: return k + ("_2" if partie.etat.size() and Tenues.batiment(k, partie.moi, partie).ends_with("_2") else "_1")

func message(t: String, genre: String) -> void:
	for c in msgs.get_children():
		if c.get_meta("t", "") == t: return
	var p := Habillage.support("etiquette", .5); p.set_meta("t", t); p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; var h := Habillage.pile(false, 9); h.add_child(Habillage.sceau({"alerte": "rouge", "refus": "brun", "bien": "vert", "savoir": "or", "quete": "or"}.get(genre, "brun"), 32)); h.add_child(Habillage.label(t, 20, Habillage.VERMILLON if genre == "alerte" else Habillage.ENCRE, Habillage.gras())); p.add_child(h); msgs.add_child(p)
	if msgs.get_child_count() > 4: var vieux := msgs.get_child(0); msgs.remove_child(vieux); vieux.queue_free()
	Sons.ui({"alerte": "alerte", "refus": "refus", "bien": "piece", "savoir": "savoir", "quete": "savoir"}.get(genre, "clic"), -9.); p.modulate.a = 0.; var w := p.create_tween(); w.tween_property(p, "modulate:a", 1., .12); w.tween_interval(1.6 if genre == "refus" else 3.8); w.tween_property(p, "modulate:a", 0., .5); w.tween_callback(p.queue_free)
func _titre(t: String, s: String, d: float) -> void:
	var b := Habillage.support("banderole", .92); var v := Habillage.pile(true, -6); var x := Habillage.label(t, 60, Habillage.VERMILLON, Habillage.titre()); var y := Habillage.label(s, 22, Habillage.ENCRE, Habillage.italique())
	for l in [x, y]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	b.add_child(v); _place(b, Control.PRESET_CENTER, Vector2(0, -170)); racine.move_child(b, 1); b.modulate.a = 0.; var w := b.create_tween(); w.tween_property(b, "modulate:a", 1., .7); w.tween_interval(d); w.tween_property(b, "modulate:a", 0., .9); w.tween_callback(b.queue_free)
func gain(type: String) -> void: res[type][3] = 1.

func _process(d: float) -> void:
	if not mort or not panneau.is_inside_tree() or partie.etat.size() < 2: return
	var s: Dictionary = partie.etat[partie.moi]; var h: Heros = partie.heros[partie.moi]; _t += d; _coup = maxf(0., _coup - d * 1.9); var r: float = s.pv / s.pvmax; attente.visible = not partie.lancee and Donnees.reglages.mode != "bot"
	vign.material.set_shader_parameter("coup", _coup); vign.material.set_shader_parameter("faible", smoothstep(.36, .12, r) * .8 if h.vivant() else .9)
	pv.value = r; pv.retard = move_toward(pv.retard, r, d * .35) if pv.retard > r else r; pv.texte = "%d / %d" % [ceili(s.pv), roundi(s.pvmax)]; pv.queue_redraw(); end.value = h.endurance / 100.
	if r < .3 and h.vivant():
		_bat -= d
		if _bat <= 0.: _bat = 1.; Sons.ui("coeur", -8.)
	for k in res: res[k][3] = maxf(0., res[k][3] - d * 3.); res[k][2].modulate = Color.WHITE.lerp(Color(1.35, 1.2, .8), res[k][3])
	mort_boite.visible = s.mort > 0.; mort.text = "Retour dans %d" % ceili(s.mort); viseur.visible = h.vivant() and not occupe(); viseur.queue_redraw()
	var adv: Heros = partie.heros[1 - partie.moi]; adv_boite.visible = adv.vivant() and adv.position.distance_to(h.position) < 18. and not occupe(); adv_vie.value = partie.etat[1 - partie.moi].pv / partie.etat[1 - partie.moi].pvmax
	_dire_invite(h); geste.visible = h.etat == "fouille" and not occupe(); geste.value = h.t / maxf(.1, h.duree_geste)
	_alleger(); _maj -= d
	if _maj > 0.: return
	_maj = .2; ecrire_reserves(res)
	for q in sieges:
		var x: Dictionary = partie.etat[q[2]]; q[0].value = x.donjon / Donnees.PV_DONJON; q[1].value = x.porte / Donnees.PV_PORTE[x.rempart - 1]; q[1].texte = "Porte" if x.porte > 0. else "Porte brisée"
	moment.text = partie.ciel.moment(); astre.texture = Habillage.matiere("lune" if moment.text == "Nuit" else "soleil")
	troupe.text = "Troupes %d / %d, %s" % [partie.effectif(partie.moi), partie.places(partie.moi), {"suivre": "te suivent", "tenir": "tiennent", "assaut": "à l'assaut"}[s.ordre]]
	savoir.text = "%s : %d s" % [Donnees.SAVOIRS[s.recherche].nom, ceili(s.reste)] if s.recherche != "" else ("Un savoir est à ta portée (T)" if _savoir_possible(s) else ("Trébuchet prêt (G)" if partie.a_savoir(partie.moi, "trebuchet") and s.treb <= 0. else ""))
	var sg = str(s.res) + str(s.savoirs) + s.recherche + str(s.grade) + str(s.rempart) + str(partie.effectif(partie.moi))
	if sg != _sig:
		_sig = sg; maj_barre()
		if panneau.visible: panneau.maj()
func ecrire_reserves(l: Dictionary) -> void:
	var rev: Dictionary = partie.domaine.revenus(partie.moi)
	for k in l: l[k][0].text = str(partie.etat[partie.moi].res[k]); l[k][1].text = "+%d" % roundi(rev[k])
## Une seule phrase en bas de l'écran : ce qu'on peut faire ici et maintenant.
func _dire_invite(h: Heros) -> void:
	var g: int = partie.gisement_proche(h.position); var t := ""; var e := false
	if cmd.pose != "": t = cmd.raison if cmd.raison != "" else "Clic gauche : bâtir      Molette : tourner      Clic droit : annuler"
	elif partie.quetes.geste(partie.moi, h.position) > 0. and h.vivant(): t = "Maintiens pour " + partie.quetes.geste_texte(); e = true
	elif g >= 0 and h.etat == "libre" and h.vivant():
		var gi: Dictionary = partie.carte.gisements[g]; var c: int = partie.carte.camp_en(gi.pos); e = true
		t = "Maintiens pour %s %s" % ["piller" if c == 1 - partie.moi else "récolter", {"bois": "le bois", "pierre": "la pierre", "fer": "le fer", "or": "l'or"}[gi.type]]
	if invite.text != t: invite.text = t; invite_touche.visible = e; invite.add_theme_color_override("font_color", Habillage.VERMILLON if cmd.pose != "" and cmd.raison != "" else Habillage.ENCRE); invite_boite.reset_size()
func _savoir_possible(s: Dictionary) -> bool:
	for k in Donnees.SAVOIRS:
		if not k in s.savoirs and Donnees.ouvert(k, s.savoirs) and Donnees.peut_payer(s.res, Donnees.SAVOIRS[k].cout): return true
	return false

# --- Fin ---------------------------------------------------------------------------
func _fin(gagne: bool) -> void:
	fini_ = true; panneau.visible = false
	if cmd.pose != "": cmd.choisir("")
	Sons.ui("victoire" if gagne else "defaite", -2.); _titre("Victoire" if gagne else "Défaite", "Le donjon ennemi s'effondre" if gagne else "Ton donjon s'effondre", 2.6); await get_tree().create_timer(4.2).timeout
	if not is_inside_tree(): return
	var p := _feuillet("Tu sais tout ce qu'il faut" if Donnees.reglages.didacticiel else ("La vallée est à toi" if gagne else "La vallée t'échappe")); var v: BoxContainer = p.get_meta("v"); var m: Dictionary = partie.etat[partie.moi]; var o: Dictionary = partie.etat[1 - partie.moi]; var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 44); g.add_theme_constant_override("v_separation", 3)
	for x in [["", "Toi", "Ennemi"], ["Duels gagnés", m.tues, o.tues], ["Ressources pillées", m.pilles, o.pilles], ["Coups d'espion", m.vols, o.vols], ["Savoirs", m.savoirs.size(), o.savoirs.size()], ["Quêtes de la vallée", partie.quetes.faites[partie.moi], partie.quetes.faites[1 - partie.moi]], ["Contrats remplis", m.remplis, o.remplis]]:
		for y in x: g.add_child(Habillage.label(str(y), 20, Habillage.ENCRE if y is int or x[0] != "" else Habillage.VERMILLON, Habillage.gras() if y is int or x[0] == "" else null))
	v.add_child(g); v.add_child(Habillage.label("Durée : %d min %02d s" % [int(partie.temps) / 60, int(partie.temps) % 60], 18, Habillage.SEPIA, Habillage.italique()))
	if Donnees.reglages.didacticiel: v.add_child(Habillage.label("L'ennemi, lui, ne t'attendra pas. Commence par le niveau Facile.", 19)); v.add_child(Habillage.bouton("Jouer une vraie partie, en Facile", func(): Donnees.reglages.niveau = 0; Donnees.appliquer(); _rejouer()))
	elif partie.serveur: v.add_child(Habillage.bouton("Rejouer", _rejouer))
	else: v.add_child(Habillage.label("L'hôte peut relancer une manche", 18, Habillage.SEPIA))
	v.add_child(Habillage.bouton("Menu principal", _menu)); p.visible = true; _souris()
func _rejouer() -> void:
	var g := randi() % 100000; Donnees.reglages.didacticiel = false
	if Donnees.reglages.mode == "bot": Donnees.reglages.graine = g; get_tree().change_scene_to_file("res://scenes/partie.tscn")
	else: Reseau.relancer.rpc(g)
func _menu() -> void: Reseau.perdu.disconnect(_perdu); Reseau.fermer(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; get_tree().change_scene_to_file("res://scenes/menu.tscn")
func _perdu() -> void:
	if Donnees.reglages.mode == "bot": return
	partie.lancee = false; message("L'autre joueur a quitté la partie", "alerte"); await get_tree().create_timer(3.).timeout
	if is_inside_tree(): _menu()
