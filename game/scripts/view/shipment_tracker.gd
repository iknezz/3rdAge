class_name ShipmentTracker
extends PanelContainer

const ICON_SIZE := 40.0
const TEXT_WIDTH := 190.0
const BAR_HEIGHT := 7.0
const FRAME_ART := "art/ui/ingame/ingame/mission_objectives"
const XP_EMPTY_ART := "art/ui/core_ui/xp-bar_empty"
const XP_FULL_ART := "art/ui/core_ui/xp-bar_full"
const ARRIVE_SOUND := "UI_HCShipArrives"
const READY_SOUND := "UI_HCShipReady"
const RESET_SLACK := 0.5

var session: PlayerSession = null
var _icon: TextureRect = null
var _title: Label = null
var _time: Label = null
var _bar: TextureProgressBar = null
var _card := ""
var _left := 0.0
var _ready_seen := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := UiArt.box(FRAME_ART, 6)
	frame.content_margin_left = 10
	frame.content_margin_right = 12
	frame.content_margin_top = 6
	frame.content_margin_bottom = 7
	add_theme_stylebox_override("panel", frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	_title = _label(13, UiArt.GOLD)
	column.add_child(_title)
	_time = _label(12, UiArt.PARCHMENT)
	column.add_child(_time)
	_bar = TextureProgressBar.new()
	_bar.texture_under = UiArt.texture(XP_EMPTY_ART)
	_bar.texture_progress = UiArt.texture(XP_FULL_ART)
	_bar.nine_patch_stretch = true
	_bar.custom_minimum_size = Vector2(TEXT_WIDTH, BAR_HEIGHT)
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_bar)
	visible = false


func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	label.add_theme_constant_override("outline_size", 3)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _process(_delta: float) -> void:
	if session == null or not is_instance_valid(session.hero):
		visible = false
		return
	var player := session.hero.player
	var ready_now := HomeCity.ready_count(player)
	if _ready_seen >= 0 and ready_now > _ready_seen:
		Sfx.play_flat(READY_SOUND)
	_ready_seen = ready_now
	var transit := HomeCity.in_transit(player)
	var card := str(transit.get("card", ""))
	var left := float(transit.get("left", 0.0))
	if _card != "" and (card != _card or left > _left + RESET_SLACK):
		Sfx.play_flat(ARRIVE_SOUND)
	_card = card
	_left = left
	visible = card != ""
	if not visible:
		return
	_icon.texture = Techs.icon(card)
	_title.text = "Shipment: %s%s" % [Techs.display(card), HomeCity.queued_text(player)]
	_time.text = "Arriving in %d s" % ceili(left)
	_bar.value = clampf(1.0 - left / HomeCity.SHIPMENT_SECONDS, 0.0, 1.0)
