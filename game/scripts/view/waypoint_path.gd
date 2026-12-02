class_name WaypointPath
extends MeshInstance3D

const REFRESH := 0.08
const LIFT := 0.18
const HALF_WIDTH := 0.11
const SAMPLE := 2.0
const FLAG := 0.55
const LINE_ALPHA := 0.75
const MAX_POINTS := 24

var _mesh := ImmediateMesh.new()
var _material := StandardMaterial3D.new()
var _timer := 0.0


func _ready() -> void:
	name = "WaypointPath"
	mesh = _mesh
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.vertex_color_use_as_albedo = true
	_material.no_depth_test = true
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = GameConfig.layer_bit(GameConfig.RENDER_RTS_ONLY)
	top_level = true


static func route_of(units: Array) -> PackedVector3Array:
	var route := PackedVector3Array()
	var start := Vector3.ZERO
	var count := 0
	var longest := 0
	for unit: Unit in units:
		var ai := unit.controller as AIController
		if ai == null:
			continue
		start += unit.global_position
		count += 1
		longest = maxi(longest, ai.queue.size())
	if count == 0 or longest == 0:
		return route
	route.append(start / count)
	for index in mini(longest, MAX_POINTS):
		var sum := Vector3.ZERO
		var having := 0
		for unit: Unit in units:
			var ai := unit.controller as AIController
			if ai == null or index >= ai.queue.size():
				continue
			var at: Variant = point_of(ai.queue[index])
			if at is Vector3:
				sum += at
				having += 1
		if having > 0:
			route.append(sum / having)
	return route


static func point_of(order: Command) -> Variant:
	match order.kind:
		Command.Kind.MOVE_TO:
			return order.position
		Command.Kind.ATTACK, Command.Kind.GATHER, Command.Kind.BUILD, Command.Kind.FOLLOW, Command.Kind.HEAL:
			return order.target.global_position if is_instance_valid(order.target) else null
	return null


func show_route(route: PackedVector3Array, color: Color, delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = REFRESH
	_mesh.clear_surfaces()
	if route.size() < 2:
		visible = false
		return
	visible = true
	var line := Color(color.r, color.g, color.b, LINE_ALPHA)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(1, route.size()):
		_segment(route[index - 1], route[index], line)
		_flag(route[index], color)
	_mesh.surface_end()


func clear() -> void:
	if visible:
		_mesh.clear_surfaces()
		visible = false
	_timer = 0.0


func _ground(point: Vector3) -> Vector3:
	return Vector3(point.x, WorldMap.height(point.x, point.z) + LIFT, point.z)


func _segment(from: Vector3, to: Vector3, color: Color) -> void:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := flat.length()
	if length < 0.05:
		return
	var side := Vector3(-flat.z, 0.0, flat.x) / length * HALF_WIDTH
	var steps := maxi(ceili(length / SAMPLE), 1)
	var previous := _ground(from)
	for step in range(1, steps + 1):
		var next := _ground(from.lerp(to, float(step) / steps))
		_quad(previous - side, previous + side, next + side, next - side, color)
		previous = next


func _flag(point: Vector3, color: Color) -> void:
	var at := _ground(point)
	_quad(at + Vector3(0, 0, -FLAG), at + Vector3(FLAG, 0, 0), at + Vector3(0, 0, FLAG), at + Vector3(-FLAG, 0, 0), Color(0, 0, 0, 0.7))
	var inner := FLAG * 0.7
	_quad(at + Vector3(0, 0.01, -inner), at + Vector3(inner, 0.01, 0), at + Vector3(0, 0.01, inner), at + Vector3(-inner, 0.01, 0), color)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		_mesh.surface_set_color(color)
		_mesh.surface_add_vertex(corner)
