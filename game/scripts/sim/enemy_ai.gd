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
const AGE_UP_SETTLERS := 12
const MILL_FOOD_THRESHOLD := 1200.0
const MILL_WOOD := 450.0
const STABLE_WOOD := 400.0
const SAVING_FOOD_SHARE := 0.8
const MARKET_SETTLERS := 10
const MARKET_WOOD := 350.0
const RESEARCH_RESERVE := 150.0
const RICH := 1500.0
const RESEARCH_INTERVAL := 5.0
const MAX_POSTS := 2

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
var _mix := 0
var navy := NavalAI.new()
var _research_timer := 0.0


func setup(owner_world: Node3D, owner_player: int) -> void:
	world = owner_world
	player = owner_player
	_wave_timer = first_wave
	_random.seed = 7
	navy.setup(self)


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
	_advance(settlers)
	_assign_gatherers(settlers, home)
	_construct(settlers, home)
	_train(settlers, home)
	_research(settlers, army)
	_ship()
	_use_wagons(home)
	navy.tick(home, THINK_INTERVAL)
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
	return _own_units().filter(func(unit: Unit) -> bool: return unit.can_gather() and not unit.naval)


func army() -> Array:
	return _own_units().filter(func(unit: Unit) -> bool:
		return not unit.can_gather() and not unit.is_hero and not unit.naval and (unit.combat.ranged != null or unit.combat.melee != null))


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


func note(text: String) -> void:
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
	var shares := GATHER_SHARE.duplicate()
	if _saving_for_age(workers):
		shares = {"Food": SAVING_FOOD_SHARE, "Wood": (1.0 - SAVING_FOOD_SHARE) * 0.6, "Gold": (1.0 - SAVING_FOOD_SHARE) * 0.4}
	if idle.is_empty():
		var surplus := ""
		var deficit := ""
		for kind: String in shares:
			var gap: float = counts[kind] - shares[kind] * workers.size()
			if gap >= 1.5 and (surplus == "" or gap > counts[surplus] - shares[surplus] * workers.size()):
				surplus = kind
			if gap <= -1.5 and (deficit == "" or gap < counts[deficit] - shares[deficit] * workers.size()):
				deficit = kind
		if surplus != "" and deficit != "":
			for unit: Unit in workers:
				var order := (unit.controller as AIController).current()
				if order and order.kind == Command.Kind.GATHER and order.resource_kind == surplus:
					var site := _nearest_site(deficit, home.global_position)
					if site:
						(unit.controller as AIController).command(Command.gather(site))
						counts[surplus] -= 1
						counts[deficit] += 1
					break
	for unit: Unit in idle:
		var kinds := shares.keys()
		kinds.sort_custom(func(a: String, b: String) -> bool:
			return shares[a] * workers.size() - counts[a] > shares[b] * workers.size() - counts[b])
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
		var field := site as FieldSite
		if field and (field.building.player != player or field.is_full()):
			continue
		var distance := site.global_position.distance_to(to)
		if distance < best_distance:
			best = site
			best_distance = distance
	return best


func _food_running_low(home: Building) -> bool:
	var left := 0.0
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and site.kind == "Food" and site.is_available() and site.global_position.distance_to(home.global_position) < RESOURCE_RANGE:
			left += minf(site.amount, MILL_FOOD_THRESHOLD)
	return left < MILL_FOOD_THRESHOLD


func _saving_for_age(workers: Array) -> bool:
	return Economy.age(player) == 0 and Economy.age_progress(player) < 0.0 and workers.size() >= AGE_UP_SETTLERS


