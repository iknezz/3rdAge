class_name CardTile
extends Control

signal clicked(tech: String)

enum State { OWNED, UNLOCKABLE, LEVEL_LOCKED, BLOCKED }

const CHECK_ART := "art/ui/home_city/card_check"
const INFINITE_ART := "art/ui/home_city/infinity_hc_icon"
const TWICE_ART := "art/ui/home_city/2x_hc_icon"
const LOCK_ART := "art/ui/home_city/lock_icon_64"
const GLOW_ART := "art/ui/home_city/hc_ui_glow"
const FRAME := Color(0.07, 0.05, 0.03)
const EDGE := Color(0.46, 0.38, 0.26)
const INFINITE_EDGE := Color(0.64, 0.34, 0.9)
const TWICE_EDGE := Color(0.88, 0.22, 0.16)
const TEAM_EDGE := Color(0.34, 0.84, 0.3)
const CHECK_TINT := Color(0.4, 1.0, 0.3)
const HOVER_EDGE := Color(1.0, 0.86, 0.45)
const BLOCKED_TINT := Color(0.42, 0.42, 0.42)
const LOCKED_TINT := Color(0.8, 0.8, 0.8)
const GLOW_GROWTH := 0.3
const MARK_SHARE := 0.36
const CHECK_SHARE := 0.5
const COUNT_SHARE := 0.3

var tech := ""
var state := State.OWNED
var checked := false
var count := 0
var limit := 1
var team := false
var _icon: Texture2D = null
var _hover := false

static var _art: Dictionary = {}


static func art(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = UiArt.texture(path)
	return _art[path]


static func is_team(card_tech: String) -> bool:
	return card_tech.to_lower().contains("team") or Techs.display(card_tech).to_upper().begins_with("TEAM")


func setup(card: Dictionary, side: float) -> void:
	tech = str(card.get("tech", ""))
	count = int(card.get("unit_count", 0))
	limit = int(card.get("max_count", 1))
	team = is_team(tech)
	_icon = Techs.icon(tech)
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())


func set_state(value: State, in_deck: bool) -> void:
	state = value
	checked = in_deck
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		clicked.emit(tech)


func _edge_color() -> Color:
	if limit < 0:
		return INFINITE_EDGE
	if limit == 2:
		return TWICE_EDGE
	if team:
		return TEAM_EDGE
	return EDGE


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var side := size.x
	if state == State.UNLOCKABLE:
		var glow := art(GLOW_ART)
		if glow:
			draw_texture_rect(glow, rect.grow(side * GLOW_GROWTH), false)
	draw_rect(rect, FRAME)
	var tint := Color.WHITE
	if state == State.LEVEL_LOCKED:
		tint = LOCKED_TINT
	elif state == State.BLOCKED:
		tint = BLOCKED_TINT
	if _icon:
		draw_texture_rect(_icon, rect.grow(-2.0), false, tint)
	var special := limit < 0 or limit == 2 or team
	draw_rect(rect, _edge_color(), false, 2.0 if special else 1.0)
	if _hover:
		draw_rect(rect.grow(1.0), HOVER_EDGE, false, 2.0)
	var mark: Texture2D = null
	if limit < 0:
		mark = art(INFINITE_ART)
	elif limit == 2:
		mark = art(TWICE_ART)
	if mark:
		draw_texture_rect(mark, Rect2(Vector2(2, 2), Vector2.ONE * side * MARK_SHARE), false, tint)
	if count > 0:
		var font := UiArt.font(UiArt.BODY_FONT)
		var font_size := maxi(9, roundi(side * COUNT_SHARE))
		var spot := Vector2(3, side - 4)
		draw_string_outline(font, spot, str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.9))
		draw_string(font, spot, str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
	if checked:
		var check := art(CHECK_ART)
		if check:
			var check_side := side * CHECK_SHARE
			draw_texture_rect(check, Rect2(Vector2(side - check_side - 1, 1), Vector2.ONE * check_side), false, CHECK_TINT)
	if state == State.LEVEL_LOCKED:
		var lock := art(LOCK_ART)
		if lock:
			draw_texture_rect(lock, rect, false)
