class_name Modes
extends Node

const TICK := 0.5
const AUTO_GATHER_TYPE := "AutoGather"
static var _unit_gatherers: Dictionary = {}
const DANCE := "Dance"
const SPAWNER_DANCERS := 25
const SPAWN_FALLBACK_POINTS := 30.0
const SPAWNER_ACTION := "TacticXP"
const ANIMAL_TYPES := ["Huntable", "Herdable", "AbstractHerdable"]
const VILLAGER_TYPE := "AbstractVillager"
const IDLE_REGEN_DELAY := 3.0
const ALL_PREFIX := "configure all"
const HANDLED_ACTIONS := ["DanceBonus", "AutoGather", "ModifyGather", "AutoRangedModify", "Maintain", "Spawn", "Attack", "Heal"]
const BOOST_OF := {"maxhp": "hp", "damage": "damage", "unitdamage": "damage", "siegedamage": "siege", "speed": "speed", "gatherrate": "gather",
	"autogatherrate": "export"}
const PLAYER_MODIFIERS := ["bounty"]
const ALL_UNITS := "Unit"
const ALL_BUILDINGS := "Building"
const POWER_BOOSTS := {"maximumvelocity": "speed", "hitpoints": "hp", "damage": "damage"}
const FIRE_STEPS := [1, 9, 17]
const AURA_TYPE := "AutoRangedModify"

static var current: Modes = null
static var _tactics: Dictionary = {}
static var _unit_auras: Dictionary = {}

var world: Node = null
var _wait := 0.0
var _progress: Dictionary = {}
var _factors: Dictionary = {}
var _timed: Array[Dictionary] = []


func setup(main: Node) -> void:
	current = self
	world = main
	name = "Modes"


static func tactics_of(unit_name: String) -> Array:
	if _tactics.has(unit_name):
		return _tactics[unit_name]
	var holder: Variant = AssetCache.unit(unit_name).get("tactics")
	var data: Dictionary = holder.get("data", {}) if holder is Dictionary else {}
	var actions := {}
	for action: Variant in Techs._list(data.get("action", [])):
		if action is Dictionary:
			actions[Techs._text(action.get("name")).to_lower()] = action
	var result: Array = []
	for tactic: Variant in Techs._list(data.get("tactic", [])):
		var tactic_name := Techs._text(tactic)
		if tactic_name == "" or result.any(func(known: Dictionary) -> bool: return known["name"] == tactic_name):
			continue
		var listed: Array = []
		var supported := true
		if tactic is Dictionary:
			for entry: Variant in Techs._list(tactic.get("action", [])):
				var action: Dictionary = actions.get(Techs._text(entry).to_lower(), {})
				if action.is_empty():
					continue
				listed.append(action)
				supported = supported and _supported(action)
		result.append({"name": tactic_name, "actions": listed, "supported": supported,
			"active": str(tactic.get("active", "1")) != "0" if tactic is Dictionary else true,
			"age": int(Techs._number(tactic.get("agerequirement", 0))) if tactic is Dictionary else 0,
			"command": str(tactic.get("protounitcommand", "")) if tactic is Dictionary else ""})
	_tactics[unit_name] = result
	return result


static func _supported(action: Dictionary) -> bool:
	var kind := str(action.get("type", ""))
	if not HANDLED_ACTIONS.has(kind):
		return false
	if kind == "AutoRangedModify":
		var modify := str(action.get("modifytype", "")).to_lower()
		return BOOST_OF.has(modify) or PLAYER_MODIFIERS.has(modify)
	return true


static func choosable(unit_name: String) -> Array:
	return tactics_of(unit_name).filter(func(tactic: Dictionary) -> bool: return tactic["supported"])


static func has_modes(unit_name: String) -> bool:
	return choosable(unit_name).size() > 1


static func is_dance_building(unit_name: String) -> bool:
	if int(Techs._number(AssetCache.unit(unit_name).get("proto", {}).get("gathererlimit", 0))) <= 0:
		return false
	for tactic: Dictionary in tactics_of(unit_name):
		for action: Dictionary in tactic["actions"]:
			if str(action.get("type", "")) == "DanceBonus":
				return true
	return false


static func enabled(player: int, tactic: Dictionary) -> bool:
	var state := Techs.tactic_state(player, str(tactic["name"]))
	return state == 1 or (state == -1 and bool(tactic["active"]))


