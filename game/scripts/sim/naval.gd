class_name Naval
extends RefCounted

const SIDE_ATTACKS := ["RangedAttack", "BroadsideAttack"]
const SIDE_ARC := 38.0
const SHOT_SOUND := "FalconetShoot"
const BROADSIDE_COOLDOWN := 30.0
const BROADSIDE_FACTOR := 3.0
const GUNS_PER_SIDE := 5


static func is_side_attack(attack: Attack) -> bool:
	return attack != null and attack.name in SIDE_ATTACKS


static func abeam(unit: Unit, point: Vector3) -> bool:
	var offset := point - unit.global_position
	offset.y = 0.0
	if offset.length() < 0.1:
		return false
	var forward := -unit.global_basis.z
	forward.y = 0.0
	var angle := rad_to_deg(absf(forward.normalized().angle_to(offset.normalized())))
	return absf(angle - 90.0) <= SIDE_ARC


static func side_of(unit: Unit, point: Vector3) -> float:
	var offset := point - unit.global_position
	return signf(offset.dot(unit.global_basis.x)) if absf(offset.dot(unit.global_basis.x)) > 0.01 else 1.0


static func broadside_heading(unit: Unit, point: Vector3) -> Vector3:
	var offset := point - unit.global_position
	offset.y = 0.0
	if offset.length() < 0.1:
		return -unit.global_basis.z
	var direction := offset.normalized()
	var left := direction.rotated(Vector3.UP, PI * 0.5)
	var right := direction.rotated(Vector3.UP, -PI * 0.5)
	var forward := -unit.global_basis.z
	return left if left.dot(forward) >= right.dot(forward) else right


static func choose_attack(unit: Unit, distance: float) -> Attack:
	var combat := unit.combat
	var best: Attack = null
	for attack: Attack in [combat.ranged, combat.long_range, combat.mortar]:
		if attack == null or distance > attack.reach:
			continue
		if best == null or attack.damage / maxf(attack.rate, 0.1) > best.damage / maxf(best.rate, 0.1):
			best = attack
	if best:
		return best
	for attack: Attack in [combat.ranged, combat.long_range, combat.mortar]:
		if attack and (best == null or attack.reach > best.reach):
			best = attack
	return best


static func volley(unit: Unit, target_point: Vector3, guns: int) -> void:
	var scene := unit.get_tree().current_scene
	var side := side_of(unit, target_point)
	var forward := -unit.global_basis.z
	var across := unit.global_basis.x * side
	var length := 10.0
	if unit.ship_visual:
		length = unit.ship_visual.length
	for index in guns:
		var along := lerpf(-length * 0.3, length * 0.3, float(index) / maxf(guns - 1, 1)) if guns > 1 else 0.0
		var muzzle := unit.global_position + forward * along + across * (length * 0.17) + Vector3.UP * 1.2
		var aim := (target_point - muzzle).normalized()
		Effects.muzzle(scene, muzzle, aim)
		var jitter := Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))
		Effects.impact(scene, target_point + jitter, false)
	Sfx.play_at(SHOT_SOUND, unit.global_position + Vector3.UP * 2.0)


static func pick_target(unit: Unit, aim_point: Vector3, attack: Attack, side_only: bool) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for group: String in ["units", "buildings"]:
		for node in unit.get_tree().get_nodes_in_group(group):
			var target := node as Node3D
			var owner_player := int(target.get("player"))
			if not GameConfig.is_enemy(unit.player, owner_player) or not bool(target.call("is_targetable")):
				continue
			if target.global_position.distance_to(unit.global_position) > attack.reach:
				continue
			if side_only and not abeam(unit, target.global_position):
				continue
			var distance := target.global_position.distance_to(aim_point)
			if distance < best_distance:
				best_distance = distance
				best = target
	return best
