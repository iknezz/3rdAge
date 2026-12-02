class_name Field
extends StaticBody3D

const WALL_HEIGHT := 12.0
const WALL_DEPTH := 40.0
const CELL := 1.0
const TILE_METERS := 6.0
const CLIFF_TILE_METERS := 9.0
const WATER_TILE_METERS := 14.0
const WATER_FRAME_RATE := 8.0
const AGENT_RADIUS := 0.7
const AGENT_HEIGHT := 2.0
const AGENT_CLIMB := 0.25
const AGENT_SLOPE := 40.0
const CELL_SIZE := 0.25
const REBAKE_DELAY := 0.4
const LAYER_SIZE := 512
const MAP_TEXTURE_TILES := 4.0
const CAVE_ROCK_BRIGHTNESS := 0.55
const TERRAIN_SHADER := preload("res://shaders/terrain.gdshader")
const TILES_SHADER := preload("res://shaders/terrain_tiles.gdshader")
const WATER_SHADER := preload("res://shaders/water.gdshader")
const DIRT_RADIUS := 16.0
const HANDMADE_CLIFF_CELLS := 2.0
const CLIFF_TEXTURE_METERS := 6.0
const HILL_ROCK_MIX := 0.85
const DEEP_BLOCK_HEIGHT := 120.0
const LAYERS := {
	"grass_tex": "terrain/new_england/ground1_ne", "grass2_tex": "terrain/new_england/ground3_ne", "dirt_tex": "terrain/new_england/ground2_ne",
	"forest_tex": "terrain/new_england/groundforest_ne", "cliff_tex": "terrain/new_england/cliff_side_ne",
	"shore_tex": "terrain/new_england/shoreline1_ne", "under_tex": "terrain/new_england/underwater1_ne",
}

var region: NavigationRegion3D = null
var navigation_enabled := true
var _fog_materials: Array[ShaderMaterial] = []
var bakes := 0
var columns := 0
var cliffs: Cliffs = null
var grass: Grass = null
var outskirts: Outskirts = null
var _layer_images: Dictionary = {}
var _remap := PackedInt32Array()
var rows := 0
var _rebake_timer := -1.0


func build(towns: Array) -> void:
	collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
	collision_mask = 0
	var size := WorldMap.size()
	var half := size * 0.5
	columns = int(ceil(size.x / CELL)) + 1
	rows = int(ceil(size.y / CELL)) + 1
	var heights := PackedFloat32Array()
	heights.resize(columns * rows)
	var lowest := INF
	for row in rows:
		for column in columns:
			var h := WorldMap.height(_x(column), _z(row))
			heights[row * columns + column] = h
			lowest = minf(lowest, h)
	var shape := HeightMapShape3D.new()
	shape.map_width = columns
	shape.map_depth = rows
	shape.map_data = heights
	var collider := CollisionShape3D.new()
	collider.name = "Ground"
	collider.shape = shape
	collider.position = Vector3(_x(0) + (columns - 1) * CELL * 0.5, 0.0, _z(0) + (rows - 1) * CELL * 0.5)
	add_child(collider)
	var floor_y := lowest - 2.0
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var extent := Vector3(1.0 if side.x != 0.0 else size.x + 2.0, WALL_DEPTH, 1.0 if side.z != 0.0 else size.y + 2.0)
		_box(extent, Vector3(side.x * (half.x + 0.5), floor_y + WALL_DEPTH * 0.5, side.z * (half.y + 0.5)))
	cliffs = Cliffs.new()
	cliffs.name = "Cliffs"
	cliffs.setup(CELL * HANDMADE_CLIFF_CELLS)
	var ground := _terrain_mesh(heights, towns) if WorldMap.data == null else _tile_mesh()
	add_child(ground)
	var rock := _cliff_material(ground.material_override)
	cliffs.build(rock)
	add_child(cliffs)
	if bool(Settings.get_value("grass")):
		grass = Grass.new()
		grass.name = "Grass"
		add_child(grass)
		grass.build(cliffs, towns, _layer_images)
	var water := _water()
	if water:
		add_child(water)
	outskirts = Outskirts.new()
	outskirts.name = "Outskirts"
	add_child(outskirts)
	var land := rock.duplicate() as Material
	if land is ShaderMaterial:
		(land as ShaderMaterial).set_shader_parameter("fog_enabled", 0.0)
		if WorldMap.data:
			var single := Image.create(1, 1, false, Image.FORMAT_R8)
			single.set_pixel(0, 0, Color8(_edge_layer(), 0, 0))
			(land as ShaderMaterial).set_shader_parameter("tile_map", ImageTexture.create_from_image(single))
			(land as ShaderMaterial).set_shader_parameter("tiles", Vector2.ONE)
	outskirts.build(land, water.material_override if water else (water_material(true) if WorldMap.data else null))
	_deep_water_blocks(floor_y)
	var navigation := NavigationMesh.new()
	navigation.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation.geometry_collision_mask = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_FOOTPRINT)
	navigation.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	navigation.geometry_source_group_name = GameConfig.NAVIGATION_GROUP
	navigation.agent_radius = AGENT_RADIUS
	navigation.agent_height = AGENT_HEIGHT
	navigation.agent_max_climb = AGENT_CLIMB
	navigation.agent_max_slope = AGENT_SLOPE
	navigation.cell_size = CELL_SIZE
	navigation.cell_height = CELL_SIZE
	navigation.filter_baking_aabb = AABB(Vector3(-half.x, floor_y, -half.y), Vector3(size.x, WALL_HEIGHT + 60.0, size.y))
	region = NavigationRegion3D.new()
	region.name = "Navigation"
	region.navigation_mesh = navigation
	region.bake_finished.connect(func() -> void: bakes += 1)
	add_child(region)
	add_to_group(GameConfig.NAVIGATION_GROUP)


