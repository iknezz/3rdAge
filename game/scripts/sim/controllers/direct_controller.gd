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
var scripted_torch := false
var input_locked := false
var fire_hold := 0.0
var attack_locked := false
var crosshair_building: Building = null
var remote := false
var hold_fire_until_release := false


func attach(owner_unit: Unit) -> void:
	super(owner_unit)
	aim_yaw = owner_unit.rotation.y


func look(relative: Vector2) -> void:
	if input_locked:
		return
	aim_yaw = wrapf(aim_yaw - relative.x * GameConfig.mouse_sensitivity, -PI, PI)
	aim_pitch = clampf(aim_pitch - relative.y * GameConfig.mouse_sensitivity, pitch_min, pitch_max)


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


func torch_target() -> Building:
	var structure := crosshair_building
	if unit and is_instance_valid(structure) and GameConfig.is_enemy(unit.player, structure.player) and structure.is_targetable() \
			and unit.combat.in_raze_reach(structure):
		return structure
	return null


func build_target() -> Building:
	var structure := crosshair_building
	if unit == null or not is_instance_valid(structure) or structure.player != unit.player or not structure.needs_work() or structure.dying:
		return null
	var offset := structure.global_position - unit.global_position
	offset.y = 0.0
	return structure if offset.length() - structure.radius * GameConfig.SQUARE_CORNER <= GameConfig.HERO_BUILD_REACH else null


func weapon_raised() -> bool:
	return aiming or fire_hold > 0.0


func local_input() -> Dictionary:
	var keyboard := not GameConfig.ignore_player_input and not GameConfig.controls_locked and not remote
	var captured := keyboard and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if hold_fire_until_release and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		hold_fire_until_release = false
	var fire_allowed := not hold_fire_until_release
	var input := scripted_move
	if input == Vector2.ZERO and keyboard and not input_locked:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return {
		"move": input,
		"run": scripted_run or (keyboard and Input.is_action_pressed("run")),
		"aiming": scripted_aiming or (captured and not input_locked and not attack_locked and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)),
		"attack": scripted_attack or (fire_allowed and captured and not input_locked and not attack_locked and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)),
		"torch": scripted_torch or (keyboard and not input_locked and not attack_locked and Input.is_action_pressed("torch")),
	}


func intent(delta: float) -> UnitIntent:
	fire_hold = maxf(0.0, fire_hold - delta)
	var local := local_input()
	var input: Vector2 = local["move"]
	var yaw := Basis(Vector3.UP, aim_yaw)
	var result := UnitIntent.new()
	result.move = (yaw * Vector3(input.x, 0.0, input.y)).limit_length(1.0)
	result.run = local["run"]
	aiming = local["aiming"]
	if aiming:
		result.run = false
	if holding_ready():
		result.face = -yaw.z
		result.turn_fast = true
	if unit:
		unit.combat.retarget(aim_point)
	var wants_attack: bool = local["attack"]
	var structure := crosshair_building
	if bool(local["torch"]) and unit and is_instance_valid(structure) and GameConfig.is_enemy(unit.player, structure.player) and structure.is_targetable() \
			and unit.combat.in_raze_reach(structure) and unit.combat.can_attack(unit.combat.siege):
		result.attack = UnitIntent.AttackKind.SIEGE
		result.target_building = structure
		result.aim_point = structure.chest_position()
		result.face = -yaw.z
		result.turn_fast = true
		fire_hold = GameConfig.FIRE_FACE_HOLD
		return result
	var site := build_target()
	if wants_attack and site:
		if input == Vector2.ZERO:
			var offset := site.global_position - unit.global_position
			offset.y = 0.0
			result.work_target = site
			result.work_anim = GameConfig.BUILD_ANIM
			if offset.length() > 0.01:
				result.face = offset.normalized()
			result.turn_fast = true
		return result
	if wants_attack and unit and unit.combat.can_attack():
		var attack := unit.combat.current()
		if attack:
			if not attack.ranged and unit.visual:
				unit.visual.cancel_upper_action()
				Net.unit_event(unit, "cancel_upper")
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
