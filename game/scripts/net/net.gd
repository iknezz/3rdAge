extends Node

const CampLights := preload("res://scripts/sim/camp_lights.gd")
const MatchStats := preload("res://scripts/sim/match_stats.gd")
signal hero_ready(hero: Unit)
signal everyone_ready
signal notice_received(text: String)
signal connection_lost

enum Role { OFFLINE, HOST, CLIENT }

const MIGRATION_DELAY := 3.0
const CALL_TO_ARMS := preload("res://scripts/sim/call_to_arms.gd")
const TAKEOVER_EVERY := 60
const SNAPSHOT_INTERVAL := 0.05
const SLOW_EVERY := 4
const INPUT_INTERVAL := 1.0 / 30.0
const READY_TIMEOUT := 120.0
const UNIT_FIELDS := 14
const WORK_ANIMS := ["", "GatherChop", "GatherBush", "GatherMine", "GatherFarm", "Build", "GatherHunt", "GatherCrate", "GatherFish"]
const MENU_SCENE := "res://scenes/menu.tscn"

var role := Role.OFFLINE
var my_peer := 0
var migrating := false
var restored_orders := 0
var _received_package: Dictionary = {}
var world: Node3D = null
var entities := {}
var remote_heroes := {}
var started := false
var waiting_for := {}
var _next_id := 1
var _events: Array = []
var _spawns: Array = []
var _despawns: Array = []
var _snapshot_timer := 0.0
var _snapshots := 0
var _input_timer := 0.0
var _dirty := {}
var _ready_clock := 0.0
var _local_hero: Unit = null
var _pending: Array = []
const SPAWNS_PER_FRAME := 12


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.server_disconnected.connect(_on_host_lost)


func online() -> bool:
	return role != Role.OFFLINE


func is_host() -> bool:
	return role == Role.HOST


func is_client() -> bool:
	return role == Role.CLIENT


func simulates() -> bool:
	return role != Role.CLIENT


func reset() -> void:
	role = Role.OFFLINE
	world = null
	entities.clear()
	remote_heroes.clear()
	started = false
	waiting_for.clear()
	_next_id = 1
	_events.clear()
	_spawns.clear()
	_despawns.clear()
	_dirty.clear()
	_pending.clear()
	_local_hero = null


func begin_match(as_host: bool) -> void:
	reset()
	role = Role.HOST if as_host else Role.CLIENT
	my_peer = multiplayer.get_unique_id()
	migrating = false


func successor_peer() -> int:
	var best := 0
	for slot: Dictionary in MatchSetup.slots:
		var peer := int(slot.get("peer", 0))
		if slot.get("kind") == MatchSetup.KIND_HUMAN and peer > 1 and not bool(slot.get("dropped", false)) and (best == 0 or peer < best):
			best = peer
	return best


func promote() -> void:
	role = Role.HOST
	started = true
	waiting_for.clear()
	remote_heroes.clear()
	if world and world.has_method("take_over_simulation"):
		world.take_over_simulation()
	_restore_package()


func make_ai() -> AIController:
	return RemoteController.new() if is_client() else AIController.new()


func peers() -> PackedInt32Array:
	return multiplayer.get_peers() if online() else PackedInt32Array()


func player_of_peer(peer: int) -> int:
	for index in MatchSetup.slots.size():
		var slot: Dictionary = MatchSetup.slots[index]
		if slot["kind"] == MatchSetup.KIND_HUMAN and int(slot.get("peer", 0)) == peer:
			return MatchSetup.player_of(index)
	return -1


func peer_of_player(player: int) -> int:
	return int(MatchSetup.slot_of(player).get("peer", 0))


func id_of(node: Node) -> int:
	return int(node.get_meta("net_id", -1)) if is_instance_valid(node) else -1


func node_of(id: int) -> Node3D:
	var node: Variant = entities.get(id)
	return node if is_instance_valid(node) else null


func register(node: Node3D) -> void:
	if not is_host():
		return
	var id := _next_id
	_next_id += 1
	_adopt(node, id)
	if started:
		_spawns.append(_record(node))


