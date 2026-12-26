class_name Bd extends Control
## La bande dessinée animée : trois planches posées sur une table. La main trace, le lavis coule, la caméra va de case en case.
## Tout dépend de l'horloge « t » : on peut donc sauter à n'importe quel moment (tests/cine.gd s'en sert pour les photos).
signal finie
const D := "res://ui/bd/"
const PAGE := Vector2(3200, 2240)
const ECART := 3560.            # d'une planche à la suivante, sur la table
const ENCRE := Color("20110a")
## Les cases. r : place dans la planche ; t : quand la main commence ; d : combien de temps on y reste ; c : point visé dans l'image ;
## z : grossissement au début et à la fin ; v : glissement ; f : dessins par seconde ; ar : va-et-vient.
const CASES := [
	{"n": "vallee", "p": 0, "r": Rect2(100, 100, 3000, 1000), "t": 1.4, "d": 7.6, "c": Vector2(.5, .35), "z": [1.0, 1.10], "v": Vector2(-60, 0)},
	{"n": "partage", "p": 0, "r": Rect2(100, 1140, 1380, 1000), "t": 9.0, "d": 7.2, "c": Vector2(.485, .5), "z": [1.0, 1.05], "v": Vector2(-14, 0), "f": 9., "nb": 7},
	{"n": "serment", "p": 0, "r": Rect2(1520, 1140, 1580, 1000), "t": 16.2, "d": 8.8, "c": Vector2(.5, .5), "z": [1.0, 1.10], "v": Vector2(0, 10), "f": 5., "ar": true},
	{"n": "veillee", "p": 1, "r": Rect2(100, 100, 1750, 1000), "t": 28.4, "d": 7.0, "c": Vector2(.5, .5), "z": [1.10, 1.0], "v": Vector2(0, 0), "f": 3.5, "ar": true},
	{"n": "vol", "p": 1, "r": Rect2(1890, 100, 1210, 1000), "t": 35.4, "d": 6.2, "c": Vector2(.47, .5), "z": [1.0, 1.04], "v": Vector2(-330, 0), "f": 12.},
	{"n": "accusation", "p": 1, "r": Rect2(100, 1140, 1750, 1000), "t": 41.6, "d": 7.4, "c": Vector2(.5, .5), "z": [1.0, 1.14], "v": Vector2(0, 0), "f": 6., "ar": true},
	{"n": "brisee", "p": 1, "r": Rect2(1890, 1140, 1210, 1000), "t": 49.0, "d": 8.2, "c": Vector2(.5, .56), "z": [1.0, 1.10], "v": Vector2(0, 0)},
	{"n": "enclume", "p": 2, "r": Rect2(100, 100, 1060, 1000), "t": 59.8, "d": 5.6, "c": Vector2(.42, .5), "z": [1.0, 1.06], "v": Vector2(0, 0), "f": 9.},
	{"n": "rouge", "p": 2, "r": Rect2(1200, 100, 930, 1000), "t": 65.4, "d": 7.4, "c": Vector2(.56, .54), "z": [1.0, 1.09], "v": Vector2(18, 0), "f": 4., "ar": true},
	{"n": "bleu", "p": 2, "r": Rect2(2170, 100, 930, 1000), "t": 67.4, "d": 5.4, "c": Vector2(.43, .54), "z": [1.0, 1.09], "v": Vector2(-18, 0), "f": 4., "ar": true},
	{"n": "murs", "p": 2, "r": Rect2(100, 1140, 1480, 1000), "t": 72.8, "d": 6.8, "c": Vector2(.47, .5), "z": [1.0, 1.06], "v": Vector2(26, 0), "f": 9., "nb": 7},
	{"n": "voleur", "p": 2, "r": Rect2(1620, 1140, 1480, 1000), "t": 79.6, "d": 9.0, "c": Vector2(.56, .52), "z": [1.0, 1.10], "v": Vector2(0, 0), "f": 3.5, "ar": true}]
