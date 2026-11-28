class_name Campaign
extends Node

signal objectives_changed(lines: Array[String])
signal dialogue(text: String, seconds: float)
signal ended(victory: bool)

const TICK := 0.25
const DIALOGUE_MIN := 2.5
const DIALOGUE_MAX := 9.0
const CHARACTERS_PER_SECOND := 15.0
const ARRIVE_DISTANCE := 3.0
const ARRIVE_TIMEOUT := 30.0
const EVENT_DELAY := 1.0
const SIGHT := 28.0
const SOCKET_REACH := 8.0
const HERO_TYPE := "hero"
const BUILDING_TYPE := "building"
const ALL_UNITS := "unit"
const TEAM_OFFSET := 10
const DONE_MARK := "[x] "
const OPEN_MARK := "[ ] "
const TARGET_PARAMS := ["EventID"]
const CONTROL_EFFECTS := ["Fire Event", "Activate Trigger", "Disable Trigger"]
const EDITOR_FLAG := "onlyineditor"
const PROP_FLAGS := ["notselectable", "nounitai"]
const RESOURCE_NAMES := {"food": "Food", "wood": "Wood", "gold": "Gold", "coin": "Gold"}

var main: Node3D = null
var map: MapData = null
var triggers: Dictionary = {}
var order: Array[int] = []
var named: Dictionary = {}
var armies: Dictionary = {}
var shown: Dictionary = {}
var quest_vars: Dictionary = {}
var elapsed := 0.0
var finished := ""
var fired := 0
var unsupported: Dictionary = {}
var _pending: Array[Array] = []
var _arrivals: Array[Dictionary] = []
var _timer := 0.0


static func applies(scenario: MapData) -> bool:
	return scenario != null and not scenario.triggers.is_empty() and not Net.online()


static func configure(scenario: MapData) -> void:
	var present := {}
	for obj: Dictionary in scenario.objects:
		if int(obj.get("player", 0)) > 0:
			present[int(obj["player"])] = true
	for key: Variant in scenario.player_names:
		present[int(str(key))] = true
	present[GameConfig.LOCAL_PLAYER] = true
	var difficulty := int(MatchSetup.slots[1].get("difficulty", MatchSetup.DEFAULT_DIFFICULTY)) if MatchSetup.slots.size() > 1 else MatchSetup.DEFAULT_DIFFICULTY
	var human_civ := str(MatchSetup.slots[0].get("civ", "British"))
	for index in MatchSetup.MAX_PLAYERS:
		var player := index + 1
		if not present.has(player):
			MatchSetup.slots[index] = {"kind": MatchSetup.KIND_CLOSED, "name": "", "civ": MatchSetup.CIVS[index % MatchSetup.CIVS.size()], "color": index, "team": 0, "peer": 0}
			continue
		var team := int(scenario.teams.get(str(player), 0))
		var civ := infer_civ(scenario, player)
		MatchSetup.slots[index] = {"kind": MatchSetup.KIND_HUMAN if player == GameConfig.LOCAL_PLAYER else MatchSetup.KIND_BOT,
			"name": str(scenario.player_names.get(str(player), "Player %d" % player)),
			"civ": civ if civ != "" else human_civ, "color": index, "team": team if team > 0 else TEAM_OFFSET + player,
			"peer": 1 if player == GameConfig.LOCAL_PLAYER else 0, "difficulty": difficulty}
	MatchSetup.apply()


static func infer_civ(scenario: MapData, player: int) -> String:
	var owned := {}
	var tribes := {}
	for obj: Dictionary in scenario.objects:
		if int(obj.get("player", 0)) == player:
			var proto := str(obj.get("proto", ""))
			owned[proto.to_lower()] = true
			var tribe := Techs.native_name(str(AssetCache.unit(proto).get("proto", {}).get("subciv", "")))
			if tribe != "":
				var kinds: Dictionary = tribes.get(tribe, {})
				kinds[proto.to_lower()] = true
				tribes[tribe] = kinds
	var best := ""
	var best_score := 0
	for tribe: String in tribes:
		if (tribes[tribe] as Dictionary).size() > best_score:
			best_score = (tribes[tribe] as Dictionary).size()
			best = tribe
	var civs: Dictionary = AssetCache.manifest.get("civs", {})
	for civ: String in MatchSetup.CIVS:
		var entry: Dictionary = civs.get(civ.to_lower(), {})
		var score := 0
		for item: Dictionary in entry.get("units", []) + entry.get("buildings", []):
			if owned.has(str(item.get("name", "")).to_lower()):
				score += 1
		if score > best_score:
			best_score = score
			best = civ
	return best


