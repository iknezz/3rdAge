class_name UnitSounds
extends Node

const SOUND_TAG := "SpecificSoundSet"
const FOOTSTEP_TAGS := ["FootstepLeft", "FootstepRight"]
const ANY_CIV := "*"
const CHEST_HEIGHT := 1.2
const HORSE_FOOTPRINT := "horse"
const FALLBACK_VOICE := "Acknowledge"
const ORDER_VOICES := ["Attack"]

var visual: UnitVisual = null
var civ := "british"
var speed := 0.0
var _types: Dictionary = {}
var _anims: Dictionary = {}
var _pending: Array = []
var _footstep_times: Dictionary = {}
var _step_phase := 0.0
var _grunt_cooldown := 0.0
var _loop_tags: Array = []
var _loop_length := 0.0
var _loop_phase := 0.0
var _random := RandomNumberGenerator.new()


func setup(owner_visual: UnitVisual, manifest: Dictionary, selectors: Dictionary) -> void:
	visual = owner_visual
	civ = str(selectors.get("Civ", civ)).to_lower()
	_types = manifest.get("sounds", {})
	_anims = manifest.get("anims", {})
	_random.randomize()


func set_for(sound_type: String) -> String:
	if visual and visual.submodel.to_lower().contains("female") and _types.has(sound_type + "@female"):
		var female: Dictionary = _types[sound_type + "@female"]
		var chosen := str(female.get(civ, female.get(ANY_CIV, "")))
		if chosen != "":
			return chosen
	var choices: Dictionary = _types.get(sound_type, {})
	return str(choices.get(civ, choices.get(ANY_CIV, "")))


func voice_for_order(order: Command) -> String:
	match order.kind:
		Command.Kind.ATTACK, Command.Kind.CHARGE:
			return "Attack" if _types.has("Attack") else FALLBACK_VOICE
		Command.Kind.BUILD:
			return "Build" if _types.has("Build") else "Acknowledge"
		Command.Kind.GATHER:
			var site := order.target as ResourceSite
			var kind := ""
			if site:
				if site.types.has("AbstractFarm") or site.types.has("Mill") or site.types.has("Plantation"):
					kind = "Farm"
				elif site.kind == "Wood":
					kind = "GatherWood"
				elif site.kind == "Gold":
					kind = "GatherCoin"
				elif site.types.has("Huntable"):
					kind = "GatherMeat"
				else:
					kind = "GatherFruit"
			return kind if _types.has(kind) else "Acknowledge"
	return "Acknowledge"


func voice(sound_type: String) -> bool:
	var chosen := set_for(sound_type)
	if chosen == "" and ORDER_VOICES.has(sound_type):
		chosen = set_for(FALLBACK_VOICE)
	return Sfx.voice(chosen)


func play(sound_type: String, gain := 1.0) -> bool:
	return Sfx.play_at(set_for(sound_type), visual.global_position + Vector3.UP * CHEST_HEIGHT, gain)


func damaged() -> void:
	if _grunt_cooldown > 0.0 or _random.randf() > GameConfig.GRUNT_CHANCE:
		return
	if play("Grunt"):
		_grunt_cooldown = GameConfig.GRUNT_COOLDOWN


func schedule(anim_name: String, key: String, start: float, length: float, playback_speed: float) -> void:
	var variants: Array = _anims.get(anim_name, {}).get("variants", [])
	var index := int(key.get_slice("_", key.get_slice_count("_") - 1))
	if index < 0 or index >= variants.size() or length <= 0.0:
		return
	for tag: Dictionary in variants[index].get("tags", []):
		if tag.get("type") != SOUND_TAG or not tag.has("set"):
			continue
		var at := float(tag.get("time", 0.0)) * length
		if at + 0.001 < start:
			continue
		_pending.append([(at - start) / maxf(playback_speed, 0.01), str(tag["set"])])


func clear() -> void:
	_pending.clear()


func set_loop(anim_name: String, key: String, length: float) -> void:
	_loop_tags.clear()
	_loop_length = length
	_loop_phase = 0.0
	if anim_name == "" or length <= 0.0:
		return
	var variants: Array = _anims.get(anim_name, {}).get("variants", [])
	var index := int(key.get_slice("_", key.get_slice_count("_") - 1))
	if index < 0 or index >= variants.size():
		return
	for tag: Dictionary in variants[index].get("tags", []):
		if tag.get("type") == SOUND_TAG and tag.has("set"):
			_loop_tags.append([clampf(float(tag.get("time", 0.0)), 0.0, 0.999), str(tag["set"])])


func _process(delta: float) -> void:
	if visual == null:
		return
	_grunt_cooldown = maxf(0.0, _grunt_cooldown - delta)
	if not _pending.is_empty():
		var still: Array = []
		for item: Array in _pending:
			item[0] -= delta
			if item[0] <= 0.0:
				Sfx.play_at(item[1], visual.global_position + Vector3.UP * CHEST_HEIGHT)
			else:
				still.append(item)
		_pending = still
	_footsteps(delta)
	_loop_sounds(delta)


func _loop_sounds(delta: float) -> void:
	if _loop_tags.is_empty() or _loop_length <= 0.0:
		return
	var before := _loop_phase
	_loop_phase = fmod(_loop_phase + delta / _loop_length, 1.0)
	for tag: Array in _loop_tags:
		var time: float = tag[0]
		var crossed := (before < time and time <= _loop_phase) if _loop_phase >= before else (time > before or time <= _loop_phase)
		if crossed:
			Sfx.play_at(tag[1], visual.global_position + Vector3.UP * CHEST_HEIGHT)


func _footsteps(delta: float) -> void:
	var state := visual.loco_state()
	if not visual.is_alive_visual() or speed < GameConfig.FOOTSTEP_MIN_SPEED or state == "idle":
		_step_phase = 0.0
		return
	var anim_name: String = visual.locomotion_names.get(state, "")
	var times := _times_for(anim_name)
	var length := visual.clip_length(state)
	if times.is_empty() or length <= 0.0:
		return
	var before := _step_phase
	_step_phase = fmod(_step_phase + delta / length, 1.0)
	for step: Array in times:
		var time: float = step[0]
		var crossed := (before < time and time <= _step_phase) if _step_phase >= before else (time > before or time <= _step_phase)
		if crossed:
			Sfx.play_at(_step_set(str(step[1])), visual.global_position, GameConfig.FOOTSTEP_GAIN)


func _step_set(footprint: String) -> String:
	if footprint.to_lower() == HORSE_FOOTPRINT:
		var hooves: Array = AssetCache.manifest.get("sounds", {}).get("hoofsteps", [])
		if not hooves.is_empty():
			return str(hooves[_random.randi() % hooves.size()])
	return AssetCache.generic_set("footsteps")


func _times_for(anim_name: String) -> Array:
	if _footstep_times.has(anim_name):
		return _footstep_times[anim_name]
	var times: Array = []
	var variants: Array = _anims.get(anim_name, {}).get("variants", [])
	if not variants.is_empty():
		for tag: Dictionary in variants[0].get("tags", []):
			if FOOTSTEP_TAGS.has(tag.get("type")):
				times.append([clampf(float(tag.get("time", 0.0)), 0.0, 0.999), str(tag.get("footprinttype", ""))])
	_footstep_times[anim_name] = times
	return times
