class_name UnitGrid
extends RefCounted

const CELL := 16.0

static var _cells: Dictionary = {}
static var _frame := -1


static func _refresh(tree: SceneTree) -> void:
	var frame := Engine.get_physics_frames()
	if frame == _frame:
		return
	_frame = frame
	_cells.clear()
	for node in tree.get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null:
			continue
		var at := unit.global_position
		var key := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
		var sides: Variant = _cells.get(key)
		if sides == null:
			sides = {}
			_cells[key] = sides
		var bucket: Variant = sides.get(unit.player)
		if bucket == null:
			sides[unit.player] = [unit]
		else:
			bucket.append(unit)


static func near(tree: SceneTree, center: Vector3, radius: float) -> Array:
	_refresh(tree)
	var found: Array = []
	var low := Vector2i(floori((center.x - radius) / CELL), floori((center.z - radius) / CELL))
	var high := Vector2i(floori((center.x + radius) / CELL), floori((center.z + radius) / CELL))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			var sides: Variant = _cells.get(Vector2i(x, z))
			if sides != null:
				for player: int in sides:
					found.append_array(sides[player])
	return found


static func near_enemies(tree: SceneTree, player: int, center: Vector3, radius: float) -> Array:
	_refresh(tree)
	var found: Array = []
	var low := Vector2i(floori((center.x - radius) / CELL), floori((center.z - radius) / CELL))
	var high := Vector2i(floori((center.x + radius) / CELL), floori((center.z + radius) / CELL))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			var sides: Variant = _cells.get(Vector2i(x, z))
			if sides != null:
				for other: int in sides:
					if GameConfig.is_enemy(player, other):
						found.append_array(sides[other])
	return found
