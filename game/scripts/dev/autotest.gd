class_name AutoTest
extends Node

const SCENARIOS := {
	"hybrid": [
		[1.5, "faction", "check"],
		[0.0, "faction", "grid"],
		[3.0, "faction", "grid_report"],
		[0.0, "faction", "grid_shot"],
		[0.0, "faction", "units_shot"],
		[0.0, "tab", null],
		[1.5, "faction", "hud_shot"],
		[0.0, "faction", "deck_shot"],
		[0.0, "faction", "age_up"],
		[1.0, "faction", "age_report"],
		[0.0, "faction", "summary"],
		[0.0, "quit", null],
	],
	"sky_sudden_death": [
		[1.5, "faction", "cheats"],
		[0.0, "faction", "summary"],
		[0.0, "quit", null],
	],
	"hybrid_fort": [
		[1.5, "faction", "fort"],
		[0.0, "faction", "summary"],
		[0.0, "quit", null],
	],
	"hybrid_bot": [
		[1.0, "speed", 8.0],
		[480.0, "faction", "bot_report"],
		[0.0, "speed", 1.0],
		[0.0, "quit", null],
	],
	"colors": [
		[1.0, "faction", "colors"],
		[2.5, "faction", "colors_shot"],
		[0.0, "faction", "colors_minimap"],
		[0.0, "faction", "result"],
		[0.0, "quit", null],
	],
	"inspect_ransom": [
		[1.0, "tab", null],
		[1.2, "inspect_ransom", null],
		[0.0, "quit", null],
	],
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
	"lighting_shots": [
		[1.5, "lighting_shots", null],
		[0.0, "quit", null],
	],
	"field_block": [
		[1.0, "field_block", null],
		[0.0, "quit", null],
	],
	"native_post": [
		[2.0, "native_post", null],
		[0.0, "quit", null],
	],
	"rider_axes": [
		[1.0, "rider_axes", null],
		[0.0, "quit", null],
	],
	"rider_shots": [
		[1.0, "rider_shots", null],
		[0.0, "quit", null],
	],
	"team_lineup": [
		[1.0, "team_lineup", null],
		[0.0, "quit", null],
	],
	"strelet_upgrade": [
		[1.0, "strelet_upgrade", null],
		[0.0, "quit", null],
	],
	"strelet_fire": [
		[1.0, "camp_lights", null],
		[0.5, "strelet_colors", null],
		[0.0, "quit", null],
	],
	"strelet_night": [
		[0.5, "sky_hour", 23.5],
		[1.0, "strelet_colors", null],
		[0.0, "quit", null],
	],
	"strelet_colors": [
		[1.0, "strelet_colors", null],
		[0.0, "quit", null],
	],
	"strelet_sounds": [
		[1.0, "strelet_sounds", null],
		[0.0, "quit", null],
	],
	"strelet_hats": [
		[1.0, "strelet_hats", null],
		[0.0, "quit", null],
	],
	"german_hats": [
		[1.0, "german_hats", null],
		[0.0, "quit", null],
	],
	"socket_water": [
		[1.0, "socket_water", null],
		[0.0, "quit", null],
	],
	"socket_clearance": [
		[2.0, "train_setup", null],
		[1.0, "socket_clearance", null],
		[0.0, "quit", null],
	],
	"camp_lights": [
		[1.0, "camp_lights", null],
		[0.0, "quit", null],
	],
	"age_sound": [
		[1.0, "give", {"Food": 3000, "Gold": 2000, "Wood": 2000}],
		[0.0, "age_up", null],
		[0.0, "speed", 10.0],
		[91.0, "speed", 1.0],
		[0.5, "age_report", "after"],
		[0.5, "played", null],
		[0.0, "quit", null],
	],
	"bow_views": [
		[1.5, "shot", "bow_01_third_idle"],
		[0.0, "aim", true],
		[0.8, "shot", "bow_02_third_aim"],
		[0.0, "fire", null],
		[0.12, "camera_shot", ["bow_03a_flight_early", Vector3(2.5, 2.2, 3.0), Vector3(0, 1.2, -14), 45.0]],
		[0.25, "camera_shot", ["bow_03b_flight_late", Vector3(4.0, 2.0, -6.0), Vector3(0, 1.2, -16), 45.0]],
		[0.0, "shot", "bow_03_third_fire_a"],
		[0.25, "shot", "bow_04_third_fire_b"],
		[0.35, "shot", "bow_05_third_fire_c"],
		[0.6, "shot", "bow_06_third_fire_d"],
		[0.0, "aim", false],
		[0.6, "view", null],
		[0.8, "shot", "bow_07_first_rest"],
		[0.0, "aim", true],
		[0.8, "shot", "bow_08_first_aim"],
		[0.0, "fire", null],
		[0.15, "shot", "bow_09_first_fire_a"],
		[0.25, "shot", "bow_10_first_fire_b"],
		[0.35, "shot", "bow_11_first_fire_c"],
		[0.6, "shot", "bow_12_first_fire_d"],
		[0.0, "aim", false],
		[0.0, "quit", null],
	],
	"bow_longbow": [
		[1.5, "longbow_cycle", null],
		[0.0, "quit", null],
	],
	"musket_views": [
		[1.5, "shot", "musket_01_third_idle"],
		[0.0, "aim", true],
		[0.8, "shot", "musket_02_third_aim"],
		[0.0, "camera_shot", ["musket_02b_aim_right", Vector3(1.1, 1.5, -0.3), Vector3(0, 1.45, -0.3), 40.0]],
		[0.0, "camera_shot", ["musket_02c_aim_left", Vector3(-1.1, 1.5, -0.3), Vector3(0, 1.45, -0.3), 40.0]],
		[0.0, "aim", false],
		[0.6, "view", null],
		[0.8, "shot", "musket_03_first_rest"],
		[0.0, "aim", true],
		[0.8, "shot", "musket_04_first_aim"],
		[0.0, "pitch", -45.0],
		[0.4, "shot", "musket_05_first_aim_down"],
		[0.0, "pitch", 0.0],
		[0.0, "aim", false],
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
	"clouds": [
		[0.5, "sky_hour", 12.0],
		[0.0, "sky_weather", 0],
		[1.0, "shot", "clouds_00_level"],
		[0.0, "look_up", 0.45],
		[1.0, "shot", "clouds_01_clear"],
		[0.0, "look_up", 1.2],
		[1.0, "shot", "clouds_02_overhead"],
		[0.0, "sky_weather", 1],
		[0.0, "look_up", 0.45],
		[12.0, "shot", "clouds_03_cloudy"],
		[0.0, "quit", null],
	],
	"under_buildings": [
		[0.5, "sky_hour", 12.0],
		[0.0, "sky_weather", 0],
		[1.0, "under_shots", 4],
		[0.0, "quit", null],
	],
	"under_audit": [
		[0.5, "sky_hour", 12.0],
		[0.0, "sky_weather", 0],
		[1.0, "under_audit", true],
		[0.0, "quit", null],
	],
	"waypoints": [
		[0.5, "sky_hour", 12.0],
		[0.0, "sky_weather", 0],
		[1.0, "tab", null],
		[1.0, "select_all", null],
		[0.0, "waypoints", null],
		[0.5, "shot", "waypoints_01_route"],
		[0.0, "chat", "x marks the spot"],
		[1.5, "shot", "waypoints_02_minimap"],
		[0.0, "waypoints_report", null],
		[0.0, "quit", null],
	],
	"native_spawn": [
		[2.0, "native_spawn", null],
		[0.0, "quit", null],
	],
	"hud_extras": [
		[1.5, "tab", null],
		[1.0, "hud_extras", null],
		[0.0, "quit", null],
	],
	"solid": [
		[2.0, "solid", null],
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
	"de_models": [
		[1.0, "spawn_named", ["Explorer", "Settler", "Musketeer", "Pikeman", "Longbowman", "Hussar", "Grenadier", "Falconet"]],
		[2.5, "camera_shot", ["de_01_units_front", Vector3(30, 2.4, -6.0), Vector3(30, 1.0, -14), 60.0]],
		[0.0, "camera_shot", ["de_02_units_close", Vector3(25.5, 1.9, -9.5), Vector3(25.5, 1.0, -14), 50.0]],
		[0.0, "camera_shot", ["de_03_units_side", Vector3(18, 2.2, -11), Vector3(30, 1.0, -14), 55.0]],
		[0.0, "age_buildings", null],
		[2.0, "age_buildings_shot", "de_04_buildings"],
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
	"port_shore": [
		[1.0, "port_shore", null],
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
	"building_fire": [
		[0.5, "sky_hour", 12.0],
		[0.0, "sky_weather", 3],
		[1.0, "collapse_setup", null],
		[0.5, "collapse_damage", 0.2],
		[3.0, "collapse_shot", "building_fire_01_fog"],
		[0.0, "sky_weather", 2],
		[1.0, "collapse_shot", "building_fire_02_rain"],
		[0.0, "sky_weather", 0],
		[1.0, "collapse_shot", "building_fire_03_clear"],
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
	"techs": [
		[1.0, "tech_audit", null],
		[0.0, "tab", null],
		[0.5, "tech_setup", null],
		[0.0, "tech_research", "Market"],
		[0.0, "speed", 10.0],
		[32.0, "speed", 1.0],
		[0.5, "tech_report", "after the Market tech"],
		[0.0, "tech_shot", ["techs_01_market", "Market"]],
		[0.0, "tech_age", 4],
		[0.0, "tech_research", "military"],
		[0.0, "speed", 10.0],
		[42.0, "speed", 1.0],
		[0.5, "tech_report", "after the military upgrade"],
		[0.0, "tech_shot", ["techs_02_military", "military"]],
		[0.0, "tech_civ", null],
		[0.0, "speed", 10.0],
		[60.0, "speed", 1.0],
		[0.5, "tech_civ_report", null],
		[0.0, "tech_shot", ["techs_03_town_center", "TownCenter"]],
		[0.0, "quit", null],
	],
	"ai_techs": [
		[0.5, "ai_report", "start"],
		[0.0, "speed", 8.0],
		[180.0, "ai_report", "3 min"],
		[180.0, "ai_report", "6 min"],
		[180.0, "ai_report", "9 min"],
		[180.0, "ai_report", "12 min"],
		[0.0, "ai_tech_report", null],
		[0.0, "speed", 1.0],
		[0.0, "enemy_town_shot", "ai_techs_01_town"],
		[0.0, "quit", null],
	],
	"harvest": [
		[1.0, "tab", null],
		[0.5, "harvest_setup", null],
		[0.0, "speed", 10.0],
		[40.0, "speed", 1.0],
		[0.0, "harvest_report", null],
		[0.0, "harvest_shot", "harvest_01_animals"],
		[0.0, "quit", null],
	],
	"tc_shot": [
		[1.0, "tab", null],
		[0.2, "tc_shot_setup", null],
		[0.0, "tc_shot_wait", "tc_shot_01_tower"],
		[0.6, "shot", "tc_shot_02_console"],
		[0.0, "quit", null],
	],
	"shipments": [
		[1.0, "tab", null],
		[0.3, "ship_report", "start"],
		[0.0, "ship_bounty", null],
		[0.0, "ship_xp", 400.0],
		[0.3, "ship_report", "after XP"],
		[0.0, "ship_menu", "ship_01_menu"],
		[0.0, "ship_send", "first"],
		[0.5, "ship_report", "sent"],
		[0.0, "select_town_center", null],
		[0.6, "shot", "ship_02_town_center"],
		[0.0, "speed", 10.0],
		[42.0, "speed", 1.0],
		[0.5, "ship_report", "arrived"],
		[0.0, "ship_wagon", null],
		[0.0, "speed", 10.0],
		[42.0, "speed", 1.0],
		[0.5, "ship_wagon_build", null],
		[0.0, "speed", 10.0],
		[100.0, "speed", 1.0],
		[0.5, "ship_report", "wagon"],
		[0.0, "quit", null],
	],
	"frontier": [
		[1.5, "tab", null],
		[0.5, "frontier_report", null],
		[0.0, "traveler_probe", null],
		[0.0, "frontier_route_shot", "frontier_01_route"],
		[0.0, "frontier_treasure_shot", "frontier_02_treasure"],
		[0.0, "frontier_village_shot", "frontier_03_village"],
		[0.0, "frontier_collect", null],
		[1.5, "frontier_collected", null],
		[0.0, "frontier_post", "route"],
		[0.0, "speed", 10.0],
		[40.0, "speed", 1.0],
		[0.3, "frontier_post_report", "after 40 s"],
		[0.0, "frontier_upgrade", 1],
		[0.0, "speed", 10.0],
		[70.0, "speed", 1.0],
		[0.5, "frontier_post_report", "stagecoach"],
		[0.0, "frontier_route_shot", "frontier_04_stagecoach"],
		[0.0, "frontier_upgrade", 2],
		[0.0, "speed", 10.0],
		[70.0, "speed", 1.0],
		[0.5, "frontier_post_report", "train"],
		[0.0, "frontier_route_shot", "frontier_05_train"],
		[0.0, "frontier_post", "native"],
		[1.0, "frontier_native_report", null],
		[0.0, "quit", null],
	],
	"cliffs": [
		[1.5, "cliff_report", null],
		[0.0, "cliff_shot", ["cliffs_01_face", "face"]],
		[0.0, "cliff_shot", ["cliffs_02_above", "above"]],
		[0.0, "cliff_shot", ["cliffs_03_wide", "wide"]],
		[0.0, "cliff_shot", ["cliffs_04_top", "top"]],
		[0.0, "cliff_shot", ["cliffs_05_low", "low"]],
		[0.0, "quit", null],
	],
	"fog_effects": [
		[3.0, "fog_effects_test", null],
		[0.0, "quit", null],
	],
	"round8": [
		[3.0, "round8_test", null],
		[0.0, "quit", null],
	],
	"berry_check": [
		[1.5, "berry_check_start", null],
		[15.0, "berry_check_report", null],
		[0.0, "quit", null],
	],
	"town_debug": [
		[2.0, "town_debug", null],
		[0.0, "quit", null],
	],
	"cheat_check": [
		[2.0, "cheat_check", null],
		[0.0, "quit", null],
	],
	"cheat_boost": [
		[2.0, "cheat_boost", "type"],
		[0.0, "tab", null],
		[1.0, "shot", "cheat_boost_hud"],
		[0.0, "cheat_boost", "ship"],
		[1.0, "cheat_boost", "type"],
		[0.0, "played", null],
		[0.0, "quit", null],
	],
	"animal_facing": [
		[2.0, "animal_facing", null],
		[0.0, "quit", null],
	],
	"hunt_gun": [
		[2.0, "hunt_gun", null],
		[0.0, "quit", null],
	],
	"panel_shots": [
		[2.0, "panel_shots", null],
		[0.0, "quit", null],
	],
	"garrison_check": [
		[2.0, "garrison_check", null],
		[0.0, "quit", null],
	],
	"gather_spots": [
		[2.0, "gather_spots", null],
		[0.0, "quit", null],
	],
	"round9": [
		[3.0, "round9_test", null],
		[0.0, "quit", null],
	],
	"wagon_resume": [
		[3.0, "wagon_resume", null],
		[0.0, "quit", null],
	],
	"start_crates": [
		[1.0, "start_crates", "start"],
		[20.0, "start_crates", "after 20 s"],
		[0.0, "quit", null],
	],
	"win_rules": [
		[3.0, "win_rules", "spare_house"],
		[5.0, "win_rules", "report"],
		[1.0, "shot", "win_rules_result"],
		[0.0, "played", null],
		[0.0, "quit", null],
	],
	"lose_rules": [
		[3.0, "win_rules", "army_only"],
		[5.0, "win_rules", "report"],
		[0.0, "win_rules", "menu_resign"],
		[3.0, "win_rules", "report"],
		[1.0, "shot", "lose_rules_result"],
		[0.0, "played", null],
		[0.0, "quit", null],
	],
	"bot_resign": [
		[3.0, "win_rules", "beaten_bot"],
		[8.0, "win_rules", "trim_bot"],
		[10.0, "win_rules", "report"],
		[14.0, "win_rules", "report"],
		[0.0, "quit", null],
	],
	"conquest": [
		[0.5, "conquest", "hold_fire"],
		[0.0, "speed", 8.0],
		[240.0, "conquest", "census"],
		[240.0, "conquest", "census"],
		[0.0, "speed", 1.0],
		[0.0, "conquest", "raze"],
		[0.0, "conquest", "census"],
		[1.5, "shot", "conquest_result"],
		[0.0, "conquest", "tab Military"],
		[0.3, "shot", "conquest_military"],
		[0.0, "conquest", "tab Economy"],
		[0.3, "shot", "conquest_economy"],
		[0.0, "conquest", "tab Technology"],
		[0.3, "shot", "conquest_technology"],
		[0.0, "conquest", "tab Timeline"],
		[0.3, "shot", "conquest_timeline"],
		[0.0, "played", null],
		[0.0, "quit", null],
	],
	"building_scale": [
		[1.0, "building_scale", "setup"],
		[1.0, "building_scale", "House"],
		[0.8, "shot", "scale_house"],
		[0.0, "building_scale", "Barracks"],
		[0.8, "shot", "scale_barracks"],
		[0.0, "building_scale", "TownCenter"],
		[0.8, "shot", "scale_town"],
		[0.0, "building_scale", "overview"],
		[1.0, "shot", "scale_overview"],
		[0.0, "quit", null],
	],
	"fort_limit": [
		[1.0, "fort_limit", null],
		[0.0, "tab", null],
		[1.5, "shot", "fort_limit_two"],
		[0.0, "quit", null],
	],
	"bot_raid": [
		[1.0, "bot_raid", "setup"],
		[0.0, "speed", 3.0],
		[12.0, "bot_raid", "report idle near a house"],
		[0.0, "bot_raid", "march"],
		[30.0, "bot_raid", "report after the attack-move"],
		[0.0, "bot_raid", "retreat"],
		[20.0, "bot_raid", "report after the plain move"],
		[0.0, "speed", 1.0],
		[0.0, "quit", null],
	],
	"tree_scale": [
		[1.5, "tree_scale", "measure"],
		[1.0, "shot", "tree_close"],
		[0.0, "tree_scale", "edge"],
		[1.0, "shot", "tree_edge"],
		[0.0, "tab", null],
		[1.0, "shot", "tree_rts"],
		[0.0, "quit", null],
	],
	"scale_ai": [
		[0.5, "conquest", "hold_fire"],
		[0.0, "speed", 8.0],
		[300.0, "conquest", "census"],
		[0.0, "speed", 1.0],
		[0.0, "ai_report", "5 min"],
		[0.0, "enemy_town_shot", "scale_ai_town"],
		[0.0, "quit", null],
	],
	"conquest_straggler": [
		[0.5, "conquest", "hold_fire"],
		[0.0, "speed", 8.0],
		[180.0, "conquest", "census"],
		[0.0, "speed", 1.0],
		[0.0, "conquest", "strand"],
		[3.0, "conquest", "census"],
		[0.0, "tab", null],
		[1.5, "shot", "straggler_minimap"],
		[12.0, "conquest", "census"],
		[12.0, "conquest", "census"],
		[1.0, "shot", "straggler_result"],
		[0.0, "conquest", "summary"],
		[0.3, "shot", "straggler_summary"],
		[0.0, "quit", null],
	],
	"trade_monopoly": [
		[3.0, "monopoly", "posts"],
		[3.0, "monopoly", "research"],
		[1.0, "shot", "monopoly_banner"],
		[0.0, "played", null],
		[2.0, "monopoly", "report"],
		[0.0, "monopoly", "break"],
		[3.0, "monopoly", "report"],
		[12.0, "monopoly", "posts"],
		[3.0, "monopoly", "research"],
		[2.0, "monopoly", "shorten"],
		[8.0, "monopoly", "report"],
		[0.0, "win_rules", "report"],
		[1.0, "shot", "monopoly_result"],
		[0.0, "played", null],
		[0.0, "quit", null],
	],
	"stuck_hunt": [
		[6.0, "stuck_hunt", null],
		[0.0, "quit", null],
	],
	"follow_gait": [
		[3.0, "follow_gait", null],
		[0.0, "quit", null],
	],
	"stuck_probe": [
		[6.0, "stuck_probe", null],
		[0.0, "quit", null],
	],
	"climb_key": [
		[1.5, "climb_key", null],
		[0.0, "quit", null],
	],
	"batch_spawn": [
		[2.0, "batch_spawn", null],
		[0.0, "quit", null],
	],
	"leader_slide": [
		[3.0, "leader_slide", null],
		[0.0, "quit", null],
	],
	"foot_slip": [
		[3.0, "foot_slip", null],
		[0.0, "quit", null],
	],
	"foot_watch": [
		[2.0, "foot_watch", null],
		[0.0, "quit", null],
	],
	"hero_glide": [
		[3.0, "hero_glide", null],
		[0.0, "quit", null],
	],
	"nav_probe": [
		[0.5, "nav_probe", null],
		[0.0, "quit", null],
	],
	"card_audit": [
		[0.5, "card_audit", null],
		[0.0, "quit", null],
	],
	"card_effects": [
		[2.0, "card_effects", null],
		[0.0, "quit", null],
	],
	"card_mechanics": [
		[2.0, "card_mechanics", null],
		[0.0, "quit", null],
	],
	"build_chain": [
		[3.0, "build_chain", null],
		[0.0, "quit", null],
	],
	"firepit_check": [
		[3.0, "firepit_check", null],
		[0.0, "quit", null],
	],
	"start_props": [
		[3.0, "start_props", null],
		[0.0, "quit", null],
	],
	"cliff_seams": [
		[1.5, "cliff_seams", null],
		[0.0, "quit", null],
	],
	"cliff_path": [
		[2.0, "cliff_path_start", null],
		[60.0, "cliff_path_report", null],
		[0.0, "quit", null],
	],
	"plateau": [
		[1.5, "camera_shot", ["plateau_01_west", Vector3(30.0, 9.0, 40.0), Vector3(58.0, 3.5, 48.0), 55.0]],
		[0.0, "camera_shot", ["plateau_02_ramp", Vector3(40.0, 12.0, 18.0), Vector3(62.0, 3.0, 40.0), 55.0]],
		[0.0, "camera_shot", ["plateau_03_corner", Vector3(40.0, 16.0, 8.0), Vector3(62.0, 3.0, 30.0), 55.0]],
		[0.0, "quit", null],
	],
	"campaign": [
		[2.0, "campaign_report", "start"],
		[0.0, "shot", "campaign_01_start"],
		[3.0, "shot", "campaign_01b_track"],
		[4.0, "shot", "campaign_01c_track"],
		[0.0, "tab", null],
		[0.5, "shot", "campaign_02_rts"],
		[0.0, "speed", 4.0],
		[25.0, "speed", 1.0],
		[0.5, "campaign_report", "after 100 s"],
		[0.0, "shot", "campaign_03_later"],
		[0.0, "quit", null],
	],
	"stretch_check": [
		[1.0, "stretch_row", ["Musketeer", "SPCJohn", "ypArquebusier", "ypSohei", "Oprichnik", "ypMeteorHammer", "Travois", "Stagecoach"]],
		[2.0, "stretch_closeups", "idle"],
		[0.0, "stretch_move", 30.0],
		[1.5, "stretch_closeups", "moving"],
		[0.0, "quit", null],
	],
	"heroes_check": [
		[1.0, "stretch_row", ["xpAztecWarchief", "xpIroquoisWarChief", "xpLakotaWarChief", "Explorer"]],
		[2.0, "stretch_closeups", "idle"],
		[0.0, "stretch_rest", null],
		[0.3, "stretch_closeups", "rest"],
		[0.0, "stretch_move", 30.0],
		[1.5, "stretch_closeups", "moving"],
		[0.0, "tab", null],
		[2.0, "shot", "heroes_rts"],
		[0.0, "quit", null],
	],
	"feet_check": [
		[1.0, "stretch_row", ["ypMonkJapanese", "ypMonkChinese", "xpMedicineMan", "xpMedicineManAztec", "NativeVillager", "Explorer"]],
		[2.0, "stretch_closeups", "idle"],
		[0.0, "stretch_move", 30.0],
		[1.5, "stretch_closeups", "moving"],
		[0.0, "quit", null],
	],
	"edge": [
		[1.0, "sky_weather", 0],
		[0.0, "sky_hour", 11.0],
		[1.0, "edge_report", null],
		[0.0, "quit", null],
	],
	"perf": [
		[3.0, "process_census", null],
		[0.0, "perf_measure", "hero"],
		[0.0, "tab", null],
		[2.0, "perf_measure", "rts"],
		[0.0, "perf_toggle", "shadows"],
		[1.0, "perf_measure", "rts no shadows"],
		[0.0, "perf_toggle", "shadows"],
		[0.0, "perf_toggle", "props"],
		[1.0, "perf_measure", "rts no trees/props"],
		[0.0, "perf_toggle", "props"],
		[0.0, "perf_toggle", "units"],
		[1.0, "perf_measure", "rts no units"],
		[0.0, "perf_toggle", "units"],
		[0.0, "perf_toggle", "grass"],
		[1.0, "perf_measure", "rts no grass"],
		[0.0, "perf_toggle", "grass"],
		[0.0, "perf_toggle", "outskirts"],
		[1.0, "perf_measure", "rts no outskirts"],
		[0.0, "perf_toggle", "outskirts"],
		[0.0, "perf_toggle", "fog"],
		[1.0, "perf_measure", "rts no fog of war"],
		[0.0, "perf_toggle", "fog"],
		[0.0, "perf_process", "ObjectVisual"],
		[1.0, "perf_measure", "no ObjectVisual proc"],
		[0.0, "perf_process", "ObjectVisual"],
		[0.0, "perf_process", "Console"],
		[1.0, "perf_measure", "no Console proc"],
		[0.0, "perf_process", "Console"],
		[0.0, "perf_process", "Minimap"],
		[1.0, "perf_measure", "no Minimap proc"],
		[0.0, "perf_process", "Minimap"],
		[0.0, "perf_process", "HudBars"],
		[1.0, "perf_measure", "no HudBars proc"],
		[0.0, "perf_process", "HudBars"],
		[0.0, "perf_process", "Hud"],
		[1.0, "perf_measure", "no Hud proc"],
		[0.0, "perf_process", "Hud"],
		[0.0, "perf_process", "UnitVisual"],
		[1.0, "perf_measure", "no UnitVisual proc"],
		[0.0, "perf_process", "UnitVisual"],
		[0.0, "perf_process", "RtsControls"],
		[1.0, "perf_measure", "no RtsControls proc"],
		[0.0, "perf_process", "RtsControls"],
		[0.0, "perf_process", "CameraRig"],
		[1.0, "perf_measure", "no CameraRig proc"],
		[0.0, "perf_process", "CameraRig"],
		[0.0, "perf_process", "SkyCycle"],
		[1.0, "perf_measure", "no SkyCycle proc"],
		[0.0, "quit", null],
	],
	"perch": [
		[1.5, "perch_test", null],
		[0.0, "quit", null],
	],
	"stress_sim": [
		[1.0, "stress_spawn", 150],
		[0.0, "tab", null],
		[2.0, "stress_focus", null],
		[0.0, "split_toggle", "immortal"],
		[0.0, "split_toggle", "fx_cull_off"],
		[0.0, "stress_fight", null],
		[4.0, "perf_measure", "fighting A"],
		[0.0, "perf_measure", "fighting A2"],
		[0.0, "split_toggle", "simulators"],
		[0.5, "perf_measure", "no bone simulators B"],
		[0.0, "perf_measure", "no bone simulators B2"],
		[0.0, "split_toggle", "offscreen_fx"],
		[0.5, "perf_measure", "plus no off-screen fx C"],
		[0.0, "perf_measure", "plus no off-screen fx C2"],
		[0.0, "node_census", null],
		[0.0, "quit", null],
	],
	"stress_ab": [
		[0.5, "physics_rate", null],
		[1.0, "stress_spawn", 150],
		[0.0, "tab", null],
		[2.0, "stress_focus", null],
		[0.0, "split_toggle", "immortal"],
		[2.0, "perf_measure", "300 standing"],
		[0.0, "stress_fight", null],
		[4.0, "perf_measure", "300 fighting"],
		[1.0, "perf_measure", "300 fighting again"],
		[0.0, "node_census", null],
		[0.0, "quit", null],
	],
	"stress_follow": [
		[1.0, "stress_spawn", 150],
		[0.0, "tab", null],
		[2.0, "stress_focus", null],
		[0.0, "split_toggle", "immortal"],
		[2.0, "perf_measure", "300 standing"],
		[0.0, "stress_follow", "form"],
		[4.0, "perf_measure", "following, leader still"],
		[0.0, "stress_follow", "walk"],
		[1.5, "perf_measure", "following, leader walks"],
		[0.0, "perf_measure", "following, walks again"],
		[0.0, "stress_follow", "report"],
		[0.0, "stress_fight", null],
		[2.0, "perf_measure", "one waypoint"],
		[0.0, "quit", null],
	],
	"stress_rate": [
		[1.0, "stress_spawn", 150],
		[0.0, "tab", null],
		[2.0, "stress_focus", null],
		[0.0, "split_toggle", "immortal"],
		[0.0, "stress_fight", null],
		[12.0, "perf_measure", "fighting"],
		[0.0, "stress_toggle", "avoid"],
		[0.5, "perf_measure", "no avoidance"],
		[0.0, "stress_toggle", "avoid"],
		[0.5, "perf_measure", "fighting again"],
		[0.0, "split_toggle", "simulators"],
		[0.5, "perf_measure", "no bone simulators"],
		[0.0, "perf_measure", "no bone simulators 2"],
		[0.0, "stress_global", "fx"],
		[2.0, "perf_measure", "and no shot effects"],
		[0.0, "stress_global", "fx"],
		[0.0, "split_toggle", "bars"],
		[0.5, "perf_measure", "and no health bars"],
		[0.0, "split_toggle", "bars"],
		[0.0, "perf_process", "Minimap"],
		[0.0, "perf_toggle", "fog"],
		[0.5, "perf_measure", "and no minimap, fog"],
		[0.0, "node_census", null],
		[0.0, "quit", null],
	],
	"stress_static": [
		[1.0, "stress_spawn", 150],
		[0.0, "tab", null],
		[2.0, "stress_focus", null],
		[3.0, "perf_measure", "standing"],
		[0.0, "stress_toggle", "anim"],
		[0.7, "perf_measure", "no animation trees"],
		[0.0, "stress_toggle", "anim"],
		[0.0, "stress_toggle", "process"],
		[0.7, "perf_measure", "no UnitVisual process"],
		[0.0, "stress_toggle", "process"],
		[0.0, "stress_toggle", "hide"],
		[0.7, "perf_measure", "units hidden"],
		[0.0, "stress_toggle", "hide"],
		[0.0, "split_toggle", "bars"],
		[0.7, "perf_measure", "no health bars"],
		[0.0, "split_toggle", "bars"],
		[0.0, "perf_process", "Minimap"],
		[0.7, "perf_measure", "no Minimap"],
		[0.0, "perf_process", "Minimap"],
		[0.0, "perf_toggle", "fog"],
		[0.7, "perf_measure", "no fog of war"],
		[0.0, "perf_toggle", "fog"],
		[0.0, "perf_process", "Hud"],
		[0.7, "perf_measure", "no Hud"],
		[0.0, "perf_process", "Hud"],
		[0.0, "perf_process", "Unit"],
		[0.7, "perf_measure", "no Unit process"],
		[0.0, "perf_process", "Unit"],
		[0.0, "perf_toggle", "props"],
		[0.7, "perf_measure", "no props"],
		[0.0, "perf_toggle", "props"],
		[0.0, "stress_toggle", "physics"],
		[0.7, "perf_measure", "no unit physics"],
		[0.0, "stress_toggle", "physics"],
		[0.7, "perf_measure", "standing again"],
		[0.0, "quit", null],
	],
	"stress_march": [
		[1.0, "stress_spawn", 150],
		[0.0, "tab", null],
		[2.0, "stress_focus", null],
		[0.0, "split_toggle", "immortal"],
		[0.0, "stress_march", 130.0],
		[3.0, "perf_measure", "marching"],
		[0.0, "stress_toggle", "hide"],
		[0.3, "perf_measure", "units hidden"],
		[0.0, "stress_toggle", "hide"],
		[0.0, "stress_toggle", "anim"],
		[0.3, "perf_measure", "no animation trees"],
		[0.0, "stress_toggle", "anim"],
		[0.3, "perf_measure", "marching again"],
		[0.0, "stress_toggle", "avoid"],
		[0.3, "perf_measure", "no avoidance"],
		[0.0, "stress_toggle", "avoid"],
		[0.0, "split_toggle", "bars"],
		[0.3, "perf_measure", "no health bars"],
		[0.0, "split_toggle", "bars"],
		[0.0, "perf_process", "Minimap"],
		[0.0, "perf_toggle", "fog"],
		[0.3, "perf_measure", "no minimap, fog"],
		[0.0, "perf_process", "Minimap"],
		[0.0, "perf_toggle", "fog"],
		[0.3, "perf_measure", "marching end"],
		[0.0, "quit", null],
	],
	"fog_spans": [
		[1.0, "stress_spawn", 150],
		[2.0, "fog_spans", null],
		[0.0, "stress_fight", null],
		[4.0, "fog_spans", null],
		[0.0, "quit", null],
	],
	"stress_hero": [
		[1.5, "stress_hero", 200],
		[4.0, "perf_measure", "hero still, squad formed"],
		[0.0, "stress_hero_walk", Vector2(0, -1)],
		[1.5, "perf_measure", "hero walks, squad follows"],
		[0.0, "perf_measure", "hero walks, again"],
		[0.0, "stress_hero_walk", Vector2.ZERO],
		[2.0, "perf_measure", "hero stopped"],
		[0.0, "quit", null],
	],
	"stress_split": [
		[1.0, "stress_spawn", 150],
		[0.0, "tab", null],
		[2.0, "stress_focus", null],
		[0.0, "split_toggle", "immortal"],
		[0.0, "stress_fight", null],
		[3.0, "perf_measure", "base fighting"],
		[0.0, "split_toggle", "sounds"],
		[0.5, "perf_measure", "no unit sounds process"],
		[0.0, "split_toggle", "sounds"],
		[0.0, "split_toggle", "bars"],
		[0.5, "perf_measure", "no health bars"],
		[0.0, "split_toggle", "bars"],
		[0.5, "perf_measure", "base again"],
		[0.0, "split_toggle", "holders"],
		[0.5, "perf_measure", "hidden holders removed"],
		[0.0, "split_toggle", "tree"],
		[0.5, "perf_measure", "no tree advance"],
		[0.0, "split_toggle", "tree"],
		[0.0, "split_toggle", "shadows"],
		[0.5, "perf_measure", "no unit shadows"],
		[0.0, "split_toggle", "shadows"],
		[0.0, "split_toggle", "physicsrate"],
		[1.0, "perf_measure", "physics 30 Hz"],
		[0.0, "split_toggle", "physicsrate"],
		[1.0, "perf_measure", "base end"],
		[0.0, "quit", null],
	],
	"stress300": [
		[1.0, "stress_spawn", 150],
		[0.0, "tab", null],
		[2.0, "stress_focus", null],
		[1.0, "perf_measure", "300 units standing (RTS)"],
		[0.0, "stress_toggle", "anim"],
		[1.0, "perf_measure", "no animation trees"],
		[0.0, "stress_toggle", "anim"],
		[0.0, "stress_toggle", "avoid"],
		[1.0, "perf_measure", "no avoidance"],
		[0.0, "stress_toggle", "avoid"],
		[0.0, "stress_toggle", "hide"],
		[1.0, "perf_measure", "units hidden"],
		[0.0, "stress_toggle", "hide"],
		[0.0, "stress_toggle", "physics"],
		[1.0, "perf_measure", "no unit physics"],
		[0.0, "stress_toggle", "physics"],
		[0.0, "stress_toggle", "process"],
		[1.0, "perf_measure", "no unit visual process"],
		[0.0, "stress_toggle", "process"],
		[0.0, "stress_toggle", "aggro"],
		[1.0, "perf_measure", "no enemy scan"],
		[0.0, "stress_toggle", "aggro"],
		[0.0, "stress_toggle", "ai"],
		[1.0, "perf_measure", "no AI controller"],
		[0.0, "stress_toggle", "ai"],
		[0.0, "stress_fight", null],
		[4.0, "perf_measure", "300 units fighting (RTS)"],
		[0.0, "stress_global", "fx"],
		[1.0, "perf_measure", "fighting, no shot effects"],
		[0.0, "stress_global", "fx"],
		[0.0, "stress_toggle", "anim"],
		[1.0, "perf_measure", "fighting, no animation"],
		[0.0, "stress_toggle", "anim"],
		[0.0, "stress_toggle", "physics"],
		[1.0, "perf_measure", "fighting, no unit physics"],
		[0.0, "stress_toggle", "physics"],
		[0.0, "stress_toggle", "avoid"],
		[1.0, "perf_measure", "fighting, no avoidance"],
		[0.0, "stress_toggle", "avoid"],
		[0.0, "shot", "stress300_rts"],
		[0.0, "tab", null],
		[1.5, "perf_measure", "300 units fighting (3rd person)"],
		[0.0, "quit", null],
	],
	"ai_dance": [
		[1.0, "speed", 8.0],
		[420.0, "ai_dance_report", null],
		[0.0, "speed", 1.0],
		[0.0, "quit", null],
	],
	"hero_powers": [
		[1.5, "hero_powers_test", null],
		[0.0, "quit", null],
	],
	"gather_point": [
		[1.5, "gather_point_test", null],
		[0.0, "quit", null],
	],
	"m9_natives": [
		[1.5, "m9_natives", null],
		[0.0, "quit", null],
	],
	"m9_map": [
		[2.0, "m9_map", null],
		[0.0, "quit", null],
	],
	"m9_modes": [
		[1.5, "m9_modes", null],
		[0.0, "quit", null],
	],
	"m9_wonders": [
		[1.5, "m9_wonders", null],
		[0.0, "quit", null],
	],
	"revolution": [
		[1.5, "revolution_test", null],
		[0.5, "shot", "revolution_banner"],
		[0.0, "played", null],
		[0.0, "quit", null],
	],
	"asian": [
		[1.5, "asian_test", null],
		[0.0, "quit", null],
	],
	"round4": [
		[1.5, "round4_test", null],
		[0.0, "quit", null],
	],
	"perch_upgrade": [
		[1.5, "perch_upgrade", null],
		[0.0, "quit", null],
	],
	"route_ends": [
		[1.5, "tab", null],
		[0.5, "route_end_shot", ["route_ends_01_dirt", 0]],
		[0.0, "train_setup", 1],
		[0.5, "route_end_shot", ["route_ends_02_stone", 0]],
		[0.0, "train_setup", 2],
		[0.5, "route_end_shot", ["route_ends_03_rail_start", 0]],
		[0.0, "route_end_shot", ["route_ends_04_rail_finish", 1]],
		[0.0, "route_end_shot", ["route_ends_05_rail_close", 2]],
		[0.0, "quit", null],
	],
	"trainline": [
		[1.5, "tab", null],
		[0.0, "train_setup", null],
		[0.5, "train_report", "start"],
		[0.0, "train_shot", ["train_01_engine", "engine"]],
		[0.0, "train_shot", ["train_02_side", "side"]],
		[0.0, "train_shot", ["train_03_curve", "curve"]],
		[0.0, "train_shot", ["train_04_overview", "overview"]],
		[0.0, "speed", 10.0],
		[6.0, "speed", 1.0],
		[0.3, "train_report", "later"],
		[0.0, "train_shot", ["train_05_later", "engine"]],
		[0.0, "train_shot", ["train_06_rear", "rear"]],
		[0.0, "train_shot", ["train_07_bogie", "bogie"]],
		[0.0, "train_shot", ["train_08_coal", "coal"]],
		[0.0, "quit", null],
	],
	"coachline": [
		[1.5, "tab", null],
		[0.0, "train_setup", 1],
		[0.5, "train_report", "coach"],
		[0.0, "coach_probe", null],
		[0.0, "train_shot", ["coach_01", "engine"]],
		[0.0, "train_shot", ["coach_02", "side"]],
		[0.0, "quit", null],
	],
	"settler_wagon": [
		[1.0, "wagon_row", ["SettlerWagon"]],
		[2.0, "camera_shot", ["settler_wagon_01_idle", Vector3(-4, 3, -17), Vector3(0, 1, -22), 50.0]],
		[0.0, "wagon_state", "idle"],
		[0.0, "wagon_walk", 4.0],
		[1.5, "wagon_state", "walk"],
		[0.0, "wagon_follow_shot", "settler_wagon_03_walk"],
		[0.0, "wagon_work", "GatherChop"],
		[0.6, "wagon_state", "work"],
		[0.0, "wagon_follow_shot", "settler_wagon_02_work"],
		[0.0, "quit", null],
	],
	"wagons": [
		[1.0, "wagon_row", ["CoveredWagon", "FortWagon", "OutpostWagon", "FactoryWagon", "WarWagon", "SettlerWagon", "Falconet"]],
		[2.0, "camera_shot", ["wagons_01_side", Vector3(-14, 5, -12), Vector3(0, 1, -22), 60.0]],
		[0.0, "camera_shot", ["wagons_02_front", Vector3(0, 5, -8), Vector3(0, 1, -22), 60.0]],
		[0.0, "camera_shot", ["wagons_03_left", Vector3(-17, 2.5, -19), Vector3(-15, 1, -22), 55.0]],
		[0.0, "camera_shot", ["wagons_04_right", Vector3(13, 2.5, -18.5), Vector3(15, 1, -22), 55.0]],
		[0.0, "camera_shot", ["wagons_05_through_fort", Vector3(-19.5, 0.7, -20.5), Vector3(-12, 0.8, -22.5), 45.0]],
		[0.0, "camera_shot", ["wagons_06_through_covered", Vector3(-25.5, 0.7, -20.5), Vector3(-18, 0.8, -22.5), 45.0]],
		[0.0, "camera_shot", ["wagons_07_through_falconet", Vector3(10.5, 0.7, -20.0), Vector3(18, 0.6, -22.0), 45.0]],
		[0.0, "cavalry_move", 30.0],
		[2.0, "camera_shot", ["wagons_08_driving", Vector3(-32, 4, -36), Vector3(-10, 1.2, -36), 55.0]],
		[0.0, "quit", null],
	],
	"skirmishers": [
		[1.0, "wagon_row", ["Skirmisher", "Cacadore"]],
		[2.0, "camera_shot", ["skirmishers_01", Vector3(0, 2.5, -15), Vector3(0, 1.0, -22), 50.0]],
		[0.0, "duel", ["Skirmisher", 3, "Musketeer", 3]],
		[4.0, "camera_shot", ["skirmishers_02_fight", Vector3(30, 5, -4), Vector3(28, 1.5, -14), 55.0]],
		[3.0, "duel_report", null],
		[0.0, "quit", null],
	],
	"spawn_probe": [
		[1.0, "spawn_probe", [["Priest", Vector3(-4, 0, -18), true], ["Priest", Vector3(-40, 0, 10), false], ["Surgeon", Vector3(-30, 0, -10), true], ["Missionary", Vector3(-10, 0, 5), true], ["Imam", Vector3(10, 0, 5), true]]],
		[0.0, "heal_y", "0"],
		[0.05, "heal_y", "0.05"],
		[0.3, "heal_y", "0.35"],
		[0.0, "quit", null],
	],
	"healing_bare": [
		[1.0, "heal_setup", "no_hospital"],
		[0.0, "heal_y", "0"],
		[0.05, "heal_y", "0.05"],
		[0.3, "heal_y", "0.35"],
		[0.0, "quit", null],
	],
	"healing": [
		[1.0, "heal_setup", null],
		[0.0, "heal_y", "0"],
		[0.05, "heal_y", "0.05"],
		[0.3, "heal_y", "0.35"],
		[0.5, "heal_report", "start"],
		[3.0, "camera_shot", ["healing_01", Vector3(-4, 4, -12), Vector3(-2, 1.0, -22), 55.0]],
		[3.0, "heal_report", "after 6 s"],
		[6.0, "heal_report", "after 12 s"],
		[0.0, "quit", null],
	],
	"market": [
		[1.0, "tab", null],
		[0.5, "market_setup", null],
		[0.5, "market_trades", ["Food", true, 3]],
		[0.0, "market_trades", ["Wood", false, 2]],
		[0.0, "market_card", "HCAdvancedMarket"],
		[0.5, "market_trades", ["Food", true, 1]],
		[0.0, "market_shot", "market_01_console"],
		[30.0, "market_report", "after 30 s"],
		[0.0, "factory_test", null],
		[10.0, "factory_report", "wood for 10 s"],
		[0.0, "factory_choose", "Food"],
		[10.0, "factory_report", "food for 10 s"],
		[0.0, "quit", null],
	],
	"livestock": [
		[1.0, "herd_setup", null],
		[1.5, "herd_report", "start"],
		[0.0, "speed", 5.0],
		[70.0, "speed", 1.0],
		[0.5, "herd_report", "after 70 s"],
		[0.0, "herd_shot", "livestock_01"],
		[0.0, "herd_gather", null],
		[0.0, "speed", 5.0],
		[40.0, "speed", 1.0],
		[0.5, "herd_report", "after 40 s of gathering"],
		[0.0, "quit", null],
	],
	"start_units": [
		[1.0, "start_report", "start"],
		[0.0, "start_gather", null],
		[0.0, "camera_shot", ["start_01_town", Vector3(-14, 14, 22), Vector3(0, 0, 0), 55.0]],
		[20.0, "start_report", "after 20 s of crate gathering"],
		[0.0, "quit", null],
	],
	"walls": [
		[1.0, "tab", null],
		[0.5, "wall_lay", null],
		[0.0, "speed", 8.0],
		[60.0, "speed", 1.0],
		[0.5, "wall_report", null],
		[0.0, "wall_shot", "walls_01"],
		[0.0, "quit", null],
	],
	"ai_levels": [
		[1.0, "speed", 8.0],
		[180.0, "bot_report", "3 min"],
		[180.0, "bot_report", "6 min"],
		[180.0, "bot_report", "9 min"],
		[0.0, "speed", 1.0],
		[0.0, "bot_retreat_check", null],
		[0.0, "quit", null],
	],
	"natives": [
		[1.5, "tab", null],
		[0.5, "native_report", "start"],
		[0.0, "native_shot", "natives_01"],
		[12.0, "native_report", "after 12 s"],
		[0.0, "native_shot", "natives_02"],
		[0.0, "quit", null],
	],
	"credits": [
		[1.0, "credits", "roll"],
		[1.0, "shot", "credits_01_start"],
		[9.0, "shot", "credits_02_rolling"],
		[0.0, "credits", "help"],
		[0.5, "shot", "credits_03_help"],
		[0.0, "credits", "close"],
		[0.0, "quit", null],
	],
	"wonders": [
		[1.0, "wonder_test", null],
		[0.0, "speed", 8.0],
		[40.0, "speed", 1.0],
		[0.5, "wonder_report", null],
		[0.0, "quit", null],
	],
	"building_ages": [
		[1.0, "age_buildings", null],
		[2.0, "age_buildings_report", "discovery"],
		[0.0, "age_buildings_shot", "ages_1_discovery"],
		[0.0, "tech_age", 1],
		[1.0, "age_buildings_report", "colonial"],
		[0.0, "age_buildings_shot", "ages_2_colonial"],
		[0.0, "tech_age", 2],
		[1.0, "age_buildings_report", "fortress"],
		[0.0, "tech_age", 3],
		[1.0, "age_buildings_report", "industrial"],
		[0.0, "age_buildings_shot", "ages_3_industrial"],
		[0.0, "quit", null],
	],
	"cavalry": [
		[1.0, "cavalry_row", null],
		[2.5, "cavalry_report", "idle"],
		[0.0, "rider_probe", ["Cuirassier", "Hussar", "OutlawRider"]],
		[0.0, "camera_shot", ["cavalry_01_front", Vector3(0, 7, -6), Vector3(0, 1.5, -28), 65.0]],
		[0.0, "camera_shot", ["cavalry_02_close", Vector3(-9, 3.2, -15), Vector3(-6, 2.0, -22), 55.0]],
		[0.0, "camera_shot", ["cavalry_03_close", Vector3(9, 3.2, -15), Vector3(6, 2.0, -22), 55.0]],
		[0.0, "cavalry_move", 40.0],
		[1.6, "cavalry_report", "moving"],
		[0.0, "camera_shot", ["cavalry_04_moving", Vector3(-30, 6, -40), Vector3(0, 1.5, -40), 60.0]],
		[0.0, "cavalry_voices", null],
		[0.0, "duel", ["Hussar", 3, "Musketeer", 3]],
		[2.5, "camera_shot", ["cavalry_05_melee", Vector3(30, 5, -4), Vector3(28, 1.5, -14), 55.0]],
		[2.0, "duel_report", null],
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
	"squad_retaliate": [
		[1.5, "squad_retaliate_test", null],
		[0.0, "quit", null],
	],
}

const KNOCKOUT_SPOT := Vector3(20.0, 0.0, -40.0)
const FACTION_TEST := preload("res://scripts/dev/faction_test.gd")
const FACTORY_MODES := {"Food": "Food", "Wood": "Wood", "Gold": "Normal"}

var main: Node = null
var out_dir := ""
var scenario := ""
var _clock: FrameClock = null
const STRESS_SETTLE_TICKS := 1500


class FrameClock:
	extends Node
	var idle_from := 0
	var tick_from := 0
	var idle_usec := 0
	var tick_usec := 0
	var ticks := 0
	var tail: Node = null
	var mark := 0
	var mark_kind := ""
	var gaps := {}
	var peaks := {}

	func _init() -> void:
		process_priority = -100000
		process_physics_priority = -100000
		tail = FrameTail.new()
		(tail as FrameTail).clock = self
		RenderingServer.frame_pre_draw.connect(stamp.bind("draw"))
		RenderingServer.frame_post_draw.connect(stamp.bind("after draw"))

	func stamp(kind: String) -> void:
		var now := Time.get_ticks_usec()
		if mark_kind != "":
			var key := "%s > %s" % [mark_kind, kind]
			gaps[key] = gaps.get(key, 0) + now - mark
			peaks[key] = maxi(peaks.get(key, 0), now - mark)
		mark = now
		mark_kind = kind

	func _process(_delta: float) -> void:
		idle_from = Time.get_ticks_usec()
		stamp("process")

	func _physics_process(_delta: float) -> void:
		tick_from = Time.get_ticks_usec()
		stamp("physics")

	func reset() -> void:
		idle_usec = 0
		tick_usec = 0
		ticks = 0
		gaps.clear()
		peaks.clear()


class FrameTail:
	extends Node
	var clock: FrameClock = null

	func _init() -> void:
		process_priority = 100000
		process_physics_priority = 100000

	func _process(_delta: float) -> void:
		clock.idle_usec += Time.get_ticks_usec() - clock.idle_from
		clock.stamp("process end")

	func _physics_process(_delta: float) -> void:
		clock.tick_usec += Time.get_ticks_usec() - clock.tick_from
		clock.ticks += 1
		clock.stamp("physics end")


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if not scenario in ["m6", "ai_navy", "music_watch", "ai_techs", "ai_levels", "campaign", "ai_dance", "conquest", "conquest_straggler", "scale_ai", "hybrid_bot"]:
		for bot: EnemyAI in main.bots:
			bot.set_physics_process(false)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run()


var _credits: CreditsScreen = null
var _cliff_tile := Vector2i(-1, -1)
var _stretch: Array[Unit] = []


func _run() -> void:
	var steps: Array = SCENARIOS.get(scenario if scenario != "" else "m1", SCENARIOS["m1"])
	for step: Array in steps:
		if step[0] > 0.0:
			await get_tree().create_timer(step[0]).timeout
		match step[1]:
			"shot":
				await _shot(step[2])
			"faction":
				await FACTION_TEST.run(self, str(step[2]))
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
				print("AUTOTEST sounds played: %s; music '%s'" % [", ".join(names.map(func(key: String) -> String: return "%s x%d" % [key, Sfx.played[key]])), Music.current_title])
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
			"spawn_named":
				var wanted: Array = step[2]
				var names: Array[String] = []
				for name: String in wanted:
					if not AssetCache.unit(name).is_empty():
						names.append(name)
				for index in names.size():
					var at := Vector3(30.0 + (index - (names.size() - 1) * 0.5) * 2.2, 0, -14)
					var unit: Unit = main.spawn(names[index], at, {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
					unit.rotation.y = 0.0
					var ai := AIController.new()
					unit.set_controller(ai)
					ai.command(Command.hold(Vector3(0, 0, 1)))
				print("AUTOTEST units lined up: %s" % ", ".join(names))
			"age_buildings":
				var me: int = GameConfig.LOCAL_PLAYER
				var names: Array[String] = ["TownCenter"]
				for entry: Dictionary in Economy.civ_entry(me).get("buildings", []):
					var name := str(entry.get("name", ""))
					if name == "" or names.has(name) or AssetCache.unit(name).is_empty() or name == "Dock" or name.begins_with("Wall"):
						continue
					var techs := {}
					for variant: Dictionary in AssetCache.unit(name).get("body", []):
						techs[str(variant.get("when", {}).get("Tech", "none"))] = true
					if techs.size() > 1:
						names.append(name)
				_age_buildings.clear()
				_age_center = _dry_grid_center(names.size())
				var rows := ceili(float(names.size()) / AGE_GRID_COLUMNS)
				var half_width := (AGE_GRID_COLUMNS * 0.5 + 0.5) * AGE_GRID_STEP
				var cleared := 0
				for group: String in ["resources", "props"]:
					for node in get_tree().get_nodes_in_group(group):
						var spot := (node as Node3D).global_position if node is Node3D else Vector3.INF
						if absf(spot.x - _age_center.x) < half_width and spot.z < _age_center.z + AGE_GRID_STEP * 2.5 and spot.z > _age_center.z - (rows + 0.5) * AGE_GRID_STEP:
							node.queue_free()
							cleared += 1
				print("AUTOTEST age buildings: grid at %s, %d trees and props cleared" % [str(_age_center), cleared])
				for index in names.size():
					var at := _age_center + Vector3((index % AGE_GRID_COLUMNS - (AGE_GRID_COLUMNS - 1) * 0.5) * AGE_GRID_STEP, 0.0, -float(index / AGE_GRID_COLUMNS) * AGE_GRID_STEP)
					var building: Building = main.place_building(names[index], at, me, true, PI)
					if building:
						_age_buildings.append(building)
				print("AUTOTEST age buildings for %s: %s" % [Techs.civ_of(me), ", ".join(names)])
			"age_buildings_report":
				var lines: Array[String] = []
				for building: Building in _age_buildings:
					if is_instance_valid(building):
						lines.append("%s=%s" % [building.unit_name, building.visual.model_file.get_file().get_basename()])
				print("AUTOTEST age buildings %s (%s, tech %s): %s" % [step[2], Techs.civ_of(GameConfig.LOCAL_PLAYER),
					Techs.visual_tech(GameConfig.LOCAL_PLAYER, "TownCenter"), ", ".join(lines)])
			"age_buildings_shot":
				var rows := ceili(float(_age_buildings.size()) / AGE_GRID_COLUMNS)
				var middle := _age_center - Vector3(0.0, 0.0, (rows - 1) * AGE_GRID_STEP * 0.5)
				middle.y = WorldMap.height(middle.x, middle.z)
				var label := "%s_%s" % [step[2], Techs.civ_of(GameConfig.LOCAL_PLAYER)]
				await _camera_shot(label, middle + Vector3(0.0, rows * AGE_GRID_STEP * 0.55 + 12.0, rows * AGE_GRID_STEP * 0.5 + 26.0), middle, 60.0)
				if not _age_buildings.is_empty():
					var town: Building = _age_buildings[0]
					await _camera_shot(label + "_tc", town.global_position + Vector3(9.0, 9.0, 16.0), town.global_position + Vector3.UP * 3.0, 55.0)
			"market_setup":
				var me: int = GameConfig.LOCAL_PLAYER
				var market: Building = main.place_building("Market", main.town_center.global_position + Vector3(14, 0, 6), me, true)
				Economy.add(me, "Gold", 2000.0)
				Economy.add(me, "Wood", 1000.0)
				print("AUTOTEST market placed %s; food %d wood %d coin %d; prices food buy %d sell %d, wood buy %d sell %d; without a market: '%s'" % [market != null,
					Economy.amount(me, "Food"), Economy.amount(me, "Wood"), Economy.amount(me, "Gold"), Economy.market_buy_cost(me, "Food"), Economy.market_sell_gain(me, "Food"),
					Economy.market_buy_cost(me, "Wood"), Economy.market_sell_gain(me, "Wood"), Economy.market_trade(9, "Food", true)])
				main.rts.selected_building = market
			"market_trades":
				var me: int = GameConfig.LOCAL_PLAYER
				var kind := str(step[2][0])
				var lines: Array[String] = []
				for index in int(step[2][2]):
					var before := Economy.amount(me, "Gold")
					var problem := Economy.market_trade(me, kind, bool(step[2][1]))
					lines.append("%s %s coin %+d -> price %.1f" % ["buy" if step[2][1] else "sell", "ok" if problem == "" else problem, Economy.amount(me, "Gold") - before, Economy.market_price(me, kind)])
				print("AUTOTEST market %s: %s; now buy %d sell %d" % [kind, ", ".join(lines), Economy.market_buy_cost(me, kind), Economy.market_sell_gain(me, kind)])
			"market_card":
				Techs.activate(GameConfig.LOCAL_PLAYER, str(step[2]))
				await get_tree().physics_frame
				print("AUTOTEST market card %s: buy factor %.2f sell factor %.2f" % [step[2], Techs.market_factor(GameConfig.LOCAL_PLAYER, "BuyFactor"), Techs.market_factor(GameConfig.LOCAL_PLAYER, "SellFactor")])
			"market_report":
				var me: int = GameConfig.LOCAL_PLAYER
				print("AUTOTEST market %s: food price %.1f wood price %.1f" % [step[2], Economy.market_price(me, "Food"), Economy.market_price(me, "Wood")])
			"bot_report":
				var bot: EnemyAI = main.enemy_ai
				if bot:
					var known_names: Array = bot._known_structures().map(func(b: Building) -> String: return b.unit_name)
					print("AUTOTEST bot %s (%s): settlers %d/%d, army %d, waves %d, retreats %d, known %s, scouted %d, scout %s, handicap %.2f; your TC %d/%d" % [step[2],
						MatchSetup.DIFFICULTIES[bot.difficulty], bot.settlers().size(), bot.settler_target, bot.army().size(), bot.waves, bot.retreats, str(known_names.slice(0, 6)),
						bot.scouted.size(), bot._scout.unit_name if is_instance_valid(bot._scout) else "-", Economy.speed_factor(bot.player), main.town_center.hp, main.town_center.max_hp])
			"bot_retreat_check":
				var bot: EnemyAI = main.enemy_ai
				var soldiers: Array = bot.army()
				for index in 3:
					var extra: Unit = main.spawn("Musketeer", bot.home_building().global_position + Vector3(index * 2.0, 0, 12), {"Civ": "french"}, bot.player)
					extra.set_controller(AIController.new())
					soldiers.append(extra)
				bot.attacking = true
				bot._wave_units = soldiers.duplicate()
				bot._wave_start_hp = 0.0
				for unit: Unit in soldiers:
					bot._wave_start_hp += unit.hp
				var before := bot.retreats
				for index in soldiers.size():
					if index % 3 != 0:
						(soldiers[index] as Unit).take_damage(100000.0, "Siege", null)
				await get_tree().physics_frame
				bot._command_army(bot.army(), bot.home_building())
				print("AUTOTEST bot retreat: wave of %d, %d left, retreats %d -> %d, attacking %s" % [soldiers.size(), bot.army().size(), before, bot.retreats, bot.attacking])
			"native_report":
				var lines: Array[String] = []
				for node in get_tree().get_nodes_in_group("props"):
					if not String(node.name).begins_with("SM"):
						continue
					var visual := node.get_node_or_null("Visual") as ObjectVisual
					if visual == null:
						continue
					var playing: String = String(visual.animator.current_animation) if visual.animator else "-"
					lines.append("%s %s (mode %d)" % [node.name, playing, visual._mode])
				print("AUTOTEST natives %s: %d settlement members: %s" % [step[2], lines.size(), ", ".join(lines.slice(0, 8))])
			"credits":
				match str(step[2]):
					"roll":
						_credits = CreditsScreen.new()
						main.add_child(_credits)
						print("AUTOTEST credits: notice %d characters, %d roll lines" % [CreditsScreen.notice_text().length(), _credits.get_child_count()])
					"help":
						_credits.show_help()
					"close":
						_credits.close()
						await get_tree().process_frame
						print("AUTOTEST credits closed: %s" % [not is_instance_valid(_credits)])
			"native_shot":
				var taken := 0
				for node in get_tree().get_nodes_in_group("props"):
					if not String(node.name).begins_with("SM") or taken >= 3:
						continue
					var holder := node as Node3D
					var front := -holder.global_basis.z
					var at := holder.global_position + Vector3.UP * 0.8
					await _camera_shot("%s_%d" % [step[2], taken], at + front * 3.2 + Vector3.UP * 1.2, at, 50.0)
					taken += 1
			"wonder_test":
				var me: int = GameConfig.LOCAL_PLAYER
				Economy.add(me, "Food", 3000.0)
				Economy.add(me, "Wood", 3000.0)
				Economy.add(me, "Gold", 3000.0)
				var offered := Economy.buildings_for(me).filter(func(name: String) -> bool: return Economy.wonder_age(name) >= 0)
				var problem := Economy.age_up_problem(me)
				var wonder: String = offered[0] if not offered.is_empty() else ""
				var spot: Variant = Placement.find_spot(main, wonder, main.town_center.global_position, 0.0, me, 14.0, 60.0, RandomNumberGenerator.new()) if wonder != "" else null
				var placed: Building = main.place_building(wonder, spot, me, false, 0.0) if spot != null else null
				var builders := 0
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if placed and unit and unit.player == me and unit.can_build():
						(unit.controller as AIController).command(Command.build(placed))
						builders += 1
				_wonder_offered = offered.size()
				print("AUTOTEST wonders (%s): offered %s, age-up at the TC '%s', placed %s, builders %d" % [Techs.civ_of(me), str(offered), problem, wonder if placed else "-", builders])
			"wonder_report":
				var me: int = GameConfig.LOCAL_PLAYER
				var after := Economy.buildings_for(me).filter(func(name: String) -> bool: return Economy.wonder_age(name) >= 0)
				print("AUTOTEST wonders after building: age %s, wonders offered now %s (was %d)" % [Economy.age_name(me), str(after), _wonder_offered])
			"wall_lay":
				var me: int = GameConfig.LOCAL_PLAYER
				Economy.add(me, "Wood", 500.0)
				var town: Vector3 = main.town_center.global_position
				_wall_from = town + Vector3(-15, 0, 14)
				_wall_to = town + Vector3(15, 0, 20)
				var placer: BuildPlacer = main.session.placer
				placer.begin("WallStraight5")
				placer.update(_wall_from, 0.0)
				placer.confirm([])
				placer.update(_wall_to, 0.0)
				var names: Array = placer.wall_pieces.map(func(piece: Dictionary) -> String: return "%s%s" % [piece["name"].trim_prefix("Wall"), "" if piece["valid"] else "(x)"])
				var price: Dictionary = placer.cost()
				var builders: Array = []
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.player == me and unit.can_build() and builders.size() < 4:
						builders.append(unit)
				var wood_before := Economy.amount(me, "Wood")
				var first: Building = placer.confirm(builders)
				print("AUTOTEST walls: wall mode %s, %d pieces %s, cost %s, valid %s ('%s'), placed %s, wood %+d, builders %d" % [placer.wall_mode or first != null, names.size(), str(names),
					str(price), placer.valid, placer.reason, first != null, Economy.amount(me, "Wood") - wood_before, builders.size()])
			"wall_report":
				var counts := {}
				var finished := 0
				for node in get_tree().get_nodes_in_group("buildings"):
					var building := node as Building
					if building and Placement.is_wall(building.unit_name):
						counts[building.unit_name] = int(counts.get(building.unit_name, 0)) + 1
						if building.is_complete():
							finished += 1
				print("AUTOTEST walls built: %s, %d finished" % [str(counts), finished])
			"wall_shot":
				var middle := (_wall_from + _wall_to) * 0.5
				middle.y = WorldMap.height(middle.x, middle.z)
				await _camera_shot(str(step[2]), middle + Vector3(-6, 9, 16), middle, 55.0)
			"start_report":
				var me: int = GameConfig.LOCAL_PLAYER
				var names := {}
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.player == me:
						names[unit.unit_name] = int(names.get(unit.unit_name, 0)) + 1
				var crates: Array[String] = []
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.types.has("AbstractResourceCrate") and site.global_position.distance_to(main.town_center.global_position) < 20.0:
						crates.append("%s %.0f" % [site.unit_name, site.amount])
				if step[2] == "start":
					main.hero.take_damage(200.0, "Ranged", null)
					_hero_hp = main.hero.hp
				print("AUTOTEST start %s (%s): units %s; crates %s; food %d wood %d coin %d; hero hp %d (was %d), regen %.2f after %.1f s" % [step[2], Techs.civ_of(me), str(names),
					str(crates), Economy.amount(me, "Food"), Economy.amount(me, "Wood"), Economy.amount(me, "Gold"), main.hero.hp, _hero_hp, main.hero.regen_rate, main.hero.regen_idle])
			"start_gather":
				var me: int = GameConfig.LOCAL_PLAYER
				var crates: Array[ResourceSite] = []
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.types.has("AbstractResourceCrate") and site.global_position.distance_to(main.town_center.global_position) < 20.0:
						crates.append(site)
				var index := 0
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.player == me and unit.can_gather() and not crates.is_empty():
						(unit.controller as AIController).command(Command.gather(crates[index % crates.size()]))
						index += 1
			"herd_setup":
				var me: int = GameConfig.LOCAL_PLAYER
				var town: Vector3 = main.town_center.global_position
				_pen = main.place_building("LivestockPen", town + Vector3(-14, 0, 12), me, true)
				_herds.clear()
				var wild: ResourceSite = main.place_resource("Sheep", town + Vector3(20, 0, 20))
				_herds.append(wild)
				var far_away: ResourceSite = main.place_resource("Cow", town + Vector3(90, 0, -60))
				_herds.append(far_away)
				main.hero.global_position = wild.global_position + Vector3(2, 0, 0)
				Economy.add(me, "Food", 1000.0)
				var trained := _pen.train("Sheep") if _pen else "no pen"
				print("AUTOTEST herd setup: pen %s (trains %s), train Sheep '%s', pen buildable %s" % [_pen != null, str(_pen.trains) if _pen else "-", trained,
					Economy.buildings_for(me).has("LivestockPen")])
			"herd_report":
				var parts: Array[String] = []
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.herd:
						if not _herds.has(site):
							_herds.append(site)
						parts.append("%s owner %d food %.0f/%.0f %.1f m from pen walking %s (rate %.2f, in reach %s, pen radius %.1f, held %.1f)" % [site.unit_name, site.owner_player, site.amount, site.capacity,
							site.global_position.distance_to(_pen.global_position) if _pen else -1.0, site._walking, site._fatten_rate(_pen) if _pen else 0.0,
							site._pen_in_reach() != null, _pen.radius if _pen else 0.0, site._held])
				print("AUTOTEST herd %s: %s; XP %d; food %d" % [step[2], "; ".join(parts), HomeCity.total_xp(GameConfig.LOCAL_PLAYER), Economy.amount(GameConfig.LOCAL_PLAYER, "Food")])
			"herd_gather":
				var me: int = GameConfig.LOCAL_PLAYER
				_herd_food = Economy.amount(me, "Food")
				var villager: Unit = null
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.player == me and unit.can_gather():
						villager = unit
						break
				var target: ResourceSite = null
				for site: ResourceSite in _herds:
					if is_instance_valid(site) and site.owner_player == me and site.amount > 60.0:
						target = site
						break
				if villager and target:
					(villager.controller as AIController).command(Command.gather(target))
				print("AUTOTEST herd gather: villager %s on %s (%.0f food)" % [villager.unit_name if villager else "-", target.unit_name if target else "-", target.amount if target else 0.0])
			"herd_shot":
				var at: Vector3 = _pen.global_position if _pen else Vector3.ZERO
				await _camera_shot(str(step[2]), at + Vector3(-7, 6, 9), at, 55.0)
			"factory_test":
				var me: int = GameConfig.LOCAL_PLAYER
				_factory = main.place_building("Factory", main.town_center.global_position + Vector3(-16, 0, 8), me, true)
				if _factory:
					_factory.set_option(Building.TACTIC_OPTION, FACTORY_MODES["Wood"])
					_factory_before = {"Food": Economy.amount(me, "Food"), "Wood": Economy.amount(me, "Wood"), "Gold": Economy.amount(me, "Gold")}
				print("AUTOTEST factory placed %s, modes %s, producing %s" % [_factory != null, str(Modes.choosable("Factory").map(func(tactic: Dictionary) -> String: return str(tactic["name"]))),
					str(_factory.tactic_entry().get("name", "-")) if _factory else "-"])
			"factory_choose":
				_factory.set_option(Building.TACTIC_OPTION, FACTORY_MODES.get(str(step[2]), str(step[2])))
				var me: int = GameConfig.LOCAL_PLAYER
				_factory_before = {"Food": Economy.amount(me, "Food"), "Wood": Economy.amount(me, "Wood"), "Gold": Economy.amount(me, "Gold")}
			"factory_report":
				var me: int = GameConfig.LOCAL_PLAYER
				print("AUTOTEST factory %s: food %+d wood %+d coin %+d" % [step[2], Economy.amount(me, "Food") - float(_factory_before["Food"]),
					Economy.amount(me, "Wood") - float(_factory_before["Wood"]), Economy.amount(me, "Gold") - float(_factory_before["Gold"])])
			"market_shot":
				await _shot(str(step[2]))
			"heal_setup":
				var me: int = GameConfig.LOCAL_PLAYER
				_patients.clear()
				_cavalry.clear()
				for index in 4:
					var patient: Unit = main.spawn("Musketeer", Vector3(-6.0 + index * 2.0, 0, -24), {"Civ": "british"}, me)
					patient.hp = patient.max_hp * 0.3
					_patients.append(patient)
				for index in 3:
					var healer: Unit = main.spawn(["Priest", "Imam", "Surgeon"][index], Vector3(-4.0 + index * 3.0, 0, -18), {"Civ": "british"}, me)
					if healer:
						healer.set_controller(AIController.new())
						_cavalry.append(healer)
				var hospital: Building = main.place_building("FieldHospital", Vector3(24, 0, -22), me, true) if step[2] != "no_hospital" else null
				for index in 2:
					var patient: Unit = main.spawn("Pikeman", Vector3(20.0 + index * 2.0, 0, -16), {"Civ": "british"}, me)
					patient.hp = patient.max_hp * 0.3
					var ai := AIController.new()
					patient.set_controller(ai)
					ai.command(Command.hold())
					_patients.append(patient)
				print("AUTOTEST heal setup: healers %s, field hospital %s (heal %.1f/s within %.1f m)" % [str(_cavalry.map(func(u: Unit) -> String: return "%s rate %.0f range %.1f can %s" % [u.unit_name, u.heal_rate, u.heal_range, u.can_heal()])),
					hospital != null, hospital.heal_rate if hospital else 0.0, hospital.heal_range if hospital else 0.0])
			"spawn_probe":
				_cavalry.clear()
				for entry: Array in step[2]:
					var probe: Unit = main.spawn(str(entry[0]), entry[1], {"Civ": "british"}, GameConfig.LOCAL_PLAYER)
					if bool(entry[2]):
						probe.set_controller(AIController.new())
					_cavalry.append(probe)
			"heal_y":
				for healer: Unit in _cavalry:
					var bodies := healer.find_children("*", "CollisionObject3D", true, false)
					var shapes := healer.find_children("*", "CollisionShape3D", true, false)
					print("AUTOTEST heal bodies %s: %s; shapes %s" % [healer.unit_name, str(bodies.map(func(b: Node) -> String: return String(healer.get_path_to(b)))),
						str(shapes.map(func(c: Node) -> String: return String(healer.get_path_to(c))))])
				print("AUTOTEST heal y %s: %s" % [step[2], ", ".join(_cavalry.map(func(u: Unit) -> String: return "%s y %.2f vy %.2f floor %s ground %.2f" % [u.unit_name, u.global_position.y, u.velocity.y, u.is_on_floor(), WorldMap.height(u.global_position.x, u.global_position.z)]))])
			"heal_report":
				var parts: Array[String] = []
				for patient: Unit in _patients:
					if is_instance_valid(patient):
						parts.append("%s %d/%d" % [patient.unit_name, roundi(patient.hp), roundi(patient.max_hp)])
				var healers: Array[String] = []
				for healer: Unit in _cavalry:
					if is_instance_valid(healer):
						var order := (healer.controller as AIController).current() if healer.controller is AIController else null
						var ai_c := healer.controller as AIController
						healers.append("%s %s (controller %s, queue %d, patient %s, work %s, life %d)" % [healer.unit_name, Command.Kind.keys()[order.kind] if order else "idle",
							healer.controller.get_class() if healer.controller else "none", ai_c.queue.size() if ai_c else -1,
							str(ai_c._nearest_patient()) if ai_c else "-", healer.visual.is_working() if healer.visual else false, healer.life])
				print("AUTOTEST heal %s: patients %s; healers %s" % [step[2], ", ".join(parts), ", ".join(healers)])
				for healer: Unit in _cavalry:
					if not is_instance_valid(healer):
						continue
					var checks: Array[String] = []
					for patient: Unit in _patients:
						if is_instance_valid(patient):
							checks.append("%.1f m %s" % [patient.global_position.distance_to(healer.global_position), healer.heals(patient)])
					print("AUTOTEST heal check %s at %s los %.1f: %s" % [healer.unit_name, str(healer.global_position.snapped(Vector3.ONE * 0.1)), healer.line_of_sight, ", ".join(checks)])
			"stretch_row":
				_stretch.clear()
				var names: Array = step[2]
				for index in names.size():
					var unit_name := str(names[index])
					if AssetCache.unit(unit_name).is_empty():
						print("AUTOTEST stretch: %s not converted" % unit_name)
						continue
					var at := Vector3((index - (names.size() - 1) * 0.5) * 14.0, 0.0, -22.0)
					var unit: Unit = main.spawn(unit_name, at, main._civ(GameConfig.LOCAL_PLAYER), GameConfig.LOCAL_PLAYER)
					unit.rotation.y = PI * 0.5
					unit.set_controller(AIController.new())
					_stretch.append(unit)
				print("AUTOTEST stretch row: %s" % str(_stretch.map(func(unit: Unit) -> String: return unit.unit_name)))
			"edge_report":
				var outskirts: Outskirts = main.field.outskirts
				var wet := 0
				for point: Dictionary in outskirts.border:
					if float(point["wet"]) > 0.0:
						wet += 1
				print("AUTOTEST edge: %d border points, %d on water, sea %s at %.2f m, map half size %s" % [outskirts.border.size(), wet, outskirts.has_sea, outskirts.sea_level, str(WorldMap.size() * 0.5)])
				var half := WorldMap.size() * 0.5
				var index := 0
				for spot: Vector2 in [Vector2(half.x, 0), Vector2(-half.x, 0), Vector2(0, half.y), Vector2(0, -half.y), Vector2(half.x, half.y)]:
					var inside := Vector3(spot.x * 0.8, 0.0, spot.y * 0.8)
					inside.y = WorldMap.height(inside.x, inside.z)
					var outward := Vector3(spot.x, 0, spot.y).normalized()
					var eye := inside + Vector3.UP * 25.0 - outward * 10.0
					print("AUTOTEST edge view %d toward %s: water at the edge %s, ground at edge %.1f" % [index, str(spot), WorldMap.is_water(spot.x * 0.99, spot.y * 0.99), WorldMap.height(spot.x * 0.99, spot.y * 0.99)])
					await _camera_shot("edge_%d" % index, eye, inside + outward * 120.0, 65.0)
					index += 1
			"perf_process":
				var wanted := str(step[2])
				var count := 0
				for node in get_tree().root.find_children("*", "", true, false):
					var script: Script = node.get_script()
					if script and script.get_global_name() == wanted:
						node.set_process(not node.is_processing())
						count += 1
				print("AUTOTEST perf toggled processing of %d %s" % [count, wanted])
			"process_census":
				var processing := {}
				var physics := {}
				for node in get_tree().root.find_children("*", "", true, false):
					var script: Script = node.get_script()
					var label: String = script.get_global_name() if script and script.get_global_name() != "" else (script.resource_path.get_file() if script else node.get_class())
					if node.is_processing():
						processing[label] = int(processing.get(label, 0)) + 1
					if node.is_physics_processing():
						physics[label] = int(physics.get(label, 0)) + 1
				var top := func(table: Dictionary) -> String:
					var keys: Array = table.keys()
					keys.sort_custom(func(a: String, b: String) -> bool: return int(table[a]) > int(table[b]))
					return ", ".join(keys.slice(0, 14).map(func(key: String) -> String: return "%s %d" % [key, int(table[key])]))
				print("AUTOTEST perf process: %s" % top.call(processing))
				print("AUTOTEST perf physics: %s" % top.call(physics))
			"node_census":
				var counted := {}
				for node in get_tree().current_scene.find_children("*", "", true, false):
					var script: Script = node.get_script()
					var label: String = script.get_global_name() if script and script.get_global_name() != "" else (script.resource_path.get_file() if script else node.get_class())
					counted[label] = int(counted.get(label, 0)) + 1
				var keys: Array = counted.keys()
				keys.sort_custom(func(a: String, b: String) -> bool: return int(counted[a]) > int(counted[b]))
				print("AUTOTEST node census: %s" % ", ".join(keys.slice(0, 22).map(func(key: String) -> String: return "%s %d" % [key, int(counted[key])])))
				var emitting := 0
				for particles: GPUParticles3D in get_tree().current_scene.find_children("*", "GPUParticles3D", true, false):
					if particles.emitting:
						emitting += 1
				print("AUTOTEST node census: %d GPUParticles3D emitting, %d lights" % [emitting, get_tree().current_scene.find_children("*", "Light3D", true, false).size()])
			"physics_rate":
				for arg in OS.get_cmdline_user_args():
					if arg.begins_with("--physics="):
						Engine.physics_ticks_per_second = int(arg.trim_prefix("--physics="))
				print("AUTOTEST physics rate %d Hz, interpolation %s" % [Engine.physics_ticks_per_second, get_tree().physics_interpolation])
			"split_toggle":
				var soldiers: Array = get_tree().get_nodes_in_group("units").filter(func(n: Node) -> bool: return n is Unit and (n as Unit).visual != null)
				match str(step[2]):
					"sounds":
						for soldier: Unit in soldiers:
							soldier.visual.sounds.set_process(not soldier.visual.sounds.is_processing())
					"bars":
						var bars: Node = main.hud.get("_bars")
						bars.set_process(not bars.is_processing())
						(bars as CanvasItem).visible = not (bars as CanvasItem).visible
					"holders":
						var removed := 0
						for soldier: Unit in soldiers:
							for holder: Node in soldier.visual.find_children("Attach_*", "", true, false):
								if holder is Node3D and not (holder as Node3D).visible:
									holder.get_parent().remove_child(holder)
									removed += 1
						print("AUTOTEST split: removed %d hidden attachment holders from %d units" % [removed, soldiers.size()])
					"tree":
						for soldier: Unit in soldiers:
							soldier.visual.set_meta("frozen", not bool(soldier.visual.get_meta("frozen", false)))
							soldier.visual.set_process(not soldier.visual.is_processing())
					"shadows":
						for soldier: Unit in soldiers:
							for mesh: GeometryInstance3D in soldier.visual.find_children("*", "GeometryInstance3D", true, false):
								mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					"physicsrate":
						Engine.physics_ticks_per_second = 30 if Engine.physics_ticks_per_second == 60 else 60
					"simulators":
						var gone := 0
						for simulator: Node in get_tree().current_scene.find_children("*", "PhysicalBoneSimulator3D", true, false):
							if simulator.get_child_count() == 0:
								simulator.get_parent().remove_child(simulator)
								simulator.queue_free()
								gone += 1
						print("AUTOTEST split: removed %d empty bone simulators" % gone)
					"fx_cull_off":
						AoeParticles.cull_offscreen = false
					"offscreen_fx":
						AoeParticles.cull_offscreen = true
						var gone := 0
						var camera := get_viewport().get_camera_3d()
						for particles: GPUParticles3D in get_tree().current_scene.find_children("*", "GPUParticles3D", true, false):
							if camera and not camera.is_position_in_frustum(particles.global_position):
								particles.queue_free()
								gone += 1
						print("AUTOTEST split: freed %d off-screen particle systems" % gone)
					"immortal":
						for soldier: Unit in soldiers:
							soldier.max_hp = 1.0e9
							soldier.hp = 1.0e9
			"perf_measure":
				if _clock == null:
					_clock = FrameClock.new()
					get_tree().root.add_child(_clock)
					get_tree().root.add_child(_clock.tail)
					RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
					await get_tree().process_frame
				var frames := 0
				var worst := 0.0
				await get_tree().process_frame
				_clock.reset()
				var started := Time.get_ticks_usec()
				var last := started
				var render_cpu := 0.0
				var render_gpu := 0.0
				var setup := 0.0
				while frames < 120:
					await get_tree().process_frame
					var tracked: Variant = get_meta("stress_track") if has_meta("stress_track") else null
					if is_instance_valid(tracked):
						main.rig.focus_on(Vector3((tracked as Unit).global_position.x, 0.0, -60.0))
					var now := Time.get_ticks_usec()
					worst = maxf(worst, (now - last) / 1000.0)
					last = now
					frames += 1
					render_cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid())
					render_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
					setup += RenderingServer.get_frame_setup_time_cpu()
				var average := (Time.get_ticks_usec() - started) / 1000.0 / frames
				var gap_line := ""
				for key: String in _clock.gaps:
					gap_line += "  [%s] %.2f (peak %.1f)" % [key, _clock.gaps[key] / 1000.0 / frames, _clock.peaks[key] / 1000.0]
				print("AUTOTEST phases, ms per frame:%s" % gap_line)
				print("AUTOTEST render: viewport cpu %.2f ms, gpu %.2f ms, frame setup cpu %.2f ms" % [render_cpu / frames, render_gpu / frames, setup / frames])
				var idle := _clock.idle_usec / 1000.0 / frames
				var tick := _clock.tick_usec / 1000.0 / maxf(_clock.ticks, 1)
				var per_frame := float(_clock.ticks) / frames
				print("AUTOTEST perf %-26s fps %5.1f  frame %5.2f ms (worst %5.2f) = process scripts %5.2f + physics scripts %5.2f x %.2f ticks + engine %5.2f  draws %d  nodes %d" % [step[2],
					1000.0 / average, average, worst, idle, tick, per_frame, average - idle - tick * per_frame,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
			"perf_toggle":
				match str(step[2]):
					"shadows":
						for light: DirectionalLight3D in get_tree().current_scene.find_children("*", "DirectionalLight3D", true, false):
							light.shadow_enabled = not light.shadow_enabled
					"props":
						for group: String in ["props", "resources"]:
							for node in get_tree().get_nodes_in_group(group):
								(node as Node3D).visible = not (node as Node3D).visible
					"units":
						for node in get_tree().get_nodes_in_group("units"):
							(node as Node3D).visible = not (node as Node3D).visible
					"grass":
						if main.field.grass:
							main.field.grass.visible = not main.field.grass.visible
					"outskirts":
						if main.field.outskirts:
							main.field.outskirts.visible = not main.field.outskirts.visible
					"fog":
						if main.fog:
							main.fog.set_process(not main.fog.is_processing())
			"squad_retaliate_test":
				await _squad_retaliate_test()
			"hero_powers_test":
				await _hero_powers_test()
			"stress_spawn":
				var per_side := int(step[2])
				for arg in OS.get_cmdline_user_args():
					if arg.begins_with("--stress="):
						per_side = int(arg.trim_prefix("--stress="))
				for side in 2:
					var owner: int = GameConfig.LOCAL_PLAYER if side == 0 else GameConfig.ENEMY_PLAYER
					for index in per_side:
						var at := Vector3((index % 25 - 12) * 1.6, 0.0, (-30.0 if side == 0 else 30.0) + floori(index / 25.0) * 1.6 * (1.0 if side == 0 else -1.0) - 60.0)
						var soldier: Unit = main.spawn("Musketeer", at, main._civ(owner), owner)
						soldier.set_controller(AIController.new())
						soldier.rotation.y = 0.0 if side == 0 else PI
				print("AUTOTEST stress: %d units in the scene" % get_tree().get_nodes_in_group("units").size())
			"stress_toggle":
				var what := str(step[2])
				for node in get_tree().get_nodes_in_group("units"):
					var soldier := node as Unit
					if soldier == null or soldier.unit_name != "Musketeer":
						continue
					match what:
						"anim":
							if soldier.visual and soldier.visual.tree:
								soldier.visual.tree.active = not soldier.visual.tree.active
						"avoid":
							soldier.agent.avoidance_enabled = not soldier.agent.avoidance_enabled
						"hide":
							soldier.visible = not soldier.visible
						"physics":
							soldier.set_physics_process(not soldier.is_physics_processing())
						"process":
							if soldier.visual:
								soldier.visual.set_process(not soldier.visual.is_processing())
						"aggro":
							soldier.aggressive = not soldier.aggressive
						"ai":
							if soldier.has_meta("parked_ai"):
								soldier.controller = soldier.get_meta("parked_ai")
								soldier.remove_meta("parked_ai")
							else:
								soldier.set_meta("parked_ai", soldier.controller)
								soldier.controller = null
			"stress_global":
				if str(step[2]) == "fx":
					UnitVisual.shot_effects = not UnitVisual.shot_effects
			"stress_focus":
				main.rig.focus_on(Vector3(0, 0, -60))
			"stress_hero":
				var wanted := int(step[2])
				for arg in OS.get_cmdline_user_args():
					if arg.begins_with("--stress="):
						wanted = int(arg.trim_prefix("--stress="))
				var hero: Unit = main.hero
				var back := hero.global_basis.z
				var side := hero.global_basis.x
				for index in wanted:
					var at := hero.global_position + back * (3.0 + floori(index / 20.0) * 1.6) + side * ((index % 20 - 9.5) * 1.4)
					var soldier: Unit = main.spawn("Musketeer", Vector3(at.x, 0.0, at.z), main._civ(GameConfig.LOCAL_PLAYER), GameConfig.LOCAL_PLAYER)
					soldier.set_controller(AIController.new())
				await _wait(0.5)
				var started := Time.get_ticks_usec()
				main.session.squad.issue(SquadOrders.Order.FOLLOW_ME)
				print("AUTOTEST stress hero: %d units in the scene, Follow Me took %.1f ms, %s" % [get_tree().get_nodes_in_group("units").size(), (Time.get_ticks_usec() - started) / 1000.0, main.session.squad.status_text()])
			"stress_hero_walk":
				main.session.direct.scripted_move = step[2]
			"fog_spans":
				var fog: FogOfWar = main.fog
				var started := Time.get_ticks_usec()
				fog._update()
				var took := Time.get_ticks_usec() - started
				var me: int = main.session.hero.player
				var expected := PackedByteArray()
				expected.resize(fog.visible_cells.size())
				var half := WorldMap.half_extents()
				var sources: Array = []
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and (unit.player == me or (unit.player > 0 and not GameConfig.is_enemy(me, unit.player))) and unit.life != Unit.Life.DEAD:
						sources.append([unit.global_position, unit.line_of_sight])
				for node in get_tree().get_nodes_in_group("buildings"):
					var building := node as Building
					if building and (building.player == me or (building.player > 0 and not GameConfig.is_enemy(me, building.player))):
						sources.append([building.global_position, FogOfWar.TOWN_CENTER_SIGHT if building.unit_name == "TownCenter" else FogOfWar.BUILDING_SIGHT + building.radius])
				for source: Array in sources:
					var cx: float = (source[0].x + half.x) / FogOfWar.CELL
					var cz: float = (source[0].z + half.y) / FogOfWar.CELL
					var reach: float = source[1] / FogOfWar.CELL
					for row in range(maxi(0, int(cz - reach)), mini(fog.rows, int(cz + reach) + 1)):
						for column in range(maxi(0, int(cx - reach)), mini(fog.columns, int(cx + reach) + 1)):
							if (column + 0.5 - cx) * (column + 0.5 - cx) + (row + 0.5 - cz) * (row + 0.5 - cz) <= reach * reach:
								expected[row * fog.columns + column] = 1
				var seen := 0
				var wrong := 0
				var stale := 0
				for index in expected.size():
					seen += expected[index]
					if expected[index] != fog.visible_cells[index]:
						wrong += 1
					if (fog._fog_bytes[index * 2] != 0) != (fog.visible_cells[index] != 0) or (fog._fog_bytes[index * 2 + 1] != 0) != (fog.explored_cells[index] != 0):
						stale += 1
				print("AUTOTEST fog spans: %d sources, grid %dx%d, %d cells visible, %d differ from the per-cell stamp, %d texture bytes out of step, update took %.2f ms" % [sources.size(), fog.columns, fog.rows, seen, wrong, stale, took / 1000.0])
			"stress_march":
				var tracked: Unit = null
				for node in get_tree().get_nodes_in_group("units"):
					var soldier := node as Unit
					if soldier and soldier.unit_name == "Musketeer" and soldier.controller is AIController:
						(soldier.controller as AIController).command(Command.move_to(soldier.global_position + Vector3(float(step[2]), 0.0, 0.0)))
						if tracked == null and absf(soldier.global_position.x) < 1.0:
							tracked = soldier
				set_meta("stress_track", tracked)
			"stress_follow":
				var mine := _units_named("Musketeer", GameConfig.LOCAL_PLAYER).filter(func(unit: Unit) -> bool: return unit.controller is AIController)
				match str(step[2]):
					"form":
						var leader: Unit = main.spawn("Musketeer", Vector3(-20.0, 0.0, -76.0), main._civ(GameConfig.LOCAL_PLAYER), GameConfig.LOCAL_PLAYER)
						leader.set_controller(AIController.new())
						leader.rotation.y = -PI / 2.0
						leader.set_meta("stress_leader", true)
						var local := Formation.local_slots(mine.size(), 15, GameConfig.FORMATION_SPACING, GameConfig.FOLLOW_FIRST_ROW)
						for index in mine.size():
							((mine[index] as Unit).controller as AIController).command(Command.follow(leader, local[index], true))
						print("AUTOTEST stress follow: %d units follow one leader" % mine.size())
					"walk":
						for unit: Unit in mine:
							if unit.has_meta("stress_leader"):
								(unit.controller as AIController).command(Command.move_to(unit.global_position + Vector3(45.0, 0.0, 0.0)))
						set_meta("stress_walk_tick", Engine.get_physics_frames())
					"report":
						while Engine.get_physics_frames() - int(get_meta("stress_walk_tick", 0)) < STRESS_SETTLE_TICKS:
							await get_tree().physics_frame
						var worst := 0.0
						var total := 0.0
						var count := 0
						for unit: Unit in mine:
							var order := (unit.controller as AIController).current()
							if order == null or order.kind != Command.Kind.FOLLOW:
								continue
							var leader := order.target as Unit
							var slot := leader.global_position + Basis(Vector3.UP, leader.global_rotation.y) * order.offset
							var gap := Vector2(slot.x - unit.global_position.x, slot.z - unit.global_position.z).length()
							worst = maxf(worst, gap)
							total += gap
							count += 1
						print("AUTOTEST stress follow: %d followers, slot gap mean %.2f m, worst %.2f m" % [count, total / maxf(count, 1), worst])
			"stress_fight":
				for node in get_tree().get_nodes_in_group("units"):
					var soldier := node as Unit
					if soldier and soldier.unit_name == "Musketeer" and soldier.controller is AIController:
						(soldier.controller as AIController).command(Command.move_to(Vector3(soldier.global_position.x, 0.0, -60.0)))
			"ai_dance_report":
				var bot: EnemyAI = main.enemy_ai
				var pits := bot.buildings().filter(func(building: Building) -> bool: return Modes.is_dance_building(building.unit_name))
				print("AUTOTEST ai dance %s: villagers %d, pits %s, dancers %s, dance %s" % [MatchSetup.civ_selector(bot.player), bot.settlers().size(),
					str(pits.map(func(pit: Building) -> String: return "%s %d%%" % [pit.unit_name, floori(pit.percent())])),
					str(pits.map(func(pit: Building) -> int: return main.modes.dancers(pit))), str(pits.map(func(pit: Building) -> String: return str(pit.tactic_entry().get("name", "-"))))])
				for line: String in bot.log_lines:
					if line.contains("Fire") or line.contains("Dance") or line.contains("cast") or line.contains("Plaza"):
						print("AUTOTEST ai dance log: " + line)
			"gather_point_test":
				await _gather_point_test()
			"m9_natives":
				await _m9_natives()
			"m9_map":
				await _m9_map()
			"m9_modes":
				await _m9_modes()
			"m9_wonders":
				await _m9_wonders()
			"asian_test":
				await _asian_test()
			"round4_test":
				await _round4_test()
			"cheat_check":
				var me := GameConfig.local_player
				var kinds := ["Food", "Wood", "Gold", "Trade"]
				for line: String in ["medium rare please", "<censored>", "<insert cheesy line about wood>", "give me liberty or give me coin", "nova & orion", "a whole lot of love"]:
					var before: Array = kinds.map(func(kind: String) -> float: return Economy.amount(me, kind))
					var xp_before := HomeCity.xp(me)
					main.chat(line)
					var after: Array = kinds.map(func(kind: String) -> float: return Economy.amount(me, kind))
					var gained: Array[String] = []
					for index in kinds.size():
						if absf(float(after[index]) - float(before[index])) > 0.5:
							gained.append("%s +%d" % [kinds[index], roundi(float(after[index]) - float(before[index]))])
					if absf(HomeCity.xp(me) - xp_before) > 0.5:
						gained.append("XP +%d" % roundi(HomeCity.xp(me) - xp_before))
					print("AUTOTEST cheat '%s': cheat %s, %s" % [line, str(Cheats.is_cheat(line)), ", ".join(gained) if not gained.is_empty() else "nothing"])
				var fog: FogOfWar = main.fog
				var enemies_hidden := 0
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and GameConfig.is_enemy(me, unit.player) and not unit.visible:
						enemies_hidden += 1
				print("AUTOTEST cheat fog before: active %s, hidden enemy units %d" % [str(fog.active), enemies_hidden])
				main.chat("no fog")
				await _wait(1.0)
				enemies_hidden = 0
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and GameConfig.is_enemy(me, unit.player) and not unit.visible:
						enemies_hidden += 1
				print("AUTOTEST cheat 'no fog': active %s, revealed %s, hidden enemy units %d" % [str(fog.active), str(fog.revealed), enemies_hidden])
				var enemy_buildings := 0
				for node in get_tree().get_nodes_in_group("buildings"):
					var building := node as Building
					if building and GameConfig.is_enemy(me, building.player) and building.is_targetable():
						enemy_buildings += 1
				main.chat("blah blah blah")
				await _wait(1.0)
				var left := 0
				for node in get_tree().get_nodes_in_group("buildings"):
					var building := node as Building
					if building and GameConfig.is_enemy(me, building.player) and building.is_targetable():
						left += 1
				print("AUTOTEST cheat 'blah blah blah': enemy buildings %d -> %d" % [enemy_buildings, left])
				await _wait(2.0)
				await _shot("cheat_victory")
			"animal_facing":
				var checked := 0
				var agree := 0
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site == null or not site.huntable or not site.alive or checked >= 6:
						continue
					site.set("_roam_wait", 0.0)
					await _wait(0.6)
					var start := site.global_position
					await _wait(0.4)
					var moved := site.global_position - start
					moved.y = 0.0
					if moved.length() < 0.05:
						continue
					var model_forward: Vector3 = (site.visual.get("model") as Node3D).global_basis.z
					model_forward.y = 0.0
					var dot := model_forward.normalized().dot(moved.normalized())
					checked += 1
					if dot > 0.7:
						agree += 1
					print("AUTOTEST animal facing: %s moving %s, model forward %s, agreement %.2f" % [site.unit_name, str(moved.normalized()), str(model_forward.normalized()), dot])
				print("AUTOTEST animal facing: %d of %d walking animals face their heading" % [agree, checked])
			"hunt_gun":
				var home: Vector3 = main.town_center.global_position
				var prey: ResourceSite = null
				var best := INF
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.huntable and site.alive and site.global_position.distance_to(home) < best:
						best = site.global_position.distance_to(home)
						prey = site
				var toward: Vector3 = home - prey.global_position
				toward.y = 0.0
				var hunter: Unit = main.spawn_settler(prey.global_position + toward.normalized() * 14.0, GameConfig.local_player)
				await _wait(0.3)
				var visual_anims: Variant = hunter.visual.manifest.get("anims", {})
				var stats_anims: Variant = Techs.manifest(hunter.player, hunter.unit_name).get("anims", {})
				print("AUTOTEST hunt gun setup: ranged %s anim '%s', visual anims has RangedAttack %s (%s), stats anims type %s size %d" % [hunter.combat.ranged.name if hunter.combat.ranged else "-", hunter.combat.ranged.anim if hunter.combat.ranged else "-", str(visual_anims is Dictionary and (visual_anims as Dictionary).has("RangedAttack")), type_string(typeof(visual_anims)), type_string(typeof(stats_anims)), (stats_anims as Dictionary).size() if stats_anims is Dictionary else (stats_anims as Array).size()])
				(hunter.controller as AIController).command(Command.gather(prey))
				var seen := {}
				var frames := 0
				var hits: Array[String] = []
				var last_hp := prey.hp
				var shot_from := -1.0
				while prey.alive and frames < 2400:
					await get_tree().process_frame
					frames += 1
					if float(hunter.visual.get("_attach_timer")) > 0.0:
						seen[str(hunter.visual.visible_attachments())] = true
					if prey.hp < last_hp - 0.01:
						if shot_from < 0.0:
							shot_from = Vector2(hunter.global_position.x - prey.global_position.x, hunter.global_position.z - prey.global_position.z).length()
						hits.append("%.0f->%.0f" % [last_hp, prey.hp])
						last_hp = prey.hp
				print("AUTOTEST hunt gun: ranged anim '%s' reload '%s', killed %s after %d frames, hits %s, first hit from %.1f m, props while shooting %s" % [hunter.combat.ranged.anim, hunter.combat.ranged.reload_anim, str(not prey.alive), frames, str(hits), shot_from, str(seen.keys())])
				await _wait(6.0)
				print("AUTOTEST hunt gun: gathering, food left %.0f, hunter %.1f m from the carcass" % [prey.amount if is_instance_valid(prey) else 0.0, Vector2(hunter.global_position.x - prey.global_position.x, hunter.global_position.z - prey.global_position.z).length() if is_instance_valid(prey) else -1.0])
				print("AUTOTEST hunt gun: after the kill %s" % str(hunter.visual.visible_attachments()))
			"panel_shots":
				var me := GameConfig.local_player
				main.session.toggle_rts()
				await _wait(0.6)
				var llama: ResourceSite = null
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.herd:
						llama = site
						break
				if llama:
					llama.claim_herd(me)
					main.rig.call("focus_on", llama.global_position) if main.rig.has_method("focus_on") else null
					main.session.rts.selected = [] as Array[Unit]
					main.session.rts.selected_building = null
					main.session.rts.inspected = llama
					await _wait(0.6)
					await _shot("panel_01_llama")
					var console_node: Control = main.hud.get("_console")
					var rows: Array = console_node.get("_work_rows")
					var details: Label = console_node.get("_details")
					var row_root: Control = (rows[0] as Dictionary)["root"]
					print("AUTOTEST panel debug: console pos %s scale %s; details pos %s global %s; row pos %s global %s parent %s top_level %s anchors %s %s" % [str(console_node.position), str(console_node.scale), str(details.position), str(details.global_position), str(row_root.position), str(row_root.global_position), str(row_root.get_parent().name), str(row_root.top_level), str(row_root.anchor_left), str(row_root.anchor_right)])
				main.session.rts.inspected = null
				Economy.add(me, "Food", 5000.0)
				var home: Building = main.town_center
				home.train(Economy.villager_for(me), 1)
				home.train(Economy.villager_for(me), Building.STACK_SIZE)
				home.train(Economy.villager_for(me), 1)
				main.session.rts.selected_building = home
				await _wait(0.6)
				await _shot("panel_02_town_center")
				main.session.rts.selected_building = null
				main.session.rts.selected = [main.hero] as Array[Unit]
				await _wait(0.6)
				await _shot("panel_03_explorer")
			"garrison_check":
				var me := GameConfig.local_player
				var home: Building = main.town_center
				var workers: Array[Unit] = []
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.player == me and unit.can_gather() and unit.controller is AIController:
						workers.append(unit)
				var bush: ResourceSite = null
				var best := INF
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.family() == "AbstractFruit" and site.global_position.distance_to(home.global_position) < best:
						best = site.global_position.distance_to(home.global_position)
						bush = site
				for unit: Unit in workers:
					(unit.controller as AIController).command(Command.gather(bush))
				await _wait(3.0)
				print("AUTOTEST garrison: %d villagers gathering, town center holds %s, capacity check %s" % [workers.size(), str(home.can_garrison()), str(home.holds(workers[0]) if not workers.is_empty() else false)])
				home.set_option(Building.GARRISON_OPTION, Building.GARRISON_RING)
				var waited := 0.0
				while waited < 15.0 and home.garrison.size() < workers.size():
					await _wait(0.5)
					waited += 0.5
				var hidden := workers.filter(func(unit: Unit) -> bool: return not unit.visible).size()
				print("AUTOTEST garrison ring: %d inside after %.1f s, %d hidden, targetable %s" % [home.garrison.size(), waited, hidden, str(workers.any(func(unit: Unit) -> bool: return unit.is_targetable()))])
				main.session.toggle_rts()
				await _wait(0.5)
				main.session.rts.selected = [] as Array[Unit]
				main.session.rts.selected_building = home
				await _wait(0.6)
				await _shot("garrison_01_town_center")
				home.set_option(Building.GARRISON_OPTION, Building.GARRISON_RELEASE)
				await _wait(1.0)
				var back := 0
				for unit: Unit in workers:
					var order: Command = (unit.controller as AIController).current()
					if unit.visible and order and order.kind == Command.Kind.GATHER:
						back += 1
				print("AUTOTEST garrison release: %d inside, %d of %d visible and gathering again" % [home.garrison.size(), back, workers.size()])
				main.session.rts.selected_building = null
				var hero_list: Array[Unit] = [main.hero]
				main.session.rts.selected = hero_list
				await _wait(0.6)
				await _shot("garrison_02_explorer_panel")
				main.session.rts.selected = [] as Array[Unit]
				var llama: ResourceSite = null
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.herd:
						llama = site
						break
				if llama:
					llama.claim_herd(me)
					main.session.rts.inspected = llama
					await _wait(0.6)
					await _shot("garrison_03_llama_panel")
			"gather_spots":
				await _gather_spots_test()
			"round9_test":
				await _round9_test()
			"firepit_check":
				await _firepit_test()
			"strelet_colors":
				await _strelet_colors_test()
			"strelet_upgrade":
				await _strelet_upgrade_test()
			"team_lineup":
				await _team_lineup_test()
			"rider_shots":
				await _rider_shots_test()
			"rider_axes":
				await _rider_axes_test()
			"native_post":
				await _native_post_test()
			"field_block":
				await _field_block_test()
			"lighting_shots":
				await _lighting_shots_test()
			"camp_lights":
				await _camp_lights_test()
			"socket_clearance":
				await _socket_clearance_test()
			"socket_water":
				await _socket_water_test()
			"strelet_sounds":
				await _strelet_sounds_test()
			"strelet_hats":
				await _strelet_hats_test()
			"german_hats":
				await _german_hats_test()
			"wagon_resume":
				await _wagon_resume_test()
			"start_crates":
				var me := GameConfig.local_player
				var home: Vector3 = main.town_center.global_position
				var crates: Array[String] = []
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.types.has("AbstractResourceCrate") and site.global_position.distance_to(home) < 20.0:
						crates.append("%s %.0f" % [site.unit_name, site.amount])
				var busy := 0
				var villagers := 0
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.player == me and unit.can_gather() and unit.is_alive():
						villagers += 1
						var ai := unit.controller as AIController
						if ai and ai.current() and ai.current().kind == Command.Kind.GATHER:
							busy += 1
				print("AUTOTEST start crates %s: crates %s, villagers gathering %d of %d, food %.0f wood %.0f gold %.0f" % [step[2], str(crates), busy, villagers, Economy.amount(me, "Food"), Economy.amount(me, "Wood"), Economy.amount(me, "Gold")])
			"win_rules":
				var me := GameConfig.local_player
				match str(step[2]):
					"spare_house":
						var foe := -1
						for player: int in MatchSetup.players():
							if GameConfig.is_enemy(me, player):
								foe = player
						var spared: Building = null
						for node in get_tree().get_nodes_in_group("buildings"):
							var building := node as Building
							if building and building.player == foe and building.is_targetable() and building.unit_name == "House" and spared == null:
								spared = building
						if spared == null:
							var spot: Variant = Placement.find_spot(main, "House", main.starts[foe], 0.0, foe, 14.0, 40.0, RandomNumberGenerator.new())
							spared = main.place_building("House", spot, foe, true, 0.0)
						for node in get_tree().get_nodes_in_group("buildings"):
							var building := node as Building
							if building and GameConfig.is_enemy(me, building.player) and building.is_targetable() and building != spared:
								building.take_damage(building.hp + 1.0, "Siege", null)
						for node in get_tree().get_nodes_in_group("units"):
							var unit := node as Unit
							if unit and GameConfig.is_enemy(me, unit.player) and unit.is_targetable():
								unit.is_hero = false
								unit.take_damage(unit.hp + 1.0, "Siege", null)
						print("AUTOTEST win rules: enemy p%d left with one %s" % [foe, spared.unit_name])
					"trim_bot":
						var kept_now := 0
						for node in get_tree().get_nodes_in_group("units"):
							var unit := node as Unit
							if unit and GameConfig.is_enemy(me, unit.player) and Victory.counts_unit(unit):
								if kept_now < 2:
									kept_now += 1
								else:
									unit.perish()
						print("AUTOTEST win rules: bot army trimmed to %d" % kept_now)
					"menu_resign":
						main.hud.open_menu()
						await _wait(0.2)
						var menu: GameMenu = main.hud.find_children("*", "GameMenu", true, false)[0]
						var labels: Array[String] = []
						for child in menu.find_children("*", "Button", true, false):
							labels.append((child as Button).text)
						menu.call("_ask_resign")
						await _wait(0.2)
						await _shot("resign_confirm")
						var confirm: Button = null
						for child in menu.find_children("*", "Button", true, false):
							if (child as Button).text == "Resign" and not child.is_queued_for_deletion():
								confirm = child
						print("AUTOTEST win rules menu: buttons %s, confirm found %s" % [str(labels), str(confirm != null)])
						if confirm:
							confirm.pressed.emit()
					"resign":
						main.resign_local()
						print("AUTOTEST win rules: resigned, can resign now %s" % str(main.can_resign()))
					"beaten_bot":
						var foe := -1
						for player: int in MatchSetup.players():
							if GameConfig.is_enemy(me, player):
								foe = player
						for node in get_tree().get_nodes_in_group("buildings"):
							var building := node as Building
							if building and building.player == foe and building.is_targetable():
								building.collapse_now()
						var kept := 0
						for node in get_tree().get_nodes_in_group("units"):
							var unit := node as Unit
							if unit and unit.player == foe and unit.life != Unit.Life.DEAD:
								if unit.is_targetable() and Victory.fights(unit) and not unit.can_gather() and not unit.is_wagon() and kept < 2:
									kept += 1
								else:
									unit.perish()
						for kind: String in ["Food", "Wood", "Gold"]:
							Economy.add(foe, kind, -Economy.amount(foe, kind))
						var spot: Variant = Placement.find_spot(main, "Barracks", main.starts[foe], 0.0, foe, 14.0, 50.0, RandomNumberGenerator.new())
						var barracks: Building = main.place_building("Barracks", spot, foe, true, 0.0)
						barracks.set_physics_process(false)
						for bot: EnemyAI in main.bots:
							if bot.player == foe:
								bot.set_physics_process(false)
						print("AUTOTEST win rules: enemy p%d left with a Barracks and %d fighters, standing %s" % [foe, kept, str(main.victory.standing(foe))])
						var after: Array[String] = []
						for node in get_tree().get_nodes_in_group("units"):
							var unit := node as Unit
							if unit and unit.player == foe:
								after.append("%s(life %d, targetable %s, visible %s)" % [unit.unit_name, unit.life, str(unit.is_targetable()), str(unit.visible)])
						print("AUTOTEST win rules enemy units right after: %s" % str(after))
					"army_only":
						for node in get_tree().get_nodes_in_group("buildings"):
							var building := node as Building
							if building and building.player == me and building.is_targetable():
								building.take_damage(building.hp + 1.0, "Siege", null)
						for node in get_tree().get_nodes_in_group("units"):
							var unit := node as Unit
							if unit and unit.player == me and unit.is_targetable() and unit.can_gather():
								unit.take_damage(unit.hp + 1.0, "Siege", null)
					"report":
						var army := 0
						var enemy_left: Array[String] = []
						for node in get_tree().get_nodes_in_group("units"):
							var unit := node as Unit
							if unit and unit.player == me and unit.is_alive() and not unit.can_gather():
								army += 1
						for node in get_tree().get_nodes_in_group("buildings"):
							var building := node as Building
							if building and GameConfig.is_enemy(me, building.player) and building.is_targetable():
								enemy_left.append(building.unit_name)
						print("AUTOTEST win rules report: outcome '%s', my fighting units alive %d, enemy buildings left %s, out %s, decided %s" % [main.outcome, army, str(enemy_left), str(main.victory.out), str(main.victory.decided)])
						var enemy_units: Array[String] = []
						for node in get_tree().get_nodes_in_group("units"):
							var unit := node as Unit
							if unit and GameConfig.is_enemy(me, unit.player) and Victory.counts_unit(unit):
								enemy_units.append("%s(life %d, gathers %s)" % [unit.unit_name, unit.life, str(unit.can_gather())])
						print("AUTOTEST win rules enemy units: %s" % str(enemy_units))
			"conquest":
				await _conquest(str(step[2]))
			"building_scale":
				_building_scale(str(step[2]))
			"tree_scale":
				_tree_scale(str(step[2]))
			"bot_raid":
				_bot_raid(str(step[2]))
			"fort_limit":
				var me := GameConfig.local_player
				var fort := Techs.FORT
				var line := func(label: String) -> void:
					print("AUTOTEST fort limit %s: limit %d, built %d, problem '%s'" % [label, Techs.build_limit(me, fort), Economy.count_of(me, fort), Economy.limit_problem(me, fort)])
				line.call("in the Discovery Age")
				Economy.jump_to_age(me, 2)
				for kind: String in ["Food", "Wood", "Gold"]:
					Economy.add(me, kind, 5000.0)
				line.call("in the Fortress Age")
				var rng := RandomNumberGenerator.new()
				var placed: Array[Vector3] = []
				for index in 2:
					var near: Vector3 = main.town_center.global_position + Vector3(30.0 + index * 40.0, 0.0, 30.0)
					var spot: Variant = Placement.find_spot(main, fort, near, 0.0, me, 0.0, 40.0, rng)
					if spot == null:
						print("AUTOTEST fort limit: no spot near %s" % str(near))
						continue
					main.place_building(fort, spot, me, true, 0.0)
					placed.append(spot)
					Economy.invalidate_counts()
					line.call("after fort %d" % (index + 1))
				main.session.placer.begin(fort)
				main.session.placer.update(main.town_center.global_position + Vector3(-40.0, 0.0, -30.0), 0.0)
				print("AUTOTEST fort limit third ghost: valid %s, reason '%s'" % [str(main.session.placer.valid), main.session.placer.reason])
				main.session.placer.cancel()
				if not placed.is_empty():
					main.rig.rts_focus = (placed[0] + placed[-1]) * 0.5
			"cheat_boost":
				var me := GameConfig.local_player
				if str(step[2]) == "type":
					var before := "age %s, ready %d, next shipment at %d XP" % [Economy.age_name(me), HomeCity.ready_count(me), roundi(HomeCity.next_cost(me))]
					main.chat("nowaybro")
					var ages: Array = Techs.age_techs(me)
					print("AUTOTEST cheat nowaybro: before %s; after age %s, ready %d, next shipment at %d XP, age techs active %s, aging %s" % [before, Economy.age_name(me), HomeCity.ready_count(me),
						roundi(HomeCity.next_cost(me)), str(ages.map(func(tech: String) -> String: return "%s %s" % [tech, str(Techs.is_active(me, tech))])), str(Economy.aging.has(me))])
				else:
					var sent: Array[String] = []
					for index in 3:
						var card := HomeCity.best_card(me)
						var problem := HomeCity.send(me, card) if card != "" else "no card"
						sent.append("%s '%s'" % [card, problem])
					print("AUTOTEST cheat nowaybro shipping: %s; ready now %d, %s" % [", ".join(sent), HomeCity.ready_count(me), HomeCity.queued_text(me) if HomeCity.has_method("queued_text") else ""])
			"monopoly":
				var me := GameConfig.local_player
				var routes: TradeRoutes = main.trade_routes
				match str(step[2]):
					"posts":
						Economy.ages[me] = 3
						Economy.age_reached.emit(me, 3)
						var needed := floori(routes.sockets.size() / 2.0) + 1
						var built := 0
						for socket: Dictionary in routes.sockets:
							var held: Variant = socket.get("post")
							var post := held as Building if is_instance_valid(held) else null
							if post and not post.dying:
								built += 1
								continue
							if built >= needed:
								break
							main.place_building(TradeRoutes.POST, socket["at"], me, true, float(socket["yaw"]))
							built += 1
						print("AUTOTEST monopoly posts: %d sites, need %d, I hold %d" % [routes.sockets.size(), needed, main.victory.control(me)])
					"research":
						var post: Building = null
						for socket: Dictionary in routes.sockets:
							var held: Variant = socket.get("post")
							var found := held as Building if is_instance_valid(held) else null
							if found and found.player == me and not found.dying:
								post = found
						for kind: String in ["Food", "Wood", "Gold"]:
							Economy.add(me, kind, 600.0)
						Economy.cheat_speed[me] = 50.0
						var offered := post.techs_offered().has(Victory.MONOPOLY_TECH) if post else false
						var problem := post.research(Victory.MONOPOLY_TECH) if post else "no post"
						print("AUTOTEST monopoly research: status '%s', offered at the post %s, research '%s'" % [Techs.status(me, Victory.MONOPOLY_TECH), str(offered), problem])
					"break":
						var destroyed := 0
						for socket: Dictionary in routes.sockets:
							var held: Variant = socket.get("post")
							var found := held as Building if is_instance_valid(held) else null
							if found and found.player == me and not found.dying and main.victory.control(me) * 2 > routes.sockets.size():
								found.collapse_now()
								destroyed += 1
						print("AUTOTEST monopoly break: destroyed %d posts, I hold %d of %d" % [destroyed, main.victory.control(me), routes.sockets.size()])
					"shorten":
						main.victory.monopoly_left = minf(main.victory.monopoly_left, 4.0)
					"report":
						Economy.cheat_speed[me] = 1.0
						print("AUTOTEST monopoly report: running by p%d, %.1f s left, tech active %s, status '%s', outcome '%s', out %s" % [main.victory.monopoly_player, main.victory.monopoly_left, str(Techs.is_active(me, Victory.MONOPOLY_TECH)), Techs.status(me, Victory.MONOPOLY_TECH), main.outcome, str(main.victory.out)])
			"stuck_hunt":
				await _stuck_hunt()
			"follow_gait":
				await _follow_gait_test()
			"stuck_probe":
				await _stuck_probe()
			"climb_key":
				await _climb_key_test()
			"batch_spawn":
				await _batch_spawn_test()
			"leader_slide":
				await _leader_slide_test()
			"foot_slip":
				await _foot_slip_test()
			"foot_watch":
				await _foot_watch()
			"hero_glide":
				await _hero_glide_test()
			"nav_probe":
				await _nav_probe()
			"card_audit":
				_card_audit()
			"card_effects":
				await _card_effects_test()
			"card_mechanics":
				await _card_mechanics_test()
			"build_chain":
				await _build_chain_test()
			"start_props":
				var overlaps: Array[String] = []
				var checked := 0
				for node in get_tree().get_nodes_in_group("buildings"):
					var building := node as Building
					if building == null or building.player <= 0:
						continue
					checked += 1
					for prop_node in get_tree().get_nodes_in_group("props"):
						var body := prop_node as StaticBody3D
						if body == null:
							continue
						var shape_node := body.get_child(0) as CollisionShape3D
						var cylinder := shape_node.shape as CylinderShape3D if shape_node else null
						if cylinder == null:
							continue
						var gap := Vector2(body.global_position.x - building.global_position.x, body.global_position.z - building.global_position.z).length()
						if gap < building.radius + cylinder.radius:
							overlaps.append("%s(p%d) x %s %.1f m" % [building.unit_name, building.player, str(body.name), gap])
				print("AUTOTEST start props: %d player buildings checked, overlaps %s" % [checked, str(overlaps)])
			"cliff_seams":
				var cliffs: Cliffs = main.field.cliffs
				var side := Cliffs.SUBDIVIDE + 1
				var worst := 0.0
				var pairs := 0
				var cracked := 0
				for tile: Vector2i in cliffs.covered:
					for offset: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
						var other: Vector2i = tile + offset
						if not cliffs.covered.has(other):
							continue
						var mine := {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "indices": PackedInt32Array()}
						var theirs := {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "indices": PackedInt32Array()}
						cliffs.call("_rock_tile", mine, tile)
						cliffs.call("_rock_tile", theirs, other)
						var a_points: PackedVector3Array = mine["vertices"]
						var b_points: PackedVector3Array = theirs["vertices"]
						var gap := 0.0
						for k in side:
							var here := a_points[k * side + Cliffs.SUBDIVIDE] if offset.x == 1 else a_points[Cliffs.SUBDIVIDE * side + k]
							var there := b_points[k * side] if offset.x == 1 else b_points[k]
							gap = maxf(gap, here.distance_to(there))
						worst = maxf(worst, gap)
						pairs += 1
						if gap > 0.01:
							cracked += 1
				print("AUTOTEST cliff seams: %d shared edges, %d open by more than 1 cm, widest gap %.3f m" % [pairs, cracked, worst])
			"round8_test":
				await _round8_test()
			"fog_effects_test":
				var fog: FogOfWar = main.fog
				var hero: Unit = main.hero
				var far := Vector3.ZERO
				var best := 0.0
				for traveller: Node in get_tree().get_nodes_in_group(FogOfWar.MOVER_GROUP):
					var spot := (traveller as Node3D).global_position
					if spot.distance_to(hero.global_position) > best:
						best = spot.distance_to(hero.global_position)
						far = spot
				var shown := 0
				var hidden := 0
				for traveller: Node in get_tree().get_nodes_in_group(FogOfWar.MOVER_GROUP):
					if (traveller as Node3D).visible:
						shown += 1
					else:
						hidden += 1
				var dark := far if far != Vector3.ZERO else hero.global_position + Vector3(80.0, 0.0, 80.0)
				var before := get_tree().current_scene.find_children("*", "GPUParticles3D", true, false).size()
				var dark_played := AoeParticles.play_set(get_tree().current_scene, UnitVisual.MUSKET_SET, Transform3D(Basis.IDENTITY, dark))
				var after_dark := get_tree().current_scene.find_children("*", "GPUParticles3D", true, false).size()
				AoeParticles.play_set(get_tree().current_scene, UnitVisual.MUSKET_SET, Transform3D(Basis.IDENTITY, hero.global_position + Vector3.UP))
				var after_near := get_tree().current_scene.find_children("*", "GPUParticles3D", true, false).size()
				print("AUTOTEST fog effects: fog active %s; travellers shown %d hidden %d (farthest %.0f m, seen there %s)" % [str(fog.active), shown, hidden, best, str(fog.is_visible_at(dark))])
				print("AUTOTEST fog effects: musket smoke in the dark handled %s, emitters %d -> %d; beside the hero %d -> %d" % [str(dark_played), before, after_dark, after_dark, after_near])
				print("AUTOTEST fog effects: sound in the dark played %s, beside the hero played %s" % [str(Sfx.play_at("MusketShot", dark)), str(Sfx.play_at("MusketShot", hero.global_position))])
				main.rig.set_mode(CameraRig.Mode.FIRST_PERSON)
				await _wait(0.5)
				print("AUTOTEST fog effects: hero animation step in first person %d, in view %s" % [int(hero.visual.call("_anim_step")), str(main.rig.camera.is_position_in_frustum(hero.global_position + Vector3.UP))])
			"berry_check_start":
				var home: Vector3 = main.town_center.global_position
				var bush: ResourceSite = null
				for node in get_tree().get_nodes_in_group("resources"):
					var site := node as ResourceSite
					if site and site.family() == "AbstractFruit" and (bush == null or site.global_position.distance_to(home) < bush.global_position.distance_to(home)):
						bush = site
				_berry_food = Economy.amount(GameConfig.LOCAL_PLAYER, "Food")
				for index in 2:
					var at := bush.global_position + Vector3(6.0 + index, 0.0, 2.0 * index)
					var picker: Unit = main.spawn_settler(at, GameConfig.LOCAL_PLAYER)
					(picker.controller as AIController).command(Command.gather(bush))
					_berry_pickers.append(picker)
				print("AUTOTEST berry check: 2 settlers sent to %s (%s, radius %.2f, %.0f left) at %s" % [bush.name, bush.unit_name, bush.radius, bush.amount, str(bush.global_position.snapped(Vector3.ONE * 0.1))])
			"berry_check_report":
				for picker in _berry_pickers:
					var order: Command = (picker.controller as AIController).current()
					print("AUTOTEST berry check: %s at %s, order %s, working %s" % [picker.name, str(picker.global_position.snapped(Vector3.ONE * 0.1)), str(Command.Kind.keys()[order.kind]) if order else "none",
						str(picker.visual.is_working()) if picker.visual else "-"])
				print("AUTOTEST berry check: food %.1f -> %.1f" % [_berry_food, Economy.amount(GameConfig.LOCAL_PLAYER, "Food")])
			"town_debug":
				var center: Building = main.town_center
				print("AUTOTEST town debug: civ '%s', villager '%s', settlers %d, units of player %d: %s, town center %s complete %s trains %s" % [MatchSetup.civ_selector(GameConfig.LOCAL_PLAYER),
					Economy.villager_for(GameConfig.LOCAL_PLAYER), _settlers().size(), GameConfig.LOCAL_PLAYER,
					str(get_tree().get_nodes_in_group("units").filter(func(node: Node) -> bool: return (node as Unit).player == GameConfig.LOCAL_PLAYER).map(func(node: Node) -> String: return (node as Unit).unit_name)),
					str(center.unit_name) if center else "none", str(center.is_complete()) if center else "-", str(center.trains) if center else "-"])
			"cliff_path_start":
				_cliff_path_start()
			"cliff_path_report":
				_cliff_path_report()
			"revolution_test":
				var hero: Unit = main.hero
				var player := hero.player
				Economy.ages[player] = 3
				Techs.activate(player, "Industrialize", false)
				var town: Building = main._home_of(player)
				var offered: Array = Techs.offered_at(player, "TownCenter").filter(func(name: String) -> bool: return name.begins_with("XPRevolution"))
				var villagers := get_tree().get_nodes_in_group("units").filter(func(node: Node) -> bool: return node is Unit and (node as Unit).player == player and (node as Unit).unit_types.has(Modes.VILLAGER_TYPE)).size()
				print("AUTOTEST revolution %s: offered %s, villagers %d, deck %d cards" % [MatchSetup.civ_selector(player), str(offered), villagers, HomeCity.deck(player).size()])
				if not offered.is_empty():
					Economy.add(player, "Food", 3000.0)
					Economy.add(player, "Wood", 3000.0)
					Economy.add(player, "Gold", 3000.0)
					town.researched_here.emit(town, str(offered[0]))
					Techs.activate(player, str(offered[0]))
					await _wait(1.0)
					var militia := get_tree().get_nodes_in_group("units").filter(func(node: Node) -> bool: return node is Unit and (node as Unit).player == player and (node as Unit).unit_name == main.REVOLUTION_MILITIA).size()
					var left := get_tree().get_nodes_in_group("units").filter(func(node: Node) -> bool: return node is Unit and (node as Unit).player == player and (node as Unit).unit_types.has(Modes.VILLAGER_TYPE)).size()
					HomeCity.state(player)["earned"] = 3
					print("AUTOTEST revolution after %s: militia %d, villagers left %d, deck %s, Gatling Gun card '%s', age up '%s', other leaders offered %s, settlers trainable %s" % [offered[0], militia, left,
						str(HomeCity.deck(player)), HomeCity.card_problem(player, "HCREVShipGatlingGuns"), Economy.age_up_problem(player),
						str(Techs.offered_at(player, "TownCenter").filter(func(name: String) -> bool: return name.begins_with("XPRevolution"))), Techs.is_enabled(player, "Settler")])
					print("AUTOTEST revolution send: '%s'" % HomeCity.send(player, "HCREVShipGatlingGuns"))
				await _camera_shot("revolution", hero.global_position + Vector3(10, 12, 10), hero.global_position, 60.0)
			"perch_upgrade":
				var hero: Unit = main.hero
				var spot := hero.global_position + Vector3(0, 0, -6)
				var post: Building = main.place_building("WallConnector", spot, hero.player, true)
				var segment: Building = main.place_building("WallStraight5", spot + Vector3(3.5, 0, 0), hero.player, true)
				await _wait(0.5)
				_place(hero, post.global_position + Vector3(0, 0.2, post.radius + 1.5))
				await _wait(0.4)
				main.session.climb_up(main.session.nearest_perch())
				await _wait(0.6)
				var top := TradeRoutes.bounds(post.visual, post)
				print("AUTOTEST perch upgrade before: post height %.2f, model %s top %.2f, hero feet %.2f, model file %s" % [post.height, str(top.size.snapped(Vector3.ONE * 0.01)), post.global_position.y + top.end.y, hero.global_position.y, post.visual.model_file.get_file()])
				await _camera_shot("perch_upgrade_1_before", hero.global_position + Vector3(4.0, 1.5, 4.0), hero.global_position + Vector3.UP * 0.5, 50.0)
				for tech: String in ["Bastion"]:
					Techs.activate(hero.player, tech)
				for node in get_tree().get_nodes_in_group("buildings"):
					(node as Building).refresh_from_techs()
				await _wait(1.0)
				top = TradeRoutes.bounds(post.visual, post)
				print("AUTOTEST perch upgrade after: post height %.2f, model %s top %.2f, hero feet %.2f, model file %s, still on top %s" % [post.height, str(top.size.snapped(Vector3.ONE * 0.01)), post.global_position.y + top.end.y, hero.global_position.y, post.visual.model_file.get_file(), hero.perch == post])
				await _camera_shot("perch_upgrade_2_after", hero.global_position + Vector3(4.0, 1.5, 4.0), hero.global_position + Vector3.UP * 0.5, 50.0)
				await _camera_shot("perch_upgrade_3_side", hero.global_position + Vector3(7.0, -1.0, 0.0), hero.global_position, 50.0)
			"perch_test":
				var hero: Unit = main.hero
				var base := hero.global_position + Vector3(0, 0, -6)
				var post: Building = main.place_building("WallConnector", base + Vector3(-4, 0, 0), hero.player, true)
				var tower: Building = main.place_building("Outpost", base + Vector3(6, 0, 0), hero.player, true)
				var enemies: Array[Unit] = []
				for index in 4:
					var foe: Unit = main.spawn("Musketeer", base + Vector3(-6 + index * 4, 0, -14), main._civ(GameConfig.ENEMY_PLAYER), GameConfig.ENEMY_PLAYER)
					foe.set_controller(AIController.new())
					(foe.controller as AIController).command(Command.hold())
					enemies.append(foe)
				await _wait(1.0)
				print("AUTOTEST perch kinds: post '%s' height %.1f, tower '%s' height %.1f" % [post.perch_kind() if post else "-", post.height if post else 0.0, tower.perch_kind() if tower else "-", tower.height if tower else 0.0])
				for spot: Array in [[post, "post"], [tower, "tower"]]:
					var building: Building = spot[0]
					if building == null:
						continue
					_place(hero, building.global_position + Vector3(0, 0.2, 2.0 + building.radius))
					await _wait(0.5)
					var found: Building = main.session.nearest_perch()
					main.session.climb_up(found)
					await _wait(0.5)
					print("AUTOTEST perch %s: climbed %s, manning %s, hero at %s visible %s targetable %s (building top %.1f), camera distance %.1f" % [spot[1], found == building, hero.manning,
						str(hero.global_position.snapped(Vector3.ONE * 0.01)), hero.visible, hero.is_targetable(), building.global_position.y + building.height, main.rig.distance])
					var hp_before := enemies.map(func(foe: Unit) -> float: return foe.hp if is_instance_valid(foe) else 0.0)
					var direct: DirectController = main.session.direct
					direct.select_weapon(true)
					for shot in 3:
						var target := enemies[shot % enemies.size()]
						if not is_instance_valid(target):
							continue
						var to := target.chest_position() - hero.global_position
						direct.aim_yaw = atan2(-to.x, -to.z)
						direct.aim_pitch = atan2(to.y, Vector2(to.x, to.z).length())
						direct.scripted_aiming = true
						await _wait(0.4)
						for attempt in 30:
							await get_tree().physics_frame
							var miss := direct.aim_point - target.chest_position()
							if Vector2(miss.x, miss.z).length() < 1.0:
								break
							var flat_hero := Vector2(hero.global_position.x, hero.global_position.z)
							var too_far := flat_hero.distance_to(Vector2(direct.aim_point.x, direct.aim_point.z)) > flat_hero.distance_to(Vector2(target.global_position.x, target.global_position.z))
							direct.aim_pitch += deg_to_rad(-0.8 if too_far else 0.8)
							var side := direct.aim_point - hero.global_position
							direct.aim_yaw = lerp_angle(direct.aim_yaw, atan2(-to.x, -to.z) - (atan2(-side.x, -side.z) - atan2(-to.x, -to.z)), 0.5)
						print("AUTOTEST perch aim: crosshair %.2f m from the target" % Vector2(direct.aim_point.x - target.global_position.x, direct.aim_point.z - target.global_position.z).length())
						await _wait(0.3)
						direct.scripted_attack = true
						await _wait(0.3)
						direct.scripted_attack = false
						await _wait(2.2)
					direct.scripted_aiming = false
					await _shot("perch_%s_on_top" % spot[1])
					var hp_after := enemies.map(func(foe: Unit) -> float: return foe.hp if is_instance_valid(foe) else 0.0)
					print("AUTOTEST perch %s: enemy hp %s -> %s, still on top %s" % [spot[1], str(hp_before), str(hp_after), hero.perch == building])
					main.session.climb_down()
					await _wait(0.6)
					print("AUTOTEST perch %s: climbed down to %s, ground %.2f" % [spot[1], str(hero.global_position.snapped(Vector3.ONE * 0.01)), WorldMap.height(hero.global_position.x, hero.global_position.z)])
			"stretch_rest":
				for unit: Unit in _stretch:
					if is_instance_valid(unit) and unit.visual and unit.visual.tree:
						unit.visual.tree.active = false
						for skeleton: Skeleton3D in unit.visual.find_children("*", "Skeleton3D", true, false):
							skeleton.reset_bone_poses()
			"stretch_closeups":
				for unit: Unit in _stretch:
					if not is_instance_valid(unit):
						continue
					var box := TradeRoutes.bounds(unit.visual, unit) if unit.visual else AABB()
					var center := unit.global_position + Vector3.UP * maxf(box.size.y * 0.5, 1.0)
					var reach := maxf(maxf(box.size.x, box.size.z), box.size.y) * 1.6 + 2.0
					print("AUTOTEST stretch %s %s: model box %s" % [unit.unit_name, step[2], str(box.size.snapped(Vector3.ONE * 0.01))])
					var aura_nodes: Variant = unit.visual.get("_aura_nodes") if unit.visual else null
					if aura_nodes is Array:
						for aura: Variant in aura_nodes:
							if aura is Node3D:
								for aura_skeleton: Skeleton3D in (aura as Node3D).find_children("*", "Skeleton3D", true, false):
									for bone in aura_skeleton.get_bone_count():
										print("AUTOTEST stretch %s aura bone %s at %.2f m" % [unit.unit_name, aura_skeleton.get_bone_name(bone), (aura_skeleton.global_transform * aura_skeleton.get_bone_global_pose(bone)).origin.y - unit.global_position.y])
						for body_skeleton: Skeleton3D in unit.visual.find_children("*", "Skeleton3D", true, false):
							for foot_name: String in ["Bip01 L Toe0", "Bip01 R Toe0", "Bip01 L Foot", "bone hitpointbar"]:
								var foot := body_skeleton.find_bone(foot_name)
								if foot >= 0:
									print("AUTOTEST stretch %s bone %s at %.2f m" % [unit.unit_name, foot_name, (body_skeleton.global_transform * body_skeleton.get_bone_global_pose(foot)).origin.y - unit.global_position.y])
					if box.size.y > 6.0:
						for player_node: AnimationPlayer in unit.visual.find_children("*", "AnimationPlayer", true, false):
							var current := player_node.current_animation
							print("AUTOTEST stretch player %s plays '%s' at %.2f of %s" % [player_node.get_parent().name, current, player_node.current_animation_position, str(player_node.get_animation_list().slice(0, 8))])
							if current != "":
								var animation := player_node.get_animation(current)
								for track in animation.get_track_count():
									var path := str(animation.track_get_path(track))
									if path.contains("Spine1") or path.contains("Bip01:") or path.ends_with(":Bip01"):
										print("AUTOTEST stretch track %s type %d first %s" % [path, animation.track_get_type(track), str(animation.track_get_key_value(track, 0)) if animation.track_get_key_count(track) > 0 else "-"])
						for skeleton: Skeleton3D in unit.visual.find_children("*", "Skeleton3D", true, false):
							var spine := skeleton.find_bone("Bip01 Spine1")
							if spine >= 0:
								print("AUTOTEST stretch local Spine1 pose %s rest %s" % [str(skeleton.get_bone_pose_position(spine)), str(skeleton.get_bone_rest(spine).origin)])
						for skeleton: Skeleton3D in unit.visual.find_children("*", "Skeleton3D", true, false):
							for bone in skeleton.get_bone_count():
								var pose := skeleton.global_transform * skeleton.get_bone_global_pose(bone)
								var offset := pose.origin - unit.global_position
								var stretch := maxf(pose.basis.x.length(), maxf(pose.basis.y.length(), pose.basis.z.length()))
								if offset.length() > 4.0 or stretch > 3.0:
									print("AUTOTEST stretch bone %s/%s offset %s scale %.2f (skeleton under %s)" % [skeleton.get_parent().name, skeleton.get_bone_name(bone), str(offset.snapped(Vector3.ONE * 0.01)), stretch, skeleton.get_parent().get_parent().name])
						for node in unit.visual.find_children("*", "MeshInstance3D", true, false):
							var part := node as MeshInstance3D
							var part_box := TradeRoutes.bounds(part, unit)
							print("AUTOTEST stretch part %s (%s) box %s at %s skin %s" % [part.name, part.get_parent().name, str(part_box.size.snapped(Vector3.ONE * 0.01)), str(part_box.position.snapped(Vector3.ONE * 0.01)), part.skin != null])
					await _camera_shot("stretch_%s_%s" % [unit.unit_name, step[2]], center + Vector3(reach, reach * 0.35, reach * 0.4), center, 45.0)
			"stretch_move":
				for unit: Unit in _stretch:
					if is_instance_valid(unit):
						(unit.controller as AIController).command(Command.move_to(unit.global_position + Vector3(0, 0, -float(step[2]))))
			"cavalry_row":
				var names: Array[String] = []
				for unit_name: String in AssetCache.manifest.get("units", {}):
					var types: Variant = AssetCache.unit(unit_name).get("proto", {}).get("unittype", [])
					var list: Array = types if types is Array else [types]
					if (list.has("AbstractCavalry") or list.has("AbstractHeavyCavalry") or list.has("AbstractLightCavalry")) and unit_name != "WarWagon":
						names.append(unit_name)
				names.sort()
				_cavalry.clear()
				var per_row := 13
				for index in names.size():
					var at := Vector3((index % per_row - (per_row - 1) * 0.5) * 4.0, 0, -22.0 - float(index / per_row) * 7.0)
					var table: Dictionary = AssetCache.unit(names[index]).get("sounds", {}).get("Select", {})
					var civ := "british"
					for candidate: String in ["british", "french", "spanish", "dutch", "portuguese", "germans", "russians", "ottomans"]:
						if table.has(candidate):
							civ = candidate
							break
					var unit: Unit = main.spawn(names[index], at, {"Civ": civ}, GameConfig.LOCAL_PLAYER)
					if unit:
						unit.rotation.y = 0.0
						var ai := AIController.new()
						unit.set_controller(ai)
						ai.command(Command.hold(Vector3(0, 0, 1)))
						_cavalry.append(unit)
				print("AUTOTEST cavalry lined up %d: %s" % [_cavalry.size(), ", ".join(names)])
			"cavalry_report":
				var standing: Array[String] = []
				for unit: Unit in _cavalry:
					if not is_instance_valid(unit):
						continue
					var riders: Array = unit.visual._synced
					var head := -1.0
					for entry: Dictionary in riders:
						var rider_skeleton: Skeleton3D = entry["skeleton"]
						var bone := UnitVisual.find_bone(rider_skeleton, "Bip01 Head")
						if bone >= 0:
							head = (rider_skeleton.global_transform * rider_skeleton.get_bone_global_pose(bone)).origin.y - unit.global_position.y
					var shown := unit.visual.visible_attachments().map(func(key: String) -> String: return key.get_slice("|", 0))
					if head > 3.1:
						standing.append(unit.unit_name)
					print("AUTOTEST cavalry %s %s: riders %d, rider head %.2f m, loco %s, attachments %s" % [step[2], unit.unit_name, riders.size(), head,
						unit.visual.loco_state(), str(shown)])
				print("AUTOTEST cavalry %s: riders standing (head above 3.1 m): %s" % [step[2], str(standing)])
			"rider_probe":
				for unit: Unit in _cavalry:
					if not is_instance_valid(unit) or not (step[2] as Array).has(unit.unit_name):
						continue
					var v := unit.visual
					var rider: Skeleton3D = v._synced[0]["skeleton"] if not v._synced.is_empty() else null
					var rider_path := String(v.model.get_path_to(rider)) if rider else ""
					var lines: Array[String] = []
					for anim_key: String in v._library.get_animation_list():
						var animation := v._library.get_animation(anim_key)
						var on_rider := 0
						for track in animation.get_track_count():
							if String(animation.track_get_path(track)).begins_with(rider_path):
								on_rider += 1
						lines.append("%s %d/%d" % [anim_key, on_rider, animation.get_track_count()])
					var root := UnitVisual.find_bone(rider, "Bip01 Root") if rider else -1
					if rider:
						for clip_path: String in ["anims/animation_library/cavalry/sword_idle_a.gltf", "anims/animation_library/cavalry/sword_gallop.gltf"]:
							var source := AssetCache.animation(clip_path)
							var roots: Array[String] = []
							for track in source.get_track_count():
								var text := String(source.track_get_path(track))
								if text.contains("Root") or text.contains("Pelvis") or not text.contains(":"):
									roots.append("%s(%d)" % [text, source.track_get_type(track)])
							print("AUTOTEST clip tracks %s: %d tracks, root-ish %s" % [clip_path.get_file(), source.get_track_count(), str(roots.slice(0, 8))])
						var idle := v._library.get_animation("idle")
						var found: Array[String] = []
						for track in idle.get_track_count():
							var path := String(idle.track_get_path(track))
							if path.ends_with(":Bip01 Root") or path.ends_with(":Bip01 R Thigh"):
								found.append("%s type %d keys %d first %s" % [path.get_slice(":", 1), idle.track_get_type(track), idle.track_get_key_count(track), str(idle.track_get_key_value(track, 0))])
						var thigh := UnitVisual.find_bone(rider, "Bip01 R Thigh")
						print("AUTOTEST rider idle tracks %s: %s; thigh pose %s rest %s; tree anim %s blend %s" % [unit.unit_name, str(found),
							str(rider.get_bone_pose_rotation(thigh)), str(rider.get_bone_rest(thigh).basis.get_rotation_quaternion()),
							str(v.tree.get("parameters/loco/blend_position")), str(v._loco_state)])
					print("AUTOTEST rider probe %s: rider path %s, root pose %s rest %s, tree active %s, aim %.2f, life %s, anims %s" % [unit.unit_name, rider_path,
						str(rider.get_bone_pose_position(root).snapped(Vector3.ONE * 0.01)) if root >= 0 else "-", str(rider.get_bone_rest(root).origin.snapped(Vector3.ONE * 0.01)) if root >= 0 else "-",
						v.tree.active if v.tree else false, v.aim_amount(), v._life, ", ".join(lines.slice(0, 14))])
			"cavalry_move":
				for unit: Unit in _cavalry:
					if is_instance_valid(unit):
						var ai := unit.controller as AIController
						if ai:
							ai.command(Command.move_to(unit.global_position + Vector3(0, 0, -float(step[2])), true))
			"cavalry_voices":
				var silent: Array[String] = []
				for unit: Unit in _cavalry:
					if not is_instance_valid(unit):
						continue
					var sets: Array[String] = []
					for kind: String in ["Select", "Acknowledge", "Attack", "Grunt", "Death"]:
						var set_name := unit.visual.sounds.set_for(kind)
						var files: Array = AssetCache.soundset(set_name).get("files", [])
						var stream := AssetCache.sound(str(files[0].get("path", ""))) if not files.is_empty() else null
						if stream == null:
							silent.append("%s %s (%s)" % [unit.unit_name, kind, set_name])
						sets.append("%s=%s" % [kind, set_name])
					print("AUTOTEST cavalry voices %s (%s): %s" % [unit.unit_name, unit.visual.sounds.civ, ", ".join(sets)])
				var hoof := _cavalry[0].visual.sounds._step_set("Horse") if not _cavalry.is_empty() else ""
				var foot := _cavalry[0].visual.sounds._step_set("") if not _cavalry.is_empty() else ""
				print("AUTOTEST cavalry voices missing: %s; hoof step set %s (files %d), foot step set %s" % [str(silent), hoof,
					(AssetCache.soundset(hoof).get("files", []) as Array).size(), foot])
			"wagon_walk":
				for unit: Unit in _cavalry:
					unit.set_physics_process(false)
					unit.visual.set_locomotion_speed(step[2])
			"wagon_work":
				for unit: Unit in _cavalry:
					unit.set_physics_process(step[2] == "")
					unit.visual.set_work(step[2])
			"wagon_state":
				for unit: Unit in _cavalry:
					var shown: Array[String] = []
					for child in unit.visual.get_children():
						if child is Node3D and (child as Node3D).visible and not (child as Node3D).find_children("*", "MeshInstance3D", true, false).is_empty():
							shown.append(str(child.name))
					print("AUTOTEST settler wagon %s: travelling %s, shown %s, attachments %s, loco %s" % [step[2], str(unit.visual.is_travelling()), str(shown), str(unit.visual.visible_attachments()), unit.visual.loco_state()])
			"wagon_follow_shot":
				var at: Vector3 = _cavalry[0].global_position
				await _camera_shot(step[2], at + Vector3(-4, 3, 5), at + Vector3.UP, 50.0)
			"wagon_row":
				var placed: Array[String] = []
				_cavalry.clear()
				var names: Array = step[2]
				for index in names.size():
					var name := str(names[index])
					if AssetCache.unit(name).is_empty():
						continue
					var at := Vector3((index - (names.size() - 1) * 0.5) * 6.0, 0, -22)
					var unit: Unit = main.spawn(name, at, {"Civ": "german" if name == "WarWagon" else "british"}, GameConfig.LOCAL_PLAYER)
					unit.rotation.y = 0.0
					placed.append(name)
					_cavalry.append(unit)
				print("AUTOTEST wagons lined up: %s" % ", ".join(placed))
			"material_probe":
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit == null or not (step[2] as Array).has(unit.unit_name):
						continue
					for mesh: MeshInstance3D in unit.find_children("*", "MeshInstance3D", true, false):
						for surface in mesh.mesh.get_surface_count():
							var base := mesh.mesh.surface_get_material(surface)
							var override := mesh.get_surface_override_material(surface)
							var extras: Variant = base.get_meta("extras", {}) if base else {}
							print("AUTOTEST material %s %s/%d: material %s, override %s, extras %s" % [unit.unit_name, mesh.name, surface,
								base.resource_name if base else "none", (override as ShaderMaterial).shader.resource_path if override is ShaderMaterial else str(override),
								str(extras)])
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
			"port_shore":
				var player: int = GameConfig.LOCAL_PLAYER
				var ports: Array = Economy.buildings_for(player).filter(func(name: String) -> bool: return Placement.is_water_building(name))
				var half := WorldMap.half_extents()
				var counts := {}
				var first := {}
				var x := -half.x
				while x <= half.x:
					var z := -half.y
					while z <= half.y:
						var point := Vector3(x, WorldMap.height(x, z), z)
						for name: String in ports + ["Dock"]:
							if Placement.problem(main, name, point, 0.0, player, false) == "":
								counts[name] = int(counts.get(name, 0)) + 1
								if not first.has(name):
									first[name] = point
						z += 4.0
					x += 4.0
				var built: Array[String] = []
				for name: String in ports:
					var placed: Building = main.place_building(name, first[name], player, true, 0.0) if first.has(name) else null
					built.append("%s %s" % [name, str(placed.global_position.snapped(Vector3.ONE)) if placed else "not placed"])
				print("AUTOTEST port shore: civ %s, water cells %d, port buildings %s, shore spots %s, built %s" % [Techs.civ_of(player), WaterGrid.current.open_cells if WaterGrid.current else 0, str(ports), str(counts), ", ".join(built)])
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
			"longbow_cycle":
				await _longbow_cycle()
			"camera_shot":
				await _camera_shot(step[2][0], step[2][1], step[2][2], step[2][3])
			"waypoints":
				var origin: Vector3 = main.hero.global_position
				main.rts.order_move(origin + Vector3(8, 0, -6))
				main.rts.order_move(origin + Vector3(16, 0, 4), true)
				main.rts.order_move(origin + Vector3(4, 0, 12), true)
				var sizes: Array = main.rts.selected.map(func(u: Unit) -> int: return (u.controller as AIController).queue.size())
				print("AUTOTEST waypoints: %d units, queue sizes %s, route points %d" % [main.rts.selected.size(), str(sizes), WaypointPath.route_of(main.rts.selected).size()])
			"waypoints_report":
				var map: Minimap = main.hud.find_children("*", "Minimap", true, false)[0] if not main.hud.find_children("*", "Minimap", true, false).is_empty() else null
				var kinds := {}
				for marker: Dictionary in map._markers(main.fog) if map else []:
					kinds[marker["kind"]] = int(kinds.get(marker["kind"], 0)) + 1
				print("AUTOTEST minimap markers: %s; routes %d; sample tip '%s'" % [str(kinds), TradeRoutes.current.routes.size() if TradeRoutes.current else 0, str(map._markers(main.fog)[0]["label"]) if map and not map._markers(main.fog).is_empty() else ""])
			"hud_extras":
				await _hud_extras_test()
			"solid":
				await _solid_test()
			"native_spawn":
				await _native_spawn_test()
			"under_audit":
				await _under_audit(bool(step[2]))
			"under_shots":
				var count := 0
				for node in get_tree().get_nodes_in_group("buildings"):
					if count >= int(step[2]):
						break
					var building := node as Node3D
					var reach: float = float(building.get("radius")) if building.get("radius") != null else 4.0
					var base := building.global_position
					await _camera_shot("under_%02d_%s" % [count, str(building.name).validate_filename()], base + Vector3(reach + 1.5, 0.4, reach * 0.4), base + Vector3(0.0, reach * 0.9, 0.0), 70.0)
					count += 1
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
			"ai_tech_report":
				var bot: EnemyAI = main.enemy_ai
				var researched: Array = Techs.active_list(bot.player).filter(func(name: String) -> bool: return not Techs.entry(name).get("flags", []).has("Shadow") and Techs.entry(name).get("cost", {}).size() > 0)
				print("AUTOTEST ai techs %s: researched %s" % [Techs.civ_of(bot.player), ", ".join(researched)])
				print("AUTOTEST ai techs: research decisions %s" % ", ".join(bot.log_lines.filter(func(line: String) -> bool: return line.begins_with("research"))))
			"tc_shot_setup":
				var tc: Building = main.town_center
				var toward := Vector3(1, 0, 0.4).normalized()
				var spot: Vector3 = tc.global_position + toward * (tc.radius + 8.0)
				var enemy: Unit = main.spawn("Musketeer", spot, {}, GameConfig.ENEMY_PLAYER)
				enemy.aggressive = false
				enemy.max_hp = 100000.0
				enemy.hp = 100000.0
				_tc_enemy = enemy
				print("AUTOTEST tc shot: TC at %s height %.1f, launch point toward the enemy %s" % [str(tc.global_position.snapped(Vector3.ONE * 0.1)), tc.height, str(tc.launch_point(enemy.chest_position()).snapped(Vector3.ONE * 0.1))])
			"tc_shot_wait":
				var tc: Building = main.town_center
				var waited := 0.0
				while tc._fire_cooldown <= 0.0 and waited < 10.0:
					await get_tree().physics_frame
					waited += get_physics_process_delta_time()
				var launch := tc.launch_point(_tc_enemy.chest_position())
				print("AUTOTEST tc shot: fired after %.2f s from %s (%.1f m above the ground)" % [waited, str(launch.snapped(Vector3.ONE * 0.1)), launch.y - tc.global_position.y])
				var toward := (_tc_enemy.chest_position() - launch)
				toward.y = 0.0
				toward = toward.normalized()
				print("AUTOTEST tc shot: musketshot set present %s" % AoeParticles.has_set(UnitVisual.MUSKET_SET))
				await get_tree().create_timer(0.08).timeout
				await _camera_shot(step[2], launch + toward * 7.0 + toward.cross(Vector3.UP) * 2.5 + Vector3(0, 0.8, 0), launch, 50.0)
				await get_tree().create_timer(0.5).timeout
				await _camera_shot(step[2] + "_later", launch + toward * 7.0 + toward.cross(Vector3.UP) * 2.5 + Vector3(0, 0.8, 0), launch, 50.0)
			"ship_report":
				var me: int = GameConfig.LOCAL_PLAYER
				var transit := HomeCity.in_transit(me)
				var finished_centers := get_tree().get_nodes_in_group("buildings").filter(func(node: Node) -> bool: return node is Building and (node as Building).player == me and (node as Building).unit_name == "TownCenter" and (node as Building).is_complete()).size()
				print("AUTOTEST ship %s: xp %.0f / %.0f, ready %d, total %.0f, sent %s, transit %s, settlers %d, wagons %d, town centers %d (%d finished)" % [step[2], HomeCity.xp(me), HomeCity.next_cost(me),
					HomeCity.ready_count(me), HomeCity.total_xp(me), str(HomeCity.state(me).get("sent", [])), str(transit.get("card", "-")),
					Economy.count_of(me, Economy.villager_for(me)), Economy.count_of(me, "CoveredWagon"), Economy.count_of(me, "TownCenter"), finished_centers])
			"ship_bounty":
				var me: int = GameConfig.LOCAL_PLAYER
				var before := HomeCity.total_xp(me)
				var foe: Unit = main.spawn("Musketeer", main.hero.global_position + Vector3(4, 0, 0), {}, GameConfig.ENEMY_PLAYER)
				foe.take_damage(10000.0, "Ranged", main.hero)
				var after_kill := HomeCity.total_xp(me)
				var manor: Building = main.place_building(Economy.house_for(me), main.town_center.global_position + Vector3(-14, 0, 12), me, false, 0.0)
				if manor:
					manor.add_build(manor.build_points + 1.0)
				print("AUTOTEST ship bounty: kill +%.0f XP (Musketeer bounty %s), house built +%.0f XP (build bounty %s)" % [after_kill - before,
					str(Techs.proto(GameConfig.ENEMY_PLAYER, "Musketeer").get("bounty")), HomeCity.total_xp(me) - after_kill,
					str(Techs.proto(me, Economy.house_for(me)).get("buildbounty"))])
			"ship_xp":
				HomeCity.add_xp(GameConfig.LOCAL_PLAYER, float(step[2]))
			"ship_menu":
				main.hud.toggle_shipment_menu()
				await get_tree().create_timer(0.4).timeout
				await _shot(step[2])
				main.hud.toggle_shipment_menu()
			"ship_send":
				var me: int = GameConfig.LOCAL_PLAYER
				var card := HomeCity.best_card(me)
				print("AUTOTEST ship send %s (%s): '%s'; deck %s" % [card, HomeCity.card_text(card), HomeCity.send(me, card), str(HomeCity.deck(me))])
			"ship_wagon":
				var me: int = GameConfig.LOCAL_PLAYER
				HomeCity.add_xp(me, 2000.0)
				var deck: Array = HomeCity.state(me)["deck"]
				if not deck.has("HCShipCoveredWagons"):
					deck.append("HCShipCoveredWagons")
				Economy.ages[me] = 2
				Economy.age_reached.emit(me, 2)
				print("AUTOTEST ship wagon card: '%s'" % HomeCity.send(me, "HCShipCoveredWagons"))
			"ship_wagon_build":
				var me: int = GameConfig.LOCAL_PLAYER
				var wagon: Unit = null
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.player == me and unit.is_wagon():
						wagon = unit
				if wagon == null:
					print("AUTOTEST ship wagon: no wagon arrived")
				else:
					var random := RandomNumberGenerator.new()
					random.seed = 4
					var spot: Variant = Placement.find_spot(main, "TownCenter", main.town_center.global_position, 0.0, me, 40.0, 90.0, random)
					main.rts.select([wagon])
					main.session.placer.begin("TownCenter", wagon)
					main.session.placer.update(spot, 0.0)
					var reason: String = main.session.placer.reason
					var free_cost: Dictionary = main.session.placer.cost()
					var placed: Building = main.session.placer.confirm([wagon])
					print("AUTOTEST ship wagon builds %s: wagon can build %s, placed %s ('%s'), placer cost %s, limit '%s', wood %d" % [str(spot), str(wagon.special_buildings()),
						placed != null, reason, str(free_cost), Economy.limit_problem(me, "TownCenter"), Economy.amount(me, "Wood")])
			"frontier_report":
				var routes: TradeRoutes = main.trade_routes
				var kinds := {}
				for socket: Dictionary in routes.sockets:
					kinds[socket["proto"]] = int(kinds.get(socket["proto"], 0)) + 1
				print("AUTOTEST frontier %s: map types %s, %d trade routes (%s), sockets %s" % [MatchSetup.map_id, str(WorldMap.data.map_types), routes.routes.size(),
					", ".join(routes.routes.map(func(route: Dictionary) -> String: return "%s %.0f m, %d travelers" % [routes.route_type(route), route["length"], (route["travelers"] as Array).size()])),
					str(kinds)])
				var lines: Array[String] = []
				for treasure: Dictionary in main.treasures.treasures:
					lines.append("%s (%s %s %d, %d guards)" % [treasure["nugget"]["name"], treasure["nugget"]["type"], treasure["nugget"].get("resource", ""),
						int(treasure["nugget"].get("amount", 0)), (treasure["guards"] as Array).size()])
				print("AUTOTEST frontier treasures %d: %s" % [lines.size(), "; ".join(lines.slice(0, 12))])
				print("AUTOTEST frontier TradingPost buildable: %s; explorer builds %s" % [Economy.buildings_for(GameConfig.LOCAL_PLAYER).has("TradingPost"), str(main.hero.special_buildings())])
				var saloon_units := Economy.trainable_for(GameConfig.LOCAL_PLAYER).filter(func(name: String) -> bool: return name.begins_with("Saloon") or name.begins_with("Merc"))
				print("AUTOTEST frontier Saloon can train: %s; map mercs %s" % [str(saloon_units), str(WorldMap.data.mercs)])
			"traveler_probe":
				var route: Dictionary = main.trade_routes.routes[0]
				var holder: Node3D = route["travelers"][0]
				for mesh: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
					var box := mesh.global_transform * mesh.get_aabb()
					print("AUTOTEST traveler %s mesh %s skin %s aabb size %s at %s, skeleton %s" % [holder.name, mesh.name, mesh.skin != null, str(box.size.snapped(Vector3.ONE * 0.1)),
						str(box.position.snapped(Vector3.ONE * 0.1)), str(mesh.skeleton)])
				var skeletons := holder.find_children("*", "Skeleton3D", true, false)
				if not skeletons.is_empty():
					var skeleton := skeletons[0] as Skeleton3D
					var far: Array[String] = []
					for bone in skeleton.get_bone_count():
						var pose := skeleton.get_bone_global_pose(bone)
						if pose.origin.length() > 6.0:
							far.append("%s %s rest %s parent %s" % [skeleton.get_bone_name(bone), str(pose.origin.snapped(Vector3.ONE * 0.1)),
								str(skeleton.get_bone_global_rest(bone).origin.snapped(Vector3.ONE * 0.1)), skeleton.get_bone_name(skeleton.get_bone_parent(bone))])
					print("AUTOTEST traveler bones %d, far bones: %s" % [skeleton.get_bone_count(), ", ".join(far.slice(0, 10))])
			"frontier_route_shot":
				var routes: TradeRoutes = main.trade_routes
				if not routes.routes.is_empty():
					var route: Dictionary = routes.routes[0]
					var travelers: Array = route["travelers"]
					var target: Vector3 = (travelers[0] as Node3D).global_position if not travelers.is_empty() else routes.point_at(route, float(route["length"]) * 0.5)
					await _camera_shot(step[2], target + Vector3(-10, 9, 11), target, 55.0)
			"train_setup":
				var routes: TradeRoutes = main.trade_routes
				for index in routes.routes.size():
					routes._set_level(index, 2 if step[2] == null else int(step[2]))
					var route: Dictionary = routes.routes[index]
					route["s"] = float(route["length"]) * 0.5 + float(route["train_length"]) * 0.5
					route["dir"] = 1.0
				print("AUTOTEST train setup: %d routes, kinds %s" % [routes.routes.size(), str(routes.routes.map(func(route: Dictionary) -> String: return routes.route_type(route)))])
			"train_report":
				var routes: TradeRoutes = main.trade_routes
				for route: Dictionary in routes.routes:
					var track: MeshInstance3D = route["track"]
					var track_vertices := 0
					if track and track.mesh:
						track_vertices = (track.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					print("AUTOTEST train %s: %s length %.0f m, train %.1f m, rail top %.2f, track vertices %d, s %.1f dir %+d" % [step[2], routes.route_type(route), route["length"],
						route["train_length"], route["rail_top"], track_vertices, route["s"], int(route["dir"])])
					var previous: Node3D = null
					for node: Node3D in route["travelers"]:
						var projected := routes._project(route, node.global_position)
						var along := projected.x
						var path_point := routes.point_at(route, along)
						var gap := node.global_position.distance_to(previous.global_position) if previous else 0.0
						print("AUTOTEST train car %s: offset %.1f, visible %s, along %.1f, off path %.2f m, above path %.2f m, floor %.2f, gap %.2f m, pitch %.1f" % [node.name,
							float(node.get_meta("offset", 0.0)), node.visible, along, projected.y, node.global_position.y - path_point.y, float(node.get_meta("floor", 0.0)), gap,
							rad_to_deg(node.global_basis.get_euler().x)])
						previous = node
			"coach_probe":
				var routes: TradeRoutes = main.trade_routes
				for route: Dictionary in routes.routes:
					for node: Node3D in route["travelers"]:
						var box := TradeRoutes.bounds(node.get_child(0) as Node3D, node)
						print("AUTOTEST coach %s: holder %s, mesh box %s size %s" % [node.name, str(node.global_position.snapped(Vector3.ONE * 0.1)),
							str(box.get_center().snapped(Vector3.ONE * 0.1)), str(box.size.snapped(Vector3.ONE * 0.1))])
						for skeleton: Skeleton3D in node.find_children("*", "Skeleton3D", true, false):
							var lines: Array[String] = []
							for bone in mini(skeleton.get_bone_count(), 40):
								var pose := skeleton.global_transform * skeleton.get_bone_global_pose(bone)
								lines.append("%s %s (rest %s)" % [skeleton.get_bone_name(bone), str((pose.origin - node.global_position).snapped(Vector3.ONE * 0.1)),
									str(skeleton.get_bone_global_rest(bone).origin.snapped(Vector3.ONE * 0.1))])
							print("AUTOTEST coach bones: %s" % "; ".join(lines))
						for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
							print("AUTOTEST coach mesh %s: surfaces %d, triangles %d" % [mesh.name, mesh.mesh.get_surface_count(),
								(mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3])
			"campaign_report":
				var campaign: Campaign = main.campaign
				if campaign == null:
					print("AUTOTEST campaign %s: this map has no triggers" % step[2])
					continue
				print("AUTOTEST campaign %s players: %s" % [step[2], str(MatchSetup.players().map(func(player: int) -> String: return "%d bot %s script '%s' tc %s" % [player, MatchSetup.is_bot(player), str(WorldMap.data.player_ai.get(str(player), {}).get("script", "")), main._owns_town_center(player)]))])
				if not main.scenario_ais.is_empty():
					print("AUTOTEST campaign %s scenario AI: %s" % [step[2], str(main.scenario_ais.map(func(army: ScenarioAI) -> String: return "%d %s attacks %s waves %d, %s" % [army.player, army.script_name, army.attacks_allowed, army.waves, str(army.log_lines.slice(-3))]))])
				if campaign.cinematic:
					print("AUTOTEST campaign %s cinematic: playing %s, camera current %s, letterbox %s, controls locked %s, tracks %d, AI %s" % [step[2],
						campaign.cinematic.playing(), campaign.cinematic.camera.current, campaign.cinematic.letterboxed, GameConfig.controls_locked,
						campaign.map.camera_tracks.size(), str(main.bots.map(func(bot: EnemyAI) -> String: return "%d %s age<=%d attacks %s" % [bot.player, bot.script_name, bot.max_age, bot.attacks_allowed]))])
				var active := 0
				for id: int in campaign.triggers:
					if bool(campaign.triggers[id]["on"]):
						active += 1
				var owned := {}
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.is_alive():
						owned[unit.player] = int(owned.get(unit.player, 0)) + 1
				var top: Array = campaign.unsupported.keys()
				top.sort_custom(func(a: String, b: String) -> bool: return int(campaign.unsupported[a]) > int(campaign.unsupported[b]))
				print("AUTOTEST campaign %s: %d triggers, %d active, %d fired, %d named objects, %d armies, outcome '%s', hero %s, units per player %s" % [step[2],
					campaign.triggers.size(), active, campaign.fired, campaign.named.size(), campaign.armies.size(), campaign.finished, main.hero.unit_name, str(owned)])
				var panel: Label = main.hud.get("_objectives")
				print("AUTOTEST campaign objectives: %s, panel %s" % [str(campaign.objective_lines()), "none" if panel == null else "visible %s at %s size %s text %s" % [panel.get_parent().visible, str(panel.get_parent().position), str(panel.get_parent().size), panel.text.replace(char(10), " | ")]])
				print("AUTOTEST campaign quest vars %s, unsupported %s" % [str(campaign.quest_vars), str(top.slice(0, 12).map(func(kind: String) -> String: return "%s x%d" % [kind, int(campaign.unsupported[kind])]))])
			"cliff_report":
				var cliffs: Cliffs = main.field.cliffs
				var vertex_total := 0
				var backdrop_total := 0
				for chunk: MeshInstance3D in cliffs.get_children():
					if chunk.mesh == null or chunk.mesh.get_surface_count() == 0:
						continue
					var count := (chunk.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					if chunk.name.begins_with("Backdrop"):
						backdrop_total += count
					else:
						vertex_total += count
				print("AUTOTEST cliff backdrop: %d vertices" % backdrop_total)
				var best := Vector2i(-1, -1)
				var best_count := 0
				for tile: Vector2i in cliffs.tiles:
					var near := 0
					for other in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
						if cliffs.tiles.has(tile + other):
							near += 1
					if near > best_count:
						best_count = near
						best = tile
				if OS.get_cmdline_user_args().has("--cliff-near-hero"):
					var closest := INF
					for tile: Vector2i in cliffs.tiles:
						var gap := cliffs.vertex(tile.x, tile.y).distance_to(main.hero.global_position)
						if gap < closest:
							closest = gap
							best = tile
				_cliff_tile = best
				print("AUTOTEST cliffs: grid %dx%d step %.2f m, %d cliff tiles %s, %d chunks, %d vertices, densest tile %s" % [cliffs.columns, cliffs.rows, cliffs.step,
					cliffs.tiles.size(), str(cliffs.counts), cliffs.get_child_count(), vertex_total, str(best)])
			"cliff_shot":
				var cliffs: Cliffs = main.field.cliffs
				if _cliff_tile.x < 0:
					print("AUTOTEST %s: no cliff on this map" % step[2][0])
					continue
				var info: Dictionary = cliffs.tiles[_cliff_tile]
				var corner := cliffs.vertex(_cliff_tile.x, _cliff_tile.y)
				var center := corner + Vector3(cliffs.step * 0.5, 0.0, cliffs.z_sign * cliffs.step * 0.5)
				var low := Vector3.ZERO
				var high := Vector3.ZERO
				var low_count := 0
				var high_count := 0
				for index in 4:
					var offset: Vector2i = Cliffs.CORNERS[index]
					var at := cliffs.vertex(_cliff_tile.x + offset.x, _cliff_tile.y + offset.y)
					if float(info["top"][index]) == at.y and float(info["bottom"][index]) != at.y:
						high += at
						high_count += 1
					else:
						low += at
						low_count += 1
				low /= maxf(low_count, 1)
				high /= maxf(high_count, 1)
				var outward := Vector3(low.x - high.x, 0.0, low.z - high.z).normalized() if (low - high).length() > 0.01 else Vector3.FORWARD
				var bottom := minf(float(info["bottom"].min()), float(info["bottom"].max()))
				var top := float(info["top"].max())
				center.y = (bottom + top) * 0.5
				print("AUTOTEST cliff tile %s: %s turn %d, bottom %.1f top %.1f m, faces %s" % [str(_cliff_tile), info["piece"], int(info["turn"]), bottom, top, str(outward.snapped(Vector3.ONE * 0.01))])
				match str(step[2][1]):
					"face":
						await _camera_shot(step[2][0], center + outward * 14.0 + Vector3.UP * 3.0, center, 55.0)
					"above":
						await _camera_shot(step[2][0], center + outward * 10.0 + Vector3.UP * 16.0, center, 55.0)
					"wide":
						await _camera_shot(step[2][0], center + outward * 40.0 + outward.cross(Vector3.UP) * 20.0 + Vector3.UP * 22.0, center, 55.0)
					"top":
						await _camera_shot(step[2][0], center + outward * 0.5 + Vector3.UP * 24.0, center, 50.0)
					"low":
						var ground := Vector3(center.x, bottom + 1.6, center.z)
						await _camera_shot(step[2][0], ground + outward * 9.0 + outward.cross(Vector3.UP) * 7.0, ground + Vector3.UP * 1.5 - outward.cross(Vector3.UP) * 2.0, 60.0)
			"route_end_shot":
				var routes: TradeRoutes = main.trade_routes
				var route: Dictionary = routes.routes[0]
				var cap := float(route.get("cap", 0.0))
				var length := float(route["length"])
				var ribbon: MeshInstance3D = route["mesh"]
				var ends: Node3D = route.get("ends")
				var track: MeshInstance3D = route["track"]
				var track_end := Vector3.ZERO
				if track and track.mesh:
					var track_vertices: PackedVector3Array = track.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
					track_end = track_vertices[0]
				print("AUTOTEST route end %s: %s length %.0f m, cap %.1f m, ribbon surfaces %d, end models %d, track starts %.1f m from the route start" % [step[2][0], routes.route_type(route), length, cap,
					ribbon.mesh.get_surface_count() if ribbon and ribbon.mesh else 0, ends.get_child_count() if ends else 0,
					Vector2(track_end.x, track_end.z).distance_to(Vector2(routes.point_at(route, 0.0).x, routes.point_at(route, 0.0).z)) if track else -1.0])
				if ends:
					for model: Node3D in ends.get_children():
						print("AUTOTEST route end model at %s, x axis %s, scale %.2f" % [str(model.global_position.snapped(Vector3.ONE * 0.1)), str(model.global_basis.x.normalized().snapped(Vector3.ONE * 0.01)), model.global_basis.x.length()])
				var which := int(step[2][1])
				var tip := 0.0 if which != 1 else length
				var inward := 1.0 if which != 1 else -1.0
				var target := routes.point_at(route, tip + inward * maxf(cap, 8.0) * 0.45)
				var back := routes.point_at(route, tip + inward * maxf(cap, 8.0) * 2.2)
				var along := (target - back).normalized()
				var side := along.cross(Vector3.UP).normalized()
				if which == 2:
					var seam := routes.point_at(route, tip + inward * cap)
					await _camera_shot(step[2][0], seam + side * 5.0 - along * 2.0 + Vector3.UP * 2.0, seam + along * 3.0, 55.0)
				else:
					await _camera_shot(step[2][0], back + side * 6.0 + Vector3.UP * 14.0, target, 55.0)
			"train_shot":
				var routes: TradeRoutes = main.trade_routes
				var route: Dictionary = routes.routes[0]
				var travelers: Array = route["travelers"]
				var engine: Node3D = travelers[0]
				var forward := -engine.global_basis.z
				var side := forward.cross(Vector3.UP).normalized()
				match str(step[2][1]):
					"engine":
						var target := engine.global_position + Vector3.UP * 1.5
						await _camera_shot(step[2][0], target + side * 8.0 + forward * 6.0 + Vector3.UP * 3.0, target, 55.0)
					"side":
						var middle: Node3D = travelers[travelers.size() / 2]
						await _camera_shot(step[2][0], middle.global_position + side * 30.0 + Vector3.UP * 12.0, middle.global_position, 55.0)
					"rear":
						var last: Node3D = travelers[travelers.size() - 1]
						var target := last.global_position + Vector3.UP * 1.0
						await _camera_shot(step[2][0], target - side * 7.0 - forward * 7.0 + Vector3.UP * 3.5, target, 55.0)
					"bogie":
						var last: Node3D = travelers[travelers.size() - 1]
						var low := last.global_position + Vector3.UP * 0.6
						await _camera_shot(step[2][0], low + side * 4.0 - forward * 1.5, low, 50.0)
					"coal":
						var coal: Node3D = travelers[1]
						var low := coal.global_position + Vector3.UP * 0.7
						await _camera_shot(step[2][0], low + side * 3.0 + forward * 0.5, low, 50.0)
					"curve":
						var best_along := float(route["length"]) * 0.5
						var best_turn := 0.0
						var along := 12.0
						while along < float(route["length"]) - 12.0:
							var a := routes.point_at(route, along - 10.0)
							var b := routes.point_at(route, along)
							var c := routes.point_at(route, along + 10.0)
							var turn := absf(Vector2(b.x - a.x, b.z - a.z).angle_to(Vector2(c.x - b.x, c.z - b.z)))
							if turn > best_turn:
								best_turn = turn
								best_along = along
							along += 2.0
						var at := routes.point_at(route, best_along)
						print("AUTOTEST train sharpest curve %.0f deg over 20 m at %.0f m" % [rad_to_deg(best_turn), best_along])
						await _camera_shot(step[2][0], at + Vector3(-9, 11, 9), at, 55.0)
					"overview":
						var at := routes.point_at(route, float(route["length"]) * 0.5)
						await _top_shot_at(step[2][0], at, 90.0)
			"frontier_treasure_shot":
				for treasure: Dictionary in main.treasures.treasures:
					if not (treasure["guards"] as Array).is_empty():
						var at: Vector3 = treasure["at"]
						await _camera_shot(step[2], at + Vector3(-6, 5, 7), at, 55.0)
						break
			"frontier_village_shot":
				for socket: Dictionary in main.trade_routes.sockets:
					if str(socket["subciv"]) != "":
						var at: Vector3 = socket["at"]
						await _camera_shot(step[2], at + Vector3(-16, 14, 18), at, 55.0)
						break
			"frontier_collect":
				var me: int = GameConfig.LOCAL_PLAYER
				_frontier_before = {"Food": Economy.amount(me, "Food"), "Wood": Economy.amount(me, "Wood"), "Gold": Economy.amount(me, "Gold"), "XP": HomeCity.total_xp(me),
					"units": get_tree().get_nodes_in_group("units").size()}
				for index in main.treasures.treasures.size():
					var treasure: Dictionary = main.treasures.treasures[index]
					if treasure["done"]:
						continue
					for guard: Unit in treasure["guards"]:
						if is_instance_valid(guard):
							guard.take_damage(100000.0, "Ranged", main.hero)
					_frontier_index = index
					main.hero.global_position = (treasure["at"] as Vector3) + Vector3(1.0, 0.2, 0.0)
					print("AUTOTEST frontier collecting %s (%s)" % [treasure["nugget"]["name"], treasure["nugget"]["type"]])
					break
			"frontier_collected":
				var me: int = GameConfig.LOCAL_PLAYER
				var treasure: Dictionary = main.treasures.treasures[_frontier_index] if _frontier_index >= 0 else {}
				print("AUTOTEST frontier collected %s: food %+d wood %+d gold %+d XP %+d units %+d, explorer hp %d" % [treasure.get("done", false),
					Economy.amount(me, "Food") - float(_frontier_before["Food"]), Economy.amount(me, "Wood") - float(_frontier_before["Wood"]),
					Economy.amount(me, "Gold") - float(_frontier_before["Gold"]), HomeCity.total_xp(me) - float(_frontier_before["XP"]),
					get_tree().get_nodes_in_group("units").size() - int(_frontier_before["units"]), main.hero.max_hp])
			"frontier_post":
				var me: int = GameConfig.LOCAL_PLAYER
				var wanted_native: bool = step[2] == "native"
				var target: Dictionary = {}
				for socket: Dictionary in main.trade_routes.sockets:
					if (str(socket["subciv"]) != "") == wanted_native and not is_instance_valid(socket["post"]):
						target = socket
						break
				if target.is_empty():
					print("AUTOTEST frontier: no %s socket" % step[2])
				else:
					Economy.add(me, "Wood", 5000.0)
					Economy.add(me, "Food", 5000.0)
					Economy.add(me, "Gold", 5000.0)
					var problem := Placement.problem(main, "TradingPost", target["at"], float(target["yaw"]), me)
					var post: Building = main.place_building("TradingPost", target["at"], me, false, float(target["yaw"]))
					post.add_build(post.build_points + 1.0)
					_frontier_post = post
					_frontier_xp = HomeCity.total_xp(me)
					await get_tree().physics_frame
					print("AUTOTEST frontier post on %s: placement '%s', complete %s, socket route %d, trains %s, techs %s" % [target["proto"], problem, post.is_complete(),
						int(post.get_meta("socket_route", -1)), str(post.trains), str(post.techs_offered())])
			"frontier_post_report":
				var me: int = GameConfig.LOCAL_PLAYER
				var routes: TradeRoutes = main.trade_routes
				print("AUTOTEST frontier %s: XP from the route %+d, route level %s, travelers %s" % [step[2], HomeCity.total_xp(me) - _frontier_xp, str(routes.levels()),
					str(routes.routes.map(func(route: Dictionary) -> Array: return (route["travelers"] as Array).map(func(node: Node) -> String: return node.name)))])
				_frontier_xp = HomeCity.total_xp(me)
			"frontier_upgrade":
				var me: int = GameConfig.LOCAL_PLAYER
				Economy.ages[me] = 3
				Economy.age_reached.emit(me, 3)
				await get_tree().physics_frame
				var tech := "TradeRouteUpgrade%d" % int(step[2])
				print("AUTOTEST frontier research %s: '%s' (offered %s)" % [tech, _frontier_post.research(tech) if _frontier_post else "no post", str(_frontier_post.techs_offered() if _frontier_post else [])])
			"frontier_native_report":
				var me: int = GameConfig.LOCAL_PLAYER
				var post: Building = _frontier_post
				var natives := Techs.active_list(me).filter(func(name: String) -> bool: return name.begins_with("Native"))
				print("AUTOTEST frontier native post: %s; active %s; trains %s; techs %s" % [post.get_meta("socket_subciv", "") if post else "-", str(natives),
					str(post.trains if post else []), str(post.techs_offered() if post else [])])
			"harvest_setup":
				await _harvest_setup()
			"harvest_report":
				_harvest_report()
			"harvest_shot":
				var animal: ResourceSite = null
				for entry: Dictionary in _harvest:
					var candidate_ref: Variant = entry["site"]
					var candidate: ResourceSite = candidate_ref if is_instance_valid(candidate_ref) else null
					if candidate and candidate.huntable:
						animal = candidate
						break
				if animal:
					await _camera_shot(step[2], animal.global_position + Vector3(-6, 6, 7), animal.global_position, 55.0)
			"tech_audit":
				_tech_audit()
			"tech_setup":
				await _tech_setup()
			"tech_research":
				_tech_research(step[2])
			"tech_report":
				_tech_report(step[2])
			"tech_age":
				var player: int = GameConfig.LOCAL_PLAYER
				Economy.ages[player] = int(step[2])
				Economy.age_reached.emit(player, int(step[2]))
				Economy.add(player, "Food", 20000.0)
				Economy.add(player, "Wood", 20000.0)
				Economy.add(player, "Gold", 20000.0)
				await get_tree().create_timer(0.2).timeout
				print("AUTOTEST techs age now %s, active age techs: %s" % [Economy.age_name(player), ", ".join(Techs.active_list(player).filter(func(name: String) -> bool: return name.ends_with("ize") or name.begins_with("Colonialize") or name.begins_with("Fortressize") or name.begins_with("Industrialize") or name.begins_with("Imperialize")))])
			"tech_shot":
				var target: Building = _tech_buildings.get(step[2][1])
				if target:
					main.rts.select_building(target)
					main.rig.focus_on(target.global_position)
					await get_tree().create_timer(0.6).timeout
					await _shot(step[2][0])
			"tech_civ":
				await _tech_civ()
			"tech_civ_report":
				_tech_civ_report()
			"inspect_ransom":
				await _inspect_ransom_test()
			"quit":
				print("AUTOTEST done")
				get_tree().quit()


var _harvest: Array[Dictionary] = []
const AGE_GRID_CENTER := Vector3(0.0, 0.0, -45.0)
const AGE_GRID_COLUMNS := 5
const AGE_GRID_STEP := 17.0
var _age_buildings: Array[Building] = []
var _cavalry: Array[Unit] = []
var _patients: Array[Unit] = []
var _factory: Building = null
var _pen: Building = null
var _herds: Array[ResourceSite] = []
var _herd_food := 0.0
var _hero_hp := 0.0
var _wall_from := Vector3.ZERO
var _wonder_offered := 0
var _wall_to := Vector3.ZERO
var _factory_before: Dictionary = {}
var _age_center := AGE_GRID_CENTER
var _frontier_before: Dictionary = {}
var _frontier_index := -1
var _frontier_post: Building = null
var _frontier_xp := 0.0
var _tc_enemy: Unit = null


func _harvest_setup() -> void:
	var names: Array[String] = []
	for name: String in AssetCache.manifest.get("units", {}):
		var proto: Dictionary = AssetCache.unit(name).get("proto", {})
		var types := Techs.types_of(name)
		if proto.get("initialresource") == null or types.has("building") or types.has("abstractfish") or types.has("abstractwhale"):
			continue
		names.append(name)
	names.sort()
	var spots: Array[Vector3] = []
	var extent := WorldMap.half_extents() - Vector2(12.0, 12.0)
	var x := -extent.x
	while spots.size() < names.size() and x < extent.x:
		var z := -extent.y
		while spots.size() < names.size() and z < extent.y:
			var at := Vector3(x, 0.0, z)
			var clear: bool = main.starts.values().all(func(start: Vector3) -> bool: return Vector2(start.x - at.x, start.z - at.z).length() > 30.0)
			if clear and at.length() > 25.0 and not WorldMap.is_water(at.x, at.z) and not WorldMap.near_water(at.x, at.z, 1.5) and Placement.slope(at, 2.0) < 1.0:
				spots.append(at)
			z += 6.0
		x += 6.0
	for index in mini(names.size(), spots.size()):
		var site: ResourceSite = main.place_resource(names[index], spots[index])
		if site == null:
			print("AUTOTEST harvest: %s could not be placed" % names[index])
			continue
		var settler: Unit = main.spawn_settler(spots[index] + Vector3(2.5, 0.0, 0.0))
		_harvest.append({"name": names[index], "site": site, "settler": settler, "amount": site.amount, "family": site.family(), "anim": site.work_anim(),
			"rate": settler.gather_rate_for(site)})
	main.field.bake_now()
	await get_tree().physics_frame
	for entry: Dictionary in _harvest:
		(entry["settler"] as Unit).controller.command(Command.gather(entry["site"]))
	print("AUTOTEST harvest: %d resource types placed (%d spots), food %d wood %d gold %d" % [_harvest.size(), spots.size(),
		Economy.amount(GameConfig.LOCAL_PLAYER, "Food"), Economy.amount(GameConfig.LOCAL_PLAYER, "Wood"), Economy.amount(GameConfig.LOCAL_PLAYER, "Gold")])


func _harvest_report() -> void:
	var failed: Array[String] = []
	var by_family := {}
	for entry: Dictionary in _harvest:
		var site_ref: Variant = entry["site"]
		var site: ResourceSite = site_ref if is_instance_valid(site_ref) else null
		var settler: Unit = entry["settler"]
		var left := site.amount if is_instance_valid(site) else 0.0
		var taken := float(entry["amount"]) - left
		var order: Command = (settler.controller as AIController).current() if is_instance_valid(settler) else null
		var line := "%s (%s, %s, rate %.2f): took %.1f of %d, %s, anim %s" % [entry["name"], entry["family"], site.kind if is_instance_valid(site) else "-", float(entry["rate"]),
			taken, int(entry["amount"]), "dead" if is_instance_valid(site) and site.huntable and not site.alive else ("alive" if is_instance_valid(site) and site.huntable else "-"), entry["anim"]]
		by_family[entry["family"]] = int(by_family.get(entry["family"], 0)) + 1
		if taken <= 0.0:
			failed.append(line + ", order %s" % (Command.Kind.keys()[order.kind] if order else "none"))
		else:
			print("AUTOTEST harvest ok %s" % line)
	print("AUTOTEST harvest: %d of %d resource types harvested; families %s" % [_harvest.size() - failed.size(), _harvest.size(), str(by_family)])
	for line in failed:
		print("AUTOTEST harvest FAILED %s" % line)


var _tech_buildings: Dictionary = {}
var _tech_watch: Dictionary = {}


func _tech_audit() -> void:
	print("AUTOTEST techaudit: %d techs in the cache, %d nations" % [Techs.techs.size(), Techs.civs.size()])
	var index := 0
	for civ: String in MatchSetup.CIVS:
		index += 1
		var player := 100 + index
		Techs.setup_player(player, civ.to_lower())
		Economy.reset(player, {})
		var base_hp := {}
		var base_damage := {}
		var units := Economy.trainable_for(player)
		for unit_name: String in units:
			base_hp[unit_name] = float(Techs.proto(player, unit_name).get("maxhitpoints", 0.0))
			base_damage[unit_name] = _best_damage(Techs.proto(player, unit_name))
		var villager := Economy.villager_for(player)
		var base_rates := _gather_rates(Techs.proto(player, villager))
		var researched := {}
		var problems: Array[String] = []
		for age in range(0, 5):
			Economy.ages[player] = age
			Techs._on_age_reached(player, age)
			var progress := true
			while progress:
				progress = false
				for building: String in Economy.buildings_for(player):
					for tech: String in Techs.offered_at(player, building):
						if Techs.required_age(tech) > age:
							continue
						var reason := Techs.problem(player, tech)
						if reason != "":
							problems.append("%s at %s: %s" % [tech, building, reason])
							continue
						Techs.activate(player, tech, false)
						researched[building] = researched.get(building, []) + [tech]
						progress = true
		var lines: Array[String] = []
		for building: String in Economy.buildings_for(player):
			var proto := Techs.proto(player, building)
			var trains: Array[String] = []
			for entry: Variant in Building._list(proto.get("train", [])):
				var trained := str(entry.get("#text", "")) if entry is Dictionary else str(entry)
				if units.has(trained) and not Economy.NOT_TRAINED.has(trained) and not trains.has(trained):
					trains.append(trained + ("x%d" % Techs.batch_size(player, building, trained) if Techs.batch_size(player, building, trained) > 1 else ""))
			var functions: Array[String] = []
			if float(proto.get("populationcapaddition", 0)) > 0.0:
				functions.append("houses %d" % int(float(proto.get("populationcapaddition", 0))))
			if Building.makes_field(building):
				functions.append("field")
			for action: Dictionary in Techs.tactic_actions(building, "Spawn") + Techs.tactic_actions(building, "Maintain"):
				var action_name := Techs._text(action.get("name"))
				var rate: Variant = action.get("rate")
				if Techs.action_override(player, building, action_name) == 1:
					functions.append("%s %s" % [action_name, str(rate.get("@type", "")) if rate is Dictionary else ""])
			for action: Variant in Building._list(proto.get("protoaction", [])):
				if action is Dictionary and str(action.get("name", "")).to_lower().begins_with("autogather"):
					for rate: Variant in Building._list(action.get("rate", [])):
						if rate is Dictionary and Economy.KINDS.has(str(rate.get("@type", ""))) and float(rate.get("#text", 0.0)) > 0.0:
							functions.append("+%s %s/s" % [str(rate["#text"]).pad_decimals(2), rate["@type"]])
				if action is Dictionary and str(action.get("name", "")) == "RangedAttack":
					functions.append("shoots %d" % int(float(action.get("damage", 0.0))))
			var limit := Techs.build_limit(player, building)
			var techs: Array = researched.get(building, [])
			if trains.is_empty() and techs.is_empty() and functions.is_empty():
				problems.append("%s has no function" % building)
			lines.append("  %s (age %d%s): trains [%s]; functions [%s]; %d techs [%s]" % [Techs.unit_display(player, building), Economy.required_age(building, player),
				", limit %d" % limit if limit >= 0 else "", ", ".join(trains), ", ".join(functions), techs.size(), ", ".join(techs)])
		print("AUTOTEST techaudit %s: %d buildings, %d techs researched, villager %s" % [civ, Economy.buildings_for(player).size(), researched.values().reduce(func(total: int, list: Array) -> int: return total + list.size(), 0), villager])
		for line in lines:
			print("AUTOTEST techaudit %s" % line)
		var changes: Array[String] = []
		for unit_name: String in units:
			var hp := float(Techs.proto(player, unit_name).get("maxhitpoints", 0.0))
			var damage := _best_damage(Techs.proto(player, unit_name))
			if not is_equal_approx(hp, base_hp[unit_name]) or not is_equal_approx(damage, base_damage[unit_name]):
				changes.append("%s hp %d->%d dmg %.1f->%.1f" % [Techs.unit_display(player, unit_name), base_hp[unit_name], hp, base_damage[unit_name], damage])
		print("AUTOTEST techaudit %s units after all techs: %s" % [civ, "; ".join(changes)])
		var rates := _gather_rates(Techs.proto(player, villager))
		var rate_lines: Array[String] = []
		for kind: String in base_rates:
			if not is_equal_approx(float(base_rates[kind]), float(rates.get(kind, 0.0))):
				rate_lines.append("%s %.2f->%.2f" % [kind, base_rates[kind], rates.get(kind, 0.0)])
		print("AUTOTEST techaudit %s villager gather rates: %s; pop bonus %d; trickle %s" % [civ, ", ".join(rate_lines), Techs.pop_bonus(player), str(Techs.trickle(player))])
		for problem in problems:
			print("AUTOTEST techaudit %s PROBLEM %s" % [civ, problem])
		Techs._state.erase(player)
		Economy.ages.erase(player)


func _best_damage(proto: Dictionary) -> float:
	var best := 0.0
	for action: Variant in Building._list(proto.get("protoaction", [])):
		if action is Dictionary and action.has("damage") and not str(action.get("name", "")).to_lower().contains("building"):
			best = maxf(best, float(action["damage"]))
	return best


func _gather_rates(proto: Dictionary) -> Dictionary:
	var result := {}
	for action: Variant in Building._list(proto.get("protoaction", [])):
		if action is Dictionary and str(action.get("name", "")) == "Gather":
			for rate: Variant in Building._list(action.get("rate", [])):
				if rate is Dictionary and rate.has("@type") and not rate.has("@resource"):
					result[str(rate["@type"])] = float(rate.get("#text", 0.0))
	return result


func _tech_setup() -> void:
	var player := GameConfig.LOCAL_PLAYER
	Economy.add(player, "Food", 20000.0)
	Economy.add(player, "Wood", 20000.0)
	Economy.add(player, "Gold", 20000.0)
	var home: Vector3 = main.town_center.global_position
	_tech_buildings["TownCenter"] = main.town_center
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var military := "Blockhouse" if Economy.buildings_for(player).has("Blockhouse") and not Economy.buildings_for(player).has("Barracks") else "Barracks"
	for name: String in ["Market", military]:
		var spot: Variant = Placement.find_spot(main, name, home, 0.0, player, 16.0, 60.0, random)
		if spot == null:
			print("AUTOTEST techs: no spot for %s" % name)
			continue
		var building: Building = main.place_building(name, spot, player, true, 0.0)
		_tech_buildings["military" if name == military else name] = building
	main.field.bake_now()
	await get_tree().physics_frame
	var market: Building = _tech_buildings.get("Market")
	print("AUTOTEST techs %s: Market offers %s" % [MatchSetup.civ_selector(player), ", ".join(market.techs_offered()) if market else "-"])
	var barracks: Building = _tech_buildings.get("military")
	print("AUTOTEST techs: %s offers %s (age %s)" % [barracks.display_name if barracks else "-", ", ".join(barracks.techs_offered()) if barracks else "-", Economy.age_name(player)])
	var villager := Economy.villager_for(player)
	_tech_watch["villager_rate"] = _gather_rates(Techs.proto(player, villager))


func _tech_research(which: String) -> void:
	var player := GameConfig.LOCAL_PLAYER
	var building: Building = _tech_buildings.get(which)
	if building == null:
		print("AUTOTEST techs: no %s building" % which)
		return
	var offered := building.techs_offered()
	var choice := ""
	for tech: String in offered:
		if Techs.problem(player, tech) == "":
			choice = tech
			break
	if which == "military":
		for tech: String in offered:
			if Techs.problem(player, tech) == "" and (tech.begins_with("Veteran") or tech.begins_with("Guard")):
				choice = tech
				break
		var target_unit := ""
		for effect: Dictionary in Techs.entry(choice).get("effects", []):
			if str(effect.get("subtype", "")) == "Hitpoints":
				target_unit = str(effect.get("target", ""))
				break
		if target_unit != "" and not AssetCache.unit(target_unit).is_empty():
			var soldier: Unit = main.spawn(target_unit, building.spawn_point(2), main._civ(player), player)
			soldier.set_controller(AIController.new())
			_tech_watch["soldier"] = soldier
			_tech_watch["soldier_before"] = [soldier.max_hp, soldier.hp, soldier.combat.current().damage if soldier.combat.current() else 0.0, str(soldier.selectors.get("Tech", "none")), soldier.display_name()]
	if choice == "":
		print("AUTOTEST techs: nothing researchable at %s (%s)" % [building.display_name, ", ".join(offered.map(func(tech: String) -> String: return "%s: %s" % [tech, Techs.problem(player, tech)]))])
		return
	var before := Economy.amount(player, "Food") + Economy.amount(player, "Wood") + Economy.amount(player, "Gold")
	var problem := building.research(choice)
	var spent := before - (Economy.amount(player, "Food") + Economy.amount(player, "Wood") + Economy.amount(player, "Gold"))
	_tech_watch["last"] = choice
	print("AUTOTEST techs: research %s at %s -> '%s' (spent %d, %d s, queue %s)" % [choice, building.display_name, problem, spent, roundi(Techs.points(player, choice)), str(building.queue)])
	print("AUTOTEST techs: second research of %s -> '%s'" % [choice, building.research(choice)])


func _tech_report(label: String) -> void:
	var player := GameConfig.LOCAL_PLAYER
	var tech := str(_tech_watch.get("last", ""))
	print("AUTOTEST techs %s: %s active %s; offered again %s" % [label, tech, Techs.is_active(player, tech), _tech_buildings.values().any(func(b: Building) -> bool: return is_instance_valid(b) and b.techs_offered().has(tech))])
	var villager := Economy.villager_for(player)
	var rates := _gather_rates(Techs.proto(player, villager))
	var before: Dictionary = _tech_watch.get("villager_rate", {})
	var changed: Array[String] = []
	for kind: String in rates:
		if not is_equal_approx(float(rates[kind]), float(before.get(kind, 0.0))):
			changed.append("%s %.3f->%.3f" % [kind, before.get(kind, 0.0), rates[kind]])
	var live: Array[String] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.can_gather():
			for kind: String in unit.gather_rates:
				live.append("%s %.3f" % [kind, unit.gather_rates[kind]])
			break
	print("AUTOTEST techs %s: villager proto rates changed: %s; a live villager now: %s" % [label, ", ".join(changed), ", ".join(live)])
	var soldier: Unit = _tech_watch.get("soldier")
	if soldier and is_instance_valid(soldier):
		var was: Array = _tech_watch.get("soldier_before", [])
		print("AUTOTEST techs %s: %s -> %s, max hp %d -> %d, hp %d -> %d, damage %.1f -> %.1f, model %s -> %s" % [label, was[4], soldier.display_name(), was[0], soldier.max_hp,
			was[1], soldier.hp, was[2], soldier.combat.current().damage if soldier.combat.current() else 0.0, was[3], str(soldier.selectors.get("Tech", "none"))])
		var fresh: Unit = main.spawn(soldier.unit_name, soldier.global_position + Vector3(2, 0, 0), main._civ(player), player)
		print("AUTOTEST techs %s: a newly trained %s has max hp %d, damage %.1f, model %s" % [label, fresh.display_name(), fresh.max_hp,
			fresh.combat.current().damage if fresh.combat.current() else 0.0, str(fresh.selectors.get("Tech", "none"))])


func _tech_civ() -> void:
	var player := GameConfig.LOCAL_PLAYER
	var civ := MatchSetup.civ_selector(player)
	var home: Building = main.town_center
	var random := RandomNumberGenerator.new()
	random.seed = 5
	_tech_watch["villagers_before"] = Economy.count_of(player, Economy.villager_for(player))
	_tech_watch["gold_before"] = Economy.amount(player, "Gold")
	var house := Economy.house_for(player)
	var spot: Variant = Placement.find_spot(main, house, home.global_position, 0.0, player, 14.0, 60.0, random)
	if spot != null:
		var foundation: Building = main.place_building(house, spot, player, false, 0.0)
		foundation.add_build(foundation.build_points + 1.0)
		await get_tree().physics_frame
		print("AUTOTEST techs %s: built a %s; villagers %d -> %d" % [civ, foundation.display_name, int(_tech_watch["villagers_before"]), Economy.count_of(player, Economy.villager_for(player))])
	if Economy.buildings_for(player).has("Bank"):
		var bank_spot: Variant = Placement.find_spot(main, "Bank", home.global_position, 0.0, player, 16.0, 60.0, random)
		if bank_spot != null:
			_tech_buildings["Bank"] = main.place_building("Bank", bank_spot, player, true, 0.0)
			_tech_watch["gold_before"] = Economy.amount(player, "Gold")
	var batch := Techs.batch_size(player, "TownCenter", Economy.villager_for(player))
	var problem := home.train(Economy.villager_for(player)) if home.trains.has(Economy.villager_for(player)) else "not trainable here"
	print("AUTOTEST techs %s: Town Center trains %s; batch %d; train -> '%s'; queue %s; maintains '%s'; settler limit %d" % [civ, ", ".join(home.trains), batch, problem,
		str(home.queue), home.maintained_unit(), Techs.build_limit(player, Economy.villager_for(player))])
	_tech_watch["villagers_mid"] = Economy.count_of(player, Economy.villager_for(player))


func _tech_civ_report() -> void:
	var player := GameConfig.LOCAL_PLAYER
	var civ := MatchSetup.civ_selector(player)
	var villager := Economy.villager_for(player)
	print("AUTOTEST techs %s: villagers %d after the house, %d now (queue %s, maintain %.2f)" % [civ, int(_tech_watch.get("villagers_mid", 0)), Economy.count_of(player, villager),
		str(main.town_center.queue), main.town_center.maintain_fraction()])
	if _tech_buildings.has("Bank"):
		print("AUTOTEST techs %s: Bank coin per second %s, gold %d -> %d" % [civ, str(_tech_buildings["Bank"].autogather), int(_tech_watch.get("gold_before", 0)), int(Economy.amount(player, "Gold"))])
	print("AUTOTEST techs %s: settler price %s, population %d/%d" % [civ, Economy.cost_text(Economy.price(player, villager)), Economy.population(player), Economy.population_cap(player)])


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
			var clips: Array[String] = []
			if unit.visual and unit.visual._blend:
				for point in unit.visual._blend.get_blend_point_count():
					clips.append(String((unit.visual._blend.get_blend_point_node(point) as AnimationNodeAnimation).animation).get_file())
			parts.append("%s d=%.2f face=%.2f cd=%.2f pend=%.2f busy=%.2f %s v=%.1f clips=%s" % [unit.name.substr(9), offset.length(), facing,
				unit.combat.melee_cooldown, unit.combat._pending, unit.combat.busy, Command.Kind.keys()[order.kind] if order else "-", unit.horizontal_speed(), ",".join(clips)])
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


func _dry_grid_center(count: int) -> Vector3:
	var rows := ceili(float(count) / AGE_GRID_COLUMNS)
	var best := AGE_GRID_CENTER
	var best_score := INF
	for gx in range(-8, 9):
		for gz in range(-8, 9):
			var center := Vector3(gx * 15.0, 0.0, gz * 15.0)
			var heights: Array[float] = []
			var wet := false
			for row in rows + 1:
				for column in AGE_GRID_COLUMNS + 1:
					var x := center.x + (column - AGE_GRID_COLUMNS * 0.5) * AGE_GRID_STEP
					var z := center.z - (row - 0.5) * AGE_GRID_STEP
					if WorldMap.is_water(x, z):
						wet = true
					heights.append(WorldMap.height(x, z))
			if wet:
				continue
			var score: float = heights.max() - heights.min() + center.length() * 0.01
			if score < best_score:
				best_score = score
				best = center
	return best


func _hud_extras_test() -> void:
	var me := GameConfig.local_player
	var victim: Unit = null
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == me and unit != main.hero and unit.is_alive():
			victim = unit
			break
	var raider: Unit = main.spawn("Musketeer", victim.global_position + Vector3(6, 0, 0), {}, GameConfig.ENEMY_PLAYER)
	var friend: Unit = main.spawn("Musketeer", victim.global_position + Vector3(-6, 0, 0), {}, me)
	await _wait(0.2)
	victim.take_damage(5.0, "Ranged", friend)
	var after_friend := Minimap.alerts.size()
	victim.take_damage(5.0, "Ranged", raider)
	var after_enemy := Minimap.alerts.size()
	victim.take_damage(5.0, "Ranged", raider)
	main.town_center.take_damage(5.0, "Siege", raider)
	print("AUTOTEST alerts: after a friendly hit %d, after an enemy hit %d, after a repeat and a Town Center hit nearby %d" % [after_friend, after_enemy, Minimap.alerts.size()])
	await _wait(0.4)
	await _shot("hud_extras_01_alert")
	HomeCity.grant_shipments(me, 3)
	var cards: Array = []
	for card: Variant in HomeCity.deck(me):
		if HomeCity.card_problem(me, str(card)) == "" and cards.size() < 2:
			cards.append(str(card))
			HomeCity.send(me, str(card))
	var ready_sent := HomeCity.ready_count(me)
	main.hud.toggle_shipment_menu()
	await _wait(0.5)
	await _shot("hud_extras_02_shipments_queued")
	var second := str(cards[1]) if cards.size() > 1 else ""
	var problem := HomeCity.cancel(me, 1)
	await _wait(0.3)
	print("AUTOTEST undo: sent %s, ready %d; undo #2 '%s' -> ready %d, transit %s, used %d, can send again '%s'" % [str(cards), ready_sent, problem, HomeCity.ready_count(me),
		str((HomeCity.state(me)["transit"] as Array).map(func(item: Dictionary) -> String: return str(item["card"]))), HomeCity.used(me, second), HomeCity.card_problem(me, second)])
	await _shot("hud_extras_03_one_undone")
	print("AUTOTEST undo first: '%s' -> ready %d, transit %d, sent %s; undo again '%s'" % [HomeCity.cancel(me, 0), HomeCity.ready_count(me), (HomeCity.state(me)["transit"] as Array).size(), str(HomeCity.state(me)["sent"]), HomeCity.cancel(me, 0)])


func _solid_test() -> void:
	var me := GameConfig.local_player
	var names: Array = ["House", "Market", "LivestockPen", "Mill", "Barracks", "Stable", "Outpost", "Plantation", "TownCenter", "Dock"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--units="):
			names = Array(arg.trim_prefix("--units=").split(","))
	var origin: Vector3 = main.hero.global_position + Vector3(0, 0, 40)
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var mask: int = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
	var total_ms := 0
	var placed := {}
	for index in names.size():
		var unit_name := str(names[index])
		if AssetCache.unit(unit_name).is_empty():
			continue
		var at := origin + Vector3((index % 5) * 30.0 - 60.0, 0.0, floori(index / 5.0) * 30.0)
		at.y = WorldMap.height(at.x, at.z)
		var building: Building = main.place_building(unit_name, at, me, true, 0.0)
		if building == null:
			continue
		placed[unit_name] = building
		await _wait(0.3)
		var started := Time.get_ticks_msec()
		var faces := building.solid_faces()
		total_ms += Time.get_ticks_msec() - started
		var solid := building.get_node_or_null("Solid") as CollisionShape3D
		var low := Vector3.INF
		var high := -Vector3.INF
		for point in faces:
			low = low.min(point)
			high = high.max(point)
		print("AUTOTEST solid %s bounds %s .. %s, visual bounds %s" % [unit_name, str(low.snapped(Vector3.ONE * 0.1)), str(high.snapped(Vector3.ONE * 0.1)), str(building.visual.bounds())])
		var depth := Placement.footprint_depth(unit_name)
		var blocked := 0
		var rays := 0
		for row in 9:
			var offset := lerpf(-0.9, 0.9, row / 8.0)
			for axis in 2:
				var from := at + (Vector3(-building.radius - 2.0, 1.4, offset * depth) if axis == 0 else Vector3(offset * building.radius, 1.4, -depth - 2.0))
				var to := at + (Vector3(building.radius + 2.0, 1.4, offset * depth) if axis == 0 else Vector3(offset * building.radius, 1.4, depth + 2.0))
				var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))
				rays += 1
				if not hit.is_empty() and hit["collider"] == building:
					blocked += 1
		var on_footprint: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(-building.radius - 2.0, 1.4, 0), at + Vector3(building.radius + 2.0, 1.4, 0), GameConfig.layer_bit(GameConfig.PHYSICS_FOOTPRINT)))
		print("AUTOTEST solid %s: %d triangles, shape %s, footprint %.1f x %.1f m; chest-height rays blocked %d / %d; footprint layer hit %s; in nav group %s / footprint %s" % [unit_name, faces.size() / 3,
			solid != null and solid.shape != null, building.radius * 2.0, depth * 2.0, blocked, rays, not on_footprint.is_empty(), building.is_in_group(GameConfig.NAVIGATION_GROUP), building.footprint.is_in_group(GameConfig.NAVIGATION_GROUP)])
	print("AUTOTEST solid: building the triangles took %d ms in total" % total_ms)
	await _wait(1.0)
	var goal: Vector3 = origin + Vector3(0.0, 0.0, 16.0)
	var walker: Unit = main.spawn("Musketeer", origin + Vector3(0.0, 0.0, -14.0), {}, me)
	walker.set_controller(AIController.new())
	await _wait(0.3)
	(walker.controller as AIController).command(Command.move_to(goal))
	var closest_to_house := 999.0
	for tick in 60:
		await _wait(0.2)
		closest_to_house = minf(closest_to_house, Vector2(walker.global_position.x - origin.x, walker.global_position.z - origin.z).length())
	print("AUTOTEST solid walker: ended %.1f m from its goal beyond the middle building, came within %.1f m of its centre" % [Vector2(walker.global_position.x - goal.x, walker.global_position.z - goal.z).length(), closest_to_house])
	var bit: int = GameConfig.layer_bit(GameConfig.PHYSICS_FOOTPRINT)
	var hero: Unit = main.hero
	print("AUTOTEST solid fence: bot has the footprint bit %s, hero (%s) has it %s" % [walker.collision_mask & bit != 0, "direct" if hero.controller is DirectController else "not direct", hero.collision_mask & bit != 0])
	for unit_name: String in placed:
		var building: Building = placed[unit_name]
		var depth: float = Placement.footprint_depth(unit_name)
		var bot_stopped := 0
		var hero_stopped := 0
		for row in 9:
			var start: Vector3 = building.global_position + Vector3(-building.radius - 1.5, 0.3, lerpf(-0.8, 0.8, row / 8.0) * depth)
			var ground: float = WorldMap.height(start.x, start.z)
			var lift := 0.0
			while lift < 1.0 and hero.test_move(Transform3D(Basis.IDENTITY, Vector3(start.x, ground + lift, start.z)), Vector3(0.01, 0.0, 0.0)):
				lift += 0.1
			start.y = ground + lift + 0.15
			if walker.test_move(Transform3D(Basis.IDENTITY, start), Vector3(3.0, 0.0, 0.0)):
				bot_stopped += 1
			if hero.test_move(Transform3D(Basis.IDENTITY, start), Vector3(3.0, 0.0, 0.0)):
				hero_stopped += 1
		print("AUTOTEST solid fence %s: stepping 3 m in from the west edge, bot stopped %d / 9, hero stopped %d / 9" % [unit_name, bot_stopped, hero_stopped])
	var direct := hero.controller as DirectController
	if direct:
		for unit_name: String in placed:
			var building: Building = placed[unit_name]
			var depth: float = Placement.footprint_depth(unit_name)
			var entered := 0
			var deepest := 0.0
			for row in 7:
				var start: Vector3 = building.global_position + Vector3(-building.radius - 1.5, 0.0, lerpf(-0.8, 0.8, row / 6.0) * depth)
				start.y = WorldMap.height(start.x, start.z) + 0.3
				hero.global_position = start
				hero.velocity = Vector3.ZERO
				direct.aim_yaw = -PI * 0.5
				direct.scripted_move = Vector2(0, -1)
				await _wait(2.0)
				direct.scripted_move = Vector2.ZERO
				var gone: float = hero.global_position.x - (building.global_position.x - building.radius)
				deepest = maxf(deepest, gone)
				if gone > 1.5:
					entered += 1
			print("AUTOTEST solid hero walk %s: walking east from the west edge for 2 s, got more than 1.5 m inside the rectangle on %d / 7 lines, deepest %.1f m" % [unit_name, entered, deepest])
	var market: Building = placed.get("Market")
	if market:
		var nav: RID = main.get_world_3d().navigation_map
		var centre: Vector3 = NavigationServer3D.map_get_closest_point(nav, market.global_position)
		var across: PackedVector3Array = NavigationServer3D.map_get_path(nav, market.global_position + Vector3(-market.radius - 3.0, 0, 0), market.global_position + Vector3(market.radius + 3.0, 0, 0), true)
		var rels: Array = []
		for point in across:
			rels.append(str((point - market.global_position).snapped(Vector3.ONE * 0.1)))
		print("AUTOTEST solid nav: closest mesh point to the Market centre is %s away (rel), height %.1f, bakes %d; path across: %s" % [str((centre - market.global_position).snapped(Vector3.ONE * 0.1)), market.height, main.field.bakes, ", ".join(rels)])
		walker.global_position = market.global_position + Vector3(-market.radius * 0.8, 0.5, 0.0)
		walker.collision_mask &= ~bit
		await _wait(1.2)
		var inside: bool = walker.collision_mask & bit != 0
		(walker.controller as AIController).command(Command.move_to(goal))
		for tick in 8:
			await _wait(1.0)
			var rel: Vector3 = walker.global_position - market.global_position
			print("AUTOTEST solid escape t%d: rel (%.1f, %.1f, %.1f) radius %.1f bit %s glide %.1f idle %s vel %.1f" % [tick, rel.x, rel.y, rel.z, market.radius, walker.collision_mask & bit != 0, float(walker.get("_glide_left")), (walker.controller as AIController).is_idle(), walker.velocity.length()])
		print("AUTOTEST solid fence: bot dropped inside the Market rectangle had the bit %s, after walking out has it %s, ended %.1f m from its goal" % [inside, walker.collision_mask & bit != 0, Vector2(walker.global_position.x - goal.x, walker.global_position.z - goal.z).length()])
	await _camera_shot("solid_01_row", origin + Vector3(0, 60, 60), origin + Vector3(0, 0, 10), 60.0)


func _native_spawn_test() -> void:
	var me := GameConfig.local_player
	var wanted := ""
	var trained := "ypNatSohei"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tribe="):
			wanted = arg.trim_prefix("--tribe=").to_lower()
		if arg.begins_with("--unit="):
			trained = arg.trim_prefix("--unit=")
	var home: Vector3 = main.hero.global_position
	var map: RID = main.get_world_3d().navigation_map
	var number := 0
	for socket: Dictionary in main.trade_routes.sockets:
		var tribe := str(socket["subciv"])
		if tribe == "" or (wanted != "" and not tribe.to_lower().contains(wanted)):
			continue
		var at: Vector3 = socket["at"]
		var post: Building = main.place_building(TradeRoutes.POST, at, me, true, float(socket["yaw"]))
		if post == null:
			print("AUTOTEST native spawn %s: no post" % tribe)
			continue
		await _wait(0.5)
		var before := get_tree().get_nodes_in_group("units").size()
		var fresh: Array[Unit] = []
		for count in 6:
			main._on_trained(post, trained)
			await get_tree().physics_frame
		for node in get_tree().get_nodes_in_group("units"):
			var unit := node as Unit
			if unit and unit.player == me and unit.unit_name == trained and unit.global_position.distance_to(at) < 40.0 and not fresh.has(unit) and not unit.has_meta("native_spawn_seen"):
				unit.set_meta("native_spawn_seen", true)
				fresh.append(unit)
		var starts: Array[Vector3] = []
		var gaps: Array[String] = []
		for unit in fresh:
			starts.append(unit.global_position)
			var closest := NavigationServer3D.map_get_closest_point(map, unit.global_position)
			gaps.append("%.1f" % Vector2(closest.x - unit.global_position.x, closest.z - unit.global_position.z).length())
			(unit.controller as AIController).command(Command.move_to(home))
		await _camera_shot("native_spawn_%02d_%s_start" % [number, tribe], at + Vector3(0.0, 34.0, 22.0), at, 60.0)
		await _wait(8.0)
		var moved: Array[String] = []
		var stuck := 0
		for index in fresh.size():
			var walked := fresh[index].global_position.distance_to(starts[index]) if is_instance_valid(fresh[index]) else -1.0
			moved.append("%.0f" % walked)
			if walked < 12.0:
				stuck += 1
		print("AUTOTEST native spawn %s: post radius %.1f, %d trained (%d units before), navmesh gaps %s, walked in 8 s %s, stuck %d" % [tribe, post.radius, fresh.size(), before, str(gaps), str(moved), stuck])
		await _camera_shot("native_spawn_%02d_%s_after" % [number, tribe], at + Vector3(0.0, 34.0, 22.0), at, 60.0)
		number += 1


func _under_audit(with_shots: bool) -> void:
	var owners := {}
	var civs: Dictionary = AssetCache.manifest.get("civs", {})
	for civ: String in civs:
		for part: String in ["buildings", "walls"]:
			for entry: Variant in civs[civ].get(part, []):
				var unit_name := str(entry.get("name", "")) if entry is Dictionary else str(entry)
				if unit_name != "" and not AssetCache.unit(unit_name).is_empty():
					if not owners.has(unit_name):
						owners[unit_name] = []
					(owners[unit_name] as Array).append(civ)
	var models := 0
	var surfaces := 0
	var blended := 0
	var open: Array[String] = []
	var seen := {}
	for unit_name: String in owners:
		var entries: Dictionary = AssetCache.unit(unit_name).get("models", {})
		for file: String in entries:
			var gltf := str(entries[file].get("gltf", ""))
			if gltf == "" or seen.has(gltf):
				continue
			seen[gltf] = true
			var node := AssetCache.instantiate(gltf)
			if node == null:
				continue
			models += 1
			UnitVisual.apply_team_color(node, GameConfig.LOCAL_PLAYER)
			ObjectVisual.close_backs(node)
			for mesh_instance: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				for surface in mesh_instance.mesh.get_surface_count():
					surfaces += 1
					var material := mesh_instance.get_active_material(surface)
					var base := material as BaseMaterial3D
					if base and base.cull_mode == BaseMaterial3D.CULL_DISABLED:
						continue
					if material is ShaderMaterial and [ObjectVisual.TEAM_TWO_SIDED_SHADER, UnitVisual.TEAM_CUTOUT_SHADER].has((material as ShaderMaterial).shader):
						continue
					if base and (base.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or base.blend_mode != BaseMaterial3D.BLEND_MODE_MIX):
						blended += 1
						continue
					open.append("%s %s/%s[%d] %s" % [unit_name, file.get_file(), mesh_instance.name, surface, material.get_class() if material else "no material"])
			node.free()
	print("AUTOTEST under audit: %d civs, %d buildings, %d models, %d surfaces, %d blended left one-sided, %d still open" % [civs.size(), owners.size(), models, surfaces, blended, open.size()])
	for line in open:
		print("AUTOTEST under audit open: %s" % line)
	if not with_shots:
		return
	var names := owners.keys()
	names.sort()
	var at := Vector3(0.0, 300.0, 0.0)
	for unit_name: String in names:
		for civ: String in owners[unit_name]:
			var visual := ObjectVisual.new()
			get_tree().current_scene.add_child(visual)
			visual.global_position = at
			if not visual.build(unit_name, GameConfig.LOCAL_PLAYER, 100.0, {"Civ": civ}) or visual.model == null:
				visual.queue_free()
				continue
			var key := "%s|%s" % [unit_name, visual.model_file]
			if seen.has(key):
				visual.free()
				continue
			seen[key] = true
			var box := AABB()
			var first := true
			for mesh_instance: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
				var part := mesh_instance.global_transform * mesh_instance.get_aabb()
				box = part if first else box.merge(part)
				first = false
			var reach := maxf(maxf(box.size.x, box.size.z) * 0.5, 1.0)
			var middle := box.get_center()
			await _camera_shot("audit_%s_%s" % [unit_name.validate_filename(), civ.validate_filename()], Vector3(middle.x + reach * 1.5, box.position.y - reach * 0.35, middle.z + reach * 0.9), middle, 60.0)
			visual.free()


func _longbow_cycle() -> void:
	var archer: Unit = main.spawn("Longbowman", main.hero.global_position + Vector3(4, 0, 0), main._civ(main.hero.player), main.hero.player)
	await _wait(0.5)
	archer.rotation.y = 0.0
	archer.visual.set_aim(1.0, Quaternion.IDENTITY, true)
	await _wait(0.8)
	var eye := archer.global_position + Vector3(2.2, 1.6, -0.3)
	var look := archer.global_position + Vector3(0, 1.3, -0.3)
	await _camera_shot("longbow_00_aim", eye, look, 45.0)
	archer.combat.cooldown = 0.0
	var started := archer.combat.start(archer.combat.ranged, archer.global_position + Vector3(0, 1.4, -20), null, 0.0)
	print("AUTOTEST longbow cycle: started %s, lead %.2f, cooldown %.2f, arrows %s" % [str(started), archer.visual.ready_lead(archer.combat.ranged), archer.combat.cooldown, str(archer.visual.shoots_arrows)])
	for index in 7:
		await _wait(0.45)
		await _camera_shot("longbow_%02d_reload" % (index + 1), eye, look, 45.0)
	archer.queue_free()


func _camera_shot(label: String, from: Vector3, target: Vector3, fov: float) -> void:
	var view := Camera3D.new()
	view.fov = fov
	view.far = 1000.0
	view.cull_mask = main.rig.camera.cull_mask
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


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


var _scale_row: Dictionary = {}


func _scale_height(root: Node3D) -> float:
	var box := AABB()
	var found := false
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree():
			continue
		var part := root.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	return box.size.y


func _building_scale(kind: String) -> void:
	var hero: Unit = main.hero
	var me := GameConfig.local_player
	match kind:
		"setup":
			var origin := hero.global_position + Vector3(0.0, 0.0, -30.0)
			var x := -16.0
			for name: String in ["House", "Barracks", "TownCenter"]:
				var radius := Placement.footprint(name)
				x += radius
				var at := Vector3(origin.x + x, 0.0, origin.z)
				at.y = WorldMap.height(at.x, at.z)
				var building: Building = main.place_building(name, at, me, true, 0.0)
				_scale_row[name] = building
				x += radius + 6.0
				print("AUTOTEST building scale %.2f: %s height %.2f m, footprint %.2f x %.2f m" % [GameConfig.BUILDING_SCALE, name, building.height, building.radius * 2.0, Placement.footprint_depth(name) * 2.0])
			print("AUTOTEST building scale: hero %s height %.2f m" % [hero.unit_name, _scale_height(hero)])
		"overview":
			var house: Building = _scale_row["House"]
			var town: Building = _scale_row["TownCenter"]
			var middle := (house.global_position + town.global_position) * 0.5
			_place(hero, middle + Vector3(0.0, 0.0, 26.0))
			var offset := middle - hero.global_position
			main.session.direct.aim_yaw = atan2(-offset.x, -offset.z)
			main.session.direct.aim_pitch = deg_to_rad(-8.0)
		_:
			var building: Building = _scale_row[kind]
			var front := building.global_position + Vector3(1.6, 0.0, Placement.footprint_depth(kind) + 1.2)
			_place(hero, front)
			hero.rotation.y = 0.0
			var offset := building.global_position + Vector3.UP * 2.0 - front
			main.session.direct.aim_yaw = atan2(-offset.x, -offset.z) + 0.35
			main.session.direct.aim_pitch = deg_to_rad(6.0)


var _raiders: Array[Unit] = []
var _raid_marks: Dictionary = {}


func _raid_house(at: Vector3) -> Building:
	var spot := Vector3(at.x, WorldMap.height(at.x, at.z), at.z)
	var house: Building = main.place_building("House", spot, GameConfig.local_player, true, 0.0)
	house.hp = 120.0
	return house


func _bot_raid(kind: String) -> void:
	var foe := GameConfig.ENEMY_PLAYER
	var base := Vector3(60.0, 0.0, 50.0)
	match kind:
		"setup":
			_raid_marks["first"] = _raid_house(base)
			_raid_marks["second"] = _raid_house(base + Vector3(-30.0, 0.0, -24.0))
			_raid_marks["third"] = _raid_house(base + Vector3(-66.0, 0.0, -2.0))
			var settler: Unit = main.spawn_settler(base + Vector3(-36.0, 0.0, -20.0), GameConfig.local_player)
			_raid_marks["settler"] = settler
			for index in 5:
				var musketeer: Unit = main.spawn("Musketeer", base + Vector3(12.0, 0.0, -3.0 + index * 1.5), {}, foe)
				musketeer.set_controller(AIController.new())
				_raiders.append(musketeer)
			print("AUTOTEST bot raid: 5 bot Musketeers 12 m from a House, bot player %s, raids %s" % [str(MatchSetup.is_bot(foe)), str((_raiders[0].controller as AIController).raids())])
		"march":
			_raid_marks["goal"] = base + Vector3(-44.0, 0.0, -40.0)
			for unit: Unit in _raiders:
				if unit.is_alive():
					(unit.controller as AIController).command(Command.move_to(_raid_marks["goal"], false, true))
			print("AUTOTEST bot raid: attack-move past a Settler and a House to %s" % str((_raid_marks["goal"] as Vector3).snapped(Vector3.ONE)))
		"retreat":
			_raid_marks["goal"] = base + Vector3(-100.0, 0.0, 20.0)
			for unit: Unit in _raiders:
				if unit.is_alive():
					(unit.controller as AIController).command(Command.move_to(_raid_marks["goal"], true))
			print("AUTOTEST bot raid: plain move past the third House to %s" % str((_raid_marks["goal"] as Vector3).snapped(Vector3.ONE)))
		_:
			var parts: Array[String] = []
			for key: String in ["first", "second", "third"]:
				var held: Variant = _raid_marks[key]
				var standing: bool = is_instance_valid(held) and (held as Building).is_targetable()
				parts.append("%s house %s" % [key, ("%.0f HP" % (held as Building).hp) if standing else "destroyed"])
			var person: Variant = _raid_marks["settler"]
			parts.append("settler %s" % ("alive" if is_instance_valid(person) and (person as Unit).is_alive() else "dead"))
			var orders: Array[String] = []
			var distances: Array[String] = []
			for unit: Unit in _raiders:
				if not unit.is_alive():
					continue
				var order: Command = (unit.controller as AIController).current()
				orders.append(Command.Kind.keys()[order.kind] if order else "idle")
				if _raid_marks.has("goal"):
					distances.append("%.0f" % unit.global_position.distance_to(_raid_marks["goal"]))
			print("AUTOTEST bot raid %s: %s; raider orders %s, metres from the goal %s" % [kind.substr(7), ", ".join(parts), str(orders), str(distances)])


var _tree_pick: ResourceSite = null


func _tree_scale(kind: String) -> void:
	var hero: Unit = main.hero
	var trees: Array[ResourceSite] = []
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and site.types.has("Tree") and site.amount > 0.0:
			trees.append(site)
	trees.sort_custom(func(a: ResourceSite, b: ResourceSite) -> bool: return a.global_position.distance_squared_to(hero.global_position) < b.global_position.distance_squared_to(hero.global_position))
	match kind:
		"measure":
			var heights: Array[float] = []
			for site: ResourceSite in trees.slice(0, 40):
				heights.append(site.visual.bounds().size.y)
			heights.sort()
			var kinds: Dictionary = {}
			for site: ResourceSite in trees:
				kinds[site.unit_name] = int(kinds.get(site.unit_name, 0)) + 1
			print("AUTOTEST tree scale %.2f: %d trees %s, nearest 40 heights min %.1f median %.1f max %.1f m, obstruction radius %.2f m; hero height %.2f m" % [GameConfig.TREE_SCALE, trees.size(), str(kinds),
				heights[0], heights[heights.size() / 2], heights[-1], trees[0].radius, _scale_height(hero)])
			_tree_pick = trees[0]
			var away := hero.global_position - _tree_pick.global_position
			away.y = 0.0
			var spot := _tree_pick.global_position + away.normalized() * 1.6
			_place(hero, Vector3(spot.x, WorldMap.height(spot.x, spot.z), spot.z))
			var look := _tree_pick.global_position + Vector3.UP * 3.0 - hero.global_position
			main.session.direct.aim_yaw = atan2(-look.x, -look.z) + 0.5
			main.session.direct.aim_pitch = deg_to_rad(12.0)
		"edge":
			var site := _tree_pick
			var away := hero.global_position - site.global_position
			away.y = 0.0
			var spot := site.global_position + away.normalized() * 14.0
			_place(hero, Vector3(spot.x, WorldMap.height(spot.x, spot.z), spot.z))
			var look := site.global_position + Vector3.UP * 4.0 - hero.global_position
			main.session.direct.aim_yaw = atan2(-look.x, -look.z) + 0.3
			main.session.direct.aim_pitch = deg_to_rad(10.0)
			main.rig.rts_focus = site.global_position


func _conquest_left(player: int) -> Array[String]:
	var left: Array[String] = []
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and Victory.counts_building(building):
			left.append(building.unit_name)
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and Victory.counts_unit(unit):
			left.append("%s%s" % [unit.unit_name, "" if unit.is_targetable() else "(untargetable, %s%s)" % [Unit.Life.keys()[unit.life], ", garrisoned" if unit.garrisoned_in else ""]])
	return left


func _conquest(kind: String) -> void:
	var me := GameConfig.local_player
	var foes := MatchSetup.players().filter(func(player: int) -> bool: return GameConfig.is_enemy(me, player))
	if kind.begins_with("tab "):
		var screen: Variant = main.hud.result_screen
		if is_instance_valid(screen):
			screen.call("show_tab", kind.substr(4))
		print("AUTOTEST conquest result tab %s: screen %s" % [kind.substr(4), str(is_instance_valid(screen))])
		return
	match kind:
		"summary":
			var screen: Variant = main.hud.result_screen
			if is_instance_valid(screen):
				screen.call("close")
			await _wait(0.3)
			main.hud.open_menu()
			await _wait(0.2)
			var menu: GameMenu = main.hud.find_children("*", "GameMenu", true, false)[0]
			var found: Button = null
			for child in menu.find_children("*", "Button", true, false):
				if (child as Button).text == "Game Summary":
					found = child
			print("AUTOTEST conquest summary button in the game menu: %s" % str(found != null))
			if found:
				found.pressed.emit()
			await _wait(0.3)
			print("AUTOTEST conquest summary reopened: %s, paused %s" % [str(is_instance_valid(main.hud.result_screen)), str(get_tree().paused)])
		"hold_fire":
			for bot: EnemyAI in main.bots:
				bot.attacks_allowed = false
			main.session.notice.connect(func(text: String) -> void: print("AUTOTEST notice: %s" % text))
			print("AUTOTEST conquest: %d bots building up with attacks held, foes %s" % [main.bots.size(), str(foes)])
		"strand":
			var killer: Unit = main.hero
			var kept: Array[Unit] = []
			var corner := Vector3(WorldMap.size().x * 0.4, 0.0, WorldMap.size().y * 0.4)
			for node in get_tree().get_nodes_in_group("units"):
				var unit := node as Unit
				if unit and foes.has(unit.player) and unit.is_alive() and unit.can_gather() and not unit.naval and kept.size() < 2:
					kept.append(unit)
					_place(unit, Vector3(corner.x + kept.size() * 3.0, WorldMap.height(corner.x, corner.z), corner.z))
			for node in get_tree().get_nodes_in_group("buildings"):
				var building := node as Building
				if building and foes.has(building.player) and building.is_targetable():
					building.take_damage(building.max_hp * 100.0, "Siege", killer)
			for node in get_tree().get_nodes_in_group("units"):
				var unit := node as Unit
				if unit and foes.has(unit.player) and unit.is_targetable() and not kept.has(unit) and not unit.is_dummy:
					unit.take_damage(unit.max_hp * 100.0, "Siege", killer)
			main.rig.rts_focus = corner
			print("AUTOTEST conquest strand: kept %s at %s, everything else destroyed" % [str(kept.map(func(unit: Unit) -> String: return unit.unit_name)), str(corner.snapped(Vector3.ONE))])
		"census":
			for player: int in foes:
				var buildings := 0
				var units := 0
				var kinds: Dictionary = {}
				for node in get_tree().get_nodes_in_group("buildings"):
					var building := node as Building
					if building and building.player == player:
						buildings += 1
						kinds[building.unit_name] = int(kinds.get(building.unit_name, 0)) + 1
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and unit.player == player and unit.life != Unit.Life.DEAD:
						units += 1
						kinds[unit.unit_name] = int(kinds.get(unit.unit_name, 0)) + 1
				var left := _conquest_left(player)
				print("AUTOTEST conquest census p%d: %d buildings, %d units %s; %d keep it in the game: %s; out %s, outcome '%s', marked on the minimap %d" % [player, buildings, units, str(kinds), left.size(), str(left.slice(0, 30)), str(main.victory.out.get(player, "-")), main.outcome, (main.victory.remnants.get(player, []) as Array).size()])
			if main.stats:
				for row: Dictionary in main.stats.report()["rows"]:
					print("AUTOTEST conquest stats p%d: score %s, kills %d lost %d razed %d buildings lost %d built %d trained %d settlers %d techs %d shipments %d peak army %d, food %d wood %d coin %d, ages %s" % [row["player"], str(row["score"]), row["kills"], row["losses"], row["razed"], row["buildings_lost"], row["built"], row["trained"], row["settlers"], row["techs"], row["shipments"], row["peak_army"], row["Food"], row["Wood"], row["Gold"], str(row["ages"])])
		"raze":
			var killer: Unit = main.hero
			var started := Time.get_ticks_msec()
			var last := ""
			for round_index in 90:
				var hits := 0
				for node in get_tree().get_nodes_in_group("buildings"):
					var building := node as Building
					if building and foes.has(building.player) and building.is_targetable():
						building.take_damage(building.max_hp * 100.0, "Siege", killer)
						hits += 1
				for node in get_tree().get_nodes_in_group("units"):
					var unit := node as Unit
					if unit and foes.has(unit.player) and unit.is_targetable() and not unit.is_dummy:
						unit.take_damage(unit.max_hp * 100.0, "Siege", killer)
						hits += 1
				await _wait(1.0)
				var left: Array[String] = []
				for player: int in foes:
					left.append_array(_conquest_left(player))
				var line := "%d hit, %d left %s" % [hits, left.size(), str(left.slice(0, 20))]
				if line != last:
					last = line
					print("AUTOTEST conquest raze %.1f s: %s, outcome '%s'" % [(Time.get_ticks_msec() - started) / 1000.0, line, main.outcome])
				if main.outcome != "":
					print("AUTOTEST conquest: outcome '%s' after %.1f s of razing" % [main.outcome, (Time.get_ticks_msec() - started) / 1000.0])
					return
			print("AUTOTEST conquest: no outcome after 90 s of razing, out %s, decided %s" % [str(main.victory.out), str(main.victory.decided)])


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


func _m9_natives() -> void:
	var player: int = GameConfig.LOCAL_PLAYER
	for tribe: String in ["Caribs", "Aztecs", "Incas", "Seminoles", "Cherokee", "Zen", "Sufi", "Shaolin", "Jesuit"]:
		print("AUTOTEST natives %s: alliance %s, label %s, tribe techs %d" % [tribe, Techs.alliance_tech(tribe), MatchSetup.civ_label(tribe), Techs.tribe_techs(tribe).size()])
	for tribe: String in ["Caribs", "Zen", "Jesuit"]:
		Techs.activate(player, Techs.alliance_tech(tribe))
	await _wait(0.3)
	for unit_name: String in ["NatBlowgunWarrior", "ypNatSohei", "ypNatConquistador", "NatJaguarWarrior"]:
		print("AUTOTEST natives enabled %s: %d (converted %s)" % [unit_name, Techs.is_enabled(player, unit_name), not AssetCache.unit(unit_name).is_empty()])
	print("AUTOTEST natives on map: %d sockets, %d routes" % [TradeRoutes.current.sockets.size() if TradeRoutes.current else 0, TradeRoutes.current.routes.size() if TradeRoutes.current else 0])


func _m9_map() -> void:
	var routes: Array = TradeRoutes.current.routes if TradeRoutes.current else []
	var lengths: Array[String] = []
	for route: Dictionary in routes:
		lengths.append("%.0f m %s" % [float(route["length"]), TradeRoutes.current.route_type(route)])
	var tribes: Array[String] = []
	for socket: Dictionary in TradeRoutes.current.sockets if TradeRoutes.current else []:
		tribes.append(str(socket["subciv"]) if str(socket["subciv"]) != "" else "route %d" % int(socket["route"]))
	print("AUTOTEST m9 map %s: routes %d [%s], sockets [%s]" % [MatchSetup.map_id, routes.size(), ", ".join(lengths), ", ".join(tribes)])
	var counts := {}
	for node in get_tree().get_nodes_in_group("props"):
		for wanted: String in ["WallWoodNative", "Campfire", "LeanTo", "TanningRack", "ypNativeTempleZen", "ypSocketZen", "SocketTradeRoute", "NativeHouse"]:
			if str(node.name).begins_with(wanted):
				counts[wanted] = int(counts.get(wanted, 0)) + 1
	print("AUTOTEST m9 map village objects: %s" % str(counts))
	for player in MatchSetup.players():
		print("AUTOTEST m9 map player %d %s: civ %s (%s)" % [player, str(MatchSetup.slot_of(player).get("name", "")), MatchSetup.civ_selector(player), MatchSetup.civ_label(str(MatchSetup.slot_of(player).get("civ", "")))])
	if not routes.is_empty():
		var route: Dictionary = routes[0]
		var middle: Vector3 = TradeRoutes.current.point_at(route, float(route["length"]) * 0.5)
		await _camera_shot("m9_map_route", middle + Vector3(18, 22, 18), middle, 60.0)
	for node in get_tree().get_nodes_in_group("props"):
		if str(node.name).begins_with("WallWoodNative") or str(node.name).begins_with("Campfire"):
			var spot := (node as Node3D).global_position
			await _camera_shot("m9_map_village", spot + Vector3(14, 12, 14), spot, 60.0)
			break


func _m9_place(unit_name: String, at: Vector3, player: int) -> Building:
	var building: Building = main.place_building(unit_name, at, player, false)
	if building:
		building.add_build(building.build_points * 4.0)
	return building


var _climbers: Array[Unit] = []
var _berry_pickers: Array[Unit] = []
var _berry_food := 0.0


func _cliff_path_start() -> void:
	var target := Vector3(WorldMap.PLATEAU_CENTER.x, 0.0, WorldMap.PLATEAU_CENTER.y)
	target.y = WorldMap.height(target.x, target.z)
	var index := 0
	for unit_name: String in ["Settler", "Hussar", "Musketeer"]:
		var start := Vector3(WorldMap.PLATEAU_CENTER.x + WorldMap.PLATEAU_HALF.x + 6.0, 0.0, WorldMap.PLATEAU_CENTER.y + (index - 1) * 4.0)
		start.y = WorldMap.height(start.x, start.z)
		var climber: Unit = main.spawn(unit_name, start, {}, GameConfig.local_player)
		var ai := AIController.new()
		climber.set_controller(ai)
		ai.command(Command.move_to(target))
		_climbers.append(climber)
		index += 1
	print("AUTOTEST cliff path: %d units sent from the east foot of the plateau to its top at %s" % [_climbers.size(), str(target.snapped(Vector3.ONE * 0.1))])


func _cliff_path_report() -> void:
	var target := Vector3(WorldMap.PLATEAU_CENTER.x, 0.0, WorldMap.PLATEAU_CENTER.y)
	for climber in _climbers:
		if not is_instance_valid(climber):
			continue
		var flat := Vector2(climber.global_position.x - target.x, climber.global_position.z - target.z).length()
		print("AUTOTEST cliff path: %s at %s, %.1f m from the target, height %.1f (top %.1f)" % [climber.unit_name, str(climber.global_position.snapped(Vector3.ONE * 0.1)), flat,
			climber.global_position.y, WorldMap.PLATEAU_HEIGHT])
		var route := climber.agent.get_current_navigation_path()
		var map := climber.agent.get_navigation_map()
		print("AUTOTEST cliff path: %s agent target %s, finished %s, path %d points ending %s, closest to the top %s, map iteration %d, regions %d" % [climber.unit_name,
			str(climber.agent.target_position.snapped(Vector3.ONE * 0.1)), str(climber.agent.is_navigation_finished()), route.size(),
			str(route[route.size() - 1].snapped(Vector3.ONE * 0.1)) if route.size() > 0 else "-", str(NavigationServer3D.map_get_closest_point(map, Vector3(target.x, WorldMap.PLATEAU_HEIGHT, target.z)).snapped(Vector3.ONE * 0.1)),
			NavigationServer3D.map_get_iteration_id(map), NavigationServer3D.map_get_regions(map).size()])


func _round4_test() -> void:
	var hero: Unit = main.hero
	var player := hero.player
	var direct: DirectController = main.session.direct
	var house := Economy.house_for(player)
	var site: Building = main.place_building(house, hero.global_position + (-hero.global_basis.z) * 4.0, player, false, 0.0)
	await _wait(0.3)
	var before := site.percent()
	direct.crosshair_building = site
	print("AUTOTEST round4 build: hero can build %s, target %s, rate %.2f" % [hero.can_build(), str(direct.build_target() != null), hero.build_rate_for(site)])
	direct.scripted_attack = true
	for frame in 90:
		direct.crosshair_building = site
		await get_tree().physics_frame
	direct.scripted_attack = false
	direct.crosshair_building = null
	print("AUTOTEST round4 build: %s %.1f%% -> %.1f%%, hero work anim '%s'" % [site.display_name, before, site.percent(), hero.visual.loco_state() if hero.visual else "-"])
	var treasures: Treasures = main.treasures
	var spots := 0
	for node in get_tree().get_nodes_in_group("props"):
		if Treasures.is_treasure_spot(str((node as Node).name)):
			spots += 1
	var walls := 0
	for entry: Dictionary in treasures.treasures:
		if is_instance_valid(entry.get("holder")) and (entry["holder"] as Node).get_node_or_null("Walls") != null:
			walls += 1
	print("AUTOTEST round4 treasures: %d treasures, %d with walls, %d treasure spots drawn as scenery, in fog group %s" % [treasures.treasures.size(), walls, spots,
		str(treasures.treasures.all(func(entry: Dictionary) -> bool: return not is_instance_valid(entry.get("holder")) or (entry["holder"] as Node).is_in_group(FogOfWar.SCENERY_GROUP)))])
	for nugget: Dictionary in treasures.nuggets.slice(0, 4):
		print("AUTOTEST round4 treasure text: '%s' -> '%s'" % [str(nugget.get("applied", "")), treasures.call("_text", nugget, player)])
	var routes: TradeRoutes = main.trade_routes
	if routes:
		var fogged := 0
		var total := 0
		for route: Dictionary in routes.routes:
			var mesh := route.get("mesh") as MeshInstance3D
			if mesh and mesh.mesh:
				for surface in mesh.mesh.get_surface_count():
					total += 1
					var material := mesh.mesh.surface_get_material(surface) as ShaderMaterial
					if material and material.get_shader_parameter("fog_map") != null:
						fogged += 1
		print("AUTOTEST round4 fog: %d of %d route surfaces read the fog map, %d travellers hide outside sight" % [fogged, total, get_tree().get_nodes_in_group(FogOfWar.MOVER_GROUP).size()])
	HomeCity.add_xp(player, HomeCity.next_cost(player) + 1.0)
	await _wait(0.3)
	var card := HomeCity.best_card(player)
	var problem := HomeCity.send(player, card)
	await _wait(0.5)
	var tracker := main.hud.get_node_or_null("Shipments") as ShipmentTracker
	print("AUTOTEST round4 shipment: sent %s ('%s'), tracker visible %s at %s, sounds ready %s arrive %s" % [card, problem, str(tracker.visible) if tracker else "-",
		str(tracker.position) if tracker else "-", str(Sfx.call("_choose", ShipmentTracker.READY_SOUND, false).size() > 0), str(Sfx.call("_choose", ShipmentTracker.ARRIVE_SOUND, false).size() > 0)])
	_shot("round4_shipment")


func _asian_test() -> void:
	var hero: Unit = main.hero
	var player := hero.player
	var foe_player := GameConfig.ENEMY_PLAYER
	Economy.ages[player] = 3
	var spot := hero.global_position + Vector3(0, 0, -22)
	var consulate := _m9_place("ypConsulate", spot, player)
	await _wait(0.5)
	var villagers: Array[Unit] = []
	var site: ResourceSite = null
	var best := INF
	for node in get_tree().get_nodes_in_group("resources"):
		var candidate := node as ResourceSite
		if candidate and not candidate is FieldSite and candidate.amount > 0.0 and candidate.kind != "" and candidate.global_position.distance_to(hero.global_position) < best:
			best = candidate.global_position.distance_to(hero.global_position)
			site = candidate
	for index in 5:
		var villager: Unit = main.spawn_settler(hero.global_position + Vector3(index * 1.5, 0, 4), player)
		if villager and site:
			(villager.controller as AIController).command(Command.gather(site))
			villagers.append(villager)
	var export_start := Economy.amount(player, Economy.EXPORT)
	await _wait(12.0)
	print("AUTOTEST asian %s: export %.1f -> %.1f with %d villagers on %s, uses export %s, villager export rate %.4f" % [MatchSetup.civ_selector(player), export_start,
		Economy.amount(player, Economy.EXPORT), villagers.size(), site.kind if site else "-", Economy.uses_export(player), villagers[0].export_rate if not villagers.is_empty() else 0.0])
	print("AUTOTEST asian consulate offers: %s" % str(Techs.offered_at(player, "ypConsulate")))
	var ally := ""
	for name: String in Techs.offered_at(player, "ypConsulate"):
		if name.begins_with(Techs.ALLY_PREFIX):
			ally = name
			break
	if ally != "":
		Economy.add(player, Economy.EXPORT, 2000.0)
		Techs.activate(player, ally)
		await _wait(1.2)
		print("AUTOTEST asian ally %s: current %s, offers now %s" % [ally, Techs.ally(player), str(Techs.offered_at(player, "ypConsulate"))])
		var taxes: Array[String] = []
		for tactic: Dictionary in Modes.choosable("ypConsulate"):
			taxes.append("%s%s" % [tactic["name"], "" if Modes.lock_reason(player, tactic) == "" else "(locked)"])
		consulate.set_option(Building.TACTIC_OPTION, "Tax10")
		await _wait(1.5)
		print("AUTOTEST asian taxes %s, chosen %s, villager gather x%.2f export x%.2f" % [str(taxes), str(consulate.tactic_entry().get("name", "-")),
			villagers[0].boost_of("gather") if not villagers.is_empty() else 0.0, villagers[0].boost_of("export") if not villagers.is_empty() else 0.0])
		var armies := Economy.trainable_for(player).filter(func(name: String) -> bool: return name.begins_with("ypConsulateArmy"))
		print("AUTOTEST asian armies trainable: %s" % str(armies))
		var improvement := ""
		for name: String in Techs.offered_at(player, "ypConsulate"):
			if not HomeCity.shipped(name).is_empty():
				improvement = name
				break
		var units_before := get_tree().get_nodes_in_group("units").size()
		if improvement != "":
			consulate.researched_here.emit(consulate, improvement)
		await _wait(0.5)
		print("AUTOTEST asian improvement %s ships %s: units %+d" % [improvement, HomeCity.card_text(improvement), get_tree().get_nodes_in_group("units").size() - units_before])
		var sequester := Techs.SEQUESTER_PREFIX + ally.trim_prefix(Techs.ALLY_PREFIX)
		Techs.activate(player, sequester)
		await _wait(0.6)
		print("AUTOTEST asian after %s: ally '%s', allies offered again %s" % [sequester, Techs.ally(player), str(Techs.offered_at(player, "ypConsulate").filter(func(name: String) -> bool: return name.begins_with(Techs.ALLY_PREFIX)).size())])
	var base := hero.global_position + Vector3(14, 0, 8)
	var leader_name: String = {"japanese": "ypDaimyoKiyomasa", "indians": "ypSepoyMansabdar", "chinese": "ypMonkChinese"}.get(MatchSetup.civ_selector(player), "")
	var follower_name: String = {"japanese": "ypKensei", "indians": "ypSepoy", "chinese": "ypMonkDisciple"}.get(MatchSetup.civ_selector(player), "")
	if leader_name != "":
		var leader: Unit = main.spawn(leader_name, base, main._civ(player), player)
		var follower: Unit = main.spawn(follower_name, base + Vector3(2, 0, 0), main._civ(player), player)
		var far: Unit = main.spawn(follower_name, base + Vector3(60, 0, 0), main._civ(player), player)
		Techs.activate(player, "ypMonasteryDiscipleAura")
		await _wait(1.5)
		print("AUTOTEST asian aura %s on %s: near %s, far %s, auras %d" % [leader_name, follower_name, str(follower.boost if follower else {}), str(far.boost if far else {}),
			Modes.unit_auras(leader_name).size()])
	for hero_name: String in ["Explorer", "ypMonkJapanese", "ypMonkChinese", "ypMonkIndian", "xpAztecWarchief", "xpIroquoisWarChief", "Longbowman", "Musketeer"]:
		var names: Array[String] = []
		for ranged: bool in [true, false]:
			var weapon_attack := Attack.from_manifest(AssetCache.unit(hero_name), ranged)
			if weapon_attack:
				names.append("%s %s" % ["ranged" if ranged else "melee", Attack.weapon_name(AssetCache.unit(hero_name), weapon_attack)])
		print("AUTOTEST asian weapon %s: %s" % [hero_name, ", ".join(names)])
	for monk_name: String in ["ypMonkChinese", "ypMonkJapanese", "ypMonkIndian"]:
		var attack := Attack.from_manifest(Techs.manifest(player, monk_name), false)
		print("AUTOTEST asian proc %s: %s %.0f%% x%.1f cap %.0f" % [monk_name, attack.proc_kind if attack else "-", (attack.proc_chance * 100.0) if attack else 0.0,
			attack.proc_factor if attack else 0.0, attack.damage_cap if attack else 0.0])
	if MatchSetup.civ_selector(player) == "japanese":
		var monk: Unit = main.spawn("ypMonkJapanese", base + Vector3(0, 0, 6), main._civ(player), player)
		Techs.activate(player, "ypMonasteryJapaneseCombat")
		Techs.activate(player, "ypMonasteryRangedSplash")
		await _wait(0.5)
		var hp_before := monk.hp
		monk.take_damage(20.0, "Hand", hero)
		var after_first := monk.hp
		monk.take_damage(20.0, "Hand", hero)
		print("AUTOTEST asian dodge: %s, hp %.0f -> %.0f -> %.0f" % [Techs.is_active(player, "YPDodge"), hp_before, after_first, monk.hp])
		var target: Building = main.place_building("Barracks", monk.global_position + Vector3(10, 0, 0), foe_player, true)
		await _wait(0.5)
		var building_hp := target.hp if target else 0.0
		var abilities: Array[String] = []
		for ability: Dictionary in Powers.unit_abilities(monk):
			abilities.append("%s(%s)" % [ability["name"], ability["kind"]])
		var problem: String = main.powers.cast_unit(monk, "ypPowerSabotage", null, target.global_position if target else Vector3.INF)
		await _wait(0.5)
		print("AUTOTEST asian sabotage: abilities %s, problem '%s', barracks hp %.0f -> %.0f" % [str(abilities), problem, building_hp, target.hp if is_instance_valid(target) else -1.0])
		var start := monk.global_position
		Techs._state[player]["actions"]["ypmonkjapanese|smokebomb"] = true
		problem = main.powers.cast_unit(monk, "ypPowerSmokeBomb", null, Vector3.INF)
		await _wait(0.3)
		print("AUTOTEST asian smoke screen: problem '%s', moved %.1f m to %s" % [problem, start.distance_to(monk.global_position), str(monk.global_position)])
	await _camera_shot("asian_consulate", spot + Vector3(18, 16, 18), spot, 60.0)


func _m9_stock(player: int) -> Array:
	return [Economy.amount(player, "Food"), Economy.amount(player, "Wood"), Economy.amount(player, "Gold"), HomeCity.total_xp(player)]


func _m9_modes() -> void:
	var hero: Unit = main.hero
	var player := hero.player
	Economy.ages[player] = 3
	var spot := hero.global_position + Vector3(0, 0, -24)
	var placed: Array[Building] = []
	var index := 0
	for entry: Dictionary in Economy.civ_entry(player).get("buildings", []):
		var unit_name := str(entry.get("name", ""))
		if AssetCache.unit(unit_name).is_empty() or Economy.wonder_age(unit_name) >= 0:
			continue
		if not Modes.has_modes(unit_name) and not Modes.is_dance_building(unit_name) and Powers.abilities_of(unit_name).is_empty():
			continue
		var building := _m9_place(unit_name, spot + Vector3((index % 3) * 24.0 - 24.0, 0, -floori(index / 3.0) * 24.0), player)
		index += 1
		if building:
			placed.append(building)
	await _wait(1.0)
	print("AUTOTEST m9 modes civ %s: %d buildings with modes" % [MatchSetup.civ_selector(player), placed.size()])
	for building in placed:
		var names: Array[String] = []
		for tactic: Dictionary in Modes.choosable(building.unit_name):
			names.append("%s%s" % [tactic["name"], "" if Modes.lock_reason(player, tactic) == "" else "(%s)" % Modes.lock_reason(player, tactic)])
		print("AUTOTEST m9 modes %s: [%s] current %s, field %s" % [building.unit_name, ", ".join(names), str(building.tactic_entry().get("name", "-")),
			building.field_site.kind if building.field_site else "-"])
		if Modes.is_dance_building(building.unit_name):
			await _m9_dance(building, player)
			continue
		for tactic: Dictionary in Modes.choosable(building.unit_name):
			if Modes.lock_reason(player, tactic) != "":
				continue
			building.set_option(Building.TACTIC_OPTION, str(tactic["name"]))
			var before := _m9_stock(player)
			var units_before := get_tree().get_nodes_in_group("units").size()
			main.modes._progress[building.get_instance_id()] = 1.0e6
			await _wait(1.6)
			var after := _m9_stock(player)
			print("AUTOTEST m9 mode %s %s: food %+.1f wood %+.1f coin %+.1f xp %+.1f, field %s, spawned %d, hero boost %s" % [building.unit_name, tactic["name"],
				after[0] - before[0], after[1] - before[1], after[2] - before[2], after[3] - before[3], building.field_site.kind if building.field_site else "-",
				get_tree().get_nodes_in_group("units").size() - units_before, str(hero.boost)])
	for army_name: String in ["ypStandardArmy", "ypMingArmy", "ypOldHanArmy", "ypDojoYumiArmy"]:
		var members := Techs.army_members(player, army_name)
		if members.is_empty() or placed.is_empty():
			continue
		var counts := {}
		var before := get_tree().get_nodes_in_group("units").size()
		main._on_trained(placed[0], army_name)
		for node in get_tree().get_nodes_in_group("units").slice(before):
			counts[(node as Unit).unit_name] = int(counts.get((node as Unit).unit_name, 0)) + 1
		print("AUTOTEST m9 army %s: members %s, spawned %s" % [army_name, str(members), str(counts)])
	await _camera_shot("m9_modes", spot + Vector3(30, 40, 40), spot + Vector3(0, 0, -10), 60.0)


func _m9_dance(pit: Building, player: int) -> void:
	var dancers: Array[Unit] = []
	for index in 12:
		var dancer: Unit = main.spawn_settler(pit.global_position + Vector3(8.0 + index % 4, 0, -4.0 + floori(index / 4.0) * 2.0), player)
		if dancer:
			(dancer.controller as AIController).command(Command.gather(pit.field_site))
			dancers.append(dancer)
	for wanted: String in ["FertilityDance", "AlarmDance", "EarthMotherDance", "HealingDance", "GiftDance", "WarDance"]:
		var tactic: Dictionary = {}
		for entry: Dictionary in Modes.choosable(pit.unit_name):
			if str(entry["name"]) == wanted:
				tactic = entry
		if tactic.is_empty() or Modes.lock_reason(player, tactic) != "":
			print("AUTOTEST m9 dance %s: %s" % [wanted, "missing" if tactic.is_empty() else Modes.lock_reason(player, tactic)])
			continue
		pit.set_option(Building.TACTIC_OPTION, wanted)
		var before := _m9_stock(player)
		var cap_before := Economy.population_cap(player)
		var units_before := get_tree().get_nodes_in_group("units").size()
		main.hero.hp = main.hero.max_hp * 0.5
		var hp_before: float = main.hero.hp
		await _wait(8.0 if wanted == "FertilityDance" else 4.0)
		var after := _m9_stock(player)
		print("AUTOTEST m9 dance %s: dancers %d, train x%.2f, pop cap %d -> %d, xp %+.1f, spawned %d, hero hp %.0f -> %.0f, spawn %.2f, anim %s" % [wanted,
			main.modes.dancers(pit), main.modes.train_factor(player), cap_before, Economy.population_cap(player), after[3] - before[3],
			get_tree().get_nodes_in_group("units").size() - units_before, hp_before, main.hero.hp, main.modes.spawn_fraction(pit),
			dancers[0].visual._work_anim if dancers[0].visual else "-"])
		if wanted == "FertilityDance":
			await _camera_shot("m9_dance", pit.global_position + Vector3(10, 7, 10), pit.global_position, 55.0)
			main.session.toggle_rts()
			await _wait(1.0)
			main.rts.select_building(pit)
			main.rig.focus_on(pit.global_position)
			await _wait(0.8)
			await _shot("m9_dance_console")
			main.session.toggle_rts()
			await _wait(1.0)


func _m9_wonders() -> void:
	var hero: Unit = main.hero
	var player := hero.player
	var spot := hero.global_position + Vector3(0, 0, -26)
	var wonders: Array[Building] = []
	for target in range(1, 5):
		var choices: Array[String] = []
		for entry: Dictionary in Economy.civ_entry(player).get("buildings", []):
			if Economy.wonder_age(str(entry.get("name", ""))) == target:
				choices.append(str(entry["name"]))
		if choices.is_empty():
			print("AUTOTEST m9 wonders: none for age %d" % target)
			continue
		var choice := choices[(target - 1) % choices.size()]
		var units_before := get_tree().get_nodes_in_group("units").size()
		var before := _m9_stock(player)
		var wonder := _m9_place(choice, spot + Vector3((target - 2.5) * 26.0, 0, 0), player)
		await _wait(0.6)
		var after := _m9_stock(player)
		var tech := str(Techs.wonders.get(choice, ""))
		print("AUTOTEST m9 wonder %s -> age %d, tech %s active %s, shipped %d units (%s), food %+.0f coin %+.0f xp %+.0f, abilities %s" % [choice, Economy.age(player), tech,
			Techs.is_active(player, tech) if tech != "" else false, get_tree().get_nodes_in_group("units").size() - units_before, HomeCity.card_text(tech),
			after[0] - before[0], after[2] - before[2], after[3] - before[3], str(Powers.abilities_of(choice).map(func(a: Dictionary) -> String: return str(a["name"])))])
		if wonder:
			wonders.append(wonder)
	for wonder in wonders:
		for ability: Dictionary in Powers.abilities_of(wonder.unit_name):
			hero.hp = hero.max_hp * 0.4
			var hp_before: float = hero.hp
			wonder.set_option(Powers.CAST_OPTION, "%s|1" % ability["name"])
			await _wait(1.2)
			print("AUTOTEST m9 power %s %s: ceasefire %s, informers %s, hero hp %.0f -> %.0f, soldier boost %s, cooldown %.0f s, second cast: '%s'" % [wonder.unit_name, ability["name"],
				main.powers.ceasefire(), main.powers.shares_los(player), hp_before, hero.hp, str(_m9_soldier_boost(player)), main.powers.cooldown_left(wonder, str(ability["name"])),
				main.powers.cast(wonder, str(ability["name"]))])
	for node in get_tree().get_nodes_in_group("units"):
		if (node as Unit).player == player and node != hero:
			node.queue_free()
	await _wait(0.2)
	print("AUTOTEST m9 wonders population %d / %d" % [Economy.population(player), Economy.population_cap(player)])
	for wonder in wonders:
		if Modes.has_modes(wonder.unit_name):
			for tactic: Dictionary in Modes.choosable(wonder.unit_name):
				if Modes.lock_reason(player, tactic) != "":
					continue
				wonder.set_option(Building.TACTIC_OPTION, str(tactic["name"]))
				main.modes._progress[wonder.get_instance_id()] = 1.0e6
				var before := _m9_stock(player)
				var units_before := get_tree().get_nodes_in_group("units").size()
				await _wait(1.6)
				var after := _m9_stock(player)
				print("AUTOTEST m9 wonder mode %s %s: food %+.1f wood %+.1f coin %+.1f xp %+.1f, spawned %d, soldier boost %s" % [wonder.unit_name, tactic["name"],
					after[0] - before[0], after[1] - before[1], after[2] - before[2], after[3] - before[3], get_tree().get_nodes_in_group("units").size() - units_before, str(_m9_soldier_boost(player))])
	await _camera_shot("m9_wonders", spot + Vector3(0, 45, 60), spot, 60.0)


func _m9_soldier_boost(player: int) -> Dictionary:
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.unit_types.has("LogicalTypeLandMilitary") and not unit.boost.is_empty():
			return unit.boost
	return {}


func _gather_point_test() -> void:
	var player: int = GameConfig.LOCAL_PLAYER
	var tc: Building = main.town_center
	var berries := _nearest_site("Food", tc.global_position)
	tc.set_option(Building.GATHER_POINT_OPTION, Building.gather_point_text(berries.global_position, true))
	print("AUTOTEST gather point on %s: resolved %s" % [berries.unit_name, tc.gather_site.name if tc.gather_site else "nothing"])
	var before := get_tree().get_nodes_in_group("units").size()
	main._on_trained(tc, Economy.villager_for(player))
	var villager := get_tree().get_nodes_in_group("units")[before] as Unit if get_tree().get_nodes_in_group("units").size() > before else null
	await _wait(8.0)
	var food_order := (villager.controller as AIController).queue[0] if villager and not (villager.controller as AIController).queue.is_empty() else null
	print("AUTOTEST gather point villager: order %s, target %s, %.1f m from the bush, working %s" % [str(food_order.kind) if food_order else "-",
		food_order.target.name if food_order and food_order.target else "-", villager.global_position.distance_to(berries.global_position) if villager else -1.0,
		villager.visual.is_working() if villager and villager.visual else false])
	var spot := tc.global_position + Vector3(18, 0, 18)
	tc.set_option(Building.GATHER_POINT_OPTION, Building.gather_point_text(spot, false))
	before = get_tree().get_nodes_in_group("units").size()
	main._on_trained(tc, "Musketeer")
	var soldier := get_tree().get_nodes_in_group("units")[before] as Unit if get_tree().get_nodes_in_group("units").size() > before else null
	await _wait(8.0)
	print("AUTOTEST gather point soldier: %.1f m from the point" % (Vector2(soldier.global_position.x - spot.x, soldier.global_position.z - spot.z).length() if soldier else -1.0))
	tc.set_option(Building.GATHER_POINT_OPTION, "")
	print("AUTOTEST gather point cleared: %s" % (tc.gather_spot == Vector3.INF))


func _hero_powers_test() -> void:
	var hero: Unit = main.hero
	var abilities := Powers.unit_abilities(hero)
	print("AUTOTEST hero powers %s: %s" % [hero.unit_name, str(abilities.map(func(a: Dictionary) -> String: return "%s(%s, %ds)" % [a["name"], a["kind"], int(a["rof"])]))])
	var front := hero.global_position - hero.global_basis.z * 9.0
	var bear: Unit = main.spawn("BlackBear", front, {}, GameConfig.GUARDIAN_PLAYER)
	bear.set_controller(AIController.new())
	var soldier: Unit = main.spawn("Musketeer", front + Vector3(3, 0, 0), main._civ(GameConfig.ENEMY_PLAYER), GameConfig.ENEMY_PLAYER)
	soldier.set_controller(AIController.new())
	await _wait(0.5)
	for ability: Dictionary in abilities:
		var power_name := str(ability["name"])
		var target: Unit = bear if str(ability["power"].get("abstractattacktargettype", "")) == "Guardian" else soldier
		var before: float = target.hp if is_instance_valid(target) else -1.0
		if main.powers._action_range(hero, str(ability["power"].get("unitaction", ""))) <= 0.0 and str(ability["kind"]) == "attack":
			_place(hero, target.global_position + Vector3(1.5, 0.2, 1.5))
			await _wait(0.3)
		hero.hp = hero.max_hp * 0.5
		var hero_before: float = hero.hp
		var problem: String = main.powers.cast_unit(hero, power_name, target, target.global_position if is_instance_valid(target) else front)
		await _wait(2.0)
		print("AUTOTEST hero power %s on %s: '%s', target hp %.0f -> %s, hero hp %.0f -> %.0f, revealers %d, cooldown %.0f s, again '%s'" % [power_name,
			target.unit_name if is_instance_valid(target) else "-", problem, before, ("%.0f" % target.hp) if is_instance_valid(target) else "gone", hero_before, hero.hp,
			main.powers.revealed_by(hero.player).size(), main.powers.cooldown_left(hero, power_name), main.powers.cast_unit(hero, power_name, target if is_instance_valid(target) else null, front)])
		if not is_instance_valid(bear) or bear.life != Unit.Life.ALIVE:
			bear = main.spawn("BlackBear", front, {}, GameConfig.GUARDIAN_PLAYER)
			bear.set_controller(AIController.new())
		if not is_instance_valid(soldier) or soldier.life != Unit.Life.ALIVE:
			soldier = main.spawn("Musketeer", front + Vector3(3, 0, 0), main._civ(GameConfig.ENEMY_PLAYER), GameConfig.ENEMY_PLAYER)
			soldier.set_controller(AIController.new())
		await _wait(0.3)
	await _shot("hero_powers_hud")
	hero._rebuild_visual()
	await _wait(0.5)
	var ring: Node3D = hero.visual.get_node_or_null("SelectionRing") as Node3D
	print("AUTOTEST hero ring after rebuild: hidden %s, drawn %s, view %s" % [hero.visual.ring_hidden, ring.visible if ring else false, CameraRig.Mode.keys()[main.rig.mode]])
	await _shot("hero_ring_after_rebuild")
	main.session.toggle_rts()
	await _wait(1.2)
	main.rig.focus_on(hero.global_position)
	await _wait(0.5)
	await _shot("hero_ring_rts")


func _squad_retaliate_test() -> void:
	var squad: SquadOrders = main.session.squad
	var hero: Unit = main.hero
	var press := func(code: Key) -> void:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = true
		GameConfig.ignore_player_input = false
		squad._unhandled_input(event)
		GameConfig.ignore_player_input = true
		print("AUTOTEST retaliate pressed %s" % OS.get_keycode_string(code))
	var targeting := func(foe: Node3D) -> int:
		var count := 0
		for node in get_tree().get_nodes_in_group("units"):
			var unit := node as Unit
			if unit == null or unit.player != hero.player or not (unit.controller is AIController) or unit == hero:
				continue
			var order := (unit.controller as AIController).current()
			if order and order.target == foe:
				count += 1
		return count
	var aim_at_point := func(point: Vector3) -> void:
		var offset: Vector3 = point - hero.visual.head_global_position()
		main.session.direct.aim_yaw = atan2(-offset.x, -offset.z)
		main.session.direct.aim_pitch = atan2(offset.y, Vector2(offset.x, offset.z).length())
	var foe_spawn := func(at: Vector3, label: String) -> Unit:
		var foe: Unit = main.spawn("Musketeer", at, main._civ(GameConfig.ENEMY_PLAYER), GameConfig.ENEMY_PLAYER)
		foe.name = label
		return foe
	var before := 0.0
	var waited := 0.0
	var how := ""
	var cleared := 0
	for node in get_tree().get_nodes_in_group("units"):
		var other := node as Unit
		if other and other.player == GameConfig.ENEMY_PLAYER and other.is_alive():
			other.take_damage(100000.0, "Siege", null)
			cleared += 1
	print("AUTOTEST retaliate cleared %d practice enemies" % cleared)
	var keys: Array[String] = []
	for index in SquadOrders.ACTIONS.size():
		keys.append("%s=%s" % [SquadOrders.LABELS[index], squad.hotkey(index as SquadOrders.Order)])
	print("AUTOTEST retaliate keys: %s" % ", ".join(keys))
	squad.open_menu()
	var slots: Array[String] = []
	for slot in SquadOrders.WHEEL.size():
		var angle := TAU * slot / SquadOrders.WHEEL.size()
		squad.menu_cursor = Vector2(sin(angle), -cos(angle)) * 100.0
		var choice := squad.wheel_order(slot)
		slots.append("%d %s [%s] picked %d" % [slot, squad.label(choice), squad.hotkey(choice), squad.menu_choice()])
	print("AUTOTEST retaliate wheel (%d entries): %s" % [SquadOrders.WHEEL.size(), " | ".join(slots)])
	var step := TAU / SquadOrders.WHEEL.size()
	squad.menu_cursor = Vector2(sin(step), -cos(step)) * 100.0
	await _wait(0.3)
	await _shot("squad_wheel")
	squad.close_menu(false)
	press.call(KEY_F1)
	await _wait(3.0)
	_squad_report("retaliate F1 follow me")
	var forward: Vector3 = -main.session.direct.aim_basis().z
	forward.y = 0.0
	forward = forward.normalized()
	var side := forward.cross(Vector3.UP)
	var raider: Unit = foe_spawn.call(hero.global_position + forward * 14.0, "Raider")
	var raider_ai := AIController.new()
	raider.set_controller(raider_ai)
	raider_ai.command(Command.attack(hero))
	before = hero.hp
	waited = 0.0
	while hero.hp >= before and waited < 4.0:
		await _wait(0.1)
		waited += 0.1
	how = "its own attack after %.1f s" % waited
	if hero.hp >= before:
		how = "scripted hit with it as the source"
		for _attempt in 5:
			if hero.hp < before or not is_instance_valid(raider):
				break
			hero.take_damage(6.0, "Ranged", raider)
	print("AUTOTEST retaliate raider hit the hero: %s, hp %.0f -> %.0f" % [how, before, hero.hp])
	await _wait(0.3)
	_squad_report("retaliate after the raider hit the hero")
	print("AUTOTEST retaliate %d fighting, %d on the raider" % [squad.fighters().size(), targeting.call(raider)])
	waited = 0.0
	while is_instance_valid(raider) and raider.is_alive() and waited < 15.0:
		await _wait(0.25)
		waited += 0.25
	print("AUTOTEST retaliate raider %s after %.1f s" % [Unit.Life.keys()[raider.life] if is_instance_valid(raider) else "gone", waited])
	await _wait(1.0)
	main.session.direct.scripted_move = Vector2(1, 0)
	await _wait(3.0)
	main.session.direct.scripted_move = Vector2.ZERO
	await _wait(1.0)
	_squad_report("retaliate raider dead and hero walked away")
	print("AUTOTEST retaliate still fighting after the kill: %d" % squad.fighters().size())
	await _shot("squad_fighting_hud")
	var crew := squad.fighters()
	var center := hero.global_position
	if not crew.is_empty():
		center = Vector3.ZERO
		for unit in crew:
			center += unit.global_position
		center /= float(crew.size())
	var skirmisher: Unit = foe_spawn.call(center + forward * 8.0, "Skirmisher")
	skirmisher.set_controller(AIController.new())
	await _wait(2.0)
	print("AUTOTEST retaliate %d fighters on the nearby skirmisher" % targeting.call(skirmisher))
	waited = 0.0
	while is_instance_valid(skirmisher) and skirmisher.is_alive() and waited < 12.0:
		await _wait(0.25)
		waited += 0.25
	print("AUTOTEST retaliate skirmisher %s after %.1f s" % [Unit.Life.keys()[skirmisher.life] if is_instance_valid(skirmisher) else "gone", waited])
	if is_instance_valid(skirmisher) and skirmisher.is_alive():
		skirmisher.take_damage(100000.0, "Siege", null)
	press.call(KEY_F2)
	await _wait(5.0)
	_squad_report("retaliate F2 return to formation")
	print("AUTOTEST retaliate fighting after Return to Formation: %d" % squad.fighters().size())
	press.call(KEY_F3)
	await _wait(3.0)
	var sniper: Unit = foe_spawn.call(hero.global_position + forward * 14.0, "Sniper")
	var sniper_ai := AIController.new()
	sniper.set_controller(sniper_ai)
	sniper_ai.command(Command.attack(hero))
	before = hero.hp
	waited = 0.0
	while hero.hp >= before and waited < 4.0:
		await _wait(0.1)
		waited += 0.1
	how = "its own attack after %.1f s" % waited
	if hero.hp >= before:
		how = "scripted hit with it as the source"
		for _attempt in 5:
			if hero.hp < before or not is_instance_valid(sniper):
				break
			hero.take_damage(6.0, "Ranged", sniper)
	print("AUTOTEST retaliate sniper hit the hero: %s, hp %.0f -> %.0f" % [how, before, hero.hp])
	await _wait(0.5)
	_squad_report("retaliate F3 stand your ground, hero hit")
	print("AUTOTEST retaliate fighting while standing ground: %d" % squad.fighters().size())
	if is_instance_valid(sniper) and sniper.is_alive():
		sniper.take_damage(100000.0, "Siege", null)
	press.call(KEY_F1)
	await _wait(2.5)
	var mark: Unit = foe_spawn.call(hero.global_position + forward * 18.0, "Mark")
	await _wait(0.5)
	_aim_at(mark)
	await _wait(0.3)
	press.call(KEY_F4)
	await _wait(0.5)
	_squad_report("retaliate F4 charge at the crosshair target")
	print("AUTOTEST retaliate %d charging the aimed-at Mark" % targeting.call(mark))
	waited = 0.0
	while is_instance_valid(mark) and mark.is_alive() and waited < 15.0:
		await _wait(0.25)
		waited += 0.25
	await _wait(1.5)
	_squad_report("retaliate mark down after %.1f s, squad follows again" % waited)
	var bull: Unit = foe_spawn.call(hero.global_position + side * 12.0, "Bull")
	aim_at_point.call(hero.global_position - side * 20.0 + Vector3.UP * 1.5)
	await _wait(0.5)
	press.call(KEY_F4)
	await _wait(0.5)
	_squad_report("retaliate F4 charge with nothing aimed at")
	print("AUTOTEST retaliate %d charging the nearest enemy Bull" % targeting.call(bull))
	await _wait(4.0)
	if is_instance_valid(bull) and bull.is_alive():
		bull.take_damage(100000.0, "Siege", null)
	press.call(KEY_F2)
	await _wait(3.0)
	var barracks: Building = main.place_building("Barracks", hero.global_position + forward * 16.0, GameConfig.ENEMY_PLAYER, true)
	if barracks:
		await _wait(0.5)
		aim_at_point.call(barracks.global_position + Vector3.UP * 2.0)
		await _wait(0.3)
		var aimed: bool = main.session.direct.crosshair_building == barracks
		if not aimed:
			main.session.direct.crosshair_building = barracks
		press.call(KEY_F4)
		await _wait(0.5)
		_squad_report("retaliate F4 charge at an aimed building")
		print("AUTOTEST retaliate %d attacking the Barracks (crosshair %s)" % [targeting.call(barracks), "by aim" if aimed else "set by the test"])
		barracks.take_damage(barracks.hp + 1.0, "Siege", null)
		press.call(KEY_F2)
		await _wait(3.0)
	else:
		print("AUTOTEST retaliate no Barracks for the enemy civ, building charge skipped")
	var outpost: Building = main.place_building("Outpost", hero.global_position + forward * 14.0, GameConfig.ENEMY_PLAYER, true)
	if outpost:
		before = hero.hp
		waited = 0.0
		while hero.hp >= before and waited < 6.0:
			await _wait(0.1)
			waited += 0.1
		how = "its own attack after %.1f s" % waited
		if hero.hp >= before:
			how = "scripted hit with it as the source"
			for _attempt in 5:
				if hero.hp < before or not is_instance_valid(outpost):
					break
				hero.take_damage(6.0, "Ranged", outpost)
		print("AUTOTEST retaliate outpost shot the hero: %s, hp %.0f -> %.0f" % [how, before, hero.hp])
		await _wait(0.3)
		_squad_report("retaliate after the outpost hit the hero")
		print("AUTOTEST retaliate %d fighting, %d on the Outpost" % [squad.fighters().size(), targeting.call(outpost)])
		if is_instance_valid(outpost):
			outpost.take_damage(outpost.hp + 1.0, "Siege", null)
	else:
		print("AUTOTEST retaliate no Outpost for the enemy civ, building fire skipped")
	press.call(KEY_F5)
	await _wait(0.5)
	_squad_report("retaliate F5 return to work")


func _inspect_ransom_test() -> void:
	var player := GameConfig.LOCAL_PLAYER
	var console: Console = main.hud._console
	var rts: RtsControls = main.rts
	var center: Building = main.town_center
	var hero: Unit = main.hero
	var home := center.global_position
	var outward := hero.global_position - home
	outward.y = 0.0
	outward = outward.normalized() if outward.length() > 0.1 else Vector3.FORWARD
	var side := outward.cross(Vector3.UP)
	var spot := home + outward * 24.0
	main.session.notice.connect(func(text: String) -> void: print("AUTOTEST inspect notice: %s" % text))
	var report := func(label: String) -> void:
		var rows: Array[String] = []
		for row: Dictionary in console._work_rows:
			if (row["root"] as Control).visible:
				rows.append("%s [%s]" % [(row["caption"] as Label).text, (row["percent"] as Label).text])
		var looked: Node3D = rts.inspected
		var ring := false
		if looked is ResourceSite and (looked as ResourceSite).visual and (looked as ResourceSite).visual._ring:
			ring = (looked as ResourceSite).visual._ring.visible
		elif looked is Unit:
			ring = (looked as Unit).selected
		print("AUTOTEST inspect %s: inspected %s, selected %d, building %s, title '%s', details '%s', hp bar %s %.0f, rows %s, portrait %s, ring %s" % [label,
			looked.name if is_instance_valid(looked) else "-", rts.selected.size(), rts.selected_building.name if is_instance_valid(rts.selected_building) else "-",
			console._title.text, console._details.text.replace("\n", " | "), console._health.visible, console._health.value, "; ".join(rows),
			console._portrait.texture != null, ring])
	var click := func(screen: Vector2) -> void:
		GameConfig.ignore_player_input = false
		_click(screen, false)
		GameConfig.ignore_player_input = true
	var picks: Array[ResourceSite] = []
	var layout := [["BerryBush", Vector3.ZERO], ["Deer", side * 7.0], ["MineGold", -side * 10.0], ["TreeGreatLakes", side * 13.0]]
	for entry: Array in layout:
		var placed: ResourceSite = main.place_resource(str(entry[0]), spot + (entry[1] as Vector3), 0.0)
		print("AUTOTEST inspect placed %s: %s" % [entry[0], placed != null])
		if placed:
			picks.append(placed)
	main.field.bake_now()
	for site: ResourceSite in picks:
		main.rig.focus_on(site.global_position)
		await _wait(0.9)
		click.call(main.rig.camera.unproject_position(site.global_position + Vector3.UP * 0.6))
		await _wait(0.4)
		report.call(site.unit_name)
		await _shot("inspect_%s" % site.unit_name.to_lower())
	var bush: ResourceSite = picks[0]
	for node in get_tree().get_nodes_in_group("resources"):
		var wild := node as ResourceSite
		if wild and not picks.has(wild) and wild.family() == "Tree" and wild.is_available() and wild.global_position.distance_to(home) < 80.0 \
				and (bush == picks[0] or wild.global_position.distance_to(home) < bush.global_position.distance_to(home)):
			bush = wild
	print("AUTOTEST inspect live tree: %s (%s)" % [bush.name, "map tree" if bush != picks[0] else "placed bush"])
	var gatherer: Unit = _settlers()[0]
	var approach := home - bush.global_position
	approach.y = 0.0
	_place(gatherer, bush.global_position + approach.normalized() * 5.0)
	rts.select([gatherer])
	main.rig.focus_on(bush.global_position)
	await _wait(0.9)
	var bush_screen: Vector2 = main.rig.camera.unproject_position(bush.global_position + Vector3.UP * 0.6)
	rts.order_at_screen(bush_screen)
	var order: Command = (gatherer.controller as AIController).current()
	print("AUTOTEST inspect right-click gather: %s order %s on %s" % [gatherer.name, Command.Kind.keys()[order.kind] if order else "-",
		order.target.name if order and is_instance_valid(order.target) else "-"])
	Engine.time_scale = 4.0
	await _wait(8.0)
	Engine.time_scale = 1.0
	var working: Command = (gatherer.controller as AIController).current()
	for node in get_tree().get_nodes_in_group("resources"):
		var near := node as ResourceSite
		if near and near.family() == "Tree" and near.amount < near.initial and near.global_position.distance_to(gatherer.global_position) < 8.0:
			bush = near
	print("AUTOTEST inspect gatherer works on %s (%.2f left), order target %s" % [bush.name, bush.amount,
		working.target.name if working and is_instance_valid(working.target) else "-"])
	main.rig.focus_on(bush.global_position)
	await _wait(0.9)
	bush_screen = main.rig.camera.unproject_position(bush.global_position + Vector3.UP * 0.6)
	click.call(bush_screen)
	await _wait(0.4)
	report.call("tree before gathering")
	Engine.time_scale = 4.0
	await _wait(24.0)
	Engine.time_scale = 1.0
	await _wait(0.3)
	report.call("tree after 24 s of gathering")
	var later: Command = (gatherer.controller as AIController).current() if is_instance_valid(gatherer) else null
	print("AUTOTEST inspect gatherer: %s amount %.2f, gatherer order %s, %.1f m from the tree, rate %s, food %.1f" % [gatherer.name, bush.amount if is_instance_valid(bush) else -1.0,
		Command.Kind.keys()[later.kind] if later else "-", gatherer.global_position.distance_to(bush.global_position) if is_instance_valid(bush) else -1.0, str(gatherer.gather_rate_for(bush)) if is_instance_valid(bush) else "?", Economy.amount(GameConfig.LOCAL_PLAYER, "Food")])
	var taken := bush.take(55.0)
	await _wait(0.3)
	report.call("tree after take(%.0f), the call gathering uses" % taken)
	bush.take(100.0)
	await _wait(0.3)
	report.call("tree after another take(100)")
	await _shot("inspect_tree_gathered")
	var deer: ResourceSite = picks[1]
	main.rig.focus_on(deer.global_position)
	await _wait(0.9)
	click.call(main.rig.camera.unproject_position(deer.global_position + Vector3.UP * 0.6))
	await _wait(0.4)
	report.call("deer alive")
	deer.kill()
	await _wait(0.5)
	report.call("deer slain")
	var wolf: Unit = main.spawn("Wolf", spot - outward * 6.0 - side * 4.0, {}, GameConfig.GUARDIAN_PLAYER)
	if wolf:
		wolf.aggressive = false
		var hold := AIController.new()
		wolf.set_controller(hold)
		hold.command(Command.hold())
		main.rig.focus_on(wolf.global_position)
		await _wait(1.0)
		click.call(main.rig.camera.unproject_position(wolf.global_position + Vector3.UP * RtsControls.UNIT_SCREEN_HEIGHT * 0.5))
		await _wait(0.4)
		report.call("guardian wolf")
		await _shot("inspect_wolf")
	var view := get_viewport().get_visible_rect().size
	click.call(Vector2(view.x * 0.5, view.y * 0.1))
	await _wait(0.4)
	report.call("after clicking empty ground")
	var press_delete := func() -> void:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_DELETE
		key.keycode = KEY_DELETE
		key.pressed = true
		GameConfig.ignore_player_input = false
		rts._unhandled_input(key)
		GameConfig.ignore_player_input = true
	var house_name := Economy.house_for(player)
	var built: Building = main.place_building(house_name, spot - outward * 10.0 + side * 12.0, player, true, 0.0)
	var frame: Building = main.place_building(house_name, spot - outward * 10.0 - side * 12.0, player, false, 0.0)
	var foreign: Building = main.place_building(Economy.house_for(GameConfig.ENEMY_PLAYER), spot - outward * 18.0, GameConfig.ENEMY_PLAYER, true, 0.0)
	main.rig.focus_on(built.global_position)
	await _wait(0.9)
	rts.select_building(built)
	await _wait(0.3)
	await _shot("delete_01_house_selected")
	press_delete.call()
	await _wait(0.5)
	print("AUTOTEST delete built %s: dying %s, hp %.0f, selection cleared %s" % [built.display_name, built.dying, built.hp, rts.selected_building == null])
	await _shot("delete_02_house_collapsing")
	main.rig.focus_on(frame.global_position)
	await _wait(0.9)
	rts.select_building(frame)
	print("AUTOTEST delete foundation %s: complete %s, %.0f %% built, hp %.0f / %.0f" % [frame.display_name, frame.is_complete(), frame.percent(), frame.hp, frame.max_hp])
	press_delete.call()
	await _wait(0.5)
	print("AUTOTEST delete foundation: dying %s" % frame.dying)
	var doomed: Unit = main.spawn_settler(spot - outward * 6.0, player)
	await _wait(0.3)
	rts.select([doomed, hero])
	press_delete.call()
	await _wait(0.3)
	print("AUTOTEST delete units: settler %s, hero %s (still selected %s), selected now %d" % [Unit.Life.keys()[doomed.life], Unit.Life.keys()[hero.life],
		rts.selected.has(hero), rts.selected.size()])
	rts.select_building(foreign)
	press_delete.call()
	await _wait(0.3)
	print("AUTOTEST delete enemy %s: allowed %s, dying %s" % [foreign.display_name, Demolition.allowed(foreign, player), foreign.dying])
	var kept: Building = main.place_building(house_name, spot - outward * 14.0 + side * 18.0, player, true, 0.0)
	rts.select_building(kept)
	main.session.toggle_rts()
	await _wait(0.4)
	press_delete.call()
	await _wait(0.3)
	print("AUTOTEST delete in %s view: house dying %s" % [CameraRig.Mode.keys()[main.rig.mode], kept.dying])
	await _wait(3.0)
	print("AUTOTEST delete after collapse: house freed %s, foundation freed %s, enemy house alive %s" % [not is_instance_valid(built), not is_instance_valid(frame),
		is_instance_valid(foreign) and not foreign.dying])
	var target: Building = main.place_building(Economy.house_for(GameConfig.ENEMY_PLAYER), spot + outward * 14.0, GameConfig.ENEMY_PLAYER, false, 0.0)
	print("AUTOTEST torch foundation %s: hp %.0f / %.0f, built %.0f %%, targetable %s, hero siege %s" % [target.display_name, target.hp, target.max_hp,
		target.percent(), target.is_targetable(), hero.combat.siege != null])
	var stand := target.global_position + Vector3(0.0, 0.0, target.radius + 1.2)
	_place(hero, Vector3(stand.x, WorldMap.height(stand.x, stand.z) + 0.2, stand.z))
	hero.rotation.y = 0.0
	main.session.direct.aim_yaw = 0.0
	main.session.direct.aim_pitch = deg_to_rad(-8.0)
	await _wait(0.8)
	var torch_target: Building = main.session.direct.torch_target()
	print("AUTOTEST torch target: %s" % (torch_target.display_name if torch_target else "none"))
	main.session.direct.scripted_torch = true
	Engine.time_scale = 3.0
	var samples: Array[String] = []
	for _tick in 45:
		await _wait(1.0)
		samples.append("%.0f" % target.hp if is_instance_valid(target) else "gone")
		if not is_instance_valid(target) or target.dying:
			break
	Engine.time_scale = 1.0
	main.session.direct.scripted_torch = false
	print("AUTOTEST torch foundation hp samples: %s; destroyed %s" % [", ".join(samples), not is_instance_valid(target) or target.dying])
	await _shot("torch_foundation_destroyed")
	main.session.toggle_rts()
	await _wait(1.0)
	_place(hero, spot + outward * 20.0)
	hero.take_damage(hero.hp + 100000.0, "Hand", null)
	await _wait(0.4)
	print("AUTOTEST ransom hero %s (%s) knocked out: %s, view %s, %.1f m from the Town Center" % [hero.display_name(), hero.unit_name,
		Unit.Life.keys()[hero.life], CameraRig.Mode.keys()[main.rig.mode], hero.global_position.distance_to(home)])
	print("AUTOTEST ransom price %s (age %d), offered at the Town Center %s" % [Economy.cost_text(Ransom.cost(player)), Economy.age(player), Ransom.offered_at(center.unit_name)])
	Economy.set_stock(player, {"Food": 500.0, "Wood": 500.0, "Gold": 40.0})
	rts.select_building(center)
	main.rig.focus_on(home + outward * 6.0)
	await _wait(0.9)
	var ransom_cell := -1
	for index in console._cells.size():
		if console._cells[index].visible and console._cells[index].tooltip_text.contains("back to this building"):
			ransom_cell = index
	print("AUTOTEST ransom cell %d, poor: tooltip '%s', tint %s" % [ransom_cell, console._cells[ransom_cell].tooltip_text.replace("\n", " | ") if ransom_cell >= 0 else "-",
		str(console._cells[ransom_cell].modulate) if ransom_cell >= 0 else "-"])
	if ransom_cell >= 0:
		console._cells[ransom_cell].pressed.emit()
	await _wait(0.3)
	print("AUTOTEST ransom while poor: hero %s, coin %.0f" % [Unit.Life.keys()[hero.life], Economy.amount(player, "Gold")])
	Economy.set_stock(player, {"Food": 500.0, "Wood": 500.0, "Gold": 350.0})
	await _wait(0.5)
	for index in console._cells.size():
		if console._cells[index].visible and console._cells[index].tooltip_text.contains("back to this building"):
			ransom_cell = index
	print("AUTOTEST ransom cell %d, rich: tooltip '%s', tint %s, icon %s" % [ransom_cell, console._cells[ransom_cell].tooltip_text.replace("\n", " | "),
		str(console._cells[ransom_cell].modulate), "ransom art" if console._cells[ransom_cell].texture_normal == UiArt.texture(Ransom.ICON_ART) else "fallback"])
	await _shot("ransom_01_button")
	console._cells[ransom_cell].pressed.emit()
	await _wait(0.1)
	var gap := Vector2(hero.global_position.x - home.x, hero.global_position.z - home.z).length() - center.radius
	print("AUTOTEST ransom paid: hero %s, hp %.0f / %.0f, coin %.0f, %.1f m from the Town Center edge" % [Unit.Life.keys()[hero.life], hero.hp, hero.max_hp,
		Economy.amount(player, "Gold"), gap])
	await _wait(0.8)
	print("AUTOTEST ransom later: hero %s, hp %.0f, view %s" % [Unit.Life.keys()[hero.life], hero.hp, CameraRig.Mode.keys()[main.rig.mode]])
	await _wait(0.4)
	print("AUTOTEST ransom cell after revive: tooltip '%s', tint %s" % [console._cells[ransom_cell].tooltip_text.replace("\n", " | "), str(console._cells[ransom_cell].modulate)])
	await _shot("ransom_02_revived_at_town_center")
	main.session.toggle_rts()
	await _wait(1.2)
	print("AUTOTEST ransom tab: view %s, hero controller %s" % [CameraRig.Mode.keys()[main.rig.mode], hero.controller.get_script().get_global_name() if hero.controller else "-"])
	await _shot("ransom_03_third_person")


func _round8_test() -> void:
	var hero: Unit = main.hero
	var player := hero.player
	var map := WorldMap.data
	if map:
		for vertex in range(0, map.water_color.size() / 4):
			if map.water_color[vertex * 4 + 3] > 0:
				print("AUTOTEST round8 water: raw %d %d %d -> tint %s" % [map.water_color[vertex * 4], map.water_color[vertex * 4 + 1], map.water_color[vertex * 4 + 2], str(map.water_tint(vertex))])
				break
	var house := Economy.house_for(player)
	var slope_spot := Vector3.INF
	var radius := Placement.footprint(house)
	for ring in range(4, 40, 2):
		for step in 16:
			var angle := TAU * step / 16.0
			var spot := hero.global_position + Vector3(cos(angle), 0.0, sin(angle)) * float(ring)
			spot.y = WorldMap.height(spot.x, spot.z)
			var drop := Placement.slope(spot, radius)
			if drop > 0.35 and drop < Placement.MAX_STEP and not WorldMap.near_water(spot.x, spot.z, 0.3):
				slope_spot = spot
				break
		if slope_spot != Vector3.INF:
			break
	if slope_spot != Vector3.INF:
		var placed: Building = main.place_building(house, slope_spot, player, true, 0.0)
		print("AUTOTEST round8 settle: %s on a %.2f m slope, centre ground %.2f, building at %.2f, lowest corner %.2f" % [house, Placement.slope(slope_spot, radius), WorldMap.height(slope_spot.x, slope_spot.z), placed.global_position.y, Placement.settled_height(house, slope_spot, 0.0)])
		placed.queue_free()
	else:
		print("AUTOTEST round8 settle: no sloped spot found")
	main.hud.toggle_shipment_menu()
	await _wait(0.3)
	var menu: ShipmentMenu = main.hud.get("_shipment_menu")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	if menu:
		menu.call("_unhandled_input", right)
	await _wait(0.2)
	var after_right := is_instance_valid(menu) and not menu.is_queued_for_deletion()
	var key: InputEvent = null
	for entry: InputEvent in InputMap.action_get_events("home_city"):
		if entry is InputEventKey:
			key = entry.duplicate()
	if key and is_instance_valid(menu):
		(key as InputEventKey).pressed = true
		menu.call("_unhandled_input", key)
	await _wait(0.2)
	print("AUTOTEST round8 shipment panel: open after right-click %s, closed after H %s" % [str(after_right), str(not is_instance_valid(menu) or menu.is_queued_for_deletion())])
	var prey: Array[ResourceSite] = []
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and site.huntable and site.alive:
			prey.append(site)
	var home: Vector3 = main.town_center.global_position
	prey.sort_custom(func(a: ResourceSite, b: ResourceSite) -> bool: return a.global_position.distance_to(home) < b.global_position.distance_to(home))
	if prey.size() >= 2:
		var target := prey[0]
		var standing := target.get("_pick") as CylinderShape3D
		print("AUTOTEST round8 prey: %s hp %.0f, pick radius %.2f height %.2f" % [target.unit_name, target.hp, standing.radius, standing.height])
		var toward_home: Vector3 = (home - target.global_position)
		toward_home.y = 0.0
		var shooter_spot: Vector3 = target.global_position + toward_home.normalized() * 6.0
		var gunner: Unit = main.spawn("Musketeer", shooter_spot, {}, player)
		await _wait(0.6)
		var before_hp := target.hp
		gunner.combat.cooldown = 0.0
		var started := gunner.combat.start(gunner.combat.ranged, target.chest_position(), null, 0.0)
		await _wait(2.0)
		print("AUTOTEST round8 musket shot at prey: started %s, %s hp %.1f -> %.1f, alive %s" % [str(started), target.unit_name, before_hp, target.hp, str(target.alive)])
		gunner.queue_free()
		var hunted := prey[1]
		var approach: Vector3 = hunted.global_position - main.town_center.global_position
		approach.y = 0.0
		var settler_spot: Vector3 = hunted.global_position - approach.normalized() * 18.0
		var settler: Unit = main.spawn_settler(settler_spot, player)
		await _wait(0.3)
		print("AUTOTEST round8 settler: hunt reach %.2f m" % settler.hunt_reach)
		(settler.controller as AIController).command(Command.gather(hunted))
		await _wait(0.5)
		var first_order: Command = (settler.controller as AIController).current()
		print("AUTOTEST round8 settler order target %s (wanted %s)" % [str((first_order.target as Node).name) if first_order and is_instance_valid(first_order.target) else "-", str(hunted.name)])
		var kill_distance := -1.0
		var shot_started := false
		var watch := 0.0
		while watch < 25.0 and hunted.alive:
			await get_tree().physics_frame
			watch += get_physics_process_delta_time()
			if float(settler.get("_hunt_left")) > 0.0:
				shot_started = true
			kill_distance = Vector2(settler.global_position.x - hunted.global_position.x, settler.global_position.z - hunted.global_position.z).length()
		var carcass := hunted.get("_pick") as CylinderShape3D
		print("AUTOTEST round8 settler hunt: killed %s after %.1f s at %.1f m, shot animation started %s, carcass pick radius %.2f height %.2f" % [str(not hunted.alive), watch, kill_distance, str(shot_started), carcass.radius, carcass.height])
		var amount_before := hunted.amount
		await _wait(8.0)
		var left := hunted.amount if is_instance_valid(hunted) else 0.0
		var gap := Vector2(settler.global_position.x - hunted.global_position.x, settler.global_position.z - hunted.global_position.z).length() if is_instance_valid(hunted) else -1.0
		print("AUTOTEST round8 settler gather: food %.1f -> %.1f, settler at %.1f m" % [amount_before, left, gap])
		if is_instance_valid(hunted):
			var view_from := hunted.global_position + Vector3(0.0, 6.0, 3.0)
			var toward := hunted.global_position + Vector3(0.45, 0.2, 0.0)
			var query := PhysicsRayQueryParameters3D.create(view_from, view_from + (toward - view_from).normalized() * 20.0, GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_PICK))
			var hit := get_viewport().world_3d.direct_space_state.intersect_ray(query)
			print("AUTOTEST round8 carcass click: ray hits %s" % (str((hit["collider"] as Node).name) if not hit.is_empty() else "nothing"))
	else:
		print("AUTOTEST round8 prey: fewer than two live animals")
	var food_cart := ObjectVisual.new()
	add_child(food_cart)
	food_cart.build("NuggetDroppedFood", 0)
	var bare := 0
	var surfaces := 0
	for mesh: MeshInstance3D in food_cart.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			surfaces += 1
			if material and material.albedo_texture == null:
				bare += 1
	print("AUTOTEST round8 treasure texture: NuggetDroppedFood %d surfaces, %d without a texture" % [surfaces, bare])
	var sheep_text: String = main.treasures.call("_text", {"applied": "%s has found two stray sheep.", "unit_type": "Sheep"}, player)
	var berry_text: String = main.treasures.call("_text", {"applied": "%1s has discovered blueberries worth %2d %3s.", "amount": 100.0, "resource": "Food"}, player)
	var boots_text: String = main.treasures.call("_text", {"applied": "%s has recovered the boots of El Pollo Guapo, which increases speed by %2.2f%%.", "amount": 10.0}, player)
	print("AUTOTEST round8 treasure text: '%s' | '%s' | '%s'" % [sheep_text, berry_text, boots_text])
	food_cart.queue_free()
	var mill_spot: Variant = Placement.find_spot(main, "Mill", main.town_center.global_position, 0.0, player, 14.0, 40.0, RandomNumberGenerator.new())
	if mill_spot is Vector3:
		var mill: Building = main.place_building("Mill", mill_spot, player, false, 0.0)
		var farmer: Unit = main.spawn_settler((mill_spot as Vector3) + Vector3(5.0, 0.0, 0.0), player)
		await _wait(0.3)
		(farmer.controller as AIController).command(Command.build(mill))
		await _wait(3.0)
		mill.add_build(mill.build_points)
		await _wait(1.0)
		var order: Command = (farmer.controller as AIController).current()
		print("AUTOTEST round8 mill: complete %s, builder order %s, target is the field %s" % [str(mill.is_complete()), Command.Kind.keys()[order.kind] if order else "none", str(order != null and order.target == mill.field_site)])
	else:
		print("AUTOTEST round8 mill: no spot")
	var sky: SkyCycle = main.sky
	sky.set_hour(12.0)
	sky.set_weather(SkyCycle.Weather.CLEAR)
	sky.call("_apply", 0.0)
	var clear_fog := sky.environment.fog_density
	sky.set_weather(SkyCycle.Weather.CLOUDY)
	sky.call("_apply", 0.0)
	var cloudy_fog := sky.environment.fog_density
	sky.set_hour(18.8)
	sky.set_weather(SkyCycle.Weather.CLEAR)
	sky.call("_apply", 0.0)
	var sunset_fog := sky.environment.fog_density
	sky.set_weather(SkyCycle.Weather.PRECIPITATION)
	sky.call("_apply", 0.0)
	var rain_fog := sky.environment.fog_density
	var foggy_nights := 0
	var day_fog_rolls := 0
	for night in 200:
		sky.set_weather(SkyCycle.Weather.CLEAR)
		sky.hour = 23.0
		sky.set("_was_night", false)
		sky.call("_night_fog")
		if sky.weather == SkyCycle.Weather.FOG:
			foggy_nights += 1
		sky.hour = 12.0
		if sky.call("_next_weather") == SkyCycle.Weather.FOG:
			day_fog_rolls += 1
	sky.hour = 23.0
	sky.set_weather(SkyCycle.Weather.FOG)
	sky.call("_apply", 0.0)
	var night_fog := sky.environment.fog_density
	sky.set("_was_night", true)
	sky.hour = 7.0
	sky.call("_night_fog")
	print("AUTOTEST round8 fog: clear noon %.4f, cloudy %.4f, sunset %.4f, rain %.4f, foggy night %.4f; foggy nights %d/200, daytime fog rolls %d/200, weather at sunrise %s" % [clear_fog, cloudy_fog, sunset_fog, rain_fog, night_fog, foggy_nights, day_fog_rolls, SkyCycle.Weather.keys()[sky.weather]])
	await _round8_more()
	await _round8_extra()


func _round8_more() -> void:
	var hero: Unit = main.hero
	var player := hero.player
	print("AUTOTEST round8 sword: melee %s anim %s hit %.2f, extra hits %s" % [hero.combat.melee.name if hero.combat.melee else "-", hero.combat.melee.anim if hero.combat.melee else "-", hero.combat.melee.hit_time if hero.combat.melee else 0.0, str(hero.combat.melee.extra_hits) if hero.combat.melee else "-"])
	var foe: Unit = main.spawn("Musketeer", hero.global_position + (-hero.global_basis.z) * 1.2, {}, 2)
	await _wait(0.4)
	if foe:
		foe.global_position = hero.global_position + (-hero.global_basis.z) * 1.2
		var hp_before := foe.hp
		hero.combat.melee_cooldown = 0.0
		var landed := [0]
		var count_hit := func(target: Unit, _amount: float) -> void:
			if target == foe:
				landed[0] += 1
		hero.combat.hit_landed.connect(count_hit)
		var swung := hero.combat.start(hero.combat.melee, foe.chest_position(), foe, 0.0)
		await _wait(2.0)
		hero.combat.hit_landed.disconnect(count_hit)
		print("AUTOTEST round8 sword swing: started %s, hits on the musketeer %d, hp %.0f -> %.0f" % [str(swung), landed[0], hp_before, foe.hp])
		foe.queue_free()
	var house := Economy.house_for(player)
	var spot: Variant = Placement.find_spot(main, house, main.town_center.global_position, 0.0, player, 12.0, 40.0, RandomNumberGenerator.new())
	if spot is Vector3:
		var target: Building = main.place_building(house, spot, player, true, 0.0)
		target.take_damage(target.max_hp * 0.5, "Siege", null)
		var damaged := target.hp
		var mender: Unit = main.spawn_settler((spot as Vector3) + Vector3(6.0, 0.0, 0.0), player)
		await _wait(0.3)
		(mender.controller as AIController).command(Command.build(target))
		await _wait(8.0)
		var order: Command = (mender.controller as AIController).current()
		print("AUTOTEST round8 repair: needs repair %s, hp %.0f -> %.0f of %.0f, settler order %s" % [str(target.needs_repair()), damaged, target.hp, target.max_hp, Command.Kind.keys()[order.kind] if order else "none"])
		var direct: DirectController = main.session.direct
		target.take_damage(target.max_hp * 0.3, "Siege", null)
		var beside: Vector3 = target.global_position + Vector3(target.radius * 1.42 + 1.0, 0.0, 0.0)
		hero.global_position = Vector3(beside.x, WorldMap.height(beside.x, beside.z) + 0.2, beside.z)
		await _wait(0.3)
		direct.crosshair_building = target
		print("AUTOTEST round8 hero repair target: %s" % str(direct.build_target() != null))
		direct.crosshair_building = null


func _round8_extra() -> void:
	var hero: Unit = main.hero
	var player := hero.player
	var map := WorldMap.data
	var deep_spot := Vector3.INF
	var shallow_count := 0
	if map:
		for row in range(0, map.depth, 2):
			for column in range(0, map.width, 2):
				var center := map.to_world([(column + 0.5) * map.tile_size, 0.0, (row + 0.5) * map.tile_size])
				if WorldMap.is_deep_water(center.x, center.z) and deep_spot == Vector3.INF:
					deep_spot = center
				elif map.water_depth(center.x, center.z) > 0.05 and not WorldMap.is_deep_water(center.x, center.z):
					shallow_count += 1
	var blocks: Node = main.field.get_node_or_null("DeepWater")
	if deep_spot != Vector3.INF:
		deep_spot.y = WorldMap.height(deep_spot.x, deep_spot.z)
		var nav_map: RID = main.get_world_3d().navigation_map
		var closest := NavigationServer3D.map_get_closest_point(nav_map, deep_spot)
		print("AUTOTEST round8 deep water: %d blocks, deep point %s -> nearest walkable %s (%.1f m away, deep there %s), shallow wet samples %d" % [blocks.get_child_count() if blocks else 0, str(deep_spot), str(closest), Vector2(closest.x - deep_spot.x, closest.z - deep_spot.z).length(), str(WorldMap.is_deep_water(closest.x, closest.z)), shallow_count])
	var pike: Unit = main.spawn("Pikeman", main.town_center.global_position + Vector3(12.0, 0.0, 12.0), {}, player)
	await _wait(0.5)
	if pike and pike.visual:
		print("AUTOTEST round8 pikeman locomotion: %s" % str(pike.visual.get("locomotion_names")))
		pike.queue_free()
	var trail_hit := ""
	if WorldMap.data and not WorldMap.data.trade_routes.is_empty():
		var route: Dictionary = WorldMap.data.trade_routes[0]
		var points: Array = route.get("points", [])
		if points.size() > 4:
			var on_track: Vector3 = WorldMap.data.to_world(points[points.size() / 2])
			trail_hit = Placement.problem(main, Economy.house_for(player), on_track, 0.0, player, false)
	print("AUTOTEST round8 house on the trade route: '%s'" % trail_hit)
	var home: Building = main.town_center
	Economy.add(player, "Food", 2000.0)
	Economy.add(player, "Wood", 2000.0)
	Economy.add(player, "Gold", 2000.0)
	var villager := Economy.villager_for(player)
	var single := home.train(villager, 1)
	var stacked := home.train(villager, Building.STACK_SIZE)
	print("AUTOTEST round8 batch training: single '%s', stack '%s', queue %s, queued units %d, stack time %.1f s vs single %.1f s" % [single, stacked, str(home.queue), home.queued_units(), home.train_time(home.queue[-1]) if not home.queue.is_empty() else 0.0, home.train_time(villager)])
	var before_count := Economy.count_of(player, villager)
	home.cancel_last()
	print("AUTOTEST round8 batch cancel: queue %s" % str(home.queue))
	var kinds := ["Food", "Wood", "Gold"]
	var shop: Building = main.place_building("Market", home.global_position + Vector3(16.0, 0.0, 8.0), player, true)
	await _wait(0.3)
	var stock_start := kinds.map(func(kind: String) -> float: return roundf(Economy.amount(player, kind)))
	var upgrades: Array[String] = []
	for tech: String in shop.techs_offered():
		if upgrades.size() < 3 and shop.research(tech) == "":
			upgrades.append(tech)
	home.train(villager, Building.STACK_SIZE)
	home.train(villager, 1)
	var stock_queued := kinds.map(func(kind: String) -> float: return roundf(Economy.amount(player, kind)))
	print("AUTOTEST round8 stop all: town center queue %s, market queue %s, upgrades counted as queued %s" % [str(home.queue), str(shop.queue), str(upgrades.map(func(tech: String) -> bool: return Techs.is_queued(player, tech)))])
	home.cancel_all()
	shop.cancel_all()
	var stock_after := kinds.map(func(kind: String) -> float: return roundf(Economy.amount(player, kind)))
	print("AUTOTEST round8 stop all: queues now %s and %s, elapsed %.1f and %.1f, upgrades still queued %s, problems researching again %s" % [str(home.queue), str(shop.queue), home.train_elapsed, shop.train_elapsed,
		str(upgrades.map(func(tech: String) -> bool: return Techs.is_queued(player, tech))), str(upgrades.map(func(tech: String) -> String: return Techs.problem(player, tech)))])
	print("AUTOTEST round8 stop all: stock %s -> %s -> %s" % [str(stock_start), str(stock_queued), str(stock_after)])
	var worker: Unit = main.spawn_settler(main.town_center.global_position + Vector3(10.0, 0.0, -10.0), player)
	var raider: Unit = main.spawn("Musketeer", worker.global_position + Vector3(3.0, 0.0, 0.0), {}, 2)
	await _wait(0.4)
	worker.take_damage(1.0, "Ranged", raider)
	var answer: Command = (worker.controller as AIController).current()
	print("AUTOTEST round8 villager fights back: order %s, target is the attacker %s, has ranged %s melee %s" % [Command.Kind.keys()[answer.kind] if answer else "none", str(answer != null and answer.target == raider), str(worker.combat.ranged != null), str(worker.combat.melee != null)])
	var raider_hp := raider.hp
	await _wait(4.0)
	print("AUTOTEST round8 villager attack: musketeer hp %.0f -> %.0f" % [raider_hp, raider.hp if is_instance_valid(raider) else 0.0])
	if is_instance_valid(raider):
		raider.queue_free()
	var roamer: ResourceSite = null
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and site.huntable and site.alive:
			roamer = site
			break
	if roamer:
		var start := roamer.global_position
		roamer.set("_roam_wait", 0.0)
		await _wait(6.0)
		var wandered := Vector2(roamer.global_position.x - start.x, roamer.global_position.z - start.z).length()
		var before_flee := roamer.global_position
		roamer.hurt(1.0, roamer.global_position + Vector3(3.0, 0.0, 0.0))
		await _wait(3.0)
		var fled := Vector2(roamer.global_position.x - before_flee.x, roamer.global_position.z - before_flee.z).length()
		print("AUTOTEST round8 animals: %s wandered %.1f m, fled %.1f m away from the shot (moved toward -x %s), near water %s" % [roamer.unit_name, wandered, fled, str(roamer.global_position.x < before_flee.x), str(WorldMap.near_water(roamer.global_position.x, roamer.global_position.z, 0.5))])
	main.session.toggle_rts()
	await _wait(0.5)
	main.session.rts.selected = [hero] as Array[Unit]
	await _wait(0.5)
	var console_node: Node = main.hud.get("_console")
	var row: HBoxContainer = console_node.get("_ability_row") if console_node else null
	print("AUTOTEST round8 ability row: %s" % ("visible %s with %d buttons" % [str(row.visible), row.get_child_count()] if row else "console not found"))
	await _shot("round8_ability_panel")



func _crowded(family: String, home: Vector3) -> ResourceSite:
	var best: ResourceSite = null
	var best_score := -1.0
	var sites: Array[ResourceSite] = []
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and not site is FieldSite and site.family() == family and site.is_available() and site.global_position.distance_to(home) < 90.0:
			sites.append(site)
	for site: ResourceSite in sites:
		var neighbours := 0
		for other: ResourceSite in sites:
			if other != site and other.global_position.distance_to(site.global_position) < 3.5:
				neighbours += 1
		var score := neighbours * 100.0 - site.global_position.distance_to(home)
		if score > best_score:
			best_score = score
			best = site
	return best


func _send_crew(site: ResourceSite, count: int, from: Vector3) -> Array[Unit]:
	var crew: Array[Unit] = []
	for index in count:
		var spot := from + Vector3(cos(index * 0.9), 0.0, sin(index * 0.9)) * 2.0
		var settler: Unit = main.spawn_settler(spot, GameConfig.local_player)
		crew.append(settler)
	await _wait(0.3)
	for settler: Unit in crew:
		(settler.controller as AIController).command(Command.gather(site))
	return crew


func _crew_report(label: String, site: ResourceSite, crew: Array[Unit], seconds: float) -> void:
	await _wait(seconds)
	var working := 0
	var on_target := 0
	var idle := 0
	var stuck := 0
	for settler: Unit in crew:
		if not is_instance_valid(settler):
			continue
		var ai := settler.controller as AIController
		var gathering := str(settler.visual.get("_work_anim")) != "" if settler.visual else false
		if gathering:
			working += 1
			if ai.get("_gather_site") == site:
				on_target += 1
		elif ai.current() == null:
			idle += 1
		else:
			stuck += 1
		settler.queue_free()
	print("AUTOTEST gather spots %s: %s, %d spots open, %d of %d working (%d on it), %d idle, %d still walking or stuck" % [label, site.unit_name if is_instance_valid(site) else "-", site.open_spots() if is_instance_valid(site) else 0, working, crew.size(), on_target, idle, stuck])


func _gather_spots_test() -> void:
	var home: Vector3 = main.town_center.global_position
	var bush := _crowded("AbstractFruit", home)
	if bush:
		var nearby: Array[String] = []
		for node in get_tree().get_nodes_in_group("resources"):
			var other := node as ResourceSite
			if other and other != bush and other.family() == bush.family() and other.global_position.distance_to(bush.global_position) < GameConfig.GATHER_SEARCH:
				nearby.append("%.1fm/%d open" % [other.global_position.distance_to(bush.global_position), other.open_spots()])
		print("AUTOTEST gather spots bushes near the cluster bush: %s" % str(nearby))
		var crew := await _send_crew(bush, 8, bush.global_position + (bush.global_position - home).normalized() * 10.0)
		var traces: Array[Array] = []
		for settler: Unit in crew:
			traces.append([])
		for tick in 60:
			await _wait(0.25)
			for index in crew.size():
				var ai := crew[index].controller as AIController
				var order: Command = ai.current()
				var site_now: Variant = ai.get("_gather_site")
				var note := "%s#%d s%d r%d %s%s" % [str((site_now as Node).name).right(6) if is_instance_valid(site_now) else "-", int(ai.get("_gather_slot")), order.skipped.size() if order else -1, order.retries if order else -1,
					"W" if str(crew[index].visual.get("_work_anim")) != "" else ("I" if order == null else "m"), "" if order == null or order.target != null else "?"]
				if traces[index].is_empty() or traces[index][-1] != note:
					traces[index].append(note)
		for index in crew.size():
			print("AUTOTEST gather trace %d: %s" % [index, " > ".join(traces[index].slice(0, 14))])
		await _crew_report("berry cluster", bush, crew, 0.1)
	var tree := _crowded("Tree", home)
	if tree:
		var crew := await _send_crew(tree, 6, home + (tree.global_position - home).normalized() * 18.0)
		await _crew_report("deep forest tree", tree, crew, 18.0)
	var mine: ResourceSite = null
	var mine_distance := INF
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and site.family() == "AbstractMine" and site.global_position.distance_to(home) < mine_distance:
			mine_distance = site.global_position.distance_to(home)
			mine = site
	if mine:
		var crew := await _send_crew(mine, 12, mine.global_position + (mine.global_position - home).normalized() * 12.0)
		await _crew_report("gold mine", mine, crew, 15.0)
	var prey: ResourceSite = null
	var prey_distance := INF
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site and site.huntable and site.alive and site.global_position.distance_to(home) < prey_distance:
			prey_distance = site.global_position.distance_to(home)
			prey = site
	if prey:
		prey.kill()
		await _wait(1.0)
		var crew := await _send_crew(prey, 5, prey.global_position + (home - prey.global_position).normalized() * 12.0)
		await _crew_report("carcass", prey, crew, 15.0)
	var mill_spot: Variant = Placement.find_spot(main, "Mill", home, 0.0, GameConfig.local_player, 14.0, 40.0, RandomNumberGenerator.new())
	if mill_spot is Vector3:
		var mill: Building = main.place_building("Mill", mill_spot, GameConfig.local_player, true, 0.0)
		await _wait(1.0)
		var crew := await _send_crew(mill.field_site, 8, (mill_spot as Vector3) + Vector3(12.0, 0.0, 0.0))
		print("AUTOTEST gather spots mill slots: %d of %d usable, limit %d" % [mill.field_site.open_slots(), mill.field_site.slots.size(), mill.field_site.limit])
		var mill_traces: Array[Array] = []
		for settler: Unit in crew:
			mill_traces.append([])
		for tick in 60:
			await _wait(0.25)
			for index in crew.size():
				var ai := crew[index].controller as AIController
				var order: Command = ai.current()
				var target_now: Variant = order.target if order else null
				var note := "%s#%d s%d r%d %s" % [str((target_now as Node).name).right(8) if is_instance_valid(target_now) else "-", int(ai.get("_gather_slot")), order.skipped.size() if order else -1, order.retries if order else -1,
					"W" if str(crew[index].visual.get("_work_anim")) != "" else ("I" if order == null else "m")]
				if mill_traces[index].is_empty() or mill_traces[index][-1] != note:
					mill_traces[index].append(note)
		for index in crew.size():
			print("AUTOTEST mill trace %d: %s" % [index, " > ".join(mill_traces[index].slice(0, 12))])
		await _crew_report("mill", mill.field_site, crew, 0.1)


func _round9_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var home: Vector3 = main.town_center.global_position
	var wet := Vector3.INF
	var map := WorldMap.data
	if map:
		for row in range(0, map.depth, 2):
			for column in range(0, map.width, 2):
				var center := map.to_world([(column + 0.5) * map.tile_size, 0.0, (row + 0.5) * map.tile_size])
				if WorldMap.is_deep_water(center.x, center.z) and wet == Vector3.INF:
					wet = center
	if wet != Vector3.INF:
		var swimmer: Unit = main.spawn_settler(wet, me)
		swimmer.global_position = Vector3(wet.x, WorldMap.height(wet.x, wet.z) + 0.2, wet.z)
		await _wait(1.5)
		var spot := swimmer.global_position
		print("AUTOTEST round9 water: dropped at %s, now %s (%.1f m away), deep water there %s, near water %s" % [str(wet.snapped(Vector3.ONE * 0.1)), str(spot.snapped(Vector3.ONE * 0.1)), Vector2(spot.x - wet.x, spot.z - wet.z).length(), str(WorldMap.is_deep_water(spot.x, spot.z)), str(WorldMap.near_water(spot.x, spot.z, 1.9))])
		swimmer.queue_free()
	else:
		print("AUTOTEST round9 water: no deep water on this map")
	var nearest := INF
	for entry: Dictionary in main.treasures.treasures:
		var holder: Node3D = entry.get("holder")
		if not is_instance_valid(holder):
			continue
		for start: Vector3 in main.starts.values():
			nearest = minf(nearest, Vector2(start.x - holder.global_position.x, start.z - holder.global_position.z).length())
	print("AUTOTEST round9 treasures: %d placed, nearest to a player start %.1f m" % [main.treasures.treasures.size(), nearest])
	var enemy_building: Building = null
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and GameConfig.is_enemy(me, building.player) and building.is_targetable():
			enemy_building = building
			break
	if enemy_building:
		main.session.direct.crosshair_building = enemy_building
		await _wait(0.4)
		var panel: Control = main.hud.get("_target_panel")
		var label: Label = main.hud.get("_target_name")
		print("AUTOTEST round9 target bar: visible %s, text '%s', in tree %s, rect %s, parent %s, hud class %s" % [str(panel.visible if panel else false), label.text if label else "-", str(panel.is_visible_in_tree()), str(panel.get_global_rect()), str(panel.get_parent().name), main.hud.get_class()])
		main.hud.set("_target_left", 30.0)
		await _shot("round9_target_bar")
		main.hud.set("_target_left", 0.0)
		main.session.direct.crosshair_building = null
		await _wait(3.5)
		print("AUTOTEST round9 target bar after looking away 3.5 s: visible %s" % str(panel.visible if panel else false))
	for unit_name: String in ["Musketeer", "Crossbowman", "Settler", "Skirmisher", "Longbowman"]:
		if AssetCache.unit(unit_name).is_empty():
			continue
		var sample: Unit = main.spawn(unit_name, home + Vector3(12.0, 0.0, 12.0), {}, me)
		await _wait(0.2)
		if sample and sample.visual:
			print("AUTOTEST round9 smoke: %s weapon %s, musket smoke %s" % [unit_name, Attack.weapon_name(sample.visual.manifest, sample.combat.ranged) if sample.combat.ranged else "-", str(sample.visual.fires_gun)])
			sample.queue_free()
	var foundry := AssetCache.instantiate("models/buildings/artillery_depot/west/age_2/west_artillerydepot_age2.gltf")
	if foundry:
		var names: Array[String] = []
		for mesh: Node in foundry.find_children("*", "MeshInstance3D", true, false):
			names.append(str(mesh.name))
		print("AUTOTEST round9 foundry meshes: %s" % str(names))
		foundry.free()
	var town: Building = main.town_center
	Economy.add(me, "Food", 5000.0)
	Economy.add(me, "Wood", 5000.0)
	for extra in 2:
		var house_spot: Variant = Placement.find_spot(main, Economy.house_for(me), home, 0.0, me, 14.0, 50.0, RandomNumberGenerator.new())
		if house_spot is Vector3:
			main.place_building(Economy.house_for(me), house_spot, me, true, 0.0)
	await _wait(0.5)
	Economy.cheat_speed[me] = 100.0
	var before := get_tree().get_nodes_in_group("units").size()
	var trained_frames: Array[int] = []
	var record := func(_building: Building, _unit_name: String) -> void:
		trained_frames.append(Engine.get_physics_frames())
	town.trained.connect(record)
	print("AUTOTEST round9 batch order: '%s', queue %s" % [town.train(Economy.villager_for(me), Building.STACK_SIZE), str(town.queue)])
	var waited := 0.0
	while trained_frames.size() < Building.STACK_SIZE and waited < 20.0:
		await _wait(0.25)
		waited += 0.25
	town.trained.disconnect(record)
	Economy.cheat_speed[me] = 1.0
	print("AUTOTEST round9 batch: %d units out after %.1f s, in frames %s, units %d -> %d" % [trained_frames.size(), waited, str(trained_frames), before, get_tree().get_nodes_in_group("units").size()])

func _firepit_test() -> void:
	var me := GameConfig.local_player
	var home: Vector3 = main.town_center.global_position
	var pit_name := "FirePit"
	var spot: Variant = Placement.find_spot(main, pit_name, home, 0.0, me, 16.0, 50.0, RandomNumberGenerator.new())
	if not spot is Vector3:
		print("AUTOTEST firepit: no spot")
		return
	var pit: Building = main.place_building(pit_name, spot, me, true, 0.0)
	await _wait(1.0)
	var field: FieldSite = pit.field_site
	print("AUTOTEST firepit: %s dance %s at %s, slots %d" % [pit_name, str(Modes.is_dance_building(pit_name)), str(pit.global_position.snapped(Vector3.ONE * 0.1)), field.slots.size() if field else -1])
	for skeleton: Skeleton3D in pit.visual.model.find_children("*", "Skeleton3D", true, false):
		var dancers: Array[int] = []
		for bone in skeleton.get_bone_count():
			if skeleton.get_bone_name(bone).to_lower().contains("dancer"):
				dancers.append(bone)
		if dancers.is_empty():
			continue
		var rest_points: Array[String] = []
		var pose_points: Array[String] = []
		for bone: int in dancers.slice(0, 4):
			rest_points.append(str(((skeleton.global_transform * skeleton.get_bone_global_rest(bone)).origin - pit.global_position).snapped(Vector3.ONE * 0.1)))
			pose_points.append(str(((skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin - pit.global_position).snapped(Vector3.ONE * 0.1)))
		var players := skeleton.get_parent().find_children("*", "AnimationPlayer", true, false).size()
		print("AUTOTEST firepit skeleton %s: %d dancer bones, animators %d, rest %s, pose %s" % [str(skeleton.get_path()).right(60), dancers.size(), players, str(rest_points), str(pose_points)])
		await _wait(1.0)
		var later: Array[String] = []
		for bone: int in dancers.slice(0, 4):
			later.append(str(((skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin - pit.global_position).snapped(Vector3.ONE * 0.1)))
		print("AUTOTEST firepit skeleton pose 1 s later %s" % str(later))
	if field:
		var slot_points: Array[String] = []
		for index in mini(field.slots.size(), 6):
			slot_points.append(str((field.slot_position(index) - pit.global_position).snapped(Vector3.ONE * 0.1)))
		print("AUTOTEST firepit slots relative to the pit: %s" % str(slot_points))
		print("AUTOTEST firepit collider: radius %.1f, depth %.1f" % [pit.radius, Placement.footprint_depth(pit_name)])
		var dancers_now: Array[Unit] = []
		for index in 6:
			var dancer: Unit = main.spawn_settler(pit.global_position + Vector3(8.0 + index, 0.0, 6.0), me)
			dancers_now.append(dancer)
		await _wait(0.3)
		for dancer: Unit in dancers_now:
			(dancer.controller as AIController).command(Command.gather(field))
		await _wait(9.0)
		var angles_before: Array[float] = []
		for dancer: Unit in dancers_now:
			angles_before.append(atan2(dancer.global_position.z - pit.global_position.z, dancer.global_position.x - pit.global_position.x))
		var worst_gap := 0.0
		for tick in 16:
			await _wait(0.25)
			for dancer: Unit in dancers_now:
				var ai := dancer.controller as AIController
				var slot := int(ai.get("_gather_slot"))
				if slot >= 0:
					worst_gap = maxf(worst_gap, Vector2(dancer.global_position.x - field.slot_position(slot).x, dancer.global_position.z - field.slot_position(slot).z).length())
		var turned: Array[String] = []
		var dancing := 0
		for index in dancers_now.size():
			var dancer := dancers_now[index]
			var now_angle := atan2(dancer.global_position.z - pit.global_position.z, dancer.global_position.x - pit.global_position.x)
			turned.append("%.0f deg at %.1f m" % [rad_to_deg(angle_difference(angles_before[index], now_angle)), Vector2(dancer.global_position.x - pit.global_position.x, dancer.global_position.z - pit.global_position.z).length()])
			if str(dancer.visual.get("_work_anim")) != "":
				dancing += 1
		print("AUTOTEST firepit dancers: %d of %d dancing, turned in 4 s: %s, farthest from its spot %.2f m" % [dancing, dancers_now.size(), str(turned), worst_gap])
		main.session.toggle_rts()
		await _wait(0.6)
		await _shot("firepit_dance")


func _build_chain_test() -> void:
	var me := GameConfig.local_player
	var home: Vector3 = main.town_center.global_position
	var random := RandomNumberGenerator.new()
	var houses: Array[Building] = []
	for index in 3:
		var spot: Variant = Placement.find_spot(main, "House", home, 0.0, me, 14.0, 40.0, random)
		if not spot is Vector3:
			print("AUTOTEST build chain: no spot for house %d" % index)
			return
		houses.append(main.place_building("House", spot, me, false, 0.0))
	var builder: Unit = main.spawn_settler(houses[0].global_position + Vector3(6.0, 0.0, 6.0), me)
	await _wait(0.3)
	Economy.cheat_speed[me] = 20.0
	(builder.controller as AIController).command(Command.build(houses[0]))
	var waited := 0.0
	while waited < 60.0 and houses.any(func(house: Building) -> bool: return not house.is_complete()):
		await _wait(0.5)
		waited += 0.5
	for house: Building in houses:
		var gap := builder.global_position - house.global_position
		print("AUTOTEST build chain house: progress %.1f / %.1f, builder %.1f m away flat (%.1f, %.1f) height %.1f, house radius %.1f depth %.1f, builder moving %.1f" % [house.progress, house.build_points, Vector2(gap.x, gap.z).length(), gap.x, gap.z, gap.y, house.radius, Placement.footprint_depth("House"), builder.velocity.length()])
	Economy.cheat_speed[me] = 1.0
	var done := houses.filter(func(house: Building) -> bool: return house.is_complete()).size()
	print("AUTOTEST build chain: %d of %d houses finished by one builder after %.1f s, orders left %d" % [done, houses.size(), waited, (builder.controller as AIController).queue.size()])


func _wagon_resume_test() -> void:
	var me := GameConfig.local_player
	var home: Vector3 = main.town_center.global_position
	var wagon: Unit = main.spawn("FortWagon", home + Vector3(14.0, 0.0, 14.0), {"Civ": "british"}, me)
	wagon.set_controller(AIController.new())
	await _wait(0.3)
	var names := wagon.special_buildings()
	if names.is_empty():
		print("AUTOTEST wagon resume: the wagon builds nothing")
		return
	var spot: Variant = Placement.find_spot(main, names[0], wagon.global_position, 0.0, me, 20.0, 60.0, RandomNumberGenerator.new())
	if not spot is Vector3:
		print("AUTOTEST wagon resume: no spot")
		return
	main.rts.select([wagon])
	main.session.placer.begin(names[0], wagon)
	main.session.placer.update(spot, 0.0)
	var fort: Building = main.session.placer.confirm([wagon])
	if fort == null:
		print("AUTOTEST wagon resume: not placed, '%s'" % main.session.placer.reason)
		return
	var waited := 0.0
	while waited < 40.0 and fort.progress <= 0.0:
		await _wait(0.5)
		waited += 0.5
	var ai := wagon.controller as AIController
	ai.command(Command.move_to(wagon.global_position + (wagon.global_position - fort.global_position).normalized() * 12.0))
	await _wait(4.0)
	var left_at := fort.progress
	var away := wagon.global_position.distance_to(fort.global_position)
	main.rts.select([wagon])
	main.rts.order_build(fort)
	var resumed := ai.queue.size()
	Economy.cheat_speed[me] = 30.0
	waited = 0.0
	while waited < 60.0 and not fort.is_complete():
		await _wait(0.5)
		waited += 0.5
	Economy.cheat_speed[me] = 1.0
	print("AUTOTEST wagon resume: %s started after first order (%.1f), wagon walked %.1f m away, orders after the second click %d, finished %s, wagon used up %s" % [names[0], left_at, away, resumed, str(fort.is_complete()), str(not is_instance_valid(wagon) or not wagon.is_alive())])


func _stuck_hunt() -> void:
	var me := GameConfig.local_player
	var half := WorldMap.half_extents()
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var points: Array[Vector3] = []
	var step := 10.0
	var x := -half.x + step
	while x < half.x - step:
		var z := -half.y + step
		while z < half.y - step:
			if not WorldMap.is_water(x, z):
				points.append(Vector3(x, WorldMap.height(x, z), z))
			z += step
		x += step
	var map_rid: RID = main.get_world_3d().navigation_map
	var floats: Array[float] = []
	for point: Vector3 in points:
		var closest := NavigationServer3D.map_get_closest_point(map_rid, point)
		if Vector2(closest.x - point.x, closest.z - point.z).length() < 0.1:
			floats.append(closest.y - WorldMap.height(point.x, point.z))
	floats.sort()
	if not floats.is_empty():
		print("AUTOTEST navmesh height above ground: %d samples, min %.2f, 10%% %.2f, median %.2f, 90%% %.2f, max %.2f" % [floats.size(), floats[0], floats[floats.size() / 10], floats[floats.size() / 2], floats[floats.size() * 9 / 10], floats[floats.size() - 1]])
	if OS.get_cmdline_user_args().has("--floats-only"):
		return
	var stuck: Array[String] = []
	var tested := 0
	var batch := 200
	for start in range(0, points.size(), batch):
		var group: Array[Array] = []
		for point: Vector3 in points.slice(start, start + batch):
			var unit: Unit = main.spawn_settler(point, me)
			unit.population = 0
			group.append([unit, point])
		await _wait(0.4)
		for entry: Array in group:
			var unit: Unit = entry[0]
			var target := Vector3.INF
			for attempt in 8:
				var angle := random.randf() * TAU
				var probe: Vector3 = unit.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 18.0
				if absf(probe.x) < half.x - 4.0 and absf(probe.z) < half.y - 4.0 and not WorldMap.is_water(probe.x, probe.z):
					target = probe
					break
			entry.append(target)
			entry.append(unit.global_position)
			if target != Vector3.INF:
				(unit.controller as AIController).command(Command.move_to(target))
		await _wait(5.0)
		for entry: Array in group:
			var unit: Unit = entry[0]
			var target: Vector3 = entry[2]
			var began: Vector3 = entry[3]
			if target == Vector3.INF or not is_instance_valid(unit) or not unit.is_alive() or unit.hp < unit.max_hp:
				continue
			tested += 1
			var moved := Vector2(unit.global_position.x - began.x, unit.global_position.z - began.z).length()
			var left := Vector2(unit.global_position.x - target.x, unit.global_position.z - target.z).length()
			var path := NavigationServer3D.map_get_path(map_rid, unit.global_position, target, true)
			var path_end: Vector3 = path[path.size() - 1] if not path.is_empty() else unit.global_position
			var reachable := Vector2(path_end.x - target.x, path_end.z - target.z).length() < 2.0
			if moved < 1.0 and left > 3.0 and reachable:
				var closest := NavigationServer3D.map_get_closest_point(map_rid, unit.global_position)
				var steer := unit.steer_towards(target)
				var next := unit.agent.get_next_path_position()
				var own_path := unit.agent.get_current_navigation_path()
				var bump := unit.move_and_collide(steer * 0.3, true) if steer != Vector3.ZERO else null
				var bumped := "none"
				if bump:
					var hit := bump.get_collider() as Node
					bumped = "%s (%s, groups %s) normal %s" % [str(hit.name) if hit else "?", hit.get_class() if hit else "?", str(hit.get_groups()) if hit else "", str(bump.get_normal().snapped(Vector3.ONE * 0.01))]
					var other := hit as Unit
					if other:
						bumped += " [unit %s player %d life %d speed %.1f physics %s controller %s avoidance %s dummy %s puppet %s]" % [other.unit_name, other.player, other.life, other.horizontal_speed(), str(other.is_physics_processing()), other.controller.get_class() if other.controller else "none", str(other.agent.avoidance_enabled) if other.agent else "-", str(other.is_dummy), str(other.puppet)]
						var other_ai := other.controller as AIController
						bumped += " [idle %s queue %s working %s perch %s naval %s make-way %.1f]" % [str(other_ai.is_idle()) if other_ai else "-", str(other_ai.queue.map(func(order: Command) -> int: return order.kind)) if other_ai else "-", str(other.visual.is_working()) if other.visual else "-", str(other.perch != null), str(other.naval), float(other.get("_make_way_left"))]
				var east := WorldMap.height(unit.global_position.x + 0.5, unit.global_position.z) - WorldMap.height(unit.global_position.x - 0.5, unit.global_position.z)
				var north := WorldMap.height(unit.global_position.x, unit.global_position.z + 0.5) - WorldMap.height(unit.global_position.x, unit.global_position.z - 0.5)
				stuck.append("    next point offset %s (index %d of %d), terrain slope %.0f deg, ground %.2f vs unit %.2f, blocked by %s" % [str((next - unit.global_position).snapped(Vector3.ONE * 0.01)), unit.agent.get_current_navigation_path_index(), own_path.size(),
					rad_to_deg(atan(Vector2(east, north).length())), WorldMap.height(unit.global_position.x, unit.global_position.z), unit.global_position.y, bumped])
				stuck.append("    started at %s, target %s" % [str(began.snapped(Vector3.ONE * 0.01)), str(target.snapped(Vector3.ONE * 0.01))])
				stuck.append("at (%.0f, %.0f) h %.1f: off mesh %.2f m, path %d points, steer %s, finished %s, on floor %s, intent queue %d" % [unit.global_position.x, unit.global_position.z, unit.global_position.y,
					Vector2(closest.x - unit.global_position.x, closest.z - unit.global_position.z).length(), path.size(), str(steer.snapped(Vector3.ONE * 0.01)), str(unit.agent.is_navigation_finished()), str(unit.is_on_floor()), (unit.controller as AIController).queue.size()])
		for entry: Array in group:
			if is_instance_valid(entry[0]):
				(entry[0] as Unit).queue_free()
		await _wait(0.2)
	print("AUTOTEST stuck hunt: %d units sent, %d stuck" % [tested, stuck.size()])
	for line: String in stuck.slice(0, 40):
		print("AUTOTEST stuck: %s" % line)


func _follow_gait_test() -> void:
	var me := GameConfig.local_player
	var home: Vector3 = main.town_center.global_position + Vector3(25.0, 0.0, 25.0)
	var leader: Unit = main.spawn("Musketeer", home, {"Civ": "british"}, me)
	leader.set_controller(AIController.new())
	var riders: Array[Unit] = []
	var names := ["Hussar", "Dragoon", "Hussar", "Dragoon", "Musketeer", "Pikeman"]
	for index in names.size():
		var rider: Unit = main.spawn(names[index], home + Vector3(-3.0 - index * 2.0, 0.0, 3.0), {"Civ": "british"}, me)
		rider.set_controller(AIController.new())
		riders.append(rider)
	await _wait(0.5)
	for index in riders.size():
		var slot := Vector3((index % 3 - 1) * 2.5, 0.0, 3.0 + floori(index / 3.0) * 2.5)
		(riders[index].controller as AIController).command(Command.follow(leader, slot, true))
	await _wait(2.0)
	for leg in 2:
		(leader.controller as AIController).command(Command.move_to(leader.global_position + Vector3(0.0, 0.0, -30.0 if leg == 0 else -45.0), leg == 1))
		var changes: Array[int] = []
		var speeds: Array[Array] = []
		var last: Array[String] = []
		for rider: Unit in riders:
			changes.append(0)
			speeds.append([])
			last.append(rider.visual.loco_state())
		for tick in 60:
			await get_tree().create_timer(0.1).timeout
			for index in riders.size():
				var state: String = riders[index].visual.loco_state()
				if state != last[index]:
					changes[index] += 1
					last[index] = state
				speeds[index].append(riders[index].horizontal_speed())
		var lines: Array[String] = []
		for index in riders.size():
			var values: Array = speeds[index]
			var mean := 0.0
			for value: float in values:
				mean += value
			mean /= values.size()
			var spread := 0.0
			for value: float in values:
				spread += (value - mean) * (value - mean)
			lines.append("%s (walk %.1f run %.1f): %d gait changes, speed %.1f +- %.1f" % [riders[index].unit_name, riders[index].walk_speed, riders[index].run_speed, changes[index], mean, sqrt(spread / values.size())])
		print("AUTOTEST follow gait %s (leader %.1f m/s): %s" % ["walking" if leg == 0 else "running", leader.horizontal_speed(), ", ".join(lines)])


func _stuck_probe() -> void:
	var me := GameConfig.local_player
	var map_rid: RID = main.get_world_3d().navigation_map
	var spot := Vector3.ZERO
	var only_angle := INF
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--probe="):
			var parts := argument.substr(8).split(",")
			spot = Vector3(float(parts[0]), 0.0, float(parts[1]))
			if parts.size() > 2:
				only_angle = deg_to_rad(float(parts[2]))
	spot.y = WorldMap.height(spot.x, spot.z)
	print("AUTOTEST probe at %s: ground %.2f, water %s, deep %s, closest mesh %s" % [str(spot), spot.y, str(WorldMap.is_water(spot.x, spot.z)), str(WorldMap.is_deep_water(spot.x, spot.z)), str(NavigationServer3D.map_get_closest_point(map_rid, spot).snapped(Vector3.ONE * 0.01))])
	var fixed_target := Vector3.INF
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--probe-target="):
			var parts := argument.substr(15).split(",")
			fixed_target = Vector3(float(parts[0]), 0.0, float(parts[1]))
	for direction in (8 if only_angle == INF and fixed_target == Vector3.INF else 1):
		var angle := direction * TAU / 8.0 if only_angle == INF else only_angle
		var target := spot + Vector3(cos(angle), 0.0, sin(angle)) * 18.0 if fixed_target == Vector3.INF else fixed_target
		var path := NavigationServer3D.map_get_path(map_rid, spot, target, true)
		if direction % 2 == 1 and only_angle == INF and not OS.get_cmdline_user_args().has("--all-directions"):
			continue
		var unit: Unit = main.spawn_settler(spot, me)
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--probe-height="):
				unit.global_position.y = float(argument.substr(15))
		await _wait(0.4)
		var began := unit.global_position
		(unit.controller as AIController).command(Command.move_to(target))
		var notes: Array[String] = []
		for tick in 10:
			await _wait(0.5)
			var steer := unit.steer_towards(target)
			var ahead := unit.global_position + steer * Unit.DEEP_WATER_LOOKAHEAD
			var near := NavigationServer3D.map_get_closest_point(map_rid, unit.global_position)
			var ai_now := unit.controller as AIController
			var own := unit.agent.get_current_navigation_path()
			var fresh := NavigationServer3D.map_get_path(map_rid, unit.global_position, target, true)
			notes.append("order %s finished %s path %d idx %d next %s end %s fresh %d end %s" % [str(ai_now.current().kind) if ai_now and ai_now.current() else "none", str(unit.agent.is_navigation_finished()), own.size(), unit.agent.get_current_navigation_path_index(),
				str((unit.agent.get_next_path_position() - unit.global_position).snapped(Vector3.ONE * 0.1)), str((own[own.size() - 1] - target).snapped(Vector3.ONE * 0.1)) if not own.is_empty() else "-", fresh.size(), str((fresh[fresh.size() - 1] - target).snapped(Vector3.ONE * 0.1)) if not fresh.is_empty() else "-"])
			notes.append("%.1f m y %.2f/%.2f v %.1f floor %s glide %.1f blocked %.1f steer %s mesh %.1f" % [Vector2(unit.global_position.x - began.x, unit.global_position.z - began.z).length(), unit.global_position.y, WorldMap.height(unit.global_position.x, unit.global_position.z),
				unit.horizontal_speed(), str(unit.is_on_floor()), float(unit.get("_glide_left")), float(unit.get("_blocked_time")), str(steer.snapped(Vector3.ONE * 0.1)), Vector2(near.x - unit.global_position.x, near.z - unit.global_position.z).length()])
		var moved := Vector2(unit.global_position.x - began.x, unit.global_position.z - began.z).length()
		print("AUTOTEST probe dir %d: moved %.1f m%s" % [direction, moved, "" if moved > 3.0 and only_angle == INF else " | " + " ; ".join(notes)])
		unit.queue_free()
		await _wait(0.2)


func _climb_key_test() -> void:
	var hero: Unit = main.hero
	var base := hero.global_position + Vector3(0, 0, -8)
	var names := ["WallConnector", "Outpost", "WarHut", "ypCastle", "ypWCPorcelainTower2"]
	var placed: Array[Building] = []
	for index in names.size():
		placed.append(main.place_building(names[index], base + Vector3(-24.0 + index * 12.0, 0, 0), hero.player, true))
	await _wait(1.0)
	var press := func() -> void:
		var event := InputEventAction.new()
		event.action = "climb"
		event.pressed = true
		var ignored := GameConfig.ignore_player_input
		GameConfig.ignore_player_input = false
		main.session._unhandled_input(event)
		GameConfig.ignore_player_input = ignored
	var lines: Array[String] = []
	for index in placed.size():
		var building := placed[index]
		if building == null:
			lines.append("%s: not placed" % names[index])
			continue
		_place(hero, building.global_position + Vector3(0, 0.2, 2.0 + building.radius))
		await _wait(0.6)
		var hint_near := str(main.hud.get("_torch_hint").text) if main.hud.get("_torch_hint") else ""
		press.call()
		await _wait(0.5)
		var up := hero.perch == building
		var manning := hero.manning
		var hint_on := str(main.hud.get("_torch_hint").text) if main.hud.get("_torch_hint") else ""
		if index == 1:
			await _shot("climb_key_outpost")
		press.call()
		await _wait(0.5)
		lines.append("%s (%s): hint '%s', climbed %s, manning %s, hint up '%s', down again %s" % [names[index], building.perch_kind(), hint_near, str(up), str(manning), hint_on, str(hero.perch == null)])
	for line in lines:
		print("AUTOTEST climb key %s" % line)


func _batch_spawn_test() -> void:
	var me := GameConfig.local_player
	var home: Vector3 = main.town_center.global_position
	var spot: Variant = Placement.find_spot(main, "Blockhouse", home, 0.0, me, 16.0, 50.0, RandomNumberGenerator.new())
	var house: Building = main.place_building("Blockhouse", spot, me, true, 0.0)
	await _wait(0.5)
	print("AUTOTEST batch spawn: civ %s, Blockhouse trains %s, Musketeer batch %d" % [str(Techs.civ_rules(me).get("name", "?")), str(house.trains), house.batch("Musketeer")])
	for kind: String in ["Food", "Wood", "Gold"]:
		Economy.add(me, kind, 4000.0)
	Economy.ages[me] = 1
	Economy.age_reached.emit(me, 1)
	var born: Array[Unit] = []
	var record := func(node: Node) -> void:
		if node is Unit and str(node.name).begins_with("Musketeer"):
			born.append(node)
	get_tree().node_added.connect(record)
	Economy.cheat_speed[me] = 20.0
	var trained_name := "Musketeer" if house.trains.has("Musketeer") else (house.trains[0] if not house.trains.is_empty() else "")
	var orders := 3 if OS.get_cmdline_user_args().has("--three") else 1
	for order in orders:
		print("AUTOTEST batch spawn: train %s -> '%s'" % [trained_name, house.train(trained_name)])
	var waited := 0.0
	while born.size() < house.batch(trained_name) * orders and waited < 30.0:
		await _wait(0.1)
		waited += 0.1
	Economy.cheat_speed[me] = 1.0
	await get_tree().physics_frame
	var at_birth: Array[String] = []
	for unit: Unit in born:
		at_birth.append(str((unit.global_position - house.global_position).snapped(Vector3.ONE * 0.1)))
	await _wait(3.0)
	var later: Array[String] = []
	for unit: Unit in born:
		later.append(str((unit.global_position - house.global_position).snapped(Vector3.ONE * 0.1)))
	var closest := INF
	for a_index in born.size():
		for b_index in range(a_index + 1, born.size()):
			closest = minf(closest, born[a_index].global_position.distance_to(born[b_index].global_position))
	get_tree().node_added.disconnect(record)
	print("AUTOTEST batch spawn: %d units, at birth %s, 3 s later %s, closest pair %.2f m" % [born.size(), str(at_birth), str(later), closest])
	main.session.toggle_rts()
	main.rig.focus_on(house.global_position)
	await _wait(0.5)
	await _shot("batch_spawn")


func _leader_slide_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var squad: Array[Unit] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit != hero and unit.player == me and unit.controller is AIController and not unit.can_gather() and unit.global_position.distance_to(hero.global_position) < 40.0:
			squad.append(unit)
	for index in squad.size():
		var slot := Vector3((index % 5 - 2) * 1.5, 0.0, 2.0 + floori(index / 5.0) * 1.5)
		(squad[index].controller as AIController).command(Command.follow(hero, slot, true))
	await _wait(4.0)
	var start := hero.global_position
	await _wait(5.0)
	var hero_drift := Vector2(hero.global_position.x - start.x, hero.global_position.z - start.z).length()
	var direct: DirectController = main.session.direct
	for phase: Array in [["forward", Vector2(0, -1), 4.0], ["stopped", Vector2.ZERO, 3.0], ["back into the party", Vector2(0, 1), 3.0], ["stopped again", Vector2.ZERO, 3.0], ["forward again", Vector2(0, -1), 3.0], ["stopped at last", Vector2.ZERO, 3.0]]:
		direct.scripted_move = phase[1]
		var against := 0.0
		var pushed := 0.0
		var ticks := int(float(phase[2]) / 0.05)
		var last := hero.global_position
		var idle_moving := 0
		var backwards := 0
		var crawling := 0
		for tick in ticks:
			await get_tree().create_timer(0.05).timeout
			for follower: Unit in squad:
				if not is_instance_valid(follower):
					continue
				var speed := follower.horizontal_speed()
				if speed < 0.15:
					continue
				var forward := -follower.global_basis.z
				if Vector2(follower.velocity.x, follower.velocity.z).normalized().dot(Vector2(forward.x, forward.z).normalized()) < -0.2:
					backwards += 1
				if follower.visual.loco_state() == "idle":
					idle_moving += 1
				if speed < follower.walk_speed * 0.5:
					crawling += 1
			var step := hero.global_position - last
			step.y = 0.0
			last = hero.global_position
			var wish := Basis(Vector3.UP, direct.aim_yaw) * Vector3(phase[1].x, 0.0, phase[1].y)
			wish.y = 0.0
			if wish.length() > 0.01:
				against += maxf(0.0, -step.dot(wish.normalized()))
			else:
				pushed += step.length()
		print("AUTOTEST leader slide hero %s: moved against the input %.2f m, moved while standing %.2f m; followers (samples of %d) backwards %d, idle pose while moving %d, slower than half a walk %d" % [phase[0], against, pushed, ticks * squad.size(), backwards, idle_moving, crawling])
	direct.scripted_move = Vector2.ZERO
	var leader: Unit = main.spawn("Musketeer", hero.global_position + Vector3(20, 0, 0), {"Civ": "british"}, me)
	leader.set_controller(AIController.new())
	var party: Array[Unit] = []
	for index in 8:
		var follower: Unit = main.spawn("Musketeer", leader.global_position + Vector3((index % 4 - 1.5) * 1.5, 0.0, 3.0 + floori(index / 4.0) * 1.5), {"Civ": "british"}, me)
		follower.set_controller(AIController.new())
		party.append(follower)
	await _wait(0.5)
	for index in party.size():
		var slot := Vector3((index % 4 - 1.5) * 1.5, 0.0, 2.0 + floori(index / 4.0) * 1.5)
		(party[index].controller as AIController).command(Command.follow(leader, slot, true))
	await _wait(4.0)
	var leader_start := leader.global_position
	var samples: Array[String] = []
	for tick in 5:
		await _wait(1.0)
		samples.append("%.2f" % Vector2(leader.global_position.x - leader_start.x, leader.global_position.z - leader_start.z).length())
	(leader.controller as AIController).command(Command.move_to(leader.global_position + Vector3(0, 0, -15)))
	var slides := {"idle": 0, "backward": 0, "samples": 0}
	var watch := func(seconds: float) -> void:
		var ticks := int(seconds / 0.1)
		for tick in ticks:
			await get_tree().create_timer(0.1).timeout
			for follower: Unit in party:
				if not is_instance_valid(follower):
					continue
				slides["samples"] += 1
				var speed := follower.horizontal_speed()
				if speed < 0.3:
					continue
				if follower.visual.loco_state() == "idle":
					slides["idle"] += 1
				var forward := -follower.global_basis.z
				if Vector2(follower.velocity.x, follower.velocity.z).normalized().dot(Vector2(forward.x, forward.z).normalized()) < -0.2:
					slides["backward"] += 1
	await watch.call(6.0)
	var stop_at := leader.global_position
	await watch.call(4.0)
	var after_stop := Vector2(leader.global_position.x - stop_at.x, leader.global_position.z - stop_at.z).length()
	print("AUTOTEST leader slide followers: %d samples, moving with the idle pose %d, moving backwards %d" % [slides["samples"], slides["idle"], slides["backward"]])
	print("AUTOTEST leader slide: hero with %d followers drifted %.2f m in 5 s; AI leader with %d followers drifted %s m (per second), %.2f m in 4 s after a walk" % [squad.size(), hero_drift, party.size(), str(samples), after_stop])


func _head_visuals(unit: Unit) -> Array:
	var visual: UnitVisual = unit.visual
	var found: Array = []
	for holder: Node in visual.skeleton.get_children():
		if holder is BoneAttachment3D and holder.visible and visual.call("_is_under", (holder as BoneAttachment3D).bone_idx, visual.head_bone):
			found.append_array(holder.find_children("*", "VisualInstance3D", true, false))
	return found


func _german_hats_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var forward := -hero.global_basis.z.normalized()
	var side := hero.global_basis.x.normalized()
	var names := ["Skirmisher", "Uhlan", "Dopplesoldner", "Crossbowman", "Pikeman", "WarWagon", "Musketeer", "Hussar"]
	var squad: Array[Unit] = []
	for index in names.size():
		if AssetCache.unit(names[index]).is_empty():
			print("AUTOTEST german hats: no unit %s" % names[index])
			continue
		for copy in 2:
			var unit: Unit = main.spawn(names[index], hero.global_position + forward * (3.0 + copy * 1.8) + side * (index - 3.5) * 1.5, {"Civ": "germans"}, me)
			unit.set_controller(AIController.new())
			squad.append(unit)
	await _wait(1.0)
	var stages := ["", "Veteran", "Guard", "Imperial"]
	var groups := ["Skirmishers", "Uhlans", "Dopplesoldners", "Crossbowmen", "Pikemen", "WarWagons", "Musketeers", "Hussars"]
	for stage: String in stages:
		var applied: Array[String] = []
		if stage != "":
			for group: String in groups:
				if not Techs.entry(stage + group).is_empty():
					Techs.activate(me, stage + group, false)
					applied.append(stage + group)
			await _wait(1.5)
		for mode: int in [CameraRig.Mode.THIRD_PERSON, CameraRig.Mode.FIRST_PERSON]:
			main.rig.set_mode(mode)
			await _wait(1.2)
			var mask: int = main.rig.camera.cull_mask
			var census := {}
			for unit: Unit in squad:
				var counts: Array = census.get(unit.unit_name, [0, 0])
				for visual: VisualInstance3D in _head_visuals(unit):
					counts[1] += 1
					counts[0] += 1 if visual.layers & mask else 0
				census[unit.unit_name] = counts
			print("AUTOTEST german hats: stage '%s' (%s) mode %d: head models [drawn, total] %s" % [stage, ", ".join(applied), mode, str(census)])
			await _shot("german_hats_%s_mode_%d" % [stage.to_lower(), mode])
	main.rig.set_mode(CameraRig.Mode.THIRD_PERSON)


func _strelet_hats_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var forward := -hero.global_basis.z.normalized()
	var side := hero.global_basis.x.normalized()
	var squad: Array[Unit] = []
	for index in 12:
		var unit: Unit = main.spawn("Strelet", hero.global_position + forward * (2.5 + (index / 6) * 1.5) + side * ((index % 6) - 2.5) * 1.1, {"Civ": "russians"}, me)
		unit.set_controller(AIController.new())
		squad.append(unit)
	await _wait(1.0)
	for tech: String in ["", "VeteranStrelets", "GuardStrelets"]:
		if tech != "":
			Techs.activate(me, tech)
			await _wait(1.5)
		for mode: int in [CameraRig.Mode.THIRD_PERSON, CameraRig.Mode.FIRST_PERSON]:
			main.rig.set_mode(mode)
			await _wait(1.2)
			var mask: int = main.rig.camera.cull_mask
			var drawn := 0
			var total := 0
			for unit: Unit in squad:
				for visual: VisualInstance3D in _head_visuals(unit):
					total += 1
					drawn += 1 if visual.layers & mask else 0
			var own := _head_visuals(hero)
			var own_drawn := own.filter(func(visual: VisualInstance3D) -> bool: return visual.layers & mask != 0).size()
			print("AUTOTEST strelet hats: tech '%s' mode %d: strelet head models drawn %d of %d; hero's own drawn %d of %d" % [tech, mode, drawn, total, own_drawn, own.size()])
			await _shot("strelet_hats_%s_mode_%d" % [tech.to_lower(), mode])
	main.rig.set_mode(CameraRig.Mode.FIRST_PERSON)
	await _wait(1.2)
	var census := {}
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == hero or unit.visual == null or unit.visual.skeleton == null:
			continue
		var counts: Array = census.get(unit.unit_name, [0, 0])
		for visual: VisualInstance3D in _head_visuals(unit):
			counts[1] += 1
			counts[0] += 1 if visual.layers & main.rig.camera.cull_mask else 0
		census[unit.unit_name] = counts
	print("AUTOTEST strelet hats: other units' head models drawn in first person [drawn, total]: %s" % str(census))
	main.rig.set_mode(CameraRig.Mode.THIRD_PERSON)


func _strelet_sounds_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var squad: Array[Unit] = []
	for index in 4:
		var unit: Unit = main.spawn("Strelet", hero.global_position + Vector3(-3.0 + index * 1.5, 0.0, -6.0), {"Civ": "russians"}, me)
		unit.set_controller(AIController.new())
		squad.append(unit)
	var foe: Unit = main.spawn("Musketeer", hero.global_position + Vector3(0.0, 0.0, -22.0), {"Civ": "british"}, GameConfig.ENEMY_PLAYER)
	foe.set_controller(AIController.new())
	await _wait(0.8)
	Sfx.played.clear()
	var voice_set := squad[0].visual.sounds.set_for(squad[0].visual.sounds.voice_for_order(Command.attack(foe)))
	var spoke := RtsControls.speak(squad, "Attack")
	for unit in squad:
		(unit.controller as AIController).command(Command.attack(foe))
	await _wait(8.0)
	var names := Sfx.played.keys()
	names.sort()
	print("AUTOTEST strelet sounds: attack voice set '%s', spoke %s; played %s" % [voice_set, spoke, ", ".join(names.map(func(key: String) -> String: return "%s x%d" % [key, Sfx.played[key]]))])


func _socket_water_test() -> void:
	var routes: TradeRoutes = main.trade_routes
	var clearance := TradeRoutes.socket_clearance()
	var reach := Placement.footprint(TradeRoutes.POST)
	var wet: Array[String] = []
	var close := 0
	var moved := 0
	var total := 0
	var worst := Vector3.INF
	for obj: Dictionary in WorldMap.data.objects:
		if int(obj.get("player", 0)) != 0 or not Techs.types_of(str(obj.get("proto", ""))).has("tradepostsocket"):
			continue
		var original: Vector3 = WorldMap.data.to_world(obj["at"])
		var at: Vector3 = TradeRoutes.socket_spot(original)
		var gap := INF
		for route: Dictionary in routes.routes:
			gap = minf(gap, routes._project(route, at).y)
		if gap > TradeRoutes.SOCKET_ALIGN_REACH:
			continue
		total += 1
		moved += 1 if at.distance_to(original) > 0.1 else 0
		close += 1 if gap < clearance - 0.05 else 0
		var soaked := 1 if WorldMap.is_water(at.x, at.z) else 0
		for k in 16:
			var probe := Vector2(at.x, at.z) + Vector2.from_angle(TAU * k / 16.0) * reach
			soaked += 1 if WorldMap.is_water(probe.x, probe.y) else 0
		if soaked > 0:
			wet.append("(%.0f, %.0f) %d/17 wet, moved %.1f m" % [at.x, at.z, soaked, at.distance_to(original)])
			worst = at
		elif at.distance_to(original) > clearance and worst == Vector3.INF:
			worst = at
	print("AUTOTEST socket water %s: %d route sockets, %d moved, %d closer than the clearance, %d touching water %s" % [MatchSetup.map_id, total, moved, close, wet.size(), str(wet)])
	if worst != Vector3.INF:
		main.place_building(TradeRoutes.POST, worst, GameConfig.local_player, true, float(TradeRoutes.socket_place(worst, 0.0)[1]))
		await _wait(0.5)
		await _camera_shot("socket_water_%s" % MatchSetup.map_id, worst + Vector3(0.0, 45.0, 0.5), worst, 55.0)


func _socket_clearance_test() -> void:
	var me := GameConfig.local_player
	var routes: TradeRoutes = main.trade_routes
	var clearance := TradeRoutes.socket_clearance()
	var route_gaps: Array[float] = []
	var shot_post: Building = null
	for socket: Dictionary in routes.sockets:
		if int(socket["route"]) >= 0:
			var bare: Vector3 = socket["at"]
			await _camera_shot("socket_bare", bare + Vector3(0.0, 30.0, 0.5), bare, 55.0)
			break
	for socket: Dictionary in routes.sockets:
		if int(socket["route"]) < 0:
			continue
		var gap := INF
		for route: Dictionary in routes.routes:
			gap = minf(gap, routes._project(route, socket["at"]).y)
		route_gaps.append(gap)
		var post: Building = main.place_building(TradeRoutes.POST, socket["at"], me, true, float(socket["yaw"]))
		if post and shot_post == null:
			shot_post = post
	route_gaps.sort()
	var too_close := route_gaps.filter(func(gap: float) -> bool: return gap < clearance - 0.05).size()
	print("AUTOTEST socket clearance: %d route sockets, clearance %.2f m, closest %s, %d closer than the clearance" % [route_gaps.size(), clearance, str(route_gaps.slice(0, 4).map(func(gap: float) -> String: return "%.2f" % gap)), too_close])
	var on_track: Vector3 = routes.routes[0]["points"][int((routes.routes[0]["points"] as PackedVector3Array).size() / 3)] if not routes.routes.is_empty() else Vector3.ZERO
	print("AUTOTEST building on the rails: Manor '%s', House '%s'" % [Placement.problem(main, "Manor", on_track, 0.0, me, false), Placement.problem(main, "House", on_track + Vector3(2.0, 0.0, 0.0), 0.0, me, false)])
	await _wait(1.0)
	if shot_post:
		var at := shot_post.global_position
		await _camera_shot("socket_post", at + Vector3(0.0, 30.0, 0.5), at, 55.0)
	var shore := Vector3.INF
	var half := WorldMap.half_extents()
	for ring in range(4, 60):
		for k in 24:
			var probe := Vector2.from_angle(TAU * k / 24.0) * ring * 4.0
			if absf(probe.x) < half.x - 20.0 and absf(probe.y) < half.y - 20.0 and not WorldMap.is_water(probe.x, probe.y) and WorldMap.near_water(probe.x, probe.y, 6.0):
				shore = Vector3(probe.x, WorldMap.height(probe.x, probe.y), probe.y)
				break
		if shore != Vector3.INF:
			break
	if shore != Vector3.INF:
		await _camera_shot("socket_shore", shore + Vector3(0.0, 18.0, 16.0), shore, 60.0)


func _camp_lights_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var placer: BuildPlacer = main.session.placer
	Economy.add(me, "Wood", 500.0)
	var wood := Economy.amount(me, "Wood")
	var far: String = main.camp_lights.request("CampTorch", hero.global_position + Vector3(40, 0, 0), 0.0, me)
	placer.begin("CampTorch")
	placer.update(hero.global_position + Vector3(-2.5, 0, -5), 0.0)
	var torch_ok := placer.valid
	placer.confirm([])
	placer.begin("CampFire")
	placer.update(hero.global_position + Vector3(2.5, 0, -5), 0.0)
	var fire_ok := placer.valid
	placer.confirm([])
	print("AUTOTEST camp lights: far torch refused '%s'; torch valid %s, campfire valid %s; placed %d torch, %d campfire; wood %d -> %d; placer active %s" % [far, torch_ok, fire_ok,
		main.camp_lights.count("CampTorch", me), main.camp_lights.count("CampFire", me), roundi(wood), roundi(Economy.amount(me, "Wood")), placer.active()])
	var focus := hero.global_position + Vector3(0.0, 1.0, -5.0)
	main.sky.set_hour(13.0)
	await _wait(1.0)
	print("AUTOTEST camp lights day: darkness %.2f, light energy %.2f" % [main.camp_lights.darkness(), (main.camp_lights.get_child(0).get_node("Light") as OmniLight3D).light_energy])
	await _camera_shot("camp_lights_day", focus + Vector3(0.0, 2.0, 8.0), focus, 55.0)
	main.sky.set_hour(23.5)
	await _wait(1.5)
	print("AUTOTEST camp lights night: darkness %.2f, light energy %.2f" % [main.camp_lights.darkness(), (main.camp_lights.get_child(0).get_node("Light") as OmniLight3D).light_energy])
	await _camera_shot("camp_lights_night", focus + Vector3(0.0, 2.0, 8.0), focus, 55.0)
	for placed: Node in main.camp_lights.get_children():
		if placed is Node3D and str(placed.get_meta("kind", "")) == "CampFire":
			var lines: Array[String] = []
			for node in placed.find_children("*", "GPUParticles3D", true, false):
				var emitter := node as GPUParticles3D
				lines.append("%d x %.1f s at height %.2f" % [emitter.amount, emitter.lifetime, emitter.global_position.y - (placed as Node3D).global_position.y])
			print("AUTOTEST camp lights campfire effects: %d emitters (%s)" % [lines.size(), ", ".join(lines)])
			var spot := (placed as Node3D).global_position
			await _camera_shot("camp_lights_fire_close", spot + Vector3(0.0, 1.4, 3.0), spot + Vector3(0.0, 0.5, 0.0), 50.0)
			main.sky.set_hour(13.0)
			await _wait(1.5)
			await _camera_shot("camp_lights_fire_close_day", spot + Vector3(0.0, 1.4, 3.0), spot + Vector3(0.0, 0.5, 0.0), 50.0)


func _strelet_report(unit: Unit) -> String:
	var report: Array[String] = []
	for mesh: MeshInstance3D in unit.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(surface)
			var extras: Variant = material.get_meta("extras", {}) if material else {}
			if extras is Dictionary and extras.has("aoe3_material"):
				report.append("%s team=%s tinted=%s" % [extras["aoe3_material"], extras.get("aoe3_team"), mesh.get_surface_override_material(surface) is ShaderMaterial])
	return "; ".join(report)


func _lighting_shots_test() -> void:
	var sky: SkyCycle = main.sky
	sky.set_weather(SkyCycle.Weather.CLEAR)
	var hero: Unit = main.hero
	var focus := hero.global_position + Vector3(0.0, 1.5, 0.0)
	var from := focus + Vector3(9.0, 5.0, 12.0)
	var current: Dictionary = sky.active_look()
	print("AUTOTEST lighting %s: set '%s', look %s" % [MatchSetup.map_id, WorldMap.data.lighting if WorldMap.data else "", str(current).substr(0, 400)])
	for pass_info: Array in [[12.0, true, "noon_original"], [12.0, false, "noon_plain"], [17.5, true, "evening_original"]]:
		Settings.values["map_lighting"] = pass_info[1]
		sky.set_hour(pass_info[0])
		await _wait(0.6)
		await _camera_shot("light_%s" % pass_info[2], from, focus, 60.0)
	Settings.values["map_lighting"] = true


func _field_block_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var spot := hero.global_position + Vector3(0.0, 0.0, 30.0)
	spot.y = WorldMap.height(spot.x, spot.z)
	var mill: Building = main.place_building("Mill", spot, me, true, 0.0)
	await _wait(0.5)
	var half := Placement.field_half("Mill")
	var on_field := spot + Vector3(half.x * 0.7, 0.0, 0.0)
	var beside := spot + Vector3(half.x + 8.0, 0.0, 0.0)
	print("AUTOTEST field block: mill %s, field half %s; House on the field '%s'; House beside '%s'" % [mill != null, str(half), Placement.problem(main, "House", on_field, 0.0, me, false), Placement.problem(main, "House", beside, 0.0, me, false)])
	var house: Building = main.place_building("House", spot + Vector3(-40.0, 0.0, 0.0), me, true, 0.0)
	await _wait(0.3)
	var covering := house.global_position + Vector3(half.x * 0.6, 0.0, 0.0)
	print("AUTOTEST field block: Mill whose field covers a House '%s'" % Placement.problem(main, "Mill", covering, 0.0, me, false))


func _native_post_test() -> void:
	var me := GameConfig.local_player
	var routes: TradeRoutes = main.trade_routes
	var native: Array[Dictionary] = []
	for socket: Dictionary in routes.sockets:
		if str(socket["subciv"]) != "":
			native.append(socket)
	var settlers := 0
	for node in get_tree().get_nodes_in_group("props"):
		if str(node.name).begins_with("SM"):
			settlers += 1
	print("AUTOTEST native post: %d native sockets %s, %d settlement members on the map" % [native.size(), str(native.map(func(socket: Dictionary) -> String: return str(socket["subciv"]))), settlers])
	if native.is_empty():
		return
	var socket: Dictionary = native[0]
	var at: Vector3 = socket["at"]
	var near := 0
	for node in get_tree().get_nodes_in_group("props"):
		if str(node.name).begins_with("SM") and (node as Node3D).global_position.distance_to(at) < 45.0:
			near += 1
	main.hero.global_position = at + Vector3(6.0, 0.0, 6.0)
	Economy.add(me, "Wood", 500.0)
	Economy.add(me, "Gold", 500.0)
	var placer: BuildPlacer = main.session.placer
	placer.begin(TradeRoutes.POST)
	placer.update(at + Vector3(2.0, 0.0, 1.0), 0.0)
	var valid := placer.valid
	var reason := placer.reason
	var post: Building = placer.confirm([])
	await _wait(0.5)
	var claimed: Variant = socket.get("post")
	print("AUTOTEST native post %s: %d settlers within 45 m; placer snapped %s, valid %s '%s'; post %s, claims the socket %s, tribe '%s'" % [socket["subciv"], near, str(placer.point.distance_to(at) < 0.5 if post == null else post.global_position.distance_to(at) < 0.5), valid, reason,
		post.unit_name if post else "none", is_instance_valid(claimed) and claimed == post, str(post.get_meta("socket_subciv", "")) if post else ""])
	if post:
		post.progress = post.build_points
		post.hp = post.max_hp
	await _wait(1.0)
	await _camera_shot("native_post", at + Vector3(0.0, 28.0, 18.0), at, 60.0)


func _bone_at(bones: Skeleton3D, words: Array) -> Variant:
	for index in bones.get_bone_count():
		var lowered := bones.get_bone_name(index).to_lower()
		if words.all(func(word: String) -> bool: return lowered.contains(word)):
			return (bones.global_transform * bones.get_bone_global_pose(index)).origin
	return null


func _rider_axes_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var names: Array = []
	for proto: String in AssetCache.manifest.get("units", {}):
		var manifest := AssetCache.unit(proto)
		var listed: Variant = manifest.get("attachments", {})
		if listed is Dictionary and (listed as Dictionary).keys().any(func(key: String) -> bool: return key.to_lower().contains("rider")):
			names.append(proto)
	names.sort()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--units="):
			names = Array(arg.trim_prefix("--units=").split(","))
	var off := 0
	for index in names.size():
		var at := hero.global_position + Vector3((index % 10) * 6.0 - 27.0, 0.0, 16.0 + floori(index / 10.0) * 6.0)
		var unit: Unit = main.spawn(str(names[index]), at, {}, me)
		if unit == null or unit.visual == null or unit.visual._synced.is_empty():
			continue
		await _wait(0.05)
		var horse: Skeleton3D = unit.visual.skeleton
		var rider: Skeleton3D = unit.visual._synced[0]["skeleton"]
		var hl: Variant = _bone_at(horse, ["hip", "lt"])
		var hr: Variant = _bone_at(horse, ["hip", "rt"])
		var rl: Variant = _bone_at(rider, ["l thigh"])
		var rr: Variant = _bone_at(rider, ["r thigh"])
		if hl == null or hr == null or rl == null or rr == null:
			print("AUTOTEST rider axes %s: bones missing (horse %s %s, rider %s %s)" % [names[index], hl != null, hr != null, rl != null, rr != null])
			continue
		var horse_side := Vector2((hr as Vector3).x - (hl as Vector3).x, (hr as Vector3).z - (hl as Vector3).z)
		var rider_side := Vector2((rr as Vector3).x - (rl as Vector3).x, (rr as Vector3).z - (rl as Vector3).z)
		var angle := rad_to_deg(absf(angle_difference(horse_side.angle(), rider_side.angle())))
		if OS.get_cmdline_user_args().has("--detail"):
			var roots: Array = Array(rider.get_parentless_bones()).map(func(bone: int) -> String: return "%s %s %s" % [rider.get_bone_name(bone), str(rider.get_bone_global_rest(bone).origin.snapped(Vector3.ONE * 0.01)), str((rider.get_bone_global_rest(bone).basis.get_euler() * 57.3).snapped(Vector3.ONE))])
			var model_node := rider.get_parent() as Node3D
			print("AUTOTEST rider detail %s: roots %s; rider model transform euler %s origin %s; holder bone %s; pose root euler %s" % [names[index], str(roots), str((model_node.transform.basis.get_euler() * 57.3).snapped(Vector3.ONE)), str(model_node.transform.origin.snapped(Vector3.ONE * 0.01)), (model_node.get_parent() as BoneAttachment3D).bone_name if model_node.get_parent() is BoneAttachment3D else "-", str((rider.get_bone_global_pose(rider.get_parentless_bones()[0]).basis.get_euler() * 57.3).snapped(Vector3.ONE))])
		if angle > 30.0:
			off += 1
		print("AUTOTEST rider axes %s: rider turned %.0f deg from the horse" % [names[index], angle])
		unit.queue_free()
	print("AUTOTEST rider axes: %d of %d riders turned more than 30 deg" % [off, names.size()])


func _rider_shots_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var names: Array = ["Cossack:russians", "Hussar:british", "Dragoon:british", "Spahi:ottomans"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--units="):
			names = Array(arg.trim_prefix("--units=").split(","))
	var walk := OS.get_cmdline_user_args().has("--walk")
	for index in names.size():
		var parts := str(names[index]).split(":")
		var at := hero.global_position + Vector3(index * 8.0 - names.size() * 4.0, 0.0, 14.0)
		var unit: Unit = main.spawn(parts[0], at, {"Civ": parts[1] if parts.size() > 1 else "british"}, me)
		if unit == null:
			print("AUTOTEST rider %s: not spawned" % parts[0])
			continue
		unit.set_controller(AIController.new())
		unit.rotation.y = PI * 0.5
		if walk:
			(unit.controller as AIController).command(Command.move_to(at + Vector3(-40.0, 0.0, 0.0)))
		await _wait(1.2)
		var center := unit.global_position + Vector3.UP * 1.3
		var side := unit.global_basis.x.normalized()
		var pelvis: Variant = _bone_at(unit.visual.skeleton, ["pelvis"])
		var head: Variant = _bone_at(unit.visual.skeleton, ["head"])
		if pelvis != null and head != null:
			var ahead := Vector3((head as Vector3).x - (pelvis as Vector3).x, 0.0, (head as Vector3).z - (pelvis as Vector3).z).normalized()
			side = ahead.cross(Vector3.UP).normalized()
		await _camera_shot("rider_%s" % parts[0].to_lower(), center + side * 5.0 + Vector3.UP * 0.4, center, 50.0)
		unit.queue_free()


func _team_lineup_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var picks: Array = [["Pikeman", "none", "spanish"], ["Pikeman", "veteranpikemen", "spanish"], ["ypFlameThrower", "none", "chinese"], ["ypFlameThrower", "ypdisciplinedflamethrower", "chinese"],
		["ypFlyingCrow", "none", "chinese"], ["ypSiegeElephantMansabdar", "none", "indians"], ["TrainCarFood", "none", "british"], ["TrainCaboose", "none", "british"]]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--units="):
			picks = []
			for item: String in arg.trim_prefix("--units=").split(","):
				var parts := item.split(":")
				picks.append([parts[0], parts[1] if parts.size() > 1 else "none", parts[2] if parts.size() > 2 else "british"])
	var spacing := 3.2
	for index in picks.size():
		var pick: Array = picks[index]
		var at := hero.global_position + Vector3((index - picks.size() * 0.5) * spacing, 0.0, -8.0)
		var unit: Unit = main.spawn(str(pick[0]), at, {"Civ": pick[2], "Tech": pick[1]}, me)
		if unit == null:
			print("AUTOTEST team lineup %s: not spawned" % pick[0])
			continue
		unit.set_controller(AIController.new())
		unit.rotation.y = 0.0
		print("AUTOTEST team lineup %s (%s): %s" % [pick[0], pick[1], _strelet_report(unit)])
	await _wait(1.5)
	var focus := hero.global_position + Vector3(0.0, 1.0, -8.0)
	await _camera_shot("team_lineup", focus + Vector3(0.0, 4.0, 15.0), focus, 60.0)


func _strelet_upgrade_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var squad: Array[Unit] = []
	for index in 3:
		var unit: Unit = main.spawn("Strelet", hero.global_position + Vector3(4.0 + index * 1.6, 0.0, -4.0), {"Civ": "russians"}, me)
		unit.set_controller(AIController.new())
		squad.append(unit)
	await _wait(1.0)
	print("AUTOTEST strelet upgrade base: tech '%s': %s" % [squad[0].selectors.get("Tech", "none"), _strelet_report(squad[0])])
	var focus := hero.global_position + Vector3(5.6, 1.0, -4.0)
	await _camera_shot("strelet_upgrade_0_base", focus + Vector3(0.0, 0.8, 4.5), focus, 50.0)
	for tech: String in ["VeteranStrelets", "GuardStrelets"]:
		Techs.activate(me, tech)
		await _wait(1.5)
		var unit: Unit = squad[0]
		print("AUTOTEST strelet upgrade %s: status '%s', unit tech '%s': %s" % [tech, Techs.status(me, tech), unit.selectors.get("Tech", "none"), _strelet_report(unit)])
		await _camera_shot("strelet_upgrade_%s" % tech.to_lower(), focus + Vector3(0.0, 0.8, 4.5), focus, 50.0)
	main.sky.set_hour(23.5)
	await _wait(1.5)
	await _camera_shot("strelet_upgrade_night", focus + Vector3(0.0, 0.8, 4.5), focus, 50.0)


func _strelet_colors_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var techs := ["none", "veteranstrelets", "guardstrelets"]
	for index in techs.size():
		var at := hero.global_position + Vector3(4.0 + index * 1.6, 0.0, -4.0)
		var unit: Unit = main.spawn("Strelet", at, {"Civ": "russians", "Tech": techs[index]}, me)
		unit.set_controller(AIController.new())
		var report: Array[String] = []
		for mesh: MeshInstance3D in unit.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(surface)
				var extras: Variant = material.get_meta("extras", {}) if material else {}
				if extras is Dictionary and extras.has("aoe3_material"):
					report.append("%s team=%s tinted=%s" % [extras["aoe3_material"], extras.get("aoe3_team"), mesh.get_surface_override_material(surface) is ShaderMaterial])
		print("AUTOTEST strelet %s: %s" % [techs[index], "; ".join(report)])
	await _wait(1.5)
	var focus := hero.global_position + Vector3(5.6, 1.0, -4.0)
	await _camera_shot("strelet_colors", focus + Vector3(0.0, 0.8, 4.5), focus, 50.0)


func _foot_slip_test() -> void:
	var me := GameConfig.local_player
	var hero: Unit = main.hero
	var direct: DirectController = main.session.direct
	var names: Array = ["Musketeer", "Pikeman", "Settler", "Hussar"]
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--units="):
			names = argument.trim_prefix("--units=").split(",")
	for gait: String in ["walk", "run"]:
		direct.scripted_run = gait == "run"
		direct.scripted_move = Vector2(0, -1)
		await _wait(1.5)
		print("AUTOTEST foot slip hero %s: %s" % [gait, await _measure_feet(hero, 3.0)])
		direct.scripted_move = Vector2.ZERO
		await _wait(1.0)
	direct.scripted_run = false
	for unit_name: String in names:
		var unit: Unit = main.spawn(unit_name, hero.global_position + Vector3(6, 0, 0), {"Civ": "british"}, me)
		unit.set_controller(AIController.new())
		await _wait(0.6)
		for gait: String in ["walk", "run"]:
			if gait == "run" and unit.run_speed <= unit.walk_speed + 0.01:
				print("AUTOTEST foot slip %s run: no run speed (walk %.2f)" % [unit_name, unit.walk_speed])
				continue
			(unit.controller as AIController).command(Command.move_to(unit.global_position + Vector3(0, 0, -60), gait == "run"))
			await _wait(1.5)
			print("AUTOTEST foot slip %s %s: %s" % [unit_name, gait, await _measure_feet(unit, 3.0)])
			(unit.controller as AIController).command(Command.hold())
			await _wait(1.0)
		unit.queue_free()


func _hero_glide_test() -> void:
	var hero: Unit = main.hero
	var direct: DirectController = main.session.direct
	var me := GameConfig.local_player
	var party: Array[Unit] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit != hero and unit.player == me and unit.controller is AIController and not unit.naval and party.size() < 10 and unit.global_position.distance_to(hero.global_position) < 60.0:
			party.append(unit)
	for index in party.size():
		var slot := Vector3((index % 5 - 2) * 1.5, 0.0, 2.0 + floori(index / 5.0) * 1.5)
		(party[index].controller as AIController).command(Command.follow(hero, slot, true))
	print("AUTOTEST hero glide: map %s, %d followers %s" % [str(MatchSetup.map_id), party.size(), str(party.map(func(u: Unit) -> String: return str(u.name)))])
	await _wait(4.0)
	var frames := int(OS.get_cmdline_user_args().has("--long")) * 180 + 180
	var directions := 8
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--frames="):
			frames = int(argument.trim_prefix("--frames="))
		if argument.begins_with("--dirs="):
			directions = int(argument.trim_prefix("--dirs="))
	var totals := {"glide": 0, "against": 0.0, "party_glide": 0}
	for gait: String in ["walk", "run"]:
		direct.scripted_run = gait == "run"
		for direction in directions:
			var angle := TAU * direction / float(directions)
			direct.scripted_move = Vector2(sin(angle), -cos(angle))
			var glide_frames := 0
			var party_glide := 0
			var blockers: Dictionary = {}
			var gliding: Dictionary = {}
			var against := 0.0
			var travelled := 0.0
			var last := hero.global_position
			for tick in frames:
				await get_tree().physics_frame
				if float(hero.get("_glide_left")) > 0.0:
					glide_frames += 1
				for follower: Unit in party:
					if is_instance_valid(follower) and float(follower.get("_glide_left")) > 0.0:
						party_glide += 1
						if not gliding.has(follower):
							gliding[follower] = true
							var target: Vector3 = follower.get("_glide_to")
							var way := target - follower.global_position
							way.y = 0.0
							var heading := Vector3(follower.velocity.x, 0.0, follower.velocity.z)
							var closest := NavigationServer3D.map_get_closest_point(follower.agent.get_navigation_map(), follower.global_position)
							var touching: Array[String] = []
							for index in follower.get_slide_collision_count():
								var hit := follower.get_slide_collision(index)
								if hit.get_collider() and hit.get_normal().y < 0.7:
									touching.append(str((hit.get_collider() as Node).name))
							var order: Command = (follower.controller as AIController).current()
							var to_slot := hero.global_position + Basis(Vector3.UP, hero.global_rotation.y) * order.offset - follower.global_position if order else Vector3.ZERO
							to_slot.y = 0.0
							print("AUTOTEST glide start %s: %.1f m %s of facing, to slot %.1f m (glide goes %s the slot), off mesh %.2f m, height gap %.2f, hero speed %.1f, touching %s" % [follower.name, way.length(), "ahead" if way.dot(-follower.global_basis.z) > 0.0 else "BEHIND", to_slot.length(), "toward" if way.dot(to_slot) > 0.0 else "AWAY from", Vector2(closest.x - follower.global_position.x, closest.z - follower.global_position.z).length(), closest.y - follower.global_position.y, hero.horizontal_speed(), str(touching)])
					elif gliding.has(follower):
						gliding.erase(follower)
				for index in hero.get_slide_collision_count():
					var collision := hero.get_slide_collision(index)
					var other := collision.get_collider() as Node
					if other and collision.get_normal().y < 0.7:
						blockers[str(other.name)] = true
				var step := hero.global_position - last
				step.y = 0.0
				last = hero.global_position
				travelled += step.length()
				var wish := Basis(Vector3.UP, direct.aim_yaw) * Vector3(direct.scripted_move.x, 0.0, direct.scripted_move.y)
				wish.y = 0.0
				against += maxf(0.0, -step.dot(wish.normalized()))
			totals["glide"] += glide_frames
			totals["against"] += against
			totals["party_glide"] += party_glide
			print("AUTOTEST hero glide %s dir %d: travelled %.1f m, hero gliding %d of %d frames, moved against the input %.2f m, follower glide frames %d%s" % [gait, direction, travelled, glide_frames, frames, against, party_glide, (", walls hit: " + ", ".join(blockers.keys())) if not blockers.is_empty() else ""])
			direct.scripted_move = Vector2.ZERO
			await _wait(0.3)
	direct.scripted_run = false
	print("AUTOTEST hero glide total: hero gliding %d frames, moved against the input %.2f m, follower glide frames %d" % [totals["glide"], totals["against"], totals["party_glide"]])


func _card_effect_class(effect: Dictionary) -> String:
	var kind := str(effect.get("type", "")).to_lower()
	var subtype := str(effect.get("subtype", "")).to_lower()
	var label := "%s %s %s" % [kind, str(effect.get("target_type", "")).to_lower(), subtype]
	if Techs.BLOCKING_EFFECTS.has(kind):
		return "blocking|" + kind
	if kind == "setname" or Techs._effect_supported(effect):
		return "applied|" + label
	if Techs.SHIP_SUBTYPES.has(subtype) or subtype == Techs.SHIP_IF_TECH:
		return "ignored|ship of a unit missing from the cache: " + str(effect.get("unittype", ""))
	return "ignored|" + label


const CALL_TO_ARMS_SCRIPT := preload("res://scripts/sim/call_to_arms.gd")
const CARD_PROBE_UNITS := ["Settler", "Musketeer", "Pikeman", "Crossbowman", "Longbowman", "Hussar", "Dragoon", "Skirmisher", "Grenadier", "Falconet", "Cuirassier", "Rodelero", "Lancer", "Strelet", "Janissary", "Abus", "ypSettlerIndian", "ypSepoy", "ypSowar", "ypSettlerJapanese", "ypAshigaru", "ypSettlerAsian", "ypQiangPikeman", "xpWarrior", "SettlerNative", "xpAenna", "xpTomahawk", "xpMacehualtin", "xpPumaMan", "Caravel", "Fluyt", "Explorer"]


func _card_snapshot(player: int, probe: Unit) -> Dictionary:
	var counts := {}
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.life == Unit.Life.ALIVE:
			counts[unit.unit_name] = int(counts.get(unit.unit_name, 0)) + 1
	var snap := {"Food": Economy.amount(player, "Food"), "Wood": Economy.amount(player, "Wood"), "Gold": Economy.amount(player, "Gold"), "units": counts, "trickle": Techs.trickle(player).duplicate(), "pop": Techs.pop_bonus(player)}
	if probe and is_instance_valid(probe):
		var proto := Techs.proto(player, probe.unit_name)
		snap["hp"] = probe.max_hp
		snap["speed"] = probe.walk_speed
		snap["sight"] = probe.line_of_sight
		snap["ranged"] = probe.combat.ranged.damage if probe.combat.ranged else 0.0
		snap["melee"] = probe.combat.melee.damage if probe.combat.melee else 0.0
		snap["gather"] = probe.gather_rates.duplicate()
		snap["cost"] = Economy.cost_of(proto)
		snap["train"] = float(proto.get("trainpoints", 0.0))
		snap["popcount"] = float(proto.get("populationcount", 0.0))
	return snap


func _card_effects_test() -> void:
	var me := GameConfig.local_player
	var civ := Techs.civ_of(me)
	for kind: String in ["Food", "Wood", "Gold"]:
		Economy.add(me, kind, 5000.0)
	Economy.ages[me] = 4
	Economy.age_reached.emit(me, 4)
	await _wait(1.0)
	var wanted := ["ship crates", "ship units", "hitpoints", "damage", "workrate", "cost", "resourcetricklerate", "populationcap", "maximumvelocity", "los", "trainpoints", "freehomecityunitiftechobtainable", "addtrain", "populationcount"]
	var picked: Array = []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--cards="):
			picked.append_array(argument.trim_prefix("--cards=").split(","))
	if picked.is_empty():
		var found := {}
		for card: Dictionary in HomeCity.cards_of(civ):
			var tech := str(card.get("tech", ""))
			for effect: Dictionary in Techs.entry(tech).get("effects", []):
				var subtype := str(effect.get("subtype", "")).to_lower()
				if subtype in ["freehomecityunit", "freehomecityunitshipped"]:
					subtype = "ship crates" if str(effect.get("unittype", "")).to_lower().contains("crate") else "ship units"
				if wanted.has(subtype) and not found.has(subtype):
					found[subtype] = tech
		for key: String in wanted:
			if found.has(key):
				picked.append(found[key])
	print("AUTOTEST card effects: civ %s, cards %s" % [civ, str(picked)])
	for tech: String in picked:
		var effects: Array = Techs.entry(tech).get("effects", [])
		var summary: Array[String] = []
		var target := ""
		for effect: Dictionary in effects:
			summary.append("%s %s %s%s" % [str(effect.get("subtype", effect.get("type", ""))), str(effect.get("amount", "")), str(effect.get("target", effect.get("unittype", ""))), (" via " + str(effect.get("tech", ""))) if effect.has("tech") else ""])
			if target == "" and str(effect.get("target_type", "")).to_lower() == "protounit":
				target = str(effect.get("target", ""))
		var probe: Unit = null
		if target != "":
			var spawn_name := ""
			for candidate: String in [target] + CARD_PROBE_UNITS:
				if not AssetCache.unit(candidate).is_empty() and Techs.types_of(candidate).has(target.to_lower()):
					spawn_name = candidate
					break
			if spawn_name != "":
				probe = main.spawn(spawn_name, main.hero.global_position + Vector3(6, 0, 6), {"Civ": civ}, me)
				probe.set_controller(AIController.new())
				await _wait(0.5)
		var before := _card_snapshot(me, probe)
		HomeCity._deliver(me, tech)
		await _wait(1.0)
		var after := _card_snapshot(me, probe)
		var changes: Array[String] = []
		for key: String in before:
			if key == "units":
				for unit_name: String in after["units"]:
					var gained := int(after["units"][unit_name]) - int(before["units"].get(unit_name, 0))
					if gained != 0:
						changes.append("+%d %s" % [gained, unit_name])
			elif str(before[key]) != str(after[key]):
				changes.append("%s %s -> %s" % [key, str(before[key]), str(after[key])])
		print("AUTOTEST card %s \"%s\" (%s): %s | probe %s | changed: %s" % [tech, Techs.display(tech), Techs.rollover(tech).left(90).replace("
", " "), "; ".join(summary).left(260), probe.unit_name if probe else "-", ", ".join(changes) if not changes.is_empty() else "NOTHING"])
		if probe and is_instance_valid(probe):
			probe.queue_free()
		await _wait(0.2)


func _unit_count(player: int, unit_name: String) -> int:
	var total := 0
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.life == Unit.Life.ALIVE and unit.unit_name.to_lower() == unit_name.to_lower():
			total += 1
	return total


func _first_building(player: int, type_name: String) -> Building:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and Techs.types_of(building.unit_name).has(type_name.to_lower()):
			return building
	return null


func _check(label: String, passed: bool, detail: String) -> void:
	print("AUTOTEST card mechanic %s %s: %s" % ["PASS" if passed else "FAIL", label, detail])


func _time_training(trainer: Unit, unit_name: String) -> float:
	var before := _unit_count(trainer.player, unit_name)
	var problem := trainer.train_unit(unit_name)
	if problem != "":
		print("AUTOTEST card mechanic note: train %s: %s" % [unit_name, problem])
		return -1.0
	var started := Time.get_ticks_msec()
	while _unit_count(trainer.player, unit_name) == before and Time.get_ticks_msec() - started < 90000:
		await get_tree().physics_frame
	return (Time.get_ticks_msec() - started) / 1000.0


func _deliver_card(player: int, card: String) -> void:
	HomeCity._deliver(player, card)
	await _wait(1.0)


func _card_mechanics_test() -> void:
	var me := GameConfig.local_player
	var civ := Techs.civ_of(me)
	var hero: Unit = main.hero
	var near := hero.global_position + Vector3(8, 0, 8)
	for kind: String in ["Food", "Wood", "Gold"]:
		Economy.add(me, kind, 5000.0)
	Economy.ages[me] = 4
	Economy.age_reached.emit(me, 4)
	await _wait(1.0)
	var home: Building = main.town_center
	print("AUTOTEST card mechanics: civ %s, home %s" % [civ, home.unit_name if home else "-"])
	match civ:
		"british":
			var pistol := Techs._number(Techs.proto(me, "SaloonOutlawPistol").get("populationcount", 0))
			await _deliver_card(me, "HCXPDanceHall")
			_check("Dance Hall outlaw population", Techs._number(Techs.proto(me, "SaloonOutlawPistol").get("populationcount", 0)) < pistol, "%s -> %s" % [pistol, Techs.proto(me, "SaloonOutlawPistol").get("populationcount")])
			var manor: Building = main.place_building("Manor", near + Vector3(10, 0, 0), me, true)
			var pen: Building = main.place_building("LivestockPen", near + Vector3(-12, 0, 0), me, true)
			await _wait(0.5)
			await _deliver_card(me, "HCHouseEstates")
			await _deliver_card(me, "HCXPRanching")
			_check("Estates: Manor trains Settlers", manor != null and manor.trains.has("Settler"), str(manor.trains if manor else []))
			_check("Ranching: Livestock Pen trains Cows", pen != null and pen.trains.has("Cow"), str(pen.trains if pen else []))
			var gold := Economy.amount(me, "Gold")
			var wood := Economy.amount(me, "Wood")
			await _deliver_card(me, "HCXPSouthSeaBubble")
			_check("South Sea Bubble coin to wood", Economy.amount(me, "Gold") < 1.0 and Economy.amount(me, "Wood") > wood + gold, "coin %d -> %d, wood %d -> %d" % [gold, Economy.amount(me, "Gold"), wood, Economy.amount(me, "Wood")])
			await _deliver_card(me, "HCRoyalDecreeBritish")
			_check("Royal Decree: Black Watch at the Church", Techs.status(me, "ChurchBlackWatch") == "obtainable", Techs.status(me, "ChurchBlackWatch"))
			var balloon_before := Powers.unit_abilities(hero).any(func(a: Dictionary) -> bool: return str(a["name"]).to_lower() == "powerballoon")
			await _deliver_card(me, "HCShipBalloons")
			var balloon_after := Powers.unit_abilities(hero).any(func(a: Dictionary) -> bool: return str(a["name"]).to_lower() == "powerballoon")
			_check("Hot Air Balloons unlock the balloon", not balloon_before and balloon_after, "before %s, after %s" % [balloon_before, balloon_after])
			Techs.activate(me, "NativeCherokee", false)
			var riflemen := _unit_count(me, "NatRifleman")
			await _deliver_card(me, "HCNativeTreaties")
			_check("Native Treaties: Cherokee riflemen", _unit_count(me, "NatRifleman") > riflemen, "%d -> %d" % [riflemen, _unit_count(me, "NatRifleman")])
			var spies := _unit_count(me, "xpSpy")
			await _deliver_card(me, "HCXPShipSpies1")
			_check("5 Spies arrive", _unit_count(me, "xpSpy") == spies + 5, "%d -> %d" % [spies, _unit_count(me, "xpSpy")])
			Economy.add(me, "Gold", 2000.0)
			await _deliver_card(me, "HCColonialMilitia")
			var commands := CALL_TO_ARMS_SCRIPT.commands_at(home)
			var minutemen := _unit_count(me, "Minuteman")
			var problem := CALL_TO_ARMS_SCRIPT.use(home, "Conscription") if not commands.is_empty() else "no command"
			await _wait(0.5)
			_check("Colonial Militia: Town Center calls Minutemen", _unit_count(me, "Minuteman") > minutemen, "commands %s, problem '%s', minutemen %d -> %d" % [str(commands.map(func(c: Dictionary) -> String: return "%s x%d %s" % [c["tech"], c["count"], c["unit"]])), problem, minutemen, _unit_count(me, "Minuteman")])
		"french":
			for index in 3:
				main.spawn("Crossbowman", near + Vector3(index * 1.5, 0, 0), {"Civ": civ}, me).set_controller(AIController.new())
			await _wait(0.5)
			var crossbows := _unit_count(me, "Crossbowman")
			var skirmishers := _unit_count(me, "Skirmisher")
			await _deliver_card(me, "HCXPTirailleurs")
			_check("Tirailleurs transform Crossbowmen", _unit_count(me, "Crossbowman") == 0 and _unit_count(me, "Skirmisher") >= skirmishers + crossbows, "crossbowmen %d -> %d, skirmishers %d -> %d" % [crossbows, _unit_count(me, "Crossbowman"), skirmishers, _unit_count(me, "Skirmisher")])
		"ottomans":
			var janissary: Unit = main.spawn("Janissary", near, {"Civ": civ}, me)
			janissary.set_controller(AIController.new())
			await _wait(0.5)
			var before := janissary.special_buildings()
			await _deliver_card(me, "HCBattlefieldConstruction")
			_check("Battlefield Construction: Janissaries build", before.is_empty() and janissary.special_buildings().has("Barracks"), "before %s, after %s" % [str(before), str(janissary.special_buildings())])
			await _deliver_card(me, "HCSilkRoadTeam")
			_check("Silk Road crates 115", Techs._number(Techs.proto(me, "CrateofFood").get("initialresource", {}).get("#text", 0)) > 100.0, str(Techs.proto(me, "CrateofFood").get("initialresource")))
		"indians":
			var villagers := _unit_count(me, "ypSettlerIndian")
			await _deliver_card(me, "YPHCShipFoodCrates2Indians")
			_check("Indian crates +1 Villager", _unit_count(me, "ypSettlerIndian") == villagers + 1, "%d -> %d" % [villagers, _unit_count(me, "ypSettlerIndian")])
			await _deliver_card(me, "YPHCCallToArms1")
			var house: Building = main.place_building("ypHouseIndian", near + Vector3(-14, 0, 0), me, true)
			await _wait(0.5)
			var defenders := _unit_count(me, "ypIrregular") + _unit_count(me, "ypPeasant")
			if house:
				house.take_damage(1.0e9, "Siege", null)
			await _wait(1.5)
			_check("Call to Arms: defenders when a building falls", _unit_count(me, "ypIrregular") + _unit_count(me, "ypPeasant") > defenders, "house %s, irregulars and sentries %d -> %d" % [house != null, defenders, _unit_count(me, "ypIrregular") + _unit_count(me, "ypPeasant")])
			var trainer_monk: Unit = main.spawn("ypMonkIndian", near + Vector3(-4, 0, 0), {"Civ": civ}, me)
			trainer_monk.set_controller(AIController.new())
			await _wait(0.5)
			var pets_before := trainer_monk.trains.duplicate()
			await _deliver_card(me, "YPHCIndianMonkCombat")
			_check("Favorable Karma: Monks train Tigers", not pets_before.has("YPPetTiger") and trainer_monk.trains.has("YPPetTiger"), "before %s, after %s" % [str(pets_before), str(trainer_monk.trains)])
			var probe: Unit = main.spawn("ypUrumi", near, {"Civ": civ}, me)
			await _wait(0.5)
			var melee := probe.combat.melee.damage if probe.combat.melee else 0.0
			await _deliver_card(me, "YPHCMeleeDamageIndians")
			_check("Dravidian Martial Arts hand damage", probe.combat.melee != null and probe.combat.melee.damage > melee, "%s -> %s" % [melee, probe.combat.melee.damage if probe.combat.melee else 0.0])
			var sepoys_before_card := _unit_count(me, "ypSepoy")
			await _deliver_card(me, "YPHCConscriptSepoys")
			print("AUTOTEST card mechanic note: Conscript Sepoys itself %d -> %d sepoys; wood crates ship %s; statuses villager %s sepoy %s" % [sepoys_before_card, _unit_count(me, "ypSepoy"), str(HomeCity.shipped("YPHCShipWoodCrates2Indians", me)), Techs.status(me, "ypFreeIndianVillager"), Techs.status(me, "ypFreeIndianSepoy")])
			await _wait(1.0)
			villagers = _unit_count(me, "ypSettlerIndian")
			var sepoys := _unit_count(me, "ypSepoy")
			await _deliver_card(me, "YPHCShipWoodCrates2Indians")
			_check("After Conscript Sepoys: 2 Sepoys, no Villager", _unit_count(me, "ypSepoy") == sepoys + 2 and _unit_count(me, "ypSettlerIndian") == villagers, "sepoys %d -> %d, villagers %d -> %d" % [sepoys, _unit_count(me, "ypSepoy"), villagers, _unit_count(me, "ypSettlerIndian")])
			var monk: Unit = main.spawn("ypMonkIndian", near + Vector3(0, 0, 4), {"Civ": civ}, me)
			monk.set_controller(AIController.new())
			var foe: Unit = main.spawn("Musketeer", near + Vector3(2, 0, 5), {"Civ": "british"}, 2)
			foe.set_controller(AIController.new())
			await _wait(1.5)
			var slow_before := foe.boost_of("speed")
			await _deliver_card(me, "YPHCIndianMonkFrighten")
			await _wait(1.5)
			_check("Dukkha Suffering: enemies near Monks are slower", foe.boost_of("speed") < slow_before, "enemy speed factor %s -> %s" % [slow_before, foe.boost_of("speed")])
			for node in get_tree().get_nodes_in_group("units"):
				var worker := node as Unit
				if worker and worker.player == me and worker.can_gather():
					worker.remove_quietly()
			await _wait(1.0)
			var wood_start := Economy.amount(me, "Wood")
			await _wait(3.0)
			var wood_idle := Economy.amount(me, "Wood") - wood_start
			var enabled_before := Techs.action_enabled(me, "ypMonkIndian", "AutoGatherWood")
			await _deliver_card(me, "YPHCGrazing")
			wood_start = Economy.amount(me, "Wood")
			await _wait(3.0)
			_check("Grazing: Monks generate wood", Economy.amount(me, "Wood") - wood_start > wood_idle + 0.05, "wood in 3 s without gatherers: %.2f before, %.2f after; enabled %s -> %s, gatherers %s" % [wood_idle, Economy.amount(me, "Wood") - wood_start, enabled_before, Techs.action_enabled(me, "ypMonkIndian", "AutoGatherWood"), str(Modes.unit_gatherers("ypMonkIndian").map(func(a: Dictionary) -> String: return Techs._text(a.get("name"))))])
		"chinese":
			var village: Building = main.place_building("ypVillage", near + Vector3(10, 0, 0), me, true)
			await _wait(0.5)
			var settlers := _unit_count(me, Economy.villager_for(me))
			await _deliver_card(me, "YPHCSpawnRefugees1")
			_check("Northern Refugees muster villagers", _unit_count(me, Economy.villager_for(me)) > settlers, "%d -> %d" % [settlers, _unit_count(me, Economy.villager_for(me))])
			await _deliver_card(me, "YPHCAdvancedIrregulars")
			var irregular: Unit = main.spawn("ypIrregular", near, {"Civ": civ}, me)
			await _wait(0.5)
			_check("Boxer Rebellion: Irregulars stop losing health", irregular.regen_rate >= 0.0, "regen %s" % irregular.regen_rate)
			await _deliver_card(me, "YPHCVillageShooty")
			var calls := CALL_TO_ARMS_SCRIPT.commands_at(village)
			_check("Village Defenses: Village call buttons", not calls.is_empty(), str(calls.map(func(c: Dictionary) -> String: return "%s x%d %s" % [c["tech"], c["count"], c["unit"]])))
		"japanese":
			Techs.activate(me, "ypBigConsulateBritish", false)
			var redcoats := _unit_count(me, "ypConsulateRedcoat")
			await _deliver_card(me, "YPHCConsulateRelations")
			_check("Intervention ships consulate units", _unit_count(me, "ypConsulateRedcoat") > redcoats, "ally %s, redcoats %d -> %d" % [Techs.ally(me), redcoats, _unit_count(me, "ypConsulateRedcoat")])
			GameConfig.player_teams[2] = GameConfig.team_of(me) if GameConfig.team_of(me) != 0 else 1
			GameConfig.player_teams[me] = GameConfig.team_of(2)
			var ally_wagons := _unit_count(2, "OutpostWagon") + _unit_count(2, "YPCastleWagon") + _unit_count(2, "WarHutTravois")
			var wagons := _unit_count(me, "YPCastleWagon")
			await _deliver_card(me, "YPHCShipCastleWagonsTeam")
			_check("TEAM Castle Rickshaw (if tech obtainable)", _unit_count(me, "YPCastleWagon") == wagons + 1, "%d -> %d" % [wagons, _unit_count(me, "YPCastleWagon")])
			var ally_after := _unit_count(2, "OutpostWagon") + _unit_count(2, "YPCastleWagon") + _unit_count(2, "WarHutTravois")
			_check("TEAM card reaches the ally (its own culture's wagon)", ally_after == ally_wagons + 1, "ally %s wagons %d -> %d" % [Techs.civ_of(2), ally_wagons, ally_after])
			var daimyo: Unit = main.spawn("ypDaimyoKiyomasa", near, {"Civ": civ}, me)
			daimyo.set_controller(AIController.new())
			await _wait(0.5)
			Techs._state[me]["pop_bonus"] = float(Techs._state[me]["pop_bonus"]) + 200.0
			var slow := await _time_training(daimyo, "ypAshigaru")
			await _deliver_card(me, "YPHCBakufu")
			var fast := await _time_training(daimyo, "ypAshigaru")
			if OS.get_cmdline_user_args().has("--panel"):
				main.session.toggle_rts()
				main.rig.focus_on(daimyo.global_position)
				main.rts.select([daimyo])
				daimyo.train_unit("ypAshigaru")
				daimyo.train_unit("ypYumi")
				await _wait(3.0)
				await _shot("daimyo_panel")
			_check("Daimyo trains Ashigaru, Bakufu halves the time", slow > 0.0 and fast > 0.0 and fast < slow * 0.65, "trains %s, %.1f s before Bakufu, %.1f s after (rate %s)" % [str(daimyo.trains), slow, fast, daimyo.train_rate])
		"xpsioux":
			var chief: Unit = null
			for node in get_tree().get_nodes_in_group("units"):
				var unit := node as Unit
				if unit and unit.player == me and unit.unit_name.to_lower() == "xplakotawarchief":
					chief = unit
			var locked := chief != null and not Powers.unit_abilities(chief).any(func(a: Dictionary) -> bool: return str(a["name"]).to_lower() == "powerswashbuckler")
			await _deliver_card(me, "HCXPWarChiefSioux2")
			var opened := chief != null and Powers.unit_abilities(chief).any(func(a: Dictionary) -> bool: return str(a["name"]).to_lower() == "powerswashbuckler")
			_check("Counting Coup unlocks the War Chief's blow", locked and opened, "chief %s, locked before %s, open after %s" % [chief.unit_name if chief else "-", locked, opened])


func _card_audit() -> void:
	var lines: Array[String] = []
	var tally: Dictionary = {}
	var examples: Dictionary = {}
	var totals := {"cards": 0, "clean": 0, "partly": 0, "unusable": 0, "nothing": 0}
	for civ: String in HomeCity.data.get("civs", {}).keys():
		var unusable: Array[String] = []
		var partly: Array[String] = []
		var count := 0
		for card: Dictionary in HomeCity.cards_of(civ):
			var tech := str(card.get("tech", ""))
			count += 1
			totals["cards"] += 1
			var applied := 0
			var ignored: Array[String] = []
			for effect: Dictionary in Techs.entry(tech).get("effects", []):
				var verdict := _card_effect_class(effect).split("|")
				if verdict[0] == "applied":
					applied += 1
				else:
					var key := verdict[0] + " " + verdict[1]
					ignored.append(key)
					tally[key] = int(tally.get(key, 0)) + 1
					if not examples.has(key):
						examples[key] = []
					if (examples[key] as Array).size() < 4:
						examples[key].append("%s (%s)" % [Techs.display(tech) if Techs.display(tech) != "" else tech, civ])
			if not HomeCity.card_usable(tech):
				unusable.append(tech)
				totals["unusable"] += 1
			elif ignored.is_empty():
				totals["clean"] += 1
			elif applied == 0:
				totals["nothing"] += 1
				partly.append("%s [does nothing: %s]" % [tech, ", ".join(ignored)])
			else:
				totals["partly"] += 1
				partly.append("%s [%s]" % [tech, ", ".join(ignored)])
		lines.append("%s: %d cards, %d shown as unavailable %s, %d with effects that are not applied: %s" % [civ, count, unusable.size(), str(unusable), partly.size(), "; ".join(partly)])
	var file := FileAccess.open(out_dir.path_join("card_audit.txt"), FileAccess.WRITE)
	for line in lines:
		file.store_line(line)
	file.store_line("")
	var keys := tally.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return tally[a] > tally[b])
	for key: String in keys:
		file.store_line("%4d  %s   e.g. %s" % [tally[key], key, ", ".join(examples[key])])
	file.close()
	print("AUTOTEST card audit: %s" % str(totals))
	for key: String in keys.slice(0, 40):
		print("AUTOTEST card audit effect %4d  %s   e.g. %s" % [tally[key], key, ", ".join(examples[key])])


func _nav_probe() -> void:
	var hero: Unit = main.hero
	var map := hero.agent.get_navigation_map()
	var home: Vector3 = main.town_center.global_position
	var started := Time.get_ticks_msec()
	for moment: float in [0.0, 2.0, 5.0, 10.0, 20.0, 40.0]:
		while (Time.get_ticks_msec() - started) / 1000.0 < moment:
			await get_tree().process_frame
		var far := 0
		var deep := 0
		var worst := 0.0
		var spots := 0
		for ring: float in [12.0, 20.0, 30.0, 40.0]:
			for k in 16:
				var angle := TAU * k / 16.0
				var spot := home + Vector3(cos(angle), 0.0, sin(angle)) * ring
				spot.y = WorldMap.height(spot.x, spot.z)
				var closest := NavigationServer3D.map_get_closest_point(map, spot)
				var aside := Vector2(closest.x - spot.x, closest.z - spot.z).length()
				spots += 1
				worst = maxf(worst, aside)
				if aside > 2.0:
					far += 1
				if WorldMap.is_deep_water(spot.x, spot.z):
					deep += 1
		var at_hero := NavigationServer3D.map_get_closest_point(map, hero.global_position)
		var here := hero.global_position
		var tile := WorldMap.data.tile_at(here.x, here.z) if WorldMap.data else Vector2i.ZERO
		print("AUTOTEST nav probe %.0f s: map %s, bakes %d, baking %s, iteration %d, hero off mesh %.2f m, around the Town Center %d of %d spots more than 2 m off (worst %.1f m), %d deep water; at the hero ground %.2f, wet tile %s, water surface %.2f, depth %.2f, deep %s" % [moment, str(MatchSetup.map_id), main.field.bakes, str(main.field.region.is_baking()), NavigationServer3D.map_get_iteration_id(map), Vector2(at_hero.x - here.x, at_hero.z - here.z).length(), far, spots, worst, deep, WorldMap.height(here.x, here.z), str(WorldMap.data.is_wet_tile(tile.x, tile.y)) if WorldMap.data else "-", WorldMap.data.water_surface(here.x, here.z) if WorldMap.data else 0.0, WorldMap.water_depth(here.x, here.z), str(WorldMap.is_deep_water(here.x, here.z))])
		if OS.get_cmdline_user_args().has("--once"):
			return


func _foot_watch() -> void:
	GameConfig.ignore_player_input = false
	print("AUTOTEST foot watch: controls are yours, walk and run (hold the run key); close the window to stop")
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 900000:
		var hero: Unit = main.hero
		if hero == null or not is_instance_valid(hero) or hero.horizontal_speed() < 0.3:
			await _wait(0.25)
			continue
		var running := Input.is_action_pressed("run")
		var report := await _measure_feet(hero, 1.5)
		print("AUTOTEST foot watch %s: %s" % ["run key held" if running else "walking", report])


func _measure_feet(unit: Unit, seconds: float) -> String:
	var visual: UnitVisual = unit.visual
	var feet: Array = []
	var elapsed := 0.0
	var since := 0.0
	var samples: Array = []
	var pelvis_track := {"min": INF, "max": -INF, "ahead": 0.0, "back": 0.0}
	var last_pelvis := INF
	var used := ""
	var steps_seen := 0
	var advanced := 0
	var tree_scale := 0.0
	var was_hero := unit.is_hero
	unit.is_hero = true
	while elapsed < seconds:
		await RenderingServer.frame_pre_draw
		var step := get_process_delta_time()
		elapsed += step
		since += step
		steps_seen += 1
		if float(visual.get("_anim_clock")) != 0.0:
			continue
		advanced += 1
		tree_scale += float(visual.tree.get("parameters/loco_speed/scale")) if visual.tree else 0.0
		var travel: Node3D = visual.get("_travel")
		var bones: Skeleton3D = visual.skeleton
		if travel and travel.visible:
			var inner := travel.find_children("*", "Skeleton3D", true, false)
			if not inner.is_empty():
				bones = inner[0]
		if bones == null:
			unit.is_hero = was_hero
			return "no skeleton"
		used = "travel" if bones != visual.skeleton else "body"
		if feet.is_empty():
			for pair: Array in [["Bip01 L Toe0", "Bip01 R Toe0"], ["Bip01 L Foot", "Bip01 R Foot"]]:
				var left := UnitVisual.find_bone(bones, pair[0])
				var right := UnitVisual.find_bone(bones, pair[1])
				if left >= 0 and right >= 0:
					feet = [left, right]
					break
			if feet.is_empty():
				var lowest := INF
				for bone in bones.get_bone_count():
					lowest = minf(lowest, bones.get_bone_global_rest(bone).origin.y)
				for bone in bones.get_bone_count():
					if bones.get_bone_global_rest(bone).origin.y <= lowest + 0.05 and bones.get_bone_children(bone).is_empty():
						feet.append(bone)
			if feet.is_empty():
				unit.is_hero = was_hero
				return "no foot bones"
		var frame := unit.get_global_transform_interpolated()
		var to_local := unit.global_transform.affine_inverse()
		var entry := {"dt": since, "pos": frame.origin, "forward": -frame.basis.z, "feet": []}
		since = 0.0
		for bone: int in feet:
			var local := to_local * (bones.global_transform * bones.get_bone_global_pose(bone).origin)
			entry["feet"].append({"local": local, "world": frame * local})
		var pelvis := UnitVisual.find_bone(bones, "Bip01 Pelvis")
		if pelvis >= 0:
			var forward_offset := -(to_local * (bones.global_transform * bones.get_bone_global_pose(pelvis).origin)).z
			pelvis_track["min"] = minf(pelvis_track["min"], forward_offset)
			pelvis_track["max"] = maxf(pelvis_track["max"], forward_offset)
			if last_pelvis != INF:
				pelvis_track["ahead"] = maxf(pelvis_track["ahead"], forward_offset - last_pelvis)
				pelvis_track["back"] = maxf(pelvis_track["back"], last_pelvis - forward_offset)
			last_pelvis = forward_offset
		samples.append(entry)
	unit.is_hero = was_hero
	if samples.size() < 3:
		return "too few samples"
	var travelled := 0.0
	var time := 0.0
	for index in range(1, samples.size()):
		var move: Vector3 = samples[index]["pos"] - samples[index - 1]["pos"]
		travelled += Vector2(move.x, move.z).length()
		time += float(samples[index]["dt"])
	var ground := travelled / maxf(time, 0.001)
	var slip_sum := 0.0
	var slip_time := 0.0
	var slips := PackedFloat32Array()
	for foot in feet.size():
		var lowest := INF
		for entry: Dictionary in samples:
			lowest = minf(lowest, (entry["feet"][foot]["local"] as Vector3).y)
		for index in range(1, samples.size()):
			var a: Dictionary = samples[index - 1]["feet"][foot]
			var b: Dictionary = samples[index]["feet"][foot]
			if (a["local"] as Vector3).y > lowest + 0.03 or (b["local"] as Vector3).y > lowest + 0.03:
				continue
			var dt := float(samples[index]["dt"])
			var forward: Vector3 = samples[index]["forward"]
			var move: Vector3 = b["world"] - a["world"]
			slip_sum += Vector2(move.x, move.z).dot(Vector2(forward.x, forward.z).normalized())
			slip_time += dt
			slips.append(Vector2(move.x, move.z).dot(Vector2(forward.x, forward.z).normalized()) / maxf(dt, 0.0001))
	slips.sort()
	var slip := slips[slips.size() / 2] if not slips.is_empty() else 0.0
	var clip_speed := ground - slip
	return "%s model, ground %.2f m/s (walk %.2f, run %.2f), loco blend %.2f, state %s, planted foot moves %+.2f m/s along facing over %.2f s, clip ground speed %.2f, needs time scale %.2f, pelvis ahead of the unit %.2f..%.2f m, %d feet, animated %d of %d frames, tree loco scale %.2f, parent %s, samples %d" % [used, ground, unit.walk_speed, unit.run_speed, visual.locomotion_blend(), visual.loco_state(), slip, slip_time, clip_speed, ground / maxf(clip_speed, 0.01), pelvis_track["min"], pelvis_track["max"], feet.size(), advanced, steps_seen, tree_scale / maxf(advanced, 1), str(visual.get_parent().get_class()), samples.size()]
