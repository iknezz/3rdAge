class_name Building
extends StaticBody3D

signal completed(building: Building)
signal trained(building: Building, unit_name: String)
signal researched_here(building: Building, tech: String)
signal destroyed(building: Building)
signal damaged(building: Building, amount: float, source: Node)

const MIN_HEIGHT := 2.0
const HEAL_INTERVAL := 0.5
const GATHER_CHOICE := "gather_choice"
const QUEUE_LIMIT := 5
const STACK_SIZE := 5
const QUEUE_UNITS := QUEUE_LIMIT * STACK_SIZE
const STACK_MARK := "#"
const STACK_TIME_SHARE := 0.8
const FOUNDATION_HP_FACTOR := 0.1
const RUBBLE_SECONDS := 2.0
const RUBBLE_SINK := 0.4
const LAUNCH_WORD := "launchpoint"
const REPAIR_SHARE := 0.5
const GARRISON_OPTION := "garrison"
const GARRISON_RING := "ring"
const GARRISON_RELEASE := "release"
const BELL_REACH := 60.0
const ENTER_REACH := 1.5
const DOOR_GAP := 0.6

var unit_name := ""
var player := GameConfig.LOCAL_PLAYER
var display_name := ""
var max_hp := 1000.0
var hp := 1000.0
var build_points := 10.0
var progress := 0.0
var pop_cap := 0
var cost: Dictionary = {}
var radius := 2.0
const SOLID_WAIT_FRAMES := 2
const SOLID_MARGIN := 0.4
const SOLID_FLOOR := 0.2
const CARVE_BELOW := 2.0
const CARVE_ROUND_SIDES := 12
var footprint: StaticBody3D = null
var _solid: CollisionShape3D = null
var _solid_pending := false
static var _synced_maps: Dictionary = {}
static var _watching_maps := false
const EXIT_TURNS := [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]
const EXIT_RECHECK_MS := 5000
const EXIT_PROBE_RADIUS := 0.5
const EXIT_PROBE_HEIGHT := 1.2
const EXIT_NAV_SLACK := 0.5
const EXIT_RUN := 14.0
const EXIT_DETOUR := 1.8
var _exit_dir := Vector3.FORWARD
var _exit_checked := -1
var trains: Array[String] = []
var queue: Array[String] = []
var train_elapsed := 0.0
var visual: ObjectVisual = null
var selected := false
var dying := false
var height := MIN_HEIGHT
var top := 0.0
var armor: Dictionary = {}
var ranged_damage := 0.0
var ranged_reach := 0.0
var ranged_rate := 3.0
var ranged_bonus: Dictionary = {}
var _fire_cooldown := 0.0
const PERCH_POST := "post"
const PERCH_TOWER := "tower"
const TOWER_WORDS := ["outpost", "tower", "warhut", "castle"]
const TOWER_PLATFORM := 0.5
const MANNED_POINT := 0.8
const MANUAL_AIM_REACH := 3.0
var manned := false
var _scan := 0.0
var _defend_target: Unit = null
var field_site: FieldSite = null
var puppet := false
var autogather: Dictionary = {}
var boost: Dictionary = {}
var _hp_boost := 1.0
var _types_cache: Array = []
const TACTIC_OPTION := "tactic"
const GATHER_POINT_OPTION := "gather_point"
const GATHER_SITE_PREFIX := "site:"
const GATHER_SITE_REACH := 2.5
var gather_spot := Vector3.INF
var gather_site: Node3D = null
const ALL_BUILDINGS_TYPE := "Building"
const HP_BOOST_STEP := 0.0005
var gather_options: Dictionary = {}
var heal_rate := 0.0
var heal_range := 0.0
var _heal_wait := 0.0
var maintain_elapsed := 0.0
var garrison: Array[Unit] = []
var _called: Array[Unit] = []
var _calls: Dictionary = {}
var _before: Dictionary = {}
var _contain: Array[String] = []
var _capacity := 0
var _maintain_check := 0.0
var _maintained := ""


func setup(name_in_cache: String, owner_player: int, complete: bool) -> bool:
	unit_name = name_in_cache
	player = owner_player
	visual = ObjectVisual.new()
	visual.name = "Visual"
	visual.animate = true
	visual.size_scale = GameConfig.BUILDING_SCALE
	add_child(visual)
	if not visual.build(unit_name, player, 100.0):
		return false
	var proto := Techs.proto(player, unit_name)
	radius = float(proto.get("obstructionradiusx", 2.0)) * GameConfig.AOE3_UNIT_SCALE * GameConfig.BUILDING_SCALE
	_read_stats(proto)
	height = maxf(visual.bounds().size.y, MIN_HEIGHT)
	top = maxf(visual.bounds().end.y, 0.0)
	progress = build_points if complete else 0.0
	hp = max_hp if complete else max_hp * FOUNDATION_HP_FACTOR
	visual.set_progress(percent())
	if makes_field(unit_name):
		visual.show_ground()
	collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
	collision_mask = 0
	footprint = StaticBody3D.new()
	footprint.name = "Footprint"
	footprint.collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_FOOTPRINT)
	footprint.collision_mask = 0
	add_child(footprint)
	var collider := CollisionShape3D.new()
	if Modes.is_dance_building(unit_name):
		var round := CylinderShape3D.new()
		round.radius = radius
		round.height = height
		collider.shape = round
	else:
		var shape := BoxShape3D.new()
		shape.size = Vector3(radius * 2.0, height, Placement.footprint_depth(unit_name) * 2.0)
		collider.shape = shape
	collider.position.y = height * 0.5
	footprint.add_child(collider)
	var carve := NavigationObstacle3D.new()
	carve.name = "Carve"
	carve.avoidance_enabled = false
	carve.affect_navigation_mesh = true
	carve.carve_navigation_mesh = true
	carve.height = height + CARVE_BELOW
	carve.top_level = true
	var outline := PackedVector3Array()
	if Modes.is_dance_building(unit_name):
		for corner in CARVE_ROUND_SIDES:
			outline.append(Vector3(radius, 0.0, 0.0).rotated(Vector3.UP, -TAU * corner / CARVE_ROUND_SIDES))
	else:
		var deep := Placement.footprint_depth(unit_name)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			outline.append(global_basis.orthonormalized() * Vector3(corner.x * radius, 0.0, corner.y * deep))
	carve.vertices = outline
	footprint.add_child(carve)
	carve.global_transform = Transform3D(Basis.IDENTITY, global_position - Vector3.UP * CARVE_BELOW)
	add_to_group("buildings")
	footprint.add_to_group(GameConfig.NAVIGATION_GROUP)
	visual.model_changed.connect(_queue_solid)
	if not _watching_maps:
		_watching_maps = true
		NavigationServer3D.map_changed.connect(func(map: RID) -> void: _synced_maps[map] = true)
	_queue_solid()
	if is_complete():
		_open_field()
	return true


