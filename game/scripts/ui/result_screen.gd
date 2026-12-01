extends Control

signal closed

const MENU_SCENE := "res://scenes/menu.tscn"
const WIN_SOUND := "Win"
const LOSE_SOUND := "Lose"
const PANEL_WIDTH := 460.0
const VICTORY_COLOR := Color(0.98, 0.86, 0.42)
const DEFEAT_COLOR := Color(0.9, 0.35, 0.3)

var result := "victory"
var reason := ""
var xp := 0
var minutes := 0.0
var _mouse_mode := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var title := UiArt.title_label("Victory!" if result == "victory" else "Defeat", 54)
	title.add_theme_color_override("font_color", VICTORY_COLOR if result == "victory" else DEFEAT_COLOR)
	column.add_child(title)
	column.add_child(_line(reason, 18))
	column.add_child(_line("Game length %d:%02d" % [floori(minutes), roundi(fmod(minutes, 1.0) * 60.0) % 60], 15))
	column.add_child(_line("+%d Home City XP" % xp, 16))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	buttons.add_child(_button("Keep Playing", close))
	buttons.add_child(_button("Main Menu", _to_menu))
	Sfx.play_flat(WIN_SOUND if result == "victory" else LOSE_SOUND)


func _line(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", UiArt.PARCHMENT)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(190, 40)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func close() -> void:
	Input.mouse_mode = _mouse_mode
	closed.emit()
	queue_free()


func _to_menu() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	WorldMap.use(null)
	Net.reset()
	Lan.leave()
	MatchSetup.reset()
	get_tree().change_scene_to_file(MENU_SCENE)
