extends Node

const SAMPLE_SECONDS := 15.0
const ARMY_SECONDS := 5.0
const SCORE_DIVISOR := 10.0
const VILLAGER_TYPE := "abstractvillager"
const RESOURCES := ["Food", "Wood", "Gold"]
const SHADOW_FLAG := "Shadow"
const COUNTERS := ["kills", "losses", "razed", "buildings_lost", "built", "trained", "settlers", "techs", "shipments", "peak_army"]
const VALUES := ["kill_value", "tech_value"]

static var current: Variant = null

var world: Node3D = null
var elapsed := 0.0
var players: Dictionary = {}
var samples: Array = []
var _sample_left := SAMPLE_SECONDS
var _army_left := 0.0


func setup(main: Node3D) -> void:
	world = main
	name = "MatchStats"
	current = self
	for player: int in MatchSetup.players():
		players[player] = _blank()
	get_tree().node_added.connect(_on_node_added)
	for node in get_tree().get_nodes_in_group("units"):
		_hook(node)
	for node in get_tree().get_nodes_in_group("buildings"):
		_hook(node)
	Techs.researched.connect(_on_researched)
	Economy.age_reached.connect(_on_age)
	HomeCity.shipment_sent.connect(_on_shipment)
	_sample()


func _exit_tree() -> void:
	if current == self:
		current = null


func _blank() -> Dictionary:
	var entry := {"ages": {}}
	for key: String in COUNTERS:
		entry[key] = 0
	for key: String in VALUES:
		entry[key] = 0.0
	return entry


func _process(delta: float) -> void:
	elapsed += delta
	_sample_left -= delta
	if _sample_left <= 0.0:
		_sample_left = SAMPLE_SECONDS
		_sample()
	if not Net.simulates():
		return
	_army_left -= delta
	if _army_left <= 0.0:
		_army_left = ARMY_SECONDS
		_count_armies()


func _on_node_added(node: Node) -> void:
	if node is Unit or node is Building:
		_hook(node)


func _hook(node: Node) -> void:
	var unit := node as Unit
	if unit:
		if not unit.died.is_connected(_on_unit_died):
			unit.died.connect(_on_unit_died)
			unit.damaged.connect(_on_unit_damaged.bind(unit))
		return
	var building := node as Building
	if building and not building.destroyed.is_connected(_on_building_destroyed):
		building.destroyed.connect(_on_building_destroyed)
		building.damaged.connect(_on_building_damaged)
		building.completed.connect(_on_building_completed)
		building.trained.connect(_on_trained)


func _owner_of(source: Node) -> int:
	if source == null or not is_instance_valid(source):
		return 0
	var value: Variant = source.get("player")
	return int(value) if value != null else 0


func _counts(player: int) -> bool:
	return Net.simulates() and players.has(player)


func _add(player: int, key: String, amount: Variant = 1) -> void:
	var entry: Dictionary = players[player]
	entry[key] = entry[key] + amount


func _value_of(player: int, unit_name: String) -> float:
	var total := 0.0
	var price := Economy.cost_of(Techs.proto(player, unit_name))
	for kind: String in price:
		total += float(price[kind])
	return total


func _on_unit_damaged(_amount: float, source: Node, unit: Unit) -> void:
	if unit.hp > 0.0 or unit.is_hero or unit.is_dummy:
		return
	var killer := _owner_of(source)
	if not _counts(killer) or not GameConfig.is_enemy(killer, unit.player):
		return
	_add(killer, "kills")
	_add(killer, "kill_value", _value_of(unit.player, unit.unit_name))


func _on_unit_died(unit: Unit) -> void:
	if unit.is_dummy or not _counts(unit.player):
		return
	_add(unit.player, "losses")


func _on_building_damaged(building: Building, _amount: float, source: Node) -> void:
	if building.hp > 0.0:
		return
	var killer := _owner_of(source)
	if not _counts(killer) or not GameConfig.is_enemy(killer, building.player):
		return
	_add(killer, "razed")
	_add(killer, "kill_value", _value_of(building.player, building.unit_name))


