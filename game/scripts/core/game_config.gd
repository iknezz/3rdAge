extends Node

const AOE3_UNIT_SCALE := 0.85
const BUILDING_SCALE := 1.4
const TREE_SCALE := 1.7
const FIELD_SIZE := 256.0
const DEFAULT_SELECTORS := {"Civ": "british", "Tech": "none", "LowPoly": "normal"}

const CAMERA_BLEND_TIME := 0.35
const THIRD_PERSON_FOV := 70.0
const THIRD_PERSON_DISTANCE := 3.5
const THIRD_PERSON_MIN_DISTANCE := 2.0
const THIRD_PERSON_MAX_DISTANCE := 6.0
const THIRD_PERSON_HEIGHT := 1.7
const THIRD_PERSON_PROBE_RADIUS := 0.2
const SHOULDER_OFFSET := 0.5
const FIRST_PERSON_EYE := Vector3(0.1, 0.12, -0.05)
const FIRST_PERSON_NEAR := 0.05
const FIRST_PERSON_FOV_MIN := 70.0
const FIRST_PERSON_FOV_MAX := 100.0
const MOUSE_SENSITIVITY := 0.0025
const ZOOM_STEP := 0.5

const RTS_PITCH := 50.0
const RTS_HEIGHT := 40.0
const RTS_MIN_HEIGHT := 20.0
const RTS_MAX_HEIGHT := 80.0
const RTS_ZOOM_STEP := 4.0
const RTS_FOV := 40.0
const RTS_EDGE_MARGIN := 10.0
const RTS_PAN_SPEED := 1.0
const RTS_ROTATE_SPEED := 1.8
const RTS_DRAG_ROTATE := 0.006
const RTS_RETURN_PITCH := -12.0

const LOCAL_PLAYER := 1
const ENEMY_PLAYER := 2
const GUARDIAN_PLAYER := 9
const PLAYER_COLOR := Color(0.25, 0.55, 1.0)
const PLAYER_COLORS := {1: Color(0.16, 0.36, 0.95), 2: Color(0.86, 0.12, 0.09)}
const HERO_COLOR := Color(1.0, 0.8, 0.2)

const MUSKET_RANGE_FACTOR := 4.0
const MUSKET_MAX_RANGE_FACTOR := 6.0
const MUSKET_MIN_DAMAGE := 0.3
const SPREAD_STANDING := 0.6
const SPREAD_MOVING := 2.5
const SPREAD_AIMING_FACTOR := 0.5
const AI_SPREAD := 1.2
const MELEE_HIT_RADIUS := 0.6
const MELEE_HIT_HEIGHT := 1.1
const AIM_FOV_FACTOR := 0.7
const KNOCKOUT_SECONDS := 30.0
const REVIVE_RADIUS := 2.5
const REVIVE_HEALTH := 0.5
const CORPSE_SECONDS := 8.0
const DUMMY_RESPAWN_SECONDS := 6.0
const AI_THINK_INTERVAL := 0.2
const ORDER_COLOR := Color(0.35, 1.0, 0.4)
const SELECTION_RING_SCALE := 1.3
const FORMATION_SPACING := 1.4
const SFX_VOLUME_DB := -3.0
const VOICE_VOLUME_DB := 0.0
const FOOTSTEP_GAIN := 2.5
const GRUNT_CHANCE := 0.5
const GRUNT_COOLDOWN := 1.2
const NEAR_MISS_DISTANCE := 2.5
const NEAR_MISS_SHOOTER_DISTANCE := 4.0
const FOOTSTEP_MIN_SPEED := 0.4
const RTS_LISTENER_HEIGHT := 14.0
const FIRE_FACE_HOLD := 1.2
const TURN_RATE_FAST := 25.0
const AIM_MAX_TWIST := 70.0
const NAVIGATION_GROUP := "navigation_geometry"
const TREE_COLLIDER_FACTOR := 0.5
const RESOURCE_COLLIDER_FACTOR := 0.9
const WORK_REACH := 1.0
const GATHER_SEARCH := 20.0
const SPAWN_GAP := 1.6
const BUILD_ANIM := "Build"
const HERO_BUILD_RATE := 1.0
const HERO_BUILD_REACH := 2.5
const GATHER_POINT_COLOR := Color(1.0, 0.85, 0.2)
const GATHER_ANIMS := {"Mill": "GatherFarm", "Plantation": "GatherFarm", "AbstractFarm": "GatherFarm", "Tree": "GatherChop",
	"BerryBush": "GatherBush", "AbstractFruit": "GatherBush", "AbstractMine": "GatherMine", "AbstractFish": "GatherFish", "AbstractWhale": "GatherFish",
	"Huntable": "GatherHunt", "Herdable": "GatherHunt", "AbstractResourceCrate": "GatherCrate", "AbstractFirePit": "DanceActive",
	"Wood": "GatherChop", "Food": "GatherBush", "Gold": "GatherMine"}
