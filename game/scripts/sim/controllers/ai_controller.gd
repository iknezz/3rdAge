class_name AIController
extends UnitController

const ARRIVE_DISTANCE := 0.4
const FOLLOW_DISTANCE := 2.5
const SLOT_ARRIVE := 0.7
const FOLLOW_RUN_DISTANCE := 4.0
const FOLLOW_ENGAGE_DISTANCE := 3.0
const CHARGE_STEER_DISTANCE := 3.0
const SQUARE_CORNER := 1.42
const STUCK_RADIUS := 3.0
const STUCK_TIME := 1.5
const GIVE_UP_RADIUS := 6.0
const GIVE_UP_TIME := 3.0
const PROGRESS_STEP := 0.05
const MELEE_SWITCH_MARGIN := 0.4
const RANGE_MARGIN := 0.9
const GATHER_STUCK_TIME := 2.5
const GATHER_SHORT_TIME := 0.25
const GATHER_REACH_SLACK := 0.15
const WORK_SLACK := 0.6
const GATHER_RETRIES := 4
const GATHER_RETRY_MS := 1500

var queue: Array[Command] = []
var _tracked: Command = null
var _best_distance := INF
var _stalled := 0.0
var _think := 0.0
var _spotted: Unit = null
var _spotted_building: Building = null
var _gather_site: ResourceSite = null
var _gather_slot := -1
var _gather_direct := false
var _gather_best := INF
var _gather_stalled := 0.0
var _gather_short := 0.0
var _working_at: ResourceSite = null
var _gather_fresh := false
const PATH_FOR_GOAL := 0.3
const DANCE_PULL := 1.5
const BUILD_SEARCH := 40.0
const FOLLOW_PULL := 0.8
const FOLLOW_MOVING := 0.3
const FOLLOW_CORRECTION := 0.35
const FOLLOW_CORRECTION_MIN := 0.6
const FOLLOW_MIN_PACE := 0.6
const FOLLOW_PATH_BEND := 0.7
const SLOT_RECHECK := 1.0
const SLOT_RECHECK_SHARE := 0.25
const THINK_KEEP := 2
var _think_kept := 0
const SLOT_STEER_SKIP := 3
var _slot_order: Command = null
var _slot_goal := Vector3.INF
var _slot_fix := Vector3.ZERO
var _slot_steer := Vector3.ZERO
var _slot_steer_wait := 0
var _avoid_site: ResourceSite = null
var _avoid_spots: Dictionary = {}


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
	var thought := false
	if _think <= 0.0:
		_think += GameConfig.AI_THINK_INTERVAL
		if not unit.aggressive:
			_spotted = null
		elif _think_kept < THINK_KEEP and is_instance_valid(_spotted) and _spotted.is_targetable() and _spotted.global_position.distance_squared_to(unit.global_position) <= unit.line_of_sight * unit.line_of_sight:
			_think_kept += 1
		else:
			_think_kept = 0
			_spotted = _nearest_enemy()
		var plan := current()
		var looking := plan == null or (plan.kind == Command.Kind.MOVE_TO and plan.engage)
		_spotted_building = _nearest_enemy_building() if _spotted == null and looking and raids() else null
		thought = true
	if not is_instance_valid(_spotted) or not _spotted.is_targetable():
		_spotted = null
	if not is_instance_valid(_spotted_building) or not _spotted_building.is_targetable():
		_spotted_building = null
	var order := current()
	if thought:
		_seek_patient(order)
		order = current()
	if order == null:
		if _spotted:
			command(Command.attack(_spotted, true))
			order = current()
		elif _spotted_building:
			command(Command.attack(_spotted_building, true))
			order = current()
		else:
			return result
	var live: Node3D = order.target if is_instance_valid(order.target) else null
	match order.kind:
		Command.Kind.MOVE_TO:
			if order.engage and raids() and (_spotted or _spotted_building):
				queue.push_front(Command.attack(_spotted if _spotted else _spotted_building, true))
			else:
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
			if site and (order.skipped.has(site.get_instance_id()) or not site.is_available() or not _can_reach(site)):
				site = null
			if site == null:
				site = _next_site(order)
				order.target = site
			if site == null and not order.skipped.is_empty() and order.retries < GATHER_RETRIES:
				result.move = Vector3.ZERO
				if order.retry_at == 0:
					order.retry_at = Time.get_ticks_msec() + GATHER_RETRY_MS
				elif Time.get_ticks_msec() >= order.retry_at:
					order.retry_at = 0
					order.retries += 1
					order.skipped.clear()
					_avoid_spots.clear()
			elif site == null:
				queue.pop_front()
			else:
				order.position = site.global_position
				if unit.naval:
					_work_intent(site, site.radius, site.work_anim(), result)
				elif not _gather_intent(order, site, delta, result):
					order.skipped[site.get_instance_id()] = true
					order.target = null
					result.move = Vector3.ZERO
		Command.Kind.BUILD:
			var building := live as Building
			if building and building.player == unit.player and building.needs_repair() and building.is_targetable() and unit.can_build():
				_work_intent(building, building.radius * SQUARE_CORNER, GameConfig.BUILD_ANIM, result)
			elif building and building.is_complete() and building.is_targetable() and queue.size() == 1 and unit.can_gather() 					and building.player == unit.player and is_instance_valid(building.field_site) and unit.gather_rate_for(building.field_site) > 0.0:
				queue[0] = Command.gather(building.field_site)
			elif building == null or building.is_complete() or not building.is_targetable():
				var unfinished := _next_unfinished(order.position) if queue.size() == 1 and building and building.is_complete() else null
				if unfinished:
					queue[0] = Command.build(unfinished)
				else:
					queue.pop_front()
			else:
				_work_intent(building, building.radius * SQUARE_CORNER, GameConfig.BUILD_ANIM, result)
		Command.Kind.HEAL:
			var patient := live as Unit
			if patient == null or not unit.can_heal() or not unit.heals(patient):
				queue.pop_front()
			else:
				_heal_intent(patient, result)
		Command.Kind.CHARGE:
			var victim := live as Unit
			if victim == null or not victim.is_targetable():
				victim = _nearest_enemy()
				order.target = victim
			if victim == null:
				queue.pop_front()
			else:
				_charge_intent(victim, result)
		Command.Kind.FIGHT:
			_fight_intent(order, live, result)
	return result


