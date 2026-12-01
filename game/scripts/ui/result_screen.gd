extends Control

signal closed

const MENU_SCENE := "res://scenes/menu.tscn"
const WIN_SOUND := "Win"
const LOSE_SOUND := "Lose"
const PANEL_WIDTH := 460.0
const STATS_WIDTH := 1000.0
const NAME_WIDTH := 250.0
const TABLE_HEIGHT := 230.0
const ROW_HEIGHT := 30.0
const SWATCH := Vector2(14, 14)
const CELL_SIZE := 15
const HEADER_SIZE := 14
const VICTORY_COLOR := Color(0.98, 0.86, 0.42)
const DEFEAT_COLOR := Color(0.9, 0.35, 0.3)
const LOCAL_ROW := Color(1.0, 0.9, 0.6, 0.08)
const OUT_COLOR := Color(0.7, 0.62, 0.55)
const AGE_SHORT := ["Discovery", "Colonial", "Fortress", "Industrial", "Imperial"]
const NONE := "-"
const OUT_LABELS := {"defeated": "defeated", "resigned": "resigned", "monopoly": "lost to a monopoly"}
const TABS := ["Score", "Military", "Economy", "Technology"]
const COLUMNS := {
	"Score": [["Military", "score.military"], ["Economy", "score.economy"], ["Technology", "score.technology"], ["Total", "score.total"], ["Home City XP", "xp"]],
	"Military": [["Units killed", "kills"], ["Units lost", "losses"], ["Buildings razed", "razed"], ["Buildings lost", "buildings_lost"], ["Largest army", "peak_army"]],
	"Economy": [["Food", "Food"], ["Wood", "Wood"], ["Coin", "Gold"], ["Settlers trained", "settlers"], ["Units trained", "trained"], ["Buildings built", "built"]],
	"Technology": [["Age reached", "age"], ["Colonial", "ages.1"], ["Fortress", "ages.2"], ["Industrial", "ages.3"], ["Imperial", "ages.4"], ["Techs", "techs"], ["Shipments", "shipments"]],
}
const TIMELINE_TAB := "Timeline"

var result := "victory"
var reason := ""
var xp := 0
var minutes := 0.0
var report: Dictionary = {}
var sound := true
var tabs: TabContainer = null
var _mouse_mode := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var rows := _rows()
	panel.custom_minimum_size = Vector2(minf(STATS_WIDTH, get_viewport_rect().size.x - 24.0) if not rows.is_empty() else PANEL_WIDTH, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var title := UiArt.title_label("Victory!" if result == "victory" else "Defeat", 50)
	title.add_theme_color_override("font_color", VICTORY_COLOR if result == "victory" else DEFEAT_COLOR)
	column.add_child(title)
	column.add_child(_line(reason, 18))
	column.add_child(_line("Game length %s    +%d Home City XP" % [_clock(minutes * 60.0), xp], 15))
	if not rows.is_empty():
		tabs = TabContainer.new()
		tabs.custom_minimum_size = Vector2(0, TABLE_HEIGHT)
		tabs.focus_mode = Control.FOCUS_NONE
		column.add_child(tabs)
		for tab: String in TABS:
			tabs.add_child(_table(tab, rows))
		var timeline := Timeline.new()
		timeline.name = TIMELINE_TAB
		timeline.samples = report.get("samples", [])
		timeline.rows = rows
		tabs.add_child(timeline)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	buttons.add_child(_button("Keep Playing", close))
	buttons.add_child(_button("Main Menu", _to_menu))
	if sound:
		Sfx.play_flat(WIN_SOUND if result == "victory" else LOSE_SOUND)


func show_tab(tab: String) -> void:
	if tabs == null:
		return
	for index in tabs.get_tab_count():
		if tabs.get_tab_title(index) == tab:
			tabs.current_tab = index


func _rows() -> Array:
	var rows: Array = (report.get("rows", []) as Array).duplicate()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var team_a := int(a.get("team", 0)) if int(a.get("team", 0)) > 0 else 99 + int(a.get("player", 0))
		var team_b := int(b.get("team", 0)) if int(b.get("team", 0)) > 0 else 99 + int(b.get("player", 0))
		return team_a < team_b if team_a != team_b else int(a.get("player", 0)) < int(b.get("player", 0)))
	return rows


