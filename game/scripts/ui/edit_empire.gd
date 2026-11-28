class_name EditEmpire
extends Control

signal closed

const WIDTH := 1120.0
const HEIGHT := 660.0
const COLUMNS := 12
const CELL := Vector2(78, 98)
const ICON := 54.0
const IN_DECK := Color(1.0, 0.85, 0.4)
const LOCKED := Color(0.35, 0.33, 0.33)
const FLAG_ART := "art/ui/ingame/flag_%s_large_normal"
const XP_EMPTY_ART := "art/ui/core_ui/xp-bar_empty"
const XP_FULL_ART := "art/ui/core_ui/xp-bar_full"

var _nation: OptionButton = null
var _flag: TextureRect = null
var _color: OptionButton = null
var _explorer: LineEdit = null
var _city: LineEdit = null
var _level: Label = null
var _level_bar: TextureProgressBar = null
var _decks: OptionButton = null
var _deck_name: LineEdit = null
var _deck_count: Label = null
var _cards_box: VBoxContainer = null
var _cells: Dictionary = {}
var _civ := "british"


func _ready() -> void:
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	column.add_child(UiArt.title_label("Edit Empire", 34))
	column.add_child(_identity_row())
	column.add_child(_deck_row())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_cards_box = VBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 4)
	_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_cards_box)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	buttons.add_child(_button("Default Deck", _reset_deck))
	buttons.add_child(_button("Done", close))
	var nation := str(HomeCity.career.get("nation", "British"))
	for index in MatchSetup.CIVS.size():
		if str(MatchSetup.CIVS[index]) == nation:
			_nation.select(index)
	_color.select(clampi(int(HomeCity.career.get("color", 0)), 0, MatchSetup.COLOR_NAMES.size() - 1))
	_load_nation()


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(170, 36)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", UiArt.GOLD)
	label.add_theme_font_size_override("font_size", 14)
	return label


func _identity_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_flag = TextureRect.new()
	_flag.custom_minimum_size = Vector2(48, 48)
	_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_flag)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	row.add_child(grid)
	grid.add_child(_caption("Nation"))
	_nation = OptionButton.new()
	for civ: String in MatchSetup.CIVS:
		_nation.add_item(MatchSetup.civ_label(civ))
	_nation.custom_minimum_size = Vector2(170, 0)
	_nation.item_selected.connect(func(_index: int) -> void:
		_store_names()
		_load_nation())
	grid.add_child(_nation)
	grid.add_child(_caption("Explorer"))
	_explorer = LineEdit.new()
	_explorer.custom_minimum_size = Vector2(240, 0)
	_explorer.text_changed.connect(func(text: String) -> void: HomeCity.city(_civ)["explorer_name"] = text.strip_edges())
	grid.add_child(_explorer)
	grid.add_child(_caption("Color"))
	_color = OptionButton.new()
	for index in MatchSetup.COLOR_NAMES.size():
		_color.add_item(MatchSetup.COLOR_NAMES[index])
	_color.item_selected.connect(func(index: int) -> void: HomeCity.career["color"] = index)
	grid.add_child(_color)
	grid.add_child(_caption("City"))
	_city = LineEdit.new()
	_city.custom_minimum_size = Vector2(240, 0)
	_city.text_changed.connect(func(text: String) -> void: HomeCity.city(_civ)["city_name"] = text.strip_edges())
	grid.add_child(_city)
	var level_box := VBoxContainer.new()
	level_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(level_box)
	_level = _caption("")
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level_box.add_child(_level)
	_level_bar = TextureProgressBar.new()
	_level_bar.texture_under = UiArt.texture(XP_EMPTY_ART)
	_level_bar.texture_progress = UiArt.texture(XP_FULL_ART)
	_level_bar.nine_patch_stretch = true
	_level_bar.custom_minimum_size = Vector2(260, 9)
	_level_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	_level_bar.max_value = 1.0
	_level_bar.step = 0.0
	level_box.add_child(_level_bar)
	return row


func _deck_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_caption("Deck"))
	_decks = OptionButton.new()
	_decks.custom_minimum_size = Vector2(200, 0)
	_decks.item_selected.connect(func(index: int) -> void:
		HomeCity.city(_civ)["active_deck"] = index
		_refresh())
	row.add_child(_decks)
	_deck_name = LineEdit.new()
	_deck_name.custom_minimum_size = Vector2(200, 0)
	_deck_name.placeholder_text = "Deck name"
	_deck_name.text_changed.connect(func(text: String) -> void:
		var deck := _active()
		if not deck.is_empty():
			deck["name"] = text.strip_edges()
			_decks.set_item_text(_decks.selected, deck["name"]))
	row.add_child(_deck_name)
	row.add_child(_button("New Deck", _new_deck))
	row.add_child(_button("Delete Deck", _delete_deck))
	_deck_count = _caption("")
	_deck_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_deck_count)
	return row


func _store_names() -> void:
	HomeCity.city(_civ)["explorer_name"] = _explorer.text.strip_edges()
	HomeCity.city(_civ)["city_name"] = _city.text.strip_edges()


func _load_nation() -> void:
	_civ = str(MatchSetup.CIVS[_nation.selected]).to_lower()
	HomeCity.career["nation"] = MatchSetup.CIVS[_nation.selected]
	var entry := HomeCity.city(_civ)
	_flag.texture = UiArt.texture(FLAG_ART % _civ)
	_explorer.text = str(entry.get("explorer_name", ""))
	_city.text = str(entry.get("city_name", ""))
	var progress := HomeCity.level_progress(_civ)
	_level.text = "Home City level %d  -  %d XP" % [HomeCity.level_of(_civ), roundi(float(entry.get("xp", 0.0)))]
	_level_bar.value = progress.x / maxf(progress.y, 1.0)
	_build_cards()
	_refresh_decks()


