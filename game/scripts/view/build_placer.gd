class_name BuildPlacer
extends Node

signal notice(text: String)
signal placed(building: Building)

const NEARBY_BUILDERS := 3
const CampLights := preload("res://scripts/sim/camp_lights.gd")
const WALL_POST := "WallConnector"
const WALL_LONG := "WallStraight5"
const WALL_SHORT := "WallStraight2"
const MAX_WALL_PIECES := 41

var session: PlayerSession = null
var world: Node = null
var building_name := ""
var point := Vector3.ZERO
var yaw := 0.0
var valid := false
var reason := ""
var wagon: Unit = null
var _ghost: ObjectVisual = null
var _camp_ghost: Node3D = null
var wall_mode := false
var wall_pieces: Array[Dictionary] = []
var _wall_start := Vector3.INF
var _wall_ghosts: Array[ObjectVisual] = []


func active() -> bool:
	return building_name != ""


func begin(unit_name: String, with_wagon: Unit = null) -> void:
	cancel()
	if CampLights.is_kind(unit_name):
		building_name = unit_name
		_camp_ghost = CampLights.make_visual(world, unit_name, false)
		return
	wagon = with_wagon
	var manifest := AssetCache.unit(unit_name)
	if manifest.is_empty():
		notice.emit("%s is not in the asset cache" % unit_name)
		return
	wall_mode = Placement.is_wall(unit_name) and not AssetCache.unit(WALL_POST).is_empty()
	building_name = WALL_POST if wall_mode else unit_name
	_wall_start = Vector3.INF
	wall_pieces.clear()
	unit_name = building_name
	_ghost = ObjectVisual.new()
	_ghost.size_scale = GameConfig.BUILDING_SCALE
	_ghost.name = "BuildGhost"
	world.add_child(_ghost)
	_ghost.build(unit_name, session.hero.player, 100.0)
	_ghost.make_ghost()
	if Building.makes_field(unit_name):
		_ghost.show_ground()


func cancel() -> void:
	building_name = ""
	wagon = null
	valid = false
	wall_mode = false
	_wall_start = Vector3.INF
	wall_pieces.clear()
	for ghost in _wall_ghosts:
		ghost.queue_free()
	_wall_ghosts.clear()
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if _camp_ghost:
		_camp_ghost.queue_free()
		_camp_ghost = null


func cost() -> Dictionary:
	if active() and CampLights.is_kind(building_name):
		return CampLights.cost(building_name)
	if not active() or (is_instance_valid(wagon) and wagon.is_wagon() and wagon.special_buildings().has(building_name)):
		return {}
	if wall_mode and _wall_start != Vector3.INF:
		var total := {}
		for piece: Dictionary in wall_pieces:
			if piece["valid"]:
				for kind: String in Economy.price(session.hero.player, piece["name"]):
					total[kind] = float(total.get(kind, 0.0)) + float(Economy.price(session.hero.player, piece["name"])[kind])
		return total
	return Economy.price(session.hero.player, building_name)


func update(at: Vector3, facing_yaw: float) -> void:
	if not active():
		return
	point = Vector3(snappedf(at.x, GameConfig.BUILD_SNAP), 0.0, snappedf(at.z, GameConfig.BUILD_SNAP))
	point.y = WorldMap.height(point.x, point.z)
	yaw = facing_yaw
	if CampLights.is_kind(building_name):
		_camp_ghost.global_position = point
		_camp_ghost.rotation.y = yaw
		reason = CampLights.problem(get_tree(), building_name, point, session.hero.player)
		valid = reason == ""
		return
	if building_name == TradeRoutes.POST and TradeRoutes.current:
		var socket := TradeRoutes.current.nearest_socket(at, TradeRoutes.SOCKET_SNAP)
		if not socket.is_empty():
			point = socket["at"]
			yaw = float(socket["yaw"])
	if wall_mode and _wall_start != Vector3.INF:
		_layout_wall(point)
		return
	_ghost.global_position = Vector3(point.x, Placement.settled_height(building_name, point, yaw), point.z)
	_ghost.rotation.y = yaw
	reason = _problem()
	valid = reason == ""
	_ghost.set_ghost_valid(valid)


