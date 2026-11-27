extends Node3D

const MUSKETEER_COUNT := 10
const MUSKETEER_SPACING := 1.5
const MUSKETEER_DISTANCE := 2.0
const MUSKETEER_SIDE_OFFSET := 14.0
const DUMMY_COUNT := 5
const DUMMY_SPACING := 2.0
const DUMMY_DISTANCE := 18.0
const ENEMY_COUNT := 3
const ENEMY_SPACING := 2.5
const ENEMY_DISTANCE := 60.0
const AUTOTEST_ARGUMENT := "--autotest="
const TOWN_CENTER_AT := Vector3(-36.0, 0.0, 16.0)
const TOWN_CENTER_YAW := 0.6
const SETTLER_COUNT := 5
const MANOR_AT := Vector3(-48.0, 0.0, 26.0)
const BERRY_BUSHES := [Vector3(-24.0, 0.0, 28.0), Vector3(-21.5, 0.0, 30.5), Vector3(-25.5, 0.0, 31.5), Vector3(-22.5, 0.0, 34.0), Vector3(-19.5, 0.0, 33.0)]
const GOLD_MINE_AT := Vector3(-44.0, 0.0, -10.0)
const FOREST_CENTER := Vector3(-66.0, 0.0, 18.0)
const FOREST_SIZE := Vector2(18.0, 36.0)
const TREE_COUNT := 70
const TREE_SPACING := 2.4
const WORLD_SEED := 3
const ENEMY_TOWN_CENTER_AT := Vector3(40.0, 0.0, -96.0)
const ENEMY_TOWN_YAW := PI - 0.5
const ENEMY_MANOR_AT := Vector3(55.0, 0.0, -106.0)
const ENEMY_BERRY_BUSHES := [Vector3(26.0, 0.0, -106.0), Vector3(23.5, 0.0, -108.5), Vector3(27.5, 0.0, -109.5), Vector3(24.5, 0.0, -112.0), Vector3(21.5, 0.0, -111.0)]
const ENEMY_GOLD_MINE_AT := Vector3(52.0, 0.0, -76.0)
const ENEMY_FOREST_CENTER := Vector3(80.0, 0.0, -98.0)
const ENEMY_WORLD_SEED := 11
const OUTCOME_INTERVAL := 2.0
const ATTACK_NOTICE_COOLDOWN := 15.0

var hero: Unit = null
var rig: CameraRig = null
var rts: RtsControls = null
var session: PlayerSession = null
var hud: Hud = null
var field: Field = null
var town_center: Building = null
var enemy_town_center: Building = null
var enemy_ai: EnemyAI = null
var outcome := ""
var _outcome_timer := OUTCOME_INTERVAL
var _attack_notice := 0.0


func _ready() -> void:
	if not AssetCache.is_ready():
		_show_missing_cache()
		return
	var autotest_dir := _argument(AUTOTEST_ARGUMENT)
	GameConfig.ignore_player_input = autotest_dir != ""
	_build_environment()
	field = Field.new()
	field.name = "Field"
	add_child(field)
	field.build(_grass_texture())
	hero = spawn("Explorer", Vector3.ZERO, {})
	_build_town()
	for index in MUSKETEER_COUNT:
		var x := (index - (MUSKETEER_COUNT - 1) * 0.5) * MUSKETEER_SPACING + MUSKETEER_SIDE_OFFSET
		var musketeer := spawn("Musketeer", Vector3(x, 0.0, -MUSKETEER_DISTANCE), {})
		var ai := AIController.new()
		musketeer.set_controller(ai)
		ai.command(Command.hold())
	for index in DUMMY_COUNT:
		var x := (index - (DUMMY_COUNT - 1) * 0.5) * DUMMY_SPACING
		spawn_dummy(Vector3(x, 0.0, -DUMMY_DISTANCE))
	for index in ENEMY_COUNT:
		var x := (index - (ENEMY_COUNT - 1) * 0.5) * ENEMY_SPACING
		var enemy := spawn("Musketeer", Vector3(x, 0.0, -ENEMY_DISTANCE), {}, GameConfig.ENEMY_PLAYER)
		enemy.name = "Enemy"
		enemy.set_controller(AIController.new())
	rig = CameraRig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rts = RtsControls.new()
	rts.name = "RtsControls"
	add_child(rts)
	session = PlayerSession.new()
	session.name = "PlayerSession"
	session.world = self
	add_child(session)
	session.setup(hero, rig, rts)
	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.track(session)
	enemy_ai = EnemyAI.new()
	enemy_ai.name = "EnemyAI"
	add_child(enemy_ai)
	enemy_ai.setup(self, GameConfig.ENEMY_PLAYER)
	enemy_ai.wave_launched.connect(func(_target: Node3D, size: int) -> void:
		session.notice.emit("The enemy is attacking with %d soldiers!" % size))
	if autotest_dir == "":
		Music.play_category("gameplay")
	else:
		var test := AutoTest.new()
		test.name = "AutoTest"
		test.main = self
		test.out_dir = autotest_dir
		test.scenario = _argument("--scenario=")
		add_child(test)


