class_name MenuShots
extends Node

const LOBBY_ONLY := "--menu-lobby"
const SETUP_ONLY := "--menu-setup"
const PREVIEW_TRIES := 100

var out_dir := ""
var start_map := ""
var menu: Control = null


func _ready() -> void:
	if OS.get_cmdline_user_args().has(LOBBY_ONLY):
		await _lobby_shots()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has(SETUP_ONLY):
		await _setup_shots()
		get_tree().quit()
		return
	await _wait(1.5)
	_shot("menu_01_main")
	var empire := EditEmpire.new()
	menu.add_child(empire)
	await _wait(0.6)
	_shot("menu_07_edit_empire")
	var nation := empire.get("_nation") as OptionButton
	nation.select(MatchSetup.CIVS.find("Ottomans"))
	nation.item_selected.emit(nation.selected)
	await _wait(0.5)
	_shot("menu_08_edit_empire_ottomans")
	print("MENU empire: %s level %d, deck %d / %d, explorer '%s', city '%s'" % [empire.get("_civ"), HomeCity.level_of(empire.get("_civ")),
		HomeCity.active_deck(empire.get("_civ")).size(), HomeCity.max_deck(empire.get("_civ")), HomeCity.explorer_name(empire.get("_civ")), HomeCity.city_name(empire.get("_civ"))])
	nation.select(0)
	nation.item_selected.emit(0)
	empire.close()
	await _wait(0.3)
	menu.call("_open_single_player")
	await _wait(0.4)
	_shot("menu_09_single_player")
	menu.call("_close_chooser")
	menu.call("_open_campaign")
	await _wait(0.6)
	_shot("menu_10_campaign")
	var campaign_menu: CampaignMenu = menu.find_children("*", "CampaignMenu", true, false)[0] as CampaignMenu
	var listed := campaign_menu.get("_campaign_list") as ItemList
	print("MENU campaigns: %d, nodes listed %d, play %s" % [listed.item_count, (campaign_menu.get("_node_list") as ItemList).item_count, not (campaign_menu.get("_play") as Button).disabled])
	if listed.item_count > 3:
		listed.select(3)
		listed.item_selected.emit(3)
		await _wait(0.4)
		_shot("menu_11_campaign_warchief")
	campaign_menu.close()
	await _wait(0.3)
	menu.call("_open_lobby", false)
	await _wait(0.6)
	MatchSetup.set_slot(2, {"kind": MatchSetup.KIND_BOT})
	MatchSetup.set_slot(3, {"kind": MatchSetup.KIND_BOT, "team": 1})
	await _wait(0.4)
	_shot("menu_02_lobby")
	var lobby: Node = menu.get("_lobby")
	(lobby.get("_lan_box") as CheckBox).button_pressed = true
	await _wait(2.5)
	_shot("menu_03_lan")
	print("MENU lan hosting=%s games=%d status=%s" % [Lan.hosting, Lan.games.size(), Lan.status])
	(lobby.get("_lan_box") as CheckBox).button_pressed = false
	var options := OptionsMenu.new()
	menu.add_child(options)
	await _wait(0.5)
	_shot("menu_04_options")
	var tabs := options.find_children("*", "TabContainer", true, false)
	if not tabs.is_empty():
		(tabs[0] as TabContainer).current_tab = 1
		await _wait(0.3)
		_shot("menu_06_controls")
	options.close()
	if start_map == "":
		get_tree().quit()
		return
	MatchSetup.map_id = start_map
	MatchSetup.changed.emit()
	await _wait(0.3)
	reparent(get_tree().root)
	lobby.call("_start_game")
	await _wait(8.0)
	var main := get_tree().current_scene
	print("MENU match map=%s players=%s bots=%d teams=%s starts=%s" % [MatchSetup.map_id, str(MatchSetup.players()), (main.get("bots") as Array).size(),
		str(GameConfig.player_teams), str(main.get("starts"))])
	_shot("menu_05_match")
	get_tree().quit()


