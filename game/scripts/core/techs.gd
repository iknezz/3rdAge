extends Node

signal researched(player: int, tech: String)
signal changed(player: int)
signal revolted(player: int, tech: String)
signal units_granted(player: int, tech: String, at: Vector3)
signal transform_requested(player: int, from_name: String, to_name: String)
signal muster_requested(player: int, building_type: String, action_name: String)

const PREFIX := "tech:"
const AGE_TECH_NAMES := ["", "Colonialize", "Fortressize", "Industrialize", "Imperialize"]
const PROTO_SUBTYPES := ["hitpoints", "damage", "damagebonus", "maximumrange", "los", "maximumvelocity", "workrate", "workratespecific",
	"trainpoints", "buildpoints", "cost", "populationcapaddition", "buildlimit", "allowedage", "damagearea", "armor", "rof", "hitpercent", "hitpercenttype",
	"populationcount", "buildbounty", "buildingworkrate", "inventoryamount", "addtrain", "damageforallhandlogicactions"]
const PLAYER_SUBTYPES := ["populationcap", "resource", "resourcetricklerate", "market", "unitregenrate", "actionadd", "workrate"]
const SHIP_IF_TECH := "freehomecityunitiftechobtainable"
const TEAM_FLAG := "TeamTech"
const HOME_CITY_FLAG := "HomeCity"
const TRIBE_CARDS := {"hcnativetreaties": ["NativeTreaty", "ypNativeTreaty"], "yphcnativetradetax": ["ypNativeTradeTreaty"]}
const CONSULATE_RELATIONS := "yphcconsulaterelations"
const CONSULATE_RELATIONS_PREFIX := "ypConsulateRelations"
const POWER_CARDS := {"powerballoon": {"cards": ["HCShipBalloons"], "units": ["explorer"]}, "powerswashbuckler": {"cards": ["HCXPWarChiefSioux2"], "units": ["xplakotawarchief"]}}
const HAND_WORD := "hand"
const RATE_FIELDS := ["buildingworkrate"]
const TECH_TARGETS := ["tech", "techwithflag", "techall"]
const RESOURCES := ["Food", "Wood", "Gold", "Trade"]
const FIELDS := {"hitpoints": ["maxhitpoints", "initialhitpoints"], "los": ["los"], "maximumvelocity": ["maxvelocity", "maxrunvelocity"],
	"trainpoints": ["trainpoints"], "buildpoints": ["buildpoints"], "populationcapaddition": ["populationcapaddition"],
	"buildlimit": ["buildlimit"], "allowedage": ["allowedage"], "populationcount": ["populationcount"], "buildbounty": ["buildbounty"],
	"buildingworkrate": ["buildingworkrate"]}
const ACTION_FIELDS := {"damage": "damage", "maximumrange": "maxrange", "damagearea": "damagearea", "rof": "rof", "hitpercent": "hitpercent"}
const HIDDEN_FLAGS := ["HomeCity", "AgeUpgrade"]
const SALOON_TECHS := ["SaloonTechOutlawPistol", "SaloonTechOutlawRider", "SaloonTechOutlawRifleman"]
const WATER_SALOON_TECH := "SaloonTechPirate"
const BLOCKING_EFFECTS := ["setage", "blockade"]
const REVOLT_FLAG := "RevoltTech"
const REVOLUTION := "XPRevolution"
const FORT := "FortFrontier"
const FORT_EXTRA := 1
const SHIP_SUBTYPES := ["freehomecityunit", "freehomecityunitshipped", "freehomecityunitresource"]
const INFINITE_FLAG := "YPInfiniteTech"
const ALLY_FLAG := "YPConsulateTech"
const SEQUESTER_FLAG := "YPSequesterTech"
const CONSULATE := "ypConsulate"
const ALLY_PREFIX := "ypBigConsulate"
const SEQUESTER_PREFIX := "ypBigSequester"
const PICK_TECH := "ypPickConsulateTech"

var techs: Dictionary = {}
var civs: Dictionary = {}
var _lower: Dictionary = {}
var _state: Dictionary = {}
var _types: Dictionary = {}
var _supported: Dictionary = {}
var _loaded := false
var _dirty: Dictionary = {}
var _tribal: Dictionary = {}
var natives: Dictionary = {}
var wonders: Dictionary = {}
var commands: Dictionary = {}
var tactic_commands: Dictionary = {}
var abilities: Dictionary = {}
var powers: Dictionary = {}
var _dependents: Dictionary = {}


func _ready() -> void:
	Economy.age_reached.connect(_on_age_reached)


func _physics_process(delta: float) -> void:
	if not Net.simulates():
		return
	for player: int in _state:
		var trickle: Dictionary = _state[player]["trickle"]
		for kind: String in trickle:
			if float(trickle[kind]) == 0.0:
				continue
			if kind == "XP":
				HomeCity.add_xp(player, float(trickle[kind]) * delta * Economy.speed_factor(player))
			else:
				Economy.add(player, kind, float(trickle[kind]) * delta * Economy.speed_factor(player))


func is_ready() -> bool:
	_load()
	return not techs.is_empty()


func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var relative: Variant = AssetCache.manifest.get("techs")
	var data: Variant = AssetCache.read_json(relative) if relative is String else null
	if not data is Dictionary:
		if AssetCache.is_ready():
			push_warning("The asset cache has no tech tree (techs.json). Re-run: python importer/main.py")
		return
	techs = data.get("techs", {})
	civs = data.get("civs", {})
	natives = data.get("natives", {})
	wonders = data.get("wonders", {})
	commands = data.get("commands", {})
	tactic_commands = data.get("tactic_commands", {})
	abilities = data.get("abilities", {})
	powers = data.get("powers", {})
	for name: String in techs:
		_lower[name.to_lower()] = name


