class_name RelayServer
extends Node

const MAX_PEERS := 256
const MAX_ROOM_PLAYERS := 8

var port := RelayPeer.DEFAULT_PORT
var _connection: ENetConnection = null
var _rooms: Dictionary = {}
var _where: Dictionary = {}


func start(listen_port: int) -> Error:
	port = listen_port
	_connection = ENetConnection.new()
	var error := _connection.create_host_bound("*", port, MAX_PEERS, RelayPeer.CHANNELS)
	if error == OK:
		print("RELAY listening on UDP port %d" % port)
	else:
		print("RELAY could not open UDP port %d (error %d)" % [port, error])
		_connection = null
	return error


func rooms() -> Dictionary:
	return _rooms


func _process(_delta: float) -> void:
	if _connection == null:
		return
	while true:
		var event := _connection.service()
		var kind: int = event[0]
		if kind == ENetConnection.EVENT_NONE or kind == ENetConnection.EVENT_ERROR:
			break
		var link := event[1] as ENetPacketPeer
		match kind:
			ENetConnection.EVENT_DISCONNECT:
				_left(link)
			ENetConnection.EVENT_RECEIVE:
				_receive(link, link.get_packet(), int(event[3]))


func _send(link: ENetPacketPeer, packet: PackedByteArray, channel := RelayPeer.CONTROL_CHANNEL, flags := ENetPacketPeer.FLAG_RELIABLE) -> void:
	if link and link.is_active():
		link.send(channel, packet, flags)


func _receive(link: ENetPacketPeer, packet: PackedByteArray, channel: int) -> void:
	if packet.is_empty():
		return
	match int(packet[0]):
		RelayPeer.Message.HOST:
			var code := packet.slice(1).get_string_from_utf8().to_upper()
			if code == "" or _rooms.has(code):
				_send(link, RelayPeer.message(RelayPeer.Message.REFUSED, ("room %s is taken" % code).to_utf8_buffer()))
				return
			_rooms[code] = {"host": link, "clients": {}, "next": 2}
			_where[link.get_instance_id()] = [code, 1]
			_send(link, RelayPeer.message(RelayPeer.Message.ASSIGN, RelayPeer.number(1)))
			print("RELAY room %s opened" % code)
		RelayPeer.Message.JOIN:
			var code := packet.slice(1).get_string_from_utf8().to_upper()
			var room: Dictionary = _rooms.get(code, {})
			if room.is_empty():
				_send(link, RelayPeer.message(RelayPeer.Message.REFUSED, ("no room %s" % code).to_utf8_buffer()))
				return
			if (room["clients"] as Dictionary).size() >= MAX_ROOM_PLAYERS - 1:
				_send(link, RelayPeer.message(RelayPeer.Message.REFUSED, "the room is full".to_utf8_buffer()))
				return
			var id := int(room["next"])
			room["next"] = id + 1
			room["clients"][id] = link
			_where[link.get_instance_id()] = [code, id]
			_send(link, RelayPeer.message(RelayPeer.Message.ASSIGN, RelayPeer.number(id)))
			_send(room["host"], RelayPeer.message(RelayPeer.Message.JOINED, RelayPeer.number(id)))
		RelayPeer.Message.KICK:
			var place: Array = _where.get(link.get_instance_id(), [])
			if place.size() == 2 and int(place[1]) == 1:
				var target: ENetPacketPeer = _rooms[place[0]]["clients"].get(packet.decode_u32(1))
				if target:
					target.peer_disconnect()
		RelayPeer.Message.DATA:
			_forward(link, packet, channel)


func _forward(link: ENetPacketPeer, packet: PackedByteArray, channel: int) -> void:
	var place: Array = _where.get(link.get_instance_id(), [])
	if place.size() != 2 or packet.size() < 7:
		return
	var room: Dictionary = _rooms.get(place[0], {})
	if room.is_empty():
		return
	var source := int(place[1])
	var target := int(packet.decode_u32(1))
	var outgoing := packet.duplicate()
	outgoing.encode_u32(1, source)
	var flags := RelayPeer.flags_of(int(packet[5]))
	var everyone: Dictionary = {1: room["host"]}
	everyone.merge(room["clients"])
	if target == 0 or target < 0:
		for id: int in everyone:
			if id != source and id != -target:
				_send(everyone[id], outgoing, channel, flags)
	elif everyone.has(target):
		_send(everyone[target], outgoing, channel, flags)


func _left(link: ENetPacketPeer) -> void:
	var place: Array = _where.get(link.get_instance_id(), [])
	_where.erase(link.get_instance_id())
	if place.size() != 2 or not _rooms.has(place[0]):
		return
	var room: Dictionary = _rooms[place[0]]
	if int(place[1]) == 1:
		for id: int in room["clients"]:
			_send(room["clients"][id], RelayPeer.message(RelayPeer.Message.HOST_LEFT))
		_rooms.erase(place[0])
		print("RELAY room %s closed" % place[0])
		return
	room["clients"].erase(int(place[1]))
	_send(room["host"], RelayPeer.message(RelayPeer.Message.LEFT, RelayPeer.number(int(place[1]))))
