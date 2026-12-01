extends Node

const NODE_NAME := "FactionTest"
const GRID_STEP := 20.0
const GRID_COLUMNS := 6
const SHARED_BUILDINGS := ["TownCenter", "Market", "Church", "Mill", "Stable", "ArtilleryDepot", "Arsenal", "Saloon", "LivestockPen", "Plantation"]
const OWN_BUILDINGS := ["Blockhouse", "HouseEast", "Barracks", "HouseMed"]
const COPIES := 2
const UNIT_ROW := ["Settler", "Settler", "Settler", "Settler", "Settler", "Settler", "Strelet", "Strelet", "Cossack", "Janissary", "Janissary", "Spahi", "Hussar", "Hussar"]
const COLOR_UNITS := ["Musketeer", "Settler", "Hussar", "Pikeman", "Falconet"]
const COLOR_HOUSE := "Barracks"
const COLOR_CLUSTER_STEP := 16.0
const NEW_COLORS := [8, 9, 10, 11, 12, 13]
const REFERENCE_COLOR := 0

var test: Node = null
var main: Node = null
var out_dir := ""
var _buildings: Array[Building] = []
var _units: Array[Unit] = []
var _center := Vector3.ZERO
var _passed := 0
var _failed := 0
var _clusters: Array = []


static func run(owner: Node, action: String) -> void:
	var helper: Node = owner.get_node_or_null(NODE_NAME)
	if helper == null:
		helper = load("res://scripts/dev/faction_test.gd").new()
		helper.name = NODE_NAME
		helper.set("test", owner)
		helper.set("main", owner.get("main"))
		helper.set("out_dir", owner.get("out_dir"))
		owner.add_child(helper)
	await helper.call("step", action)


func step(action: String) -> void:
	match action:
		"check":
			_check_data()
		"grid":
			_place_grid()
		"grid_report":
			_grid_report()
		"grid_shot":
			var rows := ceili(float(_buildings.size()) / GRID_COLUMNS)
			var middle := _center - Vector3(0.0, 0.0, (rows - 1) * GRID_STEP * 0.5)
			middle.y = WorldMap.height(middle.x, middle.z)
			await _camera_shot("hybrid_buildings", middle + Vector3(0.0, rows * GRID_STEP * 0.6 + 16.0, rows * GRID_STEP * 0.55 + 30.0), middle, 60.0)
		"units_shot":
			if not _units.is_empty():
				var at := _units[_units.size() / 2].global_position
				await _camera_shot("hybrid_units", at + Vector3(0.0, 9.0, 16.0), at, 55.0)
		"age_up":
			Economy.jump_to_age(GameConfig.LOCAL_PLAYER, 2)
		"age_report":
			var me: int = GameConfig.LOCAL_PLAYER
			for tech: String in ["ColonializeRussian", "ColonializeOttoman", "FortressizeRussian", "FortressizeOttoman"]:
				_expect("age tech %s active" % tech, Techs.is_active(me, tech), "age %d" % Economy.age(me))
		"deck_shot":
			main.hud.toggle_shipment_menu()
			await _wait(0.8)
			await _shot("hybrid_deck")
			main.hud.toggle_shipment_menu()
		"hud_shot":
			await _shot("hybrid_hud")
		"summary":
			print("FACTION TEST summary: %d passed, %d failed" % [_passed, _failed])
		"bot_report":
			_bot_report()
		"fort":
			await _fort_check()
		"cheats":
			await _cheat_check()
		"colors":
			_color_rows()
		"colors_shot":
			await _color_shots()
		"colors_minimap":
			GameConfig.player_colors[1] = MatchSetup.COLORS[8]
			GameConfig.player_colors[2] = MatchSetup.COLORS[9]
			if not main.session.in_rts():
				main.session.toggle_rts()
			await _wait(1.5)
			await _shot("colors_minimap_black_white")
			GameConfig.player_colors[1] = MatchSetup.COLORS[11]
			GameConfig.player_colors[2] = MatchSetup.COLORS[13]
			await _wait(0.5)
			await _shot("colors_minimap_olive_icy")
			GameConfig.player_colors[1] = MatchSetup.COLORS[8]
			GameConfig.player_colors[2] = MatchSetup.COLORS[9]
		"result":
			main.call("_show_result", "victory", "Colour check: black against white.", 0)
			await _wait(1.0)
			await _shot("colors_result")


