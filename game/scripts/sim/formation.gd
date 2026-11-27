class_name Formation
extends RefCounted


static func columns_for(count: int) -> int:
	return maxi(1, ceili(sqrt(float(count)) * 1.5))


static func local_slots(count: int, columns: int, spacing: float, first_row_back := 0.0) -> Array[Vector3]:
	var result: Array[Vector3] = []
	columns = maxi(1, columns)
	for index in count:
		var row := index / columns
		var in_row := mini(columns, count - row * columns)
		var column := index % columns
		result.append(Vector3((column - (in_row - 1) * 0.5) * spacing, 0.0, first_row_back + row * spacing))
	return result


static func line_with_gap(count: int, max_per_row: int, spacing: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var front := mini(count, max_per_row)
	if front > 1 and front % 2 == 1:
		front -= 1
	for index in front:
		var side := 1.0 if index % 2 == 0 else -1.0
		result.append(Vector3(side * (index / 2 + 1) * spacing, 0.0, 0.0))
	result.append_array(local_slots(count - front, max_per_row, spacing, spacing))
	return result


static func world_slots(point: Vector3, forward: Vector3, local: Array[Vector3]) -> Array[Vector3]:
	var flat := Vector3(forward.x, 0.0, forward.z)
	flat = flat.normalized() if flat.length() > 0.001 else Vector3.FORWARD
	var right := flat.cross(Vector3.UP).normalized()
	var result: Array[Vector3] = []
	for offset: Vector3 in local:
		var slot := Vector3(point.x, 0.0, point.z) + right * offset.x - flat * offset.z
		slot.y = WorldMap.height(slot.x, slot.z)
		result.append(slot)
	return result


static func assign(units: Array, slots: Array, point: Vector3) -> Array:
	var order := units.duplicate()
	order.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(point) > b.global_position.distance_squared_to(point))
	var free := slots.duplicate()
	var result: Array = []
	for unit: Node3D in order:
		if free.is_empty():
			break
		var best := 0
		for index in range(1, free.size()):
			if unit.global_position.distance_squared_to(free[index]) < unit.global_position.distance_squared_to(free[best]):
				best = index
		result.append([unit, free[best]])
		free.remove_at(best)
	return result