func adopt(node: Node3D, id: int) -> void:
	_adopt(node, id)
	_next_id = maxi(_next_id, id + 1)


func _adopt(node: Node3D, id: int) -> void:
	node.set_meta("net_id", id)
	entities[id] = node
	node.tree_exiting.connect(func() -> void: _on_gone(id), CONNECT_ONE_SHOT)


func _on_gone(id: int) -> void:
	entities.erase(id)
	if is_host() and started:
		_despawns.append(id)


func unit_event(node: Node, kind: String, args: Array = []) -> void:
	if not is_host() or not started or peers().is_empty():
		return
	var id := id_of(node)
	if id >= 0:
		_events.append([id, kind, args])


func world_event(kind: String, args: Array = []) -> void:
	if is_host() and started and not peers().is_empty():
		_events.append([-1, kind, args])


func notify(player: int, text: String) -> void:
	if not is_host():
		return
	var peer := peer_of_player(player)
	if peer > 1 and peers().has(peer):
		_notice.rpc_id(peer, text)


func mark_dirty(unit: Unit) -> void:
	_dirty[unit] = true


func host_waiting() -> void:
	waiting_for.clear()
	for player in MatchSetup.players():
		var peer := peer_of_player(player)
		if MatchSetup.slot_of(player).get("kind") == MatchSetup.KIND_HUMAN and peer > 1:
			waiting_for[peer] = true
	_ready_clock = READY_TIMEOUT
	if waiting_for.is_empty():
		_start_host()


func rejoin(player: int, peer: int) -> void:
	if not is_host() or world == null:
		return
	waiting_for.erase(peer)
	for id: int in entities:
		var unit := node_of(id) as Unit
		if unit == null or unit.player != player or not unit.is_hero or not unit.is_alive():
			continue
		var direct := unit.controller as DirectController
		var ai := unit.controller as AIController
		if direct == null:
			direct = DirectController.new()
			direct.remote = true
		if ai:
			ai.queue.clear()
		unit.set_controller(direct)
		remote_heroes[player] = {"hero": unit, "direct": direct, "ai": ai if ai else AIController.new()}
		return


func client_loaded() -> void:
	_client_ready.rpc_id(1)
	_deck.rpc_id(1, HomeCity.active_deck(MatchSetup.civ_selector(GameConfig.local_player)))


func send_hero_mode(rts: bool) -> void:
	if is_client():
		_hero_mode.rpc_id(1, rts)


func request_place(building_name: String, point: Vector3, yaw: float, builders: Array, append: bool) -> void:
	var ids: Array[int] = []
	for unit: Variant in builders:
		if is_instance_valid(unit):
			ids.append(id_of(unit))
	_place.rpc_id(1, building_name, point, yaw, ids, append)


func request_cheat(text: String) -> void:
	_cheat.rpc_id(1, text)


func request_age_up() -> void:
	_age_up.rpc_id(1)


func request_market(kind: String, buying: bool) -> void:
	_market.rpc_id(1, kind, buying)


func request_option(building: Building, key: String, value: String) -> void:
	_option.rpc_id(1, id_of(building), key, value)


func request_power(caster: Unit, power_name: String, target: Unit, point: Vector3) -> void:
	_power.rpc_id(1, id_of(caster), power_name, id_of(target) if target else -1, point)


func request_train(building: Building, unit_name: String, stack := 1) -> void:
	_train.rpc_id(1, id_of(building), unit_name, stack)


func request_unit_train(trainer: Unit, unit_name: String) -> void:
	_unit_train.rpc_id(1, id_of(trainer), unit_name)


func request_unit_cancel(trainer: Unit) -> void:
	_unit_cancel.rpc_id(1, id_of(trainer))


func request_research(building: Building, tech: String) -> void:
	_research.rpc_id(1, id_of(building), tech)


func request_resign() -> void:
	_resign.rpc_id(1)


func request_card(card: String) -> void:
	_card.rpc_id(1, card)


func request_card_cancel(index: int) -> void:
	_card_cancel.rpc_id(1, index)


