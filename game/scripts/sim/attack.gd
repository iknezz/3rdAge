class_name Attack
extends RefCounted

const RANGED_NAMES := ["VolleyRangedAttack", "RangedAttack", "DefendRangedAttack", "StaggerRangedAttack"]
const MELEE_NAMES := ["HandAttack", "VolleyHandAttack", "MeleeHandAttack", "DefendHandAttack"]
const SPECIAL_WORDS := ["building", "sharpshoot", "crackshot", "swashbuckler", "heal", "convert"]
const DEFAULT_HIT_TIME := 0.4
const RANGED_WEAPONS := [["crossbow", "Crossbow"], ["blowgun", "Blowgun"], ["bow", "Bow"], ["rifle", "Rifle"], ["pistol", "Pistol"], ["musket", "Musket"],
	["gun", "Musket"], ["javelin", "Javelin"], ["atlatl", "Atlatl"], ["sling", "Sling"], ["rocket", "Rockets"], ["bomb", "Bombs"]]
const MELEE_WEAPONS := [["naginata", "Naginata"], ["katana", "Katana"], ["sword", "Sword"], ["sabre", "Sabre"], ["club", "Club"], ["tomahawk", "Tomahawk"],
	["axe", "Axe"], ["lance", "Lance"], ["pike", "Pike"], ["spear", "Spear"], ["mace", "Mace"], ["stick", "Staff"], ["staff", "Staff"], ["knife", "Knife"],
	["dagger", "Knife"], ["whip", "Whip"], ["urumi", "Urumi"], ["hammer", "Hammer"], ["flail", "Flail"], ["musket", "Bayonet"], ["gun", "Bayonet"]]
const ARROW_WORD := "arrow"
const GUN_IMPACT := "gun"
const BARE_IMPACT := "melee_no_weapon"
const SWING_TAG := "specificsoundset"

var name := ""
var ranged := false
var damage := 0.0
var damage_type := "Hand"
var reach := 1.5
var rate := 1.5
var anim := ""
var reload_anim := ""
var hit_time := DEFAULT_HIT_TIME
var bonus := {}
var area := 0.0
var outer_distance := 0.0
var outer_factor := 0.0
var projectile := ""
var impact := ""
var proc_chance := 0.0
var proc_kind := ""
var proc_factor := 1.0
var damage_cap := 0.0
var extra_hits: Array[float] = []
var wanted_anim := ""
var wanted_reload := ""


static func weapon_name(manifest: Dictionary, attack: Attack) -> String:
	var held: Array[String] = []
	var anim: Variant = manifest.get("anims", {}).get(attack.anim)
	if anim is Dictionary:
		for spec: Variant in _as_array(anim.get("attach", [])):
			if spec is Dictionary:
				held.append(str(spec.get("attachment", "")).to_lower())
	for pair: Array in (RANGED_WEAPONS if attack.ranged else MELEE_WEAPONS):
		for name: String in held:
			if name.contains(str(pair[0])):
				return str(pair[1])
	if attack.ranged:
		if attack.projectile.to_lower().contains(ARROW_WORD):
			return "Bow"
		return "Musket" if attack.impact.contains(GUN_IMPACT) else "Ranged attack"
	return "Fists" if attack.impact.contains(BARE_IMPACT) else "Melee"


func fires_arrows() -> bool:
	return ranged and projectile.to_lower().contains(ARROW_WORD)


static func copy_stats(target: Attack, source: Attack) -> void:
	if target == null or source == null or target == source:
		return
	target.damage = source.damage
	target.damage_type = source.damage_type
	target.reach = source.reach
	target.rate = source.rate
	target.bonus = source.bonus.duplicate()
	target.area = source.area
	target.outer_distance = source.outer_distance
	target.outer_factor = source.outer_factor
	target.proc_chance = source.proc_chance
	target.proc_kind = source.proc_kind
	target.proc_factor = source.proc_factor
	target.damage_cap = source.damage_cap


static func from_manifest(manifest: Dictionary, want_ranged: bool) -> Attack:
	var tactics: Variant = manifest.get("tactics")
	var data: Dictionary = tactics.get("data", {}) if tactics is Dictionary else {}
	var actions := _as_array(data.get("action", []))
	var proto: Dictionary = manifest.get("proto", {})
	var protos := _as_array(proto.get("protoaction", []))
	var chosen := _choose(actions, want_ranged)
	if chosen.is_empty():
		return null
	return _build(manifest, chosen, protos, want_ranged)


static func named(manifest: Dictionary, action_name: String) -> Attack:
	var tactics: Variant = manifest.get("tactics")
	var data: Dictionary = tactics.get("data", {}) if tactics is Dictionary else {}
	var protos := _as_array(manifest.get("proto", {}).get("protoaction", []))
	for action: Variant in _as_array(data.get("action", [])):
		if action is Dictionary and _text(action.get("name")).to_lower() == action_name.to_lower():
			return _build(manifest, action, protos, false)
	return null


