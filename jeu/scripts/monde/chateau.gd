class_name Chateau extends Node3D
## Partie visible d'un château : enceinte, donjon et porte changent avec le niveau des remparts,
## et chaque savoir de siège ou de royaume ajoute quelque chose dans la cour ou sur les murs.
const TOUR := [5.2, 7.75, 10.45]          # sol des tours d'angle, par niveau
const PORTE := [4.6, 8.05, 9.55]          # sol des tours de la porte
var eq := 0; var niveau := 0; var enceinte: Node3D; var donjon: Node3D; var porte: Node3D; var foyer: OmniLight3D; var _torches := []
var marques: Node3D; var treb: Node3D; var _treb_t := 0.; var _acquis := []; var _murs := []; var _carte: Carte; var _belier: Node3D; var _t_belier := 0.; var ouvert := 0.
func preparer(e: int, carte: Carte) -> void:
	eq = e; _carte = carte; var c: Vector2 = Carte.CHATEAUX[e]; position = Vector3(c.x, 1.6, c.y); rotation.y = 0. if e == 0 else PI
	marques = Materiaux.modele("marques", e); Materiaux.options(marques, []); add_child(marques); changer(1)
	for d in [["foyer", 6.5, 0, 0], ["tonneau", 7.6, -6.6, .3], ["tonneau", 8.4, -6.2, 1.], ["caisse", 6.4, -7.1, .4], ["caisse", 5.6, 6.5, 1.1], ["coffre", -.6, 3.6, -PI / 2.], ["caisse", -1., -4.6, .2]]:
		var n := Materiaux.modele(d[0]); n.position = Vector3(d[1], 0, d[2]); n.rotation.y = d[3]; add_child(n)
	foyer = OmniLight3D.new(); foyer.light_color = Color(1, .58, .25); foyer.omni_range = 15.; foyer.light_energy = 2.; foyer.position = Vector3(6.5, 1.5, 0); add_child(foyer); add_child(Effets.flamme(Vector3(6.5, .1, 0)))
	for z in [-3.1, 3.1]:
		var l := OmniLight3D.new(); l.light_color = Color(1, .56, .22); l.omni_range = 13.; l.position = Vector3(20.6, 3.1, z); add_child(l); var f := Effets.flamme(l.position - Vector3(0, .3, 0), .6); add_child(f); var m := MeshInstance3D.new(); var c2 := CylinderMesh.new(); c2.top_radius = .07; c2.bottom_radius = .035; c2.height = 1.; c2.radial_segments = 6; c2.material = Materiaux.de("fer"); m.mesh = c2; m.position = l.position - Vector3(.25, .65, 0); m.rotation.z = -.5; add_child(m); _torches.append([l, f])
## Les torches de la porte s'allument à la tombée du jour.
func torches(nuit: float) -> void:
	for t in _torches: t[0].visible = nuit > .05; t[0].light_energy = nuit * (2.4 + .5 * sin(Time.get_ticks_msec() * .013 + t[0].position.z)); t[1].emitting = nuit > .05
func changer(n: int) -> void:
	niveau = n; var debout: bool = porte == null or porte.visible
	for x in [enceinte, donjon, porte]: if x: x.queue_free()
	enceinte = Materiaux.modele("enceinte_%d" % n, eq); add_child(enceinte); donjon = Materiaux.modele("donjon_%d" % n, eq); add_child(donjon)
	porte = Materiaux.modele("porte_%d" % n, eq); porte.position.x = Carte.RAYON_MUR * cos(PI / 8.); porte.visible = debout; add_child(porte); ouvrir(ouvert); _acquis = []
func ouvrir(k: float) -> void:
	ouvert = k
	for c in porte.find_children("battant*", "", true, false): c.rotation.y = (1. if c.name.ends_with("g") else -1.) * k * 1.35
