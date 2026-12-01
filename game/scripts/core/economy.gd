extends Node

signal age_started(player: int, age: int)
signal age_reached(player: int, age: int)
signal wonder_finished(building: Building)

const KINDS := ["Food", "Wood", "Gold", "Trade"]
const GATHERED := ["Food", "Wood", "Gold"]
const EXPORT := "Trade"
const EXPORT_ACTION := "AutoGatherTrade"
const LABELS := {"Food": "Food", "Wood": "Wood", "Gold": "Coin", "Trade": "Export"}
const POPULATION_LIMIT := 200
const AGE_NAMES := ["Discovery Age", "Colonial Age", "Fortress Age", "Industrial Age", "Imperial Age"]
const AGE_NUMERALS := ["I", "II", "III", "IV", "V"]
const AGE_UP_COST := [{}, {"Food": 800.0}, {"Food": 1200.0, "Gold": 1000.0}, {"Food": 2000.0, "Gold": 1200.0}, {"Food": 4000.0, "Gold": 4000.0}]
const AGE_UP_SECONDS := [0.0, 90.0, 110.0, 90.0, 90.0]
const EXCLUDED_BUILDINGS: Array[String] = []
const VILLAGERS := ["Coureur", "Settler", "SettlerNative", "ypSettlerJapanese", "ypSettlerAsian", "ypSettlerIndian"]
const NOT_TRAINED := ["Explorer", "SettlerWagon"]
const WONDER_TYPE := "abstractwonder"
const MARKET_KINDS := ["Food", "Wood"]
const MARKET_BUILDING := "Market"
const MARKET_LOT := 100.0
const MARKET_START := 100.0
const MARKET_STEP := 0.04
const MARKET_SELL_SHARE := 0.7
const MARKET_MIN := 20.0
const MARKET_MAX := 600.0
const MARKET_RECOVERY := 0.004
const MARKET_SPREAD := 0.95

var stock: Dictionary = {}
var gathered: Dictionary = {}
var ages: Dictionary = {}
var aging: Dictionary = {}
var cheat_speed: Dictionary = {}
var market: Dictionary = {}
var _granted: Dictionary = {}
var _deferring := false
var _count_frame := -1
var _counts: Dictionary = {}


func _physics_process(delta: float) -> void:
	var settle := 1.0 - exp(-MARKET_RECOVERY * delta)
	for player: int in market.keys():
		for kind: String in market[player]:
			market[player][kind] = lerpf(float(market[player][kind]), MARKET_START, settle)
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
	if uses_wonders(player):
		return "build a Wonder to advance"
	if Techs.revolted_player(player):
		return "your revolution took the place of the Imperial Age"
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


func jump_to_age(player: int, target: int) -> void:
	aging.erase(player)
	var wanted := clampi(target, 0, AGE_NAMES.size() - 1)
	if age(player) >= wanted:
		return
	ages[player] = wanted
	age_reached.emit(player, wanted)


func set_age_state(player: int, current: int, progress: float, target: int) -> void:
	ages[player] = current
	if progress < 0.0:
		aging.erase(player)
	else:
		var total: float = AGE_UP_SECONDS[clampi(target, 0, AGE_UP_SECONDS.size() - 1)]
		aging[player] = {"age": target, "left": total * (1.0 - progress), "total": total}


func required_age(unit_name: String, player := 0) -> int:
	return maxi(int(float(Techs.proto(player, unit_name).get("allowedage", 0))), 0)


func age_problem(player: int, unit_name: String) -> String:
	var needed := required_age(unit_name, player)
	return "" if age(player) >= needed else "needs the %s" % AGE_NAMES[clampi(needed, 0, AGE_NAMES.size() - 1)]


func price(player: int, unit_name: String) -> Dictionary:
	return cost_of(Techs.proto(player, unit_name))


func invalidate_counts() -> void:
	_count_frame = -1


