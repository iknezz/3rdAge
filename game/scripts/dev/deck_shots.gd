class_name DeckShots
extends Node

const NATIONS := ["British", "XPSioux", "Japanese", "Indians", "XPAztec"]
const TEST_XP := 150000.0
const ONLY_ARGUMENT := "--deck-only="
const CITY_NATIONS := ["British", "XPSioux", "XPIroquois", "XPAztec", "Japanese", "Indians"]


func _city(nation: String) -> void:
	var civ := nation.to_lower()
	HomeCity.career["nation"] = nation
	HomeCity.career["cities"].erase(civ)
	HomeCity.city(civ)["xp"] = TEST_XP
	var view := HomeCityView.new()
	menu.add_child(view)
	await _wait(1.5)
	_shot("city_%s_1_view" % civ)
	var buildings: Array = view.get("_buildings")
	var city: ObjectVisual = view.get("_city")
	var names: Array[String] = []
	for building: Dictionary in buildings:
		names.append("%s at %s" % [str(building["entry"].get("name", "")), str((building["node"] as Node3D).global_position.snapped(Vector3.ONE * 0.1))])
	var camera: Camera3D = view.get("_camera")
	print("DECK city %s: %d walkers on %d path nodes" % [civ, (view.get("_walkers") as Array).size(), (view.get("_waypoints") as Array).size()])
	var walkers: Array = view.get("_walkers")
	var animated := 0
	for walker: Dictionary in walkers:
		var walker_node := walker["node"] as UnitVisual
		if is_instance_valid(walker_node) and walker_node.tree != null and walker_node.locomotion_blend() > 0.0:
			animated += 1
	print("DECK city %s: %d of %d walkers animated" % [civ, animated, walkers.size()])
	await _wait(4.0)
	var routed := 0
	var worst := 0.0
	var map := (view.get("_world") as Node3D).get_world_3d().navigation_map
	for walker: Dictionary in walkers:
		var walker_node := walker["node"] as UnitVisual
		if not is_instance_valid(walker_node):
			continue
		if (walker["path"] as PackedVector3Array).size() > 0:
			routed += 1
		if bool(view.get("_navigable")):
			var closest := NavigationServer3D.map_get_closest_point(map, walker_node.global_position)
			var off := absf(closest.y - walker_node.global_position.y)
			worst = maxf(worst, off)
			if off > 0.5:
				print("DECK city %s: off-surface walker at %s, closest %s, path %d, step %d, wait %.1f" % [civ, str(walker_node.global_position.snapped(Vector3.ONE * 0.01)), str(closest.snapped(Vector3.ONE * 0.01)),
					(walker["path"] as PackedVector3Array).size(), int(walker["index"]), float(walker["wait"])])
	var region := (view.get("_world") as Node3D).get_node_or_null("Paths") as NavigationRegion3D
	if region and region.navigation_mesh:
		var corners := region.navigation_mesh.get_vertices()
		var box := AABB(corners[0], Vector3.ZERO) if corners.size() > 0 else AABB()
		for corner in corners:
			box = box.expand(corner)
		print("DECK city %s: walkable mesh %d vertices %d polygons, bounds %s, first waypoints %s" % [civ, corners.size(), region.navigation_mesh.get_polygon_count(), str(box),
			str((view.get("_waypoints") as Array).slice(0, 4))])
	print("DECK city %s: walkable area %s, %d of %d walkers routed, highest above the walkable surface %.2f m" % [civ, str(view.get("_navigable")), routed, walkers.size(), worst])
	if not walkers.is_empty():
		var first := walkers[0]["node"] as UnitVisual
		var close := Camera3D.new()
		view.add_child(close)
		close.look_at_from_position(first.global_position + Vector3(2.2, 1.6, 2.2), first.global_position + Vector3.UP * 0.8)
		close.current = true
		await _wait(0.2)
		_shot("city_%s_0_walker" % civ)
		close.queue_free()
		camera.current = true
	print("DECK city %s: city model %s, buildings %s, camera %s looking %s fov %.0f" % [civ, city != null and city.model != null, ", ".join(names),
		str(camera.global_position.snapped(Vector3.ONE * 0.1)), str((-camera.global_basis.z).snapped(Vector3.ONE * 0.01)), camera.fov])
	if not buildings.is_empty():
		var target: Node3D = buildings[0]["node"]
		var screen := camera.unproject_position(target.global_position)
		var picked: Dictionary = view.call("_picked", screen)
		print("DECK city %s: pick at %s -> %s" % [civ, str(screen), str(picked.get("entry", {}).get("name", "-"))])
	view.call("toggle_roam")
	await _wait(1.0)
	var explorer: UnitVisual = view.get("_explorer")
	if explorer:
		var aligned := 0
		var waypoints: Array = view.get("_waypoints")
		for point: Vector3 in waypoints:
			var ground: Variant = view.call("_ground_at", point + Vector3.UP, 3.0)
			if ground != null and absf(float(ground) - point.y) < 0.3:
				aligned += 1
		var before := explorer.global_position
		_press(KEY_W, true)
		await _wait(2.0)
		_press(KEY_W, false)
		await _wait(0.2)
		print("DECK city %s: walking as %s moved %.1f m (from %s to %s), animated %s, ground matches %d of %d path nodes" % [civ, str(view.call("explorer_unit")), explorer.global_position.distance_to(before),
			str(before.snapped(Vector3.ONE * 0.1)), str(explorer.global_position.snapped(Vector3.ONE * 0.1)), explorer.tree != null, aligned, waypoints.size()])
		var eye := explorer.global_position + Vector3.UP * HomeCityView.ROAM_EYE
		var camera_now: Camera3D = view.get("_camera")
		var behind: Dictionary = view.call("_ray", eye, eye + (camera_now.global_position - eye).normalized() * HomeCityView.ROAM_DISTANCE)
		print("DECK city %s: camera %.2f m from the explorer, view ray hits %s at %s" % [civ, camera_now.global_position.distance_to(eye), str((behind.get("collider") as Node).get_meta("source", "")) if behind.get("collider") is Node else "-", str(behind.get("position", "-"))])
		_shot("city_%s_4_walk" % civ)
		view.call("toggle_roam")
		print("DECK city %s: walk mode off: %s" % [civ, not bool(view.call("is_roaming"))])
	else:
		print("DECK city %s: walk mode did not start" % civ)
	for prop: Dictionary in HomeCity.props_of(civ):
		if str(prop.get("unit", "")) != "" and HomeCity.prop_problem(civ, prop) == "" and not HomeCity.props_owned(civ).has(str(prop["name"])):
			HomeCity.add_prop(civ, prop)
			view.call("_apply_props")
			print("DECK city %s: added %s (%s) -> props shown %d, left %d" % [civ, str(prop["name"]), str(prop.get("title", "")), (view.get("_props") as Array).size(), HomeCity.customizations_left(civ)])
			break
	view.call("_show_customize")
	await _wait(0.5)
	_shot("city_%s_2_customize" % civ)
	var upgrades := HomeCity.explorer_upgrades()
	var learned := ""
	for tech: String in upgrades:
		if HomeCity.learn_explorer(civ, tech):
			learned = tech
			break
	view.call("_show_explorer")
	await _wait(0.4)
	_shot("city_%s_3_explorer" % civ)
	print("DECK city %s: %d explorer upgrades, learned %s (%s), points left %d" % [civ, upgrades.size(), learned, Techs.rollover(learned), HomeCity.new_cards(civ)])
	view.queue_free()
	await _wait(0.3)