static func owner_of(collider: Object) -> Object:
	var node := collider as Node
	if node and node.get_parent() is Building and node == (node.get_parent() as Building).footprint:
		return node.get_parent()
	return collider


func _queue_solid() -> void:
	if _solid_pending:
		return
	_solid_pending = true
	_build_solid.call_deferred()


func _build_solid() -> void:
	if not is_inside_tree():
		await tree_entered
	for frame in SOLID_WAIT_FRAMES:
		await get_tree().process_frame
	_solid_pending = false
	if dying or visual == null or visual.model == null:
		return
	var faces := solid_faces()
	if _solid == null:
		_solid = CollisionShape3D.new()
		_solid.name = "Solid"
		add_child(_solid)
	if faces.is_empty():
		_solid.shape = null
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	_solid.shape = shape


func solid_faces() -> PackedVector3Array:
	var faces := PackedVector3Array()
	var inverse := global_transform.affine_inverse()
	var round := Modes.is_dance_building(unit_name)
	var half := Vector2(radius, radius if round else Placement.footprint_depth(unit_name)) + Vector2.ONE * SOLID_MARGIN
	for mesh_instance: MeshInstance3D in visual.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := mesh_instance.mesh
		if mesh == null or not mesh_instance.visible:
			continue
		var skeleton := mesh_instance.get_node_or_null(mesh_instance.skeleton) as Skeleton3D
		var skin := mesh_instance.skin
		var palette: Array[Transform3D] = []
		if skeleton and skin:
			for bind in skin.get_bind_count():
				var bone := skin.get_bind_bone(bind)
				if bone < 0:
					bone = skeleton.find_bone(skin.get_bind_name(bind))
				palette.append(skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(bind) if bone >= 0 else Transform3D.IDENTITY)
		for surface in mesh.get_surface_count():
			if not _solid_material(mesh_instance.get_active_material(surface)):
				continue
			var arrays := mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if vertices.is_empty():
				continue
			var placed := PackedVector3Array()
			placed.resize(vertices.size())
			var bones: Variant = arrays[Mesh.ARRAY_BONES]
			var weights: Variant = arrays[Mesh.ARRAY_WEIGHTS]
			if not palette.is_empty() and bones != null and weights != null and bones.size() >= vertices.size() * 4:
				var per: int = bones.size() / vertices.size()
				var base := inverse * skeleton.global_transform
				for index in vertices.size():
					var point := Vector3.ZERO
					var total := 0.0
					for slot in per:
						var weight := float(weights[index * per + slot])
						var bind := int(bones[index * per + slot])
						if weight > 0.0 and bind < palette.size():
							point += (palette[bind] * vertices[index]) * weight
							total += weight
					placed[index] = base * (point / total if total > 0.0 else vertices[index])
			else:
				var base := inverse * mesh_instance.global_transform
				for index in vertices.size():
					placed[index] = base * vertices[index]
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var indexed: bool = indices != null and indices.size() > 0
			var count: int = indices.size() if indexed else placed.size()
			for corner in range(0, count - 2, 3):
				var a: Vector3 = placed[indices[corner]] if indexed else placed[corner]
				var b: Vector3 = placed[indices[corner + 1]] if indexed else placed[corner + 1]
				var c: Vector3 = placed[indices[corner + 2]] if indexed else placed[corner + 2]
				if maxf(a.y, maxf(b.y, c.y)) < SOLID_FLOOR:
					continue
				var middle := (a + b + c) / 3.0
				if round and Vector2(middle.x, middle.z).length() > half.x:
					continue
				if not round and (absf(middle.x) > half.x or absf(middle.z) > half.y):
					continue
				faces.append(a)
				faces.append(b)
				faces.append(c)
	return faces


func _solid_material(material: Material) -> bool:
	var base := material as BaseMaterial3D
	if base:
		return base.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA and base.blend_mode == BaseMaterial3D.BLEND_MODE_MIX
	return true


