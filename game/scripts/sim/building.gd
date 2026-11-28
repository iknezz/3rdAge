class_name Building
extends StaticBody3D

signal completed(building: Building)
signal trained(building: Building, unit_name: String)
signal destroyed(building: Building)
signal damaged(building: Building, amount: float, source: Node)

const MIN_HEIGHT := 2.0
const QUEUE_LIMIT := 5
const FOUNDATION_HP_FACTOR := 0.1
const RUBBLE_SECONDS := 2.0
const RUBBLE_SINK := 0.4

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
var trains: Array[String] = []
var queue: Array[String] = []
var train_elapsed := 0.0
var visual: ObjectVisual = null
var selected := false
var dying := false
var height := MIN_HEIGHT
var armor: Dictionary = {}
var ranged_damage := 0.0
var ranged_reach := 0.0
var ranged_rate := 3.0
var ranged_bonus: Dictionary = {}
var _fire_cooldown := 0.0
var _scan := 0.0
var _defend_target: Unit = null
var field_site: FieldSite = null
var puppet := false


func setup(name_in_cache: String, owner_player: int, complete: bool) -> bool:
	unit_name = name_in_cache
	player = owner_player
	visual = ObjectVisual.new()
	visual.name = "Visual"
	visual.animate = true
	add_child(visual)
	if not visual.build(unit_name, player, 100.0):
		return false
	var proto: Dictionary = visual.manifest.get("proto", {})
	display_name = str(visual.manifest.get("display_name", unit_name))
	max_hp = float(proto.get("maxhitpoints", max_hp))
	build_points = maxf(float(proto.get("buildpoints", build_points)), 0.1)
	pop_cap = int(float(proto.get("populationcapaddition", 0)))
	cost = Economy.cost_of(proto)
	radius = float(proto.get("obstructionradiusx", 2.0)) * GameConfig.AOE3_UNIT_SCALE
	var listed: Variant = proto.get("train", [])
	var allowed := Economy.trainable_for(player)
	for entry: Variant in (listed if listed is Array else [listed]):
		var trained_name := str(entry.get("#text", "")) if entry is Dictionary else str(entry)
		if allowed.has(trained_name) and not Economy.NOT_TRAINED.has(trained_name) and not trains.has(trained_name):
			trains.append(trained_name)
	height = maxf(visual.bounds().size.y, MIN_HEIGHT)
	var armor_entries: Variant = proto.get("armor", [])
	for entry: Variant in (armor_entries if armor_entries is Array else [armor_entries]):
		if entry is Dictionary and entry.has("@type"):
			armor[str(entry["@type"]).to_lower()] = float(entry.get("@value", 0.0))
	var actions: Variant = proto.get("protoaction", [])
	for action: Variant in (actions if actions is Array else [actions]):
		if action is Dictionary and str(action.get("name", "")) == "RangedAttack":
			ranged_damage = float(action.get("damage", 0.0))
			ranged_reach = float(action.get("maxrange", 0.0)) * GameConfig.AOE3_UNIT_SCALE
			ranged_rate = maxf(float(action.get("rof", 3.0)), 0.5)
			var bonuses: Variant = action.get("damagebonus", [])
			for bonus: Variant in (bonuses if bonuses is Array else [bonuses]):
				if bonus is Dictionary and bonus.has("@type"):
					ranged_bonus[str(bonus["@type"])] = float(bonus.get("#text", 1.0))
	progress = build_points if complete else 0.0
	hp = max_hp if complete else max_hp * FOUNDATION_HP_FACTOR
	visual.set_progress(percent())
	if makes_field(unit_name):
		visual.show_ground()
	collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
	collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(radius * 2.0, height, radius * 2.0)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height * 0.5
	add_child(collider)
	add_to_group("buildings")
	add_to_group(GameConfig.NAVIGATION_GROUP)
	if is_complete():
		_open_field()
	return true


func is_targetable() -> bool:
	return not dying and hp > 0.0


func chest_position() -> Vector3:
	return global_position + Vector3.UP * GameConfig.BUILDING_AIM_HEIGHT


func take_damage(amount: float, damage_type: String, source: Node) -> void:
	if not is_targetable():
		return
	var resisted := amount * (1.0 - clampf(float(armor.get(damage_type.to_lower(), 0.0)), 0.0, 0.95))
	hp = maxf(0.0, hp - resisted)
	if hp > 0.0 and is_complete():
		visual.set_health(hp / maxf(max_hp, 1.0))
	damaged.emit(self, resisted, source)
	if hp <= 0.0:
		_destroy()


