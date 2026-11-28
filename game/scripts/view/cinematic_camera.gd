class_name CinematicCamera
extends Node3D

signal track_finished(track_name: String)

const BAR_SHARE := 0.11
const FOV := 50.0
const SKIP_ACTION := "ui_cancel"
const VECTOR_WORD := "vector("
const MILLISECONDS := 1000.0

var camera: Camera3D = null
var map: MapData = null
var letterboxed := false
var _bars: CanvasLayer = null
var _times: Array[float] = []
var _points: Array[Vector3] = []
var _turns: Array[Quaternion] = []
var _track_name := ""
var _clock := 0.0
var _duration := 0.0
var _playing := false
var _holding := false
var _previous: Camera3D = null
var _shake_left := 0.0
var _shake_strength := 0.0
var _shaken: Camera3D = null


func setup(scenario: MapData) -> void:
	map = scenario
	name = "CinematicCamera"
	camera = Camera3D.new()
	camera.fov = FOV
	camera.far = 4000.0
	add_child(camera)
	_bars = CanvasLayer.new()
	_bars.layer = 50
	_bars.visible = false
	add_child(_bars)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - BAR_SHARE
		bar.anchor_bottom = BAR_SHARE if top else 1.0
		_bars.add_child(bar)


func playing() -> bool:
	return _playing or _holding


func _world_point(at: Variant) -> Vector3:
	return map.to_world(at) if at is Array and (at as Array).size() >= 3 else Vector3.ZERO


static func _world_dir(direction: Vector3) -> Vector3:
	return Vector3(direction.x, direction.y, -direction.z)


static func _view(direction: Vector3, up: Vector3) -> Basis:
	var forward := _world_dir(direction).normalized()
	var upward := _world_dir(up).normalized()
	if forward.length() < 0.5:
		return Basis.IDENTITY
	if upward.length() < 0.5 or absf(forward.dot(upward)) > 0.99:
		upward = Vector3.UP
	return Basis.looking_at(forward, upward)


func _take_over() -> void:
	var current := get_viewport().get_camera_3d()
	if current != camera:
		_previous = current
	camera.make_current()


func play(track: Dictionary) -> float:
	var points: Array = track.get("points", [])
	if points.is_empty():
		return 0.0
	var sorted := points.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("t", 0.0)) < float(b.get("t", 0.0)))
	_times.clear()
	_points.clear()
	_turns.clear()
	for point: Dictionary in sorted:
		var turn: Array = point.get("quat", [0.0, 0.0, 0.0, 1.0])
		var aoe := Quaternion(float(turn[0]), float(turn[1]), float(turn[2]), float(turn[3])).normalized()
		_times.append(float(point.get("t", 0.0)) / MILLISECONDS)
		_points.append(_world_point(point.get("at", [])))
		_turns.append(_view(aoe * Vector3.BACK, aoe * Vector3.UP).get_rotation_quaternion())
	_duration = maxf(float(track.get("duration", 0.0)) / MILLISECONDS, _times[_times.size() - 1])
	_track_name = str(track.get("name", ""))
	_clock = 0.0
	_playing = true
	_take_over()
	_apply(0.0)
	return _duration


func cut(info: String) -> void:
	var vectors: Array[Vector3] = []
	for part: String in info.split(VECTOR_WORD, false):
		var numbers := part.replace(")", "").split(",", false)
		if numbers.size() >= 3:
			vectors.append(Vector3(numbers[0].to_float(), numbers[1].to_float(), numbers[2].to_float()))
	if vectors.size() < 3:
		return
	_playing = false
	_holding = true
	_take_over()
	camera.global_transform = Transform3D(_view(vectors[1], vectors[2]), _world_point([vectors[0].x, vectors[0].y, vectors[0].z]))


func set_letterbox(on: bool) -> void:
	letterboxed = on
	_bars.visible = on
	if not on:
		release_if_idle()


func release_if_idle() -> void:
	if _playing or letterboxed or GameConfig.controls_locked:
		return
	_holding = false
	if is_instance_valid(_previous):
		_previous.make_current()
	camera.current = false


func shake(seconds: float, strength: float) -> void:
	_shake_left = seconds
	_shake_strength = strength
	_shaken = get_viewport().get_camera_3d()


func skip() -> void:
	if _playing:
		_clock = _duration


func _apply(at: float) -> void:
	var count := _times.size()
	if count == 1 or at <= _times[0]:
		camera.global_transform = Transform3D(Basis(_turns[0]), _points[0])
		return
	if at >= _times[count - 1]:
		camera.global_transform = Transform3D(Basis(_turns[count - 1]), _points[count - 1])
		return
	var index := 0
	while index < count - 2 and at > _times[index + 1]:
		index += 1
	var span := maxf(_times[index + 1] - _times[index], 0.0001)
	var weight := clampf((at - _times[index]) / span, 0.0, 1.0)
	var before := _points[maxi(index - 1, 0)]
	var after := _points[mini(index + 2, count - 1)]
	var spot := _points[index].cubic_interpolate(_points[index + 1], before, after, weight)
	camera.global_transform = Transform3D(Basis(_turns[index].slerp(_turns[index + 1], weight)), spot)


func _process(delta: float) -> void:
	if _shake_left > 0.0 and is_instance_valid(_shaken):
		_shake_left -= delta
		_shaken.h_offset = randf_range(-1.0, 1.0) * _shake_strength if _shake_left > 0.0 else 0.0
		_shaken.v_offset = randf_range(-1.0, 1.0) * _shake_strength if _shake_left > 0.0 else 0.0
	if not _playing:
		return
	_clock += delta
	_apply(_clock)
	if _clock >= _duration:
		_playing = false
		_holding = true
		track_finished.emit(_track_name)
		release_if_idle()


func _unhandled_input(event: InputEvent) -> void:
	if _playing and event.is_action_pressed(SKIP_ACTION):
		get_viewport().set_input_as_handled()
		skip()
