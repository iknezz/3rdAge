class_name NetTest
extends Node

const JOIN_TIMEOUT := 40.0

var role := "host"
var out_dir := ""
var relay_address := ""
var room := "TEST1"
var migrate := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	GameConfig.ignore_player_input = true
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--relay-addr="):
			relay_address = argument.get_slice("=", 1)
		if argument == "--migrate":
			migrate = true
		if argument.begins_with("--room="):
			room = argument.get_slice("=", 1)
	Lan.status_changed.connect(func(text: String) -> void: print("NET %s status: %s" % [role, text]))
	Lan.chat_received.connect(func(line: String) -> void: print("NET %s chat: %s" % [role, line]))
	multiplayer.server_disconnected.connect(func() -> void: print("NET %s: server disconnected" % role))
	multiplayer.connection_failed.connect(func() -> void: print("NET %s: connection failed" % role))
	multiplayer.peer_disconnected.connect(func(id: int) -> void: print("NET %s: peer %d disconnected" % [role, id]))
	multiplayer.connected_to_server.connect(func() -> void: print("NET %s: connected as %d" % [role, multiplayer.get_unique_id()]))
	if migrate:
		await _migration()
	elif role == "host":
		await _host()
	else:
		await _client()
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("NET %s %s" % [role, label])


func _host() -> void:
	if relay_address != "":
		Lan.host_relay(relay_address, room)
	else:
		Lan.host()
	MatchSetup.set_slot(1, {"kind": MatchSetup.KIND_OPEN})
	MatchSetup.set_slot(2, {"kind": MatchSetup.KIND_BOT, "team": 2})
	var waited := 0.0
	while MatchSetup.remote_humans() == 0 and waited < JOIN_TIMEOUT:
		await _wait(0.5)
		waited += 0.5
	print("NET host lobby: %s" % str(MatchSetup.active().map(func(slot: Dictionary) -> String: return "%s/%s/team %d" % [slot["kind"], slot["name"], int(slot["team"])])))
	if MatchSetup.remote_humans() == 0:
		print("NET host: nobody joined")
		return
	MatchSetup.set_slot(1, {"team": 1})
	await _wait(0.5)
	Lan.start_match()
	waited = 0.0
	while not Net.started and waited < 60.0:
		await _wait(0.5)
		waited += 0.5
	print("NET host started=%s entities=%d peers=%s" % [Net.started, Net.entities.size(), str(Net.peers())])
	await _wait(9.0)
	var main := get_tree().current_scene
	var entry: Dictionary = Net.remote_heroes.get(2, {})
	var remote_hero: Unit = entry.get("hero")
	print("NET host: remote hero at %s, local hero at %s" % [str(remote_hero.global_position.snapped(Vector3.ONE * 0.1)) if remote_hero else "none",
		str((main.get("hero") as Unit).global_position.snapped(Vector3.ONE * 0.1))])
	var moved := 0
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == 2 and unit.unit_name == "Musketeer":
			var ai := unit.controller as AIController
			if ai and ai.current() and ai.current().kind == Command.Kind.MOVE_TO:
				moved += 1
	print("NET host: player 2 musketeers with a move order: %d" % moved)
	_crate_report("at start")
	if remote_hero:
		(main.get("rig") as CameraRig).focus_on(remote_hero.global_position)
	await _shot("net_host")
	await _wait(45.0)
	_crate_report("after 45 s")
	var houses: Array = []
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == 2:
			houses.append("%s %d%%" % [building.unit_name, floori(building.percent())])
	print("NET host: player 2 (%s) buildings %s; Gangsaw active %s" % [Techs.civ_of(2), ", ".join(houses), Techs.is_active(2, "Gangsaw")])