static func lock_reason(player: int, tactic: Dictionary) -> String:
	if not enabled(player, tactic):
		return "not available yet"
	if Economy.age(player) < int(tactic["age"]):
		return "needs the %s" % Economy.AGE_NAMES[clampi(int(tactic["age"]), 0, Economy.AGE_NAMES.size() - 1)]
	return ""


static func command_of(unit_name: String, tactic: Dictionary) -> Dictionary:
	var named := str(tactic.get("command", ""))
	if named != "" and Techs.commands.has(named):
		return Techs.commands[named]
	for entry: Variant in Techs._list(AssetCache.unit(unit_name).get("proto", {}).get("command", [])):
		var key := Techs._text(entry)
		var found: Dictionary = Techs.commands.get(key, {})
		if str(found.get("tactic", "")) == str(tactic["name"]):
			return found
	return {}


static func label(tactic_name: String) -> String:
	var words := ""
	for index in tactic_name.length():
		var letter := tactic_name[index]
		if index > 0 and letter == letter.to_upper() and letter != letter.to_lower() and tactic_name[index - 1] != tactic_name[index - 1].to_upper():
			words += " "
		words += letter
	return words


static func applies_to_all(unit_name: String, tactic_name: String) -> bool:
	for tactic: Dictionary in tactics_of(unit_name):
		if str(tactic["name"]) == tactic_name:
			return str(command_of(unit_name, tactic).get("rollover", "")).to_lower().begins_with(ALL_PREFIX)
	return false


func train_factor(player: int) -> float:
	return float(_factors.get(player, {}).get("train", 1.0))


func pop_bonus(player: int) -> int:
	return int(_factors.get(player, {}).get("pop", 0.0))


func bounty_factor(player: int) -> float:
	return float(_factors.get(player, {}).get("bounty", 1.0))


func dancers(building: Building) -> int:
	if building.field_site and building.field_site.kind == DANCE:
		return building.field_site.workers()
	return 0


func add_timed(player: int, effects: Array, seconds: float) -> void:
	_timed.append({"player": player, "effects": effects, "left": seconds})


func _physics_process(delta: float) -> void:
	for entry: Dictionary in _timed:
		entry["left"] = float(entry["left"]) - delta
	_timed = _timed.filter(func(entry: Dictionary) -> bool: return float(entry["left"]) > 0.0)
	if not Net.simulates():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += TICK
	_tick()


static func unit_gatherers(unit_name: String) -> Array:
	if not _unit_gatherers.has(unit_name):
		_unit_gatherers[unit_name] = Techs.tactic_actions(unit_name, AUTO_GATHER_TYPE).filter(func(action: Dictionary) -> bool:
			return str(action.get("persistent", "0")) == "1" and str(action.get("active", "1")) == "0" and Techs._text(action.get("name")) != Economy.EXPORT_ACTION)
	return _unit_gatherers[unit_name]


func _unit_auto_gather(unit: Unit, action: Dictionary) -> void:
	var rates := {}
	var action_name := Techs._text(action.get("name"))
	for entry: Variant in Techs._list(Techs.proto(unit.player, unit.unit_name).get("protoaction", [])):
		if entry is Dictionary and str(entry.get("name", "")) == action_name:
			for rate: Variant in Techs._list(entry.get("rate", [])):
				if rate is Dictionary:
					rates[str(rate.get("@type", ""))] = Techs._number(rate.get("#text", 0.0))
	if rates.is_empty():
		for rate: Variant in Techs._list(action.get("rate", [])):
			if rate is Dictionary:
				rates[str(rate.get("@type", ""))] = Techs._number(rate.get("#text", 0.0))
	var pace := TICK * Economy.speed_factor(unit.player)
	for kind: String in rates:
		if kind == "XP":
			HomeCity.add_xp(unit.player, float(rates[kind]) * pace)
		elif Economy.KINDS.has(kind):
			Economy.add(unit.player, kind, float(rates[kind]) * pace)


static func unit_auras(unit_name: String) -> Array:
	if not _unit_auras.has(unit_name):
		_unit_auras[unit_name] = Techs.tactic_actions(unit_name, AURA_TYPE).filter(func(action: Dictionary) -> bool:
			return str(action.get("persistent", "0")) == "1" and _supported(action))
	return _unit_auras[unit_name]


