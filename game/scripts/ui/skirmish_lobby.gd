class_name SkirmishLobby
extends Control

signal closed
signal launch

const KINDS := ["Open", "Closed", "Bot"]
const KIND_VALUES := ["open", "closed", "bot"]
const ROW_HEIGHT := 34.0
const CELL_GAP := 6
const CELL_PAD := 2
const ROW_FONT := 15
const COLUMNS := {"swatch": 10.0, "player": 214.0, "civ": 160.0, "color": 112.0, "team": 62.0, "level": 112.0}
const HEADERS := [["swatch", ""], ["player", "Player"], ["civ", "Nation"], ["color", "Color"], ["team", "Team"], ["level", "Level"]]
const FLAG_ART := "art/ui/ingame/flag_%s_large_normal"
const FLAG_ICON := Vector2i(24, 18)
const SWATCH_ICON := Vector2i(18, 12)
const SWATCH_EDGE := Color(0.05, 0.03, 0.02)
const TEXT_INSET := 10
const DROPDOWN_STATES := ["normal", "hover", "pressed", "disabled"]
const PREVIEW_SIDE := 196.0
const START_DOT := 5.0
const FILTER_WIDTH := 150.0
const HANDMADE_NOTE := "The 3rdAge practice map: two towns, a river with two fords and a plateau."
const CAMPAIGN_NOTE := "Original campaign map from your install. Towns are placed on open ground near the scenario's player areas."
const RANDOM_NOTE := "Random map from your install."
const CUSTOM_NOTE := "Custom map from your maps folder."

static var _flags: Dictionary = {}
static var _styles: Dictionary = {}

var start_lan := false
var _rows: Array[Dictionary] = []
var _maps: Array[Dictionary] = []
var _map_list: ItemList = null
var _map_ids: Array[String] = []
var _filter: OptionButton = null
var _map_title: Label = null
var _map_facts: Label = null
var _map_info: Label = null
var _preview: TextureRect = null
var _preview_note: Label = null
var _markers: Control = null
var _shown_map := ""
var _lan_box: CheckBox = null
var _lan_panel: VBoxContainer = null
var _games: ItemList = null
var _address: LineEdit = null
var _status: Label = null
var _chat_log: RichTextLabel = null
var _chat_edit: LineEdit = null
var _start: Button = null
var _problem: Label = null
var _refreshing := false
var _fog_box: CheckBox = null
var _cheat_box: CheckBox = null


func _ready() -> void:
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var panel := PanelContainer.new()
	margin.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	column.add_child(UiArt.title_label("Skirmish", 36))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 22)
	column.add_child(body)
	body.add_child(_players_panel())
	body.add_child(_side_panel())
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	column.add_child(footer)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(170, 38)
	back.pressed.connect(_back)
	footer.add_child(back)
	_problem = Label.new()
	_problem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_problem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_problem.add_theme_color_override("font_color", Color(1, 0.6, 0.45))
	footer.add_child(_problem)
	_start = Button.new()
	_start.text = "Start Game"
	_start.custom_minimum_size = Vector2(200, 38)
	_start.pressed.connect(_start_game)
	footer.add_child(_start)
	MatchSetup.changed.connect(_refresh)
	Lan.games_changed.connect(_refresh_games)
	Lan.status_changed.connect(func(text: String) -> void: _status.text = text)
	Lan.chat_received.connect(func(line: String) -> void: _chat_log.append_text(line + "\n"))
	if start_lan:
		_lan_box.button_pressed = true
	set_process(false)
	_rebuild_map_list()
	_refresh()


func _process(_delta: float) -> void:
	_update_preview()


static func flag_icon(civ: String) -> Texture2D:
	if Factions.is_faction(civ):
		return Factions.icon(civ, FLAG_ICON)
	if _flags.has(civ):
		return _flags[civ]
	var key := civ.to_lower().trim_prefix("xp")
	var source := UiArt.texture(FLAG_ART % key)
	if source == null:
		source = UiArt.texture(FLAG_ART % key.trim_suffix("s"))
	var icon: Texture2D = null
	if source:
		var image := source.get_image()
		if image.is_compressed():
			image.decompress()
		image.clear_mipmaps()
		image.convert(Image.FORMAT_RGBA8)
		var used := image.get_used_rect()
		if used.has_area():
			image = image.get_region(used)
		image.resize(FLAG_ICON.x, FLAG_ICON.y, Image.INTERPOLATE_LANCZOS)
		icon = ImageTexture.create_from_image(image)
	_flags[civ] = icon
	return icon


