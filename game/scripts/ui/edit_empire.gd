class_name EditEmpire
extends Control

signal closed

const CANVAS := Vector2(1024, 763)
const DECK_ART := "art/ui/home_city/hc_deck_ui"
const INVENTORY_ART := "art/ui/home_city/hc_deckbldr_byage_bot"
const ACCEPT_ART := "art/ui/home_city/hc_card_accept"
const TAB_ART := {"european": "art/ui/home_city/hc_ui_tabs", "native": "art/ui/home_city/hc_ui_tabs_native", "asian": "art/ui/home_city/hc_ui_tabs_ind"}
const AGE_TAB_ART := "art/ui/home_city/hc_ui_tabs_byage"
const RADIO_ART := "art/ui/core_ui/checkbox_16"
const RADIO_ON_ART := "art/ui/core_ui/checkbox_16_checked"
const FLAG_ART := "art/ui/ingame/flag_%s_large_normal"
const XP_EMPTY_ART := "art/ui/core_ui/xp-bar_empty"
const XP_FULL_ART := "art/ui/core_ui/xp-bar_full"
const STRIP_REGION := Rect2(0, 88, 1024, 35)
const TOP_REGION := Rect2(0, 220, 1024, 272)
const BOTTOM_REGION := Rect2(0, 56, 1024, 456)
const TOP_Y := 35.0
const BOTTOM_Y := 307.0
const DECK_ROWS := [Rect2(414, 52, 600, 46), Rect2(414, 108, 600, 46), Rect2(414, 164, 600, 46), Rect2(414, 220, 600, 46)]
const DECK_TILE := 40.0
const DECK_GAP := 3.0
const INVENTORY_ORIGIN := Vector2(347, 31)
const INVENTORY_SIZE := Vector2(672, 425)
const PANE_TOPS := [0.0, 123.0, 243.0, 364.0]
const PANE_HEIGHTS := [116.0, 115.0, 118.0, 61.0]
const ROW_TIERS := [0, 0, 1, 1, 2, 2, 3]
const TIER_LEVELS := [0, 10, 25, 40]
const TILE := 44.0
const TREE_LEFT := 48.0
const TREE_STEP := 71.0
const ROW_TOP := 8.0
const ROW_STEP := 56.0
const AGE_GAP := 4.0
const AGE_ROW_GAP := 8.0
const MIN_TILE := 20.0
const TREE_FIT_MARGIN := 6.0
const TREE_FIT_GAP := 3.0
const TAB_ROWS := [2, 1, 0, 3, 4]
const AGE_TAB_ROWS := [2, 1, 4, 3]
const TAB_RIGHT := 336.0
const TAB_TOP := 102.0
const TAB_HEIGHT := 27.0
const TAB_WIDTH := 284.0
const PLAIN_TAB := Rect2(0, 140, 238, 20)
const TAB_GAP := 6.0
const AGE_TAB_GAP := 8.0
const LINE_BRIGHT := Color(0.36, 0.92, 0.3)
const LINE_DIM := Color(0.2, 0.42, 0.17, 0.85)
const LINE_WIDTH := 3.0
const HELP_COLOR := Color(1.0, 0.82, 0.3)
const WARN_COLOR := Color(1.0, 0.5, 0.3)
const LOCKED_TIER := Color(0.62, 0.45, 0.4)
const MESSAGE_SECONDS := 4.0
const HELP_TEXT := "Click a card in your inventory (bottom) to put it in your deck, a card in your deck (top) to take it out. Glowing cards can join your Home City: one new card per level."

var _canvas: Control = null
var _nation: OptionButton = null
var _flag: TextureRect = null
var _color: OptionButton = null
var _explorer: LineEdit = null
var _city: LineEdit = null
var _deck_list: ItemList = null
var _deck_name: LineEdit = null
var _deck_count: Label = null
var _deck_layer: Control = null
var _by_building: CheckBox = null
var _by_age: CheckBox = null
var _tabs: Control = null
var _inventory: Control = null
var _lines: Control = null
var _line_pairs: Array = []
var _level: Label = null
var _level_bar: TextureProgressBar = null
var _xp: Label = null
var _new_count: Label = null
var _help: Label = null
var _total: Label = null
var _header_new: Label = null
var _dialog: Control = null
var _civ := "british"
var start_building := ""
var _building := 0
var _by_age_mode := false
var _message_serial := 0


func _ready() -> void:
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_canvas = Control.new()
	_canvas.size = CANVAS
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_canvas)
	var fallback := ColorRect.new()
	fallback.color = UiArt.PANEL_FILL
	fallback.size = CANVAS
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(fallback)
	_build_strip()
	_build_top()
	_build_bottom()
	get_viewport().size_changed.connect(_fit)
	_fit()
	_nation.select(SkirmishLobby.nation_index(_nation, str(HomeCity.career.get("nation", "British"))))
	_color.select(clampi(int(HomeCity.career.get("color", 0)), 0, MatchSetup.COLOR_NAMES.size() - 1))
	_load_nation()


