class_name Console
extends Control

signal menu_requested

const ACTIVE_MODE_TINT := Color(1.0, 0.95, 0.6)
const CALL_TO_ARMS := preload("res://scripts/sim/call_to_arms.gd")
const REFRESH_INTERVAL := 0.15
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
const TOP_HEIGHT := 48.0
const BODY_SLICES := [[0.0, 110.0, false], [110.0, 240.0, true], [240.0, 870.0, false], [870.0, 960.0, true], [960.0, 1024.0, false]]
const TOP_LEFT_END := 110.0
const ORNAMENT_LEFT := Vector2(322.0, 440.0)
const PLATE := Vector2(440.0, 585.0)
const ORNAMENT_RIGHT := Vector2(585.0, 650.0)
const BRACKET := Vector2(810.0, 860.0)
const TOP_RIGHT_START := 960.0
const BAR_FONT := 12
const BAR_MIN_FONT := 10
const BAR_PADDING := 14.0
const MIN_ROPE := 24.0
const PORTRAIT := 64.0
const WORK_ROW_TOPS := [90.0, 121.0]
const WORK_ROW_HEIGHT := 28.0
const QUEUE_TOP := 153.0
const STOP_LABEL := "Stop all"
const LABEL_TIPS := {"Cancel": "Cancel the last queued entry and get its cost back", "Stop all": "Stop the whole queue and get every cost back"}
const ABILITY_SIZE := 26.0
const TEXT_GAP := 8.0
const BELL_ICON := "textures/ui/banners/banner_townbell.png"
const ABILITY_GAP := 6.0
const DETAILS_INSET := 10.0
const DETAILS_LINE := 16.0
const ROW_GAP := 4.0
const QUEUE_ICON := 28.0
const BAR_FILL := Color(0.86, 0.68, 0.26)
const BAR_BACK := Color(0.1, 0.05, 0.03)
const RESOURCE_KINDS := ["Food", "Wood", "Gold"]
const FLAG_ART := "art/ui/ingame/flag_%s_large_%s"
const FLAG_SIZE := 38.0
const XP_EMPTY_ART := "art/ui/core_ui/xp-bar_empty"
const XP_FULL_ART := "art/ui/core_ui/xp-bar_full"
const RESOURCE_ICON := "art/ui/ingame/ingame/resource_%s"
const RANSOM_SLOT := 5
const ANIMAL_TYPE := "AnimalPrey"
const AGE_ICONS := ["art/ui/ingame/ingame/icon_age_overlay_i", "art/ui/ingame/ingame/icon_age_overlay_i", "art/ui/ingame/ingame/icon_age_overlay_ii",
	"art/ui/ingame/ingame/icon_age_overlay_iii", "art/ui/ingame/ingame/icon_age_overlay_iv"]

var _refresh := 0.0
var _last_selection := ""
var session: PlayerSession = null
var minimap: Minimap = null
var _art: Control = null
var _sheet: Image = null
var _slice_textures: Dictionary = {}
var _base_rects: Dictionary = {}
var _info_nodes: Dictionary = {}
var _extra_left := 0.0
var _extra_right := 0.0
var _plate_extra := 0.0
var _cells: Array[TextureButton] = []
var _cell_labels: Array[Label] = []
var _cell_counts: Array[Label] = []
var _cell_bars: Array[Panel] = []
var _work_rows: Array[Dictionary] = []
var _rows_bottom := 0.0
var _queue_row: HBoxContainer = null
var _resource_labels: Array[Label] = []
var _population: Label = null
var _clock: Label = null
var _bar: Label = null
var _portrait: TextureRect = null
var _title: Label = null
var _health: ProgressBar = null
var _details: Label = null
var _group_row: HBoxContainer = null
var _ability_row: HBoxContainer = null
var _ability_key := ""
var _ability_caster: Unit = null
var _grid_key := ""
var _started := 0.0
var _page := 0
var _page_owner := 0
var _flag: TextureButton = null
var _ready_label: Label = null
var _xp_bar: TextureProgressBar = null
var _xp_label: Label = null


func setup(player_session: PlayerSession) -> void:
	session = player_session
	_started = Time.get_ticks_msec() / 1000.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = BASE_SIZE
	_art = Control.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := UiArt.texture(ART)
	_sheet = sheet.get_image() if sheet else null
	if _sheet and _sheet.is_compressed():
		_sheet.decompress()
	if _sheet == null:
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
	var before_info := get_child_count()
	_build_info()
	for index in range(before_info, get_child_count()):
		_info_nodes[get_child(index)] = true
	_bar = _label(Vector2(BAR_RECT.position.x, BAR_RECT.position.y), BAR_RECT.size, BAR_FONT, HORIZONTAL_ALIGNMENT_CENTER)
	for child in get_children():
		var control := child as Control
		if control and control != _art and control != _bar:
			_base_rects[control] = Rect2(control.position, control.size)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var view := get_viewport_rect().size
	var factor := clampf(view.y * HEIGHT_SHARE / BASE_SIZE.y, MIN_SCALE, MAX_SCALE)
	factor = minf(factor, view.x / BASE_SIZE.x)
	var extra := roundf(maxf(view.x / factor - BASE_SIZE.x, 0.0))
	_extra_left = floorf(extra * 0.5)
	_extra_right = extra - _extra_left
	scale = Vector2.ONE * factor
	size = Vector2(BASE_SIZE.x + extra, BASE_SIZE.y)
	position = Vector2((view.x - size.x * factor) * 0.5, view.y - BASE_SIZE.y * factor)
	for control: Control in _base_rects:
		_apply_rect(control, _base_rects[control])
	_fit_minimap()
	_build_art()


func _place(control: Control, at: Vector2) -> void:
	var base: Rect2 = _base_rects.get(control, Rect2(at, control.size))
	base.position = at
	_base_rects[control] = base
	_apply_rect(control, base)


func _apply_rect(control: Control, base: Rect2) -> void:
	if _info_nodes.has(control):
		var panel_left := map_x(INFO_RECT.position.x)
		var left := panel_left + base.position.x - INFO_RECT.position.x
		var width := base.size.x
		if control == _health or control == _title:
			width = map_x(INFO_RECT.end.x) - left - DETAILS_INSET * 2.0
		control.position = Vector2(left, base.position.y)
		control.size = Vector2(width, base.size.y)
		return
	var start := map_x(base.position.x)
	control.position = Vector2(start, base.position.y)
	control.size = Vector2(map_x(base.end.x) - start, base.size.y)


func map_x(x: float) -> float:
	var shift := 0.0
	for slice: Array in BODY_SLICES:
		var start: float = slice[0]
		var finish: float = slice[1]
		var grows: bool = slice[2]
		var width := finish - start
		var extra := (_extra_left if start < BASE_SIZE.x * 0.5 else _extra_right) if grows else 0.0
		if x <= finish:
			return start + shift + (x - start) * (width + extra) / width
		shift += extra
	return x + shift


