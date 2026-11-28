class_name Grass
extends Node3D

const CHUNK := 24.0
const SPACING := 3.0
const JITTER := 0.85
const VISIBLE_RANGE := 85.0
const FADE := 15.0
const MAX_STEP := 0.55
const SEED := 7
const SCALE_RANGE := Vector2(0.55, 0.95)
const PATCH_FREQUENCY := 0.035
const PATCH_START := -0.05
const PATCH_FULL := 0.35
const FLAT_NORMAL := 0.85
const WATER_MARGIN := 0.8
const TOWN_CLEARANCE := 9.0
const FOREST_LIMIT := 0.45
const MIN_GREEN_SHARE := 0.355
const MAX_BRIGHTNESS := 0.78
const SAMPLE_SIZE := 8
const SKIP_WORDS := ["road", "dirt", "sand", "snow", "beach", "shore", "cliff", "underwater", "river", "rock", "path", "trail",
	"ice", "glacier", "city", "cave", "black", "lava", "mud", "wall", "urban", "town", "desert", "dune", "gravel", "stone"]
const SETS := {
	"great_plains": ["art/terrain/great_plains/grass1_gp.gr2", "art/terrain/great_plains/grass2_gp.gr2", "art/terrain/great_plains/grass3_gp.gr2", "art/terrain/great_plains/grass4_gp.gr2"],
	"carolinas": ["art/terrain/carolinas/grass_small1_car.gr2", "art/terrain/carolinas/grass_small2_car.gr2", "art/terrain/carolinas/grass_small3_car.gr2"],
	"california": ["art/terrain/california/grass1_cal.gr2", "art/terrain/california/grass2_cal.gr2", "art/terrain/california/grass3_cal.gr2", "art/terrain/california/grass4_cal.gr2"],
	"bayou": ["art/terrain/bayou/grass1_bay.gr2", "art/terrain/bayou/grass2_bay.gr2"],
	"andes": ["art/terrain/andes/underbrush_grass1_and.gr2", "art/terrain/andes/underbrush_grass2_and.gr2", "art/terrain/andes/underbrush_grass3_and.gr2", "art/terrain/andes/underbrush_grass4_and.gr2"],
	"nwterritory": ["art/terrain/nwterritory/underbrush_grass1_nwt.gr2", "art/terrain/nwterritory/underbrush_grass2_nwt.gr2"],
	"pampas": ["art/terrain/pampas/plant_grass_a_pam.gr2", "art/terrain/pampas/plant_grass_b_pam.gr2", "art/terrain/pampas/plant_grass_c_pam.gr2"],
}
const REGION_SETS := {
	"great_plains": "great_plains", "texas": "great_plains", "sonora": "great_plains", "painted_desert": "great_plains", "mongolia": "great_plains",
	"carolinas": "carolinas", "new_england": "carolinas", "saguenay": "carolinas", "great_lakes": "carolinas", "ozarks": "carolinas",
	"california": "california", "araucania": "california",
	"bayou": "bayou", "amazon": "bayou", "caribbean": "bayou", "yucatan": "bayou", "borneo": "bayou", "ceylon": "bayou", "deccan": "bayou",
	"andes": "andes", "patagonia": "andes", "himalayas": "andes", "honshu": "andes", "yellow_riverside": "andes",
	"nwterritory": "nwterritory", "rockies": "nwterritory", "yukon": "nwterritory",
	"pampas": "pampas",
}
const DEFAULT_SET := "carolinas"

var grassy: Dictionary = {}
var instances := 0
var region := ""
var _chunks: Dictionary = {}
var _cliffs: Cliffs = null
var _towns: Array = []
var _patches := FastNoiseLite.new()


