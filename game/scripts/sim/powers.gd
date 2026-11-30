class_name Powers
extends Node

const CAST_OPTION := "cast"
const SUPPORTED := ["CeaseFire", "Informers", "AttackBlessing", "GoodFortune"]
const HEALED_TYPE := "LogicalTypeHealed"
const DEFAULT_ACTIVE := 10.0
const SEPARATOR := "|"
const UNIT_ACTION := "UnitAction"
const TEMP_UNIT := "TempUnit"
const STUN := "Stun"
const HEAL_ACTION := "Heal"
const CONVERT_ACTION := "ConvertGuardian"
const AREA_HEAL := "AreaHeal"
const REVEAL := "Reveal"
const ANY_TARGET := "All"
const MELEE_REACH_UNITS := 1.0
const RANGE_SLACK := 1.5
const FALLBACK_REVEAL := 24.0
const STUN_FALLBACK := 4.0
const ESCAPE := "escape"
const ESCAPE_TACTIC := "EscapeToTC"
const BUILDING_PICK := 8.0
const ESCAPE_RING := 4.0
var revealers: Array[Dictionary] = []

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
		if SUPPORTED.has(str(power.get("type", ""))) and not result.any(func(known: Dictionary) -> bool: return known["name"] == str(entry["power"])):
			result.append({"name": str(entry["power"]), "rof": float(entry.get("rof", 0.0)), "power": power})
	return result


func _key(owner: Node, power_name: String) -> String:
	return "%d%s%s" % [owner.get_instance_id(), SEPARATOR, power_name]


func cooldown_left(owner: Node, power_name: String) -> float:
	return maxf(float(_ready_at.get(_key(owner, power_name), 0.0)) - clock, 0.0)


static func unit_abilities(unit: Unit) -> Array:
	var result: Array = []
	if unit == null:
		return result
	for entry: Variant in Techs.abilities.get(unit.unit_name.to_lower(), []):
		if not entry is Dictionary:
			continue
		if Techs.power_locked(unit.player, unit.unit_name, str(entry.get("power", ""))):
			continue
		var power: Dictionary = Techs.powers.get(str(entry.get("power", "")), {})
		var kind := _unit_kind(unit, power)
		if kind != "" and not result.any(func(known: Dictionary) -> bool: return known["name"] == str(entry["power"])):
			result.append({"name": str(entry["power"]), "rof": float(entry.get("rof", 0.0)), "power": power, "kind": kind})
	return result


static func _unit_kind(unit: Unit, power: Dictionary) -> String:
	var kind := str(power.get("type", ""))
	if kind == TEMP_UNIT:
		return REVEAL
	if kind == STUN:
		return STUN
	if kind != UNIT_ACTION:
		return ""
	var action := str(power.get("unitaction", ""))
	if action == "" or not Techs.action_enabled(unit.player, unit.unit_name, action):
		return ""
	if action == HEAL_ACTION:
		return AREA_HEAL
	if action == STUN or action == CONVERT_ACTION:
		return action
	var tactic := Techs.tactic_action(unit.unit_name, action)
	if str(tactic.get("type", "")) == ESCAPE_TACTIC:
		return ESCAPE
	if str(tactic.get("type", "")) == "Attack" and Attack.named(AssetCache.unit(unit.unit_name), action) != null:
		return "attack"
	return ""


static func needs_target(ability: Dictionary) -> bool:
	return str(ability["kind"]) in ["attack", STUN, CONVERT_ACTION]


static func fits_target(ability: Dictionary, target: Unit) -> bool:
	var wanted := str(ability["power"].get("abstractattacktargettype", ANY_TARGET))
	var refused := str(ability["power"].get("explicitlyrestrictedattacktargettype", ""))
	if refused != "" and target.unit_types.has(refused):
		return false
	return wanted == ANY_TARGET or target.unit_types.has(wanted) or target.unit_name == wanted