## Les récitatifs (cartouches) : case, début, texte, coin (x, y en fraction de la case), largeur.
const RECITS := [
	["vallee", 2.6, "Autrefois, la vallée n'avait pas de murs.", Vector2(.03, .06), 1180],
	["partage", 9.9, "Deux peuples s'y partageaient le bois, la pierre, le fer et l'or : ceux du Couchant et ceux du Levant.", Vector2(.035, .04), 900],
	["serment", 17.2, "Un seul roi, Aldric, leur avait fait jurer de ne jamais se la disputer.", Vector2(.025, .04), 600],
	["veillee", 29.3, "L'hiver où Aldric mourut, il ne laissait ni fils ni fille.", Vector2(.03, .045), 760],
	["vol", 36.2, "Avant l'aube, la relique du serment avait disparu.", Vector2(.04, .045), 760],
	["brisee", 50.0, "Alors on brisa la couronne.", Vector2(.05, .05), 740],
	["brisee", 54.2, "Chacun repartit avec sa moitié.", Vector2(.33, .87), 790],
	["enclume", 60.6, "Et chacun reforgea la sienne.", Vector2(.24, .875), 770],
	["murs", 73.7, "On planta des pieux là où personne n'en avait jamais planté.", Vector2(.03, .04), 860],
	["voleur", 80.6, "Quant au voleur, plus personne ne le cherchait.", Vector2(.035, .045), 700]]
## Les bulles : case, début, fin, texte, centre, bout de la queue (fractions de la case), largeur, voix forte.
const BULLES := [
	["serment", 20.6, 99., "Ni frontière,\nni rempart.\nJamais.", Vector2(.80, .17), Vector2(.555, .40), 520, false],
	["accusation", 42.9, 99., "Rendez-la !", Vector2(.28, .13), Vector2(.225, .335), 470, true],
	["accusation", 45.0, 99., "C'est vous\nqui l'avez !", Vector2(.70, .15), Vector2(.775, .345), 500, true],
	["rouge", 68.6, 99., "La vallée est à nous.", Vector2(.40, .15), Vector2(.47, .36), 560, false],
	["bleu", 69.8, 99., "La vallée est à nous.", Vector2(.62, .15), Vector2(.52, .36), 560, false]]
## La caméra : quand elle arrive, où (case ou planche), marge, et temps du voyage.
const VOYAGE := [
	[0.0, "0", 1.35, 0.], [1.6, "vallee", 1.10, 2.2], [9.0, "partage", 1.07, 1.3], [16.2, "serment", 1.07, 1.2], [23.6, "0", 1.02, 1.8], [28.2, "veillee", 1.06, 2.4], [35.3, "vol", 1.08, 1.1], [41.4, "accusation", 1.06, 1.1],
	[49.0, "brisee", 1.07, 1.1], [56.0, "1", 1.02, 1.6], [59.8, "enclume", 1.07, 2.2], [65.6, "rouge+bleu", 1.04, 1.1], [72.7, "murs", 1.06, 1.2], [79.6, "voleur", 1.06, 1.1]]
const DUREE := 91.
static var J := {}
var t := 0.; var vitesse := 1.; var actif := true; var rappel := 0.      # petit rattrapage pour rester sur la musique
var table: Control; var cases := {}; var _grain: ImageTexture; var _son := []; var _voile := ColorRect.new(); var _secousse := 0.; var _fait := 0; var _dessus := []; var _images := {}

## À appeler tôt : lit les dessins en tâche de fond pour que rien n'accroche.
static func precharger() -> void: for f in _liste(): ResourceLoader.load_threaded_request(f)
static func _liste() -> Array:
	if J.is_empty(): J = JSON.parse_string(FileAccess.get_file_as_string(D + "planches.json"))
	var l := []
	for c in CASES:
		for f in ["ciel_" + J[c.n].ciel, "ciel_" + J[c.n].ciel + "_c"]: if not (D + f + (".jpg" if f.ends_with("_c") else ".png")) in l: l.append(D + f + (".jpg" if f.ends_with("_c") else ".png"))
		for p in J[c.n].plans: for i in J[c.n].plans[p].size(): l.append(D + "%s_%s_%d.png" % [c.n, p, i]); l.append(D + "%s_%s_%d_c.jpg" % [c.n, p, i])
	return l