func _lobby_shots() -> void:
	await _wait(1.0)
	menu.call("_open_lobby", false)
	await _wait(0.5)
	var lobby: Node = menu.get("_lobby")
	MatchSetup.set_slot(2, {"kind": MatchSetup.KIND_BOT})
	MatchSetup.set_slot(3, {"kind": MatchSetup.KIND_BOT, "team": 1})
	await _preview_ready()
	_shot("lobby_01_default")
	_print_bots("default")
	_print_columns(lobby)
	var rows: Array = lobby.get("_rows")
	_pick((rows[2] as Dictionary)["civ"] as OptionButton, MatchSetup.CIVS.find("Germans"))
	_pick((rows[3] as Dictionary)["civ"] as OptionButton, MatchSetup.CIVS.find("French"))
	await _wait(0.3)
	_print_bots("after nation change")
	_shot("lobby_02_nations_changed")
	var filter := lobby.get("_filter") as OptionButton
	_pick(filter, 2)
	await _preview_ready()
	_print_list(lobby, filter.get_item_text(filter.selected))
	_shot("lobby_03_filter_3_from_twin_fords")
	_pick(filter, 0)
	MatchSetup.map_id = "rm_amazonia"
	MatchSetup.changed.emit()
	await _preview_ready()
	_shot("lobby_03_amazonia")
	_pick(filter, 3)
	await _preview_ready()
	_print_list(lobby, filter.get_item_text(filter.selected))
	_shot("lobby_04_filter_4")
	var ids: Array = lobby.get("_map_ids")
	for map_id: String in ids:
		if map_id != "" and not bool(MatchSetup.map_entry(map_id).get("random", false)):
			MatchSetup.map_id = map_id
			MatchSetup.changed.emit()
			break
	await _preview_ready()
	_shot("lobby_05_scenario")
	_pick(filter, 7)
	await _preview_ready()
	_print_list(lobby, filter.get_item_text(filter.selected))
	_shot("lobby_06_filter_8")
	var nation := (rows[2] as Dictionary)["civ"] as OptionButton
	nation.show_popup()
	await _wait(0.5)
	_shot("lobby_07_nation_popup")
	nation.get_popup().hide()
	_pick(filter, 0)
	await _wait(0.3)
	var started := Time.get_ticks_msec()
	var all_ids: Array[String] = []
	for entry: Dictionary in MatchSetup.maps():
		all_ids.append(str(entry["id"]))
		MapPreview.request(str(entry["id"]))
	var missing: Array = []
	for _attempt in PREVIEW_TRIES * 6:
		await _wait(0.1)
		missing = all_ids.filter(func(map_id: String) -> bool: return MapPreview.result(map_id).is_empty())
		if missing.is_empty():
			break
	var blank := all_ids.filter(func(map_id: String) -> bool: return MapPreview.result(map_id).get("texture") == null)
	print("MENU previews: %d maps in %d ms, pending %d, without picture %s" % [all_ids.size(), Time.get_ticks_msec() - started, missing.size(), str(blank)])
	for map_id: String in ["rm_carolina", "rm_texaslarge", "rm_yukon", "rm_honshu"]:
		MatchSetup.map_id = map_id
		MatchSetup.changed.emit()
		await _wait(0.3)
		_shot("lobby_08_%s" % map_id)


func _pick(button: OptionButton, index: int) -> void:
	button.select(index)
	button.item_selected.emit(index)


func _preview_ready() -> void:
	var started := Time.get_ticks_msec()
	for _attempt in PREVIEW_TRIES:
		await _wait(0.1)
		if not MapPreview.result(MatchSetup.map_id).is_empty():
			break
	print("MENU preview %s ready after %d ms (picture %s)" % [MatchSetup.map_id, Time.get_ticks_msec() - started, MapPreview.result(MatchSetup.map_id).get("texture") != null])
	await _wait(0.2)


func _print_bots(label: String) -> void:
	var names: Array[String] = []
	for slot: Dictionary in MatchSetup.slots:
		if slot["kind"] in [MatchSetup.KIND_HUMAN, MatchSetup.KIND_BOT]:
			names.append("%s=%s" % [slot["civ"], slot["name"]])
	print("MENU bots %s: %s" % [label, ", ".join(names)])


func _print_columns(lobby: Node) -> void:
	var rows: Array = lobby.get("_rows")
	var header := ((rows[0] as Dictionary)["row"] as Control).get_parent().get_child(0)
	var heads: Array[String] = []
	for cell: Node in header.get_children():
		var label := cell.get_child(0) as Label
		heads.append("%s@%d+%d" % [label.text if label.text != "" else "swatch", int((cell as Control).global_position.x), int((cell as Control).size.x)])
	print("MENU header: %s" % " ".join(heads))
	for index in rows.size():
		var row: Dictionary = rows[index]
		var edges: Array[String] = []
		for key: String in ["who", "name", "civ", "color", "team", "level"]:
			var control := row[key] as Control
			edges.append("%s@%d+%d%s" % [key, int(control.global_position.x), int(control.size.x), "" if control.is_visible_in_tree() else "(hidden)"])
		print("MENU row %d: %s" % [index, " ".join(edges)])


func _print_list(lobby: Node, label: String) -> void:
	var ids: Array = lobby.get("_map_ids")
	var shown := ids.filter(func(map_id: String) -> bool: return map_id != "")
	print("MENU filter %s: %d maps, selected %s" % [label, shown.size(), MatchSetup.map_id])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw


func _shot(label: String) -> void:
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("MENU %s" % label)


func _setup_shots() -> void:
	await _wait(1.0)
	var options := OptionsMenu.new()
	menu.add_child(options)
	var tabs := options.find_children("*", "TabContainer", true, false)
	(tabs[0] as TabContainer).current_tab = 2
	await _wait(0.5)
	_shot("menu_12_game_data")
	options.close()
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.08, 0.07, 0.06)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(backdrop)
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(holder)
	var setup := InstallSetup.new()
	setup.legacy_path = "E:/Games/Age of Empires III"
	setup.de_path = "D:/Steam/steamapps/common/AoE3DE"
	setup.models = "de"
	holder.add_child(setup)
	await _wait(0.4)
	_shot("menu_13_setup")
