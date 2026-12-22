class_name Combat
extends RefCounted

signal hit_landed(target: Unit, amount: float)

const EYE_HEIGHT := 1.55
const RELOAD_GAP := 0.1
const MELEE_ARC := cos(deg_to_rad(70.0))
const CRITICAL := "CriticalAttack"
const CRITICAL_DISCIPLE := "CriticalDisciple"
const KILLING_BLOW := "KillingBlow"
const SWEEP := "Sweep"
const KILLING_SHARE := 0.25
const DISCIPLE := "ypMonkDisciple"
const SWEEP_POWER := "ypPowerSweep"
const SWEEP_RADIUS := 4.0
const SWEEP_SECONDS := 0.75
const SHOT_PASSES := 4

var unit: Unit = null
var ranged: Attack = null
var melee: Attack = null
var siege: Attack = null
var long_range: Attack = null
var mortar: Attack = null
var broadside: Attack = null
var naval_choice: Attack = null
var broadside_cooldown := 0.0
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
var _followups: Array[float] = []
var _led := false
var artillery := false
const CANNON_MUZZLE_HEIGHT := 1.1
const CANNON_MUZZLE_FORWARD := 1.6
const CANNON_SPEED := 45.0
const MORTAR_SPEED := 18.0
const CANNON_ARC := 0.08
const MORTAR_ARC := 0.45
const CANNON_SCATTER := 0.6
const INVISIBLE_FLIGHT := 0.05
const MIN_FLIGHT := 0.2
const MAX_FLIGHT := 3.5
const ARROW_SPEED := 30.0 * GameConfig.AOE3_UNIT_SCALE
const ARROW_MIN_FLIGHT := 0.08


func setup(owner_unit: Unit, manifest: Dictionary) -> void:
	unit = owner_unit
	ranged = Attack.from_manifest(manifest, true)
	melee = Attack.from_manifest(manifest, false)
	siege = Attack.named(manifest, "BuildingAttack")
	if owner_unit.naval:
		ranged = _naval_attack(manifest, "RangedAttack")
		long_range = _naval_attack(manifest, "LongRangeAttack")
		mortar = _naval_attack(manifest, "MortarAttack")
		broadside = _naval_attack(manifest, "BroadsideAttack")
		melee = null
		siege = null
		naval_choice = ranged if ranged else long_range
	artillery = owner_unit.artillery and ranged != null
	if artillery:
		siege = ranged
		melee = null
	use_ranged = ranged != null
	_random.seed = hash(owner_unit.name)


func adopt_anims(anims: Dictionary) -> void:
	for attack: Attack in [ranged, melee, siege, long_range, mortar, broadside]:
		if attack:
			attack.adopt_anims(anims)


func refresh(manifest: Dictionary) -> void:
	var fresh := Combat.new()
	fresh.setup(unit, manifest)
	for pair: Array in [[ranged, fresh.ranged], [melee, fresh.melee], [siege, fresh.siege], [long_range, fresh.long_range],
			[mortar, fresh.mortar], [broadside, fresh.broadside]]:
		Attack.copy_stats(pair[0], pair[1])


func _naval_attack(manifest: Dictionary, action_name: String) -> Attack:
	var attack := Attack.named(manifest, action_name)
	if attack == null:
		for action: Variant in _as_list(manifest.get("proto", {}).get("protoaction", [])):
			if action is Dictionary and str(action.get("name", "")) == action_name:
				attack = Attack.new()
				attack.damage = float(action.get("damage", 0.0))
				attack.damage_type = str(action.get("damagetype", "Siege"))
				attack.reach = float(action.get("maxrange", 20.0)) * GameConfig.AOE3_UNIT_SCALE
				attack.rate = maxf(float(action.get("rof", 2.0)), 0.5)
				break
	if attack:
		attack.name = action_name
		attack.ranged = true
		attack.rate = maxf(attack.rate, 0.5)
		if attack.reach < 2.0:
			attack.reach = 20.0 * GameConfig.AOE3_UNIT_SCALE
	return attack


static func _as_list(value: Variant) -> Array:
	return value if value is Array else [value]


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
	_led = lead > 0.0
	_attack = attack
	_aim_point = aim_point
	_target = target
	_building = building
	_spread = spread_degrees
	_followups.clear()
	if attack.ranged:
		cooldown = maxf(attack.rate, delay + RELOAD_GAP)
	else:
		melee_cooldown = maxf(attack.rate, delay + RELOAD_GAP)
		if attack != siege:
			for fraction: float in attack.extra_hits:
				_followups.append(maxf(delay + 0.05, length * fraction - lead))
	busy = delay + 0.15
	var upper := attack.ranged and unit.horizontal_speed() > 0.3
	if unit.visual:
		unit.visual.play_action(attack.anim, upper, -1.0, lead)
	Net.unit_event(unit, "action", [attack.anim, upper, -1.0, lead])
	return true


