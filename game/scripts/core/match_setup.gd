extends Node

signal changed

const MAX_PLAYERS := 8
const HANDMADE_MAP := "handmade"
const HANDMADE_TITLE := "Twin Fords"
const MIN_MAP_TILES := 48
const KIND_HUMAN := "human"
const KIND_BOT := "bot"
const KIND_OPEN := "open"
const KIND_CLOSED := "closed"
const CIVS := ["British", "French", "Spanish", "Dutch", "Portuguese", "Germans", "Russians", "Ottomans",
	"XPIroquois", "XPSioux", "XPAztec", "Japanese", "Chinese", "Indians"]
const CIV_LABELS := {"XPIroquois": "Iroquois", "XPSioux": "Sioux", "XPAztec": "Aztecs"}
const COLOR_NAMES := ["Blue", "Red", "Yellow", "Purple", "Green", "Orange", "Teal", "Pink", "Black", "White", "Royal Blue", "Olive", "Sandy", "Icy"]
const COLORS := [Color(0.16, 0.36, 0.95), Color(0.86, 0.12, 0.09), Color(0.95, 0.85, 0.15), Color(0.55, 0.2, 0.75),
	Color(0.2, 0.7, 0.25), Color(0.95, 0.5, 0.1), Color(0.15, 0.75, 0.75), Color(0.95, 0.45, 0.7),
	Color(0.17, 0.17, 0.19), Color(0.96, 0.96, 0.94), Color(0.09, 0.1, 0.47), Color(0.47, 0.5, 0.14), Color(0.86, 0.71, 0.47), Color(0.66, 0.88, 0.98)]
const TEAM_NAMES := ["-", "1", "2", "3", "4"]
const DIFFICULTIES := ["Easy", "Moderate", "Hard", "Expert"]
const DEFAULT_DIFFICULTY := 1
const BOT_LEADERS := {"British": "Queen Elizabeth", "French": "Napoleon", "Spanish": "Queen Isabella", "Dutch": "Maurice of Nassau",
	"Portuguese": "Henry the Navigator", "Germans": "Frederick the Great", "Russians": "Ivan the Terrible", "Ottomans": "Suleiman",
	"XPIroquois": "Hiawatha", "XPSioux": "Gall", "XPAztec": "Cuauhtemoc", "Japanese": "Tokugawa", "Chinese": "Kangxi", "Indians": "Akbar"}
const NUMERALS := ["", "", "II", "III", "IV", "V", "VI", "VII", "VIII"]
const RANDOM_MAP_GROUP := "Random Maps"
const RANDOM_MAP_PREFIX := "rm_"
const CUSTOM_GROUP := "Custom"

var map_id := HANDMADE_MAP
var lan := false
var fog_of_war := true
var cheats := true
var player_name := "Explorer"
var slots: Array[Dictionary] = []
var game_seed := 0
var _titles: Dictionary = {}
var _entries: Dictionary = {}


func _ready() -> void:
	reset()


func reset() -> void:
	slots.clear()
	for index in MAX_PLAYERS:
		slots.append({"kind": KIND_OPEN if index < 2 else KIND_CLOSED, "name": "", "civ": CIVS[index % CIVS.size()],
			"color": index, "team": 0, "peer": 0})
	slots[0] = {"kind": KIND_HUMAN, "name": player_name, "civ": "British", "color": 0, "team": 1, "peer": 1}
	slots[1] = {"kind": KIND_BOT, "name": "", "civ": "French", "color": 1, "team": 2, "peer": 0, "difficulty": DEFAULT_DIFFICULTY}
	name_bots()
	map_id = HANDMADE_MAP
	fog_of_war = true
	cheats = true
	var home := get_node_or_null("/root/HomeCity")
	if home:
		home.apply_to_lobby()
	changed.emit()


