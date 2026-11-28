class_name ResourceSite
extends StaticBody3D

signal depleted(site: ResourceSite)

const MIN_HEIGHT := 1.0
const SETTLE_RADIUS := 1.2
const HERD_TYPE := "Herdable"
const CONVERTER_TYPE := "ConvertsHerds"
const CONVERT_RANGE := 6.0
const PEN_SEEK_RANGE := 80.0
const PEN_REACH := 3.5
const HERD_THINK := 1.0
const HERD_ARRIVE := 0.4
const HOLD_AFTER_GATHER := 1.5

var unit_name := ""
var kind := "Wood"
var amount := 0.0
var initial := 0.0
var radius := 0.5
var types: Array[String] = []
var visual: ObjectVisual = null
var display_name := ""
var _family := ""
var huntable := false
var alive := false
var herd := false
var owner_player := 0
var capacity := 0.0
var fatten_rates: Dictionary = {}
var xp_rate := 0.0
var walk_speed := 0.0
var _goal := Vector3.INF
var _walking := false
var _think := 0.0
var _held := 0.0
var _pen_angle := 0.0


func setup(name_in_cache: String) -> bool:
	unit_name = name_in_cache
	visual = ObjectVisual.new()
	visual.draw_distance = ObjectVisual.RESOURCE_DISTANCE
	visual.name = "Visual"
	var listed: Variant = AssetCache.unit(unit_name).get("proto", {}).get("unittype", [])
	var early_types: Array = listed if listed is Array else [listed]
	visual.animate = GameConfig.ANIMATED_RESOURCES.any(func(kind: String) -> bool: return early_types.has(kind))
	add_child(visual)
	if not visual.build(unit_name, 0):
		return false
	var proto: Dictionary = visual.manifest.get("proto", {})
	display_name = str(visual.manifest.get("display_name", unit_name))
	var resource: Variant = proto.get("initialresource", {})
	if resource is Dictionary:
		kind = str(resource.get("@resourcetype", kind))
		initial = float(resource.get("#text", 0.0))
	amount = initial
	radius = float(proto.get("obstructionradiusx", 0.5)) * GameConfig.AOE3_UNIT_SCALE
	types.append(str(proto.get("@name", unit_name)))
	var unit_types: Variant = proto.get("unittype", [])
	for entry: Variant in (unit_types if unit_types is Array else [unit_types]):
		types.append(str(entry))
	collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
	collision_mask = 0
	var shape := CylinderShape3D.new()
	shape.radius = maxf(radius * GameConfig.RESOURCE_COLLIDER_FACTOR, 0.2)
	shape.height = maxf(visual.bounds().size.y, MIN_HEIGHT)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.height * 0.5
	add_child(collider)
	add_to_group("resources")
	huntable = types.has("Huntable")
	alive = huntable
	herd = types.has(HERD_TYPE)
	if herd:
		_read_herd(proto)
	if not types.has("AnimalPrey") and not types.has("AbstractResourceCrate"):
		add_to_group(GameConfig.NAVIGATION_GROUP)
	else:
		collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_PICK)
	_settle()
	return true


func _read_herd(proto: Dictionary) -> void:
	var carry: Variant = proto.get("carrycapacity", {})
	capacity = float(carry.get("#text", initial)) if carry is Dictionary else initial
	walk_speed = float(proto.get("maxvelocity", 4.0)) * GameConfig.AOE3_UNIT_SCALE
	_pen_angle = randf() * TAU
	_think = randf() * HERD_THINK
	var actions: Variant = proto.get("protoaction", [])
	for action: Variant in (actions if actions is Array else [actions]):
		if not action is Dictionary:
			continue
		var rates: Variant = action.get("rate", [])
		for rate: Variant in (rates if rates is Array else [rates]):
			if not rate is Dictionary:
				continue
			if action.get("name") == "Gather":
				fatten_rates[str(rate.get("@type", "")).to_lower()] = float(rate.get("#text", 0.0))
			elif action.get("name") == "AutoGatherXP":
				xp_rate = float(rate.get("#text", 0.0))


func claim_herd(player: int) -> void:
	if owner_player == player:
		return
	owner_player = player
	Net.unit_event(self, "herd", [owner_player, _goal, _walking])


func _physics_process(delta: float) -> void:
	if not herd or amount <= 0.0:
		return
	_held = maxf(0.0, _held - delta)
	if Net.simulates():
		_think -= delta
		if _think <= 0.0:
			_think += HERD_THINK
			_herd_think()
		var pen := _pen_in_reach()
		var pace := Economy.speed_factor(owner_player) if owner_player > 0 else 1.0
		if pen and _held <= 0.0:
			amount = minf(capacity, amount + _fatten_rate(pen) * delta * pace)
		if owner_player > 0 and xp_rate > 0.0:
			HomeCity.add_xp(owner_player, xp_rate * delta * pace)
	_walk(delta)