func reset() -> void:
	_state.clear()
	_dirty.clear()


func setup_match() -> void:
	reset()
	Economy.clear_match()
	for player in MatchSetup.players():
		setup_player(player, MatchSetup.civ_selector(player))
		_open_saloon(player)


func _open_saloon(player: int) -> void:
	var wanted: Array = SALOON_TECHS.duplicate()
	if WorldMap.data and WorldMap.data.water_types.size() > 0:
		wanted.append(WATER_SALOON_TECH)
	for name: String in wanted:
		activate(player, name, false)
	if WorldMap.data:
		for merc: Variant in WorldMap.data.mercs:
			if not AssetCache.unit(str(merc)).is_empty():
				_state[player]["enabled"][str(merc).to_lower()] = true


func setup_player(player: int, civ: String) -> void:
	_load()
	_state[player] = {"civ": civ.to_lower(), "active": {}, "order": [], "status": {}, "effects": [], "tech_effects": [], "enabled": {}, "tactics": {},
		"actions": {}, "names": {}, "pop_bonus": 0.0, "trickle": {}, "protos": {}, "ally": "", "applying": {}, "regen": {}, "workrates": {},
		"on_building_death": []}
	var ages := age_techs(player)
	if not ages.is_empty():
		activate(player, ages[0], false)
	_activate_partners(player, 0, 0)


func _activate_partners(player: int, first: int, last: int) -> void:
	var state: Dictionary = _state.get(player, {})
	var rules := civ_rules(player)
	if state.is_empty() or not rules.has("partner_age_techs"):
		return
	state["guard"] = rules.get("guarded", {})
	for ages: Variant in rules["partner_age_techs"]:
		for index in range(first, mini(last, (ages as Array).size() - 1) + 1):
			activate(player, str(ages[index]), false)
	state.erase("guard")


func _guarded(state: Dictionary, proto: String) -> bool:
	return state.has("guard") and (state["guard"] as Dictionary).has(proto.to_lower())


func has_player(player: int) -> bool:
	return _state.has(player)


func civ_of(player: int) -> String:
	return str(_state.get(player, {}).get("civ", MatchSetup.civ_selector(player)))


func civ_rules_of(civ: String) -> Dictionary:
	_load()
	if Factions.is_faction(civ):
		return Factions.civ_rules(civ)
	return civs.get(civ, {})


func civ_rules(player: int) -> Dictionary:
	_load()
	var civ := civ_of(player)
	if Factions.is_faction(civ):
		return Factions.civ_rules(civ)
	if civs.has(civ):
		return civs[civ]
	var native := native_entry(civ)
	return {"age_techs": [native["age_tech"]]} if not native.is_empty() else {}


func set_status(player: int, name: String, status: String) -> void:
	var state: Dictionary = _state.get(player, {})
	if state.is_empty() or state["active"].has(name.to_lower()):
		return
	state["status"][name.to_lower()] = status
	_dirty[player] = true
	call_deferred("_flush")


func deactivate(player: int, name: String) -> void:
	var state: Dictionary = _state.get(player, {})
	var key := name.to_lower()
	if state.is_empty() or not state["active"].has(key):
		return
	state["active"].erase(key)
	state["order"].erase(canonical(name))
	state["status"][key] = "unobtainable"
	_dirty[player] = true
	call_deferred("_flush")


func set_enabled(player: int, unit_name: String, on: bool) -> void:
	var state: Dictionary = _state.get(player, {})
	if state.is_empty() or unit_name == "":
		return
	state["enabled"][unit_name.to_lower()] = on
	state["protos"].clear()
	_dirty[player] = true
	call_deferred("_flush")


func native_entry(name: String) -> Dictionary:
	_load()
	for key: String in natives:
		if key.to_lower() == name.to_lower():
			return natives[key]
	return {}


func native_name(name: String) -> String:
	_load()
	for key: String in natives:
		if key.to_lower() == name.to_lower():
			return key
	return ""


func alliance_tech(subciv: String) -> String:
	if subciv == "":
		return ""
	return str(native_entry(subciv).get("age_tech", "Native" + subciv))


func age_techs(player: int) -> Array:
	return civ_rules(player).get("age_techs", [])


func army_members(player: int, unit_name: String) -> Array:
	for entry: Dictionary in civ_rules(player).get("armies", []):
		if str(entry.get("army", "")).to_lower() == unit_name.to_lower():
			return entry.get("units", [])
	return []


func batch_size(player: int, building_name: String, unit_name: String) -> int:
	for entry: Dictionary in civ_rules(player).get("blocktrain", []):
		if str(entry.get("building", "")).to_lower() == building_name.to_lower() and str(entry.get("unit", "")).to_lower() == unit_name.to_lower():
			return maxi(int(entry.get("count", 1)), 1)
	return 1


func canonical(name: String) -> String:
	_load()
	return str(_lower.get(name.to_lower(), name))


func entry(name: String) -> Dictionary:
	_load()
	return techs.get(canonical(name), {})


func display(name: String) -> String:
	return str(entry(name).get("display_name", name))


func rollover(name: String) -> String:
	return str(entry(name).get("rollover", ""))


func icon(name: String) -> Texture2D:
	var path: Variant = entry(name).get("icon")
	return AssetCache.texture(path) if path is String and path != "" else null


func required_age(name: String) -> int:
	return int(entry(name).get("age", 0))


func is_active(player: int, name: String) -> bool:
	return _state.get(player, {}).get("active", {}).has(name.to_lower())


