extends Node3D

const REVOLUTION_MILITIA := "xpColonialMilitia"
const INACTIVE_AI := "ailoaderinactive"
const AGE_SOUND := "AgeAdvance"
const REVOLUTION_TRACK := "revolootin"
const REVOLUTION_SOUND := "UI_StrategyWarning"
const WON_TRACK := "niceterium"
const WON_REVOLT_OR_TRADE_TRACK := "geluaustrinum"
const LOST_TRACK := "ludusperditus"
const SOCKET_TYPE := "tradepostsocket"
const CampLights := preload("res://scripts/sim/camp_lights.gd")
const MatchStats := preload("res://scripts/sim/match_stats.gd")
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
const CRATE_TYPE := "abstractresourcecrate"
const CRATE_ARC := 0.28
const CRATE_DISTANCE := 4.5
const MANOR_AT := Vector3(-48.0, 0.0, 26.0)
const BERRY_BUSHES := [Vector3(-24.0, 0.0, 28.0), Vector3(-21.5, 0.0, 30.5), Vector3(-25.5, 0.0, 31.5), Vector3(-22.5, 0.0, 34.0), Vector3(-19.5, 0.0, 33.0)]
const GOLD_MINE_AT := Vector3(-44.0, 0.0, -10.0)
const FOREST_CENTER := Vector3(-66.0, 0.0, 18.0)
const FOREST_SIZE := Vector2(18.0, 36.0)
const TREE_COUNT := 70
const TREE_SPACING := 2.4
const WORLD_SEED := 3
const SPAWN_LIFT := 0.1
const TREE_MAX_STEP := 0.8
const ENEMY_TOWN_CENTER_AT := Vector3(40.0, 0.0, -96.0)
const ENEMY_TOWN_YAW := PI - 0.5
const ENEMY_MANOR_AT := Vector3(55.0, 0.0, -106.0)
const ENEMY_BERRY_BUSHES := [Vector3(26.0, 0.0, -106.0), Vector3(23.5, 0.0, -108.5), Vector3(27.5, 0.0, -109.5), Vector3(24.5, 0.0, -112.0), Vector3(21.5, 0.0, -111.0)]
const ENEMY_GOLD_MINE_AT := Vector3(52.0, 0.0, -76.0)
const ENEMY_FOREST_CENTER := Vector3(80.0, 0.0, -98.0)
const ENEMY_WORLD_SEED := 11
const ATTACK_NOTICE_COOLDOWN := 15.0
const HERO_OFFSET := Vector3(6.0, 0.0, 6.0)
const SQUAD_OFFSET := Vector3(10.0, 0.0, 2.0)
const START_CLEARANCE := 14.0
const TRAIL_CLEARANCE := 3.5
const SOLID_RADIUS := 1.5
const PASSABLE_FLAG := "NonCollideable"
const CLEAR_STEP := 1.0
const CLEAR_REACH := 14.0
const CLEAR_DIRECTIONS := 16
const FOOTPRINT_POINTS := 8
const START_RING := 0.36
const START_STEPS := 48
const START_FLATNESS := 1.5
const START_PROBE := 8.0
const NEARBY_RESOURCE := 35.0
const MIN_NEARBY_TREES := 12
const PROP_COLLIDER_RADIUS := 0.8
const GRASS_CLEARANCE := 1.0
const OPEN_GROUND_SLOPE := 0.6
const SNOWY_SHARE := 0.3
const FOG_SCENARIOS := ["sky", "fog", "fog_compare", "fog_teams", "fog_effects", "cheat_check"]

var hero: Unit = null
var rig: CameraRig = null
var rts: RtsControls = null
var session: PlayerSession = null
var hud: Hud = null
var match_started_msec := 0
var field: Field = null
var town_center: Building = null
var enemy_town_center: Building = null
var enemy_ai: EnemyAI = null
var bots: Array[EnemyAI] = []
var scenario_ais: Array[ScenarioAI] = []
var starts := {}
var practice := false
var map_load_ms := 0
var outcome := ""
var _attack_notice := {}
var sky: SkyCycle = null
var fog: FogOfWar = null
var treasures: Treasures = null
var camp_lights: CampLights = null
var campaign: Campaign = null
var trade_routes: TradeRoutes = null
var victory: Victory = null
var stats: MatchStats = null
var _result: Array = []
var _spawn_slots: Dictionary = {}
var modes: Modes = null
var powers: Powers = null
var _autotest_dir := ""
var _trail_lines: Array[PackedVector2Array] = []
var _trail_boxes: Array[Rect2] = []
var moved_objects := 0


func _ready() -> void:
	if not AssetCache.is_ready():
		_show_missing_cache()
		return
	var autotest_dir := _argument(AUTOTEST_ARGUMENT)
	GameConfig.ignore_player_input = autotest_dir != ""
	var map_argument := _argument("--map=")
	if map_argument != "":
		MatchSetup.map_id = map_argument
	var civ_argument := _argument("--civ=")
	var enemy_argument := _argument("--enemy-civ=")
	if MatchSetup.civ_from_label(civ_argument) != "":
		MatchSetup.slots[0]["civ"] = MatchSetup.civ_from_label(civ_argument)
	if MatchSetup.civ_from_label(enemy_argument) != "":
		MatchSetup.slots[1]["civ"] = MatchSetup.civ_from_label(enemy_argument)
		MatchSetup.name_bots()
	var level_argument := _argument("--difficulty=")
	for level in MatchSetup.DIFFICULTIES.size():
		if MatchSetup.DIFFICULTIES[level].to_lower() == level_argument.to_lower():
			MatchSetup.slots[1]["difficulty"] = level
	if autotest_dir != "" and not _argument("--scenario=") in FOG_SCENARIOS:
		MatchSetup.fog_of_war = false
	MatchSetup.apply()
	Net.world = self
	_autotest_dir = autotest_dir
	var started := Time.get_ticks_msec()
	match_started_msec = started
	WorldMap.use(MapData.load_map(MatchSetup.map_id) if MatchSetup.map_id != MatchSetup.HANDMADE_MAP else null)
	if Campaign.applies(WorldMap.data):
		Campaign.configure(WorldMap.data)
	Techs.setup_match()
	HomeCity.setup_match()
	practice = not Net.online() and WorldMap.data == null and MatchSetup.players() == [GameConfig.LOCAL_PLAYER, GameConfig.ENEMY_PLAYER]
	_build_environment()
	if Campaign.applies(WorldMap.data):
		campaign = Campaign.new()
		campaign.name = "Campaign"
		add_child(campaign)
		campaign.setup(self, WorldMap.data)
	starts = _choose_starts() if campaign == null else _campaign_starts()
	field = Field.new()
	field.name = "Field"
	field.navigation_enabled = Net.simulates()
	add_child(field)
	field.build(starts.values())
	if WorldMap.data:
		_place_map_objects(not Net.simulates())
	WaterGrid.build_for_map()
	Economy.age_started.connect(_on_age_started)
	Economy.age_reached.connect(_on_age_reached)
	Economy.wonder_finished.connect(_on_wonder_finished)
	Techs.researched.connect(_on_researched)
	HomeCity.shipment_ready.connect(_on_shipment_ready)
	HomeCity.shipment_sent.connect(_on_shipment_sent)
	HomeCity.shipment_arrived.connect(_on_shipment_arrived)
	HomeCity.shipment_cancelled.connect(_on_shipment_cancelled)
	Techs.revolted.connect(_on_revolted)
	Techs.units_granted.connect(_on_units_granted)
	Techs.transform_requested.connect(_on_transform_requested)
	Techs.muster_requested.connect(_on_muster_requested)
	_build_map_features()
	if Net.is_client():
		_place_treasures()
		map_load_ms = Time.get_ticks_msec() - started
		Net.hero_ready.connect(_setup_player, CONNECT_ONE_SHOT)
		Net.client_loaded()
		_finish_ready()
		return
	if campaign:
		map_load_ms = Time.get_ticks_msec() - started
		_start_campaign()
		return
	var local := GameConfig.local_player
	var home: Vector3 = starts.get(local, Vector3.ZERO)
	var squad_at := Vector3(MUSKETEER_SIDE_OFFSET, 0.0, -MUSKETEER_DISTANCE)
	if practice:
		hero = spawn(hero_unit(local), Vector3.ZERO, _civ(local), local)
	else:
		var outward := _outward(home)
		hero = spawn(hero_unit(local), home + outward * HERO_OFFSET.z + outward.cross(Vector3.UP) * HERO_OFFSET.x, _civ(local), local)
		squad_at = home + outward * SQUAD_OFFSET.x + outward.cross(Vector3.UP) * SQUAD_OFFSET.z
	hero.is_hero = true
	_build_town()
	_place_treasures()
	if _starting_squad():
		_spawn_squad(local, squad_at)
	if Net.is_host():
		for player in MatchSetup.players():
			if player != local and not MatchSetup.is_bot(player):
				_spawn_remote_human(player)
	if practice:
		for index in DUMMY_COUNT:
			var x := (index - (DUMMY_COUNT - 1) * 0.5) * DUMMY_SPACING
			spawn_dummy(Vector3(x, 0.0, -DUMMY_DISTANCE))
		for index in ENEMY_COUNT:
			var x := (index - (ENEMY_COUNT - 1) * 0.5) * ENEMY_SPACING
			var enemy := spawn("Musketeer", Vector3(x, 0.0, -ENEMY_DISTANCE), _civ(GameConfig.ENEMY_PLAYER), GameConfig.ENEMY_PLAYER)
			enemy.name = "Enemy"
			enemy.set_controller(AIController.new())
	map_load_ms = Time.get_ticks_msec() - started
	_setup_player(hero)
	for player in MatchSetup.players():
		if not MatchSetup.is_bot(player):
			continue
		_start_bot(player)
	if Net.is_host():
		Net.host_waiting()
	_finish_ready()


