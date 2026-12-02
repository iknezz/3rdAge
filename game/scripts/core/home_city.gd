extends Node

signal xp_changed(player: int)
signal shipment_ready(player: int)
signal shipment_sent(player: int, card: String)
signal shipment_arrived(player: int, card: String)
signal shipment_cancelled(player: int, card: String)
signal career_changed

const CAREER_FILE := "user://career.json"
const FIRST_SHIPMENT := 200.0
const SHIPMENT_STEP := 200.0
const SHIPMENT_STEP_GROWTH := 25.0
const SHIPMENT_SECONDS := 40.0
const SHIPMENT_FACTORS := {"spanish": 0.73, "germans": 1.1}
const SHIP_SUBTYPES := ["freehomecityunit", "freehomecityunitshipped", "freehomecityunitresource"]
const LAST_AGE := 4
const NATIVE_CULTURES := ["iroquois", "sioux", "aztec"]
const ASIAN_CULTURES := ["japanese", "chinese", "indian"]
const EXPLORER_FLAG := "ExplorerUpgrade"

var _closed: Dictionary = {}
var data: Dictionary = {}
var career: Dictionary = {}
var _loaded := false
var _match: Dictionary = {}


func _ready() -> void:
	load_career()
	apply_to_lobby()


func apply_to_lobby() -> void:
	if MatchSetup.slots.is_empty() or str(MatchSetup.slots[0].get("kind", "")) != MatchSetup.KIND_HUMAN:
		return
	var nation := str(career.get("nation", "British"))
	if MatchSetup.is_nation(nation):
		MatchSetup.slots[0]["civ"] = nation
		MatchSetup.attach_faction(MatchSetup.slots[0])
	MatchSetup.slots[0]["color"] = clampi(int(career.get("color", 0)), 0, MatchSetup.COLORS.size() - 1)
	MatchSetup.changed.emit()


func set_deck(player: int, cards: Array) -> void:
	if not _match.has(player):
		return
	var civ := str(_match[player]["civ"])
	var valid: Array = []
	for card: Variant in cards:
		if not card_entry(civ, str(card)).is_empty() and not valid.has(str(card)):
			valid.append(str(card))
	if not valid.is_empty():
		_match[player]["deck"] = valid


func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var relative: Variant = AssetCache.manifest.get("homecity")
	var parsed: Variant = AssetCache.read_json(relative) if relative is String else null
	data = parsed if parsed is Dictionary else {}


func is_ready() -> bool:
	_load()
	return not data.get("civs", {}).is_empty()


func civ_data(civ: String) -> Dictionary:
	_load()
	if Factions.is_faction(civ):
		return Factions.home_city(civ)
	return data.get("civs", {}).get(civ.to_lower(), {})


func cards_of(civ: String) -> Array:
	return civ_data(civ).get("cards", [])


func card_entry(civ: String, tech: String) -> Dictionary:
	for card: Dictionary in cards_of(civ):
		if str(card.get("tech", "")).to_lower() == tech.to_lower():
			return card
	return {}


func default_deck(civ: String) -> Array:
	for deck: Dictionary in civ_data(civ).get("decks", []):
		if deck.get("default", false):
			return deck.get("cards", []).duplicate()
	var decks: Array = civ_data(civ).get("decks", [])
	return decks[0].get("cards", []).duplicate() if not decks.is_empty() else []


func buildings_of(civ: String) -> Array:
	return civ_data(civ).get("buildings", [])


func building_of(civ: String, tech: String) -> Dictionary:
	for building: Dictionary in buildings_of(civ):
		for placed: Dictionary in building.get("cards", []):
			if str(placed.get("tech", "")).to_lower() == tech.to_lower():
				return building
	return {}


func style_of(civ: String) -> String:
	var culture := AssetCache.culture_of(civ)
	if NATIVE_CULTURES.has(culture):
		return "native"
	if ASIAN_CULTURES.has(culture):
		return "asian"
	return "european"