func active_list(player: int) -> Array:
	return _state.get(player, {}).get("order", [])


func status(player: int, name: String) -> String:
	var key := name.to_lower()
	var state: Dictionary = _state.get(player, {})
	if state.get("active", {}).has(key):
		return "active"
	return str(state.get("status", {}).get(key, entry(name).get("status", "unobtainable")))


func _on_age_reached(player: int, age: int) -> void:
	if not _state.has(player):
		return
	var ages := age_techs(player)
	for index in range(1, mini(age, ages.size() - 1) + 1):
		activate(player, ages[index], false)
	_activate_partners(player, 1, age)


func activate(player: int, name: String, announce := true) -> void:
	var state: Dictionary = _state.get(player, {})
	var data := entry(name)
	if state.is_empty() or data.is_empty():
		return
	var key := name.to_lower()
	var flags: Array = data.get("flags", [])
	var infinite := flags.has(INFINITE_FLAG)
	if state["active"].has(key) or (infinite and state["applying"].has(key)):
		return
	state["order"].append(canonical(name))
	state["status"].erase(key)
	if infinite:
		state["applying"][key] = true
	else:
		state["active"][key] = true
	if flags.has(ALLY_FLAG):
		state["ally"] = canonical(name)
	elif flags.has(SEQUESTER_FLAG):
		state["ally"] = ""
	for effect: Dictionary in data.get("effects", []):
		_apply_effect(player, state, effect)
	_engine_card(player, key)
	_promote_dependents(player, state)
	if infinite:
		state["applying"].erase(key)
		if not state["status"].has(key):
			state["status"][key] = "obtainable"
	state["protos"].clear()
	state.erase("relevant")
	_dirty[player] = true
	call_deferred("_flush")
	if announce:
		researched.emit(player, canonical(name))


func _apply_effect(player: int, state: Dictionary, effect: Dictionary) -> void:
	var kind := str(effect.get("type", "")).to_lower()
	var target := str(effect.get("target", ""))
	match kind:
		"initiaterevolution":
			state["revolted"] = true
			revolted.emit(player, str(state["order"].back()) if not (state["order"] as Array).is_empty() else REVOLUTION)
		"techstatus":
			var wanted := str(effect.get("status", "")).to_lower()
			if wanted == "active":
				activate(player, target, false)
			elif not state["active"].has(target.to_lower()):
				state["status"][target.to_lower()] = wanted
		"setname":
			if str(effect.get("name", "")) != "" and not _guarded(state, str(effect.get("proto", ""))):
				state["names"][str(effect.get("proto", "")).to_lower()] = str(effect["name"])
		"transformunit":
			transform_requested.emit(player, str(effect.get("fromprotoid", "")), str(effect.get("toprotoid", "")))
		"resourceexchange":
			if Net.simulates():
				var from_kind := str(effect.get("fromresource", ""))
				var have := Economy.amount(player, from_kind)
				if have > 0.0:
					Economy.add(player, from_kind, -have)
					Economy.add(player, str(effect.get("toresource", "")), have * _number(effect.get("multiplier", 1.0)))
		"setonbuildingdeathtech":
			state["on_building_death"].append(effect)
		"data", "data2":
			var subtype := str(effect.get("subtype", "")).to_lower()
			var target_type := str(effect.get("target_type", "")).to_lower()
			var amount := float(effect.get("amount", 0.0))
			if subtype == "tacticenable":
				state["tactics"][str(effect.get("tactic", "")).to_lower()] = amount > 0.0
			elif target_type == "player":
				_apply_player_effect(player, state, subtype, effect)
			elif TECH_TARGETS.has(target_type):
				state["tech_effects"].append(effect)
			elif target_type == "protounit":
				if subtype == "enable":
					state["enabled"][target.to_lower()] = amount > 0.0
				elif subtype == "actionenable":
					state["actions"][(target + "|" + str(effect.get("action", ""))).to_lower()] = amount > 0.0
				elif PROTO_SUBTYPES.has(subtype) and not _guarded(state, target):
					state["effects"].append(effect)


func _apply_player_effect(player: int, state: Dictionary, subtype: String, effect: Dictionary) -> void:
	var amount := float(effect.get("amount", 0.0))
	var resource := str(effect.get("resource", ""))
	match subtype:
		"populationcap":
			state["pop_bonus"] = float(state["pop_bonus"]) + amount
		"resource":
			if resource == "XP":
				HomeCity.add_xp(player, amount)
			elif RESOURCES.has(resource) and Net.simulates():
				Economy.add(player, resource, amount)
		"resourcetricklerate":
			if RESOURCES.has(resource) or resource == "XP":
				state["trickle"][resource] = float(state["trickle"].get(resource, 0.0)) + amount
		"market":
			var component := str(effect.get("component", "")).to_lower()
			var factors: Dictionary = state.get("market", {})
			var current := float(factors.get(component, 1.0))
			factors[component] = amount if str(effect.get("relativity", "")).to_lower() in ["absolute", "assign"] else current * amount
			state["market"] = factors
		"unitregenrate":
			var kind := str(effect.get("unittype", "")).to_lower()
			var regen: Dictionary = state["regen"]
			regen[kind] = combine(float(regen.get(kind, 0.0)), 0.0, amount, str(effect.get("relativity", "Absolute")).to_lower())
		"actionadd":
			if amount > 0.0:
				muster_requested.emit(player, str(effect.get("unittype", "")), str(effect.get("action", "")))
		"workrate":
			var key := (str(effect.get("unittype", "")) + "|" + str(effect.get("action", ""))).to_lower()
			var rates: Dictionary = state["workrates"]
			rates[key] = combine(float(rates.get(key, 1.0)), 1.0, amount, str(effect.get("relativity", "Absolute")).to_lower())