func _start_bot(player: int) -> EnemyAI:
	var bot := EnemyAI.new()
	bot.name = "EnemyAI%d" % player
	add_child(bot)
	bot.setup(self, player)
	bot.wave_launched.connect(func(target: Node3D, size: int) -> void:
		if target == null:
			return
		var text := "%s is attacking with %d soldiers!" % [str(MatchSetup.slot_of(player).get("name", "The enemy")), size]
		for human in MatchSetup.players():
			if not MatchSetup.is_bot(human) and GameConfig.is_enemy(player, human):
				_tell(human, text))
	bots.append(bot)
	if enemy_ai == null and GameConfig.is_enemy(GameConfig.local_player, player):
		enemy_ai = bot
	return bot


func take_over_simulation() -> void:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.puppet:
			building.puppet = false
			adopt_building(building)
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or not unit.puppet:
			continue
		unit.puppet = false
		if unit.agent:
			unit.agent.avoidance_enabled = true
		if unit == hero:
			continue
		if not unit.controller is DirectController:
			unit.set_controller(AIController.new())
	if field:
		field.navigation_enabled = true
		field.request_rebake()
	for player in MatchSetup.players():
		if MatchSetup.is_bot(player) and not bots.any(func(bot: EnemyAI) -> bool: return bot.player == player):
			_start_bot(player)


func adopt_building(building: Building) -> void:
	if not building.trained.is_connected(_on_trained):
		building.trained.connect(_on_trained)
		building.researched_here.connect(_on_researched_here)
		building.destroyed.connect(func(lost: Building) -> void:
			field.request_rebake()
			if Net.simulates():
				Techs.building_lost(lost.player, lost.global_position))
		if building.unit_name == TradeRoutes.POST and trade_routes:
			trade_routes.claim(building)
		if not MatchSetup.is_bot(building.player):
			building.damaged.connect(_on_building_damaged)


func _campaign_starts() -> Dictionary:
	var found := {}
	for obj: Dictionary in WorldMap.data.objects:
		var player := int(obj.get("player", 0))
		if player <= 0 or not MatchSetup.players().has(player):
			continue
		var at := WorldMap.data.to_world(obj["at"])
		if not found.has(player) or str(obj.get("proto", "")) == "TownCenter":
			found[player] = Vector3(at.x, 0.0, at.z)
	for player in MatchSetup.players():
		if not found.has(player):
			found[player] = Vector3.ZERO
	return found


func _start_campaign() -> void:
	var local := GameConfig.local_player
	hero = campaign.place_objects()
	if hero == null:
		var home: Vector3 = starts.get(local, Vector3.ZERO)
		hero = spawn(hero_unit(local), home + Vector3(3.0, 0.0, 3.0), _civ(local), local)
	hero.is_hero = true
	hero.title = Techs.unit_display(local, hero.unit_name)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.unit_name == "TownCenter":
			if building.player == local and town_center == null:
				town_center = building
			elif enemy_town_center == null and GameConfig.is_enemy(local, building.player):
				enemy_town_center = building
	_place_treasures()
	field.bake_now()
	_setup_player(hero)
	campaign.objectives_changed.connect(hud.show_objectives)
	campaign.dialogue.connect(hud.show_dialogue)
	campaign.ended.connect(_on_campaign_ended)
	for player in MatchSetup.players():
		var plan: Dictionary = WorldMap.data.player_ai.get(str(player), {}) if WorldMap.data else {}
		var script := str(plan.get("script", ""))
		var params: Dictionary = plan.get("params", {})
		if script.to_lower() == INACTIVE_AI or str(params.get("cvInactiveAI", "false")) == "true":
			continue
		if MatchSetup.is_bot(player) and _owns_town_center(player):
			var bot := EnemyAI.new()
			bot.name = "EnemyAI%d" % player
			add_child(bot)
			bot.setup(self, player)
			if script != "":
				bot.apply_script(script, params)
			bots.append(bot)
			if enemy_ai == null and GameConfig.is_enemy(local, player):
				enemy_ai = bot
		elif MatchSetup.is_bot(player) and script != "":
			var army := ScenarioAI.new()
			army.setup(self, player, script, params)
			add_child(army)
			scenario_ais.append(army)
	_finish_ready()


func _owns_town_center(player: int) -> bool:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.unit_name == "TownCenter":
			return true
	return false


func _on_campaign_ended(victory: bool) -> void:
	if outcome != "":
		return
	outcome = "victory" if victory else "defeat"
	var xp := roundi(HomeCity.finish_match(GameConfig.local_player))
	session.notice.emit(("Victory! The scenario is won.  +%d Home City XP" if victory else "Defeat. The scenario is lost.  +%d Home City XP") % xp)
	var reason := "The scenario is won." if victory else "The scenario is lost."
	if victory:
		var next := CampaignBook.complete(MatchSetup.map_id)
		if not next.is_empty():
			session.notice.emit("Next scenario unlocked: %s" % str(next.get("title", "")))
			reason += " Next scenario unlocked: %s" % str(next.get("title", ""))
	_show_result(outcome, reason, xp)
	for bot in bots:
		bot.set_physics_process(false)


