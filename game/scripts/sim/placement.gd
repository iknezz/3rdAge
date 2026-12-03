class_name Placement
extends RefCounted

const WALL_TYPE := "abstractwall"
const DOCK_TYPE := "abstractdock"
const WALL_CHECK_SHRINK := 0.9
const CHECK_HEIGHT := 2.0
const CHECK_LIFT := 0.3
const FIELD_MARGIN := 4.0
const RING_STEP := 3.0
const ANGLE_STEPS := 16
const MAX_STEP := 1.2
const SETTLE_SAMPLES := 4
const TRAIL_GAP := 2.0
const CHECK_HITS := 16
const PROP_GROUP := "props"
const FIELD_GAP := 0.5


static func slope(point: Vector3, radius: float) -> float:
	var lowest := INF
	var highest := -INF
	for offset: Vector2 in [Vector2.ZERO, Vector2(radius, radius), Vector2(-radius, radius), Vector2(radius, -radius), Vector2(-radius, -radius)]:
		var h := WorldMap.height(point.x + offset.x, point.z + offset.y)
		lowest = minf(lowest, h)
		highest = maxf(highest, h)
	return highest - lowest


static func settled_height(unit_name: String, point: Vector3, yaw: float) -> float:
	var center := WorldMap.height(point.x, point.z)
	if is_water_building(unit_name):
		return center
	var half := Vector2(footprint(unit_name), footprint_depth(unit_name))
	var turn := Basis(Vector3.UP, yaw)
	var lowest := center
	for i in SETTLE_SAMPLES + 1:
		for j in SETTLE_SAMPLES + 1:
			var local := Vector3(lerpf(-half.x, half.x, float(i) / SETTLE_SAMPLES), 0.0, lerpf(-half.y, half.y, float(j) / SETTLE_SAMPLES))
			var spot := point + turn * local
			lowest = minf(lowest, WorldMap.height(spot.x, spot.z))
	return lowest


static func is_water_building(unit_name: String) -> bool:
	if Techs.types_of(unit_name).has(DOCK_TYPE):
		return true
	for civ: String in AssetCache.manifest.get("civs", {}):
		for entry: Dictionary in AssetCache.manifest["civs"][civ].get("buildings", []):
			if str(entry.get("name", "")) == unit_name:
				return bool(entry.get("water", false))
	return unit_name == "Dock"


static func footprint(unit_name: String) -> float:
	return float(AssetCache.unit(unit_name).get("proto", {}).get("obstructionradiusx", 2.0)) * GameConfig.AOE3_UNIT_SCALE * GameConfig.BUILDING_SCALE


static func footprint_depth(unit_name: String) -> float:
	var proto: Dictionary = AssetCache.unit(unit_name).get("proto", {})
	return float(proto.get("obstructionradiusz", proto.get("obstructionradiusx", 2.0))) * GameConfig.AOE3_UNIT_SCALE * GameConfig.BUILDING_SCALE


static func is_wall(unit_name: String) -> bool:
	return Techs.types_of(unit_name).has(WALL_TYPE)


static func problem(world: Node3D, unit_name: String, point: Vector3, yaw: float, player: int, check_cost := true) -> String:
	if unit_name == TradeRoutes.POST:
		var socket_reason := TradeRoutes.socket_problem(point)
		if socket_reason == "" and check_cost and not Economy.can_afford(player, Economy.price(player, unit_name)):
			socket_reason = "need %s" % Economy.missing(player, Economy.price(player, unit_name))
		return socket_reason
	var radius := footprint(unit_name)
	var half := WorldMap.half_extents() - Vector2.ONE * (FIELD_MARGIN + radius)
	if absf(point.x) > half.x or absf(point.z) > half.y:
		return "too close to the edge"
	if is_water_building(unit_name):
		if WaterGrid.current == null or WaterGrid.current.nearest_water(point, int(ceil((radius + 4.0) / WaterGrid.CELL))) == null:
			return "must be built on the shore"
		if WorldMap.water_depth(point.x, point.z) > WaterGrid.DRAFT * 2.0:
			return "too far from the shore"
	else:
		if slope(point, radius) > MAX_STEP:
			return "the ground is too steep"
		if WorldMap.near_water(point.x, point.z, 0.3):
			return "too close to the water"
		if world.has_method("trail_distance") and float(world.call("trail_distance", point.x, point.z)) < maxf(radius, footprint_depth(unit_name)) + TRAIL_GAP:
			return "too close to the trade route"
		var field_reason := field_problem(world, unit_name, point, yaw)
		if field_reason != "":
			return field_reason
	if check_cost:
		var price := Economy.price(player, unit_name)
		if not Economy.can_afford(player, price):
			return "need %s" % Economy.missing(player, price)
	var wall := is_wall(unit_name)
	var shape := BoxShape3D.new()
	shape.size = Vector3(radius * 2.0, CHECK_HEIGHT, footprint_depth(unit_name) * 2.0) * (WALL_CHECK_SHRINK if wall else 1.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(Vector3.UP, yaw), point + Vector3.UP * (CHECK_LIFT + CHECK_HEIGHT * 0.5))
	query.collision_mask = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_UNITS) | GameConfig.layer_bit(GameConfig.PHYSICS_FOOTPRINT)
	var hits: Array[Dictionary] = world.get_world_3d().direct_space_state.intersect_shape(query, CHECK_HITS)
	for hit: Dictionary in hits:
		var collider: Object = Building.owner_of(hit.get("collider"))
		if wall and collider is Building and is_wall((collider as Building).unit_name):
			continue
		if collider is Building or collider is ResourceSite:
			return "something is in the way"
		if collider is Unit:
			return "units are in the way"
		if collider is Node and (collider as Node).is_in_group(PROP_GROUP):
			return "something is in the way"
	return ""


