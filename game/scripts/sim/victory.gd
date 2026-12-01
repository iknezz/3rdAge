class_name Victory
extends Node

const TICK := 2.0
const MONOPOLY_TECH := "TradeMonopoly"
const MONOPOLY_SECONDS := 300.0
const MONOPOLY_MARKS := [240.0, 180.0, 120.0, 60.0, 30.0, 10.0]
const TOWN_CENTER_TYPE := "abstracttowncenter"
const RESIGN_ARMY := 5
const RESIGN_DELAY := 20.0
const EVENT := "victory"
const DEFEATED := "defeated"
const RESIGNED := "resigned"
const MONOPOLY := "monopoly"
const MONOPOLY_TRACK := "someofakind"
const MONOPOLY_START_SOUND := "UI_StrategyWarning"
const MONOPOLY_LOST_SOUND := "TradeMonopolyLost"

var world: Node3D = null
var out: Dictionary = {}
var monopoly_player := -1
var monopoly_left := 0.0
var decided := false
var _offers: Dictionary = {}
var _hopeless: Dictionary = {}
var _marks: Dictionary = {}
var _tick := TICK


func setup(main: Node3D) -> void:
	world = main
	name = "Victory"
	Techs.researched.connect(_on_researched)


func _process(delta: float) -> void:
	if monopoly_player >= 0:
		monopoly_left = maxf(0.0, monopoly_left - delta)
		for mark: float in MONOPOLY_MARKS:
			if monopoly_left <= mark and not _marks.has(mark):
				_marks[mark] = true
				_say_local("Trade Monopoly of %s: %s left" % [_name(monopoly_player), clock_text(mark)])
	if not Net.simulates() or decided:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	_check_monopoly()
	_check_bots(TICK)
	for player: int in MatchSetup.players():
		if not out.has(player) and not standing(player):
			_eliminate(player, DEFEATED, true)
	_check_end()


func standing(player: int) -> bool:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and counts_building(building):
			return true
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and counts_unit(unit):
			return true
	return false


static func counts_building(building: Building) -> bool:
	if building.dying or not building.is_targetable() or not building.is_complete():
		return false
	return not building.trains.is_empty() or Techs.types_of(building.unit_name).has(TOWN_CENTER_TYPE)


static func counts_unit(unit: Unit) -> bool:
	if unit.is_dummy or unit.life == Unit.Life.DEAD or unit.life == Unit.Life.KNOCKED_OUT:
		return false
	return unit.can_gather() or unit.can_build() or unit.is_wagon() or fights(unit)


static func fights(unit: Unit) -> bool:
	return unit.combat != null and (unit.combat.ranged != null or unit.combat.melee != null or unit.combat.siege != null)


func resign(player: int) -> void:
	if out.has(player) or decided or not MatchSetup.players().has(player):
		return
	_eliminate(player, RESIGNED, true)
	_check_end()


func can_resign(player: int) -> bool:
	return not decided and not out.has(player) and MatchSetup.players().has(player)


func _eliminate(player: int, how: String, clear: bool) -> void:
	out[player] = how
	_hopeless.erase(player)
	_set_offer(player, false)
	if clear:
		_clear(player)
	_stop_bot(player)
	_tell_out(player, how)
	Net.world_event(EVENT, ["out", player, how])


func _clear(player: int) -> void:
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and not unit.is_dummy:
			unit.perish()
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and not building.dying:
			building.collapse_now()


func _stop_bot(player: int) -> void:
	for bot: EnemyAI in world.get("bots"):
		if bot.player == player:
			bot.set_physics_process(false)
			bot.set_process(false)


func _check_end() -> void:
	var left := MatchSetup.players().filter(func(player: int) -> bool: return not out.has(player))
	var rivals := left.any(func(player: int) -> bool:
		return left.any(func(other: int) -> bool: return GameConfig.is_enemy(player, other)))
	if not rivals:
		decided = true
		if monopoly_player >= 0:
			monopoly_player = -1
	_local_result()


func _local_result() -> void:
	var local := GameConfig.local_player
	if world == null or str(world.get("outcome")) != "" or not MatchSetup.players().has(local):
		return
	if out.has(local):
		var how := str(out[local])
		var text := "Defeat. You resigned." if how == RESIGNED else ("Defeat. %s won by Trade Monopoly." % _monopoly_winner_name() if how == MONOPOLY else "Defeat. You have been defeated.")
		world.finish_local("defeat", text)
		return
	var enemies := MatchSetup.players().filter(func(player: int) -> bool: return GameConfig.is_enemy(local, player))
	if enemies.is_empty() or enemies.any(func(player: int) -> bool: return not out.has(player)):
		return
	var by_monopoly := enemies.any(func(player: int) -> bool: return str(out[player]) == MONOPOLY)
	world.finish_local("victory", "Victory! Your Trade Monopoly has won the game." if by_monopoly else "Victory! Your enemies have been defeated.")


func _monopoly_winner_name() -> String:
	for player: int in MatchSetup.players():
		if not out.has(player) and GameConfig.is_enemy(GameConfig.local_player, player):
			return _name(player)
	return "The enemy"


func _check_bots(step: float) -> void:
	for bot: EnemyAI in world.get("bots"):
		var player := bot.player
		if out.has(player) or not MatchSetup.players().has(player):
			continue
		if _hopeless_now(player):
			_hopeless[player] = float(_hopeless.get(player, 0.0)) + step
			if float(_hopeless[player]) >= RESIGN_DELAY:
				_eliminate(player, RESIGNED, true)
		else:
			_hopeless.erase(player)


