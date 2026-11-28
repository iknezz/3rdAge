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
		var key := Vector2i(floori(unit.global_position.x / CELL), floori(unit.global_position.z / CELL))
		var bucket: Array = _cells.get(key, [])
		if bucket.is_empty():
			_cells[key] = bucket
		bucket.append(unit)


static func near(tree: SceneTree, center: Vector3, radius: float) -> Array:
	_refresh(tree)
	var found: Array = []
	var low := Vector2i(floori((center.x - radius) / CELL), floori((center.z - radius) / CELL))
	var high := Vector2i(floori((center.x + radius) / CELL), floori((center.z + radius) / CELL))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			var bucket: Variant = _cells.get(Vector2i(x, z))
			if bucket != null:
				found.append_array(bucket)
	return found