func _fit() -> void:
	var view := get_viewport_rect().size
	var factor := minf(view.x / CANVAS.x, view.y / CANVAS.y)
	_canvas.scale = Vector2(factor, factor)
	_canvas.position = ((view - CANVAS * factor) * 0.5).floor()


func _region(art_path: String, region: Rect2) -> Texture2D:
	var source := UiArt.texture(art_path)
	if source == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = region
	return atlas


func _image(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.position = rect.position
	image.size = rect.size
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	return image


func _label(parent: Control, text: String, rect: Rect2, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.clip_text = true
	parent.add_child(label)
	return label


func _title(parent: Control, text: String, rect: Rect2, font_size: int) -> Label:
	var label := UiArt.title_label(text, font_size)
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, rect: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _flat_edit(parent: Control, rect: Rect2, hint: String, font_size: int) -> LineEdit:
	var edit := LineEdit.new()
	edit.position = rect.position
	edit.size = rect.size
	edit.placeholder_text = hint
	edit.tooltip_text = hint
	edit.add_theme_font_size_override("font_size", font_size)
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0, 0, 0, 0.0)
	flat.set_content_margin_all(4)
	var focus := flat.duplicate() as StyleBoxFlat
	focus.bg_color = Color(0, 0, 0, 0.35)
	edit.add_theme_stylebox_override("normal", flat)
	edit.add_theme_stylebox_override("focus", focus)
	edit.add_theme_color_override("font_color", UiArt.PARCHMENT)
	edit.add_theme_color_override("font_placeholder_color", UiArt.GOLD_DIM)
	parent.add_child(edit)
	return edit


func _section(offset: float) -> Control:
	var section := Control.new()
	section.position = Vector2(0, offset)
	section.mouse_filter = Control.MOUSE_FILTER_PASS
	_canvas.add_child(section)
	return section


func _build_strip() -> void:
	var strip := _section(0.0)
	_image(strip, _region(DECK_ART, STRIP_REGION), Rect2(Vector2.ZERO, STRIP_REGION.size))
	_nation = OptionButton.new()
	for civ: String in MatchSetup.nations():
		SkirmishLobby.add_nation(_nation, civ)
	_nation.position = Vector2(131, 4)
	_nation.size = Vector2(218, 27)
	_nation.focus_mode = Control.FOCUS_NONE
	_nation.tooltip_text = "Nation"
	_nation.add_theme_font_size_override("font_size", 15)
	_inset(_nation)
	_nation.item_selected.connect(func(_index: int) -> void:
		_store_names()
		_load_nation())
	strip.add_child(_nation)
	_color = OptionButton.new()
	for index in MatchSetup.COLOR_NAMES.size():
		_color.add_icon_item(SkirmishLobby._swatch_icon(MatchSetup.COLORS[index]), MatchSetup.COLOR_NAMES[index])
	_color.position = Vector2(359, 4)
	_color.size = Vector2(92, 27)
	_color.focus_mode = Control.FOCUS_NONE
	_color.tooltip_text = "Player color"
	_color.add_theme_font_size_override("font_size", 14)
	_color.clip_text = true
	_color.fit_to_longest_item = false
	_inset(_color)
	_color.item_selected.connect(func(index: int) -> void: HomeCity.career["color"] = index)
	strip.add_child(_color)
	_flag = _image(strip, null, Rect2(470, 8, 32, 21))
	_flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_flag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_explorer = _flat_edit(strip, Rect2(512, 4, 156, 27), "Explorer name", 15)
	_explorer.text_changed.connect(func(text: String) -> void: HomeCity.city(_civ)["explorer_name"] = text.strip_edges())
	_city = _flat_edit(strip, Rect2(678, 4, 215, 27), "Home City name", 15)
	_city.text_changed.connect(func(text: String) -> void: HomeCity.city(_civ)["city_name"] = text.strip_edges())


func _build_top() -> void:
	var top := _section(TOP_Y)
	_image(top, _region(DECK_ART, TOP_REGION), Rect2(Vector2.ZERO, TOP_REGION.size))
	_title(top, "Available Decks", Rect2(6, 2, 334, 40), 22)
	_deck_list = ItemList.new()
	_deck_list.position = Vector2(16, 48)
	_deck_list.size = Vector2(316, 186)
	_deck_list.focus_mode = Control.FOCUS_NONE
	_deck_list.fixed_icon_size = Vector2i(22, 15)
	_deck_list.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var picked := StyleBoxFlat.new()
	picked.bg_color = Color(0.75, 0.55, 0.2, 0.3)
	_deck_list.add_theme_stylebox_override("selected", picked)
	_deck_list.add_theme_stylebox_override("selected_focus", picked)
	_deck_list.add_theme_color_override("font_selected_color", UiArt.GOLD)
	_deck_list.add_theme_font_size_override("font_size", 16)
	_deck_list.item_selected.connect(func(index: int) -> void:
		HomeCity.city(_civ)["active_deck"] = index
		_refresh_deck_list()
		_refresh_deck()
		_refresh_inventory())
	top.add_child(_deck_list)
	_button(top, "Create", Rect2(16, 241, 100, 26), _create_deck)
	_button(top, "Copy", Rect2(124, 241, 100, 26), _copy_deck)
	_button(top, "Delete", Rect2(232, 241, 100, 26), _delete_deck)
	_label(top, "Current Deck:", Rect2(362, 9, 126, 28), 17, UiArt.GOLD)
	_deck_name = _flat_edit(top, Rect2(488, 8, 270, 30), "Deck name", 17)
	_deck_name.add_theme_color_override("font_color", UiArt.GOLD)
	_deck_name.text_changed.connect(func(text: String) -> void:
		var deck := _active_deck()
		if not deck.is_empty():
			deck["name"] = text.strip_edges()
			if _deck_list.item_count > 0:
				_deck_list.set_item_text(_active_index(), str(deck["name"])))
	_deck_count = _label(top, "", Rect2(770, 9, 240, 28), 17, UiArt.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_deck_layer = Control.new()
	_deck_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_child(_deck_layer)


func _build_bottom() -> void:
	var bottom := _section(BOTTOM_Y)
	_image(bottom, _region(INVENTORY_ART, BOTTOM_REGION), Rect2(Vector2.ZERO, BOTTOM_REGION.size))
	_title(bottom, "View Card Inventory", Rect2(8, 4, 332, 36), 21)
	var group := ButtonGroup.new()
	_by_building = _radio(bottom, "By Building", Rect2(44, 44, 140, 30), group)
	_by_age = _radio(bottom, "By Age", Rect2(204, 44, 110, 30), group)
	_by_building.button_pressed = true
	_by_building.toggled.connect(func(on: bool) -> void:
		if on:
			_by_age_mode = false
			_refresh_tabs()
			_refresh_inventory())
	_by_age.toggled.connect(func(on: bool) -> void:
		if on:
			_by_age_mode = true
			_refresh_tabs()
			_refresh_inventory())
	_tabs = Control.new()
	_tabs.mouse_filter = Control.MOUSE_FILTER_PASS
	bottom.add_child(_tabs)
	_level = _title(bottom, "", Rect2(8, 256, 332, 26), 19)
	_level_bar = TextureProgressBar.new()
	_level_bar.texture_under = UiArt.texture(XP_EMPTY_ART)
	_level_bar.texture_progress = UiArt.texture(XP_FULL_ART)
	_level_bar.nine_patch_stretch = true
	_level_bar.position = Vector2(44, 284)
	_level_bar.size = Vector2(260, 9)
	_level_bar.max_value = 1.0
	_level_bar.step = 0.0
	_level_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_level_bar)
	_xp = _label(bottom, "", Rect2(8, 294, 332, 18), 13, UiArt.PARCHMENT, HORIZONTAL_ALIGNMENT_CENTER)
	var glow := _image(bottom, CardTile.art(CardTile.GLOW_ART), Rect2(30, 316, 50, 50))
	glow.tooltip_text = "New cards you can add to your Home City: one for each level"
	_new_count = _label(bottom, "", Rect2(30, 316, 50, 50), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_label(bottom, "New Cards Available", Rect2(90, 328, 240, 26), 17, UiArt.GOLD)
	_help = _label(bottom, HELP_TEXT, Rect2(16, 368, 316, 54), 12, HELP_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.clip_text = false
	_help.size = Vector2(316, 54)
	_button(bottom, "Reset", Rect2(16, 424, 100, 28), _reset_deck)
	var unlock_button := _button(bottom, "Unlock All", Rect2(124, 424, 100, 28), _ask_unlock_all)
	unlock_button.tooltip_text = "Raise this Home City to the highest level and unlock every card, explorer upgrade and customization"
	_button(bottom, "Close", Rect2(232, 424, 100, 28), close)
	_label(bottom, "Inventory", Rect2(362, 7, 160, 22), 17, UiArt.GOLD)
	_header_new = _label(bottom, "", Rect2(530, 7, 260, 22), 15, UiArt.PARCHMENT, HORIZONTAL_ALIGNMENT_CENTER)
	_total = _label(bottom, "", Rect2(800, 7, 205, 22), 17, UiArt.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_inventory = Control.new()
	_inventory.position = INVENTORY_ORIGIN
	_inventory.size = INVENTORY_SIZE
	_inventory.mouse_filter = Control.MOUSE_FILTER_PASS
	bottom.add_child(_inventory)
	_lines = Control.new()
	_lines.size = INVENTORY_SIZE
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	_inventory.add_child(_lines)


func _radio(parent: Control, text: String, rect: Rect2, group: ButtonGroup) -> CheckBox:
	var radio := CheckBox.new()
	radio.text = text
	radio.button_group = group
	radio.position = rect.position
	radio.size = rect.size
	radio.focus_mode = Control.FOCUS_NONE
	radio.add_theme_font_size_override("font_size", 16)
	var off := UiArt.texture(RADIO_ART)
	var on := UiArt.texture(RADIO_ON_ART)
	if off and on:
		radio.add_theme_icon_override("radio_unchecked", off)
		radio.add_theme_icon_override("radio_checked", on)
	parent.add_child(radio)
	return radio


func _store_names() -> void:
	HomeCity.city(_civ)["explorer_name"] = _explorer.text.strip_edges()
	HomeCity.city(_civ)["city_name"] = _city.text.strip_edges()


func _load_nation() -> void:
	var nation := str(_nation.get_item_metadata(_nation.selected))
	_civ = nation.to_lower()
	HomeCity.career["nation"] = nation
	var entry := HomeCity.city(_civ)
	_flag.texture = _flag_texture()
	_explorer.text = str(entry.get("explorer_name", ""))
	_city.text = str(entry.get("city_name", ""))
	for deck: Dictionary in entry.get("decks", []):
		var cards: Array = deck.get("cards", [])
		deck["cards"] = cards.filter(func(tech: Variant) -> bool: return HomeCity.owns(_civ, str(tech)))
	_building = 0
	if start_building != "":
		var listed := HomeCity.buildings_of(_civ)
		for index in listed.size():
			if str((listed[index] as Dictionary).get("name", "")) == start_building:
				_building = index
		start_building = ""
	_refresh_all()


func _flag_texture() -> Texture2D:
	var flag := SkirmishLobby.flag_icon(_civ)
	if flag == null:
		flag = UiArt.cropped(FLAG_ART % _civ.trim_prefix("xp"))
	return flag


static func _inset(button: OptionButton) -> void:
	for state: String in SkirmishLobby.DROPDOWN_STATES:
		button.add_theme_stylebox_override(state, SkirmishLobby._dropdown_style(state))


func _refresh_all() -> void:
	_refresh_level()
	_refresh_deck_list()
	_refresh_deck()
	_refresh_tabs()
	_refresh_inventory()


func _thousands(value: int) -> String:
	var digits := str(absi(value))
	var parts: Array[String] = []
	while digits.length() > 3:
		parts.push_front(digits.substr(digits.length() - 3))
		digits = digits.substr(0, digits.length() - 3)
	parts.push_front(digits)
	return ("-" if value < 0 else "") + ",".join(parts)


func _refresh_level() -> void:
	var level := HomeCity.level_of(_civ)
	var xp := roundi(float(HomeCity.city(_civ).get("xp", 0.0)))
	var progress := HomeCity.level_progress(_civ)
	_level.text = "Home City Level %d" % level
	_level_bar.value = progress.x / maxf(progress.y, 1.0) if level < HomeCity.max_level() else 1.0
	_xp.text = "%s XP  -  %s to the next level" % [_thousands(xp), _thousands(maxi(0, roundi(progress.y - progress.x)))] if level < HomeCity.max_level() else "%s XP  -  the highest level" % _thousands(xp)
	var fresh := HomeCity.new_cards(_civ)
	_new_count.text = str(fresh)
	_header_new.text = "New Cards Available: %d" % fresh
	_total.text = "Total %d" % HomeCity.owned(_civ).size()


func _active_index() -> int:
	var entry := HomeCity.city(_civ)
	var decks: Array = entry.get("decks", [])
	return clampi(int(entry.get("active_deck", 0)), 0, maxi(decks.size() - 1, 0))


func _active_deck() -> Dictionary:
	var decks: Array = HomeCity.city(_civ).get("decks", [])
	return decks[_active_index()] if not decks.is_empty() else {}


func _deck_cards() -> Array:
	var deck := _active_deck()
	if deck.is_empty():
		return []
	if not deck.get("cards") is Array:
		deck["cards"] = []
	return deck["cards"]


func _refresh_deck_list() -> void:
	_deck_list.clear()
	var decks: Array = HomeCity.city(_civ).get("decks", [])
	var active := _active_index()
	var flag := _flag_texture()
	for index in decks.size():
		var deck: Dictionary = decks[index]
		_deck_list.add_item(str(deck.get("name", "Deck")), flag if index == active else null)
	if not decks.is_empty():
		_deck_list.select(active)


func _card_age(card: Dictionary) -> int:
	return clampi(int(card.get("age", 0)), 0, DECK_ROWS.size() - 1)


func _refresh_deck() -> void:
	for child in _deck_layer.get_children():
		child.queue_free()
	var deck := _active_deck()
	var cards := _deck_cards()
	_deck_name.text = str(deck.get("name", ""))
	_deck_count.text = "Cards in Deck: %d/%d" % [cards.size(), HomeCity.max_deck(_civ)]
	for age in DECK_ROWS.size():
		var row: Rect2 = DECK_ROWS[age]
		var in_age: Array = []
		for tech: Variant in cards:
			var card := HomeCity.card_entry(_civ, str(tech))
			if not card.is_empty() and _card_age(card) == age:
				in_age.append(card)
		if in_age.is_empty():
			continue
		var side := minf(DECK_TILE, floorf(row.size.x / in_age.size()) - DECK_GAP)
		var top := row.position.y + (row.size.y - side) * 0.5
		for index in in_age.size():
			var card: Dictionary = in_age[index]
			var tile := CardTile.new()
			tile.setup(card, side)
			tile.position = Vector2(row.position.x + 3.0 + index * (side + DECK_GAP), top)
			tile.tooltip_text = _tooltip(card, "In your deck: click to take it out")
			tile.clicked.connect(_on_deck_click)
			_deck_layer.add_child(tile)


func _tab_texture(style: String, row: int, selected: bool) -> Texture2D:
	var art := str(TAB_ART.get(style, TAB_ART["european"]))
	if not selected:
		return _region(art, PLAIN_TAB)
	return _region(art, Rect2(0, row * 28, TAB_WIDTH, TAB_HEIGHT))


func _tab(texture: Texture2D, rect: Rect2, text: String, selected: bool, hint: String) -> TextureRect:
	var tab := _image(_tabs, texture, rect)
	tab.mouse_filter = Control.MOUSE_FILTER_STOP
	tab.tooltip_text = hint
	var label := _label(tab, text, Rect2(Vector2.ZERO, rect.size - Vector2(12, 0)), 17 if selected else 14, Color.WHITE if selected else UiArt.PARCHMENT, HORIZONTAL_ALIGNMENT_RIGHT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tab


func _refresh_tabs() -> void:
	for child in _tabs.get_children():
		child.queue_free()
	if _by_age_mode:
		var owned_by_age := [0, 0, 0, 0]
		for tech: Variant in HomeCity.owned(_civ):
			var card := HomeCity.card_entry(_civ, str(tech))
			if not card.is_empty():
				owned_by_age[_card_age(card)] = int(owned_by_age[_card_age(card)]) + 1
		for age in AGE_TAB_ROWS.size():
			var rect := Rect2(TAB_RIGHT - TAB_WIDTH, TAB_TOP + age * (TAB_HEIGHT + AGE_TAB_GAP), TAB_WIDTH, TAB_HEIGHT)
			var caption := "%s (%d)" % [Economy.AGE_NAMES[age], int(owned_by_age[age])]
			_tab(_region(AGE_TAB_ART, Rect2(0, int(AGE_TAB_ROWS[age]) * 28, TAB_WIDTH, TAB_HEIGHT)), rect, caption, false, "%s cards in your Home City" % Economy.AGE_NAMES[age])
		return
	var buildings := HomeCity.buildings_of(_civ)
	var style := HomeCity.style_of(_civ)
	var top := TAB_TOP
	for index in buildings.size():
		var building: Dictionary = buildings[index]
		var selected := index == _building
		var row := int(TAB_ROWS[index]) if index < TAB_ROWS.size() else 0
		var height := TAB_HEIGHT if selected else PLAIN_TAB.size.y
		var width := TAB_WIDTH if selected else PLAIN_TAB.size.x
		var title := str(building.get("title", building.get("name", "")))
		var hint := "%s: %s" % [title, str(building.get("rollover", ""))]
		var tab := _tab(_tab_texture(style, row, selected), Rect2(TAB_RIGHT - width, top, width, height), title, selected, hint)
		var chosen := index
		tab.gui_input.connect(func(event: InputEvent) -> void:
			var press := event as InputEventMouseButton
			if press and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
				_building = chosen
				_refresh_tabs()
				_refresh_inventory())
		top += height + TAB_GAP


func _tile_state(tech: String) -> CardTile.State:
	if HomeCity.owns(_civ, tech):
		return CardTile.State.OWNED
	var problem := HomeCity.unlock_problem(_civ, tech)
	if problem == "":
		return CardTile.State.UNLOCKABLE
	if int(HomeCity.card_entry(_civ, tech).get("level", 0)) > HomeCity.level_of(_civ):
		return CardTile.State.LEVEL_LOCKED
	return CardTile.State.BLOCKED


func _status(tech: String) -> String:
	if HomeCity.owns(_civ, tech):
		return "In your deck: click to take it out" if _deck_cards().has(tech) else "In your Home City: click to put it in your deck"
	var problem := HomeCity.unlock_problem(_civ, tech)
	return "Click to add it to your Home City" if problem == "" else "Locked: " + problem


func _tooltip(card: Dictionary, status: String) -> String:
	var tech := str(card.get("tech", ""))
	var lines: Array[String] = [Techs.display(tech)]
	var description := Techs.rollover(tech)
	if description != "":
		lines.append(description)
	var shipped := HomeCity.card_text(tech)
	if shipped != "":
		lines.append("Ships: " + shipped)
	var age := _card_age(card)
	var limit := int(card.get("max_count", 1))
	var sends := "any number of times" if limit < 0 else ("once" if limit == 1 else "%d times" % limit)
	var age_line := "%s (%s)  -  can be sent %s" % [Economy.AGE_NAMES[age], Economy.AGE_NUMERALS[age], sends]
	if bool(card.get("infinite_in_last_age", false)) and limit >= 0:
		age_line += ", without limit in the %s" % Economy.AGE_NAMES[mini(HomeCity.LAST_AGE, Economy.AGE_NAMES.size() - 1)]
	lines.append(age_line)
	if CardTile.is_team(tech):
		lines.append("TEAM: every ally receives it")
	var building := HomeCity.building_of(_civ, tech)
	var origin := "From the %s" % str(building.get("title", "")) if not building.is_empty() else ""
	var level := int(card.get("level", 0))
	if level > 0:
		origin += ("  -  " if origin != "" else "") + "Home City level %d" % level
	if origin != "":
		lines.append(origin)
	var parent := HomeCity.tree_parent(_civ, tech)
	if parent != "":
		lines.append("Follows %s" % Techs.display(parent))
	lines.append(status)
	return "\n".join(lines)


func _clear_inventory() -> void:
	for child in _inventory.get_children():
		if child != _lines:
			child.queue_free()
	_line_pairs.clear()


func _add_tile(card: Dictionary, spot: Vector2, side: float) -> CardTile:
	var tech := str(card.get("tech", ""))
	var tile := CardTile.new()
	tile.setup(card, side)
	tile.position = spot
	tile.set_state(_tile_state(tech), _deck_cards().has(tech))
	tile.tooltip_text = _tooltip(card, _status(tech))
	tile.clicked.connect(_on_inventory_click)
	_inventory.add_child(tile)
	return tile


func _pane_label(pane: int, text: String, reached: bool) -> void:
	var label := _label(_inventory, text, Rect2(2, float(PANE_TOPS[pane]) + 3.0, TREE_LEFT - 4.0, 16), 12, UiArt.GOLD if reached else LOCKED_TIER, HORIZONTAL_ALIGNMENT_CENTER)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _refresh_inventory() -> void:
	_clear_inventory()
	if _by_age_mode:
		_fill_by_age()
	else:
		_fill_by_building()
	_lines.queue_redraw()
	_refresh_level()


func _fill_by_building() -> void:
	var buildings := HomeCity.buildings_of(_civ)
	if buildings.is_empty():
		_say("Run the importer once more to bring in the Home City card trees.", true)
		return
	_building = clampi(_building, 0, buildings.size() - 1)
	var level := HomeCity.level_of(_civ)
	for pane in TIER_LEVELS.size():
		var needed := int(TIER_LEVELS[pane])
		_pane_label(pane, "Start" if needed == 0 else "Lv %d" % needed, level >= needed)
	var rects := {}
	var placed: Array = buildings[_building].get("cards", [])
	var fit := _tree_fit(placed)
	var step: float = fit.x
	var side: float = fit.y
	for spot: Dictionary in placed:
		var card := HomeCity.card_entry(_civ, str(spot.get("tech", "")))
		if card.is_empty():
			continue
		var row := clampi(roundi(float(spot.get("y", 1.0))), 1, ROW_TIERS.size())
		var pane := int(ROW_TIERS[row - 1])
		var slot := 0 if row == ROW_TIERS.size() else (row - 1) % 2
		var spot_at := Vector2(TREE_LEFT + float(spot.get("x", 0.0)) * step, float(PANE_TOPS[pane]) + ROW_TOP + slot * ROW_STEP + (TILE - side) * 0.5)
		_add_tile(card, spot_at, side)
		rects[str(card["tech"]).to_lower()] = Rect2(spot_at, Vector2(side, side))
	for spot: Dictionary in placed:
		var tech := str(HomeCity.card_entry(_civ, str(spot.get("tech", ""))).get("tech", ""))
		var parent := HomeCity.tree_parent(_civ, tech) if tech != "" else ""
		if parent != "" and rects.has(parent.to_lower()) and rects.has(tech.to_lower()):
			_line_pairs.append([rects[parent.to_lower()], rects[tech.to_lower()], HomeCity.owns(_civ, parent) and HomeCity.owns(_civ, tech)])


func _tree_fit(placed: Array) -> Vector2:
	var span := 0.0
	var rows := {}
	for spot: Dictionary in placed:
		span = maxf(span, float(spot.get("x", 0.0)))
		var row := roundi(float(spot.get("y", 1.0)))
		if not rows.has(row):
			rows[row] = []
		(rows[row] as Array).append(float(spot.get("x", 0.0)))
	var room := INVENTORY_SIZE.x - TREE_LEFT - TILE - TREE_FIT_MARGIN
	if span <= 0.0 or span * TREE_STEP <= room:
		return Vector2(TREE_STEP, TILE)
	var step := room / span
	var gap := INF
	for row: int in rows:
		var line: Array = rows[row]
		line.sort()
		for index in range(1, line.size()):
			gap = minf(gap, float(line[index]) - float(line[index - 1]))
	var side := TILE if gap == INF else clampf(floorf(step * gap - TREE_FIT_GAP), MIN_TILE, TILE)
	return Vector2(step, side)


func _card_order(civ_cards: Array, buildings: Array) -> Dictionary:
	var order := {}
	for index in civ_cards.size():
		order[str((civ_cards[index] as Dictionary).get("tech", "")).to_lower()] = 100000 + index
	for building_index in buildings.size():
		for spot: Dictionary in (buildings[building_index] as Dictionary).get("cards", []):
			order[str(spot.get("tech", "")).to_lower()] = building_index * 1000 + roundi(float(spot.get("y", 0.0)) * 100.0 + float(spot.get("x", 0.0)) * 10.0)
	return order


func _fill_by_age() -> void:
	var order := _card_order(HomeCity.cards_of(_civ), HomeCity.buildings_of(_civ))
	var by_age: Array = [[], [], [], []]
	for tech: Variant in HomeCity.owned(_civ):
		var card := HomeCity.card_entry(_civ, str(tech))
		if not card.is_empty():
			(by_age[_card_age(card)] as Array).append(card)
	var width := INVENTORY_SIZE.x - TREE_LEFT - 16.0
	for age in by_age.size():
		var cards: Array = by_age[age]
		cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(order.get(str(a["tech"]).to_lower(), 0)) < int(order.get(str(b["tech"]).to_lower(), 0)))
		_pane_label(age, str(Economy.AGE_NUMERALS[age]), true)
		var height := float(PANE_HEIGHTS[age]) - ROW_TOP * 2.0
		var side := TILE
		while side > MIN_TILE:
			var per_row := maxi(1, floori(width / (side + AGE_GAP)))
			var rows := ceili(float(cards.size()) / per_row)
			if rows * (side + AGE_ROW_GAP) - AGE_ROW_GAP <= height:
				break
			side -= 2.0
		var columns := maxi(1, floori(width / (side + AGE_GAP)))
		for index in cards.size():
			var column := index % columns
			var line := floori(float(index) / columns)
			_add_tile(cards[index], Vector2(TREE_LEFT + column * (side + AGE_GAP), float(PANE_TOPS[age]) + ROW_TOP + line * (side + AGE_ROW_GAP)), side)


func _draw_lines() -> void:
	for pair: Array in _line_pairs:
		var from: Rect2 = pair[0]
		var to: Rect2 = pair[1]
		var color := LINE_BRIGHT if bool(pair[2]) else LINE_DIM
		var start := Vector2(from.get_center().x, from.end.y)
		var finish := Vector2(to.get_center().x, to.position.y)
		if absf(start.x - finish.x) < 1.0:
			_lines.draw_line(start, finish, color, LINE_WIDTH)
			continue
		var middle := (start.y + finish.y) * 0.5
		_lines.draw_polyline(PackedVector2Array([start, Vector2(start.x, middle), Vector2(finish.x, middle), finish]), color, LINE_WIDTH)


func _say(text: String, warning := false) -> void:
	_message_serial += 1
	var serial := _message_serial
	_help.text = text
	_help.add_theme_color_override("font_color", WARN_COLOR if warning else HELP_COLOR)
	await get_tree().create_timer(MESSAGE_SECONDS).timeout
	if serial == _message_serial and is_instance_valid(_help):
		_help.text = HELP_TEXT
		_help.add_theme_color_override("font_color", HELP_COLOR)


func _on_deck_click(tech: String) -> void:
	_deck_cards().erase(tech)
	_refresh_deck()
	_refresh_inventory()


func _on_inventory_click(tech: String) -> void:
	if HomeCity.owns(_civ, tech):
		var cards := _deck_cards()
		if _active_deck().is_empty():
			return
		if cards.has(tech):
			cards.erase(tech)
		elif cards.size() >= HomeCity.max_deck(_civ):
			_say("Your deck is full (%d cards). Take a card out first, or reach a higher Home City level for more room." % HomeCity.max_deck(_civ), true)
			return
		else:
			cards.append(tech)
		_refresh_deck()
		_refresh_inventory()
		return
	var problem := HomeCity.unlock_problem(_civ, tech)
	if problem != "":
		_say("%s: %s." % [Techs.display(tech), problem], true)
		return
	_ask_unlock(tech)


func _ink(parent: Control, text: String, rect: Rect2, font_size: int, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := _label(parent, text, rect, font_size, UiArt.INK, align)
	label.add_theme_constant_override("outline_size", 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.size = rect.size
	return label


func _ask_unlock(tech: String) -> void:
	_close_dialog()
	var card := HomeCity.card_entry(_civ, tech)
	_dialog = Control.new()
	_dialog.size = CANVAS
	_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.add_child(_dialog)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.size = CANVAS
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.add_child(shade)
	var paper := Rect2(292, 236, 440, 262)
	var parchment := _image(_dialog, UiArt.cropped(ACCEPT_ART), paper)
	if parchment.texture == null:
		var plain := ColorRect.new()
		plain.color = UiArt.PARCHMENT
		plain.position = paper.position
		plain.size = paper.size
		_dialog.add_child(plain)
	var tile := CardTile.new()
	tile.setup(card, 64.0)
	tile.position = paper.position + Vector2(30, 30)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.add_child(tile)
	var name_label := _ink(_dialog, Techs.display(tech), Rect2(paper.position + Vector2(108, 26), Vector2(300, 28)), 20)
	name_label.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	var details: Array[String] = []
	var description := Techs.rollover(tech)
	if description != "":
		details.append(description)
	var shipped := HomeCity.card_text(tech)
	if shipped != "":
		details.append("Ships: " + shipped)
	var building := HomeCity.building_of(_civ, tech)
	if not building.is_empty():
		details.append("From the %s, %s" % [str(building.get("title", "")), Economy.AGE_NAMES[_card_age(card)]])
	_ink(_dialog, "\n".join(details), Rect2(paper.position + Vector2(108, 56), Vector2(300, 96)), 13)
	_ink(_dialog, "Permanently add this card to your Home City? You can choose one new card for each Home City level (%d left)." % HomeCity.new_cards(_civ),
		Rect2(paper.position + Vector2(34, 156), Vector2(372, 44)), 14, HORIZONTAL_ALIGNMENT_CENTER)
	_button(_dialog, "Accept", Rect2(paper.position + Vector2(56, 206), Vector2(150, 30)), func() -> void:
		_close_dialog()
		if HomeCity.unlock(_civ, tech):
			_say("%s joined your Home City." % Techs.display(tech))
		_refresh_tabs()
		_refresh_inventory())
	_button(_dialog, "Cancel", Rect2(paper.position + Vector2(234, 206), Vector2(150, 30)), _close_dialog)


func _ask_unlock_all() -> void:
	_close_dialog()
	_dialog = Control.new()
	_dialog.size = CANVAS
	_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.add_child(_dialog)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.size = CANVAS
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.add_child(shade)
	var paper := Rect2(292, 236, 440, 262)
	var parchment := _image(_dialog, UiArt.cropped(ACCEPT_ART), paper)
	if parchment.texture == null:
		var plain := ColorRect.new()
		plain.color = UiArt.PARCHMENT
		plain.position = paper.position
		plain.size = paper.size
		_dialog.add_child(plain)
	var heading := _ink(_dialog, "Unlock All", Rect2(paper.position + Vector2(30, 26), Vector2(380, 30)), 22, HORIZONTAL_ALIGNMENT_CENTER)
	heading.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	_ink(_dialog, "Raise %s to Home City level %d and unlock every card, explorer upgrade and customization of this nation? Your decks stay as they are." % [HomeCity.city_name(_civ), HomeCity.max_level()],
		Rect2(paper.position + Vector2(34, 76), Vector2(372, 110)), 15, HORIZONTAL_ALIGNMENT_CENTER)
	_button(_dialog, "Unlock All", Rect2(paper.position + Vector2(56, 206), Vector2(150, 30)), func() -> void:
		_close_dialog()
		var added := HomeCity.unlock_all(_civ)
		_say("Unlocked: %d cards, %d explorer upgrades, %d customizations. %s is level %d." % [int(added["cards"]), int(added["explorer"]), int(added["props"]),
			HomeCity.city_name(_civ), HomeCity.level_of(_civ)])
		_refresh_all())
	_button(_dialog, "Cancel", Rect2(paper.position + Vector2(234, 206), Vector2(150, 30)), _close_dialog)


func _close_dialog() -> void:
	if _dialog and is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = null


func _create_deck() -> void:
	var entry := HomeCity.city(_civ)
	var decks: Array = entry["decks"]
	decks.append({"name": "Deck %d" % (decks.size() + 1), "cards": []})
	entry["active_deck"] = decks.size() - 1
	_refresh_deck_list()
	_refresh_deck()
	_refresh_inventory()


func _copy_deck() -> void:
	var source := _active_deck()
	if source.is_empty():
		return
	var entry := HomeCity.city(_civ)
	var decks: Array = entry["decks"]
	decks.append({"name": "%s (copy)" % str(source.get("name", "Deck")), "cards": _deck_cards().duplicate()})
	entry["active_deck"] = decks.size() - 1
	_refresh_deck_list()
	_refresh_deck()
	_refresh_inventory()


func _delete_deck() -> void:
	var entry := HomeCity.city(_civ)
	var decks: Array = entry["decks"]
	if decks.size() <= 1:
		_say("You need at least one deck.", true)
		return
	decks.remove_at(_active_index())
	entry["active_deck"] = 0
	_refresh_deck_list()
	_refresh_deck()
	_refresh_inventory()


func _reset_deck() -> void:
	var deck := _active_deck()
	if deck.is_empty():
		return
	deck["cards"] = HomeCity.default_deck(_civ).filter(func(tech: Variant) -> bool: return HomeCity.owns(_civ, str(tech)))
	_refresh_deck()
	_refresh_inventory()


func close() -> void:
	_store_names()
	HomeCity.save_career()
	HomeCity.apply_to_lobby()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _dialog:
			_close_dialog()
		else:
			close()
