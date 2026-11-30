class_name PlayerSession
extends Node

signal notice(text: String)
signal build_menu_requested
signal home_city_requested

var hero: Unit = null
var direct: DirectController = null
var hero_ai: AIController = null
var rig: CameraRig = null
var rts: RtsControls = null
var squad: SquadOrders = null
var placer: BuildPlacer = null
var world: Node = null
var forced_rts := false
var vessel: Unit = null
var _mode_before_perch := CameraRig.Mode.THIRD_PERSON
var helm: ShipHelm = null
const BOARD_REACH := 10.0
const PERCH_REACH := 3.5
const POWER_ACTIONS := ["power_1", "power_2", "power_3", "power_4", "power_5", "power_6"]
const TOWER_CAMERA_DISTANCE := 9.0
const ASHORE_REACH := 18.0
const SHIP_CAMERA_DISTANCE := 16.0


func setup(hero_unit: Unit, camera_rig: CameraRig, rts_controls: RtsControls) -> void:
	hero = hero_unit
	rig = camera_rig
	rts = rts_controls
	direct = DirectController.new()
	hero_ai = Net.make_ai()
	hero.is_hero = true
	hero.set_controller(direct)
	rig.follow(hero, direct)
	rts.rig = rig
	rts.active = false
	hero.knocked_out.connect(_on_hero_knocked_out)
	hero.revived.connect(_on_hero_revived)
	rts.power_aimed.connect(func(caster: Unit, power_name: String, target: Unit, point: Vector3) -> void:
		if is_instance_valid(caster):
			cast_power(caster, power_name, target, point))
	rts.gather_point_set.connect(func(building: Building, point: Vector3) -> void:
		notice.emit(("%s: gather point cleared" if point == Vector3.INF else "%s: gather point set") % building.display_name))
	rig.mode_changed.connect(func(mode: CameraRig.Mode) -> void:
		if is_instance_valid(hero) and hero.visual:
			hero.visual.set_ring_hidden(mode != CameraRig.Mode.RTS))
	if hero.visual:
		hero.visual.set_ring_hidden(rig.mode != CameraRig.Mode.RTS)
	squad = SquadOrders.new()
	squad.name = "SquadOrders"
	add_child(squad)
	squad.setup(self)
	squad.notice.connect(func(text: String) -> void: notice.emit(text))
	placer = BuildPlacer.new()
	placer.name = "BuildPlacer"
	placer.session = self
	placer.world = world
	add_child(placer)
	placer.notice.connect(func(text: String) -> void: notice.emit(text))
	rts.placer = placer
	_update_mouse()


func in_rts() -> bool:
	return rig.mode == CameraRig.Mode.RTS


func toggle_rts() -> void:
	if vessel:
		notice.emit("Go ashore first (G).")
		return
	if in_rts():
		if not hero.is_alive():
			notice.emit("The hero is down. Wait for him to recover.")
			return
		forced_rts = false
		hero_ai.queue.clear()
		hero.set_controller(direct)
		squad.close_menu(false)
		placer.cancel()
		rts.active = false
		rig.leave_rts()
		Net.send_hero_mode(false)
	else:
		squad.close_menu(false)
		placer.cancel()
		hero_ai.queue.clear()
		hero.set_controller(hero_ai)
		rig.enter_rts()
		rts.active = true
		Net.send_hero_mode(true)
	_update_mouse()


func _on_hero_knocked_out(_unit: Unit) -> void:
	hero.visual.sounds.voice("KnockOut")
	forced_rts = true
	if not in_rts():
		toggle_rts()
	notice.emit("%s is knocked out. A friendly unit can revive him, or he gets up in %d s." % [hero.display_name(), GameConfig.KNOCKOUT_SECONDS])


func _on_hero_revived(_unit: Unit) -> void:
	hero.visual.sounds.voice("KnockOutRevived")
	notice.emit("%s is back on his feet. Press Tab to take control." % hero.display_name())