func _tex(f: String) -> Texture2D:
	if not _images.has(f): _images[f] = ResourceLoader.load_threaded_get(D + f) if ResourceLoader.load_threaded_get_status(D + f) in [ResourceLoader.THREAD_LOAD_LOADED, ResourceLoader.THREAD_LOAD_IN_PROGRESS] else load(D + f)
	return _images[f]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; _liste()
	var b := FastNoiseLite.new(); b.frequency = .018; b.fractal_octaves = 5; b.seed = 4; _grain = ImageTexture.create_from_image(b.get_seamless_image(256, 256))
	table = Control.new(); table.mouse_filter = MOUSE_FILTER_IGNORE; add_child(table)
	var bois := TextureRect.new(); bois.texture = load("res://assets/textures/dark_wooden_planks/couleur.jpg"); bois.stretch_mode = TextureRect.STRETCH_TILE; bois.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bois.position = Vector2(-1500, -1200) / 1.6; bois.size = Vector2(ECART * 3 + 3000, 4800) / 1.6; bois.scale = Vector2.ONE * 1.6; bois.modulate = Color(.42, .33, .27); table.add_child(bois)
	for i in 3: var f := Feuille.new(); f.position = Vector2(ECART * i, 0); f.size = PAGE; f.pivot_offset = PAGE / 2.; f.rotation = [-.012, .010, -.006][i]; f.numero = i; table.add_child(f)
	for c in CASES: _case(c)
	for r in RECITS: var e := Cartouche.new(); e.regler(r[2], r[4]); _poser_sur(r[0], e, r[3]); _dessus.append([e, r[1], 1e9])
	for q in BULLES: var e := Bulle.new(); e.regler(q[3], q[6], q[7], (q[5] - q[4]) * _rect(q[0]).size); _poser_sur(q[0], e, q[4]); _dessus.append([e, q[1], q[2]])
	var ch := TextureRect.new(); var g := Gradient.new(); g.set_color(0, Color(1, .86, .62, .10)); g.set_color(1, Color(.03, .015, .01, .86)); g.add_point(.45, Color(.4, .2, .08, .0)); var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .46); gt.fill_to = Vector2(1.08, 1.0); ch.texture = gt; ch.set_anchors_preset(PRESET_FULL_RECT); ch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ch.mouse_filter = MOUSE_FILTER_IGNORE; add_child(ch); ch.set_meta("bougie", true); _bougie = ch
	_voile.color = Color(.02, .012, .01, 1); _voile.set_anchors_preset(PRESET_FULL_RECT); _voile.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_voile); _sons(); _poser()
var _bougie: TextureRect
static func _rect(n: String) -> Rect2:
	for c in CASES: if c.n == n: return Rect2(c.r.position + Vector2(ECART * c.p, 0), c.r.size)
	return Rect2()
func _poser_sur(n: String, e: Control, k: Vector2) -> void: var r := _rect(n); table.add_child(e); e.position = r.position + r.size * k
func _case(c: Dictionary) -> void:
	var b := Control.new(); b.clip_contents = true; b.mouse_filter = MOUSE_FILTER_IGNORE; var r := _rect(c.n); b.position = r.position; b.size = r.size; table.add_child(b); var plans := []; var j: Dictionary = J[c.n]
	plans.append(_plan(b, "ciel", [[0, 0, 1800, 900]], ["ciel_" + j.ciel])); for p in j.plans: plans.append(_plan(b, p, j.plans[p], range(j.plans[p].size()).map(func(i): return "%s_%s_%d" % [c.n, p, i])))
	var fx := Vie.new(); fx.genre = c.n; fx.taille = r.size; b.add_child(fx); var t2 := Trait.new(); t2.position = r.position; t2.size = r.size; t2.graine = c.n.hash() % 97; table.add_child(t2); cases[c.n] = {"def": c, "plans": plans, "fx": fx, "bord": t2, "boite": b}
func _plan(b: Control, nom: String, boites: Array, fichiers: Array) -> Dictionary:
	var x := TextureRect.new(); x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; x.mouse_filter = MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/planche.gdshader"); m.set_shader_parameter("grain", _grain); x.material = m; b.add_child(x); return {"nom": nom, "n": x, "m": m, "b": boites, "f": fichiers, "i": -1}
func _process(d: float) -> void:
	if not actif: return
	t += d * vitesse + rappel; rappel = 0.; _secousse = maxf(0., _secousse - d * 2.4)
	while _fait < _son.size() and _son[_fait][0] <= t:
		if t - _son[_fait][0] < .4: _son[_fait][1].call()
		_fait += 1
	_poser()
	if t >= DUREE: actif = false; finie.emit()
static func pas(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)
static func rebond(x: float) -> float: x = clampf(x, 0., 1.); return 1. + 2.70158 * pow(x - 1., 3.) + 1.70158 * pow(x - 1., 2.)
## Où regarde la caméra à l'instant t : centre et grossissement.
func _vue(quoi: String, marge: float) -> Vector3:
	var r := Rect2(ECART * int(quoi), 0, PAGE.x, PAGE.y) if quoi.is_valid_int() else _rect(quoi.get_slice("+", 0))
	if "+" in quoi: r = r.merge(_rect(quoi.get_slice("+", 1)))
	return Vector3(r.get_center().x, r.get_center().y, minf(size.x / (r.size.x * marge), size.y / (r.size.y * marge)))