func workrate_factor(player: int, unit_type: String, action_name: String) -> float:
	return float(_state.get(player, {}).get("workrates", {}).get((unit_type + "|" + action_name).to_lower(), 1.0))


func regen_override(player: int, unit_name: String) -> float:
	var regen: Dictionary = _state.get(player, {}).get("regen", {})
	if regen.is_empty():
		return NAN
	for kind: String in types_of(unit_name):
		if regen.has(kind):
			return float(regen[kind])
	return NAN


func building_lost(player: int, at: Vector3) -> void:
	for effect: Dictionary in _state.get(player, {}).get("on_building_death", []):
		var chance := _number(effect.get("amount2", 0.0)) / 100.0 if _number(effect.get("amount2", 0.0)) > 0.0 else _number(effect.get("amount", 0.0))
		if randf() < chance:
			units_granted.emit(player, str(effect.get("target", "")), at)


func power_locked(player: int, unit_name: String, power_name: String) -> bool:
	var rule: Dictionary = POWER_CARDS.get(power_name.to_lower(), {})
	if rule.is_empty() or not (rule["units"] as Array).has(unit_name.to_lower()):
		return false
	for card: String in rule["cards"]:
		if is_active(player, card):
			return false
	return true


func flag_techs() -> Dictionary:
	if not _dependents.has("_flags"):
		var found := {}
		for key: String in techs:
			for effect: Dictionary in techs[key].get("effects", []):
				if str(effect.get("tech", "")) != "":
					found[str(effect["tech"]).to_lower()] = true
		_dependents["_flags"] = found
	return _dependents["_flags"]


func dependents_of(name: String) -> Array:
	if not _dependents.has("_built"):
		_dependents["_built"] = []
		for key: String in techs:
			var needs: Array = techs[key].get("prereqs", [])
			var from_card := false
			for needed: Variant in needs:
				if (entry(str(needed)).get("flags", []) as Array).has(HOME_CITY_FLAG):
					from_card = true
			if not from_card:
				continue
			for needed: Variant in needs:
				var listed: Array = _dependents.get(str(needed).to_lower(), [])
				listed.append(key)
				_dependents[str(needed).to_lower()] = listed
	return _dependents.get(name.to_lower(), [])


func _promote_dependents(player: int, state: Dictionary) -> void:
	for key: String in state["active"].keys():
		for dependent: String in dependents_of(key):
			var lowered := dependent.to_lower()
			if state["active"].has(lowered) or state["status"].has(lowered):
				continue
			var ready := true
			for needed: Variant in techs[dependent].get("prereqs", []):
				if not state["active"].has(str(needed).to_lower()):
					ready = false
			if ready:
				state["status"][lowered] = "obtainable"


func allied_tribes(player: int) -> Array[String]:
	var result: Array[String] = []
	for key: String in natives:
		var age_tech := str(natives[key].get("age_tech", ""))
		if age_tech != "" and is_active(player, age_tech):
			result.append(key.to_lower())
			result.append(age_tech.trim_prefix("yp").trim_prefix("Native").to_lower())
	return result


func _engine_card(player: int, key: String) -> void:
	if TRIBE_CARDS.has(key):
		var tribes := allied_tribes(player)
		for dependent: String in dependents_of(key):
			for prefix: String in TRIBE_CARDS[key]:
				if dependent.begins_with(prefix) and tribes.has(dependent.trim_prefix(prefix).to_lower()):
					activate(player, dependent, false)
					units_granted.emit(player, dependent, Vector3.INF)
	elif key == CONSULATE_RELATIONS:
		var current := ally(player)
		if current == "":
			return
		var relation := canonical(CONSULATE_RELATIONS_PREFIX + current.trim_prefix(ALLY_PREFIX))
		if not entry(relation).is_empty():
			activate(player, relation, false)
			units_granted.emit(player, relation, Vector3.INF)


func market_factor(player: int, component: String) -> float:
	return float(_state.get(player, {}).get("market", {}).get(component.to_lower(), 1.0))


func add_effect(player: int, effect: Dictionary) -> void:
	var state: Dictionary = _state.get(player, {})
	if state.is_empty():
		return
	state["effects"].append(effect)
	state["protos"].clear()
	_dirty[player] = true
	call_deferred("_flush")


func tribe_techs(subciv: String) -> Dictionary:
	var result := {}
	if subciv == "":
		return result
	for effect: Dictionary in entry(alliance_tech(subciv)).get("effects", []):
		if str(effect.get("type", "")).to_lower() == "techstatus":
			result[str(effect.get("target", "")).to_lower()] = true
	return result


func all_tribe_techs() -> Dictionary:
	if _tribal.is_empty():
		_load()
		var alliances := {}
		for key: String in natives:
			alliances[str(natives[key].get("age_tech", ""))] = true
		for name: String in techs:
			if alliances.has(name) or (name.begins_with("Native") and not name.begins_with("NativeTreaty")):
				for effect: Dictionary in techs[name].get("effects", []):
					if str(effect.get("type", "")).to_lower() == "techstatus":
						_tribal[str(effect.get("target", "")).to_lower()] = true
	return _tribal


func upgrades_route(name: String) -> bool:
	for effect: Dictionary in entry(name).get("effects", []):
		if str(effect.get("subtype", "")).to_lower() == "upgradetraderoute":
			return true
	return false


func pop_bonus(player: int) -> int:
	return int(float(_state.get(player, {}).get("pop_bonus", 0.0)))


func trickle(player: int) -> Dictionary:
	return _state.get(player, {}).get("trickle", {})


