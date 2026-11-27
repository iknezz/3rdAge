class_name BattleMusic
extends Node

const POLL_SECONDS := 0.5
const ENGAGE_RANGE := 45.0
const CALM_SECONDS := 25.0
const MIN_BATTLE_SECONDS := 40.0
const HP_EPSILON := 0.01
const BATTLE := "battle"
const PEACE := "gameplay"

var in_battle := false
var _hp: Dictionary = {}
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
	var me := GameConfig.local_player
	var ours: Array[Vector3] = []
	var struck: Array[Vector3] = []
	var hurt_ours := false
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
				hurt_ours = true
			elif GameConfig.is_enemy(me, owner):
				struck.append(thing.global_position)
	_hp = fresh
	if hurt_ours:
		return true
	for at: Vector3 in struck:
		for mine: Vector3 in ours:
			if at.distance_to(mine) <= ENGAGE_RANGE:
				return true
	return false
