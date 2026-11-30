class_name Treasures
extends Node

signal collected(player: int, text: String)
var taken: Dictionary = {}

const CHECK_INTERVAL := 0.4
const COLLECT_RANGE := 2.6
const GUARD_RANGE := 16.0
const LEASH := 20.0
const GUARD_RING := 2.2
const GUARD_CLEARANCE := 1.0
const NEAR_SHARE := 0.22
const FAR_SHARE := 0.45
const COLLECTED_LINGER := 15.0
const SHRINK_SECONDS := 0.6
const SOLID_REACH := 1.5
const WALL_HEIGHT := 3.0
const NUGGET_WORD := "nugget"
const START_CLEARANCE := 25.0
const PLACEHOLDER := "%(\\d?)(?:\\.\\d+)?([dsf%])"
const TREE_MAP_TYPES := {"treenewengland": "newengland", "treegreatplains": "greatplains", "treetexas": "texas", "treesonora": "sonora",
	"treerockies": "rockies", "treeyukon": "yukon", "treesaguenay": "saguenay", "treeamazon": "amazonia", "treecaribbean": "caribbean",
	"treebayou": "bayou", "treegreatlakes": "greatlakes", "treepampas": "pampas", "treepatagonia": "patagonia", "treeandes": "andes",
	"treearaucania": "araucania", "treeyucatan": "yucatan", "treecarolina": "carolina", "treemadrone": "california", "treeredwood": "california",
	"treenorthwestterritory": "northwestterritory", "treepainteddesert": "sonora", "yptreedeccan": "deccan", "yptreehimalayas": "himalayas",
	"yptreeyellowriver": "yellowriver", "yptreemongolia": "mongolia", "yptreeborneo": "borneo", "yptreeceylon": "ceylon", "yptreecoastaljapan": "japan"}

var world: Node3D = null
var nuggets: Array = []
var treasures: Array[Dictionary] = []
var _timer := 0.0
var _random := RandomNumberGenerator.new()


func setup(owner_world: Node3D) -> void:
	world = owner_world
	var relative: Variant = AssetCache.manifest.get("nuggets")
	var data: Variant = AssetCache.read_json(relative) if relative is String else null
	nuggets = data.get("nuggets", []) if data is Dictionary else []
	if nuggets.is_empty() or WorldMap.data == null:
		return
	_random.seed = MatchSetup.game_seed + 977
	var types := map_types()
	var spots: Array = []
	for obj: Dictionary in WorldMap.data.objects:
		var proto := str(obj.get("proto", ""))
		if int(obj.get("player", 0)) != 0 or not proto.to_lower().begins_with("nugget"):
			continue
		var at: Vector3 = WorldMap.data.to_world(obj["at"])
		if world.get("campaign") == null and _near_start(at):
			continue
		if world.has_method("clear_spot"):
			at = world.call("clear_spot", proto, at)
		spots.append([proto, at, WorldMap.data.yaw_of(obj.get("facing", [0.0, 1.0]))])
	for spot: Array in spots:
		var choice := _choose(str(spot[0]), spot[1], types)
		if not choice.is_empty():
			_place(choice, spot[1], float(spot[2]))


func _near_start(at: Vector3) -> bool:
	for start: Vector3 in world.starts.values():
		if Vector2(start.x - at.x, start.z - at.z).length() < START_CLEARANCE:
			return true
	return false


func map_types() -> Array:
	var result: Array = []
	for entry: Variant in WorldMap.data.map_types:
		result.append(str(entry).to_lower())
	if not result.is_empty():
		return result
	var counts := {}
	for obj: Dictionary in WorldMap.data.objects:
		var proto := str(obj.get("proto", "")).to_lower()
		for prefix: String in TREE_MAP_TYPES:
			if proto.begins_with(prefix):
				counts[TREE_MAP_TYPES[prefix]] = int(counts.get(TREE_MAP_TYPES[prefix], 0)) + 1
	var best := ""
	for key: String in counts:
		if best == "" or int(counts[key]) > int(counts[best]):
			best = key
	return [best] if best != "" else ["newengland"]


func _difficulty_for(at: Vector3) -> int:
	var nearest := INF
	for start: Vector3 in world.starts.values():
		nearest = minf(nearest, Vector2(start.x - at.x, start.z - at.z).length())
	var span := maxf(WorldMap.size().x, WorldMap.size().y)
	if nearest < span * NEAR_SHARE:
		return 1 + _random.randi() % 2
	if nearest < span * FAR_SHARE:
		return 2 + _random.randi() % 2
	return 3 + _random.randi() % 2