var out_dir := ""
var menu: Control = null


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _wait(1.5)
	var saved: Dictionary = HomeCity.career.duplicate(true)
	var only: Array[String] = []
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ONLY_ARGUMENT):
			only.assign(argument.substr(ONLY_ARGUMENT.length()).split(",", false))
	for nation: String in CITY_NATIONS:
		if only.is_empty() or only.has(nation):
			await _city(nation)
	for nation: String in NATIONS:
		if only.is_empty():
			await _nation(nation)
	if only.has("facing"):
		await _facing("British")
	if only.is_empty() or only.has("unlock"):
		await _unlock_all("XPAztec")
		await _unlock_all("British")
		await _unlock_all("Chinese")
	HomeCity.career = saved
	HomeCity.save_career()
	_check_shipping()
	print("DECK done")
	get_tree().quit()


func _facing(nation: String) -> void:
	var civ := nation.to_lower()
	HomeCity.career["nation"] = nation
	var view := HomeCityView.new()
	menu.add_child(view)
	await _wait(1.5)
	for building: Dictionary in view.get("_buildings"):
		var entry: Dictionary = building["entry"]
		var cam: Dictionary = entry.get("camera", {})
		if cam.is_empty():
			continue
		view.call("_fly_to", cam, Callable())
		await _wait(1.2)
		var node := building["node"] as Node3D
		var raw: Variant = null
		for skeleton: Skeleton3D in (view.get("_city") as ObjectVisual).model.find_children("*", "Skeleton3D", true, false):
			var bone := UnitVisual.find_bone(skeleton, str(entry.get("bone", "")))
			if bone >= 0:
				raw = skeleton.global_transform * skeleton.get_bone_global_pose(bone)
				break
		var raw_basis: Basis = (raw as Transform3D).basis if raw is Transform3D else Basis.IDENTITY
		print("DECK facing %s %s: bone %s at %s, facing %s, bone determinant %.2f scale %s" % [civ, str(entry.get("name", "")), str(entry.get("bone", "")), str(node.global_position.snapped(Vector3.ONE * 0.1)),
			str((-node.global_basis.z).snapped(Vector3.ONE * 0.01)), raw_basis.determinant(), str(raw_basis.get_scale().snapped(Vector3.ONE * 0.01))])
		_shot("facing_%s_%s" % [civ, str(entry.get("name", "")).to_lower()])
	HomeCity.unlock_all(civ)
	for prop_name: String in ["British_NWTCProp05", "British_NWTCProp06", "British_NWTCProp02", "British_CathProp02", "British_CathProp01", "British_AcadProp04", "British_DockProp04", "British_PlantProp05"]:
		for prop: Dictionary in HomeCity.props_of(civ):
			if str(prop.get("name", "")) == prop_name:
				HomeCity.set_prop_active(civ, prop, true)
	view.call("_apply_props")
	var props: Array = view.get("_props")
	var names: Array[String] = []
	for node: Variant in props:
		if node is ObjectVisual:
			names.append(str((node as ObjectVisual).manifest.get("unit", "")))
	print("DECK facing %s props: active %s, shown %s" % [civ, str(HomeCity.props_active(civ)), str(names)])
	for building: Dictionary in view.get("_buildings"):
		var entry: Dictionary = building["entry"]
		if str(entry.get("name", "")) in ["Market", "Cathedral", "ManufacturingPlant"]:
			view.call("_fly_to", entry.get("camera", {}), Callable())
			await _wait(1.2)
			_shot("props_%s_%s" % [civ, str(entry.get("name", "")).to_lower()])
	view.queue_free()
	await _wait(0.3)


