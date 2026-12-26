class_name ArbreSavoirs extends Control
## L'arbre des savoirs : une page d'enluminure que l'on peint au fil de la partie.
## Un savoir fermé n'est qu'une esquisse, un savoir ouvert est tracé à l'encre, l'étude y pose la couleur, l'acquis reçoit son or.
const LARG := 336.0
const LIGNE := 154.0
const HAUT := 112.0
const CLOU := 45.0            # rayon d'un médaillon
## Ce que chaque savoir change sous les yeux du joueur.
const VISIBLE := {"lames": "De nouvelles épées et de nouvelles lances en main, et une forge dans la cour.", "cottes": "Mailles et plaques sur toi et tes soldats.", "souffle": "Un panache à ton casque.", "marche": "Chaque soldat porte son paquetage.", "acier": "Une épée damassée et des épaulières bordées d'or.", "garde": "Capes pour les soldats, hermine pour toi, deux chevaliers de bronze devant le donjon.",
	"beliers": "Un bélier dans la cour, puis devant la porte ennemie.", "feu": "Des braseros sur les murs, des flèches enflammées.", "maconnerie": "Un talus de pierre au pied des murs ; tours et palissades passent à la pierre.", "arcs": "De grands arcs, et des balistes au-dessus de la porte.", "trebuchet": "Un trébuchet dressé dans la cour.", "gregeois": "Un feu vert qui brûle sur les murs et au bout des boulets.",
	"arpentage": "Des étendards plus hauts, avec leur lanterne.", "outils": "Des ouvriers mieux vêtus, haches et pioches d'acier.", "pieges": "Des mâchoires et des pointes de fer.", "comptoirs": "De grandes charrettes à quatre roues, un marché dans la cour.", "espions": "Des espions masqués, la dague au poing.", "oeil": "Une haute tour de vigie derrière le donjon."}

var partie
var noeuds := {}              # savoir -> Noeud
var vise := "lames"           # savoir affiché dans la fiche
var fiche: PanelContainer
var _t := 0.
var _sig := ""

## Un médaillon cliquable.
class Noeud extends Button:
	var arbre
	var cle := ""
	var etat := "ferme"       # acquis, cours, pret, cher, ferme
	var part := 0.            # avancement de l'étude
	var vole := false         # l'ennemi le connaît, pas toi
	var eclat := 0.
	var nom: Label
	var bas: HBoxContainer
	func _draw() -> void:
		var c := size / 2.; var r: float = CLOU * (1.13 if Donnees.SAVOIRS[cle].rang == 3 else 1.); var survol: bool = is_hovered() or arbre.vise == cle
		if survol: r *= 1.05
		var g := r * 132. / 103.; var R := Rect2(c - Vector2.ONE * g, Vector2.ONE * g * 2.); var im := Rect2(c - Vector2.ONE * r * .86, Vector2.ONE * r * 1.72)
		if etat == "pret":
			for i in 3: draw_circle(c, r + 5. + i * 5. + 2.5 * sin(arbre._t * 3.2), Color(.93, .70, .22, .16 + .06 * sin(arbre._t * 3.2)))
		draw_circle(c + Vector2(1.5, 4), r + 1., Color(.18, .09, .03, .28))
		draw_texture_rect(Habillage.matiere({"acquis": "fond_or", "ferme": "fond_terne"}.get(etat, "fond_clair")), R, false, Color(1.06, 1.05, 1.) if survol else Color.WHITE)
		var plein := Habillage.image(cle); var encre := Habillage.image(cle, -1, true)
		match etat:
			"acquis": draw_texture_rect(plein, im, false)
			"cours":      # la couleur monte du bas de l'image, comme sous le pinceau
				draw_texture_rect(encre, im, false); var p := clampf(part, .02, 1.); var t := plein.get_size(); draw_texture_rect_region(plein, Rect2(im.position + Vector2(0, im.size.y * (1. - p)), Vector2(im.size.x, im.size.y * p)), Rect2(0, t.y * (1. - p), t.x, t.y * p))
			"ferme": draw_texture_rect(encre, im, false, Color(1, 1, 1, .38))
			_: draw_texture_rect(encre, im, false, Color(1, 1, 1, 1. if etat == "pret" else .82))
		if etat in ["acquis", "cours"]: draw_texture_rect(Habillage.matiere("rond_or"), R, false, Color(1, 1, 1, 1. if etat == "acquis" else .55 + .3 * sin(arbre._t * 4.)))
		else: draw_texture_rect(Habillage.matiere("rond_encre"), R, false, Color(1, 1, 1, .5 if etat == "ferme" else 1.))
		if etat == "pret": draw_arc(c, r + 5., 0, TAU, 64, Habillage.VERMILLON, 2.6, true)
		if eclat > 0.: draw_arc(c, r + (1. - eclat) * 50., 0, TAU, 48, Color(.95, .74, .25, eclat), 7. * eclat, true)
		if etat == "ferme": draw_texture_rect(Habillage.matiere("cadenas"), Rect2(c + Vector2(r * .42, r * .36), Vector2(30, 30)), false)
		if vole: draw_texture_rect(Habillage.matiere("sceau_" + ["rouge", "bleu"][1 - arbre.partie.moi]), Rect2(c + Vector2(r * .45, -r * 1.05), Vector2(34, 34)), false)

