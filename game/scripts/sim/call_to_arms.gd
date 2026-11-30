extends RefCounted

const NAME_STEM := 5


static func commands_at(building: Building) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if building == null or not is_instance_valid(building) or not building.is_complete():
		return result
	for entry: Variant in Building._list(AssetCache.unit(building.unit_name).get("proto", {}).get("command", [])):
		var tech := Techs._text(entry) if entry is Dictionary else str(entry)
		var data := Techs.entry(tech)
		if data.is_empty() or (data.get("cost", {}) as Dictionary).is_empty() or not Techs.is_active(building.player, tech):
			continue
		var unit_name := unit_for(building.player, tech)
		if unit_name == "":
			continue
		result.append({"tech": Techs.canonical(tech), "unit": unit_name, "count": count_for(building.player, tech, unit_name), "cost": data["cost"]})
	return result


static func unit_for(player: int, tech: String) -> String:
	var text := (Techs.rollover(tech) + " " + Techs.display(tech)).to_lower()
	var fallback := ""
	for rule: Variant in Techs.civ_rules(player).get("unit_regen", []):
		if not rule is Dictionary or float(rule.get("rate", 0.0)) >= 0.0:
			continue
		var unit_name := str(rule.get("type", ""))
		if AssetCache.unit(unit_name).is_empty():
			continue
		if fallback == "":
			fallback = unit_name
		var stem := Techs.unit_display(player, unit_name).to_lower().left(NAME_STEM)
		if stem != "" and text.contains(stem):
			return unit_name
	return fallback


static func count_for(player: int, tech: String, unit_name: String) -> int:
	var price: Dictionary = Techs.entry(tech).get("cost", {})
	var unit_price := Economy.cost_of(Techs.proto(player, unit_name))
	var best := -1
	for kind: String in unit_price:
		var each := float(unit_price[kind])
		if each <= 0.0 or not price.has(kind):
			continue
		var fits := floori(float(price[kind]) / each)
		best = fits if best < 0 else mini(best, fits)
	return maxi(best, 1)


static func problem(building: Building, tech: String) -> String:
	if building == null or not is_instance_valid(building) or building.dying or not building.is_complete():
		return "the building is gone"
	if not Techs.is_active(building.player, tech):
		return "not available"
	var price: Dictionary = Techs.entry(tech).get("cost", {})
	if not Economy.can_afford(building.player, price):
		return "needs " + Economy.missing(building.player, price)
	return ""


static func use(building: Building, tech: String) -> String:
	var reason := problem(building, tech)
	if reason != "":
		return reason
	if Net.is_client():
		Net.request_call_to_arms(building, tech)
		return ""
	return muster(building, tech)


static func muster(building: Building, tech: String) -> String:
	var reason := problem(building, tech)
	if reason != "":
		return reason
	var command := {}
	for entry: Dictionary in commands_at(building):
		if str(entry["tech"]).to_lower() == tech.to_lower():
			command = entry
	if command.is_empty():
		return "not available"
	Economy.spend(building.player, command["cost"])
	var world := building.get_tree().current_scene
	for index in int(command["count"]):
		world.call("_deliver_unit", building.player, str(command["unit"]), building, index)
	return ""


static func done_text(building: Building, tech: String) -> String:
	return "%s: %d %s" % [Techs.display(tech), count_for(building.player, tech, unit_for(building.player, tech)), Techs.unit_display(building.player, unit_for(building.player, tech))]
