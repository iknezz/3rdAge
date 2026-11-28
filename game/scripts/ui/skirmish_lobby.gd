class_name SkirmishLobby
extends Control

signal closed
signal launch

const KINDS := ["Open", "Closed", "Bot"]
const KIND_VALUES := ["open", "closed", "bot"]
const ROW_HEIGHT := 34.0

var start_lan := false
var _rows: Array[Dictionary] = []
var _map_list: ItemList = null
var _map_ids: Array[String] = []
var _map_info: Label = null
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
	_refresh()


func _players_panel() -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_stretch_ratio = 1.4
	box.add_theme_constant_override("separation", 6)
	var header := HBoxContainer.new()
	for item: Array in [["Player", 230], ["Nation", 150], ["Color", 120], ["Team", 70], ["Level", 110]]:
		var label := Label.new()
		label.text = item[0]
		label.custom_minimum_size.x = item[1]
		label.add_theme_color_override("font_color", UiArt.GOLD)
		header.add_child(label)
	box.add_child(header)
	for index in MatchSetup.MAX_PLAYERS:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = ROW_HEIGHT
		row.add_theme_constant_override("separation", 8)
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(10, ROW_HEIGHT - 6)
		row.add_child(swatch)
		var who := OptionButton.new()
		who.custom_minimum_size.x = 212
		for kind: String in KINDS:
			who.add_item(kind)
		who.item_selected.connect(func(choice: int) -> void: _set_kind(index, choice))
		row.add_child(who)
		var name_label := Label.new()
		name_label.custom_minimum_size.x = 212
		name_label.clip_text = true
		row.add_child(name_label)
		var civ := OptionButton.new()
		civ.custom_minimum_size.x = 150
		for nation: String in MatchSetup.CIVS:
			civ.add_item(MatchSetup.civ_label(nation))
		civ.item_selected.connect(func(choice: int) -> void: _edit(index, {"civ": MatchSetup.CIVS[choice]}))
		row.add_child(civ)
		var color := OptionButton.new()
		color.custom_minimum_size.x = 120
		for color_index in MatchSetup.COLORS.size():
			var swatch_image := Image.create(14, 14, false, Image.FORMAT_RGBA8)
			swatch_image.fill(MatchSetup.COLORS[color_index])
			color.add_icon_item(ImageTexture.create_from_image(swatch_image), MatchSetup.COLOR_NAMES[color_index])
		color.item_selected.connect(func(choice: int) -> void: _edit(index, {"color": choice}))
		row.add_child(color)
		var team := OptionButton.new()
		team.custom_minimum_size.x = 70
		for team_name: String in MatchSetup.TEAM_NAMES:
			team.add_item(team_name)
		team.item_selected.connect(func(choice: int) -> void: _edit(index, {"team": choice}))
		row.add_child(team)
		var level := OptionButton.new()
		level.custom_minimum_size.x = 110
		for difficulty: String in MatchSetup.DIFFICULTIES:
			level.add_item(difficulty)
		level.item_selected.connect(func(choice: int) -> void: _edit(index, {"difficulty": choice}))
		row.add_child(level)
		box.add_child(row)
		_rows.append({"row": row, "swatch": swatch, "who": who, "name": name_label, "civ": civ, "color": color, "team": team, "level": level})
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
	var label := Label.new()
	label.text = "Map"
	label.add_theme_color_override("font_color", UiArt.GOLD)
	box.add_child(label)
	_map_list = ItemList.new()
	_map_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_list.custom_minimum_size = Vector2(300, 200)
	_map_list.item_selected.connect(func(item: int) -> void:
		if not _refreshing and _can_edit_match():
			MatchSetup.map_id = _map_ids[item]
			MatchSetup.changed.emit())
	box.add_child(_map_list)
	var group := ""
	for entry in MatchSetup.maps():
		if str(entry["group"]) != group:
			group = str(entry["group"])
			var heading := _map_list.add_item("— %s —" % (group if group != "" else "Other"))
			_map_list.set_item_disabled(heading, true)
			_map_list.set_item_selectable(heading, false)
			_map_list.set_item_custom_fg_color(heading, UiArt.GOLD)
			_map_ids.append("")
		var size: Array = entry["size"]
		_map_list.add_item("   %s" % str(entry["title"]))
		_map_list.set_item_tooltip(_map_list.item_count - 1, "%s  (%dx%d tiles, %d scenario players)" % [entry["title"], int(size[0]), int(size[1]), int(entry["players"])])
		_map_ids.append(str(entry["id"]))
	_map_info = Label.new()
	_map_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_info.add_theme_font_size_override("font_size", 14)
	box.add_child(_map_info)
	_fog_box = CheckBox.new()
	_fog_box.text = "Fog of war"
	_fog_box.toggled.connect(func(on: bool) -> void:
		if not _refreshing and _can_edit_match():
			MatchSetup.fog_of_war = on
			MatchSetup.changed.emit())
	box.add_child(_fog_box)
	_cheat_box = CheckBox.new()
	_cheat_box.text = "Allow cheats (type them in chat with Enter)"
	_cheat_box.toggled.connect(func(on: bool) -> void:
		if not _refreshing and _can_edit_match():
			MatchSetup.cheats = on
			MatchSetup.changed.emit())
	box.add_child(_cheat_box)
	return box


func _can_edit_match() -> bool:
	return not Lan.joined


func _set_kind(index: int, choice: int) -> void:
	if _refreshing:
		return
	_edit(index, {"kind": KIND_VALUES[choice]})


func _edit(index: int, values: Dictionary) -> void:
	if _refreshing:
		return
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
		var who := row["who"] as OptionButton
		var name_label := row["name"] as Label
		who.visible = kind != MatchSetup.KIND_HUMAN
		name_label.visible = kind == MatchSetup.KIND_HUMAN
		name_label.text = str(slot.get("name", "")) + ("  (you)" if index == mine else "")
		who.selected = maxi(KIND_VALUES.find(kind), 0)
		who.disabled = Lan.joined or index == 0
		if kind == MatchSetup.KIND_BOT:
			who.set_item_text(2, "Bot: %s" % str(slot.get("name", "")))
		else:
			who.set_item_text(2, "Bot")
		for key: String in ["civ", "color", "team"]:
			var control := row[key] as OptionButton
			control.visible = playing
			control.disabled = not editable_row
		(row["civ"] as OptionButton).selected = maxi(MatchSetup.CIVS.find(str(slot["civ"])), 0)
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
	var selected := _map_ids.find(MatchSetup.map_id)
	if selected >= 0:
		_map_list.select(selected)
		_map_list.ensure_current_is_visible()
	_map_list.mouse_filter = Control.MOUSE_FILTER_STOP if _can_edit_match() else Control.MOUSE_FILTER_IGNORE
	_map_info.text = "%s\n%s" % [MatchSetup.map_title(MatchSetup.map_id), "Original campaign map from your install. Towns are placed on open ground near the scenario's player areas." if MatchSetup.map_id != MatchSetup.HANDMADE_MAP else "The 3rdAge practice map: two towns, a river with two fords and a plateau."]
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
