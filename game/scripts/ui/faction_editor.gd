extends Control

signal closed

const WIDTH := 860.0
const HEIGHT := 560.0
const LIST_WIDTH := 260.0
const LIST_ICON := Vector2i(32, 24)
const PREVIEW := Vector2(192, 144)
const FIELD_WIDTH := 300.0
const WARN := Color(1.0, 0.55, 0.35)
const GOOD := Color(0.6, 0.95, 0.5)
const DRAFT_NAME := "New Faction"
const FLAG_FILTERS := ["*.png, *.jpg, *.jpeg, *.webp ; Images"]
const LEAD_HINT := "The lead nation gives the starting units, the Home City scene, the explorer and the stats of units both nations share."

var _list: ItemList = null
var _name: LineEdit = null
var _first: OptionButton = null
var _second: OptionButton = null
var _flag: TextureRect = null
var _summary: Label = null
var _status: Label = null
var _delete: Button = null
var _dialog: FileDialog = null
var _editing := ""
var _draft_flag: Image = null
var _ids: Array[String] = []


func _ready() -> void:
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	column.add_child(UiArt.title_label("Custom Factions", 34))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 22)
	column.add_child(body)
	body.add_child(_build_list())
	body.add_child(_build_form())
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	buttons.add_child(_button("Save Faction", save_faction))
	buttons.add_child(_button("Done", close))
	_refresh_list()
	if _ids.is_empty():
		new_faction()
	else:
		select_faction(_ids[0])


func _build_list() -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	box.add_theme_constant_override("separation", 8)
	box.add_child(_heading("Your factions"))
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.fixed_icon_size = LIST_ICON
	_list.add_theme_color_override("font_color", UiArt.PARCHMENT)
	_list.add_theme_color_override("font_selected_color", UiArt.GOLD)
	_list.item_selected.connect(func(index: int) -> void: select_faction(_ids[index]))
	box.add_child(_list)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var fresh := _button("New Faction", new_faction)
	fresh.custom_minimum_size = Vector2(126, 34)
	row.add_child(fresh)
	_delete = _button("Delete", _ask_delete)
	_delete.custom_minimum_size = Vector2(126, 34)
	row.add_child(_delete)
	return box


func _build_form() -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	_name = LineEdit.new()
	_name.max_length = Factions.NAME_LIMIT
	_name.custom_minimum_size = Vector2(FIELD_WIDTH, 30)
	_name.placeholder_text = "A name of your own"
	_name.text_changed.connect(func(_text: String) -> void: _say(""))
	_row(grid, "Faction name", _name)
	_first = _nation_picker()
	_first.tooltip_text = LEAD_HINT
	_row(grid, "Lead nation", _first)
	_second = _nation_picker()
	_row(grid, "Second nation", _second)
	box.add_child(_heading("Flag"))
	var flag_row := HBoxContainer.new()
	flag_row.add_theme_constant_override("separation", 14)
	box.add_child(flag_row)
	var frame := PanelContainer.new()
	var edge := StyleBoxFlat.new()
	edge.bg_color = Factions.BADGE_EDGE
	edge.set_border_width_all(2)
	edge.border_color = UiArt.PANEL_EDGE
	edge.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", edge)
	flag_row.add_child(frame)
	_flag = TextureRect.new()
	_flag.custom_minimum_size = PREVIEW
	_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_flag)
	var flag_buttons := VBoxContainer.new()
	flag_buttons.add_theme_constant_override("separation", 8)
	flag_row.add_child(flag_buttons)
	var choose := _button("Choose flag image...", _choose_flag)
	choose.custom_minimum_size = Vector2(230, 34)
	flag_buttons.add_child(choose)
	var blend := _button("Blend the two flags", func() -> void:
		_draft_flag = Factions.blended_flag(_chosen_civs())
		_preview())
	blend.custom_minimum_size = Vector2(230, 34)
	flag_buttons.add_child(blend)
	var hint := Label.new()
	hint.text = "PNG, JPG or WebP, fitted to 256 x 192."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	flag_buttons.add_child(hint)
	_summary = Label.new()
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_summary.add_theme_font_size_override("font_size", 14)
	_summary.add_theme_color_override("font_color", UiArt.PARCHMENT)
	box.add_child(_summary)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 15)
	box.add_child(_status)
	return box


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	label.add_theme_font_size_override("font_size", 19)
	label.add_theme_color_override("font_color", UiArt.GOLD)
	return label


func _row(grid: GridContainer, caption: String, control: Control) -> void:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color", UiArt.GOLD)
	label.add_theme_font_size_override("font_size", 16)
	grid.add_child(label)
	grid.add_child(control)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(190, 36)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _nation_picker() -> OptionButton:
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(FIELD_WIDTH, 30)
	picker.focus_mode = Control.FOCUS_NONE
	picker.add_theme_font_size_override("font_size", 15)
	for state: String in SkirmishLobby.DROPDOWN_STATES:
		picker.add_theme_stylebox_override(state, SkirmishLobby._dropdown_style(state))
	for civ: String in MatchSetup.CIVS:
		SkirmishLobby.add_nation(picker, civ)
	picker.item_selected.connect(func(_index: int) -> void:
		_say("")
		_preview())
	return picker


func _refresh_list() -> void:
	_list.clear()
	_ids = Factions.ids()
	for id in _ids:
		var texture := Factions.icon(id, LIST_ICON)
		_list.add_item(Factions.label(id), texture)
		_list.set_item_tooltip(_list.item_count - 1, Factions.member_labels(id))