func _poser() -> void:
	var v := _vue(VOYAGE[0][1], VOYAGE[0][2])
	for k in range(1, VOYAGE.size()):
		if t < VOYAGE[k][0]: break
		var w := _vue(VOYAGE[k][1], VOYAGE[k][2]); var x := pas(0., 1., (t - VOYAGE[k][0]) / VOYAGE[k][3]); var creux := sin(x * PI) * .10 * minf(1., Vector2(v.x - w.x, v.y - w.y).length() / 2600.); v = Vector3(lerpf(v.x, w.x, x), lerpf(v.y, w.y, x), exp(lerpf(log(v.z), log(w.z), x)) * (1. - creux))
	if t > 86.: var x := pas(86., 90.6, t); var r := _rect("voleur"); var but := r.position + r.size * Vector2(.63, .45); v = Vector3(lerpf(v.x, but.x, pas(0., .7, x)), lerpf(v.y, but.y, pas(0., .7, x)), v.z * exp(x * x * 1.9))      # on entre dans l'ombre du capuchon
	v.z *= 1. + .006 * sin(t * .7); table.scale = Vector2.ONE * v.z; table.rotation = .0035 * sin(t * .31) + _secousse * .006 * sin(t * 71.); var o := Vector2(v.x, v.y) + Vector2(sin(t * 63.), cos(t * 57.)) * _secousse * 16.; table.position = size / 2. - (o * v.z).rotated(table.rotation)
	_voile.color.a = maxf(1. - pas(.1, 1.7, t), pas(88.6, 90.6, t)); _bougie.modulate.a = .9 + .1 * sin(t * 7.) * sin(t * 3.1)
	for n in cases: _animer(cases[n])
	for e in _dessus: var k := t - float(e[1]); e[0].visible = k > 0. and t < e[2]; if e[0].visible: e[0].avancer(k)