func spawn(unit_name: String, at: Vector3, selectors: Dictionary, owner_player := GameConfig.LOCAL_PLAYER) -> Unit:
	var unit := Unit.new()
	unit.name = unit_name
	unit.unit_name = unit_name
	unit.selectors = selectors
	unit.player = owner_player
	unit.position = at
	add_child(unit, true)
	return unit


func spawn_settler(at: Vector3, owner_player := GameConfig.LOCAL_PLAYER) -> Unit:
	var settler := spawn("Settler", at, {}, owner_player)
	settler.set_controller(AIController.new())
	return settler


func place_building(unit_name: String, at: Vector3, owner_player: int, complete: bool, yaw := 0.0) -> Building:
	var building := Building.new()
	building.name = unit_name
	building.position = Vector3(at.x, 0.0, at.z)
	building.rotation.y = yaw
	add_child(building, true)
	if not building.setup(unit_name, owner_player, complete):
		building.queue_free()
		return null
	building.trained.connect(_on_trained)
	building.destroyed.connect(func(_building: Building) -> void: field.request_rebake())
	if owner_player == GameConfig.LOCAL_PLAYER:
		building.damaged.connect(_on_building_damaged)
	field.request_rebake()
	return building


func place_resource(unit_name: String, at: Vector3, yaw := 0.0) -> ResourceSite:
	var site := ResourceSite.new()
	site.name = unit_name
	site.position = Vector3(at.x, 0.0, at.z)
	site.rotation.y = yaw
	add_child(site, true)
	if not site.setup(unit_name):
		site.queue_free()
		return null
	site.depleted.connect(func(_site: ResourceSite) -> void: field.request_rebake())
	return site


func _build_town() -> void:
	Economy.reset(GameConfig.LOCAL_PLAYER, GameConfig.STARTING_RESOURCES)
	Economy.reset(GameConfig.ENEMY_PLAYER, GameConfig.STARTING_RESOURCES)
	town_center = _build_town_for(GameConfig.LOCAL_PLAYER, TOWN_CENTER_AT, TOWN_CENTER_YAW, MANOR_AT, BERRY_BUSHES, GOLD_MINE_AT, FOREST_CENTER, WORLD_SEED)
	enemy_town_center = _build_town_for(GameConfig.ENEMY_PLAYER, ENEMY_TOWN_CENTER_AT, ENEMY_TOWN_YAW, ENEMY_MANOR_AT, ENEMY_BERRY_BUSHES, ENEMY_GOLD_MINE_AT, ENEMY_FOREST_CENTER, ENEMY_WORLD_SEED)
	field.bake_now()


