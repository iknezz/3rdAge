class_name GameMenu
extends Control

signal closed

const MENU_SCENE := "res://scenes/menu.tscn"

var _mouse_mode := Input.MOUSE_MODE_VISIBLE
var _column: VBoxContainer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not Net.online():
		get_tree().paused = true
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.5)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340, 0)
	center.add_child(panel)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 10)
	panel.add_child(_column)
	_column.add_child(UiArt.title_label("Game Menu", 30))
	_button("Return to Game", close)
	_button("Options", func() -> void:
		var options := OptionsMenu.new()
		options.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(options))
	_button("Help & Credits", func() -> void: add_child(CreditsScreen.new()))
	var world := get_tree().current_scene
	if world and world.has_method("has_result") and world.call("has_result"):
		_button("Game Summary", func() -> void:
			close()
			world.call("show_summary"))
	if world and world.has_method("can_resign") and world.call("can_resign"):
		_button("Resign", _ask_resign)
	_button("Quit to Main Menu", _quit_to_menu)
	_button("Exit Game", func() -> void: get_tree().quit())


func close() -> void:
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_F10]:
		get_viewport().set_input_as_handled()
		close()


func _button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300, 38)
	button.pressed.connect(action)
	_column.add_child(button)


func _ask_resign() -> void:
	for child in _column.get_children():
		child.queue_free()
	_column.add_child(UiArt.title_label("Resign", 30))
	var question := Label.new()
	question.text = "Are you sure you want to resign?"
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(question)
	_button("Resign", func() -> void:
		var world := get_tree().current_scene
		close()
		if world and world.has_method("resign_local"):
			world.call("resign_local"))
	_button("Cancel", close)


func _quit_to_menu() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	WorldMap.use(null)
	Net.reset()
	Lan.leave()
	MatchSetup.reset()
	get_tree().change_scene_to_file(MENU_SCENE)
