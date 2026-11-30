extends Node

const LOG_NAME := "motion_log.txt"
const MIN_SPEED := 0.5
const AGAINST_SPEED := 0.3
const SIDEWAYS_ANGLE := 50.0
const NPC_SIDEWAYS_ANGLE := 70.0
const BACKWARD_DOT := -0.3
const JUMP_FACTOR := 1.6
const JUMP_SLACK := 0.05
const END_GAP := 0.15
const HERO_MIN_SECONDS := 0.1
const HERO_MIN_METRES := 0.1
const NPC_MIN_SECONDS := 0.3
const NPC_MIN_METRES := 0.3
const SUMMARY_SECONDS := 10.0
const KEY_CHANGE_SECONDS := 0.5

var main: Node = null
var _file: FileAccess = null
var _last: Dictionary = {}
var _episodes: Dictionary = {}
var _counts: Dictionary = {}
var _summary_clock := 0.0
var _clock := 0.0
var _last_keys := Vector2.ZERO
var _keys_changed := -INF


func _ready() -> void:
	process_physics_priority = 1000
	var path := ProjectSettings.globalize_path("res://").get_base_dir().get_base_dir().path_join(LOG_NAME)
	_file = FileAccess.open(path, FileAccess.WRITE)
	_write("motion log started, map %s, writing to %s" % [str(MatchSetup.map_id), path])


func _physics_process(delta: float) -> void:
	_clock += delta
	var hero: Unit = main.hero if main and is_instance_valid(main.hero) else null
	var seen: Dictionary = {}
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.naval or unit.puppet or unit.perch or unit.life != Unit.Life.ALIVE:
			continue
		var id := unit.get_instance_id()
		seen[id] = true
		var now := unit.global_position
		if not _last.has(id):
			_last[id] = now
			continue
		var moved: Vector3 = now - _last[id]
		_last[id] = now
		moved.y = 0.0
		var direct := unit.controller as DirectController
		var is_player := unit == hero and direct != null and not direct.remote
		_check(unit, moved, delta, is_player, direct)
	for id: int in _last.keys():
		if not seen.has(id):
			_last.erase(id)
			_episodes.erase(id)
	_summary_clock += delta
	if _summary_clock >= SUMMARY_SECONDS:
		_summary_clock = 0.0
		if not _counts.is_empty():
			_write("summary of the last %d s: %s" % [int(SUMMARY_SECONDS), str(_counts)])
			_counts.clear()


func _check(unit: Unit, moved: Vector3, delta: float, is_player: bool, direct: DirectController) -> void:
	var speed := moved.length() / maxf(delta, 0.0001)
	var facing := -unit.global_basis.z
	facing.y = 0.0
	facing = facing.normalized()
	var limit := maxf(unit.run_speed, unit.walk_speed) * JUMP_FACTOR * delta + JUMP_SLACK
	if moved.length() > limit:
		_emit(unit, is_player, "jumped", {"time": delta, "metres": moved.length(), "frames": 1, "info": _context(unit, moved, delta, is_player, direct)}, true)
		return
	var active: Dictionary = {}
	if is_player:
		var keys: Vector2 = direct.local_input()["move"]
		if keys != _last_keys:
			_last_keys = keys
			_keys_changed = _clock
		var wish := Basis(Vector3.UP, direct.aim_yaw) * Vector3(keys.x, 0.0, keys.y)
		wish.y = 0.0
		if wish.length() > 0.01:
			var along := moved.dot(wish.normalized()) / maxf(delta, 0.0001)
			if along < -AGAINST_SPEED:
				active["against the keys"] = -along * delta
			elif speed > MIN_SPEED and rad_to_deg(moved.angle_to(wish)) > SIDEWAYS_ANGLE:
				active["sideways to the keys"] = moved.length()
		elif speed > MIN_SPEED and _clock - _keys_changed >= KEY_CHANGE_SECONDS:
			active["moving with no keys"] = moved.length()
	elif speed > MIN_SPEED:
		var dot := moved.normalized().dot(facing)
		if dot < BACKWARD_DOT:
			active["backwards"] = moved.length()
		elif rad_to_deg(acos(clampf(dot, -1.0, 1.0))) > NPC_SIDEWAYS_ANGLE:
			active["sideways"] = moved.length()
	var id := unit.get_instance_id()
	var open: Dictionary = _episodes.get(id, {})
	for kind: String in active:
		if not open.has(kind):
			open[kind] = {"time": 0.0, "metres": 0.0, "frames": 0, "gap": 0.0, "info": _context(unit, moved, delta, is_player, direct), "touching": {}}
		var episode: Dictionary = open[kind]
		episode["time"] += delta
		episode["metres"] += float(active[kind])
		episode["frames"] += 1
		episode["gap"] = 0.0
		for name: String in _touching(unit):
			episode["touching"][name] = true
	for kind: String in open.keys():
		if active.has(kind):
			continue
		var episode: Dictionary = open[kind]
		episode["gap"] += delta
		if episode["gap"] >= END_GAP:
			open.erase(kind)
			_emit(unit, is_player, kind, episode, false)
	if open.is_empty():
		_episodes.erase(id)
	else:
		_episodes[id] = open