func _hopeless_now(player: int) -> bool:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and not building.dying and Techs.types_of(building.unit_name).has(TOWN_CENTER_TYPE):
			return false
	var army := 0
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.player != player or not counts_unit(unit):
			continue
		if unit.can_gather() or unit.is_wagon():
			return false
		if fights(unit):
			army += 1
	return army < RESIGN_ARMY


func sites() -> Array[Dictionary]:
	return TradeRoutes.current.sockets if TradeRoutes.current else [] as Array[Dictionary]


func control(player: int) -> int:
	var count := 0
	for socket: Dictionary in sites():
		var held: Variant = socket.get("post")
		if not is_instance_valid(held):
			continue
		var post := held as Building
		if post == null or post.dying or not post.is_complete() or post.player <= 0:
			continue
		if post.player == player or not GameConfig.is_enemy(player, post.player):
			count += 1
	return count


func _holds(player: int) -> bool:
	var total := sites().size()
	return total > 0 and control(player) * 2 > total


func _check_monopoly() -> void:
	if monopoly_player >= 0:
		if not _holds(monopoly_player):
			_break_monopoly()
		elif monopoly_left <= 0.0:
			var winner := monopoly_player
			monopoly_player = -1
			for player: int in MatchSetup.players():
				if not out.has(player) and GameConfig.is_enemy(winner, player):
					_eliminate(player, MONOPOLY, false)
	for player: int in MatchSetup.players():
		_set_offer(player, not out.has(player) and monopoly_player < 0 and _holds(player))


func _set_offer(player: int, on: bool) -> void:
	if bool(_offers.get(player, false)) == on:
		return
	_offers[player] = on
	Techs.set_status(player, MONOPOLY_TECH, "obtainable" if on else "unobtainable")
	Net.world_event(EVENT, ["offer", player, on])


func _on_researched(player: int, tech: String) -> void:
	if tech.to_lower() != MONOPOLY_TECH.to_lower() or not Net.simulates():
		return
	if monopoly_player >= 0 or decided or not _holds(player):
		Techs.deactivate(player, MONOPOLY_TECH)
		Net.world_event(EVENT, ["monopoly", player, -1.0])
		_tell(player, "The Trade Monopoly could not start: you no longer hold more than half of the Trading Post sites.")
		return
	_start_monopoly(player, MONOPOLY_SECONDS)
	Net.world_event(EVENT, ["monopoly", player, MONOPOLY_SECONDS])
	for other: int in MatchSetup.players():
		_set_offer(other, false)


func _start_monopoly(player: int, seconds: float) -> void:
	monopoly_player = player
	monopoly_left = seconds
	_marks.clear()
	for mark: float in MONOPOLY_MARKS:
		if mark >= seconds:
			_marks[mark] = true
	var local := GameConfig.local_player
	var text := ""
	if player == local or not GameConfig.is_enemy(local, player):
		text = "Hold more than half of the Trading Post sites for %s to win." % clock_text(seconds)
		_say_local("Trade Monopoly started! " + text)
	else:
		text = "%s must lose Trading Posts within %s, or you lose." % [_name(player), clock_text(seconds)]
		_say_local("%s has started a Trade Monopoly! Take their Trading Posts down to half of the sites within %s." % [_name(player), clock_text(seconds)])
	Sfx.play_flat(MONOPOLY_START_SOUND)
	Music.play_special(MONOPOLY_TRACK)
	var hud: Variant = world.get("hud") if world else null
	if hud:
		hud.call("show_banner", "Trade Monopoly", text)


func _monopoly_ended() -> void:
	Sfx.play_flat(MONOPOLY_LOST_SOUND)
	Music.end_special()


func _break_monopoly() -> void:
	var player := monopoly_player
	monopoly_player = -1
	Techs.deactivate(player, MONOPOLY_TECH)
	Net.world_event(EVENT, ["monopoly", player, -1.0])
	_say_local("The Trade Monopoly of %s has been broken." % _name(player))
	_monopoly_ended()


func apply_event(args: Array) -> void:
	if args.size() < 3:
		return
	var player := int(args[1])
	match str(args[0]):
		"out":
			out[player] = str(args[2])
			_tell_out(player, str(args[2]))
			_check_end()
		"offer":
			Techs.set_status(player, MONOPOLY_TECH, "obtainable" if bool(args[2]) else "unobtainable")
		"monopoly":
			var seconds := float(args[2])
			if seconds < 0.0:
				if monopoly_player == player:
					_say_local("The Trade Monopoly of %s has been broken." % _name(player))
					_monopoly_ended()
				monopoly_player = -1
				Techs.deactivate(player, MONOPOLY_TECH)
			else:
				_start_monopoly(player, seconds)


func _tell_out(player: int, how: String) -> void:
	if how == MONOPOLY:
		return
	if player == GameConfig.local_player:
		_say_local("You have resigned." if how == RESIGNED else "You have been Defeated!")
	else:
		_say_local(("%s has resigned." if how == RESIGNED else "%s has been defeated.") % _name(player))


func _tell(player: int, text: String) -> void:
	if world and world.has_method("_tell"):
		world.call("_tell", player, text)


func _say_local(text: String) -> void:
	var session: Variant = world.get("session") if world else null
	if session:
		(session as PlayerSession).notice.emit(text)


func _name(player: int) -> String:
	return str(MatchSetup.slot_of(player).get("name", "Player %d" % player))


static func clock_text(seconds: float) -> String:
	var whole := ceili(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]
