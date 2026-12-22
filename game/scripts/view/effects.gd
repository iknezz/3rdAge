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
const ARROW_MODEL := "models/effects/projectiles/arrow.gltf"
const ARROW_IMPACT := "arrow"
const ARROW_ARC := 0.04
const ARROW_STUCK_SECONDS := 4.0
const ARROW_SINK := 0.25
const PLAIN_ARROW_LENGTH := 0.8
const PLAIN_ARROW_RADIUS := 0.012
const PLAIN_ARROW_COLOR := Color(0.42, 0.3, 0.17)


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


static func arrow(scene: Node, origin: Vector3, point: Vector3, flight: float, on_unit: bool) -> void:
	if scene == null:
		return
	if FogOfWar.hides(origin) and FogOfWar.hides(point):
		_arrow_landed(scene, point, on_unit)
		return
	var shaft := AssetCache.instantiate(ARROW_MODEL)
	if shaft == null:
		shaft = _plain_arrow()
	scene.add_child(shaft)
	var arc := origin.distance_to(point) * ARROW_ARC
	var place := func(t: float) -> void:
		if is_instance_valid(shaft):
			var heading := (point - origin) + Vector3.UP * arc * 4.0 * (1.0 - 2.0 * t)
			shaft.global_transform = Transform3D(_arrow_basis(heading), origin.lerp(point, t) + Vector3.UP * arc * 4.0 * t * (1.0 - t))
	place.call(0.0)
	var tween := shaft.create_tween()
	tween.tween_method(place, 0.0, 1.0, flight)
	tween.tween_callback(func() -> void:
		_arrow_landed(scene, point, on_unit)
		if on_unit:
			shaft.queue_free()
		else:
			shaft.global_position += shaft.global_basis.z.normalized() * ARROW_SINK * GameConfig.AOE3_UNIT_SCALE)
	if not on_unit:
		tween.tween_interval(ARROW_STUCK_SECONDS)
		tween.tween_callback(shaft.queue_free)


static func _arrow_basis(heading: Vector3) -> Basis:
	var forward := heading.normalized() if heading.length() > 0.001 else Vector3.FORWARD
	var up := Vector3.UP if absf(forward.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	return Basis.looking_at(-forward, up).scaled(Vector3.ONE * GameConfig.AOE3_UNIT_SCALE)


static func _arrow_landed(scene: Node, point: Vector3, on_unit: bool) -> void:
	if not is_instance_valid(scene) or not scene.is_inside_tree():
		return
	var surface := "flesh" if on_unit else "terraingrass"
	if not AoeParticles.play_impact(scene, ARROW_IMPACT, point, surface):
		impact(scene, point, on_unit)
	Sfx.play_at(AssetCache.impact_set(ARROW_IMPACT, surface), point)


static func _plain_arrow() -> Node3D:
	var root := Node3D.new()
	var shaft := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = PLAIN_ARROW_RADIUS
	mesh.bottom_radius = PLAIN_ARROW_RADIUS
	mesh.height = PLAIN_ARROW_LENGTH / GameConfig.AOE3_UNIT_SCALE
	shaft.mesh = mesh
	shaft.rotation.x = PI * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = PLAIN_ARROW_COLOR
	shaft.material_override = material
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shaft)
	return root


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
