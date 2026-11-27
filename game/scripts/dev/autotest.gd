class_name AutoTest
extends Node

const SCENARIOS := {
	"m1": [
		[1.5, "shot", "01_third_idle"],
		[0.0, "move", Vector2(0, -1)],
		[1.2, "shot", "02_third_walk"],
		[0.0, "run", true],
		[1.2, "shot", "03_third_run"],
		[0.0, "run", false],
		[0.0, "move", Vector2(1, 0)],
		[1.2, "shot", "04_third_walk_side"],
		[0.0, "move", Vector2.ZERO],
		[0.6, "view", null],
		[0.15, "shot", "05_blend_midway"],
		[0.8, "shot", "06_first_idle"],
		[0.0, "pitch", -65.0],
		[0.3, "shot", "07_first_look_down"],
		[0.0, "pitch", 0.0],
		[0.0, "move", Vector2(0, -1)],
		[1.0, "shot", "08_first_walk"],
		[0.0, "move", Vector2.ZERO],
		[0.0, "view", null],
		[0.8, "shot", "09_back_to_third"],
		[0.0, "measure", 3.0],
		[0.0, "quit", null],
	],
	"m2": [
		[0.0, "music_check", null],
		[1.5, "shot", "m2_01_third"],
		[0.0, "tab", null],
		[0.15, "shot", "m2_02_pulling_up"],
		[0.6, "shot", "m2_03_rts"],
		[0.0, "select_all", null],
		[0.2, "shot", "m2_04_selected"],
		[0.0, "order", Vector3(-6, 0, -22)],
		[0.5, "shot", "m2_05_moving"],
		[5.0, "report", "after first order"],
		[0.0, "shot", "m2_06_arrived"],
		[0.0, "rts_view", [0.9, 26.0]],
		[0.6, "shot", "m2_07_rotated_zoomed"],
		[0.0, "order", Vector3(10, 0, -4)],
		[0.8, "tab", null],
		[0.15, "shot", "m2_08_flying_down"],
		[0.5, "report", "after switching back while moving"],
		[0.0, "shot", "m2_09_third_after"],
		[0.0, "move", Vector2(0, -1)],
		[1.0, "shot", "m2_10_direct_walk"],
		[0.0, "move", Vector2.ZERO],
		[0.0, "tab", null],
		[0.8, "shot", "m2_11_rts_again"],
		[0.0, "measure", 3.0],
		[0.0, "quit", null],
	],
	"pose": [
		[1.0, "pose_check", "idle a"],
		[0.4, "pose_check", "idle b"],
		[0.0, "shot", "pose_01_third_idle"],
		[0.0, "move", Vector2(0, -1)],
		[0.6, "pose_check", "walk a"],
		[0.3, "pose_check", "walk b"],
		[0.0, "shot", "pose_02_third_walk"],
		[0.0, "aim", true],
		[0.6, "pose_check", "walk aiming"],
		[0.0, "shot", "pose_03_third_walk_aim"],
		[0.0, "move", Vector2.ZERO],
		[0.0, "aim", false],
		[0.0, "view", null],
		[1.0, "pose_check", "first person"],
		[0.0, "fp_probe", "level"],
		[0.0, "side_shot", "pose_04b_side_ready"],
		[0.0, "shot", "pose_04_first_ready"],
		[0.0, "fire", null],
		[0.05, "shot", "pose_05_first_fire"],
		[0.0, "fp_probe", "fired"],
		[0.3, "fp_probe", "reload start"],
		[0.3, "shot", "pose_06_first_reload"],
		[0.0, "fp_probe", "reloading"],
		[0.0, "side_shot", "pose_06b_side_reload"],
		[3.0, "pitch", -45.0],
		[0.4, "shot", "pose_07_first_look_down"],
		[0.0, "pitch", 30.0],
		[0.4, "shot", "pose_08_first_look_up"],
		[0.0, "pitch", 0.0],
		[0.0, "weapon", false],
		[0.6, "pose_check", "first person sword"],
		[0.0, "fp_probe", "sword"],
		[0.0, "side_shot", "pose_09c_side_sword"],
		[0.0, "shot", "pose_09_first_sword"],
		[0.0, "view", null],
		[0.8, "shot", "pose_09b_third_sword"],
		[0.0, "weapon", true],
		[0.0, "move", Vector2(0, -1)],
		[0.8, "fire", null],
		[0.3, "shot", "pose_10_third_walk_fire"],
		[0.0, "move", Vector2.ZERO],
		[0.0, "quit", null],
	],
	"sword": [
		[0.0, "view", null],
		[0.0, "weapon", false],
		[1.2, "fp_probe", "sword ready"],
		[0.0, "root_probe", null],
		[0.0, "shot", "sword_00_ready"],
		[0.0, "fire", null],
		[0.15, "fp_probe", "swing 0.15"],
		[0.0, "shot", "sword_01"],
		[0.15, "fp_probe", "swing 0.30"],
		[0.0, "shot", "sword_02"],
		[0.0, "side_shot", "sword_02b_side"],
		[0.15, "fp_probe", "swing 0.45"],
		[0.0, "shot", "sword_03"],
		[0.15, "fp_probe", "swing 0.60"],
		[0.0, "shot", "sword_04"],
		[0.0, "side_shot", "sword_04b_side"],
		[0.3, "fp_probe", "swing 0.90"],
		[0.0, "shot", "sword_05"],
		[0.5, "fp_probe", "swing 1.40"],
		[0.0, "shot", "sword_06"],
		[1.0, "shot", "sword_07_after"],
		[0.0, "quit", null],
	],
	"m4": [
		[1.5, "squad_report", "start"],
		[0.0, "squad_order", 0],
		[0.0, "move", Vector2(-1, 0)],
		[4.0, "squad_report", "follow me, hero walking"],
		[0.0, "top_shot", "m4_01_follow_walking"],
		[0.0, "move", Vector2.ZERO],
		[3.0, "squad_report", "follow me, hero stopped"],
		[0.0, "top_shot", "m4_02_follow_stopped"],
		[0.0, "shot", "m4_03_third_person"],
		[0.0, "squad_order", 1],
		[4.0, "squad_report", "hold here"],
		[0.0, "top_shot", "m4_04_hold_line"],
		[0.0, "move", Vector2(1, 0)],
		[3.0, "move", Vector2.ZERO],
		[0.5, "squad_report", "hero walked away, squad holds"],
		[0.0, "menu", "open"],
		[0.0, "menu_cursor", Vector2(-90, 70)],
		[0.1, "shot", "m4_05_radial_menu"],
		[0.0, "menu", "cancel"],
		[0.0, "place_enemies", Vector3(0, 0, -26)],
		[0.3, "aim_at_enemy", 0],
		[0.2, "squad_order", 2],
		[5.0, "top_shot", "m4_06_attack"],
		[5.0, "squad_report", "attack my target"],
		[0.0, "aim_at_enemy", 2],
		[0.2, "squad_order", 3],
		[5.0, "top_shot", "m4_07_charge"],
		[6.0, "squad_report", "charge"],
		[0.0, "squad_order", 4],
		[14.0, "squad_report", "return to work"],
		[0.0, "top_shot", "m4_08_returned"],
		[0.0, "select_some", 3],
		[0.0, "squad_order", 0],
		[4.0, "squad_report", "three selected units follow"],
		[0.0, "measure", 3.0],
		[0.0, "quit", null],
	],
	"audio": [
		[0.5, "record", "start"],
		[0.0, "mark", "walk"],
		[0.0, "move", Vector2(0, -1)],
		[2.0, "move", Vector2.ZERO],
		[0.5, "view", null],
		[0.6, "aim_at", 2],
		[0.3, "mark", "musket"],
		[0.0, "fire", null],
		[2.0, "melee_setup", 3],
		[0.3, "mark", "sword"],
		[0.0, "fire", null],
		[2.0, "view", null],
		[0.5, "mark", "squad follow"],
		[0.0, "squad_order", 0],
		[2.0, "tab", null],
		[0.6, "mark", "rts select"],
		[0.0, "select_all_voice", null],
		[2.0, "mark", "rts move"],
		[0.0, "order", Vector3(-6, 0, -10)],
		[2.0, "mark", "rts attack"],
		[0.0, "rts_attack_voice", null],
		[2.5, "record", "stop"],
		[0.0, "played", null],
		[0.0, "quit", null],
	],
	"turn_fire": [
		[1.0, "turn_setup", null],
		[0.3, "shot", "turn_00_before"],
		[0.0, "fire", null],
		[0.0, "turn_probe", "fired"],
		[0.1, "turn_probe", "0.1 s"],
		[0.0, "shot", "turn_01_0.1s"],
		[0.15, "turn_probe", "0.25 s"],
		[0.0, "shot", "turn_02_0.25s"],
		[0.2, "turn_probe", "0.45 s"],
		[0.0, "shot", "turn_03_0.45s"],
		[1.5, "turn_probe", "after"],
		[0.0, "report", "after the turned shot"],
		[0.0, "quit", null],
	],
	"m5": [
		[1.0, "economy_report", "start"],
		[0.0, "town_shot", ["m5_01_town_top", 46.0]],
		[0.0, "town_close", "m5_02_town_close"],
		[0.0, "gather_setup", null],
		[6.0, "town_close", "m5_03_working"],
		[6.0, "economy_report", "after 12 s of work"],
		[0.0, "town_shot", ["m5_04_working_top", 30.0]],
		[0.0, "tab", null],
		[0.8, "rts_town", null],
		[0.3, "select_settlers", 2],
		[0.2, "place_ghost", ["Manor", Vector3(14, 0, -4)]],
		[0.2, "shot", "m5_05_rts_ghost"],
		[0.0, "place_confirm", null],
		[0.3, "building_report", "manor placed"],
		[0.0, "speed", 4.0],
		[15.0, "speed", 1.0],
		[0.0, "building_report", "manor after 15 s"],
		[0.0, "economy_report", "after the manor"],
		[0.0, "select_town_center", null],
		[0.3, "train", 2],
		[0.2, "shot", "m5_06_rts_town_center"],
		[0.0, "speed", 4.0],
		[55.0, "speed", 1.0],
		[0.0, "economy_report", "after training"],
		[0.0, "town_shot", ["m5_07_town_after", 30.0]],
		[0.0, "tab", null],
		[1.0, "face_town", null],
		[0.5, "build_key", null],
		[0.3, "shot", "m5_08_third_ghost"],
		[0.0, "place_confirm", null],
		[0.5, "building_report", "manor placed in 3rd person"],
		[0.0, "measure", 3.0],
		[0.0, "quit", null],
	],
	"m6": [
		[0.5, "ai_report", "start"],
		[0.0, "speed", 8.0],
		[60.0, "ai_report", "1 min"],
		[60.0, "ai_report", "2 min"],
		[0.0, "speed", 1.0],
		[0.0, "enemy_town_shot", "m6_01_enemy_town_2min"],
		[0.0, "speed", 8.0],
		[60.0, "ai_report", "3 min"],
		[60.0, "ai_report", "4 min"],
		[25.0, "ai_report", "4.4 min"],
		[0.0, "speed", 1.0],
		[0.0, "army_shot", "m6_02_wave"],
		[0.0, "speed", 8.0],
		[40.0, "ai_report", "5.1 min"],
		[0.0, "speed", 1.0],
		[0.0, "army_shot", "m6_03_battle"],
		[0.0, "speed", 8.0],
		[70.0, "ai_report", "6.3 min"],
		[0.0, "speed", 1.0],
		[0.0, "army_shot", "m6_04_later"],
		[0.0, "counterattack", null],
		[0.0, "speed", 8.0],
		[50.0, "ai_report", "counterattack 50 s"],
		[0.0, "speed", 1.0],
		[0.0, "enemy_town_shot", "m6_05_counterattack"],
		[0.0, "force_victory", null],
		[1.0, "enemy_town_shot", "m6_06_collapse"],
		[2.5, "ai_report", "after the enemy town fell"],
		[0.0, "quit", null],
	],
	"charge": [
		[1.0, "charge_setup", null],
		[0.2, "squad_order", 3],
		[0.0, "charge_watch", 5.0],
		[0.0, "quit", null],
	],
	"m3": [
		[0.0, "combat_stats", null],
		[1.5, "shot", "m3_01_third"],
		[0.0, "view", null],
		[0.6, "aim_at", 2],
		[0.2, "fire", null],
		[0.45, "shot", "m3_02_fired"],
		[0.6, "shot", "m3_03_reloading"],
		[0.0, "report", "after first shot"],
		[2.4, "set_hp", [2, 10.0]],
		[0.0, "aim_at", 2],
		[0.1, "fire", null],
		[1.4, "shot", "m3_04_dummy_dies"],
		[0.0, "report", "after killing a dummy"],
		[0.0, "melee_setup", 3],
		[0.3, "fire", null],
		[0.35, "shot", "m3_05_sword"],
		[1.0, "report", "after the sword"],
		[0.0, "view", null],
		[0.0, "knockout_setup", null],
		[7.0, "shot", "m3_06_knocked_out"],
		[0.0, "report", "after the enemy shot the hero"],
		[0.0, "revive_setup", null],
		[1.0, "shot", "m3_07_reviving"],
		[3.0, "report", "after the revive"],
		[6.0, "shot", "m3_08_ai_fight"],
		[0.0, "report", "after the AI fight"],
		[0.0, "rts_attack", null],
		[8.0, "shot", "m3_09_rts_attack"],
		[0.0, "report", "after the RTS attack order"],
		[0.0, "measure", 3.0],
		[0.0, "quit", null],
	],
}

