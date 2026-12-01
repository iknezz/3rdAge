extends Node

signal changed

const FILE := "user://factions.json"
const FLAG_DIR := "user://factions"
const PREFIX := "faction_"
const STARTER_FLAG := "res://art/factions/golden_compass.png"
const STARTER := {"id": "faction_golden_compass", "name": "The Golden Compass", "civs": ["Russians", "Ottomans"]}
const NAME_LIMIT := 32
const FLAG_SIZE := Vector2i(256, 192)
const BADGE_SIDE := 128
const BADGE_HEIGHT := 96
const BADGE_EDGE := Color(0.05, 0.03, 0.02)
const BADGE_STATES := {"normal": 1.0, "high": 1.22, "click": 0.72}
const ROW_GAP := 0.7
const DECK_SIZE := 20
const ART_FLAG := "art/ui/ingame/flag_%s_large_normal"

var _saved: Array[Dictionary] = []
var _adopted: Dictionary = {}
var _loaded := false
var _cache: Dictionary = {}
var _badges: Dictionary = {}
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.randomize()


func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_saved.clear()
	var seeded := false
	if FileAccess.file_exists(FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if parsed is Dictionary:
			seeded = bool(parsed.get("seeded", false))
			for item: Variant in parsed.get("factions", []):
				if item is Dictionary and valid(item):
					_saved.append(_clean(item))
	if not seeded:
		_seed()


func _seed() -> void:
	if entry(str(STARTER["id"])).is_empty():
		var item := _clean(STARTER)
		_saved.push_front(item)
		var source: Variant = load(STARTER_FLAG) if ResourceLoader.exists(STARTER_FLAG) else null
		if source is Texture2D:
			_store_flag(item, (source as Texture2D).get_image())
	save()


func valid(item: Dictionary) -> bool:
	var civs: Variant = item.get("civs", [])
	if not str(item.get("id", "")).to_lower().begins_with(PREFIX) or str(item.get("name", "")).strip_edges() == "":
		return false
	if not civs is Array or (civs as Array).size() != 2:
		return false
	var first := builtin(str(civs[0]))
	var second := builtin(str(civs[1]))
	return first != "" and second != "" and first != second


static func builtin(text: String) -> String:
	for civ: String in MatchSetup.CIVS:
		if civ.to_lower() == text.to_lower() or MatchSetup.civ_label(civ).to_lower() == text.to_lower():
			return civ
	return ""


func _clean(item: Dictionary) -> Dictionary:
	var civs: Array = []
	for civ: Variant in item.get("civs", []):
		civs.append(builtin(str(civ)))
	return {"id": str(item["id"]).to_lower(), "name": str(item["name"]).strip_edges().left(NAME_LIMIT), "civs": civs, "flag": str(item.get("flag", ""))}


func save() -> void:
	DirAccess.make_dir_recursive_absolute(FLAG_DIR)
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"seeded": true, "factions": _saved}, "\t"))
	forget()
	changed.emit()


func forget() -> void:
	_cache.clear()
	_badges.clear()


func list() -> Array[Dictionary]:
	_load()
	return _saved


func ids() -> Array[String]:
	var result: Array[String] = []
	for item in list():
		result.append(str(item["id"]))
	return result


func entry(civ: String) -> Dictionary:
	var key := civ.to_lower()
	if not key.begins_with(PREFIX):
		return {}
	_load()
	for item in _saved:
		if str(item["id"]) == key:
			return item
	return _adopted.get(key, {})


func is_faction(civ: String) -> bool:
	return not entry(civ).is_empty()


func label(civ: String) -> String:
	return str(entry(civ).get("name", civ))


func members(civ: String) -> Array[String]:
	var result: Array[String] = []
	var item := entry(civ)
	if item.is_empty():
		result.append(civ.to_lower())
		return result
	for member: Variant in item.get("civs", []):
		result.append(str(member).to_lower())
	return result


func lead(civ: String) -> String:
	return members(civ)[0]


