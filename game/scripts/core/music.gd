extends Node

signal track_started(title: String)

const VOLUME_DB := -10.0
const SILENT_DB := -60.0
const FADE_IN_SECONDS := 1.5
const SWITCH_FADE_SECONDS := 2.0

var category := ""
var muted := false
var current_title := ""
var _player: AudioStreamPlayer
var _playlist: Array[String] = []
var _index := -1
var _random := RandomNumberGenerator.new()
var _fade: Tween = null
var _resume := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "Player"
	add_child(_player)
	_player.finished.connect(next)
	_random.randomize()


func play_category(name: String) -> void:
	var music: Dictionary = AssetCache.manifest.get("music", {})
	var tracks: Array = music.get(name, [])
	if tracks.is_empty():
		return
	category = name
	_playlist.assign(tracks)
	_shuffle(_playlist)
	_index = -1
	next()


func stop() -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_player, "volume_db", SILENT_DB, SWITCH_FADE_SECONDS)
	_fade.tween_callback(func() -> void:
		_fade = null
		_player.stop()
		_playlist.clear()
		category = "")


func switch_category(name: String) -> void:
	if AssetCache.manifest.get("music", {}).get(name, []).is_empty():
		return
	if _resume != "":
		_resume = name
		return
	if name == category:
		return
	category = name
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_player, "volume_db", SILENT_DB, SWITCH_FADE_SECONDS)
	_fade.tween_callback(func() -> void:
		_fade = null
		play_category(name))


func next() -> void:
	if _playlist.is_empty():
		if _resume != "":
			var back := _resume
			_resume = ""
			play_category(back)
		return
	_index += 1
	if _index >= _playlist.size():
		var last := _playlist[_playlist.size() - 1]
		_shuffle(_playlist)
		if _playlist.size() > 1 and _playlist[0] == last:
			_playlist.reverse()
		_index = 0
	var relative := _playlist[_index]
	var stream := load_track(relative)
	if stream == null:
		return
	_player.stream = stream
	_player.volume_db = SILENT_DB
	_player.play()
	_fade_to(SILENT_DB if muted else VOLUME_DB)
	current_title = title_of(relative)
	track_started.emit(current_title)


func find_track(word: String) -> String:
	for list: Variant in AssetCache.manifest.get("music", {}).values():
		for relative: Variant in list:
			if str(relative).get_file().to_lower().contains(word.to_lower()):
				return str(relative)
	return ""


func play_special(word: String) -> bool:
	var relative := find_track(word)
	var stream := load_track(relative) if relative != "" else null
	if stream == null:
		return false
	if _resume == "":
		_resume = category if category != "" else "gameplay"
	category = word
	_playlist.clear()
	if _fade:
		_fade.kill()
		_fade = null
	_player.stream = stream
	_player.volume_db = SILENT_DB
	_player.play()
	_fade_to(SILENT_DB if muted else VOLUME_DB)
	current_title = title_of(relative)
	track_started.emit(current_title)
	return true


func end_special() -> void:
	if _resume == "":
		return
	var back := _resume
	_resume = ""
	switch_category(back)


func toggle_mute() -> void:
	muted = not muted
	_fade_to(SILENT_DB if muted else VOLUME_DB, 0.3)


func load_track(relative: String) -> AudioStreamMP3:
	var bytes := FileAccess.get_file_as_bytes(AssetCache.cache_path(relative))
	if bytes.is_empty():
		push_warning("music track missing from the asset cache: %s" % relative)
		return null
	var stream := AudioStreamMP3.new()
	stream.data = bytes
	return stream


func title_of(relative: String) -> String:
	var meta: Dictionary = AssetCache.manifest.get("files", {}).get(relative, {}).get("meta", {})
	var raw: String = meta.get("title", relative.get_file().get_basename())
	var words := ""
	for index in raw.length():
		var character := raw[index]
		if index > 0 and _is_upper(character):
			var after_lower := _is_lower(raw[index - 1])
			var starts_word := _is_upper(raw[index - 1]) and index + 1 < raw.length() and _is_lower(raw[index + 1])
			if after_lower or starts_word:
				words += " "
		words += character
	return words.replace("_", " ")


func _is_upper(character: String) -> bool:
	return character != character.to_lower()


func _is_lower(character: String) -> bool:
	return character != character.to_upper()


func _unhandled_input(event: InputEvent) -> void:
	if GameConfig.ignore_player_input:
		return
	if event.is_action_pressed("music_mute"):
		toggle_mute()
	elif event.is_action_pressed("music_next"):
		next()


func _fade_to(volume_db: float, seconds := FADE_IN_SECONDS) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_player, "volume_db", volume_db, seconds)


func _shuffle(tracks: Array[String]) -> void:
	for index in range(tracks.size() - 1, 0, -1):
		var other := _random.randi_range(0, index)
		var swap := tracks[index]
		tracks[index] = tracks[other]
		tracks[other] = swap