func request_cancel(building: Building) -> void:
	_cancel.rpc_id(1, id_of(building))


func request_cancel_all(building: Building) -> void:
	_cancel_all.rpc_id(1, id_of(building))


func request_unit_cancel_all(trainer: Unit) -> void:
	_unit_cancel_all.rpc_id(1, id_of(trainer))


func request_ransom(building: Building) -> void:
	_ransom_request.rpc_id(1, id_of(building))


func request_call_to_arms(building: Building, tech: String) -> void:
	_call_to_arms_request.rpc_id(1, id_of(building), tech)


func request_delete(targets: Array) -> void:
	var ids: Array[int] = []
	for target: Variant in targets:
		if is_instance_valid(target):
			ids.append(id_of(target as Node))
	_delete_request.rpc_id(1, ids)


func _physics_process(delta: float) -> void:
	if is_host():
		_host_tick(delta)
	elif is_client():
		_client_tick(delta)


func _host_tick(delta: float) -> void:
	if not started:
		if world and not waiting_for.is_empty():
			_ready_clock -= delta
			if _ready_clock <= 0.0:
				waiting_for.clear()
				_start_host()
		return
	if peers().is_empty():
		_events.clear()
		_spawns.clear()
		_despawns.clear()
		return
	if not _spawns.is_empty():
		_spawn_batch.rpc(_spawns)
		_spawns = []
	if not _events.is_empty():
		_events_batch.rpc(_events)
		_events = []
	if not _despawns.is_empty():
		_despawn_batch.rpc(_despawns)
		_despawns = []
	_snapshot_timer -= delta
	if _snapshot_timer > 0.0:
		return
	_snapshot_timer = SNAPSHOT_INTERVAL
	_snapshots += 1
	var slow := {}
	if _snapshots % SLOW_EVERY == 0:
		slow = _slow_state()
	_snapshot.rpc(_unit_state(), slow)
	if _snapshots % TAKEOVER_EVERY == 0:
		var heir := successor_peer()
		if heir > 1:
			_takeover_package.rpc_id(heir, _package())


func _package() -> Dictionary:
	var orders := {}
	for id: int in entities:
		var unit := node_of(id) as Unit
		if unit == null or not unit.controller is AIController:
			continue
		var queue: Array = (unit.controller as AIController).queue
		if not queue.is_empty():
			orders[id] = queue.map(func(order: Command) -> Dictionary: return _command_out(order))
	var bots := {}
	if world and world.get("bots") is Array:
		for bot: Variant in world.get("bots"):
			if bot is EnemyAI:
				bots[(bot as EnemyAI).player] = [(bot as EnemyAI).waves, float((bot as EnemyAI).get("_wave_timer")), (bot as EnemyAI).attacking]
	return {"orders": orders, "bots": bots}


@rpc("authority", "call_remote", "reliable")
func _takeover_package(data: Dictionary) -> void:
	_received_package = data


func _restore_package() -> void:
	var orders: Dictionary = _received_package.get("orders", {})
	var restored := 0
	for id: Variant in orders:
		var unit := node_of(int(id)) as Unit
		if unit and unit.controller is AIController:
			var ai := unit.controller as AIController
			ai.queue.clear()
			for data: Variant in orders[id]:
				if data is Dictionary:
					ai.queue.append(_command_in(data))
			restored += 1
	var bots: Dictionary = _received_package.get("bots", {})
	if world and world.get("bots") is Array:
		for bot: Variant in world.get("bots"):
			if bot is EnemyAI and bots.has((bot as EnemyAI).player):
				var saved: Array = bots[(bot as EnemyAI).player]
				(bot as EnemyAI).waves = int(saved[0])
				(bot as EnemyAI).set("_wave_timer", float(saved[1]))
				(bot as EnemyAI).attacking = bool(saved[2])
	restored_orders = restored