static func _dropdown_style(state: String) -> StyleBox:
	if not _styles.has(state):
		var style := UiArt.theme().get_stylebox(state, "OptionButton").duplicate() as StyleBox
		style.content_margin_left = TEXT_INSET
		_styles[state] = style
	return _styles[state]


static func swatch_edge(swatch: ColorRect) -> ReferenceRect:
	var edge := ReferenceRect.new()
	edge.editor_only = false
	edge.border_color = UiArt.GOLD_DIM
	edge.border_width = 1.0
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	swatch.add_child(edge)
	return edge


static func _swatch_icon(color: Color) -> Texture2D:
	var image := Image.create(SWATCH_ICON.x, SWATCH_ICON.y, false, Image.FORMAT_RGBA8)
	image.fill(SWATCH_EDGE)
	image.fill_rect(Rect2i(Vector2i.ONE, SWATCH_ICON - Vector2i(2, 2)), color)
	return ImageTexture.create_from_image(image)


func _dropdown() -> OptionButton:
	var button := OptionButton.new()
	button.fit_to_longest_item = false
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", ROW_FONT)
	for state: String in DROPDOWN_STATES:
		button.add_theme_stylebox_override(state, _dropdown_style(state))
	button.get_popup().add_theme_font_size_override("font_size", ROW_FONT)
	return button


func _table_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = ROW_HEIGHT
	row.add_theme_constant_override("separation", CELL_GAP)
	return row


func _cell(column: String, content: Control) -> MarginContainer:
	var cell := MarginContainer.new()
	cell.custom_minimum_size.x = float(COLUMNS[column])
	for side: String in ["top", "bottom"]:
		cell.add_theme_constant_override("margin_" + side, CELL_PAD)
	for side: String in ["left", "right"]:
		cell.add_theme_constant_override("margin_" + side, 0)
	cell.add_child(content)
	return cell


func _text_pad() -> StyleBox:
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = TEXT_INSET
	pad.content_margin_right = TEXT_INSET
	return pad