func _destroy() -> void:
	dying = true
	Net.unit_event(self, "destroyed")
	queue.clear()
	if selected:
		set_selected(false)
	remove_from_group("buildings")
	remove_from_group(GameConfig.NAVIGATION_GROUP)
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


func is_complete() -> bool:
	return progress >= build_points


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


static func makes_field(name_in_cache: String) -> bool:
	var proto: Dictionary = AssetCache.unit(name_in_cache).get("proto", {})
	var unit_types: Variant = proto.get("unittype", [])
	var listed: Array = unit_types if unit_types is Array else [unit_types]
	return proto.get("initialresource") != null and listed.has("Resource")


func _open_field() -> void:
	if field_site or not makes_field(unit_name):
		return
	field_site = FieldSite.new()
	field_site.name = "Field"
	add_child(field_site)
	field_site.attach_to(self)


func train_cost(trained_name: String) -> Dictionary:
	return Economy.cost_of(AssetCache.unit(trained_name).get("proto", {}))


func train_time(trained_name: String) -> float:
	return maxf(float(AssetCache.unit(trained_name).get("proto", {}).get("trainpoints", 20.0)), 1.0)


func apply_state(health: float, built: float, elapsed: float, queued: Array) -> void:
	if not is_equal_approx(health, hp) and is_complete() and health > 0.0:
		visual.set_health(health / maxf(max_hp, 1.0))
	hp = health
	train_elapsed = elapsed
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
			var scene := get_tree().current_scene
			Effects.muzzle(scene, args[0], args[1])
			Effects.impact(scene, args[2], true)
			Sfx.play_at("MusketShot", args[0])


func train(trained_name: String) -> String:
	if puppet:
		Net.request_train(self, trained_name)
		return ""
	if not is_complete() or not trains.has(trained_name):
		return "cannot train here"
	if queue.size() >= QUEUE_LIMIT:
		return "the queue is full"
	var too_early := Economy.age_problem(player, trained_name)
	if too_early != "":
		return too_early
	var proto: Dictionary = AssetCache.unit(trained_name).get("proto", {})
	var needed := int(float(proto.get("populationcount", 1)))
	if Economy.population(player) + needed > Economy.population_cap(player):
		return "build more houses (population %d/%d)" % [Economy.population(player), Economy.population_cap(player)]
	var price := train_cost(trained_name)
	if not Economy.spend(player, price):
		return "need %s" % Economy.missing(player, price)
	queue.append(trained_name)
	return ""


func cancel_last() -> void:
	if puppet:
		Net.request_cancel(self)
		return
	if queue.is_empty():
		return
	var name_removed: String = queue.pop_back()
	Economy.refund(player, train_cost(name_removed))
	if queue.is_empty():
		train_elapsed = 0.0


func queued_population() -> int:
	var total := 0
	for queued: String in queue:
		total += int(float(AssetCache.unit(queued).get("proto", {}).get("populationcount", 1)))
	return total


func train_fraction() -> float:
	return train_elapsed / train_time(queue[0]) if not queue.is_empty() else 0.0


func spawn_point(index := 0) -> Vector3:
	var forward := -global_basis.z
	var side := global_basis.x
	return global_position + forward * (radius + GameConfig.SPAWN_GAP) + side * (index % 5 - 2) * GameConfig.FORMATION_SPACING


func set_selected(value: bool) -> void:
	selected = value
	visual.set_selected(value, GameConfig.player_color(player), radius * 1.35)


func _physics_process(delta: float) -> void:
	if dying or puppet:
		return
	if ranged_damage > 0.0 and is_complete():
		_defend(delta)
	if queue.is_empty() or not is_complete():
		return
	train_elapsed += delta * Economy.speed_factor(player)
	if train_elapsed >= train_time(queue[0]):
		train_elapsed = 0.0
		var finished: String = queue.pop_front()
		trained.emit(self, finished)


func _defend(delta: float) -> void:
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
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
	var origin := global_position + Vector3.UP * height * 0.7
	var direction := (_defend_target.chest_position() - origin).normalized()
	var scene := get_tree().current_scene
	Effects.muzzle(scene, origin, direction)
	Effects.impact(scene, _defend_target.chest_position(), true)
	Sfx.play_at("MusketShot", origin)
	Net.unit_event(self, "defend_shot", [origin, direction, _defend_target.chest_position()])
	_defend_target.take_damage(ranged_damage * multiplier, "Ranged", self)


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

