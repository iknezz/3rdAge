extends Node

const STARTER := "faction_golden_compass"
const TEST_NAME := "Test Hybrid"
const LOBBY := [
	{"civ": STARTER, "color": 8, "team": 1},
	{"kind": "bot", "civ": "Ottomans", "color": 9, "team": 2},
	{"kind": "bot", "civ": STARTER, "color": 10, "team": 1},
	{"kind": "bot", "civ": "British", "color": 11, "team": 2},
	{"kind": "bot", "civ": "Japanese", "color": 12, "team": 1},
	{"kind": "bot", "civ": "XPAztec", "color": 13, "team": 2},
]

var out_dir := ""
var menu: Control = null
var _passed := 0
var _failed := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var saved: Dictionary = HomeCity.career.duplicate(true)
	await _wait(1.5)
	_shot("faction_01_main_menu")
	await _editor_shots()
	await _lobby_shots()
	HomeCity.career["nation"] = STARTER
	await _empire_shots()
	await _city_shot()
	HomeCity.career = saved
	HomeCity.save_career()
	print("FACTION SHOTS summary: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit()


func _editor_shots() -> void:
	var editor: Control = menu.call("open_factions")
	await _wait(0.8)
	_expect("starter faction listed", Factions.ids().has(STARTER), str(Factions.ids()))
	_shot("faction_02_editor")
	editor.call("new_faction")
	(editor.get("_name") as LineEdit).text = TEST_NAME
	editor.call("set_nations", "British", "Japanese")
	await _wait(0.4)
	_shot("faction_03_new_draft")
	var flag_path := ProjectSettings.globalize_path(Factions.STARTER_FLAG)
	_expect("flag image loads from a file", bool(editor.call("apply_flag_file", flag_path)), flag_path)
	var id: String = editor.call("save_faction")
	_expect("new faction saved", Factions.is_faction(id) and Factions.label(id) == TEST_NAME and ", ".join(Factions.members(id)) == "british, japanese", "%s %s" % [id, str(Factions.members(id))])
	_expect("new faction is a lobby nation", MatchSetup.nations().has(id) and MatchSetup.civ_from_label(TEST_NAME) == id, str(MatchSetup.nations().slice(-2)))
	_expect("saved flag file", FileAccess.file_exists(str(Factions.entry(id).get("flag", ""))), str(Factions.entry(id).get("flag", "")))
	var rules := Techs.civ_rules_of(id)
	print("FACTION SHOTS %s rules: age techs %s, partners %s, starting %s" % [TEST_NAME, str(rules.get("age_techs", [])), str(rules.get("partner_age_techs", [])), str(rules.get("starting_units", []))])
	print("FACTION SHOTS %s home city: %d cards, %d trees: %s" % [TEST_NAME, HomeCity.cards_of(id).size(), HomeCity.buildings_of(id).size(),
		", ".join(HomeCity.buildings_of(id).map(func(b: Dictionary) -> String: return "%s(%d)" % [str(b.get("title", "")), (b.get("cards", []) as Array).size()]))])
	await _wait(0.4)
	_shot("faction_04_saved")
	var shared := Factions.export(id)
	editor.call("delete_faction")
	_expect("test faction deleted", not Factions.is_faction(id) and not MatchSetup.nations().has(id), str(Factions.ids()))
	MatchSetup.from_dict({"map": MatchSetup.map_id, "slots": [{"kind": "human", "name": "Remote", "civ": id, "color": 3, "team": 1, "peer": 2, "faction": shared}]})
	_expect("a LAN guest's faction is known from the slot", Factions.is_faction(id) and Factions.label(id) == TEST_NAME and Factions.flag_image(id) != null and HomeCity.cards_of(id).size() > 200 and not Factions.ids().has(id),
		"%s, %d cards, flag %s" % [Factions.label(id), HomeCity.cards_of(id).size(), str(Factions.flag_image(id).get_size()) if Factions.flag_image(id) else "none"])
	MatchSetup.reset()
	editor.call("select_faction", STARTER)
	editor.call("close")
	await _wait(0.3)


func _lobby_shots() -> void:
	menu.call("_open_lobby", false)
	await _wait(0.8)
	for index in LOBBY.size():
		MatchSetup.set_slot(index, LOBBY[index])
	await _wait(0.6)
	_shot("faction_05_lobby")
	var lines: Array[String] = []
	for slot in MatchSetup.active():
		lines.append("%s=%s (%s, %s)" % [str(slot.get("name", "")), str(slot.get("civ", "")), MatchSetup.civ_label(str(slot.get("civ", ""))), MatchSetup.COLOR_NAMES[int(slot.get("color", 0))]])
	print("FACTION SHOTS lobby: %s" % ", ".join(lines))
	_expect("slot carries the faction definition", MatchSetup.slots[0].get("faction") is Dictionary and str(MatchSetup.slots[0]["faction"].get("name", "")) == "The Golden Compass", str(MatchSetup.slots[0].keys()))
	var leaders := MatchSetup.leaders_of(STARTER)
	_expect("faction bot is led by a Russian or Ottoman leader", leaders.has(str(MatchSetup.slots[2].get("name", "")).trim_suffix(" II")), "%s from %s" % [str(MatchSetup.slots[2].get("name", "")), str(leaders)])
	var lobby: Node = menu.get("_lobby")
	var rows: Array = lobby.get("_rows")
	var nation := (rows[0] as Dictionary)["civ"] as OptionButton
	_expect("lobby row shows the faction", nation.get_item_text(nation.selected) == "The Golden Compass", nation.get_item_text(nation.selected))
	nation.show_popup()
	await _wait(0.5)
	_shot("faction_06_lobby_nations")
	nation.get_popup().hide()
	var colors := (rows[1] as Dictionary)["color"] as OptionButton
	colors.show_popup()
	await _wait(0.5)
	_shot("faction_07_lobby_colors")
	colors.get_popup().hide()
	var copy := MatchSetup.to_dict()
	MatchSetup.from_dict(copy)
	_expect("lobby round trip keeps the faction", str(MatchSetup.slots[0].get("civ", "")) == STARTER and Factions.is_faction(STARTER), str(MatchSetup.slots[0].get("civ", "")))
	lobby.call("_back")
	await _wait(0.4)
	MatchSetup.reset()


func _empire_shots() -> void:
	var empire := EditEmpire.new()
	empire.start_building = "Academy"
	menu.add_child(empire)
	await _wait(1.0)
	_shot("faction_08_edit_empire_academy")
	var civ := str(empire.get("_civ"))
	print("FACTION SHOTS empire: civ %s, city '%s', level %d, owned %d of %d cards, deck %d / %d, trees %s" % [civ, HomeCity.city_name(civ), HomeCity.level_of(civ), HomeCity.owned(civ).size(),
		HomeCity.cards_of(civ).size(), HomeCity.active_deck(civ).size(), HomeCity.max_deck(civ), str(HomeCity.buildings_of(civ).map(func(b: Dictionary) -> String: return str(b.get("name", ""))))])
	_expect("Edit Empire opens the faction", civ == STARTER, civ)
	for index in [0, 2]:
		empire.set("_building", index)
		empire.call("_refresh_tabs")
		empire.call("_refresh_inventory")
		await _wait(0.4)
		_shot("faction_09_edit_empire_tree_%d" % index)
	empire.close()
	await _wait(0.3)


func _city_shot() -> void:
	var view := HomeCityView.new()
	menu.add_child(view)
	await _wait(5.0)
	_shot("faction_10_home_city")
	view.close()
	await _wait(0.3)


func _expect(label: String, passed: bool, detail: String) -> void:
	if passed:
		_passed += 1
	else:
		_failed += 1
	print("FACTION SHOTS %s %s: %s" % ["PASS" if passed else "FAIL", label, detail])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw


func _shot(label: String) -> void:
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("FACTION SHOTS shot %s" % label)
