class_name OptionsMenu
extends Control

signal closed
signal rebuild_requested(arguments: PackedStringArray)

const WIDTH := 640.0
const HEIGHT := 520.0
const ACTION_LABELS := [
	["move_forward", "Move forward"], ["move_back", "Move back"], ["move_left", "Move left"], ["move_right", "Move right"],
	["run", "Run"], ["weapon_ranged", "Musket"], ["weapon_melee", "Sword"], ["torch", "Throw torches at a building (hold)"], ["board", "Board a ship / go ashore"], ["climb", "Climb a wall post / enter or leave a watchtower"], ["broadside", "Ship: fire a broadside"], ["power_1", "Hero power 1"], ["power_2", "Hero power 2"], ["power_3", "Hero power 3"],
	["power_4", "Hero power 4"], ["power_5", "Hero power 5"], ["power_6", "Hero power 6"], ["toggle_view", "1st / 3rd person"],
	["swap_shoulder", "Swap shoulder"], ["fov_down", "Narrower view (1st person)"], ["fov_up", "Wider view (1st person)"],
	["toggle_rts", "Hero / RTS view"], ["build_menu", "Build menu"], ["home_city", "Home City shipments"], ["squad_menu", "Squad order wheel (hold)"],
	["squad_follow", "Squad: Follow Me"], ["squad_formation", "Squad: Return to Formation"], ["squad_hold", "Squad: Stand your Ground"],
	["squad_charge", "Squad: Charge"], ["squad_return", "Squad: Return to Work"], ["rts_rotate_left", "RTS: rotate left"],
	["rts_rotate_right", "RTS: rotate right"], ["rts_focus_hero", "RTS: jump to the hero"], ["delete_selected", "RTS: delete selected"], ["game_menu", "Game menu"],
	["release_mouse", "Free the mouse"], ["music_mute", "Music on / off"], ["music_next", "Next track"],
]
const FIXED := [["Attack", "Left mouse button"], ["Aim", "Right mouse button (hold)"], ["Look", "Mouse"], ["Camera distance / RTS zoom", "Mouse wheel"]]

var can_rebuild := false
var _name_edit: LineEdit = null
var _capture: Array = []
var _key_buttons := {}


func _ready() -> void:
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	column.add_child(UiArt.title_label("Options", 34))
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_color_override("font_selected_color", UiArt.GOLD)
	tabs.add_theme_color_override("font_unselected_color", UiArt.GOLD_DIM)
	column.add_child(tabs)
	tabs.add_child(_general_tab())
	tabs.add_child(_controls_tab())
	tabs.add_child(_game_data_tab())
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	var defaults := Button.new()
	defaults.text = "Defaults"
	defaults.custom_minimum_size = Vector2(170, 36)
	defaults.pressed.connect(func() -> void: _defaults(tabs.current_tab))
	buttons.add_child(defaults)
	var back := Button.new()
	back.text = "Done"
	back.custom_minimum_size = Vector2(170, 36)
	back.pressed.connect(close)
	buttons.add_child(back)


func _general_tab() -> Control:
	var grid := GridContainer.new()
	grid.name = "General"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	_name_edit = LineEdit.new()
	_name_edit.text = str(Settings.get_value("player_name"))
	_name_edit.max_length = 24
	_name_edit.text_changed.connect(func(text: String) -> void: Settings.set_value("player_name", text if text.strip_edges() != "" else "Explorer"))
	_row(grid, "Player name", _name_edit)
	_row(grid, "Master volume", _slider("master_volume", 0.0, 1.0))
	_row(grid, "Music volume", _slider("music_volume", 0.0, 1.0))
	_row(grid, "Effects volume", _slider("sfx_volume", 0.0, 1.0))
	_row(grid, "Voices volume", _slider("voice_volume", 0.0, 1.0))
	_row(grid, "Mouse sensitivity", _slider("mouse_sensitivity", 0.25, 3.0))
	_row(grid, "Fullscreen", _check("fullscreen"))
	_row(grid, "Vertical sync", _check("vsync"))
	var msaa := OptionButton.new()
	for label: String in Settings.MSAA_NAMES:
		msaa.add_item(label)
	msaa.selected = int(Settings.get_value("msaa"))
	msaa.item_selected.connect(func(index: int) -> void: Settings.set_value("msaa", index))
	_row(grid, "Anti-aliasing", msaa)
	var rate := OptionButton.new()
	for label: String in Settings.PHYSICS_NAMES:
		rate.add_item(label)
	rate.selected = int(Settings.get_value("physics_rate"))
	rate.tooltip_text = "How often units move and collide. 30 Hz nearly doubles the frame rate in large battles; movement stays smooth, the hero reacts a little less crisply."
	rate.item_selected.connect(func(index: int) -> void: Settings.set_value("physics_rate", index))
	_row(grid, "Simulation rate", rate)
	_row(grid, "Show FPS", _check("show_fps"))
	_row(grid, "Day and night", _check("day_night"))
	_row(grid, "Day length (minutes)", _slider("day_minutes", 4.0, 60.0))
	_row(grid, "Weather", _check("weather"))
	_row(grid, "Original map lighting", _check("map_lighting"))
	_row(grid, "Grass (next match)", _check("grass"))
	return grid


