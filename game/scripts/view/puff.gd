class_name Puff
extends MeshInstance3D

const GROWTH := 2.8

var color := Color(0.85, 0.85, 0.82, 0.55)
var size := 0.2
var lifetime := 1.2
var drift := Vector3.UP * 0.3
var _age := 0.0
var _material := StandardMaterial3D.new()


func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	mesh = sphere
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = color
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * size


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	var t := _age / lifetime
	scale = Vector3.ONE * size * lerpf(1.0, GROWTH, sqrt(t))
	global_position += drift * delta
	_material.albedo_color.a = color.a * (1.0 - t)