func _build_map_features() -> void:
	modes = Modes.new()
	modes.setup(self)
	add_child(modes)
	powers = Powers.new()
	powers.setup(self)
	add_child(powers)
	trade_routes = TradeRoutes.new()
	add_child(trade_routes)
	trade_routes.setup()
	treasures = Treasures.new()
	treasures.name = "Treasures"
	add_child(treasures)
	treasures.collected.connect(func(player: int, text: String) -> void: _tell(player, text))
	camp_lights = CampLights.new()
	camp_lights.name = "CampLights"
	add_child(camp_lights)


func _place_treasures() -> void:
	if treasures:
		treasures.setup(self)


func _finish_ready() -> void:
	Economy.start_economy()
	stats = MatchStats.new()
	add_child(stats)
	stats.setup(self)
	if campaign == null:
		victory = Victory.new()
		victory.setup(self)
		add_child(victory)
	if rig and rig.camera and (_autotest_dir == "" or OS.get_cmdline_user_args().has("--warmup")):
		var started := Time.get_ticks_msec()
		var warmup := ShaderWarmup.run(self, rig.camera)
		warmup.finished.connect(func(drawn: int) -> void: print("shader warm-up: %d models and effects in %d ms" % [drawn, Time.get_ticks_msec() - started]))
	if OS.get_cmdline_user_args().has("--motion-log"):
		var motion_log: Node = preload("res://scripts/dev/motion_log.gd").new()
		motion_log.name = "MotionLog"
		motion_log.set("main", self)
		add_child(motion_log)
	if _autotest_dir == "":
		Music.play_category("gameplay")
		var battle_music := BattleMusic.new()
		battle_music.name = "BattleMusic"
		add_child(battle_music)
	else:
		var test := AutoTest.new()
		test.name = "AutoTest"
		test.main = self
		test.out_dir = _autotest_dir
		test.scenario = _argument("--scenario=")
		add_child(test)


func _setup_player(hero_unit: Unit) -> void:
	hero = hero_unit
	rig = CameraRig.new()
	rig.name = "CameraRig"
	add_child(rig)
	rts = RtsControls.new()
	rts.name = "RtsControls"
	rts.player = GameConfig.local_player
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
	Net.notice_received.connect(func(text: String) -> void: session.notice.emit(text))
	if sky:
		sky.follow = rig.camera
		sky.rts_view = rig.mode == CameraRig.Mode.RTS
		rig.mode_changed.connect(func(mode: CameraRig.Mode) -> void: sky.rts_view = mode == CameraRig.Mode.RTS)
	fog = FogOfWar.new()
	fog.name = "FogOfWar"
	add_child(fog)
	fog.setup(session, field)
	if trade_routes:
		trade_routes.attach_fog(fog)


func squad_unit(player: int) -> String:
	var trained := {}
	for building: Dictionary in Economy.civ_entry(player).get("buildings", []):
		if not Techs.types_of(str(building.get("name", ""))).has("abstractbarracks2"):
			continue
		for entry: Variant in Building._list(AssetCache.unit(str(building.get("name", ""))).get("proto", {}).get("train", [])):
			trained[str(entry.get("#text", "")) if entry is Dictionary else str(entry)] = true
	var ranked: Array = []
	for entry: Dictionary in Economy.civ_entry(player).get("units", []):
		var name := str(entry.get("name", ""))
		var types := Techs.types_of(name)
		var lowered := name.to_lower()
		if int(entry.get("age", 0)) > 1 or AssetCache.unit(name).is_empty() or not types.has("abstractinfantry") or types.has("hero"):
			continue
		if lowered.contains("merc") or lowered.contains("consulate") or lowered.contains("native"):
			continue
		var score := (2 if trained.has(name) else 0) + (1 if types.has("abstractgunpowdertrooper") else 0)
		ranked.append([score, name])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	return str(ranked[0][1]) if not ranked.is_empty() else "Musketeer"


func _starting_squad() -> bool:
	return _autotest_dir != ""


func _spawn_squad(player: int, at: Vector3) -> void:
	var soldier := squad_unit(player)
	for index in MUSKETEER_COUNT:
		var x := (index - (MUSKETEER_COUNT - 1) * 0.5) * MUSKETEER_SPACING
		var musketeer := spawn(soldier, at + Vector3(x, 0.0, 0.0), _civ(player), player)
		var ai := AIController.new()
		musketeer.set_controller(ai)
		ai.command(Command.hold())


func hero_unit(player: int) -> String:
	for name: Variant in Techs.civ_rules(player).get("starting_units", []):
		if Techs.types_of(str(name)).has("hero") and not AssetCache.unit(str(name)).is_empty():
			return str(name)
	return "Explorer"


func _spawn_remote_human(player: int) -> void:
	var home: Vector3 = starts[player]
	var outward := _outward(home)
	var remote_hero := spawn(hero_unit(player), home + outward * HERO_OFFSET.z + outward.cross(Vector3.UP) * HERO_OFFSET.x, _civ(player), player)
	remote_hero.is_hero = true
	var direct := DirectController.new()
	direct.remote = true
	remote_hero.set_controller(direct)
	Net.remote_heroes[player] = {"hero": remote_hero, "direct": direct, "ai": AIController.new()}
	if _starting_squad():
		_spawn_squad(player, home + outward * SQUAD_OFFSET.x + outward.cross(Vector3.UP) * SQUAD_OFFSET.z)


func tell_all(text: String) -> void:
	for player in MatchSetup.players():
		if not MatchSetup.is_bot(player):
			_tell(player, text)


func _on_wonder_finished(building: Building) -> void:
	var tech := str(Techs.wonders.get(building.unit_name, ""))
	if tech == "" or Techs.entry(tech).is_empty() or not Net.simulates():
		return
	Techs.activate(building.player, tech)
	Net.world_event("tech", [building.player, tech])
	var index := 0
	for item: Array in HomeCity.shipped(tech, building.player):
		for count in int(item[1]):
			_deliver_unit(building.player, str(item[0]), building, index)
			index += 1
	var shipment := HomeCity.card_text(tech, building.player)
	_tell(building.player, "%s is built%s" % [Techs.display(tech), (" and ships " + shipment) if shipment != "" else ""])


func _tell(player: int, text: String) -> void:
	if player == GameConfig.local_player:
		if session:
			session.notice.emit(text)
	else:
		Net.notify(player, text)


func cheat_victory(player: int) -> void:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and GameConfig.is_enemy(player, building.player) and building.is_targetable():
			building.take_damage(building.hp + 1.0, "Siege", null)
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and GameConfig.is_enemy(player, unit.player) and unit.is_targetable():
			unit.is_hero = false
			unit.take_damage(unit.hp + 1.0, "Siege", null)


func chat(text: String) -> void:
	if Cheats.is_cheat(text):
		if not MatchSetup.cheats:
			session.notice.emit("Cheats are off in this match.")
			return
		if Net.is_client():
			Net.request_cheat(text)
			if Cheats.reveals(text) and fog:
				fog.reveal()
			return
		session.notice.emit("Cheat: %s" % Cheats.apply(text, GameConfig.local_player, self))
		return
	if Net.online():
		Lan.send_chat(text)
	else:
		session.notice.emit("%s: %s" % [MatchSetup.player_name, text])


