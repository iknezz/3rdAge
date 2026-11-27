class_name Console
extends Control

signal menu_requested

const ART := "art/ui/ingame/ingame/ingame_main"
const BASE_SIZE := Vector2(1024, 256)
const BODY_TOP := 50.0
const HEIGHT_SHARE := 0.3
const MIN_SCALE := 0.7
const MAX_SCALE := 1.35
const MINIMAP_RECT := Rect2(14, 86, 252, 164)
const PLATE_X := 287.0
const PLATE_WIDTH := 91.0
const ROWS := [88.0, 141.0, 196.0]
const ROW_HEIGHT := 46.0
const COLUMNS := [382.0, 436.0, 492.0, 544.0, 600.0, 654.0]
const CELL_WIDTH := 50.0
const RESOURCE_X := 752.0
const RESOURCE_Y := 147.0
const RESOURCE_ROW := 21.0
const INFO_RECT := Rect2(830, 64, 186, 186)
const BAR_RECT := Rect2(432, 7, 160, 18)
const PORTRAIT := 64.0
const RESOURCE_KINDS := ["Food", "Wood", "Gold"]
const AGE_ICONS := ["art/ui/ingame/ingame/icon_age_overlay_i", "art/ui/ingame/ingame/icon_age_overlay_i", "art/ui/ingame/ingame/icon_age_overlay_ii",
	"art/ui/ingame/ingame/icon_age_overlay_iii", "art/ui/ingame/ingame/icon_age_overlay_iv"]

var session: PlayerSession = null
var minimap: Minimap = null
var _art: TextureRect = null
var _cells: Array[TextureButton] = []
var _cell_labels: Array[Label] = []
var _resource_labels: Array[Label] = []
var _population: Label = null
var _idle: Label = null
var _clock: Label = null
var _bar: Label = null
var _portrait: TextureRect = null
var _title: Label = null
var _health: ProgressBar = null
var _details: Label = null
var _group_row: HBoxContainer = null
var _grid_key := ""
var _started := 0.0


func setup(player_session: PlayerSession) -> void:
	session = player_session
	_started = Time.get_ticks_msec() / 1000.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = BASE_SIZE
	_art = TextureRect.new()
	_art.texture = UiArt.texture(ART)
	_art.size = BASE_SIZE
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _art.texture == null:
		var fallback := Panel.new()
		fallback.position = Vector2(0, BODY_TOP)
		fallback.size = Vector2(BASE_SIZE.x, BASE_SIZE.y - BODY_TOP)
		fallback.add_theme_stylebox_override("panel", UiArt.panel_box())
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fallback)
	add_child(_art)
	var blocker := Control.new()
	blocker.position = Vector2(0, BODY_TOP)
	blocker.size = Vector2(BASE_SIZE.x, BASE_SIZE.y - BODY_TOP)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(blocker)
	_build_minimap()
	_build_plates()
	_build_grid()
	_build_resources()
	_build_info()
	_bar = _label(Vector2(BAR_RECT.position.x, BAR_RECT.position.y), BAR_RECT.size, 12, HORIZONTAL_ALIGNMENT_CENTER)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var view := get_viewport_rect().size
	var factor := clampf(view.y * HEIGHT_SHARE / BASE_SIZE.y, MIN_SCALE, MAX_SCALE)
	factor = minf(factor, view.x / BASE_SIZE.x)
	scale = Vector2.ONE * factor
	position = Vector2((view.x - BASE_SIZE.x * factor) * 0.5, view.y - BASE_SIZE.y * factor)


func covers(screen: Vector2) -> bool:
	if not visible:
		return false
	var local := (screen - position) / scale
	return local.y >= BODY_TOP and local.x >= 0.0 and local.x <= BASE_SIZE.x


func _build_minimap() -> void:
	var extent := WorldMap.size()
	var fit := MINIMAP_RECT.size
	var aspect := extent.x / extent.y
	var area := Vector2(fit.y * aspect, fit.y) if fit.x / fit.y > aspect else Vector2(fit.x, fit.x / aspect)
	minimap = Minimap.new()
	minimap.session = session
	minimap.position = MINIMAP_RECT.position + (fit - area) * 0.5
	minimap.size = area
	minimap.clicked.connect(func(point: Vector3) -> void:
		if session.in_rts():
			session.rig.focus_on(point))
	add_child(minimap)


