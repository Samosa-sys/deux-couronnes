extends Node
## Partie à deux sur le même réseau : l'hôte donne un code de 8 lettres, l'autre le tape.
## Le code contient l'adresse locale de l'hôte et un chiffre de contrôle : rien ne passe par Internet.
signal pret; signal echec(message: String); signal perdu; signal tous_prets
const PORT := 27415; const ALPHA := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
var autre := 0; var code := ""; var _charges := {}
func _ready() -> void:
	multiplayer.peer_connected.connect(_arrivee); multiplayer.peer_disconnected.connect(func(i): if i == autre: autre = 0; perdu.emit())
	multiplayer.connection_failed.connect(func(): fermer(); echec.emit("Aucune partie ne répond avec ce code.")); multiplayer.server_disconnected.connect(func(): fermer(); perdu.emit())
func _arrivee(i: int) -> void:
	if multiplayer.is_server():
		if autre != 0: multiplayer.multiplayer_peer.disconnect_peer(i); return
		autre = i; var g := randi() % 100000; Donnees.reglages.graine = g; _accord.rpc_id(i, g); await get_tree().create_timer(.3).timeout; pret.emit()
	else: autre = 1
@rpc("authority", "call_remote", "reliable") func _accord(graine: int) -> void: Donnees.reglages.graine = graine; pret.emit()
## Chacun prévient quand sa carte est construite ; la partie démarre quand les deux y sont.
@rpc("any_peer", "call_local", "reliable") func charge() -> void:
	_charges[multiplayer.get_remote_sender_id()] = true
	if _charges.size() >= 2: _charges.clear(); tous_prets.emit()
@rpc("any_peer", "call_local", "reliable") func relancer(graine: int) -> void:
	if multiplayer.get_remote_sender_id() != 1: return
	Donnees.reglages.graine = graine; _charges.clear(); get_tree().change_scene_to_file("res://scenes/partie.tscn")
func adresse() -> String:
	var mieux := "127.0.0.1"; var note := 0
	for a in IP.get_local_addresses():
		if a.contains(":") or a.begins_with("127.") or a.begins_with("169.254."): continue
		var n := 3 if a.begins_with("192.168.") else (2 if a.begins_with("10.") else 1)
		if n > note: note = n; mieux = a
	return mieux
static func coder(ip: String) -> String:
	var v := 0
	for o in ip.split("."): v = v * 256 + int(o)
	v = v ^ 0x5A3C96E1; var c := 0; var w := v
	while w > 0: c = (c * 7 + w % 32) % 256; w = w / 32
	v = v * 256 + c; var s := ""
	for i in 8: s = ALPHA[v % 32] + s; v = v / 32
	return s.substr(0, 4) + "-" + s.substr(4)
static func decoder(t: String) -> String:
	var s := t.to_upper().replace("-", "").replace(" ", "").replace("0", "O").replace("1", "I"); if s.length() != 8: return ""
	var v := 0
	for ch in s:
		var k := ALPHA.find(ch); if k < 0: return ""
		v = v * 32 + k
	var c := v % 256; v = v / 256; var c2 := 0; var w := v
	while w > 0: c2 = (c2 * 7 + w % 32) % 256; w = w / 32
	if c != c2 or v >= 4294967296: return ""
	v = v ^ 0x5A3C96E1; return "%d.%d.%d.%d" % [v >> 24 & 255, v >> 16 & 255, v >> 8 & 255, v & 255]
func heberger() -> bool:
	fermer(); var p := ENetMultiplayerPeer.new(); if p.create_server(PORT, 1) != OK: return false
	multiplayer.multiplayer_peer = p; code = coder(adresse()); return true
func rejoindre(t: String) -> bool:
	var ip := decoder(t); if ip == "": return false
	fermer(); var p := ENetMultiplayerPeer.new(); if p.create_client(ip, PORT) != OK: return false
	multiplayer.multiplayer_peer = p; return true
func fermer() -> void:
	autre = 0; _charges.clear()
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