const WORK_ANIMS := ["GatherChop", "GatherBush", "GatherMine", "GatherFarm", "GatherFish", "Build", "GatherHunt", "GatherCrate", "Heal", "DanceActive"]
const GATHER_FAMILIES := ["Tree", "AbstractFruit", "Huntable", "Herdable", "AbstractMine", "AbstractFish", "AbstractWhale", "AbstractResourceCrate"]
const ANIMATED_RESOURCES := ["AnimalPrey", "Huntable", "Herdable", "AbstractWhale"]
const TRAINABLE := ["Settler", "Musketeer"]
const BUILDABLE := ["Manor", "Barracks", "TownCenter"]
const SQUARE_CORNER := 1.42
const RAZE_MARGIN := 0.8
const BUILDING_AIM_HEIGHT := 2.0
const BUILDING_SCAN_INTERVAL := 0.5
const COLLAPSE_SECONDS := 4.0
const STARTING_RESOURCES := {"Food": 300.0, "Wood": 300.0, "Gold": 100.0}
const BUILD_SNAP := 0.5
const BUILDER_SEARCH := 40.0
const BUILD_RANGE := 30.0
const WORK_APPROACH := 0.4
const SQUAD_RADIUS := 30.0
const FOLLOW_COLUMNS := 4
const FOLLOW_FIRST_ROW := 2.5
const HOLD_LINE_MAX := 8
const SQUAD_TARGET_CONE := 4.0
const SQUAD_TARGET_RANGE := 150.0
const CHARGE_RANGE := 40.0

const PHYSICS_WORLD := 1
const PHYSICS_UNITS := 2
const PHYSICS_PICK := 3
const PHYSICS_FOOTPRINT := 4
const RENDER_FIRST_PERSON_HIDDEN := 2
const RENDER_GROUND := 3
const RENDER_RTS_ONLY := 4
const FOG_EXPLORED_SHADE := 0.45

const INPUT_KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"run": [KEY_SHIFT],
	"toggle_view": [KEY_V],
	"toggle_rts": [KEY_TAB],
	"rts_rotate_left": [KEY_Q],
	"rts_rotate_right": [KEY_E],
	"rts_focus_hero": [KEY_SPACE],
	"music_mute": [KEY_M],
	"music_next": [KEY_N],
	"weapon_ranged": [KEY_1],
	"weapon_melee": [KEY_2],
	"swap_shoulder": [KEY_C],
	"fov_down": [KEY_BRACKETLEFT],
	"fov_up": [KEY_BRACKETRIGHT],
	"release_mouse": [KEY_ESCAPE],
	"squad_menu": [KEY_Q],
	"squad_follow": [KEY_F1],
	"squad_formation": [KEY_F2],
	"squad_hold": [KEY_F3],
	"squad_charge": [KEY_F4],
	"squad_return": [KEY_F5],
	"build_menu": [KEY_B],
	"home_city": [KEY_H],
	"torch": [KEY_T],
	"board": [KEY_G],
	"climb": [KEY_F],
	"broadside": [KEY_R],
	"power_1": [KEY_3],
	"power_2": [KEY_4],
	"power_3": [KEY_5],
	"power_4": [KEY_6],
	"power_5": [KEY_7],
	"power_6": [KEY_8],
	"game_menu": [KEY_F10],
	"delete_selected": [KEY_DELETE],
}

var ignore_player_input := false
var controls_locked := false

var first_person_fov := 80.0:
	set(value):
		first_person_fov = clampf(value, FIRST_PERSON_FOV_MIN, FIRST_PERSON_FOV_MAX)


func _ready() -> void:
	for action: String in INPUT_KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: int in INPUT_KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func key_name(action: String) -> String:
	var keys: Array = Settings.bindings(action)
	return OS.get_keycode_string(int(keys[0])) if not keys.is_empty() else action


func layer_bit(layer: int) -> int:
	return 1 << (layer - 1)


var player_teams := {}
var local_player := LOCAL_PLAYER
var mouse_sensitivity := MOUSE_SENSITIVITY
var player_colors := {}


func player_color(player: int) -> Color:
	if player_colors.has(player):
		return player_colors[player]
	return PLAYER_COLORS.get(player, Color(0.6, 0.6, 0.6))


func team_of(player: int) -> int:
	return int(player_teams.get(player, 0))


func is_enemy(a: int, b: int) -> bool:
	if a == b or a <= 0 or b <= 0:
		return false
	var team := team_of(a)
	return team == 0 or team != team_of(b)
