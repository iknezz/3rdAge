class_name Hud
extends CanvasLayer

const HELP_DIRECT := "WASD move · Shift run · left-click attack · right-click aim · 1 musket · 2 sword · V 1st/3rd person · Tab RTS view · C shoulder · wheel zoom · [ ] FOV\nQ (hold) squad orders · F1 follow me · F2 hold here · F3 attack my target · F4 charge · F5 return to work · B build · M music · N next · Esc mouse"
const HELP_RTS := "Tab back to the hero · drag or click to select · Shift adds · right-click move / attack / follow / gather / build · WASD or edges pan · Q/E or middle-drag rotate · wheel zoom · Space hero · M music · N next"
const PORTRAIT_SIZE := 64
const TRACK_TOAST_SECONDS := 5.0
const NOTICE_SECONDS := 6.0
const HIT_MARKER_SECONDS := 0.2
const HIT_COLOR := Color(1.0, 0.3, 0.25)

var session: PlayerSession = null
var _info: Label
var _crosshair: Label
var _weapon: Label
var _squad: Label
var _radial: RadialMenu
var _resources: Label
var _placing: Label
var _build_row: HBoxContainer
var _build_buttons: Dictionary = {}
var _building_root: PanelContainer
var _building_title: Label
var _building_status: Label
var _building_progress: ProgressBar
var _building_row: HBoxContainer
var _shown_building: Building = null
var _notice: Label
var _notice_tween: Tween = null
var _hit_timer := 0.0
var _bars: HudBars
var _box: Panel
var _selection_root: PanelContainer
var _selection_title: Label
var _selection_row: HBoxContainer
var _track: Label
var _track_tween: Tween = null


func _ready() -> void:
	_bars = HudBars.new()
	add_child(_bars)
	_info = _label(14, Control.PRESET_TOP_LEFT)
	_info.position = Vector2(12, 8)
	_weapon = _label(15, Control.PRESET_BOTTOM_LEFT)
	_weapon.offset_left = 16.0
	_weapon.offset_top = -46.0
	_weapon.offset_bottom = -26.0
	_squad = _label(14, Control.PRESET_BOTTOM_LEFT)
	_squad.offset_left = 16.0
	_squad.offset_top = -92.0
	_squad.offset_bottom = -72.0
	_radial = RadialMenu.new()
	_radial.visible = false
	add_child(_radial)
	_resources = _label(16, Control.PRESET_CENTER_TOP)
	_resources.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_resources.offset_top = 8.0
	_resources.offset_left = -320.0
	_resources.offset_right = 320.0
	_placing = _label(16, Control.PRESET_CENTER_BOTTOM)
	_placing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placing.offset_top = -200.0
	_placing.offset_bottom = -176.0
	_placing.offset_left = -500.0
	_placing.offset_right = 500.0
	_build_building_panel()
	_notice = _label(20, Control.PRESET_CENTER_TOP)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.offset_top = 90.0
	_notice.offset_left = -500.0
	_notice.offset_right = 500.0
	_notice.modulate.a = 0.0
	_crosshair = _label(22, Control.PRESET_CENTER)
	_crosshair.text = "+"
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_box = Panel.new()
	_box.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.9), 1))
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.visible = false
	add_child(_box)
	_build_selection_panel()
	_track = _label(15, Control.PRESET_TOP_RIGHT)
	_track.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_track.offset_left = -420.0
	_track.offset_right = -14.0
	_track.offset_top = 10.0
	_track.modulate.a = 0.0
	Music.track_started.connect(_on_track_started)


func _on_track_started(title: String) -> void:
	_track.text = "♪  " + title
	if _track_tween:
		_track_tween.kill()
	_track.modulate.a = 1.0
	_track_tween = create_tween()
	_track_tween.tween_interval(TRACK_TOAST_SECONDS)
	_track_tween.tween_property(_track, "modulate:a", 0.0, 1.0)


func track(player_session: PlayerSession) -> void:
	session = player_session
	_bars.session = session
	session.rts.selection_changed.connect(_on_selection_changed)
	session.rts.box_changed.connect(_on_box_changed)
	session.notice.connect(show_notice)
	session.hero.combat.hit_landed.connect(_on_hero_hit_landed)
	_radial.squad = session.squad


func show_notice(text: String) -> void:
	_notice.text = text
	if _notice_tween:
		_notice_tween.kill()
	_notice.modulate.a = 1.0
	_notice_tween = create_tween()
	_notice_tween.tween_interval(NOTICE_SECONDS)
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, 1.0)


func _on_hero_hit_landed(_target: Unit, _amount: float) -> void:
	_hit_timer = HIT_MARKER_SECONDS


