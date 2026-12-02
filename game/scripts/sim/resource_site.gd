class_name ResourceSite
extends StaticBody3D

signal depleted(site: ResourceSite)

const MIN_HEIGHT := 1.0
const SETTLE_RADIUS := 1.2
const HERD_TYPE := "Herdable"
const TREE_TYPE := "Tree"
const HERD_FATTEN_ACTION := "AutoGather"
const CONVERTER_TYPE := "ConvertsHerds"
const CONVERT_RANGE := 6.0
const PEN_SEEK_RANGE := 80.0
const PEN_REACH := 3.5
const HERD_THINK := 1.0
const HERD_ARRIVE := 0.4
const HOLD_AFTER_GATHER := 1.5
const PREY_PICK_SHARE := 0.8
const CARCASS_HEIGHT := 0.9
const AIM_SHARE := 0.6
const ROAM_RADIUS := 7.0
const ROAM_STEP_MIN := 1.5
const ROAM_WAIT_MIN := 5.0
const ROAM_WAIT_MAX := 14.0
const ROAM_TRIES := 6
const FLEE_DISTANCE := 10.0
const FLEE_SECONDS := 3.0
const FLEE_TRIES := 9
const FLEE_TURN := 0.45
const HERD_ALARM := 10.0
const WATER_MARGIN := 1.0
const RUN_FACTOR := 1.8
const SPOT_GAP := 1.1
const SPOT_MIN := 4
const SPOT_MAX := 24
const SPOT_CLEAR := 0.3
const SPOT_PROBE_HEIGHT := 0.9
const SPOT_SNAP := 0.45
const SPOT_INSIDE := 0.3
const SPOT_MARGIN := 0.1
const SPOT_MOVED := 0.3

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
var hp := 0.0
var _pick: CylinderShape3D = null
var _pick_holder: CollisionShape3D = null
var run_speed := 0.0
var _home := Vector3.INF
var _roam_wait := 0.0
var _flee_left := 0.0
var _pace := 0.0
var _spots: Array[Vector3] = []
var _spot_center := Vector3.INF
var _spot_iteration := -1
var _spot_state: Dictionary = {}
var _spot_owners: Dictionary = {}


func setup(name_in_cache: String) -> bool:
	unit_name = name_in_cache
	visual = ObjectVisual.new()
	visual.draw_distance = ObjectVisual.RESOURCE_DISTANCE
	visual.name = "Visual"
	var listed: Variant = AssetCache.unit(unit_name).get("proto", {}).get("unittype", [])
	var early_types: Array = listed if listed is Array else [listed]
	visual.animate = GameConfig.ANIMATED_RESOURCES.any(func(kind: String) -> bool: return early_types.has(kind))
	if early_types.has(TREE_TYPE):
		visual.size_scale = GameConfig.TREE_SCALE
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
	_pick = shape
	_pick_holder = collider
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
		if huntable or herd:
			var size := visual.bounds().size
			_pick.radius = maxf(_pick.radius, maxf(size.x, size.z) * 0.5 * PREY_PICK_SHARE)
	if huntable:
		hp = float(proto.get("maxhitpoints", 1.0))
		walk_speed = float(proto.get("maxvelocity", 2.0)) * GameConfig.AOE3_UNIT_SCALE
		run_speed = float(proto.get("maxrunvelocity", walk_speed * RUN_FACTOR / GameConfig.AOE3_UNIT_SCALE)) * GameConfig.AOE3_UNIT_SCALE
		_roam_wait = randf_range(0.0, ROAM_WAIT_MAX)
	_settle()
	_home = global_position
	return true


func chest_position() -> Vector3:
	var tall := _pick.height if _pick else 1.0
	return global_position + Vector3.UP * maxf(tall * (AIM_SHARE if alive else 0.25), 0.2)


func hurt(amount: float, from := Vector3.INF) -> void:
	if not alive:
		return
	hp -= amount
	if hp <= 0.0:
		kill()
		return
	if from == Vector3.INF:
		return
	flee_from(from)
	for node in get_tree().get_nodes_in_group("resources"):
		var kin := node as ResourceSite
		if kin and kin != self and kin.alive and kin.unit_name == unit_name and kin.global_position.distance_to(global_position) <= HERD_ALARM:
			kin.flee_from(from)


