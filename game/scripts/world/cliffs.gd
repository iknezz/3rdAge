class_name Cliffs
extends Node3D

const RISE := 1.5
const CHUNK := 32
const LEVEL_TOLERANCE := 0.01
const MIN_ALIKE := 2
const CLEAN_STEP := 0.5
const CORNERS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
const SUBDIVIDE := 8
const ROCK_SPREAD := 0.55
const SPAN_REACH := 2
const STEEP := 2.6
const SEAM_FADE := 1.0
const NO_SEAM := 9.0
const NEIGHBOURS := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const ROCK_LIFT := 0.22
const ROCK_FREQUENCY := 0.6
const ROCK_OCTAVES := 4
const ROCK_SEED := 1771
const RAISED_PIECES := {1: "outer", 2: "straight", 3: "inner"}

var origin := Vector2.ZERO
var step := 1.7
var z_sign := -1.0
var columns := 0
var rows := 0
var heights := PackedFloat32Array()
var tiles: Dictionary = {}
var covered: Dictionary = {}
var counts: Dictionary = {}
var _noise := FastNoiseLite.new()
var _span_cache: Dictionary = {}
var _share_cache: Dictionary = {}
var _rough_cache: Dictionary = {}
var _level_cache: Dictionary = {}
var _ref_cache: Dictionary = {}
var _ref_blur_cache: Dictionary = {}


func setup(handmade_step: float) -> void:
	_noise.seed = ROCK_SEED
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = ROCK_OCTAVES
	_noise.frequency = ROCK_FREQUENCY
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
	_detect()


func vertex(i: int, j: int) -> Vector3:
	var h := heights[clampi(j, 0, rows - 1) * columns + clampi(i, 0, columns - 1)] if not heights.is_empty() else 0.0
	return Vector3(origin.x + i * step, h, origin.y + z_sign * j * step)


func height_at(i: int, j: int) -> float:
	return heights[clampi(j, 0, rows - 1) * columns + clampi(i, 0, columns - 1)]


func tile_of(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor((x - origin.x) / step)), int(floor((z - origin.y) / (z_sign * step))))


func covers(x: float, z: float) -> bool:
	return covered.has(tile_of(x, z))


func covers_tile(i: int, j: int) -> bool:
	return covered.has(Vector2i(i, j))


func beside(own: float, other: float) -> float:
	return other if absf(other - own) < RISE else own


func build(material: Material) -> void:
	var chunks: Dictionary = {}
	for tile: Vector2i in covered:
		var key := Vector2i(tile.x / CHUNK, tile.y / CHUNK)
		if not chunks.has(key):
			chunks[key] = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "indices": PackedInt32Array()}
		_rock_tile(chunks[key], tile)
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
			var piece: String = RAISED_PIECES.get(raised.size(), "straight")
			tiles[Vector2i(i, j)] = {"piece": piece, "turn": 0, "bottom": [low, low, low, low], "top": [high, high, high, high], "high": raised}
			counts[piece] = int(counts.get(piece, 0)) + 1
	for tile: Vector2i in tiles:
		covered[tile] = true
		for offset: Vector2i in NEIGHBOURS:
			var near := tile + offset
			if covered.has(near) or near.x < 0 or near.y < 0 or near.x >= columns - 1 or near.y >= rows - 1:
				continue
			if not _wet(near.x, near.y, maxf(height_at(near.x, near.y), height_at(near.x + 1, near.y + 1))):
				covered[near] = true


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


static func _blend(values: Array[float], u: float, w: float) -> float:
	return lerpf(lerpf(values[0], values[1], u), lerpf(values[3], values[2], u), w)


func _span(i: int, j: int) -> Vector2:
	var key := Vector2i(i, j)
	if not _span_cache.has(key):
		var lowest := INF
		var highest := -INF
		for dj in range(-SPAN_REACH, SPAN_REACH + 1):
			for di in range(-SPAN_REACH, SPAN_REACH + 1):
				var h := height_at(i + di, j + dj)
				lowest = minf(lowest, h)
				highest = maxf(highest, h)
		_span_cache[key] = Vector2(lowest, highest)
	return _span_cache[key]


func _share(i: int, j: int) -> float:
	var key := Vector2i(i, j)
	if not _share_cache.has(key):
		var span := _span(i, j)
		_share_cache[key] = clampf((height_at(i, j) - span.x) / maxf(span.y - span.x, 0.001), 0.0, 1.0)
	return _share_cache[key]


func _blurred(cache: Dictionary, source: Callable, i: int, j: int) -> float:
	var key := Vector2i(i, j)
	if not cache.has(key):
		var total := 0.0
		for dj in range(-1, 2):
			for di in range(-1, 2):
				total += float(source.call(i + di, j + dj))
		cache[key] = total / 9.0
	return cache[key]


func _rough_level(i: int, j: int) -> float:
	return _blurred(_rough_cache, _share, i, j)


func _level(i: int, j: int) -> float:
	return _blurred(_level_cache, _rough_level, i, j)


