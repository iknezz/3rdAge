class_name Unit
extends CharacterBody3D

enum Life { ALIVE, KNOCKED_OUT, RECOVERING, DEAD }

signal damaged(amount: float, source: Node)
signal died(unit: Unit)
signal knocked_out(unit: Unit)
signal revived(unit: Unit)

const ACCELERATION := 30.0
const TURN_RATE := 10.0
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
const BUSY_SPEED_FACTOR := 0.25
const RELOAD_SPEED_FACTOR := 0.6
const REVIVE_CHECK_INTERVAL := 0.5
const CHEST_HEIGHT := 1.2

var unit_name := "Explorer"
var selectors: Dictionary = {}
var player := GameConfig.LOCAL_PLAYER
var is_hero := false
var aggressive := true
var population := 0
var gather_rates: Dictionary = {}
var build_rate := 0.0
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
var walk_speed := FALLBACK_SPEED * GameConfig.AOE3_UNIT_SCALE
var run_speed := FALLBACK_SPEED * GameConfig.AOE3_UNIT_SCALE
var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _safe_velocity := Vector3.ZERO
var _has_safe_velocity := false
var _revive_check := 0.0


func _ready() -> void:
	add_to_group("units")
	collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
	collision_mask = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_UNITS)
	var shape := CapsuleShape3D.new()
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
	add_child(agent)
	agent.velocity_computed.connect(_on_velocity_computed)
	visual = UnitVisual.new()
	add_child(visual)
	if visual.build(unit_name, selectors, player):
		_read_proto(visual.manifest)
		combat.setup(self, visual.manifest)
		visual.prepare_combat(combat)
		visual.finish(walk_speed, run_speed)
	agent.max_speed = run_speed * 1.2


func _read_proto(manifest: Dictionary) -> void:
	var proto: Dictionary = manifest.get("proto", {})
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
			if action.get("name") == "Gather":
				gather_rates[str(rate["@type"])] = float(rate.get("#text", 0.0))
			elif action.get("name") == "Build" and str(rate["@type"]) == "Building":
				build_rate = float(rate.get("#text", 0.0))
	if not gather_rates.is_empty():
		aggressive = false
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


func set_controller(new_controller: UnitController) -> void:
	if controller:
		controller.detach()
	controller = new_controller
	if controller:
		controller.attach(self)


func set_selected(value: bool) -> void:
	selected = value and life != Life.DEAD
	if visual:
		visual.set_selected(selected, GameConfig.HERO_COLOR if is_hero else GameConfig.player_color(player))


func display_name() -> String:
	if visual and visual.manifest.get("display_name"):
		return visual.manifest["display_name"]
	return unit_name


func is_alive() -> bool:
	return life == Life.ALIVE


func is_targetable() -> bool:
	return life == Life.ALIVE or life == Life.RECOVERING


func chest_position() -> Vector3:
	return global_position + Vector3.UP * CHEST_HEIGHT


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func take_damage(amount: float, damage_type: String, source: Node) -> void:
	if not is_targetable():
		return
	var resisted := amount * (1.0 - clampf(float(armor.get(damage_type.to_lower(), 0.0)), 0.0, 0.95))
	hp = maxf(0.0, hp - resisted)
	damaged.emit(resisted, source)
	if hp > 0.0:
		if visual:
			visual.play_hit()
			visual.sounds.damaged()
		return
	if is_hero:
		_knock_out()
	else:
		_die(damage_type)


func revive() -> void:
	if life != Life.KNOCKED_OUT:
		return
	life = Life.RECOVERING
	hp = max_hp * GameConfig.REVIVE_HEALTH
	life_timer = visual.play_recover() if visual else 1.0
	revived.emit(self)


func steer_towards(point: Vector3) -> Vector3:
	var flat := Vector3(point.x, global_position.y, point.z)
	if agent.target_position.distance_squared_to(flat) > 0.01:
		agent.target_position = flat
	var direction := agent.get_next_path_position() - global_position
	direction.y = 0.0
	if direction.length() < 0.05:
		direction = flat - global_position
		direction.y = 0.0
	return direction.normalized() if direction.length() > 0.001 else Vector3.ZERO