func _build_selection_panel() -> void:
	_selection_root = PanelContainer.new()
	_selection_root.add_theme_stylebox_override("panel", _style(Color(0.05, 0.06, 0.08, 0.75), Color(0.8, 0.7, 0.4, 0.8), 1, 8))
	_selection_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_selection_root)
	_selection_root.anchor_left = 0.5
	_selection_root.anchor_right = 0.5
	_selection_root.anchor_top = 1.0
	_selection_root.anchor_bottom = 1.0
	_selection_root.offset_bottom = -14.0
	_selection_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_selection_root.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selection_root.add_child(column)
	_selection_title = Label.new()
	_selection_title.add_theme_font_size_override("font_size", 13)
	column.add_child(_selection_title)
	_selection_row = HBoxContainer.new()
	_selection_row.add_theme_constant_override("separation", 10)
	_selection_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_selection_row)
	_build_row = HBoxContainer.new()
	_build_row.add_theme_constant_override("separation", 8)
	column.add_child(_build_row)
	for unit_name: String in GameConfig.BUILDABLE:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(func() -> void: session.placer.begin(unit_name))
		_build_row.add_child(button)
		_build_buttons[unit_name] = button
	_selection_root.visible = false


func _build_building_panel() -> void:
	_building_root = PanelContainer.new()
	_building_root.add_theme_stylebox_override("panel", _style(Color(0.05, 0.06, 0.08, 0.75), Color(0.8, 0.7, 0.4, 0.8), 1, 8))
	add_child(_building_root)
	_building_root.anchor_left = 0.5
	_building_root.anchor_right = 0.5
	_building_root.anchor_top = 1.0
	_building_root.anchor_bottom = 1.0
	_building_root.offset_bottom = -14.0
	_building_root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_building_root.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var column := VBoxContainer.new()
	_building_root.add_child(column)
	_building_title = Label.new()
	_building_title.add_theme_font_size_override("font_size", 15)
	column.add_child(_building_title)
	_building_status = Label.new()
	_building_status.add_theme_font_size_override("font_size", 12)
	column.add_child(_building_status)
	_building_progress = ProgressBar.new()
	_building_progress.custom_minimum_size = Vector2(260, 10)
	_building_progress.show_percentage = false
	column.add_child(_building_progress)
	_building_row = HBoxContainer.new()
	_building_row.add_theme_constant_override("separation", 8)
	column.add_child(_building_row)
	_building_root.visible = false


func _show_building(building: Building) -> void:
	_shown_building = building
	for child in _building_row.get_children():
		child.queue_free()
	if building == null:
		return
	_building_title.text = building.display_name
	for trained_name: String in building.trains:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 12)
		var label := str(AssetCache.unit(trained_name).get("display_name", trained_name))
		button.text = "Train %s (%s)" % [label, Economy.cost_text(building.train_cost(trained_name))]
		button.pressed.connect(func() -> void:
			var problem := building.train(trained_name)
			if problem != "":
				show_notice("Can't train %s: %s" % [label, problem]))
		_building_row.add_child(button)
	if not building.trains.is_empty():
		var cancel := Button.new()
		cancel.focus_mode = Control.FOCUS_NONE
		cancel.add_theme_font_size_override("font_size", 12)
		cancel.text = "Cancel last"
		cancel.pressed.connect(building.cancel_last)
		_building_row.add_child(cancel)


func _building_text(building: Building) -> String:
	var status := "HP %d / %d" % [ceili(building.hp), ceili(building.max_hp)]
	if not building.is_complete():
		return "%s  —  under construction %d %%" % [status, floori(building.percent())]
	if building.pop_cap > 0:
		status += "  —  houses %d" % building.pop_cap
	if not building.queue.is_empty():
		status += "  —  training %s (%d queued)" % [str(AssetCache.unit(building.queue[0]).get("display_name", building.queue[0])), building.queue.size()]
	return status


func _resource_text() -> String:
	var player := session.hero.player
	var parts: Array[String] = []
	for kind: String in Economy.KINDS:
		parts.append("%s %d" % [Economy.LABELS[kind], floori(Economy.amount(player, kind))])
	parts.append("Population %d / %d" % [Economy.population(player), Economy.population_cap(player)])
	return "     ".join(parts)