func _players_panel() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var header := _table_row()
	header.custom_minimum_size.y = 0
	for column: Array in HEADERS:
		var label := Label.new()
		label.text = str(column[1])
		label.add_theme_color_override("font_color", UiArt.GOLD)
		label.clip_text = true
		if label.text != "":
			label.add_theme_stylebox_override("normal", _text_pad())
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		header.add_child(_cell(str(column[0]), label))
	box.add_child(header)
	for index in MatchSetup.MAX_PLAYERS:
		var row := _table_row()
		var swatch := ColorRect.new()
		var edge := swatch_edge(swatch)
		var swatch_cell := _cell("swatch", swatch)
		for side: String in ["top", "bottom"]:
			swatch_cell.add_theme_constant_override("margin_" + side, CELL_PAD + 3)
		row.add_child(swatch_cell)
		var who := _dropdown()
		for kind: String in KINDS:
			who.add_item(kind)
		who.item_selected.connect(func(choice: int) -> void: _set_kind(index, choice))
		var player_cell := _cell("player", who)
		var name_label := Label.new()
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", ROW_FONT)
		name_label.add_theme_color_override("font_color", UiArt.GOLD)
		name_label.add_theme_stylebox_override("normal", _dropdown_style("normal"))
		player_cell.add_child(name_label)
		row.add_child(player_cell)
		var civ := _dropdown()
		for nation: String in MatchSetup.nations():
			add_nation(civ, nation)
		civ.item_selected.connect(func(choice: int) -> void: _edit(index, {"civ": str(civ.get_item_metadata(choice))}))
		row.add_child(_cell("civ", civ))
		var color := _dropdown()
		for color_index in MatchSetup.COLORS.size():
			color.add_icon_item(_swatch_icon(MatchSetup.COLORS[color_index]), MatchSetup.COLOR_NAMES[color_index])
		color.item_selected.connect(func(choice: int) -> void: _edit(index, {"color": choice}))
		row.add_child(_cell("color", color))
		var team := _dropdown()
		for team_name: String in MatchSetup.TEAM_NAMES:
			team.add_item(team_name)
		team.item_selected.connect(func(choice: int) -> void: _edit(index, {"team": choice}))
		row.add_child(_cell("team", team))
		var level := _dropdown()
		for difficulty: String in MatchSetup.DIFFICULTIES:
			level.add_item(difficulty)
		level.item_selected.connect(func(choice: int) -> void: _edit(index, {"difficulty": choice}))
		row.add_child(_cell("level", level))
		box.add_child(row)
		_rows.append({"row": row, "swatch": swatch, "edge": edge, "who": who, "name": name_label, "civ": civ, "color": color, "team": team, "level": level})
	var tip := Label.new()
	tip.text = "Team \"-\" plays alone against everyone."
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	box.add_child(tip)
	_lan_box = CheckBox.new()
	_lan_box.text = "LAN game (local network or a VPN such as Radmin VPN / Hamachi)"
	_lan_box.toggled.connect(_toggle_lan)
	box.add_child(_lan_box)
	_lan_panel = VBoxContainer.new()
	_lan_panel.visible = false
	_lan_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_lan_panel)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 14)
	_lan_panel.add_child(_status)
	var games_row := HBoxContainer.new()
	games_row.add_theme_constant_override("separation", 8)
	_lan_panel.add_child(games_row)
	_games = ItemList.new()
	_games.custom_minimum_size = Vector2(300, 70)
	_games.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_games.item_activated.connect(func(item: int) -> void: Lan.join(str(_games.get_item_metadata(item))))
	games_row.add_child(_games)
	var join_column := VBoxContainer.new()
	games_row.add_child(join_column)
	_address = LineEdit.new()
	_address.placeholder_text = "Host IP, or ROOM@relay for a relay"
	_address.custom_minimum_size.x = 200
	join_column.add_child(_address)
	var join := Button.new()
	join.text = "Join"
	join.pressed.connect(_join)
	join_column.add_child(join)
	var host := Button.new()
	host.text = "Host here"
	host.pressed.connect(func() -> void:
		Lan.host()
		_refresh())
	join_column.add_child(host)
	var relay_host := Button.new()
	relay_host.text = "Host via relay"
	relay_host.tooltip_text = "Type the relay's address (IP or IP:port) in the field above, then press this. Players join with the room code it shows."
	relay_host.pressed.connect(func() -> void:
		if _address.text.strip_edges() != "":
			Lan.host_relay(_address.text.strip_edges().get_slice(Lan.RELAY_MARK, 1) if _address.text.contains(Lan.RELAY_MARK) else _address.text.strip_edges())
		_refresh())
	join_column.add_child(relay_host)
	_chat_log = RichTextLabel.new()
	_chat_log.custom_minimum_size.y = 70
	_chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_log.scroll_following = true
	_lan_panel.add_child(_chat_log)
	_chat_edit = LineEdit.new()
	_chat_edit.placeholder_text = "Chat"
	_chat_edit.text_submitted.connect(func(text: String) -> void:
		if text.strip_edges() != "":
			Lan.send_chat(text)
		_chat_edit.clear())
	_lan_panel.add_child(_chat_edit)
	return box