func retarget(aim_point: Vector3) -> void:
	if _pending >= 0.0 and _attack and _attack.ranged and _target == null:
		_aim_point = aim_point


func tick(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	broadside_cooldown = maxf(0.0, broadside_cooldown - delta)
	melee_cooldown = maxf(0.0, melee_cooldown - delta)
	busy = maxf(0.0, busy - delta)
	if _pending >= 0.0:
		_pending -= delta
		if _pending < 0.0:
			_resolve()
	for index in range(_followups.size() - 1, -1, -1):
		_followups[index] -= delta
		if _followups[index] < 0.0:
			_followups.remove_at(index)
			if unit.is_alive() and _attack and not _attack.ranged and _attack != siege:
				_strike()


func acting() -> bool:
	return busy > 0.0 or _pending >= 0.0 or not _followups.is_empty()


func cancel() -> void:
	_pending = -1.0
	busy = 0.0
	_followups.clear()


func _resolve() -> void:
	if not unit.is_alive() or _attack == null:
		return
	if unit.naval:
		_naval_fire()
		return
	if artillery and _attack == ranged:
		_fire_cannon()
		if _attack.reload_anim != "" and unit.visual and cooldown > RELOAD_GAP:
			reload_total = cooldown
			unit.visual.play_action(_attack.reload_anim, false, cooldown)
			Net.unit_event(unit, "action", [_attack.reload_anim, false, cooldown, 0.0])
		return
	if _attack == siege:
		_raze()
	elif _attack.ranged:
		_fire()
		var reload := _attack.reload_anim
		if reload == "" and _led and _attack.fires_arrows():
			reload = UnitVisual.BOW_RELOAD
		if reload != "" and unit.visual and cooldown > RELOAD_GAP:
			reload_total = cooldown
			unit.visual.play_action(reload, true, cooldown)
			Net.unit_event(unit, "action", [reload, true, cooldown, 0.0])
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
		GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_UNITS) | GameConfig.layer_bit(GameConfig.PHYSICS_PICK))
	var skipped: Array[RID] = [unit.get_rid()]
	if is_instance_valid(unit.perch):
		skipped.append(unit.perch.get_rid())
	query.exclude = skipped
	var hit := {}
	for pass_index in SHOT_PASSES:
		hit = unit.get_world_3d().direct_space_state.intersect_ray(query)
		var passed := hit.get("collider") as ResourceSite if not hit.is_empty() else null
		if passed == null or passed.collision_layer != GameConfig.layer_bit(GameConfig.PHYSICS_PICK) or passed.needs_kill():
			break
		skipped.append(passed.get_rid())
		query.exclude = skipped
		hit = {}
	var end := origin + direction * max_range
	var victim: Unit = null
	var prey: ResourceSite = null
	if not hit.is_empty():
		end = hit["position"]
		victim = hit["collider"] as Unit
		prey = hit["collider"] as ResourceSite
	var flight := arrow_flight(origin.distance_to(end)) if _attack.fires_arrows() else 0.0
	if victim and GameConfig.is_enemy(unit.player, victim.player) and victim.is_targetable():
		var amount := _attack.damage * falloff(origin.distance_to(end), ranged.reach) * multiplier(_attack, victim)
		if flight > 0.0:
			unit.get_tree().create_timer(flight, false).timeout.connect(_arrow_lands.bind(victim, amount, _attack))
		else:
			_land(victim, amount, _attack)
	if prey and prey.needs_kill():
		var meat := _attack.damage * falloff(origin.distance_to(end), ranged.reach) * multiplier_against(_attack, prey.types)
		if flight > 0.0:
			unit.get_tree().create_timer(flight, false).timeout.connect(_arrow_hurts.bind(prey, meat, unit.global_position))
		else:
			prey.hurt(meat, unit.global_position)
	else:
		prey = null
	if unit.visual:
		unit.visual.show_shot(direction, end, victim != null or prey != null)
	Net.unit_event(unit, "shot", [direction, end, victim != null or prey != null])