func _crate_report(label: String) -> void:
	for player: int in MatchSetup.players():
		var orders: Array = []
		for node in get_tree().get_nodes_in_group("units"):
			var unit := node as Unit
			var ai := unit.controller as AIController if unit else null
			if unit and ai and unit.player == player and not unit.is_hero and unit.can_gather():
				var order := ai.current()
				orders.append("%s %s x%d" % [unit.unit_name, Command.Kind.keys()[order.kind] if order else "idle", ai.queue.size()])
		var crates := 0
		for node in get_tree().get_nodes_in_group("resources"):
			var site := node as ResourceSite
			if site and site.types.has("AbstractResourceCrate"):
				crates += 1
		print("NET host crates %s: player %d (%s) gatherers [%s]; crates left on map %d; stock food %d wood %d coin %d" % [label, player, str(MatchSetup.slot_of(player).get("kind")), ", ".join(orders), crates, Economy.amount(player, "Food"), Economy.amount(player, "Wood"), Economy.amount(player, "Gold")])


func _migration() -> void:
	if role == "host":
		if relay_address != "":
			Lan.host_relay(relay_address, room)
		else:
			Lan.host()
		MatchSetup.set_slot(1, {"kind": MatchSetup.KIND_OPEN})
		MatchSetup.set_slot(2, {"kind": MatchSetup.KIND_OPEN})
		MatchSetup.set_slot(3, {"kind": MatchSetup.KIND_BOT, "team": 2})
		var waited := 0.0
		while MatchSetup.remote_humans() < 2 and waited < JOIN_TIMEOUT + 20.0:
			await _wait(0.5)
			waited += 0.5
		print("NET host lobby: %s" % str(MatchSetup.active().map(func(slot: Dictionary) -> String: return "%s/%s/peer %d" % [slot["kind"], slot["name"], int(slot.get("peer", 0))])))
		Lan.start_match()
		await _wait(20.0)
		print("NET host: quitting to test the takeover")
		return
	await _wait(2.0 if role == "client" else 4.0)
	Lan.join(_address())
	var waited := 0.0
	while not Net.started and waited < 90.0:
		await _wait(0.5)
		waited += 0.5
	print("NET %s: match started=%s as peer %d, successor %d" % [role, Net.started, Net.my_peer, Net.successor_peer()])
	await _wait(60.0)
	var simulated := 0
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and not unit.puppet:
			simulated += 1
	var main := get_tree().current_scene
	print("NET %s takeover package: %d unit orders restored" % [role, Net.restored_orders])
	print("NET %s after takeover: role %s, hosting %s, peer %d, entities %d, simulated units %d, bots %d, peers %s, status '%s'" % [role,
		Net.Role.keys()[Net.role], Lan.hosting, Net.my_peer, Net.entities.size(), simulated, (main.get("bots") as Array).size() if main and main.get("bots") is Array else -1,
		str(Net.peers()), Lan.status])


func _address() -> String:
	return room + Lan.RELAY_MARK + relay_address if relay_address != "" else "127.0.0.1"


func _client() -> void:
	await _wait(2.0)
	Lan.join(_address())
	var waited := 0.0
	while Net.role != Net.Role.CLIENT and waited < JOIN_TIMEOUT + 20.0:
		await _wait(0.5)
		waited += 0.5
	print("NET client: joined=%s slot=%d" % [Lan.joined, Lan.local_slot()])
	waited = 0.0
	while (Net._local_hero == null) and waited < 60.0:
		await _wait(0.5)
		waited += 0.5
	var hero: Unit = Net._local_hero
	print("NET client: hero=%s player=%d entities=%d" % [str(hero.global_position.snapped(Vector3.ONE * 0.1)) if hero else "none", GameConfig.local_player, Net.entities.size()])
	if hero == null:
		return
	await _wait(2.0)
	var main := get_tree().current_scene
	var start := hero.global_position
	var direct := hero.controller as DirectController
	direct.scripted_move = Vector2(0, -1)
	direct.scripted_run = true
	await _wait(3.0)
	direct.scripted_move = Vector2.ZERO
	direct.scripted_run = false
	await _wait(1.0)
	print("NET client: hero moved %.1f m (%s -> %s)" % [start.distance_to(hero.global_position), str(start.snapped(Vector3.ONE * 0.1)), str(hero.global_position.snapped(Vector3.ONE * 0.1))])
	var session: PlayerSession = main.get("session")
	session.toggle_rts()
	var mine: Array = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == GameConfig.local_player and unit.unit_name == "Musketeer":
			mine.append(unit)
	var rts: RtsControls = main.get("rts")
	rts.select(mine)
	rts.order_move(hero.global_position + Vector3(10, 0, 10))
	print("NET client: ordered %d musketeers, stock food %d wood %d" % [mine.size(), Economy.amount(GameConfig.local_player, "Food"), Economy.amount(GameConfig.local_player, "Wood")])
	await _wait(5.0)
	var center := Vector3.ZERO
	for unit: Unit in mine:
		center += unit.global_position
	print("NET client: musketeers now around %s" % str((center / maxf(mine.size(), 1)).snapped(Vector3.ONE * 0.1)))
	await _shot("net_client")
	await _client_techs(main)
	await _rejoin()