func count_of(player: int, unit_name: String) -> int:
	var frame := Engine.get_process_frames()
	if frame != _count_frame:
		_count_frame = frame
		_counts.clear()
		for node in get_tree().get_nodes_in_group("units"):
			var unit := node as Unit
			if unit and unit.life != Unit.Life.DEAD:
				_bump(unit.player, unit.unit_name, 1)
		for node in get_tree().get_nodes_in_group("buildings"):
			var building := node as Building
			if building == null or building.dying:
				continue
			_bump(building.player, building.unit_name, 1)
			for entry: String in building.queue:
				if not Building.is_tech_entry(entry):
					_bump(building.player, Building.entry_name(entry), building.entry_units(entry))
	return int(_counts.get("%d|%s" % [player, unit_name], 0))


func _bump(player: int, unit_name: String, amount: int) -> void:
	var key := "%d|%s" % [player, unit_name]
	_counts[key] = int(_counts.get(key, 0)) + amount


func limit_problem(player: int, unit_name: String, adding := 1) -> String:
	var limit := Techs.build_limit(player, unit_name)
	if limit < 0:
		return ""
	if limit == 0 or count_of(player, unit_name) + adding > limit:
		return "limit of %d reached" % maxi(limit, 0)
	return ""


func civ_entry(player: int) -> Dictionary:
	var civ := Techs.civ_of(player)
	if Factions.is_faction(civ):
		return Factions.civ_entry(civ)
	return AssetCache.manifest.get("civs", {}).get(civ, {})


static func wonder_age(unit_name: String) -> int:
	if not Techs.types_of(unit_name).has(WONDER_TYPE) or unit_name.is_empty() or not unit_name.right(1).is_valid_int():
		return -1
	return int(unit_name.right(1)) - 1


func uses_wonders(player: int) -> bool:
	var civ := Techs.civ_of(player)
	if not Factions.is_faction(civ):
		return _lists_wonders(civ_entry(player))
	for member in Factions.members(civ):
		if not _lists_wonders(AssetCache.manifest.get("civs", {}).get(member, {})):
			return false
	return true


static func _lists_wonders(entry: Dictionary) -> bool:
	for building: Dictionary in entry.get("buildings", []):
		if wonder_age(str(building.get("name", ""))) >= 0:
			return true
	return false


func _wonder_started(player: int, target: int) -> bool:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and not building.dying and wonder_age(building.unit_name) == target:
			return true
	return false


func wonder_built(building: Building) -> void:
	var target := wonder_age(building.unit_name)
	if target < 0 or target != age(building.player) + 1 or not Net.simulates():
		return
	aging.erase(building.player)
	ages[building.player] = target
	age_reached.emit(building.player, target)
	wonder_finished.emit(building)


func buildings_for(player: int) -> Array[String]:
	var result: Array[String] = []
	var next_age := age(player) + 1
	for entry: Dictionary in civ_entry(player).get("buildings", []):
		var name := str(entry.get("name", ""))
		var wonder := wonder_age(name)
		if wonder >= 0 and (wonder != next_age or _wonder_started(player, wonder)):
			continue
		if name != "" and not EXCLUDED_BUILDINGS.has(name) and not AssetCache.unit(name).is_empty() and Techs.is_enabled(player, name) != 0:
			result.append(name)
	for name: String in _extra_enabled(player, true):
		if not result.has(name) and not EXCLUDED_BUILDINGS.has(name):
			result.append(name)
	if result.is_empty():
		for name: String in GameConfig.BUILDABLE:
			result.append(name)
	return result


func house_for(player: int) -> String:
	var best := "Manor"
	for name in buildings_for(player):
		var proto: Dictionary = Techs.proto(player, name)
		if required_age(name, player) == 0 and float(proto.get("populationcapaddition", 0)) >= 10.0:
			return name
	return best


func trainable_for(player: int) -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in civ_entry(player).get("units", []):
		var name := str(entry.get("name", ""))
		if name != "" and not AssetCache.unit(name).is_empty() and not result.has(name) and Techs.is_enabled(player, name) != 0:
			result.append(name)
	for name: String in _extra_enabled(player, false):
		if not result.has(name):
			result.append(name)
	if result.is_empty():
		for name: String in GameConfig.TRAINABLE:
			result.append(name)
		if not result.has(villager_for(player)):
			result.append(villager_for(player))
	return result


