class_name Demolition
extends RefCounted

const COMMAND := "Delete"
const KILL_FACTOR := 100.0
const DAMAGE_TYPE := ""


static func has_command(unit_name: String) -> bool:
	for entry: Variant in Building._list(AssetCache.unit(unit_name).get("proto", {}).get("command", [])):
		if (str(entry.get("#text", "")) if entry is Dictionary else str(entry)) == COMMAND:
			return true
	return false


static func allowed(target: Variant, player: int) -> bool:
	if player <= 0 or not is_instance_valid(target):
		return false
	var building := target as Building
	if building:
		return building.player == player and not building.dying
	var unit := target as Unit
	if unit == null or unit.player != player or unit.is_hero or unit.life == Unit.Life.DEAD:
		return false
	return has_command(unit.unit_name)


static func request(targets: Array, player: int) -> int:
	var chosen: Array[Node3D] = []
	for target: Variant in targets:
		if allowed(target, player) and not chosen.has(target):
			chosen.append(target as Node3D)
	if chosen.is_empty():
		return 0
	if Net.is_client():
		Net.request_delete(chosen)
		return chosen.size()
	for target: Node3D in chosen:
		carry_out(target)
	return chosen.size()


static func carry_out(target: Node3D) -> void:
	if not is_instance_valid(target):
		return
	var building := target as Building
	if building:
		building.demolish()
		return
	var unit := target as Unit
	if unit and unit.life != Unit.Life.DEAD and not unit.is_hero:
		unit.take_damage((unit.hp + 1.0) * KILL_FACTOR, DAMAGE_TYPE, null)
