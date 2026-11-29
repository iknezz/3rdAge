class_name RadialMenu
extends Control

const OUTER := 180.0
const INNER := 40.0
const LABEL_RADIUS := 112.0
const LABEL_WIDTH := 112.0
const LINE_HEIGHT := 19.0
const ARC_STEPS := 16
const BASE_COLOR := Color(0.05, 0.06, 0.08, 0.62)
const HIGHLIGHT_COLOR := Color(0.85, 0.68, 0.28, 0.85)
const LINE_COLOR := Color(1.0, 1.0, 1.0, 0.35)
const FONT_SIZE := 17
const SMALL_FONT_SIZE := 12

var squad: SquadOrders = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	if squad == null:
		return
	var center := size * 0.5
	var count := SquadOrders.WHEEL.size()
	var choice := squad.menu_choice()
	var font := get_theme_default_font()
	for index in count:
		var middle := TAU * index / count
		var half := PI / count
		var points := PackedVector2Array()
		for step in ARC_STEPS + 1:
			points.append(center + _direction(lerpf(middle - half, middle + half, float(step) / ARC_STEPS)) * OUTER)
		for step in range(ARC_STEPS, -1, -1):
			points.append(center + _direction(lerpf(middle - half, middle + half, float(step) / ARC_STEPS)) * INNER)
		draw_colored_polygon(points, HIGHLIGHT_COLOR if index == choice else BASE_COLOR)
		points.append(points[0])
		draw_polyline(points, LINE_COLOR, 1.0, true)
		var order := squad.wheel_order(index)
		var lines := _wrap(font, squad.label(order))
		var anchor := center + _direction(middle) * LABEL_RADIUS
		var top := anchor.y - 4.0 - (lines.size() - 1) * LINE_HEIGHT * 0.5
		for line in lines.size():
			_text(font, Vector2(anchor.x, top + line * LINE_HEIGHT), lines[line], FONT_SIZE, Color.WHITE)
		_text(font, Vector2(anchor.x, top + (lines.size() - 1) * LINE_HEIGHT + 20.0), squad.hotkey(order), SMALL_FONT_SIZE, Color(1, 1, 1, 0.7))
	var units := squad.members().size()
	_text(font, center + Vector2(0.0, 5.0), "%d" % units, FONT_SIZE, Color.WHITE)
	draw_circle(center + squad.menu_cursor * (INNER + 10.0) / SquadOrders.MENU_RADIUS, 4.0, Color.WHITE)


func _direction(angle: float) -> Vector2:
	return Vector2(sin(angle), -cos(angle))


func _wrap(font: Font, text: String) -> PackedStringArray:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x <= LABEL_WIDTH:
		return PackedStringArray([text])
	var middle := text.length() * 0.5
	var best := -1
	for index in text.length():
		if text[index] == " " and (best < 0 or absf(index - middle) < absf(best - middle)):
			best = index
	if best < 0:
		return PackedStringArray([text])
	return PackedStringArray([text.substr(0, best), text.substr(best + 1)])


func _text(font: Font, at: Vector2, text: String, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