func setup(world: Node3D, scenario: MapData) -> void:
	main = world
	map = scenario
	for entry: Dictionary in map.triggers:
		var trigger := entry.duplicate()
		trigger["on"] = bool(entry.get("active", false))
		trigger["since"] = 0.0
		triggers[int(entry.get("id", 0))] = trigger
		order.append(int(entry.get("id", 0)))
	for player in MatchSetup.players():
		Economy.reset(player, GameConfig.STARTING_RESOURCES)


func register(scenario_name: String, node: Node3D) -> void:
	if scenario_name != "" and node:
		named[scenario_name] = node


func place_objects() -> Unit:
	var hero: Unit = null
	for obj: Dictionary in map.objects:
		var player := int(obj.get("player", 0))
		var scenario_name := str(obj.get("name", ""))
		if player <= 0:
			if scenario_name != "" and not named.has(scenario_name):
				register(scenario_name, _marker(map.to_world(obj["at"]), scenario_name))
			continue
		var node := place(str(obj.get("proto", "")), player, map.to_world(obj["at"]), map.yaw_of(obj.get("facing", [0.0, 1.0])))
		if node == null:
			node = _marker(map.to_world(obj["at"]), scenario_name)
		register(scenario_name, node)
		var unit := node as Unit
		if unit and hero == null and player == GameConfig.LOCAL_PLAYER and Techs.types_of(unit.unit_name).has(HERO_TYPE):
			hero = unit
	return hero


func place(proto: String, player: int, at: Vector3, yaw: float) -> Node3D:
	var manifest := AssetCache.unit(proto)
	if manifest.is_empty():
		return null
	var flags := flags_of(manifest)
	if flags.has(EDITOR_FLAG):
		return null
	if manifest.get("proto", {}).get("initialresource", null) != null:
		var site: ResourceSite = main.place_resource(proto, at, yaw)
		return site
	if Techs.types_of(proto).has(BUILDING_TYPE):
		var building: Building = main.place_building(proto, at, player, true, yaw)
		return building
	if flags.has(PROP_FLAGS[0]) and flags.has(PROP_FLAGS[1]):
		var prop: Node3D = main._place_prop(proto, manifest, at, yaw)
		return prop
	var unit: Unit = main.spawn(proto, at, main._civ(player), player)
	unit.rotation.y = yaw
	unit.set_controller(AIController.new())
	return unit


static func flags_of(manifest: Dictionary) -> Dictionary:
	var result := {}
	var listed: Variant = manifest.get("proto", {}).get("flag", [])
	for entry: Variant in (listed if listed is Array else [listed]):
		var text := str(entry.get("#text", "")) if entry is Dictionary else str(entry)
		if text != "":
			result[text.to_lower()] = true
	return result


func _marker(at: Vector3, scenario_name: String) -> Node3D:
	var marker := Node3D.new()
	marker.name = "Marker_%s" % scenario_name.validate_node_name()
	add_child(marker)
	marker.global_position = Vector3(at.x, WorldMap.height(at.x, at.z), at.z)
	return marker


func _physics_process(delta: float) -> void:
	if finished != "":
		return
	elapsed += delta
	for index in range(_pending.size() - 1, -1, -1):
		if float(_pending[index][0]) <= elapsed:
			var event := int(_pending[index][1])
			_pending.remove_at(index)
			_activate(event)
	_check_arrivals()
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = TICK
	for id: int in order:
		var trigger: Dictionary = triggers[id]
		if not bool(trigger["on"]):
			continue
		if _all_true(trigger):
			_run(trigger)
			if finished != "":
				return