const KNOCKOUT_SPOT := Vector3(20.0, 0.0, -40.0)

var main: Node = null
var out_dir := ""
var scenario := ""


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if scenario != "m6" and main.enemy_ai:
		main.enemy_ai.set_physics_process(false)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run()


func _run() -> void:
	var steps: Array = SCENARIOS.get(scenario if scenario != "" else "m1", SCENARIOS["m1"])
	for step: Array in steps:
		if step[0] > 0.0:
			await get_tree().create_timer(step[0]).timeout
		match step[1]:
			"shot":
				await _shot(step[2])
			"move":
				main.session.direct.scripted_move = step[2]
			"run":
				main.session.direct.scripted_run = step[2]
			"view":
				main.rig.toggle_view()
			"pitch":
				main.session.direct.aim_pitch = deg_to_rad(step[2])
			"aim":
				main.session.direct.scripted_aiming = step[2]
			"weapon":
				main.session.direct.select_weapon(step[2])
			"tab":
				main.session.toggle_rts()
			"select_all":
				main.rts.select_in_rect(get_viewport().get_visible_rect())
				print("AUTOTEST selected %d units: %s" % [main.rts.selected.size(), str(main.rts.selected.map(func(u: Unit) -> String: return u.name))])
			"order":
				var point: Vector3 = main.hero.global_position + step[2]
				var screen: Vector2 = main.rig.camera.unproject_position(point)
				main.rts.order_at_screen(screen)
				print("AUTOTEST order at %s (screen %s)" % [str(point.snapped(Vector3.ONE * 0.1)), str(screen.round())])
			"rts_view":
				main.rig.rts_yaw += step[2][0]
				main.rig.rts_height = step[2][1]
			"report":
				_report(step[2])
			"music_check":
				_music_check()
			"combat_stats":
				_combat_stats()
			"pose_check":
				_pose_check(step[2])
			"fp_probe":
				_fp_probe(step[2])
			"side_shot":
				await _side_shot(step[2])
			"root_probe":
				_root_probe()
			"squad_order":
				main.session.squad.issue(step[2])
				print("AUTOTEST squad order: %s" % SquadOrders.LABELS[step[2]])
			"squad_report":
				_squad_report(step[2])
			"record":
				_record(step[2])
			"mark":
				print("AUTOTEST mark %.2f %s" % [_record_clock(), step[2]])
			"select_all_voice":
				main.rts.select_in_rect(get_viewport().get_visible_rect(), false, true)
				print("AUTOTEST voice playing after select: %s" % Sfx.voice_playing())
			"rts_attack_voice":
				var target := _enemy(0)
				if target:
					main.rts.order_attack(target)
				print("AUTOTEST voice playing after attack order: %s" % Sfx.voice_playing())
			"played":
				var names := Sfx.played.keys()
				names.sort()
				print("AUTOTEST sounds played: %s" % ", ".join(names.map(func(key: String) -> String: return "%s x%d" % [key, Sfx.played[key]])))
			"turn_setup":
				var target := _dummy(0)
				_place(target, main.hero.global_position + Vector3(-9.0, 0, 3.0))
				main.hero.rotation.y = 0.0
				main.hero.reset_physics_interpolation()
				_aim_at(target)
				print("AUTOTEST turn setup: body yaw %.0f, aim yaw %.0f, target %s" % [rad_to_deg(main.hero.rotation.y), rad_to_deg(main.session.direct.aim_yaw), target.name])
			"turn_probe":
				var direct: DirectController = main.session.direct
				print("AUTOTEST turn %s: body yaw %.0f aim yaw %.0f hold %.2f ready %.2f busy %.2f dummy hp %.0f" % [step[2], rad_to_deg(main.hero.rotation.y),
					rad_to_deg(direct.aim_yaw), direct.fire_hold, main.hero.visual.aim_amount(), main.hero.combat.busy, _dummy(0).hp if _dummy(0) else -1.0])
			"economy_report":
				_economy_report(step[2])
			"ai_report":
				_ai_report(step[2])
			"enemy_town_shot":
				await _top_shot_at(step[2], main.enemy_town_center.global_position if is_instance_valid(main.enemy_town_center) else Vector3.ZERO, 40.0)
			"army_shot":
				await _top_shot_at(step[2], _army_center(), 34.0)
			"counterattack":
				var target: Building = main.enemy_town_center
				var soldiers := _units_named("Musketeer", GameConfig.LOCAL_PLAYER).filter(func(unit: Unit) -> bool: return unit.is_alive())
				if not main.session.in_rts():
					main.session.toggle_rts()
				main.rts.select(soldiers)
				main.rts.order_attack_building(target)
				print("AUTOTEST counterattack: %d musketeers ordered to attack the enemy %s (%.0f HP)" % [soldiers.size(), target.display_name, target.hp])
			"force_victory":
				for node in get_tree().get_nodes_in_group("buildings"):
					var building := node as Building
					if building.player == GameConfig.ENEMY_PLAYER:
						building.take_damage(building.hp + 1.0, "Siege", main.hero)
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit.player == GameConfig.ENEMY_PLAYER and unit.can_gather() and unit.is_alive():
						unit.take_damage(unit.hp + 1.0, "Ranged", main.hero)
				print("AUTOTEST destroyed every enemy building and settler")
			"town_shot":
				await _top_shot_at(step[2][0], main.town_center.global_position + Vector3(-10, 0, 4), step[2][1])
			"town_close":
				await _close_shot(step[2])
			"gather_setup":
				_gather_setup()
			"rts_town":
				main.rig.focus_on(main.town_center.global_position + Vector3(8, 0, 0))
			"select_settlers":
				main.rts.select(_settlers().slice(0, step[2]))
				print("AUTOTEST selected %d settlers, builders %d" % [main.rts.selected.size(), main.rts.builders().size()])
			"place_ghost":
				main.session.placer.begin(step[2][0])
				main.session.placer.update(main.town_center.global_position + step[2][1], main.rts.placement_yaw())
				print("AUTOTEST ghost %s valid=%s %s" % [step[2][0], main.session.placer.valid, main.session.placer.reason])
			"place_confirm":
				var placed: Building = main.session.placer.confirm(main.rts.builders())
				print("AUTOTEST placed: %s" % (placed.name if placed else "nothing"))
			"building_report":
				for node in get_tree().get_nodes_in_group("buildings"):
					var building := node as Building
					print("AUTOTEST building %s %s: %s %d%% hp %.0f/%.0f queue %s" % [step[2], building.name, "complete" if building.is_complete() else "building",
						floori(building.percent()), building.hp, building.max_hp, str(building.queue)])
			"speed":
				Engine.time_scale = step[2]
			"select_town_center":
				main.rts.select_building(main.town_center)
			"train":
				for index in step[2]:
					var problem: String = main.town_center.train("Settler")
					print("AUTOTEST train settler: %s" % ("queued" if problem == "" else problem))
			"face_town":
				var hero: Unit = main.hero
				_place(hero, main.town_center.global_position + Vector3(14, 0, -14))
				var target: Vector3 = main.town_center.global_position + Vector3(14, 0, -24)
				var offset := target - hero.global_position
				main.session.direct.aim_yaw = atan2(-offset.x, -offset.z)
				main.session.direct.aim_pitch = deg_to_rad(-22.0)
			"build_key":
				main.session.cycle_building()
				await get_tree().process_frame
				await get_tree().process_frame
				print("AUTOTEST 3rd person ghost %s at %s valid=%s %s" % [main.session.placer.building_name, str(main.session.placer.point), main.session.placer.valid, main.session.placer.reason])
			"charge_setup":
				var friends := _units_named("Musketeer", GameConfig.LOCAL_PLAYER)
				for index in 4:
					_place(friends[index], main.hero.global_position + Vector3((index - 1.5) * 1.5, 0, -3))
				_place(_enemy(0), main.hero.global_position + Vector3(0, 0, -11))
				main.rts.select(friends.slice(0, 4))
				_aim_at(_enemy(0))
			"charge_watch":
				await _charge_watch(step[2])
			"top_shot":
				await _top_shot(step[2])
			"menu":
				if step[2] == "open":
					main.session.squad.open_menu()
				else:
					main.session.squad.close_menu(false)
			"menu_cursor":
				main.session.squad.menu_cursor = step[2]
				print("AUTOTEST radial menu choice: %d" % main.session.squad.menu_choice())
			"place_enemies":
				for index in 3:
					var enemy := _enemy(index)
					if enemy:
						_place(enemy, main.hero.global_position + step[2] + Vector3((index - 1) * 3.0, 0, 0))
			"aim_at_enemy":
				_aim_at(_enemy(step[2]))
			"select_some":
				var picked: Array = _units_named("Musketeer", GameConfig.LOCAL_PLAYER).filter(func(unit: Unit) -> bool: return unit.is_alive())
				main.rts.select(picked.slice(0, step[2]))
				print("AUTOTEST selected %d units for the squad" % main.rts.selected.size())
			"aim_at":
				_aim_at(_dummy(step[2]))
			"fire":
				main.session.direct.scripted_attack = true
				await get_tree().physics_frame
				await get_tree().physics_frame
				main.session.direct.scripted_attack = false
			"set_hp":
				var dummy := _dummy(step[2][0])
				if dummy:
					dummy.hp = step[2][1]
			"melee_setup":
				var dummy := _dummy(step[2])
				if dummy:
					_place(main.hero, dummy.global_position + Vector3(0, 0, 1.2))
					main.session.direct.aim_yaw = 0.0
					main.session.direct.aim_pitch = 0.0
					main.hero.rotation.y = 0.0
				main.session.direct.select_weapon(false)
			"knockout_setup":
				_place(main.hero, KNOCKOUT_SPOT)
				main.hero.hp = 25.0
				var enemy := _enemy(0)
				if enemy:
					_place(enemy, KNOCKOUT_SPOT + Vector3(0, 0, -9.0))
			"revive_setup":
				var friend := _friend(0)
				if friend:
					_place(friend, main.hero.global_position + Vector3(1.2, 0, 0))
			"rts_attack":
				if not main.session.in_rts():
					main.session.toggle_rts()
				main.rig.focus_on(main.hero.global_position)
				var enemy := _enemy(1)
				if enemy:
					_place(enemy, main.hero.global_position + Vector3(-12, 0, -8))
					await get_tree().create_timer(GameConfig.CAMERA_BLEND_TIME + 0.2).timeout
					main.rts.select_in_rect(get_viewport().get_visible_rect())
					main.rts.order_attack(enemy)
					print("AUTOTEST rts attack: %d selected, target %s" % [main.rts.selected.size(), enemy.name])
			"measure":
				await _measure(step[2])
			"quit":
				print("AUTOTEST done")
				get_tree().quit()


