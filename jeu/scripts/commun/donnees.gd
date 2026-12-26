extends Node
## Réglages du jeu : coûts, unités, savoirs. Tout l'équilibrage se fait ici.

const RES := ["bois", "pierre", "fer", "or"]
const NOM_RES := {"bois": "Bois", "pierre": "Pierre", "fer": "Fer", "or": "Or"}
const COUL_RES := {"bois": Color("c08a55"), "pierre": Color("b9bdc2"), "fer": Color("d2825a"), "or": Color("f3c64a")}
const COUL_EQ := [Color("9c2f1c"), Color("27528f")]
const COUL_EQ_UI := [Color("f0714a"), Color("6aa6f5")]
const NOM_EQ := ["Couronne rouge", "Couronne bleue"]
const DEPART := {"bois": 130, "pierre": 90, "fer": 25, "or": 35}

const POSES := {
	"etendard": {"nom": "Étendard", "cout": {"bois": 40, "pierre": 20}, "pv": 160.0, "aide": "Étend ta frontière et exploite les gisements autour"},
	"piege": {"nom": "Piège à pieux", "cout": {"bois": 15, "fer": 10}, "pv": 1.0, "aide": "Presque invisible pour l'ennemi, blesse et immobilise"},
	"palissade": {"nom": "Palissade", "cout": {"bois": 15}, "pv": 190.0, "aide": "Bloque un passage"},
	"tour_guet": {"nom": "Tour de guet", "cout": {"bois": 60, "pierre": 50}, "pv": 320.0, "aide": "Tire sur les ennemis et repère les espions"}}

## Le domaine. Rendement : ce que rapporte un ouvrier en une minute ; moitié plus sur les filons riches.
const OUVRIERS_DEPART := 3
const PLACES_OUVRIERS := [6, 9, 12]      # selon le niveau des remparts
const RENDEMENT := {"bois": 68.0, "pierre": 48.0, "fer": 46.0, "or": 48.0}
const EXPLOITATION := {"postes": [2, 3, 4], "rendement": [1.0, 1.3, 1.65], "charge": [70.0, 110.0, 160.0], "stock": [140.0, 220.0, 320.0],
	"nom": {"bois": ["Coupe de bois", "Scierie", "Grande scierie"], "pierre": ["Carrière", "Carrière à grue", "Maison des tailleurs"], "fer": ["Trou de mine", "Mine étayée", "Mine et fonderie"], "or": ["Orpaillage", "Mine d'or", "Hôtel des monnaies"]},
	"prix": {"bois": [{"bois": 50, "pierre": 40}, {"pierre": 110, "fer": 50}], "pierre": [{"bois": 80, "or": 20}, {"bois": 140, "fer": 60}],
		"fer": [{"bois": 80, "pierre": 30}, {"bois": 120, "pierre": 110}], "or": [{"bois": 80, "pierre": 60}, {"bois": 130, "pierre": 130, "fer": 60}]}}
const RAYON_ETENDARD := 17.0
const RAYON_CHATEAU := 25.0

const UNITES := {
	"lancier": {"nom": "Guerrier", "cout": {"bois": 15, "fer": 15, "or": 15}, "pv": 90.0, "degats": 13.0, "portee": 2.5, "cadence": 1.25, "vitesse": 4.6, "place": 1, "aide": "Solide, tient la ligne et casse les portes"},
	"archer": {"nom": "Archer", "cout": {"bois": 25, "or": 25}, "pv": 55.0, "degats": 11.0, "portee": 17.0, "cadence": 2.0, "vitesse": 4.5, "place": 1, "aide": "Frappe de loin, fragile de près"},
	"espion": {"nom": "Espion", "cout": {"or": 50}, "pv": 45.0, "degats": 0.0, "portee": 0.0, "cadence": 9.0, "vitesse": 4.1, "place": 0, "aide": "S'infiltre dans le château ennemi et rapporte un savoir"},
	"ouvrier": {"nom": "Ouvrier", "cout": {"bois": 25, "or": 10}, "pv": 45.0, "degats": 0.0, "portee": 0.0, "cadence": 9.0, "vitesse": 3.7, "place": 0, "aide": "Récolte tout seul dans ton domaine"},
	"charrette": {"nom": "Charrette", "cout": {}, "pv": 110.0, "degats": 0.0, "portee": 0.0, "cadence": 9.0, "vitesse": 3.5, "place": 0, "aide": "Porte la récolte au château"}}