func player_left(player: int) -> void:
	Net.remote_heroes.erase(player)
	if session:
		session.notice.emit("%s left the game." % str(MatchSetup.slot_of(player).get("name", "A player")))


func spawn_record(record: Array) -> Node3D:
	match str(record[0]):
		"u":
			var unit := Unit.new()
			unit.name = str(record[2])
			unit.unit_name = str(record[2])
			unit.player = int(record[3])
			unit.selectors = record[7]
			unit.is_hero = bool(record[6])
			unit.is_dummy = bool(record[9])
			unit.puppet = true
			unit.position = record[4]
			unit.rotation.y = float(record[5])
			add_child(unit, true)
			unit.hp = float(record[8])
			if unit.player == GameConfig.local_player and not unit.is_hero:
				unit.set_controller(RemoteController.new())
			return unit
		"b":
			var building := Building.new()
			building.name = str(record[2])
			building.position = record[4]
			building.rotation.y = float(record[5])
			building.puppet = true
			add_child(building, true)
			if not building.setup(str(record[2]), int(record[3]), false):
				building.queue_free()
				return null
			building.apply_state(float(record[7]), float(record[6]), 0.0, [])
			return building
		"r":
			var site := place_resource(str(record[2]), record[3], float(record[4]))
			if site:
				site.position = record[3]
				site.amount = float(record[5])
			return site
	return null


func spawn(unit_name: String, at: Vector3, selectors: Dictionary, owner_player := GameConfig.LOCAL_PLAYER) -> Unit:
	var unit := Unit.new()
	unit.name = unit_name
	unit.unit_name = unit_name
	unit.selectors = Factions.resolve(selectors, unit_name)
	unit.player = owner_player
	unit.position = Vector3(at.x, WorldMap.height(at.x, at.z) + SPAWN_LIFT, at.z)
	add_child(unit, true)
	Net.register(unit)
	Economy.invalidate_counts()
	return unit


func spawn_settler(at: Vector3, owner_player := GameConfig.LOCAL_PLAYER) -> Unit:
	var settler := spawn(Economy.villager_for(owner_player), at, _civ(owner_player), owner_player)
	settler.set_controller(AIController.new())
	return settler


func place_building(unit_name: String, at: Vector3, owner_player: int, complete: bool, yaw := 0.0) -> Building:
	var building := Building.new()
	building.name = unit_name
	building.position = Vector3(at.x, Placement.settled_height(unit_name, at, yaw), at.z)
	building.rotation.y = yaw
	add_child(building, true)
	if not building.setup(unit_name, owner_player, complete):
		building.queue_free()
		return null
	adopt_building(building)
	if field and field.grass:
		field.grass.clear_area(building.global_position, building.radius + GRASS_CLEARANCE)
	field.request_rebake()
	Net.register(building)
	Economy.invalidate_counts()
	return building


func place_resource(unit_name: String, at: Vector3, yaw := 0.0) -> ResourceSite:
	var site := ResourceSite.new()
	site.name = unit_name
	site.position = Vector3(at.x, WorldMap.height(at.x, at.z), at.z)
	site.rotation.y = yaw
	add_child(site, true)
	if not site.setup(unit_name):
		site.queue_free()
		return null
	site.depleted.connect(func(_site: ResourceSite) -> void: field.request_rebake())
	Net.register(site)
	return site


func _build_town() -> void:
	for player in MatchSetup.players():
		var civ_resources: Dictionary = Techs.civ_rules(player).get("resources", {})
		Economy.reset(player, civ_resources if not civ_resources.is_empty() else GameConfig.STARTING_RESOURCES)
	var handmade := WorldMap.data == null
	for player in MatchSetup.players():
		var center: Vector3 = starts[player]
		var built: Building = null
		if handmade and center.is_equal_approx(TOWN_CENTER_AT):
			built = _build_town_for(player, center, TOWN_CENTER_YAW, MANOR_AT, BERRY_BUSHES, GOLD_MINE_AT, FOREST_CENTER, WORLD_SEED)
		elif handmade and center.is_equal_approx(ENEMY_TOWN_CENTER_AT):
			built = _build_town_for(player, center, ENEMY_TOWN_YAW, ENEMY_MANOR_AT, ENEMY_BERRY_BUSHES, ENEMY_GOLD_MINE_AT, ENEMY_FOREST_CENTER, ENEMY_WORLD_SEED)
		else:
			built = _build_generated_town(player, center)
		if player == GameConfig.local_player:
			town_center = built
		elif enemy_town_center == null and GameConfig.is_enemy(GameConfig.local_player, player):
			enemy_town_center = built
	field.bake_now()


func _build_generated_town(owner_player: int, center: Vector3) -> Building:
	var random := RandomNumberGenerator.new()
	random.seed = MatchSetup.game_seed + owner_player * 101
	var outward := _outward(center)
	var yaw := atan2(-outward.x, -outward.z)
	var side := outward.cross(Vector3.UP)
	var manor_at := center + outward * 12.0 - side * 10.0
	var berries: Array = []
	if _count_nearby(center, "BerryBush") == 0:
		var berry_center := _open_ground(center - outward * 4.0 + side * 13.0, center, 4.0)
		for index in 5:
			berries.append(berry_center + Vector3(cos(index * 1.3) * 2.6, 0.0, sin(index * 1.3) * 2.6))
	var mine_at := _open_ground(center + side * -2.0 - outward * 16.0, center, 2.5) if _count_nearby(center, "AbstractMine") == 0 else Vector3.INF
	var forest_at := _open_ground(center + outward * -2.0 - side * 24.0, center, 6.0) if _count_nearby(center, "Tree") < MIN_NEARBY_TREES else Vector3.INF
	return _build_town_for(owner_player, center, yaw, manor_at, berries, mine_at, forest_at, random.seed)


func _build_town_for(owner_player: int, center: Vector3, yaw: float, manor_at: Vector3, berries: Array, mine_at: Vector3, forest_center: Vector3, world_seed: int) -> Building:
	var random := RandomNumberGenerator.new()
	random.seed = world_seed
	var home := place_building("TownCenter", center, owner_player, true, yaw)
	if home:
		_place_starting_units(home, owner_player, yaw)
	var house := Economy.house_for(owner_player)
	var house_at: Variant = Placement.find_spot(self, house, manor_at, yaw, owner_player, 0.0, 12.0, random) if WorldMap.data else manor_at
	if house_at != null:
		place_building(house, house_at, owner_player, true, yaw)
	for at: Vector3 in berries:
		if not WorldMap.is_water(at.x, at.z) and Placement.slope(at, 1.0) <= TREE_MAX_STEP:
			place_resource("BerryBush", at, random.randf() * TAU)
	if mine_at != Vector3.INF:
		place_resource("MineGold", mine_at, random.randf() * TAU)
	if forest_center == Vector3.INF:
		return home
	var placed: Array[Vector3] = []
	var attempts := 0
	while placed.size() < TREE_COUNT and attempts < TREE_COUNT * 20:
		attempts += 1
		var at := forest_center + Vector3(random.randf_range(-0.5, 0.5) * FOREST_SIZE.x, 0.0, random.randf_range(-0.5, 0.5) * FOREST_SIZE.y)
		if placed.any(func(other: Vector3) -> bool: return other.distance_to(at) < TREE_SPACING):
			continue
		if WorldMap.is_water(at.x, at.z) or Placement.slope(at, 1.0) > TREE_MAX_STEP:
			continue
		placed.append(at)
		place_resource(_tree_kind(), at, random.randf() * TAU)
	return home


