class_name PlayerSession
extends Node

signal notice(text: String)

var hero: Unit = null
var direct: DirectController = null
var hero_ai: AIController = null
var rig: CameraRig = null
var rts: RtsControls = null
var squad: SquadOrders = null
var placer: BuildPlacer = null
var world: Node = null
var forced_rts := false


func setup(hero_unit: Unit, camera_rig: CameraRig, rts_controls: RtsControls) -> void:
	hero = hero_unit
	rig = camera_rig
	rts = rts_controls
	direct = DirectController.new()
	hero_ai = AIController.new()
	hero.is_hero = true
	hero.set_controller(direct)
	rig.follow(hero, direct)
	rts.rig = rig
	rts.active = false
	hero.knocked_out.connect(_on_hero_knocked_out)
	hero.revived.connect(_on_hero_revived)
	squad = SquadOrders.new()
	squad.name = "SquadOrders"
	add_child(squad)
	squad.setup(self)
	squad.notice.connect(func(text: String) -> void: notice.emit(text))
	placer = BuildPlacer.new()
	placer.name = "BuildPlacer"
	placer.session = self
	placer.world = world
	add_child(placer)
	placer.notice.connect(func(text: String) -> void: notice.emit(text))
	rts.placer = placer
	_update_mouse()


func in_rts() -> bool:
	return rig.mode == CameraRig.Mode.RTS


func toggle_rts() -> void:
	if in_rts():
		if not hero.is_alive():
			notice.emit("The hero is down. Wait for him to recover.")
			return
		forced_rts = false
		hero_ai.queue.clear()
		hero.set_controller(direct)
		squad.close_menu(false)
		placer.cancel()
		rts.active = false
		rig.leave_rts()
	else:
		squad.close_menu(false)
		placer.cancel()
		hero_ai.queue.clear()
		hero.set_controller(hero_ai)
		rig.enter_rts()
		rts.active = true
	_update_mouse()


func _on_hero_knocked_out(_unit: Unit) -> void:
	hero.visual.sounds.voice("KnockOut")
	forced_rts = true
	if not in_rts():
		toggle_rts()
	notice.emit("%s is knocked out. A friendly unit can revive him, or he gets up in %d s." % [hero.display_name(), GameConfig.KNOCKOUT_SECONDS])


func _on_hero_revived(_unit: Unit) -> void:
	hero.visual.sounds.voice("KnockOutRevived")
	notice.emit("%s is back on his feet. Press Tab to take control." % hero.display_name())


func _unhandled_input(event: InputEvent) -> void:
	if GameConfig.ignore_player_input:
		return
	if event.is_action_pressed("toggle_rts"):
		toggle_rts()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("build_menu") and not in_rts() and hero.is_alive():
		cycle_building()
		get_viewport().set_input_as_handled()
	elif placer.active() and not in_rts() and event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			placer.confirm(rts.builders(), button.shift_pressed)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			placer.cancel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("weapon_ranged"):
		direct.select_weapon(true)
	elif event.is_action_pressed("weapon_melee"):
		direct.select_weapon(false)
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not in_rts() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func cycle_building() -> void:
	var options: Array = GameConfig.BUILDABLE
	var index := options.find(placer.building_name) if placer.active() else -1
	if index + 1 >= options.size():
		placer.cancel()
	else:
		placer.begin(options[index + 1])


func direct_build_point() -> Vector3:
	var origin := hero.global_position
	var target := direct.aim_point
	target.y = 0.0
	var flat := target - Vector3(origin.x, 0.0, origin.z)
	if flat.length() > GameConfig.BUILD_RANGE:
		target = Vector3(origin.x, 0.0, origin.z) + flat.normalized() * GameConfig.BUILD_RANGE
	return target


func _process(_delta: float) -> void:
	if hero == null:
		return
	direct.attack_locked = placer.active() and not in_rts()
	if placer.active() and not in_rts():
		placer.update(direct_build_point(), direct.aim_yaw + PI)


func _update_mouse() -> void:
	if GameConfig.ignore_player_input:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED if in_rts() else Input.MOUSE_MODE_CAPTURED
