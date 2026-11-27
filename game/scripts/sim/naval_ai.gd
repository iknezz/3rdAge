class_name NavalAI
extends RefCounted

const DOCK := "Dock"
const BOAT := "FishingBoat"
const DOCK_SETTLERS := 7
const DOCK_RANGE := 110.0
const DOCK_RETRY := 60.0
const DOCK_ANCHORS := 4
const DOCK_RINGS: Array[float] = [6.0, 9.0, 12.0, 16.0, 20.0, 25.0, 30.0, 36.0]
const DOCK_ANGLES := 24
const MIN_DOCK_REGION := 120
const FLEET_REGION := 1200
const FISH_FOR_DOCK := 3
const FISH_RANGE := 120.0
const BOATS_PER_AGE: Array[int] = [3, 5, 6, 6, 6]
const FLEET_PER_AGE: Array[int] = [0, 3, 4, 5, 6]
const FLEET_ATTACK_SIZE := 3
const BOATS_BEFORE_FLEET := 3
const DEFEND_RADIUS := 60.0
const STATION_OFFSET := 14.0
const STATION_SLACK := 10.0
const COAST_REACH_SHARE := 0.8
const WOOD_RESERVE := 150.0
const QUEUE_DEPTH := 2
const SKIPPED_WARSHIPS: Array[String] = ["Galleon"]

var ai: EnemyAI = null
var _plan: Dictionary = {}
var _retry := 0.0
var _random := RandomNumberGenerator.new()
var _mix := 0
var _last_was_boat := false


func setup(owner_ai: EnemyAI) -> void:
	ai = owner_ai
	_random.seed = 11 + owner_ai.player


func tick(home: Building, delta: float) -> void:
	_retry = maxf(_retry - delta, 0.0)
	var dock := _finished_dock()
	_command_boats()
	if dock == null:
		return
	_train(dock)
	_command_fleet(dock)


func wants_dock(settler_count: int) -> bool:
	if WaterGrid.current == null or not WaterGrid.current.has_water() or settler_count < DOCK_SETTLERS:
		return false
	if not Economy.buildings_for(ai.player).has(DOCK) or not ai.buildings(DOCK).is_empty():
		return false
	if Economy.age_problem(ai.player, DOCK) != "":
		return false
	return Economy.can_afford(ai.player, Economy.cost_of(AssetCache.unit(DOCK).get("proto", {})))


func place_dock(home: Building) -> bool:
	if _plan.is_empty() or not _still_valid(_plan):
		if _retry > 0.0:
			return false
		_plan = _find_dock_site(home)
		if _plan.is_empty():
			_retry = DOCK_RETRY
			return false
	var price := Economy.cost_of(AssetCache.unit(DOCK).get("proto", {}))
	if not Economy.spend(ai.player, price):
		return false
	var building: Building = ai.world.place_building(DOCK, _plan["spot"], ai.player, false, _plan["yaw"])
	if building == null:
		Economy.refund(ai.player, price)
		_plan = {}
		return false
	ai.note("build Dock at %s" % str((_plan["spot"] as Vector3).snapped(Vector3.ONE)))
	_plan = {}
	return true


func boats() -> Array:
	return _ships().filter(func(unit: Unit) -> bool: return unit.can_gather() and not _armed(unit))


func fleet() -> Array:
	return _ships().filter(func(unit: Unit) -> bool: return _armed(unit))


func _ships() -> Array:
	var result: Array = []
	for node in ai.get_tree().get_nodes_in_group("ships"):
		var unit := node as Unit
		if unit and unit.player == ai.player and unit.is_alive() and unit.controller is AIController:
			result.append(unit)
	return result


func _armed(unit: Unit) -> bool:
	var combat := unit.combat
	return combat.ranged != null or combat.long_range != null or combat.mortar != null or combat.broadside != null


func _finished_dock() -> Building:
	for building: Building in ai.buildings(DOCK):
		if building.is_complete():
			return building
	return null


func _is_fish(site: ResourceSite) -> bool:
	return site.types.has("AbstractFish") or site.unit_name.begins_with("Fish")