func _place_starting_units(home: Building, owner_player: int, yaw: float) -> void:
	var listed: Array = Techs.civ_rules(owner_player).get("town_starting_units", [])
	var names: Array = listed.duplicate() if not listed.is_empty() else range(SETTLER_COUNT).map(func(_index: int) -> String: return Economy.villager_for(owner_player))
	var hero_name := hero_unit(owner_player)
	for extra: Variant in Techs.civ_rules(owner_player).get("starting_units", []):
		if str(extra) != hero_name and str(extra) != "Explorer":
			names.append(str(extra))
	var crates: Array = names.filter(func(name: Variant) -> bool: return Techs.types_of(str(name)).has(CRATE_TYPE))
	var people: Array = names.filter(func(name: Variant) -> bool: return not crates.has(name))
	var gatherers: Array[Unit] = []
	for index in people.size():
		var unit_name := str(people[index])
		if AssetCache.unit(unit_name).is_empty():
			continue
		if Techs.types_of(unit_name).has(ResourceSite.HERD_TYPE.to_lower()):
			var animal := place_resource(unit_name, home.spawn_point(index), randf() * TAU)
			if animal:
				animal.claim_herd(owner_player)
			continue
		if unit_name == Economy.villager_for(owner_player):
			gatherers.append(spawn_settler(home.spawn_point(index), owner_player))
		else:
			var unit := spawn(unit_name, home.spawn_point(index), _civ(owner_player), owner_player)
			unit.set_controller(AIController.new())
			gatherers.append(unit)
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var sites: Array[ResourceSite] = []
	for index in crates.size():
		var angle := (index - (crates.size() - 1) * 0.5) * CRATE_ARC
		var at := home.global_position + forward.rotated(Vector3.UP, angle + PI) * (home.radius + CRATE_DISTANCE)
		var crate := place_resource(str(crates[index]), at, yaw)
		if crate:
			sites.append(crate)
	_collect_crates(gatherers, sites)


func _collect_crates(gatherers: Array[Unit], sites: Array[ResourceSite]) -> void:
	var turn := 0
	for unit: Unit in gatherers:
		var ai := unit.controller as AIController if unit else null
		var wanted := sites.filter(func(site: ResourceSite) -> bool: return unit != null and unit.can_gather() and unit.gather_rate_for(site) > 0.0)
		if ai == null or wanted.is_empty():
			continue
		for index in wanted.size():
			ai.command(Command.gather(wanted[(turn + index) % wanted.size()]), index > 0)
		turn += 1


func _process(delta: float) -> void:
	for player: int in _attack_notice.keys():
		_attack_notice[player] = maxf(0.0, float(_attack_notice[player]) - delta)



func _announce_revolution(player: int, tech: String) -> void:
	if session == null or hud == null:
		return
	var nation := Techs.display(tech) if tech != "" else "a new nation"
	if player == GameConfig.local_player:
		Sfx.play_flat(REVOLUTION_SOUND)
		Music.play_special(REVOLUTION_TRACK)
		hud.show_banner("Revolution!", "You have broken with %s. Long live %s!" % [HomeCity.city_name(MatchSetup.civ_selector(player)), nation])
	else:
		session.notice.emit("%s has revolted: %s" % [str(MatchSetup.slot_of(player).get("name", "Player %d" % player)), nation])


func finish_local(result: String, text: String) -> void:
	if outcome != "" or session == null:
		return
	outcome = result
	var xp := roundi(HomeCity.finish_match(GameConfig.local_player))
	session.notice.emit("%s  +%d Home City XP" % [text, xp])
	_show_result(result, text, xp)
	if result == "victory":
		for bot in bots:
			if GameConfig.is_enemy(GameConfig.local_player, bot.player):
				bot.set_physics_process(false)


func _show_result(result: String, text: String, xp: int) -> void:
	if hud == null:
		return
	var report: Dictionary = stats.report() if stats else {}
	var seconds := float(report.get("elapsed", (Time.get_ticks_msec() - match_started_msec) / 1000.0))
	_result = [result, text, xp, seconds / 60.0, report]
	hud.show_result(result, text, xp, seconds / 60.0, report)
	_play_result_music(result)


func _play_result_music(result: String) -> void:
	if result != "victory":
		Music.play_special(LOST_TRACK)
		return
	var local := GameConfig.local_player
	var by_trade := victory != null and victory.out.values().has(Victory.MONOPOLY) and str(victory.out.get(local, "")) != Victory.MONOPOLY
	if (by_trade or Techs.revolted_player(local)) and Music.play_special(WON_REVOLT_OR_TRADE_TRACK):
		return
	Music.play_special(WON_TRACK)


func has_result() -> bool:
	return not _result.is_empty()


func show_summary() -> void:
	if hud and has_result():
		hud.show_result(_result[0], _result[1], _result[2], _result[3], _result[4], false)


func can_resign() -> bool:
	return victory != null and outcome == "" and victory.can_resign(GameConfig.local_player)


func resign_local() -> void:
	if not can_resign():
		return
	if Net.is_client():
		Net.request_resign()
	else:
		victory.resign(GameConfig.local_player)


func _on_building_damaged(building: Building, _amount: float, source: Node) -> void:
	if float(_attack_notice.get(building.player, 0.0)) > 0.0 or not source is Unit:
		return
	_attack_notice[building.player] = ATTACK_NOTICE_COOLDOWN
	_tell(building.player, "Your %s is under attack!" % building.display_name)


func _on_trained(building: Building, unit_name: String) -> void:
	var index := 0
	var frame := Engine.get_physics_frames()
	var last: Array = _spawn_slots.get(building.get_instance_id(), [-1, 0])
	if int(last[0]) == frame:
		index = int(last[1])
	else:
		for node in get_tree().get_nodes_in_group("units"):
			if (node as Node3D).global_position.distance_to(building.spawn_point()) < GameConfig.FORMATION_SPACING * 3.0:
				index += 1
	if int(last[0]) != frame:
		_spawn_slots.clear()
	_spawn_slots[building.get_instance_id()] = [frame, index + 1]
	var unit: Unit = null
	var at := building.spawn_point(index)
	if Placement.is_water_building(building.unit_name) and WaterGrid.current:
		var water: Variant = WaterGrid.current.nearest_water(building.global_position, 20)
		if water != null:
			at = (water as Vector3) + Vector3(index % 3 * 3.0, 0.0, 0.0)
	if Techs.types_of(unit_name).has(ResourceSite.HERD_TYPE.to_lower()):
		var animal := place_resource(unit_name, at, randf() * TAU)
		if animal:
			animal.claim_herd(building.player)
		return
	var members := Techs.army_members(building.player, unit_name)
	if not members.is_empty():
		var army := spawn_army(building, members, index)
		_spawn_slots[building.get_instance_id()] = [frame, index + maxi(army.size(), 1)]
		for soldier_index in army.size():
			building.send_to_gather_point(army[soldier_index], soldier_index)
		if not army.is_empty() and army[0].visual and building.player == GameConfig.local_player:
			army[0].visual.sounds.voice("Select")
		return
	if unit_name == Economy.villager_for(building.player):
		unit = spawn_settler(at, building.player)
	else:
		unit = spawn(unit_name, at, _civ(building.player), building.player)
		unit.set_controller(AIController.new())
	building.send_to_gather_point(unit, index)
	if unit and unit.visual and building.player == GameConfig.local_player:
		unit.visual.sounds.voice("Select")