func _on_building_destroyed(building: Building) -> void:
	if _counts(building.player):
		_add(building.player, "buildings_lost")


func _on_building_completed(building: Building) -> void:
	if _counts(building.player):
		_add(building.player, "built")


func _on_trained(building: Building, unit_name: String) -> void:
	if not _counts(building.player):
		return
	_add(building.player, "trained")
	if Techs.types_of(unit_name).has(VILLAGER_TYPE):
		_add(building.player, "settlers")


func _on_researched(player: int, tech: String) -> void:
	if not _counts(player):
		return
	var data := Techs.entry(tech)
	if (data.get("flags", []) as Array).has(SHADOW_FLAG):
		return
	var price: Dictionary = data.get("cost", {})
	if price.is_empty():
		return
	var total := 0.0
	for kind: String in price:
		total += float(price[kind])
	_add(player, "techs")
	_add(player, "tech_value", total)


func _on_age(player: int, age: int) -> void:
	if players.has(player):
		(players[player]["ages"] as Dictionary)[age] = elapsed


func _on_shipment(player: int, _card: String) -> void:
	if _counts(player):
		_add(player, "shipments")


func _count_armies() -> void:
	var counts: Dictionary = {}
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and players.has(unit.player) and unit.is_alive() and not unit.is_dummy and not unit.is_hero and not unit.can_gather() and Victory.fights(unit):
			counts[unit.player] = int(counts.get(unit.player, 0)) + 1
	for player: int in counts:
		players[player]["peak_army"] = maxi(int(players[player]["peak_army"]), int(counts[player]))


static func gathered(player: int, kind: String) -> float:
	return float(Economy.gathered.get(player, {}).get(kind, 0.0))


func collected(player: int) -> float:
	var total := 0.0
	for kind: String in RESOURCES:
		total += gathered(player, kind)
	return total


func score(player: int) -> Dictionary:
	var entry: Dictionary = players.get(player, _blank())
	var military := roundi(float(entry["kill_value"]) / SCORE_DIVISOR)
	var economy := roundi(collected(player) / SCORE_DIVISOR)
	var technology := roundi(float(entry["tech_value"]) / SCORE_DIVISOR)
	return {"military": military, "economy": economy, "technology": technology, "total": military + economy + technology}


func _sample() -> void:
	var scores := {}
	for player: int in players:
		scores[player] = int(score(player)["total"])
	samples.append({"t": elapsed, "scores": scores})


func report() -> Dictionary:
	_sample()
	var rows: Array = []
	var victory: Variant = world.get("victory") if world else null
	for player: int in players:
		var entry: Dictionary = (players[player] as Dictionary).duplicate(true)
		var slot := MatchSetup.slot_of(player)
		entry["player"] = player
		entry["name"] = str(slot.get("name", "Player %d" % player))
		entry["civ"] = MatchSetup.civ_label(str(slot.get("civ", "")))
		entry["nation"] = str(slot.get("civ", ""))
		entry["color"] = GameConfig.player_color(player)
		entry["team"] = GameConfig.team_of(player)
		entry["score"] = score(player)
		entry["age"] = Economy.age(player)
		entry["xp"] = roundi(HomeCity.total_xp(player))
		entry["out"] = str((victory.get("out") as Dictionary).get(player, "")) if victory and victory.get("out") is Dictionary else ""
		for kind: String in RESOURCES:
			entry[kind] = roundi(gathered(player, kind))
		rows.append(entry)
	return {"elapsed": elapsed, "rows": rows, "samples": samples.duplicate(true)}


func snapshot() -> Dictionary:
	return {"players": players.duplicate(true), "gathered": Economy.gathered.duplicate(true)}


func apply_snapshot(values: Dictionary) -> void:
	var shared: Dictionary = values.get("players", {})
	for player: Variant in shared:
		players[int(player)] = (shared[player] as Dictionary).duplicate(true)
	var amounts: Dictionary = values.get("gathered", {})
	for player: Variant in amounts:
		Economy.gathered[int(player)] = (amounts[player] as Dictionary).duplicate()