func starting_cards(civ: String) -> Array:
	var result: Array = []
	for building: Dictionary in buildings_of(civ):
		for tech: Variant in building.get("starting", []):
			if not result.has(str(tech)):
				result.append(str(tech))
	for tech: Variant in default_deck(civ):
		if not result.has(str(tech)) and not card_entry(civ, str(tech)).is_empty():
			result.append(str(tech))
	return result


func owned(civ: String) -> Array:
	return city(civ)["cards"]


func owns(civ: String, tech: String) -> bool:
	return owned(civ).has(tech)


func bought_count(civ: String) -> int:
	var start := starting_cards(civ)
	return owned(civ).filter(func(tech: Variant) -> bool: return not start.has(str(tech))).size()


func new_cards(civ: String) -> int:
	return maxi(0, level_of(civ) - 1 - bought_count(civ) - explorer_owned(civ).size())


func scene_of(civ: String) -> Dictionary:
	return civ_data(civ).get("scene", {})


func explorer_upgrades() -> Array[String]:
	Techs.is_ready()
	var result: Array[String] = []
	for name: String in Techs.techs:
		if (Techs.techs[name].get("flags", []) as Array).has(EXPLORER_FLAG):
			result.append(name)
	result.sort_custom(func(a: String, b: String) -> bool:
		var level_a := int(Techs.techs[a].get("level", 0))
		var level_b := int(Techs.techs[b].get("level", 0))
		return level_a < level_b or (level_a == level_b and a < b))
	return result


func explorer_owned(civ: String) -> Array:
	var entry := city(civ)
	if not entry.get("explorer") is Array:
		entry["explorer"] = []
	return entry["explorer"]


func explorer_problem(civ: String, tech: String) -> String:
	if explorer_owned(civ).has(tech):
		return "already learned"
	var data := Techs.entry(tech)
	if data.is_empty():
		return "unknown upgrade"
	if int(data.get("level", 0)) > level_of(civ):
		return "needs Home City level %d" % int(data.get("level", 0))
	for needed: Variant in data.get("prereqs", []):
		if not explorer_owned(civ).has(str(needed)):
			return "needs %s first" % Techs.display(str(needed))
	if new_cards(civ) <= 0:
		return "no points left: you get one for each Home City level"
	return ""


func learn_explorer(civ: String, tech: String) -> bool:
	if explorer_problem(civ, tech) != "":
		return false
	explorer_owned(civ).append(tech)
	save_career()
	return true


func props_of(civ: String) -> Array:
	return scene_of(civ).get("props", [])


func props_owned(civ: String) -> Array:
	var entry := city(civ)
	if not entry.get("props") is Array:
		var owned: Array = []
		for prop: Dictionary in props_of(civ):
			if bool(prop.get("active", false)):
				owned.append(str(prop["name"]))
		entry["props"] = owned
		entry["active_props"] = owned.duplicate()
	return entry["props"]


func props_active(civ: String) -> Array:
	props_owned(civ)
	var entry := city(civ)
	if not entry.get("active_props") is Array:
		entry["active_props"] = []
	return entry["active_props"]


func customizations_left(civ: String) -> int:
	var free := props_of(civ).filter(func(prop: Dictionary) -> bool: return bool(prop.get("active", false))).size()
	return maxi(0, level_of(civ) - 1 - (props_owned(civ).size() - free))


func prop_problem(civ: String, prop: Dictionary) -> String:
	if props_owned(civ).has(str(prop.get("name", ""))):
		return ""
	if int(prop.get("level", 0)) > level_of(civ):
		return "needs Home City level %d" % int(prop.get("level", 0))
	if customizations_left(civ) <= 0:
		return "no customizations left: you get one for each Home City level"
	return ""


func add_prop(civ: String, prop: Dictionary) -> bool:
	var name := str(prop.get("name", ""))
	if props_owned(civ).has(name) or prop_problem(civ, prop) != "":
		return false
	props_owned(civ).append(name)
	set_prop_active(civ, prop, true)
	return true


static func prop_slot(prop: Dictionary) -> String:
	var building := str(prop.get("building", ""))
	match str(prop.get("type", "")):
		"LightSet":
			return "light"
		"ReplaceVisual":
			return "visual|" + building
	return "object|%s|%s" % [building, str(prop.get("bone", ""))]


