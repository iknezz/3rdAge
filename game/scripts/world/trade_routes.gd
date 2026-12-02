class_name TradeRoutes
extends Node3D

static var current: TradeRoutes = null

const DEFAULT_BLOCK := 16.0
const FAR_BONE := 6.0
const ROUTE_LIFT := 0.07
const PASS_RANGE := 6.0
const SOCKET_SNAP := 16.0
const SOCKET_CLAIM := 3.0
const AWARD := {"XP": [35.0, 50.0, 70.0], "Gold": [25.0, 35.0, 50.0]}
const CAR_GAP := 6.5
const FALLBACK_SPEED := 4.0
const POST := "TradingPost"
const SMOOTH_PASSES := 6
const HEIGHT_PASSES := 4
const PATH_STEP := 1.5
const RIBBON_COLUMNS := 8
const RAIL_ROUTE := "train"
const TRACK_MODEL := "art/terrain/trade_route/train_straight_a.gr2"
const END_MIN_BLOCKS := 3.0
const END_MODEL_AXIS := 1.0
const STATION_EPSILON := 0.01
const END_OVERLAP := 0.3
const BOGIE := 2.0
const MIN_BOGIE := 0.5
const BOGIE_SHARE := 0.3
const RAIL_HALF_WIDTH := 1.5
const SOCKET_GAP := 1.5
const SOCKET_EXTRA_STEPS := 4
const SOCKET_STEP := 1.0
const SOCKET_ALIGN_REACH := 25.0
const SOCKET_DRY_PROBES := 12
const SOCKET_DRY_MARGIN := 1.0
const SOCKET_SLIDE_STEPS := 16
const SOCKET_SLIDE_STEP := 3.0
const SOCKET_FRONT_TURN := 0.0

var data: Dictionary = {}
var routes: Array[Dictionary] = []
var sockets: Array[Dictionary] = []
static var _socket_lines: Array[PackedVector2Array] = []
static var _socket_lines_for := -1
var _profile: Dictionary = {}
var _profile_read := false
var fog: FogOfWar = null
var _fog_materials: Array[ShaderMaterial] = []
const ROUTE_SHADER := preload("res://shaders/route_fog.gdshader")
const RAIL_SHADER := preload("res://shaders/route_fog_solid.gdshader")
const BARE_ROUTE := Color(0.55, 0.45, 0.3)


func attach_fog(fog_of_war: FogOfWar) -> void:
	fog = fog_of_war
	for material in _fog_materials:
		fog.adopt(material)


