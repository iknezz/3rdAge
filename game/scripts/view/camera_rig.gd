class_name CameraRig
extends Node3D

enum Mode { THIRD_PERSON, FIRST_PERSON, RTS }

signal mode_changed(mode: Mode)

const ALL_LAYERS := 0xFFFFF
const CROSSHAIR_RANGE := 300.0
const FOV_EASE := 14.0

var target: Unit = null
var controller: DirectController = null
var mode: Mode = Mode.THIRD_PERSON
var last_direct: Mode = Mode.THIRD_PERSON
var distance := GameConfig.THIRD_PERSON_DISTANCE
var shoulder := 1.0
var camera: Camera3D = null
var listener: AudioListener3D = null
var crosshair_unit: Unit = null
var rts_focus := Vector3.ZERO
var rts_yaw := 0.0
var rts_height := GameConfig.RTS_HEIGHT
var _probe := SphereShape3D.new()
var _blend := 1.0
var _blend_from := Transform3D.IDENTITY
var _blend_from_fov := GameConfig.THIRD_PERSON_FOV


func _ready() -> void:
	top_level = true
	process_priority = 10
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_probe.radius = GameConfig.THIRD_PERSON_PROBE_RADIUS
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.near = GameConfig.FIRST_PERSON_NEAR
	camera.far = 1000.0
	camera.fov = GameConfig.THIRD_PERSON_FOV
	add_child(camera)
	camera.make_current()
	listener = AudioListener3D.new()
	listener.name = "Listener"
	add_child(listener)
	listener.make_current()


func follow(unit: Unit, direct: DirectController) -> void:
	if target and target != unit and is_instance_valid(target) and target.visual:
		target.visual.set_first_person(false)
	target = unit
	controller = direct
	_apply_mode()
	camera.global_transform = _desired_transform()
	camera.fov = _desired_fov()
	_blend = 1.0
	_finish_blend()


func is_direct() -> bool:
	return mode != Mode.RTS


func is_blending() -> bool:
	return _blend < 1.0


func set_mode(new_mode: Mode) -> void:
	if new_mode == mode:
		return
	_blend_from = camera.global_transform
	_blend_from_fov = camera.fov
	_blend = 0.0
	mode = new_mode
	_apply_mode()
	mode_changed.emit(mode)


func toggle_view() -> void:
	if is_direct():
		set_mode(Mode.FIRST_PERSON if mode == Mode.THIRD_PERSON else Mode.THIRD_PERSON)


func enter_rts() -> void:
	if not is_direct():
		return
	last_direct = mode
	rts_yaw = controller.aim_yaw
	rts_focus = _ground(target.global_position)
	set_mode(Mode.RTS)


func leave_rts() -> void:
	if is_direct():
		return
	controller.aim_yaw = rts_yaw
	controller.aim_pitch = deg_to_rad(GameConfig.RTS_RETURN_PITCH)
	set_mode(last_direct)


func focus_on(point: Vector3) -> void:
	rts_focus = _clamp_to_field(_ground(point))


func _apply_mode() -> void:
	var first := mode == Mode.FIRST_PERSON
	if controller:
		controller.face_aim = first
		if first:
			controller.set_pitch_limits(-85.0, 85.0)
		else:
			controller.set_pitch_limits(-80.0, 70.0)
	if not first:
		camera.cull_mask = ALL_LAYERS if mode == Mode.RTS else ALL_LAYERS & ~GameConfig.layer_bit(GameConfig.RENDER_RTS_ONLY)
		if target and target.visual:
			target.visual.set_first_person(false)


func _finish_blend() -> void:
	if mode == Mode.FIRST_PERSON:
		camera.cull_mask = ALL_LAYERS & ~GameConfig.layer_bit(GameConfig.RENDER_FIRST_PERSON_HIDDEN) & ~GameConfig.layer_bit(GameConfig.RENDER_RTS_ONLY)
		if target and target.visual:
			target.visual.set_first_person(true)


func _unhandled_input(event: InputEvent) -> void:
	if GameConfig.controls_locked:
		return
	if controller == null or GameConfig.ignore_player_input:
		return
	if mode == Mode.RTS:
		_rts_input(event)
	else:
		_direct_input(event)


func _direct_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		controller.look((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton and event.pressed:
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance - GameConfig.ZOOM_STEP, GameConfig.THIRD_PERSON_MIN_DISTANCE, GameConfig.THIRD_PERSON_MAX_DISTANCE)
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance + GameConfig.ZOOM_STEP, GameConfig.THIRD_PERSON_MIN_DISTANCE, GameConfig.THIRD_PERSON_MAX_DISTANCE)
	elif event.is_action_pressed("toggle_view"):
		toggle_view()
	elif event.is_action_pressed("swap_shoulder"):
		shoulder = -shoulder
	elif event.is_action_pressed("fov_up"):
		GameConfig.first_person_fov += 5.0
	elif event.is_action_pressed("fov_down"):
		GameConfig.first_person_fov -= 5.0


func _rts_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		rts_yaw = wrapf(rts_yaw - (event as InputEventMouseMotion).relative.x * GameConfig.RTS_DRAG_ROTATE, -PI, PI)
	elif event is InputEventMouseButton and event.pressed:
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			rts_height = clampf(rts_height - GameConfig.RTS_ZOOM_STEP, GameConfig.RTS_MIN_HEIGHT, GameConfig.RTS_MAX_HEIGHT)
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			rts_height = clampf(rts_height + GameConfig.RTS_ZOOM_STEP, GameConfig.RTS_MIN_HEIGHT, GameConfig.RTS_MAX_HEIGHT)
	elif event.is_action_pressed("rts_focus_hero") and target:
		focus_on(target.global_position)