const SOLDATS := ["lancier", "archer"]
## Le nom d'un soldat change avec son grade, comme son allure.
const TITRES := {"lancier": ["Guerrier", "Spadassin", "Chevalier"], "archer": ["Archer", "Arbalétrier", "Maître arbalétrier"]}
const MURS := ["Palissade de bois", "Enceinte de pierre", "Forteresse royale"]
const GRADES := [{}, {"fer": 70, "or": 70}, {"fer": 150, "or": 160}]
const REMPARTS := [{}, {"pierre": 170, "bois": 90}, {"pierre": 300, "fer": 110, "or": 80}]
const PV_PORTE := [650.0, 1300.0, 2200.0]
const PV_DONJON := 2200.0
const PLACES := [10, 14, 18]

## L'arbre des savoirs. « avant » : ce qu'il faut déjà connaître. « x » : place dans la branche (0 gauche, .5 centre, 1 droite).
const VOIES := {"Forge": "Force du souverain et des soldats", "Siège": "Murs, archers et machines", "Royaume": "Terrain, richesse et ruse"}
const SAVOIRS := {
	"lames": {"nom": "Lames trempées", "voie": "Forge", "rang": 0, "x": .5, "avant": [], "cout": {"fer": 40, "or": 40}, "temps": 15.0, "aide": "+25 % de dégâts pour toi et tes troupes"},
	"cottes": {"nom": "Cottes de mailles", "voie": "Forge", "rang": 1, "x": 0., "avant": ["lames"], "cout": {"fer": 80, "or": 60}, "temps": 22.0, "aide": "+30 % de vie pour toi et tes troupes"},
	"souffle": {"nom": "Souffle long", "voie": "Forge", "rang": 1, "x": 1., "avant": ["lames"], "cout": {"fer": 50, "or": 60}, "temps": 22.0, "aide": "Ton endurance revient moitié plus vite : plus de coups, de courses et de roulades"},
	"marche": {"nom": "Marche forcée", "voie": "Forge", "rang": 2, "x": 0., "avant": ["cottes"], "cout": {"bois": 110, "or": 90}, "temps": 32.0, "aide": "Tes troupes se déplacent 25 % plus vite"},
	"acier": {"nom": "Acier de maître", "voie": "Forge", "rang": 2, "x": 1., "avant": ["souffle"], "cout": {"fer": 140, "or": 110}, "temps": 32.0, "aide": "Ton coup lourd traverse les boucliers"},
	"garde": {"nom": "Garde royale", "voie": "Forge", "rang": 3, "x": .5, "avant": ["marche", "acier"], "cout": {"fer": 200, "or": 180}, "temps": 45.0, "aide": "4 places d'armée en plus, et tes soldats se soignent dans ta frontière"},
	"beliers": {"nom": "Béliers", "voie": "Siège", "rang": 0, "x": .5, "avant": [], "cout": {"bois": 70, "fer": 30}, "temps": 15.0, "aide": "Dégâts doublés sur les portes, le donjon et les constructions"},
	"feu": {"nom": "Flèches de feu", "voie": "Siège", "rang": 1, "x": 0., "avant": ["beliers"], "cout": {"bois": 90, "or": 70}, "temps": 22.0, "aide": "+50 % de dégâts pour tes archers et tes tours"},
	"maconnerie": {"nom": "Maçonnerie", "voie": "Siège", "rang": 1, "x": 1., "avant": ["beliers"], "cout": {"pierre": 110, "bois": 50}, "temps": 22.0, "aide": "Ta porte, ton donjon et tes constructions encaissent 40 % de plus, et ta porte se répare deux fois plus vite"},
	"arcs": {"nom": "Arcs longs", "voie": "Siège", "rang": 2, "x": 0., "avant": ["feu"], "cout": {"bois": 150, "or": 90}, "temps": 32.0, "aide": "Archers, tours et remparts tirent 5 mètres plus loin"},
	"trebuchet": {"nom": "Trébuchet", "voie": "Siège", "rang": 2, "x": 1., "avant": ["maconnerie"], "cout": {"bois": 150, "pierre": 150, "or": 80}, "temps": 32.0, "aide": "Bombarde l'endroit que tu vises (touche G), même à travers la vallée. Un tir toutes les 40 secondes"},
	"gregeois": {"nom": "Feu grégeois", "voie": "Siège", "rang": 3, "x": .5, "avant": ["arcs", "trebuchet"], "cout": {"bois": 200, "fer": 120, "or": 150}, "temps": 45.0, "aide": "Le trébuchet recharge deux fois plus vite et frappe plus large et plus fort"},
	"arpentage": {"nom": "Arpentage", "voie": "Royaume", "rang": 0, "x": .5, "avant": [], "cout": {"bois": 60, "or": 30}, "temps": 15.0, "aide": "Tes étendards couvrent 25 % de terrain en plus"},
	"outils": {"nom": "Outils affûtés", "voie": "Royaume", "rang": 1, "x": 0., "avant": ["arpentage"], "cout": {"bois": 60, "fer": 60}, "temps": 22.0, "aide": "Tes ouvriers rapportent un tiers de plus, et toi 60 % de plus à chaque coup"},
	"pieges": {"nom": "Pièges savants", "voie": "Royaume", "rang": 1, "x": 1., "avant": ["arpentage"], "cout": {"fer": 60, "or": 50}, "temps": 22.0, "aide": "Pièges deux fois plus violents, et réarmés tout seuls"},
	"comptoirs": {"nom": "Comptoirs", "voie": "Royaume", "rang": 2, "x": 0., "avant": ["outils"], "cout": {"bois": 120, "pierre": 120}, "temps": 32.0, "aide": "Tes charrettes portent bien plus, vont plus vite et vendent mieux leur charge"},
	"espions": {"nom": "Maîtres espions", "voie": "Royaume", "rang": 2, "x": 1., "avant": ["pieges"], "cout": {"or": 140}, "temps": 32.0, "aide": "Espions plus rapides, et invisibles pour les tours de guet"},
	"oeil": {"nom": "Toile d'espions", "voie": "Royaume", "rang": 3, "x": .5, "avant": ["comptoirs", "espions"], "cout": {"or": 240, "fer": 80}, "temps": 45.0, "aide": "Tu vois toutes les troupes, tous les pièges et tous les espions ennemis"}}