func _all_true(trigger: Dictionary) -> bool:
	for condition: Dictionary in trigger.get("conditions", []):
		if not _condition(condition, trigger):
			return false
	return true


func _run(trigger: Dictionary) -> void:
	fired += 1
	if not bool(trigger.get("loop", false)):
		trigger["on"] = false
	for effect: Dictionary in trigger.get("effects", []):
		_effect(effect)
		if finished != "":
			return


func _activate(event: int) -> void:
	if not triggers.has(event):
		return
	var trigger: Dictionary = triggers[event]
	trigger["on"] = true
	trigger["since"] = elapsed


func _later(event_value: Variant, seconds: float) -> void:
	var event := _int(event_value, -1)
	if event >= 0 and triggers.has(event):
		_pending.append([elapsed + seconds, event])


func _condition(condition: Dictionary, trigger: Dictionary) -> bool:
	var p: Dictionary = condition.get("params", {})
	match str(condition.get("type", "")):
		"Always":
			return true
		"Timer":
			return elapsed - float(trigger["since"]) >= _float(p.get("Param1", 0))
		"Timer ms":
			return (elapsed - float(trigger["since"])) * 1000.0 >= _float(p.get("Param1", 0))
		"Is Dead":
			return _nodes(p.get("SrcObject", [])).all(func(node: Node3D) -> bool: return not _alive(node))
		"Is Alive":
			var living := _nodes(p.get("SrcObject", []))
			return not living.is_empty() and living.any(func(node: Node3D) -> bool: return _alive(node))
		"Difficulty Level":
			return _compare(float(int(MatchSetup.slots[1].get("difficulty", MatchSetup.DEFAULT_DIFFICULTY))), str(p.get("Op", "==")), _float(p.get("Level", 0)))
		"Army Is Dead":
			return _army(p.get("SrcArmy", "")).all(func(node: Node3D) -> bool: return not _alive(node))
		"Army Is Alive":
			return _army(p.get("SrcArmy", "")).any(func(node: Node3D) -> bool: return _alive(node))
		"Units in Area":
			var center := _first(p.get("DstObject", []))
			if center == null:
				return false
			var count := _count_near(center.global_position, _int(p.get("Player", 1), 1), str(p.get("UnitType", ALL_UNITS)), _float(p.get("Dist", 10)) * GameConfig.AOE3_UNIT_SCALE)
			return _compare(count, str(p.get("Op", ">=")), _float(p.get("Count", 1)))
		"Distance to Unit":
			var target := _first(p.get("DstObject", []))
			return target != null and _compare(_distance_to(_nodes(p.get("SrcObject", [])), target.global_position), str(p.get("Op", "<=")), _float(p.get("Dist", 0)) * GameConfig.AOE3_UNIT_SCALE)
		"Distance to Point":
			return _compare(_distance_to(_nodes(p.get("SrcObject", [])), _point(p.get("DstPoint", []))), str(p.get("Op", "<=")), _float(p.get("Dist", 0)) * GameConfig.AOE3_UNIT_SCALE)
		"Army Distance to Unit":
			var target := _first(p.get("DstObject", []))
			return target != null and _compare(_distance_to(_army(p.get("SrcArmy", "")), target.global_position), str(p.get("Op", "<=")), _float(p.get("Dist", 0)) * GameConfig.AOE3_UNIT_SCALE)
		"Army Distance to Point":
			return _compare(_distance_to(_army(p.get("SrcArmy", "")), _point(p.get("DstPoint", []))), str(p.get("Op", "<=")), _float(p.get("Dist", 0)) * GameConfig.AOE3_UNIT_SCALE)
		"Percent Damaged":
			var node := _first(p.get("SrcObject", []))
			return node != null and _compare(_damage_percent(node), str(p.get("Op", ">=")), _float(p.get("Percent", 0)))
		"Visible to Player", "Units in LOS":
			var seen := _nodes(p.get("SrcObject", []))
			var viewer := _int(p.get("PlayerID", GameConfig.LOCAL_PLAYER), GameConfig.LOCAL_PLAYER)
			return seen.any(func(node: Node3D) -> bool: return _alive(node) and _count_near(node.global_position, viewer, ALL_UNITS, SIGHT) > 0)
		"Army Visible to Player", "Army in LOS":
			var viewer := _int(p.get("PlayerID", GameConfig.LOCAL_PLAYER), GameConfig.LOCAL_PLAYER)
			return _army(p.get("SrcArmy", "")).any(func(node: Node3D) -> bool: return _alive(node) and _count_near(node.global_position, viewer, ALL_UNITS, SIGHT) > 0)
		"Player Unit Count":
			return _compare(_count_owned(_int(p.get("PlayerID", 1), 1), str(p.get("ProtoUnit", ALL_UNITS))), str(p.get("Op", ">=")), _float(p.get("Count", 0)))
		"Player Resource Count":
			return _compare(Economy.amount(_int(p.get("PlayerID", 1), 1), _resource(p.get("Resource", "Gold"))), str(p.get("Op", ">=")), _float(p.get("Count", 0)))
		"Player Population":
			return _compare(float(Economy.population(_int(p.get("PlayerID", 1), 1))), str(p.get("Op", ">=")), _float(p.get("Count", 0)))
		"All Units And Buildings Dead", "All Units and Buildings Dead":
			var player := _int(p.get("PlayerID", 1), 1)
			return _count_owned(player, ALL_UNITS) == 0 and _count_owned(player, BUILDING_TYPE) == 0
		"All Units Dead":
			return _count_owned(_int(p.get("PlayerID", 1), 1), ALL_UNITS) == 0
		"All Buildings Dead":
			return _count_owned(_int(p.get("PlayerID", 1), 1), BUILDING_TYPE) == 0
		"Units Owned":
			var owner := _int(p.get("Player", 1), 1)
			var owned := _nodes(p.get("SrcObject", []))
			return not owned.is_empty() and owned.all(func(node: Node3D) -> bool: return _owner(node) == owner)
		"Army Owned":
			var owner := _int(p.get("Player", 1), 1)
			var owned := _army(p.get("SrcArmy", ""))
			return not owned.is_empty() and owned.all(func(node: Node3D) -> bool: return _owner(node) == owner)
		"Quest Var Check":
			return _compare(float(quest_vars.get(str(p.get("QuestVar", "")), 0.0)), str(p.get("Op", "==")), _float(p.get("Value", 0)))
		"Nugget Has Been Collected":
			var nugget := _first_any(p.get("NuggetObject", []))
			return nugget == null or not is_instance_valid(nugget) or (nugget is ResourceSite and (nugget as ResourceSite).amount <= 0.0)
		"Player Controls Socket":
			var socket := _first_any(p.get("Socket", []))
			return socket != null and _post_near(socket.global_position, _int(p.get("PlayerID", 1), 1))
		"Is Movie Done Playing":
			return true
		"Abort Cinematic", "Unit Selected", "Unit Type Selected", "Tech Status Equals", "Tech Available", "Player Is Visiting Home City Of Player":
			return false
	_note(str(condition.get("type", "")))
	return false


