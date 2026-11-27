extends Node

signal games_changed
signal status_changed(text: String)
signal chat_received(line: String)
signal start_requested

const GAME_SCENE := "res://scenes/main.tscn"

const GAME_PORT := 27460
const DISCOVERY_PORT := 27461
const PROTOCOL := "3rdAge-lobby-1"
const BROADCAST_INTERVAL := 1.0
const GAME_TIMEOUT := 4.0
const MAX_CLIENTS := 7
const TIMEOUT_LIMIT := 32
const TIMEOUT_MIN_MS := 20000
const TIMEOUT_MAX_MS := 60000

var hosting := false
var joined := false
var games := {}
var status := ""
var _broadcaster: PacketPeerUDP = null
var _listener: PacketPeerUDP = null
var _broadcast_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: _leave_with("Could not connect to the host."))
	multiplayer.server_disconnected.connect(func() -> void: _leave_with("The host closed the lobby."))
	MatchSetup.changed.connect(_on_setup_changed)


func online() -> bool:
	return hosting or joined


func host() -> bool:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(GAME_PORT, MAX_CLIENTS)
	if error != OK:
		_set_status("Could not open port %d (error %d)." % [GAME_PORT, error])
		return false
	multiplayer.multiplayer_peer = peer
	hosting = true
	MatchSetup.lan = true
	MatchSetup.slots[0]["peer"] = 1
	_broadcaster = PacketPeerUDP.new()
	_broadcaster.set_broadcast_enabled(true)
	_broadcaster.bind(0)
	_set_status("Hosting on port %d. Addresses: %s" % [GAME_PORT, ", ".join(local_addresses())])
	return true


func browse() -> void:
	if _listener:
		return
	_listener = PacketPeerUDP.new()
	var error := _listener.bind(DISCOVERY_PORT)
	if error != OK:
		_set_status("Could not listen for LAN games on port %d (error %d)." % [DISCOVERY_PORT, error])
		_listener = null


func stop_browsing() -> void:
	if _listener:
		_listener.close()
	_listener = null
	games.clear()
	games_changed.emit()


func join(address: String) -> bool:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address.strip_edges(), GAME_PORT)
	if error != OK:
		_set_status("Could not reach %s (error %d)." % [address, error])
		return false
	multiplayer.multiplayer_peer = peer
	_set_status("Connecting to %s..." % address)
	return true


func leave() -> void:
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	hosting = false
	joined = false
	MatchSetup.lan = false
	if _broadcaster:
		_broadcaster.close()
	_broadcaster = null


func start_match() -> void:
	if not hosting:
		return
	_begin.rpc(MatchSetup.to_dict(), randi() % 2147483647 + 1)


func send_chat(text: String) -> void:
	var line := "%s: %s" % [MatchSetup.player_name, text.strip_edges()]
	if not online():
		chat_received.emit(line)
		return
	_chat.rpc(line)


func request_slot(index: int, values: Dictionary) -> void:
	if hosting or not online():
		MatchSetup.set_slot(index, values)
	else:
		_request_slot.rpc_id(1, index, values)


func local_slot() -> int:
	var me := multiplayer.get_unique_id() if online() else 1
	for index in MatchSetup.slots.size():
		if MatchSetup.slots[index]["kind"] == MatchSetup.KIND_HUMAN and int(MatchSetup.slots[index].get("peer", 0)) == me:
			return index
	return 0


func local_addresses() -> PackedStringArray:
	var result := PackedStringArray()
	for address in IP.get_local_addresses():
		if address.count(".") == 3 and not address.begins_with("127.") and not address.begins_with("169.254."):
			result.append(address)
	return result


func _process(delta: float) -> void:
	if hosting and _broadcaster:
		_broadcast_timer -= delta
		if _broadcast_timer <= 0.0:
			_broadcast_timer = BROADCAST_INTERVAL
			_announce()
	if _listener:
		while _listener.get_available_packet_count() > 0:
			var packet := _listener.get_packet()
			var from := _listener.get_packet_ip()
			var info: Variant = JSON.parse_string(packet.get_string_from_utf8())
			if hosting and local_addresses().has(from):
				continue
			if info is Dictionary and info.get("protocol") == PROTOCOL:
				info["address"] = from
				info["seen"] = Time.get_ticks_msec() / 1000.0
				games[from] = info
				games_changed.emit()
		var now := Time.get_ticks_msec() / 1000.0
		for key: String in games.keys():
			if now - float(games[key]["seen"]) > GAME_TIMEOUT:
				games.erase(key)
				games_changed.emit()


