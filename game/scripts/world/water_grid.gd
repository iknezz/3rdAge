class_name WaterGrid
extends RefCounted

const CELL := 2.0
const DRAFT := 1.0
const SEARCH_RINGS := 25
const DETOUR_CLEAR_CELLS := 1.5

static var current: WaterGrid = null

var columns := 0
var rows := 0
var astar := AStarGrid2D.new()
var open_cells := 0
var _path: Dictionary = {}
var _region := PackedInt32Array()
var _region_sizes := PackedInt32Array()


static func build_for_map() -> WaterGrid:
	var grid := WaterGrid.new()
	grid._build()
	current = grid
	return grid


func _build() -> void:
	var size := WorldMap.size()
	columns = int(ceil(size.x / CELL))
	rows = int(ceil(size.y / CELL))
	astar.region = Rect2i(0, 0, columns, rows)
	astar.cell_size = Vector2(CELL, CELL)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for row in rows:
		for column in columns:
			var point := cell_center(Vector2i(column, row))
			var wet := WorldMap.water_depth(point.x, point.z) >= DRAFT
			astar.set_point_solid(Vector2i(column, row), not wet)
			if wet:
				open_cells += 1
	_label_regions()


func _label_regions() -> void:
	_region.resize(columns * rows)
	_region.fill(-1)
	var label := 0
	for start in columns * rows:
		if _region[start] != -1 or astar.is_point_solid(Vector2i(start % columns, start / columns)):
			continue
		_region[start] = label
		var stack := PackedInt32Array([start])
		while not stack.is_empty():
			var index := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var column := index % columns
			var row := index / columns
			for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var cell := Vector2i(column, row) + step
				if cell.x < 0 or cell.y < 0 or cell.x >= columns or cell.y >= rows:
					continue
				var next := cell.y * columns + cell.x
				if _region[next] == -1 and not astar.is_point_solid(cell):
					_region[next] = label
					stack.append(next)
		label += 1
	_region_sizes.resize(label)
	_region_sizes.fill(0)
	for index in _region:
		if index >= 0:
			_region_sizes[index] += 1


func region_of(point: Vector3) -> int:
	var water: Variant = nearest_water(point, 6)
	if water == null:
		return -1
	var cell := cell_of(water)
	return _region[cell.y * columns + cell.x]


func region_size(label: int) -> int:
	return _region_sizes[label] if label >= 0 and label < _region_sizes.size() else 0


func connected(from: Vector3, to: Vector3) -> bool:
	var region := region_of(from)
	return region != -1 and region == region_of(to)


func cell_of(point: Vector3) -> Vector2i:
	var half := WorldMap.half_extents()
	return Vector2i(clampi(int((point.x + half.x) / CELL), 0, columns - 1), clampi(int((point.z + half.y) / CELL), 0, rows - 1))


func cell_center(cell: Vector2i) -> Vector3:
	var half := WorldMap.half_extents()
	return Vector3(-half.x + (cell.x + 0.5) * CELL, 0.0, -half.y + (cell.y + 0.5) * CELL)


func navigable(point: Vector3) -> bool:
	var half := WorldMap.half_extents()
	if absf(point.x) > half.x - CELL or absf(point.z) > half.y - CELL:
		return false
	return not astar.is_point_solid(cell_of(point))


func has_water() -> bool:
	return open_cells > 0


func nearest_water(point: Vector3, max_rings := SEARCH_RINGS) -> Variant:
	var center := cell_of(point)
	if not astar.is_point_solid(center):
		return cell_center(center)
	for ring in range(1, max_rings + 1):
		var best: Variant = null
		var best_distance := INF
		for dx in range(-ring, ring + 1):
			for dz in range(-ring, ring + 1):
				if absi(dx) != ring and absi(dz) != ring:
					continue
				var cell := center + Vector2i(dx, dz)
				if cell.x < 0 or cell.y < 0 or cell.x >= columns or cell.y >= rows or astar.is_point_solid(cell):
					continue
				var candidate := cell_center(cell)
				var distance := candidate.distance_to(Vector3(point.x, 0.0, point.z))
				if distance < best_distance:
					best_distance = distance
					best = candidate
		if best != null:
			return best
	return null


func direction(from: Vector3, to: Vector3, owner_id: int) -> Vector3:
	var goal: Variant = nearest_water(to)
	if goal == null or not connected(from, goal):
		return Vector3.ZERO
	var start := cell_of(from)
	var end := cell_of(goal)
	var key := owner_id
	var cached: Dictionary = _path.get(key, {})
	if cached.get("end", Vector2i(-1, -1)) != end or (cached.get("points", []) as Array).is_empty():
		var points := astar.get_id_path(start if not astar.is_point_solid(start) else cell_of(nearest_water(from, 4) if nearest_water(from, 4) != null else from), end)
		cached = {"end": end, "points": Array(points)}
		_path[key] = cached
	var points: Array = cached["points"]
	while points.size() > 1 and cell_center(points[0]).distance_to(Vector3(from.x, 0.0, from.z)) < CELL * 1.5:
		points.pop_front()
	var target: Vector3 = cell_center(points[0]) if not points.is_empty() else goal
	var flat := target - Vector3(from.x, 0.0, from.z)
	if flat.length() < 0.5 and points.size() <= 1:
		var final := (goal as Vector3) - Vector3(from.x, 0.0, from.z)
		return final.normalized() if final.length() > 0.5 else Vector3.ZERO
	return flat.normalized()


func detour(ship: Unit, blockers: Array) -> bool:
	var cached: Dictionary = _path.get(ship.get_instance_id(), {})
	if not cached.has("end"):
		return false
	var here := Vector2(ship.global_position.x, ship.global_position.z)
	var closed: Array[Vector2i] = []
	for blocker: Unit in blockers:
		var ends := blocker.hull_segment(blocker.global_position, blocker.rotation.y)
		var reach := blocker.hull_half_width + ship.hull_half_width
		var low := cell_of(Vector3(minf(ends[0].x, ends[1].x) - reach, 0.0, minf(ends[0].y, ends[1].y) - reach))
		var high := cell_of(Vector3(maxf(ends[0].x, ends[1].x) + reach, 0.0, maxf(ends[0].y, ends[1].y) + reach))
		for row in range(low.y, high.y + 1):
			for column in range(low.x, high.x + 1):
				var cell := Vector2i(column, row)
				var center := cell_center(cell)
				var flat := Vector2(center.x, center.z)
				if astar.is_point_solid(cell) or flat.distance_to(here) < CELL * DETOUR_CLEAR_CELLS:
					continue
				if flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, ends[0], ends[1])) <= reach:
					astar.set_point_solid(cell, true)
					closed.append(cell)
	var start := cell_of(ship.global_position)
	var points: Array[Vector2i] = []
	if not astar.is_point_solid(start):
		points = astar.get_id_path(start, cached["end"])
	for cell in closed:
		astar.set_point_solid(cell, false)
	if points.is_empty():
		return false
	_path[ship.get_instance_id()] = {"end": cached["end"], "points": Array(points)}
	return true


func forget(owner_id: int) -> void:
	_path.erase(owner_id)
