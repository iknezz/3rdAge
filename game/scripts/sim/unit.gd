class_name Unit
extends CharacterBody3D

enum Life { ALIVE, KNOCKED_OUT, RECOVERING, DEAD }

signal damaged(amount: float, source: Node)
signal died(unit: Unit)
signal knocked_out(unit: Unit)
signal revived(unit: Unit)

const ACCELERATION := 30.0
const DODGE_TECH := "YPDodge"
const DODGE_POWER := "ypPowerDodge"
const DODGE_FLASH := 0.3
const Celebration := preload("res://scripts/sim/celebration.gd")
const CHEER_STILL_SPEED := 0.5
const MOVE_STRIDE := 2
const CROWD_STRIDES: Array[int] = [2, 3, 4]
const CROWD_SIZES: Array[int] = [100, 200]
const IDLE_STRIDE_EXTRA := 2
static var _crowd_frame := -1
static var _crowd_stride := 2
const TURN_DONE := 0.002
const TURN_RATE := 10.0
const DEEP_WATER_LOOKAHEAD := 0.8
const CAPSULE_RADIUS := 0.35
const CAPSULE_HEIGHT := 1.8
const FALLBACK_SPEED := 4.5
const FALLBACK_HITPOINTS := 100.0
const AVOIDANCE_RADIUS := 0.45
const AVOIDANCE_NEIGHBOR_DISTANCE := 6.0
const AVOIDANCE_MAX_NEIGHBORS := 12
const AVOIDANCE_TIME_HORIZON := 1.0
const FACE_MIN_SPEED := 0.3
const IDLE_NUDGE_FACTOR := 0.5
const NUDGE_FACE_SPEED := 0.35
const BACKING_DOT := -0.2
const BUSY_SPEED_FACTOR := 0.25
const CARD_BUILD_ACTION := "Build"
const CARD_BUILD_TYPE := "building"
const CARD_BUILD_RATE := 1.0
const TRAIN_QUEUE_UNITS := 10
const TRAINED_BUILDING_TYPE := "building"
const RELOAD_SPEED_FACTOR := 0.6
const REVIVE_CHECK_INTERVAL := 0.5
const CHEST_HEIGHT := 1.2
const PUPPET_FOLLOW := 14.0
const PUPPET_SNAP := 6.0
const NAVAL_ACCELERATION := 2.5
const HULL_PUSH_SPEED := 3.0
const HULL_TOLERANCE := 0.001
const DETOUR_COOLDOWN := 1.0
const DEPLOY_FALLBACK := 1.5
const MAKE_WAY_MARGIN := 3.0
const HULL_WIDTH_SHARE := 0.42
const HULL_MIN_HALF_WIDTH := 0.8
const HEAL_ACTION := "Heal"
const HUNT_ACTION := "Hunting"
const HUNTED_TYPE := "Huntable"
const HUNT_HIT_SHARE := 0.45
const HUNT_FALLBACK := 0.6
const STACK_NORMAL := 0.7
const LEAD_DECAY := 4.0
const STACK_GAP := 0.1
const HEALED_TYPE := "LogicalTypeHealed"
const FALLBACK_HEAL_RANGE := 12.0

static var _dodge_rof: Dictionary = {}
var unit_name := "Explorer"
var title := ""
var perch: Building = null
var manning := false
var perch_point := Vector3.ZERO
const PERCH_STEP_OFF := 1.5
const PERCH_AIM_REACH := 4.0
const SPAWN_DROP := 0.3
const FALL_RESCUE := 1.5
const WATER_CHECK := 0.5
const SHORE_GAP := 2.0
const DRY_SEARCH := 80.0
const DRY_STEP := 2.0
const DRY_DIRECTIONS := 16
const DRY_PROBE := 0.6
const MAP_MARGIN := 2.0
var selectors: Dictionary = {}
var player := GameConfig.LOCAL_PLAYER
var is_hero := false:
	set(value):
		is_hero = value
		set_process(true)
var aggressive := true
var population := 0
var gather_rates: Dictionary = {}
var build_rate := 0.0
var build_rates: Dictionary = {}
var heal_rate := 0.0
var export_rate := 0.0
var critical_until := 0.0
var dodge_ready_at := 0.0
var heal_range := 0.0
var hunt_reach := 0.0
var garrisoned_in: Building = null
var _layer_outside := 0
var _water_check := 0.0
var _inside := false
var _hunt_site: ResourceSite = null
var _hunt_left := -1.0
var regen_rate := 0.0
var regen_idle := 0.0
var _since_hurt := 0.0
var _bounty_paid := false
var unit_types: Array[String] = []
var is_dummy := false
var selected := false
var controller: UnitController = null
var visual: UnitVisual = null
var agent: NavigationAgent3D = null
var combat := Combat.new()
var life: Life = Life.ALIVE
var hp := FALLBACK_HITPOINTS
var max_hp := FALLBACK_HITPOINTS
var armor: Dictionary = {}
var line_of_sight := 16.0 * GameConfig.AOE3_UNIT_SCALE
var life_timer := 0.0
var boost: Dictionary = {}
var _hp_boost := 1.0
const HP_BOOST_STEP := 0.0005
const SIEGE_DAMAGE := "siege"
const DANCE_RATE := 1.0
const CHARGE_STANCE := "charge"
const REST_SPEED := 0.05
const REPATH_MIN := 1.0
const BEELINE_REACH := 2.5
const REPATH_SHARE := 0.25
const REST_DELAY := 0.5
const REST_CHECK := 0.5
var _rest_time := 0.0
var _rest_check := 0.0
const FENCE_CHECK := 0.5
const FENCE_PROBE_HEIGHT := 0.5
const FENCE_CLEAR := 1.0
var _fence_check := 0.0
const NAV_FLOAT := 0.4
const WAYPOINT_OVERHEAD := 0.3
const UNSTICK_CHECK := 0.5
const UNSTICK_PROGRESS := 0.6
const UNSTICK_AFTER := 1.5
const UNSTICK_OFF_MESH := 0.4
const UNSTICK_OFF_HEIGHT := 1.5
const UNSTICK_PROBE := 0.3
const UNSTICK_AHEAD := 1.0
const UNSTICK_HOP := 3.0
const UNSTICK_ARRIVE := 0.1
const UNSTICK_MAX := 2.5
var _passed_waypoint := Vector3.INF
var _unstick_clock := 0.0
var _unstick_best := INF
var _unstick_from := Vector3.INF
var _blocked_time := 0.0
var _glide_to := Vector3.INF
var _glide_left := 0.0
var _glide_span := 0.0
const MAKE_WAY_TIME := 0.6
const MAKE_WAY_SPEED := 0.6
const MAKE_WAY_STILL := 0.3
var _make_way := Vector3.ZERO
var _make_way_left := 0.0
var stunned_left := 0.0
var _last_intent: UnitIntent = null
var _intent_wait := 0.0
var _intent_delta := 0.0
var _stride := 1
var _stride_delta := 0.0
var _phase := 0
var _coast := false
var _walled := false
var _turning := false
var _turn_to := 0.0
var _turn_rate := 0.0
const AI_INTENT_INTERVAL := 1.0 / 30.0
const FLASH_COLOR := Color(1.0, 0.95, 0.3)
var walk_speed := FALLBACK_SPEED * GameConfig.AOE3_UNIT_SCALE
var run_speed := FALLBACK_SPEED * GameConfig.AOE3_UNIT_SCALE
var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _safe_velocity := Vector3.ZERO
var _has_safe_velocity := false
var _revive_check := 0.0
var puppet := false:
	set(value):
		puppet = value
		set_process(true)
var _cheer_left := 0.0
var _aim_cleared := false
var trains: Array[String] = []
var train_queue: Array[String] = []
var train_elapsed := 0.0
var train_rate := 1.0
var naval := false
var ship_visual: ShipVisual = null
var naval_turn_rate := 0.45
var _ship_speed := 0.0
var hull_half_length := 0.0
var hull_half_width := 0.0
var hull_offset := 0.0
var _detour_cooldown := 0.0
var artillery := false
var deployed := false
var _deploy_left := 0.0
var _deploy_goal := false
var _capsule: CapsuleShape3D = null
var _net_position := Vector3.ZERO
var _net_yaw := 0.0
var _net_speed := 0.0
var _net_work := ""
var _net_aim := Vector3.ZERO
var _net_ready := false
var _lead := Vector3.ZERO
var _follow := Vector3.ZERO