static func _build(manifest: Dictionary, chosen: Dictionary, protos: Array, want_ranged: bool) -> Attack:
	var attack := Attack.new()
	attack.name = _text(chosen.get("name"))
	attack.ranged = want_ranged
	var proto_action: Dictionary = {}
	for entry: Variant in protos:
		if entry is Dictionary and _text(entry.get("name")).to_lower() == attack.name.to_lower():
			proto_action = entry
	attack.damage = _number(proto_action.get("damage", chosen.get("damage")), 10.0)
	attack.damage_type = _text(proto_action.get("damagetype", "Ranged" if want_ranged else "Hand"))
	for entry: Variant in _as_array(proto_action.get("damagebonus", [])):
		if entry is Dictionary and entry.has("@type"):
			attack.bonus[str(entry["@type"])] = _number(entry.get("#text"), 1.0)
	attack.area = _number(proto_action.get("damagearea", chosen.get("damagearea")), 0.0) * GameConfig.AOE3_UNIT_SCALE
	attack.outer_distance = _number(chosen.get("outerdamageareadistance"), 0.0)
	attack.outer_factor = _number(chosen.get("outerdamageareafactor"), 0.0)
	attack.proc_chance = _number(proto_action.get("hitpercent"), 0.0) / 100.0
	attack.proc_kind = _text(proto_action.get("hitpercenttype"))
	attack.proc_factor = _number(proto_action.get("damagemultiplier"), 1.0)
	attack.damage_cap = _number(proto_action.get("damagecap"), 0.0)
	attack.projectile = _text(chosen.get("projectile"))
	attack.impact = _text(chosen.get("impacteffect")).replace("\\", "/").get_file().to_lower()
	var reach_units := _number(proto_action.get("maxrange", chosen.get("maxrange")), 12.0 if want_ranged else 1.75)
	attack.reach = reach_units * GameConfig.AOE3_UNIT_SCALE
	attack.rate = _number(proto_action.get("rof", chosen.get("rof")), 3.0 if want_ranged else 1.5)
	var anims: Dictionary = manifest.get("anims", {})
	attack.wanted_anim = _text(chosen.get("anim"))
	attack.wanted_reload = _text(chosen.get("reloadanim"))
	attack.anim = _anim_name(anims, attack.wanted_anim)
	attack.reload_anim = _anim_name(anims, attack.wanted_reload)
	attack.hit_time = _attack_tag(anims.get(attack.anim, {}))
	if not want_ranged:
		attack.extra_hits = _follow_hits(anims.get(attack.anim, {}), attack.hit_time)
	return attack


static func _choose(actions: Array, want_ranged: bool) -> Dictionary:
	var by_name: Dictionary = {}
	for action: Variant in actions:
		if action is Dictionary:
			by_name[_text(action.get("name")).to_lower()] = action
	for candidate: String in (RANGED_NAMES if want_ranged else MELEE_NAMES):
		if by_name.has(candidate.to_lower()):
			return by_name[candidate.to_lower()]
	var logic := "rangedlogic" if want_ranged else "handlogic"
	for action: Variant in actions:
		if not action is Dictionary or _text(action.get(logic)) != "1":
			continue
		var lowered := _text(action.get("name")).to_lower()
		if SPECIAL_WORDS.all(func(word: String) -> bool: return not lowered.contains(word)):
			return action
	return {}


static func _anim_name(anims: Dictionary, wanted: String) -> String:
	if wanted == "" or anims.has(wanted):
		return wanted
	for key: String in anims:
		if key.to_lower() == wanted.to_lower():
			return key
	return ""


static func _attack_tag(definition: Dictionary) -> float:
	var variants: Array = definition.get("variants", [])
	if variants.is_empty():
		return DEFAULT_HIT_TIME
	for tag: Dictionary in variants[0].get("tags", []):
		if str(tag.get("type", "")).to_lower() == "attack" and tag.get("time") != null:
			return clampf(float(tag["time"]), 0.05, 0.95)
	return DEFAULT_HIT_TIME


func adopt_anims(anims: Dictionary) -> void:
	if anim == "" and wanted_anim != "":
		anim = _anim_name(anims, wanted_anim)
		if anim != "":
			hit_time = _attack_tag(anims.get(anim, {}))
			if not ranged:
				extra_hits = _follow_hits(anims.get(anim, {}), hit_time)
	if reload_anim == "" and wanted_reload != "":
		reload_anim = _anim_name(anims, wanted_reload)


static func _follow_hits(definition: Dictionary, first: float) -> Array[float]:
	var result: Array[float] = []
	var variants: Array = definition.get("variants", [])
	if variants.is_empty():
		return result
	var strikes: Array[float] = []
	var swings: Array[float] = []
	for tag: Dictionary in variants[0].get("tags", []):
		if tag.get("time") == null:
			continue
		var kind := str(tag.get("type", "")).to_lower()
		if kind == "attack":
			strikes.append(float(tag["time"]))
		elif kind == SWING_TAG:
			swings.append(float(tag["time"]))
	strikes.sort()
	swings.sort()
	if strikes.size() > 1:
		for index in range(1, strikes.size()):
			result.append(clampf(strikes[index], 0.05, 0.95))
	elif swings.size() > 1:
		for index in range(1, swings.size()):
			result.append(clampf(first + swings[index] - swings[0], 0.05, 0.95))
	return result


static func _as_array(value: Variant) -> Array:
	if value is Array:
		return value
	return [] if value == null or (value is String and value == "") else [value]


static func _text(value: Variant) -> String:
	if value is Dictionary:
		return str(value.get("#text", ""))
	return "" if value == null else str(value)


static func _number(value: Variant, fallback: float) -> float:
	var text := _text(value)
	return float(text) if text.is_valid_float() else fallback
