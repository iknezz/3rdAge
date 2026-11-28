class_name BuildPlacer
extends Node

signal notice(text: String)
signal placed(building: Building)

const NEARBY_BUILDERS := 3

var session: PlayerSession = null
var world: Node = null
var building_name := ""
var point := Vector3.ZERO
var yaw := 0.0
var valid := false
var reason := ""
var _ghost: ObjectVisual = null


func active() -> bool:
	return building_name != ""


func begin(unit_name: String) -> void:
	cancel()
	var manifest := AssetCache.unit(unit_name)
	if manifest.is_empty():
		notice.emit("%s is not in the asset cache" % unit_name)
		return
	building_name = unit_name
	_ghost = ObjectVisual.new()
	_ghost.name = "BuildGhost"
	world.add_child(_ghost)
	_ghost.build(unit_name, session.hero.player, 100.0)
	_ghost.make_ghost()
	if Building.makes_field(unit_name):
		_ghost.show_ground()


func cancel() -> void:
	building_name = ""
	valid = false
	if _ghost:
		_ghost.queue_free()
		_ghost = null


func cost() -> Dictionary:
	return Economy.cost_of(AssetCache.unit(building_name).get("proto", {})) if active() else {}


func update(at: Vector3, facing_yaw: float) -> void:
	if not active():
		return
	point = Vector3(snappedf(at.x, GameConfig.BUILD_SNAP), 0.0, snappedf(at.z, GameConfig.BUILD_SNAP))
	point.y = WorldMap.height(point.x, point.z)
	yaw = facing_yaw
	_ghost.global_position = point
	_ghost.rotation.y = yaw
	reason = _problem()
	valid = reason == ""
	_ghost.set_ghost_valid(valid)


func confirm(builders: Array, keep_placing := false) -> Building:
	if not active():
		return null
	if not valid:
		notice.emit("Can't build here: %s" % reason)
		return null
	if Net.is_client():
		var helpers := builders.filter(func(unit: Variant) -> bool: return is_instance_valid(unit) and (unit as Unit).can_build())
		if helpers.is_empty():
			helpers = nearby_builders(point)
		Net.request_place(building_name, point, yaw, helpers, Input.is_key_pressed(KEY_SHIFT))
		if not helpers.is_empty():
			RtsControls.speak(helpers, "Build" if (helpers[0] as Unit).visual and (helpers[0] as Unit).visual.sounds.set_for("Build") != "" else "Acknowledge")
		if not keep_placing:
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
	return Placement.problem(world as Node3D, building_name, point, yaw, session.hero.player)