func _extra_enabled(player: int, want_buildings: bool) -> Array[String]:
	var result: Array[String] = []
	var listed := {}
	for entry: Dictionary in civ_entry(player).get("buildings", []) + civ_entry(player).get("units", []):
		listed[str(entry.get("name", "")).to_lower()] = true
	for key: String in Techs.enabled_list(player):
		if listed.has(key):
			continue
		var manifest := AssetCache.unit(key)
		if manifest.is_empty() or (manifest.has("stub") and Techs.army_members(player, key).is_empty()):
			continue
		var is_building := Techs.types_of(key).has("building")
		if is_building == want_buildings and not Techs.types_of(key).has("abstractwall"):
			result.append(str(manifest.get("unit", key)))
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
	market.erase(player)
	stock[player] = {}
	gathered[player] = {}
	ages[player] = 0
	aging.erase(player)
	var early: Dictionary = _granted.get(player, {})
	_granted.erase(player)
	for kind: String in KINDS:
		stock[player][kind] = float(amounts.get(kind, 0.0)) + float(early.get(kind, 0.0))
		gathered[player][kind] = 0.0


func market_price(player: int, kind: String) -> float:
	return float(market.get(player, {}).get(kind, MARKET_START))


func market_buy_cost(player: int, kind: String) -> int:
	return maxi(roundi(market_price(player, kind) * Techs.market_factor(player, "BuyFactor")), 1)


func market_sell_gain(player: int, kind: String) -> int:
	var price := market_price(player, kind)
	var gain := price * MARKET_SELL_SHARE * Techs.market_factor(player, "SellFactor")
	var ceiling := price * (1.0 - MARKET_STEP) * Techs.market_factor(player, "BuyFactor") * MARKET_SPREAD
	return maxi(roundi(minf(gain, ceiling)), 1)


func has_market(player: int) -> bool:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.unit_name == MARKET_BUILDING and building.is_complete() and not building.dying:
			return true
	return false


func market_trade(player: int, kind: String, buying: bool) -> String:
	if not MARKET_KINDS.has(kind):
		return "only food and wood are traded"
	if Net.is_client():
		Net.request_market(kind, buying)
		return ""
	if not has_market(player):
		return "build a Market first"
	var prices: Dictionary = market.get(player, {})
	var price := market_price(player, kind)
	if buying:
		var cost := market_buy_cost(player, kind)
		if amount(player, "Gold") < cost:
			return "not enough coin"
		add(player, "Gold", -cost)
		add(player, kind, MARKET_LOT)
		price *= 1.0 + MARKET_STEP
	else:
		if amount(player, kind) < MARKET_LOT:
			return "not enough %s" % str(LABELS[kind]).to_lower()
		add(player, kind, -MARKET_LOT)
		add(player, "Gold", market_sell_gain(player, kind))
		price *= 1.0 - MARKET_STEP
	prices[kind] = clampf(price, MARKET_MIN, MARKET_MAX)
	market[player] = prices
	return ""


func set_market(player: int, prices: Dictionary) -> void:
	market[player] = prices.duplicate()


func amount(player: int, kind: String) -> float:
	return float(stock.get(player, {}).get(kind, 0.0))


func clear_match() -> void:
	stock.clear()
	gathered.clear()
	_granted.clear()
	_deferring = true


func start_economy() -> void:
	_deferring = false
	for player: int in _granted.keys():
		if not stock.has(player):
			reset(player, {})


func add(player: int, kind: String, value: float) -> void:
	if not stock.has(player):
		if _deferring:
			var early: Dictionary = _granted.get(player, {})
			early[kind] = float(early.get(kind, 0.0)) + value
			_granted[player] = early
			return
		reset(player, {})
	stock[player][kind] = amount(player, kind) + value
	if value > 0.0:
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
			total += unit.population + (unit.queued_population() if not unit.train_queue.is_empty() else 0)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player:
			total += building.queued_population()
	return total


func population_cap(player: int) -> int:
	var total := Techs.pop_bonus(player) + (Modes.current.pop_bonus(player) if Modes.current else 0)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.is_complete():
			total += building.pop_cap
	return mini(total, POPULATION_LIMIT)


func uses_export(player: int) -> bool:
	return amount(player, EXPORT) > 0.0 or Techs.action_enabled(player, villager_for(player), EXPORT_ACTION)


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
