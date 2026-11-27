class_name BattleMusic
extends Node

const POLL_SECONDS := 0.5
const ENGAGE_RANGE := 45.0
const WINDOW_SECONDS := 8.0
const OUR_LOSS_TO_START := 120.0
const THEIR_LOSS_TO_START := 200.0
const VICTIMS_TO_START := 3
const CALM_SECONDS := 25.0
const MIN_BATTLE_SECONDS := 40.0
const HP_EPSILON := 0.01
const BATTLE := "battle"
const PEACE := "gameplay"
const OURS := 0
const THEIRS := 1

var in_battle := false
var last_reason := ""
var _hp: Dictionary = {}
var _events: Array = []
var _poll := 0.0
var _clock := 0.0
var _last_fight := -INF
var _battle_started := -INF


func _process(delta: float) -> void:
	_clock += delta
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = POLL_SECONDS
	if fighting():
		_last_fight = _clock
	var wanted := _clock - _last_fight < CALM_SECONDS
	if wanted and not in_battle:
		in_battle = true
		_battle_started = _clock
		Music.switch_category(BATTLE)
	elif not wanted and in_battle and _clock - _battle_started > MIN_BATTLE_SECONDS:
		in_battle = false
		Music.switch_category(PEACE)


func fighting() -> bool:
	var fresh_hits := _collect_hits()
	while not _events.is_empty() and _clock - float(_events[0][0]) > WINDOW_SECONDS:
		_events.pop_front()
	if fresh_hits == 0:
		return false
	if in_battle:
		return true
	var loss := [0.0, 0.0]
	var victims := [{}, {}]
	for event: Array in _events:
		loss[event[1]] += float(event[3])
		victims[event[1]][event[2]] = true
	if loss[OURS] >= OUR_LOSS_TO_START or victims[OURS].size() >= VICTIMS_TO_START:
		last_reason = "we lost %.0f hit points on %d targets" % [loss[OURS], victims[OURS].size()]
		return true
	if loss[THEIRS] >= THEIR_LOSS_TO_START or victims[THEIRS].size() >= VICTIMS_TO_START:
		last_reason = "enemies near us lost %.0f hit points on %d targets" % [loss[THEIRS], victims[THEIRS].size()]
		return true
	return false


func _collect_hits() -> int:
	var me := GameConfig.local_player
	var ours: Array[Vector3] = []
	var struck: Array = []
	var hits := 0
	var fresh := {}
	for group: String in ["units", "buildings"]:
		for node in get_tree().get_nodes_in_group(group):
			var thing := node as Node3D
			if thing == null or thing.get("is_dummy") == true:
				continue
			var owner := int(thing.get("player"))
			var health := float(thing.get("hp"))
			var key := thing.get_instance_id()
			var before := float(_hp.get(key, health))
			fresh[key] = health
			if owner == me:
				ours.append(thing.global_position)
			if health >= before - HP_EPSILON:
				continue
			if owner == me:
				_events.append([_clock, OURS, key, before - health])
				hits += 1
			elif GameConfig.is_enemy(me, owner):
				struck.append([thing.global_position, key, before - health])
	_hp = fresh
	for hit: Array in struck:
		for mine: Vector3 in ours:
			if (hit[0] as Vector3).distance_to(mine) <= ENGAGE_RANGE:
				_events.append([_clock, THEIRS, hit[1], hit[2]])
				hits += 1
				break
	return hits