func _refs(i: int, j: int) -> Vector2:
	var key := Vector2i(i, j)
	if not _ref_cache.has(key):
		var span := _span(i, j)
		var low_sum := 0.0
		var low_count := 0
		var high_sum := 0.0
		var high_count := 0
		for dj in range(-SPAN_REACH, SPAN_REACH + 1):
			for di in range(-SPAN_REACH, SPAN_REACH + 1):
				var h := height_at(i + di, j + dj)
				if _share(i + di, j + dj) >= 0.5:
					high_sum += h
					high_count += 1
				else:
					low_sum += h
					low_count += 1
		_ref_cache[key] = Vector2(low_sum / low_count if low_count > 0 else span.x, high_sum / high_count if high_count > 0 else span.y)
	return _ref_cache[key]


func _smooth_refs(i: int, j: int) -> Vector2:
	var key := Vector2i(i, j)
	if not _ref_blur_cache.has(key):
		var total := Vector2.ZERO
		for dj in range(-1, 2):
			for di in range(-1, 2):
				total += _refs(i + di, j + dj)
		_ref_blur_cache[key] = total / 9.0
	return _ref_blur_cache[key]


func _seam_distance_at(gx: float, gz: float) -> float:
	var best := NO_SEAM
	var base := Vector2i(int(floor(gx)), int(floor(gz)))
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var other := base + Vector2i(di, dj)
			if covered.has(other):
				continue
			var dx := maxf(maxf(other.x - gx, 0.0), gx - (other.x + 1))
			var dz := maxf(maxf(other.y - gz, 0.0), gz - (other.y + 1))
			best = minf(best, Vector2(dx, dz).length())
	return best


func _level_gradient(i: int, j: int) -> Vector2:
	return Vector2(_level(i + 1, j) - _level(i - 1, j), (_level(i, j + 1) - _level(i, j - 1)) * z_sign) * 0.5


func _rock_tile(chunk: Dictionary, tile: Vector2i) -> void:
	var values: Array[float] = []
	var levels: Array[float] = []
	var lows: Array[float] = []
	var highs: Array[float] = []
	var slopes: Array[Vector2] = []
	for corner: Vector2i in CORNERS:
		slopes.append(_level_gradient(tile.x + corner.x, tile.y + corner.y))
		values.append(height_at(tile.x + corner.x, tile.y + corner.y))
		levels.append(_level(tile.x + corner.x, tile.y + corner.y))
		var refs := _smooth_refs(tile.x + corner.x, tile.y + corner.y)
		lows.append(refs.x)
		highs.append(refs.y)
	var vertices: PackedVector3Array = chunk["vertices"]
	var normals: PackedVector3Array = chunk["normals"]
	var indices: PackedInt32Array = chunk["indices"]
	chunk["vertices"] = PackedVector3Array()
	chunk["normals"] = PackedVector3Array()
	chunk["indices"] = PackedInt32Array()
	var base := vertices.size()
	var side := SUBDIVIDE + 1
	var points := PackedVector3Array()
	points.resize(side * side)
	for b in side:
		for a in side:
			var u := float(a) / SUBDIVIDE
			var w := float(b) / SUBDIVIDE
			var plain := _blend(values, u, w)
			var level := _blend(levels, u, w)
			var low := _blend(lows, u, w)
			var high := _blend(highs, u, w)
			var rise := smoothstep(0.0, 1.0, clampf((level - 0.5) * STEEP + 0.5, 0.0, 1.0))
			var weight := smoothstep(0.0, 1.0, clampf(_seam_distance_at(tile.x + u, tile.y + w) / SEAM_FADE, 0.0, 1.0))
			var height := lerpf(plain, lerpf(low, high, rise), weight)
			var wall := 4.0 * rise * (1.0 - rise) * weight
			var x := origin.x + (tile.x + u) * step
			var z := origin.y + z_sign * (tile.y + w) * step
			var gradient := slopes[0].lerp(slopes[1], u).lerp(slopes[3].lerp(slopes[2], u), w)
			var downhill := -gradient.normalized() if gradient.length() > 0.001 else Vector2.ZERO
			var push := _noise.get_noise_3d(x, height, z) * ROCK_SPREAD * step * wall
			var lift := _noise.get_noise_3d(z + 31.0, x - 17.0, height) * ROCK_LIFT * maxf(high - low, 0.0) * wall
			points[b * side + a] = Vector3(x + downhill.x * push, height + lift, z + downhill.y * push)
	var smooth := PackedVector3Array()
	smooth.resize(points.size())
	var faces := PackedInt32Array()
	for b in SUBDIVIDE:
		for a in SUBDIVIDE:
			var p := b * side + a
			var q := p + 1
			var r := p + side
			var s := r + 1
			if z_sign < 0.0:
				faces.append_array([p, r, q, q, r, s])
			else:
				faces.append_array([p, q, r, q, s, r])
	for corner in range(0, faces.size(), 3):
		var first := points[faces[corner]]
		var normal := (points[faces[corner + 1]] - first).cross(points[faces[corner + 2]] - first)
		if normal.y < 0.0:
			normal = -normal
		for offset in 3:
			smooth[faces[corner + offset]] += normal
	for index in points.size():
		vertices.append(points[index])
		normals.append(smooth[index].normalized() if smooth[index].length() > 0.0001 else Vector3.UP)
	for index in faces:
		indices.append(base + index)
	chunk["vertices"] = vertices
	chunk["normals"] = normals
	chunk["indices"] = indices