func spawn_trained_by(trainer: Unit, unit_name: String) -> void:
	var player := trainer.player
	var names: Array[String] = []
	var members := Techs.army_members(player, unit_name)
	if members.is_empty():
		names.append(unit_name)
	for member: Variant in members:
		var member_name := str(member[0]) if member is Array else str(member)
		var count := int(member[1]) if member is Array and (member as Array).size() > 1 else 1
		for _index in count:
			names.append(member_name)
	var behind := trainer.global_basis.z
	var side := trainer.global_basis.x
	var first: Unit = null
	for index in names.size():
		if AssetCache.unit(names[index]).is_empty():
			continue
		var at := trainer.global_position + behind * (trainer.hit_radius() + GameConfig.SPAWN_GAP + floori(index / 5.0) * GameConfig.FORMATION_SPACING) + side * (index % 5 - 2) * GameConfig.FORMATION_SPACING
		if Techs.types_of(names[index]).has(ResourceSite.HERD_TYPE.to_lower()):
			var animal := place_resource(names[index], at, randf() * TAU)
			if animal:
				animal.claim_herd(player)
			continue
		var unit: Unit = spawn_settler(at, player) if names[index] == Economy.villager_for(player) else spawn(names[index], at, _civ(player), player)
		if unit and not unit.controller is AIController:
			unit.set_controller(AIController.new())
		if first == null:
			first = unit
	if first and first.visual and player == GameConfig.local_player:
		first.visual.sounds.voice("Select")


func spawn_army(building: Building, members: Array, first_slot := 0) -> Array[Unit]:
	var army: Array[Unit] = []
	var slot := first_slot
	for member: Variant in members:
		var member_name := str(member[0]) if member is Array else str(member)
		var count := int(member[1]) if member is Array and (member as Array).size() > 1 else 1
		if AssetCache.unit(member_name).is_empty():
			continue
		for _index in count:
			var soldier: Unit = spawn(member_name, building.spawn_point(slot), _civ(building.player), building.player)
			slot += 1
			if soldier:
				soldier.set_controller(AIController.new())
				army.append(soldier)
	return army


func _on_researched(player: int, tech: String) -> void:
	if session and player == GameConfig.local_player:
		session.notice.emit("%s researched." % Techs.display(tech))


func _on_shipment_ready(player: int) -> void:
	_tell(player, "A shipment from %s is ready (H)." % str(HomeCity.state(player).get("city", "your Home City")))


func _on_shipment_cancelled(player: int, card: String) -> void:
	_tell(player, "Shipment called back: %s" % Techs.display(card))


func _on_shipment_sent(player: int, card: String) -> void:
	_tell(player, "Shipment on its way: %s" % Techs.display(card))


func _on_revolted(player: int, tech: String) -> void:
	HomeCity.revolt(player)
	_announce_revolution(player, tech)
	if not Net.simulates():
		return
	var converted := 0
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.player != player or not unit.is_alive() or unit.is_hero or not unit.unit_types.has(Modes.VILLAGER_TYPE):
			continue
		var militia: Unit = spawn(REVOLUTION_MILITIA, unit.global_position, _civ(player), player)
		if militia:
			militia.rotation.y = unit.rotation.y
			militia.set_controller(AIController.new())
			converted += 1
		unit.queue_free()
	var name := str(MatchSetup.slot_of(player).get("name", "A player"))
	for listener in MatchSetup.players():
		_tell(listener, "%s revolts under %s: %d villagers take up arms as Colonial Militia." % [name, Techs.display(tech), converted])


func _on_researched_here(building: Building, tech: String) -> void:
	if not Net.simulates():
		return
	var index := 0
	for item: Array in HomeCity.shipped(tech, building.player):
		for count in int(item[1]):
			_deliver_unit(building.player, str(item[0]), building, index)
			index += 1
	var shipment := HomeCity.card_text(tech, building.player)
	if shipment != "":
		_tell(building.player, "%s arrived at the %s: %s" % [Techs.display(tech), Techs.unit_display(building.player, building.unit_name), shipment])


func _on_shipment_arrived(player: int, card: String) -> void:
	if not Net.simulates():
		return
	var home := _home_of(player)
	if home == null:
		return
	var index := 0
	for item: Array in HomeCity.shipped(card, player):
		var unit_name := str(item[0])
		for count in int(item[1]):
			_deliver_unit(player, unit_name, home, index)
			index += 1
	var text := HomeCity.card_text(card, player)
	_tell(player, "Shipment arrived: %s%s" % [Techs.display(card), " (%s)" % text if text != "" else ""])


func _on_units_granted(player: int, tech: String, at: Vector3) -> void:
	if not Net.simulates():
		return
	var home := _home_of(player)
	if home == null:
		return
	var index := 0
	var delivered: Array[String] = []
	for item: Array in HomeCity.shipped(tech, player):
		for count in int(item[1]):
			if at == Vector3.INF:
				_deliver_unit(player, str(item[0]), home, index)
			else:
				var unit := spawn(str(item[0]), at + Vector3(cos(index * 1.3), 0.0, sin(index * 1.3)) * (2.5 + index * 0.4), _civ(player), player)
				unit.set_controller(AIController.new())
			index += 1
		delivered.append("%d %s" % [int(item[1]), Techs.unit_display(player, str(item[0]))])
	if not delivered.is_empty():
		_tell(player, "%s: %s" % [Techs.display(tech), ", ".join(delivered)])


func _on_transform_requested(player: int, from_name: String, to_name: String) -> void:
	if not Net.simulates() or AssetCache.unit(to_name).is_empty():
		return
	var changed := 0
	for node in get_tree().get_nodes_in_group("units"):
		var old := node as Unit
		if old == null or old.player != player or old.life != Unit.Life.ALIVE or old.unit_name.to_lower() != from_name.to_lower() or old == hero:
			continue
		var share := old.hp / maxf(old.max_hp, 1.0)
		var replacement := spawn(to_name, old.global_position, _civ(player), player)
		replacement.rotation.y = old.rotation.y
		replacement.set_controller(AIController.new())
		replacement.hp = replacement.max_hp * share
		if old.controller is AIController and replacement.controller is AIController:
			(replacement.controller as AIController).queue = (old.controller as AIController).queue.duplicate()
		old.remove_quietly()
		changed += 1
	if changed > 0:
		_tell(player, "%d %s became %s." % [changed, Techs.unit_display(player, from_name), Techs.unit_display(player, to_name)])


func _on_muster_requested(player: int, building_type: String, action_name: String) -> void:
	if not Net.simulates():
		return
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or building.player != player or building.dying or not building.is_complete():
			continue
		if not Techs.types_of(building.unit_name).has(building_type.to_lower()):
			continue
		var action := Techs.tactic_action(building.unit_name, action_name)
		var rate: Variant = action.get("rate", {})
		if not rate is Dictionary:
			continue
		var unit_name := str(rate.get("@type", ""))
		var count := maxi(int(Techs._number(rate.get("#text", 1))), 1)
		if unit_name == "":
			continue
		for index in count:
			_deliver_unit(player, unit_name, building, index)