func _slice(region: Rect2) -> Texture2D:
	var key := str(region)
	if not _slice_textures.has(key):
		_slice_textures[key] = ImageTexture.create_from_image(_sheet.get_region(Rect2i(region)))
	return _slice_textures[key]


func _art_piece(region: Rect2, at: float, width: float, tiled: bool) -> void:
	if width <= 0.5 or region.size.x <= 0.0:
		return
	var piece := TextureRect.new()
	piece.texture = _slice(region)
	piece.position = Vector2(at, region.position.y)
	piece.size = Vector2(width, region.size.y)
	piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	piece.stretch_mode = TextureRect.STRETCH_TILE if tiled else TextureRect.STRETCH_SCALE
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(piece)


func _build_art() -> void:
	if _sheet == null:
		return
	for child in _art.get_children():
		child.queue_free()
	var body_height := BASE_SIZE.y - TOP_HEIGHT
	for slice: Array in BODY_SLICES:
		var start: float = slice[0]
		var finish: float = slice[1]
		var left := map_x(start)
		_art_piece(Rect2(start, TOP_HEIGHT, finish - start, body_height), left, map_x(finish) - left, slice[2])
	_build_top()


func _build_top() -> void:
	var limit := minf(2.0 * (ORNAMENT_LEFT.x - TOP_LEFT_END + _extra_left - MIN_ROPE), 2.0 * (BRACKET.x - ORNAMENT_RIGHT.y - MIN_ROPE))
	_plate_extra = clampf(_plate_extra, 0.0, maxf(limit, 0.0))
	var shift := _extra_left - _plate_extra * 0.5
	var ornament_at := ORNAMENT_LEFT.x + shift
	var plate_at := PLATE.x + shift
	var plate_width := PLATE.y - PLATE.x + _plate_extra
	var right_at := plate_at + plate_width
	var bracket_at := BRACKET.x + _extra_left
	var end_at := TOP_RIGHT_START + _extra_left + _extra_right
	_art_piece(Rect2(0, 0, TOP_LEFT_END, TOP_HEIGHT), 0.0, TOP_LEFT_END, false)
	_art_piece(Rect2(TOP_LEFT_END, 0, ORNAMENT_LEFT.x - TOP_LEFT_END, TOP_HEIGHT), TOP_LEFT_END, ornament_at - TOP_LEFT_END, true)
	_art_piece(Rect2(ORNAMENT_LEFT.x, 0, ORNAMENT_LEFT.y - ORNAMENT_LEFT.x, TOP_HEIGHT), ornament_at, ORNAMENT_LEFT.y - ORNAMENT_LEFT.x, false)
	_art_piece(Rect2(PLATE.x, 0, PLATE.y - PLATE.x, TOP_HEIGHT), plate_at, plate_width, true)
	_art_piece(Rect2(ORNAMENT_RIGHT.x, 0, ORNAMENT_RIGHT.y - ORNAMENT_RIGHT.x, TOP_HEIGHT), right_at, ORNAMENT_RIGHT.y - ORNAMENT_RIGHT.x, false)
	var rope_at := right_at + ORNAMENT_RIGHT.y - ORNAMENT_RIGHT.x
	_art_piece(Rect2(ORNAMENT_RIGHT.y, 0, BRACKET.x - ORNAMENT_RIGHT.y, TOP_HEIGHT), rope_at, bracket_at - rope_at, true)
	_art_piece(Rect2(BRACKET.x, 0, BRACKET.y - BRACKET.x, TOP_HEIGHT), bracket_at, BRACKET.y - BRACKET.x, false)
	_art_piece(Rect2(BRACKET.y, 0, TOP_RIGHT_START - BRACKET.y, TOP_HEIGHT), bracket_at + BRACKET.y - BRACKET.x, end_at - (bracket_at + BRACKET.y - BRACKET.x), true)
	_art_piece(Rect2(TOP_RIGHT_START, 0, BASE_SIZE.x - TOP_RIGHT_START, TOP_HEIGHT), end_at, BASE_SIZE.x - TOP_RIGHT_START, false)
	_bar.position = Vector2(plate_at + 4.0, BAR_RECT.position.y)
	_bar.size = Vector2(plate_width - 8.0, BAR_RECT.size.y)


func _fit_bar_text(text: String) -> void:
	if _bar.text == text:
		return
	_bar.text = text
	var font := _bar.get_theme_font("font")
	var wanted := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, BAR_FONT).x + BAR_PADDING
	var inner := PLATE.y - PLATE.x - 8.0
	var needed := maxf(wanted - inner, 0.0)
	if absf(needed - _plate_extra) > 6.0 and _sheet != null:
		_plate_extra = ceilf(needed)
		_build_art()
	var room := _bar.size.x
	var font_size := BAR_FONT
	while font_size > BAR_MIN_FONT and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + BAR_PADDING > room:
		font_size -= 1
	_bar.add_theme_font_size_override("font_size", font_size)


func _fit_minimap() -> void:
	if minimap == null:
		return
	var left := map_x(MINIMAP_RECT.position.x)
	var fit := Vector2(map_x(MINIMAP_RECT.end.x) - left, MINIMAP_RECT.size.y)
	var extent := WorldMap.size()
	var aspect := extent.x / extent.y
	var area := Vector2(fit.y * aspect, fit.y) if fit.x / fit.y > aspect else Vector2(fit.x, fit.x / aspect)
	minimap.position = Vector2(left, MINIMAP_RECT.position.y) + (fit - area) * 0.5
	minimap.size = area


func covers(screen: Vector2) -> bool:
	if not visible:
		return false
	var local := (screen - position) / scale
	return local.y >= BODY_TOP and local.x >= 0.0 and local.x <= size.x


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
	_clock = _plate(2, "")
	_build_shipment_plate()


static func _flag_art(civ: String, state: String) -> Texture2D:
	if Factions.is_faction(civ):
		return Factions.badge(civ, state)
	return UiArt.texture(FLAG_ART % [civ, state])


func _build_shipment_plate() -> void:
	var civ := MatchSetup.civ_selector(session.hero.player)
	var top: float = ROWS[1]
	_flag = TextureButton.new()
	_flag.texture_normal = _flag_art(civ, "normal")
	_flag.texture_hover = _flag_art(civ, "high")
	_flag.texture_pressed = _flag_art(civ, "click")
	_flag.ignore_texture_size = true
	_flag.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_flag.position = Vector2(PLATE_X + 2, top + 4)
	_flag.size = Vector2(FLAG_SIZE, FLAG_SIZE)
	_flag.focus_mode = Control.FOCUS_NONE
	_flag.pressed.connect(func() -> void: session.home_city_requested.emit())
	add_child(_flag)
	_ready_label = _label(Vector2(PLATE_X + FLAG_SIZE - 14, top + 2), Vector2(16, 16), 13, HORIZONTAL_ALIGNMENT_RIGHT)
	_ready_label.add_theme_color_override("font_color", UiArt.GOLD)
	_xp_label = _label(Vector2(PLATE_X + FLAG_SIZE + 2, top + 8), Vector2(PLATE_WIDTH - FLAG_SIZE - 4, 14), 10, HORIZONTAL_ALIGNMENT_CENTER)
	_xp_bar = TextureProgressBar.new()
	_xp_bar.texture_under = UiArt.texture(XP_EMPTY_ART)
	_xp_bar.texture_progress = UiArt.texture(XP_FULL_ART)
	_xp_bar.nine_patch_stretch = true
	_xp_bar.position = Vector2(PLATE_X + FLAG_SIZE + 4, top + 26)
	_xp_bar.size = Vector2(PLATE_WIDTH - FLAG_SIZE - 8, 7)
	_xp_bar.max_value = 1.0
	_xp_bar.step = 0.0
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_xp_bar)