func _table(tab: String, rows: Array) -> Control:
	var columns: Array = COLUMNS[tab]
	var body := VBoxContainer.new()
	body.name = tab
	body.add_theme_constant_override("separation", 2)
	var header := HBoxContainer.new()
	header.add_child(_cell("Player", NAME_WIDTH, HEADER_SIZE, UiArt.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	for entry: Array in columns:
		header.add_child(_cell(str(entry[0]), 0.0, HEADER_SIZE, UiArt.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	body.add_child(header)
	for row: Dictionary in rows:
		var holder := PanelContainer.new()
		var fill := StyleBoxFlat.new()
		fill.bg_color = LOCAL_ROW if int(row.get("player", 0)) == GameConfig.local_player else Color(0, 0, 0, 0)
		holder.add_theme_stylebox_override("panel", fill)
		holder.custom_minimum_size = Vector2(0, ROW_HEIGHT)
		var line := HBoxContainer.new()
		holder.add_child(line)
		line.add_child(_name_cell(row))
		for entry: Array in columns:
			line.add_child(_cell(_value(row, str(entry[1])), 0.0, CELL_SIZE, UiArt.PARCHMENT, HORIZONTAL_ALIGNMENT_CENTER))
		body.add_child(holder)
	return body


func _name_cell(row: Dictionary) -> Control:
	var box := HBoxContainer.new()
	box.custom_minimum_size = Vector2(NAME_WIDTH, 0)
	box.add_theme_constant_override("separation", 8)
	var swatch := ColorRect.new()
	swatch.color = row.get("color", Color.GRAY)
	swatch.custom_minimum_size = SWATCH
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	SkirmishLobby.swatch_edge(swatch)
	box.add_child(swatch)
	var flag := SkirmishLobby.flag_icon(str(row.get("nation", "")))
	if flag:
		var badge := TextureRect.new()
		badge.texture = flag
		badge.custom_minimum_size = Vector2(SkirmishLobby.FLAG_ICON)
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(badge)
	var out := str(row.get("out", ""))
	var text := "%s  (%s%s)" % [str(row.get("name", "")), str(row.get("civ", "")), (", " + str(OUT_LABELS.get(out, out))) if out != "" else ""]
	var label := _cell(text, 0.0, CELL_SIZE, OUT_COLOR if out != "" else UiArt.PARCHMENT, HORIZONTAL_ALIGNMENT_LEFT)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(label)
	return box


func _value(row: Dictionary, key: String) -> String:
	if key == "age":
		return AGE_SHORT[clampi(int(row.get("age", 0)), 0, AGE_SHORT.size() - 1)]
	if key.begins_with("ages."):
		var ages: Dictionary = row.get("ages", {})
		var age := int(key.get_slice(".", 1))
		return _clock(float(ages[age])) if ages.has(age) else NONE
	if key.begins_with("score."):
		return str(int((row.get("score", {}) as Dictionary).get(key.get_slice(".", 1), 0)))
	return str(int(row.get(key, 0)))


func _cell(text: String, width: float, font_size: int, color: Color, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if width > 0.0:
		label.custom_minimum_size = Vector2(width, 0)
	else:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_stretch_ratio = 1.0
	return label


static func _clock(seconds: float) -> String:
	var whole := maxi(roundi(seconds), 0)
	return "%d:%02d" % [whole / 60, whole % 60]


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


class Timeline extends Control:
	const LEFT := 56.0
	const RIGHT := 170.0
	const TOP := 8.0
	const BOTTOM := 26.0
	const LINES := 4
	const LABEL_SIZE := 13
	const AGE_DOT := 3.5
	const GRID := Color(1.0, 0.9, 0.7, 0.12)
	const STEPS := [1, 2, 5]

	var samples: Array = []
	var rows: Array = []

	func _ready() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		var font := get_theme_default_font()
		var area := Rect2(Vector2(LEFT, TOP), size - Vector2(LEFT + RIGHT, TOP + BOTTOM))
		if area.size.x <= 10.0 or area.size.y <= 10.0:
			return
		draw_rect(area, Color(0, 0, 0, 0.25))
		var end_time := 1.0
		var top := 1
		for sample: Dictionary in samples:
			end_time = maxf(end_time, float(sample["t"]))
			for player: Variant in sample["scores"]:
				top = maxi(top, int(sample["scores"][player]))
		top = _nice(top)
		for index in LINES + 1:
			var y := area.position.y + area.size.y * (1.0 - float(index) / LINES)
			draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), GRID, 1.0)
			draw_string(font, Vector2(4.0, y + 5.0), str(top * index / LINES), HORIZONTAL_ALIGNMENT_RIGHT, LEFT - 10.0, LABEL_SIZE, UiArt.GOLD_DIM)
		for index in LINES + 1:
			var x := area.position.x + area.size.x * float(index) / LINES
			draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), GRID, 1.0)
			var text := "%d:%02d" % [roundi(end_time * index / LINES) / 60, roundi(end_time * index / LINES) % 60]
			draw_string(font, Vector2(x - 30.0, area.end.y + 18.0), text, HORIZONTAL_ALIGNMENT_CENTER, 60.0, LABEL_SIZE, UiArt.GOLD_DIM)
		draw_rect(area, Color(UiArt.PANEL_EDGE, 0.7), false, 1.0)
		var legend_y := area.position.y + 6.0
		for row: Dictionary in rows:
			var player := int(row.get("player", 0))
			var color: Color = row.get("color", Color.GRAY)
			var points := PackedVector2Array()
			for sample: Dictionary in samples:
				points.append(_point(area, float(sample["t"]), float((sample["scores"] as Dictionary).get(player, 0)), end_time, top))
			if points.size() >= 2:
				draw_polyline(points, Color(0, 0, 0, 0.6), 4.0, true)
				draw_polyline(points, color, 2.0, true)
			var ages: Dictionary = row.get("ages", {})
			for age: Variant in ages:
				var at := float(ages[age])
				draw_circle(_point(area, at, _score_at(player, at), end_time, top), AGE_DOT, color.lightened(0.4))
			draw_rect(Rect2(Vector2(area.end.x + 12.0, legend_y - 9.0), Vector2(12, 12)), color)
			draw_string(font, Vector2(area.end.x + 30.0, legend_y + 2.0), str(row.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, RIGHT - 34.0, LABEL_SIZE, UiArt.PARCHMENT)
			legend_y += 20.0
		draw_string(font, Vector2(area.end.x + 12.0, area.end.y - 4.0), "Dots: age reached", HORIZONTAL_ALIGNMENT_LEFT, RIGHT - 14.0, LABEL_SIZE - 1, UiArt.GOLD_DIM)

	func _point(area: Rect2, time: float, score: float, end_time: float, top: int) -> Vector2:
		return area.position + Vector2(clampf(time / end_time, 0.0, 1.0) * area.size.x, area.size.y * (1.0 - clampf(score / float(top), 0.0, 1.0)))

	func _score_at(player: int, time: float) -> float:
		var before: Dictionary = {}
		for sample: Dictionary in samples:
			if float(sample["t"]) >= time:
				if before.is_empty():
					return float((sample["scores"] as Dictionary).get(player, 0))
				var span := maxf(float(sample["t"]) - float(before["t"]), 0.001)
				var weight := (time - float(before["t"])) / span
				return lerpf(float((before["scores"] as Dictionary).get(player, 0)), float((sample["scores"] as Dictionary).get(player, 0)), weight)
			before = sample
		return float((before.get("scores", {}) as Dictionary).get(player, 0)) if not before.is_empty() else 0.0

	static func _nice(value: int) -> int:
		var scale := 1
		for _power in 12:
			for step: int in STEPS:
				if step * scale * LINES >= value:
					return step * scale * LINES
			scale *= 10
		return value