func _side_panel() -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	box.add_child(heading)
	var label := Label.new()
	label.text = "Map"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", UiArt.GOLD)
	heading.add_child(label)
	_filter = _dropdown()
	_filter.custom_minimum_size = Vector2(FILTER_WIDTH, ROW_HEIGHT - CELL_PAD * 2)
	_filter.tooltip_text = "Show only maps that have room for this many players."
	_filter.add_item("All maps")
	_filter.set_item_metadata(0, 0)
	for count in range(2, MatchSetup.MAX_PLAYERS + 1):
		_filter.add_item("%d players" % count)
		_filter.set_item_metadata(_filter.item_count - 1, count)
	_filter.item_selected.connect(func(_choice: int) -> void: _rebuild_map_list())
	heading.add_child(_filter)
	_map_list = ItemList.new()
	_map_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_list.custom_minimum_size = Vector2(300, 120)
	_map_list.item_selected.connect(func(item: int) -> void:
		if not _refreshing and _can_edit_match() and _map_ids[item] != "":
			MatchSetup.map_id = _map_ids[item]
			MatchSetup.changed.emit())
	box.add_child(_map_list)
	_maps.assign(MatchSetup.maps().filter(func(entry: Dictionary) -> bool: return MatchSetup.skirmish_map(entry)))
	var details := HBoxContainer.new()
	details.add_theme_constant_override("separation", 12)
	box.add_child(details)
	var frame := PanelContainer.new()
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(0.03, 0.025, 0.02)
	edge.border_color = UiArt.PANEL_EDGE
	edge.set_border_width_all(2)
	edge.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", edge)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	details.add_child(frame)
	_preview = TextureRect.new()
	_preview.custom_minimum_size = Vector2(PREVIEW_SIDE, PREVIEW_SIDE)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(_preview)
	_preview_note = Label.new()
	_preview_note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_preview_note.add_theme_font_size_override("font_size", 14)
	_preview_note.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	_preview.add_child(_preview_note)
	_markers = Control.new()
	_markers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_markers.draw.connect(_draw_markers)
	_preview.add_child(_markers)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	details.add_child(info)
	_map_title = Label.new()
	_map_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_title.add_theme_font_size_override("font_size", 19)
	_map_title.add_theme_color_override("font_color", UiArt.GOLD)
	info.add_child(_map_title)
	_map_facts = Label.new()
	_map_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_facts.add_theme_font_size_override("font_size", 13)
	_map_facts.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	info.add_child(_map_facts)
	_map_info = Label.new()
	_map_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_info.add_theme_font_size_override("font_size", 14)
	info.add_child(_map_info)
	_fog_box = CheckBox.new()
	_fog_box.text = "Fog of war"
	_fog_box.toggled.connect(func(on: bool) -> void:
		if not _refreshing and _can_edit_match():
			MatchSetup.fog_of_war = on
			MatchSetup.changed.emit())
	info.add_child(_fog_box)
	_cheat_box = CheckBox.new()
	_cheat_box.text = "Allow cheats (type them in chat with Enter)"
	_cheat_box.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cheat_box.toggled.connect(func(on: bool) -> void:
		if not _refreshing and _can_edit_match():
			MatchSetup.cheats = on
			MatchSetup.changed.emit())
	info.add_child(_cheat_box)
	return box


func _filter_count() -> int:
	return int(_filter.get_item_metadata(_filter.selected)) if _filter.selected >= 0 else 0


func _rebuild_map_list() -> void:
	var count := _filter_count()
	_refreshing = true
	_map_list.clear()
	_map_ids.clear()
	var group := ""
	for entry: Dictionary in _maps:
		if not MatchSetup.supports(entry, count):
			continue
		if str(entry["group"]) != group:
			group = str(entry["group"])
			var heading := _map_list.add_item("— %s —" % (group if group != "" else "Other"))
			_map_list.set_item_disabled(heading, true)
			_map_list.set_item_selectable(heading, false)
			_map_list.set_item_custom_fg_color(heading, UiArt.GOLD)
			_map_ids.append("")
		var tiles: Array = entry["size"]
		var item := _map_list.add_item("   %s" % str(entry["title"]))
		_map_list.set_item_tooltip(item, "%s  (%dx%d tiles, %s)" % [entry["title"], int(tiles[0]), int(tiles[1]), _players_text(entry)])
		_map_ids.append(str(entry["id"]))
	_refreshing = false
	_shown_map = ""
	if not _map_ids.has(MatchSetup.map_id) and _can_edit_match():
		for map_id: String in _map_ids:
			if map_id != "":
				MatchSetup.map_id = map_id
				MatchSetup.changed.emit()
				return
	_refresh()


func _players_text(entry: Dictionary) -> String:
	if bool(entry.get("random", false)):
		return "2–%d players" % MatchSetup.MAX_PLAYERS
	var count := int(entry.get("players", 0))
	return "1 player" if count == 1 else "%d players" % count