func member_labels(civ: String) -> String:
	var names: Array[String] = []
	for member: Variant in entry(civ).get("civs", []):
		names.append(MatchSetup.civ_label(str(member)))
	return " + ".join(names)


func create(faction_name: String, civs: Array, flag: Image) -> String:
	_load()
	var id := "%s%d_%d" % [PREFIX, int(Time.get_unix_time_from_system()), _random.randi() % 100000]
	var item := _clean({"id": id, "name": faction_name, "civs": civs})
	_saved.append(item)
	if flag:
		_store_flag(item, flag)
	save()
	return id


func update(id: String, faction_name: String, civs: Array, flag: Image) -> void:
	var item := entry(id)
	if item.is_empty() or not _saved.has(item):
		return
	var cleaned := _clean({"id": id, "name": faction_name, "civs": civs, "flag": item.get("flag", "")})
	for key: String in cleaned:
		item[key] = cleaned[key]
	if flag:
		_store_flag(item, flag)
	save()


func remove(id: String) -> void:
	var item := entry(id)
	if item.is_empty() or not _saved.has(item):
		return
	var fallback := str((item["civs"] as Array)[0])
	_saved.erase(item)
	var path := str(item.get("flag", ""))
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	if str(HomeCity.career.get("nation", "")).to_lower() == id.to_lower():
		HomeCity.career["nation"] = fallback
		HomeCity.save_career()
	for slot in MatchSetup.slots:
		if str(slot.get("civ", "")).to_lower() == id.to_lower():
			slot["civ"] = fallback
			slot.erase("faction")
	save()
	MatchSetup.changed.emit()


func _store_flag(item: Dictionary, flag: Image) -> void:
	var image := fit_flag(flag)
	var path := FLAG_DIR.path_join(str(item["id"]) + ".png")
	DirAccess.make_dir_recursive_absolute(FLAG_DIR)
	if image.save_png(path) == OK:
		item["flag"] = path
	_badges.clear()


static func fit_flag(source: Image) -> Image:
	var image := source.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	var used := image.get_used_rect()
	if used.has_area() and used.size != image.get_size():
		image = image.get_region(used)
	var factor := minf(float(FLAG_SIZE.x) / image.get_width(), float(FLAG_SIZE.y) / image.get_height())
	var size := Vector2i(maxi(roundi(image.get_width() * factor), 1), maxi(roundi(image.get_height() * factor), 1))
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	return image


static func load_flag_file(path: String) -> Image:
	var image := Image.load_from_file(path)
	return fit_flag(image) if image and not image.is_empty() else null


func flag_image(civ: String) -> Image:
	var item := entry(civ)
	if item.is_empty():
		return null
	var key := "%s|image" % civ.to_lower()
	if _badges.has(key):
		return _badges[key]
	var result: Image = null
	if item.get("png") is PackedByteArray and not (item["png"] as PackedByteArray).is_empty():
		var image := Image.new()
		if image.load_png_from_buffer(item["png"]) == OK:
			result = image
	var path := str(item.get("flag", ""))
	if result == null and path != "" and FileAccess.file_exists(path):
		var stored := Image.load_from_file(path)
		if stored and not stored.is_empty():
			result = stored
	if result == null:
		result = blended_flag(item.get("civs", []))
	_badges[key] = result
	return result


static func blended_flag(civs: Array) -> Image:
	var halves: Array[Image] = []
	for civ: Variant in civs.slice(0, 2):
		var key := str(civ).to_lower().trim_prefix("xp")
		var source := UiArt.texture(ART_FLAG % key)
		if source == null:
			source = UiArt.texture(ART_FLAG % key.trim_suffix("s"))
		var image: Image = null
		if source:
			image = source.get_image()
			if image.is_compressed():
				image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			var used := image.get_used_rect()
			if used.has_area():
				image = image.get_region(used.grow(-3))
			image.resize(FLAG_SIZE.x, FLAG_SIZE.y, Image.INTERPOLATE_LANCZOS)
		else:
			image = Image.create(FLAG_SIZE.x, FLAG_SIZE.y, false, Image.FORMAT_RGBA8)
			image.fill(MatchSetup.COLORS[halves.size()])
		halves.append(image)
	if halves.size() < 2:
		return halves[0] if not halves.is_empty() else null
	var result := halves[0].duplicate() as Image
	for y in FLAG_SIZE.y:
		var edge := FLAG_SIZE.x - int(float(y) / FLAG_SIZE.y * FLAG_SIZE.x)
		for x in range(edge, FLAG_SIZE.x):
			result.set_pixel(x, y, halves[1].get_pixel(x, y))
	return result