func _fish_near(point: Vector3, region: int, reach: float) -> Array:
	var grid := WaterGrid.current
	var result: Array = []
	for node in ai.get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site == null or not _is_fish(site) or not site.is_available():
			continue
		if site.global_position.distance_to(point) > reach:
			continue
		if region >= 0 and grid.region_of(site.global_position) != region:
			continue
		result.append(site)
	result.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(point) < b.global_position.distance_to(point))
	return result


func _find_dock_site(home: Building) -> Dictionary:
	var grid := WaterGrid.current
	var origin := home.global_position
	var anchors: Array[Vector3] = []
	for site: ResourceSite in _fish_near(origin, -1, DOCK_RANGE):
		anchors.append(site.global_position)
	var open: Variant = grid.nearest_water(origin, int(DOCK_RANGE / WaterGrid.CELL))
	if open != null:
		anchors.append(open)
	var best: Dictionary = {}
	var checked_regions := {}
	for anchor: Vector3 in anchors:
		var region := grid.region_of(anchor)
		if region < 0 or checked_regions.has(region):
			continue
		checked_regions[region] = true
		if checked_regions.size() > DOCK_ANCHORS:
			break
		var fish := _fish_near(anchor, region, FISH_RANGE).size()
		if grid.region_size(region) < MIN_DOCK_REGION or (fish < FISH_FOR_DOCK and grid.region_size(region) < FLEET_REGION):
			continue
		for radius: float in DOCK_RINGS:
			for step in DOCK_ANGLES:
				var angle := TAU * step / DOCK_ANGLES
				var point := anchor + Vector3(cos(angle), 0.0, sin(angle)) * radius
				point = Vector3(snappedf(point.x, GameConfig.BUILD_SNAP), 0.0, snappedf(point.z, GameConfig.BUILD_SNAP))
				point.y = WorldMap.height(point.x, point.z)
				var distance := point.distance_to(origin)
				if distance > DOCK_RANGE or (not best.is_empty() and distance >= float(best["distance"])):
					continue
				var yaw := _facing_water(point)
				if Placement.problem(ai.world, DOCK, point, yaw, ai.player, false) == "" and grid.connected(point, anchor):
					best = {"spot": point, "yaw": yaw, "region": region, "distance": distance}
	return best


func _still_valid(plan: Dictionary) -> bool:
	return Placement.problem(ai.world, DOCK, plan["spot"], plan["yaw"], ai.player, false) == ""


func _facing_water(point: Vector3) -> float:
	var water: Variant = WaterGrid.current.nearest_water(point, 8)
	if water == null:
		return 0.0
	var direction := (water as Vector3) - point
	direction.y = 0.0
	if direction.length() < 0.01:
		return 0.0
	return atan2(-direction.x, -direction.z)


func _train(dock: Building) -> void:
	if dock.queue.size() >= QUEUE_DEPTH:
		return
	var grid := WaterGrid.current
	var region := grid.region_of(dock.global_position)
	var age := clampi(Economy.age(ai.player), 0, BOATS_PER_AGE.size() - 1)
	var boat_count := boats().size() + dock.queue.count(BOAT)
	var queued_warships := dock.queue.filter(func(name: String) -> bool: return name != BOAT).size()
	var boats_wanted := dock.trains.has(BOAT) and boat_count < BOATS_PER_AGE[age] and not _fish_near(dock.global_position, region, FISH_RANGE).is_empty()
	var warships_wanted := grid.region_size(region) >= FLEET_REGION and fleet().size() + queued_warships < FLEET_PER_AGE[age]
	if warships_wanted and (not boats_wanted or (boat_count >= BOATS_BEFORE_FLEET and _last_was_boat)):
		var choice := _warship_choice(dock)
		if choice != "" and dock.train(choice) == "":
			ai.note("train %s" % choice)
			_last_was_boat = false
			return
	if boats_wanted and dock.train(BOAT) == "":
		ai.note("train %s" % BOAT)
		_last_was_boat = true


func _warship_choice(dock: Building) -> String:
	var options: Array[String] = []
	var fallback: Array[String] = []
	for name: String in dock.trains:
		if name == BOAT or Economy.age_problem(ai.player, name) != "":
			continue
		var price := dock.train_cost(name)
		if not Economy.can_afford(ai.player, price) or Economy.amount(ai.player, "Wood") < float(price.get("Wood", 0.0)) + WOOD_RESERVE:
			continue
		if SKIPPED_WARSHIPS.has(name):
			fallback.append(name)
		else:
			options.append(name)
	if options.is_empty():
		options = fallback
	if options.is_empty():
		return ""
	_mix += 1
	return options[_mix % options.size()]