func _facts(map_id: String) -> String:
	var entry := MatchSetup.map_entry(map_id)
	if entry.is_empty():
		return ""
	var tiles: Array = entry.get("size", [0, 0])
	var kind := "3rdAge map" if map_id == MatchSetup.HANDMADE_MAP else ("Random map" if bool(entry.get("random", false)) else str(entry.get("group", "")))
	return "%s  ·  %s  ·  %d×%d tiles" % [kind, _players_text(entry), int(tiles[0]), int(tiles[1])]


func _description(map_id: String, text: String) -> String:
	if map_id == MatchSetup.HANDMADE_MAP:
		return HANDMADE_NOTE
	var entry := MatchSetup.map_entry(map_id)
	if bool(entry.get("random", false)):
		return text if text != "" else RANDOM_NOTE
	if str(entry.get("group", "")) == "Custom":
		return text if text != "" else CUSTOM_NOTE
	return CAMPAIGN_NOTE


func _show_map() -> void:
	var map_id := MatchSetup.map_id
	var selected := _map_ids.find(map_id)
	if map_id != _shown_map:
		_shown_map = map_id
		if selected >= 0:
			_map_list.select(selected)
			_map_list.ensure_current_is_visible()
		else:
			_map_list.deselect_all()
		_map_title.text = MatchSetup.map_title(map_id)
		_map_facts.text = _facts(map_id)
		MapPreview.request(map_id)
	elif selected >= 0 and not _map_list.is_selected(selected):
		_map_list.select(selected)
	_update_preview()


func _update_preview() -> void:
	var built := MapPreview.result(MatchSetup.map_id)
	var waiting := built.is_empty()
	var texture: Texture2D = built.get("texture", null)
	if _preview.texture != texture:
		_preview.texture = texture
	_preview_note.visible = texture == null
	_preview_note.text = "Drawing the map..." if waiting else "No preview"
	_map_info.text = _description(MatchSetup.map_id, str(built.get("description", "")))
	_markers.queue_redraw()
	set_process(waiting)


func _draw_markers() -> void:
	var texture := _preview.texture
	if texture == null:
		return
	var area := _markers.size
	var picture := texture.get_size()
	var drawn := picture * minf(area.x / picture.x, area.y / picture.y)
	var origin := (area - drawn) * 0.5
	var starts: PackedVector2Array = MapPreview.result(MatchSetup.map_id).get("starts", PackedVector2Array())
	var colors: Array[Color] = []
	for slot: Dictionary in MatchSetup.active():
		colors.append(MatchSetup.COLORS[int(slot["color"]) % MatchSetup.COLORS.size()])
	for index in starts.size():
		var at := origin + starts[index] * drawn
		if index < colors.size():
			_markers.draw_circle(at, START_DOT + 1.5, UiArt.SHADOW)
			_markers.draw_circle(at, START_DOT, colors[index])
		else:
			_markers.draw_arc(at, START_DOT, 0.0, TAU, 20, UiArt.GOLD, 1.5, true)


func _can_edit_match() -> bool:
	return not Lan.joined


func _set_kind(index: int, choice: int) -> void:
	if _refreshing:
		return
	_edit(index, {"kind": KIND_VALUES[choice]})


static func add_nation(button: OptionButton, nation: String) -> void:
	var flag := flag_icon(nation)
	if flag:
		button.add_icon_item(flag, MatchSetup.civ_label(nation))
	else:
		button.add_item(MatchSetup.civ_label(nation))
	button.set_item_metadata(button.item_count - 1, nation)


static func nation_index(button: OptionButton, nation: String) -> int:
	for item in button.item_count:
		if str(button.get_item_metadata(item)).to_lower() == nation.to_lower():
			return item
	if Factions.is_faction(nation):
		add_nation(button, nation)
		return button.item_count - 1
	return 0


func _edit(index: int, values: Dictionary) -> void:
	if _refreshing:
		return
	if values.has("civ") and Factions.is_faction(str(values["civ"])):
		values["faction"] = Factions.export(str(values["civ"]))
	if Lan.joined:
		Lan.request_slot(index, values)
	else:
		MatchSetup.set_slot(index, values)