func _layout_wall(end: Vector3) -> void:
	var player := session.hero.player
	var flat := Vector3(end.x - _wall_start.x, 0.0, end.z - _wall_start.z)
	var length := flat.length()
	var direction := flat.normalized() if length > 0.01 else Vector3.RIGHT
	var wall_yaw := atan2(-direction.z, direction.x)
	var post := Placement.footprint(WALL_POST) * 2.0
	var long := Placement.footprint(WALL_LONG) * 2.0
	var short := Placement.footprint(WALL_SHORT) * 2.0
	var layout: Array[Array] = [[WALL_POST, 0.0]]
	var cursor := post * 0.5
	while layout.size() < MAX_WALL_PIECES:
		var left := length - cursor
		var piece := WALL_LONG if left >= long + post * 0.5 else WALL_SHORT if left >= short + post * 0.5 else ""
		if piece == "":
			break
		var span := long if piece == WALL_LONG else short
		layout.append([piece, cursor + span * 0.5])
		cursor += span
		layout.append([WALL_POST, cursor + post * 0.5])
		cursor += post
	wall_pieces.clear()
	reason = ""
	for entry: Array in layout:
		var at: Vector3 = _wall_start + direction * float(entry[1])
		at.y = WorldMap.height(at.x, at.z)
		var problem := Placement.problem(world as Node3D, str(entry[0]), at, wall_yaw, player, false)
		wall_pieces.append({"name": entry[0], "at": at, "yaw": wall_yaw, "valid": problem == ""})
		if problem != "" and reason == "":
			reason = problem
	var price := cost()
	if not Economy.can_afford(player, price):
		reason = "need %s" % Economy.missing(player, price)
	valid = wall_pieces.any(func(piece: Dictionary) -> bool: return piece["valid"]) and Economy.can_afford(player, price)
	_show_wall_ghosts()


func _show_wall_ghosts() -> void:
	if _ghost:
		_ghost.visible = false
	while _wall_ghosts.size() > wall_pieces.size():
		_wall_ghosts.pop_back().queue_free()
	for index in wall_pieces.size():
		var piece := wall_pieces[index]
		if index >= _wall_ghosts.size() or str(_wall_ghosts[index].get_meta("piece", "")) != str(piece["name"]):
			var ghost := ObjectVisual.new()
			ghost.size_scale = GameConfig.BUILDING_SCALE
			world.add_child(ghost)
			ghost.build(str(piece["name"]), session.hero.player, 100.0)
			ghost.make_ghost()
			ghost.set_meta("piece", piece["name"])
			if index < _wall_ghosts.size():
				_wall_ghosts[index].queue_free()
				_wall_ghosts[index] = ghost
			else:
				_wall_ghosts.append(ghost)
		_wall_ghosts[index].global_position = piece["at"]
		_wall_ghosts[index].rotation.y = float(piece["yaw"])
		_wall_ghosts[index].set_ghost_valid(bool(piece["valid"]))


func _confirm_wall(builders: Array, keep_placing: bool) -> Building:
	if _wall_start == Vector3.INF:
		if not valid:
			notice.emit("Can't build here: %s" % reason)
			return null
		_wall_start = point
		_layout_wall(point)
		return null
	var player := session.hero.player
	var pieces := wall_pieces.filter(func(piece: Dictionary) -> bool: return piece["valid"])
	if pieces.size() < 2:
		notice.emit("Drag the wall out further")
		return null
	var helpers := builders.filter(func(unit: Variant) -> bool: return is_instance_valid(unit) and (unit as Unit).can_build() and (unit as Unit).is_alive())
	if helpers.is_empty():
		helpers = nearby_builders(_wall_start)
	if Net.is_client():
		for index in pieces.size():
			Net.request_place(str(pieces[index]["name"]), pieces[index]["at"], float(pieces[index]["yaw"]), helpers, index > 0)
		if not keep_placing:
			cancel()
		return null
	var price := cost()
	if not Economy.spend(player, price):
		notice.emit("Need %s" % Economy.missing(player, price))
		return null
	var first: Building = null
	for index in pieces.size():
		var piece: Dictionary = pieces[index]
		var section: Building = world.place_building(str(piece["name"]), piece["at"], player, false, float(piece["yaw"]))
		if section == null:
			continue
		if first == null:
			first = section
		for unit: Unit in helpers:
			var ai := unit.controller as AIController
			if ai:
				ai.command(Command.build(section), index > 0)
		placed.emit(section)
	if not helpers.is_empty():
		RtsControls.speak(helpers, "Acknowledge")
	if keep_placing:
		_wall_start = Vector3.INF
		wall_pieces.clear()
		for ghost in _wall_ghosts:
			ghost.queue_free()
		_wall_ghosts.clear()
		if _ghost:
			_ghost.visible = true
	else:
		cancel()
	return first