func preparer(p) -> void:
	partie = p; custom_minimum_size = Panneau.TAILLE; mouse_filter = Control.MOUSE_FILTER_IGNORE; var i := 0
	for v in Donnees.VOIES:
		var x := LARG * i; i += 1; var e := Habillage.entete(v, Donnees.VOIES[v], 32); e.position = Vector2(x + 14, 0); add_child(e)
	for k in Donnees.SAVOIRS:
		var d: Dictionary = Donnees.SAVOIRS[k]; var n := Noeud.new(); n.arbre = self; n.cle = k
		n.focus_mode = Control.FOCUS_NONE; n.flat = true; n.size = Vector2(98, 98); n.position = _place(k) - n.size / 2.
		for s in ["normal", "hover", "pressed", "disabled", "focus"]: n.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		n.mouse_entered.connect(func(): vise = k; _remplir_fiche(); Sons.ui("clic", -22., 1.6))
		n.pressed.connect(func(): _etudier(k)); add_child(n); noeuds[k] = n
		n.nom = Habillage.label(d.nom, 17, Habillage.ENCRE, Habillage.gras()); n.nom.custom_minimum_size.x = 170; n.nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; n.nom.position = Vector2(49 - 85, 102 if d.rang < 3 else 107); n.add_child(n.nom)
		n.bas = Habillage.pile(false, 0) as HBoxContainer; n.bas.alignment = BoxContainer.ALIGNMENT_CENTER; n.bas.custom_minimum_size.x = 170; n.bas.position = Vector2(49 - 85, 120 if d.rang < 3 else 125); n.add_child(n.bas)
	fiche = Habillage.support("feuille_b", .6, Color.WHITE, 26.); fiche.position = Vector2(LARG * 3. + 8., -6); fiche.custom_minimum_size = Vector2(Panneau.TAILLE.x - LARG * 3. - 2., Panneau.TAILLE.y + 10.); add_child(fiche)

func _place(k: String) -> Vector2:
	var d: Dictionary = Donnees.SAVOIRS[k]; return Vector2(LARG * (Donnees.VOIES.keys().find(d.voie) + .5) + (d.x - .5) * 172., HAUT + LIGNE * d.rang)
func _etudier(k: String) -> void:
	vise = k
	if noeuds[k].etat == "pret": Sons.ui("clic", -4.); partie.demander("rechercher", [k])
	elif noeuds[k].etat in ["cher", "ferme"]: Sons.ui("refus", -8.)
	_remplir_fiche()
func etat_de(k: String) -> String:
	var s: Dictionary = partie.etat[partie.moi]
	if k in s.savoirs: return "acquis"
	if s.recherche == k: return "cours"
	if not Donnees.ouvert(k, s.savoirs): return "ferme"
	return "pret" if s.recherche == "" and Donnees.peut_payer(s.res, Donnees.SAVOIRS[k].cout) else "cher"

## Remet les médaillons à jour sans les recréer : le survol de la souris n'est jamais perdu.
func maj() -> void:
	var s: Dictionary = partie.etat[partie.moi]; var o: Dictionary = partie.etat[1 - partie.moi]; var sg: String = str(s.res) + str(s.savoirs) + s.recherche + str(o.savoirs)
	if sg == _sig: return
	_sig = sg
	for k in noeuds:
		var n: Noeud = noeuds[k]; var e := etat_de(k)
		if e == "acquis" and n.etat != "acquis" and _t > .1: n.eclat = 1.
		n.etat = e; n.bas.modulate.a = 1. if e != "ferme" else .55; n.vole = k in o.savoirs and e != "acquis"; n.nom.modulate.a = 1. if e != "ferme" else .62
		for c in n.bas.get_children(): n.bas.remove_child(c); c.queue_free()
		if e == "acquis": n.bas.add_child(Habillage.label("acquis", 16, Habillage.SINOPLE, Habillage.italique()))
		elif e == "cours": n.bas.add_child(Habillage.label("à l'étude", 16, Habillage.VERMILLON, Habillage.italique()))
		else: n.bas.add_child(Habillage.cout(Donnees.SAVOIRS[k].cout, s.res if e != "ferme" else {}, 16))
	_remplir_fiche()

