extends Node

const SFX_BUS := "SFX"
const VOICE_BUS := "Voice"
const PITCH_JITTER := 0.04
const VOICE_GAP := 0.25
const MAX_DISTANCE := 90.0
const UNIT_SIZE := 6.0
const MIN_GAIN := 0.0001
const NO_FILTER_HZ := 20500.0

var played: Dictionary = {}
var _active: Dictionary = {}
var _voice: AudioStreamPlayer = null
var _voice_started := -1000.0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_random.randomize()
	_ensure_bus(SFX_BUS, GameConfig.SFX_VOLUME_DB)
	_ensure_bus(VOICE_BUS, GameConfig.VOICE_VOLUME_DB)
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = VOICE_BUS
	add_child(_voice)


func play_at(set_name: String, position: Vector3, gain := 1.0) -> bool:
	if set_name == "" or listener_position().distance_to(position) > MAX_DISTANCE or FogOfWar.hides(position):
		return false
	var choice := _choose(set_name, false)
	if choice.is_empty():
		return false
	var player := AudioStreamPlayer3D.new()
	player.stream = choice["stream"]
	player.bus = SFX_BUS
	player.volume_db = linear_to_db(maxf(choice["gain"] * gain, MIN_GAIN))
	player.unit_size = UNIT_SIZE
	player.max_distance = MAX_DISTANCE
	player.attenuation_filter_cutoff_hz = NO_FILTER_HZ
	player.attenuation_filter_db = 0.0
	player.pitch_scale = 1.0 + _random.randf_range(-PITCH_JITTER, PITCH_JITTER)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.global_position = position
	player.play()
	_active[choice["key"]].append(player)
	return true


func play_flat(set_name: String, gain := 1.0) -> bool:
	var choice := _choose(set_name, false)
	if choice.is_empty():
		return false
	var player := AudioStreamPlayer.new()
	player.stream = choice["stream"]
	player.bus = SFX_BUS
	player.volume_db = linear_to_db(maxf(choice["gain"] * gain, MIN_GAIN))
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
	_active[choice["key"]].append(player)
	return true


func voice(set_name: String) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if set_name == "" or (_voice.playing and now - _voice_started < VOICE_GAP):
		return false
	var choice := _choose(set_name, true)
	if choice.is_empty():
		return false
	_voice.stop()
	_voice.stream = choice["stream"]
	_voice.volume_db = linear_to_db(maxf(choice["gain"], MIN_GAIN))
	_voice.play()
	_voice_started = now
	return true


func voice_playing() -> bool:
	return _voice.playing


func listener_position() -> Vector3:
	var viewport := get_viewport()
	var listener := viewport.get_audio_listener_3d()
	if listener:
		return listener.global_position
	var camera := viewport.get_camera_3d()
	return camera.global_position if camera else Vector3.ZERO


func near_miss(set_name: String, from: Vector3, to: Vector3) -> void:
	var listener := listener_position()
	if from.distance_to(listener) < GameConfig.NEAR_MISS_SHOOTER_DISTANCE:
		return
	var closest := Geometry3D.get_closest_point_to_segment(listener, from, to)
	if closest.distance_to(listener) <= GameConfig.NEAR_MISS_DISTANCE:
		play_at(set_name, closest)


func _choose(set_name: String, ignore_limit: bool) -> Dictionary:
	var soundset := AssetCache.soundset(set_name)
	var files: Array = soundset.get("files", [])
	if files.is_empty():
		return {}
	var key := set_name.to_lower()
	var live: Array = _active.get(key, []).filter(func(player: Variant) -> bool:
		return is_instance_valid(player) and (player as Node).is_inside_tree() and bool((player as Node).get("playing")))
	_active[key] = live
	if not ignore_limit and live.size() >= int(soundset.get("maxnum", 4)):
		return {}
	var file: Dictionary = files[_random.randi() % files.size()]
	var stream := AssetCache.sound(file.get("path", ""))
	if stream == null:
		return {}
	played[set_name] = int(played.get(set_name, 0)) + 1
	return {"stream": stream, "gain": float(soundset.get("volume", 1.0)) * float(file.get("volume", 1.0)), "key": key}


func _ensure_bus(bus_name: String, volume_db: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")
	AudioServer.set_bus_volume_db(index, volume_db)