func _command_boats() -> void:
	for boat: Unit in boats():
		var controller := boat.controller as AIController
		if controller.current() != null:
			continue
		var grid := WaterGrid.current
		var fish := _fish_near(boat.global_position, grid.region_of(boat.global_position), INF)
		if not fish.is_empty():
			controller.command(Command.gather(fish[0]))


func _command_fleet(dock: Building) -> void:
	var ships := fleet()
	if ships.is_empty():
		return
	var grid := WaterGrid.current
	var region := grid.region_of(dock.global_position)
	var guarded: Array = [dock]
	guarded.append_array(boats())
	var at_sea: Array = []
	var threats: Array = []
	for node in ai.get_tree().get_nodes_in_group("ships"):
		var unit := node as Unit
		if unit == null or not GameConfig.is_enemy(ai.player, unit.player) or not unit.is_targetable():
			continue
		if grid.region_of(unit.global_position) != region:
			continue
		at_sea.append(unit)
		for friend: Node3D in guarded:
			if unit.global_position.distance_to(friend.global_position) <= DEFEND_RADIUS:
				threats.append(unit)
				break
	var target: Node3D = null
	if not threats.is_empty():
		target = ai.nearest(threats, dock.global_position)
	elif ships.size() >= FLEET_ATTACK_SIZE and not at_sea.is_empty():
		target = ai.nearest(at_sea, _centre(ships))
	elif ships.size() >= FLEET_ATTACK_SIZE and ai.attacking:
		target = _coastal_target(ships, region)
	var station := _station(dock)
	for ship: Unit in ships:
		var controller := ship.controller as AIController
		var order := controller.current()
		if target:
			var busy := order != null and order.kind == Command.Kind.ATTACK and is_instance_valid(order.target) and threats.has(order.target)
			if not busy and (order == null or order.kind != Command.Kind.ATTACK or not threats.is_empty()):
				controller.command(Command.attack(target))
		elif order == null and ship.global_position.distance_to(station) > STATION_SLACK:
			var spot: Variant = grid.nearest_water(station + Vector3(_random.randf_range(-6.0, 6.0), 0.0, _random.randf_range(-6.0, 6.0)), 6)
			if spot != null:
				controller.command(Command.move_to(spot))


func _centre(units: Array) -> Vector3:
	var total := Vector3.ZERO
	for unit: Node3D in units:
		total += unit.global_position
	return total / maxf(units.size(), 1.0)


func _reach(ships: Array) -> float:
	var best := 0.0
	for ship: Unit in ships:
		for attack: Attack in [ship.combat.ranged, ship.combat.long_range, ship.combat.mortar, ship.combat.broadside]:
			if attack:
				best = maxf(best, attack.reach)
	return best


func _coastal_target(ships: Array, region: int) -> Node3D:
	var grid := WaterGrid.current
	var reach := _reach(ships) * COAST_REACH_SHARE
	var best: Building = null
	var best_distance := INF
	var centre := _centre(ships)
	for node in ai.get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or not GameConfig.is_enemy(ai.player, building.player) or not building.is_targetable():
			continue
		var water: Variant = grid.nearest_water(building.global_position, int(ceil((reach + building.radius) / WaterGrid.CELL)))
		if water == null or grid.region_of(water) != region:
			continue
		if (water as Vector3).distance_to(Vector3(building.global_position.x, 0.0, building.global_position.z)) - building.radius > reach:
			continue
		var distance := building.global_position.distance_to(centre)
		if distance < best_distance:
			best_distance = distance
			best = building
	return best


func _station(dock: Building) -> Vector3:
	var grid := WaterGrid.current
	var water: Variant = grid.nearest_water(dock.global_position, 10)
	if water == null:
		return dock.global_position
	var outward := (water as Vector3) - Vector3(dock.global_position.x, 0.0, dock.global_position.z)
	outward.y = 0.0
	outward = outward.normalized() if outward.length() > 0.01 else Vector3.FORWARD
	var further: Variant = grid.nearest_water((water as Vector3) + outward * STATION_OFFSET, 6)
	return further if further != null else water