func proto(player: int, unit_name: String) -> Dictionary:
	var base: Dictionary = AssetCache.unit(unit_name).get("proto", {})
	var state: Dictionary = _state.get(player, {})
	if state.is_empty() or base.is_empty():
		return base
	var cache: Dictionary = state["protos"]
	if cache.has(unit_name):
		return cache[unit_name]
	var types := types_of(unit_name)
	var result := base
	for effect: Dictionary in state["effects"]:
		if not types.has(str(effect.get("target", "")).to_lower()):
			continue
		if is_same(result, base):
			result = base.duplicate(true)
		_modify(result, base, effect)
	cache[unit_name] = result
	return result


func manifest(player: int, unit_name: String) -> Dictionary:
	var source := AssetCache.unit(unit_name)
	var changed_proto := proto(player, unit_name)
	if source.is_empty() or is_same(changed_proto, source.get("proto")):
		return source
	var copy := source.duplicate()
	copy["proto"] = changed_proto
	return copy


func types_of(unit_name: String) -> Dictionary:
	if _types.has(unit_name):
		return _types[unit_name]
	var base: Dictionary = AssetCache.unit(unit_name).get("proto", {})
	var result := {unit_name.to_lower(): true, str(base.get("@name", unit_name)).to_lower(): true}
	for entry_type: Variant in _list(base.get("unittype", [])):
		result[str(entry_type).to_lower()] = true
	_types[unit_name] = result
	return result


func _modify(result: Dictionary, base: Dictionary, effect: Dictionary) -> void:
	var subtype := str(effect.get("subtype", "")).to_lower()
	var amount := float(effect.get("amount", 0.0))
	var relativity := str(effect.get("relativity", "Absolute")).to_lower()
	if FIELDS.has(subtype):
		for field: String in FIELDS[subtype]:
			if not result.has(field) and RATE_FIELDS.has(field):
				result[field] = 1.0
			if result.has(field) or relativity == "assign":
				var base_value := _number(base.get(field)) if base.has(field) or not RATE_FIELDS.has(field) else 1.0
				result[field] = combine(_number(result.get(field)), base_value, amount, relativity)
		return
	match subtype:
		"cost":
			_modify_cost(result, base, str(effect.get("resource", "")), amount, relativity)
		"armor":
			_modify_armor(result, base, str(effect.get("unittype", effect.get("resource", ""))), amount, relativity)
		"hitpercenttype":
			for pair: Array in _matching_actions(result, base, effect):
				pair[0]["hitpercenttype"] = str(effect.get("hitpercenttype", ""))
		"damage", "maximumrange", "damagearea", "rof", "hitpercent":
			for pair: Array in _matching_actions(result, base, effect):
				var field: String = ACTION_FIELDS[subtype]
				if pair[0].has(field) or relativity == "assign":
					pair[0][field] = combine(_number(pair[0].get(field)), _number(pair[1].get(field)), amount, relativity)
		"addtrain":
			var trained := str(effect.get("unittype", ""))
			var listed := _list(result.get("train", [])).duplicate()
			var present := listed.any(func(item: Variant) -> bool: return (_text(item) if item is Dictionary else str(item)).to_lower() == trained.to_lower())
			if amount > 0.0 and not present and trained != "":
				listed.append({"#text": trained})
			elif amount <= 0.0:
				listed = listed.filter(func(item: Variant) -> bool: return (_text(item) if item is Dictionary else str(item)).to_lower() != trained.to_lower())
			result["train"] = listed
		"inventoryamount":
			var held: Variant = result.get("initialresource")
			var original: Variant = base.get("initialresource")
			var kind := str(effect.get("resource", ""))
			if held is Dictionary and (kind == "" or str(held.get("@resourcetype", "")) == kind):
				var changed: Dictionary = held.duplicate()
				changed["#text"] = str(combine(_number(held.get("#text", 0.0)), _number(original.get("#text", 0.0)) if original is Dictionary else 0.0, amount, relativity))
				result["initialresource"] = changed
		"damageforallhandlogicactions":
			var actions := _list(result.get("protoaction", []))
			var originals := _list(base.get("protoaction", []))
			for index in actions.size():
				var action: Variant = actions[index]
				if action is Dictionary and str(action.get("name", "")).to_lower().contains(HAND_WORD) and action.has("damage"):
					var first: Variant = originals[index] if index < originals.size() else {}
					action["damage"] = combine(_number(action.get("damage")), _number(first.get("damage")) if first is Dictionary else 0.0, amount, relativity)
		"damagebonus":
			var against := str(effect.get("unittype", ""))
			for pair: Array in _matching_actions(result, base, effect):
				if pair[0].has("damage"):
					_modify_bonus(pair[0], pair[1], against, amount, relativity)
		"workrate", "workratespecific":
			var kind := str(effect.get("unittype", ""))
			var resource := str(effect.get("resource", ""))
			for pair: Array in _matching_actions(result, base, effect):
				_modify_rates(pair[0], pair[1], kind, resource, amount, relativity)


static func combine(current: float, base_value: float, amount: float, relativity: String) -> float:
	match relativity:
		"assign":
			return amount
		"basepercent":
			return current + base_value * (amount - 1.0)
		"percent":
			return current * amount
	return current + amount


func _matching_actions(result: Dictionary, base: Dictionary, effect: Dictionary) -> Array:
	var wanted := str(effect.get("action", "")).to_lower()
	var every := str(effect.get("allactions", "")) == "1" or wanted == ""
	var actions := _list(result.get("protoaction", []))
	var originals := _list(base.get("protoaction", []))
	var pairs: Array = []
	for index in actions.size():
		var action: Variant = actions[index]
		if not action is Dictionary:
			continue
		if every or str(action.get("name", "")).to_lower() == wanted:
			var original: Variant = originals[index] if index < originals.size() else {}
			pairs.append([action, original if original is Dictionary else {}])
	return pairs