func _unit_state() -> PackedFloat32Array:
	var data := PackedFloat32Array()
	for id: int in entities:
		var unit := entities[id] as Unit
		if unit == null or not is_instance_valid(unit):
			continue
		var direct := unit.controller as DirectController
		var ai := unit.controller as AIController
		var order := ai.current() if ai else null
		data.append_array([id, unit.global_position.x, unit.global_position.y, unit.global_position.z, unit.rotation.y,
			unit.horizontal_speed(), unit.hp, unit.life, WORK_ANIMS.find(unit.visual._work_anim if unit.visual else ""),
			1.0 if unit.combat.use_ranged else 0.0, direct.aim_yaw if direct else 0.0, direct.aim_pitch if direct else 0.0,
			1.0 if direct and direct.holding_ready() else 0.0, order.kind if order else -1])
	return data


func _slow_state() -> Dictionary:
	var buildings := {}
	for id: int in entities:
		var building := entities[id] as Building
		if building and is_instance_valid(building):
			buildings[id] = [building.hp, building.progress, building.train_elapsed, Array(building.queue), building.maintain_elapsed]
	var stock := {}
	for player in MatchSetup.players():
		var amounts := {}
		for kind: String in Economy.KINDS:
			amounts[kind] = Economy.amount(player, kind)
		stock[player] = amounts
	var age_state := {}
	for player in MatchSetup.players():
		age_state[player] = [Economy.age(player), Economy.age_progress(player), Economy.age(player) + 1]
	var sky_state := []
	if world and world.get("sky"):
		var cycle: SkyCycle = world.get("sky")
		sky_state = [cycle.hour, int(cycle.weather)]
	return {"buildings": buildings, "stock": stock, "ages": age_state, "sky": sky_state, "homecity": HomeCity.snapshot(),
		"routes": TradeRoutes.current.levels() if TradeRoutes.current else [], "market": Economy.market.duplicate(true),
		"stats": MatchStats.current.snapshot() if MatchStats.current else {}}


func _record(node: Node3D) -> Array:
	var id := id_of(node)
	if node is Unit:
		var unit := node as Unit
		return ["u", id, unit.unit_name, unit.player, unit.global_position, unit.rotation.y, unit.is_hero, unit.selectors, unit.hp, unit.is_dummy]
	if node is Building:
		var building := node as Building
		return ["b", id, building.unit_name, building.player, building.global_position, building.rotation.y, building.progress, building.hp]
	var site := node as ResourceSite
	return ["r", id, site.unit_name, site.global_position, site.rotation.y, site.amount]


func _start_host() -> void:
	if started:
		return
	started = true
	var everything: Array = []
	for id: int in entities:
		var node := node_of(id)
		if node:
			everything.append(_record(node))
	if not peers().is_empty():
		_spawn_batch.rpc(everything)
		_snapshot.rpc(_unit_state(), _slow_state())
	everyone_ready.emit()


func _client_tick(delta: float) -> void:
	if not _pending.is_empty() and world:
		_spawn_pending()
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return
	for unit: Variant in _dirty.keys():
		if is_instance_valid(unit):
			var ai := (unit as Unit).controller as AIController
			if ai:
				_set_queue.rpc_id(1, id_of(unit), ai.queue.map(_command_out))
	_dirty.clear()
	if _local_hero == null or not is_instance_valid(_local_hero):
		return
	_input_timer -= delta
	if _input_timer > 0.0:
		return
	_input_timer = INPUT_INTERVAL
	var direct := _local_hero.controller as DirectController
	if direct == null:
		return
	var local := direct.local_input()
	_hero_input.rpc_id(1, local["move"], local["run"], local["aiming"], local["attack"], direct.aim_yaw, direct.aim_pitch, direct.aim_point,
		id_of(direct.crosshair_building) if is_instance_valid(direct.crosshair_building) else -1, _local_hero.combat.use_ranged, direct.face_aim, local["torch"])


func _command_out(order: Command) -> Dictionary:
	return {"k": order.kind, "p": order.position, "t": id_of(order.target) if is_instance_valid(order.target) else -1, "r": order.run,
		"a": order.automatic, "o": order.offset, "u": order.use_offset, "f": order.facing, "rk": order.resource_kind, "rf": order.resource_family}


