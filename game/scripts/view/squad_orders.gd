class_name SquadOrders
extends Node

signal notice(text: String)

enum Order { FOLLOW_ME, STAND_GROUND, ATTACK_TARGET, CHARGE, RETURN_TO_WORK, RETURN_TO_FORMATION }

const LABELS := ["Follow Me", "Stand your Ground", "Charge", "Charge", "Return to Work", "Return to Formation"]
const ACTIONS := ["squad_follow", "squad_hold", "", "squad_charge", "squad_return", "squad_formation"]
const WHEEL: Array[int] = [Order.FOLLOW_ME, Order.RETURN_TO_FORMATION, Order.STAND_GROUND, Order.CHARGE]
const MENU_RADIUS := 140.0
const MENU_DEADZONE := 28.0
const STATE_WORDS := {
	Command.Kind.MOVE_TO: "moving",
	Command.Kind.ATTACK: "attacking",
	Command.Kind.FOLLOW: "following",
	Command.Kind.HOLD: "standing ground",
	Command.Kind.CHARGE: "charging",
	Command.Kind.GATHER: "gathering",
	Command.Kind.BUILD: "building",
	Command.Kind.FIGHT: "fighting",
}

var session: PlayerSession = null
var menu_open := false
var menu_cursor := Vector2.ZERO
var _squad: Array[Unit] = []
var _saved: Dictionary = {}


func setup(player_session: PlayerSession) -> void:
	session = player_session
	session.hero.damaged.connect(_on_hero_damaged)


func members() -> Array[Unit]:
	var picked := _selected()
	if picked.is_empty():
		_squad.assign(_squad.filter(_usable))
		picked = _squad.duplicate()
	if picked.is_empty():
		picked = _nearby()
	return picked


func fighters() -> Array[Unit]:
	var result: Array[Unit] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and _usable(unit) and _fighting(unit.controller as AIController):
			result.append(unit)
	return result


func source() -> String:
	if not _selected().is_empty():
		return "selected"
	if not _squad.filter(_usable).is_empty():
		return "squad"
	return "nearby"


func menu_choice() -> int:
	if menu_cursor.length() < MENU_DEADZONE:
		return -1
	var angle := fposmod(atan2(menu_cursor.x, -menu_cursor.y), TAU)
	return int(round(angle / (TAU / WHEEL.size()))) % WHEEL.size()


func wheel_order(slot: int) -> Order:
	return WHEEL[slot] as Order


func label(order: Order) -> String:
	return LABELS[order]


