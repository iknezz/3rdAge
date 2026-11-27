class_name EnemyAI
extends Node

signal wave_launched(target: Node3D, size: int)
signal decided(text: String)

const THINK_INTERVAL := 1.0
const GATHER_SHARE := {"Food": 0.5, "Wood": 0.3, "Gold": 0.2}
const SETTLER_TARGET := 14
const RESOURCE_RANGE := 70.0
const BUILDERS := 2
const HOUSE_MARGIN := 4
const BARRACKS_SETTLERS := 6
const SECOND_BARRACKS_SETTLERS := 12
const SECOND_BARRACKS_WOOD := 450.0
const MUSKETEER_SETTLERS := 10
const DEFEND_RADIUS := 40.0
const RALLY_DISTANCE := 14.0
const RALLY_SLACK := 6.0
const CHASE_LIMIT := 60.0
const BUILD_MIN_GAP := 7.0
const BUILD_MAX_DISTANCE := 45.0
const QUEUE_DEPTH := 2

var player := GameConfig.ENEMY_PLAYER
var world: Node3D = null
var first_wave := 240.0
var wave_interval := 150.0
var wave_size := 6
var waves := 0
var attacking := false
var log_lines: Array[String] = []
var _think := 0.0
var _wave_timer := 0.0
var _random := RandomNumberGenerator.new()


func setup(owner_world: Node3D, owner_player: int) -> void:
	world = owner_world
	player = owner_player
	_wave_timer = first_wave
	_random.seed = 7


func _physics_process(delta: float) -> void:
	_wave_timer -= delta
	_think -= delta
	if _think > 0.0:
		return
	_think = THINK_INTERVAL
	var home := home_building()
	if home == null:
		return
	var settlers := settlers()
	var army := army()
	_assign_gatherers(settlers, home)
	_construct(settlers, home)
	_train(settlers, home)
	_command_army(army, home)


func home_building() -> Building:
	var fallback: Building = null
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or building.player != player or not building.is_targetable():
			continue
		if building.unit_name == "TownCenter" and building.is_complete():
			return building
		fallback = building if fallback == null else fallback
	return fallback


func settlers() -> Array:
	return _own_units().filter(func(unit: Unit) -> bool: return unit.can_gather())


func army() -> Array:
	return _own_units().filter(func(unit: Unit) -> bool:
		return not unit.can_gather() and not unit.is_hero and (unit.combat.ranged != null or unit.combat.melee != null))


func buildings(unit_name := "") -> Array:
	var result: Array = []
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.is_targetable() and (unit_name == "" or building.unit_name == unit_name):
			result.append(building)
	return result


func _own_units() -> Array:
	var result: Array = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.is_alive() and not unit.is_dummy and unit.controller is AIController:
			result.append(unit)
	return result


func _note(text: String) -> void:
	log_lines.append(text)
	decided.emit(text)


func _assign_gatherers(workers: Array, home: Building) -> void:
	var counts := {"Food": 0, "Wood": 0, "Gold": 0}
	var idle: Array = []
	for unit: Unit in workers:
		var order := (unit.controller as AIController).current()
		if order == null:
			idle.append(unit)
		elif order.kind == Command.Kind.GATHER and counts.has(order.resource_kind):
			counts[order.resource_kind] += 1
	for unit: Unit in idle:
		var kinds := GATHER_SHARE.keys()
		kinds.sort_custom(func(a: String, b: String) -> bool:
			return GATHER_SHARE[a] * workers.size() - counts[a] > GATHER_SHARE[b] * workers.size() - counts[b])
		for kind: String in kinds:
			var site := _nearest_site(kind, home.global_position)
			if site:
				(unit.controller as AIController).command(Command.gather(site))
				counts[kind] += 1
				break


func _nearest_site(kind: String, to: Vector3) -> ResourceSite:
	var best: ResourceSite = null
	var best_distance := RESOURCE_RANGE
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site == null or site.kind != kind or not site.is_available():
			continue
		var distance := site.global_position.distance_to(to)
		if distance < best_distance:
			best = site
			best_distance = distance
	return best