func _build_town_for(owner_player: int, center: Vector3, yaw: float, manor_at: Vector3, berries: Array, mine_at: Vector3, forest_center: Vector3, world_seed: int) -> Building:
	var random := RandomNumberGenerator.new()
	random.seed = world_seed
	var home := place_building("TownCenter", center, owner_player, true, yaw)
	if home:
		for index in SETTLER_COUNT:
			spawn_settler(home.spawn_point(index), owner_player)
	place_building("Manor", manor_at, owner_player, true, yaw)
	for at: Vector3 in berries:
		place_resource("BerryBush", at, random.randf() * TAU)
	place_resource("MineGold", mine_at, random.randf() * TAU)
	var placed: Array[Vector3] = []
	var attempts := 0
	while placed.size() < TREE_COUNT and attempts < TREE_COUNT * 20:
		attempts += 1
		var at := forest_center + Vector3(random.randf_range(-0.5, 0.5) * FOREST_SIZE.x, 0.0, random.randf_range(-0.5, 0.5) * FOREST_SIZE.y)
		if placed.any(func(other: Vector3) -> bool: return other.distance_to(at) < TREE_SPACING):
			continue
		placed.append(at)
		place_resource("TreeNewEngland", at, random.randf() * TAU)
	return home


func _process(delta: float) -> void:
	_attack_notice = maxf(0.0, _attack_notice - delta)
	_outcome_timer -= delta
	if outcome != "" or _outcome_timer > 0.0 or session == null:
		return
	_outcome_timer = OUTCOME_INTERVAL
	if not _still_standing(GameConfig.ENEMY_PLAYER):
		outcome = "victory"
		session.notice.emit("Victory! The enemy town has fallen.")
		enemy_ai.set_physics_process(false)
	elif not _still_standing(GameConfig.LOCAL_PLAYER):
		outcome = "defeat"
		session.notice.emit("Defeat. Your town has fallen.")


func _still_standing(owner_player: int) -> bool:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == owner_player and building.is_targetable():
			return true
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == owner_player and unit.is_alive() and unit.can_gather():
			return true
	return false


func _on_building_damaged(building: Building, _amount: float, source: Node) -> void:
	if _attack_notice > 0.0 or not source is Unit:
		return
	_attack_notice = ATTACK_NOTICE_COOLDOWN
	session.notice.emit("Your %s is under attack!" % building.display_name)


func _on_trained(building: Building, unit_name: String) -> void:
	var index := 0
	for node in get_tree().get_nodes_in_group("units"):
		if (node as Node3D).global_position.distance_to(building.spawn_point()) < GameConfig.FORMATION_SPACING * 3.0:
			index += 1
	var unit: Unit = null
	if unit_name == "Settler":
		unit = spawn_settler(building.spawn_point(index), building.player)
	else:
		unit = spawn(unit_name, building.spawn_point(index), {}, building.player)
		unit.set_controller(AIController.new())
	if unit and unit.visual and building.player == GameConfig.LOCAL_PLAYER:
		unit.visual.sounds.voice("Select")


func spawn_dummy(at: Vector3) -> Unit:
	var dummy := spawn("Musketeer", at, {}, GameConfig.ENEMY_PLAYER)
	dummy.name = "Dummy"
	dummy.aggressive = false
	dummy.is_dummy = true
	dummy.population = 0
	var ai := AIController.new()
	dummy.set_controller(ai)
	ai.command(Command.hold())
	dummy.died.connect(func(_unit: Unit) -> void:
		get_tree().create_timer(GameConfig.DUMMY_RESPAWN_SECONDS).timeout.connect(func() -> void: spawn_dummy(at)))
	return dummy


func _argument(prefix: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.substr(prefix.length())
	return ""


func _grass_texture() -> String:
	var textures: Array = AssetCache.manifest.get("textures", [])
	var files: Dictionary = AssetCache.manifest.get("files", {})
	for relative: String in textures:
		var meta: Dictionary = files.get(relative, {}).get("meta", {})
		if relative.contains("grass") and meta.get("alpha", "none") == "none":
			return relative
	return textures[0] if not textures.is_empty() else ""


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.35, 0.52, 0.78)
	sky_material.sky_horizon_color = Color(0.72, 0.78, 0.82)
	sky_material.ground_horizon_color = Color(0.6, 0.62, 0.58)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_density = 0.002
	environment.fog_light_color = Color(0.72, 0.78, 0.82)
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)


func _show_missing_cache() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = "3rdAge\n\n" + AssetCache.error
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	layer.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	push_error(AssetCache.error)