func _effect(effect: Dictionary) -> void:
	var p: Dictionary = effect.get("params", {})
	var kind := str(effect.get("type", ""))
	match kind:
		"Fire Event", "Activate Trigger":
			_activate(_int(p.get("EventID", -1), -1))
		"Disable Trigger":
			var id := _int(p.get("EventID", -1), -1)
			if triggers.has(id):
				triggers[id]["on"] = false
		"Objective : Discover", "Objective : Show":
			var objective := _int(p.get("Objective", -1), -1)
			if not shown.has(objective):
				shown[objective] = false
			_publish_objectives()
		"Objective : Complete":
			shown[_int(p.get("Objective", -1), -1)] = true
			_publish_objectives()
		"Play Dialogue":
			var seconds := _speak(str(p.get("StringID", "")), _float(p.get("Seconds", 0)))
			_later(p.get("EventID", -1), seconds)
		"Sound Filename":
			var seconds := _speak(str(p.get("Subtitle", "")), 0.0)
			_later(p.get("EventID", -1), seconds if str(p.get("Subtitle", "")) != "" else EVENT_DELAY)
		"Overlay Text", "FakeCounter Set Text", "Win Message", "Win/Lose Message":
			_speak(str(p.get("Text", "")), _float(p.get("Duration", 0)))
		"You Win":
			_finish(true)
		"You Lose":
			_finish(false)
		"Grant Resources":
			Economy.add(_int(p.get("PlayerID", 1), 1), _resource(p.get("ResName", "Gold")), _float(p.get("Amount", 0)))
		"Tribute":
			var amount := _float(p.get("Amount", 0))
			var kind_name := _resource(p.get("ResName", "Gold"))
			var giver := _int(p.get("FromPlayerID", 1), 1)
			var given := minf(amount, Economy.amount(giver, kind_name))
			Economy.add(giver, kind_name, -given)
			Economy.add(_int(p.get("ToPlayerID", 1), 1), kind_name, given)
		"Unit Create":
			var created := place(str(p.get("ProtoName", "")), _int(p.get("PlayerID", 1), 1), _point(p.get("Location", [])), deg_to_rad(_float(p.get("Heading", 0))))
			if created:
				register(str(p.get("ScenName", "")), created)
		"Unit Create Multi":
			for index in _int(p.get("Count", 1), 1):
				place(str(p.get("ProtoName", "")), _int(p.get("PlayerID", 1), 1), _point(p.get("Location", [])) + _spread(index), deg_to_rad(_float(p.get("Heading", 0))))
		"Army Deploy":
			var key := str(p.get("SrcArmy", ""))
			if str(p.get("Clear", "false")) == "true":
				armies[key] = []
			var members: Array = armies.get(key, [])
			var owner := _int(key.get_slice(",", 0), 1)
			for index in _int(p.get("Count", 1), 1):
				var node := place(str(p.get("ProtoName", "")), owner, _point(p.get("Location", [])) + _spread(index), deg_to_rad(_float(p.get("Heading", 0))))
				if node:
					members.append(node)
			armies[key] = members
		"Move to Unit", "Army Move to Unit":
			var target := _first_any(p.get("DstObject", []))
			var movers := _nodes(p.get("SrcObject", [])) if kind == "Move to Unit" else _army(p.get("SrcArmy", ""))
			if target:
				_order_move(movers, target.global_position, str(p.get("Run", "false")) == "true", p.get("EventID", -1))
		"Move to Point", "Move To Point", "Army Move":
			var movers := _army(p.get("SrcArmy", "")) if kind == "Army Move" else _nodes(p.get("SrcObject", []))
			_order_move(movers, _point(p.get("DstPoint", p.get("Point", []))), str(p.get("Run", "false")) == "true", p.get("EventID", -1))
		"Unit Work", "Army Work":
			var target := _first_any(p.get("DstObject", []))
			var workers := _nodes(p.get("SrcObject", [])) if kind == "Unit Work" else _army(p.get("SrcArmy", ""))
			if target:
				for node: Node3D in workers:
					_order_work(node, target)
			_later(p.get("EventID", -1), EVENT_DELAY)
		"AI Create Attack Plan":
			_order_move(_army(p.get("SrcArmy", "")), _point(p.get("Area", [])), false, -1)
		"Destroy", "Kill":
			for node: Node3D in _nodes(p.get("SrcObject", [])):
				_kill(node)
		"Army Destroy":
			for node: Node3D in _army(p.get("SrcArmy", "")):
				_kill(node)
		"Damage Unit":
			for node: Node3D in _nodes(p.get("SrcObject", [])):
				_hurt(node, _float(p.get("DamageAmt", 0)))
		"Damage Unit Percent":
			for node: Node3D in _nodes(p.get("SrcObject", [])):
				_hurt(node, float(node.get("max_hp")) * _float(p.get("Percent", p.get("DamagePercent", 0))) / 100.0)
		"Damage Units in Area":
			var center := _first_any(p.get("SrcObject", []))
			if center:
				for node: Node3D in _units_near(center.global_position, _int(p.get("Player", 1), 1), str(p.get("UnitType", ALL_UNITS)), _float(p.get("Dist", 5)) * GameConfig.AOE3_UNIT_SCALE):
					_hurt(node, _float(p.get("Damage", 0)))
		"Convert":
			for node: Node3D in _nodes(p.get("SrcObject", [])):
				_replace(node, "", _int(p.get("PlayerID", 1), 1))
		"Army Convert":
			var key := str(p.get("SrcArmy", ""))
			var converted: Array = []
			for node: Node3D in _army(key):
				var replacement := _replace(node, "", _int(p.get("PlayerID", 1), 1))
				if replacement:
					converted.append(replacement)
			armies[key] = converted
		"Change Unit Type":
			for node: Node3D in _nodes(p.get("SrcObject", [])):
				_replace(node, str(p.get("ProtoUnit", "")), _owner(node))
		"Teleport Units":
			var spot := _point(p.get("Area", []))
			var index := 0
			for node: Node3D in _nodes(p.get("SrcObject", [])):
				var at := spot + _spread(index)
				node.global_position = Vector3(at.x, WorldMap.height(at.x, at.z) + 0.1, at.z)
				index += 1
		"Player : SetAge":
			var player := _int(p.get("Player", 1), 1)
			var age := clampi(_int(p.get("Age", 0), 0), 0, Economy.AGE_NAMES.size() - 1)
			Economy.set_age_state(player, age, -1.0, age)
			Economy.age_reached.emit(player, age)
		"Quest Var Set":
			quest_vars[str(p.get("QVName", ""))] = _float(p.get("Value", 0))
		"Quest Var Modify":
			var name := str(p.get("QVName", ""))
			quest_vars[name] = _apply(float(quest_vars.get(name, 0.0)), str(p.get("Oper", "+")), _float(p.get("Value", 0)))
		"Counter:Add Timer":
			var seconds := maxf(_float(p.get("Start", 0)) - _float(p.get("Stop", 0)), 0.0)
			_speak(str(p.get("Msg", "")), minf(seconds, DIALOGUE_MAX))
			_later(p.get("Event", -1), seconds)
		"Diplomacy":
			var first := _int(p.get("Player1", 1), 1)
			var second := _int(p.get("Player2", 2), 2)
			var status := str(p.get("Status", "")).to_lower()
			if status.begins_with("ally"):
				GameConfig.player_teams[second] = GameConfig.team_of(first)
			elif status.begins_with("enemy") and GameConfig.team_of(first) == GameConfig.team_of(second):
				GameConfig.player_teams[second] = TEAM_OFFSET * 2 + second
		_:
			if not CONTROL_EFFECTS.has(kind):
				for key: String in TARGET_PARAMS:
					if p.has(key):
						_later(p[key], maxf(_float(p.get("Duration", p.get("Time", 0))), EVENT_DELAY))
				_note(kind)