func _ready() -> void:
	add_to_group("units")
	_phase = randi() % 12
	collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
	collision_mask = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
	var shape := CapsuleShape3D.new()
	_capsule = shape
	shape.radius = CAPSULE_RADIUS
	shape.height = CAPSULE_HEIGHT
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = CAPSULE_HEIGHT * 0.5
	add_child(collider)
	agent = NavigationAgent3D.new()
	agent.name = "Agent"
	agent.radius = AVOIDANCE_RADIUS
	agent.height = CAPSULE_HEIGHT
	agent.avoidance_enabled = true
	agent.neighbor_distance = AVOIDANCE_NEIGHBOR_DISTANCE
	agent.max_neighbors = AVOIDANCE_MAX_NEIGHBORS
	agent.time_horizon_agents = AVOIDANCE_TIME_HORIZON
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 0.3
	agent.path_height_offset = NAV_FLOAT
	add_child(agent)
	agent.velocity_computed.connect(_on_velocity_computed)
	if puppet:
		agent.avoidance_enabled = false
		_net_position = position
		_follow = position
		_net_yaw = rotation.y
	var manifest := AssetCache.unit(unit_name)
	var stats := Techs.manifest(player, unit_name)
	var upgrade := Techs.visual_tech(player, unit_name)
	if upgrade != "none":
		selectors = selectors.duplicate()
		selectors["Tech"] = upgrade
	visual = UnitVisual.new()
	add_child(visual)
	var built := false if manifest.has("stub") else visual.build(unit_name, selectors, player)
	if not manifest.is_empty():
		_read_proto(stats)
		combat.setup(self, stats)
		if naval and (combat.ranged != null or combat.long_range != null or combat.mortar != null):
			aggressive = true
	if built:
		combat.adopt_anims(visual.manifest.get("anims", {}))
		visual.prepare_combat(combat)
		if artillery:
			visual.prepare_artillery()
		visual.finish(walk_speed, run_speed)
		ObjectVisual.limit_distance(visual, UnitVisual.UNIT_DISTANCE)
	else:
		visual.queue_free()
		visual = null
		if naval:
			ship_visual = ShipVisual.new()
			ship_visual.name = "Ship"
			add_child(ship_visual)
			ship_visual.build(unit_name, player)
	if naval:
		agent.avoidance_enabled = false
		var footprint := float(manifest.get("proto", {}).get("obstructionradiusx", 2.0)) * GameConfig.AOE3_UNIT_SCALE
		_capsule.radius = clampf(footprint, 1.0, 4.0)
		_capsule.height = maxf(_capsule.radius * 2.0 + 0.5, 3.0)
		position.y = WorldMap.water_surface(position.x, position.z)
		_measure_hull()
		add_to_group("ships")
	agent.max_speed = run_speed * 1.2


func _read_proto(manifest: Dictionary) -> void:
	var proto: Dictionary = manifest.get("proto", {})
	unit_types.clear()
	gather_rates.clear()
	build_rate = 0.0
	build_rates.clear()
	heal_rate = 0.0
	export_rate = 0.0
	armor.clear()
	population = int(float(proto.get("populationcount", 0)))
	var listed_types: Variant = proto.get("unittype", [])
	for entry: Variant in (listed_types if listed_types is Array else [listed_types]):
		unit_types.append(str(entry))
	var actions: Variant = proto.get("protoaction", [])
	for action: Variant in (actions if actions is Array else [actions]):
		if not action is Dictionary:
			continue
		var rates: Variant = action.get("rate", [])
		for rate: Variant in (rates if rates is Array else [rates]):
			if not rate is Dictionary or not rate.has("@type") or rate.has("@resource"):
				continue
			if action.get("name") == "Gather" or action.get("name") == "CrateGather":
				gather_rates[str(rate["@type"])] = float(rate.get("#text", 0.0))
			elif action.get("name") == Economy.EXPORT_ACTION and str(rate["@type"]) == Economy.EXPORT and Techs.action_enabled(player, unit_name, Economy.EXPORT_ACTION):
				export_rate = float(rate.get("#text", 0.0))
			elif action.get("name") == "Build":
				build_rates[str(rate["@type"])] = float(rate.get("#text", 0.0))
				if str(rate["@type"]) == "Building":
					build_rate = float(rate.get("#text", 0.0))
			elif action.get("name") == HEAL_ACTION and str(rate["@type"]) == HEALED_TYPE:
				heal_rate = float(rate.get("#text", 0.0))
	if build_rates.is_empty() and not Techs.tactic_action(unit_name, CARD_BUILD_ACTION).is_empty() and Techs.action_enabled(player, unit_name, CARD_BUILD_ACTION):
		for entry: Variant in Building._list(proto.get("train", [])):
			var built := str(entry.get("#text", "")) if entry is Dictionary else str(entry)
			if not AssetCache.unit(built).is_empty() and Techs.types_of(built).has(CARD_BUILD_TYPE):
				build_rates[built] = CARD_BUILD_RATE
	trains.clear()
	train_rate = maxf(float(proto.get("buildingworkrate", 1.0)), 0.01)
	var trainable: Array[String] = []
	var looked := false
	for entry: Variant in Building._list(proto.get("train", [])):
		var trained := str(entry.get("#text", "")) if entry is Dictionary else str(entry)
		if player <= 0 or trains.has(trained) or Economy.NOT_TRAINED.has(trained) or Techs.types_of(trained).has(TRAINED_BUILDING_TYPE):
			continue
		if not looked:
			trainable = Economy.trainable_for(player)
			looked = true
		if trainable.has(trained):
			trains.append(trained)
	var heal_action := Techs.tactic_action(unit_name, HEAL_ACTION)
	if heal_rate <= 0.0 and not heal_action.is_empty():
		heal_rate = float(str(heal_action.get("rate", {}).get("#text", "0")) if heal_action.get("rate") is Dictionary else 0.0)
	heal_range = float(heal_action.get("maxrange", FALLBACK_HEAL_RANGE)) * GameConfig.AOE3_UNIT_SCALE
	hunt_reach = _hunting_range() * GameConfig.AOE3_UNIT_SCALE
	if not gather_rates.is_empty() or (heal_rate > 0.0 and _runs_away()):
		aggressive = false
	regen_rate = 0.0
	regen_idle = 0.0
	for entry: Variant in Techs.civ_rules(player).get("unit_regen", []):
		if entry is Dictionary and (unit_types.has(str(entry.get("type", ""))) or unit_name == str(entry.get("type", ""))):
			regen_rate = float(entry.get("rate", 0.0))
			regen_idle = float(entry.get("idle", 0.0))
	var regen_card := Techs.regen_override(player, unit_name)
	if not is_nan(regen_card):
		regen_rate = regen_card
	naval = unit_types.has("Ship")
	artillery = unit_types.has("AbstractArtillery") and not naval
	if naval:
		naval_turn_rate = clampf(float(proto.get("turnrate", 1.0)) * 0.45, 0.2, 2.0)
	var walk := float(proto.get("maxvelocity", FALLBACK_SPEED))
	var run := float(proto.get("maxrunvelocity", walk))
	walk_speed = walk * GameConfig.AOE3_UNIT_SCALE
	run_speed = maxf(run, walk) * GameConfig.AOE3_UNIT_SCALE
	max_hp = float(proto.get("maxhitpoints", proto.get("initialhitpoints", FALLBACK_HITPOINTS)))
	hp = float(proto.get("initialhitpoints", max_hp))
	line_of_sight = float(proto.get("los", 16.0)) * GameConfig.AOE3_UNIT_SCALE
	var entries: Variant = proto.get("armor", [])
	for entry: Variant in (entries if entries is Array else [entries]):
		if entry is Dictionary and entry.has("@type"):
			armor[str(entry["@type"]).to_lower()] = float(entry.get("@value", 0.0))


func refresh_from_techs() -> void:
	var stats := Techs.manifest(player, unit_name)
	if stats.is_empty() or stats.has("stub") and not naval:
		return
	var share := hp / maxf(max_hp, 1.0)
	var was_aggressive := aggressive
	_read_proto(stats)
	max_hp *= _hp_boost
	aggressive = was_aggressive
	hp = max_hp * share if life != Life.DEAD else hp
	combat.refresh(stats)
	agent.max_speed = run_speed * 1.2
	if visual and not is_hero:
		var upgrade := Techs.visual_tech(player, unit_name)
		if upgrade != str(selectors.get("Tech", "none")):
			selectors = selectors.duplicate()
			selectors["Tech"] = upgrade
			_rebuild_visual()
		else:
			visual.configure_locomotion(walk_speed, run_speed)