func _read_stats(proto: Dictionary) -> void:
	display_name = Techs.unit_display(player, unit_name)
	max_hp = float(proto.get("maxhitpoints", max_hp))
	build_points = maxf(float(proto.get("buildpoints", build_points)), 0.1)
	pop_cap = int(float(proto.get("populationcapaddition", 0)))
	cost = Economy.cost_of(proto)
	trains.clear()
	var allowed := Economy.trainable_for(player)
	for entry: Variant in _list(proto.get("train", [])):
		var trained_name := str(entry.get("#text", "")) if entry is Dictionary else str(entry)
		if allowed.has(trained_name) and not Economy.NOT_TRAINED.has(trained_name) and not trains.has(trained_name):
			trains.append(trained_name)
	armor.clear()
	for entry: Variant in _list(proto.get("armor", [])):
		if entry is Dictionary and entry.has("@type"):
			armor[str(entry["@type"]).to_lower()] = float(entry.get("@value", 0.0))
	ranged_bonus.clear()
	autogather.clear()
	gather_options.clear()
	heal_rate = 0.0
	var heal_action := Techs.tactic_action(unit_name, Unit.HEAL_ACTION)
	if not heal_action.is_empty() and Techs.action_enabled(player, unit_name, Unit.HEAL_ACTION):
		var heal_entry: Variant = heal_action.get("rate", {})
		heal_rate = float(heal_entry.get("#text", 0.0)) if heal_entry is Dictionary else 0.0
		heal_range = float(heal_action.get("maxrange", 0.0)) * GameConfig.AOE3_UNIT_SCALE
	for action: Variant in _list(proto.get("protoaction", [])):
		if not action is Dictionary:
			continue
		var action_name := str(action.get("name", ""))
		if action_name == "RangedAttack":
			ranged_damage = float(action.get("damage", 0.0))
			ranged_reach = float(action.get("maxrange", 0.0)) * GameConfig.AOE3_UNIT_SCALE
			ranged_rate = maxf(float(action.get("rof", 3.0)), 0.5)
			for bonus: Variant in _list(action.get("damagebonus", [])):
				if bonus is Dictionary and bonus.has("@type"):
					ranged_bonus[str(bonus["@type"])] = float(bonus.get("#text", 1.0))
		elif action_name == Unit.HEAL_ACTION:
			for rate: Variant in _list(action.get("rate", [])):
				if rate is Dictionary and str(rate.get("@type", "")) == Unit.HEALED_TYPE:
					heal_rate = float(rate.get("#text", heal_rate))
		elif action_name.to_lower().begins_with("autogather"):
			for rate: Variant in _list(action.get("rate", [])):
				if rate is Dictionary and Economy.KINDS.has(str(rate.get("@type", ""))) and float(rate.get("#text", 0.0)) > 0.0:
					gather_options[str(rate["@type"])] = float(rate["#text"])
	if Modes.has_modes(unit_name):
		gather_options.clear()
	_apply_gather_choice()


func _apply_gather_choice() -> void:
	autogather.clear()
	if gather_options.is_empty():
		return
	if gather_options.size() == 1:
		autogather = gather_options.duplicate()
		return
	var choice := str(get_meta(GATHER_CHOICE, ""))
	if not gather_options.has(choice):
		choice = str(gather_options.keys()[0])
		set_meta(GATHER_CHOICE, choice)
	autogather[choice] = gather_options[choice]


func set_option(key: String, value: String) -> void:
	if puppet:
		Net.request_option(self, key, value)
		return
	set_meta(key, value)
	if key == GATHER_CHOICE:
		_apply_gather_choice()
	Net.unit_event(self, "option", [key, value])
	if key == GATHER_POINT_OPTION:
		_resolve_gather_point(value)
	if key == Powers.CAST_OPTION and Powers.current:
		Powers.current.cast(self, value.get_slice(Powers.SEPARATOR, 0))
	if key == GARRISON_OPTION:
		if value == GARRISON_RING:
			ring_bell()
		elif value == GARRISON_RELEASE:
			release_all()
	if key == TACTIC_OPTION and Modes.applies_to_all(unit_name, value):
		for node in get_tree().get_nodes_in_group("buildings"):
			var other := node as Building
			if other and other != self and other.player == player and not other.dying and Modes.choosable(other.unit_name).any(func(tactic: Dictionary) -> bool: return str(tactic["name"]) == value):
				other.set_meta(key, value)
				Net.unit_event(other, "option", [key, value])


static func gather_point_text(point: Vector3, on_site: bool) -> String:
	return "%s%.2f,%.2f,%.2f" % [GATHER_SITE_PREFIX if on_site else "", point.x, point.y, point.z]


func _resolve_gather_point(value: String) -> void:
	gather_site = null
	gather_spot = Vector3.INF
	if value == "":
		return
	var on_site := value.begins_with(GATHER_SITE_PREFIX)
	var parts := value.trim_prefix(GATHER_SITE_PREFIX).split(",")
	if parts.size() < 3:
		return
	gather_spot = Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
	if not on_site:
		return
	var best := GATHER_SITE_REACH
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site == null or not site.is_available():
			continue
		var gap := Vector2(site.global_position.x - gather_spot.x, site.global_position.z - gather_spot.z).length() - (0.0 if site is FieldSite else site.radius)
		if gap < best:
			best = gap
			gather_site = site


func send_to_gather_point(unit: Unit, index := 0) -> void:
	if unit == null or not unit.controller is AIController or gather_spot == Vector3.INF:
		return
	var ai := unit.controller as AIController
	var site := gather_site as ResourceSite
	if site and is_instance_valid(site) and site.is_available() and unit.can_gather() and unit.gather_rate_for(site) > 0.0:
		ai.command(Command.gather(site))
		return
	var spread := Vector3((index % 3 - 1) * GameConfig.FORMATION_SPACING, 0.0, (floori(index / 3.0) % 3 - 1) * GameConfig.FORMATION_SPACING)
	ai.command(Command.move_to(gather_spot + spread))


func tactic_entry() -> Dictionary:
	var choices := Modes.choosable(unit_name)
	if choices.is_empty():
		return {}
	var wanted := str(get_meta(TACTIC_OPTION, ""))
	var fallback: Dictionary = {}
	for tactic: Dictionary in choices:
		if not Modes.enabled(player, tactic) or Economy.age(player) < int(tactic["age"]):
			continue
		if str(tactic["name"]) == wanted:
			return tactic
		if fallback.is_empty():
			fallback = tactic
	return fallback