func _fight_intent(order: Command, live: Node3D, result: UnitIntent) -> void:
	var structure := live as Building
	if structure and not structure.is_targetable():
		structure = null
	var victim := live as Unit
	if victim and not victim.is_targetable():
		victim = null
	if victim == null and structure == null:
		order.target = _spotted
		victim = _spotted
	elif victim == null and _spotted:
		victim = _spotted
	if victim:
		_attack_intent(victim, true, result)
	elif structure and unit.naval:
		_naval_attack(structure, true, result)
	elif structure:
		_raze_intent(structure, result)


func _seek_patient(order: Command) -> void:
	if not unit.can_heal() or (order != null and order.kind != Command.Kind.HOLD):
		return
	var patient := _nearest_patient()
	if patient:
		queue.push_front(Command.heal(patient, true))


func _nearest_patient() -> Unit:
	var best: Unit = null
	var best_distance := maxf(unit.line_of_sight, unit.heal_range)
	for node: Variant in UnitGrid.near(unit.get_tree(), unit.global_position, best_distance):
		if not is_instance_valid(node):
			continue
		var other := node as Unit
		if other == null or not unit.heals(other):
			continue
		var distance := other.global_position.distance_to(unit.global_position)
		if distance <= best_distance:
			best = other
			best_distance = distance
	return best


func _heal_intent(patient: Unit, result: UnitIntent) -> void:
	var offset := patient.global_position - unit.global_position
	offset.y = 0.0
	if offset.length() > unit.heal_range * RANGE_MARGIN:
		result.move = unit.steer_towards(patient.global_position)
		return
	if offset.length() > 0.01:
		result.face = offset.normalized()
	result.work_target = patient
	result.work_anim = Unit.HEAL_ACTION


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
	var gap := offset.length() - radius
	if gap > GameConfig.WORK_REACH and (gap > GameConfig.WORK_REACH + WORK_SLACK or unit.naval or not unit.agent.is_navigation_finished()):
		var side := -offset.normalized() if offset.length() > 0.01 else Vector3.FORWARD
		result.move = unit.steer_towards(target.global_position + side * (radius + GameConfig.WORK_APPROACH))
		return
	if offset.length() > 0.01:
		result.face = offset.normalized()
	result.work_target = target
	result.work_anim = anim_name