## L'ordinateur, tout au même endroit : [Facile, Normal, Difficile]. Les durées sont en secondes.
const ORDI := {
	"reflexion": [10.0, 6.0, 3.4],        # temps entre deux achats : c'est surtout lui qui fait la vitesse
	"reaction": [1.1, 0.75, 0.5],         # temps pour changer d'idée
	"recolte": [0.4, 0.55, 0.7],          # part de ce que ses ouvriers rapportent vraiment
	"degats": [0.3, 0.5, 0.7],            # force de ses coups, de ses soldats et de ses murs contre toi
	"usure": [1.7, 1.3, 1.0],             # ce que tes coups font à ses murs et à son donjon
	"armee": [1, 2, 99],                  # soldats permis au départ…
	"armee_plus": [110.0, 55.0, 1.0],     # …puis un de plus toutes les tant de secondes
	"armee_max": [6, 11, 99],
	"etendards": [1, 1, 2], "etendards_plus": [200.0, 120.0, 75.0], "etendards_max": [4, 6, 8],
	"etude": [75.0, 35.0, 0.0],           # repos entre deux savoirs
	"rempart": [480.0, 270.0, 150.0],     # avant chaque agrandissement des murs
	"rempart_max": [2, 3, 3], "grade_max": [2, 3, 3],      # en facile, il ne finit jamais ses murs ni son équipement
	"grade": [540.0, 270.0, 0.0],         # avant chaque nouvel équipement des soldats
	"ouvriers_plus": [120.0, 80.0, 55.0], "agrandir": [400.0, 240.0, 150.0], "envie_agrandir": [0.15, 0.25, 0.35],
	"espion": [480.0, 260.0, 110.0], "envie_espion": [0.02, 0.03, 0.05], "trebuchet": [0.08, 0.15, 0.25],
	"paix": [300.0, 150.0, 55.0],         # il ne vient pas t'embêter avant
	"raid": [150.0, 90.0, 55.0],          # puis il revient à ce rythme
	"repit": [75.0, 40.0, 0.0],           # il te laisse souffler après t'avoir battu
	"assaut": [960.0, 640.0, 420.0], "assaut_troupes": [6, 8, 9],
	"quete": [0.2, 0.35, 0.5], "caravane": [0.25, 0.5, 1.0], "piege": [200.0, 120.0, 70.0],
	"respect": [80.0, 40.0, 0.0],         # à quel point il évite tes gisements quand il récolte
	"vue": [8.0, 10.5, 13.0],             # distance à laquelle il te cherche querelle
	"coup": [1.7, 1.25, 0.8], "coup_max": [2.9, 2.1, 1.5], "parade": [0.08, 0.16, 0.25], "fuite": [0.35, 0.27, 0.2],
	"volontaires": [45.0, 28.0, 18.0]}    # renforts gratuits quand il n'a presque plus personne