func _home_of(player: int) -> Building:
	var fallback: Building = null
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or building.player != player or not building.is_targetable():
			continue
		if building.unit_name == "TownCenter" and building.is_complete():
			return building
		if fallback == null and building.is_complete():
			fallback = building
	return fallback


func _deliver_unit(player: int, unit_name: String, home: Building, index: int) -> void:
	var members := Techs.army_members(player, unit_name)
	if not members.is_empty():
		spawn_army(home, members, index)
		return
	var types := Techs.types_of(unit_name)
	var ring := home.global_basis.x.rotated(Vector3.UP, index * 0.7) * (home.radius + 2.5 + (index / 9) * 1.6)
	var at := home.global_position + ring
	if types.has("abstractresourcecrate"):
		var crate := place_resource(unit_name, at, randf() * TAU)
		if crate:
			crate.set_initial_amount(float(Techs._number(Techs.proto(player, unit_name).get("initialresource", {}).get("#text", crate.initial))))
		return
	if types.has("ship"):
		if WaterGrid.current == null:
			return
		var water: Variant = WaterGrid.current.nearest_water(home.global_position, 40)
		if water == null:
			return
		at = (water as Vector3) + Vector3(index % 3 * 3.0, 0.0, index / 3 * 3.0)
	if unit_name == Economy.villager_for(player):
		spawn_settler(at, player)
		return
	var unit := spawn(unit_name, at, _civ(player), player)
	unit.set_controller(AIController.new())


func apply_world_event(kind: String, args: Array) -> void:
	match kind:
		"tech":
			if args.size() >= 2:
				Techs.activate(int(args[0]), str(args[1]))
		"treasure":
			if treasures and args.size() >= 1:
				treasures.apply_event(int(args[0]))
		CampLights.EVENT:
			if camp_lights:
				camp_lights.apply_event(args)
		"power":
			if powers and args.size() >= 3:
				powers.remote_cast(int(args[0]), str(args[1]), Net.entities.get(int(args[2])) as Building)
		Victory.EVENT:
			if victory:
				victory.apply_event(args)


func _on_age_started(player: int, age: int) -> void:
	if session and player == GameConfig.local_player:
		session.notice.emit("Advancing to the %s..." % Economy.AGE_NAMES[age])


func _on_age_reached(player: int, age: int) -> void:
	if session == null:
		return
	if player == GameConfig.local_player:
		Sfx.play_flat(AGE_SOUND)
		session.notice.emit("You have reached the %s!" % Economy.AGE_NAMES[age])
	else:
		session.notice.emit("%s has reached the %s." % [str(MatchSetup.slot_of(player).get("name", "Player %d" % player)), Economy.AGE_NAMES[age]])


func _tree_kind() -> String:
	if WorldMap.data == null:
		return "TreeNewEngland"
	var counts := {}
	for obj: Dictionary in WorldMap.data.objects:
		var proto := str(obj.get("proto", ""))
		if (proto.begins_with("Tree") or proto.begins_with("ypTree")) and not AssetCache.unit(proto).is_empty():
			counts[proto] = int(counts.get(proto, 0)) + 1
	var best := "TreeNewEngland"
	for proto: String in counts:
		if int(counts[proto]) > int(counts.get(best, 0)):
			best = proto
	return best


func _civ(player: int) -> Dictionary:
	return {"Civ": MatchSetup.civ_selector(player)}


func _outward(center: Vector3) -> Vector3:
	var flat := Vector3(center.x, 0.0, center.z)
	return flat.normalized() if flat.length() > 1.0 else Vector3.BACK


func _open_ground(wanted: Vector3, town: Vector3, radius: float) -> Vector3:
	var best := wanted
	var best_score := INF
	for ring in 7:
		for step in (1 if ring == 0 else 12):
			var angle := TAU * step / 12.0
			var spot := wanted + Vector3(cos(angle), 0.0, sin(angle)) * ring * 3.0
			if spot.distance_to(town) < START_CLEARANCE * 0.7 or WorldMap.near_water(spot.x, spot.z, 0.5):
				continue
			var half := WorldMap.half_extents() - Vector2.ONE * 6.0
			if absf(spot.x) > half.x or absf(spot.z) > half.y:
				continue
			var score := Placement.slope(spot, radius) + ring * 0.15
			if score < best_score:
				best_score = score
				best = spot
		if best_score < OPEN_GROUND_SLOPE:
			break
	return best


func _count_nearby(center: Vector3, unit_type: String) -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and site.types.has(unit_type) and site.global_position.distance_to(center) < NEARBY_RESOURCE:
			count += 1
	return count


func _start_ok(spot: Vector3) -> bool:
	var half := WorldMap.half_extents() - Vector2.ONE * 24.0
	if absf(spot.x) > half.x or absf(spot.z) > half.y:
		return false
	if WorldMap.is_water(spot.x, spot.z) or WorldMap.near_water(spot.x, spot.z, 0.5):
		return false
	return Placement.slope(spot, START_PROBE) < START_FLATNESS


func _flat_near(seed_spot: Vector3, taken: Array) -> Variant:
	for radius: float in [0.0, 6.0, 12.0, 18.0, 26.0, 34.0]:
		for step in (1 if radius == 0.0 else 16):
			var angle := TAU * step / 16.0
			var spot := seed_spot + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if _start_ok(spot) and taken.all(func(other: Vector3) -> bool: return other.distance_to(spot) > START_CLEARANCE * 4.5):
				return Vector3(spot.x, 0.0, spot.z)
	return null


func _choose_starts() -> Dictionary:
	var result := {}
	var taken: Array = []
	var seeds := WorldMap.start_spots()
	var players := MatchSetup.players()
	var random := RandomNumberGenerator.new()
	random.seed = MatchSetup.game_seed
	var pending: Array[int] = []
	for index in players.size():
		var spot: Variant = null
		if index < seeds.size():
			spot = seeds[index] if WorldMap.data == null else _flat_near(seeds[index], taken)
		if spot == null:
			pending.append(players[index])
			continue
		result[players[index]] = spot
		taken.append(spot)
	var extent := WorldMap.half_extents()
	var offset := random.randf() * TAU
	for player in pending:
		var best: Variant = null
		var best_distance := -1.0
		for step in START_STEPS:
			var angle := offset + TAU * step / START_STEPS
			var spot := Vector3(cos(angle) * extent.x * START_RING * 2.0, 0.0, sin(angle) * extent.y * START_RING * 2.0)
			if not _start_ok(spot):
				continue
			var nearest := INF
			for other: Vector3 in taken:
				nearest = minf(nearest, other.distance_to(spot))
			if nearest > best_distance:
				best_distance = nearest
				best = spot
		if best == null:
			best = Vector3(cos(offset + taken.size()) * 20.0, 0.0, sin(offset + taken.size()) * 20.0)
		result[player] = best
		taken.append(best)
	return result


func _read_trails() -> void:
	_trail_lines.clear()
	_trail_boxes.clear()
	if WorldMap.data == null:
		return
	for entry: Variant in WorldMap.data.trade_routes:
		if not entry is Dictionary:
			continue
		var line := TradeRoutes.route_line(entry)
		if line.size() < 2:
			continue
		var box := Rect2(line[0], Vector2.ZERO)
		for point in line:
			box = box.expand(point)
		_trail_lines.append(line)
		_trail_boxes.append(box.grow(CLEAR_REACH + TRAIL_CLEARANCE * 2.0))