func build(cliffs: Cliffs, towns: Array, layer_images: Dictionary) -> void:
	_cliffs = cliffs
	_towns = towns
	region = _region()
	var meshes := _meshes(str(REGION_SETS.get(region, DEFAULT_SET)))
	if meshes.is_empty():
		return
	if WorldMap.data:
		for index: int in layer_images:
			grassy[index] = is_grassy(str(WorldMap.data.textures[index]), layer_images[index])
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	_patches.seed = SEED
	_patches.frequency = PATCH_FREQUENCY
	var size := WorldMap.size()
	var half := size * 0.5
	var columns := ceili(size.x / CHUNK)
	var rows := ceili(size.y / CHUNK)
	for row in rows:
		for column in columns:
			var origin := Vector2(-half.x + column * CHUNK, -half.y + row * CHUNK)
			var buckets: Array[Array] = []
			for _mesh in meshes:
				buckets.append([])
			var steps := ceili(CHUNK / SPACING)
			for j in steps:
				for i in steps:
					var x := origin.x + (i + 0.5 + random.randf_range(-JITTER, JITTER) * 0.5) * SPACING
					var z := origin.y + (j + 0.5 + random.randf_range(-JITTER, JITTER) * 0.5) * SPACING
					var pick := random.randi() % meshes.size()
					var yaw := random.randf() * TAU
					var grow := random.randf_range(SCALE_RANGE.x, SCALE_RANGE.y)
					var patch := smoothstep(PATCH_START, PATCH_FULL, _patches.get_noise_2d(x, z))
					if absf(x) >= half.x or absf(z) >= half.y or random.randf() >= patch or not _wanted(x, z):
						continue
					var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * grow * GameConfig.AOE3_UNIT_SCALE)
					buckets[pick].append(Transform3D(basis, Vector3(x, WorldMap.height(x, z), z)))
			var key := Vector2i(column, row)
			for index in meshes.size():
				if buckets[index].is_empty():
					continue
				_add_chunk(key, meshes[index], buckets[index])


func clear_area(center: Vector3, radius: float) -> void:
	var low := Vector2i(floori((center.x - radius + WorldMap.size().x * 0.5) / CHUNK), floori((center.z - radius + WorldMap.size().y * 0.5) / CHUNK))
	var high := Vector2i(floori((center.x + radius + WorldMap.size().x * 0.5) / CHUNK), floori((center.z + radius + WorldMap.size().y * 0.5) / CHUNK))
	for row in range(low.y, high.y + 1):
		for column in range(low.x, high.x + 1):
			for holder: MultiMeshInstance3D in _chunks.get(Vector2i(column, row), []):
				var multimesh := holder.multimesh
				for index in multimesh.instance_count:
					var placed := multimesh.get_instance_transform(index)
					if Vector2(placed.origin.x - center.x, placed.origin.z - center.z).length() < radius:
						multimesh.set_instance_transform(index, Transform3D(Basis().scaled(Vector3.ZERO), placed.origin))


static func is_grassy(texture_name: String, image: Image) -> bool:
	var lowered := texture_name.to_lower()
	for word: String in SKIP_WORDS:
		if lowered.contains(word):
			return false
	if image == null:
		return lowered.contains("grass")
	var sample := image.duplicate() as Image
	if sample.is_compressed():
		sample.decompress()
	sample.resize(SAMPLE_SIZE, SAMPLE_SIZE, Image.INTERPOLATE_BILINEAR)
	var total := Color(0, 0, 0)
	for y in SAMPLE_SIZE:
		for x in SAMPLE_SIZE:
			total += sample.get_pixel(x, y)
	var mean := total / float(SAMPLE_SIZE * SAMPLE_SIZE)
	var sum := mean.r + mean.g + mean.b
	if sum <= 0.0 or sum / 3.0 > MAX_BRIGHTNESS:
		return false
	return mean.g / sum >= MIN_GREEN_SHARE and mean.g >= mean.b