func _rebuild_visual() -> void:
	if life == Life.DEAD:
		return
	var old := visual
	_aim_cleared = false
	set_process(true)
	var ring_was_hidden := old.ring_hidden if old else false
	remove_child(old)
	old.queue_free()
	visual = UnitVisual.new()
	visual.ring_hidden = ring_was_hidden
	add_child(visual)
	if not visual.build(unit_name, selectors, player):
		visual.queue_free()
		visual = null
		return
	combat.adopt_anims(visual.manifest.get("anims", {}))
	visual.prepare_combat(combat)
	if artillery:
		visual.prepare_artillery()
	visual.finish(walk_speed, run_speed)
	ObjectVisual.limit_distance(visual, UnitVisual.UNIT_DISTANCE)
	if deployed:
		visual.set_deployed(true)
	set_selected(selected)


func set_controller(new_controller: UnitController) -> void:
	if controller:
		controller.detach()
	controller = new_controller
	set_process(true)
	if controller:
		controller.attach(self)
	_fence_check = 0.0
	if controller is DirectController:
		collision_mask &= ~GameConfig.layer_bit(GameConfig.PHYSICS_FOOTPRINT)


func _update_fence() -> void:
	var bit := GameConfig.layer_bit(GameConfig.PHYSICS_FOOTPRINT)
	if controller is DirectController:
		collision_mask &= ~bit
		return
	if collision_mask & bit or not is_inside_tree():
		return
	var query := PhysicsPointQueryParameters3D.new()
	query.position = global_position + Vector3.UP * FENCE_PROBE_HEIGHT
	query.collision_mask = bit
	var hits := get_world_3d().direct_space_state.intersect_point(query, 1)
	if hits.is_empty():
		collision_mask |= bit
		return
	var ai := controller as AIController
	var building := Building.owner_of(hits[0].get("collider")) as Building
	if ai == null or ai.is_idle() or naval or perch or _glide_left > 0.0 or building == null:
		return
	var local := building.to_local(global_position)
	var half := Vector2(building.radius, building.radius if Modes.is_dance_building(building.unit_name) else Placement.footprint_depth(building.unit_name)) + Vector2.ONE * FENCE_CLEAR
	if half.x - absf(local.x) < half.y - absf(local.z):
		local.x = half.x * (1.0 if local.x >= 0.0 else -1.0)
	else:
		local.z = half.y * (1.0 if local.z >= 0.0 else -1.0)
	var out := building.to_global(local)
	out.y = WorldMap.height(out.x, out.z)
	_glide_to = out
	_glide_left = UNSTICK_MAX
	_glide_span = Vector2(out.x - global_position.x, out.z - global_position.z).length()


func set_selected(value: bool) -> void:
	selected = value and life != Life.DEAD
	if visual:
		visual.set_selected(selected, GameConfig.HERO_COLOR if is_hero else GameConfig.player_color(player))
	if ship_visual:
		ship_visual.set_selected(selected, GameConfig.player_color(player))


func display_name() -> String:
	if title != "":
		return title
	if is_hero:
		return HomeCity.hero_name(player)
	return Techs.unit_display(player, unit_name)


func is_alive() -> bool:
	return life == Life.ALIVE


func hit_radius() -> float:
	return hull_half_width if naval else _capsule.radius


func is_targetable() -> bool:
	return (life == Life.ALIVE or life == Life.RECOVERING) and not manning and not _inside


func visible_outside() -> bool:
	return not _inside


func enter_garrison(building: Building) -> void:
	garrisoned_in = building
	_inside = true
	_layer_outside = collision_layer if collision_layer != 0 else _layer_outside
	collision_layer = 0
	velocity = Vector3.ZERO
	visible = false
	set_selected(false)
	if agent:
		agent.avoidance_enabled = false
	process_mode = Node.PROCESS_MODE_DISABLED
	Net.unit_event(self, "garrison", [true, global_position])


func leave_garrison(spot: Vector3) -> void:
	garrisoned_in = null
	_inside = false
	process_mode = Node.PROCESS_MODE_INHERIT
	collision_layer = _layer_outside if _layer_outside != 0 else GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
	global_position = spot
	visible = true
	if agent and not puppet:
		agent.avoidance_enabled = true
	Net.unit_event(self, "garrison", [false, spot])


func chest_position() -> Vector3:
	return global_position + Vector3.UP * CHEST_HEIGHT


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


static func outgoing(source: Node, damage_type: String) -> float:
	if source == null or not is_instance_valid(source) or not source.has_method("boost_of"):
		return 1.0
	var factor: float = source.boost_of("damage")
	if damage_type.to_lower() == SIEGE_DAMAGE:
		factor *= source.boost_of(SIEGE_DAMAGE)
	return factor


func _dodges() -> bool:
	if not _dodge_rof.has(unit_name):
		var rof := 0.0
		for entry: Variant in Techs.abilities.get(unit_name.to_lower(), []):
			if entry is Dictionary and str(entry.get("power", "")) == DODGE_POWER:
				rof = float(entry.get("rof", 0.0))
		_dodge_rof[unit_name] = rof
	var every: float = _dodge_rof[unit_name]
	if every <= 0.0 or not Techs.is_active(player, DODGE_TECH):
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now < dodge_ready_at:
		return false
	dodge_ready_at = now + every
	return true


func always_critical() -> bool:
	return Time.get_ticks_msec() / 1000.0 < critical_until


func boost_of(key: String) -> float:
	return float(boost.get(key, 1.0))


func set_boost(values: Dictionary) -> void:
	boost = values
	var factor := float(values.get("hp", 1.0))
	if absf(factor - _hp_boost) > HP_BOOST_STEP:
		var share := hp / maxf(max_hp, 1.0)
		max_hp = max_hp / _hp_boost * factor
		_hp_boost = factor
		if life != Life.DEAD:
			hp = max_hp * share


func _intent(delta: float) -> UnitIntent:
	if controller == null:
		return UnitIntent.new()
	if not controller is AIController:
		return controller.intent(delta)
	_intent_wait -= delta
	_intent_delta += delta
	if _last_intent == null or _intent_wait <= 0.0:
		_intent_wait += AI_INTENT_INTERVAL if _last_intent != null else randf() * AI_INTENT_INTERVAL
		_last_intent = controller.intent(_intent_delta)
		_intent_delta = 0.0
		return _last_intent
	var reused := UnitIntent.new()
	reused.move = _last_intent.move
	reused.steer = _last_intent.steer
	reused.run = _last_intent.run
	reused.face = _last_intent.face
	reused.slow = _last_intent.slow
	reused.turn_fast = _last_intent.turn_fast
	reused.work_target = _last_intent.work_target if is_instance_valid(_last_intent.work_target) else null
	reused.work_anim = _last_intent.work_anim
	return reused


func since_hurt() -> float:
	return _since_hurt


func flash(seconds: float) -> void:
	if visual == null:
		return
	visual.set_selected(true, FLASH_COLOR)
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if is_instance_valid(self) and visual:
			set_selected(selected))


func stun(seconds: float) -> void:
	stunned_left = maxf(stunned_left, seconds)
	combat.cancel()


func take_damage(amount: float, damage_type: String, source: Node) -> void:
	if not is_targetable() or (Powers.current and Powers.current.ceasefire() and source != null):
		return
	if source != null and _dodges():
		flash(DODGE_FLASH)
		return
	var resisted := hp if Cheats.strikes(source) else amount * outgoing(source, damage_type) * (1.0 - clampf(float(armor.get(damage_type.to_lower(), 0.0)), 0.0, 0.95))
	hp = maxf(0.0, hp - resisted)
	_since_hurt = 0.0
	damaged.emit(resisted, source)
	if hp <= 0.0:
		_pay_bounty(source)
	if hp > 0.0:
		if visual:
			visual.play_hit()
			visual.sounds.damaged()
			if naval:
				visual.set_health(hp / maxf(max_hp, 1.0))
		Net.unit_event(self, "hit")
		_fight_back(source)
		return
	if is_hero:
		_knock_out()
	else:
		_die(damage_type)
	Celebration.after_kill(self, source)


func cheer() -> void:
	var ai := controller as AIController
	if life != Life.ALIVE or visual == null or naval or garrisoned_in != null or stunned_left > 0.0:
		return
	if ai == null or not ai.is_idle() or velocity.length() > CHEER_STILL_SPEED or not visual.cheer():
		return
	_cheer_left = visual.action_length(UnitVisual.CHEER)
	Net.unit_event(self, "action", [UnitVisual.CHEER, false, -1.0, 0.0])


