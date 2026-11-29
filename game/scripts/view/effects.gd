class_name Effects
extends RefCounted

const SMOKE := Color(0.86, 0.86, 0.83, 0.32)
const DUST := Color(0.55, 0.47, 0.36, 0.6)
const HIT := Color(0.45, 0.12, 0.1, 0.5)
const FLASH_COLOR := Color(1.0, 0.75, 0.4)
const FLASH_SECONDS := 0.06
const BALL_RADIUS := 0.11
const BALL_COLOR := Color(0.08, 0.08, 0.08)
const BLAST_PUFFS := 6


static func muzzle(scene: Node, origin: Vector3, direction: Vector3) -> void:
	if scene == null:
		return
	var flash := OmniLight3D.new()
	flash.light_color = FLASH_COLOR
	flash.light_energy = 4.0
	flash.omni_range = 4.0
	flash.shadow_enabled = false
	scene.add_child(flash)
	flash.global_position = origin
	scene.get_tree().create_timer(FLASH_SECONDS).timeout.connect(flash.queue_free)
	for index in 3:
		_puff(scene, origin + direction * (0.3 + index * 0.35), SMOKE, 0.06 + index * 0.03, 1.3 + index * 0.3, direction * 0.8 + Vector3.UP * 0.3)


static func impact(scene: Node, point: Vector3, on_unit: bool) -> void:
	if scene == null:
		return
	_puff(scene, point, HIT if on_unit else DUST, 0.1, 0.6, Vector3.UP * 0.4)


static func cannonball(scene: Node, origin: Vector3, point: Vector3, flight: float, arc: float, visible: bool) -> void:
	if scene == null or not visible or (FogOfWar.hides(origin) and FogOfWar.hides(point)):
		return
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = BALL_RADIUS
	sphere.height = BALL_RADIUS * 2.0
	ball.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = BALL_COLOR
	material.roughness = 0.6
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(ball)
	ball.global_position = origin
	var tween := ball.create_tween()
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(ball):
			ball.global_position = origin.lerp(point, t) + Vector3.UP * arc * 4.0 * t * (1.0 - t), 0.0, 1.0, flight)
	tween.tween_callback(ball.queue_free)


static func blast(scene: Node, point: Vector3, radius: float) -> void:
	if scene == null:
		return
	var flash := OmniLight3D.new()
	flash.light_color = FLASH_COLOR
	flash.light_energy = 3.0
	flash.omni_range = radius * 3.0
	flash.shadow_enabled = false
	scene.add_child(flash)
	flash.global_position = point + Vector3.UP * 0.5
	scene.get_tree().create_timer(FLASH_SECONDS * 2.0).timeout.connect(flash.queue_free)
	for index in BLAST_PUFFS:
		var angle := TAU * index / BLAST_PUFFS
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.4
		_puff(scene, point + offset + Vector3.UP * 0.3, DUST, 0.12 + radius * 0.05, 1.2, Vector3(offset.x, 1.6, offset.z) * 0.6)
	_puff(scene, point + Vector3.UP * 0.6, SMOKE, 0.2 + radius * 0.06, 1.8, Vector3.UP * 0.8)


static func collapse(scene: Node, at: Vector3, radius: float) -> void:
	for index in 10:
		var angle := TAU * index / 10.0
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.7
		_puff(scene, at + offset + Vector3.UP * 0.5, Color(0.55, 0.5, 0.45, 0.55), radius * 0.35, 2.5, Vector3(offset.x, 1.2, offset.z) * 0.4)


static func _puff(scene: Node, at: Vector3, color: Color, size: float, lifetime: float, drift: Vector3) -> void:
	if FogOfWar.hides(at):
		return
	var puff := Puff.new()
	puff.color = color
	puff.size = size
	puff.lifetime = lifetime
	puff.drift = drift
	scene.add_child(puff)
	puff.global_position = at