func flee_from(point: Vector3) -> void:
	if not alive or not Net.simulates():
		return
	var away := global_position - point
	away.y = 0.0
	if away.length() < 0.01:
		away = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	away = away.normalized()
	for attempt in FLEE_TRIES:
		var turn := FLEE_TURN * ceilf(attempt / 2.0) * (1.0 if attempt % 2 == 0 else -1.0)
		var spot := global_position + away.rotated(Vector3.UP, turn) * FLEE_DISTANCE
		if _dry(spot):
			_home = spot
			_flee_left = FLEE_SECONDS
			_head_to(spot, run_speed)
			return


func _dry(spot: Vector3) -> bool:
	var half := WorldMap.half_extents() - Vector2.ONE * 4.0
	if absf(spot.x) > half.x or absf(spot.z) > half.y:
		return false
	return not WorldMap.near_water(spot.x, spot.z, WATER_MARGIN) and Placement.slope(spot, 1.0) < Placement.MAX_STEP


func _head_to(spot: Vector3, speed: float) -> void:
	_goal = Vector3(spot.x, WorldMap.height(spot.x, spot.z), spot.z)
	_walking = true
	_pace = speed
	Net.unit_event(self, "roam", [_goal, speed])


func _roam(delta: float) -> void:
	if _flee_left > 0.0:
		_flee_left -= delta
		return
	if _walking:
		return
	_roam_wait -= delta
	if _roam_wait > 0.0:
		return
	_roam_wait = randf_range(ROAM_WAIT_MIN, ROAM_WAIT_MAX)
	for attempt in ROAM_TRIES:
		var angle := randf() * TAU
		var spot := _home + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(ROAM_STEP_MIN, ROAM_RADIUS)
		if _dry(spot):
			_head_to(spot, walk_speed)
			return


func _lie_down() -> void:
	if _pick == null or collision_layer != GameConfig.layer_bit(GameConfig.PHYSICS_PICK):
		return
	var size := visual.bounds().size
	_pick.radius = maxf(_pick.radius, maxf(size.y, maxf(size.x, size.z)) * 0.5)
	_pick.height = CARCASS_HEIGHT
	_pick_holder.position.y = CARCASS_HEIGHT * 0.5


func _read_herd(proto: Dictionary) -> void:
	var carry: Variant = proto.get("carrycapacity", {})
	capacity = float(carry.get("#text", initial)) if carry is Dictionary else initial
	walk_speed = float(proto.get("maxvelocity", 4.0)) * GameConfig.AOE3_UNIT_SCALE
	_pen_angle = randf() * TAU
	_think = randf() * HERD_THINK
	_read_herd_rates(proto)


func _read_herd_rates(proto: Dictionary) -> void:
	fatten_rates.clear()
	xp_rate = 0.0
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
	refresh_from_techs()
	Net.unit_event(self, "herd", [owner_player, _goal, _walking])


func refresh_from_techs() -> void:
	if herd and owner_player > 0:
		_read_herd_rates(Techs.proto(owner_player, unit_name))


func set_initial_amount(value: float) -> void:
	initial = value
	amount = value


func _physics_process(delta: float) -> void:
	if alive and not herd:
		if Net.simulates():
			_roam(delta)
		_walk(delta)
		return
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
			amount = minf(capacity, amount + _fatten_rate(pen) * Techs.workrate_factor(owner_player, HERD_TYPE, HERD_FATTEN_ACTION) * delta * pace)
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
		visual.set_walking(moving, "Run" if moving and not herd and _pace > walk_speed * 1.2 else "Walk")
	if not moving:
		return
	var offset := Vector3(_goal.x - global_position.x, 0.0, _goal.z - global_position.z)
	if offset.length() <= HERD_ARRIVE:
		_walking = false
		return
	var speed := _pace if _pace > 0.0 and not herd else walk_speed
	var step := offset.normalized() * minf(speed * delta, offset.length())
	var next := global_position + step
	if not herd and WorldMap.near_water(next.x, next.z, WATER_MARGIN * 0.5):
		_walking = false
		return
	global_position = Vector3(next.x, WorldMap.height(next.x, next.z), next.z)
	rotation.y = atan2(-offset.x, -offset.z)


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


func spot_ring() -> float:
	var body := maxf(radius * GameConfig.RESOURCE_COLLIDER_FACTOR, 0.2)
	return clampf(body + Field.AGENT_RADIUS + SPOT_MARGIN, radius + SPOT_INSIDE, radius + GameConfig.WORK_REACH - SPOT_MARGIN)