func _tick() -> void:
	var factors := {}
	var global_mods: Array[Dictionary] = []
	var auras: Array[Dictionary] = []
	for node in get_tree().get_nodes_in_group("units"):
		var source := node as Unit
		if source == null or source.puppet or source.player <= 0 or source.life != Unit.Life.ALIVE:
			continue
		for action: Dictionary in unit_auras(source.unit_name):
			if Techs.action_enabled(source.player, source.unit_name, Techs._text(action.get("name"))):
				_unit_aura(source, action, factors, global_mods, auras)
		for action: Dictionary in unit_gatherers(source.unit_name):
			if Techs.action_enabled(source.player, source.unit_name, Techs._text(action.get("name"))):
				_unit_auto_gather(source, action)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or building.dying or building.puppet or not building.is_complete():
			continue
		if building.visual and building.field_site and building.field_site.kind == DANCE:
			var count := dancers(building)
			building.visual.set_dance_level(FIRE_STEPS.filter(func(step: int) -> bool: return count >= step).size())
		var tactic := building.tactic_entry()
		if tactic.is_empty():
			continue
		var choice := has_modes(building.unit_name)
		for action: Dictionary in tactic["actions"]:
			if not Techs.action_enabled(building.player, building.unit_name, Techs._text(action.get("name"))):
				continue
			match str(action.get("type", "")):
				"DanceBonus":
					_dance(building, action, factors, global_mods)
				"AutoGather":
					if choice:
						_auto_gather(building, action)
				"ModifyGather":
					_modify_gather(building, action)
				"AutoRangedModify":
					_aura(building, action, factors, global_mods, auras)
	for entry: Dictionary in _timed:
		for effect: Dictionary in entry["effects"]:
			var key: String = POWER_BOOSTS.get(str(effect.get("type", "")).to_lower(), "")
			if key != "":
				global_mods.append({"player": int(entry["player"]), "key": key, "abstract": str(effect.get("target", ALL_UNITS)), "factor": float(effect.get("amount", 1.0))})
	_factors = factors
	_apply(global_mods, auras)


func _value(action: Dictionary, count: float) -> float:
	var base := Techs._number(action.get("modifybase", 0.0))
	return base + Techs._number(action.get("modifymultiplier", 0.0)) * pow(count, Techs._number(action.get("modifyexponent", 1.0)))


func _dance(building: Building, action: Dictionary, factors: Dictionary, global_mods: Array[Dictionary]) -> void:
	var player := building.player
	var bonus := str(action.get("dancebonustype", ""))
	var count := float(dancers(building)) if building.field_site and building.field_site.kind == DANCE else float(SPAWNER_DANCERS)
	if count <= 0.0:
		return
	var value := _value(action, count)
	var base := Techs._number(action.get("modifybase", 0.0))
	var mine: Dictionary = factors.get(player, {})
	match bonus:
		"Training":
			mine["train"] = float(mine.get("train", 1.0)) * value
		"Gathering":
			global_mods.append({"player": player, "key": "gather", "abstract": VILLAGER_TYPE, "factor": value})
		"XPTrickle":
			HomeCity.add_xp(player, maxf(value - base, 0.0) * TICK * Economy.speed_factor(player))
		"PopCap":
			mine["pop"] = float(mine.get("pop", 0.0)) + maxf(value - base, 0.0)
		"UnitModification":
			var key: String = BOOST_OF.get(str(action.get("modifytype", "")).to_lower(), "")
			if key != "":
				global_mods.append({"player": player, "key": key, "abstract": str(action.get("modifyabstracttype", ALL_UNITS)), "factor": value})
		"Regeneration":
			_regenerate(player, str(action.get("modifyabstracttype", ALL_UNITS)), value)
		"UnitSpawn":
			_spawn_progress(building, str(action.get("modifyprotoid", "")), value)
		"WarChiefRansom":
			_ransom(player, value)
	factors[player] = mine


func _spawner_rate(building: Building, dance_rate: float) -> float:
	for entry: Variant in Techs._list(Techs.proto(building.player, building.unit_name).get("protoaction", [])):
		if entry is Dictionary and str(entry.get("name", "")) == SPAWNER_ACTION:
			var rate: Variant = entry.get("rate", {})
			return Techs._number(rate.get("#text", 0.0)) if rate is Dictionary else dance_rate
	return dance_rate


