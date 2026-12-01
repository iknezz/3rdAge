extends Node3D

const KINDS := {
	"CampTorch": {"display": "Torch", "cost": {"Wood": 10.0}, "limit": 16, "range": 10.0, "energy": 2.4, "height": 2.0, "color": Color(1.0, 0.62, 0.3)},
	"CampFire": {"display": "Campfire", "cost": {"Wood": 40.0}, "limit": 6, "range": 17.0, "energy": 3.4, "height": 0.8, "color": Color(1.0, 0.55, 0.25)},
}
const TORCH := "CampTorch"
const EVENT := "camp_light"
const REACH := 14.0
const CAMPFIRE_UNIT := "Campfire"
const TORCH_MODEL := "models/effects/projectiles/torch.gltf"
const TORCH_FLAME := "art/effects/fire/fire_torch_b.particle"
const FLAME_BONE := "bone_fire"
const POLE_HEIGHT := 1.3
const POLE_RADIUS := 0.035
const POLE_COLOR := Color(0.27, 0.18, 0.1)
const TORCH_SCALE := 1.4
const CAMPFIRE_SCALE := 0.5
const CAMPFIRE_VARIATION := "data1"
const EFFECT_SOURCE := ".prt"
const EFFECT_FILE := ".particle"
const SMOKE_WORD := "smoke"
const DAY_SHARE := 0.2
const FLICKER := 0.18
const FLICKER_SPEED := 9.0
const LIGHT_NAME := "Light"

var _placed: Array[Node3D] = []
var _clock := 0.0


static func is_kind(kind: String) -> bool:
	return KINDS.has(kind)


static func display(kind: String) -> String:
	return str(KINDS[kind]["display"])


static func cost(kind: String) -> Dictionary:
	return KINDS[kind]["cost"]


static func hero_of(tree: SceneTree, player: int) -> Unit:
	for node in tree.get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.is_hero and unit.player == player:
			return unit
	return null


static func problem(tree: SceneTree, kind: String, point: Vector3, player: int, check_cost := true) -> String:
	if WorldMap.is_water(point.x, point.z):
		return "not on water"
	var hero := hero_of(tree, player)
	if hero == null or not hero.is_alive():
		return "the explorer is down"
	if Vector2(point.x - hero.global_position.x, point.z - hero.global_position.z).length() > REACH:
		return "too far from the explorer"
	if check_cost and not Economy.can_afford(player, cost(kind)):
		return "need %s" % Economy.missing(player, cost(kind))
	return ""


static func make_visual(parent: Node, kind: String, lit: bool) -> Node3D:
	var root := Node3D.new()
	root.name = kind
	parent.add_child(root)
	if kind == TORCH:
		_make_torch(root)
	else:
		var fire := ObjectVisual.new()
		fire.animate = true
		root.add_child(fire)
		fire.build(CAMPFIRE_UNIT, 0, 100.0, {"Variation": CAMPFIRE_VARIATION})
		fire.scale = Vector3.ONE * CAMPFIRE_SCALE
		if lit:
			_light_campfire(fire)
	if lit:
		var info: Dictionary = KINDS[kind]
		var light := OmniLight3D.new()
		light.name = LIGHT_NAME
		light.light_color = info["color"]
		light.omni_range = float(info["range"])
		light.shadow_enabled = false
		light.position.y = float(info["height"])
		root.add_child(light)
	return root


static func campfire_effects() -> Array:
	var result: Array = []
	var manifest := AssetCache.unit(CAMPFIRE_UNIT)
	var definitions: Dictionary = manifest.get("attachments", {})
	for variant: Variant in manifest.get("body", []):
		if not variant is Dictionary or str((variant as Dictionary).get("when", {}).get("Variation", "")) != CAMPFIRE_VARIATION:
			continue
		for spec: Variant in variant.get("attach", []):
			if not spec is Dictionary:
				continue
			var definition: Variant = definitions.get(str(spec.get("attachment", "")))
			if not definition is Dictionary:
				continue
			for file in UnitVisual._particle_files(definition):
				var effect := file.get_basename() + EFFECT_FILE if file.to_lower().ends_with(EFFECT_SOURCE) else file
				result.append([str(spec.get("to_bone", "")), effect, str(spec.get("attachment", "")).to_lower().contains(SMOKE_WORD)])
	return result


static func _light_campfire(fire: ObjectVisual) -> void:
	if fire.model == null:
		return
	var skeletons := fire.model.find_children("*", "Skeleton3D", true, false)
	var bones: Skeleton3D = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	var holders := {}
	for entry: Array in campfire_effects():
		var bone_name := str(entry[0])
		if not holders.has(bone_name):
			var parent: Node3D = fire.model
			var bone := UnitVisual.find_bone(bones, bone_name) if bones else -1
			if bone >= 0:
				var holder := BoneAttachment3D.new()
				bones.add_child(holder)
				holder.bone_name = bones.get_bone_name(bone)
				parent = holder
			holders[bone_name] = parent
		var size := 1.0 if bool(entry[2]) else 1.0 / CAMPFIRE_SCALE
		var sized := Node3D.new()
		sized.scale = Vector3.ONE * size
		sized.position.y = _sunk(str(entry[1])) * size
		(holders[bone_name] as Node3D).add_child(sized)
		AoeParticles.attach_file_loop(sized, str(entry[1]))


