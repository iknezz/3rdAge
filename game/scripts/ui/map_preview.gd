class_name MapPreview
extends RefCounted

const SIDE := 256
const HANDMADE_SIDE := 192
const GRASS := Color(0.42, 0.5, 0.27)
const FOREST := Color(0.13, 0.22, 0.09)
const SHALLOW := Color(0.22, 0.4, 0.5)
const DEEP := Color(0.08, 0.17, 0.3)
const MINE := Color(0.96, 0.84, 0.3)
const ROUTE := Color(0.9, 0.78, 0.52)
const OWN_WATER := 0.35
const TREE_BLEND := 0.7
const HEIGHT_SHADE := 0.22
const RELIEF := 0.09
const RELIEF_LIMIT := 0.4
const WET := 0.15
const SPECIAL_TEXTURES := {"blackmap": Color(0.02, 0.02, 0.02), "cave_top": Color(0.14, 0.13, 0.12)}

static var _mutex := Mutex.new()
static var _done: Dictionary = {}
static var _tasks: Dictionary = {}
static var _results: Dictionary = {}
static var _palette: Dictionary = {}


static func result(map_id: String) -> Dictionary:
	_collect()
	return _results.get(map_id, {})


static func request(map_id: String) -> void:
	_collect()
	if map_id == "" or _results.has(map_id) or _tasks.has(map_id):
		return
	var handmade := map_id == MatchSetup.HANDMADE_MAP
	_tasks[map_id] = WorkerThreadPool.add_task(func() -> void: _build(map_id, handmade), false, "map preview %s" % map_id)


static func _build(map_id: String, handmade: bool) -> void:
	var built := _render_handmade() if handmade else _render_map(map_id)
	_mutex.lock()
	_done[map_id] = built
	_mutex.unlock()


static func _collect() -> void:
	_mutex.lock()
	var finished := _done.duplicate()
	_done.clear()
	_mutex.unlock()
	for map_id: String in finished:
		if _tasks.has(map_id):
			WorkerThreadPool.wait_for_task_completion(int(_tasks[map_id]))
			_tasks.erase(map_id)
		var built: Dictionary = finished[map_id]
		var image: Image = built.get("image", null)
		_results[map_id] = {"texture": ImageTexture.create_from_image(image) if image else null,
			"starts": built.get("starts", PackedVector2Array()), "description": str(built.get("description", ""))}


static func _render_map(map_id: String) -> Dictionary:
	var map := MapData.load_map(map_id)
	if map == null:
		return {}
	var colors := _map_colors(map)
	var longest := maxi(map.width, map.depth)
	var wide := maxi(1, roundi(SIDE * float(map.width) / longest))
	var tall := maxi(1, roundi(SIDE * float(map.depth) / longest))
	var stride := map.depth + 1
	var low := INF
	var high := -INF
	for value: float in map.heights:
		low = minf(low, value)
		high = maxf(high, value)
	var image := Image.create(wide, tall, false, Image.FORMAT_RGB8)
	for y in tall:
		var j := clampi(int((1.0 - (y + 0.5) / tall) * map.depth), 0, map.depth - 1)
		for x in wide:
			var i := clampi(int((x + 0.5) / wide * map.width), 0, map.width - 1)
			var tile := i * map.depth + j
			var vertex := i * stride + j
			var ground := map.heights[vertex]
			var color: Color = colors.get(map.tile_texture[tile], GRASS)
			var slope := map.heights[mini(i + 1, map.width) * stride + j] - map.heights[maxi(i - 1, 0) * stride + j] \
				+ map.heights[i * stride + maxi(j - 1, 0)] - map.heights[i * stride + mini(j + 1, map.depth)]
			color = _shade(color, inverse_lerp(low, high, ground) if high > low else 0.5, slope)
			var depth_here := (map.water_heights[vertex] - ground) * map.unit_scale
			if map.tile_water[tile] != MapData.NO_WATER and depth_here > WET:
				color = _water(map, vertex, depth_here)
			image.set_pixel(x, y, color)
	_draw_objects(image, map)
	_draw_routes(image, map)
	var starts := PackedVector2Array()
	for spot: Vector3 in map.start_spots():
		starts.append(Vector2(spot.x / map.size.x + 0.5, spot.z / map.size.y + 0.5))
	return {"image": image, "starts": starts, "description": map.description}