func _emit(unit: Unit, is_player: bool, kind: String, episode: Dictionary, always: bool) -> void:
	var seconds := float(episode["time"])
	var metres := float(episode["metres"])
	if not always and (seconds < (HERO_MIN_SECONDS if is_player else NPC_MIN_SECONDS) or metres < (HERO_MIN_METRES if is_player else NPC_MIN_METRES)):
		return
	var who := "HERO" if is_player else "%s (player %d)" % [unit.name, unit.player]
	var key := ("hero " if is_player else "npc ") + kind
	_counts[key] = int(_counts.get(key, 0)) + 1
	var touching: Array = (episode.get("touching", {}) as Dictionary).keys()
	_write("%s %s for %.2f s, %.2f m; %s%s" % [who, kind, seconds, metres, episode["info"], ("; touching " + ", ".join(touching)) if not touching.is_empty() else ""])


func _context(unit: Unit, moved: Vector3, delta: float, is_player: bool, direct: DirectController) -> String:
	var parts: Array[String] = []
	if is_player:
		var keys: Dictionary = direct.local_input()
		parts.append("keys %s%s%s" % [_key_names(keys["move"]), " +run" if keys["run"] else "", " (keys changed %.2f s ago)" % (_clock - _keys_changed) if _clock - _keys_changed < KEY_CHANGE_SECONDS else ""])
	var asked := Vector2(unit.velocity.x, unit.velocity.z)
	parts.append("speed %.2f m/s (walk %.2f, run %.2f)" % [moved.length() / maxf(delta, 0.0001), unit.walk_speed, unit.run_speed])
	parts.append("velocity asked %s, moved %s, facing %s" % [str(asked.snapped(Vector2.ONE * 0.01)), str((Vector2(moved.x, moved.z) / maxf(delta, 0.0001)).snapped(Vector2.ONE * 0.01)), str(Vector2(-unit.global_basis.z.x, -unit.global_basis.z.z).normalized().snapped(Vector2.ONE * 0.01))])
	var flags: Array[String] = []
	if float(unit.get("_glide_left")) > 0.0:
		flags.append("unstick glide")
	if float(unit.get("_make_way_left")) > 0.0:
		flags.append("making way")
	if not unit.is_on_floor():
		flags.append("in the air")
	if unit.controller is AIController:
		var order: Command = (unit.controller as AIController).current()
		flags.append("order %s" % (Command.Kind.keys()[order.kind] if order else "none"))
	if not flags.is_empty():
		parts.append(", ".join(flags))
	parts.append("at %s" % str(unit.global_position.snapped(Vector3.ONE * 0.1)))
	var touching := _touching(unit)
	if not touching.is_empty():
		parts.append("first touching " + ", ".join(touching))
	return "; ".join(parts)


func _touching(unit: Unit) -> Array[String]:
	var names: Array[String] = []
	for index in unit.get_slide_collision_count():
		var collision := unit.get_slide_collision(index)
		var other := collision.get_collider() as Node
		if other == null:
			continue
		var label := "%s (%s, normal %s)" % [other.name, other.get_class(), str(collision.get_normal().snapped(Vector3.ONE * 0.1))]
		if not names.has(label):
			names.append(label)
	return names


func _key_names(move: Vector2) -> String:
	var names := ""
	if move.y < -0.1:
		names += "W"
	if move.y > 0.1:
		names += "S"
	if move.x < -0.1:
		names += "A"
	if move.x > 0.1:
		names += "D"
	return names if names != "" else "none"


func _write(line: String) -> void:
	var stamped := "[%7.2f s] %s" % [_clock, line]
	print("MOTION " + stamped)
	if _file:
		_file.store_line(stamped)
		_file.flush()