func _usable(nugget: Dictionary) -> bool:
	if bool(nugget.get("water", false)) or int(nugget.get("difficulty", 1)) >= 99:
		return false
	if AssetCache.unit(str(nugget.get("nugget_unit", ""))).is_empty():
		return false
	var kind := str(nugget.get("type", ""))
	if kind == "spawnunit" and AssetCache.unit(str(nugget.get("unit_type", ""))).is_empty():
		return false
	if kind == "givetech" and Techs.entry(str(nugget.get("tech", ""))).is_empty():
		return false
	return kind in ["adjustresource", "spawnunit", "convertunit", "givetech", "adjusthp", "adjustspeed"]


func _choose(proto: String, at: Vector3, types: Array) -> Dictionary:
	var pool: Array = []
	var specific := proto.to_lower() != "nugget"
	var wanted := _difficulty_for(at)
	for nugget: Dictionary in nuggets:
		if not _usable(nugget):
			continue
		if specific and str(nugget.get("nugget_unit", "")).to_lower() != proto.to_lower():
			continue
		var on_map := false
		for entry: Variant in nugget.get("map_types", []):
			if types.has(str(entry).to_lower()):
				on_map = true
		if not on_map and not specific:
			continue
		if not specific and absi(int(nugget.get("difficulty", 1)) - wanted) > 1:
			continue
		pool.append(nugget)
	if pool.is_empty():
		return {}
	return pool[_random.randi() % pool.size()]


func _place(nugget: Dictionary, at: Vector3, yaw: float) -> void:
	var holder := Node3D.new()
	holder.name = "Treasure"
	holder.add_to_group(FogOfWar.SCENERY_GROUP)
	holder.position = at
	holder.rotation.y = yaw
	world.add_child(holder, true)
	var visual := ObjectVisual.new()
	visual.name = "Visual"
	visual.animate = true
	holder.add_child(visual)
	if not visual.build(str(nugget.get("nugget_unit", "")), 0):
		holder.queue_free()
		return
	var reach := _add_walls(holder, str(nugget.get("nugget_unit", "")))
	var guards: Array[Unit] = []
	if Net.simulates():
		var entries: Array = nugget.get("guardians", [])
		for index in entries.size():
			var unit_name := str(entries[index].get("unit", ""))
			if AssetCache.unit(unit_name).is_empty():
				continue
			var angle := TAU * index / maxi(entries.size(), 1) + yaw
			var post := at + Vector3(cos(angle), 0.0, sin(angle)) * maxf(GUARD_RING, reach * sqrt(2.0) + GUARD_CLEARANCE)
			var guard: Unit = world.spawn(unit_name, post, {}, GameConfig.GUARDIAN_PLAYER)
			guard.set_controller(AIController.new())
			guard.set_meta("post", post)
			guards.append(guard)
	treasures.append({"nugget": nugget, "at": at, "holder": holder, "guards": guards, "done": false, "reach": reach})


static func is_treasure_spot(proto: String) -> bool:
	return proto.to_lower().begins_with(NUGGET_WORD)


func _add_walls(holder: Node3D, unit_name: String) -> float:
	var proto: Dictionary = AssetCache.unit(unit_name).get("proto", {})
	var half := Vector2(float(proto.get("obstructionradiusx", 0.0)), float(proto.get("obstructionradiusz", 0.0))) * GameConfig.AOE3_UNIT_SCALE
	if maxf(half.x, half.y) < SOLID_REACH:
		return 0.0
	var body := StaticBody3D.new()
	body.name = "Walls"
	body.collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(half.x * 2.0, WALL_HEIGHT, half.y * 2.0)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = WALL_HEIGHT * 0.5
	body.add_child(collider)
	body.add_to_group(GameConfig.NAVIGATION_GROUP)
	holder.add_child(body)
	return maxf(half.x, half.y)


func _physics_process(delta: float) -> void:
	if not Net.simulates():
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = CHECK_INTERVAL
	for index in treasures.size():
		var treasure: Dictionary = treasures[index]
		if treasure["done"]:
			continue
		var alive: Array[Unit] = []
		for guard: Unit in treasure["guards"]:
			if is_instance_valid(guard) and guard.is_targetable():
				alive.append(guard)
				_leash(guard)
		treasure["guards"] = alive
		var at: Vector3 = treasure["at"]
		if not alive.is_empty():
			continue
		var finder := _finder(at, float(treasure.get("reach", 0.0)))
		if finder:
			collect(index, finder)


func _leash(guard: Unit) -> void:
	var post: Vector3 = guard.get_meta("post", guard.global_position)
	var ai := guard.controller as AIController
	if ai and guard.global_position.distance_to(post) > LEASH:
		ai.command(Command.move_to(post))


