extends Node

const KINDS := ["Food", "Wood", "Gold"]
const LABELS := {"Food": "Food", "Wood": "Wood", "Gold": "Coin"}
const POPULATION_LIMIT := 200

var stock: Dictionary = {}
var gathered: Dictionary = {}


func reset(player: int, amounts: Dictionary) -> void:
	stock[player] = {}
	gathered[player] = {}
	for kind: String in KINDS:
		stock[player][kind] = float(amounts.get(kind, 0.0))
		gathered[player][kind] = 0.0


func amount(player: int, kind: String) -> float:
	return float(stock.get(player, {}).get(kind, 0.0))


func add(player: int, kind: String, value: float) -> void:
	if not stock.has(player):
		reset(player, {})
	stock[player][kind] = amount(player, kind) + value
	gathered[player][kind] = float(gathered[player].get(kind, 0.0)) + value


func can_afford(player: int, cost: Dictionary) -> bool:
	for kind: String in cost:
		if amount(player, kind) + 0.001 < float(cost[kind]):
			return false
	return true


func spend(player: int, cost: Dictionary) -> bool:
	if not can_afford(player, cost):
		return false
	for kind: String in cost:
		stock[player][kind] = amount(player, kind) - float(cost[kind])
	return true


func refund(player: int, cost: Dictionary) -> void:
	for kind: String in cost:
		stock[player][kind] = amount(player, kind) + float(cost[kind])


func missing(player: int, cost: Dictionary) -> String:
	var parts: Array[String] = []
	for kind: String in cost:
		var short := float(cost[kind]) - amount(player, kind)
		if short > 0.001:
			parts.append("%d %s" % [ceili(short), LABELS.get(kind, kind)])
	return ", ".join(parts)


func population(player: int) -> int:
	var total := 0
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.life != Unit.Life.DEAD:
			total += unit.population
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player:
			total += building.queued_population()
	return total


func population_cap(player: int) -> int:
	var total := 0
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.is_complete():
			total += building.pop_cap
	return mini(total, POPULATION_LIMIT)


static func cost_of(proto: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var entries: Variant = proto.get("cost", [])
	for entry: Variant in (entries if entries is Array else [entries]):
		if entry is Dictionary and entry.has("@resourcetype"):
			result[str(entry["@resourcetype"])] = float(entry.get("#text", 0.0))
	return result


static func cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for kind: String in KINDS:
		if cost.has(kind):
			parts.append("%d %s" % [roundi(cost[kind]), LABELS[kind]])
	return ", ".join(parts)