func set_slot(index: int, values: Dictionary) -> void:
	if index < 0 or index >= slots.size():
		return
	var slot := slots[index]
	if values.get("faction") is Dictionary:
		Factions.adopt(values["faction"])
	for key: String in values:
		if key != "faction":
			slot[key] = values[key]
	attach_faction(slot)
	if slot["kind"] in [KIND_OPEN, KIND_CLOSED]:
		slot["name"] = ""
		slot["peer"] = 0
	if values.has("kind") or values.has("civ") or (slot["kind"] == KIND_BOT and str(slot["name"]) == ""):
		name_bots()
	changed.emit()


func attach_faction(slot: Dictionary) -> void:
	if Factions.is_faction(str(slot.get("civ", ""))):
		slot["faction"] = Factions.export(str(slot["civ"]))
	else:
		slot.erase("faction")


func nations() -> Array[String]:
	var result: Array[String] = []
	for civ: String in CIVS:
		result.append(civ)
	for id in Factions.ids():
		result.append(id)
	return result


func is_nation(civ: String) -> bool:
	return CIVS.has(civ) or Factions.is_faction(civ)


func leaders_of(civ: String) -> Array[String]:
	var result: Array[String] = []
	if Factions.is_faction(civ):
		for member: Variant in Factions.entry(civ).get("civs", []):
			for leader in leaders_of(str(member)):
				if not result.has(leader):
					result.append(leader)
		return result
	var imported: Dictionary = AssetCache.manifest.get("personalities", {})
	for entry: Variant in imported.get(civ.to_lower(), []):
		var leader := str((entry as Dictionary).get("name", "")) if entry is Dictionary else str(entry)
		if leader != "" and not result.has(leader):
			result.append(leader)
	if result.is_empty():
		result.append(str(BOT_LEADERS.get(civ, civ_label(civ))))
	return result


func name_bots() -> void:
	var used: Array[String] = []
	for slot in slots:
		if slot["kind"] != KIND_BOT:
			continue
		var leaders := leaders_of(str(slot["civ"]))
		var chosen := ""
		for leader in leaders:
			if not used.has(leader):
				chosen = leader
				break
		var number := 2
		while chosen == "" and number < NUMERALS.size():
			var numbered := "%s %s" % [leaders[0], NUMERALS[number]]
			if not used.has(numbered):
				chosen = numbered
			number += 1
		if chosen == "":
			chosen = "%s %d" % [leaders[0], used.size() + 1]
		slot["name"] = chosen
		used.append(chosen)


func active() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in slots:
		if slot["kind"] in [KIND_HUMAN, KIND_BOT]:
			result.append(slot)
	return result


func player_of(index: int) -> int:
	return index + 1


func players() -> Array[int]:
	var result: Array[int] = []
	for index in slots.size():
		if slots[index]["kind"] in [KIND_HUMAN, KIND_BOT]:
			result.append(player_of(index))
	return result


func slot_of(player: int) -> Dictionary:
	var index := player - 1
	return slots[index] if index >= 0 and index < slots.size() else {}


func is_bot(player: int) -> bool:
	return str(slot_of(player).get("kind", "")) == KIND_BOT


static func civ_label(civ: String) -> String:
	if Factions.is_faction(civ):
		return Factions.label(civ)
	if CIV_LABELS.has(civ) or CIVS.has(civ):
		return str(CIV_LABELS.get(civ, civ))
	return str(Techs.native_entry(civ).get("display_name", civ))


static func civ_from_label(text: String) -> String:
	for civ: String in CIVS:
		if civ.to_lower() == text.to_lower() or civ_label(civ).to_lower() == text.to_lower():
			return civ
	for id in Factions.ids():
		if id == text.to_lower() or Factions.label(id).to_lower() == text.to_lower():
			return id
	return ""


func civ_selector(player: int) -> String:
	return str(slot_of(player).get("civ", "British")).to_lower()


func remote_humans() -> int:
	var count := 0
	for slot in slots:
		if slot["kind"] == KIND_HUMAN and int(slot.get("peer", 1)) != 1:
			count += 1
	return count


