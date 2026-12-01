extends RefCounted

const RADIUS := 35.0
const WINDOW := 60.0
const MIN_FALLEN := 3
const DELAY_MIN := 0.4
const DELAY_MAX := 1.5

static var _fallen: Array[Dictionary] = []


static func after_kill(victim: Unit, source: Node) -> void:
	if source == null or not is_instance_valid(source) or source.get("player") == null or not victim.is_inside_tree():
		return
	var winner := int(source.get("player"))
	if not GameConfig.is_enemy(winner, victim.player):
		return
	var now := Time.get_ticks_msec() / 1000.0
	var at := victim.global_position
	_fallen = _fallen.filter(func(entry: Dictionary) -> bool: return now - float(entry["time"]) <= WINDOW)
	_fallen.append({"at": at, "time": now, "player": victim.player})
	var friends: Array[Unit] = []
	for node in victim.get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit == victim or not unit.is_alive() or unit.global_position.distance_to(at) > RADIUS:
			continue
		if GameConfig.is_enemy(winner, unit.player):
			return
		if unit.player > 0:
			friends.append(unit)
	var near := func(entry: Dictionary) -> bool:
		return GameConfig.is_enemy(winner, int(entry["player"])) and (entry["at"] as Vector3).distance_to(at) <= RADIUS
	if _fallen.filter(near).size() < MIN_FALLEN:
		return
	_fallen = _fallen.filter(func(entry: Dictionary) -> bool: return not near.call(entry))
	for unit in friends:
		var timer := victim.get_tree().create_timer(randf_range(DELAY_MIN, DELAY_MAX), false)
		timer.timeout.connect(func() -> void:
			if is_instance_valid(unit):
				unit.cheer())