func _gather_intent(order: Command, site: ResourceSite, delta: float, result: UnitIntent) -> bool:
	var field := site as FieldSite
	var slot := -1
	var shooting := field == null and site.needs_kill() and unit.hunt_reach > GameConfig.WORK_REACH
	if _avoid_site != site:
		_avoid_site = site
		_avoid_spots.clear()
	if field:
		slot = field.claim(unit, _avoid_spots)
		if slot < 0:
			return false
	elif not shooting:
		slot = site.claim_spot(unit, _avoid_spots)
		if slot < 0:
			return false
	if site != _gather_site or slot != _gather_slot:
		_gather_site = site
		_gather_slot = slot
		_gather_fresh = true
		_gather_direct = false
		_gather_best = INF
		_gather_stalled = 0.0
		_gather_short = 0.0
	var spot := field.slot_position(slot) if field else site.global_position
	var edge := 0.0 if field else site.radius
	var reach := FieldSite.SLOT_REACH if field else GameConfig.WORK_REACH
	var offset := spot - unit.global_position
	offset.y = 0.0
	if shooting:
		reach = unit.hunt_reach
	var stand := site.spot_position(slot) if field == null and slot >= 0 else Vector3.INF
	var slack := WORK_SLACK if _working_at == site else 0.0
	var at_stand := stand != Vector3.INF and Vector2(stand.x - unit.global_position.x, stand.z - unit.global_position.z).length() <= SLOT_ARRIVE + slack
	if offset.length() - edge <= reach + slack or at_stand:
		_working_at = site
		order.skipped.clear()
		order.retries = 0
		_gather_best = INF
		_gather_stalled = 0.0
		_gather_short = 0.0
		if field:
			result.face = field.slot_facing(slot)
			if field.is_dance():
				var chase := field.slot_position(slot) - unit.global_position
				chase.y = 0.0
				var pace := field.slot_speed(slot) + chase.length() * DANCE_PULL
				result.move = chase.normalized() * clampf(pace / maxf(unit.walk_speed, 0.1), 0.0, 1.0) if chase.length() > 0.05 else Vector3.ZERO
		elif offset.length() > 0.01:
			result.face = offset.normalized()
		result.work_target = site
		result.work_anim = "" if shooting else site.work_anim()
		return true
	_working_at = null
	var side := -offset.normalized() if offset.length() > 0.01 else Vector3.FORWARD
	var goal := spot if field or _gather_direct else spot + side * (edge + GameConfig.WORK_APPROACH)
	if stand != Vector3.INF:
		goal = stand
	if _gather_fresh:
		_gather_fresh = false
		unit.agent.target_position = Vector3(goal.x, unit.global_position.y, goal.z)
	result.move = unit.steer_towards(goal)
	if field == null and site.needs_kill() and unit.hunt_reach > 0.0:
		_gather_best = INF
		_gather_stalled = 0.0
		_gather_short = 0.0
		return true
	var left := _path_left(offset.length() - edge)
	if left < _gather_best - PROGRESS_STEP:
		_gather_best = left
		_gather_stalled = 0.0
	else:
		_gather_stalled += delta
	var moving := field != null and field.is_dance()
	var short := false if moving else (_path_falls_short(stand, 0.0, SLOT_ARRIVE, goal) if stand != Vector3.INF else _path_falls_short(spot, edge, reach, goal))
	if short:
		_gather_short += delta
		if _gather_short >= GATHER_SHORT_TIME:
			if field:
				field.block(slot)
				_gather_slot = -1
				return true
			if stand != Vector3.INF:
				site.block_spot(slot)
				_gather_slot = -1
				return true
			if _gather_direct:
				return false
			_gather_direct = true
			_gather_short = 0.0
			_gather_best = INF
			_gather_stalled = 0.0
	else:
		_gather_short = 0.0
	if _gather_stalled >= GATHER_STUCK_TIME and field:
		_avoid_spots[slot] = true
		field.release(slot)
		_gather_slot = -1
		return true
	if _gather_stalled >= GATHER_STUCK_TIME and stand != Vector3.INF:
		_avoid_spots[slot] = true
		site.release_spot(slot)
		_gather_slot = -1
		return true
	return _gather_stalled < GATHER_STUCK_TIME


func _path_left(fallback: float) -> float:
	var path := unit.agent.get_current_navigation_path()
	var index := unit.agent.get_current_navigation_path_index()
	if path.is_empty() or index < 0 or index >= path.size():
		return fallback
	var here := unit.global_position
	var total := Vector2(path[index].x - here.x, path[index].z - here.z).length()
	for step in range(index, path.size() - 1):
		total += path[step].distance_to(path[step + 1])
	return total


func _path_falls_short(spot: Vector3, edge: float, reach: float, goal := Vector3.INF) -> bool:
	var path := unit.agent.get_current_navigation_path()
	if path.is_empty():
		return false
	if goal != Vector3.INF and Vector2(unit.agent.target_position.x - goal.x, unit.agent.target_position.z - goal.z).length() > PATH_FOR_GOAL:
		return false
	var end := path[path.size() - 1]
	var gap := Vector2(end.x - spot.x, end.z - spot.z).length() - edge
	return gap > reach + GATHER_REACH_SLACK


func _next_site(order: Command) -> ResourceSite:
	var best: ResourceSite = null
	var best_distance := GameConfig.GATHER_SEARCH
	for node in unit.get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site == null or site.kind != order.resource_kind:
			continue
		var distance := site.global_position.distance_to(order.position)
		if distance >= best_distance or order.skipped.has(site.get_instance_id()):
			continue
		if order.resource_family != "" and site.family() != order.resource_family:
			continue
		if not site.is_available() or not site.usable_by(unit.player) or not _can_reach(site):
			continue
		if not site is FieldSite and not site.needs_kill() and not unit.naval and not site.has_open_spot(unit):
			continue
		best = site
		best_distance = distance
	return best