func badge(civ: String, state := "normal") -> Texture2D:
	var key := "%s|%s" % [civ.to_lower(), state]
	if _badges.has(key):
		return _badges[key]
	var flag := flag_image(civ)
	if flag == null:
		return null
	var canvas := Image.create(BADGE_SIDE, BADGE_SIDE, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	canvas.fill_rect(Rect2i(0, 0, BADGE_SIDE, BADGE_HEIGHT), BADGE_EDGE)
	var inner := Vector2i(BADGE_SIDE - 6, BADGE_HEIGHT - 6)
	var art := flag.duplicate() as Image
	art.convert(Image.FORMAT_RGBA8)
	var factor := minf(float(inner.x) / art.get_width(), float(inner.y) / art.get_height())
	art.resize(maxi(roundi(art.get_width() * factor), 1), maxi(roundi(art.get_height() * factor), 1), Image.INTERPOLATE_LANCZOS)
	var shade := float(BADGE_STATES.get(state, 1.0))
	if shade != 1.0:
		for y in art.get_height():
			for x in art.get_width():
				var pixel := art.get_pixel(x, y)
				art.set_pixel(x, y, Color(minf(pixel.r * shade, 1.0), minf(pixel.g * shade, 1.0), minf(pixel.b * shade, 1.0), pixel.a))
	var at := Vector2i((BADGE_SIDE - art.get_width()) / 2, (BADGE_HEIGHT - art.get_height()) / 2)
	canvas.blend_rect(art, Rect2i(Vector2i.ZERO, art.get_size()), at)
	var texture := ImageTexture.create_from_image(canvas)
	_badges[key] = texture
	return texture


func icon(civ: String, size: Vector2i) -> Texture2D:
	var key := "%s|icon|%d|%d" % [civ.to_lower(), size.x, size.y]
	if _badges.has(key):
		return _badges[key]
	var flag := flag_image(civ)
	if flag == null:
		return null
	var art := flag.duplicate() as Image
	art.convert(Image.FORMAT_RGBA8)
	art.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var texture := ImageTexture.create_from_image(art)
	_badges[key] = texture
	return texture


func export(civ: String) -> Dictionary:
	var item := entry(civ)
	if item.is_empty():
		return {}
	var flag := flag_image(civ)
	return {"id": str(item["id"]), "name": str(item["name"]), "civs": (item["civs"] as Array).duplicate(), "png": flag.save_png_to_buffer() if flag else PackedByteArray()}


func adopt(data: Variant) -> void:
	if not data is Dictionary or not valid(data):
		return
	var id := str(data["id"]).to_lower()
	_load()
	for item in _saved:
		if str(item["id"]) == id:
			return
	var known: Dictionary = _adopted.get(id, {})
	var item := _clean(data)
	item["png"] = data.get("png") if data.get("png") is PackedByteArray else PackedByteArray()
	if known.get("name") == item["name"] and known.get("civs") == item["civs"] and (known.get("png") as Variant) == item["png"]:
		return
	_adopted[id] = item
	forget()


func member_entry(member: String) -> Dictionary:
	var key := "member|" + member.to_lower()
	if _cache.has(key):
		return _cache[key]
	var result: Dictionary = (AssetCache.manifest.get("civs", {}).get(member.to_lower(), {}) as Dictionary).duplicate(true)
	var units: Array = result.get("units", [])
	var listed := {}
	for item: Variant in units:
		if item is Dictionary:
			listed[str(item.get("name", "")).to_lower()] = true
	var rules := Techs.civ_rules_of(member.to_lower())
	var villagers: Array = []
	for name: Variant in rules.get("town_starting_units", []):
		if Economy.VILLAGERS.has(str(name)) and not listed.has(str(name).to_lower()):
			listed[str(name).to_lower()] = true
			villagers.append({"name": str(name), "age": 0})
	result["units"] = villagers + units
	_cache[key] = result
	return result


func owners(civ: String, unit_name: String) -> Array[String]:
	var result: Array[String] = []
	var wanted := unit_name.to_lower()
	for member in members(civ):
		var data := member_entry(member)
		for item: Variant in data.get("buildings", []) + data.get("units", []):
			if item is Dictionary and str(item.get("name", "")).to_lower() == wanted:
				result.append(member)
				break
	return result


func visual_civ(civ: String, unit_name: String, salt: int) -> String:
	if not is_faction(civ):
		return civ
	var choices := owners(civ, unit_name)
	if choices.is_empty():
		choices = members(civ)
	return choices[posmod(salt, choices.size())]


func resolve(selectors: Dictionary, unit_name: String, salt := -1) -> Dictionary:
	var civ := str(selectors.get("Civ", ""))
	if not is_faction(civ):
		return selectors
	var result := selectors.duplicate()
	result["Civ"] = visual_civ(civ, unit_name, salt if salt >= 0 else _random.randi())
	return result


func culture(civ: String) -> String:
	return str(AssetCache.manifest.get("cultures", {}).get(lead(civ), ""))


func civ_entry(civ: String) -> Dictionary:
	var key := "entry|" + civ.to_lower()
	if _cache.has(key):
		return _cache[key]
	var result := {"buildings": [], "units": [], "walls": []}
	for part: String in ["buildings", "units"]:
		var seen := {}
		for member in members(civ):
			for item: Variant in member_entry(member).get(part, []):
				if not item is Dictionary:
					continue
				var name := str(item.get("name", "")).to_lower()
				if seen.has(name):
					var kept: Dictionary = seen[name]
					kept["age"] = mini(int(kept.get("age", 0)), int(item.get("age", 0)))
					continue
				var copy := (item as Dictionary).duplicate()
				seen[name] = copy
				(result[part] as Array).append(copy)
	for member in members(civ):
		for wall: Variant in member_entry(member).get("walls", []):
			if not (result["walls"] as Array).has(wall):
				(result["walls"] as Array).append(wall)
	_cache[key] = result
	return result


func civ_rules(civ: String) -> Dictionary:
	var key := "rules|" + civ.to_lower()
	if _cache.has(key):
		return _cache[key]
	var parts := members(civ)
	var result: Dictionary = Techs.civ_rules_of(parts[0]).duplicate(true)
	var guarded := {}
	var lead_entry := member_entry(parts[0])
	for item: Variant in lead_entry.get("buildings", []) + lead_entry.get("units", []):
		if item is Dictionary:
			guarded[str(item.get("name", "")).to_lower()] = true
	var partners: Array = []
	for member in parts.slice(1):
		var rules := Techs.civ_rules_of(member)
		partners.append((rules.get("age_techs", []) as Array).duplicate())
		_merge_list(result, "blocktrain", rules, func(item: Variant) -> String:
			var unit := str((item as Dictionary).get("unit", "")).to_lower()
			return "" if guarded.has(unit) else "%s|%s" % [str((item as Dictionary).get("building", "")).to_lower(), unit])
		_merge_list(result, "starting_units", rules, func(item: Variant) -> String: return str(item).to_lower())
		_merge_list(result, "unit_regen", rules, func(item: Variant) -> String: return str((item as Dictionary).get("type", "")).to_lower())
		_merge_list(result, "armies", rules, func(item: Variant) -> String: return str((item as Dictionary).get("army", "")).to_lower())
	result["partner_age_techs"] = partners
	result["guarded"] = guarded
	result["name"] = label(civ)
	_cache[key] = result
	return result


static func _merge_list(target: Dictionary, field: String, source: Dictionary, key_of: Callable) -> void:
	var merged: Array = (target.get(field, []) as Array).duplicate(true)
	var seen := {}
	for item: Variant in merged:
		seen[key_of.call(item)] = true
	for item: Variant in source.get(field, []):
		var item_key: String = key_of.call(item)
		if item_key == "" or seen.has(item_key):
			continue
		seen[item_key] = true
		merged.append(item.duplicate(true) if item is Dictionary or item is Array else item)
	target[field] = merged


func home_city(civ: String) -> Dictionary:
	var key := "home|" + civ.to_lower()
	if _cache.has(key):
		return _cache[key]
	var parts := members(civ)
	var lead_data := HomeCity.civ_data(parts[0])
	var result := {"source": str(lead_data.get("source", "")), "city_name": label(civ), "hero_name": str(lead_data.get("hero_name", "Explorer")),
		"scene": lead_data.get("scene", {}), "cards": [], "buildings": [], "decks": []}
	var known := {}
	for member in parts:
		for card: Variant in HomeCity.civ_data(member).get("cards", []):
			if card is Dictionary and not known.has(str(card.get("tech", "")).to_lower()):
				known[str(card["tech"]).to_lower()] = true
				(result["cards"] as Array).append((card as Dictionary).duplicate())
	var placed := {}
	var merged: Array = []
	var by_name := {}
	for member in parts:
		for building: Variant in HomeCity.civ_data(member).get("buildings", []):
			if not building is Dictionary:
				continue
			var spots: Array = []
			for spot: Variant in building.get("cards", []):
				if not spot is Dictionary:
					continue
				var tech := str((spot as Dictionary).get("tech", "")).to_lower()
				if known.has(tech) and not placed.has(tech):
					spots.append((spot as Dictionary).duplicate())
			var name := str(building.get("name", ""))
			if by_name.has(name):
				var target: Dictionary = by_name[name]
				(target["cards"] as Array).append_array(spots)
				for tech: Variant in building.get("starting", []):
					if not (target["starting"] as Array).has(tech):
						(target["starting"] as Array).append(tech)
			else:
				var copy := (building as Dictionary).duplicate(true)
				copy["cards"] = spots
				copy["starting"] = (building.get("starting", []) as Array).duplicate()
				by_name[name] = copy
				merged.append(copy)
			for spot: Dictionary in spots:
				placed[str(spot["tech"]).to_lower()] = true
	for building: Dictionary in merged:
		building["cards"] = spread(building["cards"])
	result["buildings"] = merged
	var decks: Array = []
	for member in parts:
		decks.append(HomeCity.default_deck(member))
	result["decks"] = [{"name": "Default", "default": true, "cards": blend_decks(decks)}]
	_cache[key] = result
	return result


static func spread(spots: Array) -> Array:
	var rows := {}
	for spot: Dictionary in spots:
		var row := roundi(float(spot.get("y", 1.0)))
		if not rows.has(row):
			rows[row] = []
		(rows[row] as Array).append(spot)
	var result: Array = []
	for row: int in rows:
		var line: Array = rows[row]
		line.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("x", 0.0)) < float(b.get("x", 0.0)))
		var previous := -INF
		for spot: Dictionary in line:
			var x := maxf(float(spot.get("x", 0.0)), previous + ROW_GAP)
			spot["x"] = snappedf(x, 0.01)
			previous = x
			result.append(spot)
	return result


static func blend_decks(decks: Array) -> Array:
	var result: Array = []
	var index := 0
	var more := true
	while more and result.size() < DECK_SIZE:
		more = false
		for deck: Array in decks:
			if index < deck.size():
				more = true
				var tech := str(deck[index])
				if not result.has(tech) and result.size() < DECK_SIZE:
					result.append(tech)
		index += 1
	return result


func shipment_factor(civ: String, factors: Dictionary) -> float:
	var parts := members(civ)
	var total := 0.0
	for member in parts:
		total += float(factors.get(member, 1.0))
	return total / maxf(parts.size(), 1.0)