func _controls_tab() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "Controls"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	for header: String in ["Action", "Key", "Second key"]:
		var label := Label.new()
		label.text = header
		label.add_theme_color_override("font_color", UiArt.GOLD)
		grid.add_child(label)
	for entry: Array in ACTION_LABELS:
		var action: String = entry[0]
		var label := Label.new()
		label.text = entry[1]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		var slots: Array[Button] = []
		for slot in 2:
			var button := Button.new()
			button.custom_minimum_size = Vector2(150, 28)
			button.focus_mode = Control.FOCUS_NONE
			button.pressed.connect(func() -> void: _begin_capture(action, slot))
			grid.add_child(button)
			slots.append(button)
		_key_buttons[action] = slots
	for entry: Array in FIXED:
		var label := Label.new()
		label.text = entry[0]
		grid.add_child(label)
		var fixed := Label.new()
		fixed.text = entry[1]
		fixed.add_theme_color_override("font_color", UiArt.GOLD_DIM)
		grid.add_child(fixed)
		grid.add_child(Control.new())
	_refresh_keys()
	return scroll


func _refresh_keys() -> void:
	for action: String in _key_buttons:
		var codes: Array = Settings.bindings(action)
		var slots: Array = _key_buttons[action]
		for slot in slots.size():
			var button: Button = slots[slot]
			if _capture == [action, slot]:
				button.text = "Press a key..."
			elif slot < codes.size() and int(codes[slot]) != 0:
				button.text = OS.get_keycode_string(int(codes[slot]))
			else:
				button.text = "-"


func _begin_capture(action: String, slot: int) -> void:
	_capture = [action, slot]
	_refresh_keys()


func _input(event: InputEvent) -> void:
	if _capture.is_empty() or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	var code := int(key.physical_keycode) if key.physical_keycode != KEY_NONE else int(key.keycode)
	if code == KEY_ESCAPE and str(_capture[0]) != "release_mouse":
		_capture = []
	elif code == KEY_BACKSPACE or code == KEY_DELETE:
		Settings.set_binding(_capture[0], _capture[1], 0)
		_capture = []
	else:
		Settings.set_binding(_capture[0], _capture[1], code)
		_capture = []
	_refresh_keys()


func close() -> void:
	Settings.save()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if _capture.is_empty() and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _game_data_tab() -> Control:
	var box := MarginContainer.new()
	box.name = "Game data"
	box.add_theme_constant_override("margin_top", 12)
	var setup := InstallSetup.new()
	setup.button_text = "Rebuild the asset cache"
	setup.can_build = can_rebuild
	setup.blocked_reason = "Rebuild from the main menu." if AssetCache.importer_path() != "" else "Rebuild with: python importer/main.py --models de (or legacy)"
	setup.build_requested.connect(func(arguments: PackedStringArray) -> void:
		Settings.save()
		rebuild_requested.emit(arguments)
		queue_free())
	box.add_child(setup)
	return box


func _defaults(tab: int) -> void:
	if tab == 1:
		Settings.reset_bindings()
		_refresh_keys()
		return
	if tab == 2:
		return
	var player_name := str(Settings.get_value("player_name"))
	Settings.values = Settings.DEFAULTS.duplicate()
	Settings.values["player_name"] = player_name
	Settings.apply()
	var parent := get_parent()
	var replacement := OptionsMenu.new()
	replacement.process_mode = process_mode
	replacement.can_rebuild = can_rebuild
	replacement.rebuild_requested.connect(func(arguments: PackedStringArray) -> void: rebuild_requested.emit(arguments))
	replacement.closed.connect(func() -> void: closed.emit())
	parent.add_child(replacement)
	queue_free()


func _row(grid: GridContainer, text: String, control: Control) -> void:
	var label := Label.new()
	label.text = text
	grid.add_child(label)
	control.custom_minimum_size.x = 300
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(control)


func _slider(key: String, low: float, high: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.01
	slider.value = float(Settings.get_value(key))
	slider.custom_minimum_size.y = 24
	slider.value_changed.connect(func(value: float) -> void: Settings.set_value(key, value))
	return slider


func _check(key: String) -> CheckBox:
	var box := CheckBox.new()
	box.button_pressed = bool(Settings.get_value(key))
	box.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	return box