func unit_types() -> Array:
	if _types_cache.is_empty():
		_types_cache = [ALL_BUILDINGS_TYPE]
		for entry: Variant in Techs._list(AssetCache.unit(unit_name).get("proto", {}).get("unittype", [])):
			_types_cache.append(Techs._text(entry))
	return _types_cache


func boost_of(key: String) -> float:
	return float(boost.get(key, 1.0))


func set_boost(values: Dictionary) -> void:
	boost = values
	var factor := float(values.get("hp", 1.0))
	if absf(factor - _hp_boost) > HP_BOOST_STEP:
		var share := hp / maxf(max_hp, 1.0)
		max_hp = max_hp / _hp_boost * factor
		_hp_boost = factor
		hp = max_hp * share


func refresh_from_techs() -> void:
	if visual == null or dying:
		return
	var share := hp / maxf(max_hp, 1.0)
	var built_share := progress / maxf(build_points, 0.1)
	_read_stats(Techs.proto(player, unit_name))
	max_hp *= _hp_boost
	hp = max_hp * share
	progress = build_points * built_share
	_maintain_check = 0.0
	if visual.refresh_tech(unit_name):
		height = maxf(visual.bounds().size.y, MIN_HEIGHT)
		top = maxf(visual.bounds().end.y, 0.0)


static func _list(value: Variant) -> Array:
	if value is Array:
		return value
	return [] if value == null or (value is String and value == "") else [value]


func is_targetable() -> bool:
	return not dying and hp > 0.0


func chest_position() -> Vector3:
	return global_position + Vector3.UP * GameConfig.BUILDING_AIM_HEIGHT


func take_damage(amount: float, damage_type: String, source: Node) -> void:
	if not is_targetable() or (Powers.current and Powers.current.ceasefire()):
		return
	var resisted := hp if Cheats.strikes(source) else amount * Unit.outgoing(source, damage_type) * (1.0 - clampf(float(armor.get(damage_type.to_lower(), 0.0)), 0.0, 0.95))
	hp = maxf(0.0, hp - resisted)
	if hp > 0.0 and is_complete():
		visual.set_health(hp / maxf(max_hp, 1.0))
	damaged.emit(self, resisted, source)
	if hp <= 0.0:
		var killer := int(source.get("player")) if source and is_instance_valid(source) and source.get("player") != null else 0
		if killer > 0 and GameConfig.is_enemy(killer, player):
			HomeCity.add_xp(killer, float(Techs.proto(player, unit_name).get("bounty", 0.0)) * (Modes.current.bounty_factor(killer) if Modes.current else 1.0))
		_destroy()


func collapse_now() -> void:
	if dying:
		return
	hp = 0.0
	_destroy()


func _destroy() -> void:
	release_all()
	dying = true
	Net.unit_event(self, "destroyed")
	queue.clear()
	if selected:
		set_selected(false)
	remove_from_group("buildings")
	footprint.remove_from_group(GameConfig.NAVIGATION_GROUP)
	footprint.collision_layer = 0
	collision_layer = 0
	var scene := get_tree().current_scene
	if not AoeParticles.play_anim_attachments(scene, visual.active_scope(), "Death", global_transform, GameConfig.COLLAPSE_SECONDS):
		Effects.collapse(scene, global_position, radius)
	var death_set := str(visual.manifest.get("sounds", {}).get("Death", {}).get("*", ""))
	Sfx.play_at(death_set, global_position + Vector3.UP)
	destroyed.emit(self)
	var collapse := visual.play_collapse()
	var tween := create_tween()
	if collapse > 0.0:
		tween.tween_interval(collapse + RUBBLE_SECONDS)
		tween.tween_property(visual, "position:y", -height * RUBBLE_SINK, GameConfig.COLLAPSE_SECONDS)
	else:
		tween.tween_property(visual, "position:y", -height, GameConfig.COLLAPSE_SECONDS)
	tween.tween_callback(queue_free)


func demolish() -> void:
	if dying or puppet:
		return
	hp = 0.0
	_destroy()


func is_complete() -> bool:
	return progress >= build_points


func can_garrison() -> bool:
	if _capacity == 0 and _contain.is_empty():
		var proto := Techs.proto(player, unit_name)
		_capacity = int(float(proto.get("maxcontained", 0)))
		var listed: Variant = proto.get("contain", [])
		for entry: Variant in (listed if listed is Array else [listed]):
			if str(entry) != "":
				_contain.append(str(entry))
		if _contain.is_empty():
			_capacity = -1
	return _capacity > 0 and is_complete() and not dying


func holds(unit: Unit) -> bool:
	if not can_garrison():
		return false
	for kind: String in _contain:
		if unit.unit_types.has(kind) or unit.unit_name == kind:
			return true
	return false


func ring_bell() -> void:
	if not can_garrison():
		return
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if garrison.size() + _called.size() >= _capacity:
			break
		if unit == null or unit.player != player or not unit.is_targetable() or unit.garrisoned_in != null or _called.has(unit) or not holds(unit):
			continue
		var ai := unit.controller as AIController
		if ai == null or unit.global_position.distance_to(global_position) > BELL_REACH:
			continue
		var away := unit.global_position - global_position
		away.y = 0.0
		var door := global_position + (away.normalized() if away.length() > 0.01 else Vector3.FORWARD) * (radius * GameConfig.SQUARE_CORNER + DOOR_GAP)
		var order := Command.move_to(door, true)
		_before[unit.get_instance_id()] = ai.queue.duplicate()
		_calls[unit.get_instance_id()] = order
		ai.command(order)
		_called.append(unit)