func _music_check() -> void:
	var music: Dictionary = AssetCache.manifest.get("music", {})
	for category: String in music:
		var tracks: Array = music[category]
		var lengths: Array = []
		for relative: String in tracks:
			var stream := Music.load_track(relative)
			lengths.append("%s %.0fs" % [Music.title_of(relative), stream.get_length() if stream else -1.0])
		print("AUTOTEST music %s: %d tracks: %s" % [category, tracks.size(), ", ".join(lengths)])


func _report(label: String) -> void:
	print("AUTOTEST report: %s (mode %s)" % [label, CameraRig.Mode.keys()[main.rig.mode]])
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		var ai := unit.controller as AIController
		var order := ai.current() if ai else null
		print("  %-12s %s p%d %-11s hp=%5.1f/%-5.0f pos=%s speed=%.2f controller=%s queue=%d order=%s selected=%s" % [unit.name, "HERO" if unit.is_hero else "    ",
			unit.player, Unit.Life.keys()[unit.life], unit.hp, unit.max_hp,
			str(unit.global_position.snapped(Vector3.ONE * 0.1)), unit.horizontal_speed(),
			"Direct" if unit.controller is DirectController else ("AI" if ai else "none"), ai.queue.size() if ai else 0,
			Command.Kind.keys()[order.kind] if order else "-", unit.selected])