func set_prop_active(civ: String, prop: Dictionary, on: bool) -> void:
	var name := str(prop.get("name", ""))
	var active := props_active(civ)
	if on:
		var slot := prop_slot(prop)
		for other: Dictionary in props_of(civ):
			if str(other.get("name", "")) != name and prop_slot(other) == slot:
				active.erase(str(other["name"]))
	if on and not active.has(name) and props_owned(civ).has(name):
		active.append(name)
	elif not on:
		active.erase(name)
	save_career()


func unlock_problem(civ: String, tech: String) -> String:
	var info := card_entry(civ, tech)
	if info.is_empty():
		return "not a card of this Home City"
	if owns(civ, tech):
		return "already in your Home City"
	var needed := int(info.get("level", 0))
	if needed > level_of(civ):
		return "needs Home City level %d" % needed
	var prereq := tree_parent(civ, tech)
	if prereq != "" and not owns(civ, prereq):
		return "needs %s first" % Techs.display(prereq)
	if new_cards(civ) <= 0:
		return "no new cards available: you get one for each Home City level"
	return ""


func tree_parent(civ: String, tech: String) -> String:
	var prereq := str(card_entry(civ, tech).get("prereq", ""))
	return str(card_entry(civ, prereq).get("tech", "")) if prereq != "" else ""


func unlock(civ: String, tech: String) -> bool:
	if unlock_problem(civ, tech) != "":
		return false
	owned(civ).append(tech)
	save_career()
	return true


func max_level() -> int:
	_load()
	var levels: Array = data.get("levels", {}).get("levels", [])
	return maxi(levels.size() - 1, 1)


func unlock_all(civ: String) -> Dictionary:
	_load()
	var entry := city(civ)
	var levels: Array = data.get("levels", {}).get("levels", [])
	if not levels.is_empty():
		entry["xp"] = maxf(float(entry.get("xp", 0.0)), float((levels[levels.size() - 1] as Dictionary).get("xp", 0.0)))
	var added := {"cards": 0, "explorer": 0, "props": 0}
	var cards := owned(civ)
	for card: Variant in cards_of(civ):
		var tech := str((card as Dictionary).get("tech", "")) if card is Dictionary else ""
		if tech != "" and not cards.has(tech):
			cards.append(tech)
			added["cards"] = int(added["cards"]) + 1
	var explorer := explorer_owned(civ)
	for tech: String in explorer_upgrades():
		if not explorer.has(tech):
			explorer.append(tech)
			added["explorer"] = int(added["explorer"]) + 1
	var props := props_owned(civ)
	for prop: Dictionary in props_of(civ):
		var prop_name := str(prop.get("name", ""))
		if prop_name != "" and not props.has(prop_name):
			props.append(prop_name)
			added["props"] = int(added["props"]) + 1
	save_career()
	return added


func load_career() -> void:
	career = {}
	if FileAccess.file_exists(CAREER_FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAREER_FILE))
		if parsed is Dictionary:
			career = parsed
	if not career.has("nation"):
		career["nation"] = "British"
	if not career.has("color"):
		career["color"] = 0
	if not career.has("cities"):
		career["cities"] = {}


func save_career() -> void:
	var file := FileAccess.open(CAREER_FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(career, "\t"))
	career_changed.emit()


func city(civ: String) -> Dictionary:
	var key := civ.to_lower()
	var cities: Dictionary = career["cities"]
	if not cities.has(key):
		var source := civ_data(key)
		cities[key] = {"city_name": str(source.get("city_name", civ)), "explorer_name": str(source.get("hero_name", "Explorer")), "xp": 0.0,
			"decks": [{"name": "Default", "cards": default_deck(key)}], "active_deck": 0}
	var entry: Dictionary = cities[key]
	if not entry.get("cards") is Array:
		entry["cards"] = []
		var cards: Array = entry["cards"]
		for tech: Variant in starting_cards(key):
			cards.append(str(tech))
		var level := level_of(key)
		for deck: Dictionary in entry.get("decks", []):
			for tech: Variant in deck.get("cards", []):
				if not cards.has(str(tech)) and int(card_entry(key, str(tech)).get("level", 99)) <= level:
					cards.append(str(tech))
	return entry


