class_name Cliffs
extends Node3D

const PIECES := {
	"straight": {"model": "art/terrain/cliffs/straight.gr2", "high": [Vector2i(-1, -1), Vector2i(1, -1)]},
	"outer": {"model": "art/terrain/cliffs/bottom_diagonal.gr2", "high": [Vector2i(1, -1)]},
	"inner": {"model": "art/terrain/cliffs/top_diagonal.gr2", "high": [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1)]},
}
const RISE := 1.5
const CHUNK := 32
const MIN_STRETCH := 0.05
const LEVEL_TOLERANCE := 0.01
const MIN_ALIKE := 2
const CLEAN_STEP := 0.5
const BACKDROP_PUSH := -2.0
const CORNERS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]

var origin := Vector2.ZERO
var step := 1.7
var z_sign := -1.0
var columns := 0
var rows := 0
var heights := PackedFloat32Array()
var tiles: Dictionary = {}
var counts: Dictionary = {}
var _meshes: Dictionary = {}
var backdrop_material: Material = null


func setup(handmade_step: float) -> void:
	var map := WorldMap.data
	if map:
		step = map.tile_size * map.unit_scale
		columns = map.width + 1
		rows = map.depth + 1
		origin = Vector2(-map.width * step * 0.5, map.depth * step * 0.5)
		z_sign = -1.0
		heights.resize(columns * rows)
		for j in rows:
			for i in columns:
				heights[j * columns + i] = map.heights[i * (map.depth + 1) + j] * map.unit_scale
	else:
		var size := WorldMap.size()
		step = handmade_step
		columns = int(ceil(size.x / step)) + 1
		rows = int(ceil(size.y / step)) + 1
		origin = -size * 0.5
		z_sign = 1.0
		heights.resize(columns * rows)
		for j in rows:
			for i in columns:
				var at := vertex(i, j)
				heights[j * columns + i] = WorldMap.height(at.x, at.z)
	_load_pieces()
	if _meshes.size() == PIECES.size():
		_detect()


func vertex(i: int, j: int) -> Vector3:
	var h := heights[clampi(j, 0, rows - 1) * columns + clampi(i, 0, columns - 1)] if not heights.is_empty() else 0.0
	return Vector3(origin.x + i * step, h, origin.y + z_sign * j * step)


func height_at(i: int, j: int) -> float:
	return heights[clampi(j, 0, rows - 1) * columns + clampi(i, 0, columns - 1)]


func tile_of(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor((x - origin.x) / step)), int(floor((z - origin.y) / (z_sign * step))))


func covers(x: float, z: float) -> bool:
	return tiles.has(tile_of(x, z))


