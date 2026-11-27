class_name AIController
extends UnitController

const ARRIVE_DISTANCE := 0.4
const FOLLOW_DISTANCE := 2.5
const SLOT_ARRIVE := 0.7
const FOLLOW_RUN_DISTANCE := 4.0
const FOLLOW_ENGAGE_DISTANCE := 3.0
const LEADER_RUNNING_FACTOR := 1.1
const CHARGE_STEER_DISTANCE := 3.0
const SQUARE_CORNER := 1.42
const STUCK_RADIUS := 3.0
const STUCK_TIME := 1.5
const GIVE_UP_RADIUS := 6.0
const GIVE_UP_TIME := 3.0
const PROGRESS_STEP := 0.05
const MELEE_SWITCH_MARGIN := 0.4
const RANGE_MARGIN := 0.9

var queue: Array[Command] = []
var _tracked: Command = null
var _best_distance := INF
var _stalled := 0.0
var _think := 0.0
var _spotted: Unit = null


func attach(owner_unit: Unit) -> void:
	super(owner_unit)
	_think = randf() * GameConfig.AI_THINK_INTERVAL


func command(order: Command, append := false) -> void:
	if not append:
		queue.clear()
	queue.append(order)


func is_idle() -> bool:
	return queue.is_empty() or (current().kind == Command.Kind.HOLD and _spotted == null)


func current() -> Command:
	return queue[0] if not queue.is_empty() else null


func intent(delta: float) -> UnitIntent:
	var result := UnitIntent.new()
	if unit == null:
		return result
	_think -= delta
	if _think <= 0.0:
		_think += GameConfig.AI_THINK_INTERVAL
		_spotted = _nearest_enemy() if unit.aggressive else null
	if not is_instance_valid(_spotted) or not _spotted.is_targetable():
		_spotted = null
	var order := current()
	if order == null:
		if _spotted:
			command(Command.attack(_spotted, true))
			order = current()
		else:
			return result
	var live: Node3D = order.target if is_instance_valid(order.target) else null
	match order.kind:
		Command.Kind.MOVE_TO:
			_move_intent(order, delta, result)
		Command.Kind.FOLLOW:
			var leader := live as Unit
			if live == null or (leader and leader.life == Unit.Life.DEAD):
				queue.pop_front()
			else:
				_follow_intent(order, result)
		Command.Kind.ATTACK:
			if live is Building:
				var structure := live as Building
				if not structure.is_targetable():
					queue.pop_front()
				elif _spotted and unit.aggressive:
					queue.push_front(Command.attack(_spotted, true))
				elif unit.naval:
					_naval_attack(structure, true, result)
				else:
					_raze_intent(structure, result)
			else:
				var victim := live as Unit
				if victim == null or not victim.is_targetable():
					queue.pop_front()
				else:
					_attack_intent(victim, true, result)
		Command.Kind.HOLD:
			if _spotted:
				_attack_intent(_spotted, false, result)
			elif order.facing != Vector3.ZERO:
				result.face = order.facing
		Command.Kind.GATHER:
			var site := live as ResourceSite
			if site == null or not site.is_available() or not _can_reach(site):
				site = _next_site(order)
				order.target = site
			if site == null:
				queue.pop_front()
			else:
				order.position = site.global_position
				_work_intent(site, site.radius, site.work_anim(), result)
		Command.Kind.BUILD:
			var building := live as Building
			if building == null or building.is_complete() or not building.is_targetable():
				queue.pop_front()
			else:
				_work_intent(building, building.radius * SQUARE_CORNER, GameConfig.BUILD_ANIM, result)
		Command.Kind.CHARGE:
			var victim := live as Unit
			if victim == null or not victim.is_targetable():
				victim = _nearest_enemy()
				order.target = victim
			if victim == null:
				queue.pop_front()
			else:
				_charge_intent(victim, result)
	return result


func _raze_intent(structure: Building, result: UnitIntent) -> void:
	var combat := unit.combat
	var offset := structure.global_position - unit.global_position
	offset.y = 0.0
	if combat.siege == null or not combat.in_raze_reach(structure):
		var side := -offset.normalized() if offset.length() > 0.01 else Vector3.FORWARD
		result.move = unit.steer_towards(structure.global_position + side * (structure.radius * SQUARE_CORNER + GameConfig.WORK_APPROACH))
		return
	if offset.length() > 0.01:
		result.face = offset.normalized()
	if combat.can_attack(combat.siege) and _facing(offset):
		result.attack = UnitIntent.AttackKind.SIEGE
		result.target_building = structure
		result.aim_point = structure.chest_position()


func _work_intent(target: Node3D, radius: float, anim_name: String, result: UnitIntent) -> void:
	var offset := target.global_position - unit.global_position
	offset.y = 0.0
	if offset.length() - radius > GameConfig.WORK_REACH:
		var side := -offset.normalized() if offset.length() > 0.01 else Vector3.FORWARD
		result.move = unit.steer_towards(target.global_position + side * (radius + GameConfig.WORK_APPROACH))
		return
	if offset.length() > 0.01:
		result.face = offset.normalized()
	result.work_target = target
	result.work_anim = anim_name


func _next_site(order: Command) -> ResourceSite:
	var best: ResourceSite = null
	var best_distance := GameConfig.GATHER_SEARCH
	for node in unit.get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site == null or not site.is_available() or site.kind != order.resource_kind or not _can_reach(site):
			continue
		var distance := site.global_position.distance_to(order.position)
		if distance < best_distance:
			best = site
			best_distance = distance
	return best