func release_all() -> void:
	var index := 0
	for unit: Unit in garrison:
		if not is_instance_valid(unit):
			continue
		var spot := spawn_point(index)
		index += 1
		unit.leave_garrison(Vector3(spot.x, WorldMap.height(spot.x, spot.z), spot.z))
		_restore(unit)
	for unit: Unit in _called:
		if is_instance_valid(unit):
			_restore(unit)
	garrison.clear()
	_called.clear()
	_calls.clear()
	_before.clear()


func _restore(unit: Unit) -> void:
	var ai := unit.controller as AIController
	if ai == null:
		return
	var previous: Array = _before.get(unit.get_instance_id(), [])
	ai.queue.assign(previous)


func _gather_in() -> void:
	for unit: Unit in _called.duplicate():
		var id := unit.get_instance_id() if is_instance_valid(unit) else 0
		var ai := unit.controller as AIController if is_instance_valid(unit) else null
		if ai == null or not unit.is_targetable() or (ai.current() != null and ai.current() != _calls.get(id)):
			_called.erase(unit)
			_calls.erase(id)
			_before.erase(id)
			continue
		var gap := unit.global_position - global_position
		gap.y = 0.0
		if gap.length() <= radius * GameConfig.SQUARE_CORNER + ENTER_REACH:
			_called.erase(unit)
			_calls.erase(id)
			ai.queue.clear()
			unit.enter_garrison(self)
			garrison.append(unit)


func needs_repair() -> bool:
	return is_complete() and not dying and hp > 0.0 and hp < max_hp - 0.01


func needs_work() -> bool:
	return not is_complete() or needs_repair()


func repair(points: float) -> void:
	if not needs_repair():
		return
	hp = minf(max_hp, hp + points * Economy.speed_factor(player) / build_points * max_hp * REPAIR_SHARE)
	visual.set_health(hp / maxf(max_hp, 1.0))


func percent() -> float:
	return progress / build_points * 100.0


func add_build(points: float) -> void:
	if is_complete():
		return
	var before := progress
	progress = minf(progress + points * Economy.speed_factor(player), build_points)
	hp = minf(max_hp, hp + (progress - before) / build_points * max_hp * (1.0 - FOUNDATION_HP_FACTOR))
	visual.set_progress(percent())
	if is_complete():
		hp = max_hp
		_open_field()
		completed.emit(self)
		Economy.wonder_built(self)
		_spawn_on_complete()
		HomeCity.add_xp(player, float(Techs.proto(player, unit_name).get("buildbounty", 0.0)) * (Modes.current.bounty_factor(player) if Modes.current else 1.0))


func _spawn_on_complete() -> void:
	if puppet:
		return
	for action: Dictionary in Techs.tactic_actions(unit_name, "Spawn"):
		var action_name := Techs._text(action.get("name"))
		if not Techs.action_enabled(player, unit_name, action_name):
			continue
		var rate: Variant = action.get("rate")
		var spawned := str(rate.get("@type", "")) if rate is Dictionary else ""
		var count := maxi(roundi(float(rate.get("#text", 1.0))), 1) if rate is Dictionary else 1
		if spawned == "" or AssetCache.unit(spawned).is_empty():
			continue
		for index in count:
			if Economy.limit_problem(player, spawned) == "":
				trained.emit(self, spawned)


static func makes_field(name_in_cache: String) -> bool:
	var proto: Dictionary = AssetCache.unit(name_in_cache).get("proto", {})
	var unit_types: Variant = proto.get("unittype", [])
	var listed: Array = unit_types if unit_types is Array else [unit_types]
	return (proto.get("initialresource") != null or Modes.is_dance_building(name_in_cache)) and listed.has("Resource")


func _open_field() -> void:
	if field_site or not makes_field(unit_name):
		return
	field_site = FieldSite.new()
	field_site.name = "Field"
	add_child(field_site)
	field_site.attach_to(self)


static func is_tech_entry(entry: String) -> bool:
	return entry.begins_with(Techs.PREFIX)


static func tech_of(entry: String) -> String:
	return entry.substr(Techs.PREFIX.length())


func batch(trained_name: String) -> int:
	return 1 if is_tech_entry(trained_name) else Techs.batch_size(player, unit_name, entry_name(trained_name))


static func entry_name(entry: String) -> String:
	return entry.get_slice(STACK_MARK, 0) if entry.contains(STACK_MARK) else entry


static func entry_stack(entry: String) -> int:
	return maxi(int(entry.get_slice(STACK_MARK, 1)), 1) if entry.contains(STACK_MARK) else 1


func entry_units(entry: String) -> int:
	return batch(entry) * entry_stack(entry)


func queued_units() -> int:
	var total := 0
	for entry: String in queue:
		total += entry_units(entry)
	return total


func train_cost(trained_name: String) -> Dictionary:
	if is_tech_entry(trained_name):
		return Techs.cost(player, tech_of(trained_name))
	var single := Economy.price(player, trained_name)
	var count := batch(trained_name)
	if count == 1:
		return single
	var total := {}
	for kind: String in single:
		total[kind] = float(single[kind]) * count
	return total


func train_time(trained_name: String) -> float:
	if is_tech_entry(trained_name):
		return Techs.points(player, tech_of(trained_name))
	var single := maxf(float(Techs.proto(player, entry_name(trained_name)).get("trainpoints", 20.0)), 1.0)
	var stack := entry_stack(trained_name)
	return single if stack <= 1 else single * stack * STACK_TIME_SHARE


func queued_count(trained_name: String) -> int:
	var total := 0
	for entry: String in queue:
		if entry_name(entry) == trained_name:
			total += entry_units(entry)
	return total