func _command_in(data: Dictionary) -> Command:
	var order := Command.new()
	order.kind = int(data.get("k", Command.Kind.HOLD)) as Command.Kind
	order.position = data.get("p", Vector3.ZERO)
	order.target = node_of(int(data.get("t", -1)))
	order.run = bool(data.get("r", false))
	order.automatic = bool(data.get("a", false))
	order.offset = data.get("o", Vector3.ZERO)
	order.use_offset = bool(data.get("u", false))
	order.facing = data.get("f", Vector3.ZERO)
	order.resource_kind = str(data.get("rk", ""))
	order.resource_family = str(data.get("rf", ""))
	return order


func _owned_by_sender(node: Node) -> bool:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	return node != null and player > 0 and int(node.get("player")) == player


func _on_peer_left(peer: int) -> void:
	if not is_host():
		return
	waiting_for.erase(peer)
	if waiting_for.is_empty() and world and not started:
		_start_host()
	var player := player_of_peer(peer)
	if player > 0 and started and world and world.has_method("player_left"):
		world.player_left(player)


func _on_host_lost() -> void:
	if not is_client():
		return
	connection_lost.emit()
	var successor := successor_peer()
	if started and world != null and successor != 0:
		migrating = true
		var heir := str(MatchSetup.slot_of(player_of_peer(successor)).get("name", "another player"))
		if successor == my_peer:
			notice_received.emit("The host left the game. You take over as host; the others reconnect to you.")
			var old_peer := my_peer
			promote()
			Lan.take_over(old_peer)
			my_peer = 1
		else:
			notice_received.emit("The host left the game. %s takes over; reconnecting..." % heir)
			var slot := MatchSetup.slot_of(player_of_peer(successor)).duplicate()
			get_tree().create_timer(MIGRATION_DELAY, true).timeout.connect(func() -> void: Lan.reconnect_to(slot))
		return
	notice_received.emit("The host left the game.")
	get_tree().create_timer(4.0, true).timeout.connect(func() -> void:
		reset()
		Lan.leave()
		MatchSetup.reset()
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(MENU_SCENE))


@rpc("any_peer", "call_remote", "reliable")
func _client_ready() -> void:
	if not is_host():
		return
	var peer := multiplayer.get_remote_sender_id()
	waiting_for.erase(peer)
	if started:
		var everything: Array = []
		for id: int in entities:
			var node := node_of(id)
			if node:
				everything.append(_record(node))
		_spawn_batch.rpc_id(peer, everything)
	elif waiting_for.is_empty():
		_start_host()


@rpc("authority", "call_remote", "reliable")
func _spawn_batch(records: Array) -> void:
	if not is_client() or world == null:
		return
	records.sort_custom(func(a: Array, b: Array) -> bool: return bool(a[6]) and not bool(b[6]) if str(a[0]) == "u" and str(b[0]) == "u" else str(a[0]) == "u" and str(b[0]) != "u")
	_pending.append_array(records)
	started = true


func _spawn_pending() -> void:
	var count := 0
	while not _pending.is_empty() and count < SPAWNS_PER_FRAME:
		var record: Array = _pending.pop_front()
		count += 1
		var id: int = record[1]
		if node_of(id):
			continue
		var node: Node3D = world.spawn_record(record)
		if node == null:
			continue
		adopt(node, id)
		var unit := node as Unit
		if unit and unit.is_hero and unit.player == GameConfig.local_player and _local_hero == null:
			_local_hero = unit
			hero_ready.emit(unit)


@rpc("authority", "call_remote", "reliable")
func _despawn_batch(ids: Array) -> void:
	for id: int in ids:
		var node := node_of(id)
		if node == null:
			continue
		entities.erase(id)
		if node is Building and (node as Building).dying:
			continue
		node.queue_free()