static func _render_handmade() -> Dictionary:
	var extent := WorldMap.HANDMADE_SIZE
	var heights := PackedFloat32Array()
	heights.resize(HANDMADE_SIDE * HANDMADE_SIDE)
	var low := INF
	var high := -INF
	for y in HANDMADE_SIDE:
		for x in HANDMADE_SIDE:
			var point := _handmade_point(x, y, extent)
			var value := WorldMap.handmade_height(point.x, point.y)
			heights[y * HANDMADE_SIDE + x] = value
			low = minf(low, value)
			high = maxf(high, value)
	var image := Image.create(HANDMADE_SIDE, HANDMADE_SIDE, false, Image.FORMAT_RGB8)
	var last := HANDMADE_SIDE - 1
	for y in HANDMADE_SIDE:
		for x in HANDMADE_SIDE:
			var point := _handmade_point(x, y, extent)
			var ground := heights[y * HANDMADE_SIDE + x]
			var color := FOREST.lerp(GRASS, 0.25) if WorldMap.handmade_forest(point.x, point.y) > 0.5 else GRASS
			var slope := heights[y * HANDMADE_SIDE + mini(x + 1, last)] - heights[y * HANDMADE_SIDE + maxi(x - 1, 0)] \
				+ heights[mini(y + 1, last) * HANDMADE_SIDE + x] - heights[maxi(y - 1, 0) * HANDMADE_SIDE + x]
			color = _shade(color, inverse_lerp(low, high, ground) if high > low else 0.5, slope)
			var depth_here := WorldMap.WATER_LEVEL - ground
			if depth_here > WET:
				color = DEEP.lerp(SHALLOW, clampf(1.0 - depth_here * 0.35, 0.0, 1.0))
			image.set_pixel(x, y, color)
	var starts := PackedVector2Array()
	for spot: Vector3 in WorldMap.STARTS:
		starts.append(Vector2(spot.x / extent + 0.5, spot.z / extent + 0.5))
	return {"image": image, "starts": starts, "description": ""}


static func _handmade_point(x: int, y: int, extent: float) -> Vector2:
	return Vector2((x + 0.5) / HANDMADE_SIDE - 0.5, (y + 0.5) / HANDMADE_SIDE - 0.5) * extent


static func _shade(color: Color, level: float, slope: float) -> Color:
	var tinted := color.darkened(HEIGHT_SHADE * (0.6 - level)) if level < 0.6 else color.lightened((level - 0.6) * HEIGHT_SHADE)
	var lit := clampf(slope * RELIEF, -RELIEF_LIMIT, RELIEF_LIMIT)
	return tinted.lightened(lit) if lit > 0.0 else tinted.darkened(-lit)


static func _water(map: MapData, vertex: int, depth_here: float) -> Color:
	var tint := DEEP.lerp(SHALLOW, clampf(1.0 - depth_here * 0.3, 0.0, 1.0))
	var offset := vertex * 4
	if offset + 2 < map.water_color.size():
		tint = tint.lerp(Color8(map.water_color[offset], map.water_color[offset + 1], map.water_color[offset + 2]), OWN_WATER)
	return tint


static func _draw_objects(image: Image, map: MapData) -> void:
	var span := Vector2(map.width * map.tile_size, map.depth * map.tile_size)
	var bounds := Rect2i(Vector2i.ZERO, image.get_size())
	for obj: Dictionary in map.objects:
		if int(obj.get("player", 0)) != 0:
			continue
		var at: Array = obj.get("at", [])
		if at.size() < 3:
			continue
		var proto := str(obj.get("proto", "")).to_lower()
		var pixel := Vector2i(int(float(at[0]) / span.x * bounds.size.x), int((1.0 - float(at[2]) / span.y) * bounds.size.y))
		if proto.begins_with("tree") or proto.begins_with("yptree"):
			for offset: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
				var spot := pixel + offset
				if bounds.has_point(spot):
					image.set_pixelv(spot, image.get_pixelv(spot).lerp(FOREST, TREE_BLEND))
		elif proto.contains("mine"):
			image.fill_rect(Rect2i(pixel - Vector2i.ONE, Vector2i(3, 3)).intersection(bounds), MINE)


static func _draw_routes(image: Image, map: MapData) -> void:
	var span := Vector2(map.width * map.tile_size, map.depth * map.tile_size)
	var bounds := Rect2i(Vector2i.ZERO, image.get_size())
	var scale_to := Vector2(bounds.size)
	for route: Variant in map.trade_routes:
		var points: Array = (route as Dictionary).get("points", []) if route is Dictionary else []
		var previous := Vector2.INF
		for point: Variant in points:
			var at: Array = point if point is Array else []
			if at.size() < 3:
				continue
			var here := Vector2(float(at[0]) / span.x, 1.0 - float(at[2]) / span.y) * scale_to
			if previous != Vector2.INF:
				var steps := maxi(1, int(previous.distance_to(here) * 2.0))
				for step in steps + 1:
					var spot := Vector2i(previous.lerp(here, float(step) / steps))
					if bounds.has_point(spot):
						image.set_pixelv(spot, ROUTE)
			previous = here


static func _map_colors(map: MapData) -> Dictionary:
	var result_colors := {}
	for index in map.textures.size():
		var relative := str(map.textures[index])
		var special := false
		for key: String in SPECIAL_TEXTURES:
			if relative.contains(key):
				result_colors[index] = SPECIAL_TEXTURES[key]
				special = true
		if special:
			continue
		var path := map.texture_path(index)
		if path == "":
			continue
		_mutex.lock()
		var known: Variant = _palette.get(path, null)
		_mutex.unlock()
		if known == null:
			known = _average(path)
			_mutex.lock()
			_palette[path] = known
			_mutex.unlock()
		if known is Color:
			result_colors[index] = known
	return result_colors


static func _average(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return false
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		return false
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGB8)
	while image.get_width() > 1 and image.get_height() > 1:
		image.shrink_x2()
	return image.get_pixel(0, 0)