func _update_economy_panels(rts: bool) -> void:
	_resources.text = _resource_text()
	var placer := session.placer
	_placing.visible = placer.active()
	if placer.active():
		var name_text := str(AssetCache.unit(placer.building_name).get("display_name", placer.building_name))
		var hint := "left-click to place (Shift: more), right-click to cancel" if rts else "left-click to place, right-click to cancel, B for the next building"
		_placing.text = "Placing %s (%s)%s  —  %s" % [name_text, Economy.cost_text(placer.cost()), "" if placer.valid else ": " + placer.reason, hint]
		_placing.add_theme_color_override("font_color", Color.WHITE if placer.valid else Color(1.0, 0.55, 0.5))
	var builders := session.rts.builders()
	_build_row.visible = rts and not builders.is_empty()
	if _build_row.visible:
		for unit_name: String in _build_buttons:
			var button: Button = _build_buttons[unit_name]
			var manifest := AssetCache.unit(unit_name)
			var price := Economy.cost_of(manifest.get("proto", {}))
			button.text = "Build %s (%s)" % [str(manifest.get("display_name", unit_name)), Economy.cost_text(price)]
			button.disabled = not Economy.can_afford(session.hero.player, price)
	var building := session.rts.selected_building if rts else null
	if building != _shown_building:
		_show_building(building)
	_building_root.visible = building != null
	if building:
		_building_status.text = _building_text(building)
		_building_progress.visible = not building.is_complete() or not building.queue.is_empty()
		_building_progress.value = (building.percent() if not building.is_complete() else building.train_fraction() * 100.0)


func _on_box_changed(rect: Rect2, shown: bool) -> void:
	_box.visible = shown
	_box.position = rect.position
	_box.size = rect.size


func _on_selection_changed(units: Array[Unit]) -> void:
	for child in _selection_row.get_children():
		child.queue_free()
	var groups: Dictionary = {}
	var order: Array[String] = []
	for unit in units:
		var key := ("*" if unit.is_hero else "") + unit.unit_name
		if not groups.has(key):
			groups[key] = []
			order.append(key)
		groups[key].append(unit)
	order.sort_custom(func(a: String, b: String) -> bool: return a.begins_with("*") and not b.begins_with("*"))
	for key in order:
		var first: Unit = groups[key][0]
		var entry := VBoxContainer.new()
		entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.texture = first.visual.portrait() if first.visual else null
		picture.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if first.is_hero:
			picture.modulate = Color(1.0, 0.95, 0.8)
		entry.add_child(picture)
		var caption := Label.new()
		var count: int = groups[key].size()
		caption.text = first.display_name() + (" ×%d" % count if count > 1 else "")
		caption.add_theme_font_size_override("font_size", 12)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if first.is_hero:
			caption.add_theme_color_override("font_color", GameConfig.HERO_COLOR)
		entry.add_child(caption)
		_selection_row.add_child(entry)
	_selection_title.text = "%d selected" % units.size()


func _label(size: int, preset: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	return label


func _weapon_text() -> String:
	var hero := session.hero
	var status := "%s  %d / %d" % [hero.display_name(), ceili(hero.hp), ceili(hero.max_hp)]
	match hero.life:
		Unit.Life.KNOCKED_OUT:
			return "%s  —  knocked out, up in %d s" % [status, ceili(hero.life_timer)]
		Unit.Life.RECOVERING:
			return "%s  —  getting up" % status
	var attack := hero.combat.current()
	if attack == null:
		return status
	if attack.ranged:
		var state := "reloading %.1f s" % hero.combat.cooldown if hero.combat.reloading() else ("firing" if hero.combat.busy > 0.0 else "loaded")
		return "%s  —  Musket (%s)  %d dmg" % [status, state, roundi(attack.damage)]
	return "%s  —  Sword  %d dmg" % [status, roundi(attack.damage)]


func _style(background: Color, border: Color, width: int, padding := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_content_margin_all(padding)
	style.set_corner_radius_all(3 if padding > 0 else 0)
	return style


func _process(delta: float) -> void:
	if session == null:
		return
	var rig := session.rig
	var rts := session.in_rts()
	_hit_timer = maxf(0.0, _hit_timer - delta)
	_crosshair.text = "×" if _hit_timer > 0.0 else "+"
	_crosshair.add_theme_color_override("font_color", HIT_COLOR if _hit_timer > 0.0 else Color.WHITE)
	_weapon.text = _weapon_text()
	_squad.visible = not rts
	_squad.text = session.squad.status_text() if not rts else ""
	_radial.visible = session.squad.menu_open and not rts
	_update_economy_panels(rts)
	if _radial.visible:
		_radial.queue_redraw()
	_crosshair.visible = not rts and not session.squad.menu_open
	_selection_root.visible = rts and not session.rts.selected.is_empty()
	var view := "RTS view" if rts else ("1st person" if rig.mode == CameraRig.Mode.FIRST_PERSON else "3rd person")
	var extra := ""
	match rig.mode:
		CameraRig.Mode.FIRST_PERSON:
			extra = "  FOV %d" % GameConfig.first_person_fov
		CameraRig.Mode.THIRD_PERSON:
			extra = "  distance %.1f m" % rig.distance
		CameraRig.Mode.RTS:
			extra = "  height %d m" % rig.rts_height
	_info.text = "%s%s  |  %d fps  |  hero %.1f m/s\n%s" % [view, extra, Engine.get_frames_per_second(), session.hero.horizontal_speed(), HELP_RTS if rts else HELP_DIRECT]