func _update_shipment_plate() -> void:
	if _flag == null:
		return
	var player := session.hero.player
	var ready := HomeCity.ready_count(player)
	var cost := HomeCity.next_cost(player)
	_ready_label.text = str(ready) if ready > 0 else ""
	_xp_bar.value = HomeCity.xp(player) / maxf(cost, 1.0)
	_xp_label.text = "%d / %d" % [floori(HomeCity.xp(player)), roundi(cost)]
	_flag.modulate = Color(1.25, 1.2, 1.0) if ready > 0 and fmod(Time.get_ticks_msec() / 500.0, 2.0) < 1.0 else Color.WHITE
	var transit := HomeCity.in_transit(player)
	_flag.tooltip_text = "Home City: %s  (H)\nXP %d / %d for the next shipment, %d ready%s" % [str(HomeCity.state(player).get("city", "")),
		floori(HomeCity.xp(player)), roundi(cost), ready, "\n%s arriving in %d s" % [Techs.display(str(transit["card"])), ceili(float(transit["left"]))] if not transit.is_empty() else ""]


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
			var count := Label.new()
			count.position = Vector2(CELL_WIDTH - 20, -1)
			count.size = Vector2(18, 14)
			count.add_theme_font_size_override("font_size", 12)
			count.add_theme_color_override("font_color", UiArt.GOLD)
			count.add_theme_color_override("font_outline_color", UiArt.SHADOW)
			count.add_theme_constant_override("outline_size", 3)
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(count)
			var bar := _progress_bar(Vector2(3, ROW_HEIGHT - 7), Vector2(CELL_WIDTH - 6, 6))
			bar.visible = false
			cell.add_child(bar)
			_cells.append(cell)
			_cell_labels.append(caption)
			_cell_counts.append(count)
			_cell_bars.append(bar)


func _build_resources() -> void:
	for index in RESOURCE_KINDS.size():
		_resource_labels.append(_label(Vector2(RESOURCE_X, RESOURCE_Y + index * RESOURCE_ROW + 1), Vector2(56, RESOURCE_ROW - 2), 14, HORIZONTAL_ALIGNMENT_LEFT))


func _build_info() -> void:
	_portrait = TextureRect.new()
	_portrait.position = INFO_RECT.position + Vector2(DETAILS_INSET, 0)
	_portrait.size = Vector2(PORTRAIT, PORTRAIT)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait)
	_title = _label(INFO_RECT.position + Vector2(DETAILS_INSET + PORTRAIT + TEXT_GAP, 2), Vector2(INFO_RECT.size.x - PORTRAIT - TEXT_GAP - DETAILS_INSET, 40), 14, HORIZONTAL_ALIGNMENT_LEFT)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_color_override("font_color", UiArt.GOLD)
	_health = ProgressBar.new()
	_health.position = INFO_RECT.position + Vector2(DETAILS_INSET + PORTRAIT + TEXT_GAP, 44)
	_health.size = Vector2(INFO_RECT.size.x - PORTRAIT - TEXT_GAP - DETAILS_INSET * 2.0, 10)
	_health.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.25, 0.75, 0.2)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.05, 0.03)
	_health.add_theme_stylebox_override("fill", fill)
	_health.add_theme_stylebox_override("background", back)
	_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_health)
	_ability_row = HBoxContainer.new()
	_ability_row.position = INFO_RECT.position + Vector2(DETAILS_INSET, PORTRAIT + 6)
	_ability_row.size = Vector2(INFO_RECT.size.x, ABILITY_SIZE)
	_ability_row.add_theme_constant_override("separation", int(ABILITY_GAP))
	_ability_row.visible = false
	add_child(_ability_row)
	_details = _label(INFO_RECT.position + Vector2(DETAILS_INSET, PORTRAIT + 6), Vector2(INFO_RECT.size.x - DETAILS_INSET, 60), 12, HORIZONTAL_ALIGNMENT_LEFT)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for top: float in WORK_ROW_TOPS:
		_work_rows.append(_work_row(INFO_RECT.position + Vector2(0, top)))
	_queue_row = HBoxContainer.new()
	_queue_row.position = INFO_RECT.position + Vector2(DETAILS_INSET, QUEUE_TOP)
	_queue_row.size = Vector2(INFO_RECT.size.x, QUEUE_ICON)
	_queue_row.add_theme_constant_override("separation", 3)
	_queue_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_queue_row)
	_group_row = HBoxContainer.new()
	_group_row.position = INFO_RECT.position + Vector2(DETAILS_INSET, INFO_RECT.size.y - 40)
	_group_row.size = Vector2(INFO_RECT.size.x, 38)
	_group_row.add_theme_constant_override("separation", 3)
	_group_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_group_row)


func _progress_bar(at: Vector2, area: Vector2) -> Panel:
	var bar := Panel.new()
	bar.position = at
	bar.size = area
	var back := StyleBoxFlat.new()
	back.bg_color = BAR_BACK
	back.border_color = UiArt.PANEL_EDGE
	back.set_border_width_all(1)
	bar.add_theme_stylebox_override("panel", back)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = BAR_FILL
	fill.position = Vector2.ONE
	fill.size = Vector2(0.0, maxf(area.y - 2.0, 1.0))
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)
	bar.set_meta("value", 0.0)
	return bar


func _set_bar(bar: Panel, value: float) -> void:
	var amount := clampf(value, 0.0, 1.0)
	bar.set_meta("value", amount)
	(bar.get_child(0) as ColorRect).size = Vector2((bar.size.x - 2.0) * amount, maxf(bar.size.y - 2.0, 1.0))


