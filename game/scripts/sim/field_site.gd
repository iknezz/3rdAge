class_name FieldSite
extends ResourceSite

const DEFAULT_LIMIT := 10
const SLOT_SPACING := 2.0
const SLOT_EDGE := 0.8
const SLOT_CLEARANCE := 1.2
const SLOT_ALPHA := 0.5
const SLOT_REACH := 0.6
const FALLBACK_RING := 2.5
const FALLBACK_SLOTS := 12
const DANCE_SPIN := 0.25
const DANCE_CLEARANCE := 0.5

var building: Building = null
var limit := DEFAULT_LIMIT
var slots: Array[Vector3] = []
var half_size := Vector2.ZERO
var _owners: Dictionary = {}
var _blocked: Dictionary = {}


func attach_to(owner_building: Building) -> void:
	building = owner_building
	unit_name = building.unit_name
	display_name = building.display_name
	var proto: Dictionary = AssetCache.unit(unit_name).get("proto", {})
	var resource: Variant = proto.get("initialresource", null)
	if resource is Dictionary:
		kind = str(resource.get("@resourcetype", "Food"))
	elif Modes.is_dance_building(unit_name):
		kind = Modes.DANCE
	initial = INF
	amount = INF
	radius = building.radius
	limit = maxi(int(float(proto.get("gathererlimit", DEFAULT_LIMIT))), 1)
	types.append(str(proto.get("@name", unit_name)))
	var unit_types: Variant = proto.get("unittype", [])
	for entry: Variant in (unit_types if unit_types is Array else [unit_types]):
		types.append(str(entry))
	_build_slots()
	add_to_group("resources")


func _build_slots() -> void:
	var visual := building.visual
	if kind == Modes.DANCE and visual:
		var inverse := building.global_transform.affine_inverse()
		for point: Vector3 in visual.dancer_points():
			var local := inverse * point
			if Vector2(local.x, local.z).length() < building.radius + DANCE_CLEARANCE:
				continue
			slots.append(Vector3(local.x, 0.0, local.z))
			half_size = half_size.max(Vector2(absf(local.x), absf(local.z)) + Vector2.ONE * SLOT_EDGE)
		if not slots.is_empty():
			return
	var extent := visual.ground_size() if visual else Vector2.ZERO
	var image: Image = visual.ground_image() if visual else null
	if extent == Vector2.ZERO or image == null:
		var count := maxi(FALLBACK_SLOTS, limit)
		var rings := ceili(float(count) / FALLBACK_SLOTS)
		half_size = Vector2.ONE * (building.radius + FALLBACK_RING * rings + SLOT_EDGE)
		for index in count:
			var ring := index % rings
			var around := floori(float(index) / rings)
			var per_ring := ceili(float(count) / rings)
			var angle := TAU * around / per_ring + ring * PI / per_ring
			slots.append(Vector3(cos(angle), 0.0, sin(angle)) * (building.radius + FALLBACK_RING * (ring + 1)))
		return
	half_size = extent * 0.5
	if image.is_compressed():
		image.decompress()
	var clearance := building.radius + SLOT_CLEARANCE
	var columns := int(floor((extent.x - SLOT_EDGE * 2.0) / SLOT_SPACING)) + 1
	var rows := int(floor((extent.y - SLOT_EDGE * 2.0) / SLOT_SPACING)) + 1
	var turn := Basis(Vector3.UP, ObjectVisual.GROUND_YAW)
	for column in columns:
		for row in rows:
			var local := Vector3((column - (columns - 1) * 0.5) * SLOT_SPACING, 0.0, (row - (rows - 1) * 0.5) * SLOT_SPACING)
			if maxf(absf(local.x), absf(local.z)) < clearance:
				continue
			var x := clampi(int((local.x / extent.x + 0.5) * image.get_width()), 0, image.get_width() - 1)
			var y := clampi(int((local.z / extent.y + 0.5) * image.get_height()), 0, image.get_height() - 1)
			if image.get_pixel(x, y).a < SLOT_ALPHA:
				continue
			slots.append(turn * local)


func family() -> String:
	return "Field"


func take(want: float) -> float:
	return want if is_available() else 0.0


func is_available() -> bool:
	return is_instance_valid(building) and building.is_targetable() and not building.dying and is_inside_tree()


func covers(point: Vector3) -> bool:
	if not is_available():
		return false
	var local := building.global_transform.affine_inverse() * point
	return absf(local.x) <= half_size.x and absf(local.z) <= half_size.y


func is_dance() -> bool:
	return kind == Modes.DANCE


func _spin() -> float:
	return fmod(Time.get_ticks_msec() * 0.001 * DANCE_SPIN, TAU) if is_dance() else 0.0


func _local_slot(index: int) -> Vector3:
	return slots[index].rotated(Vector3.UP, _spin()) if is_dance() else slots[index]


func slot_position(index: int) -> Vector3:
	var at := building.global_transform * _local_slot(index)
	return Vector3(at.x, WorldMap.height(at.x, at.z), at.z)


func slot_speed(index: int) -> float:
	return DANCE_SPIN * Vector2(slots[index].x, slots[index].z).length() if is_dance() else 0.0


func slot_facing(index: int) -> Vector3:
	if is_dance():
		var along := building.global_basis * Vector3.UP.cross(_local_slot(index))
		along.y = 0.0
		if along.length() > 0.01:
			return along.normalized()
	var inward := building.global_position - slot_position(index)
	inward.y = 0.0
	return inward.normalized() if inward.length() > 0.01 else -building.global_basis.z


func claim(unit: Unit, avoid: Dictionary = {}) -> int:
	var id := unit.get_instance_id()
	for index: int in _owners:
		if _owners[index] == id:
			if not avoid.has(index):
				return index
			_owners.erase(index)
			break
	_drop_stale()
	if _owners.size() >= limit:
		return -1
	var best := -1
	var best_distance := INF
	for index in slots.size():
		if _owners.has(index) or avoid.has(index) or not _slot_open(index):
			continue
		var distance := slot_position(index).distance_squared_to(unit.global_position)
		if distance < best_distance:
			best = index
			best_distance = distance
	if best >= 0:
		_owners[best] = id
	return best


func release(index: int) -> void:
	_owners.erase(index)


func open_slots() -> int:
	var count := 0
	for index in slots.size():
		if _slot_open(index):
			count += 1
	return count


func block(index: int) -> void:
	_owners.erase(index)
	_blocked[index] = NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map)


func is_full() -> bool:
	_drop_stale()
	return _owners.size() >= mini(limit, slots.size())


func workers() -> int:
	_drop_stale()
	return _owners.size()


func _drop_stale() -> void:
	for index: int in _owners.keys():
		var worker := instance_from_id(_owners[index]) as Unit
		var ai: AIController = worker.controller as AIController if worker else null
		var order: Command = ai.current() if ai else null
		if worker == null or not worker.is_alive() or order == null or order.kind != Command.Kind.GATHER or order.target != self:
			_owners.erase(index)


func _slot_open(index: int) -> bool:
	var map := get_world_3d().navigation_map
	var iteration := NavigationServer3D.map_get_iteration_id(map)
	if iteration == 0:
		return true
	if int(_blocked.get(index, -1)) == iteration:
		return false
	var at := slot_position(index)
	var near := NavigationServer3D.map_get_closest_point(map, at)
	if Vector2(near.x - at.x, near.z - at.z).length() > SLOT_REACH:
		_blocked[index] = iteration
		return false
	return true