func cast_unit(caster: Unit, power_name: String, target: Unit, point: Vector3) -> String:
	if caster == null or not caster.is_alive():
		return "the caster is not ready"
	var ability: Dictionary = {}
	for entry: Dictionary in unit_abilities(caster):
		if str(entry["name"]) == power_name:
			ability = entry
	if ability.is_empty():
		return "no such power"
	var left := cooldown_left(caster, power_name)
	if left > 0.0:
		return "ready in %d s" % ceili(left)
	var power: Dictionary = ability["power"]
	var seconds := Techs._number(power.get("activetime", DEFAULT_ACTIVE))
	var building: Building = null
	if str(ability["kind"]) == "attack" and (target == null or not is_instance_valid(target) or not fits_target(ability, target)) and point != Vector3.INF:
		building = _building_target(caster, ability, point)
		if building:
			target = null
	if needs_target(ability) and building == null:
		if target == null or not is_instance_valid(target) or not target.is_targetable():
			return "no target"
		if not fits_target(ability, target):
			return "not a valid target"
		if ability["kind"] != CONVERT_ACTION and not GameConfig.is_enemy(caster.player, target.player):
			return "not an enemy"
	match str(ability["kind"]):
		"attack":
			var attack := Attack.named(Techs.manifest(caster.player, caster.unit_name), str(power.get("unitaction", "")))
			var reach_units := _action_range(caster, str(power.get("unitaction", "")))
			attack.ranged = reach_units > 0.0
			var reach := (reach_units if reach_units > 0.0 else MELEE_REACH_UNITS + Techs._number(power.get("radius", 0.0))) * GameConfig.AOE3_UNIT_SCALE
			if building:
				if caster.global_position.distance_to(building.global_position) > reach + building.radius + RANGE_SLACK:
					return "out of range"
				caster.combat.cancel()
				caster.combat.start(attack, building.global_position + Vector3.UP * 2.0, null, 0.0)
				building.take_damage(attack.damage * Combat.multiplier_against(attack, building.unit_types()), attack.damage_type, caster)
			else:
				if caster.global_position.distance_to(target.global_position) > reach + RANGE_SLACK:
					return "out of range"
				caster.combat.cooldown = 0.0
				caster.combat.melee_cooldown = 0.0
				caster.combat.cancel()
				if not caster.combat.start(attack, target.chest_position(), target, 0.0):
					return "busy"
				if attack.area > 0.0:
					_area_hit(caster, attack, target)
				if seconds > 0.0 and str(power.get("rollover", "")).to_lower().contains("critical"):
					caster.critical_until = Time.get_ticks_msec() / 1000.0 + seconds
		ESCAPE:
			var home: Building = world._home_of(caster.player) if world and world.has_method("_home_of") else null
			if home == null:
				return "no Town Center to return to"
			caster.combat.cancel()
			if caster.controller is AIController:
				(caster.controller as AIController).command(Command.hold())
			caster.global_position = home.global_position + home.global_basis.z * (home.radius + ESCAPE_RING)
		STUN:
			var radius := Techs._number(power.get("radius", 0.0)) * GameConfig.AOE3_UNIT_SCALE
			var stunned := 0
			for node in get_tree().get_nodes_in_group("units"):
				var other := node as Unit
				if other and other.is_targetable() and GameConfig.is_enemy(caster.player, other.player) and fits_target(ability, other):
					var close := other == target if radius <= 0.0 else other.global_position.distance_to(caster.global_position) <= radius + RANGE_SLACK
					if close:
						other.stun(maxf(seconds, STUN_FALLBACK) if radius <= 0.0 else seconds)
						stunned += 1
			if stunned == 0:
				return "nothing in reach"
		CONVERT_ACTION:
			if caster.global_position.distance_to(target.global_position) > Techs._number(power.get("radius", 5.0)) * GameConfig.AOE3_UNIT_SCALE + RANGE_SLACK * 4.0:
				return "out of range"
			_convert(target, caster.player)
		AREA_HEAL:
			_active.append({"player": caster.player, "type": AREA_HEAL, "left": seconds, "power": power, "healed": {}, "caster": caster,
				"radius": Techs._number(power.get("radius", 10.0)) * GameConfig.AOE3_UNIT_SCALE})
		REVEAL:
			var created := str(power.get("createunit", ""))
			var sight := Techs._number(Techs.proto(caster.player, created).get("los", 0.0)) * GameConfig.AOE3_UNIT_SCALE
			var follow := str(power.get("alwaysaddtoplayer", "")) == "1"
			revealers.append({"player": caster.player, "point": caster.global_position if follow or point == Vector3.INF else point,
				"follow": caster if follow else null, "radius": sight if sight > 0.0 else FALLBACK_REVEAL, "left": seconds})
	_ready_at[_key(caster, power_name)] = clock + float(ability["rof"])
	return ""