func _next_unfinished(from: Vector3) -> Building:
	if not unit.can_build() or unit.is_wagon():
		return null
	var best: Building = null
	var best_distance := BUILD_SEARCH
	for node in unit.get_tree().get_nodes_in_group("buildings"):
		var other := node as Building
		if other == null or other.player != unit.player or other.is_complete() or not other.is_targetable():
			continue
		var distance := other.global_position.distance_to(from)
		if distance < best_distance:
			best = other
			best_distance = distance
	return best


func _can_reach(site: ResourceSite) -> bool:
	if unit.gather_rate_for(site) <= 0.0:
		return false
	var field := site as FieldSite
	if field and field.building.player != unit.player:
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
		var recheck := maxf(SLOT_RECHECK, goal.distance_to(unit.global_position) * SLOT_RECHECK_SHARE)
		if order != _slot_order or goal.distance_squared_to(_slot_goal) > recheck * recheck:
			_slot_order = order
			_slot_goal = goal
			_slot_fix = Vector3.ZERO
			var map := unit.agent.get_navigation_map()
			if NavigationServer3D.map_get_iteration_id(map) > 0:
				var reachable := NavigationServer3D.map_get_closest_point(map, goal)
				if Vector2(reachable.x - goal.x, reachable.z - goal.z).length() > SLOT_ARRIVE:
					_slot_fix = Vector3(reachable.x - goal.x, 0.0, reachable.z - goal.z)
		goal += _slot_fix
	var offset := goal - unit.global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance <= FOLLOW_ENGAGE_DISTANCE and _spotted and unit.combat.ranged:
		if _spotted.global_position.distance_to(unit.global_position) <= unit.combat.ranged.reach:
			_attack_intent(_spotted, false, result)
			return
	var leader_unit := leader as Unit
	var leader_velocity := Vector3(leader_unit.velocity.x, 0.0, leader_unit.velocity.z) if leader_unit else Vector3.ZERO
	var leader_moving := leader_velocity.length() > FOLLOW_MOVING
	if order.use_offset and leader_moving and distance <= FOLLOW_RUN_DISTANCE:
		var correction := (offset * FOLLOW_PULL).limit_length(maxf(leader_velocity.length() * FOLLOW_CORRECTION, FOLLOW_CORRECTION_MIN))
		var desired := leader_velocity + correction
		_slot_steer_wait -= 1
		if _slot_steer_wait < 0:
			_slot_steer_wait = SLOT_STEER_SKIP
			_slot_steer = unit.steer_towards(goal)
		var path := _slot_steer
		if distance > SLOT_ARRIVE and path != Vector3.ZERO and path.dot(desired.normalized()) < FOLLOW_PATH_BEND:
			desired = path * desired.length()
		var top := unit.run_speed if desired.length() > unit.walk_speed else unit.walk_speed
		result.move = desired.normalized() * clampf(desired.length() / maxf(top, 0.1), 0.0, 1.0)
		result.run = top > unit.walk_speed
	elif distance > arrive:
		var slack := 0.0 if order.use_offset else arrive
		var pace := maxf(leader_velocity.length() + maxf(distance - slack, 0.0) * FOLLOW_PULL, unit.walk_speed * FOLLOW_MIN_PACE)
		var running := distance > FOLLOW_RUN_DISTANCE or pace > unit.walk_speed
		var top := unit.run_speed if running else unit.walk_speed
		result.move = unit.steer_towards(goal) * clampf(pace / maxf(top, 0.1), 0.0, 1.0) if not running else unit.steer_towards(goal)
		result.run = running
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


func raids() -> bool:
	return unit.aggressive and not unit.naval and not unit.puppet and not unit.can_gather() and MatchSetup.is_bot(unit.player) and Victory.fights(unit)


func _nearest_enemy_building() -> Building:
	var best: Building = null
	var best_distance := unit.line_of_sight
	for node in unit.get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or not GameConfig.is_enemy(unit.player, building.player) or not building.is_targetable():
			continue
		var distance := building.global_position.distance_to(unit.global_position) - building.radius
		if distance <= best_distance:
			best = building
			best_distance = distance
	return best


func _nearest_enemy() -> Unit:
	var best: Unit = null
	var best_distance := unit.line_of_sight
	var here := unit.global_position
	var reach := best_distance * best_distance
	for other: Unit in UnitGrid.near_enemies(unit.get_tree(), unit.player, here, best_distance):
		var distance := other.global_position.distance_squared_to(here)
		if distance <= reach and other.is_targetable():
			best = other
			reach = distance
	return best
