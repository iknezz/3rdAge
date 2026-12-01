class_name BuildMenu
extends Control

signal chosen(building_name: String)
signal closed

const COLUMNS := 6
const CELL := Vector2(92, 104)
const ICON := 56.0
const LOCKED := Color(0.32, 0.3, 0.3)
const SHORT := Color(1.0, 0.55, 0.45)
const CAMP_CELL := Vector2(150, 44)
const CampLights := preload("res://scripts/sim/camp_lights.gd")

var session: PlayerSession = null
var _grid: GridContainer = null
var _title: Label = null
var _footer: Label = null
var _cells: Dictionary = {}
var _camp_cells: Dictionary = {}


func _ready() -> void:
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			close())
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	_title = UiArt.title_label("Build", 28)
	column.add_child(_title)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	column.add_child(_grid)
	var camp := HBoxContainer.new()
	camp.alignment = BoxContainer.ALIGNMENT_CENTER
	camp.add_theme_constant_override("separation", 6)
	column.add_child(camp)
	var camp_title := Label.new()
	camp_title.text = "%s:" % HomeCity.hero_name(session.hero.player)
	camp_title.add_theme_font_size_override("font_size", 14)
	camp_title.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	camp.add_child(camp_title)
	for kind: String in CampLights.KINDS:
		var button := Button.new()
		button.custom_minimum_size = CAMP_CELL
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 12)
		button.tooltip_text = "%s
Lights the night. The Explorer places it within %d m of himself." % [CampLights.display(kind), int(CampLights.REACH)]
		button.pressed.connect(func() -> void: _choose_camp(kind))
		camp.add_child(button)
		_camp_cells[kind] = button
	_footer = Label.new()
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_font_size_override("font_size", 14)
	_footer.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	column.add_child(_footer)
	for building_name in Economy.buildings_for(session.hero.player):
		_grid.add_child(_cell(building_name))
	_refresh()


func _cell(building_name: String) -> Control:
	var manifest := AssetCache.unit(building_name)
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
	var path := str(manifest.get("ui", {}).get("icon", ""))
	icon.texture = AssetCache.texture(path) if path != "" else null
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var name_label := Label.new()
	name_label.text = str(manifest.get("display_name", building_name))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.clip_text = true
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	var cost_label := Label.new()
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.add_theme_font_size_override("font_size", 10)
	cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(cost_label)
	var lock := Label.new()
	lock.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	lock.add_theme_font_size_override("font_size", 30)
	lock.add_theme_color_override("font_color", UiArt.GOLD)
	lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock.position = Vector2(0, 10)
	lock.size = Vector2(CELL.x, ICON)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(lock)
	button.pressed.connect(func() -> void: _choose(building_name))
	_cells[building_name] = {"button": button, "icon": icon, "cost": cost_label, "lock": lock}
	return button


func _refresh() -> void:
	var player := session.hero.player
	_title.text = "Build  -  %s" % Economy.age_name(player)
	for building_name: String in _cells:
		var cell: Dictionary = _cells[building_name]
		var price := Economy.price(player, building_name)
		var age_problem := Economy.age_problem(player, building_name)
		if age_problem == "":
			age_problem = Economy.limit_problem(player, building_name)
		var affordable := Economy.can_afford(player, price)
		var button := cell["button"] as Button
		(cell["cost"] as Label).text = Economy.cost_text(price)
		(cell["cost"] as Label).add_theme_color_override("font_color", UiArt.PARCHMENT if affordable else SHORT)
		(cell["icon"] as TextureRect).modulate = Color.WHITE if age_problem == "" else LOCKED
		(cell["lock"] as Label).text = "" if age_problem == "" else (Economy.AGE_NUMERALS[Economy.required_age(building_name, player)] if Economy.age_problem(player, building_name) != "" else "max")
		var display := Techs.unit_display(player, building_name)
		button.tooltip_text = "%s\n%s%s" % [display, Economy.cost_text(price), "" if age_problem == "" else "\n" + age_problem.capitalize()]
	for kind: String in _camp_cells:
		var affordable := Economy.can_afford(player, CampLights.cost(kind))
		var button := _camp_cells[kind] as Button
		button.text = "%s
%s" % [CampLights.display(kind), Economy.cost_text(CampLights.cost(kind))]
		button.add_theme_color_override("font_color", UiArt.PARCHMENT if affordable else SHORT)
	var next := Economy.age(player) + 1
	if Economy.age_progress(player) >= 0.0:
		_footer.text = "Advancing to the %s: %d %%" % [Economy.AGE_NAMES[next], floori(Economy.age_progress(player) * 100.0)]
	elif next < Economy.AGE_NAMES.size():
		_footer.text = "Advance to the %s at a Town Center (%s) to unlock more buildings." % [Economy.AGE_NAMES[next], Economy.cost_text(Economy.next_age_cost(player))]
	else:
		_footer.text = "All ages reached."


func _process(_delta: float) -> void:
	if session and is_instance_valid(session.hero):
		_refresh()


func _choose(building_name: String) -> void:
	var player := session.hero.player
	var problem := Economy.age_problem(player, building_name)
	if problem == "":
		problem = Economy.limit_problem(player, building_name)
	var price := Economy.price(player, building_name)
	if problem == "" and not Economy.can_afford(player, price):
		problem = "need %s" % Economy.missing(player, price)
	if problem != "":
		session.notice.emit("Can't build %s: %s" % [str(AssetCache.unit(building_name).get("display_name", building_name)), problem])
		return
	chosen.emit(building_name)
	close()


func _choose_camp(kind: String) -> void:
	var player := session.hero.player
	if not Economy.can_afford(player, CampLights.cost(kind)):
		session.notice.emit("Can't place the %s: need %s" % [CampLights.display(kind), Economy.missing(player, CampLights.cost(kind))])
		return
	chosen.emit(kind)
	close()


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_B]:
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		close()