@rpc("authority", "call_remote", "reliable")
func _events_batch(events: Array) -> void:
	for event: Array in events:
		var id: int = event[0]
		var kind: String = event[1]
		var args: Array = event[2]
		if id < 0:
			if world and world.has_method("apply_world_event"):
				world.apply_world_event(kind, args)
			continue
		var node := node_of(id)
		if node is Unit:
			(node as Unit).apply_event(kind, args)
		elif node is Building:
			(node as Building).apply_event(kind, args)
		elif node is ResourceSite:
			(node as ResourceSite).apply_event(kind, args)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _snapshot(units: PackedFloat32Array, slow: Dictionary) -> void:
	if not is_client():
		return
	var index := 0
	while index + UNIT_FIELDS <= units.size():
		var unit := node_of(int(units[index])) as Unit
		if unit:
			var work := int(units[index + 8])
			unit.apply_state(Vector3(units[index + 1], units[index + 2], units[index + 3]), units[index + 4], units[index + 5], units[index + 6],
				int(units[index + 7]) as Unit.Life, WORK_ANIMS[work] if work >= 0 and work < WORK_ANIMS.size() else "", units[index + 9] > 0.5,
				units[index + 10], units[index + 11], units[index + 12] > 0.5, int(units[index + 13]))
		index += UNIT_FIELDS
	if slow.is_empty():
		return
	var buildings: Dictionary = slow.get("buildings", {})
	for id: int in buildings:
		var building := node_of(id) as Building
		if building:
			var values: Array = buildings[id]
			building.apply_state(values[0], values[1], values[2], values[3], values[4] if values.size() > 4 else 0.0)
	var stock: Dictionary = slow.get("stock", {})
	for player: int in stock:
		Economy.set_stock(player, stock[player])
	HomeCity.apply_snapshot(slow.get("homecity", {}))
	if MatchStats.current and slow.get("stats") is Dictionary:
		MatchStats.current.apply_snapshot(slow["stats"])
	var prices: Dictionary = slow.get("market", {})
	for player: Variant in prices:
		Economy.set_market(int(player), prices[player])
	if TradeRoutes.current:
		TradeRoutes.current.apply_levels(slow.get("routes", []))
	var sky_state: Array = slow.get("sky", [])
	if sky_state.size() == 2 and world and world.get("sky"):
		var cycle: SkyCycle = world.get("sky")
		if absf(cycle.hour - float(sky_state[0])) > 0.05:
			cycle.hour = float(sky_state[0])
		if int(cycle.weather) != int(sky_state[1]):
			cycle.weather = int(sky_state[1]) as SkyCycle.Weather
	var age_state: Dictionary = slow.get("ages", {})
	for player: int in age_state:
		var values: Array = age_state[player]
		var before := Economy.age(player)
		Economy.set_age_state(player, int(values[0]), float(values[1]), int(values[2]))
		if Economy.age(player) > before:
			Economy.age_reached.emit(player, Economy.age(player))


@rpc("authority", "call_remote", "reliable")
func _notice(text: String) -> void:
	notice_received.emit(text)


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _hero_input(move: Vector2, run: bool, aiming: bool, attack: bool, yaw: float, pitch: float, point: Vector3, structure: int, ranged: bool, first_person: bool, torch: bool) -> void:
	if not is_host():
		return
	var entry: Dictionary = remote_heroes.get(player_of_peer(multiplayer.get_remote_sender_id()), {})
	if entry.is_empty():
		return
	var direct: DirectController = entry["direct"]
	direct.scripted_move = move.limit_length(1.0)
	direct.scripted_run = run
	direct.scripted_aiming = aiming
	direct.scripted_attack = attack
	direct.scripted_torch = torch
	direct.aim_yaw = yaw
	direct.aim_pitch = pitch
	direct.aim_point = point
	direct.face_aim = first_person
	direct.crosshair_building = node_of(structure) as Building
	direct.select_weapon(ranged)


@rpc("any_peer", "call_remote", "reliable")
func _hero_mode(rts: bool) -> void:
	if not is_host():
		return
	var entry: Dictionary = remote_heroes.get(player_of_peer(multiplayer.get_remote_sender_id()), {})
	if entry.is_empty():
		return
	var hero: Unit = entry["hero"]
	var ai: AIController = entry["ai"]
	var direct: DirectController = entry["direct"]
	ai.queue.clear()
	direct.scripted_move = Vector2.ZERO
	direct.scripted_attack = false
	hero.set_controller(ai if rts else direct)


