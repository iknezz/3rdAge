class_name ScenarioAI
extends Node

const THINK := 4.0
const QUEUE_LIMIT := 2
const RALLY_REACH := 18.0
const DEFEND_REACH := 45.0
const FIRST_WAVE := 300.0
const WAVE_INTERVAL := 200.0
const WAVE_SIZE := 8
const MILITARY_TYPES := ["Military", "AbstractInfantry", "AbstractCavalry", "AbstractArtillery"]

var world: Node3D = null
var player := 2
var script_name := ""
var attacks_allowed := true
var max_age := 4
var _think := 0.0
var _wave := FIRST_WAVE
var waves := 0
var log_lines: Array[String] = []


func setup(owner_world: Node3D, owner_player: int, script: String, params: Dictionary) -> void:
	world = owner_world
	player = owner_player
	script_name = script
	name = "ScenarioAI%d" % player
	for key: String in params:
		var value := str(params[key])
		match key:
			"btOffenseDefense":
				attacks_allowed = attacks_allowed and value.to_float() >= 0.0
			"gDelayAttacks":
				if value == "true":
					attacks_allowed = false
			"cvOkToSelectMissions":
				if value == "false":
					attacks_allowed = false
			"btRushBoom":
				_wave *= 0.7 if value.to_float() > 0.0 else 1.0
			"cvMaxAge":
				max_age = clampi(value.trim_prefix("cAge").to_int() - 1 if value.begins_with("cAge") else value.to_int(), 0, 4)


func go_ahead() -> void:
	attacks_allowed = true
	_wave = minf(_wave, WAVE_INTERVAL * 0.5)


func _physics_process(delta: float) -> void:
	if not Net.simulates():
		return
	_wave -= delta
	_think -= delta
	if _think > 0.0:
		return
	_think = THINK
	var buildings := _buildings()
	_train(buildings)
	var soldiers := _soldiers()
	if attacks_allowed and _wave <= 0.0 and soldiers.size() >= WAVE_SIZE:
		var target := _target(soldiers)
		if target:
			_wave = WAVE_INTERVAL
			waves += 1
			for soldier: Unit in soldiers:
				(soldier.controller as AIController).command(Command.attack(target))
			log_lines.append("wave %d of %d soldiers at %s" % [waves, soldiers.size(), target.name])
			return
	_defend(buildings, soldiers)


func _buildings() -> Array[Building]:
	var result: Array[Building] = []
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.is_complete() and not building.dying:
			result.append(building)
	return result


func _soldiers() -> Array[Unit]:
	var result: Array[Unit] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.is_alive() and not unit.is_hero and unit.controller is AIController:
			for kind: String in MILITARY_TYPES:
				if unit.unit_types.has(kind):
					result.append(unit)
					break
	return result


func _train(buildings: Array[Building]) -> void:
	for building in buildings:
		if building.queue.size() >= QUEUE_LIMIT:
			continue
		for unit_name: String in building.trains:
			if Economy.required_age(unit_name, player) > max_age:
				continue
			var types := Techs.types_of(unit_name)
			if not MILITARY_TYPES.any(func(kind: String) -> bool: return types.has(kind.to_lower())):
				continue
			if building.train(unit_name) == "":
				log_lines.append("trains %s at %s" % [unit_name, building.unit_name])
				break


func _defend(buildings: Array[Building], soldiers: Array[Unit]) -> void:
	if buildings.is_empty():
		return
	for building in buildings:
		var threat := _enemy_near(building.global_position, DEFEND_REACH)
		if threat:
			for soldier: Unit in soldiers:
				if soldier.global_position.distance_to(building.global_position) < DEFEND_REACH * 2.0:
					(soldier.controller as AIController).command(Command.attack(threat))
			return
	var home: Building = buildings[0]
	for soldier: Unit in soldiers:
		var ai := soldier.controller as AIController
		if ai.current() == null and soldier.global_position.distance_to(home.global_position) > RALLY_REACH * 2.0:
			ai.command(Command.move_to(home.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * RALLY_REACH))


func _enemy_near(point: Vector3, reach: float) -> Unit:
	for node: Variant in UnitGrid.near(get_tree(), point, reach):
		var other := node as Unit
		if other and other.is_targetable() and GameConfig.is_enemy(player, other.player) and other.global_position.distance_to(point) <= reach:
			return other
	return null


func _target(soldiers: Array[Unit]) -> Node3D:
	var center := Vector3.ZERO
	for soldier in soldiers:
		center += soldier.global_position
	center /= maxf(soldiers.size(), 1)
	var best: Node3D = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.is_targetable() and GameConfig.is_enemy(player, building.player):
			var distance := building.global_position.distance_to(center)
			if distance < best_distance:
				best_distance = distance
				best = building
	return best