static func _sunk(file: String) -> float:
	var effects := AoeParticles.data()
	var found: Dictionary = effects.get("sets", {}).get(str(effects.get("attachments", {}).get(file.to_lower(), "")), {})
	var lowest := 0.0
	for item: Variant in found.get("particles", []):
		var definition: Dictionary = effects.get("particles", {}).get(str((item as Dictionary).get("particle", "")), {})
		lowest = minf(lowest, float(definition.get("center_height", 0.0)))
	return -lowest * AoeParticles.WORLD_SCALE


static func _make_torch(root: Node3D) -> void:
	var pole := MeshInstance3D.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = POLE_RADIUS
	shaft.bottom_radius = POLE_RADIUS
	shaft.height = POLE_HEIGHT
	shaft.radial_segments = 6
	shaft.rings = 1
	var wood := StandardMaterial3D.new()
	wood.albedo_color = POLE_COLOR
	wood.roughness = 1.0
	shaft.material = wood
	pole.mesh = shaft
	pole.position.y = POLE_HEIGHT * 0.5
	root.add_child(pole)
	var head := AssetCache.instantiate(TORCH_MODEL)
	if head == null:
		return
	root.add_child(head)
	head.position.y = POLE_HEIGHT
	var flame_parent: Node3D = head
	var skeletons := head.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var bones := skeletons[0] as Skeleton3D
		var bone := UnitVisual.find_bone(bones, FLAME_BONE)
		if bone >= 0:
			var tip: Vector3 = (head.global_transform.affine_inverse() * bones.global_transform * bones.get_bone_global_pose(bone)).origin
			var size := TORCH_SCALE * GameConfig.AOE3_UNIT_SCALE
			if tip.y < 0.0:
				head.basis = Basis(Vector3.RIGHT, PI)
			var above: Vector3 = head.basis * tip * size
			head.position = Vector3(-above.x, POLE_HEIGHT, -above.z)
			var holder := BoneAttachment3D.new()
			bones.add_child(holder)
			holder.bone_name = bones.get_bone_name(bone)
			flame_parent = holder
	head.scale = Vector3.ONE * TORCH_SCALE * GameConfig.AOE3_UNIT_SCALE
	AoeParticles.attach_file_loop(flame_parent, TORCH_FLAME)


func request(kind: String, point: Vector3, yaw: float, player: int) -> String:
	if not is_kind(kind):
		return "unknown"
	if Net.is_client():
		Net.request_place(kind, point, yaw, [], false)
		return ""
	var trouble := problem(get_tree(), kind, point, player)
	if trouble != "":
		return trouble
	if not Economy.spend(player, cost(kind)):
		return "need %s" % Economy.missing(player, cost(kind))
	place(kind, point, yaw, player)
	Net.world_event(EVENT, [kind, point, yaw, player])
	return ""


func apply_event(args: Array) -> void:
	if args.size() >= 4 and is_kind(str(args[0])):
		place(str(args[0]), args[1], float(args[2]), int(args[3]))


func place(kind: String, point: Vector3, yaw: float, player: int) -> Node3D:
	var node := make_visual(self, kind, true)
	node.global_position = Vector3(point.x, WorldMap.height(point.x, point.z), point.z)
	node.rotation.y = yaw
	node.set_meta("kind", kind)
	node.set_meta("player", player)
	node.set_meta("phase", randf() * TAU)
	_placed.append(node)
	var same := _placed.filter(func(other: Node3D) -> bool: return other.get_meta("kind") == kind and int(other.get_meta("player")) == player)
	if same.size() > int(KINDS[kind]["limit"]):
		var oldest: Node3D = same[0]
		_placed.erase(oldest)
		oldest.queue_free()
	return node


func count(kind: String, player: int) -> int:
	return _placed.filter(func(other: Node3D) -> bool: return other.get_meta("kind") == kind and int(other.get_meta("player")) == player).size()


func darkness() -> float:
	var scene := get_tree().current_scene
	var sky: SkyCycle = scene.get("sky") if scene else null
	if sky == null:
		return 0.0
	var dawn := smoothstep(SkyCycle.SUNRISE - 1.0, SkyCycle.SUNRISE + 0.5, sky.hour)
	var dusk := 1.0 - smoothstep(SkyCycle.SUNSET - 0.5, SkyCycle.SUNSET + 1.0, sky.hour)
	return 1.0 - minf(dawn, dusk)


func _process(delta: float) -> void:
	if _placed.is_empty():
		return
	_clock += delta
	var share := lerpf(DAY_SHARE, 1.0, darkness())
	for node in _placed:
		var light := node.get_node_or_null(LIGHT_NAME) as OmniLight3D
		if light == null:
			continue
		var phase := float(node.get_meta("phase"))
		var flicker := 1.0 + FLICKER * (0.6 * sin(_clock * FLICKER_SPEED + phase) + 0.4 * sin(_clock * FLICKER_SPEED * 2.3 + phase * 1.7))
		light.light_energy = float(KINDS[str(node.get_meta("kind"))]["energy"]) * share * flicker
