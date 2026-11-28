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
const WATER_COLOR := Color(0.16, 0.24, 0.36)
const WATER_ROUGHNESS := 0.08
const WATER_METALLIC := 0.35
const FLY_SECONDS := 0.7
const ESTATES := ["Mansion", "Estate"]
const PANEL_WIDTH := 430.0
const ROW_ICON := 44.0
const HELP := "Right-drag turns, middle-drag or W A S D moves, the wheel zooms. Click a building to see its cards."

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
	for entry: Array in [["Cards and Decks", func() -> void: _open_deck("")], ["Customize", _show_customize], ["Explorer", _show_explorer], ["Close", close]]:
		var button := Button.new()
		button.text = str(entry[0])
		button.custom_minimum_size = Vector2(170, 36)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(entry[1])
		buttons.add_child(button)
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
		var surface := StandardMaterial3D.new()
		surface.albedo_color = WATER_COLOR
		surface.roughness = WATER_ROUGHNESS
		surface.metallic = WATER_METALLIC
		for mesh: MeshInstance3D in water.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = surface
	_visual(str(_scene.get("background", "")))
	for building: Dictionary in _scene.get("buildings", []):
		var unit := str(building.get("unit", ""))
		if unit == "" or AssetCache.unit(unit).is_empty():
			continue
		var at: Variant = _bone_transform(_city, str(building.get("bone", "")))
		if at == null:
			continue
		var node := _visual(unit)
		if node:
			node.global_transform = at
			_buildings.append({"entry": building, "node": node})
	_apply_props()
	_start_camera(_scene.get("camera", {}))


func _visual(unit: String) -> ObjectVisual:
	if unit == "" or AssetCache.unit(unit).is_empty():
		return null
	var node := ObjectVisual.new()
	_world.add_child(node)
	node.build(unit, 0)
	return node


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
	for prop: Dictionary in HomeCity.props_of(_civ):
		if not active.has(str(prop["name"])) or str(prop.get("unit", "")) == "":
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
			node.global_transform = at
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
					_distance = clampf(_distance / ZOOM_FACTOR, MIN_DISTANCE, MAX_DISTANCE)
					_place_camera()
			MOUSE_BUTTON_WHEEL_DOWN:
				if button.pressed:
					_distance = clampf(_distance * ZOOM_FACTOR, MIN_DISTANCE, MAX_DISTANCE)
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
		elif _panning:
			_pan(Vector2(-motion.relative.x, -motion.relative.y) * PAN_SPEED * _distance)
		_update_hover(motion.position)


func _pan(amount: Vector2) -> void:
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	var ahead := Vector3(-sin(_yaw), 0, -cos(_yaw))
	_focus += right * amount.x - ahead * amount.y
	_place_camera()


func _process(delta: float) -> void:
	if _panel or _camera == null:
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


func close() -> void:
	HomeCity.save_career()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _panel:
			_close_panel()
		else:
			close()
