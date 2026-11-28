class_name DeckShots
extends Node

const NATIONS := ["British", "XPSioux", "Japanese", "Indians", "XPAztec"]
const TEST_XP := 150000.0

var out_dir := ""
var menu: Control = null


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _wait(1.5)
	var saved: Dictionary = HomeCity.career.duplicate(true)
	for nation: String in NATIONS:
		await _nation(nation)
	HomeCity.career = saved
	_check_shipping()
	print("DECK done")
	get_tree().quit()


func _nation(nation: String) -> void:
	var civ := nation.to_lower()
	HomeCity.career["nation"] = nation
	HomeCity.career["cities"].erase(civ)
	var start_owned := HomeCity.owned(civ).size()
	HomeCity.city(civ)["xp"] = TEST_XP
	var empire := EditEmpire.new()
	menu.add_child(empire)
	await _wait(0.6)
	_shot("deck_%s_1_start" % civ)
	var buildings := HomeCity.buildings_of(civ)
	var titles: Array[String] = []
	for building: Dictionary in buildings:
		titles.append("%s (%d)" % [str(building.get("title", "")), (building.get("cards", []) as Array).size()])
	print("DECK %s: style %s, buildings %s, starting cards %d, level %d, new cards %d" % [civ, HomeCity.style_of(civ), ", ".join(titles), start_owned,
		HomeCity.level_of(civ), HomeCity.new_cards(civ)])
	var unlockable := ""
	var blocked := ""
	for spot: Dictionary in buildings[0].get("cards", []):
		var tech := str(spot.get("tech", ""))
		var problem := HomeCity.unlock_problem(civ, tech)
		if problem == "" and unlockable == "":
			unlockable = tech
		elif problem.begins_with("needs") and blocked == "":
			blocked = tech + " (" + problem + ")"
	print("DECK %s: first unlockable %s, first blocked %s" % [civ, unlockable, blocked])
	if unlockable != "":
		empire.call("_on_inventory_click", unlockable)
		await _wait(0.4)
		_shot("deck_%s_2_unlock_dialog" % civ)
		var dialog := empire.get("_dialog") as Control
		for child in dialog.get_children():
			var button := child as Button
			if button and button.text == "Accept":
				button.pressed.emit()
		await _wait(0.4)
		print("DECK %s: unlocked %s -> owned %s, new cards %d, owned %d" % [civ, unlockable, HomeCity.owns(civ, unlockable), HomeCity.new_cards(civ), HomeCity.owned(civ).size()])
		empire.call("_on_inventory_click", unlockable)
		await _wait(0.3)
	var deck: Array = empire.call("_deck_cards")
	print("DECK %s: deck %d / %d, has new card %s" % [civ, deck.size(), HomeCity.max_deck(civ), deck.has(unlockable)])
	_shot("deck_%s_3_after" % civ)
	empire.set("_building", 1)
	empire.call("_refresh_tabs")
	empire.call("_refresh_inventory")
	await _wait(0.3)
	_shot("deck_%s_4_second_building" % civ)
	(empire.get("_by_age") as CheckBox).button_pressed = true
	await _wait(0.3)
	_shot("deck_%s_5_by_age" % civ)
	empire.queue_free()
	await _wait(0.2)


func _check_shipping() -> void:
	HomeCity.reset_match()
	MatchSetup.slots[0]["civ"] = "British"
	HomeCity.setup_match()
	var player := GameConfig.local_player
	HomeCity.state(player)["deck"] = ["HCShipSettlers3"]
	HomeCity.state(player)["earned"] = 1
	print("DECK shipping: 3 Settlers in the Discovery Age -> '%s'" % HomeCity.card_problem(player, "HCShipSettlers3"))
	HomeCity.reset_match()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw


func _shot(label: String) -> void:
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("DECK shot %s" % label)
