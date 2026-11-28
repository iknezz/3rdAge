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
	"m7": [
		[1.0, "terrain_report", "start"],
		[0.0, "camera_shot", ["m7_01_overview", Vector3(0, 190, 150), Vector3(0, 0, -15), 60.0]],
		[0.0, "camera_shot", ["m7_02_ford", Vector3(-22, 26, -18), Vector3(-22, -1, -40), 55.0]],
		[0.0, "camera_shot", ["m7_03_plateau", Vector3(30, 22, 85), Vector3(80, 4, 45), 55.0]],
		[0.0, "camera_shot", ["m7_04_player_town", Vector3(-10, 28, 40), Vector3(-40, 0, 12), 55.0]],
		[0.0, "hero_to", Vector3(-22, 0, -30)],
		[0.5, "move", Vector2(0, 1)],
		[0.0, "hero_face", 180.0],
		[3.0, "terrain_report", "crossing the ford"],
		[0.0, "shot", "m7_05_third_ford"],
		[2.0, "move", Vector2.ZERO],
		[0.5, "terrain_report", "after the ford"],
		[0.0, "measure", 3.0],
		[0.0, "quit", null],
	],
	"map": [
		[2.0, "map_report", null],
		[0.0, "map_shots", null],
		[0.0, "shot", "map_05_hero_third"],
		[0.0, "tab", null],
		[1.5, "shot", "map_06_rts_home"],
		[0.0, "measure", 3.0],
		[0.0, "quit", null],
	],
	"ages": [
		[1.0, "age_report", "start"],
		[0.0, "build_menu", null],
		[0.6, "shot", "ages_01_build_menu_age1"],
		[0.0, "build_menu", null],
		[0.0, "give", {"Food": 3000, "Gold": 2000, "Wood": 2000}],
		[0.0, "age_up", null],
		[0.0, "speed", 10.0],
		[0.5, "age_report", "advancing"],
		[91.0, "speed", 1.0],
		[0.5, "age_report", "after"],
		[0.0, "build_menu", null],
		[0.6, "shot", "ages_02_build_menu_age2"],
		[0.0, "build_menu", null],
		[0.0, "tab", null],
		[0.0, "rts_town", null],
		[0.0, "select_town_center", null],
		[1.0, "shot", "ages_03_rts_town_center"],
		[0.0, "tab", null],
		[0.8, "view", null],
		[1.0, "shot", "ages_04_first_person_rest"],
		[0.0, "aim", true],
		[0.8, "shot", "ages_05_first_person_aim"],
		[0.0, "aim", false],
		[0.0, "quit", null],
	],
	"sky": [
		[0.5, "sky_hour", 12.0],
		[0.0, "sky_weather", 0],
		[1.5, "shot", "sky_01_noon"],
		[0.0, "sky_hour", 18.7],
		[1.0, "shot", "sky_02_dusk"],
		[0.0, "sky_hour", 23.0],
		[1.0, "shot", "sky_03_night"],
		[0.0, "sky_hour", 12.0],
		[0.0, "sky_weather", 2],
		[8.0, "shot", "sky_04_rain"],
		[0.0, "sky_weather", 3],
		[8.0, "shot", "sky_05_fog"],
		[0.0, "sky_weather", 0],
		[6.0, "tab", null],
		[2.0, "shot", "sky_06_rts_fog_of_war"],
		[0.0, "quit", null],
	],
	"stars": [
		[0.5, "sky_hour", 23.5],
		[0.0, "sky_weather", 0],
		[0.0, "look_up", 0.75],
		[1.5, "shot", "stars_01_night_sky"],
		[0.0, "quit", null],
	],
	"fog": [
		[1.0, "chat", "medium rare please"],
		[0.3, "chat", "speed always wins"],
		[0.5, "shot", "fog_01_third_person"],
		[0.0, "economy_line", null],
		[0.0, "tab", null],
		[1.5, "shot", "fog_02_rts"],
		[0.0, "chat", "x marks the spot"],
		[1.0, "shot", "fog_03_revealed"],
		[0.0, "quit", null],
	],
	"units": [
		[1.0, "spawn_row", null],
		[2.5, "camera_shot", ["units_01_lineup_front", Vector3(0, 6, -9), Vector3(0, 1, -22), 70.0]],
		[0.0, "camera_shot", ["units_02_lineup_side", Vector3(-18, 4, -16), Vector3(4, 1, -22), 70.0]],
		[0.0, "duel", ["Pikeman", 4, "Cuirassier", 2]],
		[12.0, "duel_report", null],
		[0.0, "camera_shot", ["units_03_duel", Vector3(30, 7, -2), Vector3(30, 0, -14), 60.0]],
		[0.0, "quit", null],
	],
	"fog_compare": [
		[1.5, "tab", null],
		[0.0, "rts_view", [0.0, 60.0]],
		[3.0, "shot", "fogc_01_fog_on"],
		[0.0, "chat", "x marks the spot"],
		[1.5, "shot", "fogc_02_revealed"],
		[0.0, "quit", null],
	],
	"naval": [
		[1.0, "naval_setup", null],
		[2.0, "naval_shot", "naval_01_fleet"],
		[0.0, "naval_attack", null],
		[14.0, "naval_report", "battle"],
		[0.0, "naval_shot", "naval_02_battle"],
		[0.0, "naval_board", null],
		[0.5, "naval_sail", Vector2(0, -1)],
		[6.0, "shot", "naval_03_aboard"],
		[0.0, "naval_sail", Vector2.ZERO],
		[0.5, "naval_report", "after sailing"],
		[0.0, "naval_ashore", null],
		[1.0, "naval_report", "ashore"],
		[0.0, "naval_dock", null],
		[0.0, "speed", 8.0],
		[25.0, "naval_fish", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[1.5, "naval_trace", null],
		[30.0, "speed", 1.0],
		[0.5, "naval_dock_report", null],
		[0.0, "naval_shot", "naval_04_dock"],
		[0.0, "quit", null],
	],
	"naval_collide": [
		[1.0, "naval_setup", "sea"],
		[0.5, "naval_hulls", null],
		[0.0, "naval_ram", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[0.0, "naval_shot", "naval_05_collide"],
		[0.0, "quit", null],
	],
	"naval_make_way": [
		[1.0, "naval_setup", null],
		[0.5, "naval_ram", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[2.0, "naval_overlap", null],
		[0.0, "quit", null],
	],
	"ai_navy": [
		[1.0, "ai_navy_setup", null],
		[0.0, "speed", 10.0],
		[90.0, "ai_navy_report", "at 90 s"],
		[90.0, "ai_navy_report", "at 180 s"],
		[90.0, "ai_navy_report", "at 270 s"],
		[0.0, "ai_navy_bait", null],
		[10.0, "ai_navy_report", "10 s after the bait"],
		[10.0, "ai_navy_report", "20 s after the bait"],
		[20.0, "ai_navy_report", "40 s after the bait"],
		[0.0, "ai_navy_offense", null],
		[25.0, "ai_navy_targets", "hunting"],
		[30.0, "ai_navy_targets", "hunting later"],
		[0.0, "ai_navy_coast", null],
		[30.0, "ai_navy_targets", "coast"],
		[30.0, "ai_navy_targets", "coast later"],
		[0.0, "speed", 1.0],
		[0.0, "ai_navy_shot", "ai_navy_01_fleet"],
		[0.0, "quit", null],
	],
	"anims": [
		[1.0, "anim_buildings", null],
		[0.5, "anim_sample", null],
		[1.0, "anim_compare", "buildings"],
		[0.0, "anim_shot", "anims_01_buildings"],
		[0.0, "naval_setup", null],
		[0.0, "anim_ships", null],
		[3.0, "anim_sample", null],
		[1.0, "anim_compare", "ships"],
		[0.0, "naval_shot", "anims_02_ships"],
		[0.0, "quit", null],
	],
	"artillery": [
		[1.0, "art_setup", null],
		[1.0, "art_shot", "artillery_01_lineup"],
		[0.0, "art_attack", null],
		[2.6, "art_close", "fx_01"],
		[0.35, "art_close", "fx_02"],
		[0.35, "art_close", "fx_03"],
		[0.35, "art_close", "fx_04"],
		[0.35, "art_close", "fx_05"],
		[0.0, "art_report", "after 4 s"],
		[13.0, "art_report", "after 17 s of fire"],
		[0.6, "art_close", "fx_06_collapse"],
		[3.0, "art_report", "after 21 s of fire"],
		[0.0, "art_move", null],
		[1.5, "anim_sample", null],
		[0.5, "anim_compare", "artillery moving"],
		[0.0, "art_shot", "artillery_03_moving"],
		[0.0, "quit", null],
	],
	"collapse": [
		[1.0, "collapse_setup", null],
		[0.5, "collapse_damage", 0.8],
		[1.5, "collapse_shot", "collapse_01_hp80"],
		[0.0, "collapse_damage", 0.5],
		[1.5, "collapse_shot", "collapse_02_hp50"],
		[0.0, "collapse_damage", 0.15],
		[2.0, "collapse_shot", "collapse_03_hp15"],
		[0.0, "collapse_damage", 0.0],
		[0.4, "collapse_shot", "collapse_04_falling"],
		[0.8, "collapse_shot", "collapse_05_falling"],
		[1.2, "collapse_shot", "collapse_06_rubble"],
		[0.0, "collapse_ship", null],
		[0.6, "collapse_ship_shot", "collapse_07_ship"],
		[1.5, "collapse_ship_shot", "collapse_08_ship"],
		[0.0, "quit", null],
	],
	"unit_fire": [
		[0.5, "sky_hour", 12.0],
		[0.0, "sky_weather", 0],
		[1.0, "collapse_setup", null],
		[0.0, "fire_torcher", null],
		[3.0, "fire_torch_debug", null],
		[3.0, "fire_torch_shot", "unit_fire_01_torch"],
		[0.0, "fire_ship", 0.5],
		[1.5, "collapse_ship_shot", "unit_fire_02_ship50"],
		[0.0, "fire_ship", 0.15],
		[2.0, "collapse_ship_shot", "unit_fire_03_ship15"],
		[0.0, "quit", null],
	],
	"alpha_check": [
		[0.5, "sky_hour", 12.0],
		[0.0, "sky_weather", 0],
		[1.0, "alpha_setup", null],
		[1.5, "alpha_shot", "alpha_01_foundations"],
		[0.0, "alpha_ships", null],
		[1.5, "collapse_ship_shot", "alpha_02_ships"],
		[0.0, "quit", null],
	],
	"impact_sounds": [
		[1.0, "impact_sound_check", null],
		[0.0, "quit", null],
	],
	"organ_fx": [
		[0.5, "sky_hour", 12.0],
		[0.0, "sky_weather", 0],
		[1.0, "collapse_setup", null],
		[0.0, "organ_spawn", null],
		[3.4, "organ_shot", "organ_01"],
		[0.25, "organ_shot", "organ_02"],
		[0.25, "organ_shot", "organ_03"],
		[0.25, "organ_shot", "organ_04"],
		[0.0, "quit", null],
	],
	"music_watch": [
		[0.5, "music_setup", null],
		[0.0, "speed", 4.0],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[5.0, "music_poll", null],
		[0.0, "speed", 1.0],
		[0.0, "quit", null],
	],
	"music_check": [
		[0.5, "music_setup", null],
		[1.2, "music_report", "calm"],
		[0.0, "music_hurt_town", 30.0],
		[1.5, "music_report", "one stray hit"],
		[0.0, "music_hurt_town", 60.0],
		[0.6, "music_hurt_town", 60.0],
		[0.6, "music_hurt_town", 60.0],
		[3.0, "music_report", "town center attacked"],
		[0.0, "quit", null],
	],
	"fog_teams": [
		[1.0, "fog_teams_setup", null],
		[1.5, "fog_teams_report", "hero view"],
		[0.0, "tab", null],
		[1.0, "fog_teams_report", "rts view"],
		[0.0, "tab", null],
		[1.0, "fog_teams_report", "back to hero"],
		[0.0, "quit", null],
	],
	"menu_button": [
		[1.0, "tab", null],
		[1.0, "shot", "menu_button_01_rts"],
		[0.0, "click_menu_button", null],
		[0.6, "shot", "menu_button_02_open"],
		[0.0, "menu_report", null],
		[0.0, "quit", null],
	],
	"basket": [
		[1.0, "gather_setup", null],
		[9.0, "close_settler", ["basket_01_berries", 0]],
		[0.0, "close_settler", ["basket_02_wood", 1]],
		[0.0, "close_settler", ["basket_03_gold", 2]],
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
	"fields": [
		[1.0, "tab", null],
		[0.5, "fields_setup", null],
		[0.0, "speed", 3.0],
		[30.0, "speed", 1.0],
		[0.0, "fields_report", "30 s"],
		[0.0, "fields_shot", ["fields_01_mill", "Mill"]],
		[0.0, "fields_shot", ["fields_02_plantation", "Plantation"]],
		[0.0, "fields_close", "fields_03_mill_close"],
		[0.0, "fields_ghost", "fields_04_mill_ghost"],
		[0.0, "quit", null],
	],
	"gather_ui": [
		[1.0, "tab", null],
		[0.5, "gather_ui_setup", null],
		[0.0, "speed", 3.0],
		[12.0, "gather_ui_report", "12 s"],
		[9.0, "gather_ui_report", "21 s"],
		[0.0, "speed", 1.0],
		[0.0, "gather_ui_blocked_shot", "gather_ui_01_blocked_tree"],
		[0.0, "double_click_test", null],
		[0.3, "shot", "gather_ui_02_double_click"],
		[0.0, "tc_ui_setup", null],
		[1.5, "tc_ui_report", "1.5 s"],
		[0.0, "shot", "gather_ui_03_town_center"],
		[0.0, "speed", 4.0],
		[16.0, "speed", 1.0],
		[0.0, "tc_ui_report", "17.5 s"],
		[0.0, "shot", "gather_ui_04_town_center_later"],
		[0.0, "quit", null],
	],
}

const KNOCKOUT_SPOT := Vector3(20.0, 0.0, -40.0)

var main: Node = null
var out_dir := ""
var scenario := ""


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if not scenario in ["m6", "ai_navy", "music_watch"]:
		for bot: EnemyAI in main.bots:
			bot.set_physics_process(false)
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
			"chat":
				main.chat(step[2])
				print("AUTOTEST chat '%s'" % step[2])
			"economy_line":
				print("AUTOTEST stock food %d wood %d gold %d, speed x%d, fog active %s" % [Economy.amount(GameConfig.LOCAL_PLAYER, "Food"), Economy.amount(GameConfig.LOCAL_PLAYER, "Wood"),
					Economy.amount(GameConfig.LOCAL_PLAYER, "Gold"), Economy.speed_factor(GameConfig.LOCAL_PLAYER), main.fog.active])
			"spawn_row":
				var names: Array[String] = []
				for civ: String in AssetCache.manifest.get("civs", {}):
					for entry: Dictionary in AssetCache.manifest["civs"][civ].get("units", []):
						var name := str(entry["name"])
						if not names.has(name) and not AssetCache.unit(name).is_empty() and name != "Explorer":
							names.append(name)
				for index in names.size():
					var at := Vector3((index - (names.size() - 1) * 0.5) * 2.6, 0, -22)
					var unit: Unit = main.spawn(names[index], at, {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
					unit.rotation.y = 0.0
					var ai := AIController.new()
					unit.set_controller(ai)
					ai.command(Command.hold(Vector3(0, 0, 1)))
				print("AUTOTEST units lined up: %s" % ", ".join(names))
			"duel":
				_duel_hits.clear()
				for index in int(step[2][1]):
					var a: Unit = main.spawn(step[2][0], Vector3(26 + index * 1.5, 0, -10), {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
					a.set_controller(AIController.new())
					a.combat.hit_landed.connect(func(target: Unit, amount: float) -> void: _duel_hits.append("%s->%s %.1f" % [step[2][0], target.unit_name if target else "building", amount]))
				for index in int(step[2][3]):
					var b: Unit = main.spawn(step[2][2], Vector3(27 + index * 2.0, 0, -18), {"Civ": "french"}, GameConfig.ENEMY_PLAYER)
					b.set_controller(AIController.new())
					b.combat.hit_landed.connect(func(target: Unit, amount: float) -> void: _duel_hits.append("%s->%s %.1f" % [step[2][2], target.unit_name if target else "building", amount]))
			"duel_report":
				print("AUTOTEST duel hits: %s" % ", ".join(_duel_hits.slice(0, 12)))
			"naval_setup":
				var hero: Unit = main.hero
				var grid := WaterGrid.current
				var water: Variant = grid.nearest_water(hero.global_position, 60) if grid else null
				if step[2] == "sea":
					var biggest := {}
					for label in grid._region:
						if label >= 0:
							biggest[label] = biggest.get(label, 0) + 1
					var sea: int = biggest.keys().reduce(func(best: int, label: int) -> int: return label if biggest[label] > biggest.get(best, 0) else best, -1)
					var best_distance := INF
					for row in grid.rows:
						for column in grid.columns:
							var cell := Vector2i(column, row)
							if grid._region[row * grid.columns + column] == sea:
								var center := grid.cell_center(cell)
								var clear := true
								for offset: Vector2i in [Vector2i(-12, -12), Vector2i(12, 12), Vector2i(-12, 12), Vector2i(12, -12), Vector2i(20, 0), Vector2i(-6, 0)]:
									var probe := cell + offset
									if probe.x < 0 or probe.y < 0 or probe.x >= grid.columns or probe.y >= grid.rows or grid._region[probe.y * grid.columns + probe.x] != sea:
										clear = false
								if clear and center.distance_to(hero.global_position) < best_distance:
									best_distance = center.distance_to(hero.global_position)
									water = center
				print("AUTOTEST naval water cells %d, nearest water %s" % [grid.open_cells if grid else 0, str(water)])
				if water == null:
					return
				_naval_home = water
				var names := ["Caravel", "Frigate", "Monitor"]
				for index in names.size():
					var at: Variant = grid.nearest_water((water as Vector3) + Vector3(index * 9.0, 0, 0), 10)
					var ship: Unit = main.spawn(names[index], at if at != null else water, {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
					ship.set_controller(AIController.new())
					_naval_ships.append(ship)
					ship.combat.hit_landed.connect(func(_target: Unit, amount: float) -> void:
						var enemy: Unit = _naval_enemy
						var angle := rad_to_deg((-ship.global_basis.z).angle_to(enemy.global_position - ship.global_position)) if is_instance_valid(enemy) else -1.0
						_naval_hits.append("%s %.0f at %.0f deg" % [ship.unit_name, amount, angle]))
				var far: Variant = grid.nearest_water((water as Vector3) + Vector3(0, 0, -26), 15)
				_naval_enemy = main.spawn("Caravel", far if far != null else (water as Vector3) + Vector3(0, 0, -26), {"Civ": "french"}, GameConfig.ENEMY_PLAYER)
				_naval_enemy.set_controller(AIController.new())
				print("AUTOTEST naval fleet at %s, enemy at %s" % [str((water as Vector3).snapped(Vector3.ONE)), str(_naval_enemy.global_position.snapped(Vector3.ONE))])
			"naval_shot":
				if _naval_home != Vector3.INF:
					await _camera_shot(step[2], _naval_home + Vector3(-24, 20, 30), _naval_home + Vector3(4, 0, -12), 60.0)
			"naval_attack":
				for ship: Unit in _naval_ships:
					if is_instance_valid(ship) and ship.controller is AIController:
						(ship.controller as AIController).command(Command.attack(_naval_enemy))
			"naval_report":
				var parts: Array[String] = []
				for item: Variant in _naval_ships + [_naval_enemy]:
					if is_instance_valid(item):
						var ship := item as Unit
						parts.append("%s(p%d) %d hp at %s" % [ship.unit_name, ship.player, ceili(ship.hp), str(ship.global_position.snapped(Vector3.ONE))])
				print("AUTOTEST naval %s: %s; hits: %s" % [step[2], ", ".join(parts), ", ".join(_naval_hits.slice(0, 10))])
				print("AUTOTEST naval hero at %s visible %s, aboard %s" % [str(main.hero.global_position.snapped(Vector3.ONE)), main.hero.visible, main.session.vessel.unit_name if main.session.vessel else "no"])
			"naval_board":
				var ship: Unit = _naval_ships[0] if not _naval_ships.is_empty() else null
				if ship and is_instance_valid(ship):
					var shore: Variant = null
					for radius: float in [6.0, 9.0, 12.0, 16.0, 20.0]:
						for step_index in 16:
							var point: Vector3 = ship.global_position + Vector3(cos(TAU * step_index / 16.0), 0, sin(TAU * step_index / 16.0)) * radius
							if shore == null and not WorldMap.is_water(point.x, point.z):
								shore = point
					if shore != null:
						_place(main.hero, Vector3(shore.x, WorldMap.height(shore.x, shore.z) + 0.2, shore.z))
					main.session.board(ship)
					var best_yaw := ship.rotation.y
					var best_run := -1.0
					for turn in 16:
						var yaw := TAU * turn / 16.0
						var heading := Basis(Vector3.UP, yaw) * Vector3.FORWARD
						var run := 0.0
						while run < 40.0 and WaterGrid.current.navigable(ship.global_position + heading * (run + 4.0)):
							run += 2.0
						if run > best_run:
							best_run = run
							best_yaw = yaw
					ship.rotation.y = best_yaw
					print("AUTOTEST naval aboard, open water ahead for %d m" % int(best_run))
			"naval_sail":
				if main.session.helm:
					main.session.helm.scripted_move = step[2]
			"naval_hulls":
				for ship: Unit in _naval_ships + [_naval_enemy]:
					print("AUTOTEST naval hull %s half length %.1f half width %.1f offset %.1f" % [ship.unit_name, ship.hull_half_length, ship.hull_half_width, ship.hull_offset])
			"naval_ram":
				_naval_enemy.queue_free()
				var runner: Unit = _naval_ships[0]
				var last: Unit = _naval_ships[_naval_ships.size() - 1]
				var goal := last.global_position + (last.global_position - runner.global_position).normalized() * 25.0
				runner.global_rotation.y = atan2(-(goal - runner.global_position).x, -(goal - runner.global_position).z)
				(runner.controller as AIController).command(Command.move_to(goal))
				print("AUTOTEST naval ram from %s to %s" % [str(runner.global_position.snapped(Vector3.ONE)), str(goal.snapped(Vector3.ONE))])
			"naval_overlap":
				var worst := 0.0
				for ship: Unit in _naval_ships:
					if is_instance_valid(ship):
						worst = maxf(worst, float(ship._hull_contact(ship.global_position, ship.rotation.y)["depth"]))
				var parts: Array[String] = []
				for ship: Unit in _naval_ships:
					parts.append("%s %s" % [ship.unit_name, str(ship.global_position.snapped(Vector3.ONE))])
				print("AUTOTEST naval overlap %.2f m; %s" % [worst, ", ".join(parts)])
				var runner: Unit = _naval_ships[0]
				var fwd := -runner.global_basis.z
				var probe := runner.global_position + fwd * runner._capsule.radius
				var intent := (runner.controller as AIController).intent(0.0)
				print("AUTOTEST naval runner yaw %.0f speed %.2f; bow water %s; move %s; path %d" % [rad_to_deg(runner.rotation.y), runner._ship_speed, WaterGrid.current.navigable(probe), str(intent.move.snapped(Vector3.ONE * 0.01)), (WaterGrid.current._path.get(runner.get_instance_id(), {}).get("points", []) as Array).size()])
			"look_up":
				main.session.direct.aim_pitch = step[2]
			"ai_navy_setup":
				var bot: int = GameConfig.ENEMY_PLAYER
				for kind: String in ["Wood", "Food", "Gold"]:
					Economy.add(bot, kind, 4000.0)
				Economy.set_age_state(bot, 1, -1.0, 1)
				print("AUTOTEST ai navy: water cells %d, regions %d" % [WaterGrid.current.open_cells, WaterGrid.current._region_sizes.size()])
			"ai_navy_report":
				var navy: NavalAI = main.enemy_ai.navy
				var docks: Array = main.enemy_ai.buildings("Dock")
				var dock_text := "none" if docks.is_empty() else "%s %s" % [str((docks[0] as Building).global_position.snapped(Vector3.ONE)), "complete" if (docks[0] as Building).is_complete() else "building %d%%" % floori((docks[0] as Building).percent())]
				var boat_text: Array[String] = []
				for boat: Unit in navy.boats():
					var order: Command = (boat.controller as AIController).current()
					boat_text.append("%s %s" % [str(boat.global_position.snapped(Vector3.ONE)), Command.Kind.keys()[order.kind] if order else "idle"])
				var fleet_text: Array[String] = []
				for ship: Unit in navy.fleet():
					var order: Command = (ship.controller as AIController).current()
					fleet_text.append("%s %d hp %s" % [ship.unit_name, ceili(ship.hp), Command.Kind.keys()[order.kind] if order else "idle"])
				print("AUTOTEST ai navy %s: dock %s; boats %s; fleet %s" % [step[2], dock_text, ", ".join(boat_text), ", ".join(fleet_text)])
				var home: Building = main.enemy_ai.home_building()
				var grid := WaterGrid.current
				var near: Variant = grid.nearest_water(home.global_position, 60) if home else null
				print("AUTOTEST ai navy why: settlers %d, civ has dock %s, age problem '%s', wants %s, retry %.0f, home %s, nearest water %s region %d size %d, site %s" % [main.enemy_ai.settlers().size(), Economy.buildings_for(GameConfig.ENEMY_PLAYER).has("Dock"), Economy.age_problem(GameConfig.ENEMY_PLAYER, "Dock"), navy.wants_dock(main.enemy_ai.settlers().size()), navy._retry, str(home.global_position.snapped(Vector3.ONE)) if home else "-", str(near), grid.region_of(near) if near != null else -1, grid.region_size(grid.region_of(near)) if near != null else 0, str(navy._find_dock_site(home)) if home else "-"])
				print("AUTOTEST ai navy recent: %s" % ", ".join(main.enemy_ai.log_lines.slice(-8)))
				print("AUTOTEST ai navy log: %s" % ", ".join(main.enemy_ai.log_lines.filter(func(line: String) -> bool: return "Dock" in line or "Boat" in line or "Caravel" in line or "Galleon" in line or "Frigate" in line).slice(0, 12)))
				if _bait_sunk_at >= 0.0:
					print("AUTOTEST ai navy bait sunk %.0f s after it arrived" % _bait_sunk_at)
				elif is_instance_valid(_naval_enemy):
					print("AUTOTEST ai navy bait %s %d hp" % [_naval_enemy.unit_name, ceili(_naval_enemy.hp)])
			"ai_navy_bait":
				var docks: Array = main.enemy_ai.buildings("Dock")
				if not docks.is_empty():
					var water: Variant = WaterGrid.current.nearest_water((docks[0] as Building).global_position, 12)
					var spot: Variant = WaterGrid.current.nearest_water((water as Vector3) + ((water as Vector3) - (docks[0] as Building).global_position).normalized() * 25.0, 10) if water != null else null
					if spot != null:
						_naval_enemy = main.spawn("Caravel", spot, {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
						_naval_enemy.set_controller(AIController.new())
						_naval_enemy.aggressive = false
						var arrived := Time.get_ticks_msec()
						_naval_enemy.died.connect(func(_unit: Unit) -> void: _bait_sunk_at = (Time.get_ticks_msec() - arrived) / 1000.0 * Engine.time_scale)
						(_naval_enemy.controller as AIController).command(Command.hold())
						_naval_home = spot
						print("AUTOTEST ai navy bait at %s" % str((spot as Vector3).snapped(Vector3.ONE)))
			"ai_navy_offense":
				var grid := WaterGrid.current
				var dock: Building = main.enemy_ai.buildings("Dock")[0]
				var region := grid.region_of(dock.global_position)
				var far: Variant = null
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.unit_name.begins_with("Fish") and grid.region_of(site.global_position) == region and site.global_position.distance_to(dock.global_position) > 90.0:
						if far == null or site.global_position.distance_to(dock.global_position) < (far as Vector3).distance_to(dock.global_position):
							far = site.global_position
				var extra: Variant = grid.nearest_water(dock.global_position, 12)
				var reinforcement: Unit = main.spawn("Caravel", extra, {"Civ": "french"}, GameConfig.ENEMY_PLAYER)
				reinforcement.set_controller(AIController.new())
				if far != null:
					_naval_enemy = main.spawn("FishingBoat", grid.nearest_water(far, 6), {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
					_naval_enemy.set_controller(AIController.new())
					(_naval_enemy.controller as AIController).command(Command.hold())
					_bait_sunk_at = -1.0
					var arrived := Time.get_ticks_msec()
					_naval_enemy.died.connect(func(_unit: Unit) -> void: _bait_sunk_at = (Time.get_ticks_msec() - arrived) / 1000.0 * Engine.time_scale)
					_naval_home = _naval_enemy.global_position
				print("AUTOTEST ai navy offense: fleet %d, our fishing boat at %s (%.0f m from their dock)" % [main.enemy_ai.navy.fleet().size(), str(_naval_home.snapped(Vector3.ONE)), _naval_home.distance_to(dock.global_position)])
			"ai_navy_coast":
				var grid := WaterGrid.current
				var dock: Building = main.enemy_ai.buildings("Dock")[0]
				var region := grid.region_of(dock.global_position)
				var spot: Variant = null
				var anchors: Array = get_tree().get_nodes_in_group("resources").filter(func(node: Node) -> bool:
					return node is ResourceSite and (node as ResourceSite).unit_name.begins_with("Fish") and grid.region_of((node as Node3D).global_position) == region and (node as Node3D).global_position.distance_to(dock.global_position) > 70.0)
				anchors.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(dock.global_position) < b.global_position.distance_to(dock.global_position))
				for anchor: Node3D in anchors.slice(0, 8):
					for radius: float in [8.0, 12.0, 16.0, 20.0, 25.0, 30.0, 36.0]:
						for step_index in 24:
							var point: Vector3 = anchor.global_position + Vector3(cos(TAU * step_index / 24.0), 0, sin(TAU * step_index / 24.0)) * radius
							point.y = WorldMap.height(point.x, point.z)
							if spot == null and Placement.problem(main, "Dock", point, 0.0, GameConfig.LOCAL_PLAYER, false) == "" and grid.connected(point, dock.global_position):
								spot = point
				if spot != null:
					_coast_target = main.place_building("Dock", spot, GameConfig.LOCAL_PLAYER, true, 0.0)
					_naval_home = spot
				main.enemy_ai.attacking = true
				print("AUTOTEST ai navy coast: our dock at %s, coastal target picked %s" % [str(spot), str(main.enemy_ai.navy._coastal_target(main.enemy_ai.navy.fleet(), region))])
			"ai_navy_targets":
				var parts: Array[String] = []
				for ship: Unit in main.enemy_ai.navy.fleet():
					var order: Command = (ship.controller as AIController).current()
					var target: Node3D = order.target if order and is_instance_valid(order.target) else null
					parts.append("%s at %s %s %s" % [ship.unit_name, str(ship.global_position.snapped(Vector3.ONE)), Command.Kind.keys()[order.kind] if order else "idle", target.name if target else ""])
				var boat_state := "sunk %.0f s after it arrived" % _bait_sunk_at if _bait_sunk_at >= 0.0 else ("%d hp" % ceili(_naval_enemy.hp) if is_instance_valid(_naval_enemy) else "-")
				var coast_state := "%d / %d hp" % [ceili(_coast_target.hp), ceili(_coast_target.max_hp)] if is_instance_valid(_coast_target) else ("destroyed" if _coast_target != null else "-")
				print("AUTOTEST ai navy %s: %s; our boat %s; our dock %s" % [step[2], ", ".join(parts), boat_state, coast_state])
			"ai_navy_shot":
				if _naval_home != Vector3.INF:
					await _camera_shot(step[2], _naval_home + Vector3(-30, 26, 36), _naval_home, 60.0)
			"anim_buildings":
				var player: int = GameConfig.LOCAL_PLAYER
				var centre: Vector3 = main.hero.global_position
				var random := RandomNumberGenerator.new()
				random.seed = 3
				_anim_targets.clear()
				for name: String in Economy.buildings_for(player):
					if Placement.is_water_building(name):
						continue
					var spot: Variant = Placement.find_spot(main, name, centre, 0.0, player, 14.0, 90.0, random)
					if spot == null:
						continue
					var building: Building = main.place_building(name, spot, player, true, 0.0)
					if building:
						_anim_targets.append(building)
				print("AUTOTEST anims placed %d buildings" % _anim_targets.size())
			"anim_sample":
				_anim_poses.clear()
				for target: Node3D in _anim_targets:
					if is_instance_valid(target):
						_anim_poses[target] = _pose_of(target)
			"anim_compare":
				var moving: Array[String] = []
				var still: Array[String] = []
				for target: Node3D in _anim_targets:
					if not is_instance_valid(target) or not _anim_poses.has(target):
						continue
					var label := str(target.get("unit_name"))
					if target is Unit:
						label += " blend %.2f work '%s'" % [(target as Unit).visual.locomotion_blend(), (target as Unit).visual._work_anim]
					if _pose_of(target) != _anim_poses[target]:
						moving.append(label)
					else:
						still.append(label)
				print("AUTOTEST anims %s moving: %s" % [step[2], ", ".join(moving)])
				print("AUTOTEST anims %s still: %s" % [step[2], ", ".join(still)])
			"anim_shot":
				var mill: Node3D = null
				for target: Node3D in _anim_targets:
					if is_instance_valid(target) and str(target.get("unit_name")) == "Mill":
						mill = target
				if mill:
					await _camera_shot(step[2], mill.global_position + Vector3(-14, 10, 16), mill.global_position + Vector3(0, 4, 0), 60.0)
			"anim_ships":
				_anim_targets.clear()
				var sailing: Unit = _naval_ships[0]
				var away: Variant = WaterGrid.current.nearest_water(sailing.global_position + (-sailing.global_basis.z) * 40.0, 10)
				(sailing.controller as AIController).command(Command.move_to(away if away != null else sailing.global_position))
				_anim_targets.append(sailing)
				_anim_targets.append(_naval_ships[1])
				var boat: Unit = main.spawn("FishingBoat", WaterGrid.current.nearest_water(_naval_home + Vector3(0, 0, 12), 10), {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
				boat.set_controller(AIController.new())
				var fish: ResourceSite = null
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.unit_name.begins_with("Fish") and WaterGrid.current.connected(boat.global_position, site.global_position) and (fish == null or site.global_position.distance_to(boat.global_position) < fish.global_position.distance_to(boat.global_position)):
						fish = site
				if fish:
					boat.global_position = WaterGrid.current.nearest_water(fish.global_position + Vector3(3, 0, 0), 6)
					(boat.controller as AIController).command(Command.gather(fish))
				_anim_targets.append(boat)
			"art_setup":
				var hero: Unit = main.hero
				var forward := -hero.global_basis.z
				forward.y = 0.0
				forward = forward.normalized()
				var side := forward.cross(Vector3.UP)
				_anim_targets.clear()
				_art_hits.clear()
				var names := ["Falconet", "Culverin", "Mortar", "OrganGun", "xpHorseArtillery"]
				for index in names.size():
					var at: Vector3 = hero.global_position + forward * 8.0 + side * (index - 2) * 6.0
					at.y = WorldMap.height(at.x, at.z)
					var gun: Unit = main.spawn(names[index], at, {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
					gun.set_controller(AIController.new())
					gun.global_rotation.y = hero.global_rotation.y
					_anim_targets.append(gun)
					var label: String = names[index]
					_art_hits[label] = [0, 0.0]
					gun.combat.hit_landed.connect(func(_target: Node3D, amount: float) -> void:
						_art_hits[label][0] += 1
						_art_hits[label][1] += amount)
					var attack: Attack = gun.combat.ranged
					print("AUTOTEST artillery %s: model %s, ranged %s, siege %s, melee %s, anims %s, locomotion %s" % [label, gun.visual != null and gun.visual.model != null,
						"%s anim '%s' reach %.0f dmg %.0f %s" % [attack.name, attack.anim, attack.reach, attack.damage, attack.damage_type] if attack else "none",
						gun.combat.siege.name if gun.combat.siege else "none", gun.combat.melee.name if gun.combat.melee else "none",
						str(gun.visual._variants.keys()) if gun.visual else "-", str(gun.visual.locomotion_names) if gun.visual else "-"])
				_art_centre = hero.global_position + forward * 8.0
			"art_shot":
				var hero: Unit = main.hero
				var forward := -hero.global_basis.z
				forward.y = 0.0
				await _camera_shot(step[2], _art_centre - forward.normalized() * 14.0 + Vector3(-6, 7, 0), _art_centre + forward.normalized() * 8.0, 60.0)
			"art_close":
				var target_at: Vector3 = _coast_target.global_position if is_instance_valid(_coast_target) else _art_centre
				var view_from: Vector3 = _art_centre.lerp(target_at, 0.45) + Vector3(-16, 9, 10)
				await _camera_shot(step[2], view_from, target_at + Vector3(0, 2, 0), 55.0)
			"art_attack":
				var hero: Unit = main.hero
				var forward := -hero.global_basis.z
				forward.y = 0.0
				forward = forward.normalized()
				var spot: Vector3 = _art_centre + forward * 24.0
				spot.y = WorldMap.height(spot.x, spot.z)
				for node in get_tree().get_nodes_in_group("units"):
					var other := node as Unit
					if other and GameConfig.is_enemy(GameConfig.LOCAL_PLAYER, other.player):
						other.queue_free()
				_coast_target = main.place_building("Barracks", spot, GameConfig.ENEMY_PLAYER, true, 0.0)
				for gun: Node3D in _anim_targets:
					((gun as Unit).controller as AIController).command(Command.attack(_coast_target))
				print("AUTOTEST artillery target Barracks %d hp at %.0f m" % [ceili(_coast_target.hp), spot.distance_to(_art_centre)])
			"art_report":
				var parts: Array[String] = []
				for label: String in _art_hits:
					parts.append("%s %d hits %.0f dmg" % [label, _art_hits[label][0], _art_hits[label][1]])
				var states: Array[String] = []
				for gun: Node3D in _anim_targets:
					states.append("%s %s" % [(gun as Unit).unit_name, "deployed" if (gun as Unit).deployed else "limbered"])
				print("AUTOTEST artillery states: %s" % ", ".join(states))
				print("AUTOTEST artillery %s: %s; Barracks %s" % [step[2], ", ".join(parts), "%d / %d hp" % [ceili(_coast_target.hp), ceili(_coast_target.max_hp)] if is_instance_valid(_coast_target) else "destroyed"])
			"art_move":
				var hero: Unit = main.hero
				var side := (-hero.global_basis.z).cross(Vector3.UP).normalized()
				for gun: Node3D in _anim_targets:
					((gun as Unit).controller as AIController).command(Command.move_to((gun as Node3D).global_position + side * 15.0))
			"fire_torcher":
				var spot: Vector3 = _art_centre + Vector3(6, 0, 6)
				spot.y = WorldMap.height(spot.x, spot.z)
				var torcher: Unit = main.spawn("Musketeer", spot, {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
				torcher.set_controller(AIController.new())
				(torcher.controller as AIController).command(Command.attack(_coast_target))
				_anim_targets = [torcher]
				print("AUTOTEST unit fire torcher siege %s" % (torcher.combat.siege.name if torcher.combat.siege else "none"))
			"fire_torch_debug":
				var torcher: Unit = _anim_targets[0]
				var order: Command = (torcher.controller as AIController).current()
				var offset := _coast_target.global_position - torcher.global_position
				offset.y = 0.0
				print("AUTOTEST unit fire debug order %s target %s, distance %.1f radius %.1f, in raze reach %s, siege reach %.1f anim '%s' registered %s, cooldown %.1f busy %.1f" % [
					Command.Kind.keys()[order.kind] if order else "none", order.target.name if order and is_instance_valid(order.target) else "-", offset.length(), _coast_target.radius,
					torcher.combat.in_raze_reach(_coast_target), torcher.combat.siege.reach, torcher.combat.siege.anim, torcher.visual.has_action(torcher.combat.siege.anim), torcher.combat.cooldown, torcher.combat.busy])
				print("AUTOTEST unit fire attachments %s; raze keys %s; emitters %d" % [str(torcher.visual._attachments.keys()), str(torcher.visual._anim_attach.get("Raze_Attack", "none")), torcher.find_children("*", "GPUParticles3D", true, false).size()])
				var raze_def: Dictionary = torcher.visual.manifest.get("anims", {}).get("Raze_Attack", {})
				print("AUTOTEST unit fire raze attach %s / %s" % [str(raze_def.get("attach", [])), str((raze_def.get("variants", [{}])[0] as Dictionary).get("attach", []))])
				var intent: UnitIntent = (torcher.controller as AIController).intent(0.0)
				print("AUTOTEST unit fire intent attack %s face %s move %s facing dot %.2f pending %.2f melee cd %.2f, building hp %d, alive %s" % [intent.attack, str(intent.face.snapped(Vector3.ONE * 0.01)), str(intent.move.snapped(Vector3.ONE * 0.01)), (-torcher.global_basis.z).dot(offset.normalized()), torcher.combat._pending, torcher.combat.melee_cooldown, ceili(_coast_target.hp), torcher.is_alive()])
			"fire_torch_shot":
				var torcher: Unit = _anim_targets[0] if not _anim_targets.is_empty() else null
				if torcher and is_instance_valid(torcher):
					var flames := 0
					for attempt in 60:
						flames = 0
						for emitter: GPUParticles3D in torcher.find_children("*", "GPUParticles3D", true, false):
							if emitter.is_visible_in_tree():
								flames += 1
						if flames > 0:
							break
						await get_tree().create_timer(0.1).timeout
					print("AUTOTEST unit fire torch emitters visible %d, attachments %s" % [flames, str(torcher.visual.visible_attachments())])
					for emitter: GPUParticles3D in torcher.find_children("*", "GPUParticles3D", true, false):
						var holder: Node3D = emitter.get_parent()
						print("AUTOTEST unit fire emitter at %s parent %s (%s) height above unit %.2f" % [str(emitter.global_position.snapped(Vector3.ONE * 0.01)), holder.name, holder.get_class(), emitter.global_position.y - torcher.global_position.y])
					for holder: Node in torcher.find_children("Attach_torch*", "", true, false):
						for inner: Skeleton3D in holder.find_children("*", "Skeleton3D", true, false):
							print("AUTOTEST unit fire torch bones %s fire bone %d" % [str(range(inner.get_bone_count()).map(func(b: int) -> String: return inner.get_bone_name(b))), UnitVisual.find_bone(inner, "bone_fire")])
					await _camera_shot(step[2], torcher.global_position + Vector3(-3.5, 2.2, 3.5), torcher.global_position + Vector3(0, 1.3, 0), 50.0)
			"fire_ship":
				if not is_instance_valid(_naval_enemy):
					var grid := WaterGrid.current
					var water: Variant = grid.nearest_water(main.hero.global_position, 80) if grid else null
					if water != null:
						_naval_enemy = main.spawn("Caravel", water, {"Civ": "french"}, GameConfig.ENEMY_PLAYER)
						_naval_home = water
				if is_instance_valid(_naval_enemy):
					_naval_enemy.take_damage(_naval_enemy.hp - _naval_enemy.max_hp * float(step[2]), "Siege", null)
					print("AUTOTEST unit fire ship hp %d / %d, fires %d, impact points %d" % [ceili(_naval_enemy.hp), ceili(_naval_enemy.max_hp), _naval_enemy.visual._fires.size(), _naval_enemy.visual._impact_points().size()])
			"alpha_setup":
				var hero: Unit = main.hero
				var forward := -hero.global_basis.z
				forward.y = 0.0
				forward = forward.normalized()
				var side := forward.cross(Vector3.UP)
				_art_centre = hero.global_position + forward * 18.0
				var index := 0
				for name: String in ["Barracks", "Manor", "TownCenter"]:
					var spot: Vector3 = _art_centre + side * (index - 1) * 14.0
					spot.y = WorldMap.height(spot.x, spot.z)
					var building: Building = main.place_building(name, spot, GameConfig.LOCAL_PLAYER, false, 0.0)
					if building:
						building.add_build(building.build_points * [0.15, 0.45, 0.75][index])
					index += 1
			"alpha_shot":
				await _camera_shot(step[2], _art_centre + Vector3(-12, 9, 16), _art_centre + Vector3(0, 2, 0), 60.0)
			"alpha_ships":
				var grid := WaterGrid.current
				var water: Variant = grid.nearest_water(main.hero.global_position, 80) if grid else null
				if water != null:
					_naval_home = water
					var offset := 0
					for name: String in ["Caravel", "Frigate", "Galleon"]:
						var at: Variant = grid.nearest_water((water as Vector3) + Vector3(offset * 9.0, 0, 0), 12)
						main.spawn(name, at if at != null else water, {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
						offset += 1
			"impact_sound_check":
				var at: Vector3 = main.hero.global_position + Vector3(0, 0, -6)
				var results: Array[String] = []
				for name: String in ["CannonImpactDirt", "CannonImpactWood", "CannonImpactWater", "Explosion"]:
					results.append("%s %s" % [name, Sfx.play_at(name, at)])
				var played := AoeParticles.play_impact(get_tree().current_scene, "cannon", at, "terraingrass")
				print("AUTOTEST impact sounds: %s; cannon impact effect played %s" % [", ".join(results), played])
			"organ_spawn":
				var spot: Vector3 = _art_centre + Vector3(14, 0, 8)
				spot.y = WorldMap.height(spot.x, spot.z)
				var gun: Unit = main.spawn("OrganGun", spot, {"Civ": "portuguese"}, GameConfig.LOCAL_PLAYER)
				gun.set_controller(AIController.new())
				(gun.controller as AIController).command(Command.attack(_coast_target))
				_anim_targets = [gun]
			"organ_shot":
				var gun: Unit = _anim_targets[0]
				var emitters := get_tree().current_scene.find_children("*", "GPUParticles3D", true, false).size()
				print("AUTOTEST organ %s deployed %s emitters in scene %d" % [step[2], gun.deployed, emitters])
				var toward: Vector3 = (_coast_target.global_position - gun.global_position).normalized()
				await _camera_shot(step[2], gun.global_position - toward * 2.0 + toward.cross(Vector3.UP) * 6.0 + Vector3(0, 3.0, 0), gun.global_position + toward * 4.0 + Vector3(0, 1.0, 0), 55.0)
			"fog_teams_setup":
				var hero: Unit = main.hero
				var far: Vector3 = hero.global_position + (-hero.global_basis.z) * 120.0
				far.y = WorldMap.height(far.x, far.z)
				_anim_targets = []
				for owner: int in [0, GameConfig.ENEMY_PLAYER]:
					var stranger: Unit = main.spawn("Musketeer", far + Vector3(owner * 6.0, 0, 0), {"Civ": "french"}, owner)
					stranger.set_controller(AIController.new())
					_anim_targets.append(stranger)
				var mine: Unit = main.spawn("Musketeer", hero.global_position + Vector3(4, 0, 4), {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
				_anim_targets.append(mine)
			"fog_teams_report":
				var env: Environment = main.sky.environment if main.sky else null
				var parts: Array[String] = []
				for unit: Unit in _anim_targets:
					parts.append("player %d %s" % [unit.player, "visible" if unit.visible else "hidden"])
				print("AUTOTEST fog %s: fog of war active %s; atmospheric fog %s; %s" % [step[2], main.fog.active, env.fog_enabled if env else "-", ", ".join(parts)])
			"music_setup":
				Music.play_category("gameplay")
				_music_monitor = BattleMusic.new()
				main.add_child(_music_monitor)
			"music_poll":
				if _music_monitor.last_reason != "":
					print("AUTOTEST music trigger at %.0f s: %s (in battle %s)" % [Time.get_ticks_msec() / 1000.0, _music_monitor.last_reason, _music_monitor.in_battle])
					_music_monitor.last_reason = ""
			"music_hurt_town":
				if is_instance_valid(main.town_center):
					main.town_center.take_damage(float(step[2]), "Siege", null)
			"music_report":
				print("AUTOTEST music %s: category %s, in battle %s, reason '%s'" % [step[2], Music.category, _music_monitor.in_battle, _music_monitor.last_reason])
			"collapse_setup":
				var hero: Unit = main.hero
				var forward := -hero.global_basis.z
				forward.y = 0.0
				for node in get_tree().get_nodes_in_group("units"):
					var other := node as Unit
					if other and GameConfig.is_enemy(GameConfig.LOCAL_PLAYER, other.player):
						other.queue_free()
				var spot: Vector3 = hero.global_position + forward.normalized() * 22.0
				spot.y = WorldMap.height(spot.x, spot.z)
				_coast_target = main.place_building("Barracks", spot, GameConfig.ENEMY_PLAYER, true, 0.0)
				_art_centre = spot
			"collapse_damage":
				if is_instance_valid(_coast_target):
					var goal: float = _coast_target.max_hp * float(step[2])
					_coast_target.take_damage(_coast_target.hp - goal + (1.0 if step[2] == 0.0 else 0.0), "Siege", null)
					var fires := 0
					if is_instance_valid(_coast_target):
						fires = (_coast_target.visual as ObjectVisual)._fires.size()
						print("AUTOTEST collapse hp %d / %d, model %s, fires %d" % [ceili(_coast_target.hp), ceili(_coast_target.max_hp), (_coast_target.visual as ObjectVisual).model_file.get_file(), fires])
					else:
						print("AUTOTEST collapse destroyed")
			"collapse_shot":
				await _camera_shot(step[2], _art_centre + Vector3(-13, 8, 13), _art_centre + Vector3(0, 2.5, 0), 55.0)
			"collapse_ship":
				var grid := WaterGrid.current
				var water: Variant = grid.nearest_water(main.hero.global_position, 80) if grid else null
				if water != null:
					_naval_enemy = main.spawn("Caravel", water, {"Civ": "french"}, GameConfig.ENEMY_PLAYER)
					_naval_home = water
					_naval_enemy.take_damage(_naval_enemy.hp + 10.0, "Siege", null)
					print("AUTOTEST collapse ship wreck %s" % str(_naval_enemy.visual.find_child("Wreck", false, false) != null if is_instance_valid(_naval_enemy) and _naval_enemy.visual else "-"))
			"collapse_ship_shot":
				if _naval_home != Vector3.INF:
					await _camera_shot(step[2], _naval_home + Vector3(-14, 8, 14), _naval_home + Vector3(0, 1, 0), 55.0)
			"click_menu_button":
				var button: TextureButton = main.hud.menu_button
				var center := button.get_global_rect().get_center()
				print("AUTOTEST menu button rect %s, hovered control %s" % [str(button.get_global_rect()), str(get_viewport().gui_get_hovered_control())])
				for pressed: bool in [true, false]:
					var click := InputEventMouseButton.new()
					click.button_index = MOUSE_BUTTON_LEFT
					click.pressed = pressed
					click.position = center
					click.global_position = center
					Input.parse_input_event(click)
					await get_tree().process_frame
			"menu_report":
				print("AUTOTEST menu open %s" % str(main.hud.menu_open()))
			"naval_dock":
				var player: int = GameConfig.LOCAL_PLAYER
				Economy.add(player, "Wood", 3000.0)
				Economy.add(player, "Food", 3000.0)
				Economy.add(player, "Gold", 3000.0)
				Economy.set_age_state(player, 1, -1.0, 1)
				var spot: Variant = null
				var fishes := get_tree().get_nodes_in_group("resources").filter(func(node: Node) -> bool: return node is ResourceSite and (node as ResourceSite).unit_name.begins_with("Fish"))
				fishes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(main.hero.global_position) < b.global_position.distance_to(main.hero.global_position))
				for fish: ResourceSite in fishes.slice(0, 6):
					for radius: float in [10.0, 14.0, 18.0, 24.0, 30.0, 38.0]:
						for step_index in 32:
							var point: Vector3 = fish.global_position + Vector3(cos(TAU * step_index / 32.0), 0, sin(TAU * step_index / 32.0)) * radius
							point.y = WorldMap.height(point.x, point.z)
							if spot == null and Placement.problem(main, "Dock", point, 0.0, player, false) == "" and WaterGrid.current.connected(point, fish.global_position):
								spot = point
				if spot != null:
					_naval_home = WaterGrid.current.nearest_water(spot, 10)
				print("AUTOTEST naval dock spot %s" % str(spot))
				if spot != null:
					_naval_dock = main.place_building("Dock", spot, player, true, 0.0)
					print("AUTOTEST naval dock trains %s; fishing boat: '%s', caravel: '%s'" % [str(_naval_dock.trains), _naval_dock.train("FishingBoat"), _naval_dock.train("Caravel")])
			"naval_fish":
				var boat: Unit = null
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.unit_name == "FishingBoat" and unit.player == GameConfig.LOCAL_PLAYER:
						boat = unit
				var fish: ResourceSite = null
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and boat and site.unit_name.begins_with("Fish") and WaterGrid.current.connected(boat.global_position, site.global_position) and (fish == null or site.global_position.distance_to(boat.global_position) < fish.global_position.distance_to(boat.global_position)):
						fish = site
				_naval_food = Economy.amount(GameConfig.LOCAL_PLAYER, "Food")
				var sizes := {}
				for label in WaterGrid.current._region:
					if label >= 0:
						sizes[label] = sizes.get(label, 0) + 1
				var fish_regions := {}
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.unit_name.begins_with("Fish"):
						var label := WaterGrid.current.region_of(site.global_position)
						fish_regions[label] = fish_regions.get(label, 0) + 1
				print("AUTOTEST naval regions %s, fish per region %s, boat region %d" % [str(sizes), str(fish_regions), WaterGrid.current.region_of(boat.global_position) if boat else -2])
				print("AUTOTEST naval fishing boat %s, fish %s" % [str(boat.global_position.snapped(Vector3.ONE)) if boat else "none", "%s at %s" % [fish.unit_name, str(fish.global_position.snapped(Vector3.ONE))] if fish else "none"])
				if boat and fish:
					(boat.controller as AIController).command(Command.gather(fish))
					_naval_boat = boat
					_naval_fish_site = fish
					print("AUTOTEST naval boat rate %.2f types %s, fish navigable %s, nearest water to fish %s, direction %s" % [boat.gather_rate_for(fish), str(fish.types), WaterGrid.current.navigable(fish.global_position), str(WaterGrid.current.nearest_water(fish.global_position, 10)), str(boat.steer_towards(fish.global_position))])
			"naval_trace":
				if is_instance_valid(_naval_boat):
					var cached: Dictionary = WaterGrid.current._path.get(_naval_boat.get_instance_id(), {})
					print("AUTOTEST naval trace %s yaw %.0f speed %.2f points %d next %s" % [str(_naval_boat.global_position.snapped(Vector3.ONE * 0.1)), rad_to_deg(_naval_boat.rotation.y), _naval_boat._ship_speed, (cached.get("points", []) as Array).size(), str(WaterGrid.current.cell_center(cached["points"][0])) if not (cached.get("points", []) as Array).is_empty() else "-"])
			"naval_dock_report":
				var ships: Array[String] = []
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.naval and unit.player == GameConfig.LOCAL_PLAYER:
						ships.append("%s on water %s" % [unit.unit_name, WorldMap.is_water(unit.global_position.x, unit.global_position.z)])
				if is_instance_valid(_naval_boat):
					print("AUTOTEST naval boat now at %s, %.1f m from the fish, queue %d" % [str(_naval_boat.global_position.snapped(Vector3.ONE)), _naval_boat.global_position.distance_to(_naval_fish_site.global_position) if is_instance_valid(_naval_fish_site) else -1.0, (_naval_boat.controller as AIController).queue.size()])
				print("AUTOTEST naval after the dock: %s; food gathered while fishing %d" % [", ".join(ships), int(Economy.amount(GameConfig.LOCAL_PLAYER, "Food") - _naval_food)])
			"naval_ashore":
				main.session.go_ashore(true)
			"sky_hour":
				main.sky.set_hour(step[2])
				print("AUTOTEST sky %s %s" % [main.sky.clock_text(), main.sky.weather_name()])
			"sky_weather":
				main.sky.set_weather(step[2] as SkyCycle.Weather)
				print("AUTOTEST sky weather %s (snowy map %s)" % [main.sky.weather_name(), main.sky.snowy])
			"age_report":
				var player: int = GameConfig.LOCAL_PLAYER
				print("AUTOTEST ages %s: %s (age %d, progress %.2f), food %d gold %d, buildings %s" % [step[2], Economy.age_name(player), Economy.age(player),
					Economy.age_progress(player), Economy.amount(player, "Food"), Economy.amount(player, "Gold"),
					", ".join(Economy.buildings_for(player).map(func(name: String) -> String: return "%s%s" % [name, "" if Economy.age_problem(player, name) == "" else "(locked)"]))])
			"build_menu":
				main.hud.toggle_build_menu()
			"give":
				for kind: String in step[2]:
					Economy.add(GameConfig.LOCAL_PLAYER, kind, float(step[2][kind]))
			"age_up":
				print("AUTOTEST age up: '%s'" % Economy.start_age_up(GameConfig.LOCAL_PLAYER))
			"map_report":
				var hero: Unit = main.hero
				print("AUTOTEST map %s (%s): size %s, load %d ms, starts %s, navmesh polygons %d, resources %d, nodes %d" % [MatchSetup.map_id,
					WorldMap.data.title if WorldMap.data else "handmade", str(WorldMap.size()), main.map_load_ms, str(main.starts),
					main.field.region.navigation_mesh.get_polygon_count(), get_tree().get_nodes_in_group("resources").size(), get_tree().get_node_count()])
				print("AUTOTEST map hero at %s ground %.2f" % [str(hero.global_position.snapped(Vector3.ONE * 0.1)), WorldMap.height(hero.global_position.x, hero.global_position.z)])
			"map_shots":
				var extent := WorldMap.half_extents()
				var home: Vector3 = main.starts.get(GameConfig.LOCAL_PLAYER, Vector3.ZERO)
				home.y = WorldMap.height(home.x, home.z)
				await _camera_shot("map_01_overview", Vector3(0, maxf(extent.x, extent.y) * 1.5, extent.y * 0.9), Vector3(0, 0, -extent.y * 0.1), 60.0)
				await _camera_shot("map_02_home", home + Vector3(-25, 30, 35), home, 55.0)
				await _camera_shot("map_03_low", home + Vector3(30, 8, 30), home + Vector3(-10, 0, -10), 60.0)
				var water := _wet_spot()
				if water != Vector3.INF:
					await _camera_shot("map_04_water", water + Vector3(18, 14, 18), water, 55.0)
			"terrain_report":
				var hero: Unit = main.hero
				print("AUTOTEST terrain %s: hero at %s (ground %.2f), navmesh polygons %d, bakes %d" % [step[2], str(hero.global_position.snapped(Vector3.ONE * 0.1)),
					WorldMap.height(hero.global_position.x, hero.global_position.z), main.field.region.navigation_mesh.get_polygon_count(), main.field.bakes])
			"camera_shot":
				await _camera_shot(step[2][0], step[2][1], step[2][2], step[2][3])
			"hero_to":
				_place(main.hero, Vector3(step[2].x, WorldMap.height(step[2].x, step[2].z) + 0.2, step[2].z))
			"hero_face":
				main.session.direct.aim_yaw = deg_to_rad(step[2])
				main.session.direct.aim_pitch = deg_to_rad(-10.0)
			"close_settler":
				await _close_settler(step[2][0], step[2][1])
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
			"fields_setup":
				await _fields_setup()
			"fields_report":
				_fields_report(step[2])
			"fields_shot":
				var target: Building = _fields.get(step[2][1])
				if target:
					await _camera_shot(step[2][0], target.global_position + Vector3(-9, 14, 12), target.global_position, 60.0)
			"fields_close":
				var mill: Building = _fields.get("Mill")
				if mill:
					await _camera_shot(step[2], mill.global_position + Vector3(-8, 3.5, 7), mill.global_position + Vector3(0, 1, 0), 55.0)
			"fields_ghost":
				var mill: Building = _fields.get("Mill")
				if mill:
					var spot: Vector3 = mill.global_position + Vector3(0, 0, 26)
					main.session.placer.begin("Mill")
					main.session.placer.update(spot, main.rts.placement_yaw())
					await get_tree().process_frame
					print("AUTOTEST fields ghost ground shown: %s" % (main.session.placer._ghost.ground != null))
					await _camera_shot(step[2], spot + Vector3(-9, 14, 12), spot, 60.0)
					main.session.placer.cancel()
			"gather_ui_setup":
				await _gather_ui_setup()
			"gather_ui_report":
				_gather_ui_report(step[2])
			"gather_ui_blocked_shot":
				if _blocked_tree_at != Vector3.INF:
					await _top_shot_at(step[2], _blocked_tree_at, 16.0)
			"double_click_test":
				await _double_click_test()
			"tc_ui_setup":
				main.rig.focus_on(main.town_center.global_position + Vector3(8, 0, 0))
				main.rts.select_building(main.town_center)
				Economy.set_stock(GameConfig.LOCAL_PLAYER, {"Food": 5000.0, "Wood": 5000.0, "Gold": 5000.0})
				for index in 3:
					print("AUTOTEST tc ui train settler: %s" % main.town_center.train("Settler"))
				print("AUTOTEST tc ui advance: '%s'" % Economy.start_age_up(GameConfig.LOCAL_PLAYER))
			"tc_ui_report":
				_tc_ui_report(step[2])
			"measure":
				await _measure(step[2])
			"quit":
				print("AUTOTEST done")
				get_tree().quit()


var _blocked_tree_at := Vector3.INF
var _blocked_tree: ResourceSite = null
var _blocked_settler: Unit = null
var _berry_settler: Unit = null
var _berry_mill: Building = null


func _site_reachable(from: Vector3, site: ResourceSite) -> bool:
	var map: RID = main.get_world_3d().navigation_map
	var path := NavigationServer3D.map_get_path(map, from, site.global_position, true)
	if path.is_empty():
		return true
	var end := path[path.size() - 1]
	print("AUTOTEST reach check %s: path end %s, %.2f m from the centre, map iteration %d" % [site.name, str(end.snapped(Vector3.ONE * 0.1)),
		Vector2(end.x - site.global_position.x, end.z - site.global_position.z).length(), NavigationServer3D.map_get_iteration_id(map)])
	return Vector2(end.x - site.global_position.x, end.z - site.global_position.z).length() - site.radius <= GameConfig.WORK_REACH + 0.15


func _gather_ui_setup() -> void:
	var settlers := _settlers()
	_blocked_settler = settlers[0]
	_berry_settler = settlers[1]
	var home: Vector3 = main.town_center.global_position
	var from: Vector3 = _blocked_settler.global_position
	var trees: Array = get_tree().get_nodes_in_group("resources").filter(func(node: Node) -> bool:
		return node is ResourceSite and (node as ResourceSite).family() == "Tree" and (node as Node3D).global_position.distance_to(home) < 60.0)
	trees.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(from) < b.global_position.distance_to(from))
	if not trees.is_empty():
		_blocked_tree = trees[0]
		_blocked_tree_at = _blocked_tree.global_position
		var ring := 0
		for index in 8:
			var angle := TAU * index / 8.0
			var at := _blocked_tree_at + Vector3(cos(angle), 0.0, sin(angle)) * 2.0
			if main.place_resource(_blocked_tree.unit_name, at, angle):
				ring += 1
		var map: RID = main.get_world_3d().navigation_map
		var before := NavigationServer3D.map_get_iteration_id(map)
		main.field.bake_now()
		for frame in 60:
			await get_tree().physics_frame
			if NavigationServer3D.map_get_iteration_id(map) != before:
				break
		print("AUTOTEST gather ui: ringed %s with %d trees, reachable from the settler: %s" % [_blocked_tree.name, ring, _site_reachable(from, _blocked_tree)])
		(_blocked_settler.controller as AIController).command(Command.gather(_blocked_tree))
		print("AUTOTEST gather ui: %s ordered to the ringed tree at %s (%.1f m away)" % [_blocked_settler.name,
			str(_blocked_tree_at.snapped(Vector3.ONE * 0.1)), _blocked_tree_at.distance_to(from)])
		_watch_gatherer(_blocked_settler, 20.0)
	var bushes: Array = get_tree().get_nodes_in_group("resources").filter(func(node: Node) -> bool:
		return node is ResourceSite and (node as ResourceSite).family() == "AbstractFruit" and (node as Node3D).global_position.distance_to(home) < 40.0)
	if bushes.size() >= 2:
		var first: ResourceSite = null
		var spare: ResourceSite = null
		for a: ResourceSite in bushes:
			for b: ResourceSite in bushes:
				if first == null or a.global_position.distance_to(b.global_position) > first.global_position.distance_to(spare.global_position):
					first = a
					spare = b
		for bush: ResourceSite in bushes:
			if bush != first and bush != spare:
				bush.take(bush.amount)
		first.amount = 2.0
		var apart := spare.global_position - first.global_position
		apart.y = 0.0
		var side := apart.normalized().cross(Vector3.UP)
		if side.dot(home - first.global_position) > 0.0:
			side = -side
		var mill_at := first.global_position + side * 5.0
		_berry_mill = main.place_building("Mill", mill_at, GameConfig.LOCAL_PLAYER, true, 0.0)
		main.field.bake_now()
		(_berry_settler.controller as AIController).command(Command.gather(first))
		_watch_gatherer(_berry_settler, 20.0)
		print("AUTOTEST gather ui: %s ordered to %s (2 food left); spare %s %.1f m away, Mill %.1f m away" % [_berry_settler.name, first.name,
			spare.name, spare.global_position.distance_to(first.global_position), mill_at.distance_to(first.global_position)])


var _fields: Dictionary = {}
var _field_planter: Unit = null


func _fields_setup() -> void:
	var player := GameConfig.LOCAL_PLAYER
	var home: Vector3 = main.town_center.global_position
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for name: String in ["Mill", "Plantation"]:
		var spot: Variant = Placement.find_spot(main, name, home + Vector3(14, 0, 0) if name == "Mill" else home, 0.0, player, 18.0, 60.0, random)
		if spot == null:
			print("AUTOTEST fields: no spot for %s" % name)
			continue
		var building: Building = main.place_building(name, spot, player, true, 0.0)
		_fields[name] = building
	main.field.bake_now()
	for frame in 30:
		await get_tree().physics_frame
	for name: String in _fields:
		var building: Building = _fields[name]
		var field := building.field_site
		print("AUTOTEST fields: %s at %s, ground decal %s size %s, field %s, %d work spots, limit %d" % [name, str(building.global_position.snapped(Vector3.ONE * 0.1)),
			building.visual.ground != null, str(building.visual.ground_size()), field != null, field.slots.size() if field else 0, field.limit if field else 0])
	var settlers := _settlers()
	for index in 8:
		settlers.append(main.spawn_settler(main.town_center.spawn_point(index % 5) + Vector3(0, 0, 2.0 + index * 0.3)))
	var mill: Building = _fields.get("Mill")
	var plantation: Building = _fields.get("Plantation")
	if mill:
		for unit: Unit in settlers.slice(0, 12):
			(unit.controller as AIController).command(Command.gather(mill.field_site))
		print("AUTOTEST fields: 12 settlers ordered to the Mill")
	if plantation and settlers.size() > 12:
		_field_planter = settlers[12]
		main.rig.focus_on(plantation.global_position)
		await get_tree().create_timer(1.0).timeout
		main.rts.select([_field_planter])
		var ground: Vector3 = plantation.global_position + plantation.global_basis.x * (plantation.radius + 2.5)
		ground.y = WorldMap.height(ground.x, ground.z)
		var screen: Vector2 = main.rig.camera.unproject_position(ground)
		main.rts.order_at_screen(screen)
		var order: Command = (_field_planter.controller as AIController).current()
		print("AUTOTEST fields: right-click on the Plantation's ground at %s gave %s on %s" % [str(ground.snapped(Vector3.ONE * 0.1)),
			Command.Kind.keys()[order.kind] if order else "no order", order.target.name if order and is_instance_valid(order.target) else "-"])


func _fields_report(label: String) -> void:
	for name: String in _fields:
		var building: Building = _fields[name]
		var field := building.field_site
		if field == null:
			continue
		var working := 0
		var gathering := 0
		var idle := 0
		var off_field := 0
		for node in get_tree().get_nodes_in_group("units"):
			var unit := node as Unit
			if unit == null or unit.player != GameConfig.LOCAL_PLAYER or not unit.can_gather():
				continue
			var order: Command = (unit.controller as AIController).current()
			if order and order.kind == Command.Kind.GATHER and order.target == field:
				gathering += 1
				if unit.visual and unit.visual.is_working():
					working += 1
					if not field.covers(unit.global_position):
						off_field += 1
		print("AUTOTEST fields %s %s: %d work spots, %d claimed, %d gathering, %d working (%d of them outside the field)" % [label, name, field.slots.size(),
			field.workers(), gathering, working, off_field])
	var idle_names: Array[String] = []
	for unit: Unit in _settlers():
		if (unit.controller as AIController).current() == null:
			idle_names.append(str(unit.name))
	print("AUTOTEST fields %s: idle settlers %d (%s); food %.1f gold %.1f" % [label, idle_names.size(), ", ".join(idle_names),
		Economy.amount(GameConfig.LOCAL_PLAYER, "Food"), Economy.amount(GameConfig.LOCAL_PLAYER, "Gold")])


func _watch_gatherer(unit: Unit, seconds: float) -> void:
	var ai := unit.controller as AIController
	var started := Time.get_ticks_msec()
	var last: Node3D = null
	var last_direct := false
	var last_working := false
	while (Time.get_ticks_msec() - started) / 1000.0 * Engine.time_scale < seconds and is_instance_valid(unit):
		await get_tree().physics_frame
		var order := ai.current()
		var target: Node3D = order.target if order and is_instance_valid(order.target) else null
		var working: bool = unit.visual.is_working() if unit.visual else false
		if target != last or ai._gather_direct != last_direct or working != last_working:
			var path := unit.agent.get_current_navigation_path()
			var end: Vector3 = path[path.size() - 1] if not path.is_empty() else Vector3.INF
			print("AUTOTEST gather watch %.2f s: target %s direct %s short %.2f stalled %.2f working %s path end %s (%.1f m from the target)" % [
				(Time.get_ticks_msec() - started) / 1000.0 * Engine.time_scale, target.name if target else "-", ai._gather_direct, ai._gather_short,
				ai._gather_stalled, working, str(end.snapped(Vector3.ONE * 0.1)), end.distance_to(target.global_position) if target and end != Vector3.INF else -1.0])
			last = target
			last_direct = ai._gather_direct
			last_working = working


func _gather_ui_report(label: String) -> void:
	for unit: Unit in [_blocked_settler, _berry_settler]:
		if unit == null:
			continue
		var order: Command = (unit.controller as AIController).current()
		var target: Node3D = order.target if order and is_instance_valid(order.target) else null
		var site := target as ResourceSite
		var detail := "-"
		if site:
			detail = "%s family %s at %s" % [site.name, site.family(), str(site.global_position.snapped(Vector3.ONE * 0.1))]
			if site is FieldSite:
				detail += " (field of %s)" % (site as FieldSite).building.name
			if unit == _blocked_settler and _blocked_tree_at != Vector3.INF:
				detail += ", %.1f m from the blocked tree, blocked tree is target: %s" % [site.global_position.distance_to(_blocked_tree_at), site == _blocked_tree]
		print("AUTOTEST gather ui %s: %s order %s target %s working %s skipped %d" % [label, unit.name, Command.Kind.keys()[order.kind] if order else "none",
			detail, unit.visual.is_working() if unit.visual else false, order.skipped.size() if order else 0])
	print("AUTOTEST gather ui %s: food %.1f wood %.1f" % [label, Economy.amount(GameConfig.LOCAL_PLAYER, "Food"), Economy.amount(GameConfig.LOCAL_PLAYER, "Wood")])


func _double_click_test() -> void:
	var musketeers := _units_named("Musketeer", GameConfig.LOCAL_PLAYER).filter(func(unit: Unit) -> bool: return unit.is_alive())
	if musketeers.is_empty():
		print("AUTOTEST double click: no musketeers")
		return
	var far: Unit = musketeers[-1]
	var aside: Vector3 = main.town_center.global_position + Vector3(0, 0, -20)
	_place(far, Vector3(aside.x, WorldMap.height(aside.x, aside.z) + 0.2, aside.z))
	var center := Vector3.ZERO
	for unit: Unit in musketeers.slice(0, -1):
		center += unit.global_position
	center /= musketeers.size() - 1
	main.rig.focus_on(center)
	await get_tree().create_timer(1.0).timeout
	var clicked: Unit = musketeers[0]
	var screen: Vector2 = main.rig.camera.unproject_position(clicked.global_position + Vector3.UP * RtsControls.UNIT_SCREEN_HEIGHT)
	GameConfig.ignore_player_input = false
	_click(screen, false)
	await get_tree().process_frame
	print("AUTOTEST double click: single click selected %d (%s)" % [main.rts.selected.size(), ", ".join(main.rts.selected.map(func(u: Unit) -> String: return u.name))])
	_click(screen, true)
	await get_tree().process_frame
	GameConfig.ignore_player_input = true
	var names: Array = main.rts.selected.map(func(u: Unit) -> String: return u.name)
	print("AUTOTEST double click: selected %d of %d musketeers (%s); far one %s selected: %s; hero selected: %s" % [main.rts.selected.size(), musketeers.size(),
		", ".join(names), far.name, main.rts.selected.has(far), main.rts.selected.has(main.hero)])


func _click(screen: Vector2, double: bool) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.double_click = double and pressed
		event.position = screen
		main.rts._unhandled_input(event)


func _tc_ui_report(label: String) -> void:
	var console: Console = main.hud._console
	var rows: Array[String] = []
	for row: Dictionary in console._work_rows:
		if (row["root"] as Control).visible:
			rows.append("'%s' %s bar %.2f icon %s" % [(row["caption"] as Label).text, (row["percent"] as Label).text, float((row["bar"] as Panel).get_meta("value", 0.0)),
				(row["icon"] as TextureRect).texture != null])
	var cells: Array[String] = []
	for index in console._cells.size():
		if console._cells[index].visible:
			cells.append("[%s|%s|bar %s]" % [console._cell_labels[index].text, console._cell_counts[index].text,
				"%.2f" % float(console._cell_bars[index].get_meta("value", 0.0)) if console._cell_bars[index].visible else "-"])
	print("AUTOTEST tc ui %s: queue %s, train %.2f, age %.2f" % [label, str(main.town_center.queue), main.town_center.train_fraction(), Economy.age_progress(GameConfig.LOCAL_PLAYER)])
	print("AUTOTEST tc ui %s rows: %s" % [label, "; ".join(rows)])
	print("AUTOTEST tc ui %s queue icons: %d, cells: %s" % [label, console._queue_row.get_child_count(), " ".join(cells)])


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


func _close_settler(label: String, index: int) -> void:
	var settlers := _settlers().filter(func(unit: Unit) -> bool:
		var order := (unit.controller as AIController).current()
		return order != null and order.resource_kind == ["Food", "Wood", "Gold"][index % 3])
	if settlers.is_empty():
		return
	var unit: Unit = settlers[0]
	var close := Camera3D.new()
	close.fov = 40.0
	get_tree().current_scene.add_child(close)
	var side := unit.global_basis.x + unit.global_basis.z * -0.6
	close.look_at_from_position(unit.global_position + side.normalized() * 4.5 + Vector3.UP * 1.8, unit.global_position + Vector3.UP * 0.8)
	close.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("AUTOTEST %s: %s attachments %s" % [label, unit.name, str(unit.visual.visible_attachments())])
	main.rig.camera.current = true
	close.queue_free()


var _duel_hits: Array[String] = []
var _naval_home := Vector3.INF
var _naval_ships: Array[Unit] = []
var _naval_enemy: Unit = null
var _naval_hits: Array[String] = []
var _naval_dock: Building = null
var _naval_food := 0.0
var _bait_sunk_at := -1.0
var _coast_target: Building = null
var _anim_targets: Array[Node3D] = []
var _music_monitor: BattleMusic = null
var _anim_poses: Dictionary = {}
var _art_hits: Dictionary = {}
var _art_centre := Vector3.ZERO
var _naval_boat: Unit = null
var _naval_fish_site: ResourceSite = null


func _wet_spot() -> Vector3:
	var extent := WorldMap.half_extents()
	for step in 4000:
		var x := fmod(step * 37.0, extent.x * 2.0) - extent.x
		var z := fmod(step * 53.0, extent.y * 2.0) - extent.y
		if WorldMap.is_water(x, z):
			return Vector3(x, WorldMap.height(x, z), z)
	return Vector3.INF


func _pose_of(target: Node3D) -> Array:
	var result: Array = []
	for skeleton: Skeleton3D in target.find_children("*", "Skeleton3D", true, false):
		for bone in skeleton.get_bone_count():
			result.append(skeleton.get_bone_pose(bone).origin.snapped(Vector3.ONE * 0.001))
			result.append(skeleton.get_bone_pose_rotation(bone).get_euler().snapped(Vector3.ONE * 0.001))
	return result


func _camera_shot(label: String, from: Vector3, target: Vector3, fov: float) -> void:
	var view := Camera3D.new()
	view.fov = fov
	view.far = 1000.0
	get_tree().current_scene.add_child(view)
	view.look_at_from_position(from, target)
	view.current = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(label + ".png"))
	print("AUTOTEST %s camera view" % label)
	main.rig.camera.current = true
	view.queue_free()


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