func _unhandled_input(event: InputEvent) -> void:
	if GameConfig.controls_locked:
		return
	if GameConfig.ignore_player_input:
		return
	if event.is_action_pressed("toggle_rts"):
		toggle_rts()
		get_viewport().set_input_as_handled()
		return
	for index in POWER_ACTIONS.size():
		if event.is_action_pressed(POWER_ACTIONS[index]) and not in_rts() and vessel == null:
			use_power(index)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("climb") and not in_rts() and vessel == null:
		if hero.perch:
			climb_down()
		elif nearest_perch():
			climb_up(nearest_perch())
		else:
			notice.emit("No wall post or watchtower of yours close enough (%s)." % GameConfig.key_name("climb"))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("board") and not in_rts():
		if vessel:
			go_ashore()
		elif hero.perch:
			climb_down()
		elif nearest_ship():
			board(nearest_ship())
		elif nearest_perch():
			climb_up(nearest_perch())
		else:
			notice.emit("No ship, wall post or watchtower of yours close enough (G).")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("build_menu") and vessel == null and (in_rts() or hero.is_alive()):
		placer.cancel()
		build_menu_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("home_city"):
		home_city_requested.emit()
		get_viewport().set_input_as_handled()
	elif placer.active() and not in_rts() and event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			direct.hold_fire_until_release = true
			placer.confirm(rts.builders(), button.shift_pressed)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			placer.cancel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("weapon_ranged"):
		direct.select_weapon(true)
	elif event.is_action_pressed("weapon_melee"):
		direct.select_weapon(false)
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not in_rts() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func nearest_ship() -> Unit:
	var best: Unit = null
	var best_distance := BOARD_REACH
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.naval and unit.player == hero.player and unit.is_alive():
			var distance := unit.global_position.distance_to(hero.global_position)
			if distance < best_distance:
				best_distance = distance
				best = unit
	return best


func use_power(index: int) -> void:
	var abilities := Powers.unit_abilities(hero)
	if index >= abilities.size() or Powers.current == null:
		return
	var ability: Dictionary = abilities[index]
	var target: Unit = squad._crosshair_enemy() if squad else null
	if str(ability["kind"]) == Powers.CONVERT_ACTION:
		var looked := rig.crosshair_unit
		target = looked if is_instance_valid(looked) and looked.is_targetable() else null
	var point := rig._crosshair_point()
	cast_power(hero, str(ability["name"]), target, point)


func cast_power(caster: Unit, power_name: String, target: Unit, point: Vector3) -> void:
	var label := str(Techs.powers.get(power_name, {}).get("display_name", power_name))
	if Net.is_client():
		Net.request_power(caster, power_name, target, point)
		return
	var problem := Powers.current.cast_unit(caster, power_name, target, point)
	notice.emit(("Can't use %s: %s" % [label, problem]) if problem != "" else label)


func nearest_perch() -> Building:
	var best: Building = null
	var best_gap := PERCH_REACH
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or GameConfig.is_enemy(hero.player, building.player) or building.perch_kind() == "":
			continue
		var gap := Vector2(building.global_position.x - hero.global_position.x, building.global_position.z - hero.global_position.z).length() - building.radius
		if gap < best_gap:
			best_gap = gap
			best = building
	return best


func climb_up(building: Building) -> void:
	if not hero.enter_perch(building):
		return
	_mode_before_perch = rig.mode
	if hero.manning:
		if rig.mode != CameraRig.Mode.THIRD_PERSON:
			rig.set_mode(CameraRig.Mode.THIRD_PERSON)
		rig.distance = building.radius * 2.0 + TOWER_CAMERA_DISTANCE
		notice.emit("You man the %s: aim and left-click to fire its guns (reloads every %.1f s). %s to leave." % [building.display_name, building.ranged_rate, GameConfig.key_name("climb")])
	else:
		notice.emit("On top of the %s: aim and fire down at the enemy. %s to climb down." % [building.display_name, GameConfig.key_name("climb")])


