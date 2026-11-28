class_name CampaignBook
extends RefCounted

const SAVE_FILE := "user://campaigns.cfg"
const SECTION := "progress"

static var _data: Dictionary = {}
static var _loaded := false


static func campaigns() -> Array:
	var relative: Variant = AssetCache.manifest.get("campaigns")
	var parsed: Variant = AssetCache.read_json(relative) if relative is String else null
	return parsed.get("campaigns", []) if parsed is Dictionary else []


static func playable(node: Dictionary) -> bool:
	return bool(node.get("converted", false)) and not bool(node.get("cinematic", false))


static func reached(campaign_id: String) -> int:
	_load()
	return int(_data.get(campaign_id, 0))


static func unlocked(campaign: Dictionary, index: int) -> bool:
	var nodes: Array = campaign.get("nodes", [])
	var first := -1
	for position in nodes.size():
		if playable(nodes[position]):
			first = position
			break
	return index <= maxi(reached(str(campaign.get("id", ""))), first)


static func locate(map_id: String) -> Dictionary:
	for campaign: Dictionary in campaigns():
		var nodes: Array = campaign.get("nodes", [])
		for index in nodes.size():
			if str(nodes[index].get("map", "")) == map_id:
				return {"campaign": campaign, "index": index}
	return {}


static func next_playable(campaign: Dictionary, after: int) -> int:
	var nodes: Array = campaign.get("nodes", [])
	for index in range(after + 1, nodes.size()):
		if playable(nodes[index]):
			return index
	return -1


static func complete(map_id: String) -> Dictionary:
	var found := locate(map_id)
	if found.is_empty():
		return {}
	var campaign: Dictionary = found["campaign"]
	var next := next_playable(campaign, int(found["index"]))
	var key := str(campaign.get("id", ""))
	if next >= 0 and next > reached(key):
		_data[key] = next
		_save()
	return campaign.get("nodes", [])[next] if next >= 0 else {}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if file.load(SAVE_FILE) != OK:
		return
	for key: String in file.get_section_keys(SECTION) if file.has_section(SECTION) else []:
		_data[key] = int(file.get_value(SECTION, key, 0))


static func _save() -> void:
	var file := ConfigFile.new()
	for key: String in _data:
		file.set_value(SECTION, key, int(_data[key]))
	file.save(SAVE_FILE)