func _animer(k: Dictionary) -> void:
	var c: Dictionary = k.def; var u: float = t - c.t; k.bord.visible = u > -.5; var r0 := _rect(c.n); var ec := Rect2(table.position + r0.position * table.scale.x, r0.size * table.scale.x)
	if k.bord.visible: k.bord.avance = pas(-.5, .7, u); k.bord.queue_redraw()
	k.boite.visible = u > 0. and ec.intersects(Rect2(-60, -60, size.x + 120, size.y + 120)); if not k.boite.visible: return
	var R: Vector2 = c.r.size; var x := clampf(u / (c.d + 1.5), 0., 1.); var s0 := maxf(R.x / 1600., R.y / 900.) * 1.05; var trace := pas(0., 1.7, u) ; var lavis := pas(.75, 3.0, u); var eclat := 0.; var lu := Color(1, .8, .5, 0.)
	match c.n:
		"accusation": for e in [43.0, 45.1]: eclat = maxf(eclat, .5 * (1. - clampf((t - e) / .22, 0., 1.)) if t > e else 0.)
		"brisee": eclat = .85 * (1. - clampf((t - 52.6) / .30, 0., 1.)) if t > 52.6 else 0.
		"veillee": lu = Color(1, .55, .2, .10 + .07 * sin(t * 9.) * sin(t * 4.3))
		"enclume": lu = Color(1, .45, .12, .05 + .32 * exp(-fposmod(u - .42, 1.) * 5.))
		"serment": lu = Color(1, .8, .4, .10 + .10 * sin(t * 1.4))
		"voleur": lu = Color(1, .5, .2, .02 + .02 * sin(t * 5.))
	for q in k.plans:
		var prof: float = {"ciel": .35, "fond": 1., "loin": 1., "pres": 1.5, "banniere": .9}.get(q.nom, 1.22); var z: float = 1. + (lerpf(c.z[0], c.z[1], x) - 1.) * prof; var i := 0; var n: int = q.b.size(); var dec: Vector2 = c.v * (x - .5) * prof
		if n > 1:
			if not c.get("ar", false): n = mini(n, c.get("nb", n))
			i = int(u * c.get("f", 8.)); i = posmod(i, n * 2 - 2) if c.get("ar", false) else posmod(i, n); if c.get("ar", false) and i >= n: i = n * 2 - 2 - i
		var rot := 0.; var ici := Vector2.ZERO
		match c.n + "." + q.nom:
			"vallee.ciel": dec.x -= u * 14.
			"vol.fuyard": dec.x = (x - .5) * 210.
			"vol.ciel": dec.x *= .4
			"accusation.a": ici.x = -60. * (1. - rebond(u / .7)) + 16. * _coup(43.0)
			"accusation.b": ici.x = 60. * (1. - rebond((u - .2) / .7)) - 16. * _coup(45.1)
			"rouge.roi": ici.x = -260. * (1. - pas(0., 1.1, u))
			"bleu.roi": ici.x = 260. * (1. - pas(0., 1.1, u))
			"brisee.epee": ici.y = -900. * (1. - pow(clampf((t - 52.1) / .5, 0., 1.), 2.)) + 12. * sin((t - 52.6) * 60.) * exp(-(t - 52.6) * 9.) * float(t > 52.6)
			"brisee.g": var o := rebond((t - 52.62) / .9) if t > 52.62 else 0.; ici = Vector2(-92, 22) * o; rot = -.13 * o
			"brisee.d": var o := rebond((t - 52.62) / .9) if t > 52.62 else 0.; ici = Vector2(92, 26) * o; rot = .15 * o
			"voleur.voleur": ici.y = 26. * (1. - pas(0., 2.5, u))
		if q.i != i: q.i = i; q.n.texture = _tex(q.f[i] + ".png"); q.m.set_shader_parameter("couleur", _tex(q.f[i] + "_c.jpg"))
		var b: Array = q.b[i]; var L := Vector2(1800 if q.nom == "ciel" else 1600, 900); var s := s0 * z; var cc := Vector2(c.c.x, c.c.y) * Vector2(1600, 900)
		if q.nom == "ciel": cc = Vector2(900, 450) + (cc - Vector2(800, 450)) * .5; s = s0 * (1. + (z - 1.) * .5) * 1.02
		var demi := R / 2. / s; cc = Vector2(clampf(cc.x, minf(demi.x, L.x / 2.), maxf(L.x - demi.x, L.x / 2.)), clampf(cc.y, minf(demi.y, 450.), maxf(900. - demi.y, 450.)))
		var place := cc - dec / s0
		if q.nom in ["ciel", "fond", "loin", "pres", "banniere"]: place = Vector2(clampf(place.x, minf(demi.x, L.x / 2.), maxf(L.x - demi.x, L.x / 2.)), clampf(place.y, minf(demi.y, 450.), maxf(900. - demi.y, 450.)))
		q.n.position = R / 2. + (Vector2(b[0], b[1]) - place) * s + ici; q.n.size = Vector2(b[2] - b[0], b[3] - b[1]) * s; q.n.pivot_offset = q.n.size * Vector2(.5, .9); q.n.rotation = rot
		var premier: bool = q.nom in ["ciel", "fond", "loin", "banniere"]; q.m.set_shader_parameter("boite", Vector4(b[0] / L.x, b[1] / L.y, (b[2] - b[0]) / L.x, (b[3] - b[1]) / L.y)); q.m.set_shader_parameter("trace", trace if premier else pas(.35, 1.9, u)); q.m.set_shader_parameter("lavis", lavis if premier else pas(1.1, 3.1, u)); q.m.set_shader_parameter("tremble", float(int(t * 7.) % 5) * .137); q.m.set_shader_parameter("lueur", lu); q.m.set_shader_parameter("eclat", eclat)
	k.fx.t = t; k.fx.u = u; k.fx.force = pas(1.2, 2.6, u); k.fx.queue_redraw()
func _coup(a: float) -> float: return exp(-(t - a) * 4.) * float(t > a)
## Aller directement à un moment (photos, essais).
func aller(x: float) -> void: t = x; _fait = _son.filter(func(s): return s[0] <= x).size(); _poser()
func _sons() -> void:
	var f := func(a: float, n: String, db := -8., h := 1.) -> void: _son.append([a, func(): Sons.ui(n, db, h * randf_range(.95, 1.05))])
	for c in CASES: f.call(c.t, "plume", -13.)
	for i in 5: f.call(9.0 + 1.3 + i * .778, "hache", -15. + (i % 2) * 2.)
	for i in 6: f.call(36.4 + i * .333, "pas", -13., 1.1)
	for i in 6: f.call(38.4 + i * .333, "pas", -16. - i, 1.1)
	f.call(42.95, "choc_chair", -14., .7); f.call(45.05, "choc_chair", -13., .65); f.call(52.35, "epee", -8., .8); f.call(52.6, "choc_metal", -2., .62); f.call(52.62, "ecroulement", -16., 1.3); f.call(53.0, "piece", -9., .7)
	for i in 5: f.call(60.22 + i * 1., "choc_metal", -9., .9)
	for i in 6: f.call(72.8 + 1.0 + i * .778, "hache", -15., .8)
	_son.append([52.6, func(): _secousse = 1.]); for a in [42.95, 45.05]: _son.append([a, func(): _secousse = .5])
	for i in 5: _son.append([60.22 + i, func(): _secousse = .22])
	_son.sort_custom(func(a, b): return a[0] < b[0])