func _rejoin() -> void:
	var before: Unit = get_tree().current_scene.get("hero")
	var old_scene := get_tree().current_scene
	var where := before.global_position if before else Vector3.ZERO
	Lan.leave()
	print("NET client: left the game on purpose")
	await _wait(2.0)
	Lan.join(_address())
	var waited := 0.0
	var hero: Unit = null
	while waited < 20.0:
		await _wait(0.5)
		waited += 0.5
		var scene := get_tree().current_scene
		if scene and scene != old_scene and scene.get("hero") is Unit and is_instance_valid(scene.get("hero")):
			hero = scene.get("hero")
			break
	var entities := Net.entities.size()
	print("NET client: rejoined %s after %.1f s, hero %s at %s (was at %s), entities %d, slot %d" % [hero != null, waited, hero.unit_name if hero else "-",
		str(hero.global_position.snapped(Vector3.ONE * 0.1)) if hero else "-", str(where.snapped(Vector3.ONE * 0.1)), entities, Lan.local_slot()])
	if hero:
		await _wait(3.0)
		var start := hero.global_position
		var direct := hero.controller as DirectController
		if direct:
			direct.scripted_move = Vector2(0, 1)
			await _wait(3.0)
			direct.scripted_move = Vector2.ZERO
		await _wait(1.0)
		print("NET client: after rejoin the hero walked %.1f m (direct control %s), entities %d" % [start.distance_to(hero.global_position), direct != null, Net.entities.size()])
		await _shot("net_client_rejoined")


func _client_techs(main: Node) -> void:
	var player := GameConfig.local_player
	for line: String in ["medium rare please", "<censored>", "nova & orion", "speed always wins"]:
		Net.request_cheat(line)
	await _wait(1.0)
	var town: Building = null
	var workers: Array = []
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.unit_name == "TownCenter":
			town = building
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.unit_name == Economy.villager_for(player):
			workers.append(unit)
	if town == null:
		print("NET client: no Town Center")
		return
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var house := Economy.house_for(player)
	for name: String in ["Market", house]:
		var spot: Variant = Placement.find_spot(main, name, town.global_position, 0.0, player, 14.0, 50.0, random)
		if spot != null:
			Net.request_place(name, spot, 0.0, workers, name != "Market")
	var market: Building = null
	var waited := 0.0
	while waited < 20.0:
		await _wait(0.5)
		waited += 0.5
		for node in get_tree().get_nodes_in_group("buildings"):
			var building := node as Building
			if building and building.player == player and building.unit_name == "Market" and building.is_complete():
				market = building
		if market:
			break
	print("NET client (%s): Market finished %s after %.1f s; offers %s" % [Techs.civ_of(player), market != null, waited, ", ".join(market.techs_offered()) if market else "-"])
	if market == null:
		return
	print("NET client: research Gangsaw -> '%s'" % market.research("Gangsaw"))
	waited = 0.0
	while not Techs.is_active(player, "Gangsaw") and waited < 10.0:
		await _wait(0.5)
		waited += 0.5
	var settler: Unit = workers[0] if not workers.is_empty() else null
	print("NET client: Gangsaw active on the client %s after %.1f s; a %s now chops at %.3f; market queue %s" % [Techs.is_active(player, "Gangsaw"), waited,
		Economy.villager_for(player), float(settler.gather_rates.get("Tree", 0.0)) if settler else 0.0, str(market.queue)])
	await _wait(2.0)