func _announce() -> void:
	var info := {"protocol": PROTOCOL, "host": MatchSetup.player_name, "map": MatchSetup.map_title(MatchSetup.map_id),
		"players": MatchSetup.active().size(), "open": MatchSetup.slots.filter(func(slot: Dictionary) -> bool: return slot["kind"] == MatchSetup.KIND_OPEN).size()}
	var payload := JSON.stringify(info).to_utf8_buffer()
	var targets := {"255.255.255.255": true}
	for address in local_addresses():
		var parts := address.split(".")
		targets["%s.%s.%s.255" % [parts[0], parts[1], parts[2]]] = true
		targets["%s.255.255.255" % parts[0]] = true
	for target: String in targets:
		_broadcaster.set_dest_address(target, DISCOVERY_PORT)
		_broadcaster.put_packet(payload)


func _patient(id: int) -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null:
		return
	var link := peer.get_peer(id)
	if link:
		link.set_timeout(TIMEOUT_LIMIT, TIMEOUT_MIN_MS, TIMEOUT_MAX_MS)


func _on_peer_connected(id: int) -> void:
	if hosting:
		_patient(id)
		_set_status("A player connected (id %d)." % id)


func _on_peer_disconnected(id: int) -> void:
	if not hosting:
		return
	for index in MatchSetup.slots.size():
		if int(MatchSetup.slots[index].get("peer", 0)) == id and MatchSetup.slots[index]["kind"] == MatchSetup.KIND_HUMAN:
			MatchSetup.set_slot(index, {"kind": MatchSetup.KIND_OPEN})
			_chat.rpc("%s left the lobby." % str(MatchSetup.slots[index].get("name", "A player")))


func _on_connected() -> void:
	_patient(1)
	joined = true
	MatchSetup.lan = true
	_set_status("Connected. Waiting for a slot...")
	_request_join.rpc_id(1, MatchSetup.player_name, PROTOCOL)


func _on_setup_changed() -> void:
	if hosting:
		_sync.rpc(MatchSetup.to_dict())


func _leave_with(text: String) -> void:
	leave()
	MatchSetup.reset()
	_set_status(text)


func _set_status(text: String) -> void:
	status = text
	status_changed.emit(text)


@rpc("any_peer", "reliable")
func _request_join(player_name: String, protocol: String) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if protocol != PROTOCOL:
		_refuse.rpc_id(id, "Version mismatch: the host runs %s." % PROTOCOL)
		return
	for index in MatchSetup.slots.size():
		if MatchSetup.slots[index]["kind"] == MatchSetup.KIND_OPEN:
			MatchSetup.set_slot(index, {"kind": MatchSetup.KIND_HUMAN, "name": player_name, "peer": id})
			_chat.rpc("%s joined the lobby." % player_name)
			return
	_refuse.rpc_id(id, "The lobby is full.")


@rpc("any_peer", "reliable")
func _request_slot(index: int, values: Dictionary) -> void:
	if not hosting or index < 0 or index >= MatchSetup.slots.size():
		return
	var id := multiplayer.get_remote_sender_id()
	if int(MatchSetup.slots[index].get("peer", 0)) != id:
		return
	var allowed := {}
	for key: String in ["civ", "color", "team"]:
		if values.has(key):
			allowed[key] = values[key]
	MatchSetup.set_slot(index, allowed)


@rpc("authority", "reliable")
func _sync(data: Dictionary) -> void:
	MatchSetup.from_dict(data)
	if local_slot() >= 0:
		_set_status("In %s's lobby." % str(MatchSetup.slots[0].get("name", "the host")))


@rpc("authority", "reliable")
func _refuse(reason: String) -> void:
	_leave_with(reason)


@rpc("any_peer", "call_local", "reliable")
func _chat(line: String) -> void:
	chat_received.emit(line)


@rpc("authority", "call_local", "reliable")
func _begin(data: Dictionary, seed_value: int) -> void:
	MatchSetup.from_dict(data)
	MatchSetup.game_seed = seed_value
	if _broadcaster:
		_broadcaster.close()
	_broadcaster = null
	stop_browsing()
	Net.begin_match(hosting)
	start_requested.emit()
	get_tree().change_scene_to_file(GAME_SCENE)