func _modify_cost(result: Dictionary, base: Dictionary, resource: String, amount: float, relativity: String) -> void:
	var entries := _list(result.get("cost", []))
	var originals := _list(base.get("cost", []))
	for index in entries.size():
		var item: Variant = entries[index]
		if item is Dictionary and str(item.get("@resourcetype", "")) == resource:
			var original: Variant = originals[index] if index < originals.size() else {}
			item["#text"] = maxf(0.0, combine(_number(item.get("#text")), _number(original.get("#text") if original is Dictionary else 0.0), amount, relativity))
			return
	if relativity == "absolute" or relativity == "assign":
		entries.append({"@resourcetype": resource, "#text": maxf(amount, 0.0)})
		result["cost"] = entries


func _modify_armor(result: Dictionary, base: Dictionary, kind: String, amount: float, relativity: String) -> void:
	var entries := _list(result.get("armor", []))
	var originals := _list(base.get("armor", []))
	for index in entries.size():
		var item: Variant = entries[index]
		if item is Dictionary and str(item.get("@type", "")).to_lower() == kind.to_lower():
			var original: Variant = originals[index] if index < originals.size() else {}
			item["@value"] = combine(_number(item.get("@value")), _number(original.get("@value") if original is Dictionary else 0.0), amount, relativity)
			return
	entries.append({"@type": kind, "@value": combine(0.0, 0.0, amount, relativity)})
	result["armor"] = entries


func _modify_bonus(action: Dictionary, original: Dictionary, against: String, amount: float, relativity: String) -> void:
	var entries := _list(action.get("damagebonus", []))
	var originals := _list(original.get("damagebonus", []))
	for index in entries.size():
		var item: Variant = entries[index]
		if item is Dictionary and str(item.get("@type", "")) == against:
			var base_item: Variant = originals[index] if index < originals.size() else {}
			item["#text"] = combine(_number(item.get("#text")), _number(base_item.get("#text") if base_item is Dictionary else 1.0), amount, relativity)
			return
	entries.append({"@type": against, "#text": combine(1.0, 1.0, amount, relativity)})
	action["damagebonus"] = entries


func _modify_rates(action: Dictionary, original: Dictionary, kind: String, resource: String, amount: float, relativity: String) -> void:
	var entries := _list(action.get("rate", []))
	var originals := _list(original.get("rate", []))
	for index in entries.size():
		var item: Variant = entries[index]
		if not item is Dictionary or (kind != "" and str(item.get("@type", "")) != kind):
			continue
		if resource != "" and str(item.get("@resource", "")) != resource:
			continue
		var base_item: Variant = originals[index] if index < originals.size() else {}
		item["#text"] = combine(_number(item.get("#text")), _number(base_item.get("#text") if base_item is Dictionary else 0.0), amount, relativity)


static func _list(value: Variant) -> Array:
	if value is Array:
		return value
	return [] if value == null or (value is String and value == "") else [value]


static func _number(value: Variant) -> float:
	if value is Dictionary:
		value = value.get("#text", 0.0)
	if value is float or value is int:
		return float(value)
	var text := str(value)
	return float(text) if text.is_valid_float() else 0.0


func unit_display(player: int, unit_name: String) -> String:
	var renamed: Variant = _state.get(player, {}).get("names", {}).get(unit_name.to_lower())
	return str(renamed) if renamed != null else str(AssetCache.unit(unit_name).get("display_name", unit_name))


func is_enabled(player: int, unit_name: String) -> int:
	var enabled: Dictionary = _state.get(player, {}).get("enabled", {})
	if not enabled.has(unit_name.to_lower()):
		return -1
	return 1 if enabled[unit_name.to_lower()] else 0


func enabled_list(player: int) -> Array[String]:
	var result: Array[String] = []
	var enabled: Dictionary = _state.get(player, {}).get("enabled", {})
	for key: String in enabled:
		if enabled[key]:
			result.append(key)
	return result


func tactic_state(player: int, tactic_name: String) -> int:
	var tactics: Dictionary = _state.get(player, {}).get("tactics", {})
	if not tactics.has(tactic_name.to_lower()):
		return -1
	return 1 if tactics[tactic_name.to_lower()] else 0


func command_icon(command: Dictionary, active: bool) -> Texture2D:
	var path: Variant = command.get("active_icon" if active else "icon")
	if not path is String or path == "":
		path = command.get("icon")
	return AssetCache.texture(path) if path is String and path != "" else null


func action_override(player: int, unit_name: String, action_name: String) -> int:
	var key := (unit_name + "|" + action_name).to_lower()
	var actions: Dictionary = _state.get(player, {}).get("actions", {})
	if not actions.has(key):
		return -1
	return 1 if actions[key] else 0


func action_enabled(player: int, unit_name: String, action_name: String) -> bool:
	var key := (unit_name + "|" + action_name).to_lower()
	var actions: Dictionary = _state.get(player, {}).get("actions", {})
	if actions.has(key):
		return actions[key]
	if not actions.is_empty():
		var suffix := "|" + action_name.to_lower()
		for kind: String in types_of(unit_name):
			if actions.has(kind + suffix):
				return actions[kind + suffix]
	return str(tactic_action(unit_name, action_name).get("active", "1")) != "0"


func ally(player: int) -> String:
	return str(_state.get(player, {}).get("ally", ""))