func _fight_back(source: Node) -> void:
	var attacker := source as Unit
	var ai := controller as AIController
	if attacker == null or ai == null or puppet or not can_gather() or not attacker.is_targetable() or not GameConfig.is_enemy(player, attacker.player):
		return
	if combat == null or combat.current() == null or not ai.is_idle():
		return
	ai.command(Command.attack(attacker))


func _pay_bounty(source: Node) -> void:
	if _bounty_paid or source == null or not is_instance_valid(source):
		return
	var killer := int(source.get("player")) if source.get("player") != null else 0
	if killer <= 0 or not GameConfig.is_enemy(killer, player):
		return
	_bounty_paid = not is_hero
	HomeCity.add_xp(killer, float(Techs.proto(player, unit_name).get("bounty", 0.0)) * (Modes.current.bounty_factor(killer) if Modes.current else 1.0))


func is_wagon() -> bool:
	return unit_types.has("AbstractWagon")


func special_buildings() -> Array[String]:
	var result: Array[String] = []
	if build_rate > 0.0 or build_rates.is_empty():
		return result
	for entry: Variant in Building._list(Techs.proto(player, unit_name).get("train", [])):
		var name := str(entry.get("#text", "")) if entry is Dictionary else str(entry)
		if build_rates.has(name) and not AssetCache.unit(name).is_empty() and not result.has(name):
			result.append(name)
	return result


func build_rate_for(building: Building) -> float:
	if build_rate > 0.0:
		return build_rate
	var rate := float(build_rates.get(building.unit_name, 0.0))
	return GameConfig.HERO_BUILD_RATE if rate <= 0.0 and is_hero else rate


func revive() -> void:
	if life != Life.KNOCKED_OUT:
		return
	life = Life.RECOVERING
	hp = max_hp * GameConfig.REVIVE_HEALTH
	life_timer = visual.play_recover() if visual else 1.0
	Net.unit_event(self, "recover")
	revived.emit(self)


func steer_towards(point: Vector3) -> Vector3:
	if naval:
		return WaterGrid.current.direction(global_position, point, get_instance_id()) if WaterGrid.current else Vector3.ZERO
	var flat := Vector3(point.x, global_position.y, point.z)
	var shift := agent.target_position.distance_to(flat)
	if shift > maxf(REPATH_MIN, global_position.distance_to(flat) * REPATH_SHARE) or (shift > 0.1 and agent.is_navigation_finished()):
		agent.target_position = flat
	var next := agent.get_next_path_position()
	var direction := next - global_position
	direction.y = 0.0
	if not agent.is_navigation_finished() and (next.is_equal_approx(_passed_waypoint) or direction.length() < WAYPOINT_OVERHEAD):
		var path := agent.get_current_navigation_path()
		for ahead in range(agent.get_current_navigation_path_index() + 1, path.size()):
			var step := path[ahead] - global_position
			step.y = 0.0
			if step.length() >= WAYPOINT_OVERHEAD or ahead == path.size() - 1:
				_passed_waypoint = next
				direction = step
				break
	if direction.length() < 0.05:
		var straight := flat - global_position
		straight.y = 0.0
		var mapped := NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) > 0
		direction = straight if not mapped or straight.length() <= BEELINE_REACH else Vector3.ZERO
	return direction.normalized() if direction.length() > 0.001 else Vector3.ZERO


func _unstick(delta: float, move_dir: Vector3) -> void:
	var wants_to_move := move_dir.length() > 0.01
	if controller is DirectController:
		_glide_left = 0.0
		_glide_to = Vector3.INF
		_blocked_time = 0.0
		_unstick_best = INF
		_unstick_from = Vector3.INF
		return
	if _glide_left > 0.0:
		_glide_left -= delta
		var gap := _glide_to - global_position
		gap.y = 0.0
		var landing := maxf(WorldMap.height(_glide_to.x, _glide_to.z), _glide_to.y - NAV_FLOAT)
		if gap.length() <= UNSTICK_ARRIVE or _glide_left <= 0.0:
			global_position = Vector3(_glide_to.x, maxf(global_position.y, landing), _glide_to.z)
			velocity = Vector3.ZERO
			_glide_left = 0.0
			_glide_to = Vector3.INF
			return
		var stride := gap.normalized() * minf(gap.length(), walk_speed * delta)
		var at := Vector3(global_position.x + stride.x, 0.0, global_position.z + stride.z)
		var share := 1.0 - clampf((gap.length() - stride.length()) / maxf(_glide_span, 0.01), 0.0, 1.0)
		at.y = lerpf(WorldMap.height(at.x, at.z), landing, share)
		global_position = at
		return
	if not wants_to_move or puppet:
		_blocked_time = 0.0
		_unstick_best = INF
		_unstick_from = Vector3.INF
		return
	_unstick_clock -= delta
	if _unstick_clock > 0.0:
		return
	_unstick_clock = UNSTICK_CHECK
	var remaining := Vector2(agent.target_position.x - global_position.x, agent.target_position.z - global_position.z).length()
	var heading := Vector3(move_dir.x, 0.0, move_dir.z).normalized()
	var travelled := global_position - _unstick_from if _unstick_from != Vector3.INF else Vector3.ZERO
	travelled.y = 0.0
	if remaining < _unstick_best - UNSTICK_PROGRESS or travelled.dot(heading) >= UNSTICK_PROGRESS or _unstick_from == Vector3.INF:
		_unstick_best = remaining
		_unstick_from = global_position
		_blocked_time = 0.0
	else:
		_blocked_time += UNSTICK_CHECK
	if _blocked_time < UNSTICK_AFTER:
		return
	_blocked_time = 0.0
	_unstick_best = INF
	_unstick_from = Vector3.INF
	var closest := NavigationServer3D.map_get_closest_point(agent.get_navigation_map(), global_position)
	var aside := Vector2(closest.x - global_position.x, closest.z - global_position.z).length()
	var bump := move_and_collide(Vector3(move_dir.x, 0.0, move_dir.z).normalized() * UNSTICK_PROBE, true)
	var wall := bump != null and bump.get_normal().y < cos(floor_max_angle)
	var blocker := bump.get_collider() as Unit if wall else null
	if blocker:
		if not GameConfig.is_enemy(player, blocker.player):
			blocker.make_way(self, move_dir)
		return
	if absf(closest.y - NAV_FLOAT - global_position.y) > UNSTICK_OFF_HEIGHT or (aside > UNSTICK_OFF_MESH and wall):
		var beyond := _path_point_ahead(closest)
		_start_glide(beyond if beyond != Vector3.INF else closest)
		return
	if not wall:
		return
	var ahead := _path_point_ahead(global_position)
	if ahead != Vector3.INF:
		_start_glide(ahead)


func _nudge_blockers(heading: Vector3) -> void:
	for index in get_slide_collision_count():
		var other := get_slide_collision(index).get_collider() as Unit
		if other and other != self and not GameConfig.is_enemy(player, other.player):
			other.make_way(self, heading)


func make_way(pusher: Unit, heading: Vector3) -> void:
	if _make_way_left > 0.0 or puppet or naval or perch or life != Life.ALIVE or horizontal_speed() > MAKE_WAY_STILL:
		return
	var ai := controller as AIController
	if ai == null or not ai.is_idle() or (visual and visual.is_working()):
		return
	var flat := Vector3(heading.x, 0.0, heading.z)
	if flat.length() < 0.01:
		return
	var side := Vector3(-flat.z, 0.0, flat.x).normalized()
	var apart := global_position - pusher.global_position
	if side.dot(apart) < 0.0:
		side = -side
	_make_way = side * walk_speed * MAKE_WAY_SPEED
	_make_way_left = MAKE_WAY_TIME
	_rest_time = 0.0
	_rest_check = 0.0


func _start_glide(point: Vector3) -> void:
	if Vector2(point.x - global_position.x, point.z - global_position.z).length() > UNSTICK_HOP + UNSTICK_AHEAD:
		return
	_glide_to = point
	_glide_left = UNSTICK_MAX
	_glide_span = Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _path_point_ahead(origin: Vector3) -> Vector3:
	var path := agent.get_current_navigation_path()
	for index in range(agent.get_current_navigation_path_index(), path.size()):
		var past := path[index] - origin
		past.y = 0.0
		if past.length() < UNSTICK_AHEAD and index < path.size() - 1:
			continue
		var step := path[index] - global_position
		step.y = 0.0
		if step.length() <= UNSTICK_HOP:
			return path[index]
		var hop := global_position + step.normalized() * UNSTICK_HOP
		return NavigationServer3D.map_get_closest_point(agent.get_navigation_map(), hop)
	return Vector3.INF