## Montre ce que les savoirs acquis ajoutent au château.
func savoirs(l: Array, partie) -> void:
	if l == _acquis: return
	var neuf: Array = l.filter(func(s): return not s in _acquis); var premier: bool = _acquis.is_empty(); _acquis = l.duplicate(); Materiaux.options(marques, l)
	for n in _murs: n.queue_free()
	_murs = []
	var poser := func(m: String, p: Vector3, a := 0.) -> Node3D: var n := Materiaux.modele(m, eq); n.position = p; n.rotation.y = a; add_child(n); _murs.append(n); return n
	if "arcs" in l: for z in [-4., 4.]: poser.call("baliste", Vector3(17.9, PORTE[niveau - 1], z))
	if "feu" in l:
		for k: int in [0, 1, 2, 5, 6, 7]:
			var a: float = PI / 8. + k * PI / 4.; var r := 19. * (.97 if niveau == 1 else 1.); var q := Vector3(cos(a) * (r + 1.7), TOUR[niveau - 1] + 1.15, sin(a) * (r + 1.7))
			var v := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .42; c.bottom_radius = .16; c.height = .4; c.radial_segments = 8; c.material = Materiaux.de("fer"); v.mesh = c; v.position = q; add_child(v); _murs.append(v); var f := Effets.flamme(q + Vector3(0, .2, 0), 1.05, "gregeois" in l and k in [0, 7]); add_child(f); _murs.append(f)
	if "beliers" in l: poser.call("belier", Vector3(12.6, 0, -4.4), .12)
	if "trebuchet" in l:
		if not treb: treb = Materiaux.modele("trebuchet", eq); treb.position = Vector3(11.4, 0, 9.4); treb.rotation.y = -.06; treb.scale = Vector3.ONE * 1.12; add_child(treb)
		Materiaux.options(treb, l)
	var c := Carte.CHATEAUX[eq] as Vector2; var s := 1. if eq == 0 else -1.
	for d in [["beliers", 12.6, -4.4, 1.9, 1.1], ["trebuchet", 11.4, 9.4, 2.9, 1.5], ["comptoirs", 10.2, -7., 2.2, 1.1], ["lames", 7.4, 8.2, .9, .8], ["garde", 3.1, 2.7, .55, .55], ["garde", 3.1, -2.7, .55, .55]]:
		var id := "%s_%d_%d" % [d[0], eq, int(d[2])]
		if d[0] in l and not _carte.boites.has(id): _carte.ajouter_boite(id, c + Vector2(d[1], d[2]) * s, 0., d[3], d[4], -1, 3.)
	if premier: return
	for n in neuf:
		var q: Variant = {"beliers": Vector3(12.6, 1, -4.4), "trebuchet": Vector3(11.4, 2, 9.4), "gregeois": Vector3(14, 1, 7), "comptoirs": Vector3(10, 1, -7), "lames": Vector3(7.4, 1, 8), "oeil": Vector3(-14.4, 20, 0), "garde": Vector3(3.1, 1.5, 0), "maconnerie": Vector3(20, 1, 0), "arcs": Vector3(18, PORTE[niveau - 1], 0), "feu": Vector3(18, TOUR[niveau - 1], 7)}.get(n)
		if q != null: partie.effets.eclat_niveau(to_global(q), 2.2); partie.effets.poussiere(to_global(q), 12, 2.)
## Le trébuchet se tourne, lâche son contrepoids, et le boulet part du bout du bras.
func tirer(but: Vector3, partie) -> Vector3:
	if not treb: savoirs(partie.etat[eq].savoirs, partie)
	if not treb: return position + Vector3(0, 12, 0)
	var d := but - treb.global_position; treb.global_rotation.y = atan2(-d.z, d.x); var b := treb.find_child("bras*", true, false) as Node3D; var p := treb.find_child("poids*", true, false) as Node3D
	var w := create_tween(); w.tween_method(func(a: float): b.rotation.z = a; p.rotation.z = -a, .62, -1.75, .42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); w.tween_method(func(a: float): b.rotation.z = a; p.rotation.z = -a * .8, -1.75, -1.35, .5).set_trans(Tween.TRANS_ELASTIC); w.tween_interval(3.); w.tween_method(func(a: float): b.rotation.z = a; p.rotation.z = -a, -1.35, .62, 4.)
	Sons.ici("ecroulement", treb.global_position, -4., 1.5); return treb.global_position + Vector3(0, 9.5, 0)
## Un bélier roule devant la porte tant que des soldats la frappent.
func belier(camp: int) -> void:
	_t_belier = 3.5
	if not _belier: _belier = Materiaux.modele("belier", camp); _belier.rotation.y = PI; _belier.position = Vector3(21.6, 0, 0); add_child(_belier)
	var t := _belier.find_child("tronc*", true, false) as Node3D
	if t and not _belier.get_meta("frappe", false): _belier.set_meta("frappe", true); var w := t.create_tween(); w.tween_property(t, "position:x", -.7, .28).set_ease(Tween.EASE_OUT); w.tween_property(t, "position:x", .75, .14).set_ease(Tween.EASE_IN); w.tween_property(t, "position:x", 0., .3); w.tween_callback(_belier.set_meta.bind("frappe", false))
func _process(d: float) -> void:
	foyer.light_energy = 1.7 + .5 * sin(Time.get_ticks_msec() * .011) * sin(Time.get_ticks_msec() * .0047)
	if _belier: _t_belier -= d; if _t_belier <= 0. or not porte.visible: _belier.queue_free(); _belier = null
	if treb and _treb_t == 0.: _treb_t = 1.; var b := treb.find_child("bras*", true, false) as Node3D; b.rotation.z = .62; (treb.find_child("poids*", true, false) as Node3D).rotation.z = -.62