func _deep_water_blocks(floor_y: float) -> void:
	var map := WorldMap.data
	if map == null:
		return
	var holder := Node3D.new()
	holder.name = "DeepWater"
	add_child(holder)
	for row in map.depth:
		var start := -1
		for column in map.width + 1:
			var deep := false
			if column < map.width:
				var center := map.to_world([(column + 0.5) * map.tile_size, 0.0, (row + 0.5) * map.tile_size])
				deep = WorldMap.is_deep_water(center.x, center.z)
			if deep and start < 0:
				start = column
			elif not deep and start >= 0:
				holder.add_child(_water_block(map, start, column, row, floor_y))
				start = -1


func _water_block(map: MapData, first: int, past: int, row: int, floor_y: float) -> NavigationObstacle3D:
	var near_corner := map.to_world([first * map.tile_size, 0.0, row * map.tile_size])
	var far_corner := map.to_world([past * map.tile_size, 0.0, (row + 1) * map.tile_size])
	var left := minf(near_corner.x, far_corner.x)
	var right := maxf(near_corner.x, far_corner.x)
	var back := minf(near_corner.z, far_corner.z)
	var front := maxf(near_corner.z, far_corner.z)
	var block := NavigationObstacle3D.new()
	block.avoidance_enabled = false
	block.affect_navigation_mesh = true
	block.carve_navigation_mesh = true
	block.height = DEEP_BLOCK_HEIGHT
	block.position = Vector3(0.0, floor_y, 0.0)
	block.vertices = PackedVector3Array([Vector3(left, 0.0, back), Vector3(left, 0.0, front), Vector3(right, 0.0, front), Vector3(right, 0.0, back)])
	return block


func fog_materials() -> Array[ShaderMaterial]:
	return _fog_materials


func bake_now() -> void:
	_rebake_timer = -1.0
	if navigation_enabled:
		region.bake_navigation_mesh(false)


func request_rebake() -> void:
	if navigation_enabled:
		_rebake_timer = REBAKE_DELAY


func _process(delta: float) -> void:
	if _rebake_timer < 0.0:
		return
	_rebake_timer -= delta
	if _rebake_timer < 0.0 and not region.is_baking():
		region.bake_navigation_mesh(true)
	elif _rebake_timer < 0.0:
		_rebake_timer = REBAKE_DELAY