func _die(damage_type: String) -> void:
	life = Life.DEAD
	combat.cancel()
	collision_layer = 0
	agent.avoidance_enabled = false
	set_selected(false)
	life_timer = GameConfig.CORPSE_SECONDS
	if visual:
		visual.play_death(damage_type)
	if ship_visual:
		ship_visual.sink()
	Net.unit_event(self, "death", [damage_type])
	died.emit(self)


func perish() -> void:
	if life == Life.DEAD:
		return
	is_hero = false
	hp = 0.0
	_die("Siege")


func _knock_out() -> void:
	leave_perch()
	life = Life.KNOCKED_OUT
	combat.cancel()
	life_timer = GameConfig.KNOCKOUT_SECONDS
	_revive_check = REVIVE_CHECK_INTERVAL
	if visual:
		visual.play_knockout()
	Net.unit_event(self, "knockout")
	knocked_out.emit(self)


func _friendly_nearby() -> bool:
	for node in get_tree().get_nodes_in_group("units"):
		var other := node as Unit
		if other and other != self and other.player == player and other.is_alive() and not other.is_hero:
			if other.global_position.distance_to(global_position) <= GameConfig.REVIVE_RADIUS:
				return true
	return false


func _on_velocity_computed(safe: Vector3) -> void:
	_safe_velocity = Vector3(safe.x, 0.0, safe.z)
	_has_safe_velocity = true


func apply_state(at: Vector3, yaw: float, speed: float, health: float, state: Life, work: String, ranged: bool, aim_yaw: float, aim_pitch: float,
		ready: bool, order_kind: int) -> void:
	_net_position = at
	_net_yaw = yaw
	_net_speed = speed
	if naval and visual and not is_equal_approx(health, hp) and health > 0.0:
		visual.set_health(health / maxf(max_hp, 1.0))
	hp = health
	_net_work = work
	combat.use_ranged = ranged and combat.ranged != null
	_net_aim = Vector3(aim_pitch, aim_yaw, 0.0)
	_net_ready = ready
	var remote := controller as RemoteController
	if remote:
		remote.host_state(order_kind)
	if state == life:
		return
	var before := life
	life = state
	if state == Life.DEAD:
		collision_layer = 0
		set_selected(false)
	elif state == Life.KNOCKED_OUT:
		knocked_out.emit(self)
	elif before == Life.KNOCKED_OUT:
		revived.emit(self)


func apply_event(kind: String, args: Array) -> void:
	if kind == "garrison" and args.size() >= 2:
		var inside := bool(args[0])
		_inside = inside
		visible = not inside
		if inside:
			_layer_outside = collision_layer if collision_layer != 0 else _layer_outside
			collision_layer = 0
			set_selected(false)
		else:
			collision_layer = _layer_outside if _layer_outside != 0 else GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
			global_position = args[1]
			_net_position = args[1]
			_follow = args[1]
		return
	if kind == "naval_volley":
		Naval.volley(self, args[0], args[1])
		return
	if kind == "death" and ship_visual:
		life = Life.DEAD
		ship_visual.sink()
		return
	if visual == null:
		return
	match kind:
		"action":
			visual.play_action(args[0], args[1], args[2], args[3])
		"shot":
			visual.show_shot(args[0], args[1], args[2])
		"cannon":
			var scene := get_tree().current_scene
			Effects.muzzle(scene, args[0], ((args[1] as Vector3) - (args[0] as Vector3)).normalized())
			Effects.cannonball(scene, args[0], args[1], args[2], args[3], args[4])
			var impact: String = args[5] if args.size() > 5 else "cannon"
			var surface: String = args[6] if args.size() > 6 else "terraingrass"
			get_tree().create_timer(float(args[2]), false).timeout.connect(func() -> void:
				if not AoeParticles.play_impact(scene, impact, args[1], surface):
					Effects.blast(scene, args[1], 2.0))
		"deployed":
			deployed = bool(args[0])
			visual.set_deployed(deployed)
		"strike":
			visual.show_strike(args[0])
		"hit":
			visual.play_hit()
			visual.sounds.damaged()
		"death":
			life = Life.DEAD
			collision_layer = 0
			set_selected(false)
			visual.play_death(args[0])
			died.emit(self)
		"knockout":
			visual.play_knockout()
		"recover":
			visual.play_recover()
		"alive":
			visual.play_alive()
		"cancel_upper":
			visual.cancel_upper_action()
		"consumed":
			queue_free()
		"naval_volley":
			Naval.volley(self, args[0], args[1])


func _puppet_process(delta: float) -> void:
	var direct := controller as DirectController
	var facing := Vector3.ZERO
	if direct and life == Life.ALIVE:
		var wish := direct.intent(delta)
		if not direct.remote:
			var speed := (run_speed if wish.run else walk_speed) * wish.slow * boost_of("speed")
			_lead += Vector3(wish.move.x, 0.0, wish.move.z) * speed * delta
			facing = wish.face
	_lead = _lead * exp(-LEAD_DECAY * delta)
	if _follow.distance_to(_net_position) > PUPPET_SNAP:
		_follow = _net_position
		_lead = Vector3.ZERO
	else:
		_follow = _follow.lerp(_net_position, 1.0 - exp(-PUPPET_FOLLOW * delta))
	var shown := _follow + _lead
	position = Vector3(shown.x, WorldMap.height(shown.x, shown.z) if _lead.length() > 0.01 else _follow.y, shown.z)
	var goal_yaw := atan2(-facing.x, -facing.z) if facing != Vector3.ZERO else _net_yaw
	rotation.y = lerp_angle(rotation.y, goal_yaw, 1.0 - exp(-PUPPET_FOLLOW * delta))
	if visual:
		visual.set_locomotion_speed(_net_speed if life == Life.ALIVE else 0.0)
		visual.set_work(_net_work)


func can_train() -> bool:
	return not trains.is_empty() and life == Life.ALIVE


func train_unit(trained_name: String) -> String:
	if puppet:
		Net.request_unit_train(self, trained_name)
		return ""
	if life != Life.ALIVE or not trains.has(trained_name):
		return "cannot train here"
	if train_queue.size() >= TRAIN_QUEUE_UNITS:
		return "the queue is full"
	var too_early := Economy.age_problem(player, trained_name)
	if too_early != "":
		return too_early
	var limited := Economy.limit_problem(player, trained_name, 1)
	if limited != "":
		return limited
	var needed := int(float(Techs.proto(player, trained_name).get("populationcount", 1)))
	if Economy.population(player) + needed > Economy.population_cap(player):
		return "build more houses (population %d/%d)" % [Economy.population(player), Economy.population_cap(player)]
	var price := Economy.price(player, trained_name)
	if not Economy.spend(player, price):
		return "need %s" % Economy.missing(player, price)
	train_queue.append(trained_name)
	Economy.invalidate_counts()
	return ""


func cancel_training() -> void:
	if puppet:
		Net.request_unit_cancel(self)
		return
	if train_queue.is_empty():
		return
	Economy.refund(player, Economy.price(player, train_queue.pop_back()))
	if train_queue.is_empty():
		train_elapsed = 0.0
	Economy.invalidate_counts()


func cancel_all_training() -> void:
	if puppet:
		Net.request_unit_cancel_all(self)
		return
	while not train_queue.is_empty():
		cancel_training()


func queued_population() -> int:
	var total := 0
	for queued: String in train_queue:
		total += int(float(Techs.proto(player, queued).get("populationcount", 1)))
	return total


func unit_train_time(trained_name: String) -> float:
	return maxf(float(Techs.proto(player, trained_name).get("trainpoints", 20.0)), 1.0)


func unit_train_fraction() -> float:
	return train_elapsed / unit_train_time(train_queue[0]) if not train_queue.is_empty() else 0.0


func _training(delta: float) -> void:
	if train_queue.is_empty() or life != Life.ALIVE:
		return
	train_elapsed += delta * train_rate * Economy.speed_factor(player) * (Modes.current.train_factor(player) if Modes.current else 1.0)
	if train_elapsed < unit_train_time(train_queue[0]):
		return
	train_elapsed = 0.0
	var finished: String = train_queue.pop_front()
	var world := get_tree().current_scene
	if world and world.has_method("spawn_trained_by"):
		world.call("spawn_trained_by", self, finished)
	Economy.invalidate_counts()


