class_name Outskirts
extends Node3D

const RINGS := [0.0, 1.5, 4.0, 8.0, 14.0, 22.0, 32.0, 45.0, 62.0, 84.0, 112.0, 148.0, 192.0, 245.0, 310.0]
const BORDER_STEP := 3.0
const MOUNTAIN_HEIGHT := 42.0
const MOUNTAIN_START := 6.0
const MOUNTAIN_FULL := 150.0
const RIDGE_FREQUENCY := 0.012
const DETAIL_FREQUENCY := 0.05
const DETAIL_SHARE := 0.18
const SEA_DEPTH := 7.0
const SEA_SLOPE := 20.0
const WATER_SMOOTH := 12
const WATER_SHARE := 0.25
const EDGE_INSET := 0.3
const NOISE_SEED := 11
const COAST_WANDER := 1.4
const COAST_REACH := 160.0
const COAST_FREQUENCY := 0.008

var sea_level := 0.0
var has_sea := false
var sea_tint := Color.WHITE
var border: Array[Dictionary] = []
var _noise := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _coast := FastNoiseLite.new()


func build(land_material: Material, water_material: Material) -> void:
	_noise.seed = NOISE_SEED
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_noise.fractal_octaves = 4
	_noise.frequency = RIDGE_FREQUENCY
	_detail.seed = NOISE_SEED + 1
	_detail.frequency = DETAIL_FREQUENCY
	_coast.seed = NOISE_SEED + 2
	_coast.frequency = COAST_FREQUENCY
	_border()
	add_child(_land(land_material))
	if has_sea and water_material:
		add_child(_ocean(water_material))


func _border() -> void:
	var half := WorldMap.size() * 0.5
	var corners := [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]
	var raw: Array[Dictionary] = []
	for side in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var pieces := maxi(ceili(from.distance_to(to) / BORDER_STEP), 1)
		for piece in pieces:
			var at := from.lerp(to, float(piece) / pieces)
			var inside := at - at.sign() * EDGE_INSET
			var wet := WorldMap.data != null and WorldMap.is_water(inside.x, inside.y)
			raw.append({"at": at, "height": WorldMap.height(inside.x, inside.y), "wet": 1.0 if wet else 0.0,
				"surface": WorldMap.water_surface(inside.x, inside.y) if wet else 0.0, "tint": _tint(inside) if wet else Color.WHITE})
	var surfaces := 0.0
	var tint_sum := Color(0, 0, 0, 0)
	var wet_count := 0
	for index in raw.size():
		var share := 0.0
		for offset in range(-WATER_SMOOTH, WATER_SMOOTH + 1):
			share += float(raw[(index + offset + raw.size()) % raw.size()]["wet"])
		var fraction := clampf(share / float(WATER_SMOOTH * 2 + 1) / WATER_SHARE, 0.0, 1.0)
		raw[index]["water"] = smoothstep(0.0, 1.0, fraction)
		if float(raw[index]["wet"]) > 0.0:
			surfaces += float(raw[index]["surface"])
			tint_sum += raw[index]["tint"]
			wet_count += 1
	has_sea = wet_count > 0
	sea_level = surfaces / wet_count if has_sea else 0.0
	sea_tint = tint_sum / float(wet_count) if has_sea else Color.WHITE
	border = raw


func _tint(point: Vector2) -> Color:
	var map := WorldMap.data
	var tile := map.tile_at(point.x, point.y)
	var vertex := clampi(tile.x, 0, map.width) * (map.depth + 1) + clampi(tile.y, 0, map.depth)
	if vertex * 4 + 3 >= map.water_color.size():
		return Color.WHITE
	return Color8(map.water_color[vertex * 4], map.water_color[vertex * 4 + 1], map.water_color[vertex * 4 + 2], map.water_color[vertex * 4 + 3])


func _outward(at: Vector2) -> Vector2:
	var half := WorldMap.size() * 0.5
	var direction := Vector2(at.x / half.x, at.y / half.y)
	return Vector2(signf(direction.x) if absf(direction.x) >= 0.999 else 0.0, signf(direction.y) if absf(direction.y) >= 0.999 else 0.0)


func height_at(point: Vector2, base: float, water: float, distance: float) -> float:
	var ridge := clampf(_noise.get_noise_2d(point.x, point.y) * 0.5 + 0.5, 0.0, 1.0)
	var detail := _detail.get_noise_2d(point.x, point.y)
	if water > 0.0 and water < 1.0:
		water = clampf(water + _coast.get_noise_2d(point.x, point.y) * COAST_WANDER * smoothstep(0.0, COAST_REACH, distance), 0.0, 1.0)
	var dry := (1.0 - water) * (1.0 - water)
	var land := base + MOUNTAIN_HEIGHT * dry * smoothstep(MOUNTAIN_START, MOUNTAIN_FULL, distance) * (ridge * (1.0 - DETAIL_SHARE) + DETAIL_SHARE * (detail * 0.5 + 0.5))
	var seabed := lerpf(base, minf(base, sea_level - SEA_DEPTH), smoothstep(0.0, SEA_SLOPE, distance))
	return lerpf(land, seabed, water)


func _ring_point(index: int, distance: float) -> Vector2:
	var half := WorldMap.size() * 0.5
	var at: Vector2 = border[index]["at"]
	return Vector2(at.x / half.x * (half.x + distance), at.y / half.y * (half.y + distance))


func _land(material: Material) -> MeshInstance3D:
	var count := border.size()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var size := WorldMap.size()
	for ring: float in RINGS:
		for index in count:
			var point := _ring_point(index, ring)
			var h := height_at(point, float(border[index]["height"]), float(border[index]["water"]), ring) if ring > 0.0 else float(border[index]["height"])
			vertices.append(Vector3(point.x, h, point.y))
			normals.append(Vector3.UP)
			uvs.append(Vector2(clampf(point.x / size.x + 0.5, 0.0, 1.0), clampf(point.y / size.y + 0.5, 0.0, 1.0)))
	var indices := PackedInt32Array()
	for ring in RINGS.size() - 1:
		for index in count:
			var a := ring * count + index
			var b := ring * count + (index + 1) % count
			var c := a + count
			var d := b + count
			indices.append_array([a, c, b, b, c, d])
	_smooth_normals(vertices, normals, indices)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.name = "Land"
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.layers = 1 | GameConfig.layer_bit(GameConfig.RENDER_GROUND)
	return instance


func _ocean(material: Material) -> MeshInstance3D:
	var count := border.size()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for ring: float in [0.0, RINGS[RINGS.size() - 1]]:
		for index in count:
			var point := _ring_point(index, ring)
			vertices.append(Vector3(point.x, sea_level, point.y))
			normals.append(Vector3.UP)
			colors.append(sea_tint)
	var indices := PackedInt32Array()
	for index in count:
		var a := index
		var b := (index + 1) % count
		indices.append_array([a, a + count, b, b, a + count, b + count])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.name = "Ocean"
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _smooth_normals(vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array) -> void:
	var sums := PackedVector3Array()
	sums.resize(vertices.size())
	for corner in range(0, indices.size(), 3):
		var a := indices[corner]
		var b := indices[corner + 1]
		var c := indices[corner + 2]
		var face := (vertices[c] - vertices[a]).cross(vertices[b] - vertices[a])
		sums[a] += face
		sums[b] += face
		sums[c] += face
	for index in vertices.size():
		normals[index] = sums[index].normalized() if sums[index].length() > 0.0001 else Vector3.UP
		if normals[index].y < 0.0:
			normals[index] = -normals[index]