func hotkey(order: Order) -> String:
	var action: String = ACTIONS[order]
	if not InputMap.has_action(action):
		return ""
	for event: InputEvent in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key:
			return OS.get_keycode_string(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	return ""


func open_menu() -> void:
	menu_open = true
	menu_cursor = Vector2.ZERO
	session.direct.input_locked = true


func close_menu(confirm: bool) -> void:
	if not menu_open:
		return
	var choice := menu_choice()
	menu_open = false
	menu_cursor = Vector2.ZERO
	session.direct.input_locked = false
	if confirm and choice >= 0:
		issue(wheel_order(choice))


func issue(order: Order) -> void:
	var units := members()
	if order == Order.RETURN_TO_FORMATION:
		for fighter in fighters():
			if not units.has(fighter):
				units.append(fighter)
	if units.is_empty():
		notice.emit("No units within %d m to command" % GameConfig.SQUAD_RADIUS)
		return
	match order:
		Order.FOLLOW_ME, Order.RETURN_TO_FORMATION:
			_follow(units, order)
		Order.STAND_GROUND:
			_hold(units)
		Order.ATTACK_TARGET, Order.CHARGE:
			_charge(units)
		Order.RETURN_TO_WORK:
			_return(units)


func status_text() -> String:
	var units := members()
	if units.is_empty():
		return "No units within %d m  ·  Q squad orders" % GameConfig.SQUAD_RADIUS
	var counts: Dictionary = {}
	var words: Array[String] = []
	for unit in units:
		var ai := unit.controller as AIController
		var order := ai.current() if ai else null
		var word: String = STATE_WORDS.get(order.kind, "busy") if order else "idle"
		if not counts.has(word):
			counts[word] = 0
			words.append(word)
		counts[word] += 1
	var parts: Array[String] = []
	for word in words:
		parts.append("%d %s" % [counts[word], word])
	var where: String = {"selected": "selected", "squad": "in squad", "nearby": "within %d m" % GameConfig.SQUAD_RADIUS}[source()]
	return "Squad: %d %s  —  %s" % [units.size(), where, ", ".join(parts)]


func _on_hero_damaged(amount: float, attacker: Node) -> void:
	if amount <= 0.0 or not _hostile(attacker):
		return
	var foe := attacker as Node3D
	var engaged: Array[Unit] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or not _usable(unit) or not _retaliates(unit):
			continue
		_replace(unit, [Command.fight(foe)])
		engaged.append(unit)
	if engaged.is_empty():
		return
	for unit in engaged:
		if not _squad.has(unit):
			_squad.append(unit)
	var shuffled := engaged.duplicate()
	shuffled.shuffle()
	RtsControls.speak(shuffled.slice(0, 1), "Attack")
	var foe_unit := foe as Unit
	var foe_name: String = foe_unit.display_name() if foe_unit else (foe as Building).display_name
	notice.emit("Squad retaliates against %s — %d %s" % [foe_name, engaged.size(), "unit" if engaged.size() == 1 else "units"])


func _retaliates(unit: Unit) -> bool:
	if not unit.aggressive or (unit.combat.melee == null and unit.combat.ranged == null and not unit.naval):
		return false
	var ai := unit.controller as AIController
	var order := ai.current()
	if order == null:
		return false
	if order.kind == Command.Kind.FIGHT:
		return not _hostile(order.target)
	if (order.kind == Command.Kind.ATTACK or order.kind == Command.Kind.CHARGE) and not order.automatic:
		return false
	for item: Command in ai.queue:
		if item.kind == Command.Kind.FOLLOW and item.target == session.hero:
			return true
	return false


func _fighting(ai: AIController) -> bool:
	if ai == null:
		return false
	for item: Command in ai.queue:
		if item.kind == Command.Kind.FIGHT:
			return true
	return false


func _hostile(target: Variant) -> bool:
	if not is_instance_valid(target):
		return false
	var foe := target as Unit
	if foe:
		return GameConfig.is_enemy(session.hero.player, foe.player) and foe.is_targetable()
	var structure := target as Building
	return structure != null and GameConfig.is_enemy(session.hero.player, structure.player) and structure.is_targetable()


func _follow(units: Array[Unit], order: Order) -> void:
	var hero := session.hero
	var local := Formation.local_slots(units.size(), mini(units.size(), GameConfig.FOLLOW_COLUMNS), GameConfig.FORMATION_SPACING, GameConfig.FOLLOW_FIRST_ROW)
	var slots := Formation.world_slots(hero.global_position, -hero.global_basis.z, local)
	for pair: Array in Formation.assign(units, slots, hero.global_position):
		_replace(pair[0], [Command.follow(hero, local[slots.find(pair[1])], true)])
	_finish(units, order)


func _hold(units: Array[Unit]) -> void:
	var hero := session.hero
	var forward := -session.direct.aim_basis().z
	forward.y = 0.0
	forward = forward.normalized() if forward.length() > 0.001 else -hero.global_basis.z
	var local := Formation.line_with_gap(units.size(), GameConfig.HOLD_LINE_MAX, GameConfig.FORMATION_SPACING)
	var slots := Formation.world_slots(hero.global_position, forward, local)
	for pair: Array in Formation.assign(units, slots, hero.global_position):
		_replace(pair[0], [Command.move_to(pair[1]), Command.hold(forward)])
	MoveMarker.spawn(get_tree().current_scene, hero.global_position, GameConfig.ORDER_COLOR)
	_finish(units, Order.STAND_GROUND)


func _charge(units: Array[Unit]) -> void:
	var victim: Node3D = _crosshair_enemy()
	var structure := session.direct.crosshair_building
	if victim == null and is_instance_valid(structure) and GameConfig.is_enemy(session.hero.player, structure.player) and structure.is_targetable():
		victim = structure
	if victim == null:
		victim = _nearest_enemy(session.hero.global_position, GameConfig.CHARGE_RANGE)
	if victim == null:
		notice.emit("No enemy under the crosshair or within %d m to charge" % GameConfig.CHARGE_RANGE)
		return
	for unit in units:
		_interrupt(unit, Command.charge(victim) if victim is Unit else Command.attack(victim))
	MoveMarker.spawn(get_tree().current_scene, victim.global_position, GameConfig.player_color(int(victim.get("player"))))
	_finish(units, Order.CHARGE)


func _return(units: Array[Unit]) -> void:
	for unit in units:
		var ai := unit.controller as AIController
		if ai == null:
			continue
		var saved: Dictionary = _saved.get(unit, {})
		if saved.is_empty():
			continue
		ai.queue.clear()
		ai.command(Command.move_to(saved["position"]))
		for order: Command in saved["queue"]:
			ai.command(order, true)
		_saved.erase(unit)
	notice.emit("%s — %d %s" % [LABELS[Order.RETURN_TO_WORK], units.size(), "unit" if units.size() == 1 else "units"])
	var shuffled := units.duplicate()
	shuffled.shuffle()
	RtsControls.speak(shuffled.slice(0, 1), "Acknowledge")
	_squad.clear()


func _finish(units: Array[Unit], order: Order) -> void:
	if _selected().is_empty():
		_squad.assign(units)
	var shuffled := units.duplicate()
	shuffled.shuffle()
	RtsControls.speak(shuffled.slice(0, 1), "Attack" if order == Order.CHARGE else "Acknowledge")
	notice.emit("%s — %d %s" % [LABELS[order], units.size(), "unit" if units.size() == 1 else "units"])


func _replace(unit: Unit, orders: Array) -> void:
	var ai := unit.controller as AIController
	if ai == null:
		return
	_remember(unit, ai)
	ai.queue.clear()
	for order: Command in orders:
		ai.command(order, true)


func _interrupt(unit: Unit, order: Command) -> void:
	var ai := unit.controller as AIController
	if ai == null:
		return
	_remember(unit, ai)
	var rest := ai.queue.filter(func(item: Command) -> bool: return item.kind != Command.Kind.ATTACK and item.kind != Command.Kind.CHARGE)
	ai.queue.clear()
	ai.command(order, true)
	for item: Command in rest:
		ai.command(item, true)


func _remember(unit: Unit, ai: AIController) -> void:
	if _saved.has(unit):
		return
	var queue := ai.queue.filter(func(item: Command) -> bool: return not item.automatic)
	_saved[unit] = {"position": unit.global_position, "queue": queue}


func _crosshair_enemy() -> Unit:
	var looked := session.rig.crosshair_unit
	if is_instance_valid(looked) and GameConfig.is_enemy(session.hero.player, looked.player) and looked.is_targetable():
		return looked
	var camera := session.rig.camera
	var forward := -camera.global_basis.z
	var best: Unit = null
	var best_angle := deg_to_rad(GameConfig.SQUAD_TARGET_CONE)
	for node in get_tree().get_nodes_in_group("units"):
		var other := node as Unit
		if other == null or not GameConfig.is_enemy(session.hero.player, other.player) or not other.is_targetable():
			continue
		if other.global_position.distance_to(session.hero.global_position) > GameConfig.SQUAD_TARGET_RANGE:
			continue
		var angle := forward.angle_to(other.chest_position() - camera.global_position)
		if angle < best_angle:
			best = other
			best_angle = angle
	return best


func _nearest_enemy(point: Vector3, radius: float) -> Unit:
	var best: Unit = null
	var best_distance := radius
	for node in get_tree().get_nodes_in_group("units"):
		var other := node as Unit
		if other == null or not GameConfig.is_enemy(session.hero.player, other.player) or not other.is_targetable():
			continue
		var distance := other.global_position.distance_to(point)
		if distance <= best_distance:
			best = other
			best_distance = distance
	return best


func _selected() -> Array[Unit]:
	var result: Array[Unit] = []
	result.assign(session.rts.selected.filter(_usable))
	return result


func _nearby() -> Array[Unit]:
	var result: Array[Unit] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and _usable(unit) and unit.global_position.distance_to(session.hero.global_position) <= GameConfig.SQUAD_RADIUS:
			result.append(unit)
	return result


func _usable(unit: Variant) -> bool:
	var candidate := unit as Unit
	return is_instance_valid(candidate) and candidate != session.hero and candidate.player == session.hero.player \
		and candidate.is_alive() and candidate.controller is AIController


func _unhandled_input(event: InputEvent) -> void:
	if session == null or GameConfig.ignore_player_input:
		return
	if session.in_rts() or not session.hero.is_alive():
		close_menu(false)
		return
	if event.is_action_pressed("squad_menu") and not event.is_echo():
		open_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("squad_menu"):
		close_menu(true)
	elif menu_open and event is InputEventMouseMotion:
		menu_cursor = (menu_cursor + (event as InputEventMouseMotion).relative).limit_length(MENU_RADIUS)
	elif menu_open and event is InputEventMouseButton and event.pressed:
		close_menu((event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
		get_viewport().set_input_as_handled()
	else:
		for index in ACTIONS.size():
			if ACTIONS[index] != "" and event.is_action_pressed(ACTIONS[index]):
				issue(index as Order)
				get_viewport().set_input_as_handled()
				return