func _remplir_fiche() -> void:
	for c in fiche.get_children(): fiche.remove_child(c); c.queue_free()
	var d: Dictionary = Donnees.SAVOIRS[vise]; var s: Dictionary = partie.etat[partie.moi]; var e := etat_de(vise); var v := Habillage.pile(true, 7); fiche.add_child(v); var l := 292.
	var im := Habillage.dessin(Habillage.image(vise, -1, e == "ferme" or e == "cher" or e == "pret"), l, 236.); v.add_child(im)
	v.add_child(Habillage.para(d.nom, 34, Habillage.VERMILLON, l, Habillage.titre())); v.add_child(Habillage.para(d.aide, 19, Habillage.ENCRE, l)); v.add_child(Habillage.filet(l))
	v.add_child(Habillage.para("À voir : " + VISIBLE[vise], 17, Habillage.SEPIA, l, Habillage.italique()))
	for a in d.avant:
		var h := Habillage.pile(false, 6); var su: bool = a in s.savoirs; h.add_child(Habillage.dessin(Habillage.matiere("coche" if su else "cadenas"), 22)); h.add_child(Habillage.label(("" if su else "d'abord ") + Donnees.SAVOIRS[a].nom, 18, Habillage.SINOPLE if su else Habillage.VERMILLON, Habillage.gras())); v.add_child(h)
	if e != "acquis":
		var h := Habillage.pile(false, 8); h.add_child(Habillage.cout(d.cout, s.res, 20)); h.add_child(Habillage.label("%d s d'étude" % d.temps, 17, Habillage.SEPIA)); v.add_child(h)
	if vise in partie.etat[1 - partie.moi].savoirs and e != "acquis":
		var h := Habillage.pile(false, 6); h.add_child(Habillage.sceau(["rouge", "bleu"][1 - partie.moi], 30)); h.add_child(Habillage.para("L'ennemi le connaît : un espion peut te le rapporter.", 16, Habillage.CAMP[1 - partie.moi], l - 40.)); v.add_child(h)
	var esp := Habillage.espace(); esp.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(esp)
	match e:
		"acquis": var h := Habillage.pile(false, 8); h.add_child(Habillage.dessin(Habillage.matiere("coche"), 28)); h.add_child(Habillage.label("Acquis", 24, Habillage.SINOPLE, Habillage.gras())); v.add_child(h)
		"cours": v.add_child(Habillage.label("L'enlumineur est à l'œuvre…", 20, Habillage.VERMILLON, Habillage.italique()))
		"ferme": v.add_child(Habillage.para("Remonte la tige pour l'ouvrir.", 18, Habillage.SEPIA, l, Habillage.italique()))
		_:
			var b := Habillage.bouton("Étudier", func(): _etudier(vise)); b.disabled = e != "pret"; v.add_child(b)
			if s.recherche != "": v.add_child(Habillage.para("Une seule étude à la fois : %s d'abord." % Donnees.SAVOIRS[s.recherche].nom, 16, Habillage.VERMILLON, l))
			elif e == "cher": v.add_child(Habillage.para("Il te manque des ressources.", 16, Habillage.VERMILLON, l))

func _process(d: float) -> void:
	if not is_visible_in_tree(): return
	_t += d; maj(); var s: Dictionary = partie.etat[partie.moi]
	for k in noeuds:
		var n: Noeud = noeuds[k]; n.eclat = maxf(0., n.eclat - d * 1.1)
		if n.etat == "cours": n.part = 1. - s.reste / Donnees.SAVOIRS[k].temps
		n.queue_redraw()
	queue_redraw()

## Les branches sont des tiges : sèches tant qu'elles ne mènent à rien, feuillues dès que le savoir du dessus est acquis.
func _draw() -> void:
	for i in [1, 2]: draw_line(Vector2(LARG * i, 66), Vector2(LARG * i, Panneau.TAILLE.y - 8.), Color(Habillage.SEPIA, .28), 1.4)
	for k in noeuds:
		for a in Donnees.SAVOIRS[k].avant:
			var p := _place(a) + Vector2(0, 92); var q := _place(k) - Vector2(0, CLOU + 2.); var su: bool = noeuds[a].etat == "acquis"; var m := (p.y + q.y) / 2.; var pts := PackedVector2Array()
			if absf(p.x - q.x) > 4.: p = _place(a) + Vector2(signf(q.x - p.x) * CLOU * 1.05, CLOU * .5); m = p.y + 4.
			for i in 25: var u := i / 24.; pts.append(p.bezier_interpolate(Vector2(q.x if absf(p.x - q.x) > 4. else p.x, m), Vector2(q.x, m + 6.), q, u) + Vector2(sin(u * 9.) * 2., 0))
			draw_polyline(pts, Color(Habillage.ENCRE, .85 if su else .4), 6. if su else 3.4, true); draw_polyline(pts, Color("5f8440") if su else Color("b09468"), 3.2 if su else 1.6, true)
			if su:
				for i in range(4, 24, 5):
					var t := pts[i + 1] - pts[i - 1]; var cote := 1. if i % 2 == 0 else -1.; draw_set_transform(pts[i], t.angle() + cote * (1.05 + .08 * sin(_t * 1.6 + i)), Vector2.ONE * .36); draw_texture(Habillage.matiere("feuille_or" if i % 3 == 0 else "feuille_verte"), Vector2(-4, -30))
				draw_set_transform(Vector2.ZERO)