## Une feuille de vélin : bord rongé, ombre portée, tranche-file.
class Feuille extends Control:
	var numero := 0
	func _draw() -> void:
		var g := RandomNumberGenerator.new(); g.seed = 31 + numero; var h := Bd.PAGE / 2.; var pts := PackedVector2Array(); var uv := PackedVector2Array()
		for cote in 4:
			for i in 34:
				var k := i / 34.; var q: Vector2 = [Vector2(-h.x + 2. * h.x * k, -h.y), Vector2(h.x, -h.y + 2. * h.y * k), Vector2(h.x - 2. * h.x * k, h.y), Vector2(-h.x, h.y - 2. * h.y * k)][cote]; q += Vector2(g.randf_range(-7, 7), g.randf_range(-7, 7)); pts.append(q + h); uv.append((q + h) / (2. * h))
		for i in 7:
			var o := PackedVector2Array()
			for q in pts: o.append((q - h) * (1. + .006 * i) + h + Vector2(16, 26))
			draw_colored_polygon(o, Color(.02, .01, .0, .10))
		draw_colored_polygon(pts, Color(1, .985, .95), uv, Habillage.matiere("page")); pts.append(pts[0]); draw_polyline(pts, Color(.45, .30, .16, .55), 5., true)
		draw_string(Habillage.titre(), Vector2(h.x - 60, h.y * 2. - 28), ["I", "II", "III"][numero], HORIZONTAL_ALIGNMENT_CENTER, 120, 54, Color(Bd.ENCRE, .8))
## Le bord d'une case, tracé à main levée.
class Trait extends Control:
	var avance := 0.; var graine := 1
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if avance <= 0.: return
		var g := RandomNumberGenerator.new(); g.seed = graine; var s := size; var co := [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y), Vector2.ZERO]
		for tour in 2:
			var pts := PackedVector2Array(); var ph := g.randf() * 9.; var ep := 13. if tour == 0 else 7.
			for c in 4: for i in 25: var k := i / 24.; var p: Vector2 = co[c].lerp(co[c + 1], k); var n := Vector2(-(co[c + 1] - co[c]).y, (co[c + 1] - co[c]).x).normalized(); pts.append(p + n * (sin(k * 9. + ph + c * 2.) * 2.2 + sin(k * 23. + ph) * 1.1 + tour * 3.))
			var nb := int(pts.size() * avance)
			for c in 4:
				if nb < c * 25 + 2: break
				var bout := pts.slice(c * 25, mini(nb, c * 25 + 25)); if bout.size() > 1: draw_polyline(bout, Bd.ENCRE, ep, true); draw_circle(bout[0], ep / 2., Bd.ENCRE)
## Le cartouche du récit : papier crème, double filet, première lettre rouge.
class Cartouche extends Control:
	var l: RichTextLabel; var n := 0
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func regler(x: String, larg: float) -> void:
		n = x.length(); l = RichTextLabel.new(); l.bbcode_enabled = true; l.fit_content = true; l.scroll_active = false; l.mouse_filter = MOUSE_FILTER_IGNORE; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.position = Vector2(34, 20); l.size = Vector2(larg - 68, 10); l.custom_minimum_size.x = larg - 68
		l.add_theme_font_override("normal_font", Habillage.texte_()); l.add_theme_font_size_override("normal_font_size", 50); l.add_theme_color_override("default_color", Bd.ENCRE); l.add_theme_constant_override("line_separation", -2)
		l.text = "[color=#9c2b1c][font=res://ui/polices/Z003-MediumItalic.otf][font_size=78]%s[/font_size][/font][/color]%s" % [x[0], x.substr(1)]; add_child(l); size.x = larg
	func avancer(k: float) -> void: size.y = l.get_content_height() + 44.; modulate.a = smoothstep(0., .35, k); l.visible_ratio = clampf((k - .15) * 34. / n, 0., 1.); queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); draw_rect(Rect2(r.position + Vector2(9, 11), r.size), Color(.1, .05, .02, .4)); draw_rect(r, Color("f7ecd2")); var p := PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 2), r.size + Vector2(1, -1), Vector2(-1, r.size.y), Vector2.ZERO]); draw_polyline(p, Bd.ENCRE, 7., true); draw_rect(r.grow(-11.), Color(Color("9c2b1c"), .55), false, 2.5, true)
