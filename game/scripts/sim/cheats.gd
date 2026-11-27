class_name Cheats
extends RefCounted

const RESOURCES := {
	"medium rare please": ["Food", 10000.0],
	"<insert cheesy line about wood>": ["Wood", 10000.0],
	"nova & orion": ["Gold", 10000.0],
	"give me liberty or give me coin": ["Gold", 1000.0],
}
const SPEED := "speed always wins"
const REVEAL := "x marks the spot"
const WIN := "this is too hard"
const SPEED_FACTOR := 100.0


static func is_cheat(text: String) -> bool:
	var line := text.strip_edges().to_lower()
	return RESOURCES.has(line) or line in [SPEED, REVEAL, WIN]


static func apply(text: String, player: int, world: Node) -> String:
	var line := text.strip_edges().to_lower()
	if RESOURCES.has(line):
		var entry: Array = RESOURCES[line]
		Economy.add(player, entry[0], entry[1])
		return "+%d %s" % [int(entry[1]), Economy.LABELS.get(entry[0], entry[0])]
	if line == SPEED:
		var fast := Economy.speed_factor(player) <= 1.0
		Economy.cheat_speed[player] = SPEED_FACTOR if fast else 1.0
		return "fast building, training and ages %s" % ("on" if fast else "off")
	if line == REVEAL:
		if world and world.get("fog") and player == GameConfig.local_player:
			(world.get("fog") as FogOfWar).reveal()
		return "map revealed"
	if line == WIN:
		if world and world.has_method("cheat_victory"):
			world.cheat_victory(player)
		return "victory"
	return ""