func _refresh_decks() -> void:
	_decks.clear()
	var entry := HomeCity.city(_civ)
	var decks: Array = entry.get("decks", [])
	for deck: Dictionary in decks:
		_decks.add_item(str(deck.get("name", "Deck")))
	if not decks.is_empty():
		_decks.select(clampi(int(entry.get("active_deck", 0)), 0, decks.size() - 1))
	_refresh()


func _active() -> Dictionary:
	var entry := HomeCity.city(_civ)
	var decks: Array = entry.get("decks", [])
	if decks.is_empty():
		return {}
	return decks[clampi(int(entry.get("active_deck", 0)), 0, decks.size() - 1)]


func _build_cards() -> void:
	for child in _cards_box.get_children():
		child.queue_free()
	_cells.clear()
	var cards := HomeCity.cards_of(_civ)
	for age in range(0, Economy.AGE_NAMES.size()):
		var in_age := cards.filter(func(card: Dictionary) -> bool: return int(card.get("age", 0)) == age and HomeCity.card_usable(str(card.get("tech", ""))))
		if in_age.is_empty():
			continue
		_cards_box.add_child(_caption("%s  (%s)" % [Economy.AGE_NAMES[age], Economy.AGE_NUMERALS[age]]))
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 5)
		grid.add_theme_constant_override("v_separation", 5)
		_cards_box.add_child(grid)
		for card: Dictionary in in_age:
			grid.add_child(_cell(card))


func _cell(card: Dictionary) -> Control:
	var tech := str(card.get("tech", ""))
	var button := Button.new()
	button.custom_minimum_size = CELL
	button.focus_mode = Control.FOCUS_NONE
	button.clip_contents = true
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 4
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 1)
	button.add_child(box)
	var icon := TextureRect.new()
	icon.texture = Techs.icon(tech)
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var name_label := Label.new()
	name_label.text = Techs.display(tech)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override("font_size", 10)
	name_label.custom_minimum_size = Vector2(CELL.x - 4, 28)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	var lock := Label.new()
	lock.position = Vector2(0, 18)
	lock.size = Vector2(CELL.x, 20)
	lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock.add_theme_font_size_override("font_size", 13)
	lock.add_theme_color_override("font_color", UiArt.GOLD)
	lock.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	lock.add_theme_constant_override("outline_size", 4)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(lock)
	var description := Techs.rollover(tech)
	var shipped := HomeCity.card_text(tech)
	var limit := int(card.get("max_count", 1))
	button.tooltip_text = "%s%s%s\n%s%s" % [Techs.display(tech), "\n" + description if description != "" else "", "\nShips: " + shipped if shipped != "" else "",
		"Can be sent %s" % ("any number of times" if limit < 0 else ("once" if limit == 1 else "%d times" % limit)),
		"\nNeeds %s first" % Techs.display(str(card["prereq"])) if str(card.get("prereq", "")) != "" else ""]
	button.pressed.connect(func() -> void: _toggle(tech))
	_cells[tech] = {"button": button, "icon": icon, "lock": lock, "level": int(card.get("level", 0))}
	return button


func _refresh() -> void:
	var deck := _active()
	var cards: Array = deck.get("cards", [])
	_deck_name.text = str(deck.get("name", ""))
	_deck_count.text = "%d / %d cards" % [cards.size(), HomeCity.max_deck(_civ)]
	var level := HomeCity.level_of(_civ)
	for tech: String in _cells:
		var cell: Dictionary = _cells[tech]
		var unlocked := int(cell["level"]) <= level
		var chosen := cards.has(tech)
		(cell["icon"] as TextureRect).modulate = LOCKED if not unlocked else (Color.WHITE if chosen else Color(0.62, 0.6, 0.58))
		(cell["lock"] as Label).text = "" if unlocked else "Level %d" % int(cell["level"])
		(cell["button"] as Button).modulate = IN_DECK if chosen else Color.WHITE


func _toggle(tech: String) -> void:
	var deck := _active()
	if deck.is_empty():
		return
	var cards: Array = deck["cards"]
	if cards.has(tech):
		cards.erase(tech)
	elif not HomeCity.card_unlocked(_civ, tech):
		return
	elif cards.size() < HomeCity.max_deck(_civ):
		cards.append(tech)
	_refresh()


func _new_deck() -> void:
	var entry := HomeCity.city(_civ)
	var decks: Array = entry["decks"]
	decks.append({"name": "Deck %d" % (decks.size() + 1), "cards": []})
	entry["active_deck"] = decks.size() - 1
	_refresh_decks()


func _delete_deck() -> void:
	var entry := HomeCity.city(_civ)
	var decks: Array = entry["decks"]
	if decks.size() <= 1:
		return
	decks.remove_at(clampi(int(entry.get("active_deck", 0)), 0, decks.size() - 1))
	entry["active_deck"] = 0
	_refresh_decks()


func _reset_deck() -> void:
	var deck := _active()
	if not deck.is_empty():
		deck["cards"] = HomeCity.default_deck(_civ)
	_refresh()


func close() -> void:
	_store_names()
	HomeCity.save_career()
	HomeCity.apply_to_lobby()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
