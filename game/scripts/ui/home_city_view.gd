class_name HomeCityView
extends Control

signal closed

const ORBIT_SPEED := 0.006
const PAN_SPEED := 0.0025
const KEY_PAN := 0.6
const ZOOM_FACTOR := 1.12
const MIN_DISTANCE := 5.0
const MAX_DISTANCE := 140.0
const MIN_PITCH := 0.1
const MAX_PITCH := 1.45
const SUN_ENERGY := 0.5
const AMBIENT_ENERGY := 0.8
const CAM_AXES := Vector3(1, 1, -1)
const FALLBACK_FOV := 40.0
const PATH_BONE := "pathnode"
const HARBOUR_WATER := Color(0.06, 0.13, 0.2, 0.96)
const WALK_SHARE := 0.6
const RUN_SHARE := 2.0
const NEAR_WAYPOINTS := 3
const NAV_SETTLE_FRAMES := 2
const NAV_SYNC_FRAMES := 120
const ORIGIN_SLACK := 0.05
const WAYPOINT_REACH := 3.0
const ROUTE_TRIES := 4
const PAUSE_CHANCE := 0.35
const PAUSE_MIN := 1.5
const PAUSE_MAX := 6.0
const STEP_ARRIVE := 0.08
const ARRIVE := 0.3
const WALK_TURN := 6.0
const FLY_SECONDS := 0.7
const ESTATES := ["Mansion", "Estate"]
const PANEL_WIDTH := 430.0
const ROW_ICON := 44.0
const HELP := "Right-drag turns, middle-drag or W A S D moves, the wheel zooms. Click a building to see its cards."
const ROAM_HELP := "W A S D walks, Shift runs, right-drag turns the camera, the wheel zooms. Press Walk again or Esc to stop."
const ROAM_LABEL := "Walk"
const ROAM_STOP := "Stop walking"
const ROAM_FALLBACK_SPEED := 4.5
const ROAM_MIN := 1.5
const ROAM_MAX := 25.0
const ROAM_DISTANCE := 5.0
const ROAM_PITCH := 0.3
const ROAM_EYE := 1.4
const ROAM_STEP := 0.6
const ROAM_FALL := 30.0
const ROAM_CHEST := 1.0
const ROAM_RADIUS := 0.35
const ROAM_TURN := 10.0
const ROAM_SKY := 200.0
const CAMERA_MARGIN := 0.3
const ROAM_SETTLE_FRAMES := 2
const CAMERA_NEAR := 1.6
const ROAM_SOLID := 1
const ROAM_SEE_THROUGH := 2
const CAMERA_FLAT_PITCH := 0.05

var _civ := ""
var _scene: Dictionary = {}
var _viewport: SubViewport = null
var _container: SubViewportContainer = null
var _world: Node3D = null
var _camera: Camera3D = null
var _sun: DirectionalLight3D = null
var _environment: Environment = null
var _city: ObjectVisual = null
var _buildings: Array[Dictionary] = []
var _props: Array[Node3D] = []
var _focus := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.6
var _distance := 40.0
var _turning := false
var _panning := false
var _hover: Label = null
var _title: Label = null
var _status: Label = null
var _panel: Control = null
var _fly: Tween = null
var _walkers: Array[Dictionary] = []
var _waypoints: Array[Vector3] = []
var _navigable := false
var _roam_button: Button = null
var _explorer: UnitVisual = null
var _roam_walk := ROAM_FALLBACK_SPEED
var _roam_run := ROAM_FALLBACK_SPEED
var _collision_built := false
var _saved_view: Array = []
var _background: ObjectVisual = null
var _roam_starting := false


func _ready() -> void:
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_container = SubViewportContainer.new()
	_container.stretch = true
	_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_container.add_child(_viewport)
	_build_overlay()
	_load_city()


func _build_overlay() -> void:
	_title = UiArt.title_label("", 28)
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title.offset_top = 12
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_title)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	buttons.offset_left = 18
	buttons.offset_top = -56
	buttons.offset_bottom = -18
	add_child(buttons)
	for entry: Array in [["Cards and Decks", func() -> void: _open_deck("")], ["Customize", _show_customize], ["Explorer", _show_explorer], [ROAM_LABEL, toggle_roam], ["Close", close]]:
		var button := Button.new()
		button.text = str(entry[0])
		button.custom_minimum_size = Vector2(170, 36)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(entry[1])
		buttons.add_child(button)
		if entry[0] == ROAM_LABEL:
			_roam_button = button
	_status = Label.new()
	_status.text = HELP
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_status.offset_top = 52
	_status.offset_bottom = 74
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_color", UiArt.PARCHMENT)
	add_child(_status)
	_hover = Label.new()
	_hover.visible = false
	_hover.add_theme_font_size_override("font_size", 15)
	_hover.add_theme_color_override("font_color", UiArt.GOLD)
	var hover_box := StyleBoxFlat.new()
	hover_box.bg_color = Color(0.05, 0.04, 0.03, 0.85)
	hover_box.border_color = UiArt.PANEL_EDGE
	hover_box.set_border_width_all(1)
	hover_box.set_content_margin_all(6)
	_hover.add_theme_stylebox_override("normal", hover_box)
	_hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hover)