func _refresh() -> void:
	if not is_inside_tree():
		return
	_refreshing = true
	var mine := Lan.local_slot()
	for index in _rows.size():
		var slot: Dictionary = MatchSetup.slots[index]
		var row := _rows[index]
		var kind := str(slot["kind"])
		var playing := kind in [MatchSetup.KIND_HUMAN, MatchSetup.KIND_BOT]
		var editable_row := (not Lan.joined) or index == mine
		(row["swatch"] as ColorRect).color = MatchSetup.COLORS[int(slot["color"]) % MatchSetup.COLORS.size()] if playing else Color(0, 0, 0, 0)
		(row["edge"] as ReferenceRect).visible = playing
		var who := row["who"] as OptionButton
		var name_label := row["name"] as Label
		who.visible = kind != MatchSetup.KIND_HUMAN
		name_label.visible = kind == MatchSetup.KIND_HUMAN
		name_label.text = str(slot.get("name", "")) + ("  (you)" if index == mine else "")
		who.selected = maxi(KIND_VALUES.find(kind), 0)
		who.disabled = Lan.joined or index == 0
		if kind == MatchSetup.KIND_BOT:
			who.set_item_text(2, "Bot: %s" % str(slot.get("name", "")))
			who.tooltip_text = "Computer player: %s" % str(slot.get("name", ""))
		else:
			who.set_item_text(2, "Bot")
			who.tooltip_text = ""
		for key: String in ["civ", "color", "team"]:
			var control := row[key] as OptionButton
			control.visible = playing
			control.disabled = not editable_row
		(row["civ"] as OptionButton).selected = nation_index(row["civ"] as OptionButton, str(slot["civ"]))
		(row["civ"] as OptionButton).tooltip_text = MatchSetup.civ_label(str(slot["civ"]))
		(row["color"] as OptionButton).selected = int(slot["color"])
		(row["team"] as OptionButton).selected = int(slot["team"])
		var level := row["level"] as OptionButton
		level.visible = playing and kind == MatchSetup.KIND_BOT
		level.disabled = not editable_row
		level.selected = int(slot.get("difficulty", MatchSetup.DEFAULT_DIFFICULTY))
	_fog_box.button_pressed = MatchSetup.fog_of_war
	_cheat_box.button_pressed = MatchSetup.cheats
	_fog_box.disabled = not _can_edit_match()
	_cheat_box.disabled = not _can_edit_match()
	_map_list.mouse_filter = Control.MOUSE_FILTER_STOP if _can_edit_match() else Control.MOUSE_FILTER_IGNORE
	_show_map()
	var problem := MatchSetup.problem()
	if Lan.joined:
		problem = "Waiting for the host to start."
	_problem.text = problem
	_start.disabled = problem != ""
	_refreshing = false


func _refresh_games() -> void:
	_games.clear()
	for key: String in Lan.games:
		var info: Dictionary = Lan.games[key]
		var item := _games.add_item("%s  -  %s  (%d players, %d open)  %s" % [info.get("host", "?"), info.get("map", "?"), int(info.get("players", 0)), int(info.get("open", 0)), key])
		_games.set_item_metadata(item, key)


func _toggle_lan(on: bool) -> void:
	_lan_panel.visible = on
	if on:
		Lan.browse()
		Lan.host()
	else:
		var was_client := Lan.joined
		Lan.leave()
		Lan.stop_browsing()
		if was_client:
			MatchSetup.reset()
		else:
			for index in MatchSetup.slots.size():
				var slot: Dictionary = MatchSetup.slots[index]
				if slot["kind"] == MatchSetup.KIND_HUMAN and int(slot.get("peer", 1)) != 1:
					MatchSetup.set_slot(index, {"kind": MatchSetup.KIND_OPEN})
	_refresh()


func _join() -> void:
	var address := _address.text.strip_edges()
	if address == "" and _games.get_selected_items().size() > 0:
		address = str(_games.get_item_metadata(_games.get_selected_items()[0]))
	if address != "":
		Lan.join(address)


func _start_game() -> void:
	if MatchSetup.problem() != "":
		return
	if MatchSetup.remote_humans() > 0 and Lan.hosting:
		Lan.start_match()
		return
	Lan.stop_browsing()
	Lan.leave()
	MatchSetup.game_seed = 0
	launch.emit()


func _back() -> void:
	Lan.leave()
	Lan.stop_browsing()
	MatchSetup.reset()
	closed.emit()
	queue_free()