func _check_data() -> void:
	var me: int = GameConfig.LOCAL_PLAYER
	var civ := Techs.civ_of(me)
	_expect("player 1 plays a custom faction", Factions.is_faction(civ), civ)
	_expect("faction name", MatchSetup.civ_label(civ) == "The Golden Compass", MatchSetup.civ_label(civ))
	_expect("members", ", ".join(Factions.members(civ)) == "russians, ottomans", str(Factions.members(civ)))
	var buildings := Economy.buildings_for(me)
	for name: String in ["Blockhouse", "HouseEast", "TownCenter", "Market"]:
		_expect("buildings list %s" % name, buildings.has(name), "")
	var listed: Array[String] = []
	for item: Dictionary in Economy.civ_entry(me).get("buildings", []):
		listed.append(str(item.get("name", "")))
	for name: String in ["Barracks", "HouseMed", "Blockhouse"]:
		_expect("civ entry lists %s" % name, listed.has(name), "")
	print("FACTION TEST buildings now: %s" % ", ".join(buildings))
	var trainable := Economy.trainable_for(me)
	print("FACTION TEST trainable now: %s" % ", ".join(trainable))
	for name: String in ["Settler", "Explorer"]:
		_expect("trainable %s" % name, trainable.has(name), "")
	var units: Array[String] = []
	for item: Dictionary in Economy.civ_entry(me).get("units", []):
		units.append(str(item.get("name", "")))
	for name: String in ["Strelet", "Cossack", "Janissary", "Spahi", "AbusGun"]:
		_expect("civ entry lists unit %s" % name, units.has(name), "")
	for tech: String in ["Age0Russian", "Age0Ottoman"]:
		_expect("start tech %s active" % tech, Techs.is_active(me, tech), "")
	var limit := Techs.build_limit(me, "Settler")
	_expect("Settler limit follows the lead nation (Russians)", limit > 25 or limit < 0, "limit %d" % limit)
	_expect("Russian TC trains Settlers in threes", Techs.batch_size(me, "TownCenter", "Settler") == 3, str(Techs.batch_size(me, "TownCenter", "Settler")))
	_expect("Russian Blockhouse batches Strelets", Techs.batch_size(me, "Blockhouse", "Strelet") == 10, str(Techs.batch_size(me, "Blockhouse", "Strelet")))
	_expect("villager", Economy.villager_for(me) == "Settler", Economy.villager_for(me))
	_expect("no wonders", not Economy.uses_wonders(me), "")
	var cards := HomeCity.cards_of(civ)
	var seen := {}
	var doubles := 0
	for card: Dictionary in cards:
		var tech := str(card.get("tech", "")).to_lower()
		doubles += 1 if seen.has(tech) else 0
		seen[tech] = true
	var russian := HomeCity.cards_of("russians").size()
	var ottoman := HomeCity.cards_of("ottomans").size()
	_expect("Home City cards merged without duplicates", doubles == 0 and cards.size() > maxi(russian, ottoman) and cards.size() < russian + ottoman, "%d cards (Russians %d, Ottomans %d), %d duplicates" % [cards.size(), russian, ottoman, doubles])
	var placed := 0
	var spots := {}
	for building: Dictionary in HomeCity.buildings_of(civ):
		for spot: Dictionary in building.get("cards", []):
			placed += 1
			spots[str(spot.get("tech", "")).to_lower()] = true
	_expect("every merged card sits in one tree once", placed == spots.size(), "%d spots, %d distinct, %d buildings" % [placed, spots.size(), HomeCity.buildings_of(civ).size()])
	var deck := HomeCity.deck(me)
	var from_russians := deck.filter(func(tech: Variant) -> bool: return not HomeCity.card_entry("russians", str(tech)).is_empty() and HomeCity.card_entry("ottomans", str(tech)).is_empty()).size()
	var from_ottomans := deck.filter(func(tech: Variant) -> bool: return not HomeCity.card_entry("ottomans", str(tech)).is_empty() and HomeCity.card_entry("russians", str(tech)).is_empty()).size()
	_expect("match deck mixes both nations", from_russians > 0 and from_ottomans > 0, "%d cards: %d Russian-only, %d Ottoman-only: %s" % [deck.size(), from_russians, from_ottomans, ", ".join(deck.map(func(t: Variant) -> String: return str(t)))])
	_expect("Home City name", HomeCity.civ_data(civ).get("city_name") == "The Golden Compass", str(HomeCity.civ_data(civ).get("city_name")))
	_expect("faction flag badge", Factions.badge(civ) != null, "")
	print("FACTION TEST enemy %s (%s)" % [Techs.civ_of(2), MatchSetup.civ_label(MatchSetup.slot_of(2).get("civ", ""))])
	var picks := {}
	for index in 40:
		var civ_pick := str(Factions.resolve({"Civ": civ}, "Settler").get("Civ", ""))
		picks[civ_pick] = int(picks.get(civ_pick, 0)) + 1
	_expect("random Settler look picks both nations", picks.size() == 2, str(picks))
	var start_looks := {}
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == me:
			var key := "%s=%s" % [unit.unit_name, str(unit.selectors.get("Civ", ""))]
			start_looks[key] = int(start_looks.get(key, 0)) + 1
	print("FACTION TEST starting units: %s" % str(start_looks))