func _building_target(caster: Unit, ability: Dictionary, point: Vector3) -> Building:
	var wanted := str(ability["power"].get("abstractattacktargettype", ANY_TARGET))
	var best: Building = null
	var best_gap := BUILDING_PICK
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building == null or not building.is_targetable() or not GameConfig.is_enemy(caster.player, building.player):
			continue
		if wanted != ANY_TARGET and not wanted.begins_with("LogicalType") and not building.unit_types().has(wanted):
			continue
		var gap := Vector2(building.global_position.x - point.x, building.global_position.z - point.z).length() - building.radius
		if gap < best_gap:
			best_gap = gap
			best = building
	return best


func _area_hit(caster: Unit, attack: Attack, center: Unit) -> void:
	for node: Variant in UnitGrid.near(get_tree(), center.global_position, attack.area):
		var other := node as Unit
		if other == null or other == center or not other.is_targetable() or not GameConfig.is_enemy(caster.player, other.player):
			continue
		if other.global_position.distance_to(center.global_position) <= attack.area:
			var amount := attack.damage * Combat.multiplier(attack, other)
			if attack.damage_cap > 0.0:
				amount = minf(amount, attack.damage_cap)
			other.take_damage(amount, attack.damage_type, caster)


func _action_range(unit: Unit, action_name: String) -> float:
	for entry: Variant in Techs._list(Techs.proto(unit.player, unit.unit_name).get("protoaction", [])):
		if entry is Dictionary and str(entry.get("name", "")) == action_name:
			return Techs._number(entry.get("maxrange", 0.0))
	return 0.0


func _convert(target: Unit, player: int) -> void:
	if world == null or not world.has_method("spawn"):
		return
	var share := target.hp / maxf(target.max_hp, 1.0)
	var replacement: Unit = world.spawn(target.unit_name, target.global_position, world._civ(player), player)
	if replacement:
		replacement.rotation.y = target.rotation.y
		replacement.set_controller(AIController.new())
		replacement.hp = replacement.max_hp * clampf(share, 0.05, 1.0)
	target.queue_free()


func add_revealer(player: int, revealer_name: String, point: Vector3, radius: float) -> void:
	revealers = revealers.filter(func(entry: Dictionary) -> bool: return str(entry.get("name", "")) != revealer_name or revealer_name == "")
	revealers.append({"player": player, "point": point, "follow": null, "radius": radius, "left": INF, "name": revealer_name, "on": true})


func set_revealer_active(revealer_name: String, on: bool) -> void:
	for entry: Dictionary in revealers:
		if str(entry.get("name", "")) == revealer_name:
			entry["on"] = on


func revealed_by(player: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in revealers:
		if int(entry["player"]) == player and bool(entry.get("on", true)):
			found.append(entry)
	return found


func cooldown_fraction(building: Node, ability: Dictionary) -> float:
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
		if (entry["type"] == "GoodFortune" or entry["type"] == AREA_HEAL) and Net.simulates():
			_heal(entry, delta)
	_active = _active.filter(func(entry: Dictionary) -> bool: return float(entry["left"]) > 0.0)
	for entry: Dictionary in revealers:
		entry["left"] = float(entry["left"]) - delta
		var follow: Variant = entry.get("follow")
		if follow is Unit and is_instance_valid(follow):
			entry["point"] = (follow as Unit).global_position
	revealers = revealers.filter(func(entry: Dictionary) -> bool: return float(entry["left"]) > 0.0)


func _heal(entry: Dictionary, delta: float) -> void:
	var power: Dictionary = entry["power"]
	var limit := Techs._number(power.get("hitpointstoheal", 0.0))
	var rate := Techs._number(power.get("rate", 0.0))
	if rate <= 0.0:
		rate = limit / maxf(Techs._number(power.get("activetime", DEFAULT_ACTIVE)), 0.1)
	var healed: Dictionary = entry["healed"]
	var caster: Variant = entry.get("caster")
	var radius := float(entry.get("radius", 0.0))
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.player != int(entry["player"]) or unit.life != Unit.Life.ALIVE or not unit.unit_types.has(HEALED_TYPE) or unit.hp >= unit.max_hp:
			continue
		if radius > 0.0 and caster is Unit and is_instance_valid(caster) and unit.global_position.distance_to((caster as Unit).global_position) > radius:
			continue
		var key := unit.get_instance_id()
		var room := limit - float(healed.get(key, 0.0))
		if room <= 0.0:
			continue
		var amount := minf(minf(rate * delta, room), unit.max_hp - unit.hp)
		unit.hp += amount
		healed[key] = float(healed.get(key, 0.0)) + amount
