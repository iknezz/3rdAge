extends Node

signal age_started(player: int, age: int)
signal age_reached(player: int, age: int)

const KINDS := ["Food", "Wood", "Gold"]
const LABELS := {"Food": "Food", "Wood": "Wood", "Gold": "Coin"}
const POPULATION_LIMIT := 200
const AGE_NAMES := ["Discovery Age", "Colonial Age", "Fortress Age", "Industrial Age", "Imperial Age"]
const AGE_NUMERALS := ["I", "II", "III", "IV", "V"]
const AGE_UP_COST := [{}, {"Food": 800.0}, {"Food": 1200.0, "Gold": 1000.0}, {"Food": 2000.0, "Gold": 1200.0}, {"Food": 4000.0, "Gold": 4000.0}]
const AGE_UP_SECONDS := [0.0, 90.0, 110.0, 90.0, 90.0]
const EXCLUDED_BUILDINGS := ["FieldHospital", "LivestockPen"]
const VILLAGERS := ["Coureur", "Settler"]
const NOT_TRAINED := ["Explorer", "SettlerWagon"]

var stock: Dictionary = {}
var gathered: Dictionary = {}
var ages: Dictionary = {}
var aging: Dictionary = {}
var cheat_speed: Dictionary = {}


func _physics_process(delta: float) -> void:
	for player: int in aging.keys():
		var state: Dictionary = aging[player]
		state["left"] = float(state["left"]) - delta * speed_factor(player)
		if float(state["left"]) <= 0.0:
			aging.erase(player)
			ages[player] = int(state["age"])
			age_reached.emit(player, int(state["age"]))


func speed_factor(player: int) -> float:
	return float(cheat_speed.get(player, 1.0))


func age(player: int) -> int:
	return int(ages.get(player, 0))


func age_name(player: int) -> String:
	return AGE_NAMES[clampi(age(player), 0, AGE_NAMES.size() - 1)]


func next_age_cost(player: int) -> Dictionary:
	var next := age(player) + 1
	return AGE_UP_COST[next] if next < AGE_UP_COST.size() else {}


func age_progress(player: int) -> float:
	if not aging.has(player):
		return -1.0
	var state: Dictionary = aging[player]
	return 1.0 - float(state["left"]) / maxf(float(state["total"]), 0.01)


func age_up_problem(player: int) -> String:
	var next := age(player) + 1
	if next >= AGE_NAMES.size():
		return "already in the last age"
	if aging.has(player):
		return "already advancing"
	var price: Dictionary = AGE_UP_COST[next]
	if not can_afford(player, price):
		return "need %s" % missing(player, price)
	return ""


func start_age_up(player: int) -> String:
	if Net.is_client():
		Net.request_age_up()
		return ""
	var problem := age_up_problem(player)
	if problem != "":
		return problem
	var next := age(player) + 1
	spend(player, AGE_UP_COST[next])
	aging[player] = {"age": next, "left": AGE_UP_SECONDS[next], "total": AGE_UP_SECONDS[next]}
	age_started.emit(player, next)
	return ""


func set_age_state(player: int, current: int, progress: float, target: int) -> void:
	ages[player] = current
	if progress < 0.0:
		aging.erase(player)
	else:
		var total: float = AGE_UP_SECONDS[clampi(target, 0, AGE_UP_SECONDS.size() - 1)]
		aging[player] = {"age": target, "left": total * (1.0 - progress), "total": total}


func required_age(unit_name: String) -> int:
	return int(float(AssetCache.unit(unit_name).get("proto", {}).get("allowedage", 0)))


func age_problem(player: int, unit_name: String) -> String:
	var needed := required_age(unit_name)
	return "" if age(player) >= needed else "needs the %s" % AGE_NAMES[clampi(needed, 0, AGE_NAMES.size() - 1)]


func civ_entry(player: int) -> Dictionary:
	return AssetCache.manifest.get("civs", {}).get(MatchSetup.civ_selector(player), {})