func _physics_process(delta: float) -> void:
	if puppet:
		_puppet_process(delta)
		return
	var frame_delta := delta
	if _stride > 1:
		_stride_delta += delta
		if (Engine.get_physics_frames() + _phase) % _stride != 0:
			if _coast:
				global_position += velocity * delta
			if _turning:
				rotation.y = lerp_angle(rotation.y, _turn_to, 1.0 - exp(-_turn_rate * delta))
			return
		delta = _stride_delta
		_stride_delta = 0.0
	var striding := _stride > 1
	var catch_up := float(_stride) / MOVE_STRIDE if _walled and _stride > MOVE_STRIDE else 1.0
	_stride = 1
	_walled = false
	_coast = false
	_turning = false
	_training(delta)
	combat.tick(delta)
	if _cheer_left > 0.0:
		_cheer_left -= delta
		if life != Life.ALIVE or velocity.length() > CHEER_STILL_SPEED:
			_cheer_left = 0.0
			if visual:
				visual.cancel_full_action()
	if stunned_left > 0.0 and life == Life.ALIVE:
		stunned_left -= delta
		velocity = Vector3.ZERO
		if visual:
			visual.set_locomotion_speed(0.0)
		return
	match life:
		Life.DEAD:
			life_timer -= delta
			if not naval:
				_settle(delta)
			if life_timer <= 0.0:
				queue_free()
			return
		Life.KNOCKED_OUT:
			life_timer -= delta
			_revive_check -= delta
			if _revive_check <= 0.0:
				_revive_check = REVIVE_CHECK_INTERVAL
				if _friendly_nearby():
					revive()
			if life == Life.KNOCKED_OUT and life_timer <= 0.0:
				revive()
			_settle(delta)
			return
		Life.RECOVERING:
			life_timer -= delta
			if life_timer <= 0.0:
				life = Life.ALIVE
				if visual:
					visual.play_alive()
				Net.unit_event(self, "alive")
			_settle(delta)
			return
	_regenerate(delta)
	_leave_deep_water(delta)
	_fence_check -= delta
	if _fence_check <= 0.0:
		_fence_check = FENCE_CHECK
		_update_fence()
	var intent := _intent(delta)
	if naval:
		if intent.attack == UnitIntent.AttackKind.RANGED and combat.naval_choice:
			combat.start(combat.naval_choice, intent.aim_point, intent.target, 0.0, intent.target_building)
		_naval_move(intent, delta)
		if intent.work_target and is_instance_valid(intent.work_target):
			_do_work(intent.work_target, delta)
		return
	if perch and manning:
		_manning(intent)
		return
	if artillery and _deploy_step(intent, delta):
		intent.attack = UnitIntent.AttackKind.NONE
		intent.move = Vector3.ZERO
	if intent.attack == UnitIntent.AttackKind.SIEGE:
		combat.start(combat.siege, intent.aim_point, null, 0.0, intent.target_building)
	elif intent.attack != UnitIntent.AttackKind.NONE:
		var attack := combat.ranged if intent.attack == UnitIntent.AttackKind.RANGED else combat.melee
		combat.start(attack, intent.aim_point, intent.target, intent.spread)
	if perch:
		_perched(intent, delta)
		return
	var top_speed := run_speed if intent.run else walk_speed
	if combat.busy > 0.0:
		top_speed *= BUSY_SPEED_FACTOR
	elif combat.reloading():
		top_speed *= RELOAD_SPEED_FACTOR
	top_speed *= intent.slow * boost_of("speed")
	var desired := intent.move * top_speed
	if _make_way_left > 0.0:
		_make_way_left -= delta
		if intent.move.length() <= 0.01:
			desired = _make_way
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(desired, ACCELERATION * delta)
	var wants_to_move := intent.move.length() > 0.01
	agent.velocity = horizontal
	if _has_safe_velocity and not (controller is DirectController) and _make_way_left <= 0.0:
		horizontal = _safe_velocity.limit_length(top_speed if wants_to_move else walk_speed * IDLE_NUDGE_FACTOR)
	if horizontal.length() > 0.01:
		var ahead := global_position + horizontal.normalized() * DEEP_WATER_LOOKAHEAD
		if WorldMap.is_deep_water(ahead.x, ahead.z) and not WorldMap.is_deep_water(global_position.x, global_position.z):
			horizontal = Vector3.ZERO
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	var still := not wants_to_move and horizontal.length() < REST_SPEED and is_on_floor() and not (controller is DirectController)
	_rest_time = _rest_time + delta if still else 0.0
	_rest_check -= delta
	if _glide_left <= 0.0 and (_rest_time < REST_DELAY or _rest_check <= 0.0):
		_rest_check = REST_CHECK
		var stride := 1 if striding or controller is DirectController else MOVE_STRIDE
		if (Engine.get_physics_frames() + _phase) % stride == 0:
			if catch_up > 1.0:
				velocity.x *= catch_up
				velocity.z *= catch_up
				move_and_slide()
				velocity.x /= catch_up
				velocity.z /= catch_up
			else:
				move_and_slide()
			_walled = is_on_wall()
			_coast = not _walled and (absf(velocity.x) > 0.001 or absf(velocity.z) > 0.001 or not is_on_floor())
			_rescue_fall()
			var below := _unit_below()
			if below:
				_step_off(below)
			if wants_to_move:
				_nudge_blockers(horizontal)
		elif not is_on_wall():
			global_position += velocity * frame_delta
	else:
		velocity = Vector3.ZERO
	_unstick(delta, intent.move)
	var face := intent.face
	var forward := -global_basis.z
	var backing := horizontal.length() > FACE_MIN_SPEED and Vector2(horizontal.x, horizontal.z).normalized().dot(Vector2(forward.x, forward.z).normalized()) < BACKING_DOT
	if face == Vector3.ZERO and horizontal.length() > FACE_MIN_SPEED and (intent.move.length() > 0.1 or horizontal.length() > walk_speed * NUDGE_FACE_SPEED or backing):
		face = horizontal
	if face != Vector3.ZERO:
		var target_yaw := atan2(-face.x, -face.z)
		var rate := GameConfig.TURN_RATE_FAST if intent.turn_fast or (backing and face == horizontal) else TURN_RATE
		var yaw := rotation.y
		if absf(angle_difference(yaw, target_yaw)) > TURN_DONE:
			rotation.y = lerp_angle(yaw, target_yaw, 1.0 - exp(-rate * frame_delta))
			_turning = true
			_turn_to = target_yaw
			_turn_rate = rate
	if visual:
		visual.set_locomotion_speed(horizontal_speed())
		visual.set_work(intent.work_anim if intent.work_target else "")
		var order: Command = (controller as AIController).current() if controller is AIController else null
		visual.set_stance(CHARGE_STANCE if order and order.kind == Command.Kind.CHARGE else "")
	if intent.work_target and is_instance_valid(intent.work_target):
		_do_work(intent.work_target, delta)
	if controller is AIController and _glide_left <= 0.0:
		var idle := _rest_time >= REST_DELAY and intent.attack == UnitIntent.AttackKind.NONE and intent.work_target == null and not combat.acting() and _make_way_left <= 0.0
		var frame := Engine.get_physics_frames()
		if frame != _crowd_frame:
			_crowd_frame = frame
			var crowd := get_tree().get_node_count_in_group("units")
			_crowd_stride = CROWD_STRIDES[0] if crowd <= CROWD_SIZES[0] else (CROWD_STRIDES[1] if crowd <= CROWD_SIZES[1] else CROWD_STRIDES[2])
		_stride = _crowd_stride + IDLE_STRIDE_EXTRA if idle else _crowd_stride


func _perched(intent: UnitIntent, delta: float) -> void:
	if not is_instance_valid(perch) or perch.dying or not perch.is_targetable():
		leave_perch()
		return
	velocity = Vector3.ZERO
	perch_point = perch.perch_point()
	global_position = perch_point
	if intent.attack == UnitIntent.AttackKind.RANGED:
		var aimed: Node3D = intent.target if intent.target else _enemy_near(intent.aim_point, PERCH_AIM_REACH)
		if aimed:
			perch.command_shot(aimed)
	if intent.face != Vector3.ZERO:
		var target_yaw := atan2(-intent.face.x, -intent.face.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-GameConfig.TURN_RATE_FAST * delta))
	if visual:
		visual.set_locomotion_speed(0.0)
		visual.set_work("")


func _enemy_near(point: Vector3, reach: float) -> Unit:
	var best: Unit = null
	var best_distance := reach
	for node in get_tree().get_nodes_in_group("units"):
		var other := node as Unit
		if other and other.is_targetable() and GameConfig.is_enemy(player, other.player):
			var distance := other.global_position.distance_to(point)
			if distance < best_distance:
				best_distance = distance
				best = other
	return best