func _build_plates() -> void:
	_population = _plate(0, "art/ui/ingame/ingame/resource_population")
	_idle = _plate(1, "art/ui/banners/idle_villager")
	_clock = _plate(2, "")
	var idle_button := Button.new()
	idle_button.flat = true
	idle_button.position = Vector2(PLATE_X, ROWS[1])
	idle_button.size = Vector2(PLATE_WIDTH, ROW_HEIGHT)
	idle_button.tooltip_text = "Select an idle settler (click again for the next)"
	idle_button.focus_mode = Control.FOCUS_NONE
	idle_button.pressed.connect(_select_idle)
	add_child(idle_button)


func _plate(row: int, icon_art: String) -> Label:
	var icon := TextureRect.new()
	icon.texture = UiArt.texture(icon_art) if icon_art != "" else null
	icon.position = Vector2(PLATE_X + 4, ROWS[row] + 11)
	icon.size = Vector2(26, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	var offset := 30.0 if icon.texture else 4.0
	return _label(Vector2(PLATE_X + offset, ROWS[row] + 12), Vector2(PLATE_WIDTH - offset - 2, 22), 13, HORIZONTAL_ALIGNMENT_CENTER)


func _build_grid() -> void:
	for row in ROWS.size():
		for column in COLUMNS.size():
			var cell := TextureButton.new()
			cell.position = Vector2(COLUMNS[column], ROWS[row])
			cell.size = Vector2(CELL_WIDTH, ROW_HEIGHT)
			cell.ignore_texture_size = true
			cell.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			cell.focus_mode = Control.FOCUS_NONE
			cell.visible = false
			cell.mouse_entered.connect(func() -> void: cell.self_modulate = Color(1.25, 1.2, 1.0))
			cell.mouse_exited.connect(func() -> void: cell.self_modulate = Color.WHITE)
			add_child(cell)
			var caption := Label.new()
			caption.position = Vector2(0, ROW_HEIGHT - 16)
			caption.size = Vector2(CELL_WIDTH, 14)
			caption.add_theme_font_size_override("font_size", 10)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(caption)
			_cells.append(cell)
			_cell_labels.append(caption)


func _build_resources() -> void:
	for index in RESOURCE_KINDS.size():
		_resource_labels.append(_label(Vector2(RESOURCE_X, RESOURCE_Y + index * RESOURCE_ROW + 1), Vector2(56, RESOURCE_ROW - 2), 14, HORIZONTAL_ALIGNMENT_LEFT))


func _build_info() -> void:
	_portrait = TextureRect.new()
	_portrait.position = INFO_RECT.position
	_portrait.size = Vector2(PORTRAIT, PORTRAIT)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait)
	_title = _label(INFO_RECT.position + Vector2(PORTRAIT + 6, 2), Vector2(INFO_RECT.size.x - PORTRAIT - 6, 40), 14, HORIZONTAL_ALIGNMENT_LEFT)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_color_override("font_color", UiArt.GOLD)
	_health = ProgressBar.new()
	_health.position = INFO_RECT.position + Vector2(PORTRAIT + 6, 44)
	_health.size = Vector2(INFO_RECT.size.x - PORTRAIT - 8, 10)
	_health.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.25, 0.75, 0.2)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.05, 0.03)
	_health.add_theme_stylebox_override("fill", fill)
	_health.add_theme_stylebox_override("background", back)
	_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_health)
	_details = _label(INFO_RECT.position + Vector2(0, PORTRAIT + 6), Vector2(INFO_RECT.size.x, 60), 12, HORIZONTAL_ALIGNMENT_LEFT)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_group_row = HBoxContainer.new()
	_group_row.position = INFO_RECT.position + Vector2(0, INFO_RECT.size.y - 40)
	_group_row.size = Vector2(INFO_RECT.size.x, 38)
	_group_row.add_theme_constant_override("separation", 3)
	_group_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_group_row)