func _fogged(shader: Shader, texture: Texture2D, color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("albedo_texture", texture)
	material.set_shader_parameter("use_texture", texture != null)
	material.set_shader_parameter("albedo_color", color)
	_fog_materials.append(material)
	if fog:
		fog.adopt(material)
	return material


func setup() -> void:
	current = self
	name = "TradeRoutes"
	var relative: Variant = AssetCache.manifest.get("traderoutes")
	var parsed: Variant = AssetCache.read_json(relative) if relative is String else null
	data = parsed if parsed is Dictionary else {}
	if WorldMap.data == null:
		return
	for entry: Variant in WorldMap.data.trade_routes:
		if entry is Dictionary:
			_add_route(entry)
	for obj: Dictionary in WorldMap.data.objects:
		var proto := str(obj.get("proto", ""))
		if int(obj.get("player", 0)) != 0 or not Techs.types_of(proto).has("tradepostsocket"):
			continue
		var placed := socket_place(WorldMap.data.to_world(obj["at"]), WorldMap.data.yaw_of(obj.get("facing", [0.0, 1.0])))
		var at: Vector3 = placed[0]
		var socket := {"proto": proto, "at": at, "yaw": float(placed[1]),
			"subciv": str(AssetCache.unit(proto).get("proto", {}).get("subciv", "")), "post": null, "route": -1, "along": 0.0}
		if socket["subciv"] == "":
			var best := INF
			for index in routes.size():
				var projected := _project(routes[index], at)
				if projected.y < best:
					best = projected.y
					socket["route"] = index
					socket["along"] = projected.x
		sockets.append(socket)


static func route_line(entry: Dictionary) -> PackedVector2Array:
	var raw := PackedVector2Array()
	for point: Variant in entry.get("points", []):
		var at: Vector3 = WorldMap.data.to_world(point)
		if raw.is_empty() or raw[raw.size() - 1].distance_to(Vector2(at.x, at.z)) > 0.01:
			raw.append(Vector2(at.x, at.z))
	if raw.size() < 2:
		return PackedVector2Array()
	return resample(smooth(raw, SMOOTH_PASSES), PATH_STEP)


static func _lines_for_sockets() -> Array[PackedVector2Array]:
	if WorldMap.data == null:
		return [] as Array[PackedVector2Array]
	if _socket_lines_for != WorldMap.data.get_instance_id():
		_socket_lines_for = WorldMap.data.get_instance_id()
		_socket_lines.clear()
		for entry: Variant in WorldMap.data.trade_routes:
			if entry is Dictionary:
				var line := route_line(entry)
				if line.size() >= 2:
					_socket_lines.append(line)
	return _socket_lines


static func _nearest_on_lines(lines: Array[PackedVector2Array], flat: Vector2) -> Array:
	var best: Array = [INF, flat, Vector2.ZERO]
	for line in lines:
		for k in line.size() - 1:
			var a := line[k]
			var segment := line[k + 1] - a
			var t := clampf((flat - a).dot(segment) / maxf(segment.length_squared(), 0.0001), 0.0, 1.0)
			var on := a + segment * t
			var distance := flat.distance_to(on)
			if distance < float(best[0]):
				best = [distance, on, Vector2(-segment.y, segment.x).normalized()]
	return best


static func socket_clearance() -> float:
	return Placement.footprint(POST) + RAIL_HALF_WIDTH * GameConfig.AOE3_UNIT_SCALE + SOCKET_GAP


static func _line_position(lines: Array[PackedVector2Array], flat: Vector2) -> Array:
	var best: Array = [INF, -1, 0.0]
	for index in lines.size():
		var line := lines[index]
		var walked := 0.0
		for k in line.size() - 1:
			var a := line[k]
			var segment := line[k + 1] - a
			var t := clampf((flat - a).dot(segment) / maxf(segment.length_squared(), 0.0001), 0.0, 1.0)
			var distance := flat.distance_to(a + segment * t)
			if distance < float(best[0]):
				best = [distance, index, walked + segment.length() * t]
			walked += segment.length()
	return best


static func _line_point(line: PackedVector2Array, along: float) -> Array:
	var walked := 0.0
	for k in line.size() - 1:
		var segment := line[k + 1] - line[k]
		var length := segment.length()
		if along <= walked + length and length > 0.0001:
			return [line[k] + segment * ((along - walked) / length), Vector2(-segment.y, segment.x).normalized()]
		walked += length
	return []


static func socket_fits(lines: Array[PackedVector2Array], flat: Vector2, clearance: float) -> bool:
	var half := WorldMap.half_extents()
	var reach := Placement.footprint(POST)
	if absf(flat.x) >= half.x - reach or absf(flat.y) >= half.y - reach:
		return false
	if WorldMap.is_water(flat.x, flat.y):
		return false
	for k in SOCKET_DRY_PROBES:
		var probe := flat + Vector2.from_angle(TAU * k / SOCKET_DRY_PROBES) * (reach + SOCKET_DRY_MARGIN)
		if WorldMap.is_water(probe.x, probe.y):
			return false
	return float(_nearest_on_lines(lines, flat)[0]) >= clearance - 0.01


static func socket_spot(at: Vector3) -> Vector3:
	var lines := _lines_for_sockets()
	if lines.is_empty():
		return at
	var clearance := socket_clearance()
	var flat := Vector2(at.x, at.z)
	var nearest := _nearest_on_lines(lines, flat)
	if float(nearest[0]) > SOCKET_ALIGN_REACH or socket_fits(lines, flat, clearance):
		return at
	var on: Vector2 = nearest[1]
	var away: Vector2 = (flat - on).normalized() if float(nearest[0]) > 0.05 else nearest[2]
	var position := _line_position(lines, flat)
	var line := lines[int(position[1])]
	for slide in SOCKET_SLIDE_STEPS * 2 + 1:
		var offset := ceili(slide / 2.0) * SOCKET_SLIDE_STEP * (1.0 if slide % 2 == 1 else -1.0)
		var found := _line_point(line, float(position[2]) + offset)
		if found.is_empty():
			continue
		var base: Vector2 = found[0]
		var normal: Vector2 = found[1]
		if normal.dot(away) < 0.0:
			normal = -normal
		for side: float in [1.0, -1.0]:
			for step in SOCKET_EXTRA_STEPS + 1:
				var candidate := base + normal * side * (clearance + step * SOCKET_STEP)
				if socket_fits(lines, candidate, clearance):
					return Vector3(candidate.x, WorldMap.height(candidate.x, candidate.y), candidate.y)
	return at


static func socket_place(at: Vector3, yaw: float) -> Array:
	var lines := _lines_for_sockets()
	if lines.is_empty() or float(_nearest_on_lines(lines, Vector2(at.x, at.z))[0]) > SOCKET_ALIGN_REACH:
		return [at, yaw]
	var spot := socket_spot(at)
	var flat := Vector2(spot.x, spot.z)
	var toward: Vector2 = (_nearest_on_lines(lines, flat)[1] as Vector2) - flat
	if toward.length() < 0.01:
		return [spot, yaw]
	toward = toward.normalized()
	return [spot, atan2(-toward.x, -toward.y) + SOCKET_FRONT_TURN]


func _add_route(entry: Dictionary) -> void:
	var flat := route_line(entry)
	if flat.size() < 2:
		return
	var heights := PackedFloat32Array()
	for at in flat:
		heights.append(WorldMap.height(at.x, at.y))
	heights = smooth_heights(heights, HEIGHT_PASSES)
	var points := PackedVector3Array()
	var cumulative := PackedFloat32Array()
	for index in flat.size():
		points.append(Vector3(flat[index].x, heights[index], flat[index].y))
		cumulative.append(0.0 if index == 0 else cumulative[index - 1] + flat[index].distance_to(flat[index - 1]))
	var route := {"points": points, "cumulative": cumulative, "length": cumulative[cumulative.size() - 1], "terrain": str(entry.get("terrain", "dirt")),
		"level": 0, "mesh": null, "track": null, "rail_top": 0.0, "travelers": [], "train_length": 0.0, "s": 0.0, "dir": 1.0, "passed": {}}
	routes.append(route)
	_build_mesh(route)
	_build_travelers(route)


static func smooth(points: PackedVector2Array, passes: int) -> PackedVector2Array:
	var result := points.duplicate()
	for _pass in passes:
		var next := result.duplicate()
		for index in range(1, result.size() - 1):
			next[index] = (result[index - 1] + result[index] * 2.0 + result[index + 1]) * 0.25
		result = next
	return result


static func smooth_heights(heights: PackedFloat32Array, passes: int) -> PackedFloat32Array:
	var result := heights.duplicate()
	for _pass in passes:
		var next := result.duplicate()
		for index in range(1, result.size() - 1):
			next[index] = (result[index - 1] + result[index] * 2.0 + result[index + 1]) * 0.25
		result = next
	return result


static func resample(points: PackedVector2Array, step: float) -> PackedVector2Array:
	var result := PackedVector2Array([points[0]])
	for index in points.size() - 1:
		var before := points[maxi(index - 1, 0)]
		var after := points[mini(index + 2, points.size() - 1)]
		var pieces := maxi(ceili(points[index].distance_to(points[index + 1]) / step), 1)
		for piece in range(1, pieces + 1):
			var at := points[index].cubic_interpolate(points[index + 1], before, after, float(piece) / pieces)
			if at.distance_to(result[result.size() - 1]) > 0.01:
				result.append(at)
	return result


static func tangent_at(points: PackedVector3Array, index: int) -> Vector3:
	var before := points[maxi(index - 1, 0)]
	var after := points[mini(index + 1, points.size() - 1)]
	var tangent := Vector3(after.x - before.x, 0.0, after.z - before.z)
	return tangent.normalized() if tangent.length() > 0.0001 else Vector3.FORWARD


func route_type(route: Dictionary) -> String:
	var kind := str(route["terrain"])
	var levels: Array = data.get("levels", [])
	for level in range(1, int(route["level"]) + 1):
		if level < levels.size():
			kind = str(levels[level].get("upgrades", {}).get(kind, kind))
	return kind if data.get("routes", {}).has(kind) else "dirt"


func _build_mesh(route: Dictionary) -> void:
	for key: String in ["mesh", "track", "ends"]:
		if route.get(key) != null and is_instance_valid(route[key]):
			(route[key] as Node).queue_free()
		route[key] = null
	route["rail_top"] = 0.0
	var kind := route_type(route)
	var info: Dictionary = data.get("routes", {}).get(kind, {})
	var width := float(info.get("block", DEFAULT_BLOCK)) * GameConfig.AOE3_UNIT_SCALE
	var texture := _route_texture(str(info.get("texture", "")))
	var end_texture := _route_texture(str(info.get("end_texture", "")))
	var length := float(route["length"])
	var cap := width if texture and end_texture and length >= width * END_MIN_BLOCKS else 0.0
	route["cap"] = cap
	var ribbon := ArrayMesh.new()
	if cap > 0.0:
		var repeats := maxf(roundf((length - 2.0 * cap) / width), 1.0)
		var middle := maxf(length - 2.0 * cap, 0.001)
		_add_ribbon(ribbon, route, width, cap, length - cap, func(along: float) -> float: return (along - cap) / middle * repeats, false, _route_material(texture))
		var end_material := _route_material(end_texture)
		_add_ribbon(ribbon, route, width, 0.0, cap, func(along: float) -> float: return 1.0 - along / cap, true, end_material)
		_add_ribbon(ribbon, route, width, length - cap, length, func(along: float) -> float: return (along - length + cap) / cap, false, end_material)
	else:
		_add_ribbon(ribbon, route, width, 0.0, length, func(along: float) -> float: return along / width, false, _route_material(texture))
	var mesh := MeshInstance3D.new()
	mesh.name = "Route"
	mesh.mesh = ribbon
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	route["mesh"] = mesh
	if kind == RAIL_ROUTE:
		var ends := _build_track_ends(route, str(info.get("end_model", "")), cap)
		var track := _build_track(route, width, maxf(cap - END_OVERLAP, 0.0) if ends else 0.0)
		if track:
			add_child(track)
			route["track"] = track
		if ends:
			add_child(ends)
			route["ends"] = ends


func _route_texture(art_path: String) -> Texture2D:
	var relative := art_path.to_lower().trim_prefix("art/").get_basename()
	return AssetCache.texture("textures/%s.png" % relative) if relative != "" else null


func _route_material(texture: Texture2D) -> ShaderMaterial:
	var material := _fogged(ROUTE_SHADER, texture, Color.WHITE if texture else BARE_ROUTE)
	material.render_priority = 1
	return material


func _stations(route: Dictionary, from_along: float, to_along: float) -> Array[Dictionary]:
	var points: PackedVector3Array = route["points"]
	var cumulative: PackedFloat32Array = route["cumulative"]
	var result: Array[Dictionary] = [{"at": point_at(route, from_along), "tangent": _tangent_along(route, from_along), "along": from_along}]
	for index in points.size():
		if cumulative[index] > from_along + STATION_EPSILON and cumulative[index] < to_along - STATION_EPSILON:
			result.append({"at": points[index], "tangent": tangent_at(points, index), "along": cumulative[index]})
	result.append({"at": point_at(route, to_along), "tangent": _tangent_along(route, to_along), "along": to_along})
	return result


func _tangent_along(route: Dictionary, along: float) -> Vector3:
	var points: PackedVector3Array = route["points"]
	var cumulative: PackedFloat32Array = route["cumulative"]
	return tangent_at(points, clampi(cumulative.bsearch(along), 0, points.size() - 1))


func _add_ribbon(ribbon: ArrayMesh, route: Dictionary, width: float, from_along: float, to_along: float, u_of: Callable, turned: bool, material: Material) -> void:
	var stations := _stations(route, from_along, to_along)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	for station: Dictionary in stations:
		var side := (station["tangent"] as Vector3).cross(Vector3.UP).normalized() * width
		var u := float(u_of.call(float(station["along"])))
		for column in RIBBON_COLUMNS + 1:
			var share := float(column) / RIBBON_COLUMNS
			var at: Vector3 = station["at"] + side * (0.5 - share)
			at.y = WorldMap.height(at.x, at.z) + ROUTE_LIFT
			vertices.append(at)
			uvs.append(Vector2(u, share if turned else 1.0 - share))
			normals.append(Vector3.UP)
	var indices := PackedInt32Array()
	var row := RIBBON_COLUMNS + 1
	for index in stations.size() - 1:
		for column in RIBBON_COLUMNS:
			var a := index * row + column
			var b := a + row
			indices.append_array([a, a + 1, b, a + 1, b + 1, b])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ribbon.surface_set_material(ribbon.get_surface_count() - 1, material)


func _build_track(route: Dictionary, width: float, cap: float) -> MeshInstance3D:
	var profile := _track_profile()
	if profile.is_empty():
		return null
	var scale := GameConfig.AOE3_UNIT_SCALE
	var stations := _stations(route, cap, float(route["length"]) - cap)
	var shape: Array = profile["vertices"]
	var top := float(profile["top"])
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for station: Dictionary in stations:
		var tangent: Vector3 = station["tangent"]
		var side := tangent.cross(Vector3.UP).normalized()
		var center: Vector3 = station["at"]
		for corner: Dictionary in shape:
			var at := center + side * float(corner["z"]) * scale
			var blend := clampf(float(corner["y"]) / top, 0.0, 1.0) if top > 0.0 else 1.0
			at.y = lerpf(WorldMap.height(at.x, at.z), center.y, blend) + ROUTE_LIFT + float(corner["y"]) * scale
			var normal: Vector3 = corner["normal"]
			vertices.append(at)
			normals.append((tangent * normal.x + Vector3.UP * normal.y + side * normal.z).normalized())
			uvs.append(Vector2(float(station["along"]) / width, float(corner["v"])))
	var strip: PackedInt32Array = profile["strip"]
	var count := shape.size()
	var indices := PackedInt32Array()
	for index in stations.size() - 1:
		for slot in range(0, strip.size(), 2):
			indices.append((index + strip[slot]) * count + strip[slot + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var source := profile["material"] as BaseMaterial3D
	mesh.surface_set_material(0, _fogged(RAIL_SHADER, source.albedo_texture if source else null, source.albedo_color if source else Color.WHITE))
	var instance := MeshInstance3D.new()
	instance.name = "Track"
	instance.mesh = mesh
	route["rail_top"] = top * scale + ROUTE_LIFT
	return instance


func _build_track_ends(route: Dictionary, model_path: String, cap: float) -> Node3D:
	if cap <= 0.0 or model_path == "":
		return null
	var relative := _prop_path(model_path)
	if relative == "":
		return null
	var holder := Node3D.new()
	holder.name = "TrackEnds"
	holder.add_to_group(FogOfWar.SCENERY_GROUP)
	var length := float(route["length"])
	for spot: Array in [[0.0, cap], [length, length - cap]]:
		var model := AssetCache.instantiate(relative)
		if model == null:
			holder.free()
			return null
		var outer := point_at(route, float(spot[0]))
		var inner := point_at(route, float(spot[1]))
		var along := (outer - inner) * END_MODEL_AXIS
		if along.length() < 0.01:
			model.free()
			continue
		var x_axis := along.normalized()
		var z_axis := x_axis.cross(Vector3.UP).normalized()
		var y_axis := z_axis.cross(x_axis).normalized()
		var scale := GameConfig.AOE3_UNIT_SCALE
		holder.add_child(model)
		var basis := Basis(x_axis, y_axis, z_axis)
		model.transform = Transform3D(basis.scaled_local(Vector3.ONE * scale), inner - x_axis * _model_start(model) * scale + Vector3.UP * ROUTE_LIFT)
	return holder


static func _model_start(model: Node3D) -> float:
	var start := INF
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box := mesh.mesh.get_aabb()
		var to_model := Transform3D.IDENTITY
		var walker: Node = mesh
		while walker != model and walker is Node3D:
			to_model = (walker as Node3D).transform * to_model
			walker = walker.get_parent()
		for corner in 8:
			start = minf(start, (to_model * box.get_endpoint(corner)).x)
	return start if start < INF else 0.0


func _prop_path(art_path: String) -> String:
	var props: Dictionary = AssetCache.manifest.get("props", {})
	for key: String in props:
		if key.to_lower().replace("\\", "/") == art_path.to_lower():
			return str(props[key])
	return ""


func _track_profile() -> Dictionary:
	if _profile_read:
		return _profile
	_profile_read = true
	var relative := _prop_path(TRACK_MODEL)
	if relative == "":
		return _profile
	var model := AssetCache.instantiate(relative)
	if model == null:
		return _profile
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	if not meshes.is_empty() and (meshes[0] as MeshInstance3D).mesh:
		var source := (meshes[0] as MeshInstance3D).mesh
		_profile = extract_profile(source.surface_get_arrays(0))
		if not _profile.is_empty():
			_profile["material"] = source.surface_get_material(0)
	model.free()
	return _profile


static func extract_profile(arrays: Array) -> Dictionary:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	if vertices.is_empty() or uvs.size() != vertices.size():
		return {}
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vertices.size()))
	var columns: Array[float] = []
	for vertex in vertices:
		var x := snappedf(vertex.x, 0.01)
		if not columns.has(x):
			columns.append(x)
	columns.sort()
	if columns.size() < 2:
		return {}
	var ids := {}
	var shape: Array[Dictionary] = []
	var top := 0.0
	var slot_of := PackedInt32Array()
	var column_of := PackedInt32Array()
	for index in vertices.size():
		var vertex := vertices[index]
		var normal := normals[index] if index < normals.size() else Vector3.UP
		var key := "%.3f|%.3f|%.3f|%.2f|%.2f" % [vertex.y, vertex.z, uvs[index].y, normal.y, normal.z]
		if not ids.has(key):
			ids[key] = shape.size()
			shape.append({"y": vertex.y, "z": vertex.z, "v": uvs[index].y, "normal": normal})
			top = maxf(top, vertex.y)
		slot_of.append(int(ids[key]))
		column_of.append(columns.find(snappedf(vertex.x, 0.01)))
	var strip := PackedInt32Array()
	for corner in range(0, indices.size() - 2, 3):
		var a := column_of[indices[corner]]
		var b := column_of[indices[corner + 1]]
		var c := column_of[indices[corner + 2]]
		if mini(a, mini(b, c)) != 0 or maxi(a, maxi(b, c)) != 1:
			continue
		for k in 3:
			strip.append(column_of[indices[corner + k]])
			strip.append(slot_of[indices[corner + k]])
	if strip.is_empty():
		return {}
	return {"vertices": shape, "strip": strip, "top": top}


func _build_travelers(route: Dictionary) -> void:
	for node: Node in route["travelers"]:
		if is_instance_valid(node):
			node.queue_free()
	route["travelers"] = []
	var info: Dictionary = data.get("routes", {}).get(route_type(route), {})
	var names: Array = info.get("units", [])
	var spacing: Array = info.get("spacing", [])
	var offset := 0.0
	for unit_index in names.size():
		var unit_name := str(names[unit_index])
		if AssetCache.unit(unit_name).is_empty():
			continue
		var holder := Node3D.new()
		holder.name = unit_name
		holder.add_to_group(FogOfWar.MOVER_GROUP)
		add_child(holder)
		var visual := UnitVisual.new()
		holder.add_child(visual)
		if not visual.build(unit_name, {}, 0):
			holder.queue_free()
			continue
		var speed := float(AssetCache.unit(unit_name).get("proto", {}).get("maxvelocity", FALLBACK_SPEED)) * GameConfig.AOE3_UNIT_SCALE
		visual.finish(speed, speed)
		PinBones.strip(visual, FAR_BONE)
		if not route["travelers"].is_empty():
			var gap := float(spacing[unit_index]) if unit_index < spacing.size() else 0.0
			offset += gap * GameConfig.AOE3_UNIT_SCALE if gap > 0.0 else CAR_GAP
		var box := bounds(visual, holder)
		holder.set_meta("speed", speed)
		holder.set_meta("offset", offset)
		holder.set_meta("floor", box.position.y)
		holder.set_meta("bogie", clampf(box.size.z * BOGIE_SHARE, MIN_BOGIE, BOGIE))
		route["travelers"].append(holder)
	route["train_length"] = offset


static func bounds(root: Node3D, frame: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var relative := Transform3D.IDENTITY
		var walk: Node = mesh_instance
		while walk != null and walk != frame:
			if walk is Node3D:
				relative = (walk as Node3D).transform * relative
			walk = walk.get_parent()
		var part := relative * mesh_instance.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


func speed_of(route: Dictionary) -> float:
	var travelers: Array = route["travelers"]
	return float((travelers[0] as Node).get_meta("speed", FALLBACK_SPEED)) if not travelers.is_empty() else FALLBACK_SPEED * GameConfig.AOE3_UNIT_SCALE


func _process(delta: float) -> void:
	for index in routes.size():
		var route: Dictionary = routes[index]
		var length := float(route["length"])
		var speed := speed_of(route)
		var dir := float(route["dir"])
		var s := float(route["s"]) + speed * delta * dir
		var tail := float(route["train_length"])
		if dir > 0.0 and s >= length + tail:
			s = length
			dir = -1.0
			route["passed"] = {}
		elif dir < 0.0 and s <= -tail:
			s = 0.0
			dir = 1.0
			route["passed"] = {}
		route["s"] = s
		route["dir"] = dir
		var rail := float(route["rail_top"])
		for node: Variant in route["travelers"]:
			var holder := node as Node3D
			if not is_instance_valid(holder):
				continue
			var along := s - dir * float(holder.get_meta("offset", 0.0))
			if along < 0.0 or along > length:
				holder.visible = false
				continue
			holder.visible = not FogOfWar.hides(point_at(route, along))
			var bogie := float(holder.get_meta("bogie", BOGIE))
			var front := point_at(route, along + dir * bogie)
			var rear := point_at(route, along - dir * bogie)
			var middle := (front + rear) * 0.5
			var forward := front - rear
			if rail > 0.0:
				holder.global_position = Vector3(middle.x, middle.y + rail - float(holder.get_meta("floor", 0.0)), middle.z)
				if forward.length() > 0.01:
					holder.global_basis = Basis.looking_at(forward.normalized(), Vector3.UP)
			else:
				holder.global_position = Vector3(middle.x, WorldMap.height(middle.x, middle.z), middle.z)
				if Vector2(forward.x, forward.z).length() > 0.01:
					holder.global_basis = Basis(Vector3.UP, atan2(-forward.x, -forward.z))
			var visual := holder.get_child(0) as UnitVisual
			if visual:
				visual.set_locomotion_speed(speed)
		if Net.simulates():
			_award(index, route)


func _award(index: int, route: Dictionary) -> void:
	var passed: Dictionary = route["passed"]
	for socket_index in sockets.size():
		var socket: Dictionary = sockets[socket_index]
		if int(socket["route"]) != index or passed.has(socket_index):
			continue
		var post: Building = socket["post"] as Building if is_instance_valid(socket["post"]) else null
		if post == null or not post.is_complete() or post.dying:
			continue
		if absf(float(route["s"]) - float(socket["along"])) > PASS_RANGE:
			continue
		passed[socket_index] = true
		var mode := str(post.get_meta("trade_mode", "XP"))
		var amounts: Array = AWARD.get(mode, AWARD["XP"])
		var amount := float(amounts[clampi(int(route["level"]), 0, amounts.size() - 1)])
		if mode == "XP":
			HomeCity.add_xp(post.player, amount)
		else:
			Economy.add(post.player, mode, amount)



func point_at(route: Dictionary, along: float) -> Vector3:
	var points: PackedVector3Array = route["points"]
	var cumulative: PackedFloat32Array = route["cumulative"]
	var clamped := clampf(along, 0.0, cumulative[cumulative.size() - 1])
	var index := clampi(cumulative.bsearch(clamped), 1, cumulative.size() - 1)
	var span := maxf(cumulative[index] - cumulative[index - 1], 0.001)
	return points[index - 1].lerp(points[index], clampf((clamped - cumulative[index - 1]) / span, 0.0, 1.0))


func _project(route: Dictionary, at: Vector3) -> Vector2:
	var points: PackedVector3Array = route["points"]
	var cumulative: PackedFloat32Array = route["cumulative"]
	var best := Vector2(0.0, INF)
	var flat := Vector2(at.x, at.z)
	for index in range(points.size() - 1):
		var a := Vector2(points[index].x, points[index].z)
		var b := Vector2(points[index + 1].x, points[index + 1].z)
		var segment := b - a
		var t := clampf((flat - a).dot(segment) / maxf(segment.length_squared(), 0.0001), 0.0, 1.0)
		var distance := flat.distance_to(a + segment * t)
		if distance < best.y:
			best = Vector2(cumulative[index] + segment.length() * t, distance)
	return best


func nearest_socket(point: Vector3, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := reach
	for socket: Dictionary in sockets:
		if is_instance_valid(socket["post"]):
			continue
		var distance := Vector2(socket["at"].x - point.x, socket["at"].z - point.z).length()
		if distance <= best_distance:
			best = socket
			best_distance = distance
	return best


static func socket_problem(point: Vector3) -> String:
	if current == null or current.nearest_socket(point, SOCKET_CLAIM).is_empty():
		return "must be built on a trade route or native village socket"
	return ""


func claim(building: Building) -> void:
	var socket := nearest_socket(building.global_position, SOCKET_CLAIM)
	if socket.is_empty():
		return
	socket["post"] = building
	building.set_meta("socket_subciv", socket["subciv"])
	building.set_meta("socket_route", socket["route"])
	building.set_meta("trade_mode", "XP")
	building.completed.connect(func(_built: Building) -> void: _post_ready(building), CONNECT_ONE_SHOT)
	if building.is_complete():
		_post_ready(building)


func _post_ready(building: Building) -> void:
	var subciv := str(building.get_meta("socket_subciv", ""))
	var alliance := Techs.alliance_tech(subciv)
	if alliance != "" and Net.simulates():
		Techs.activate(building.player, alliance)
		Net.world_event("tech", [building.player, alliance])


func socket_of(building: Building) -> Dictionary:
	for socket: Dictionary in sockets:
		if socket["post"] == building:
			return socket
	return {}


func upgrade_at(building: Building, level: int) -> void:
	var socket := socket_of(building)
	var index := int(socket.get("route", -1))
	if index < 0 or index >= routes.size():
		for route_index in routes.size():
			_set_level(route_index, level)
		return
	_set_level(index, level)


func _set_level(index: int, level: int) -> void:
	var route: Dictionary = routes[index]
	if level <= int(route["level"]):
		return
	route["level"] = level
	_build_mesh(route)
	_build_travelers(route)


func levels() -> Array:
	return routes.map(func(route: Dictionary) -> int: return int(route["level"]))


func apply_levels(values: Array) -> void:
	for index in mini(values.size(), routes.size()):
		_set_level(index, int(values[index]))