func _manning(intent: UnitIntent) -> void:
	if not is_instance_valid(perch) or perch.dying or not perch.is_targetable():
		leave_perch()
		return
	velocity = Vector3.ZERO
	global_position = perch_point
	if intent.attack != UnitIntent.AttackKind.NONE:
		perch.manual_fire(intent.aim_point)


func enter_perch(building: Building) -> bool:
	if building == null or building.perch_kind() == "" or not is_alive():
		return false
	perch = building
	manning = building.can_man()
	perch_point = building.global_position + Vector3.UP * building.height * Building.MANNED_POINT if manning else building.perch_point()
	velocity = Vector3.ZERO
	global_position = perch_point
	if manning:
		building.manned = true
		visible = false
		collision_layer = 0
	return true


func leave_perch(toward := Vector3.ZERO) -> void:
	if perch == null:
		return
	if manning:
		manning = false
		visible = true
		collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
		if is_instance_valid(perch):
			perch.manned = false
	var center := perch.global_position if is_instance_valid(perch) else global_position
	var reach := (perch.radius if is_instance_valid(perch) else 2.0) + PERCH_STEP_OFF
	var side := Vector3(toward.x, 0.0, toward.z).normalized() if Vector2(toward.x, toward.z).length() > 0.01 else Vector3.BACK
	perch = null
	var landing := center + side * reach
	global_position = Vector3(landing.x, WorldMap.height(landing.x, landing.z) + SPAWN_DROP, landing.z)
	velocity = Vector3.ZERO


func _regenerate(delta: float) -> void:
	_since_hurt += delta
	if regen_rate == 0.0 or not Net.simulates():
		return
	if regen_rate > 0.0:
		if _since_hurt >= regen_idle and hp < max_hp:
			hp = minf(max_hp, hp + regen_rate * delta)
	else:
		_wear_down(-regen_rate * delta)


func _wear_down(amount: float) -> void:
	if life != Life.ALIVE:
		return
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		_die("")


func _unit_below() -> Unit:
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var other := collision.get_collider() as Unit
		if other and collision.get_normal().y > STACK_NORMAL:
			return other
	return null


func _step_off(other: Unit) -> void:
	var away := global_position - other.global_position
	away.y = 0.0
	if away.length() < 0.01:
		away = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var spot := other.global_position + away.normalized() * (hit_radius() + other.hit_radius() + STACK_GAP)
	global_position = Vector3(spot.x, WorldMap.height(spot.x, spot.z), spot.z)
	velocity = Vector3.ZERO


func _naval_move(intent: UnitIntent, delta: float) -> void:
	var desired := Vector3(intent.move.x, 0.0, intent.move.z)
	var forward := -global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var heading := intent.steer if intent.steer != Vector3.ZERO else (desired if desired.length() > 0.05 else intent.face)
	if heading != Vector3.ZERO:
		rotation.y = rotate_toward(rotation.y, atan2(-heading.x, -heading.z), naval_turn_rate * delta)
	var wanted := 0.0
	if desired.length() > 0.05:
		wanted = walk_speed * clampf(desired.length(), 0.0, 1.0) * clampf(forward.dot(desired.normalized()), -0.3, 1.0)
	_ship_speed = move_toward(_ship_speed, wanted, NAVAL_ACCELERATION * delta)
	var next := global_position + forward * _ship_speed * delta
	if WaterGrid.current and not WaterGrid.current.navigable(next + forward * signf(_ship_speed) * _capsule.radius):
		_ship_speed = 0.0
		next = global_position
	_detour_cooldown = maxf(_detour_cooldown - delta, 0.0)
	next = _resolve_hulls(next)
	global_position = Vector3(next.x, WorldMap.water_surface(next.x, next.z), next.z)
	velocity = forward * _ship_speed
	if visual:
		visual.set_locomotion_speed(absf(_ship_speed))
		visual.set_work(intent.work_anim if intent.work_target else "")


func _measure_hull() -> void:
	var box := AABB()
	var found := false
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not mesh.visible:
			continue
		var relative := Transform3D.IDENTITY
		var current: Node = mesh
		while current != self and current is Node3D:
			relative = (current as Node3D).transform * relative
			current = current.get_parent()
		var part := relative * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	hull_half_width = _capsule.radius
	hull_half_length = _capsule.radius
	hull_offset = 0.0
	if found and box.size.z > box.size.x * 0.5:
		hull_half_length = maxf(box.size.z * 0.5, _capsule.radius)
		hull_half_width = clampf(box.size.x * 0.5 * HULL_WIDTH_SHARE * 2.0, HULL_MIN_HALF_WIDTH, hull_half_length * 0.5)
		hull_offset = -(box.position.z + box.size.z * 0.5)


func hull_segment(at: Vector3, yaw: float) -> PackedVector2Array:
	var forward := Vector2(-sin(yaw), -cos(yaw))
	var center := Vector2(at.x, at.z) + forward * hull_offset
	var half := maxf(hull_half_length - hull_half_width, 0.0)
	return PackedVector2Array([center - forward * half, center + forward * half])


func _hull_contact(at: Vector3, yaw: float) -> Dictionary:
	var mine := hull_segment(at, yaw)
	var depth := 0.0
	var push := Vector2.ZERO
	var blocker: Unit = null
	for node in get_tree().get_nodes_in_group("ships"):
		var other := node as Unit
		if other == null or other == self or not other.is_alive():
			continue
		var reach := hull_half_length + other.hull_half_length + absf(hull_offset) + absf(other.hull_offset)
		if Vector2(other.global_position.x - at.x, other.global_position.z - at.z).length() > reach:
			continue
		var theirs := other.hull_segment(other.global_position, other.rotation.y)
		var points := Geometry2D.get_closest_points_between_segments(mine[0], mine[1], theirs[0], theirs[1])
		var gap := points[0].distance_to(points[1])
		var overlap := hull_half_width + other.hull_half_width - gap
		if overlap <= 0.0:
			continue
		var away := points[0] - points[1]
		if away.length() < 0.001:
			away = Vector2(at.x - other.global_position.x, at.z - other.global_position.z)
		if away.length() < 0.001:
			away = Vector2(1, 0).rotated(float(get_instance_id() % 628) / 100.0)
		push += away.normalized() * overlap
		if overlap > depth:
			depth = overlap
			blocker = other
	return {"depth": depth, "push": push, "blocker": blocker}


func _resolve_hulls(next: Vector3) -> Vector3:
	var now := _hull_contact(global_position, rotation.y)
	var delta := get_physics_process_delta_time()
	var limit := float(now["depth"]) + HULL_TOLERANCE
	if next != global_position:
		var ahead := _hull_contact(next, rotation.y)
		if float(ahead["depth"]) > limit:
			var normal := (ahead["push"] as Vector2).normalized()
			var motion := Vector2(next.x - global_position.x, next.z - global_position.z)
			var slid := motion - normal * minf(motion.dot(normal), 0.0)
			var candidate := global_position + Vector3(slid.x, 0.0, slid.y)
			if slid.length() > 0.001 and float(_hull_contact(candidate, rotation.y)["depth"]) <= limit:
				_ship_speed *= slid.length() / motion.length()
				next = candidate
			else:
				_ship_speed = 0.0
				next = global_position
			_plan_detour(ahead["blocker"])
	if float(now["depth"]) > 0.0:
		var push: Vector2 = now["push"]
		var step := push.normalized() * minf(push.length(), HULL_PUSH_SPEED * delta)
		var moved := next + Vector3(step.x, 0.0, step.y)
		if WaterGrid.current == null or WaterGrid.current.navigable(moved):
			next = moved
	return next


func _plan_detour(blocker: Unit) -> void:
	if blocker == null or _detour_cooldown > 0.0 or controller is DirectController or WaterGrid.current == null:
		return
	_detour_cooldown = DETOUR_COOLDOWN
	if WaterGrid.current.detour(self, [blocker]):
		return
	var helper := blocker.controller as AIController
	if blocker.player != player or helper == null or not helper.is_idle():
		return
	var forward := -global_basis.z
	forward.y = 0.0
	var right := forward.normalized().cross(Vector3.UP)
	var side := signf(right.dot(blocker.global_position - global_position))
	var aside := blocker.global_position + right * (side if side != 0.0 else 1.0) * (hull_half_width + blocker.hull_half_length + MAKE_WAY_MARGIN)
	var water: Variant = WaterGrid.current.nearest_water(aside, 8)
	if water != null:
		helper.command(Command.move_to(water))


