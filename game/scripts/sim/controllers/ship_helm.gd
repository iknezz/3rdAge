class_name ShipHelm
extends DirectController

const THROTTLE_RATE := 0.5
const REVERSE := -0.3
const TURN := 0.7

var throttle := 0.0


func intent(delta: float) -> UnitIntent:
	var result := UnitIntent.new()
	if unit == null:
		return result
	var local := local_input()
	var input: Vector2 = local["move"]
	if input.y < -0.1:
		throttle = move_toward(throttle, 1.0, THROTTLE_RATE * delta)
	elif input.y > 0.1:
		throttle = move_toward(throttle, REVERSE, THROTTLE_RATE * delta)
	var forward := -unit.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var heading := forward.rotated(Vector3.UP, -input.x * TURN)
	result.steer = heading
	result.move = forward * throttle
	unit.combat.retarget(aim_point)
	if bool(local["attack"]):
		var choice := _choice()
		if choice and unit.combat.can_attack(choice):
			unit.combat.naval_choice = choice
			var target := Naval.pick_target(unit, aim_point, choice, Naval.is_side_attack(choice))
			result.attack = UnitIntent.AttackKind.RANGED
			result.target = target as Unit
			result.target_building = target as Building
			result.aim_point = target.global_position if target else aim_point
	if Input.is_action_just_pressed("broadside") and not input_locked and not GameConfig.ignore_player_input:
		unit.combat.fire_broadside(aim_point)
	return result


func _choice() -> Attack:
	var distance := Vector2(aim_point.x - unit.global_position.x, aim_point.z - unit.global_position.z).length()
	var combat := unit.combat
	if combat.ranged and Naval.is_side_attack(combat.ranged):
		return combat.ranged
	return Naval.choose_attack(unit, distance)


func side_hint() -> String:
	if unit == null:
		return ""
	var look := Basis(Vector3.UP, aim_yaw) * Vector3.FORWARD
	return "starboard" if look.dot(unit.global_basis.x) > 0.0 else "port"