## Une bulle dessinée à la plume ; voix forte : bord en éclats.
class Bulle extends Control:
	var l := Label.new(); var queue := Vector2.ZERO; var fort := false; var demi := Vector2.ONE; var n := 1
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func regler(x: String, larg: float, f: bool, q: Vector2) -> void:
		fort = f; queue = q; n = x.length(); l.text = x; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_override("font", Habillage.gras() if f else Habillage.texte_()); l.add_theme_font_size_override("font_size", 74 if f else 56); l.add_theme_color_override("font_color", Bd.ENCRE); l.add_theme_constant_override("line_spacing", -4); add_child(l); var z := (Habillage.gras() if f else Habillage.texte_()).get_multiline_string_size(x, HORIZONTAL_ALIGNMENT_CENTER, -1, 74 if f else 56) + Vector2(8, 0); l.size = z; l.position = -z / 2.; demi = z / 2. * Vector2(1.16, 1.22) + Vector2(44, 30)
	func avancer(k: float) -> void: scale = Vector2.ONE * Bd.rebond(k / .38); l.visible_ratio = clampf((k - .12) * 30. / n, 0., 1.); queue_redraw()
	func _draw() -> void:
		var pts := PackedVector2Array(); var dir := queue.normalized(); var a0 := dir.angle(); var N := 96
		for i in N:
			var a := a0 + TAU * i / N; var u := Vector2(cos(a), sin(a)); var q := pow(pow(absf(u.x), 2.6) + pow(absf(u.y), 2.6), -1. / 2.6); var r := u * q * demi
			if fort: r *= 1. + (.13 if i % 6 < 3 else -.01) * (.7 + .5 * sin(i * 1.7))
			else: r *= 1. + .012 * sin(a * 7.)
			if i <= 3 or i >= N - 3: continue
			pts.append(r)
		pts.append(queue); var o := PackedVector2Array(); for p in pts: o.append(p + Vector2(10, 13))
		draw_colored_polygon(o, Color(.1, .05, .02, .32)); draw_colored_polygon(pts, Color("fbf4e2")); pts.append(pts[0]); draw_polyline(pts, Bd.ENCRE, 9. if fort else 6.5, true)