func _note(kind: String) -> void:
	unsupported[kind] = int(unsupported.get(kind, 0)) + 1


func _finish(victory: bool) -> void:
	if finished != "":
		return
	finished = "victory" if victory else "defeat"
	ended.emit(victory)


func _speak(text: String, seconds: float) -> float:
	if text.strip_edges() == "":
		return EVENT_DELAY
	var shown_for := seconds if seconds > 0.0 else clampf(text.length() / CHARACTERS_PER_SECOND, DIALOGUE_MIN, DIALOGUE_MAX)
	dialogue.emit(text, shown_for)
	return shown_for


func objective_lines() -> Array[String]:
	var lines: Array[String] = []
	for objective: Dictionary in map.objectives:
		var id := int(objective.get("id", -1))
		if shown.has(id):
			var text := str(objective.get("text", objective.get("name", "")))
			lines.append((DONE_MARK if bool(shown[id]) else OPEN_MARK) + text)
	return lines


func _publish_objectives() -> void:
	objectives_changed.emit(objective_lines())


func _order_move(movers: Array, point: Vector3, running: bool, event: Variant) -> void:
	var index := 0
	var moving: Array = []
	for node: Node3D in movers:
		var unit := node as Unit
		if unit == null or not unit.is_alive():
			continue
		var ai := unit.controller as AIController
		if ai:
			ai.queue.clear()
			ai.command(Command.move_to(point + _spread(index), running))
			moving.append(unit)
			index += 1
	var target_event := _int(event, -1)
	if target_event >= 0 and triggers.has(target_event):
		_arrivals.append({"units": moving, "point": point, "event": target_event, "deadline": elapsed + ARRIVE_TIMEOUT})