func _pose_check(label: String) -> void:
	var visual: UnitVisual = main.hero.visual
	var skeleton := visual.skeleton
	var bone := UnitVisual.find_bone(skeleton, "Bip01 L UpperArm")
	var pose := skeleton.get_bone_pose_rotation(bone)
	var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	print("AUTOTEST pose %s: life_state=%s loco=%.2f aim=%.2f upperarm_vs_rest=%.3f rad visible_attachments=%s" % [
		label, str(visual.tree.get("parameters/life/current_state")), visual.locomotion_blend(), visual.aim_amount(),
		pose.angle_to(rest), str(visual.visible_attachments())])


func _fp_probe(label: String) -> void:
	var hero: Unit = main.hero
	var visual := hero.visual
	var skeleton := visual.skeleton
	var to_local := hero.global_transform.affine_inverse()
	var lines: Array[String] = []
	lines.append("camera %s" % str((to_local * main.rig.camera.global_position).snapped(Vector3.ONE * 0.01)))
	for bone_name in ["Bip01 Head", "Bip01 Spine1", "Bip01 R UpperArm", "Bip01 L UpperArm", "Bip01 L Hand", "Bip01 R Hand", "Bip01 Prop1", "Bip01 Prop2"]:
		var bone := UnitVisual.find_bone(skeleton, bone_name)
		var world := skeleton.global_transform * visual._posed_origin(bone)
		lines.append("%s posed=%s" % [bone_name, str((to_local * world).snapped(Vector3.ONE * 0.01))])
	var head := UnitVisual.find_bone(skeleton, "Bip01 Head")
	var head_world := skeleton.global_transform * skeleton.get_bone_global_pose(head)
	var head_basis := (to_local.basis * head_world.basis).orthonormalized()
	lines.append("head axes x=%s y=%s z=%s" % [str(head_basis.x.snapped(Vector3.ONE * 0.01)), str(head_basis.y.snapped(Vector3.ONE * 0.01)), str(head_basis.z.snapped(Vector3.ONE * 0.01))])
	lines.append("head posed %s" % str((to_local * visual.head_global_position()).snapped(Vector3.ONE * 0.01)))
	for node in skeleton.get_children():
		if node is BoneAttachment3D and (node as Node3D).visible:
			for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				var box := mesh.get_aabb()
				var points: Array[String] = []
				for corner in 8:
					points.append(str((to_local * (mesh.global_transform * box.get_endpoint(corner))).snapped(Vector3.ONE * 0.01)))
				lines.append("%s %s corners %s" % [node.name, mesh.name, ", ".join(points)])
	lines.append("ready push %.2f aim %.2f" % [visual.ready_push(), visual.aim_amount()])
	print("AUTOTEST probe %s:
  %s" % [label, "
  ".join(lines)])


var _recorder: AudioEffectRecord = null
var _record_started := 0


func _record(action: String) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if action == "start":
		_recorder = AudioEffectRecord.new()
		AudioServer.add_bus_effect(bus, _recorder)
		_recorder.set_recording_active(true)
		_record_started = Time.get_ticks_msec()
		print("AUTOTEST recording started (driver %s, mix rate %d)" % [AudioServer.get_driver_name() if AudioServer.has_method("get_driver_name") else "?", AudioServer.get_mix_rate()])
	elif _recorder:
		_recorder.set_recording_active(false)
		var recording := _recorder.get_recording()
		var target := out_dir.path_join("audio.wav")
		if recording:
			recording.save_to_wav(target)
		print("AUTOTEST recording saved: %s (%s)" % [target, "ok" if recording else "empty"])


func _record_clock() -> float:
	return (Time.get_ticks_msec() - _record_started) / 1000.0


func _squad_report(label: String) -> void:
	var squad: SquadOrders = main.session.squad
	var hero: Unit = main.hero
	print("AUTOTEST squad %s: %s" % [label, squad.status_text()])
	for unit in squad.members():
		var ai := unit.controller as AIController
		var order := ai.current() if ai else null
		print("  %-12s %-8s hp=%5.1f pos=%s from hero %.1f m speed=%.1f" % [unit.name,
			Command.Kind.keys()[order.kind] if order else "-", unit.hp,
			str(unit.global_position.snapped(Vector3.ONE * 0.1)), unit.global_position.distance_to(hero.global_position), unit.horizontal_speed()])
	for index in 3:
		var enemy := _enemy(index)
		if enemy and index < _units_named("Enemy", GameConfig.ENEMY_PLAYER).size():
			print("  enemy %-6s %s hp=%5.1f pos=%s" % [enemy.name, Unit.Life.keys()[enemy.life], enemy.hp, str(enemy.global_position.snapped(Vector3.ONE * 0.1))])


func _charge_watch(seconds: float) -> void:
	var enemy := _enemy(0)
	var elapsed := 0.0
	while elapsed < seconds:
		var parts: Array[String] = []
		for unit: Unit in main.rts.selected:
			var offset := enemy.global_position - unit.global_position
			offset.y = 0.0
			var facing := (-unit.global_basis.z).dot(offset.normalized()) if offset.length() > 0.01 else 1.0
			var ai := unit.controller as AIController
			var order := ai.current() if ai else null
			parts.append("%s d=%.2f face=%.2f cd=%.2f pend=%.2f busy=%.2f %s v=%.1f" % [unit.name.substr(9), offset.length(), facing,
				unit.combat.melee_cooldown, unit.combat._pending, unit.combat.busy, Command.Kind.keys()[order.kind] if order else "-", unit.horizontal_speed()])
		print("AUTOTEST t=%.1f enemy hp=%.0f %s | %s" % [elapsed, enemy.hp, Unit.Life.keys()[enemy.life], " | ".join(parts)])
		await get_tree().create_timer(0.25).timeout
		elapsed += 0.25


var _ai_logged := 0


func _ai_report(label: String) -> void:
	var ai: EnemyAI = main.enemy_ai
	var player := ai.player
	var structures: Array[String] = []
	for building: Building in ai.buildings():
		structures.append("%s %d%%%s" % [building.unit_name, floori(building.percent()), " q%d" % building.queue.size() if not building.queue.is_empty() else ""])
	var tc: Building = main.town_center
	print("AUTOTEST ai %s: food %d wood %d gold %d, pop %d/%d, settlers %d, army %d, waves %d%s, buildings [%s]; your TC %s, outcome '%s'" % [label,
		Economy.amount(player, "Food"), Economy.amount(player, "Wood"), Economy.amount(player, "Gold"),
		Economy.population(player), Economy.population_cap(player), ai.settlers().size(), ai.army().size(), ai.waves,
		" (attacking)" if ai.attacking else "", ", ".join(structures),
		("%.0f/%.0f HP" % [tc.hp, tc.max_hp]) if is_instance_valid(tc) and tc.is_targetable() else "destroyed", main.outcome])
	var lines: Array[String] = ai.log_lines.slice(_ai_logged)
	_ai_logged = ai.log_lines.size()
	var counted: Dictionary = {}
	for line in lines:
		var key := line.get_slice(" at ", 0)
		counted[key] = int(counted.get(key, 0)) + 1
	if not counted.is_empty():
		print("  decisions: %s" % ", ".join(counted.keys().map(func(key: String) -> String: return "%s x%d" % [key, counted[key]])))


func _army_center() -> Vector3:
	if main.enemy_ai.attacking and is_instance_valid(main.town_center):
		return main.town_center.global_position
	var soldiers: Array = main.enemy_ai.army()
	if soldiers.is_empty():
		return main.town_center.global_position if is_instance_valid(main.town_center) else Vector3.ZERO
	var total := Vector3.ZERO
	for unit: Unit in soldiers:
		total += unit.global_position
	return total / soldiers.size()


func _settlers() -> Array:
	return _units_named("Settler", GameConfig.LOCAL_PLAYER).filter(func(unit: Unit) -> bool: return unit.is_alive())


func _nearest_site(kind: String, to: Vector3) -> ResourceSite:
	var best: ResourceSite = null
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and site.kind == kind and (best == null or site.global_position.distance_to(to) < best.global_position.distance_to(to)):
			best = site
	return best


func _gather_setup() -> void:
	var kinds := ["Food", "Food", "Wood", "Wood", "Gold"]
	var settlers := _settlers()
	for index in mini(settlers.size(), kinds.size()):
		var unit: Unit = settlers[index]
		var site := _nearest_site(kinds[index], unit.global_position)
		if site:
			(unit.controller as AIController).command(Command.gather(site))
	print("AUTOTEST gather orders: %d settlers" % mini(settlers.size(), kinds.size()))


func _economy_report(label: String) -> void:
	var player := GameConfig.LOCAL_PLAYER
	print("AUTOTEST economy %s: food %.1f wood %.1f gold %.1f, population %d/%d, navmesh bakes %d, polygons %d" % [label,
		Economy.amount(player, "Food"), Economy.amount(player, "Wood"), Economy.amount(player, "Gold"),
		Economy.population(player), Economy.population_cap(player), main.field.bakes, main.field.region.navigation_mesh.get_polygon_count()])
	for unit: Unit in _settlers():
		var ai := unit.controller as AIController
		var order := ai.current() if ai else null
		print("  %-10s %-8s pos=%s speed=%.1f working=%s" % [unit.name, Command.Kind.keys()[order.kind] if order else "-",
			str(unit.global_position.snapped(Vector3.ONE * 0.1)), unit.horizontal_speed(), unit.visual.is_working()])


func _top_shot_at(label: String, center: Vector3, height: float) -> void:
	var top := Camera3D.new()
	top.fov = 55.0
	get_tree().current_scene.add_child(top)
	top.look_at_from_position(center + Vector3(0, height, height * 0.45), center)
	top.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("AUTOTEST %s top view" % label)
	main.rig.camera.current = true
	top.queue_free()


func _close_shot(label: String) -> void:
	var settlers := _settlers()
	var focus: Vector3 = main.town_center.global_position
	if settlers.size() > 2:
		focus = (settlers[2] as Unit).global_position
	var away: Vector3 = focus - main.town_center.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 1).normalized()
	var close := Camera3D.new()
	close.fov = 50.0
	get_tree().current_scene.add_child(close)
	close.look_at_from_position(focus + away * 9.0 + Vector3(0, 4, 0), focus + Vector3(0, 1, 0))
	close.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("AUTOTEST %s close view" % label)
	main.rig.camera.current = true
	close.queue_free()