@rpc("any_peer", "call_remote", "reliable")
func _set_queue(id: int, orders: Array) -> void:
	if not is_host():
		return
	var unit := node_of(id) as Unit
	if not _owned_by_sender(unit):
		return
	var ai := unit.controller as AIController
	if ai == null:
		return
	ai.queue.clear()
	for data: Dictionary in orders:
		ai.queue.append(_command_in(data))


@rpc("any_peer", "call_remote", "reliable")
func _place(building_name: String, point: Vector3, yaw: float, builder_ids: Array, append: bool) -> void:
	if not is_host() or world == null:
		return
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	if player > 0 and CampLights.is_kind(building_name):
		var trouble: String = world.camp_lights.request(building_name, point, yaw, player)
		if trouble != "":
			notify(player, "Can't place the %s: %s" % [CampLights.display(building_name), trouble])
		return
	if player <= 0 or not Economy.buildings_for(player).has(building_name):
		return
	var problem := Economy.age_problem(player, building_name)
	if problem == "":
		problem = Economy.limit_problem(player, building_name)
	if problem == "":
		problem = Placement.problem(world, building_name, point, yaw, player)
	if problem != "":
		notify(player, "Can't build here: %s" % problem)
		return
	var wagon := false
	for id: int in builder_ids:
		var helper := node_of(id) as Unit
		if helper and helper.player == player and helper.is_wagon() and helper.special_buildings().has(building_name):
			wagon = true
	var price := {} if wagon else Economy.price(player, building_name)
	if not Economy.spend(player, price):
		notify(player, "Need %s" % Economy.missing(player, price))
		return
	var building: Building = world.place_building(building_name, point, player, false, yaw)
	if building == null:
		Economy.refund(player, price)
		return
	for id: int in builder_ids:
		var unit := node_of(id) as Unit
		if unit and unit.player == player and (unit.can_build() or unit.build_rate_for(building) > 0.0) and unit.controller is AIController:
			(unit.controller as AIController).command(Command.build(building), append)


@rpc("any_peer", "call_remote", "reliable")
func _power(id: int, power_name: String, target_id: int, point: Vector3) -> void:
	var caster := node_of(id) as Unit
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	if not is_host() or caster == null or not is_instance_valid(caster) or caster.player != player or Powers.current == null:
		return
	var problem := Powers.current.cast_unit(caster, power_name, node_of(target_id) as Unit if target_id >= 0 else null, point)
	if problem != "":
		notify(player, "Can't use %s: %s" % [str(Techs.powers.get(power_name, {}).get("display_name", power_name)), problem])


@rpc("any_peer", "call_remote", "reliable")
func _unit_train(id: int, unit_name: String) -> void:
	var trainer := node_of(id) as Unit
	if not is_host() or not _owned_by_sender(trainer):
		return
	var problem := trainer.train_unit(unit_name)
	if problem != "":
		notify(trainer.player, "Can't train %s: %s" % [str(AssetCache.unit(unit_name).get("display_name", unit_name)), problem])


@rpc("any_peer", "call_remote", "reliable")
func _unit_cancel(id: int) -> void:
	var trainer := node_of(id) as Unit
	if not is_host() or not _owned_by_sender(trainer):
		return
	trainer.cancel_training()


@rpc("any_peer", "call_remote", "reliable")
func _train(id: int, unit_name: String, stack: int) -> void:
	var building := node_of(id) as Building
	if not is_host() or not _owned_by_sender(building):
		return
	var problem := building.train(unit_name, stack)
	if problem != "":
		notify(building.player, "Can't train %s: %s" % [str(AssetCache.unit(unit_name).get("display_name", unit_name)), problem])


@rpc("any_peer", "call_remote", "reliable")
func _deck(cards: Array) -> void:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	if is_host() and player > 0:
		HomeCity.set_deck(player, cards)