func _check_arrivals() -> void:
	for index in range(_arrivals.size() - 1, -1, -1):
		var arrival := _arrivals[index]
		var point: Vector3 = arrival["point"]
		var waiting: Array = (arrival["units"] as Array).filter(func(unit: Unit) -> bool:
			return is_instance_valid(unit) and unit.is_alive() and Vector2(unit.global_position.x - point.x, unit.global_position.z - point.z).length() > ARRIVE_DISTANCE + 2.0)
		if waiting.is_empty() or elapsed >= float(arrival["deadline"]):
			_arrivals.remove_at(index)
			_activate(int(arrival["event"]))


func _order_work(node: Node3D, target: Node3D) -> void:
	var unit := node as Unit
	if unit == null or not unit.is_alive():
		return
	var ai := unit.controller as AIController
	if ai == null:
		return
	ai.queue.clear()
	if target is ResourceSite:
		ai.command(Command.gather(target))
	elif target is Building and not (target as Building).is_complete() and (target as Building).player == unit.player:
		ai.command(Command.build(target))
	elif (target is Unit or target is Building) and GameConfig.is_enemy(unit.player, _owner(target)):
		ai.command(Command.attack(target))
	else:
		ai.command(Command.move_to(target.global_position))


func _kill(node: Node3D) -> void:
	if not is_instance_valid(node):
		return
	if node is Unit or node is Building:
		if _alive(node):
			node.call("take_damage", float(node.get("hp")) + 1.0, "", null)
	else:
		node.queue_free()