func _work_row(at: Vector2) -> Dictionary:
	var root := Control.new()
	root.position = at
	root.size = Vector2(INFO_RECT.size.x, WORK_ROW_HEIGHT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	add_child(root)
	var icon := TextureRect.new()
	icon.size = Vector2(WORK_ROW_HEIGHT, WORK_ROW_HEIGHT)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(icon)
	var caption := Label.new()
	caption.position = Vector2(WORK_ROW_HEIGHT + 4, -2)
	caption.size = Vector2(INFO_RECT.size.x - WORK_ROW_HEIGHT - 6, 14)
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_color", UiArt.PARCHMENT)
	caption.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	caption.add_theme_constant_override("outline_size", 3)
	caption.clip_text = true
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(caption)
	var bar := _progress_bar(Vector2(WORK_ROW_HEIGHT + 4, 13), Vector2(INFO_RECT.size.x - WORK_ROW_HEIGHT - 8, 14))
	root.add_child(bar)
	var percent := Label.new()
	percent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	percent.add_theme_font_size_override("font_size", 10)
	percent.add_theme_color_override("font_color", Color.WHITE)
	percent.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	percent.add_theme_constant_override("outline_size", 3)
	percent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(percent)
	return {"root": root, "icon": icon, "caption": caption, "bar": bar, "percent": percent}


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
		_resource_labels[index].text = str(floori(Economy.amount(player, RESOURCE_KINDS[index]) + 0.01))
	_population.text = "%d/%d" % [Economy.population(player), Economy.population_cap(player)]
	var seconds := int(Time.get_ticks_msec() / 1000.0 - _started)
	_clock.text = "%d:%02d" % [seconds / 60, seconds % 60]
	var progress := Economy.age_progress(player)
	var sky: SkyCycle = get_tree().current_scene.get("sky") if get_tree().current_scene else null
	var clock := "  -  %s %s" % [sky.clock_text(), sky.weather_name()] if sky else ""
	var victory: Victory = get_tree().current_scene.get("victory") if get_tree().current_scene else null
	if victory and victory.monopoly_player >= 0:
		clock += "  -  Trade Monopoly %s" % Victory.clock_text(victory.monopoly_left)
	if progress < 0.0:
		_fit_bar_text("%s  -  %s%s" % [Economy.age_name(player), MatchSetup.map_title(MatchSetup.map_id), clock])
	else:
		_fit_bar_text("Advancing to the %s  %d %%" % [Economy.AGE_NAMES[Economy.age(player) + 1], floori(progress * 100.0)])
	_refresh -= _delta
	var selection := _selection_key()
	if _refresh > 0.0 and selection == _last_selection:
		return
	_refresh = REFRESH_INTERVAL
	_last_selection = selection
	_update_shipment_plate()
	_update_grid()
	_update_info()


func _selection_key() -> String:
	var building := session.rts.selected_building
	var looked := session.rts.inspected
	return "%d|%d|%d|%s|%d" % [building.get_instance_id() if is_instance_valid(building) else 0, session.rts.selected.size(),
		session.rts.selected[0].get_instance_id() if not session.rts.selected.is_empty() and is_instance_valid(session.rts.selected[0]) else 0, session.in_rts(),
		looked.get_instance_id() if is_instance_valid(looked) else 0]


func _update_grid() -> void:
	var entries: Array[Dictionary] = []
	var building := session.rts.selected_building
	var player := session.hero.player
	if building and building.player == player and building.is_complete():
		if building.can_garrison():
			entries.append({"label": "Garrison", "garrison": Building.GARRISON_RING, "action": func() -> void:
				building.set_option(Building.GARRISON_OPTION, Building.GARRISON_RING)
				session.notice.emit("Villagers are heading into the %s" % building.display_name)})
			if not building.garrison.is_empty() or not building.get("_called").is_empty() or building.puppet:
				entries.append({"label": "Release %d" % building.garrison.size(), "garrison": Building.GARRISON_RELEASE, "action": func() -> void:
					building.set_option(Building.GARRISON_OPTION, Building.GARRISON_RELEASE)})
		for trained: String in building.trains:
			var price := building.train_cost(trained)
			var locked := Economy.age_problem(player, trained)
			if locked == "" and Economy.count_of(player, trained) >= Techs.build_limit(player, trained) and Techs.build_limit(player, trained) >= 0:
				locked = Economy.limit_problem(player, trained, building.batch(trained))
			entries.append({"unit": trained, "train": true, "cost": price, "locked": locked, "batch": building.batch(trained), "action": func() -> void:
				var problem := building.train(trained, Building.STACK_SIZE if Input.is_key_pressed(KEY_SHIFT) else 1)
				if problem != "":
					session.notice.emit("Can't train %s: %s" % [_display(trained), problem])})
		for tech: String in building.techs_offered():
			var reason := Techs.problem(player, tech)
			var queued := building.queue.has(Techs.PREFIX + tech)
			entries.append({"tech": tech, "cost": Techs.cost(player, tech), "locked": "" if queued or reason == "already being researched" else reason,
				"queued": queued, "action": func() -> void:
				var problem := building.research(tech)
				if problem != "":
					session.notice.emit("Can't research %s: %s" % [Techs.display(tech), problem])})
		if building.unit_name == TradeRoutes.POST and int(building.get_meta("socket_route", -1)) >= 0:
			var mode := str(building.get_meta("trade_mode", "XP"))
			entries.append({"label": "Coin" if mode == "XP" else "XP", "trade": true, "action": func() -> void:
				var next := "Gold" if str(building.get_meta("trade_mode", "XP")) == "XP" else "XP"
				building.set_option("trade_mode", next)
				session.notice.emit("Trading Post now trades for %s" % ("coin" if next == "Gold" else "experience"))})
		if building.gather_options.size() > 1:
			for kind: String in building.gather_options:
				entries.append({"produce": kind, "label": Economy.LABELS[kind], "action": func() -> void:
					building.set_option(Building.GATHER_CHOICE, kind)
					session.notice.emit("%s now produces %s" % [building.display_name, str(Economy.LABELS[kind]).to_lower()])})
		if Modes.has_modes(building.unit_name):
			var current := str(building.tactic_entry().get("name", ""))
			for tactic: Dictionary in Modes.choosable(building.unit_name):
				var tactic_name := str(tactic["name"])
				var reason := Modes.lock_reason(player, tactic)
				if not Modes.enabled(player, tactic):
					continue
				entries.append({"tactic": tactic_name, "label": Modes.label(tactic_name), "active": tactic_name == current, "locked": reason,
					"command": Modes.command_of(building.unit_name, tactic), "action": func() -> void:
					var problem := Modes.lock_reason(player, tactic)
					if problem != "":
						session.notice.emit("Can't use %s: %s" % [Modes.label(tactic_name), problem])
						return
					building.set_option(Building.TACTIC_OPTION, tactic_name)
					session.notice.emit("%s: %s" % [building.display_name, Modes.label(tactic_name)])})
		for command: Dictionary in CALL_TO_ARMS.commands_at(building):
			var called := str(command["tech"])
			entries.append({"tech": called, "cost": command["cost"], "locked": CALL_TO_ARMS.problem(building, called), "action": func() -> void:
				var problem: String = CALL_TO_ARMS.use(building, called)
				if problem != "":
					session.notice.emit("Can't use %s: %s" % [Techs.display(called), problem])
				elif not Net.is_client():
					session.notice.emit(CALL_TO_ARMS.done_text(building, called))})
		if Powers.current:
			for ability: Dictionary in Powers.abilities_of(building.unit_name):
				var power_name := str(ability["name"])
				entries.append({"power": power_name, "ability": ability, "label": str(ability["power"].get("display_name", power_name)), "action": func() -> void:
					var left := Powers.current.cooldown_left(building, power_name)
					if left > 0.0:
						session.notice.emit("%s is ready in %d s" % [str(ability["power"].get("display_name", power_name)), ceili(left)])
						return
					building.set_option(Powers.CAST_OPTION, "%s%s%d" % [power_name, Powers.SEPARATOR, Time.get_ticks_msec()])})
		if building.unit_name == Economy.MARKET_BUILDING:
			for kind: String in Economy.MARKET_KINDS:
				for buying: bool in [true, false]:
					entries.append({"market": kind, "buying": buying, "label": ("Buy " if buying else "Sell ") + kind,
						"cost": {"Gold": float(Economy.market_buy_cost(player, kind))} if buying else {kind: Economy.MARKET_LOT}, "action": func() -> void:
						var problem := Economy.market_trade(player, kind, buying)
						if problem != "":
							session.notice.emit("Can't %s %s: %s" % ["buy" if buying else "sell", kind.to_lower(), problem])})
		if building.unit_name == "TownCenter" and Economy.age(player) + 1 < Economy.AGE_NAMES.size() and not Economy.uses_wonders(player):
			var next := Economy.age(player) + 1
			entries.append({"age": next, "cost": Economy.next_age_cost(player), "action": func() -> void:
				var problem := Economy.start_age_up(player)
				if problem != "":
					session.notice.emit("Can't advance: %s" % problem)})
		if not building.queue.is_empty():
			entries.append({"label": "Cancel", "action": building.cancel_last})
			if building.queue.size() > 1:
				entries.append({"label": STOP_LABEL, "action": building.cancel_all})
		if Ransom.offered_at(building.unit_name):
			var ransom_problem := Ransom.problem(building, session.hero)
			entries.insert(mini(RANSOM_SLOT, entries.size()), {"ransom": true, "label": "Ransom|" + ransom_problem, "cost": Ransom.cost(player),
				"locked": ransom_problem, "action": func() -> void:
				var price := Ransom.cost(player)
				var problem := Ransom.request(building, session.hero)
				if problem != "":
					session.notice.emit(problem)
				elif not Net.is_client():
					session.notice.emit(Ransom.paid_text(session.hero, price))})
	elif session.rts.builders().is_empty() and _selected_wagon() != null:
		var wagon := _selected_wagon()
		for unit_name in wagon.special_buildings():
			var locked := Economy.limit_problem(player, unit_name)
			if locked == "" and not wagon.is_wagon():
				locked = Economy.age_problem(player, unit_name)
			entries.append({"unit": unit_name, "cost": {} if wagon.is_wagon() else Economy.price(player, unit_name), "locked": locked, "action": func() -> void:
				var problem := Economy.limit_problem(player, unit_name)
				if problem != "":
					session.notice.emit("Can't build %s: %s" % [_display(unit_name), problem])
				else:
					session.placer.begin(unit_name, wagon)})
	elif not session.rts.builders().is_empty():
		for unit_name in Economy.buildings_for(player):
			var price := Economy.price(player, unit_name)
			var locked := Economy.age_problem(player, unit_name)
			if locked == "":
				locked = Economy.limit_problem(player, unit_name)
			entries.append({"unit": unit_name, "cost": price, "locked": locked, "action": func() -> void:
				var problem := Economy.age_problem(player, unit_name)
				if problem == "":
					problem = Economy.limit_problem(player, unit_name)
				if problem != "":
					session.notice.emit("Can't build %s: %s" % [_display(unit_name), problem])
				else:
					session.placer.begin(unit_name)})
	if building == null:
		var trainer := _selected_trainer()
		if trainer:
			for trained: String in trainer.trains:
				var price := Economy.price(player, trained)
				var locked := Economy.age_problem(player, trained)
				if locked == "":
					locked = Economy.limit_problem(player, trained, 1)
				entries.append({"unit": trained, "unit_train": true, "trainer": trainer, "cost": price, "locked": locked, "action": func() -> void:
					var problem := trainer.train_unit(trained)
					if problem != "":
						session.notice.emit("Can't train %s: %s" % [_display(trained), problem])})
			if not trainer.train_queue.is_empty():
				entries.append({"label": "Cancel", "action": trainer.cancel_training})
				if trainer.train_queue.size() > 1:
					entries.append({"label": STOP_LABEL, "action": trainer.cancel_all_training})
	var owner_id := building.get_instance_id() if building else 0
	if owner_id != _page_owner:
		_page_owner = owner_id
		_page = 0
	if entries.size() > _cells.size():
		var per_page := _cells.size() - 1
		var pages := ceili(float(entries.size()) / per_page)
		_page = _page % pages
		entries = entries.slice(_page * per_page, (_page + 1) * per_page)
		entries.append({"label": "More", "more": true, "action": func() -> void: _page += 1})
	else:
		_page = 0
	var key := ",".join(entries.map(func(entry: Dictionary) -> String: return str(entry.get("unit", entry.get("tech", entry.get("label", entry.get("age", ""))))) + ("*" if entry.get("active", false) else "")))
	key += ":%d:%d" % [owner_id, _page]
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
			elif entry.has("ransom"):
				var ransom_open := str(entry.get("locked", "")) == ""
				var ransom_icon := UiArt.texture(Ransom.ICON_ART if ransom_open else Ransom.DISABLED_ART)
				if ransom_icon == null:
					ransom_icon = UiArt.texture(Ransom.ICON_ART)
				if ransom_icon == null and is_instance_valid(session.hero):
					ransom_icon = _picture(session.hero.unit_name)
				cell.texture_normal = ransom_icon if ransom_icon else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if ransom_icon else Ransom.verb(session.hero).capitalize()
				cell.tooltip_text = "%s\n%s" % [Ransom.rollover(session.hero), Economy.cost_text(entry["cost"])]
				if not ransom_open:
					cell.tooltip_text += "\n" + str(entry["locked"])
			elif entry.has("produce"):
				var produce_art := "art/ui/command/generate_%s_icon" % ("coin" if entry["produce"] == "Gold" else str(entry["produce"]).to_lower())
				var produce_icon := UiArt.texture(produce_art)
				cell.texture_normal = produce_icon if produce_icon else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if produce_icon else str(entry["label"])
				cell.tooltip_text = "Produce %s (%.1f a second)" % [str(entry["label"]).to_lower(), float(building.gather_options[entry["produce"]])]
			elif entry.has("tactic"):
				var mode_icon := Techs.command_icon(entry["command"], bool(entry["active"]))
				cell.texture_normal = mode_icon if mode_icon else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if mode_icon else str(entry["label"]).left(8)
				cell.tooltip_text = str(entry["label"]) + (" (current)" if entry["active"] else "")
				if str(entry["command"].get("rollover", "")) != "":
					cell.tooltip_text += "\n" + str(entry["command"]["rollover"])
				if Modes.is_dance_building(building.unit_name) and Modes.current:
					cell.tooltip_text += "\nDancers: %d" % Modes.current.dancers(building)
				if str(entry.get("locked", "")) != "":
					cell.tooltip_text += "\n" + str(entry["locked"]).capitalize()
			elif entry.has("unit_power"):
				var unit_power: Dictionary = entry["ability"]["power"]
				var unit_icon_path: Variant = unit_power.get("icon")
				var unit_icon: Texture2D = AssetCache.texture(unit_icon_path) if unit_icon_path is String and unit_icon_path != "" else null
				cell.texture_normal = unit_icon if unit_icon else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if unit_icon else str(entry["label"]).left(8)
				cell.tooltip_text = "%s\n%s\nRecharges in %d s" % [str(entry["label"]), str(unit_power.get("rollover", "")), roundi(float(entry["ability"]["rof"]))]
			elif entry.has("power"):
				var power_data: Dictionary = entry["ability"]["power"]
				var power_icon_path: Variant = power_data.get("icon")
				var power_icon: Texture2D = AssetCache.texture(power_icon_path) if power_icon_path is String and power_icon_path != "" else null
				cell.texture_normal = power_icon if power_icon else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if power_icon else str(entry["label"]).left(8)
				cell.tooltip_text = "%s\n%s\nLasts %d s, recharges in %d s" % [str(entry["label"]), str(power_data.get("rollover", "")),
					roundi(Techs._number(power_data.get("activetime", Powers.DEFAULT_ACTIVE))), roundi(float(entry["ability"]["rof"]))]
			elif entry.has("garrison"):
				var bell := AssetCache.texture(BELL_ICON)
				var ringing := str(entry["garrison"]) == Building.GARRISON_RING
				cell.texture_normal = bell if bell else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if ringing and bell else ("Out" if bell else str(entry["label"]))
				cell.tooltip_text = ("Garrison: every villager within %d m runs into the %s and is safe inside" % [roundi(Building.BELL_REACH), building.display_name]) if ringing 					else "Release: everyone inside comes out and goes back to what they were doing (%d inside)" % building.garrison.size()
			elif entry.has("market"):
				var art := "art/ui/command/trade_%s_%s" % ["buy" if entry["buying"] else "sell", str(entry["market"]).to_lower()]
				var market_icon := UiArt.texture(art)
				cell.texture_normal = market_icon if market_icon else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if market_icon else str(entry["label"])
				var player_id := session.hero.player
				cell.tooltip_text = "%s: %s" % [entry["label"], ("100 for %d coin" % Economy.market_buy_cost(player_id, str(entry["market"]))) if entry["buying"]
					else ("100 for %d coin" % Economy.market_sell_gain(player_id, str(entry["market"])))]
			elif entry.has("tech"):
				var tech := str(entry["tech"])
				var tech_icon := Techs.icon(tech)
				cell.texture_normal = tech_icon if tech_icon else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if tech_icon else Techs.display(tech).left(8)
				cell.tooltip_text = "%s\n%s, %d s" % [Techs.display(tech), Economy.cost_text(entry["cost"]), roundi(Techs.points(player, tech))]
				if Techs.rollover(tech) != "":
					cell.tooltip_text += "\n" + Techs.rollover(tech)
				if str(entry.get("locked", "")) != "":
					cell.tooltip_text += "\n" + str(entry["locked"]).capitalize()
					var age := Techs.required_age(tech)
					_cell_labels[index].text = Economy.AGE_NUMERALS[age] if Economy.age(player) < age else ""
			else:
				cell.texture_normal = _icon(unit_name) if unit_name != "" else UiArt.texture("art/ui/ingame/ingame/button")
				_cell_labels[index].text = "" if unit_name != "" else str(entry.get("label", ""))
				cell.tooltip_text = ("%s\n%s" % [_display(unit_name), Economy.cost_text(entry["cost"])]) if unit_name != "" else str(LABEL_TIPS.get(str(entry.get("label", "")), entry.get("label", "")))
				if int(entry.get("batch", 1)) > 1:
					cell.tooltip_text += "\nTrains %d at once" % int(entry["batch"])
					_cell_labels[index].text = "x%d" % int(entry["batch"])
				if entry.get("more", false):
					cell.tooltip_text = "Show more commands"
				if str(entry.get("locked", "")) != "":
					cell.tooltip_text += "\n" + str(entry["locked"]).capitalize()
					if Economy.age_problem(player, unit_name) != "":
						_cell_labels[index].text = Economy.AGE_NUMERALS[Economy.required_age(unit_name, player)]
			cell.pressed.connect(entry["action"])
	var aging := Economy.age_progress(player)
	for index in mini(entries.size(), _cells.size()):
		var entry := entries[index]
		var bar := _cell_bars[index]
		bar.visible = false
		_cell_counts[index].text = ""
		if str(entry.get("locked", "")) != "":
			_cells[index].modulate = Color(0.3, 0.28, 0.28)
		elif entry.has("age") and aging >= 0.0:
			_cells[index].modulate = Color(0.6, 0.6, 0.45)
			_cell_labels[index].text = "%d %%" % floori(aging * 100.0)
			bar.visible = true
			_set_bar(bar, aging)
		elif entry.has("unit_power") and Powers.current:
			var recharged := Powers.current.cooldown_fraction(entry["caster"], entry["ability"])
			_cells[index].modulate = Color.WHITE if recharged >= 1.0 else Color(0.5, 0.5, 0.55)
			if recharged < 1.0:
				bar.visible = true
				_set_bar(bar, recharged)
		elif entry.has("power") and Powers.current:
			var charged := Powers.current.cooldown_fraction(building, entry["ability"])
			_cells[index].modulate = Color.WHITE if charged >= 1.0 else Color(0.5, 0.5, 0.55)
			if charged < 1.0:
				bar.visible = true
				_set_bar(bar, charged)
				_cell_counts[index].text = str(ceili(Powers.current.cooldown_left(building, str(entry["power"]))))
		elif entry.has("tactic"):
			_cells[index].modulate = ACTIVE_MODE_TINT if entry["active"] else Color.WHITE
			if entry["active"] and Modes.current:
				var spawned := Modes.current.spawn_fraction(building)
				if spawned >= 0.0:
					bar.visible = true
					_set_bar(bar, spawned)
				if Modes.is_dance_building(building.unit_name):
					_cell_counts[index].text = str(Modes.current.dancers(building))
		elif entry.has("cost"):
			_cells[index].modulate = Color.WHITE if Economy.can_afford(player, entry["cost"]) else Color(0.45, 0.4, 0.4)
		if entry.get("train", false):
			var count := building.queued_count(str(entry["unit"]))
			_cell_counts[index].text = str(count) if count > 0 else ""
			if count > 0 and Building.entry_name(building.queue[0]) == str(entry["unit"]):
				bar.visible = true
				_set_bar(bar, building.train_fraction())
		if entry.get("unit_train", false) and is_instance_valid(entry["trainer"]):
			var trainer_unit: Unit = entry["trainer"]
			var waiting := trainer_unit.train_queue.count(str(entry["unit"]))
			_cell_counts[index].text = str(waiting) if waiting > 0 else ""
			if waiting > 0 and trainer_unit.train_queue[0] == str(entry["unit"]):
				bar.visible = true
				_set_bar(bar, trainer_unit.unit_train_fraction())
		if entry.get("queued", false):
			_cells[index].modulate = Color(0.75, 0.75, 0.6)
			if building.queue[0] == Techs.PREFIX + str(entry["tech"]):
				bar.visible = true
				_set_bar(bar, building.train_fraction())


func _selected_trainer() -> Unit:
	for unit: Unit in session.rts.selected:
		if is_instance_valid(unit) and unit.player == session.hero.player and unit.can_train():
			return unit
	return null


func _selected_wagon() -> Unit:
	for unit: Unit in session.rts.selected:
		if is_instance_valid(unit) and unit.is_alive() and unit.player == session.hero.player and not unit.special_buildings().is_empty():
			return unit
	return null


func _update_info() -> void:
	var building := session.rts.selected_building
	var units := session.rts.selected
	var looked: Node3D = session.rts.inspected if is_instance_valid(session.rts.inspected) else null
	if not session.in_rts():
		units = [session.hero]
		building = null
		looked = null
	var show := building != null or not units.is_empty() or looked != null
	for node: Control in [_portrait, _title, _health, _details, _group_row, _queue_row]:
		node.visible = show
	_show_abilities(_ability_owner(units) if show and building == null and not (looked and units.is_empty()) else null)
	if not show:
		_set_work_rows([])
		return
	if looked and building == null and units.is_empty():
		_show_inspected(looked)
		return
	if building:
		_portrait.texture = _picture(building.unit_name)
		_title.text = building.display_name
		_health.value = building.hp / maxf(building.max_hp, 1.0) * 100.0
		var text := "HP %d / %d" % [ceili(building.hp), ceili(building.max_hp)]
		if building.pop_cap > 0 and building.is_complete():
			text += "  -  houses %d" % building.pop_cap
		for kind: String in building.autogather:
			text += "\n+%.2f %s per second" % [float(building.autogather[kind]), Economy.LABELS.get(kind, kind)]
		_details.text = text
		_set_work_rows(_building_work(building))
		_set_queue(building.queue.slice(1) if building.player == session.hero.player and building.is_complete() else [])
		_set_groups({})
		return
	_set_work_rows([])
	_set_queue([])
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


func _ability_owner(units: Array) -> Unit:
	if Powers.current == null:
		return null
	for entry: Variant in units:
		var unit := entry as Unit
		if is_instance_valid(unit) and unit.player == session.hero.player and not Powers.unit_abilities(unit).is_empty():
			return unit
	return null


func _show_abilities(caster: Unit) -> void:
	var abilities: Array = Powers.unit_abilities(caster) if caster else []
	var key := "%d:%s" % [caster.get_instance_id() if caster else 0, ",".join(abilities.map(func(ability: Dictionary) -> String: return str(ability["name"])))]
	if key != _ability_key:
		_ability_key = key
		_ability_caster = caster
		for child in _ability_row.get_children():
			child.queue_free()
		for ability: Dictionary in abilities:
			_ability_row.add_child(_ability_button(caster, ability))
	_ability_row.visible = not abilities.is_empty()
	_place(_details, INFO_RECT.position + Vector2(DETAILS_INSET, PORTRAIT + 6 + (ABILITY_SIZE + ABILITY_GAP if _ability_row.visible else 0.0)))
	if abilities.is_empty() or Powers.current == null:
		return
	for index in mini(_ability_row.get_child_count(), abilities.size()):
		var button := _ability_row.get_child(index) as TextureButton
		var ability: Dictionary = abilities[index]
		var recharged := Powers.current.cooldown_fraction(caster, ability)
		button.modulate = Color.WHITE if recharged >= 1.0 else Color(0.5, 0.5, 0.55)
		var left := Powers.current.cooldown_left(caster, str(ability["name"]))
		(button.get_child(0) as Label).text = str(ceili(left)) if left > 0.0 else ""


func _ability_button(caster: Unit, ability: Dictionary) -> TextureButton:
	var power_name := str(ability["name"])
	var power: Dictionary = ability["power"]
	var title := str(power.get("display_name", power_name))
	var icon_path: Variant = power.get("icon")
	var icon: Texture2D = AssetCache.texture(icon_path) if icon_path is String and icon_path != "" else null
	var button := TextureButton.new()
	button.texture_normal = icon if icon else UiArt.texture("art/ui/ingame/ingame/button")
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.custom_minimum_size = Vector2(ABILITY_SIZE, ABILITY_SIZE)
	button.tooltip_text = "%s\n%s\nRecharges in %d s" % [title, str(power.get("rollover", "")), roundi(float(ability["rof"]))]
	var timer := _label(Vector2.ZERO, Vector2(ABILITY_SIZE, ABILITY_SIZE), 12, HORIZONTAL_ALIGNMENT_CENTER)
	timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer.reparent(button, false)
	button.pressed.connect(func() -> void:
		if not is_instance_valid(caster) or Powers.current == null:
			return
		var left := Powers.current.cooldown_left(caster, power_name)
		if left > 0.0:
			session.notice.emit("%s is ready in %d s" % [title, ceili(left)])
		elif Powers.needs_target(ability) or (str(ability["kind"]) == Powers.REVEAL and str(power.get("alwaysaddtoplayer", "")) != "1"):
			session.rts.pending_power = {"caster": caster, "power": power_name}
			session.notice.emit("%s: click a target" % title)
		else:
			session.cast_power(caster, power_name, null, caster.global_position))
	return button


func _show_inspected(target: Node3D) -> void:
	_set_queue([])
	_set_groups({})
	var site := target as ResourceSite
	if site:
		_portrait.texture = _picture(site.unit_name)
		_title.text = site.display_name
		var life := _animal_hitpoints(site)
		_health.visible = life > 0.0
		_health.value = 100.0
		var lines: Array[String] = []
		if life > 0.0:
			lines.append("HP %d / %d" % [ceili(life), ceili(life)])
		elif site.huntable:
			lines.append("Slain")
		if site.herd and site.owner_player > 0:
			lines.append("Herded by %s" % _owner_name(site.owner_player))
		_details.text = "\n".join(lines)
		_set_work_rows([_resource_row(site)])
		return
	_set_work_rows([])
	var unit := target as Unit
	if unit:
		_portrait.texture = unit.visual.portrait() if unit.visual else _picture(unit.unit_name)
		_title.text = unit.display_name()
		_health.visible = true
		_health.value = unit.hp / maxf(unit.max_hp, 1.0) * 100.0
		_details.text = "HP %d / %d\n%s" % [ceili(unit.hp), ceili(unit.max_hp), _owner_name(unit.player)]
		return
	var structure := target as Building
	if structure:
		_portrait.texture = _picture(structure.unit_name)
		_title.text = structure.display_name
		_health.visible = true
		_health.value = structure.hp / maxf(structure.max_hp, 1.0) * 100.0
		_details.text = "HP %d / %d%s\n%s" % [ceili(structure.hp), ceili(structure.max_hp),
			"" if structure.is_complete() else "  -  %d %% built" % floori(structure.percent()), _owner_name(structure.player)]


func _resource_row(site: ResourceSite) -> Dictionary:
	var label := str(Economy.LABELS.get(site.kind, site.kind))
	var icon := UiArt.texture(RESOURCE_ICON % site.kind.to_lower())
	if is_inf(site.amount):
		return {"icon": icon, "caption": "%s: unlimited" % label, "value": 1.0}
	var full := maxf(site.capacity if site.herd else site.initial, site.amount)
	return {"icon": icon, "caption": "%s %d / %d" % [label, ceili(site.amount), roundi(full)], "value": site.amount / maxf(full, 1.0)}


func _animal_hitpoints(site: ResourceSite) -> float:
	if not site.types.has(ANIMAL_TYPE) or not (site.alive or site.herd):
		return 0.0
	var proto: Dictionary = AssetCache.unit(site.unit_name).get("proto", {})
	return float(proto.get("maxhitpoints", proto.get("initialhitpoints", 0.0)))


func _owner_name(who: int) -> String:
	if who == session.hero.player:
		return "You"
	if who <= 0 or who == GameConfig.GUARDIAN_PLAYER:
		return "Nature"
	var label := str(MatchSetup.slot_of(who).get("name", ""))
	if label == "":
		label = "Player %d" % who
	return "%s (%s)" % [label, "enemy" if GameConfig.is_enemy(session.hero.player, who) else "ally"]


func _building_work(building: Building) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var player := session.hero.player
	if building.player != player:
		return rows
	if not building.is_complete():
		rows.append({"icon": _icon(building.unit_name), "caption": "Building %s" % building.display_name, "value": building.percent() / 100.0})
	elif not building.queue.is_empty():
		var training: String = Building.entry_name(building.queue[0])
		var more := building.queued_units() - building.entry_units(building.queue[0])
		var verb := "Researching" if Building.is_tech_entry(training) else "Training"
		var amount := building.entry_units(building.queue[0])
		rows.append({"icon": _icon(training), "caption": "%s %s%s%s" % [verb, "%d " % amount if amount > 1 else "", _display(training), "  (+%d queued)" % more if more > 0 else ""],
			"value": building.train_fraction()})
	var transit := HomeCity.in_transit(player)
	if building.unit_name == "TownCenter" and building.is_complete() and not transit.is_empty():
		var card := str(transit["card"])
		rows.append({"icon": Techs.icon(card), "caption": "Shipment: %s  (%d s)%s" % [Techs.display(card), ceili(float(transit["left"])), HomeCity.queued_text(player)],
			"value": 1.0 - float(transit["left"]) / HomeCity.SHIPMENT_SECONDS})
	if building.is_complete() and building.maintained_unit() != "":
		var spawned := building.maintained_unit()
		var waiting := Economy.limit_problem(player, spawned)
		rows.append({"icon": _icon(spawned), "caption": "Next %s%s" % [_display(spawned), "  (%s)" % waiting if waiting != "" else ""],
			"value": building.maintain_fraction()})
	var aging := Economy.age_progress(player)
	if building.unit_name == "TownCenter" and building.is_complete() and aging >= 0.0:
		var next := mini(Economy.age(player) + 1, Economy.AGE_NAMES.size() - 1)
		var age_art: String = AGE_ICONS[clampi(next, 0, AGE_ICONS.size() - 1)]
		rows.append({"icon": UiArt.texture(age_art), "caption": "Advancing to the %s" % Economy.AGE_NAMES[next], "value": aging})
	return rows


func _set_work_rows(rows: Array[Dictionary]) -> void:
	var lines := _details.text.count("\n") + 1 if _details.visible and _details.text != "" else 0
	var first: float = WORK_ROW_TOPS[0]
	var second: float = WORK_ROW_TOPS[1]
	var step := second - first
	var top := maxf(first, _details.position.y - INFO_RECT.position.y + lines * DETAILS_LINE + ROW_GAP)
	var bottom := top - ROW_GAP
	for index in _work_rows.size():
		var row := _work_rows[index]
		var root := row["root"] as Control
		root.visible = index < rows.size()
		_place(root, INFO_RECT.position + Vector2(DETAILS_INSET, top + index * step))
		if not root.visible:
			continue
		bottom = top + index * step + WORK_ROW_HEIGHT
		var data := rows[index]
		var icon := row["icon"] as TextureRect
		if icon.texture != data["icon"]:
			icon.texture = data["icon"]
		(row["caption"] as Label).text = str(data["caption"])
		var value := clampf(float(data["value"]), 0.0, 1.0)
		_set_bar(row["bar"] as Panel, value)
		(row["percent"] as Label).text = "%d %%" % floori(value * 100.0)
	_rows_bottom = bottom


func _set_queue(waiting: Array) -> void:
	_place(_queue_row, INFO_RECT.position + Vector2(DETAILS_INSET, maxf(QUEUE_TOP, _rows_bottom + ROW_GAP)))
	var groups: Array = []
	for entry: Variant in waiting:
		var named := Building.entry_name(str(entry))
		if not groups.is_empty() and groups[-1][0] == named:
			groups[-1][1] += Building.entry_stack(str(entry))
		else:
			groups.append([named, Building.entry_stack(str(entry))])
	var key := str(groups)
	if _queue_row.get_meta("key", "") == key:
		return
	_queue_row.set_meta("key", key)
	for child in _queue_row.get_children():
		child.queue_free()
	for group: Array in groups:
		var icon := TextureRect.new()
		icon.texture = _icon(group[0])
		icon.custom_minimum_size = Vector2(QUEUE_ICON, QUEUE_ICON)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.tooltip_text = "%s x%d queued" % [_display(group[0]), group[1]]
		var count := Label.new()
		count.text = str(group[1]) if group[1] > 1 else ""
		count.add_theme_font_size_override("font_size", 12)
		count.add_theme_color_override("font_color", UiArt.GOLD)
		count.add_theme_color_override("font_outline_color", UiArt.SHADOW)
		count.add_theme_constant_override("outline_size", 4)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.position = Vector2(QUEUE_ICON - 20, -4)
		count.size = Vector2(18, 14)
		icon.add_child(count)
		_queue_row.add_child(icon)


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
	if Building.is_tech_entry(unit_name):
		return Techs.icon(Building.tech_of(unit_name))
	var path := str(AssetCache.unit(unit_name).get("ui", {}).get("icon", ""))
	return AssetCache.texture(path) if path != "" else null


func _picture(unit_name: String) -> Texture2D:
	var ui: Dictionary = AssetCache.unit(unit_name).get("ui", {})
	var path := str(ui.get("portrait", ui.get("icon", "")))
	return AssetCache.texture(path) if path != "" else null


func _display(unit_name: String) -> String:
	if Building.is_tech_entry(unit_name):
		return Techs.display(Building.tech_of(unit_name))
	return Techs.unit_display(session.hero.player if session and is_instance_valid(session.hero) else GameConfig.local_player, unit_name)


func idle_settlers() -> Array[Unit]:
	return _idle_settlers()


func select_idle() -> void:
	_select_idle()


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