func _load_city() -> void:
	_civ = str(HomeCity.career.get("nation", "British")).to_lower()
	_scene = HomeCity.scene_of(_civ)
	if _world:
		_world.queue_free()
	_buildings.clear()
	_props.clear()
	_walkers.clear()
	_waypoints.clear()
	_navigable = false
	_explorer = null
	_background = null
	_collision_built = false
	_world = Node3D.new()
	_viewport.add_child(_world)
	_title.text = "%s  -  Home City Level %d" % [HomeCity.city_name(_civ), HomeCity.level_of(_civ)]
	_camera = Camera3D.new()
	_camera.far = 3000.0
	_world.add_child(_camera)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_world.add_child(_sun)
	var holder := WorldEnvironment.new()
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	holder.environment = _environment
	_world.add_child(holder)
	if _scene.is_empty():
		_status.text = "Run the importer once more to bring in the 3D Home City."
		return
	_city = _visual(str(_scene.get("city", "")))
	var water := _visual(str(_scene.get("water", "")))
	if water:
		var surface := Field.water_material(false)
		surface.set_shader_parameter("deep_color", HARBOUR_WATER)
		for mesh: MeshInstance3D in water.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = surface
	_background = _visual(str(_scene.get("background", "")))
	for building: Dictionary in _scene.get("buildings", []):
		var unit := str(building.get("unit", ""))
		if unit == "" or AssetCache.unit(unit).is_empty():
			continue
		var at: Variant = _bone_transform(_city, str(building.get("bone", "")))
		if at == null:
			continue
		var node := _visual(unit)
		if node:
			node.global_transform = _attached(at)
			_buildings.append({"entry": building, "node": node})
	_apply_props()
	_spawn_walkers()
	_start_camera(_scene.get("camera", {}))


func _spawn_walkers() -> void:
	if _city == null or _city.model == null or not HomeCity.is_ready():
		return
	_collect_waypoints()
	if _waypoints.size() < 2:
		return
	if _build_paths():
		var map := _world.get_world_3d().navigation_map
		for frame in NAV_SYNC_FRAMES:
			await get_tree().physics_frame
			if _world == null or not is_inside_tree():
				return
			if NavigationServer3D.map_get_iteration_id(map) > 0 and frame >= NAV_SETTLE_FRAMES and _paths_ready(map):
				break
		_navigable = NavigationServer3D.map_get_iteration_id(map) > 0 and _paths_ready(map)
		if _navigable:
			var reachable: Array[Vector3] = []
			for point in _waypoints:
				var snapped := NavigationServer3D.map_get_closest_point(map, point)
				if snapped.distance_to(point) <= WAYPOINT_REACH and point.length() > ORIGIN_SLACK:
					reachable.append(snapped)
			if reachable.size() >= 2:
				_waypoints = reachable
	var culture := AssetCache.culture_of(_civ)
	var groups: Dictionary = HomeCity.data.get("walker_groups", {})
	var random := RandomNumberGenerator.new()
	random.seed = hash(_civ)
	for walker: Dictionary in HomeCity.data.get("walkers", []):
		if not (groups.get(str(walker.get("group", "")), []) as Array).has(culture) or AssetCache.unit(str(walker.get("unit", ""))).is_empty():
			continue
		for count in random.randi_range(int(walker.get("min", 1)), int(walker.get("max", 1))):
			var visual := UnitVisual.new()
			_world.add_child(visual)
			if not visual.build(str(walker["unit"]), {}, 0):
				visual.queue_free()
				continue
			var speed := float(walker.get("speed", 2.0)) * GameConfig.AOE3_UNIT_SCALE * WALK_SHARE
			visual.finish(speed, speed * RUN_SHARE)
			var start := random.randi() % _waypoints.size()
			visual.global_position = _on_paths(_waypoints[start])
			var entry := {"node": visual, "at": start, "speed": speed, "random": random, "path": PackedVector3Array(), "index": 0, "wait": random.randf_range(0.0, PAUSE_MAX)}
			_walkers.append(entry)


