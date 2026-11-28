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
const LAUNCH_WORD := "launchpoint"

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
var autogather: Dictionary = {}
var maintain_elapsed := 0.0
var _maintain_check := 0.0
var _maintained := ""


func setup(name_in_cache: String, owner_player: int, complete: bool) -> bool:
	unit_name = name_in_cache
	player = owner_player
	visual = ObjectVisual.new()
	visual.name = "Visual"
	visual.animate = true
	add_child(visual)
	if not visual.build(unit_name, player, 100.0):
		return false
	var proto := Techs.proto(player, unit_name)
	radius = float(proto.get("obstructionradiusx", 2.0)) * GameConfig.AOE3_UNIT_SCALE
	_read_stats(proto)
	height = maxf(visual.bounds().size.y, MIN_HEIGHT)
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
		elif action_name.to_lower().begins_with("autogather") and autogather.is_empty():
			for rate: Variant in _list(action.get("rate", [])):
				if rate is Dictionary and Economy.KINDS.has(str(rate.get("@type", ""))) and float(rate.get("#text", 0.0)) > 0.0:
					autogather[str(rate["@type"])] = float(rate["#text"])


func refresh_from_techs() -> void:
	if visual == null or dying:
		return
	var share := hp / maxf(max_hp, 1.0)
	var built_share := progress / maxf(build_points, 0.1)
	_read_stats(Techs.proto(player, unit_name))
	hp = max_hp * share
	progress = build_points * built_share
	_maintain_check = 0.0
	if visual.refresh_tech(unit_name):
		height = maxf(visual.bounds().size.y, MIN_HEIGHT)


static func _list(value: Variant) -> Array:
	if value is Array:
		return value
	return [] if value == null or (value is String and value == "") else [value]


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
		var killer := int(source.get("player")) if source and is_instance_valid(source) and source.get("player") != null else 0
		if killer > 0 and GameConfig.is_enemy(killer, player):
			HomeCity.add_xp(killer, float(Techs.proto(player, unit_name).get("bounty", 0.0)))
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
		_spawn_on_complete()
		HomeCity.add_xp(player, float(Techs.proto(player, unit_name).get("buildbounty", 0.0)))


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
	return proto.get("initialresource") != null and listed.has("Resource")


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
	return 1 if is_tech_entry(trained_name) else Techs.batch_size(player, unit_name, trained_name)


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
	return maxf(float(Techs.proto(player, trained_name).get("trainpoints", 20.0)), 1.0)


func queued_count(trained_name: String) -> int:
	var total := 0
	for entry: String in queue:
		if entry == trained_name:
			total += batch(entry)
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
	var count := batch(trained_name)
	var limited := Economy.limit_problem(player, trained_name, count)
	if limited != "":
		return limited
	var proto := Techs.proto(player, trained_name)
	var needed := int(float(proto.get("populationcount", 1))) * count
	if Economy.population(player) + needed > Economy.population_cap(player):
		return "build more houses (population %d/%d)" % [Economy.population(player), Economy.population_cap(player)]
	var price := train_cost(trained_name)
	if not Economy.spend(player, price):
		return "need %s" % Economy.missing(player, price)
	queue.append(trained_name)
	Economy.invalidate_counts()
	return ""


func techs_offered() -> Array[String]:
	var offered := Techs.offered_at(player, unit_name)
	if unit_name != TradeRoutes.POST:
		return offered
	var on_route := int(get_meta("socket_route", -1)) >= 0
	var tribe := Techs.tribe_techs(str(get_meta("socket_subciv", "")))
	var tribal := Techs.all_tribe_techs()
	var result: Array[String] = []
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
	if queue.size() >= QUEUE_LIMIT:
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
	Economy.refund(player, train_cost(name_removed))
	if queue.is_empty():
		train_elapsed = 0.0


func queued_population() -> int:
	var total := 0
	for queued: String in queue:
		if not is_tech_entry(queued):
			total += int(float(Techs.proto(player, queued).get("populationcount", 1))) * batch(queued)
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
	if dying or puppet or not is_complete():
		return
	if ranged_damage > 0.0:
		_defend(delta)
	for kind: String in autogather:
		Economy.add(player, kind, float(autogather[kind]) * delta * Economy.speed_factor(player))
	_maintain(delta)
	if queue.is_empty():
		return
	train_elapsed += delta * Economy.speed_factor(player)
	if train_elapsed >= train_time(queue[0]):
		train_elapsed = 0.0
		var finished: String = queue.pop_front()
		if is_tech_entry(finished):
			Techs.activate(player, tech_of(finished))
			Net.world_event("tech", [player, tech_of(finished)])
			_route_upgrade(tech_of(finished))
		else:
			for index in batch(finished):
				trained.emit(self, finished)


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
	for action: Dictionary in Techs.tactic_actions(unit_name, "Maintain"):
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
	maintain_elapsed += delta * Economy.speed_factor(player)
	if maintain_elapsed >= train_time(spawned):
		maintain_elapsed = 0.0
		trained.emit(self, spawned)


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
	var origin := launch_point(_defend_target.chest_position())
	var direction := (_defend_target.chest_position() - origin).normalized()
	show_shot(origin, direction, _defend_target.chest_position())
	Net.unit_event(self, "defend_shot", [origin, direction, _defend_target.chest_position()])
	_defend_target.take_damage(ranged_damage * multiplier, "Ranged", self)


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