func apply_state(health: float, built: float, elapsed: float, queued: Array, maintained := 0.0) -> void:
	if not is_equal_approx(health, hp) and is_complete() and health > 0.0:
		visual.set_health(health / maxf(max_hp, 1.0))
	hp = health
	train_elapsed = elapsed
	maintain_elapsed = maintained
	queue.clear()
	for entry: Variant in queued:
		queue.append(str(entry))
	if not is_equal_approx(built, progress):
		var was_complete := is_complete()
		progress = built
		visual.set_progress(percent())
		if is_complete() and not was_complete:
			_open_field()
			completed.emit(self)


func apply_event(kind: String, args: Array) -> void:
	match kind:
		"destroyed":
			if not dying:
				hp = 0.0
				_destroy()
		"defend_shot":
			show_shot(args[0], args[1], args[2])
		"option":
			set_meta(str(args[0]), str(args[1]))
			if str(args[0]) == GATHER_CHOICE:
				_apply_gather_choice()


func train(trained_name: String, stack := 1) -> String:
	stack = clampi(stack, 1, STACK_SIZE)
	if puppet:
		Net.request_train(self, trained_name, stack)
		return ""
	if not is_complete() or not trains.has(trained_name):
		return "cannot train here"
	var count := batch(trained_name) * stack
	if queued_units() + count > QUEUE_UNITS:
		return "the queue is full"
	var too_early := Economy.age_problem(player, trained_name)
	if too_early != "":
		return too_early
	var limited := Economy.limit_problem(player, trained_name, count)
	if limited != "":
		return limited
	var proto := Techs.proto(player, trained_name)
	var needed := int(float(proto.get("populationcount", 1))) * count
	if Economy.population(player) + needed > Economy.population_cap(player):
		return "build more houses (population %d/%d)" % [Economy.population(player), Economy.population_cap(player)]
	var price := _times(train_cost(trained_name), stack)
	if not Economy.spend(player, price):
		return "need %s" % Economy.missing(player, price)
	queue.append(trained_name if stack == 1 else "%s%s%d" % [trained_name, STACK_MARK, stack])
	Economy.invalidate_counts()
	return ""


static func _times(price: Dictionary, count: int) -> Dictionary:
	if count == 1:
		return price
	var total := {}
	for kind: String in price:
		total[kind] = float(price[kind]) * count
	return total


func techs_offered() -> Array[String]:
	var offered := Techs.offered_at(player, unit_name)
	if unit_name != TradeRoutes.POST:
		return offered
	var on_route := int(get_meta("socket_route", -1)) >= 0
	var tribe := Techs.tribe_techs(str(get_meta("socket_subciv", "")))
	var tribal := Techs.all_tribe_techs()
	var result: Array[String] = []
	if Techs.status(player, Victory.MONOPOLY_TECH) == "obtainable" and not Techs.is_active(player, Victory.MONOPOLY_TECH):
		result.append(Techs.canonical(Victory.MONOPOLY_TECH))
	for tech: String in offered:
		if Techs.upgrades_route(tech):
			if on_route:
				result.append(tech)
		elif not tribal.has(tech.to_lower()) or tribe.has(tech.to_lower()):
			result.append(tech)
	return result


func research(tech: String) -> String:
	if puppet:
		Net.request_research(self, tech)
		return ""
	if not is_complete() or not techs_offered().has(Techs.canonical(tech)):
		return "cannot be researched here"
	if queued_units() >= QUEUE_UNITS:
		return "the queue is full"
	var reason := Techs.problem(player, tech)
	if reason != "":
		return reason
	var price := Techs.cost(player, tech)
	if not Economy.spend(player, price):
		return "need %s" % Economy.missing(player, price)
	queue.append(Techs.PREFIX + Techs.canonical(tech))
	return ""


func cancel_last() -> void:
	if puppet:
		Net.request_cancel(self)
		return
	if queue.is_empty():
		return
	var name_removed: String = queue.pop_back()
	Economy.refund(player, _times(train_cost(entry_name(name_removed)), entry_stack(name_removed)))
	if queue.is_empty():
		train_elapsed = 0.0


func cancel_all() -> void:
	if puppet:
		Net.request_cancel_all(self)
		return
	while not queue.is_empty():
		cancel_last()


func queued_population() -> int:
	var total := 0
	for queued: String in queue:
		if not is_tech_entry(queued):
			total += int(float(Techs.proto(player, entry_name(queued)).get("populationcount", 1))) * entry_units(queued)
	return total


func train_fraction() -> float:
	return train_elapsed / train_time(queue[0]) if not queue.is_empty() else 0.0


func spawn_point(index := 0) -> Vector3:
	var forward := exit_direction()
	var side := Vector3(-forward.z, 0.0, forward.x)
	return global_position + forward * (radius + GameConfig.SPAWN_GAP + floori(index / 5.0) * GameConfig.FORMATION_SPACING) + side * (index % 5 - 2) * GameConfig.FORMATION_SPACING


func exit_direction() -> Vector3:
	var now := Time.get_ticks_msec()
	if _exit_checked >= 0 and now - _exit_checked < EXIT_RECHECK_MS:
		return _exit_dir
	var front := -global_basis.z
	front.y = 0.0
	front = front.normalized() if front.length() > 0.001 else Vector3.FORWARD
	_exit_dir = front
	if not is_inside_tree():
		return _exit_dir
	_exit_checked = now
	var best := INF
	for turn: float in EXIT_TURNS:
		var direction := front.rotated(Vector3.UP, deg_to_rad(turn))
		var trouble := _exit_trouble(direction)
		if trouble < best:
			best = trouble
			_exit_dir = direction
		if trouble <= 0.0:
			break
	return _exit_dir