var reglages := {"mode": "bot", "niveau": 1, "graine": 7, "sensibilite": 1.0, "qualite": 1, "echelle": 1, "volume": .8, "plein": 0, "appris": 0, "intro": 0, "didacticiel": false}      # intro : 1 quand l'histoire a déjà été racontée

func _ready() -> void:
	if OS.has_feature("template"): reglages.plein = 1      # jeu téléchargé : plein écran au premier lancement, quel que soit l'écran
	var c := ConfigFile.new()
	if c.load("user://reglages.cfg") == OK:
		for k in ["niveau", "sensibilite", "qualite", "echelle", "volume", "plein", "appris", "intro"]: reglages[k] = c.get_value("jeu", k, reglages[k])
	appliquer(false)
func appliquer(garder := true) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(.0001, reglages.volume))); get_viewport().scaling_3d_scale = [.6, .77, 1.][reglages.echelle]
	if DisplayServer.get_name() != "headless" and garder: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if reglages.plein == 1 else DisplayServer.WINDOW_MODE_WINDOWED)
	if not garder: if reglages.plein == 1 and DisplayServer.get_name() != "headless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if garder:
		var c := ConfigFile.new()
		for k in ["niveau", "sensibilite", "qualite", "echelle", "volume", "plein", "appris", "intro"]: c.set_value("jeu", k, reglages[k])
		c.save("user://reglages.cfg")

func _enter_tree() -> void:
	var touches := {"avancer": [KEY_W, KEY_UP], "reculer": [KEY_S, KEY_DOWN], "gauche": [KEY_A, KEY_LEFT], "droite": [KEY_D, KEY_RIGHT], "courir": [KEY_SHIFT], "sauter": [KEY_SPACE], "roulade": [KEY_CTRL, KEY_ALT],
		"agir": [KEY_E], "panneau": [KEY_TAB], "savoirs": [KEY_T], "quetes": [KEY_J], "domaine": [KEY_R], "passer": [KEY_N], "valider": [KEY_ENTER, KEY_KP_ENTER], "trebuchet": [KEY_G], "suivre": [KEY_F], "tenir": [KEY_H], "assaut": [KEY_X], "pose1": [KEY_1], "pose2": [KEY_2], "pose3": [KEY_3], "pose4": [KEY_4], "aide": [KEY_F1]}
	for a in touches:
		InputMap.add_action(a)
		for k in touches[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for a in {"attaque": MOUSE_BUTTON_LEFT, "garde": MOUSE_BUTTON_RIGHT, "lourd": MOUSE_BUTTON_MIDDLE}:
		InputMap.add_action(a)
		var e := InputEventMouseButton.new(); e.button_index = {"attaque": MOUSE_BUTTON_LEFT, "garde": MOUSE_BUTTON_RIGHT, "lourd": MOUSE_BUTTON_MIDDLE}[a]; InputMap.action_add_event(a, e)

func peut_payer(r: Dictionary, cout: Dictionary) -> bool:
	for k in cout:
		if r.get(k, 0) < cout[k]: return false
	return true

func texte_cout(c: Dictionary) -> String:
	var l := []
	for k in c: l.append("%d %s" % [c[k], NOM_RES[k].to_lower()])
	return "  ".join(l)

## Vrai si tout ce qu'il faut connaître avant ce savoir est acquis.
func ouvert(savoir: String, acquis: Array) -> bool:
	for k in SAVOIRS[savoir].avant:
		if not k in acquis: return false
	return true
