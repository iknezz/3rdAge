class_name MapData
extends RefCounted

const CUSTOM_DIR := "user://custom_maps"
const NO_TEXTURE := 0xFFFF
const NO_WATER := 0xFF
const NUL_ESCAPE := "\\u0000"
var unit_scale := GameConfig.AOE3_UNIT_SCALE

var id := ""
var title := ""
var group := ""
var base_dir := ""
var width := 0
var depth := 0
var tile_size := 2.0
var size := Vector2.ZERO
var heights := PackedFloat32Array()
var water_heights := PackedFloat32Array()
var water_color := PackedByteArray()
var tile_texture := PackedInt32Array()
var tile_water := PackedByteArray()
var textures: Array = []
var water_types: Array = []
var objects: Array = []
var players: Array = []
var starts: Array = []
var map_types: Array = []
var trade_routes: Array = []
var mercs: Array = []
var cliff_type := ""
var triggers: Array = []
var objectives: Array = []
var player_names: Dictionary = {}
var teams: Dictionary = {}
var camera_tracks: Array = []
var camera_start: Dictionary = {}
var player_ai: Dictionary = {}
var cliff_texture := ""
var description := ""
var lighting := ""


static func load_map(map_id: String) -> MapData:
	var json_path := ""
	var custom := CUSTOM_DIR.path_join(map_id).path_join("map.json")
	if FileAccess.file_exists(custom):
		json_path = custom
	else:
		var entry: Dictionary = AssetCache.manifest.get("maps", {}).get(map_id, {})
		if entry.is_empty():
			push_error("map %s is not in the asset cache" % map_id)
			return null
		json_path = AssetCache.cache_path(str(entry.get("json", "")))
	var text := FileAccess.get_file_as_string(json_path).replace(NUL_ESCAPE, "")
	var document: Variant = JSON.parse_string(text)
	if not document is Dictionary:
		push_error("map %s could not be read from %s" % [map_id, json_path])
		return null
	var map := MapData.new()
	map.base_dir = json_path.get_base_dir()
	if not map._read(document):
		return null
	return map


static func custom_maps() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var directory := DirAccess.open(CUSTOM_DIR)
	if directory == null:
		return result
	for folder in directory.get_directories():
		var text := FileAccess.get_file_as_string(CUSTOM_DIR.path_join(folder).path_join("map.json"))
		var document: Variant = JSON.parse_string(text) if text != "" else null
		if document is Dictionary:
			result.append({"id": folder, "title": str(document.get("title", folder)), "group": "Custom",
				"size": [int(document.get("width", 0)), int(document.get("depth", 0))], "players": (document.get("players", []) as Array).size()})
	return result


func _read(document: Dictionary) -> bool:
	id = str(document.get("id", ""))
	title = str(document.get("title", id))
	group = str(document.get("group", ""))
	width = int(document.get("width", 0))
	depth = int(document.get("depth", 0))
	tile_size = float(document.get("tile_size", 2.0))
	textures = document.get("textures", [])
	water_types = document.get("water_types", [])
	objects = document.get("objects", [])
	players = document.get("players", [])
	starts = document.get("starts", [])
	map_types = document.get("map_types", [])
	trade_routes = document.get("trade_routes", [])
	mercs = document.get("mercs", [])
	lighting = str(document.get("lighting", ""))
	cliff_type = str(document.get("cliff_type", ""))
	triggers = document.get("triggers", [])
	objectives = document.get("objectives", [])
	player_names = document.get("player_names", {})
	teams = document.get("teams", {})
	camera_tracks = document.get("camera_tracks", [])
	camera_start = document.get("camera_start", {})
	player_ai = document.get("player_ai", {})
	cliff_texture = str(document.get("cliff_texture", ""))
	description = str(document.get("description", ""))
	size =Vector2(width, depth) * tile_size * unit_scale
	var data_path := str(document.get("data", ""))
	var full := base_dir.path_join(data_path.get_file()) if FileAccess.file_exists(base_dir.path_join(data_path.get_file())) else AssetCache.cache_path(data_path)
	var bytes := FileAccess.get_file_as_bytes(full)
	var vertices := (width + 1) * (depth + 1)
	var tiles := width * depth
	var expected := vertices * 12 + tiles * 3
	if width <= 0 or depth <= 0 or bytes.size() < expected:
		push_error("map %s data is %d bytes, expected %d" % [id, bytes.size(), expected])
		return false
	heights = bytes.slice(0, vertices * 4).to_float32_array()
	water_heights = bytes.slice(vertices * 4, vertices * 8).to_float32_array()
	water_color = bytes.slice(vertices * 8, vertices * 12)
	var packed := bytes.slice(vertices * 12, vertices * 12 + tiles * 2)
	tile_texture.resize(tiles)
	for index in tiles:
		tile_texture[index] = packed.decode_u16(index * 2)
	tile_water = bytes.slice(vertices * 12 + tiles * 2, vertices * 12 + tiles * 3)
	return true