func _die(damage_type: String) -> void:
	life = Life.DEAD
	combat.cancel()
	collision_layer = 0
	agent.avoidance_enabled = false
	set_selected(false)
	life_timer = GameConfig.CORPSE_SECONDS
	if visual:
		visual.play_death(damage_type)
	died.emit(self)


func _knock_out() -> void:
	life = Life.KNOCKED_OUT
	combat.cancel()
	life_timer = GameConfig.KNOCKOUT_SECONDS
	_revive_check = REVIVE_CHECK_INTERVAL
	if visual:
		visual.play_knockout()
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


func _physics_process(delta: float) -> void:
	combat.tick(delta)
	match life:
		Life.DEAD:
			life_timer -= delta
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
			_settle(delta)
			return
	var intent := controller.intent(delta) if controller else UnitIntent.new()
	if intent.attack == UnitIntent.AttackKind.SIEGE:
		combat.start(combat.siege, intent.aim_point, null, 0.0, intent.target_building)
	elif intent.attack != UnitIntent.AttackKind.NONE:
		var attack := combat.ranged if intent.attack == UnitIntent.AttackKind.RANGED else combat.melee
		combat.start(attack, intent.aim_point, intent.target, intent.spread)
	var top_speed := run_speed if intent.run else walk_speed
	if combat.busy > 0.0:
		top_speed *= BUSY_SPEED_FACTOR
	elif combat.reloading():
		top_speed *= RELOAD_SPEED_FACTOR
	top_speed *= intent.slow
	var desired := intent.move * top_speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(desired, ACCELERATION * delta)
	var wants_to_move := intent.move.length() > 0.01
	agent.velocity = horizontal
	if _has_safe_velocity and not (controller is DirectController):
		horizontal = _safe_velocity.limit_length(top_speed if wants_to_move else walk_speed * IDLE_NUDGE_FACTOR)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	move_and_slide()
	var face := intent.face
	if face == Vector3.ZERO and horizontal.length() > FACE_MIN_SPEED and intent.move.length() > 0.1:
		face = horizontal
	if face != Vector3.ZERO:
		var target_yaw := atan2(-face.x, -face.z)
		var rate := GameConfig.TURN_RATE_FAST if intent.turn_fast else TURN_RATE
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-rate * delta))
	if visual:
		visual.set_locomotion_speed(horizontal_speed())
		visual.set_work(intent.work_anim if intent.work_target else "")
	if intent.work_target and is_instance_valid(intent.work_target):
		_do_work(intent.work_target, delta)


func can_gather() -> bool:
	return not gather_rates.is_empty()


func can_build() -> bool:
	return build_rate > 0.0


func gather_rate_for(site: ResourceSite) -> float:
	for entry: String in site.types:
		if gather_rates.has(entry):
			return gather_rates[entry]
	return 0.0


func _do_work(target: Node3D, delta: float) -> void:
	var site := target as ResourceSite
	if site:
		var got := site.take(gather_rate_for(site) * delta)
		if got > 0.0:
			Economy.add(player, site.kind, got)
		return
	var building := target as Building
	if building and building.player == player:
		building.add_build(build_rate * delta)


func _process(_delta: float) -> void:
	if visual == null:
		return
	var direct := controller as DirectController
	var attack := combat.current()
	if direct == null or attack == null or life != Life.ALIVE:
		visual.set_aim(0.0, Quaternion.IDENTITY, true)
		return
	var amount := 1.0 if direct.holding_ready() else 0.0
	var facing := get_global_transform_interpolated().basis.orthonormalized()
	var body_yaw := facing.get_euler().y
	var limit := deg_to_rad(GameConfig.AIM_MAX_TWIST)
	var twist := clampf(angle_difference(body_yaw, direct.aim_yaw), -limit, limit)
	var aim := Basis.from_euler(Vector3(direct.aim_pitch, body_yaw + twist, 0.0))
	visual.set_aim(amount, (aim * facing.inverse()).get_rotation_quaternion(), attack.ranged)


func _settle(delta: float) -> void:
	agent.velocity = Vector3.ZERO
	velocity = Vector3(0.0, 0.0 if is_on_floor() else velocity.y - gravity * delta, 0.0)
	move_and_slide()
	if visual:
		visual.set_locomotion_speed(0.0)