func _top_shot(label: String) -> void:
	var hero: Unit = main.hero
	var top := Camera3D.new()
	top.fov = 55.0
	get_tree().current_scene.add_child(top)
	var center := hero.global_position + Vector3(0, 0, -6)
	top.look_at_from_position(center + Vector3(0, 30, 14), center)
	top.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("AUTOTEST %s top view" % label)
	main.rig.camera.current = true
	top.queue_free()


func _root_probe() -> void:
	var visual: UnitVisual = main.hero.visual
	var skeleton := visual.skeleton
	var root := UnitVisual.find_bone(skeleton, "Bip01")
	var to_unit := (visual.global_basis.inverse() * skeleton.global_basis).orthonormalized()
	for anim_name in ["Idle", "CombatIdle", "HandAttack", "RangedAttack", "Reload"]:
		var keys: Array = visual._variants.get(anim_name, [])
		var key: String = keys[0] if not keys.is_empty() else str(visual.locomotion_names.find_key(anim_name))
		if key == "" or not visual._library.has_animation(key):
			print("AUTOTEST root %s: no clip" % anim_name)
			continue
		var animation := visual._library.get_animation(key)
		var parts: Array[String] = []
		for step in 8:
			var time := animation.length * step / 7.0
			var rotation := Basis(visual._pose_rotation(animation, root, time))
			var forward := (to_unit * rotation * skeleton.get_bone_global_rest(root).basis.inverse() * Vector3.BACK)
			parts.append("t%.2f yaw %4.0f" % [time, rad_to_deg(atan2(-forward.x, -forward.z))])
		print("AUTOTEST root %s (%s, %.2f s): %s" % [anim_name, key, animation.length, ", ".join(parts)])