func confirm(builders: Array, keep_placing := false) -> Building:
	if not active():
		return null
	if CampLights.is_kind(building_name):
		var trouble: String = world.camp_lights.request(building_name, point, yaw, session.hero.player) if valid else reason
		if trouble != "":
			notice.emit("Can't place the %s: %s" % [CampLights.display(building_name), trouble])
		elif not keep_placing:
			cancel()
		return null
	if wall_mode:
		return _confirm_wall(builders, keep_placing)
	if not valid:
		notice.emit("Can't build here: %s" % reason)
		return null
	var by_wagon := is_instance_valid(wagon) and wagon.special_buildings().has(building_name)
	if by_wagon:
		builders = [wagon]
	if Net.is_client():
		var helpers := builders.filter(func(unit: Variant) -> bool: return is_instance_valid(unit) and (unit as Unit).can_build())
		if by_wagon:
			helpers = [wagon]
		if helpers.is_empty():
			helpers = nearby_builders(point)
		Net.request_place(building_name, point, yaw, helpers, Input.is_key_pressed(KEY_SHIFT))
		if not helpers.is_empty():
			RtsControls.speak(helpers, "Build" if (helpers[0] as Unit).visual and (helpers[0] as Unit).visual.sounds.set_for("Build") != "" else "Acknowledge")
		if not keep_placing:
			cancel()
		return null
	var limited := Economy.limit_problem(session.hero.player, building_name)
	if limited != "":
		notice.emit("Can't build %s: %s" % [Techs.unit_display(session.hero.player, building_name), limited])
		cancel()
		return null
	var price := cost()
	if not Economy.spend(session.hero.player, price):
		notice.emit("Need %s" % Economy.missing(session.hero.player, price))
		return null
	var building: Building = world.place_building(building_name, point, session.hero.player, false, yaw)
	if building == null:
		Economy.refund(session.hero.player, price)
		return null
	var workers := builders.filter(func(unit: Variant) -> bool: return is_instance_valid(unit) and (unit as Unit).can_build() and (unit as Unit).is_alive())
	if by_wagon:
		workers = [wagon]
	if workers.is_empty():
		workers = nearby_builders(point)
	for unit: Unit in workers:
		var ai := unit.controller as AIController
		if ai:
			ai.command(Command.build(building), Input.is_key_pressed(KEY_SHIFT) and not GameConfig.ignore_player_input)
	if workers.is_empty():
		notice.emit("%s placed. Send settlers to build it." % building.display_name)
	else:
		RtsControls.speak(workers, "Build" if (workers[0] as Unit).visual and (workers[0] as Unit).visual.sounds.set_for("Build") != "" else "Acknowledge")
	placed.emit(building)
	if not keep_placing:
		cancel()
	return building


func nearby_builders(at: Vector3) -> Array:
	var candidates: Array = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.player != session.hero.player or not unit.is_alive() or not unit.can_build() or not unit.controller is AIController:
			continue
		if unit.global_position.distance_to(at) <= GameConfig.BUILDER_SEARCH:
			candidates.append(unit)
	candidates.sort_custom(func(a: Unit, b: Unit) -> bool:
		var a_idle := (a.controller as AIController).current() == null
		var b_idle := (b.controller as AIController).current() == null
		if a_idle != b_idle:
			return a_idle
		return a.global_position.distance_to(at) < b.global_position.distance_to(at))
	return candidates.slice(0, NEARBY_BUILDERS)


func _problem() -> String:
	var free := is_instance_valid(wagon) and wagon.is_wagon() and wagon.special_buildings().has(building_name)
	return Placement.problem(world as Node3D, building_name, point, yaw, session.hero.player, not free)