func _grid_names() -> Array[String]:
	var names: Array[String] = []
	for name: String in SHARED_BUILDINGS:
		if AssetCache.unit(name).is_empty():
			continue
		for copy in COPIES:
			names.append(name)
	for name: String in OWN_BUILDINGS:
		if not AssetCache.unit(name).is_empty():
			names.append(name)
	return names


func _place_grid() -> void:
	var me: int = GameConfig.LOCAL_PLAYER
	var names := _grid_names()
	var rows := ceili(float(names.size()) / GRID_COLUMNS)
	_center = test.call("_dry_grid_center", names.size())
	_clear_area(_center, (GRID_COLUMNS * 0.5 + 1.0) * GRID_STEP, (rows + 2.0) * GRID_STEP)
	for index in names.size():
		var at := _center + Vector3((index % GRID_COLUMNS - (GRID_COLUMNS - 1) * 0.5) * GRID_STEP, 0.0, -float(index / GRID_COLUMNS) * GRID_STEP)
		var building: Building = main.place_building(names[index], at, me, true, PI)
		if building:
			_buildings.append(building)
	var line := _center + Vector3(0.0, 0.0, GRID_STEP * 1.2)
	for index in UNIT_ROW.size():
		var name: String = UNIT_ROW[index]
		if AssetCache.unit(name).is_empty():
			continue
		var at := line + Vector3((index - (UNIT_ROW.size() - 1) * 0.5) * 2.4, 0.0, 0.0)
		var unit: Unit = main.spawn(name, at, main.call("_civ", me), me)
		unit.rotation.y = 0.0
		var ai := AIController.new()
		unit.set_controller(ai)
		ai.command(Command.hold(Vector3(0, 0, 1)))
		_units.append(unit)