func spot_position(index: int) -> Vector3:
	return _spots[index] if index >= 0 and index < _spots.size() else global_position


func claim_spot(unit: Unit, avoid: Dictionary = {}) -> int:
	_refresh_spots()
	var id := unit.get_instance_id()
	for index: int in _spot_owners:
		if _spot_owners[index] == id:
			if _spot_open(index) and not avoid.has(index):
				return index
			_spot_owners.erase(index)
			break
	_drop_stale_spots()
	var best := -1
	var best_distance := INF
	for index in _spots.size():
		if _spot_owners.has(index) or avoid.has(index) or not _spot_open(index):
			continue
		var distance := _spots[index].distance_squared_to(unit.global_position)
		if distance < best_distance:
			best = index
			best_distance = distance
	if best >= 0:
		_spot_owners[best] = id
	return best


func block_spot(index: int) -> void:
	_spot_owners.erase(index)
	_spot_state[index] = false


func release_spot(index: int) -> void:
	_spot_owners.erase(index)


func has_open_spot(unit: Unit) -> bool:
	_refresh_spots()
	_drop_stale_spots()
	var id := unit.get_instance_id()
	for index in _spots.size():
		if (not _spot_owners.has(index) or _spot_owners[index] == id) and _spot_open(index):
			return true
	return false


func open_spots() -> int:
	_refresh_spots()
	var count := 0
	for index in _spots.size():
		if _spot_open(index):
			count += 1
	return count


func _refresh_spots() -> void:
	var iteration := NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map)
	var moved := _spot_center == Vector3.INF or Vector2(global_position.x - _spot_center.x, global_position.z - _spot_center.z).length() > SPOT_MOVED
	if not moved and iteration == _spot_iteration:
		return
	_spot_iteration = iteration
	_spot_state.clear()
	if not moved and not _spots.is_empty():
		return
	_spot_center = global_position
	_spots.clear()
	var ring := spot_ring()
	var count := clampi(int(ceil(TAU * ring / SPOT_GAP)), SPOT_MIN, SPOT_MAX)
	for index in count:
		var angle := TAU * index / count
		var at := global_position + Vector3(cos(angle), 0.0, sin(angle)) * ring
		_spots.append(Vector3(at.x, WorldMap.height(at.x, at.z), at.z))


func _spot_open(index: int) -> bool:
	if _spot_state.has(index):
		return bool(_spot_state[index])
	var at := _spots[index]
	var open := not WorldMap.near_water(at.x, at.z, SPOT_CLEAR) and not WorldMap.is_deep_water(at.x, at.z)
	var map := get_world_3d().navigation_map
	if open and _spot_iteration > 0:
		var near := NavigationServer3D.map_get_closest_point(map, at)
		open = Vector2(near.x - at.x, near.z - at.z).length() <= SPOT_SNAP and absf(near.y - at.y) <= Field.AGENT_HEIGHT
		if open:
			_spots[index] = near
			at = near
	if open:
		var probe := SphereShape3D.new()
		probe.radius = SPOT_CLEAR
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = probe
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * SPOT_PROBE_HEIGHT)
		query.collision_mask = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_FOOTPRINT)
		query.exclude = [get_rid()]
		for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 4):
			var collider: Object = Building.owner_of(hit.get("collider"))
			if collider is ResourceSite or collider is Building:
				open = false
				break
	_spot_state[index] = open
	return open


func _drop_stale_spots() -> void:
	for index: int in _spot_owners.keys():
		var worker := instance_from_id(_spot_owners[index]) as Unit
		var ai: AIController = worker.controller as AIController if worker else null
		var order: Command = ai.current() if ai else null
		if worker == null or not worker.is_alive() or order == null or order.kind != Command.Kind.GATHER or order.target != self:
			_spot_owners.erase(index)


func usable_by(player: int) -> bool:
	return not herd or owner_player == 0 or owner_player == player


func needs_kill() -> bool:
	return alive


func kill() -> void:
	if not alive:
		return
	alive = false
	_walking = false
	if visual:
		visual.set_walking(false)
	visual.play_once("Death")
	_lie_down()
	Net.unit_event(self, "killed")


func apply_event(kind: String, args: Array) -> void:
	if kind == "killed" and alive:
		alive = false
		_walking = false
		visual.set_walking(false)
		visual.play_once("Death")
		_lie_down()
	elif kind == "roam" and args.size() >= 2:
		_goal = args[0]
		_pace = float(args[1])
		_walking = true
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