func _unlock_all(nation: String) -> void:
	var civ := nation.to_lower()
	HomeCity.career["nation"] = nation
	HomeCity.career["cities"].erase(civ)
	var empire := EditEmpire.new()
	menu.add_child(empire)
	await _wait(0.6)
	var before := "level %d, %d cards, %d explorer upgrades, %d customizations" % [HomeCity.level_of(civ), HomeCity.owned(civ).size(), HomeCity.explorer_owned(civ).size(), HomeCity.props_owned(civ).size()]
	_shot("unlock_%s_0_plain" % civ)
	empire.call("_ask_unlock_all")
	await _wait(0.3)
	_shot("unlock_%s_1_ask" % civ)
	var added := HomeCity.unlock_all(civ)
	empire.call("_close_dialog")
	empire.call("_refresh_all")
	await _wait(0.4)
	_shot("unlock_%s_2_done" % civ)
	print("DECK unlock %s: before %s; added %s; now level %d of %d, %d of %d cards, %d explorer upgrades, %d of %d customizations" % [civ, before, str(added), HomeCity.level_of(civ), HomeCity.max_level(),
		HomeCity.owned(civ).size(), HomeCity.cards_of(civ).size(), HomeCity.explorer_owned(civ).size(), HomeCity.props_owned(civ).size(), HomeCity.props_of(civ).size()])
	empire.queue_free()
	await _wait(0.3)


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


func _press(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)


func _shot(label: String) -> void:
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("DECK shot %s" % label)