## Ce qui vit devant le dessin : oiseaux, copeaux, neige, étincelles, brume, éclats.
class Vie extends Control:
	var genre := ""; var taille := Vector2.ONE; var t := 0.; var u := 0.; var force := 0.
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _h(i: int, k := 0) -> float: return fposmod(sin(i * 12.9898 + k * 78.233) * 43758.5453, 1.)
	func _draw() -> void:
		if force <= 0.: return
		var e := Color(Bd.ENCRE, force); var S := taille
		match genre:
			"vallee":
				for i in 7: var p := Vector2(S.x * (.42 + .012 * u) + (i % 2 * 2 - 1) * int((i + 1) / 2.) * 58., S.y * (.19 - .006 * u) + int((i + 1) / 2.) * 26. + sin(t * 1.3 + i) * 6.); var b := sin(t * 8. + i * .7) * 15.; draw_polyline(PackedVector2Array([p + Vector2(-30, -b), p + Vector2(-13, -6 - b * .3), p, p + Vector2(13, -6 - b * .3), p + Vector2(30, -b)]), e, 5.5, true)
			"partage": for k in 2: for i in 9: var f := fposmod(u - .5 + k * .35, .778); var v := Vector2(_h(i, k) - .5, -.4 - _h(i, k + 5) * .8) * 520.; _grain_(Vector2(S.x * (.30 if k == 0 else .66), S.y * .55) + v * f + Vector2(0, 900. * f * f), 9. * (1. - f), Color("d9b06a"), e)
			"serment":
				var c := Vector2(S.x * .5, S.y * .165)
				for i in 18: var a := TAU * i / 18. + t * .10; var l := (.62 + .38 * _h(i)) * S.x * .30; draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * 95., c + Vector2.from_angle(a - .035) * l, c + Vector2.from_angle(a + .035) * l]), Color(1, .86, .45, .20 * force * (.6 + .4 * sin(t * 2. + i))))
				for i in 26: var f := fposmod(t * .16 + _h(i), 1.); _etoile(c + Vector2((_h(i, 2) - .5) * S.x * .5, (_h(i, 3) - .3) * S.y * .5 - f * 130.), 13. * sin(f * PI), Color(1, .9, .55, .9 * force))
			"veillee", "vol", "accusation", "brisee":
				var vent: float = {"veillee": .15, "vol": -1.5, "accusation": .9, "brisee": .35}[genre]; var nb: int = {"veillee": 70, "vol": 110, "accusation": 34, "brisee": 26}[genre]
				for i in nb: var p := _h(i, 4) * .7 + .5; var f := fposmod(_h(i) + t * (.10 + .09 * p), 1.); var q := Vector2(fposmod(_h(i, 1) + vent * t * .16 * p + sin(t * .8 + i) * .01, 1.) * S.x, f * S.y * 1.06 - 20.); draw_circle(q, 7.5 * p, Color(Bd.ENCRE, .5 * force)); draw_circle(q, 6. * p, Color(.97, .96, .93, .96 * force))
				if genre == "vol": for i in 9: var y := S.y * (.32 + .55 * _h(i, 7)); var x := fposmod(_h(i, 8) - t * (.9 + _h(i)), 1.3) * S.x; draw_line(Vector2(x, y), Vector2(x + 190. + 150. * _h(i), y), Color(Bd.ENCRE, .55 * force), 4., true)
				if genre == "accusation": for k in 2: var d: float = t - [43.0, 45.1][k]; if d > 0. and d < .5: for i in 14: var a := TAU * i / 14. + k; var c := Vector2(S.x * [.40, .62][k], S.y * .47); draw_line(c + Vector2.from_angle(a) * (150. + d * 700.), c + Vector2.from_angle(a) * (330. + d * 1100.), Color(Bd.ENCRE, 1. - d * 2.), 9., true)
				if genre == "brisee" and t > 52.6: var d := t - 52.6; for i in 34: var a := -PI * _h(i, 3); var v := Vector2.from_angle(a) * (500. + 900. * _h(i, 4)); var q := Vector2(S.x * .5, S.y * .62) + v * d + Vector2(0, 1500. * d * d); _etoile(q, 24. * (1. - d / 1.4), Color(1, .84, .4)); _grain_(q + Vector2(30, 14) * _h(i, 9), 11. * float(i % 3 == 0) * (1. - d / 1.4), Color("d8a53a"), e)
			"enclume": 
				var f := fposmod(u - .42, 1.); var c := Vector2(S.x * .70, S.y * .62)
				if u > .42: for i in 44: var a := -PI * (.06 + .88 * _h(i, int(u - .42))); var v := Vector2.from_angle(a) * (380. + 1100. * _h(i, 6)); var q := c + v * f + Vector2(0, 1500. * f * f); var w := v + Vector2(0, 3000. * f); if f < .75: draw_line(q, q - w * .035, Color(1, .55 + .4 * _h(i), .15, 1. - f / .75), 7. * (1. - f))
				for i in 16: var g := fposmod(t * .22 + _h(i), 1.); draw_circle(Vector2(S.x * (.3 + .6 * _h(i, 2)) + sin(t * 2. + i) * 20., S.y * (1. - g)), 5. * (1. - g), Color(1, .55, .18, (1. - g) * force))
			"murs": for k in 2: for i in 7: var f := fposmod(u - .5 + k * .33, .778); var v := Vector2(_h(i, k) - .5, -.3 - _h(i, k + 5) * .7) * 400.; _grain_(Vector2(S.x * [.31, .76][k], S.y * .56) + v * f + Vector2(0, 800. * f * f), 8. * (1. - f), Color("d9a868"), e)
			"voleur":
				for i in 7: var p := Vector2(fposmod(_h(i) + t * .012 * (1. + _h(i, 2)), 1.3) * S.x - S.x * .15, S.y * (.50 + .42 * _h(i, 1))); for j in 5: draw_circle(p + Vector2((j - 2) * 120., sin(j * 2.1) * 18.), 90. - 18. * absf(j - 2), Color(.72, .78, .92, .035 * force))
				for i in 40: var p := _h(i, 4) * .7 + .4; var f := fposmod(_h(i) + t * .07 * p, 1.); var q := Vector2(fposmod(_h(i, 1) + t * .02 * p, 1.) * S.x, f * S.y); draw_circle(q, 5. * p, Color(.95, .96, 1., .85 * force))
	func _grain_(p: Vector2, r: float, c: Color, e: Color) -> void: if r > .5: draw_circle(p, r + 3., e); draw_circle(p, r, Color(c, e.a))
	func _etoile(p: Vector2, r: float, c: Color) -> void: if r > 2.: draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * .22, -r * .22), p + Vector2(r, 0), p + Vector2(r * .22, r * .22), p + Vector2(0, r), p + Vector2(-r * .22, r * .22), p + Vector2(-r, 0), p + Vector2(-r * .22, -r * .22)]), c)