static func tactic_action(unit_name: String, action_name: String) -> Dictionary:
	var tactics: Variant = AssetCache.unit(unit_name).get("tactics")
	var data: Dictionary = tactics.get("data", {}) if tactics is Dictionary else {}
	for action: Variant in _list(data.get("action", [])):
		if action is Dictionary and _text(action.get("name")).to_lower() == action_name.to_lower():
			return action
	return {}


static func tactic_actions(unit_name: String, kind: String) -> Array:
	var tactics: Variant = AssetCache.unit(unit_name).get("tactics")
	var data: Dictionary = tactics.get("data", {}) if tactics is Dictionary else {}
	var result: Array = []
	for action: Variant in _list(data.get("action", [])):
		if action is Dictionary and str(action.get("type", "")).to_lower() == kind.to_lower():
			result.append(action)
	return result


static func _text(value: Variant) -> String:
	if value is Dictionary:
		return str(value.get("#text", ""))
	return "" if value == null else str(value)


func build_limit(player: int, unit_name: String) -> int:
	var limit: Variant = proto(player, unit_name).get("buildlimit")
	if limit == null:
		return -1
	var value := int(_number(limit))
	if unit_name == FORT and value > 0:
		value += FORT_EXTRA
	return value


func visual_tech(player: int, unit_name: String) -> String:
	var choices := {}
	for variant: Variant in AssetCache.unit(unit_name).get("body", []):
		if variant is Dictionary and variant.get("when") is Dictionary and variant["when"].has("Tech"):
			choices[str(variant["when"]["Tech"]).to_lower()] = true
	if choices.size() <= 1:
		return "none"
	var order: Array = active_list(player)
	for index in range(order.size() - 1, -1, -1):
		var key := str(order[index]).to_lower()
		if choices.has(key):
			return key
	return "none"


func is_supported(name: String) -> bool:
	var key := canonical(name)
	if _supported.has(key):
		return _supported[key]
	_supported[key] = false
	var result := false
	var effects: Array = entry(key).get("effects", [])
	for effect: Dictionary in effects:
		if BLOCKING_EFFECTS.has(str(effect.get("type", "")).to_lower()):
			result = false
			break
		if _effect_supported(effect):
			result = true
	if effects.is_empty() and not entry(key).is_empty():
		result = _engine_handled(key)
	_supported[key] = result
	return result


func _engine_handled(name: String) -> bool:
	var key := name.to_lower()
	if TRIBE_CARDS.has(key) or key == CONSULATE_RELATIONS or not dependents_of(key).is_empty() or flag_techs().has(key):
		return true
	var data := entry(name)
	if not (data.get("flags", []) as Array).has(HOME_CITY_FLAG) and not (data.get("cost", {}) as Dictionary).is_empty():
		return true
	for rule: Dictionary in POWER_CARDS.values():
		for card: String in rule["cards"]:
			if card.to_lower() == key:
				return true
	return false


func _effect_supported(effect: Dictionary) -> bool:
	var kind := str(effect.get("type", "")).to_lower()
	var subtype := str(effect.get("subtype", "")).to_lower()
	var target_type := str(effect.get("target_type", "")).to_lower()
	var target := str(effect.get("target", ""))
	match kind:
		"techstatus":
			if str(effect.get("status", "")).to_lower() == "active":
				return is_supported(target)
			return not entry(target).is_empty()
		"initiaterevolution", "resourceexchange":
			return true
		"transformunit":
			return not AssetCache.unit(str(effect.get("fromprotoid", ""))).is_empty() and not AssetCache.unit(str(effect.get("toprotoid", ""))).is_empty()
		"setonbuildingdeathtech":
			return not entry(target).is_empty()
		"data", "data2":
			if subtype == "tacticenable":
				return true
			if subtype == "upgradetraderoute":
				return TradeRoutes.current != null and not TradeRoutes.current.routes.is_empty()
			if SHIP_SUBTYPES.has(subtype) or subtype == SHIP_IF_TECH:
				return not AssetCache.unit(str(effect.get("unittype", ""))).is_empty()
			if TECH_TARGETS.has(target_type):
				return subtype == "cost" or subtype == "researchpoints"
			if target_type == "protounit":
				if subtype == "enable" or subtype == "actionenable":
					return target != ""
				return PROTO_SUBTYPES.has(subtype)
			if target_type == "player":
				if subtype == "resource" or subtype == "resourcetricklerate":
					return RESOURCES.has(str(effect.get("resource", ""))) or str(effect.get("resource", "")) == "XP"
				return PLAYER_SUBTYPES.has(subtype)
	return false


func offered_at(player: int, building_name: String) -> Array[String]:
	var listed: Array = []
	var seen := {}
	var items := _list(proto(player, building_name).get("tech", []))
	if building_name == CONSULATE:
		items = _consulate_items(player, items)
	for item: Variant in items:
		var name := _text(item) if item is Dictionary else str(item)
		var key := name.to_lower()
		if name == "" or seen.has(key) or not _offered(player, name):
			continue
		seen[key] = true
		var page := int(_number(item.get("@page", 0))) if item is Dictionary else 0
		var column := int(_number(item.get("@column", 0))) if item is Dictionary else 0
		var row := int(_number(item.get("@row", 0))) if item is Dictionary else 0
		listed.append([page, column, row, listed.size(), canonical(name)])
	listed.sort()
	var result: Array[String] = []
	for item: Array in listed:
		result.append(str(item[4]))
	return result