func level_of(civ: String) -> int:
	_load()
	var xp := float(city(civ).get("xp", 0.0))
	var levels: Array = data.get("levels", {}).get("levels", [])
	var level := 1
	for index in levels.size():
		if xp >= float(levels[index].get("xp", 0.0)):
			level = maxi(index, 1)
	return level


func level_progress(civ: String) -> Vector2:
	var levels: Array = data.get("levels", {}).get("levels", [])
	var level := level_of(civ)
	var low := float(levels[level].get("xp", 0.0)) if level < levels.size() else 0.0
	var high := float(levels[level + 1].get("xp", low)) if level + 1 < levels.size() else low
	return Vector2(float(city(civ).get("xp", 0.0)) - low, maxf(high - low, 1.0))


func max_deck(civ: String) -> int:
	var levels: Array = data.get("levels", {}).get("levels", [])
	var level := level_of(civ)
	return int(levels[mini(level, levels.size() - 1)].get("max_deck", 20)) if not levels.is_empty() else 20


func card_unlocked(civ: String, tech: String) -> bool:
	return owns(civ, tech)


func active_deck(civ: String) -> Array:
	var entry := city(civ)
	var decks: Array = entry.get("decks", [])
	if decks.is_empty():
		return default_deck(civ)
	var index := clampi(int(entry.get("active_deck", 0)), 0, decks.size() - 1)
	var cards: Array = decks[index].get("cards", [])
	return cards.filter(func(tech: Variant) -> bool: return owns(civ, str(tech))).slice(0, max_deck(civ))


func explorer_name(civ: String) -> String:
	return str(city(civ).get("explorer_name", "Explorer"))


func hero_name(player: int) -> String:
	var civ := MatchSetup.civ_selector(player)
	if player == GameConfig.local_player:
		return explorer_name(civ)
	return str(civ_data(civ).get("hero_name", "Explorer"))


func city_name(civ: String) -> String:
	return str(city(civ).get("city_name", civ))


func reset_match() -> void:
	_match.clear()
	_closed.clear()


func revolt(player: int) -> void:
	if not _match.has(player):
		return
	var entry: Dictionary = _match[player]
	var cards: Array = []
	for card: Dictionary in cards_of(str(entry["civ"])):
		if bool(card.get("revolt", false)) and card_usable(str(card["tech"])):
			cards.append(str(card["tech"]))
	if cards.is_empty():
		return
	entry["deck"] = cards
	for card: String in cards:
		(entry["used"] as Dictionary).erase(card)


func setup_match() -> void:
	reset_match()
	for player in MatchSetup.players():
		var civ := MatchSetup.civ_selector(player)
		var slot := MatchSetup.slot_of(player)
		var deck: Array = slot.get("deck", []) if slot.get("deck") is Array else []
		if player == GameConfig.local_player:
			deck = active_deck(civ)
		if deck.is_empty():
			deck = default_deck(civ)
		_match[player] = {"civ": civ, "xp": 0.0, "total": 0.0, "earned": 0, "bonus": 0, "sent": [], "used": {}, "deck": deck.duplicate(), "transit": [],
			"city": city_name(civ) if player == GameConfig.local_player else str(civ_data(civ).get("city_name", civ))}
		if player == GameConfig.local_player and Net.simulates():
			for tech: Variant in explorer_owned(civ):
				Techs.activate(player, str(tech), false)


func has_player(player: int) -> bool:
	return _match.has(player)


func state(player: int) -> Dictionary:
	return _match.get(player, {})


func deck(player: int) -> Array:
	return state(player).get("deck", [])


func xp(player: int) -> float:
	return float(state(player).get("xp", 0.0))


func total_xp(player: int) -> float:
	return float(state(player).get("total", 0.0))


func ready_count(player: int) -> int:
	var entry := state(player)
	return int(entry.get("earned", 0)) + int(entry.get("bonus", 0)) - (entry.get("sent", []) as Array).size()


