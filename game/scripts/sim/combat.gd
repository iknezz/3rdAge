class_name Combat
extends RefCounted

signal hit_landed(target: Unit, amount: float)

const EYE_HEIGHT := 1.55
const RELOAD_GAP := 0.1
const MELEE_ARC := cos(deg_to_rad(70.0))

var unit: Unit = null
var ranged: Attack = null
var melee: Attack = null
var siege: Attack = null
var use_ranged := true
var cooldown := 0.0
var melee_cooldown := 0.0
var busy := 0.0
var reload_total := 0.0
var _pending := -1.0
var _attack: Attack = null
var _aim_point := Vector3.ZERO
var _target: Unit = null
var _building: Building = null
var _spread := 0.0
var _random := RandomNumberGenerator.new()


func setup(owner_unit: Unit, manifest: Dictionary) -> void:
	unit = owner_unit
	ranged = Attack.from_manifest(manifest, true)
	melee = Attack.from_manifest(manifest, false)
	siege = Attack.named(manifest, "BuildingAttack")
	use_ranged = ranged != null
	_random.seed = hash(owner_unit.name)


func current() -> Attack:
	if use_ranged and ranged:
		return ranged
	return melee if melee else ranged


func reloading() -> bool:
	return cooldown > 0.0 and _pending < 0.0


func can_attack(attack: Attack = null) -> bool:
	if unit == null or not unit.is_alive() or _pending >= 0.0:
		return false
	var chosen := attack if attack else current()
	if chosen == null:
		return false
	return (cooldown if chosen.ranged else melee_cooldown) <= 0.0


func start(attack: Attack, aim_point: Vector3, target: Unit, spread_degrees: float, building: Building = null) -> bool:
	if attack == null or not can_attack(attack):
		return false
	var length := unit.visual.action_length(attack.anim) if unit.visual else 1.0
	var lead := unit.visual.ready_lead(attack) if unit.visual else 0.0
	var delay := maxf(0.05, length * attack.hit_time - lead)
	_pending = delay
	_attack = attack
	_aim_point = aim_point
	_target = target
	_building = building
	_spread = spread_degrees
	if attack.ranged:
		cooldown = maxf(attack.rate, delay + RELOAD_GAP)
	else:
		melee_cooldown = maxf(attack.rate, delay + RELOAD_GAP)
	busy = delay + 0.15
	if unit.visual:
		unit.visual.play_action(attack.anim, attack.ranged and unit.horizontal_speed() > 0.3, -1.0, lead)
	return true


func retarget(aim_point: Vector3) -> void:
	if _pending >= 0.0 and _attack and _attack.ranged and _target == null:
		_aim_point = aim_point


func tick(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	melee_cooldown = maxf(0.0, melee_cooldown - delta)
	busy = maxf(0.0, busy - delta)
	if _pending >= 0.0:
		_pending -= delta
		if _pending < 0.0:
			_resolve()


func cancel() -> void:
	_pending = -1.0
	busy = 0.0


func _resolve() -> void:
	if not unit.is_alive() or _attack == null:
		return
	if _attack == siege:
		_raze()
	elif _attack.ranged:
		_fire()
		if _attack.reload_anim != "" and unit.visual and cooldown > RELOAD_GAP:
			reload_total = cooldown
			unit.visual.play_action(_attack.reload_anim, true, cooldown)
	else:
		_strike()


func eye_position() -> Vector3:
	return unit.global_position + Vector3.UP * EYE_HEIGHT


func _fire() -> void:
	var origin := eye_position()
	var aim := _aim_point
	if is_instance_valid(_target):
		aim = _target.chest_position()
	var direction := aim - origin
	if direction.length() < 0.01:
		direction = -unit.global_basis.z
	direction = _with_spread(direction.normalized(), _spread)
	var max_range := ranged.reach * GameConfig.MUSKET_MAX_RANGE_FACTOR
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * max_range,
		GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_UNITS))
	query.exclude = [unit.get_rid()]
	var hit := unit.get_world_3d().direct_space_state.intersect_ray(query)
	var end := origin + direction * max_range
	var victim: Unit = null
	if not hit.is_empty():
		end = hit["position"]
		victim = hit["collider"] as Unit
	if victim and victim.player != unit.player and victim.is_targetable():
		var amount := _attack.damage * falloff(origin.distance_to(end), ranged.reach)
		victim.take_damage(amount, _attack.damage_type, unit)
		hit_landed.emit(victim, amount)
	if unit.visual:
		unit.visual.show_shot(direction, end, victim != null)


func in_raze_reach(building: Building, margin := 0.0) -> bool:
	if siege == null or not is_instance_valid(building):
		return false
	var offset := building.global_position - unit.global_position
	offset.y = 0.0
	return offset.length() - building.radius * GameConfig.SQUARE_CORNER <= siege.reach + margin


func _raze() -> void:
	if not is_instance_valid(_building) or not _building.is_targetable() or not in_raze_reach(_building, GameConfig.RAZE_MARGIN):
		return
	_building.take_damage(_attack.damage, _attack.damage_type, unit)
	hit_landed.emit(null, _attack.damage)


func _strike() -> void:
	var forward := -unit.global_basis.z
	var best: Unit = null
	var best_distance := INF
	var reach := melee.reach + GameConfig.MELEE_HIT_RADIUS
	var shape := CapsuleShape3D.new()
	shape.radius = GameConfig.MELEE_HIT_RADIUS
	shape.height = reach + GameConfig.MELEE_HIT_RADIUS * 2.0
	var center := unit.global_position + Vector3.UP * GameConfig.MELEE_HIT_HEIGHT + forward * (reach * 0.5)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(Quaternion(Vector3.UP, forward)), center)
	query.collision_mask = GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
	query.exclude = [unit.get_rid()]
	for result: Dictionary in unit.get_world_3d().direct_space_state.intersect_shape(query, 16):
		var other := result["collider"] as Unit
		if other == null or other.player == unit.player or not other.is_targetable():
			continue
		var offset := other.global_position - unit.global_position
		offset.y = 0.0
		if offset.length() > 0.01 and forward.dot(offset.normalized()) < MELEE_ARC:
			continue
		if offset.length() < best_distance:
			best = other
			best_distance = offset.length()
	if best:
		if unit.visual:
			unit.visual.show_strike(best.chest_position())
		best.take_damage(_attack.damage, _attack.damage_type, unit)
		hit_landed.emit(best, _attack.damage)


static func falloff(distance: float, full_range: float) -> float:
	if distance <= full_range:
		return 1.0
	var span := full_range * (GameConfig.MUSKET_RANGE_FACTOR - 1.0)
	return lerpf(1.0, GameConfig.MUSKET_MIN_DAMAGE, clampf((distance - full_range) / span, 0.0, 1.0))


func _with_spread(direction: Vector3, degrees: float) -> Vector3:
	if degrees <= 0.0:
		return direction
	var side := direction.cross(Vector3.UP)
	if side.length() < 0.01:
		side = direction.cross(Vector3.RIGHT)
	side = side.normalized()
	var angle := deg_to_rad(degrees) * sqrt(_random.randf())
	var tilted := direction.rotated(side, angle)
	return tilted.rotated(direction, _random.randf() * TAU).normalized()