func _spawn_progress(building: Building, spawned: String, rate: float) -> void:
	if spawned == "" or world == null:
		return
	var player := building.player
	var members := Techs.army_members(player, spawned)
	if members.is_empty() and AssetCache.unit(spawned).is_empty():
		return
	var key := building.get_instance_id()
	var points := float(Techs.proto(player, spawned).get("trainpoints", SPAWN_FALLBACK_POINTS))
	var needed := int(Techs._number(Techs.proto(player, spawned).get("populationcount", 1)))
	if Economy.population(player) + needed > Economy.population_cap(player):
		return
	var progress := float(_progress.get(key, 0.0)) + _spawner_rate(building, rate) * TICK * Economy.speed_factor(player)
	if progress >= maxf(points, 1.0):
		progress = 0.0
		if members.is_empty():
			members = [[spawned, 1]]
		world.spawn_army(building, members)
	_progress[key] = progress


func spawn_fraction(building: Building) -> float:
	var tactic := building.tactic_entry()
	for action: Dictionary in tactic.get("actions", []):
		if str(action.get("dancebonustype", "")) == "UnitSpawn":
			var points := float(Techs.proto(building.player, str(action.get("modifyprotoid", ""))).get("trainpoints", SPAWN_FALLBACK_POINTS))
			return clampf(float(_progress.get(building.get_instance_id(), 0.0)) / maxf(points, 1.0), 0.0, 1.0)
	return -1.0


func _regenerate(player: int, abstract: String, rate: float) -> void:
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.life == Unit.Life.ALIVE and unit.hp < unit.max_hp and _matches(unit.unit_types, abstract, false) and unit.since_hurt() >= IDLE_REGEN_DELAY:
			unit.hp = minf(unit.max_hp, unit.hp + rate * TICK)


func _ransom(player: int, rate: float) -> void:
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.is_hero and unit.life == Unit.Life.KNOCKED_OUT:
			unit.life_timer -= rate * TICK


func _auto_gather(building: Building, action: Dictionary) -> void:
	var rates := {}
	for rate: Variant in Techs._list(action.get("rate", [])):
		if rate is Dictionary:
			rates[str(rate.get("@type", ""))] = Techs._number(rate.get("#text", 0.0))
	if rates.is_empty():
		var action_name := Techs._text(action.get("name"))
		for entry: Variant in Techs._list(Techs.proto(building.player, building.unit_name).get("protoaction", [])):
			if entry is Dictionary and str(entry.get("name", "")) == action_name:
				for rate: Variant in Techs._list(entry.get("rate", [])):
					if rate is Dictionary:
						rates[str(rate.get("@type", ""))] = Techs._number(rate.get("#text", 0.0))
		var limit := int(Techs._number(Techs.proto(building.player, building.unit_name).get("gathererlimit", 0)))
		if limit > 0:
			var animals := mini(_animals_near(building), limit)
			for kind: String in rates:
				rates[kind] = float(rates[kind]) * (1.0 + animals)
	var pace := TICK * Economy.speed_factor(building.player)
	for kind: String in rates:
		if kind == "XP":
			HomeCity.add_xp(building.player, float(rates[kind]) * pace)
		elif Economy.KINDS.has(kind):
			Economy.add(building.player, kind, float(rates[kind]) * pace)


func _animals_near(building: Building) -> int:
	var reach := Techs._number(Techs.proto(building.player, building.unit_name).get("los", 12.0)) * GameConfig.AOE3_UNIT_SCALE + building.radius
	var count := 0
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site == null or site is FieldSite or site.amount <= 0.0:
			continue
		if site.global_position.distance_to(building.global_position) > reach:
			continue
		for entry: String in ANIMAL_TYPES:
			if site.types.has(entry):
				count += 1
				break
	return count


func _modify_gather(building: Building, action: Dictionary) -> void:
	if building.field_site == null:
		return
	var action_name := Techs._text(action.get("name"))
	for entry: Variant in Techs._list(Techs.proto(building.player, building.unit_name).get("protoaction", [])):
		if entry is Dictionary and str(entry.get("name", "")) == action_name:
			var rate: Variant = entry.get("rate", {})
			var kind := str(rate.get("@type", "")) if rate is Dictionary else ""
			if Economy.KINDS.has(kind):
				building.field_site.kind = kind
			return