func _chosen_civs() -> Array:
	return [str(_first.get_item_metadata(_first.selected)), str(_second.get_item_metadata(_second.selected))]


func select_faction(id: String) -> void:
	var item := Factions.entry(id)
	if item.is_empty():
		return
	_editing = id
	_draft_flag = null
	_name.text = str(item["name"])
	var civs: Array = item["civs"]
	_first.select(SkirmishLobby.nation_index(_first, str(civs[0])))
	_second.select(SkirmishLobby.nation_index(_second, str(civs[1])))
	var index := _ids.find(id)
	if index >= 0:
		_list.select(index)
	_delete.disabled = false
	_say("")
	_preview()


func new_faction() -> void:
	_editing = ""
	_draft_flag = null
	_name.text = DRAFT_NAME
	_first.select(SkirmishLobby.nation_index(_first, "British"))
	_second.select(SkirmishLobby.nation_index(_second, "French"))
	_list.deselect_all()
	_delete.disabled = true
	_say("Pick a name, two nations and a flag, then save.")
	_preview()


func set_nations(first: String, second: String) -> void:
	_first.select(SkirmishLobby.nation_index(_first, first))
	_second.select(SkirmishLobby.nation_index(_second, second))
	_preview()


func _preview() -> void:
	var image := _draft_flag
	if image == null and _editing != "":
		image = Factions.flag_image(_editing)
	if image == null:
		image = Factions.blended_flag(_chosen_civs())
	_flag.texture = ImageTexture.create_from_image(image) if image else null
	_summary.text = _describe(_chosen_civs())


func _describe(civs: Array) -> String:
	if str(civs[0]) == str(civs[1]):
		return "Choose two different nations."
	var source: Dictionary = AssetCache.manifest.get("civs", {})
	var names := [{}, {}]
	var units := {}
	for side in 2:
		var data: Dictionary = source.get(str(civs[side]).to_lower(), {})
		for item: Variant in data.get("buildings", []):
			(names[side] as Dictionary)[str((item as Dictionary).get("name", ""))] = true
		for item: Variant in data.get("units", []):
			units[str((item as Dictionary).get("name", ""))] = true
	var buildings: Dictionary = (names[0] as Dictionary).merged(names[1])
	var shared := (names[0] as Dictionary).keys().filter(func(key: String) -> bool: return (names[1] as Dictionary).has(key)).size()
	var cards := {}
	for civ: Variant in civs:
		for card: Variant in HomeCity.civ_data(str(civ)).get("cards", []):
			cards[str((card as Dictionary).get("tech", "")).to_lower()] = true
	return "%s + %s: %d buildings and %d units from both nations, both tech trees, and one Home City with %d cards (cards both nations have appear once). The %d buildings both nations have are built with either nation's look at random.
%s" % [
		MatchSetup.civ_label(str(civs[0])), MatchSetup.civ_label(str(civs[1])), buildings.size(), units.size(), cards.size(), shared, LEAD_HINT]


func _choose_flag() -> void:
	if _dialog == null:
		_dialog = FileDialog.new()
		_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_dialog.filters = PackedStringArray(FLAG_FILTERS)
		_dialog.use_native_dialog = true
		_dialog.title = "Choose a flag image"
		_dialog.file_selected.connect(func(path: String) -> void: apply_flag_file(path))
		add_child(_dialog)
	_dialog.popup_centered_ratio(0.7)


func apply_flag_file(path: String) -> bool:
	var image := Factions.load_flag_file(path)
	if image == null:
		_say("Could not read %s as an image." % path.get_file(), true)
		return false
	_draft_flag = image
	_say("Flag loaded from %s. Save the faction to keep it." % path.get_file())
	_preview()
	return true


func save_faction() -> String:
	var faction_name := _name.text.strip_edges()
	var civs := _chosen_civs()
	if faction_name == "":
		_say("Give the faction a name.", true)
		return ""
	if str(civs[0]) == str(civs[1]):
		_say("Choose two different nations.", true)
		return ""
	for id in Factions.ids():
		if id != _editing and Factions.label(id).to_lower() == faction_name.to_lower():
			_say("Another faction already has that name.", true)
			return ""
	if MatchSetup.CIVS.has(MatchSetup.civ_from_label(faction_name)):
		_say("That is the name of an existing nation.", true)
		return ""
	var flag := _draft_flag
	if _editing == "":
		_editing = Factions.create(faction_name, civs, flag if flag else Factions.blended_flag(civs))
	else:
		Factions.update(_editing, faction_name, civs, flag)
	_draft_flag = null
	_refresh_list()
	select_faction(_editing)
	_say("Saved. %s is now in the nation list of the lobby and of Edit Empire." % faction_name)
	return _editing


func _ask_delete() -> void:
	if _editing == "":
		return
	var confirm := ConfirmationDialog.new()
	confirm.title = "Delete faction"
	confirm.dialog_text = "Delete %s? It leaves the nation lists, and its Home City level and decks cannot be brought back." % Factions.label(_editing)
	confirm.confirmed.connect(func() -> void:
		delete_faction()
		confirm.queue_free())
	confirm.canceled.connect(confirm.queue_free)
	add_child(confirm)
	confirm.popup_centered()


func delete_faction() -> void:
	if _editing == "":
		return
	var gone := Factions.label(_editing)
	Factions.remove(_editing)
	_refresh_list()
	if _ids.is_empty():
		new_faction()
	else:
		select_faction(_ids[0])
	_say("%s was deleted." % gone)


func _say(text: String, warning := false) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", WARN if warning else GOOD)


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