func _deploy_step(intent: UnitIntent, delta: float) -> bool:
	if _deploy_left > 0.0:
		_deploy_left -= delta
		if _deploy_left <= 0.0:
			deployed = _deploy_goal
			if visual:
				visual.set_deployed(deployed)
			Net.unit_event(self, "deployed", [deployed])
		return true
	var wants_fire := intent.attack != UnitIntent.AttackKind.NONE
	var wants_move := intent.move.length() > 0.05
	if wants_move and deployed:
		_begin_deploy(false)
		return true
	if wants_fire and not wants_move and not deployed:
		_begin_deploy(true)
		return true
	return false


func _begin_deploy(goal: bool) -> void:
	_deploy_goal = goal
	var anim_name := "Unlimber" if goal else "Limber"
	var has_clip := visual != null and visual.has_action(anim_name)
	_deploy_left = visual.action_length(anim_name) if has_clip else DEPLOY_FALLBACK
	if has_clip:
		if not goal:
			visual.set_deployed(false)
		visual.play_action(anim_name, false, _deploy_left)
		Net.unit_event(self, "action", [anim_name, false, _deploy_left, 0.0])


func can_gather() -> bool:
	return not gather_rates.is_empty()


func can_heal() -> bool:
	return heal_rate > 0.0 and life == Life.ALIVE and Techs.action_enabled(player, unit_name, HEAL_ACTION)


func heals(patient: Unit) -> bool:
	return patient != null and patient != self and patient.life == Life.ALIVE and patient.player > 0 and patient.hp < patient.max_hp - 0.01 		and patient.unit_types.has(HEALED_TYPE) and not GameConfig.is_enemy(player, patient.player)


func _runs_away() -> bool:
	var tactics: Variant = AssetCache.unit(unit_name).get("tactics")
	var data: Dictionary = tactics.get("data", {}) if tactics is Dictionary else {}
	var tactic: Variant = data.get("tactic", {})
	for entry: Variant in (tactic if tactic is Array else [tactic]):
		if entry is Dictionary and str(entry.get("runaway", "0")) == "1":
			return true
	return false


func can_build() -> bool:
	return build_rate > 0.0 or is_hero


func can_work_on(building: Building) -> bool:
	return can_build() if building.is_complete() else build_rate_for(building) > 0.0


func gather_rate_for(site: ResourceSite) -> float:
	if site.kind == Modes.DANCE:
		return DANCE_RATE if unit_types.has(Modes.VILLAGER_TYPE) else 0.0
	for entry: String in site.types:
		if gather_rates.has(entry):
			return gather_rates[entry] * boost_of("gather")
	return 0.0


func _do_work(target: Node3D, delta: float) -> void:
	var patient := target as Unit
	if patient:
		if heals(patient) and can_heal():
			patient.hp = minf(patient.max_hp, patient.hp + heal_rate * delta)
		return
	var site := target as ResourceSite
	if site:
		if site.needs_kill():
			_hunt(site, delta)
			return
		var got := site.take(gather_rate_for(site) * delta)
		if got > 0.0 and site.kind != Modes.DANCE:
			Economy.add(player, site.kind, got)
			if export_rate > 0.0:
				Economy.add(player, Economy.EXPORT, export_rate * boost_of("export") * delta)
		return
	var building := target as Building
	if building and building.player == player:
		if building.is_complete() and not is_wagon():
			building.repair(build_rate_for(building) * delta)
			return
		building.add_build(build_rate_for(building) * delta)
		if is_wagon() and building.is_complete():
			remove_quietly()


func remove_quietly() -> void:
	life = Life.DEAD
	collision_layer = 0
	set_selected(false)
	Net.unit_event(self, "consumed")
	queue_free()


func _hunting_range() -> float:
	var hunting := Techs.tactic_action(unit_name, HUNT_ACTION)
	if hunting.is_empty():
		return 0.0
	var typed: Variant = hunting.get("typedmaxrange", [])
	for entry: Variant in (typed if typed is Array else [typed]):
		if entry is Dictionary and str(entry.get("@type", "")) == HUNTED_TYPE:
			return float(entry.get("#text", 0.0))
	return float(hunting.get("maxrange", 0.0))


func _hunt(site: ResourceSite, delta: float) -> void:
	var musket := combat.ranged if combat else null
	if musket and not naval:
		combat.retarget(site.chest_position())
		if combat.can_attack(musket):
			combat.start(musket, site.chest_position(), null, 0.0)
		return
	if site != _hunt_site:
		_hunt_site = site
		_hunt_left = -1.0
	if _hunt_left < 0.0:
		var anim_name := ""
		if visual and combat and combat.ranged and visual.has_action(combat.ranged.anim):
			anim_name = combat.ranged.anim
		elif visual and visual.has_action("RangedAttack"):
			anim_name = "RangedAttack"
		var length := visual.action_length(anim_name) if anim_name != "" else HUNT_FALLBACK
		_hunt_left = maxf(length * HUNT_HIT_SHARE, 0.1)
		if anim_name != "":
			visual.play_action(anim_name, false, -1.0, 0.0)
			Net.unit_event(self, "action", [anim_name, false, -1.0, 0.0])
		return
	_hunt_left -= delta
	if _hunt_left >= 0.0:
		return
	_hunt_left = -1.0
	var aim := site.chest_position()
	var direction := (aim - chest_position()).normalized()
	if visual:
		visual.show_shot(direction, aim, true)
	Net.unit_event(self, "shot", [direction, aim, true])
	if visual == null or visual.fires_gun:
		Sfx.play_at("MusketShot", chest_position() + direction * 0.6)
	site.kill()


func _process(_delta: float) -> void:
	if visual == null:
		return
	var direct := controller as DirectController
	var attack := combat.current()
	var remote_aim := puppet and direct == null and is_hero
	if (direct == null and not remote_aim) or attack == null or life != Life.ALIVE:
		if not _aim_cleared:
			_aim_cleared = true
			visual.set_aim(0.0, Quaternion.IDENTITY, true)
		if direct == null and not remote_aim:
			set_process(false)
		return
	_aim_cleared = false
	var raised := direct.weapon_raised() if direct else _net_ready
	var aim_yaw := direct.aim_yaw if direct else _net_aim.y
	var aim_pitch := direct.aim_pitch if direct else _net_aim.x
	var amount := 1.0 if raised else 0.0
	var facing := get_global_transform_interpolated().basis.orthonormalized()
	var body_yaw := facing.get_euler().y
	var limit := deg_to_rad(GameConfig.AIM_MAX_TWIST)
	var twist := clampf(angle_difference(body_yaw, aim_yaw), -limit, limit)
	var aim := Basis.from_euler(Vector3(aim_pitch, body_yaw + twist, 0.0))
	visual.set_aim(amount, (aim * facing.inverse()).get_rotation_quaternion(), attack.ranged)


func _leave_deep_water(delta: float) -> void:
	_water_check -= delta
	if _water_check > 0.0 or naval or puppet:
		return
	_water_check = WATER_CHECK
	if not WorldMap.is_deep_water(global_position.x, global_position.z):
		return
	var dry := _nearest_dry()
	if dry != Vector3.INF:
		global_position = dry
		velocity = Vector3.ZERO


func _nearest_dry() -> Vector3:
	var half := WorldMap.half_extents() - Vector2.ONE * MAP_MARGIN
	for step in range(1, int(DRY_SEARCH / DRY_STEP) + 1):
		var reach := step * DRY_STEP
		for k in DRY_DIRECTIONS:
			var angle := TAU * k / DRY_DIRECTIONS
			var spot := global_position + Vector3(cos(angle), 0.0, sin(angle)) * reach
			if absf(spot.x) > half.x or absf(spot.z) > half.y:
				continue
			if WorldMap.near_water(spot.x, spot.z, SHORE_GAP) or Placement.slope(spot, DRY_PROBE) > Placement.MAX_STEP:
				continue
			return Vector3(spot.x, WorldMap.height(spot.x, spot.z) + SPAWN_DROP, spot.z)
	return Vector3.INF


func _rescue_fall() -> void:
	var ground := WorldMap.height(global_position.x, global_position.z)
	if global_position.y < ground - FALL_RESCUE:
		global_position.y = ground + SPAWN_DROP
		velocity.y = 0.0


func _settle(delta: float) -> void:
	agent.velocity = Vector3.ZERO
	velocity = Vector3(0.0, 0.0 if is_on_floor() else velocity.y - gravity * delta, 0.0)
	move_and_slide()
	if not naval:
		_rescue_fall()
	if visual:
		visual.set_locomotion_speed(0.0)