func _fire_cannon() -> void:
	var forward := -unit.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var origin := unit.global_position + Vector3.UP * CANNON_MUZZLE_HEIGHT + forward * CANNON_MUZZLE_FORWARD
	var point := _aim_point
	var building: Building = _building if is_instance_valid(_building) and _building.is_targetable() else null
	if building:
		var toward := unit.global_position - building.global_position
		toward.y = 0.0
		point = building.global_position + (toward.normalized() * building.radius * 0.5 if toward.length() > 0.01 else Vector3.ZERO)
	elif is_instance_valid(_target):
		point = _target.global_position
	var scatter := _attack.area * CANNON_SCATTER * sqrt(_random.randf())
	point += Vector3.FORWARD.rotated(Vector3.UP, _random.randf() * TAU) * scatter
	point.y = WorldMap.height(point.x, point.z)
	var visible := _attack.projectile != "InvisibleProjectile"
	var mortar := _attack.projectile == "MortarShell"
	var distance := origin.distance_to(point)
	var flight := clampf(distance / (MORTAR_SPEED if mortar else CANNON_SPEED), MIN_FLIGHT, MAX_FLIGHT) if visible else INVISIBLE_FLIGHT
	var arc := distance * (MORTAR_ARC if mortar else CANNON_ARC) if visible else 0.0
	var scene := unit.get_tree().current_scene
	if unit.visual == null or not unit.visual.has_particle_tag(_attack.anim):
		Effects.muzzle(scene, origin, (point - origin).normalized())
	Effects.cannonball(scene, origin, point, flight, arc, visible)
	var surface := impact_surface(point, building)
	var impact := _attack.impact if _attack.impact != "" else ("mortar" if mortar else "cannon")
	Net.unit_event(unit, "cannon", [origin, point, flight, arc, visible, impact, surface])
	var attack := _attack
	var shooter := unit.player
	unit.get_tree().create_timer(flight, false).timeout.connect(func() -> void: _cannon_impact(point, attack, building, shooter, scene))


func _cannon_impact(point: Vector3, attack: Attack, aimed: Building, shooter: int, scene: Node) -> void:
	if not is_instance_valid(scene) or not scene.is_inside_tree():
		return
	var source: Node = unit if is_instance_valid(unit) else null
	var impact := attack.impact if attack.impact != "" else ("mortar" if attack.projectile == "MortarShell" else "cannon")
	if not AoeParticles.play_impact(scene, impact, point, impact_surface(point, aimed if is_instance_valid(aimed) else null)):
		Effects.blast(scene, point, maxf(attack.area, 1.0))
	var flat := Vector2(point.x, point.z)
	var outer := attack.area * (1.0 + attack.outer_distance)
	for node in scene.get_tree().get_nodes_in_group("units"):
		var victim := node as Unit
		if victim == null or not GameConfig.is_enemy(shooter, victim.player) or not victim.is_targetable():
			continue
		var gap := flat.distance_to(Vector2(victim.global_position.x, victim.global_position.z))
		var body := victim.hit_radius()
		if gap > maxf(outer, attack.area) + body:
			continue
		var factor := 1.0 if gap <= attack.area + body else attack.outer_factor
		var amount := attack.damage * factor * multiplier(attack, victim)
		if amount <= 0.0:
			continue
		victim.take_damage(amount, attack.damage_type, source)
		hit_landed.emit(victim, amount)
	for node in scene.get_tree().get_nodes_in_group("buildings"):
		var structure := node as Building
		if structure == null or not GameConfig.is_enemy(shooter, structure.player) or not structure.is_targetable():
			continue
		var edge := flat.distance_to(Vector2(structure.global_position.x, structure.global_position.z)) - structure.radius * GameConfig.SQUARE_CORNER
		if edge > attack.area and structure != aimed:
			continue
		if structure == aimed and edge > attack.area + structure.radius:
			continue
		var amount := attack.damage * float(attack.bonus.get("Building", 1.0))
		structure.take_damage(amount, attack.damage_type, source)
		hit_landed.emit(null, amount)


static func impact_surface(point: Vector3, building: Building) -> String:
	if building != null:
		return "wood"
	if WorldMap.is_water(point.x, point.z):
		return "terrainwater"
	return "terraingrass"


func fire_broadside(aim_point: Vector3) -> bool:
	if broadside == null or broadside_cooldown > 0.0 or not unit.is_alive():
		return false
	var target := Naval.pick_target(unit, aim_point, broadside, true)
	broadside_cooldown = Naval.BROADSIDE_COOLDOWN
	var point := target.global_position if target else aim_point
	Naval.volley(unit, point, Naval.GUNS_PER_SIDE * 2)
	if target:
		_naval_damage(target, broadside.damage * Naval.BROADSIDE_FACTOR, broadside)
	return true


