extends Node

signal applied

const FILE := "user://settings.cfg"
const MUSIC_BUS := "Music"
const SECTION := "settings"
const KEYS_SECTION := "keys"
const DEFAULTS := {
	"master_volume": 0.9, "music_volume": 0.6, "sfx_volume": 0.9, "voice_volume": 0.9,
	"fullscreen": false, "vsync": true, "msaa": 2, "shadows": true, "mouse_sensitivity": 1.0,
	"player_name": "Explorer", "show_fps": true, "day_night": true, "day_minutes": 24.0, "weather": true, "fog_of_war": true,
	"grass": true, "physics_rate": 0, "map_lighting": true,
}
const MSAA_LEVELS := [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X]
const MSAA_NAMES := ["Off", "2x", "4x", "8x"]
const PHYSICS_RATES := [60, 30]
const PHYSICS_NAMES := ["Smooth (60 Hz)", "Faster big battles (30 Hz)"]

var values := DEFAULTS.duplicate()
var keys := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	if config.load(FILE) == OK:
		for key: String in DEFAULTS:
			values[key] = config.get_value(SECTION, key, DEFAULTS[key])
		if config.has_section(KEYS_SECTION):
			for action: String in config.get_section_keys(KEYS_SECTION):
				if GameConfig.INPUT_KEYS.has(action):
					keys[action] = config.get_value(KEYS_SECTION, action, [])
	apply_keys()
	_ensure_music_bus()
	MatchSetup.player_name = str(values["player_name"])
	MatchSetup.reset()
	apply()


func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant) -> void:
	values[key] = value
	apply()


func save() -> void:
	var config := ConfigFile.new()
	for key: String in values:
		config.set_value(SECTION, key, values[key])
	for action: String in keys:
		config.set_value(KEYS_SECTION, action, keys[action])
	config.save(FILE)


func bindings(action: String) -> Array:
	return keys.get(action, GameConfig.INPUT_KEYS.get(action, []))


func set_binding(action: String, slot: int, keycode: int) -> void:
	var current: Array = bindings(action).duplicate()
	while current.size() <= slot:
		current.append(0)
	current[slot] = keycode
	keys[action] = current.filter(func(code: int) -> bool: return code != 0)
	apply_keys()


func reset_bindings() -> void:
	keys.clear()
	apply_keys()


func apply_keys() -> void:
	for action: String in GameConfig.INPUT_KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		for code: int in bindings(action):
			var event := InputEventKey.new()
			event.physical_keycode = code as Key
			InputMap.action_add_event(action, event)


func apply() -> void:
	_volume("Master", float(values["master_volume"]), 0.0)
	_volume(MUSIC_BUS, float(values["music_volume"]), 0.0)
	_volume(Sfx.SFX_BUS, float(values["sfx_volume"]), GameConfig.SFX_VOLUME_DB)
	_volume(Sfx.VOICE_BUS, float(values["voice_volume"]), GameConfig.VOICE_VOLUME_DB)
	GameConfig.mouse_sensitivity = GameConfig.MOUSE_SENSITIVITY * float(values["mouse_sensitivity"])
	if not DisplayServer.get_name().begins_with("headless"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(values["fullscreen"]) else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(values["vsync"]) else DisplayServer.VSYNC_DISABLED)
	get_viewport().msaa_3d = MSAA_LEVELS[clampi(int(values["msaa"]), 0, MSAA_LEVELS.size() - 1)]
	Engine.physics_ticks_per_second = PHYSICS_RATES[clampi(int(values["physics_rate"]), 0, PHYSICS_RATES.size() - 1)]
	MatchSetup.player_name = str(values["player_name"])
	applied.emit()


func _volume(bus_name: String, linear: float, base_db: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, base_db + linear_to_db(maxf(linear, 0.001)))


func _ensure_music_bus() -> void:
	if AudioServer.get_bus_index(MUSIC_BUS) < 0:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, MUSIC_BUS)
		AudioServer.set_bus_send(index, "Master")
	var player: Variant = Music.get("_player")
	if player is AudioStreamPlayer:
		(player as AudioStreamPlayer).bus = MUSIC_BUS
