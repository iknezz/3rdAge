class_name DirectController
extends UnitController

var aim_yaw := 0.0
var aim_pitch := 0.0
var aim_point := Vector3.ZERO
var face_aim := false
var aiming := false
var pitch_min := deg_to_rad(-80.0)
var pitch_max := deg_to_rad(70.0)
var scripted_move := Vector2.ZERO
var scripted_run := false
var scripted_attack := false
var scripted_aiming := false
var input_locked := false
var fire_hold := 0.0
var attack_locked := false
var crosshair_building: Building = null


func attach(owner_unit: Unit) -> void:
	super(owner_unit)
	aim_yaw = owner_unit.rotation.y


func look(relative: Vector2) -> void:
	if input_locked:
		return
	aim_yaw = wrapf(aim_yaw - relative.x * GameConfig.MOUSE_SENSITIVITY, -PI, PI)
	aim_pitch = clampf(aim_pitch - relative.y * GameConfig.MOUSE_SENSITIVITY, pitch_min, pitch_max)


func set_pitch_limits(minimum_degrees: float, maximum_degrees: float) -> void:
	pitch_min = deg_to_rad(minimum_degrees)
	pitch_max = deg_to_rad(maximum_degrees)
	aim_pitch = clampf(aim_pitch, pitch_min, pitch_max)


func aim_basis() -> Basis:
	return Basis.from_euler(Vector3(aim_pitch, aim_yaw, 0.0))


func select_weapon(ranged: bool) -> void:
	if unit and (unit.combat.ranged if ranged else unit.combat.melee):
		unit.combat.use_ranged = ranged


func holding_ready() -> bool:
	return face_aim or aiming or fire_hold > 0.0


func intent(delta: float) -> UnitIntent:
	fire_hold = maxf(0.0, fire_hold - delta)
	var keyboard := not GameConfig.ignore_player_input
	var captured := keyboard and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var input := scripted_move
	if input == Vector2.ZERO and keyboard:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw := Basis(Vector3.UP, aim_yaw)
	var result := UnitIntent.new()
	result.move = (yaw * Vector3(input.x, 0.0, input.y)).limit_length(1.0)
	result.run = scripted_run or (keyboard and Input.is_action_pressed("run"))
	aiming = scripted_aiming or (captured and not input_locked and not attack_locked and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	if aiming:
		result.run = false
	if holding_ready():
		result.face = -yaw.z
		result.turn_fast = true
	if unit:
		unit.combat.retarget(aim_point)
	var wants_attack := scripted_attack or (captured and not input_locked and not attack_locked and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var structure := crosshair_building
	if wants_attack and unit and is_instance_valid(structure) and structure.player != unit.player and structure.is_targetable() \
			and unit.combat.in_raze_reach(structure) and unit.combat.can_attack(unit.combat.siege):
		result.attack = UnitIntent.AttackKind.SIEGE
		result.target_building = structure
		result.aim_point = structure.chest_position()
		result.face = -yaw.z
		result.turn_fast = true
		fire_hold = GameConfig.FIRE_FACE_HOLD
		return result
	if wants_attack and unit and unit.combat.can_attack():
		var attack := unit.combat.current()
		if attack:
			if not attack.ranged and unit.visual:
				unit.visual.cancel_upper_action()
			result.attack = UnitIntent.AttackKind.RANGED if attack.ranged else UnitIntent.AttackKind.MELEE
			result.aim_point = aim_point
			result.face = -yaw.z
			result.turn_fast = true
			fire_hold = GameConfig.FIRE_FACE_HOLD
			var moving := unit.horizontal_speed() > 0.5
			result.spread = GameConfig.SPREAD_MOVING if moving else GameConfig.SPREAD_STANDING
			if aiming:
				result.spread *= GameConfig.SPREAD_AIMING_FACTOR
	return result
