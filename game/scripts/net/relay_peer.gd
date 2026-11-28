class_name RelayPeer
extends MultiplayerPeerExtension

enum Message { HOST = 1, JOIN = 2, ASSIGN = 3, JOINED = 4, LEFT = 5, DATA = 6, REFUSED = 7, HOST_LEFT = 8, KICK = 9 }

const CHANNELS := 8
const CONTROL_CHANNEL := 0
const DEFAULT_PORT := 27462
const MAX_PACKET := 1 << 24

signal refused(reason: String)

var room := ""
var as_host := false
var _connection: ENetConnection = null
var _server: ENetPacketPeer = null
var _id := 0
var _status := MultiplayerPeer.CONNECTION_DISCONNECTED
var _target := 0
var _mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _channel := 0
var _queue: Array[Dictionary] = []
var _peers: Dictionary = {}


static func message(kind: Message, payload := PackedByteArray()) -> PackedByteArray:
	var result := PackedByteArray([kind])
	result.append_array(payload)
	return result


static func number(value: int) -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(4)
	result.encode_u32(0, value)
	return result


func open(address: String, port: int, room_code: String, hosting: bool) -> Error:
	room = room_code.strip_edges().to_upper()
	as_host = hosting
	_connection = ENetConnection.new()
	var error := _connection.create_host(1, CHANNELS)
	if error != OK:
		return error
	_server = _connection.connect_to_host(address, port, CHANNELS)
	if _server == null:
		return ERR_CANT_CONNECT
	_status = MultiplayerPeer.CONNECTION_CONNECTING
	return OK


static func flags_of(mode: int) -> int:
	match mode:
		MultiplayerPeer.TRANSFER_MODE_RELIABLE:
			return ENetPacketPeer.FLAG_RELIABLE
		MultiplayerPeer.TRANSFER_MODE_UNRELIABLE:
			return ENetPacketPeer.FLAG_UNSEQUENCED
	return 0


func _poll() -> void:
	if _connection == null:
		return
	while true:
		var event := _connection.service()
		var kind: int = event[0]
		if kind == ENetConnection.EVENT_NONE or kind == ENetConnection.EVENT_ERROR:
			break
		match kind:
			ENetConnection.EVENT_CONNECT:
				_server.send(CONTROL_CHANNEL, message(Message.HOST if as_host else Message.JOIN, room.to_utf8_buffer()), ENetPacketPeer.FLAG_RELIABLE)
			ENetConnection.EVENT_DISCONNECT:
				_lost()
				return
			ENetConnection.EVENT_RECEIVE:
				_receive((event[1] as ENetPacketPeer).get_packet())


func _receive(packet: PackedByteArray) -> void:
	if packet.is_empty():
		return
	match int(packet[0]):
		Message.ASSIGN:
			_id = packet.decode_u32(1)
			_status = MultiplayerPeer.CONNECTION_CONNECTED
			if _id != 1:
				_peers[1] = true
				peer_connected.emit(1)
		Message.JOINED:
			var joined := packet.decode_u32(1)
			_peers[joined] = true
			peer_connected.emit(joined)
		Message.LEFT:
			var left := packet.decode_u32(1)
			_peers.erase(left)
			peer_disconnected.emit(left)
		Message.HOST_LEFT:
			_lost()
		Message.REFUSED:
			refused.emit(packet.slice(1).get_string_from_utf8())
			_lost()
		Message.DATA:
			if packet.size() >= 7:
				_queue.append({"peer": packet.decode_u32(1), "mode": int(packet[5]), "channel": int(packet[6]), "data": packet.slice(7)})


func _lost() -> void:
	var was := _status
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	for peer: int in _peers.keys():
		peer_disconnected.emit(peer)
	_peers.clear()
	if _connection:
		_connection.destroy()
	_connection = null
	_server = null
	if was == MultiplayerPeer.CONNECTION_CONNECTING:
		_id = 0


func _put_packet_script(data: PackedByteArray) -> Error:
	if _server == null or _status != MultiplayerPeer.CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	var payload := number(_target)
	payload.append(_mode)
	payload.append(_channel)
	payload.append_array(data)
	_server.send(_channel + 1, message(Message.DATA, payload), flags_of(_mode))
	return OK


func _get_packet_script() -> PackedByteArray:
	if _queue.is_empty():
		return PackedByteArray()
	return _queue.pop_front()["data"]


func _get_available_packet_count() -> int:
	return _queue.size()


func _get_packet_peer() -> int:
	return int(_queue[0]["peer"]) if not _queue.is_empty() else 0


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return int(_queue[0]["mode"]) as MultiplayerPeer.TransferMode if not _queue.is_empty() else MultiplayerPeer.TRANSFER_MODE_RELIABLE


func _get_packet_channel() -> int:
	return int(_queue[0]["channel"]) if not _queue.is_empty() else 0


func _get_max_packet_size() -> int:
	return MAX_PACKET


func _set_transfer_channel(channel: int) -> void:
	_channel = clampi(channel, 0, CHANNELS - 2)


func _get_transfer_channel() -> int:
	return _channel


func _set_transfer_mode(mode: MultiplayerPeer.TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _mode as MultiplayerPeer.TransferMode


func _set_target_peer(peer: int) -> void:
	_target = peer


func _get_unique_id() -> int:
	return _id


func _is_server() -> bool:
	return _id == 1


func _is_server_relay_supported() -> bool:
	return true


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return _status as MultiplayerPeer.ConnectionStatus


func _disconnect_peer(peer: int, _force: bool) -> void:
	if _server and _id == 1:
		_server.send(CONTROL_CHANNEL, message(Message.KICK, number(peer)), ENetPacketPeer.FLAG_RELIABLE)


func _close() -> void:
	if _server:
		_server.peer_disconnect_later()
		_connection.flush()
	_lost()


func peer_link(_peer: int) -> ENetPacketPeer:
	return _server