func _construct(workers: Array, home: Building) -> void:
	var pending := buildings().filter(func(building: Building) -> bool: return not building.is_complete())
	for building: Building in pending:
		var builders := workers.filter(func(unit: Unit) -> bool:
			var order := (unit.controller as AIController).current()
			return order != null and order.kind == Command.Kind.BUILD and order.target == building)
		var helpers := workers.filter(func(unit: Unit) -> bool: return not builders.has(unit))
		helpers.sort_custom(func(a: Unit, b: Unit) -> bool:
			return a.global_position.distance_to(building.global_position) < b.global_position.distance_to(building.global_position))
		for unit: Unit in helpers.slice(0, maxi(0, BUILDERS - builders.size())):
			(unit.controller as AIController).queue.push_front(Command.build(building))
	if not pending.is_empty():
		return
	var wanted := ""
	var population := Economy.population(player)
	var cap := Economy.population_cap(player)
	var barracks := buildings("Barracks").size()
	if cap - population <= HOUSE_MARGIN and cap < Economy.POPULATION_LIMIT:
		wanted = "Manor"
	elif barracks == 0 and workers.size() >= BARRACKS_SETTLERS:
		wanted = "Barracks"
	elif barracks == 1 and workers.size() >= SECOND_BARRACKS_SETTLERS and Economy.amount(player, "Wood") >= SECOND_BARRACKS_WOOD:
		wanted = "Barracks"
	if wanted == "":
		return
	var price := Economy.cost_of(AssetCache.unit(wanted).get("proto", {}))
	if not Economy.can_afford(player, price):
		return
	var yaw := home.rotation.y
	var spot: Variant = Placement.find_spot(world, wanted, home.global_position, yaw, player,
		home.radius + Placement.footprint(wanted) + BUILD_MIN_GAP, BUILD_MAX_DISTANCE, _random)
	if spot == null:
		return
	if not Economy.spend(player, price):
		return
	var building: Building = world.place_building(wanted, spot, player, false, yaw)
	if building:
		_note("build %s at %s" % [wanted, str((spot as Vector3).snapped(Vector3.ONE))])
	else:
		Economy.refund(player, price)


func _train(workers: Array, home: Building) -> void:
	var queued := 0
	for building: Building in buildings():
		queued += building.queue.count("Settler")
	if home.trains.has("Settler") and home.queue.size() < QUEUE_DEPTH and workers.size() + queued < SETTLER_TARGET:
		if home.train("Settler") == "":
			_note("train Settler")
	for barracks: Building in buildings("Barracks"):
		if barracks.is_complete() and barracks.queue.size() < QUEUE_DEPTH and workers.size() >= MUSKETEER_SETTLERS:
			if barracks.train("Musketeer") == "":
				_note("train Musketeer")


func _command_army(soldiers: Array, home: Building) -> void:
	var intruders := _intruders(home)
	if not intruders.is_empty():
		for unit: Unit in soldiers:
			var ai := unit.controller as AIController
			var order := ai.current()
			if order == null or order.kind != Command.Kind.ATTACK or order.target is Building:
				ai.command(Command.attack(_nearest(intruders, unit.global_position), true))
		return
	if _wave_timer <= 0.0 and soldiers.size() >= wave_size:
		var target := _enemy_target(home.global_position)
		if target:
			for unit: Unit in soldiers:
				(unit.controller as AIController).command(Command.attack(target))
			_wave_timer = wave_interval
			waves += 1
			attacking = true
			_note("wave %d: %d soldiers attack %s" % [waves, soldiers.size(), target.name])
			wave_launched.emit(target, soldiers.size())
		return
	var rally := _rally_point(home)
	for unit: Unit in soldiers:
		var ai := unit.controller as AIController
		if ai.current() != null:
			continue
		if attacking and unit.global_position.distance_to(home.global_position) > CHASE_LIMIT:
			var next := _enemy_target(unit.global_position)
			if next:
				ai.command(Command.attack(next))
				continue
		if unit.global_position.distance_to(rally) > RALLY_SLACK:
			ai.command(Command.move_to(rally + Vector3(_random.randf_range(-3.0, 3.0), 0.0, _random.randf_range(-3.0, 3.0))))
	if attacking and soldiers.all(func(unit: Unit) -> bool: return unit.global_position.distance_to(home.global_position) < CHASE_LIMIT):
		attacking = false


func _intruders(home: Building) -> Array:
	var result: Array = []
	var ours := buildings()
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.player == player or unit.is_dummy or not unit.is_targetable():
			continue
		for building: Building in ours:
			if unit.global_position.distance_to(building.global_position) <= DEFEND_RADIUS:
				result.append(unit)
				break
	return result


func _nearest(candidates: Array, to: Vector3) -> Node3D:
	var best: Node3D = null
	for candidate: Node3D in candidates:
		if best == null or candidate.global_position.distance_to(to) < best.global_position.distance_to(to):
			best = candidate
	return best


func _enemy_target(from: Vector3) -> Node3D:
	var structures: Array = []
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player != player and building.player != 0 and building.is_targetable():
			structures.append(building)
	if not structures.is_empty():
		return _nearest(structures, from)
	var people: Array = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player != player and unit.player != 0 and not unit.is_dummy and unit.is_targetable():
			people.append(unit)
	return _nearest(people, from)


func _rally_point(home: Building) -> Vector3:
	var target := _enemy_target(home.global_position)
	var direction := Vector3.FORWARD
	if target:
		direction = target.global_position - home.global_position
		direction.y = 0.0
		direction = direction.normalized()
	return home.global_position + direction * (home.radius + RALLY_DISTANCE)