func _hurt(node: Node3D, amount: float) -> void:
	if is_instance_valid(node) and (node is Unit or node is Building) and _alive(node) and amount > 0.0:
		node.call("take_damage", amount, "", null)


func _replace(node: Node3D, proto: String, owner: int) -> Node3D:
	if not is_instance_valid(node) or not (node is Unit or node is Building):
		return null
	if node == main.get("hero"):
		(node as Unit).player = owner
		return node
	var wanted := proto if proto != "" else str(node.get("unit_name"))
	var fraction := float(node.get("hp")) / maxf(float(node.get("max_hp")), 1.0)
	var replacement := place(wanted, owner, node.global_position, node.rotation.y)
	if replacement == null:
		return null
	if replacement is Unit or replacement is Building:
		replacement.set("hp", float(replacement.get("max_hp")) * clampf(fraction, 0.05, 1.0))
	for key: String in named.keys():
		if named[key] == node:
			named[key] = replacement
	for army: String in armies:
		var members: Array = armies[army]
		var at := members.find(node)
		if at >= 0:
			members[at] = replacement
	node.queue_free()
	return replacement


static func _owner(node: Node3D) -> int:
	if not is_instance_valid(node):
		return 0
	var value: Variant = node.get("player")
	return int(value) if value is int or value is float else 0


func _nodes(names: Variant) -> Array:
	var result: Array = []
	for scenario_name: Variant in (names if names is Array else [names]):
		var node: Variant = named.get(str(scenario_name))
		if node != null and is_instance_valid(node):
			result.append(node)
	return result


func _first(names: Variant) -> Node3D:
	var found := _nodes(names)
	return found[0] if not found.is_empty() else null