func _naval_fire() -> void:
	var target: Node3D = _target if is_instance_valid(_target) else (_building if is_instance_valid(_building) else null)
	if target == null:
		target = Naval.pick_target(unit, _aim_point, _attack, Naval.is_side_attack(_attack))
	var point := target.global_position if target else _aim_point
	if target and Naval.is_side_attack(_attack) and not Naval.abeam(unit, point):
		return
	Naval.volley(unit, point, Naval.GUNS_PER_SIDE if Naval.is_side_attack(_attack) else 1)
	Net.unit_event(unit, "naval_volley", [point, Naval.GUNS_PER_SIDE if Naval.is_side_attack(_attack) else 1])
	if target and target.global_position.distance_to(unit.global_position) <= _attack.reach * 1.05:
		_naval_damage(target, _attack.damage, _attack)


func _naval_damage(target: Node3D, amount: float, attack: Attack) -> void:
	if target is Unit:
		var victim := target as Unit
		var dealt := amount * multiplier(attack, victim)
		victim.take_damage(dealt, attack.damage_type, unit)
		hit_landed.emit(victim, dealt)
	elif target is Building:
		(target as Building).take_damage(amount, attack.damage_type, unit)
		hit_landed.emit(null, amount)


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
		if other == null or not GameConfig.is_enemy(unit.player, other.player) or not other.is_targetable():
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
		Net.unit_event(unit, "strike", [best.chest_position()])
		var amount := _attack.damage * multiplier(_attack, best)
		_land(best, amount, _attack)


static func arrow_flight(distance: float) -> float:
	return maxf(ARROW_MIN_FLIGHT, distance / ARROW_SPEED)


func _arrow_lands(victim: Unit, amount: float, attack: Attack) -> void:
	if not is_instance_valid(unit) or not unit.is_inside_tree() or not is_instance_valid(victim) or not victim.is_targetable():
		return
	_land(victim, amount, attack)


func _arrow_hurts(prey: ResourceSite, amount: float, from: Vector3) -> void:
	if is_instance_valid(prey) and prey.needs_kill():
		prey.hurt(amount, from)


func _land(victim: Unit, amount: float, attack: Attack) -> void:
	var proc := attack.proc_kind != "" and (randf() < attack.proc_chance or unit.always_critical())
	match attack.proc_kind if proc else "":
		CRITICAL, CRITICAL_DISCIPLE:
			amount *= maxf(attack.proc_factor, 1.0)
		KILLING_BLOW:
			if victim.hp <= victim.max_hp * KILLING_SHARE:
				amount = maxf(amount, victim.hp + 1.0)
		SWEEP:
			_sweep(victim)
	var was_alive := victim.is_alive()
	victim.take_damage(amount, attack.damage_type, unit)
	hit_landed.emit(victim, amount)
	if proc and attack.proc_kind == CRITICAL_DISCIPLE and was_alive and not victim.is_alive():
		var scene := unit.get_tree().current_scene
		if scene and scene.has_method("spawn"):
			var disciple: Unit = scene.spawn(DISCIPLE, victim.global_position, scene._civ(unit.player), unit.player)
			if disciple:
				disciple.set_controller(AIController.new())


func _sweep(center_unit: Unit) -> void:
	var power: Dictionary = Techs.powers.get(SWEEP_POWER, {})
	var radius := Techs._number(power.get("radius", SWEEP_RADIUS)) * GameConfig.AOE3_UNIT_SCALE
	var seconds := Techs._number(power.get("activetime", SWEEP_SECONDS))
	var hurt := 0.0
	for entry: Variant in Techs._list(Techs.proto(unit.player, unit.unit_name).get("protoaction", [])):
		if entry is Dictionary and str(entry.get("name", "")) == str(power.get("stundamage", "")):
			hurt = Techs._number(entry.get("damage", 0.0))
	for other: Variant in UnitGrid.near(unit.get_tree(), center_unit.global_position, radius):
		var victim := other as Unit
		if victim and victim.is_targetable() and GameConfig.is_enemy(unit.player, victim.player) and victim.global_position.distance_to(center_unit.global_position) <= radius:
			victim.stun(seconds)
			if hurt > 0.0 and victim != center_unit:
				victim.take_damage(hurt, "Hand", unit)


static func multiplier_against(attack: Attack, types: Array) -> float:
	var total := 1.0
	if attack == null:
		return total
	for kind: String in attack.bonus:
		if types.has(kind):
			total *= float(attack.bonus[kind])
	return total


static func multiplier(attack: Attack, victim: Unit) -> float:
	var total := 1.0
	if attack == null or victim == null:
		return total
	for kind: String in attack.bonus:
		if victim.unit_types.has(kind) or victim.unit_name == kind:
			total *= float(attack.bonus[kind])
	return total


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