func _x(column: int) -> float:
	return -WorldMap.size().x * 0.5 + column * CELL


func _z(row: int) -> float:
	return -WorldMap.size().y * 0.5 + row * CELL


func _terrain_mesh(heights: PackedFloat32Array, towns: Array) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.resize(columns * rows)
	normals.resize(columns * rows)
	uv2.resize(columns * rows)
	for row in rows:
		for column in columns:
			var index := row * columns + column
			vertices[index] = Vector3(_x(column), heights[index], _z(row))
			var left := heights[row * columns + maxi(column - 1, 0)]
			var right := heights[row * columns + mini(column + 1, columns - 1)]
			var down := heights[maxi(row - 1, 0) * columns + column]
			var up := heights[mini(row + 1, rows - 1) * columns + column]
			normals[index] = Vector3(left - right, 2.0 * CELL, down - up).normalized()
			uv2[index] = Vector2(float(column) / (columns - 1), float(row) / (rows - 1))
	for row in rows - 1:
		for column in columns - 1:
			if cliffs and cliffs.covers(_x(column) + CELL * 0.5, _z(row) + CELL * 0.5):
				continue
			var a := row * columns + column
			indices.append_array([a, a + 1, a + columns, a + 1, a + columns + 1, a + columns])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground := MeshInstance3D.new()
	ground.name = "Terrain"
	ground.mesh = mesh
	ground.layers = 1 | GameConfig.layer_bit(GameConfig.RENDER_GROUND)
	ground.material_override = _map_material() if WorldMap.data else _handmade_material(towns)
	_fog_materials.append(ground.material_override)
	return ground


func _edge_layer() -> int:
	var map := WorldMap.data
	var counts := {}
	for i in map.width:
		for j in map.depth:
			if i != 0 and j != 0 and i != map.width - 1 and j != map.depth - 1:
				continue
			if map.is_wet_tile(i, j):
				continue
			var layer := _layer_of(map.tile_texture[i * map.depth + j])
			counts[layer] = int(counts.get(layer, 0)) + 1
	var best := 0
	var best_count := -1
	for layer: int in counts:
		if int(counts[layer]) > best_count:
			best_count = int(counts[layer])
			best = layer
	return best


func _layer_of(texture_index: int) -> int:
	return _remap[texture_index] if texture_index < _remap.size() and _remap[texture_index] >= 0 else 0


