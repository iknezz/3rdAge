class_name Powers
extends Node

const CAST_OPTION := "cast"
const SUPPORTED := ["CeaseFire", "Informers", "AttackBlessing", "GoodFortune"]
const HEALED_TYPE := "LogicalTypeHealed"
const DEFAULT_ACTIVE := 10.0
const SEPARATOR := "|"

static var current: Powers = null

var world: Node = null
var clock := 0.0
var _ready_at: Dictionary = {}
var _active: Array[Dictionary] = []


func setup(main: Node) -> void:
	current = self
	world = main
	name = "Powers"


static func abilities_of(unit_name: String) -> Array:
	var result: Array = []
	for entry: Variant in Techs.abilities.get(unit_name.to_lower(), []):
		if not entry is Dictionary:
			continue
		var power: Dictionary = Techs.powers.get(str(entry.get("power", "")), {})
		if SUPPORTED.has(str(power.get("type", ""))):
			result.append({"name": str(entry["power"]), "rof": float(entry.get("rof", 0.0)), "power": power})
	return result


func _key(building: Building, power_name: String) -> String:
	return "%d%s%s" % [building.get_instance_id(), SEPARATOR, power_name]


func cooldown_left(building: Building, power_name: String) -> float:
	return maxf(float(_ready_at.get(_key(building, power_name), 0.0)) - clock, 0.0)


func cooldown_fraction(building: Building, ability: Dictionary) -> float:
	var total := float(ability.get("rof", 0.0))
	return 1.0 - cooldown_left(building, str(ability["name"])) / total if total > 0.0 else 1.0


func cast(building: Building, power_name: String) -> String:
	if building == null or not building.is_complete() or building.dying:
		return "the building is not ready"
	for ability: Dictionary in abilities_of(building.unit_name):
		if str(ability["name"]) != power_name:
			continue
		var left := cooldown_left(building, power_name)
		if left > 0.0:
			return "ready in %d s" % ceili(left)
		_ready_at[_key(building, power_name)] = clock + float(ability["rof"])
		start(building.player, power_name)
		Net.world_event("power", [building.player, power_name, Net.id_of(building)])
		return ""
	return "no such power"


func remote_cast(player: int, power_name: String, building: Building) -> void:
	for ability: Dictionary in abilities_of(building.unit_name if building else ""):
		if str(ability["name"]) == power_name:
			_ready_at[_key(building, power_name)] = clock + float(ability["rof"])
	start(player, power_name)


func start(player: int, power_name: String) -> void:
	var power: Dictionary = Techs.powers.get(power_name, {})
	var seconds := Techs._number(power.get("activetime", DEFAULT_ACTIVE))
	var kind := str(power.get("type", ""))
	_active.append({"player": player, "type": kind, "left": seconds, "power": power, "healed": {}})
	if kind == "AttackBlessing" and Modes.current:
		Modes.current.add_timed(player, power.get("effects", []), seconds)
	if world and world.has_method("tell_all"):
		world.tell_all("%s: %s" % [str(MatchSetup.slot_of(player).get("name", "Player %d" % player)), str(power.get("display_name", power_name))])


func ceasefire() -> bool:
	for entry: Dictionary in _active:
		if entry["type"] == "CeaseFire":
			return true
	return false


func shares_los(player: int) -> bool:
	for entry: Dictionary in _active:
		if entry["type"] == "Informers" and int(entry["player"]) == player:
			return true
	return false


func active_left(player: int, power_name: String) -> float:
	var best := 0.0
	for entry: Dictionary in _active:
		if int(entry["player"]) == player and str(entry["power"].get("display_name", "")) == str(Techs.powers.get(power_name, {}).get("display_name", "?")):
			best = maxf(best, float(entry["left"]))
	return best


func _physics_process(delta: float) -> void:
	clock += delta
	for entry: Dictionary in _active:
		entry["left"] = float(entry["left"]) - delta
		if entry["type"] == "GoodFortune" and Net.simulates():
			_heal(entry, delta)
	_active = _active.filter(func(entry: Dictionary) -> bool: return float(entry["left"]) > 0.0)


func _heal(entry: Dictionary, delta: float) -> void:
	var power: Dictionary = entry["power"]
	var rate := Techs._number(power.get("rate", 0.0))
	var limit := Techs._number(power.get("hitpointstoheal", 0.0))
	var healed: Dictionary = entry["healed"]
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.player != int(entry["player"]) or unit.life != Unit.Life.ALIVE or not unit.unit_types.has(HEALED_TYPE) or unit.hp >= unit.max_hp:
			continue
		var key := unit.get_instance_id()
		var room := limit - float(healed.get(key, 0.0))
		if room <= 0.0:
			continue
		var amount := minf(minf(rate * delta, room), unit.max_hp - unit.hp)
		unit.hp += amount
		healed[key] = float(healed.get(key, 0.0)) + amount