func _herd_think() -> void:
	if owner_player == 0:
		var taker := _converter_near()
		if taker > 0:
			claim_herd(taker)
		return
	var pen := _nearest_pen()
	var goal := Vector3.INF
	if pen and _held <= 0.0:
		var flat := Vector3(global_position.x - pen.global_position.x, 0.0, global_position.z - pen.global_position.z)
		var reach := pen.radius + PEN_REACH
		if flat.length() > reach:
			var side := Vector3.RIGHT.rotated(Vector3.UP, _pen_angle) * (pen.radius + PEN_REACH * 0.6)
			goal = pen.global_position + side
	if goal != _goal:
		_goal = goal
		_walking = goal != Vector3.INF
		Net.unit_event(self, "herd", [owner_player, _goal, _walking])


func _walk(delta: float) -> void:
	var moving := _walking and _held <= 0.0 and _goal != Vector3.INF
	if visual:
		visual.set_walking(moving)
	if not moving:
		return
	var offset := Vector3(_goal.x - global_position.x, 0.0, _goal.z - global_position.z)
	if offset.length() <= HERD_ARRIVE:
		_walking = false
		return
	var step := offset.normalized() * minf(walk_speed * delta, offset.length())
	var next := global_position + step
	global_position = Vector3(next.x, WorldMap.height(next.x, next.z), next.z)
	rotation.y = atan2(offset.x, offset.z)


func _converter_near() -> int:
	var best := 0
	var best_distance := CONVERT_RANGE
	for group: String in ["units", "buildings"]:
		for node in get_tree().get_nodes_in_group(group):
			var player := int(node.get("player")) if node.get("player") != null else 0
			if player <= 0 or player == GameConfig.GUARDIAN_PLAYER:
				continue
			var converts := (node as Unit).unit_types.has(CONVERTER_TYPE) if node is Unit else Techs.types_of(str(node.get("unit_name"))).has(CONVERTER_TYPE.to_lower())
			if not converts:
				continue
			var reach := best_distance + (float(node.get("radius")) if node is Building else 0.0)
			var distance := (node as Node3D).global_position.distance_to(global_position)
			if distance <= reach:
				best = player
				best_distance = distance - (float(node.get("radius")) if node is Building else 0.0)
	return best


func _nearest_pen() -> Building:
	var best: Building = null
	var best_distance := PEN_SEEK_RANGE
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or building.player != owner_player or not building.is_complete() or building.dying:
			continue
		if _fatten_rate(building) <= 0.0:
			continue
		var distance := building.global_position.distance_to(global_position)
		if distance < best_distance:
			best = building
			best_distance = distance
	return best


func _pen_in_reach() -> Building:
	if owner_player <= 0 or amount >= capacity:
		return null
	var pen := _nearest_pen()
	if pen and Vector2(pen.global_position.x - global_position.x, pen.global_position.z - global_position.z).length() <= pen.radius + PEN_REACH:
		return pen
	return null


func _fatten_rate(building: Building) -> float:
	var best := 0.0
	for entry: String in Techs.types_of(building.unit_name):
		best = maxf(best, float(fatten_rates.get(entry, 0.0)))
	return best


func usable_by(player: int) -> bool:
	return not herd or owner_player == 0 or owner_player == player


func needs_kill() -> bool:
	return alive


func kill() -> void:
	if not alive:
		return
	alive = false
	visual.play_once("Death")
	Net.unit_event(self, "killed")


func apply_event(kind: String, args: Array) -> void:
	if kind == "killed" and alive:
		alive = false
		visual.play_once("Death")
	elif kind == "herd" and args.size() >= 3:
		owner_player = int(args[0])
		_goal = args[1]
		_walking = bool(args[2])


func _settle() -> void:
	if radius < SETTLE_RADIUS:
		return
	var lowest := INF
	for offset: Vector2 in [Vector2.ZERO, Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
		lowest = minf(lowest, WorldMap.height(global_position.x + offset.x, global_position.z + offset.y))
	if lowest < global_position.y:
		position.y -= global_position.y - lowest


func take(want: float) -> float:
	if amount <= 0.0:
		return 0.0
	_held = HOLD_AFTER_GATHER
	var got := minf(want, amount)
	amount -= got
	if amount <= 0.0:
		amount = 0.0
		depleted.emit(self)
		remove_from_group("resources")
		remove_from_group(GameConfig.NAVIGATION_GROUP)
		queue_free()
	return got


func is_available() -> bool:
	return amount > 0.0 and is_inside_tree() and not is_queued_for_deletion()


func family() -> String:
	if _family == "":
		_family = kind
		for entry: String in GameConfig.GATHER_FAMILIES:
			if types.has(entry):
				_family = entry
				break
	return _family


func work_anim() -> String:
	for entry: String in GameConfig.GATHER_ANIMS:
		if types.has(entry):
			return GameConfig.GATHER_ANIMS[entry]
	return str(GameConfig.GATHER_ANIMS.get(kind, ""))
