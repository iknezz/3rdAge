class_name CreditsScreen
extends Control

signal closed

const WIDTH := 860.0
const HEIGHT := 620.0
const ROLL_SPEED := 32.0
const ROLL_PAUSE := 2.5
const MANUAL_HOLD := 4.0
const NOTICE_FILE := "../legaldisclaimer.txt"
const CREDITS_FALLBACK := "3rdAge was created under Microsoft's \"Game Content Usage Rules\" using assets from Age of Empires III, and it is not endorsed by or affiliated with Microsoft.\n\nGame Content Usage Rules: https://www.xbox.com/en-US/developers/rules"
const CREDITS := [
	["title", "Third Age"],
	["line", "Your Empire awaits..."],
	["gap"],
	["heading", "Created by"],
	["line", "iknezz"],
	["gap"],
	["heading", "Original game"],
	["line", "Age of Empires III, The WarChiefs and The Asian Dynasties"],
	["line", "Ensemble Studios and Big Huge Games, published by Microsoft"],
	["line", "Models, textures, animations, sounds and music are read from your own installed copy."],
	["gap"],
	["heading", "Engine"],
	["line", "Godot Engine (godotengine.org)"],
	["engine"],
	["gap"],
	["heading", "Legal notice"],
	["notice"],
	["gap"],
	["heading", "License"],
	["line", "3rdAge's own code is released under the MIT License."],
	["gap"],
	["gap"],
	["line", "Thank you for playing."],
]
const HELP_SECTIONS := [
	["Hero", "Tab switches between the hero (1st/3rd person) and the RTS view. WASD move, Shift run, left click attack, right click aim, 1 musket, 2 sword, V first/third person, C shoulder, G board or leave a ship, T torch."],
	["Squad", "Hold Q for the order wheel. F1 Follow Me, F2 Return to Formation, F3 Stand your Ground, F4 Charge, F5 Return to Work. Followers fight back when the hero is attacked until you call them back."],
	["RTS", "Drag to select, right click to move, gather, build or attack. B opens the build menu, H the Home City shipments. WASD or the screen edges pan the camera."],
	["Menus", "F10 or the Menu button opens the game menu. Enter opens the chat, which also takes the original cheat codes. Every key can be changed under Options > Controls."],
	["Single Player", "Set up to 8 players with bots, nations, colours, teams and difficulty, and pick a map: the 3rdAge map, a random map, the original campaign maps from your install, or your own maps made with the World Generator."],
	["LAN Game", "Host a game or join one found on your network (also over Radmin VPN or Hamachi). A player who loses the connection can rejoin by joining the same game again with the same name."],
]

var _scroll: ScrollContainer = null
var _roll: VBoxContainer = null
var _help: ScrollContainer = null
var _tab_buttons: Dictionary = {}
var _offset := 0.0
var _pause := ROLL_PAUSE
var _held := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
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
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	column.add_child(tabs)
	for tab: String in ["Credits", "Help"]:
		var button := _button(tab, _show_tab.bind(tab))
		button.toggle_mode = true
		tabs.add_child(button)
		_tab_buttons[tab] = button
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.gui_input.connect(_on_scroll_input)
	column.add_child(_scroll)
	_roll = VBoxContainer.new()
	_roll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll.add_theme_constant_override("separation", 6)
	_scroll.add_child(_roll)
	_fill_roll()
	_help = _help_page()
	column.add_child(_help)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(buttons)
	buttons.add_child(_button("Back", close))
	_show_tab("Credits")


func show_help() -> void:
	_show_tab("Help")


func close() -> void:
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	if not _scroll.visible:
		return
	if _held > 0.0:
		_held -= delta
		_offset = _scroll.scroll_vertical
		return
	if _pause > 0.0:
		_pause -= delta
		return
	var bottom := maxf(_roll.size.y - _scroll.size.y, 0.0)
	_offset += ROLL_SPEED * delta
	if _offset >= bottom:
		_offset = bottom
		if _scroll.scroll_vertical >= int(bottom):
			_pause = ROLL_PAUSE * 2.0
			_offset = 0.0
	_scroll.scroll_vertical = int(_offset)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _on_scroll_input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask != 0:
		_held = MANUAL_HOLD
	if event is InputEventMouseButton and event.pressed:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll.scroll_vertical -= 60
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll.scroll_vertical += 60
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		_scroll.scroll_vertical -= int((event as InputEventMouseMotion).relative.y)


func _show_tab(tab: String) -> void:
	_scroll.visible = tab == "Credits"
	_help.visible = tab == "Help"
	for name: String in _tab_buttons:
		(_tab_buttons[name] as Button).set_pressed_no_signal(name == tab)
	if tab == "Credits":
		_offset = 0.0
		_pause = ROLL_PAUSE
		_scroll.scroll_vertical = 0


func _fill_roll() -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, HEIGHT * 0.45)
	_roll.add_child(spacer)
	for entry: Array in CREDITS:
		match str(entry[0]):
			"title":
				_roll.add_child(UiArt.title_label(str(entry[1]), 44))
			"heading":
				_roll.add_child(UiArt.title_label(str(entry[1]), 26))
			"line":
				_roll.add_child(_text(str(entry[1]), 17, UiArt.PARCHMENT))
			"gap":
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(0, 26)
				_roll.add_child(gap)
			"engine":
				_roll.add_child(_text(_engine_line(), 14, UiArt.GOLD_DIM))
			"notice":
				for paragraph: String in notice_text().split("\n\n", false):
					_roll.add_child(_text(paragraph.strip_edges(), 15, UiArt.PARCHMENT))
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(0, HEIGHT * 0.5)
	_roll.add_child(tail)


func _help_page() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 6)
	scroll.add_child(page)
	page.add_child(UiArt.title_label("How to play", 30))
	for section: Array in HELP_SECTIONS:
		var heading := UiArt.title_label(str(section[0]), 22)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		page.add_child(heading)
		var body := _text(str(section[1]), 16, UiArt.PARCHMENT)
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		page.add_child(body)
	return scroll


func _text(content: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(WIDTH - 120.0, 0)
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	label.add_theme_font_override("font", UiArt.font(UiArt.BODY_FONT))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	label.add_theme_constant_override("outline_size", 3)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(170, 36)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _engine_line() -> String:
	var version: Dictionary = Engine.get_version_info()
	return "Godot Engine %s, MIT License. Copyright (c) 2014-present Godot Engine contributors, (c) 2007-2014 Juan Linietsky, Ariel Manzur." % str(version.get("string", ""))


static func notice_text() -> String:
	var beside := OS.get_executable_path().get_base_dir().path_join(NOTICE_FILE.get_file())
	var path := ProjectSettings.globalize_path("res://").path_join(NOTICE_FILE).simplify_path()
	for candidate: String in ([beside, path] if OS.has_feature("template") else [path]):
		if FileAccess.file_exists(candidate):
			return FileAccess.get_file_as_string(candidate).strip_edges()
	return CREDITS_FALLBACK