func _label(at: Vector2, area: Vector2, font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.position = at
	label.size = area
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", UiArt.PARCHMENT)
	label.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _process(_delta: float) -> void:
	if session == null or not visible:
		return
	var player := session.hero.player
	for index in RESOURCE_KINDS.size():
		_resource_labels[index].text = str(floori(Economy.amount(player, RESOURCE_KINDS[index])))
	_population.text = "%d/%d" % [Economy.population(player), Economy.population_cap(player)]
	_idle.text = str(_idle_settlers().size())
	var seconds := int(Time.get_ticks_msec() / 1000.0 - _started)
	_clock.text = "%d:%02d" % [seconds / 60, seconds % 60]
	var progress := Economy.age_progress(player)
	var sky: SkyCycle = get_tree().current_scene.get("sky") if get_tree().current_scene else null
	var clock := "  -  %s %s" % [sky.clock_text(), sky.weather_name()] if sky else ""
	if progress < 0.0:
		_bar.text = "%s  -  %s%s" % [Economy.age_name(player), MatchSetup.map_title(MatchSetup.map_id), clock]
	else:
		_bar.text = "Advancing to the %s  %d %%" % [Economy.AGE_NAMES[Economy.age(player) + 1], floori(progress * 100.0)]
	_update_grid()
	_update_info()


func _update_grid() -> void:
	var entries: Array[Dictionary] = []
	var building := session.rts.selected_building
	var player := session.hero.player
	if building and building.player == player and building.is_complete():
		for trained: String in building.trains:
			var price := building.train_cost(trained)
			entries.append({"unit": trained, "cost": price, "locked": Economy.age_problem(player, trained), "action": func() -> void:
				var problem := building.train(trained)
				if problem != "":
					session.notice.emit("Can't train %s: %s" % [_display(trained), problem])})
		if building.unit_name == "TownCenter" and Economy.age(player) + 1 < Economy.AGE_NAMES.size():
			var next := Economy.age(player) + 1
			entries.append({"age": next, "cost": Economy.next_age_cost(player), "action": func() -> void:
				var problem := Economy.start_age_up(player)
				if problem != "":
					session.notice.emit("Can't advance: %s" % problem)})
		if not building.queue.is_empty():
			entries.append({"label": "Cancel", "action": building.cancel_last})
	elif not session.rts.builders().is_empty():
		for unit_name in Economy.buildings_for(player):
			var price := Economy.cost_of(AssetCache.unit(unit_name).get("proto", {}))
			entries.append({"unit": unit_name, "cost": price, "locked": Economy.age_problem(player, unit_name), "action": func() -> void:
				var problem := Economy.age_problem(player, unit_name)
				if problem != "":
					session.notice.emit("Can't build %s: %s" % [_display(unit_name), problem])
				else:
					session.placer.begin(unit_name)})
	var key := ",".join(entries.map(func(entry: Dictionary) -> String: return str(entry.get("unit", entry.get("label", entry.get("age", ""))))))
	key += ":%d" % (building.get_instance_id() if building else 0)
	if key != _grid_key:
		_grid_key = key
		for index in _cells.size():
			var cell := _cells[index]
			for connection in cell.pressed.get_connections():
				cell.pressed.disconnect(connection["callable"])
			cell.visible = index < entries.size()
			if not cell.visible:
				continue
			var entry := entries[index]
			var unit_name := str(entry.get("unit", ""))
			if entry.has("age"):
				var age_art: String = AGE_ICONS[clampi(int(entry["age"]), 0, AGE_ICONS.size() - 1)]
				cell.texture_normal = UiArt.texture(age_art) if UiArt.texture(age_art) else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "Age %s" % Economy.AGE_NUMERALS[int(entry["age"])]
				cell.tooltip_text = "Advance to the %s\n%s, %d s" % [Economy.AGE_NAMES[int(entry["age"])], Economy.cost_text(entry["cost"]), roundi(Economy.AGE_UP_SECONDS[int(entry["age"])])]
			else:
				cell.texture_normal = _icon(unit_name) if unit_name != "" else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if unit_name != "" else str(entry.get("label", ""))
				cell.tooltip_text = ("%s\n%s" % [_display(unit_name), Economy.cost_text(entry["cost"])]) if unit_name != "" else str(entry.get("label", ""))
				if str(entry.get("locked", "")) != "":
					cell.tooltip_text += "\n" + str(entry["locked"]).capitalize()
					_cell_labels[index].text = Economy.AGE_NUMERALS[Economy.required_age(unit_name)]
			cell.pressed.connect(entry["action"])
	for index in mini(entries.size(), _cells.size()):
		var entry := entries[index]
		if str(entry.get("locked", "")) != "":
			_cells[index].modulate = Color(0.3, 0.28, 0.28)
		elif entry.has("age") and Economy.age_progress(session.hero.player) >= 0.0:
			_cells[index].modulate = Color(0.6, 0.6, 0.45)
			_cell_labels[index].text = "%d %%" % floori(Economy.age_progress(session.hero.player) * 100.0)
		elif entry.has("cost"):
			_cells[index].modulate = Color.WHITE if Economy.can_afford(session.hero.player, entry["cost"]) else Color(0.45, 0.4, 0.4)


func _update_info() -> void:
	var building := session.rts.selected_building
	var units := session.rts.selected
	if not session.in_rts():
		units = [session.hero]
		building = null
	var show := building != null or not units.is_empty()
	for node: Control in [_portrait, _title, _health, _details, _group_row]:
		node.visible = show
	if not show:
		return
	if building:
		_portrait.texture = _picture(building.unit_name)
		_title.text = building.display_name
		_health.value = building.hp / maxf(building.max_hp, 1.0) * 100.0
		var text := "HP %d / %d" % [ceili(building.hp), ceili(building.max_hp)]
		if not building.is_complete():
			text += "\nBuilding: %d %%" % floori(building.percent())
		elif not building.queue.is_empty():
			text += "\nTraining %s %d %% (%d queued)" % [_display(building.queue[0]), floori(building.train_fraction() * 100.0), building.queue.size()]
		elif building.pop_cap > 0:
			text += "\nHouses %d" % building.pop_cap
		_details.text = text
		_set_groups({})
		return
	var first: Unit = units[0]
	_portrait.texture = first.visual.portrait() if first.visual else null
	var groups := {}
	var total_hp := 0.0
	var total_max := 0.0
	for unit: Unit in units:
		var key := ("*" if unit.is_hero else "") + unit.unit_name
		groups[key] = int(groups.get(key, 0)) + 1
		total_hp += unit.hp
		total_max += unit.max_hp
	_title.text = first.display_name() if units.size() == 1 else "%d units" % units.size()
	_health.value = total_hp / maxf(total_max, 1.0) * 100.0
	_details.text = "HP %d / %d" % [ceili(total_hp), ceili(total_max)]
	if units.size() == 1 and first.combat and first.combat.current():
		_details.text += "\nAttack %d" % roundi(first.combat.current().damage)
	_set_groups(groups if groups.size() > 1 else {})


func _set_groups(groups: Dictionary) -> void:
	var key := str(groups)
	if _group_row.get_meta("key", "") == key:
		return
	_group_row.set_meta("key", key)
	for child in _group_row.get_children():
		child.queue_free()
	for name_key: String in groups:
		var icon := TextureRect.new()
		icon.texture = _icon(name_key.trim_prefix("*"))
		icon.custom_minimum_size = Vector2(30, 30)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.tooltip_text = "%s x%d" % [_display(name_key.trim_prefix("*")), groups[name_key]]
		var count := Label.new()
		count.text = str(groups[name_key])
		count.add_theme_font_size_override("font_size", 10)
		count.position = Vector2(18, 16)
		icon.add_child(count)
		_group_row.add_child(icon)


func _icon(unit_name: String) -> Texture2D:
	var path := str(AssetCache.unit(unit_name).get("ui", {}).get("icon", ""))
	return AssetCache.texture(path) if path != "" else null


func _picture(unit_name: String) -> Texture2D:
	var ui: Dictionary = AssetCache.unit(unit_name).get("ui", {})
	var path := str(ui.get("portrait", ui.get("icon", "")))
	return AssetCache.texture(path) if path != "" else null


func _display(unit_name: String) -> String:
	return str(AssetCache.unit(unit_name).get("display_name", unit_name))


func _idle_settlers() -> Array[Unit]:
	var result: Array[Unit] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.player == session.hero.player and unit.is_alive() and unit.can_gather() and unit.controller is AIController \
				and (unit.controller as AIController).current() == null:
			result.append(unit)
	return result


func _select_idle() -> void:
	var idle := _idle_settlers()
	if idle.is_empty():
		return
	if not session.in_rts():
		session.toggle_rts()
	var pick: Unit = idle[0]
	if session.rts.selected.size() == 1 and idle.has(session.rts.selected[0]):
		pick = idle[(idle.find(session.rts.selected[0]) + 1) % idle.size()]
	session.rts.select([pick])
	session.rig.focus_on(pick.global_position)
