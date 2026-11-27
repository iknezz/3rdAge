class_name ChatBox
extends PanelContainer

signal message_entered(text: String)

const WIDTH := 520.0

var session: PlayerSession = null
var _edit: LineEdit = null
var _mouse_before := Input.MOUSE_MODE_VISIBLE
var _locked := false


func _ready() -> void:
	add_theme_stylebox_override("panel", UiArt.box("art/ui/ingame/ingame/mission_objectives", 6))
	custom_minimum_size = Vector2(WIDTH, 0)
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -WIDTH * 0.5
	offset_right = WIDTH * 0.5
	offset_top = -370.0
	offset_bottom = -334.0
	var row := HBoxContainer.new()
	add_child(row)
	var label := Label.new()
	label.text = "Say:"
	label.add_theme_color_override("font_color", UiArt.GOLD)
	row.add_child(label)
	_edit = LineEdit.new()
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.max_length = 120
	_edit.theme = UiArt.theme()
	_edit.text_submitted.connect(_submit)
	row.add_child(_edit)
	visible = false


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	visible = true
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if session and is_instance_valid(session.direct):
		_locked = session.direct.input_locked
		session.direct.input_locked = true
	_edit.clear()
	_edit.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	_edit.release_focus()
	if session and is_instance_valid(session.direct):
		session.direct.input_locked = _locked
	if session and not session.in_rts() and not GameConfig.ignore_player_input:
		Input.mouse_mode = _mouse_before if _mouse_before != Input.MOUSE_MODE_VISIBLE else Input.MOUSE_MODE_CAPTURED


func _submit(text: String) -> void:
	close()
	if text.strip_edges() != "":
		message_entered.emit(text.strip_edges())


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER] and not visible:
		get_viewport().set_input_as_handled()
		open()
	elif key.keycode == KEY_ESCAPE and visible:
		get_viewport().set_input_as_handled()
		close()