func _collect_waypoints() -> void:
	var skeletons := _city.model.find_children("*", "Skeleton3D", true, false)
	var named: Array = _scene.get("waypoints", [])
	for entry: Variant in named:
		if not entry is Dictionary:
			continue
		for node: Node in skeletons:
			var skeleton := node as Skeleton3D
			var bone := UnitVisual.find_bone(skeleton, str((entry as Dictionary).get("bone", "")))
			if bone < 0:
				continue
			var spot := (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin
			if spot.distance_to(_city.model.global_position) > ORIGIN_SLACK and spot.length() > ORIGIN_SLACK:
				_waypoints.append(spot)
				break
	if not _waypoints.is_empty():
		return
	for node: Node in skeletons:
		var skeleton := node as Skeleton3D
		for index in skeleton.get_bone_count():
			if skeleton.get_bone_name(index).to_lower().contains(PATH_BONE):
				_waypoints.append((skeleton.global_transform * skeleton.get_bone_global_pose(index)).origin)


func _build_paths() -> bool:
	var relative := _prop_model(str(_scene.get("pathdata", "")))
	if relative == "":
		return false
	var area := AssetCache.instantiate(relative)
	if area == null:
		return false
	_city.model.add_child(area)
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for mesh_instance: MeshInstance3D in area.find_children("*", "MeshInstance3D", true, false):
		var posed: Mesh = mesh_instance.mesh
		if posed == null:
			continue
		if mesh_instance.skin and mesh_instance.get_node_or_null(mesh_instance.skeleton) is Skeleton3D:
			posed = mesh_instance.bake_mesh_from_current_skeleton_pose()
		var frame := mesh_instance.global_transform
		for surface in posed.get_surface_count():
			var faces := _surface_faces(posed, surface)
			for corner in range(0, faces.size() - 2, 3):
				var a := frame * faces[corner]
				var b := frame * faces[corner + 1]
				var c := frame * faces[corner + 2]
				var up := (b - a).cross(c - a).y
				for point: Vector3 in ([a, c, b] if up > 0.0 else [a, b, c]):
					indices.append(vertices.size())
					vertices.append(point)
	area.queue_free()
	if indices.is_empty():
		return false
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var walkable := ArrayMesh.new()
	walkable.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var map := _world.get_world_3d().navigation_map
	var navigation := NavigationMesh.new()
	navigation.cell_size = NavigationServer3D.map_get_cell_size(map)
	navigation.cell_height = NavigationServer3D.map_get_cell_height(map)
	navigation.create_from_mesh(walkable)
	var region := NavigationRegion3D.new()
	region.name = "Paths"
	region.navigation_mesh = navigation
	_world.add_child(region)
	return true


func _prop_model(art_path: String) -> String:
	if art_path == "":
		return ""
	var props: Dictionary = AssetCache.manifest.get("props", {})
	for key: String in props:
		if key.to_lower().replace("\\", "/") == art_path.to_lower():
			return str(props[key])
	return ""


func _paths_ready(map: RID) -> bool:
	var hits := 0
	for point in _waypoints:
		var snapped := NavigationServer3D.map_get_closest_point(map, point)
		if snapped != Vector3.ZERO and snapped.distance_to(point) <= WAYPOINT_REACH:
			hits += 1
	return hits >= 2


func _on_paths(point: Vector3) -> Vector3:
	if not _navigable:
		return point
	var snapped := NavigationServer3D.map_get_closest_point(_world.get_world_3d().navigation_map, point)
	return snapped if snapped != Vector3.ZERO else point


func _route(walker: Dictionary) -> void:
	var random: RandomNumberGenerator = walker["random"]
	var node: UnitVisual = walker["node"]
	if random.randf() < PAUSE_CHANCE:
		walker["wait"] = random.randf_range(PAUSE_MIN, PAUSE_MAX)
	for attempt in ROUTE_TRIES:
		var target := random.randi() % _waypoints.size() if _navigable else _next_waypoint(int(walker["at"]), random)
		if target == int(walker["at"]):
			continue
		var path := PackedVector3Array()
		if _navigable:
			path = NavigationServer3D.map_get_path(_world.get_world_3d().navigation_map, node.global_position, _waypoints[target], true)
		else:
			path = PackedVector3Array([_waypoints[target]])
		if path.size() >= 1:
			walker["at"] = target
			walker["path"] = path
			walker["index"] = 0
			return
	walker["path"] = PackedVector3Array()
	walker["index"] = 0


func _next_waypoint(from: int, random: RandomNumberGenerator) -> int:
	var nearest: Array = []
	for index in _waypoints.size():
		if index != from:
			nearest.append([_waypoints[index].distance_to(_waypoints[from]), index])
	nearest.sort()
	return int(nearest[random.randi() % mini(NEAR_WAYPOINTS, nearest.size())][1])


func _walk(delta: float) -> void:
	for walker: Dictionary in _walkers:
		var node: UnitVisual = walker["node"]
		if not is_instance_valid(node):
			continue
		var speed := float(walker["speed"])
		if float(walker["wait"]) > 0.0:
			walker["wait"] = float(walker["wait"]) - delta
			node.set_locomotion_speed(0.0)
			continue
		var path: PackedVector3Array = walker["path"]
		var index := int(walker["index"])
		if index >= path.size():
			_route(walker)
			node.set_locomotion_speed(0.0)
			continue
		var goal := path[index]
		var offset := goal - node.global_position
		var flat := Vector3(offset.x, 0.0, offset.z)
		if flat.length() <= speed * delta + STEP_ARRIVE:
			node.global_position = goal
			walker["index"] = index + 1
			continue
		node.global_position += offset * (speed * delta / flat.length())
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-WALK_TURN * delta))
		node.set_locomotion_speed(speed)


