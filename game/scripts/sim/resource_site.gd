class_name ResourceSite
extends StaticBody3D

signal depleted(site: ResourceSite)

const MIN_HEIGHT := 1.0
const SETTLE_RADIUS := 1.2

var unit_name := ""
var kind := "Wood"
var amount := 0.0
var initial := 0.0
var radius := 0.5
var types: Array[String] = []
var visual: ObjectVisual = null
var display_name := ""
var _family := ""
var huntable := false
var alive := false


func setup(name_in_cache: String) -> bool:
	unit_name = name_in_cache
	visual = ObjectVisual.new()
	visual.name = "Visual"
	var listed: Variant = AssetCache.unit(unit_name).get("proto", {}).get("unittype", [])
	var early_types: Array = listed if listed is Array else [listed]
	visual.animate = GameConfig.ANIMATED_RESOURCES.any(func(kind: String) -> bool: return early_types.has(kind))
	add_child(visual)
	if not visual.build(unit_name, 0):
		return false
	var proto: Dictionary = visual.manifest.get("proto", {})
	display_name = str(visual.manifest.get("display_name", unit_name))
	var resource: Variant = proto.get("initialresource", {})
	if resource is Dictionary:
		kind = str(resource.get("@resourcetype", kind))
		initial = float(resource.get("#text", 0.0))
	amount = initial
	radius = float(proto.get("obstructionradiusx", 0.5)) * GameConfig.AOE3_UNIT_SCALE
	types.append(str(proto.get("@name", unit_name)))
	var unit_types: Variant = proto.get("unittype", [])
	for entry: Variant in (unit_types if unit_types is Array else [unit_types]):
		types.append(str(entry))
	collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
	collision_mask = 0
	var shape := CylinderShape3D.new()
	shape.radius = maxf(radius * GameConfig.RESOURCE_COLLIDER_FACTOR, 0.2)
	shape.height = maxf(visual.bounds().size.y, MIN_HEIGHT)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.height * 0.5
	add_child(collider)
	add_to_group("resources")
	huntable = types.has("Huntable")
	alive = huntable
	if not types.has("AnimalPrey") and not types.has("AbstractResourceCrate"):
		add_to_group(GameConfig.NAVIGATION_GROUP)
	else:
		collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_PICK)
	_settle()
	return true


func needs_kill() -> bool:
	return alive


func kill() -> void:
	if not alive:
		return
	alive = false
	visual.play_once("Death")
	Net.unit_event(self, "killed")


func apply_event(kind: String, _args: Array) -> void:
	if kind == "killed" and alive:
		alive = false
		visual.play_once("Death")


func _settle() -> void:
	if radius < SETTLE_RADIUS:
		return
	var lowest := INF
	for offset: Vector2 in [Vector2.ZERO, Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
		lowest = minf(lowest, WorldMap.height(global_position.x + offset.x, global_position.z + offset.y))
	if lowest < global_position.y:
		position.y -= global_position.y - lowest


func take(want: float) -> float:
	if amount <= 0.0:
		return 0.0
	var got := minf(want, amount)
	amount -= got
	if amount <= 0.0:
		amount = 0.0
		depleted.emit(self)
		remove_from_group("resources")
		remove_from_group(GameConfig.NAVIGATION_GROUP)
		queue_free()
	return got


func is_available() -> bool:
	return amount > 0.0 and is_inside_tree() and not is_queued_for_deletion()


func family() -> String:
	if _family == "":
		_family = kind
		for entry: String in GameConfig.GATHER_FAMILIES:
			if types.has(entry):
				_family = entry
				break
	return _family


func work_anim() -> String:
	for entry: String in GameConfig.GATHER_ANIMS:
		if types.has(entry):
			return GameConfig.GATHER_ANIMS[entry]
	return str(GameConfig.GATHER_ANIMS.get(kind, ""))