func _side_shot(label: String) -> void:
	var hero: Unit = main.hero
	var side := Camera3D.new()
	side.fov = 40.0
	get_tree().current_scene.add_child(side)
	var chest := hero.global_position + Vector3.UP * 1.3
	side.look_at_from_position(chest + hero.global_basis.x * 2.6 + hero.global_basis.z * 0.4, chest)
	side.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("AUTOTEST %s side view" % label)
	main.rig.camera.current = true
	side.queue_free()


func _combat_stats() -> void:
	for unit: Unit in [main.hero, _dummy(0)]:
		if unit == null:
			continue
		for attack: Attack in [unit.combat.ranged, unit.combat.melee]:
			if attack:
				print("AUTOTEST attack %s %s: damage %.1f %s reach %.2f m rate %.1f s anim %s (%.2f s, hit at %.2f) reload %s" % [
					unit.unit_name, attack.name, attack.damage, attack.damage_type, attack.reach, attack.rate,
					attack.anim, unit.visual.action_length(attack.anim), attack.hit_time, attack.reload_anim])
		print("AUTOTEST unit %s hp %.0f armor %s los %.1f m" % [unit.unit_name, unit.max_hp, str(unit.armor), unit.line_of_sight])


func _aim_at(target: Unit) -> void:
	if target == null:
		return
	var origin: Vector3 = main.hero.visual.head_global_position()
	var offset := target.chest_position() - origin
	main.session.direct.aim_yaw = atan2(-offset.x, -offset.z)
	main.session.direct.aim_pitch = atan2(offset.y, Vector2(offset.x, offset.z).length())