func climb_down() -> void:
	hero.leave_perch(-direct.aim_basis().z)
	rig.distance = GameConfig.THIRD_PERSON_DISTANCE
	if rig.mode != _mode_before_perch and not in_rts():
		rig.set_mode(_mode_before_perch)


func board(ship: Unit) -> void:
	if ship == null or not hero.is_alive():
		notice.emit("No ship of yours close enough to board (G).")
		return
	vessel = ship
	helm = ShipHelm.new()
	helm.aim_yaw = direct.aim_yaw
	helm.aim_pitch = direct.aim_pitch
	vessel.set_controller(helm)
	hero.set_controller(null)
	hero.visible = false
	hero.collision_layer = 0
	hero.set_physics_process(false)
	if rig.mode == CameraRig.Mode.FIRST_PERSON:
		rig.set_mode(CameraRig.Mode.THIRD_PERSON)
	rig.follow(vessel, helm)
	rig.distance = SHIP_CAMERA_DISTANCE
	vessel.died.connect(_on_vessel_lost, CONNECT_ONE_SHOT)
	notice.emit("Aboard the %s: W/S sails, A/D turns, left mouse fires the guns facing your view, R broadside, G to go ashore." % vessel.display_name())


func go_ashore(forced := false) -> void:
	if vessel == null:
		return
	var landing: Variant = _landing_point()
	if landing == null and not forced:
		notice.emit("No shore close enough. Sail nearer to land.")
		return
	var ship := vessel
	if is_instance_valid(ship):
		var ai := AIController.new()
		ship.set_controller(ai)
		ai.command(Command.hold())
		if ship.died.is_connected(_on_vessel_lost):
			ship.died.disconnect(_on_vessel_lost)
	vessel = null
	helm = null
	var at: Vector3 = landing if landing != null else ship.global_position
	hero.global_position = Vector3(at.x, WorldMap.height(at.x, at.z) + 0.3, at.z)
	hero.visible = true
	hero.collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
	hero.set_physics_process(true)
	hero.set_controller(direct)
	rig.follow(hero, direct)
	rig.distance = GameConfig.THIRD_PERSON_DISTANCE


func _landing_point() -> Variant:
	var origin := vessel.global_position
	for radius: float in [4.0, 7.0, 10.0, 13.0, ASHORE_REACH]:
		for step in 16:
			var angle := TAU * step / 16.0
			var point := origin + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if not WorldMap.is_water(point.x, point.z) and Placement.slope(point, 1.0) < 1.2:
				return point
	return null


func _on_vessel_lost(_ship: Unit) -> void:
	notice.emit("Your ship went down!")
	go_ashore(true)


func cycle_building() -> void:
	var options: Array = GameConfig.BUILDABLE
	var index := options.find(placer.building_name) if placer.active() else -1
	if index + 1 >= options.size():
		placer.cancel()
	else:
		placer.begin(options[index + 1])


func direct_build_point() -> Vector3:
	var origin := hero.global_position
	var target := direct.aim_point
	target.y = 0.0
	var flat := target - Vector3(origin.x, 0.0, origin.z)
	if flat.length() > GameConfig.BUILD_RANGE:
		target = Vector3(origin.x, 0.0, origin.z) + flat.normalized() * GameConfig.BUILD_RANGE
	target.y = WorldMap.height(target.x, target.z)
	return target


func _process(_delta: float) -> void:
	if hero == null:
		return
	if hero.visual and hero.visual.ring_hidden == in_rts():
		hero.visual.set_ring_hidden(not in_rts())
	direct.attack_locked = placer.active() and not in_rts()
	if placer.active() and not in_rts():
		placer.update(direct_build_point(), direct.aim_yaw + PI)


func _update_mouse() -> void:
	if GameConfig.ignore_player_input:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED if in_rts() else Input.MOUSE_MODE_CAPTURED