func _can_reach(site: ResourceSite) -> bool:
	if unit.gather_rate_for(site) <= 0.0:
		return false
	if unit.naval:
		return WaterGrid.current != null and WaterGrid.current.connected(unit.global_position, site.global_position)
	return true


func _follow_intent(order: Command, result: UnitIntent) -> void:
	var leader := order.target
	var goal := leader.global_position
	var arrive := FOLLOW_DISTANCE
	var yaw := Basis(Vector3.UP, leader.global_rotation.y)
	if order.use_offset:
		goal += yaw * order.offset
		arrive = SLOT_ARRIVE
	var offset := goal - unit.global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance <= FOLLOW_ENGAGE_DISTANCE and _spotted and unit.combat.ranged:
		if _spotted.global_position.distance_to(unit.global_position) <= unit.combat.ranged.reach:
			_attack_intent(_spotted, false, result)
			return
	if distance > arrive:
		result.move = unit.steer_towards(goal)
		var leader_unit := leader as Unit
		var leader_running := leader_unit != null and leader_unit.horizontal_speed() > leader_unit.walk_speed * LEADER_RUNNING_FACTOR
		result.run = distance > FOLLOW_RUN_DISTANCE or leader_running
	elif order.use_offset:
		result.face = -yaw.z


func _charge_intent(victim: Unit, result: UnitIntent) -> void:
	var combat := unit.combat
	if combat.melee == null:
		_attack_intent(victim, true, result)
		return
	var offset := victim.global_position - unit.global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > 0.01:
		result.face = offset.normalized()
	if distance > combat.melee.reach * RANGE_MARGIN:
		result.move = unit.steer_towards(victim.global_position) if distance > CHARGE_STEER_DISTANCE else offset.normalized()
		result.run = true
	if distance <= combat.melee.reach + MELEE_SWITCH_MARGIN and combat.can_attack(combat.melee) and _facing(offset):
		result.attack = UnitIntent.AttackKind.MELEE
		result.target = victim
		result.aim_point = victim.chest_position()
		result.spread = GameConfig.AI_SPREAD


func _move_intent(order: Command, delta: float, result: UnitIntent) -> void:
	var offset := order.position - unit.global_position
	offset.y = 0.0
	var distance := offset.length()
	if order != _tracked:
		_tracked = order
		_best_distance = INF
		_stalled = 0.0
	if distance < _best_distance - PROGRESS_STEP:
		_best_distance = distance
		_stalled = 0.0
	else:
		_stalled += delta
	var stuck := (distance <= STUCK_RADIUS and _stalled >= STUCK_TIME) or (distance <= GIVE_UP_RADIUS and _stalled >= GIVE_UP_TIME)
	if distance <= ARRIVE_DISTANCE or stuck:
		queue.pop_front()
	else:
		result.move = unit.steer_towards(order.position)
		result.run = order.run


func _naval_attack(target: Node3D, chase: bool, result: UnitIntent) -> void:
	var offset := target.global_position - unit.global_position
	offset.y = 0.0
	var distance := offset.length()
	var attack := Naval.choose_attack(unit, distance)
	if attack == null:
		return
	unit.combat.naval_choice = attack
	if distance > attack.reach * 0.95:
		if chase:
			result.move = unit.steer_towards(target.global_position)
		return
	if Naval.is_side_attack(attack):
		result.face = Naval.broadside_heading(unit, target.global_position)
		if not Naval.abeam(unit, target.global_position):
			return
	elif offset.length() > 0.01:
		result.face = offset.normalized()
	if unit.combat.can_attack(attack):
		result.attack = UnitIntent.AttackKind.RANGED
		result.target = target as Unit
		result.target_building = target as Building
		result.aim_point = target.global_position


func _attack_intent(victim: Unit, chase: bool, result: UnitIntent) -> void:
	if unit.naval:
		_naval_attack(victim, chase, result)
		return
	var offset := victim.global_position - unit.global_position
	offset.y = 0.0
	var distance := offset.length()
	var combat := unit.combat
	var chosen: Attack = null
	var kind := UnitIntent.AttackKind.NONE
	if combat.melee and distance <= combat.melee.reach + MELEE_SWITCH_MARGIN:
		chosen = combat.melee
		kind = UnitIntent.AttackKind.MELEE
	elif combat.ranged and distance <= combat.ranged.reach:
		chosen = combat.ranged
		kind = UnitIntent.AttackKind.RANGED
	if chosen == null:
		if chase:
			result.move = unit.steer_towards(victim.global_position)
		return
	if offset.length() > 0.01:
		result.face = offset.normalized()
	if distance > chosen.reach * RANGE_MARGIN and chase and kind == UnitIntent.AttackKind.MELEE:
		result.move = offset.normalized()
	if combat.can_attack(chosen) and _facing(offset):
		result.attack = kind
		result.target = victim
		result.aim_point = victim.chest_position()
		result.spread = GameConfig.AI_SPREAD


func _facing(offset: Vector3) -> bool:
	if offset.length() < 0.01:
		return true
	return (-unit.global_basis.z).dot(offset.normalized()) > 0.9


func _nearest_enemy() -> Unit:
	var best: Unit = null
	var best_distance := unit.line_of_sight
	for node in unit.get_tree().get_nodes_in_group("units"):
		var other := node as Unit
		if other == null or not GameConfig.is_enemy(unit.player, other.player) or not other.is_targetable():
			continue
		var distance := other.global_position.distance_to(unit.global_position)
		if distance <= best_distance:
			best = other
			best_distance = distance
	return best