static func field_half(unit_name: String) -> Vector2:
	if not Building.makes_field(unit_name):
		return Vector2.ZERO
	var info: Variant = AssetCache.unit(unit_name).get("decal", {})
	if not info is Dictionary:
		return Vector2.ZERO
	return Vector2(float(info.get("width", 0.0)), float(info.get("height", 0.0))) * GameConfig.AOE3_UNIT_SCALE * GameConfig.BUILDING_SCALE * 0.5


static func field_problem(world: Node3D, unit_name: String, point: Vector3, yaw: float) -> String:
	var own_field := field_half(unit_name)
	var own := Vector2(footprint(unit_name), footprint_depth(unit_name)).max(own_field)
	for node in world.get_tree().get_nodes_in_group("buildings"):
		var other := node as Building
		if other == null or other.dying or not other.is_inside_tree():
			continue
		var other_field: Vector2 = other.field_site.half_size if other.field_site else field_half(other.unit_name)
		if other_field == Vector2.ZERO and own_field == Vector2.ZERO:
			continue
		var other_half := Vector2(other.radius, footprint_depth(other.unit_name)).max(other_field)
		if boxes_overlap(Vector2(point.x, point.z), own + Vector2.ONE * FIELD_GAP, yaw, Vector2(other.global_position.x, other.global_position.z), other_half, other.global_rotation.y):
			return "too close to a field" if other_field != Vector2.ZERO else "the field would cover a building"
	return ""


static func boxes_overlap(center_a: Vector2, half_a: Vector2, yaw_a: float, center_b: Vector2, half_b: Vector2, yaw_b: float) -> bool:
	var axes: Array[Vector2] = [Vector2(cos(yaw_a), -sin(yaw_a)), Vector2(sin(yaw_a), cos(yaw_a)), Vector2(cos(yaw_b), -sin(yaw_b)), Vector2(sin(yaw_b), cos(yaw_b))]
	var offset := center_b - center_a
	for axis in axes:
		var reach_a := half_a.x * absf(axis.dot(axes[0])) + half_a.y * absf(axis.dot(axes[1]))
		var reach_b := half_b.x * absf(axis.dot(axes[2])) + half_b.y * absf(axis.dot(axes[3]))
		if absf(offset.dot(axis)) > reach_a + reach_b:
			return false
	return true


static func find_spot(world: Node3D, unit_name: String, center: Vector3, yaw: float, player: int, min_distance: float, max_distance: float, random: RandomNumberGenerator) -> Variant:
	var offset := random.randf() * TAU
	var distance := min_distance
	while distance <= max_distance:
		for step in ANGLE_STEPS:
			var angle := offset + TAU * step / ANGLE_STEPS
			var point := center + Vector3(cos(angle), 0.0, sin(angle)) * distance
			point = Vector3(snappedf(point.x, GameConfig.BUILD_SNAP), 0.0, snappedf(point.z, GameConfig.BUILD_SNAP))
			point.y = WorldMap.height(point.x, point.z)
			if problem(world, unit_name, point, yaw, player, false) == "":
				return point
		distance += RING_STEP
	return null
