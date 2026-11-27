class_name MoveMarker
extends MeshInstance3D

const LIFETIME := 0.6
const START_RADIUS := 0.25
const END_RADIUS := 0.9

var color := GameConfig.ORDER_COLOR
var _age := 0.0
var _material := StandardMaterial3D.new()


static func spawn(parent: Node, point: Vector3, marker_color: Color) -> MoveMarker:
	var marker := MoveMarker.new()
	marker.color = marker_color
	parent.add_child(marker)
	marker.global_position = Vector3(point.x, WorldMap.height(point.x, point.z) + 0.05, point.z)
	return marker


func _ready() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	mesh = torus
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = color
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	_update()


func _update() -> void:
	var t := _age / LIFETIME
	var radius := lerpf(START_RADIUS, END_RADIUS, t)
	scale = Vector3(radius, 0.05, radius)
	_material.albedo_color.a = 1.0 - t