func build(material: Material) -> void:
	var chunks: Dictionary = {}
	for tile: Vector2i in tiles:
		var key := Vector2i(tile.x / CHUNK, tile.y / CHUNK)
		if not chunks.has(key):
			chunks[key] = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "indices": PackedInt32Array()}
		_add_piece(chunks[key], tile, tiles[tile])
	for key: Vector2i in chunks:
		var chunk: Dictionary = chunks[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = chunk["vertices"]
		arrays[Mesh.ARRAY_NORMAL] = chunk["normals"]
		arrays[Mesh.ARRAY_INDEX] = chunk["indices"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var instance := MeshInstance3D.new()
		instance.name = "Chunk_%d_%d" % [key.x, key.y]
		instance.mesh = mesh
		instance.material_override = material
		instance.layers = 1 | GameConfig.layer_bit(GameConfig.RENDER_GROUND)
		add_child(instance)
	_build_backdrop(material)


func _build_backdrop(material: Material) -> void:
	if tiles.is_empty():
		return
	backdrop_material = material.duplicate() if material is ShaderMaterial else material
	if backdrop_material is ShaderMaterial:
		(backdrop_material as ShaderMaterial).set_shader_parameter("camera_bias", BACKDROP_PUSH)
	var chunks: Dictionary = {}
	for tile: Vector2i in tiles:
		var key := Vector2i(tile.x / CHUNK, tile.y / CHUNK)
		if not chunks.has(key):
			chunks[key] = {"vertices": PackedVector3Array(), "normals": PackedVector3Array()}
		var chunk: Dictionary = chunks[key]
		var points: PackedVector3Array = chunk["vertices"]
		var directions: PackedVector3Array = chunk["normals"]
		var corners: Array[Vector3] = []
		for corner: Vector2i in CORNERS:
			corners.append(vertex(tile.x + corner.x, tile.y + corner.y))
		var triangles := [[0, 3, 1], [1, 3, 2]] if z_sign < 0.0 else [[0, 1, 3], [1, 2, 3]]
		for triangle: Array in triangles:
			var a: Vector3 = corners[triangle[0]]
			var b: Vector3 = corners[triangle[1]]
			var c: Vector3 = corners[triangle[2]]
			var normal := (b - a).cross(c - a).normalized()
			if normal.y < 0.0:
				normal = -normal
			for point: Vector3 in [a, b, c]:
				points.append(point)
				directions.append(normal)
		chunk["vertices"] = points
		chunk["normals"] = directions
	for key: Vector2i in chunks:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = chunks[key]["vertices"]
		arrays[Mesh.ARRAY_NORMAL] = chunks[key]["normals"]
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((chunks[key]["vertices"] as PackedVector3Array).size()))
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var instance := MeshInstance3D.new()
		instance.name = "Backdrop_%d_%d" % [key.x, key.y]
		instance.mesh = mesh
		instance.material_override = backdrop_material
		instance.layers = 1 | GameConfig.layer_bit(GameConfig.RENDER_GROUND)
		add_child(instance)


func _load_pieces() -> void:
	var props: Dictionary = AssetCache.manifest.get("props", {})
	for piece: String in PIECES:
		var wanted := str(PIECES[piece]["model"])
		var relative := ""
		for key: String in props:
			if key.to_lower().replace("\\", "/") == wanted:
				relative = str(props[key])
		if relative == "":
			continue
		var model := AssetCache.instantiate(relative)
		if model == null:
			continue
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			if mesh and mesh.get_surface_count() > 0:
				_meshes[piece] = mesh.surface_get_arrays(0)
				break
		model.free()


func _levels() -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(columns * rows)
	for j in rows:
		for i in columns:
			var lowest := INF
			var highest := -INF
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var h := height_at(i + di, j + dj)
					lowest = minf(lowest, h)
					highest = maxf(highest, h)
			result[j * columns + i] = 1 if height_at(i, j) > (lowest + highest) * 0.5 + LEVEL_TOLERANCE else 0
	var cleaned := result.duplicate()
	for j in rows:
		for i in columns:
			var own := result[j * columns + i]
			var alike := 0
			for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var other := Vector2i(clampi(i + offset.x, 0, columns - 1), clampi(j + offset.y, 0, rows - 1))
				if result[other.y * columns + other.x] == own:
					alike += 1
			if alike < MIN_ALIKE:
				cleaned[j * columns + i] = 1 - own
	return cleaned


func _detect() -> void:
	var levels := _levels()
	for j in rows - 1:
		for i in columns - 1:
			var values: Array[float] = []
			var raised: Array[Vector2i] = []
			for corner: Vector2i in CORNERS:
				values.append(height_at(i + corner.x, j + corner.y))
				if levels[(j + corner.y) * columns + i + corner.x] == 1:
					raised.append(corner)
			if raised.is_empty() or raised.size() == 4:
				continue
			var low := INF
			var high := -INF
			var lowest_high := INF
			var highest_low := -INF
			for index in 4:
				if raised.has(CORNERS[index]):
					high = maxf(high, values[index])
					lowest_high = minf(lowest_high, values[index])
				else:
					low = minf(low, values[index])
					highest_low = maxf(highest_low, values[index])
			if lowest_high - highest_low < RISE * CLEAN_STEP:
				continue
			var rise := 0.0
			for index in 4:
				var next := (index + 1) % 4
				if raised.has(CORNERS[index]) != raised.has(CORNERS[next]):
					rise = maxf(rise, absf(values[index] - values[next]))
			if rise < RISE or high <= low or _wet(i, j, high):
				continue
			if raised.size() == 2 and raised[0].x != raised[1].x and raised[0].y != raised[1].y:
				var first := CORNERS.find(raised[0])
				var second := CORNERS.find(raised[1])
				raised.remove_at(0 if values[first] < values[second] else 1)
			var found := _match(raised)
			if found.is_empty():
				continue
			var bottoms: Array[float] = []
			var tops: Array[float] = []
			for index in 4:
				var up := raised.has(CORNERS[index])
				bottoms.append(low if up else values[index])
				tops.append(values[index] if up else high)
			found["bottom"] = bottoms
			found["top"] = tops
			tiles[Vector2i(i, j)] = found
			counts[found["piece"]] = int(counts.get(found["piece"], 0)) + 1


func beside(own: float, other: float) -> float:
	return other if absf(other - own) < RISE else own


func _wet(i: int, j: int, high: float) -> bool:
	var map := WorldMap.data
	if map:
		var center := vertex(i, j) + Vector3(step * 0.5, 0.0, z_sign * step * 0.5)
		return map.is_wet_tile(i, j) and high < map.water_surface(center.x, center.z)
	for corner: Vector2i in CORNERS:
		var at := vertex(i + corner.x, j + corner.y)
		if WorldMap.is_water(at.x, at.z):
			return true
	return false


func _match(raised: Array[Vector2i]) -> Dictionary:
	for piece: String in PIECES:
		var reference: Array = PIECES[piece]["high"]
		if reference.size() != raised.size():
			continue
		for turn in 4:
			var hits := 0
			for corner: Vector2i in reference:
				var turned := _turn(Vector2(corner), turn)
				if raised.has(_corner_of(turned)):
					hits += 1
			if hits == raised.size():
				return {"piece": piece, "turn": turn}
	return {}


func _turn(point: Vector2, turn: int) -> Vector2:
	var angle := turn * PI * 0.5
	return Vector2(point.x * cos(angle) + point.y * sin(angle), -point.x * sin(angle) + point.y * cos(angle))


func _corner_of(turned: Vector2) -> Vector2i:
	var u := roundi((turned.x + 1.0) * 0.5)
	var w := roundi((turned.y + 1.0) * 0.5) if z_sign > 0.0 else roundi((1.0 - turned.y) * 0.5)
	return Vector2i(u, w)


static func _blend(values: Array[float], u: float, w: float) -> float:
	return lerpf(lerpf(values[0], values[1], u), lerpf(values[3], values[2], u), w)


func _add_piece(chunk: Dictionary, tile: Vector2i, info: Dictionary) -> void:
	var arrays: Array = _meshes[info["piece"]]
	var source: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var source_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var source_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(source.size()))
	var turn := int(info["turn"])
	var bottoms: Array[float] = info["bottom"]
	var tops: Array[float] = info["top"]
	var vertices: PackedVector3Array = chunk["vertices"]
	var normals: PackedVector3Array = chunk["normals"]
	var indices: PackedInt32Array = chunk["indices"]
	chunk["vertices"] = PackedVector3Array()
	chunk["normals"] = PackedVector3Array()
	chunk["indices"] = PackedInt32Array()
	var base := vertices.size()
	var half := step * 0.5
	for index in source.size():
		var point := source[index]
		var turned := _turn(Vector2(point.x, point.z), turn)
		var u := (turned.x + 1.0) * 0.5
		var w := (turned.y + 1.0) * 0.5 if z_sign > 0.0 else (1.0 - turned.y) * 0.5
		var bottom := _blend(bottoms, u, w)
		var top := _blend(tops, u, w)
		vertices.append(Vector3(origin.x + (tile.x + u) * step, lerpf(bottom, top, clampf(point.y * 0.5, 0.0, 1.0)), origin.y + z_sign * (tile.y + w) * step))
		var normal := source_normals[index] if index < source_normals.size() else Vector3.UP
		var flat := _turn(Vector2(normal.x, normal.z), turn)
		var stretch := maxf((top - bottom) * 0.5, MIN_STRETCH)
		normals.append(Vector3(flat.x / half, normal.y / stretch, flat.y / half).normalized())
	for index in source_indices:
		indices.append(base + index)
	chunk["vertices"] = vertices
	chunk["normals"] = normals
	chunk["indices"] = indices