func _exit_trouble(direction: Vector3) -> float:
	var map := get_world_3d().navigation_map
	var space := get_world_3d().direct_space_state
	var side := Vector3(-direction.z, 0.0, direction.x)
	var out := radius + GameConfig.SPAWN_GAP
	var trouble := 0.0
	var mapped := _synced_maps.has(map)
	var probe := SphereShape3D.new()
	probe.radius = EXIT_PROBE_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.exclude = [get_rid(), footprint.get_rid()]
	for slot: int in [-2, 0, 2]:
		var spot := global_position + direction * out + side * slot * GameConfig.FORMATION_SPACING
		spot.y = WorldMap.height(spot.x, spot.z)
		if WorldMap.is_water(spot.x, spot.z):
			trouble += 4.0
		if mapped:
			var closest := NavigationServer3D.map_get_closest_point(map, spot)
			trouble += maxf(Vector2(closest.x - spot.x, closest.z - spot.z).length() - EXIT_NAV_SLACK, 0.0)
		query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * EXIT_PROBE_HEIGHT)
		for hit: Dictionary in space.intersect_shape(query, 4):
			if hit.get("collider") is StaticBody3D:
				trouble += 2.0
				break
	if not mapped:
		return trouble if trouble > EXIT_NAV_SLACK else 0.0
	var from := global_position + direction * out
	var goal := NavigationServer3D.map_get_closest_point(map, global_position + direction * (out + EXIT_RUN))
	var path := NavigationServer3D.map_get_path(map, from, goal, true)
	if path.is_empty():
		return trouble + EXIT_RUN
	var walked := 0.0
	for index in range(1, path.size()):
		walked += path[index - 1].distance_to(path[index])
	trouble += Vector2(path[path.size() - 1].x - goal.x, path[path.size() - 1].z - goal.z).length()
	trouble += maxf(walked - EXIT_RUN * EXIT_DETOUR, 0.0)
	return trouble if trouble > EXIT_NAV_SLACK else 0.0


func set_selected(value: bool) -> void:
	selected = value
	visual.set_selected(value, GameConfig.player_color(player), radius * 1.35)


func _physics_process(delta: float) -> void:
	if dying or puppet or not is_complete():
		return
	if ranged_damage > 0.0:
		_defend(delta)
	for kind: String in autogather:
		Economy.add(player, kind, float(autogather[kind]) * delta * Economy.speed_factor(player))
	if heal_rate > 0.0 and heal_range > 0.0:
		_heal_area(delta)
	_maintain(delta)
	if not _called.is_empty():
		_gather_in()
	if queue.is_empty():
		return
	train_elapsed += delta * Economy.speed_factor(player) * (Modes.current.train_factor(player) if Modes.current else 1.0)
	if train_elapsed >= train_time(queue[0]):
		train_elapsed = 0.0
		var finished: String = queue.pop_front()
		if is_tech_entry(finished):
			Techs.activate(player, tech_of(finished))
			Net.world_event("tech", [player, tech_of(finished)])
			_route_upgrade(tech_of(finished))
			researched_here.emit(self, tech_of(finished))
		else:
			for index in entry_units(finished):
				trained.emit(self, entry_name(finished))


func _heal_area(delta: float) -> void:
	_heal_wait -= delta
	if _heal_wait > 0.0:
		return
	_heal_wait += HEAL_INTERVAL
	for node in get_tree().get_nodes_in_group("units"):
		var patient := node as Unit
		if patient == null or patient.life != Unit.Life.ALIVE or patient.player <= 0 or GameConfig.is_enemy(player, patient.player):
			continue
		if not patient.unit_types.has(Unit.HEALED_TYPE) or patient.hp >= patient.max_hp:
			continue
		if patient.global_position.distance_to(global_position) <= heal_range + radius:
			patient.hp = minf(patient.max_hp, patient.hp + heal_rate * HEAL_INTERVAL)


func _route_upgrade(tech: String) -> void:
	if TradeRoutes.current == null:
		return
	for effect: Dictionary in Techs.entry(tech).get("effects", []):
		if str(effect.get("subtype", "")).to_lower() == "upgradetraderoute":
			TradeRoutes.current.upgrade_at(self, int(float(effect.get("amount", 1.0))))


func maintained_unit() -> String:
	if _maintain_check > 0.0:
		return _maintained
	_maintain_check = 1.0
	_maintained = ""
	var in_mode := {}
	if Modes.has_modes(unit_name):
		for listed: Dictionary in tactic_entry().get("actions", []):
			in_mode[Techs._text(listed.get("name")).to_lower()] = true
	for action: Dictionary in Techs.tactic_actions(unit_name, "Maintain"):
		if Modes.has_modes(unit_name) and not in_mode.has(Techs._text(action.get("name")).to_lower()):
			continue
		var rate: Variant = action.get("rate")
		var spawned := str(rate.get("@type", "")) if rate is Dictionary else ""
		if spawned == "" or AssetCache.unit(spawned).is_empty():
			continue
		var action_name := Techs._text(action.get("name"))
		var forced := Techs.action_override(player, unit_name, action_name)
		var allowed := forced == 1 or (forced == -1 and Techs.action_enabled(player, unit_name, action_name) and Techs.is_enabled(player, spawned) == 1)
		if allowed:
			_maintained = spawned
			break
	return _maintained


func maintain_fraction() -> float:
	var spawned := maintained_unit()
	return maintain_elapsed / train_time(spawned) if spawned != "" else 0.0


func _maintain(delta: float) -> void:
	_maintain_check -= delta
	var spawned := maintained_unit()
	if spawned == "":
		return
	if Economy.limit_problem(player, spawned) != "":
		maintain_elapsed = 0.0
		return
	var needed := int(float(Techs.proto(player, spawned).get("populationcount", 1)))
	if Economy.population(player) + needed > Economy.population_cap(player):
		return
	maintain_elapsed += delta * Economy.speed_factor(player) * (Modes.current.train_factor(player) if Modes.current else 1.0)
	if maintain_elapsed >= train_time(spawned):
		maintain_elapsed = 0.0
		trained.emit(self, spawned)