func _visual(unit: String) -> ObjectVisual:
	if unit == "" or AssetCache.unit(unit).is_empty():
		return null
	var node := ObjectVisual.new()
	node.animate = true
	_world.add_child(node)
	node.build(unit, 0)
	return node


static func _attached(at: Transform3D) -> Transform3D:
	return at * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)


func _bone_transform(owner: ObjectVisual, bone_name: String) -> Variant:
	if owner == null or owner.model == null or bone_name == "":
		return null
	for skeleton: Skeleton3D in owner.model.find_children("*", "Skeleton3D", true, false):
		for index in skeleton.get_bone_count():
			if skeleton.get_bone_name(index).to_lower() == bone_name.to_lower():
				var full := skeleton.global_transform * skeleton.get_bone_global_pose(index)
				return Transform3D(full.basis.orthonormalized(), full.origin)
	for node: Node in owner.model.find_children("*", "Node3D", true, false):
		if node.name.to_lower() == bone_name.to_lower():
			var spot := node as Node3D
			return Transform3D(spot.global_basis.orthonormalized(), spot.global_position)
	return null


func _lightset() -> Dictionary:
	var values: Dictionary = _scene.get("lightset", {})
	var active := HomeCity.props_active(_civ)
	for prop: Dictionary in HomeCity.props_of(_civ):
		if str(prop.get("type", "")) == "LightSet" and active.has(str(prop["name"])) and prop.get("lightset_values") is Dictionary:
			values = prop["lightset_values"]
	return values


static func _color(text: String, fallback: Color) -> Color:
	var parts := text.split(" ", false)
	if parts.size() < 3:
		return fallback
	return Color8(parts[0].to_int(), parts[1].to_int(), parts[2].to_int())


func _apply_light() -> void:
	var values := _lightset()
	_sun.light_color = _color(str(values.get("suncolor", "")), Color(1.0, 0.95, 0.85))
	_sun.light_energy = float(values.get("sunintensity", 2.0)) * SUN_ENERGY
	_sun.rotation_degrees = Vector3(clampf(float(values.get("suninclination", -45.0)), -89.0, -5.0), float(values.get("sunrotation", 30.0)), 0.0)
	var ambient := _color(str(values.get("ambient", "")), Color(0.45, 0.45, 0.5))
	_environment.ambient_light_color = ambient
	_environment.ambient_light_energy = AMBIENT_ENERGY
	_environment.background_color = _color(str(values.get("fogcolor", "")), Color(0.55, 0.62, 0.72))


func _apply_props() -> void:
	for node in _props:
		if is_instance_valid(node):
			node.queue_free()
	_props.clear()
	var active := HomeCity.props_active(_civ)
	var by_name := {}
	for prop: Dictionary in HomeCity.props_of(_civ):
		by_name[str(prop.get("name", ""))] = prop
	var taken := {}
	var shown: Array[Dictionary] = []
	for index in range(active.size() - 1, -1, -1):
		var entry: Variant = by_name.get(str(active[index]))
		if not entry is Dictionary:
			continue
		var slot := HomeCity.prop_slot(entry)
		if taken.has(slot):
			continue
		taken[slot] = true
		shown.append(entry)
	for prop: Dictionary in shown:
		if str(prop.get("unit", "")) == "":
			continue
		var owner := _city
		for building: Dictionary in _buildings:
			if str(building["entry"].get("name", "")) == str(prop.get("building", "")):
				owner = building["node"]
		var at: Variant = _bone_transform(owner, str(prop.get("bone", "")))
		if at == null:
			at = _bone_transform(_city, str(prop.get("bone", "")))
		if at == null:
			continue
		var node := _visual(str(prop["unit"]))
		if node:
			node.global_transform = _attached(at)
			_props.append(node)
	_apply_light()


