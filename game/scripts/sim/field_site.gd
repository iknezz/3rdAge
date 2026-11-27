class_name FieldSite
extends ResourceSite

var building: Building = null


func attach_to(owner_building: Building) -> void:
	building = owner_building
	unit_name = building.unit_name
	display_name = building.display_name
	var proto: Dictionary = AssetCache.unit(unit_name).get("proto", {})
	var resource: Variant = proto.get("initialresource", {})
	if resource is Dictionary:
		kind = str(resource.get("@resourcetype", "Food"))
	initial = INF
	amount = INF
	radius = building.radius
	types.append(str(proto.get("@name", unit_name)))
	var unit_types: Variant = proto.get("unittype", [])
	for entry: Variant in (unit_types if unit_types is Array else [unit_types]):
		types.append(str(entry))
	add_to_group("resources")


func take(want: float) -> float:
	return want if is_available() else 0.0


func is_available() -> bool:
	return is_instance_valid(building) and building.is_targetable() and not building.dying and is_inside_tree()