func _advance(workers: Array) -> void:
	if _saving_for_age(workers) and Economy.start_age_up(player) == "":
		note("advance to the %s" % Economy.AGE_NAMES[Economy.age(player) + 1])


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
	var infantry := infantry_building()
	var barracks := buildings(infantry).size()
	var barracks_allowed := Economy.age_problem(player, infantry) == "" and Economy.limit_problem(player, infantry) == ""
	if cap - population <= HOUSE_MARGIN and cap < Economy.POPULATION_LIMIT:
		wanted = Economy.house_for(player)
	elif buildings("Mill").is_empty() and (Economy.amount(player, "Wood") >= MILL_WOOD or _food_running_low(home)):
		wanted = "Mill"
	elif navy.wants_dock(workers.size()) and navy.place_dock(home):
		return
	elif barracks_allowed and barracks == 0 and workers.size() >= BARRACKS_SETTLERS:
		wanted = infantry
	elif buildings("Market").is_empty() and Economy.buildings_for(player).has("Market") and workers.size() >= MARKET_SETTLERS \
			and Economy.amount(player, "Wood") >= MARKET_WOOD:
		wanted = "Market"
	elif barracks_allowed and barracks == 1 and workers.size() >= SECOND_BARRACKS_SETTLERS and Economy.amount(player, "Wood") >= SECOND_BARRACKS_WOOD:
		wanted = infantry
	elif _place_trading_post(home, workers):
		return
	elif barracks >= 1 and buildings("Stable").is_empty() and Economy.age_problem(player, "Stable") == "" and Economy.buildings_for(player).has("Stable") \
			and Economy.amount(player, "Wood") >= STABLE_WOOD:
		wanted = "Stable"
	elif barracks >= 1 and buildings("ArtilleryDepot").is_empty() and Economy.age_problem(player, "ArtilleryDepot") == "" \
			and Economy.buildings_for(player).has("ArtilleryDepot") and Economy.amount(player, "Wood") >= STABLE_WOOD:
		wanted = "ArtilleryDepot"
	if wanted == "":
		return
	if Economy.limit_problem(player, wanted) != "":
		return
	var price := Economy.price(player, wanted)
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
		note("build %s at %s" % [wanted, str((spot as Vector3).snapped(Vector3.ONE))])
	else:
		Economy.refund(player, price)


func _place_trading_post(home: Building, workers: Array) -> bool:
	if TradeRoutes.current == null or workers.size() < MARKET_SETTLERS or not Economy.buildings_for(player).has(TradeRoutes.POST):
		return false
	if buildings(TradeRoutes.POST).size() >= MAX_POSTS:
		return false
	var price := Economy.price(player, TradeRoutes.POST)
	if not _affordable_with_reserve(price):
		return false
	var best: Dictionary = {}
	var best_distance := RESOURCE_RANGE * 1.5
	for socket: Dictionary in TradeRoutes.current.sockets:
		if is_instance_valid(socket["post"]):
			continue
		var distance := (socket["at"] as Vector3).distance_to(home.global_position)
		if distance < best_distance:
			best = socket
			best_distance = distance
	if best.is_empty() or not Economy.spend(player, price):
		return false
	var post: Building = world.place_building(TradeRoutes.POST, best["at"], player, false, float(best["yaw"]))
	if post == null:
		Economy.refund(player, price)
		return false
	note("build TradingPost on %s" % best["proto"])
	return true


func _ship() -> void:
	if HomeCity.ready_count(player) <= 0:
		return
	var card := HomeCity.best_card(player)
	if card != "" and HomeCity.send(player, card) == "":
		note("ship %s" % card)


func _use_wagons(home: Building) -> void:
	for unit: Unit in _own_units():
		if not unit.is_wagon() or unit.special_buildings().is_empty():
			continue
		var ai := unit.controller as AIController
		if ai == null or ai.current() != null:
			continue
		for name: String in unit.special_buildings():
			if Economy.limit_problem(player, name) != "":
				continue
			var spot: Variant = Placement.find_spot(world, name, home.global_position, home.rotation.y, player,
				home.radius + Placement.footprint(name) + BUILD_MIN_GAP, BUILD_MAX_DISTANCE * 1.5, _random)
			if spot == null:
				continue
			var building: Building = world.place_building(name, spot, player, false, home.rotation.y)
			if building:
				ai.command(Command.build(building))
				note("wagon builds %s" % name)
			break


func infantry_building() -> String:
	var available := Economy.buildings_for(player)
	if available.has("Barracks"):
		return "Barracks"
	for name: String in available:
		if Techs.types_of(name).has("abstractbarracks2"):
			return name
	return "Barracks"


func _research(workers: Array, soldiers: Array) -> void:
	_research_timer -= THINK_INTERVAL
	if _research_timer > 0.0 or workers.size() < MUSKETEER_SETTLERS or _saving_for_age(workers):
		return
	_research_timer = RESEARCH_INTERVAL
	var fielded := {}
	for unit: Unit in soldiers:
		fielded[unit.unit_name.to_lower()] = true
	var best_score := 0.0
	var best_tech := ""
	var best_building: Building = null
	for building: Building in buildings():
		if not building.is_complete() or building.queue.size() >= QUEUE_DEPTH or building.queue.any(func(entry: String) -> bool: return Building.is_tech_entry(entry)):
			continue
		for tech: String in building.techs_offered():
			if Techs.problem(player, tech) != "":
				continue
			var price := Techs.cost(player, tech)
			if not _affordable_with_reserve(price):
				continue
			var score := _tech_score(tech, fielded)
			if score <= 0.0 and not _rich():
				continue
			score += 0.1
			var total := 0.0
			for kind: String in price:
				total += float(price[kind])
			score -= total * 0.0001
			if score > best_score:
				best_score = score
				best_tech = tech
				best_building = building
	if best_building and best_building.research(best_tech) == "":
		note("research %s at %s" % [best_tech, best_building.unit_name])