func _process(delta: float) -> void:
	if target == null or controller == null:
		return
	if mode == Mode.RTS and not is_blending() and not GameConfig.ignore_player_input:
		_rts_navigation(delta)
	if is_direct():
		controller.aim_point = _crosshair_point()
	var desired := _desired_transform()
	var fov := _desired_fov()
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta / GameConfig.CAMERA_BLEND_TIME)
		var weight := smoothstep(0.0, 1.0, _blend)
		camera.global_transform = _blend_from.interpolate_with(desired, weight)
		camera.fov = lerpf(_blend_from_fov, fov, weight)
		if _blend >= 1.0:
			_finish_blend()
	else:
		camera.global_transform = desired
		camera.fov = lerpf(camera.fov, fov, 1.0 - exp(-FOV_EASE * delta))
	_place_listener()


func _place_listener() -> void:
	if mode == Mode.RTS and not is_blending():
		var ground := Vector3(rts_focus.x, 0.0, rts_focus.z)
		listener.global_transform = Transform3D(camera.global_basis, ground + Vector3.UP * GameConfig.RTS_LISTENER_HEIGHT)
	else:
		listener.global_transform = camera.global_transform


func _rts_navigation(delta: float) -> void:
	var pan := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var viewport := get_viewport()
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.window_is_focused():
		var mouse := viewport.get_mouse_position()
		var size := viewport.get_visible_rect().size
		var margin := GameConfig.RTS_EDGE_MARGIN
		if mouse.x >= 0.0 and mouse.y >= 0.0 and mouse.x <= size.x and mouse.y <= size.y:
			if mouse.x < margin:
				pan.x -= 1.0
			elif mouse.x > size.x - margin:
				pan.x += 1.0
			if mouse.y < margin:
				pan.y -= 1.0
			elif mouse.y > size.y - margin:
				pan.y += 1.0
	if pan != Vector2.ZERO:
		var yaw := Basis(Vector3.UP, rts_yaw)
		var step := yaw * Vector3(pan.x, 0.0, pan.y).limit_length(1.0) * rts_height * GameConfig.RTS_PAN_SPEED * delta
		rts_focus = _clamp_to_field(rts_focus + step)
	var turn := Input.get_axis("rts_rotate_right", "rts_rotate_left")
	if turn != 0.0:
		rts_yaw = wrapf(rts_yaw + turn * GameConfig.RTS_ROTATE_SPEED * delta, -PI, PI)


func _desired_fov() -> float:
	var aim := GameConfig.AIM_FOV_FACTOR if controller and controller.aiming else 1.0
	match mode:
		Mode.FIRST_PERSON:
			return GameConfig.first_person_fov * aim
		Mode.RTS:
			return GameConfig.RTS_FOV
	return GameConfig.THIRD_PERSON_FOV * aim


func _excluded() -> Array[RID]:
	var result: Array[RID] = [target.get_rid()]
	var unit := target as Unit
	if unit and is_instance_valid(unit.perch):
		result.append(unit.perch.get_rid())
	return result


func _crosshair_point() -> Vector3:
	var origin := camera.global_position
	var forward := -camera.global_basis.z
	var far := origin + forward * CROSSHAIR_RANGE
	var space := get_world_3d().direct_space_state
	if space == null:
		return far
	var query := PhysicsRayQueryParameters3D.create(origin, far,
		GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_UNITS))
	query.exclude = _excluded()
	var hit := space.intersect_ray(query)
	crosshair_unit = hit.get("collider") as Unit if not hit.is_empty() else null
	controller.crosshair_building = hit.get("collider") as Building if not hit.is_empty() else null
	return hit["position"] if not hit.is_empty() else far


func _desired_transform() -> Transform3D:
	if mode == Mode.RTS:
		var pitch := deg_to_rad(GameConfig.RTS_PITCH)
		var back := Vector3(sin(rts_yaw), 0.0, cos(rts_yaw))
		var origin := rts_focus + Vector3.UP * rts_height + back * (rts_height / tan(pitch))
		return Transform3D(Basis.from_euler(Vector3(-pitch, rts_yaw, 0.0)), origin)
	var basis := controller.aim_basis()
	if mode == Mode.FIRST_PERSON:
		return Transform3D(basis, target.visual.head_global_position() + basis * GameConfig.FIRST_PERSON_EYE)
	var origin := target.get_global_transform_interpolated().origin
	var pivot := origin + Vector3.UP * GameConfig.THIRD_PERSON_HEIGHT + basis.x * (shoulder * GameConfig.SHOULDER_OFFSET)
	var reach := basis.z * distance
	var fraction := 1.0
	var space := get_world_3d().direct_space_state
	if space:
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = _probe
		query.transform = Transform3D(Basis.IDENTITY, pivot)
		query.motion = reach
		query.collision_mask = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
		query.exclude = _excluded()
		var hit := space.cast_motion(query)
		if hit.size() > 0:
			fraction = hit[0]
	return Transform3D(basis, pivot + reach * fraction)


func _ground(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


func _clamp_to_field(point: Vector3) -> Vector3:
	var half := WorldMap.half_extents()
	return Vector3(clampf(point.x, -half.x, half.x), point.y, clampf(point.z, -half.y, half.y))
