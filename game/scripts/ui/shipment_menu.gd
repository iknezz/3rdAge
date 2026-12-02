class_name ShipmentMenu
extends Control

signal closed

const COLUMNS := 10
const CELL := Vector2(74, 96)
const ICON := 54.0
const LOCKED := Color(0.32, 0.3, 0.3)
const SENT := Color(0.55, 0.55, 0.5)

var session: PlayerSession = null
var _title: Label = null
var _footer: Label = null
var _bar: ProgressBar = null
var _cells: Dictionary = {}
var _queue: HBoxContainer = null
var _queue_shown := "-"
const QUEUE_ICON := 34.0
const UNDO_COLOR := Color(1.0, 0.45, 0.35)


func _ready() -> void:
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	var player := session.hero.player
	_title = UiArt.title_label("Home City: %s" % str(HomeCity.state(player).get("city", "")), 26)
	column.add_child(_title)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(COLUMNS * (CELL.x + 6), 14)
	_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.86, 0.68, 0.26)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.05, 0.03)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", back)
	column.add_child(_bar)
	for age in range(0, Economy.AGE_NAMES.size()):
		var cards: Array = HomeCity.deck(player).filter(func(card: Variant) -> bool:
			return int(HomeCity.card_entry(MatchSetup.civ_selector(player), str(card)).get("age", 0)) == age)
		if cards.is_empty():
			continue
		var heading := Label.new()
		heading.text = Economy.AGE_NAMES[age]
		heading.add_theme_color_override("font_color", UiArt.GOLD)
		heading.add_theme_font_size_override("font_size", 14)
		column.add_child(heading)
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		column.add_child(grid)
		for card: Variant in cards:
			grid.add_child(_cell(str(card)))
	_queue = HBoxContainer.new()
	_queue.alignment = BoxContainer.ALIGNMENT_CENTER
	_queue.add_theme_constant_override("separation", 6)
	_queue.custom_minimum_size = Vector2(0, QUEUE_ICON + 10)
	column.add_child(_queue)
	_footer = Label.new()
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_font_size_override("font_size", 14)
	_footer.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	column.add_child(_footer)
	_refresh()


func _cell(card: String) -> Control:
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
	icon.texture = Techs.icon(card)
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var name_label := Label.new()
	name_label.text = Techs.display(card)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override("font_size", 10)
	name_label.custom_minimum_size = Vector2(CELL.x - 4, 28)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	var count := Label.new()
	count.position = Vector2(CELL.x - 24, 2)
	count.size = Vector2(20, 14)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_font_size_override("font_size", 12)
	count.add_theme_color_override("font_color", UiArt.GOLD)
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(count)
	var description := Techs.rollover(card)
	var shipped := HomeCity.card_text(card)
	button.tooltip_text = "%s%s%s" % [Techs.display(card), "\n" + description if description != "" else "", "\nShips: " + shipped if shipped != "" else ""]
	button.pressed.connect(func() -> void: _send(card))
	_cells[card] = {"button": button, "icon": icon, "count": count}
	return button


func _refresh() -> void:
	var player := session.hero.player
	var ready := HomeCity.ready_count(player)
	_bar.value = HomeCity.xp(player) / maxf(HomeCity.next_cost(player), 1.0) * 100.0
	var transit := HomeCity.in_transit(player)
	var status := "%d shipment%s ready" % [ready, "" if ready == 1 else "s"]
	if not transit.is_empty():
		status = "%s arriving in %d s%s  -  %s" % [Techs.display(str(transit["card"])), ceili(float(transit["left"])), HomeCity.queued_text(player), status]
	_footer.text = "%s  -  XP %d / %d  -  H to close" % [status, floori(HomeCity.xp(player)), roundi(HomeCity.next_cost(player))]
	_refresh_queue(player)
	for card: String in _cells:
		var cell: Dictionary = _cells[card]
		var problem := HomeCity.card_problem(player, card)
		var used := HomeCity.used(player, card)
		(cell["count"] as Label).text = str(used) if used > 0 else ""
		var blocked := problem != "" and not problem.begins_with("no shipment") and not problem.begins_with("a shipment")
		(cell["icon"] as TextureRect).modulate = LOCKED if blocked else (SENT if problem != "" else Color.WHITE)
		(cell["button"] as Button).tooltip_text = (cell["button"] as Button).tooltip_text.get_slice("\n\n", 0) + ("\n\n" + problem.capitalize() if problem != "" else "")


func _process(_delta: float) -> void:
	if session and is_instance_valid(session.hero):
		_refresh()


func _refresh_queue(player: int) -> void:
	var transit: Array = HomeCity.state(player).get("transit", [])
	var shown := ",".join(transit.map(func(item: Dictionary) -> String: return str(item["card"])))
	if shown == _queue_shown:
		return
	_queue_shown = shown
	for child in _queue.get_children():
		child.queue_free()
	if transit.is_empty():
		return
	var caption := Label.new()
	caption.text = "On the way (click to undo):"
	caption.add_theme_font_size_override("font_size", 13)
	caption.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	_queue.add_child(caption)
	for index in transit.size():
		var card := str(transit[index]["card"])
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.icon = Techs.icon(card)
		button.expand_icon = true
		button.custom_minimum_size = Vector2(QUEUE_ICON + 34, QUEUE_ICON + 8)
		button.text = "x"
		button.add_theme_color_override("font_color", UNDO_COLOR)
		button.tooltip_text = "Undo %s
The shipment comes back to your Home City and you can send another card." % Techs.display(card)
		button.pressed.connect(func() -> void: _undo(index))
		_queue.add_child(button)


func _undo(index: int) -> void:
	var problem := HomeCity.cancel(session.hero.player, index)
	if problem != "":
		session.notice.emit("Can't undo the shipment: %s" % problem)


func _send(card: String) -> void:
	var problem := HomeCity.send(session.hero.player, card)
	if problem != "":
		session.notice.emit("Can't send %s: %s" % [Techs.display(card), problem])


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.is_action("home_city"):
		get_viewport().set_input_as_handled()
		close()