func _aura(building: Building, action: Dictionary, factors: Dictionary, global_mods: Array[Dictionary], auras: Array[Dictionary]) -> void:
	var modify := str(action.get("modifytype", "")).to_lower()
	var factor := Techs._number(action.get("modifymultiplier", 1.0))
	if modify == "bounty":
		var mine: Dictionary = factors.get(building.player, {})
		mine["bounty"] = float(mine.get("bounty", 1.0)) * factor
		factors[building.player] = mine
		return
	var key: String = BOOST_OF.get(modify, "")
	if key == "":
		return
	var abstract := str(action.get("modifyabstracttype", ALL_UNITS))
	var reach := Techs._number(action.get("maxrange", 0.0)) * GameConfig.AOE3_UNIT_SCALE
	if reach <= 0.0:
		global_mods.append({"player": building.player, "key": key, "abstract": abstract, "factor": factor})
	else:
		auras.append({"player": building.player, "key": key, "abstract": abstract, "factor": factor, "center": building.global_position, "reach": reach + building.radius})


func _unit_aura(source: Unit, action: Dictionary, factors: Dictionary, global_mods: Array[Dictionary], auras: Array[Dictionary]) -> void:
	var modify := str(action.get("modifytype", "")).to_lower()
	var factor := Techs._number(action.get("modifymultiplier", 1.0))
	if modify == "bounty":
		var mine: Dictionary = factors.get(source.player, {})
		mine["bounty"] = float(mine.get("bounty", 1.0)) * factor
		factors[source.player] = mine
		return
	var key: String = BOOST_OF.get(modify, "")
	if key == "":
		return
	var entry := {"player": source.player, "key": key, "abstract": str(action.get("modifyabstracttype", ALL_UNITS)), "factor": factor,
		"proto": str(action.get("modifyprotoid", "")), "enemy": str(action.get("targetenemy", "0")) == "1",
		"exclusive": str(action.get("modifyexclusive", "0")) == "1"}
	var reach := Techs._number(action.get("maxrange", 0.0)) * GameConfig.AOE3_UNIT_SCALE
	if reach <= 0.0:
		global_mods.append(entry)
		return
	entry["center"] = source.global_position
	entry["reach"] = reach
	auras.append(entry)


static func _stack(boost: Dictionary, entry: Dictionary) -> void:
	var key: String = entry["key"]
	var factor := float(entry["factor"])
	var now := float(boost.get(key, 1.0))
	if bool(entry.get("exclusive", false)):
		boost[key] = maxf(now, factor) if factor >= 1.0 else minf(now, factor)
	else:
		boost[key] = now * factor


static func _hits(entry: Dictionary, unit: Unit) -> bool:
	var owner := int(entry["player"])
	if bool(entry.get("enemy", false)):
		if not GameConfig.is_enemy(owner, unit.player):
			return false
	elif owner != unit.player:
		return false
	var proto := str(entry.get("proto", ""))
	if proto != "" and unit.unit_name != proto and not unit.unit_types.has(proto):
		return false
	return _matches(unit.unit_types, str(entry["abstract"]), false)


static func _matches(types: Array, abstract: String, building: bool) -> bool:
	if abstract == ALL_UNITS:
		return not building
	if abstract == ALL_BUILDINGS:
		return building
	return types.has(abstract)


func _apply(global_mods: Array[Dictionary], auras: Array[Dictionary]) -> void:
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.player <= 0:
			continue
		var boost := {}
		for mod: Dictionary in global_mods:
			if _hits(mod, unit):
				_stack(boost, mod)
		for aura: Dictionary in auras:
			if _hits(aura, unit) and unit.global_position.distance_to(aura["center"]) <= float(aura["reach"]):
				_stack(boost, aura)
		unit.set_boost(boost)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or building.dying:
			continue
		var boost := {}
		for mod: Dictionary in global_mods:
			if int(mod["player"]) == building.player and _matches(building.unit_types(), str(mod["abstract"]), true):
				boost[mod["key"]] = float(boost.get(mod["key"], 1.0)) * float(mod["factor"])
		building.set_boost(boost)
