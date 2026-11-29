class_name WorldMap
extends RefCounted

const WATER_LEVEL := -1.2
const RIVER_DEPTH := 3.2
const RIVER_HALF_WIDTH := 6.0
const RIVER_BANK := 2.5
const FORD_DEPTH := 1.5
const FORD_HALF_WIDTH := 12.0
const FORD_FLAT := 0.8
const DEEP_WATER := 0.7
const RIVER := [Vector2(-130.0, -38.0), Vector2(-70.0, -44.0), Vector2(-20.0, -40.0), Vector2(30.0, -50.0), Vector2(80.0, -44.0), Vector2(130.0, -52.0)]
const FORDS := [Vector2(-22.0, -40.2), Vector2(42.0, -48.0)]
const PLATEAU_CENTER := Vector2(88.0, 52.0)
const PLATEAU_HALF := Vector2(30.0, 26.0)
const PLATEAU_HEIGHT := 7.0
const PLATEAU_EDGE := 1.0
const RAMP_CENTER := Vector2(49.5, 40.0)
const RAMP_HALF_WIDTH := 6.0
const RAMP_LENGTH := 22.0
const HILLS := [
	[Vector2(-80.0, 70.0), 26.0, 9.0],
	[Vector2(-20.0, 80.0), 22.0, 6.0],
	[Vector2(30.0, 10.0), 18.0, 3.0],
	[Vector2(-100.0, -90.0), 28.0, 8.0],
	[Vector2(0.0, -100.0), 20.0, 5.0],
	[Vector2(100.0, -20.0), 16.0, 4.0],
	[Vector2(-60.0, -70.0), 14.0, 3.5],
]
const FLAT_ZONES := [[Vector2(-36.0, 16.0), 26.0], [Vector2(40.0, -96.0), 26.0], [Vector2(0.0, 0.0), 22.0], [Vector2(0.0, -18.0), 12.0]]
const HANDMADE_SIZE := 256.0
const STARTS := [Vector3(-36.0, 0.0, 16.0), Vector3(40.0, 0.0, -96.0)]

static var data: MapData = null

const FORESTS := [[Vector2(-66.0, 18.0), Vector2(11.0, 20.0)], [Vector2(80.0, -98.0), Vector2(11.0, 20.0)], [Vector2(96.0, 58.0), Vector2(14.0, 10.0)], [Vector2(-90.0, 75.0), Vector2(14.0, 12.0)]]


static func use(map: MapData) -> void:
	data = map


static func size() -> Vector2:
	return data.size if data else Vector2(HANDMADE_SIZE, HANDMADE_SIZE)


static func half_extents() -> Vector2:
	return size() * 0.5


static func height(x: float, z: float) -> float:
	if data:
		return data.height(x, z)
	return handmade_height(x, z)


static func handmade_height(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var h := 0.0
	for hill: Array in HILLS:
		var distance: float = point.distance_to(hill[0])
		h += float(hill[2]) * exp(-pow(distance / float(hill[1]), 2.0) * 2.0)
	h += _plateau(point)
	for zone: Array in FLAT_ZONES:
		var weight := smoothstep(float(zone[1]), float(zone[1]) * 0.6, point.distance_to(zone[0]))
		h = lerpf(h, 0.0, weight)
	h -= _river_cut(point)
	return h


static func is_water(x: float, z: float) -> bool:
	if data:
		return data.water_depth(x, z) > 0.15
	return height(x, z) < WATER_LEVEL - 0.15


static func is_deep_water(x: float, z: float) -> bool:
	if data:
		return data.water_depth(x, z) > DEEP_WATER
	return height(x, z) < WATER_LEVEL - DEEP_WATER


static func water_depth(x: float, z: float) -> float:
	if data:
		return data.water_depth(x, z)
	return WATER_LEVEL - height(x, z)


static func water_surface(x: float, z: float) -> float:
	if data:
		var tile := data.tile_at(x, z)
		return data.water_surface(x, z) if data.is_wet_tile(tile.x, tile.y) else height(x, z)
	return WATER_LEVEL


static func near_water(x: float, z: float, margin: float) -> bool:
	if data:
		return data.near_water(x, z, margin)
	return height(x, z) < WATER_LEVEL + margin


static func start_spots() -> Array[Vector3]:
	if data:
		return data.start_spots()
	var result: Array[Vector3] = []
	for spot: Vector3 in STARTS:
		result.append(spot)
	return result


static func forest_weight(x: float, z: float) -> float:
	if data:
		return 0.0
	return handmade_forest(x, z)


static func handmade_forest(x: float, z: float) -> float:
	var best := 0.0
	for forest: Array in FORESTS:
		var offset: Vector2 = (Vector2(x, z) - (forest[0] as Vector2)).abs() / (forest[1] as Vector2)
		best = maxf(best, 1.0 - smoothstep(0.85, 1.25, maxf(offset.x, offset.y)))
	return best


static func river_distance(point: Vector2) -> float:
	var best := INF
	for index in RIVER.size() - 1:
		best = minf(best, _segment_distance(point, RIVER[index], RIVER[index + 1]))
	return best


static func _plateau(point: Vector2) -> float:
	var offset := (point - PLATEAU_CENTER).abs() - PLATEAU_HALF
	var outside := maxf(offset.x, offset.y)
	var top := PLATEAU_HEIGHT * (1.0 - smoothstep(-PLATEAU_EDGE, 0.0, outside))
	var along := point - RAMP_CENTER
	var ramp_direction := Vector2(1.0, 0.45).normalized()
	var t := along.dot(ramp_direction)
	var side := absf(along.dot(Vector2(-ramp_direction.y, ramp_direction.x)))
	if side < RAMP_HALF_WIDTH + 2.0 and t > -RAMP_LENGTH * 0.5 and t < RAMP_LENGTH * 0.5:
		var ramp := PLATEAU_HEIGHT * clampf((t + RAMP_LENGTH * 0.5) / RAMP_LENGTH, 0.0, 1.0)
		top = maxf(top, ramp * (1.0 - smoothstep(RAMP_HALF_WIDTH, RAMP_HALF_WIDTH + 2.0, side)))
	return top


static func _river_cut(point: Vector2) -> float:
	var distance := river_distance(point)
	var depth := RIVER_DEPTH
	for ford: Vector2 in FORDS:
		var near := point.distance_to(ford)
		depth = lerpf(FORD_DEPTH, depth, smoothstep(FORD_HALF_WIDTH * FORD_FLAT, FORD_HALF_WIDTH, near)) if near < FORD_HALF_WIDTH else depth
	return depth * (1.0 - smoothstep(RIVER_HALF_WIDTH, RIVER_HALF_WIDTH + RIVER_BANK, distance))


static func _segment_distance(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((point - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return point.distance_to(a + ab * t)