func buildings_for(player: int) -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in civ_entry(player).get("buildings", []):
		var name := str(entry.get("name", ""))
		if name != "" and not EXCLUDED_BUILDINGS.has(name) and not AssetCache.unit(name).is_empty():
			result.append(name)
	if result.is_empty():
		for name: String in GameConfig.BUILDABLE:
			result.append(name)
	return result


func house_for(player: int) -> String:
	var best := "Manor"
	for name in buildings_for(player):
		var proto: Dictionary = AssetCache.unit(name).get("proto", {})
		if required_age(name) == 0 and float(proto.get("populationcapaddition", 0)) >= 10.0:
			return name
	return best


func trainable_for(player: int) -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in civ_entry(player).get("units", []):
		var name := str(entry.get("name", ""))
		if name != "" and not AssetCache.unit(name).is_empty() and not result.has(name):
			result.append(name)
	if result.is_empty():
		for name: String in GameConfig.TRAINABLE:
			result.append(name)
	var villager := villager_for(player)
	if not result.has(villager):
		result.append(villager)
	return result


func villager_for(player: int) -> String:
	for entry: Dictionary in civ_entry(player).get("units", []):
		var name := str(entry.get("name", ""))
		if name in VILLAGERS and not AssetCache.unit(name).is_empty():
			return name
	return "Settler"


func set_stock(player: int, amounts: Dictionary) -> void:
	if not stock.has(player):
		reset(player, {})
	for kind: String in amounts:
		stock[player][kind] = float(amounts[kind])


func reset(player: int, amounts: Dictionary) -> void:
	stock[player] = {}
	gathered[player] = {}
	ages[player] = 0
	aging.erase(player)
	for kind: String in KINDS:
		stock[player][kind] = float(amounts.get(kind, 0.0))
		gathered[player][kind] = 0.0


func amount(player: int, kind: String) -> float:
	return float(stock.get(player, {}).get(kind, 0.0))


func add(player: int, kind: String, value: float) -> void:
	if not stock.has(player):
		reset(player, {})
	stock[player][kind] = amount(player, kind) + value
	gathered[player][kind] = float(gathered[player].get(kind, 0.0)) + value


func can_afford(player: int, cost: Dictionary) -> bool:
	for kind: String in cost:
		if amount(player, kind) + 0.001 < float(cost[kind]):
			return false
	return true


func spend(player: int, cost: Dictionary) -> bool:
	if not can_afford(player, cost):
		return false
	for kind: String in cost:
		stock[player][kind] = amount(player, kind) - float(cost[kind])
	return true


func refund(player: int, cost: Dictionary) -> void:
	for kind: String in cost:
		stock[player][kind] = amount(player, kind) + float(cost[kind])


func missing(player: int, cost: Dictionary) -> String:
	var parts: Array[String] = []
	for kind: String in cost:
		var short := float(cost[kind]) - amount(player, kind)
		if short > 0.001:
			parts.append("%d %s" % [ceili(short), LABELS.get(kind, kind)])
	return ", ".join(parts)


func population(player: int) -> int:
	var total := 0
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.life != Unit.Life.DEAD:
			total += unit.population
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player:
			total += building.queued_population()
	return total


func population_cap(player: int) -> int:
	var total := 0
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.is_complete():
			total += building.pop_cap
	return mini(total, POPULATION_LIMIT)


static func cost_of(proto: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var entries: Variant = proto.get("cost", [])
	for entry: Variant in (entries if entries is Array else [entries]):
		if entry is Dictionary and entry.has("@resourcetype"):
			result[str(entry["@resourcetype"])] = float(entry.get("#text", 0.0))
	return result


static func cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for kind: String in KINDS:
		if cost.has(kind):
			parts.append("%d %s" % [roundi(cost[kind]), LABELS[kind]])
	return ", ".join(parts)