func texture_path(index: int) -> String:
	if index < 0 or index >= textures.size() or textures[index] == null:
		return ""
	var relative := str(textures[index])
	var local := base_dir.path_join(relative)
	return local if FileAccess.file_exists(local) else AssetCache.cache_path(relative)


func water_tint(vertex: int, least_alpha := 0) -> Color:
	var offset := vertex * 4
	if vertex < 0 or offset + 3 >= water_color.size():
		return Color.TRANSPARENT
	var red := water_color[offset]
	var green := water_color[offset + 1]
	var blue := water_color[offset + 2]
	if blue > green and red > green:
		red = green
	return Color8(red, green, blue, maxi(water_color[offset + 3], least_alpha))


func to_world(at: Array) -> Vector3:
	return Vector3((float(at[0]) - width * tile_size * 0.5) * unit_scale, float(at[1]) * unit_scale, (depth * tile_size * 0.5 - float(at[2])) * unit_scale)


func yaw_of(facing: Array) -> float:
	return atan2(-float(facing[0]), float(facing[1])) - PI


func _grid(x: float, z: float) -> Vector2:
	return Vector2(x / unit_scale / tile_size + width * 0.5, depth * 0.5 - z / unit_scale / tile_size)


func _vertex(array: PackedFloat32Array, i: int, j: int) -> float:
	return array[clampi(i, 0, width) * (depth + 1) + clampi(j, 0, depth)]


func _sample(array: PackedFloat32Array, x: float, z: float) -> float:
	var grid := _grid(x, z)
	var i := clampi(int(floor(grid.x)), 0, width - 1)
	var j := clampi(int(floor(grid.y)), 0, depth - 1)
	var tx := clampf(grid.x - i, 0.0, 1.0)
	var tz := clampf(grid.y - j, 0.0, 1.0)
	var a := lerpf(_vertex(array, i, j), _vertex(array, i + 1, j), tx)
	var b := lerpf(_vertex(array, i, j + 1), _vertex(array, i + 1, j + 1), tx)
	return lerpf(a, b, tz) * unit_scale


func height(x: float, z: float) -> float:
	return _sample(heights, x, z)


func tile_at(x: float, z: float) -> Vector2i:
	var grid := _grid(x, z)
	return Vector2i(clampi(int(floor(grid.x)), 0, width - 1), clampi(int(floor(grid.y)), 0, depth - 1))


func is_wet_tile(i: int, j: int) -> bool:
	if i < 0 or j < 0 or i >= width or j >= depth:
		return false
	return tile_water[i * depth + j] != NO_WATER


func water_surface(x: float, z: float) -> float:
	return _sample(water_heights, x, z)


func water_depth(x: float, z: float) -> float:
	var tile := tile_at(x, z)
	if not is_wet_tile(tile.x, tile.y):
		return -INF
	return _sample(water_heights, x, z) - height(x, z)


func near_water(x: float, z: float, margin: float) -> bool:
	var tile := tile_at(x, z)
	var ground := height(x, z)
	for di in range(-1, 2):
		for dj in range(-1, 2):
			if is_wet_tile(tile.x + di, tile.y + dj) and ground < water_heights[clampi(tile.x + di, 0, width) * (depth + 1) + clampi(tile.y + dj, 0, depth)] * unit_scale + margin:
				return true
	return false


func start_spots() -> Array[Vector3]:
	if not starts.is_empty():
		var listed: Array[Vector3] = []
		for at: Array in starts:
			listed.append(to_world(at))
		return listed
	var sums := {}
	var counts := {}
	for obj: Dictionary in objects:
		var player := int(obj.get("player", 0))
		if player <= 0:
			continue
		var at := to_world(obj["at"])
		sums[player] = sums.get(player, Vector3.ZERO) + at
		counts[player] = int(counts.get(player, 0)) + 1
	var result: Array[Vector3] = []
	var keys := sums.keys()
	keys.sort()
	for player: int in keys:
		if int(counts[player]) >= 3:
			result.append(sums[player] / float(counts[player]))
	return result