func _first_any(names: Variant) -> Node3D:
	for scenario_name: Variant in (names if names is Array else [names]):
		var node: Variant = named.get(str(scenario_name))
		if node != null:
			return node if is_instance_valid(node) else null
	return null


func _army(key: Variant) -> Array:
	var members: Array = armies.get(str(key), [])
	return members.filter(func(node: Variant) -> bool: return is_instance_valid(node))


func _alive(node: Node3D) -> bool:
	if not is_instance_valid(node):
		return false
	if node is Unit:
		return (node as Unit).is_alive()
	if node is Building:
		return (node as Building).is_targetable()
	if node is ResourceSite:
		return (node as ResourceSite).amount > 0.0
	return true


func _point(value: Variant) -> Vector3:
	if value is Array and (value as Array).size() >= 3:
		var at := map.to_world(value)
		return Vector3(at.x, WorldMap.height(at.x, at.z), at.z)
	return Vector3.ZERO


func _spread(index: int) -> Vector3:
	if index == 0:
		return Vector3.ZERO
	var ring := ceili(sqrt(float(index)))
	var angle := index * 2.399963
	return Vector3(cos(angle), 0.0, sin(angle)) * (1.4 * ring)


func _matches(node: Node3D, kind: String) -> bool:
	var wanted := kind.to_lower()
	var unit_name := str(node.get("unit_name"))
	if wanted == ALL_UNITS:
		return node is Unit
	if wanted == BUILDING_TYPE:
		return node is Building
	return unit_name.to_lower() == wanted or Techs.types_of(unit_name).has(wanted)


func _units_near(center: Vector3, player: int, kind: String, radius: float) -> Array:
	var result: Array = []
	for group: String in ["units", "buildings"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node3D
			if body and _owner(body) == player and _alive(body) and _matches(body, kind):
				if Vector2(body.global_position.x - center.x, body.global_position.z - center.z).length() <= radius:
					result.append(body)
	return result


func _count_near(center: Vector3, player: int, kind: String, radius: float) -> float:
	return float(_units_near(center, player, kind, radius).size())


func _count_owned(player: int, kind: String) -> float:
	var count := 0
	for group: String in ["units", "buildings"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node3D
			if body and _owner(body) == player and _alive(body) and _matches(body, kind):
				count += 1
	return float(count)


func _distance_to(nodes: Array, point: Vector3) -> float:
	var best := INF
	for node: Node3D in nodes:
		if _alive(node):
			best = minf(best, Vector2(node.global_position.x - point.x, node.global_position.z - point.z).length())
	return best


func _damage_percent(node: Node3D) -> float:
	if not (node is Unit or node is Building):
		return 0.0
	return (1.0 - float(node.get("hp")) / maxf(float(node.get("max_hp")), 1.0)) * 100.0


func _post_near(point: Vector3, player: int) -> bool:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.unit_name == TradeRoutes.POST and building.global_position.distance_to(point) <= SOCKET_REACH:
			return true
	return false


func _resource(value: Variant) -> String:
	return str(RESOURCE_NAMES.get(str(value).to_lower(), str(value)))


static func _compare(left: float, op: String, right: float) -> bool:
	match op.strip_edges():
		"==":
			return is_equal_approx(left, right)
		"!=":
			return not is_equal_approx(left, right)
		">":
			return left > right
		">=":
			return left >= right
		"<":
			return left < right
		"<=":
			return left <= right
	return false


static func _apply(left: float, op: String, right: float) -> float:
	match op.strip_edges():
		"+":
			return left + right
		"-":
			return left - right
		"*":
			return left * right
		"/":
			return left / right if right != 0.0 else left
	return right


static func _float(value: Variant) -> float:
	var text := str(value).strip_edges()
	return float(text) if text.is_valid_float() or text.is_valid_int() else 0.0


static func _int(value: Variant, fallback: int) -> int:
	var text := str(value).strip_edges()
	return int(text) if text.is_valid_int() else (int(float(text)) if text.is_valid_float() else fallback)