func _place(unit: Unit, at: Vector3) -> void:
	unit.global_position = at
	unit.velocity = Vector3.ZERO
	unit.reset_physics_interpolation()


func _units_named(prefix: String, player: int) -> Array[Unit]:
	var found: Array[Unit] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and String(unit.name).begins_with(prefix) and unit.life != Unit.Life.DEAD:
			found.append(unit)
	found.sort_custom(func(a: Unit, b: Unit) -> bool: return a.global_position.x < b.global_position.x)
	return found


func _dummy(index: int) -> Unit:
	var dummies := _units_named("Dummy", GameConfig.ENEMY_PLAYER)
	return dummies[mini(index, dummies.size() - 1)] if not dummies.is_empty() else null


func _enemy(index: int) -> Unit:
	var enemies := _units_named("Enemy", GameConfig.ENEMY_PLAYER)
	return enemies[mini(index, enemies.size() - 1)] if not enemies.is_empty() else null


func _friend(index: int) -> Unit:
	var friends := _units_named("Musketeer", GameConfig.LOCAL_PLAYER)
	return friends[mini(index, friends.size() - 1)] if not friends.is_empty() else null


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join(label + ".png"))
	var hero: Unit = main.hero
	var visual: UnitVisual = hero.visual
	print("AUTOTEST %s mode=%s blending=%s speed=%.2f blend=%.2f hero=%s camera=%s fps=%d" % [
		label, CameraRig.Mode.keys()[main.rig.mode], main.rig.is_blending(), hero.horizontal_speed(),
		visual.locomotion_blend(),
		str(hero.global_position.snapped(Vector3.ONE * 0.01)), str(main.rig.camera.global_position.snapped(Vector3.ONE * 0.01)),
		Engine.get_frames_per_second()])


func _measure(seconds: float) -> void:
	var frames := 0
	var elapsed := 0.0
	var worst := 0.0
	while elapsed < seconds:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		elapsed += delta
		worst = maxf(worst, delta)
		frames += 1
	print("AUTOTEST perf gpu=\"%s\" resolution=%s units=%d" % [RenderingServer.get_video_adapter_name(),
		str(get_viewport().get_visible_rect().size), get_tree().get_nodes_in_group("units").size()])
	print("AUTOTEST perf frames=%d seconds=%.2f avg_fps=%.1f worst_frame_ms=%.2f draw_calls=%d objects=%d primitives=%d static_mem_mb=%.1f video_mem_mb=%.1f" % [
		frames, elapsed, frames / elapsed, worst * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
