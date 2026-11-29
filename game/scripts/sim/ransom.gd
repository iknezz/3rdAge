class_name Ransom
extends RefCounted

const COIN_PER_AGE := 100.0
const COMMAND_PREFIX := "RansomExplorer"
const ICON_ART := "art/ui/command/ransom_explorer_on"
const DISABLED_ART := "art/ui/command/ransom_explorer_off"
const MONK_PREFIX := "ypmonk"
const SPAWN_LIFT := 0.2
const FALLBACK_KIND := "Explorer"


static func offered_at(unit_name: String) -> bool:
	for entry: Variant in Building._list(AssetCache.unit(unit_name).get("proto", {}).get("command", [])):
		var command := str(entry.get("#text", "")) if entry is Dictionary else str(entry)
		if command.begins_with(COMMAND_PREFIX):
			return true
	return false


static func cost(player: int) -> Dictionary:
	return {"Gold": COIN_PER_AGE * (Economy.age(player) + 1)}


static func downed_hero(tree: SceneTree, player: int) -> Unit:
	for node in tree.get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == player and unit.is_hero and unit.life == Unit.Life.KNOCKED_OUT:
			return unit
	return null


static func is_downed(hero: Unit) -> bool:
	return hero != null and is_instance_valid(hero) and hero.is_hero and hero.life == Unit.Life.KNOCKED_OUT


static func _monk(hero: Unit) -> bool:
	return hero != null and is_instance_valid(hero) and hero.unit_name.to_lower().begins_with(MONK_PREFIX)


static func hero_kind(hero: Unit) -> String:
	return Techs.unit_display(hero.player, hero.unit_name) if hero != null and is_instance_valid(hero) else FALLBACK_KIND


static func verb(hero: Unit) -> String:
	return "reincarnate" if _monk(hero) else "ransom"


static func rollover(hero: Unit) -> String:
	return "%s your %s back to this building." % [verb(hero).capitalize(), hero_kind(hero)]


static func problem(building: Building, hero: Unit) -> String:
	if building == null or not is_instance_valid(building) or building.dying or not building.is_complete() or not offered_at(building.unit_name):
		return "This building cannot %s your %s." % [verb(hero), hero_kind(hero)]
	if not is_downed(hero) or hero.player != building.player:
		return "You have no fallen %s to %s." % [hero_kind(hero), verb(hero)]
	var price := cost(building.player)
	if not Economy.can_afford(building.player, price):
		return "You cannot afford to %s your %s (%s)." % [verb(hero), hero_kind(hero), Economy.cost_text(price)]
	return ""


static func paid_text(hero: Unit, price: Dictionary) -> String:
	var who := hero.display_name() if hero != null and is_instance_valid(hero) else FALLBACK_KIND
	return "%s %s for %s." % ["Reincarnated" if _monk(hero) else "Ransomed", who, Economy.cost_text(price)]


static func request(building: Building, hero: Unit) -> String:
	var reason := problem(building, hero)
	if reason != "":
		return reason
	if Net.is_client():
		Net.request_ransom(building)
		return ""
	return pay(building)


static func pay(building: Building) -> String:
	if building == null or not is_instance_valid(building):
		return problem(null, null)
	var hero := downed_hero(building.get_tree(), building.player)
	var reason := problem(building, hero)
	if reason != "":
		return reason
	Economy.spend(building.player, cost(building.player))
	var ai := hero.controller as AIController
	if ai:
		ai.queue.clear()
	if hero.player == GameConfig.local_player and hero.visual:
		hero.visual.sounds.voice("Ransomed")
	hero.revive()
	hero.hp = hero.max_hp
	hero.life_timer = 0.0
	var spot := building.spawn_point(0)
	hero.global_position = Vector3(spot.x, WorldMap.height(spot.x, spot.z) + SPAWN_LIFT, spot.z)
	hero.velocity = Vector3.ZERO
	var forward := -building.global_basis.z
	forward.y = 0.0
	if forward.length() > 0.01:
		hero.rotation.y = atan2(-forward.x, -forward.z)
	hero.reset_physics_interpolation()
	return ""