func trail_distance(x: float, z: float) -> float:
	return _trail_nearest(x, z).x


func _trail_nearest(x: float, z: float) -> Vector3:
	var flat := Vector2(x, z)
	var best := Vector3(INF, x, z)
	for index in _trail_lines.size():
		if not _trail_boxes[index].has_point(flat):
			continue
		var line := _trail_lines[index]
		for k in line.size() - 1:
			var a := line[k]
			var segment := line[k + 1] - a
			var t := clampf((flat - a).dot(segment) / maxf(segment.length_squared(), 0.0001), 0.0, 1.0)
			var on := a + segment * t
			var distance := flat.distance_to(on)
			if distance < best.x:
				best = Vector3(distance, on.x, on.y)
	return best


func _spot_clear(at: Vector3, radius: float, solid: bool) -> bool:
	if _trail_nearest(at.x, at.z).x < TRAIL_CLEARANCE + radius * 0.5:
		return false
	if not solid:
		return true
	var cliffs: Cliffs = field.cliffs if field else null
	for k in FOOTPRINT_POINTS + 1:
		var point := Vector2(at.x, at.z)
		if k > 0:
			point += Vector2.from_angle(TAU * k / FOOTPRINT_POINTS) * radius
		if WorldMap.is_water(point.x, point.y):
			return false
		if cliffs and cliffs.tiles.has(cliffs.tile_of(point.x, point.y)):
			return false
	return true


func clear_spot(unit_name: String, at: Vector3) -> Vector3:
	var types := Techs.types_of(unit_name)
	if types.has("tradepostsocket"):
		return TradeRoutes.socket_spot(at)
	var proto: Dictionary = AssetCache.unit(unit_name).get("proto", {})
	var radius := float(proto.get("obstructionradiusx", 0.0)) * GameConfig.AOE3_UNIT_SCALE
	var solid := types.has("building") or unit_name.to_lower().begins_with("native") or radius >= SOLID_RADIUS
	if not solid and WorldMap.is_water(at.x, at.z):
		return at
	if _spot_clear(at, radius, solid):
		return at
	var near := _trail_nearest(at.x, at.z)
	var away := Vector2(at.x - near.y, at.z - near.z).normalized() if near.x < INF else Vector2.ZERO
	var reach := CLEAR_STEP
	while reach <= CLEAR_REACH:
		var directions: Array[Vector2] = []
		if away != Vector2.ZERO:
			directions.append(away)
		for k in CLEAR_DIRECTIONS:
			directions.append(Vector2.from_angle(TAU * k / CLEAR_DIRECTIONS))
		for direction in directions:
			var candidate := Vector3(at.x + direction.x * reach, 0.0, at.z + direction.y * reach)
			if _spot_clear(candidate, radius, solid):
				candidate.y = WorldMap.height(candidate.x, candidate.z)
				moved_objects += 1
				return candidate
		reach += CLEAR_STEP
	return at


func _place_map_objects(props_only := false) -> void:
	var map := WorldMap.data
	var placed := 0
	_read_trails()
	for obj: Dictionary in map.objects:
		if int(obj.get("player", 0)) != 0:
			continue
		var unit_name := str(obj.get("proto", ""))
		var manifest := AssetCache.unit(unit_name)
		if manifest.is_empty() or Campaign.flags_of(manifest).has(Campaign.EDITOR_FLAG) or Treasures.is_treasure_spot(unit_name):
			continue
		var at := map.to_world(obj["at"])
		if campaign == null and starts.values().any(func(spot: Vector3) -> bool: return Vector2(spot.x - at.x, spot.z - at.z).length() < START_CLEARANCE):
			continue
		at = clear_spot(unit_name, at)
		var yaw := map.yaw_of(obj.get("facing", [0.0, 1.0]))
		if Techs.types_of(unit_name).has("tradepostsocket"):
			yaw = float(TradeRoutes.socket_place(map.to_world(obj["at"]), yaw)[1])
		var resource: Variant = manifest.get("proto", {}).get("initialresource", null)
		if resource != null and props_only:
			continue
		Variants.next_seed = int(obj.get("id", -1))
		if resource != null:
			var site := place_resource(unit_name, at, yaw)
			if site:
				site.position = at
				placed += 1
				if campaign:
					campaign.register(str(obj.get("name", "")), site)
		else:
			var prop := _place_prop(unit_name, manifest, at, yaw)
			placed += 1
			if campaign:
				campaign.register(str(obj.get("name", "")), prop)
		Variants.next_seed = -1
	print("map %s: %d objects placed, %d moved off trails, water and cliffs" % [map.id, placed, moved_objects])


func _place_prop(unit_name: String, manifest: Dictionary, at: Vector3, yaw: float) -> Node3D:
	var radius := float(manifest.get("proto", {}).get("obstructionradiusx", 0.0)) * GameConfig.AOE3_UNIT_SCALE
	var flags: Variant = manifest.get("proto", {}).get("flag", [])
	var passable := (flags as Array).has(PASSABLE_FLAG) if flags is Array else str(flags) == PASSABLE_FLAG
	var holder: Node3D = null
	if radius >= PROP_COLLIDER_RADIUS and not passable:
		var body := StaticBody3D.new()
		body.collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
		body.collision_mask = 0
		var shape := CylinderShape3D.new()
		shape.radius = radius * GameConfig.RESOURCE_COLLIDER_FACTOR
		shape.height = 2.0
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 1.0
		body.add_child(collider)
		body.add_to_group(GameConfig.NAVIGATION_GROUP)
		holder = body
	else:
		holder = Node3D.new()
	holder.name = unit_name
	holder.position = at
	holder.rotation.y = yaw
	holder.add_to_group("props")
	add_child(holder, true)
	var visual := ObjectVisual.new()
	visual.draw_distance = ObjectVisual.SCENERY_DISTANCE
	if Techs.types_of(unit_name).has(SOCKET_TYPE):
		visual.size_scale = GameConfig.BUILDING_SCALE
	visual.name = "Visual"
	var anims: Dictionary = manifest.get("anims", {})
	visual.animate = anims.has("Idle") or anims.has(ObjectVisual.MODE_IDLE % 1)
	holder.add_child(visual)
	visual.build(unit_name, 0)
	return holder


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


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.35, 0.52, 0.78)
	sky_material.sky_horizon_color = Color(0.72, 0.78, 0.82)
	sky_material.ground_horizon_color = Color(0.6, 0.62, 0.58)
	var sky_resource := Sky.new()
	sky_resource.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky_resource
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
	sky = SkyCycle.new()
	sky.name = "SkyCycle"
	add_child(sky)
	sky.setup(environment, sun, MatchSetup.game_seed, _snowy_map(), WorldMap.data.lighting if WorldMap.data else "")


func _snowy_map() -> bool:
	if WorldMap.data == null:
		return false
	var cold := 0
	var counted := 0
	for index in range(0, WorldMap.data.tile_texture.size(), 7):
		var texture := WorldMap.data.tile_texture[index]
		if texture >= WorldMap.data.textures.size() or WorldMap.data.textures[texture] == null:
			continue
		counted += 1
		var name := str(WorldMap.data.textures[texture]).to_lower()
		if name.contains("snow") or name.contains("ice") or name.contains("glacier"):
			cold += 1
	return counted > 0 and float(cold) / counted > SNOWY_SHARE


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
