class_name MenuShots
extends Node

var out_dir := ""
var start_map := ""
var menu: Control = null


func _ready() -> void:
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


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw


func _shot(label: String) -> void:
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("MENU %s" % label)