func grant_shipments(player: int, count: int) -> void:
	if count <= 0 or not _match.has(player) or not Net.simulates():
		return
	var entry: Dictionary = _match[player]
	entry["bonus"] = int(entry.get("bonus", 0)) + count
	shipment_ready.emit(player)
	xp_changed.emit(player)


func next_cost(player: int) -> float:
	var entry := state(player)
	var index := int(entry.get("earned", 0))
	var cost := FIRST_SHIPMENT + SHIPMENT_STEP * index + SHIPMENT_STEP_GROWTH * index * (index - 1) * 0.5
	return roundf(cost * Factions.shipment_factor(str(entry.get("civ", "")), SHIPMENT_FACTORS))


func add_xp(player: int, amount: float) -> void:
	if amount <= 0.0 or not _match.has(player) or not Net.simulates():
		return
	var entry: Dictionary = _match[player]
	entry["xp"] = float(entry["xp"]) + amount
	entry["total"] = float(entry["total"]) + amount
	var cost := next_cost(player)
	while float(entry["xp"]) >= cost:
		entry["xp"] = float(entry["xp"]) - cost
		entry["earned"] = int(entry["earned"]) + 1
		shipment_ready.emit(player)
		cost = next_cost(player)
	xp_changed.emit(player)


func in_transit(player: int) -> Dictionary:
	var transit: Array = state(player).get("transit", [])
	return transit[0] if not transit.is_empty() else {}


func queued(player: int) -> int:
	return maxi((state(player).get("transit", []) as Array).size() - 1, 0)


func queued_text(player: int) -> String:
	var waiting := queued(player)
	return "  (+%d queued)" % waiting if waiting > 0 else ""


func used(player: int, card: String) -> int:
	return int(state(player).get("used", {}).get(card, 0))


func set_access(player: int, open: bool) -> void:
	if open:
		_closed.erase(player)
	else:
		_closed[player] = true


func card_problem(player: int, card: String) -> String:
	var entry := state(player)
	if entry.is_empty():
		return "no home city"
	if _closed.has(player):
		return "no contact with the Home City"
	var info := card_entry(str(entry["civ"]), card)
	if info.is_empty() or not deck(player).has(card):
		return "not in your deck"
	var age := int(info.get("age", 0))
	if Economy.age(player) < age:
		return "needs the %s" % Economy.AGE_NAMES[clampi(age, 0, Economy.AGE_NAMES.size() - 1)]
	var limit := int(info.get("max_count", 1))
	if bool(info.get("infinite_in_last_age", false)) and Economy.age(player) >= LAST_AGE:
		limit = -1
	if limit >= 0 and used(player, card) >= limit:
		return "already sent"
	if not card_usable(card):
		return "not available in 3rdAge yet"
	if ready_count(player) <= 0:
		return "no shipment ready (%d / %d XP)" % [floori(xp(player)), roundi(next_cost(player))]
	return ""


func card_usable(card: String) -> bool:
	for effect: Dictionary in Techs.entry(card).get("effects", []):
		var subtype := str(effect.get("subtype", "")).to_lower()
		if SHIP_SUBTYPES.has(subtype) or subtype == Techs.SHIP_IF_TECH:
			if not AssetCache.unit(str(effect.get("unittype", ""))).is_empty():
				return true
	return Techs.is_supported(card)


func shipped(card: String, player := -1) -> Array:
	var result: Array = []
	var receiver := player if player >= 0 else GameConfig.local_player
	for effect: Dictionary in Techs.entry(card).get("effects", []):
		var subtype := str(effect.get("subtype", "")).to_lower()
		if subtype == Techs.SHIP_IF_TECH:
			if Techs.status(receiver, str(effect.get("tech", ""))) == "unobtainable":
				continue
		elif not SHIP_SUBTYPES.has(subtype):
			continue
		var unit_name := str(effect.get("unittype", ""))
		var count := int(float(effect.get("amount", 1.0)))
		if unit_name != "" and count > 0 and not AssetCache.unit(unit_name).is_empty():
			result.append([unit_name, count])
		var second := str(effect.get("unittype2", ""))
		var second_count := int(float(effect.get("amount2", 0.0)))
		if second != "" and second_count > 0 and not AssetCache.unit(second).is_empty():
			result.append([second, second_count])
	return result