func _finder(at: Vector3, reach: float) -> Unit:
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.player <= 0 or unit.player == GameConfig.GUARDIAN_PLAYER or not unit.is_alive():
			continue
		if unit.can_gather() or unit.naval or unit.is_wagon():
			continue
		if Vector2(unit.global_position.x - at.x, unit.global_position.z - at.z).length() <= COLLECT_RANGE + reach + unit.hit_radius():
			return unit
	return null


func collect(index: int, finder: Unit) -> void:
	var treasure: Dictionary = treasures[index]
	treasure["done"] = true
	var nugget: Dictionary = treasure["nugget"]
	var player := finder.player
	var amount := float(nugget.get("amount", 0.0))
	var at: Vector3 = treasure["at"]
	match str(nugget.get("type", "")):
		"adjustresource":
			var resource := str(nugget.get("resource", ""))
			if resource == "XP":
				HomeCity.add_xp(player, amount)
			elif Economy.KINDS.has(resource):
				Economy.add(player, resource, amount)
		"spawnunit":
			for count in maxi(int(amount), 1):
				_join(player, str(nugget.get("unit_type", "")), at, count)
		"convertunit":
			var index_unit := 0
			for entry: Dictionary in nugget.get("converts", []):
				_join(player, str(entry.get("unit", "")), at, index_unit)
				index_unit += 1
		"givetech":
			Techs.activate(player, str(nugget.get("tech", "")))
			Net.world_event("tech", [player, str(nugget.get("tech", ""))])
		"adjusthp":
			Techs.add_effect(player, {"type": "Data", "subtype": "Hitpoints", "amount": amount, "relativity": "Percent", "target_type": "ProtoUnit",
				"target": str(nugget.get("target", "Hero"))})
		"adjustspeed":
			Techs.add_effect(player, {"type": "Data", "subtype": "MaximumVelocity", "amount": amount, "relativity": "Percent", "target_type": "ProtoUnit",
				"target": str(nugget.get("target", "Hero"))})
	_remove(index)
	Net.world_event("treasure", [index])
	Sfx.play_at("FindNugget", at)
	taken[player] = int(taken.get(player, 0)) + 1
	collected.emit(player, _text(nugget, player))


func _join(player: int, unit_name: String, at: Vector3, index: int) -> void:
	if AssetCache.unit(unit_name).is_empty():
		return
	var offset := Vector3(cos(index * 1.3), 0.0, sin(index * 1.3)) * 2.0
	var unit: Unit = world.spawn(unit_name, at + offset, world._civ(player), player)
	unit.set_controller(AIController.new())


func _text(nugget: Dictionary, player: int) -> String:
	var text := str(nugget.get("applied", ""))
	if text == "":
		return "Treasure found: %s" % str(nugget.get("name", ""))
	var amount := str(roundi(float(nugget.get("amount", 0.0))))
	var resource := str(nugget.get("resource", ""))
	var thing := str(Economy.LABELS.get(resource, resource)).to_lower()
	var unit_type := str(nugget.get("unit_type", ""))
	if unit_type != "" and not AssetCache.unit(unit_type).is_empty():
		thing = str(AssetCache.unit(unit_type).get("display_name", unit_type))
	var who := str(MatchSetup.slot_of(player).get("name", "You"))
	var pattern := RegEx.create_from_string(PLACEHOLDER)
	var result := ""
	var cursor := 0
	var order := 0
	for found in pattern.search_all(text):
		result += text.substr(cursor, found.get_start() - cursor)
		cursor = found.get_end()
		if found.get_string(2) == "%":
			result += "%"
			continue
		order += 1
		var position_number := int(found.get_string(1)) if found.get_string(1) != "" else order
		if found.get_string(2) == "d":
			result += amount
		elif found.get_string(2) == "f":
			result += "%.2f" % float(nugget.get("amount", 0.0))
		elif position_number == 1:
			result += who
		else:
			result += thing
	return result + text.substr(cursor)


func _remove(index: int) -> void:
	var treasure: Dictionary = treasures[index]
	treasure["done"] = true
	var holder: Node3D = treasure.get("holder")
	if is_instance_valid(holder):
		var tween := holder.create_tween()
		tween.tween_interval(COLLECTED_LINGER)
		tween.tween_property(holder, "scale", Vector3.ONE * 0.01, SHRINK_SECONDS)
		tween.tween_callback(holder.queue_free)


func apply_event(index: int) -> void:
	if index >= 0 and index < treasures.size() and not treasures[index]["done"]:
		_remove(index)