func _consulate_items(player: int, items: Array) -> Array:
	var current := ally(player)
	var result: Array = []
	for item: Variant in items:
		var name := _text(item) if item is Dictionary else str(item)
		if name == PICK_TECH:
			continue
		if name.begins_with(SEQUESTER_PREFIX) and (current == "" or name != SEQUESTER_PREFIX + current.trim_prefix(ALLY_PREFIX)):
			continue
		result.append(item)
	if current == "":
		for name: String in techs:
			if (techs[name].get("flags", []) as Array).has(ALLY_FLAG) and status(player, name) == "obtainable":
				result.append(name)
	return result


func revolted_player(player: int) -> bool:
	return bool(_state.get(player, {}).get("revolted", false)) or is_active(player, REVOLUTION)


func _offered(player: int, name: String) -> bool:
	var data := entry(name)
	if data.is_empty() or is_active(player, name) or status(player, name) != "obtainable":
		return false
	if (data.get("flags", []) as Array).has(REVOLT_FLAG) and revolted_player(player):
		return false
	for flag: Variant in data.get("flags", []):
		if HIDDEN_FLAGS.has(str(flag)):
			return false
	for needed: Variant in data.get("prereqs", []):
		if not is_active(player, str(needed)):
			return false
	return is_supported(name) and is_useful(player, name)


func relevant_protos(player: int) -> Dictionary:
	var state: Dictionary = _state.get(player, {})
	if state.is_empty():
		return {}
	if state.has("relevant"):
		return state["relevant"]
	var names := {}
	for name: String in Economy.buildings_for(player) + Economy.trainable_for(player) + [Economy.villager_for(player), "Explorer"]:
		names[name] = true
	var maintained: Array = []
	for building: String in names.keys():
		for action: Dictionary in tactic_actions(building, "Maintain") + tactic_actions(building, "Spawn"):
			var rate: Variant = action.get("rate")
			if rate is Dictionary and action_override(player, building, _text(action.get("name"))) == 1:
				maintained.append(str(rate.get("@type", "")))
	for name: String in maintained:
		if not AssetCache.unit(name).is_empty():
			names[name] = true
	state["relevant"] = names
	return names


func is_useful(player: int, name: String, depth := 0) -> bool:
	if depth > 8:
		return false
	var relevant := relevant_protos(player)
	for effect: Dictionary in entry(name).get("effects", []):
		if not _effect_supported(effect):
			continue
		var kind := str(effect.get("type", "")).to_lower()
		var target_type := str(effect.get("target_type", "")).to_lower()
		if kind == "techstatus":
			if is_useful(player, str(effect.get("target", "")), depth + 1):
				return true
		elif target_type == "player" or str(effect.get("subtype", "")).to_lower() == "upgradetraderoute":
			return true
		elif target_type == "protounit":
			var target := str(effect.get("target", "")).to_lower()
			for proto_name: String in relevant:
				if types_of(proto_name).has(target):
					return true
	return false


func problem(player: int, name: String) -> String:
	var data := entry(name)
	if data.is_empty():
		return "unknown improvement"
	if is_active(player, name):
		return "already researched"
	if status(player, name) != "obtainable":
		return "not available"
	if is_queued(player, name):
		return "already being researched"
	for needed: Variant in data.get("prereqs", []):
		if not is_active(player, str(needed)):
			return "needs %s" % display(str(needed))
	var age := required_age(name)
	if Economy.age(player) < age:
		return "needs the %s" % Economy.AGE_NAMES[clampi(age, 0, Economy.AGE_NAMES.size() - 1)]
	return ""


func is_queued(player: int, name: String) -> bool:
	var wanted := PREFIX + canonical(name)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and not building.dying and building.queue.has(wanted):
			return true
	return false


func cost(player: int, name: String) -> Dictionary:
	var data := entry(name)
	var result: Dictionary = {}
	for kind: String in data.get("cost", {}):
		result[kind] = float(data["cost"][kind])
	for effect: Dictionary in _tech_effects_for(player, data, "cost"):
		var resource := str(effect.get("resource", ""))
		var base_value := float(data.get("cost", {}).get(resource, 0.0))
		result[resource] = maxf(0.0, combine(float(result.get(resource, 0.0)), base_value, float(effect.get("amount", 0.0)), str(effect.get("relativity", "")).to_lower()))
	for kind: String in result.keys():
		if not RESOURCES.has(kind) or float(result[kind]) <= 0.0:
			result.erase(kind)
	return result


func points(player: int, name: String) -> float:
	var data := entry(name)
	var base_value := float(data.get("points", 1.0))
	var result := base_value
	for effect: Dictionary in _tech_effects_for(player, data, "researchpoints"):
		result = combine(result, base_value, float(effect.get("amount", 0.0)), str(effect.get("relativity", "")).to_lower())
	return maxf(result, 1.0)


func _tech_effects_for(player: int, data: Dictionary, subtype: String) -> Array:
	var result: Array = []
	var name := str(data.get("name", "")).to_lower()
	var flags: Array = data.get("flags", [])
	for effect: Dictionary in _state.get(player, {}).get("tech_effects", []):
		if str(effect.get("subtype", "")).to_lower() != subtype:
			continue
		var target_type := str(effect.get("target_type", "")).to_lower()
		var target := str(effect.get("target", ""))
		if target_type == "techall" or (target_type == "tech" and target.to_lower() == name) or (target_type == "techwithflag" and flags.has(target)):
			result.append(effect)
	return result


func _flush() -> void:
	var players := _dirty.keys()
	_dirty.clear()
	if players.is_empty() or not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and players.has(unit.player) and unit.has_method("refresh_from_techs"):
			unit.refresh_from_techs()
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and players.has(building.player):
			building.refresh_from_techs()
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and site.herd and players.has(site.owner_player):
			site.refresh_from_techs()
	for player: int in players:
		changed.emit(player)
