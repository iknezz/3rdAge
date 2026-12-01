class_name Cheats
extends RefCounted

const RESOURCES := {
	"medium rare please": {"Food": 10000.0},
	"<censored>": {"Wood": 10000.0},
	"give me liberty or give me coin": {"Gold": 10000.0},
	"a whole lot of love": {"Food": 10000.0, "Wood": 10000.0, "Gold": 10000.0, "Trade": 10000.0},
}
const XP := {"nova & orion": 10000.0}
const SPEED := "speed always wins"
const REVEALS := ["x marks the spot", "no fog"]
const WINS := ["this is too hard", "blah blah blah"]
const SPEED_FACTOR := 100.0
const BOOST := "nowaybro"
const BOOST_SHIPMENTS := 25
const BOOST_AGE := 4
const SKIES := {"make it day": [12.0, "sunny day"], "make it sunset": [18.6, "sunset"], "make it night": [23.5, "clear night"]}
const SUDDEN_DEATH := "sudden death"
const SUDDEN_DEATH_CHANCE := 0.5

static var sudden_death := false
static var _random: RandomNumberGenerator = null


static func is_cheat(text: String) -> bool:
	var line := text.strip_edges().to_lower()
	return RESOURCES.has(line) or XP.has(line) or line == SPEED or REVEALS.has(line) or WINS.has(line) or line == BOOST or SKIES.has(line) or line == SUDDEN_DEATH


static func reveals(text: String) -> bool:
	return REVEALS.has(text.strip_edges().to_lower())


static func apply(text: String, player: int, world: Node) -> String:
	var line := text.strip_edges().to_lower()
	if RESOURCES.has(line):
		var grants: Dictionary = RESOURCES[line]
		var parts: Array[String] = []
		for kind: String in grants:
			Economy.add(player, kind, float(grants[kind]))
			parts.append("+%d %s" % [int(grants[kind]), Economy.LABELS.get(kind, kind)])
		return ", ".join(parts)
	if XP.has(line):
		HomeCity.add_xp(player, float(XP[line]))
		return "+%d XP" % int(XP[line])
	if line == SPEED:
		var fast := Economy.speed_factor(player) <= 1.0
		Economy.cheat_speed[player] = SPEED_FACTOR if fast else 1.0
		return "fast building, training and ages %s" % ("on" if fast else "off")
	if REVEALS.has(line):
		if world and world.get("fog") and player == GameConfig.local_player:
			(world.get("fog") as FogOfWar).reveal()
		return "map and enemy units revealed"
	if WINS.has(line):
		if world and world.has_method("cheat_victory"):
			world.cheat_victory(player)
		return "victory"
	if line == BOOST:
		HomeCity.grant_shipments(player, BOOST_SHIPMENTS)
		Economy.jump_to_age(player, BOOST_AGE)
		return "+%d shipments, %s" % [BOOST_SHIPMENTS, Economy.AGE_NAMES[BOOST_AGE]]
	if SKIES.has(line):
		var sky: SkyCycle = world.get("sky") if world else null
		if sky == null:
			return "no sky on this map"
		sky.jump(float(SKIES[line][0]), SkyCycle.Weather.CLEAR)
		return str(SKIES[line][1])
	if line == SUDDEN_DEATH:
		sudden_death = not sudden_death
		return "sudden death %s" % ("on: every hit by a hero or a bot has a 50%% chance to kill or destroy at once" if sudden_death else "off")
	return ""


static func strikes(source: Node) -> bool:
	if not sudden_death or source == null or not is_instance_valid(source):
		return false
	var owner: Variant = source.get("player")
	if not (bool(source.get("is_hero")) or (owner != null and MatchSetup.is_bot(int(owner)))):
		return false
	if _random == null:
		_random = RandomNumberGenerator.new()
		_random.randomize()
	return _random.randf() < SUDDEN_DEATH_CHANCE
