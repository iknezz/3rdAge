class_name Placement
extends RefCounted

const WALL_TYPE := "abstractwall"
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
	for civ: String in AssetCache.manifest.get("civs", {}):
		for entry: Dictionary in AssetCache.manifest["civs"][civ].get("buildings", []):
			if str(entry.get("name", "")) == unit_name:
				return bool(entry.get("water", false))
	return unit_name == "Dock"


static func footprint(unit_name: String) -> float:
	return float(AssetCache.unit(unit_name).get("proto", {}).get("obstructionradiusx", 2.0)) * GameConfig.AOE3_UNIT_SCALE


static func footprint_depth(unit_name: String) -> float:
	var proto: Dictionary = AssetCache.unit(unit_name).get("proto", {})
	return float(proto.get("obstructionradiusz", proto.get("obstructionradiusx", 2.0))) * GameConfig.AOE3_UNIT_SCALE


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
	query.collision_mask = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
	var hits: Array[Dictionary] = world.get_world_3d().direct_space_state.intersect_shape(query, CHECK_HITS)
	for hit: Dictionary in hits:
		var collider: Object = hit.get("collider")
		if wall and collider is Building and is_wall((collider as Building).unit_name):
			continue
		if collider is Building or collider is ResourceSite:
			return "something is in the way"
		if collider is Unit:
			return "units are in the way"
		if collider is Node and (collider as Node).is_in_group(PROP_GROUP):
			return "something is in the way"
	return ""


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