func _cam_vector(values: Variant) -> Vector3:
	if not values is Array or (values as Array).size() < 3:
		return Vector3.ZERO
	return Vector3(float(values[0]), float(values[1]), float(values[2])) * CAM_AXES


func _start_camera(cam: Dictionary) -> void:
	var origin := _cam_vector(cam.get("at")) * GameConfig.AOE3_UNIT_SCALE
	var forward := _cam_vector(cam.get("forward")).normalized()
	if forward.length() < 0.5:
		forward = Vector3(0, -0.6, -1).normalized()
		origin = Vector3(0, 30, 40)
	_camera.fov = rad_to_deg(float(cam.get("fov", deg_to_rad(FALLBACK_FOV))))
	var drop := -forward.y
	var reach := origin.y / drop if drop > 0.05 else 40.0
	_distance = clampf(reach, MIN_DISTANCE, MAX_DISTANCE)
	_focus = origin + forward * _distance
	_pitch = clampf(asin(clampf(drop, -1.0, 1.0)), MIN_PITCH, MAX_PITCH)
	_yaw = atan2(-forward.x, -forward.z)
	_place_camera()


func _place_camera() -> void:
	var offset := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _distance
	_camera.global_position = _focus + offset
	_camera.look_at(_focus, Vector3.UP)


func _fly_to(cam: Dictionary, then: Callable) -> void:
	if cam.is_empty():
		then.call()
		return
	var start := [_focus, _yaw, _pitch, _distance]
	_start_camera(cam)
	var goal := [_focus, _yaw, _pitch, _distance]
	_focus = start[0]
	_yaw = start[1]
	_pitch = start[2]
	_distance = start[3]
	if _fly:
		_fly.kill()
	_fly = create_tween()
	_fly.tween_method(func(weight: float) -> void:
		_focus = (start[0] as Vector3).lerp(goal[0], weight)
		_yaw = lerp_angle(float(start[1]), float(goal[1]), weight)
		_pitch = lerpf(float(start[2]), float(goal[2]), weight)
		_distance = lerpf(float(start[3]), float(goal[3]), weight)
		_place_camera(), 0.0, 1.0, FLY_SECONDS).set_trans(Tween.TRANS_SINE)
	_fly.finished.connect(then)