func _wanted(x: float, z: float) -> bool:
	if WorldMap.is_water(x, z) or WorldMap.near_water(x, z, WATER_MARGIN):
		return false
	if _cliffs and _cliffs.covers(x, z):
		return false
	var step := WorldMap.height(x + 0.5, z) - WorldMap.height(x - 0.5, z)
	var rise := WorldMap.height(x, z + 0.5) - WorldMap.height(x, z - 0.5)
	if absf(step) > MAX_STEP or absf(rise) > MAX_STEP:
		return false
	var map := WorldMap.data
	if map == null:
		if WorldMap.forest_weight(x, z) > FOREST_LIMIT:
			return false
		for town: Vector3 in _towns:
			if Vector2(town.x - x, town.z - z).length() < TOWN_CLEARANCE * 2.0:
				return false
		return true
	for town: Vector3 in _towns:
		if Vector2(town.x - x, town.z - z).length() < TOWN_CLEARANCE:
			return false
	var tile := map.tile_at(x, z)
	return bool(grassy.get(map.tile_texture[tile.x * map.depth + tile.y], false))


func _add_chunk(key: Vector2i, mesh: Mesh, transforms: Array) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index in transforms.size():
		multimesh.set_instance_transform(index, transforms[index])
	var holder := MultiMeshInstance3D.new()
	holder.multimesh = multimesh
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.visibility_range_end = VISIBLE_RANGE
	holder.visibility_range_end_margin = FADE
	holder.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(holder)
	if not _chunks.has(key):
		_chunks[key] = []
	(_chunks[key] as Array).append(holder)
	instances += transforms.size()


func _meshes(set_name: String) -> Array[Mesh]:
	var found: Array[Mesh] = []
	var props: Dictionary = AssetCache.manifest.get("props", {})
	for wanted: String in SETS.get(set_name, []):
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
			if mesh:
				found.append(_flattened(mesh, node as MeshInstance3D, model))
				break
		model.free()
	if found.is_empty() and set_name != DEFAULT_SET:
		return _meshes(DEFAULT_SET)
	return found


static func _flattened(mesh: Mesh, node: MeshInstance3D, root: Node) -> Mesh:
	var offset := Transform3D.IDENTITY
	var walker: Node = node
	while walker != root and walker is Node3D:
		offset = (walker as Node3D).transform * offset
		walker = walker.get_parent()
	if not mesh is ArrayMesh:
		return mesh
	var result := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index in vertices.size():
			vertices[index] = offset * vertices[index]
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for index in normals.size():
				normals[index] = (offset.basis * normals[index]).normalized()
			arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_WEIGHTS] = null
		arrays[Mesh.ARRAY_INDEX] = _upright(vertices, arrays[Mesh.ARRAY_INDEX])
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(surface, mesh.surface_get_material(surface))
	return result


static func _upright(vertices: PackedVector3Array, source: Variant) -> PackedInt32Array:
	var indices: PackedInt32Array = source if source != null else PackedInt32Array(range(vertices.size()))
	var kept := PackedInt32Array()
	for corner in range(0, indices.size() - 2, 3):
		var a := vertices[indices[corner]]
		var face := (vertices[indices[corner + 1]] - a).cross(vertices[indices[corner + 2]] - a)
		if face.length() > 0.0 and absf(face.normalized().y) > FLAT_NORMAL:
			continue
		kept.append_array([indices[corner], indices[corner + 1], indices[corner + 2]])
	return kept


func _region() -> String:
	var map := WorldMap.data
	if map == null:
		return "new_england"
	var counts := {}
	for index in map.tile_texture.size():
		var texture := map.tile_texture[index]
		if texture < map.textures.size():
			var path := str(map.textures[texture]).to_lower().replace("\\", "/").trim_prefix("textures/").trim_prefix("terrain/")
			var folder := path.get_slice("/", 0)
			counts[folder] = int(counts.get(folder, 0)) + 1
	var best := ""
	var best_count := 0
	for folder: String in counts:
		if REGION_SETS.has(folder) and int(counts[folder]) > best_count:
			best_count = int(counts[folder])
			best = folder
	return best