func problem() -> String:
	var playing := active()
	if playing.size() < 2:
		return "At least two players are needed."
	var teams := {}
	for slot in playing:
		teams[int(slot["team"]) if int(slot["team"]) > 0 else -playing.find(slot) - 1] = true
	if teams.size() < 2:
		return "Everyone is on the same team."
	var map_size := 2 if map_id == HANDMADE_MAP else 0
	if map_size > 0 and playing.size() > MAX_PLAYERS:
		return "Too many players for this map."
	return ""


func apply() -> void:
	Cheats.sudden_death = false
	GameConfig.player_teams.clear()
	GameConfig.player_colors.clear()
	GameConfig.local_player = player_of(Lan.local_slot()) if Net.online() else GameConfig.LOCAL_PLAYER
	for index in slots.size():
		var slot := slots[index]
		if not slot["kind"] in [KIND_HUMAN, KIND_BOT]:
			continue
		var player := player_of(index)
		GameConfig.player_teams[player] = int(slot["team"])
		GameConfig.player_colors[player] = COLORS[int(slot["color"]) % COLORS.size()]
	if game_seed == 0:
		game_seed = randi()


func to_dict() -> Dictionary:
	return {"map": map_id, "slots": slots.duplicate(true), "lan": lan, "fog_of_war": fog_of_war, "cheats": cheats}


func from_dict(data: Dictionary) -> void:
	map_id = str(data.get("map", HANDMADE_MAP))
	fog_of_war = bool(data.get("fog_of_war", true))
	cheats = bool(data.get("cheats", true))
	var incoming: Array = data.get("slots", [])
	for index in mini(incoming.size(), slots.size()):
		slots[index] = (incoming[index] as Dictionary).duplicate(true)
		if slots[index].get("faction") is Dictionary:
			Factions.adopt(slots[index]["faction"])
	changed.emit()


func maps() -> Array[Dictionary]:
	var result: Array[Dictionary] = [{"id": HANDMADE_MAP, "title": HANDMADE_TITLE, "group": "3rdAge", "size": [150, 150], "players": 2}]
	var converted: Dictionary = AssetCache.manifest.get("maps", {})
	var keys := converted.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ga := str(converted[a].get("group", ""))
		var gb := str(converted[b].get("group", ""))
		return a < b if ga == gb else ga < gb)
	for key: String in keys:
		var entry: Dictionary = converted[key]
		var size: Array = entry.get("size", [0, 0])
		if key.contains("cine") or int(size[0]) < MIN_MAP_TILES or int(size[1]) < MIN_MAP_TILES:
			continue
		var title := str(entry.get("title", key))
		if title == key:
			var parent := key.rstrip("abcdefghij")
			if parent != key and converted.has(parent) and str(converted[parent].get("title", parent)) != parent:
				title = "%s (part %s)" % [str(converted[parent].get("title", parent)), key.substr(parent.length()).to_upper()]
		result.append({"id": key, "title": title, "group": str(entry.get("group", "")), "size": size, "players": int(entry.get("players", 0))})
	for custom in MapData.custom_maps():
		result.append(custom)
	_titles.clear()
	_entries.clear()
	for entry: Dictionary in result:
		var random := str(entry["group"]) == RANDOM_MAP_GROUP or str(entry["id"]).begins_with(RANDOM_MAP_PREFIX)
		entry["random"] = random
		entry["max_players"] = MAX_PLAYERS if random else int(entry["players"])
		_titles[str(entry["id"])] = str(entry["title"])
		_entries[str(entry["id"])] = entry
	return result


func skirmish_map(entry: Dictionary) -> bool:
	return bool(entry.get("random", false)) or str(entry.get("id", "")) == HANDMADE_MAP or str(entry.get("group", "")) == CUSTOM_GROUP


func map_title(id: String) -> String:
	if not _titles.has(id):
		maps()
	return str(_titles.get(id, id))


func map_entry(id: String) -> Dictionary:
	if not _entries.has(id):
		maps()
	return _entries.get(id, {})


func supports(entry: Dictionary, count: int) -> bool:
	return count <= 0 or int(entry.get("max_players", entry.get("players", 0))) >= count