func _defend(delta: float) -> void:
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if manned:
		return
	_scan -= delta
	if _scan <= 0.0:
		_scan = GameConfig.BUILDING_SCAN_INTERVAL
		_defend_target = _nearest_enemy()
	if _defend_target == null or _fire_cooldown > 0.0:
		return
	if not is_instance_valid(_defend_target) or not _defend_target.is_targetable():
		_defend_target = null
		return
	if _defend_target.global_position.distance_to(global_position) - radius > ranged_reach:
		return
	_fire_cooldown = ranged_rate
	var multiplier := 1.0
	for entry: String in _defend_target.unit_types:
		multiplier *= float(ranged_bonus.get(entry, 1.0))
	var origin := launch_point(_defend_target.chest_position())
	var direction := (_defend_target.chest_position() - origin).normalized()
	show_shot(origin, direction, _defend_target.chest_position())
	Net.unit_event(self, "defend_shot", [origin, direction, _defend_target.chest_position()])
	_defend_target.take_damage(ranged_damage * multiplier, "Ranged", self)


func perch_kind() -> String:
	if not is_complete() or dying or not is_targetable():
		return ""
	var lowered := unit_name.to_lower()
	if not Techs.types_of(unit_name).has(Economy.WONDER_TYPE) and TOWER_WORDS.any(func(word: String) -> bool: return lowered.contains(word)):
		return PERCH_TOWER
	if Placement.is_wall(unit_name) and absf(Placement.footprint(unit_name) - Placement.footprint_depth(unit_name)) < 0.01:
		return PERCH_POST
	return ""


func perch_point() -> Vector3:
	if perch_kind() == PERCH_TOWER:
		return global_position + Vector3.UP * height * TOWER_PLATFORM
	return global_position + Vector3.UP * top


func can_man() -> bool:
	return perch_kind() == PERCH_TOWER and ranged_damage > 0.0 and ranged_reach > 0.0


func reload_left() -> float:
	return _fire_cooldown


func manual_fire(point: Vector3) -> bool:
	if _fire_cooldown > 0.0 or not is_targetable():
		return false
	_fire_cooldown = ranged_rate
	var victim: Unit = null
	var best := MANUAL_AIM_REACH
	for node in get_tree().get_nodes_in_group("units"):
		var other := node as Unit
		if other and other.is_targetable() and GameConfig.is_enemy(player, other.player):
			var distance := other.global_position.distance_to(point)
			if distance < best:
				best = distance
				victim = other
	var end := victim.chest_position() if victim else point
	if victim and victim.global_position.distance_to(global_position) - radius > ranged_reach:
		victim = null
	var origin := launch_point(end)
	var direction := (end - origin).normalized()
	show_shot(origin, direction, end)
	Net.unit_event(self, "defend_shot", [origin, direction, end])
	if victim:
		var multiplier := 1.0
		for entry: String in victim.unit_types:
			multiplier *= float(ranged_bonus.get(entry, 1.0))
		victim.take_damage(ranged_damage * multiplier, "Ranged", self)
	return true


func command_shot(target: Node3D) -> void:
	if target is Unit and is_instance_valid(target) and GameConfig.is_enemy(player, (target as Unit).player):
		_defend_target = target as Unit
		_scan = GameConfig.BUILDING_SCAN_INTERVAL


func launch_point(target: Vector3) -> Vector3:
	var fallback := global_position + Vector3.UP * height * 0.7
	if visual == null or visual.model == null:
		return fallback
	var skeletons := visual.model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return fallback
	var skeleton := skeletons[0] as Skeleton3D
	var best := fallback
	var best_distance := INF
	for bone in skeleton.get_bone_count():
		if not skeleton.get_bone_name(bone).to_lower().contains(LAUNCH_WORD):
			continue
		var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
		var distance := at.distance_squared_to(target)
		if distance < best_distance:
			best = at
			best_distance = distance
	return best


func show_shot(origin: Vector3, direction: Vector3, end: Vector3) -> void:
	var scene := get_tree().current_scene
	var aim := Basis.looking_at(direction, Vector3.UP) if absf(direction.normalized().dot(Vector3.UP)) < 0.99 else Basis.IDENTITY
	if not AoeParticles.play_set(scene, UnitVisual.MUSKET_SET, Transform3D(aim, origin)):
		Effects.muzzle(scene, origin, direction)
	if not AoeParticles.play_impact(scene, "gun", end, "flesh"):
		Effects.impact(scene, end, true)
	if not Sfx.play_at(_shot_sound(), origin):
		Sfx.play_at("MusketShot", origin)
	Sfx.play_at(AssetCache.impact_set("gun", "flesh"), end)


func _shot_sound() -> String:
	var proto_set := ""
	var anims: Dictionary = {}
	var scope: Dictionary = visual.active_scope() if visual else {}
	anims = scope.get("anims", {})
	for variant: Dictionary in anims.get("RangedAttack", {}).get("variants", []):
		for tag: Dictionary in variant.get("tags", []):
			if str(tag.get("type", "")) == "SpecificSoundSet" and str(tag.get("set", "")) != "":
				proto_set = str(tag["set"])
	return proto_set if proto_set != "" else "MusketShot"


func _nearest_enemy() -> Unit:
	var best: Unit = null
	var best_distance := ranged_reach + radius
	for node in get_tree().get_nodes_in_group("units"):
		var other := node as Unit
		if other == null or not GameConfig.is_enemy(player, other.player) or not other.is_targetable():
			continue
		var distance := other.global_position.distance_to(global_position)
		if distance <= best_distance:
			best = other
			best_distance = distance
	return best