func send(player: int, card: String) -> String:
	if Net.is_client():
		Net.request_card(card)
		return ""
	var problem := card_problem(player, card)
	if problem != "":
		return problem
	var entry: Dictionary = _match[player]
	entry["sent"].append(card)
	entry["used"][card] = used(player, card) + 1
	entry["transit"].append({"card": card, "left": SHIPMENT_SECONDS})
	shipment_sent.emit(player, card)
	return ""


func cancel(player: int, index: int) -> String:
	if Net.is_client():
		Net.request_card_cancel(index)
		return ""
	if not _match.has(player):
		return "no home city"
	var entry: Dictionary = _match[player]
	var transit: Array = entry["transit"]
	if index < 0 or index >= transit.size():
		return "that shipment has already arrived"
	var card := str(transit[index]["card"])
	transit.remove_at(index)
	var sent: Array = entry["sent"]
	var last := sent.rfind(card)
	if last >= 0:
		sent.remove_at(last)
	entry["used"][card] = maxi(used(player, card) - 1, 0)
	shipment_cancelled.emit(player, card)
	return ""


func _physics_process(delta: float) -> void:
	if not Net.simulates():
		return
	for player: int in _match:
		var transit: Array = _match[player]["transit"]
		if transit.is_empty():
			continue
		var head: Dictionary = transit[0]
		head["left"] = float(head["left"]) - delta * Economy.speed_factor(player)
		if float(head["left"]) <= 0.0:
			transit.pop_front()
			_deliver(player, str(head["card"]))


func _deliver(player: int, card: String) -> void:
	for receiver: int in receivers(player, card):
		Techs.activate(receiver, card, false)
		Net.world_event("tech", [receiver, card])
		shipment_arrived.emit(receiver, card)


func receivers(player: int, card: String) -> Array[int]:
	var result: Array[int] = [player]
	if not (Techs.entry(card).get("flags", []) as Array).has(Techs.TEAM_FLAG) or GameConfig.team_of(player) == 0:
		return result
	for other: int in _match:
		if other != player and not GameConfig.is_enemy(player, other) and Techs.has_player(other):
			result.append(other)
	return result


func card_text(card: String, player := -1) -> String:
	var parts: Array[String] = []
	for item: Array in shipped(card, player):
		parts.append("%d %s" % [int(item[1]), str(AssetCache.unit(str(item[0])).get("display_name", item[0]))])
	return ", ".join(parts)


func best_card(player: int) -> String:
	for card: Variant in deck(player):
		if card_problem(player, str(card)) == "":
			return str(card)
	return ""


func finish_match(player: int) -> float:
	if not _match.has(player):
		return 0.0
	var civ := str(_match[player]["civ"])
	var earned := total_xp(player)
	var entry := city(civ)
	entry["xp"] = float(entry.get("xp", 0.0)) + earned
	save_career()
	return earned


func snapshot() -> Dictionary:
	var result := {}
	for player: int in _match:
		var entry: Dictionary = _match[player]
		var transit := in_transit(player)
		var waiting: Array = (entry["transit"] as Array).slice(1).map(func(item: Dictionary) -> String: return str(item["card"]))
		result[player] = [entry["xp"], entry["total"], entry["earned"], entry["sent"], entry["used"], str(transit.get("card", "")), float(transit.get("left", 0.0)), waiting, int(entry.get("bonus", 0))]
	return result


func apply_snapshot(values: Dictionary) -> void:
	for player: int in values:
		if not _match.has(player):
			continue
		var row: Array = values[player]
		var entry: Dictionary = _match[player]
		entry["xp"] = float(row[0])
		entry["total"] = float(row[1])
		entry["earned"] = int(row[2])
		entry["sent"] = row[3]
		entry["used"] = row[4]
		entry["transit"] = [{"card": row[5], "left": row[6]}] if str(row[5]) != "" else []
		if row.size() > 7 and not (entry["transit"] as Array).is_empty():
			for card: Variant in row[7]:
				entry["transit"].append({"card": str(card), "left": SHIPMENT_SECONDS})
		if row.size() > 8:
			entry["bonus"] = int(row[8])