@rpc("any_peer", "call_remote", "reliable")
func _card(card: String) -> void:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	if not is_host() or player <= 0:
		return
	var problem := HomeCity.send(player, card)
	if problem != "":
		notify(player, "Can't send %s: %s" % [Techs.display(card), problem])


@rpc("any_peer", "call_remote", "reliable")
func _card_cancel(index: int) -> void:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	if not is_host() or player <= 0:
		return
	var problem := HomeCity.cancel(player, index)
	if problem != "":
		notify(player, "Can't undo the shipment: %s" % problem)


@rpc("any_peer", "call_remote", "reliable")
func _resign() -> void:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	var victory: Victory = world.get("victory") if world else null
	if is_host() and player > 0 and victory:
		victory.resign(player)


@rpc("any_peer", "call_remote", "reliable")
func _research(id: int, tech: String) -> void:
	var building := node_of(id) as Building
	if not is_host() or not _owned_by_sender(building):
		return
	var problem := building.research(tech)
	if problem != "":
		notify(building.player, "Can't research %s: %s" % [Techs.display(tech), problem])


@rpc("any_peer", "call_remote", "reliable")
func _cheat(text: String) -> void:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	if not is_host() or player <= 0 or not MatchSetup.cheats or not Cheats.is_cheat(text):
		return
	notify(player, "Cheat: %s" % Cheats.apply(text, player, world))


@rpc("any_peer", "call_remote", "reliable")
func _option(id: int, key: String, value: String) -> void:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	var building := entities.get(id) as Building
	if not is_host() or building == null or not is_instance_valid(building) or building.player != player:
		return
	building.set_option(key, value)


@rpc("any_peer", "call_remote", "reliable")
func _market(kind: String, buying: bool) -> void:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	if not is_host() or player <= 0:
		return
	var problem := Economy.market_trade(player, kind, buying)
	if problem != "":
		notify(player, "Can't %s %s: %s" % ["buy" if buying else "sell", kind.to_lower(), problem])


@rpc("any_peer", "call_remote", "reliable")
func _age_up() -> void:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	if not is_host() or player <= 0:
		return
	var problem := Economy.start_age_up(player)
	if problem != "":
		notify(player, "Can't advance: %s" % problem)


@rpc("any_peer", "call_remote", "reliable")
func _cancel(id: int) -> void:
	var building := node_of(id) as Building
	if is_host() and _owned_by_sender(building):
		building.cancel_last()


@rpc("any_peer", "call_remote", "reliable")
func _cancel_all(id: int) -> void:
	var building := node_of(id) as Building
	if is_host() and _owned_by_sender(building):
		building.cancel_all()


@rpc("any_peer", "call_remote", "reliable")
func _unit_cancel_all(id: int) -> void:
	var trainer := node_of(id) as Unit
	if is_host() and _owned_by_sender(trainer):
		trainer.cancel_all_training()


@rpc("any_peer", "call_remote", "reliable")
func _call_to_arms_request(id: int, tech: String) -> void:
	var building := node_of(id) as Building
	if not is_host() or not _owned_by_sender(building):
		return
	var problem: String = CALL_TO_ARMS.muster(building, tech)
	notify(building.player, problem if problem != "" else CALL_TO_ARMS.done_text(building, tech))


@rpc("any_peer", "call_remote", "reliable")
func _ransom_request(id: int) -> void:
	var building := node_of(id) as Building
	if not is_host() or not _owned_by_sender(building):
		return
	var hero := Ransom.downed_hero(get_tree(), building.player)
	var price := Ransom.cost(building.player)
	var problem := Ransom.pay(building)
	notify(building.player, problem if problem != "" else Ransom.paid_text(hero, price))


@rpc("any_peer", "call_remote", "reliable")
func _delete_request(ids: Array) -> void:
	var player := player_of_peer(multiplayer.get_remote_sender_id())
	if not is_host() or player <= 0:
		return
	for id: Variant in ids:
		var target := node_of(int(id))
		if Demolition.allowed(target, player):
			Demolition.carry_out(target)