func _affordable_with_reserve(price: Dictionary) -> bool:
	for kind: String in price:
		if Economy.amount(player, kind) - float(price[kind]) < RESEARCH_RESERVE:
			return false
	return true


func _rich() -> bool:
	for kind: String in Economy.KINDS:
		if Economy.amount(player, kind) < RICH:
			return false
	return true


func _tech_score(tech: String, fielded: Dictionary) -> float:
	var score := 0.0
	for effect: Dictionary in Techs.entry(tech).get("effects", []):
		var subtype := str(effect.get("subtype", "")).to_lower()
		var target := str(effect.get("target", "")).to_lower()
		if subtype == "workrate" or subtype == "workratespecific":
			score = maxf(score, 3.0 if target == "abstractvillager" else 1.5)
		elif subtype in ["hitpoints", "damage", "damagebonus", "maximumrange"]:
			if fielded.has(target):
				score = maxf(score, 2.0)
			else:
				for name: String in fielded:
					if Techs.types_of(name).has(target):
						score = maxf(score, 1.5)
						break
	return score


func _train(workers: Array, home: Building) -> void:
	var queued := 0
	var villager := Economy.villager_for(player)
	for building: Building in buildings():
		queued += building.queue.count(villager)
	var saving := _saving_for_age(workers) and Economy.amount(player, "Food") < 900.0
	if not saving and home.trains.has(villager) and home.queue.size() < QUEUE_DEPTH and workers.size() + queued < SETTLER_TARGET:
		if home.train(villager) == "":
			note("train %s" % villager)
	if workers.size() < MUSKETEER_SETTLERS:
		return
	for building: Building in buildings():
		if building == home or not building.is_complete() or building.queue.size() >= QUEUE_DEPTH or Placement.is_water_building(building.unit_name):
			continue
		var choice := _military_choice(building)
		if choice != "" and building.train(choice) == "":
			note("train %s" % choice)


func _military_choice(building: Building) -> String:
	var options: Array[String] = []
	for name: String in building.trains:
		if name == Economy.villager_for(player) or Economy.age_problem(player, name) != "":
			continue
		if Economy.can_afford(player, building.train_cost(name)):
			options.append(name)
	if options.is_empty():
		return ""
	_mix += 1
	return options[_mix % options.size()]


func _command_army(soldiers: Array, home: Building) -> void:
	var intruders := _intruders(home)
	if not intruders.is_empty():
		for unit: Unit in soldiers:
			var ai := unit.controller as AIController
			var order := ai.current()
			if order == null or order.kind != Command.Kind.ATTACK or order.target is Building:
				ai.command(Command.attack(nearest(intruders, unit.global_position), true))
		return
	if _wave_timer <= 0.0 and soldiers.size() >= wave_size:
		var target := _enemy_target(home.global_position)
		if target:
			for unit: Unit in soldiers:
				(unit.controller as AIController).command(Command.attack(target))
			_wave_timer = wave_interval
			waves += 1
			attacking = true
			note("wave %d: %d soldiers attack %s" % [waves, soldiers.size(), target.name])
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
		if unit == null or not GameConfig.is_enemy(player, unit.player) or unit.is_dummy or not unit.is_targetable():
			continue
		for building: Building in ours:
			if unit.global_position.distance_to(building.global_position) <= DEFEND_RADIUS:
				result.append(unit)
				break
	return result


func nearest(candidates: Array, to: Vector3) -> Node3D:
	var best: Node3D = null
	for candidate: Node3D in candidates:
		if best == null or candidate.global_position.distance_to(to) < best.global_position.distance_to(to):
			best = candidate
	return best


func _enemy_target(from: Vector3) -> Node3D:
	var structures: Array = []
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and GameConfig.is_enemy(player, building.player) and building.is_targetable():
			structures.append(building)
	if not structures.is_empty():
		return nearest(structures, from)
	var people: Array = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and GameConfig.is_enemy(player, unit.player) and not unit.is_dummy and unit.is_targetable():
			people.append(unit)
	return nearest(people, from)


func _rally_point(home: Building) -> Vector3:
	var target := _enemy_target(home.global_position)
	var direction := Vector3.FORWARD
	if target:
		direction = target.global_position - home.global_position
		direction.y = 0.0
		direction = direction.normalized()
	return home.global_position + direction * (home.radius + RALLY_DISTANCE)