func _tile_mesh() -> MeshInstance3D:
	var count_x := cliffs.columns
	var count_z := cliffs.rows
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	vertices.resize(count_x * count_z)
	normals.resize(count_x * count_z)
	for j in count_z:
		for i in count_x:
			var own := cliffs.height_at(i, j)
			var slope_x := (cliffs.beside(own, cliffs.height_at(i + 1, j)) - cliffs.beside(own, cliffs.height_at(i - 1, j))) / (2.0 * cliffs.step)
			var slope_z := (cliffs.beside(own, cliffs.height_at(i, j + 1)) - cliffs.beside(own, cliffs.height_at(i, j - 1))) / (2.0 * cliffs.step * cliffs.z_sign)
			vertices[j * count_x + i] = cliffs.vertex(i, j)
			normals[j * count_x + i] = Vector3(-slope_x, 1.0, -slope_z).normalized()
	for j in count_z - 1:
		for i in count_x - 1:
			if cliffs.covers_tile(i, j):
				continue
			var a := j * count_x + i
			var b := a + 1
			var c := a + count_x
			var d := c + 1
			if cliffs.z_sign > 0.0:
				indices.append_array([a, b, c, b, d, c])
			else:
				indices.append_array([a, c, b, b, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground := MeshInstance3D.new()
	ground.name = "Terrain"
	ground.mesh = mesh
	ground.layers = 1 | GameConfig.layer_bit(GameConfig.RENDER_GROUND)
	ground.material_override = _map_material()
	_fog_materials.append(ground.material_override)
	return ground


func _cliff_material(ground: Material) -> Material:
	var map := WorldMap.data
	if map == null or map.cliff_texture == "" or not ground is ShaderMaterial:
		return ground
	var texture := AssetCache.texture(map.cliff_texture)
	if texture == null:
		return ground
	var shaded := ground as ShaderMaterial
	shaded.set_shader_parameter("cliff_tex", texture)
	shaded.set_shader_parameter("cliff_mix", HILL_ROCK_MIX)
	shaded.set_shader_parameter("cliff_meters", CLIFF_TEXTURE_METERS)
	var material := shaded.duplicate() as ShaderMaterial
	material.set_shader_parameter("cliff_mix", 1.0)
	_fog_materials.append(material)
	return material


func _handmade_material(towns: Array) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TERRAIN_SHADER
	for uniform: String in LAYERS:
		material.set_shader_parameter(uniform, _texture(LAYERS[uniform]))
	material.set_shader_parameter("mask_tex", _mask(towns))
	material.set_shader_parameter("tile", TILE_METERS)
	material.set_shader_parameter("cliff_tile", CLIFF_TILE_METERS)
	material.set_shader_parameter("water_level", WorldMap.WATER_LEVEL)
	return material


func _map_material() -> ShaderMaterial:
	var map := WorldMap.data
	var layers: Array[Image] = []
	var remap := PackedInt32Array()
	remap.resize(map.textures.size())
	var fallback := -1
	for index in map.textures.size():
		remap[index] = -1
		var path := map.texture_path(index)
		var image: Image = null
		if str(map.textures[index]).contains("blackmap"):
			image = Image.create(LAYER_SIZE, LAYER_SIZE, false, Image.FORMAT_RGBA8)
			image.fill(Color(0.02, 0.02, 0.02))
		elif str(map.textures[index]).contains("cave_top"):
			image = _cave_rock(map)
		elif path != "" and FileAccess.file_exists(path):
			image = Image.load_from_file(path)
		if image == null:
			continue
		image.convert(Image.FORMAT_RGBA8)
		if image.get_width() != LAYER_SIZE or image.get_height() != LAYER_SIZE:
			image.resize(LAYER_SIZE, LAYER_SIZE, Image.INTERPOLATE_BILINEAR)
		image.generate_mipmaps()
		_layer_images[index] = image
		remap[index] = layers.size()
		if fallback < 0:
			fallback = layers.size()
		layers.append(image)
	if layers.is_empty():
		var plain := Image.create(LAYER_SIZE, LAYER_SIZE, true, Image.FORMAT_RGBA8)
		plain.fill(Color(0.36, 0.42, 0.24))
		plain.generate_mipmaps()
		layers.append(plain)
		fallback = 0
	_remap = remap
	var tiles := Image.create(map.width, map.depth, false, Image.FORMAT_R8)
	for i in map.width:
		for j in map.depth:
			var source := map.tile_texture[i * map.depth + j]
			var layer := remap[source] if source < remap.size() and remap[source] >= 0 else fallback
			tiles.set_pixel(i, j, Color8(layer, 0, 0))
	var array := Texture2DArray.new()
	array.create_from_images(layers)
	var material := ShaderMaterial.new()
	material.shader = TILES_SHADER
	material.set_shader_parameter("layers", array)
	material.set_shader_parameter("tile_map", ImageTexture.create_from_image(tiles))
	material.set_shader_parameter("tiles", Vector2(map.width, map.depth))
	material.set_shader_parameter("tile_meters", map.tile_size * map.unit_scale)
	material.set_shader_parameter("texture_meters", map.tile_size * map.unit_scale * MAP_TEXTURE_TILES)
	return material


func _cave_rock(map: MapData) -> Image:
	for index in map.textures.size():
		var name := str(map.textures[index])
		if name.contains("cave_ground") or name.contains("cliff"):
			var path := map.texture_path(index)
			if path != "" and FileAccess.file_exists(path):
				var rock := Image.load_from_file(path)
				if rock:
					rock.convert(Image.FORMAT_RGBA8)
					rock.resize(LAYER_SIZE, LAYER_SIZE, Image.INTERPOLATE_BILINEAR)
					rock.adjust_bcs(CAVE_ROCK_BRIGHTNESS, 1.0, 0.7)
					return rock
	var plain := Image.create(LAYER_SIZE, LAYER_SIZE, false, Image.FORMAT_RGBA8)
	plain.fill(Color(0.16, 0.15, 0.14))
	return plain


func _mask(towns: Array) -> ImageTexture:
	var size := int(WorldMap.size().x)
	var half := WorldMap.size().x * 0.5
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	for row in size:
		for column in size:
			var x := -half + column + 0.5
			var z := -half + row + 0.5
			var dirt := 0.0
			for town: Vector3 in towns:
				dirt = maxf(dirt, 1.0 - smoothstep(DIRT_RADIUS * 0.5, DIRT_RADIUS, Vector2(x - town.x, z - town.z).length()))
			image.set_pixel(column, row, Color(WorldMap.forest_weight(x, z), dirt * 0.7, 0.0))
	return ImageTexture.create_from_image(image)


static func water_material(vertex_tint: bool) -> ShaderMaterial:
	var frames: Array[Image] = []
	for relative: String in AssetCache.manifest.get("textures", []):
		if relative.contains("water/lake1/"):
			var image := Image.load_from_file(AssetCache.cache_path(relative))
			if image:
				image.convert(Image.FORMAT_RGBA8)
				if not frames.is_empty() and image.get_size() != frames[0].get_size():
					image.resize(frames[0].get_width(), frames[0].get_height())
				image.generate_mipmaps()
				frames.append(image)
	var material := ShaderMaterial.new()
	material.shader = WATER_SHADER
	if not frames.is_empty():
		var array := Texture2DArray.new()
		array.create_from_images(frames)
		material.set_shader_parameter("normal_frames", array)
	material.set_shader_parameter("frame_count", maxi(frames.size(), 1))
	material.set_shader_parameter("frame_rate", WATER_FRAME_RATE)
	material.set_shader_parameter("tile", WATER_TILE_METERS)
	material.set_shader_parameter("vertex_tint", vertex_tint)
	return material


func _water() -> MeshInstance3D:
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if WorldMap.data == null:
		var plane := PlaneMesh.new()
		plane.size = WorldMap.size()
		water.mesh = plane
		water.material_override = water_material(false)
		_fog_materials.append(water.material_override)
		water.position.y = WorldMap.WATER_LEVEL
		return water
	var map := WorldMap.data
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var lookup := {}
	for i in map.width:
		for j in map.depth:
			if map.is_wet_tile(i, j):
				continue
			var level := INF
			var tint := Color.TRANSPARENT
			for di in range(-1, 2):
				for dj in range(-1, 2):
					if map.is_wet_tile(i + di, j + dj):
						var key := (i + di) * (map.depth + 1) + (j + dj)
						if map.water_heights[key] < level:
							level = map.water_heights[key]
							tint = map.water_tint(key, 160)
			if level == INF:
				continue
			var base := vertices.size()
			for corner: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]:
				vertices.append(map.to_world([corner.x * map.tile_size, level, corner.y * map.tile_size]))
				colors.append(tint)
			indices.append_array([base, base + 2, base + 1, base + 1, base + 2, base + 3])
	for i in map.width:
		for j in map.depth:
			if not map.is_wet_tile(i, j):
				continue
			var corners: Array[int] = []
			for corner: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]:
				var key := corner.x * (map.depth + 1) + corner.y
				if not lookup.has(key):
					lookup[key] = vertices.size()
					vertices.append(map.to_world([corner.x * map.tile_size, map.water_heights[key], corner.y * map.tile_size]))
					colors.append(map.water_tint(key, 160))
				corners.append(lookup[key])
			indices.append_array([corners[0], corners[2], corners[1], corners[1], corners[2], corners[3]])
	if indices.is_empty():
		return null
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	water.mesh = mesh
	water.material_override = water_material(true)
	_fog_materials.append(water.material_override)
	return water


func _texture(name: String) -> Texture2D:
	for relative: String in AssetCache.manifest.get("textures", []):
		if relative.ends_with(name + ".png"):
			return AssetCache.texture(relative)
	push_warning("terrain texture %s is not in the asset cache" % name)
	return null


func _box(extent: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = extent
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	add_child(collider)