func _clear_area(center: Vector3, half_width: float, depth: float) -> void:
	for group: String in ["resources", "props"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is Node3D:
				var spot := (node as Node3D).global_position
				if absf(spot.x - center.x) < half_width and spot.z < center.z + GRID_STEP * 2.5 and spot.z > center.z - depth:
					node.queue_free()


func _grid_report() -> void:
	var looks := {}
	var lines: Array[String] = []
	for building: Building in _buildings:
		if not is_instance_valid(building):
			continue
		var civ := str(building.visual.selectors.get("Civ", ""))
		lines.append("%s=%s(%s)" % [building.unit_name, civ, building.visual.model_file.get_file().get_basename()])
		if SHARED_BUILDINGS.has(building.unit_name):
			looks[civ] = int(looks.get(civ, 0)) + 1
	print("FACTION TEST buildings: %s" % ", ".join(lines))
	_expect("shared buildings use both nations' looks", looks.has("russians") and looks.has("ottomans"), str(looks))
	for building: Building in _buildings:
		if is_instance_valid(building) and OWN_BUILDINGS.has(building.unit_name):
			var owner := Factions.owners(Techs.civ_of(GameConfig.LOCAL_PLAYER), building.unit_name)
			_expect("%s keeps its own nation's look" % building.unit_name, owner.size() == 1 and str(building.visual.selectors.get("Civ", "")) == owner[0], str(building.visual.selectors.get("Civ", "")))
	var unit_looks: Array[String] = []
	var settler_civs := {}
	for unit: Unit in _units:
		if is_instance_valid(unit):
			var civ := str(unit.selectors.get("Civ", ""))
			unit_looks.append("%s=%s" % [unit.unit_name, civ])
			if unit.unit_name == "Settler":
				settler_civs[civ] = true
	print("FACTION TEST units: %s" % ", ".join(unit_looks))
	_expect("Settlers come in both nations' looks", settler_civs.size() == 2, str(settler_civs.keys()))


func _fort_check() -> void:
	var forts: Array[Building] = []
	_center = test.call("_dry_grid_center", 6)
	_clear_area(_center, GRID_STEP * 3.5, GRID_STEP * 3.0)
	var hybrid := Techs.civ_of(GameConfig.LOCAL_PLAYER)
	var wanted := ["russians", "ottomans"]
	var spots: Array = []
	for nudge in 64:
		var at := _center + Vector3(-GRID_STEP * 1.8 + nudge * 0.25, 0.0, 0.0)
		at.y = WorldMap.height(at.x, at.z)
		var look := Factions.visual_civ(hybrid, "FortFrontier", hash(Vector2i(roundi(at.x * 4.0), roundi(at.z * 4.0))))
		if wanted.has(look):
			wanted.erase(look)
			spots.append([at + Vector3(GRID_STEP * 1.8 * spots.size(), 0.0, 0.0), GameConfig.LOCAL_PLAYER])
		if wanted.is_empty():
			break
	spots.append([_center + Vector3(GRID_STEP * 1.8 * 2.0, 0.0, 0.0), 2])
	for spot: Array in spots:
		var fort: Building = main.place_building("FortFrontier", spot[0], int(spot[1]), false, PI)
		if fort:
			forts.append(fort)
	for step in 6:
		var lines: Array[String] = []
		for fort: Building in forts:
			lines.append("p%d %s %.0f%% %s/%s (%d meshes)" % [fort.player, str(fort.visual.selectors.get("Civ", "")), fort.percent(), fort.visual.model_stage, fort.visual.model_file.get_file(),
				fort.visual.find_children("*", "MeshInstance3D", true, false).size()])
		print("FACTION TEST fort step %d: %s" % [step, "; ".join(lines)])
		if step == 3:
			await _fort_shot("fort_building")
		for fort: Building in forts:
			fort.add_build(fort.build_points * 0.25)
		await _wait(0.3)
	await _fort_shot("fort_built")
	for fort: Building in forts:
		var stage := fort.visual.model_stage.to_lower()
		_expect("player %d %s-look Fort drops its construction stage when complete" % [fort.player, str(fort.visual.selectors.get("Civ", ""))], fort.is_complete() and not stage.contains("con"),
			"%s (%s)" % [stage, fort.visual.model_file.get_file()])


func _cheat_check() -> void:
	var sky: SkyCycle = main.sky
	for phrase: String in Cheats.SKIES:
		main.chat(phrase)
		await _wait(0.8)
		var wanted := float(Cheats.SKIES[phrase][0])
		_expect("'%s' sets the sky" % phrase, absf(sky.hour - wanted) < 0.1 and sky.weather == SkyCycle.Weather.CLEAR, "%s, %s" % [sky.clock_text(), sky.weather_name()])
		await _shot("cheat_%s" % phrase.replace(" ", "_"))
	var before := sky.hour
	await _wait(2.0)
	_expect("time keeps running after a sky cheat", not bool(Settings.get_value("day_night")) or sky.hour > before, "%.3f -> %.3f" % [before, sky.hour])
	main.chat(Cheats.SUDDEN_DEATH)
	_expect("sudden death switches on", Cheats.sudden_death, "")
	var me: int = GameConfig.LOCAL_PLAYER
	var bot := 2
	var spot: Vector3 = test.call("_dry_grid_center", 4)
	var bot_gun := _test_unit("Musketeer", bot, spot + Vector3(0.0, 0.0, 12.0))
	var my_gun := _test_unit("Musketeer", me, spot + Vector3(4.0, 0.0, 12.0))
	var bot_kills := _kill_share(me, bot_gun, spot, 40)
	_expect("bot hits on the player's units kill about half", bot_kills >= 10 and bot_kills <= 30, "%d of 40" % bot_kills)
	var hero_kills := _kill_share(bot, main.hero, spot + Vector3(0.0, 0.0, -10.0), 40)
	_expect("hero hits kill about half", hero_kills >= 10 and hero_kills <= 30, "%d of 40" % hero_kills)
	var plain := _kill_share(bot, my_gun, spot + Vector3(0.0, 0.0, -20.0), 20)
	_expect("the player's other units hit normally", plain == 0, "%d of 20" % plain)
	var razed := 0
	for index in 10:
		var house: Building = main.place_building("House", spot + Vector3(-20.0 + index * 4.5, 0.0, -45.0), bot, true, 0.0)
		if house == null:
			continue
		house.take_damage(1.0, "Siege", main.hero)
		razed += 1 if house.hp <= 0.0 else 0
	_expect("hero hits destroy about half the buildings", razed >= 2 and razed <= 8, "%d of 10" % razed)
	main.chat(Cheats.SUDDEN_DEATH)
	var after := _kill_share(bot, main.hero, spot + Vector3(0.0, 0.0, -60.0), 20)
	_expect("sudden death switches off again", not Cheats.sudden_death and after == 0, "%d of 20 after switching off" % after)


func _test_unit(name: String, owner: int, at: Vector3) -> Unit:
	var unit: Unit = main.spawn(name, at, main.call("_civ", owner), owner)
	unit.set_controller(AIController.new())
	return unit


func _kill_share(victims_of: int, source: Node, at: Vector3, count: int) -> int:
	var kills := 0
	for index in count:
		var victim := _test_unit("Settler", victims_of, at + Vector3(-20.0 + (index % 20) * 2.0, 0.0, (index / 20) * 2.5))
		victim.take_damage(1.0, "Ranged", source)
		kills += 1 if victim.hp <= 0.0 else 0
	return kills


func _fort_shot(label: String) -> void:
	var middle := _center + Vector3(GRID_STEP * 0.9, 0.0, 0.0)
	middle.y = WorldMap.height(middle.x, middle.z)
	if main.sky:
		main.sky.set_hour(12.0)
		main.sky.set_weather(SkyCycle.Weather.CLEAR)
	await _camera_shot(label, middle + Vector3(0.0, 34.0, 58.0), middle, 55.0)


func _bot_report() -> void:
	var bot := 2
	var buildings := {}
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == bot and not building.dying:
			var key := "%s(%s)" % [building.unit_name, str(building.visual.selectors.get("Civ", "")) if building.visual else "?"]
			buildings[key] = int(buildings.get(key, 0)) + 1
	var units := {}
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == bot and unit.life != Unit.Life.DEAD:
			var key := "%s(%s)" % [unit.unit_name, str(unit.selectors.get("Civ", ""))]
			units[key] = int(units.get(key, 0)) + 1
	print("FACTION TEST bot %s (%s): age %d, pop %d, buildings %s, units %s, cards sent %s" % [MatchSetup.civ_label(Techs.civ_of(bot)), str(MatchSetup.slot_of(bot).get("name", "")),
		Economy.age(bot), Economy.population(bot), str(buildings), str(units), str(HomeCity.state(bot).get("sent", []))])


func _color_rows() -> void:
	var me: int = GameConfig.LOCAL_PLAYER
	if main.sky:
		main.sky.set_hour(12.0)
		main.sky.set_weather(SkyCycle.Weather.CLEAR)
	var indices: Array = [REFERENCE_COLOR] + NEW_COLORS
	_center = test.call("_dry_grid_center", 10)
	_clear_area(_center + Vector3(0.0, 0.0, GRID_STEP), COLOR_CLUSTER_STEP * (indices.size() * 0.5 + 1.0), GRID_STEP * 3.0)
	_clusters.clear()
	for row in indices.size():
		var color_index: int = indices[row]
		GameConfig.player_colors[me] = MatchSetup.COLORS[color_index]
		var spot := _center + Vector3((row - (indices.size() - 1) * 0.5) * COLOR_CLUSTER_STEP, 0.0, 0.0)
		spot.y = WorldMap.height(spot.x, spot.z)
		for index in COLOR_UNITS.size():
			var name: String = COLOR_UNITS[index]
			if AssetCache.unit(name).is_empty():
				continue
			var at := spot + Vector3((index % 3 - 1) * 2.6, 0.0, 2.0 + (index / 3) * 2.8)
			var unit: Unit = main.spawn(name, at, main.call("_civ", me), me)
			unit.rotation.y = 0.0
			var ai := AIController.new()
			unit.set_controller(ai)
			ai.command(Command.hold(Vector3(0, 0, 1)))
		if not AssetCache.unit(COLOR_HOUSE).is_empty():
			main.place_building(COLOR_HOUSE, spot + Vector3(0.0, 0.0, -6.0), me, true, 0.0)
		_clusters.append([MatchSetup.COLOR_NAMES[color_index], spot])
		print("FACTION TEST colour row %d: %s %s" % [row, MatchSetup.COLOR_NAMES[color_index], MatchSetup.COLORS[color_index].to_html(false)])
	GameConfig.player_colors[me] = MatchSetup.COLORS[REFERENCE_COLOR]


func _color_shots() -> void:
	for cluster: Array in _clusters:
		var spot: Vector3 = cluster[1]
		await _camera_shot("colors_%s" % str(cluster[0]).to_lower().replace(" ", "_"), spot + Vector3(0.0, 7.5, 15.0), spot + Vector3(0.0, 1.2, -1.0), 50.0)
	if not _clusters.is_empty():
		var middle: Vector3 = (_clusters[0][1] + _clusters[_clusters.size() - 1][1]) * 0.5
		await _camera_shot("colors_lineup", middle + Vector3(0.0, 30.0, 62.0), middle, 50.0)


func _expect(label: String, passed: bool, detail: String) -> void:
	if passed:
		_passed += 1
	else:
		_failed += 1
	print("FACTION TEST %s %s: %s" % ["PASS" if passed else "FAIL", label, detail])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("FACTION TEST shot %s" % label)


func _camera_shot(label: String, from: Vector3, target: Vector3, fov: float) -> void:
	var view := Camera3D.new()
	view.fov = fov
	view.far = 1000.0
	view.cull_mask = main.rig.camera.cull_mask
	get_tree().current_scene.add_child(view)
	view.look_at_from_position(from, target)
	view.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("FACTION TEST shot %s" % label)
	main.rig.camera.current = true
	view.queue_free()