static func _bounds(node: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.global_transform * mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result


func _picked(point: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_area := INF
	for building: Dictionary in _buildings:
		var node: Node3D = building["node"]
		var box := _bounds(node)
		if box.size == Vector3.ZERO:
			continue
		var rect := Rect2()
		var started := false
		var behind := false
		for corner in 8:
			var spot := box.get_endpoint(corner)
			if _camera.is_position_behind(spot):
				behind = true
				break
			var screen := _camera.unproject_position(spot)
			rect = Rect2(screen, Vector2.ZERO) if not started else rect.expand(screen)
			started = true
		if behind or not rect.has_point(point):
			continue
		if rect.get_area() < best_area:
			best_area = rect.get_area()
			best = building
	return best


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button:
		match button.button_index:
			MOUSE_BUTTON_RIGHT:
				_turning = button.pressed
			MOUSE_BUTTON_MIDDLE:
				_panning = button.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if button.pressed:
					_distance = clampf(_distance / ZOOM_FACTOR, _zoom_min(), _zoom_max())
					_place_camera()
			MOUSE_BUTTON_WHEEL_DOWN:
				if button.pressed:
					_distance = clampf(_distance * ZOOM_FACTOR, _zoom_min(), _zoom_max())
					_place_camera()
			MOUSE_BUTTON_LEFT:
				if button.pressed:
					_click(button.position)
		return
	var motion := event as InputEventMouseMotion
	if motion:
		if _turning:
			_yaw -= motion.relative.x * ORBIT_SPEED
			_pitch = clampf(_pitch + motion.relative.y * ORBIT_SPEED, MIN_PITCH, MAX_PITCH)
			_place_camera()
		elif _panning and not is_roaming():
			_pan(Vector2(-motion.relative.x, -motion.relative.y) * PAN_SPEED * _distance)
		_update_hover(motion.position)


func _pan(amount: Vector2) -> void:
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	var ahead := Vector3(-sin(_yaw), 0, -cos(_yaw))
	_focus += right * amount.x - ahead * amount.y
	_place_camera()


func _process(delta: float) -> void:
	_walk(delta)
	if _panel or _camera == null:
		return
	if is_roaming():
		_roam(delta)
		return
	var move := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		move.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		move.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		move.y += 1.0
	if move != Vector2.ZERO:
		_pan(move * KEY_PAN * _distance * delta)


func _update_hover(point: Vector2) -> void:
	var building := _picked(point)
	_hover.visible = not building.is_empty()
	if building.is_empty():
		return
	var entry: Dictionary = building["entry"]
	_hover.text = "%s\n%s" % [str(entry.get("title", "")), str(entry.get("rollover", ""))]
	_hover.position = point + Vector2(18, 18)


func _click(point: Vector2) -> void:
	var building := _picked(point)
	if building.is_empty():
		return
	var entry: Dictionary = building["entry"]
	var building_name := str(entry.get("name", ""))
	_fly_to(entry.get("camera", {}), func() -> void:
		if ESTATES.has(building_name):
			_show_explorer()
		else:
			_open_deck(building_name))


func _open_deck(building_name: String) -> void:
	var nation := str(HomeCity.career.get("nation", ""))
	var empire := EditEmpire.new()
	empire.start_building = building_name
	add_child(empire)
	empire.closed.connect(func() -> void:
		if str(HomeCity.career.get("nation", "")) != nation:
			_load_city()
		else:
			_title.text = "%s  -  Home City Level %d" % [HomeCity.city_name(_civ), HomeCity.level_of(_civ)])


func _close_panel() -> void:
	if _panel and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null


func _side_panel(heading: String) -> VBoxContainer:
	_close_panel()
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -PANEL_WIDTH - 16
	panel.offset_right = -16
	panel.offset_top = 64
	panel.offset_bottom = -72
	add_child(panel)
	_panel = panel
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var title := UiArt.title_label(heading, 22)
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	scroll.add_child(rows)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(_close_panel)
	column.add_child(close_button)
	return rows


func _row(rows: VBoxContainer, icon: Texture2D, heading: String, detail: String, action_text: String, enabled: bool, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	rows.add_child(row)
	var picture := TextureRect.new()
	picture.texture = icon
	picture.custom_minimum_size = Vector2(ROW_ICON, ROW_ICON)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.custom_minimum_size = Vector2(PANEL_WIDTH - ROW_ICON - 150.0, 0)
	row.add_child(words)
	var name_label := Label.new()
	name_label.text = heading
	name_label.add_theme_color_override("font_color", UiArt.GOLD)
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.clip_text = true
	name_label.custom_minimum_size = Vector2(PANEL_WIDTH - ROW_ICON - 150.0, 0)
	words.add_child(name_label)
	var detail_label := Label.new()
	detail_label.text = detail
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.custom_minimum_size = Vector2(PANEL_WIDTH - ROW_ICON - 150.0, 0)
	detail_label.add_theme_font_size_override("font_size", 12)
	words.add_child(detail_label)
	var button := Button.new()
	button.text = action_text
	button.disabled = not enabled
	button.custom_minimum_size = Vector2(96, 30)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	row.add_child(button)


func _show_customize() -> void:
	var rows := _side_panel("Customize  -  %d left" % HomeCity.customizations_left(_civ))
	var active := HomeCity.props_active(_civ)
	for prop: Dictionary in HomeCity.props_of(_civ):
		var owned := HomeCity.props_owned(_civ).has(str(prop["name"]))
		var problem := HomeCity.prop_problem(_civ, prop)
		var shown := active.has(str(prop["name"]))
		var detail := str(prop.get("description", ""))
		if int(prop.get("level", 0)) > 0:
			detail += "  (level %d)" % int(prop.get("level", 0))
		if problem != "":
			detail += "\n" + problem
		var chosen := prop
		var text := ("Hide" if shown else "Show") if owned else "Add"
		_row(rows, UiArt.texture(str(prop.get("icon", ""))), str(prop.get("title", "")), detail, text, owned or problem == "", func() -> void:
			if HomeCity.props_owned(_civ).has(str(chosen["name"])):
				HomeCity.set_prop_active(_civ, chosen, not HomeCity.props_active(_civ).has(str(chosen["name"])))
			else:
				HomeCity.add_prop(_civ, chosen)
			_apply_props()
			_show_customize())


func _show_explorer() -> void:
	var rows := _side_panel("Explorer  -  %d points left" % HomeCity.new_cards(_civ))
	for tech: String in HomeCity.explorer_upgrades():
		var learned := HomeCity.explorer_owned(_civ).has(tech)
		var problem := HomeCity.explorer_problem(_civ, tech)
		var detail := Techs.rollover(tech)
		if not learned and problem != "":
			detail += "\n" + problem
		var chosen := tech
		_row(rows, Techs.icon(tech), Techs.display(tech), detail, "Learned" if learned else "Learn", not learned and problem == "", func() -> void:
			HomeCity.learn_explorer(_civ, chosen)
			_show_explorer())


func is_roaming() -> bool:
	return _explorer != null and is_instance_valid(_explorer)


func toggle_roam() -> void:
	if is_roaming():
		_stop_roam()
	else:
		_start_roam()


func _zoom_min() -> float:
	return ROAM_MIN if is_roaming() else MIN_DISTANCE


func _zoom_max() -> float:
	return ROAM_MAX if is_roaming() else MAX_DISTANCE


func explorer_unit() -> String:
	for unit_name: Variant in Techs.civ_rules_of(_civ).get("starting_units", []):
		if Techs.types_of(str(unit_name)).has("hero") and not AssetCache.unit(str(unit_name)).is_empty():
			return str(unit_name)
	return "Explorer"


func _start_roam() -> void:
	if _world == null or _city == null or _roam_starting:
		return
	_roam_starting = true
	_close_panel()
	if _build_collision():
		for frame in ROAM_SETTLE_FRAMES:
			await get_tree().physics_frame
	_roam_starting = false
	if _world == null or not is_inside_tree():
		return
	var unit_name := explorer_unit()
	var visual := UnitVisual.new()
	_world.add_child(visual)
	if not visual.build(unit_name, {"Civ": _civ}, GameConfig.LOCAL_PLAYER):
		visual.queue_free()
		return
	var proto: Dictionary = AssetCache.unit(unit_name).get("proto", {})
	_roam_walk = float(proto.get("maxvelocity", ROAM_FALLBACK_SPEED)) * GameConfig.AOE3_UNIT_SCALE
	_roam_run = maxf(float(proto.get("maxrunvelocity", proto.get("maxvelocity", ROAM_FALLBACK_SPEED))), float(proto.get("maxvelocity", ROAM_FALLBACK_SPEED))) * GameConfig.AOE3_UNIT_SCALE
	_roam_run = maxf(_roam_run, _roam_walk * RUN_SHARE)
	visual.finish(_roam_walk, _roam_run)
	visual.set_ring_hidden(true)
	visual.global_position = _roam_start()
	visual.rotation.y = _yaw
	_explorer = visual
	_saved_view = [_focus, _yaw, _pitch, _distance]
	_pitch = ROAM_PITCH
	_distance = ROAM_DISTANCE
	_follow_camera()
	_hover.visible = false
	_status.text = ROAM_HELP
	if _roam_button:
		_roam_button.text = ROAM_STOP


func _stop_roam() -> void:
	if is_roaming():
		_explorer.queue_free()
	_explorer = null
	if _saved_view.size() == 4:
		_focus = _saved_view[0]
		_yaw = _saved_view[1]
		_pitch = _saved_view[2]
		_distance = _saved_view[3]
		_place_camera()
	_status.text = HELP
	if _roam_button:
		_roam_button.text = ROAM_LABEL


func _roam_start() -> Vector3:
	var candidates: Array = []
	for point in _waypoints:
		candidates.append([point.distance_to(_focus), point])
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for entry: Array in candidates:
		var point: Vector3 = entry[1]
		var ground: Variant = _ground_at(point + Vector3.UP * ROAM_STEP, ROAM_STEP * 2.0)
		if ground != null:
			return Vector3(point.x, float(ground), point.z)
	var sky: Variant = _ground_at(Vector3(_focus.x, ROAM_SKY, _focus.z), ROAM_SKY * 2.0)
	return Vector3(_focus.x, float(sky) if sky != null else _focus.y, _focus.z)


func _build_collision() -> bool:
	if _collision_built:
		return false
	_collision_built = true
	var sources: Array[Node3D] = [_city, _background]
	for building: Dictionary in _buildings:
		sources.append(building["node"])
	sources.append_array(_props)
	for source: Node3D in sources:
		if source == null or not is_instance_valid(source):
			continue
		for mesh_instance: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
			if mesh_instance.mesh == null:
				continue
			var posed: Mesh = mesh_instance.mesh
			if mesh_instance.skin and mesh_instance.get_node_or_null(mesh_instance.skeleton) is Skeleton3D:
				posed = mesh_instance.bake_mesh_from_current_skeleton_pose()
			if posed == null:
				continue
			var solid := PackedVector3Array()
			var see_through := PackedVector3Array()
			for surface in posed.get_surface_count():
				if surface >= mesh_instance.mesh.get_surface_count():
					continue
				if _solid(mesh_instance.mesh.surface_get_material(surface)):
					solid.append_array(_surface_faces(posed, surface))
				else:
					see_through.append_array(_surface_faces(posed, surface))
			var label := "%s/%s" % [str((source as ObjectVisual).manifest.get("unit", "")) if source is ObjectVisual else source.name, mesh_instance.name]
			_add_collision(solid, ROAM_SOLID, label, mesh_instance.global_transform)
			_add_collision(see_through, ROAM_SEE_THROUGH, label, mesh_instance.global_transform)
	return true


func _add_collision(faces: PackedVector3Array, layer: int, label: String, at: Transform3D) -> void:
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("source", label)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	_world.add_child(body)
	body.global_transform = at


static func _solid(material: Material) -> bool:
	var base := material as BaseMaterial3D
	if base == null:
		return true
	if base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	var extras: Variant = base.get_meta("extras", {})
	return not (extras is Dictionary and (bool(extras.get("aoe3_alphatest", false)) or AssetCache.alpha_tested(str(extras.get("aoe3_texture", "")))))


static func _surface_faces(mesh: Mesh, surface: int) -> PackedVector3Array:
	var arrays := mesh.surface_get_arrays(surface)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if arrays[Mesh.ARRAY_INDEX] == null:
		return vertices
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	faces.resize(indices.size())
	for index in indices.size():
		faces[index] = vertices[indices[index]]
	return faces


func _ray(from: Vector3, to: Vector3, mask := ROAM_SOLID) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	return _world.get_world_3d().direct_space_state.intersect_ray(query)


func _ground_at(point: Vector3, depth: float) -> Variant:
	var hit := _ray(point, point + Vector3.DOWN * depth, ROAM_SOLID | ROAM_SEE_THROUGH)
	return float((hit["position"] as Vector3).y) if not hit.is_empty() else null


func _roam(delta: float) -> void:
	var input := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input.y += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input.y -= 1.0
	var speed := 0.0
	if input != Vector2.ZERO:
		var right := Vector3(cos(_yaw), 0, -sin(_yaw))
		var ahead := Vector3(-sin(_yaw), 0, -cos(_yaw))
		var direction := (right * input.x + ahead * input.y).normalized()
		speed = _roam_run if Input.is_physical_key_pressed(KEY_SHIFT) else _roam_walk
		if _step_explorer(direction, speed * delta):
			_explorer.rotation.y = lerp_angle(_explorer.rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-ROAM_TURN * delta))
		else:
			speed = 0.0
	_explorer.set_locomotion_speed(speed)
	_follow_camera()


func _step_explorer(direction: Vector3, distance: float) -> bool:
	var at := _explorer.global_position
	var chest := at + Vector3.UP * ROAM_CHEST
	var wall := _ray(chest, chest + direction * (distance + ROAM_RADIUS))
	if not wall.is_empty():
		var normal := wall["normal"] as Vector3
		normal.y = 0.0
		if normal.length() < 0.01:
			return false
		normal = normal.normalized()
		direction = direction - normal * direction.dot(normal)
		if direction.length() < 0.05:
			return false
		direction = direction.normalized()
		if not _ray(chest, chest + direction * (distance + ROAM_RADIUS)).is_empty():
			return false
	var next := at + direction * distance
	var ground: Variant = _ground_at(Vector3(next.x, at.y + ROAM_STEP, next.z), ROAM_STEP + ROAM_FALL)
	if ground == null:
		return false
	_explorer.global_position = Vector3(next.x, float(ground), next.z)
	return true


func _follow_camera() -> void:
	_focus = _explorer.global_position + Vector3.UP * ROAM_EYE
	var best := _focus
	var best_reach := -1.0
	for pitch: float in [_pitch, _pitch * 0.5, CAMERA_FLAT_PITCH]:
		var direction := Vector3(sin(_yaw) * cos(pitch), sin(pitch), cos(_yaw) * cos(pitch))
		var blocked := _ray(_focus, _focus + direction * _distance)
		var reach := _distance if blocked.is_empty() else maxf(_focus.distance_to(blocked["position"] as Vector3) - CAMERA_MARGIN, 0.0)
		if reach > best_reach:
			best_reach = reach
			best = _focus + direction * reach
		if reach >= minf(CAMERA_NEAR, _distance):
			break
	_camera.global_position = best
	_camera.look_at(_focus, Vector3.UP)


func close() -> void:
	HomeCity.save_career()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _panel:
			_close_panel()
		elif is_roaming():
			_stop_roam()
		else:
			close()
