class_name Hud
extends CanvasLayer

const FRAME_ART := "art/ui/ingame/ingame/mission_objectives"
const RESULT_SCREEN := preload("res://scripts/ui/result_screen.gd")
const BANNER_SECONDS := 7.0
const BANNER_AT := Vector2(0, 150)
const MONOPOLY_AT := Vector2(0, 44)
const CARD_PORTRAIT := 56.0
const RESOURCE_ICONS := {"Food": "art/ui/ingame/ingame/resource_food", "Wood": "art/ui/ingame/ingame/resource_wood", "Gold": "art/ui/ingame/ingame/resource_gold", "Trade": "art/ui/ingame/resource_trade"}
const POPULATION_ICON := "art/ui/ingame/ingame/resource_population"
const IDLE_ICON := "art/ui/banners/idle_villager"
const IDLE_REGION := Rect2(0, 0, 32, 78)
const IDLE_SIZE := Vector2(40, 97.5)
const IDLE_GAP := 6.0
const MENU_ART := "art/ui/ingame/ingame_menu_normal"
const MENU_HOVER_ART := "art/ui/ingame/ingame_menu_active"
const MENU_PRESSED_ART := "art/ui/ingame/ingame_menu_depressed"
const MENU_SCALE := 1.25
const MENU_MARGIN := 8.0
const MENU_FALLBACK_SIZE := Vector2(106, 26)
const PORTRAIT_SIZE := 64
const TRACK_TOAST_SECONDS := 5.0
const NOTICE_SECONDS := 6.0
const HIT_MARKER_SECONDS := 0.2
const TARGET_LINGER := 0.15
const TARGET_GAP := 8.0
const TARGET_BAR_SIZE := Vector2(240, 10)
const TARGET_WELL := Color(0.25, 0.75, 0.2)
const TARGET_HURT := Color(0.85, 0.2, 0.1)
const HIT_COLOR := Color(1.0, 0.3, 0.25)
const OBJECTIVES_AT := Vector2(-8, 84)
const OBJECTIVES_TITLE := "Objectives"
const DIALOGUE_AT := Vector2(0, -300)
const DIALOGUE_WIDTH := 640.0

var session: PlayerSession = null
var _info: Label
var _shipments: ShipmentTracker = null
var _crosshair: Label
var _weapon: Label
var _squad: Label
var _squad_row: HBoxContainer = null
var _squad_slots: Array[Dictionary] = []
const STATUS_REFRESH := 0.2
var _status_wait := 0.0
var _squad_wait := 0.0
const SQUAD_PORTRAITS := 10
const SQUAD_PORTRAIT_SIZE := Vector2(26, 26)
const SQUAD_REFRESH := 0.25
const SQUAD_BAR_HEIGHT := 3.0
const SQUAD_HURT := Color(0.85, 0.2, 0.1)
const SQUAD_WELL := Color(0.25, 0.75, 0.2)
const POWER_SLOTS := 6
const POWER_ICON_SIZE := Vector2(30, 30)
const POWER_COOLING := Color(0.45, 0.45, 0.5)
var _power_row: HBoxContainer = null
var _fade_rect: ColorRect = null
var _fade_tween: Tween = null
const FADE_HOLD_LIMIT := 6.0
var _power_slots: Array[Dictionary] = []
var _radial: RadialMenu
var _resources: HBoxContainer
var _resource_values: Dictionary = {}
var _weapons: Dictionary = {}
var _placing: Label
var _console: Console = null
var _idle_button: TextureButton = null
var _idle_count: Label = null
var _menu: GameMenu = null
var menu_button: TextureButton = null
var _build_menu: BuildMenu = null
var _shipment_menu: ShipmentMenu = null
var _age_label: Label = null
var _notice: Label
var _notice_tween: Tween = null
var _banner_title: Label = null
var _banner_text: Label = null
var _banner_tween: Tween = null
var _monopoly: Label = null
var result_screen: Control = null
var _hit_timer := 0.0
var _bars: HudBars
var _box: Panel
var _track: Label
var _card: PanelContainer = null
var _torch_hint: Label = null
var _target_panel: PanelContainer = null
var _target_name: Label = null
var _target_bar: ProgressBar = null
var _target_fill: StyleBoxFlat = null
var _target_building: Building = null
var _target_left := 0.0
var chat: ChatBox = null
var _card_portrait: TextureRect = null
var _card_name: Label = null
var _card_health: ProgressBar = null
var _track_tween: Tween = null
var _objectives: Label = null
var _dialogue: Label = null
var _dialogue_tween: Tween = null


func _ready() -> void:
	_bars = HudBars.new()
	add_child(_bars)
	_info = _framed(13, Control.PRESET_TOP_LEFT, Vector2(8, 8))
	_shipments = ShipmentTracker.new()
	_shipments.name = "Shipments"
	add_child(_shipments)
	_build_idle_button()
	_build_hero_card()
	_radial = RadialMenu.new()
	_radial.visible = false
	add_child(_radial)
	_build_resource_bar()
	_placing = _framed(15, Control.PRESET_CENTER_BOTTOM, Vector2(0, -330))
	_build_menu_button()
	_notice = _framed(18, Control.PRESET_CENTER_TOP, Vector2(0, 74))
	_notice.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	_notice.add_theme_color_override("font_color", UiArt.GOLD)
	_notice.get_parent().modulate.a = 0.0
	_build_banner()
	_monopoly = _framed(15, Control.PRESET_CENTER_TOP, MONOPOLY_AT)
	_monopoly.add_theme_color_override("font_color", UiArt.GOLD)
	_monopoly.get_parent().visible = false
	_crosshair = _label(22, Control.PRESET_CENTER)
	_crosshair.text = "+"
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_box = Panel.new()
	_box.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.9), 1))
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.visible = false
	add_child(_box)
	_track = _framed(14, Control.PRESET_TOP_RIGHT, Vector2(-8, 46))
	_track.get_parent().modulate.a = 0.0
	_pin_right(_track.get_parent() as Control, Vector2(-8, 46))
	_objectives = _framed(13, Control.PRESET_TOP_RIGHT, OBJECTIVES_AT)
	_objectives.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pin_right(_objectives.get_parent() as Control, OBJECTIVES_AT)
	_objectives.get_parent().visible = false
	_dialogue = _framed(16, Control.PRESET_CENTER_BOTTOM, DIALOGUE_AT)
	_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue.custom_minimum_size = Vector2(DIALOGUE_WIDTH, 0)
	_dialogue.get_parent().modulate.a = 0.0
	Music.track_started.connect(_on_track_started)


func _on_track_started(title: String) -> void:
	_track.text = "♪  " + title
	if _track_tween:
		_track_tween.kill()
	var panel := _track.get_parent() as Control
	panel.modulate.a = 1.0
	_track_tween = create_tween()
	_track_tween.tween_interval(TRACK_TOAST_SECONDS)
	_track_tween.tween_property(panel, "modulate:a", 0.0, 1.0)


func track(player_session: PlayerSession) -> void:
	session = player_session
	_bars.session = session
	_shipments.session = session
	session.rts.box_changed.connect(_on_box_changed)
	session.build_menu_requested.connect(toggle_build_menu)
	session.home_city_requested.connect(toggle_shipment_menu)
	chat = ChatBox.new()
	chat.name = "Chat"
	chat.session = session
	add_child(chat)
	chat.message_entered.connect(func(text: String) -> void:
		var world := session.world
		if world and world.has_method("chat"):
			world.chat(text))
	Lan.chat_received.connect(show_notice)
	_console = Console.new()
	_console.name = "Console"
	add_child(_console)
	_console.setup(session)
	move_child(_console, 1)
	session.notice.connect(show_notice)
	session.hero.combat.hit_landed.connect(_on_hero_hit_landed)
	_radial.squad = session.squad


func show_notice(text: String) -> void:
	_notice.text = text
	if _notice_tween:
		_notice_tween.kill()
	var panel := _notice.get_parent() as Control
	panel.modulate.a = 1.0
	_notice_tween = create_tween()
	_notice_tween.tween_interval(NOTICE_SECONDS)
	_notice_tween.tween_property(panel, "modulate:a", 0.0, 1.0)


func _build_banner() -> void:
	var panel := PanelContainer.new()
	var frame := UiArt.box(FRAME_ART, 6)
	frame.content_margin_left = 30
	frame.content_margin_right = 30
	frame.content_margin_top = 10
	frame.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", frame)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.modulate.a = 0.0
	add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	_banner_title = UiArt.title_label("", 40)
	_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_banner_title)
	_banner_text = Label.new()
	_banner_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_text.add_theme_font_size_override("font_size", 17)
	_banner_text.add_theme_color_override("font_color", UiArt.PARCHMENT)
	_banner_text.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	_banner_text.add_theme_constant_override("outline_size", 3)
	_banner_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_banner_text)


func show_banner(title: String, text: String, seconds := BANNER_SECONDS) -> void:
	_banner_title.text = title
	_banner_text.text = text
	var panel := _banner_title.get_parent().get_parent() as Control
	panel.size = panel.get_combined_minimum_size()
	panel.position = Vector2((get_viewport().get_visible_rect().size.x - panel.size.x) * 0.5, BANNER_AT.y).round()
	if _banner_tween:
		_banner_tween.kill()
	panel.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.tween_interval(seconds)
	_banner_tween.tween_property(panel, "modulate:a", 0.0, 1.2)


func show_result(result: String, text: String, xp: int, minutes: float, report: Dictionary = {}, with_sound := true) -> void:
	if is_instance_valid(result_screen):
		result_screen.queue_free()
	result_screen = RESULT_SCREEN.new()
	result_screen.set("sound", with_sound)
	result_screen.set("result", result)
	result_screen.set("reason", text)
	result_screen.set("xp", xp)
	result_screen.set("minutes", minutes)
	result_screen.set("report", report)
	add_child(result_screen)


func _update_monopoly() -> void:
	var world: Node = session.world if session else null
	var victory: Victory = world.get("victory") if world else null
	var holder := _monopoly.get_parent() as Control
	holder.visible = victory != null and victory.monopoly_player >= 0
	if not holder.visible:
		return
	var owner_name := str(MatchSetup.slot_of(victory.monopoly_player).get("name", "Player %d" % victory.monopoly_player))
	_monopoly.text = "Trade Monopoly  -  %s  -  %s" % [owner_name, Victory.clock_text(victory.monopoly_left)]
	holder.size = holder.get_combined_minimum_size()
	holder.position = Vector2((get_viewport().get_visible_rect().size.x - holder.size.x) * 0.5, MONOPOLY_AT.y).round()


func show_objectives(lines: Array[String]) -> void:
	_objectives.text = OBJECTIVES_TITLE + "\n" + "\n".join(lines)
	_objectives.get_parent().visible = not lines.is_empty()


func show_dialogue(text: String, seconds: float) -> void:
	_dialogue.text = text
	if _dialogue_tween:
		_dialogue_tween.kill()
	var panel := _dialogue.get_parent() as Control
	panel.modulate.a = 1.0
	_dialogue_tween = create_tween()
	_dialogue_tween.tween_interval(seconds)
	_dialogue_tween.tween_property(panel, "modulate:a", 0.0, 0.6)


func _on_hero_hit_landed(_target: Unit, _amount: float) -> void:
	_hit_timer = HIT_MARKER_SECONDS


func toggle_build_menu() -> void:
	if _build_menu:
		_build_menu.close()
		return
	_build_menu = BuildMenu.new()
	_build_menu.session = session
	var hero_view := not session.in_rts()
	var mouse_before := Input.mouse_mode
	if hero_view:
		session.direct.input_locked = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_menu.chosen.connect(func(building_name: String) -> void: session.placer.begin(building_name))
	_build_menu.closed.connect(func() -> void:
		_build_menu = null
		if is_instance_valid(session.direct):
			session.direct.input_locked = false
			session.direct.hold_fire_until_release = true
		if hero_view and not session.in_rts() and not GameConfig.ignore_player_input:
			Input.mouse_mode = mouse_before if mouse_before != Input.MOUSE_MODE_VISIBLE else Input.MOUSE_MODE_CAPTURED)
	add_child(_build_menu)


func toggle_shipment_menu() -> void:
	if _shipment_menu:
		_shipment_menu.close()
		return
	if not HomeCity.has_player(session.hero.player):
		return
	_shipment_menu = ShipmentMenu.new()
	_shipment_menu.session = session
	var hero_view := not session.in_rts()
	var mouse_before := Input.mouse_mode
	if hero_view:
		session.direct.input_locked = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_shipment_menu.closed.connect(func() -> void:
		_shipment_menu = null
		if is_instance_valid(session.direct):
			session.direct.input_locked = false
			session.direct.hold_fire_until_release = true
		if hero_view and not session.in_rts() and not GameConfig.ignore_player_input:
			Input.mouse_mode = mouse_before if mouse_before != Input.MOUSE_MODE_VISIBLE else Input.MOUSE_MODE_CAPTURED)
	add_child(_shipment_menu)


func build_menu_open() -> bool:
	return _build_menu != null


func menu_open() -> bool:
	return _menu != null


func open_menu() -> void:
	if _menu:
		return
	_menu = GameMenu.new()
	_menu.closed.connect(func() -> void: _menu = null)
	add_child(_menu)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("game_menu"):
		get_viewport().set_input_as_handled()
		open_menu()


func _build_idle_button() -> void:
	_idle_button = TextureButton.new()
	_idle_button.name = "IdleVillagers"
	var banner := UiArt.texture(IDLE_ICON)
	if banner:
		var cropped := AtlasTexture.new()
		cropped.atlas = banner
		cropped.region = IDLE_REGION
		_idle_button.texture_normal = cropped
	_idle_button.ignore_texture_size = true
	_idle_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_idle_button.custom_minimum_size = IDLE_SIZE
	_idle_button.size = IDLE_SIZE
	_idle_button.focus_mode = Control.FOCUS_NONE
	_idle_button.tooltip_text = "Select an idle villager (click again for the next)"
	_idle_button.mouse_entered.connect(func() -> void: _idle_button.self_modulate = Color(1.25, 1.2, 1.0))
	_idle_button.mouse_exited.connect(func() -> void: _idle_button.self_modulate = Color.WHITE)
	_idle_button.pressed.connect(func() -> void:
		if _console:
			_console.select_idle())
	add_child(_idle_button)
	_idle_count = Label.new()
	_idle_count.position = Vector2(0, IDLE_SIZE.y - 30)
	_idle_count.size = Vector2(IDLE_SIZE.x, 20)
	_idle_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_idle_count.add_theme_font_size_override("font_size", 15)
	_idle_count.add_theme_color_override("font_color", UiArt.GOLD)
	_idle_count.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	_idle_count.add_theme_constant_override("outline_size", 4)
	_idle_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_idle_button.add_child(_idle_count)


func _update_idle_button(rts: bool) -> void:
	if _idle_button == null:
		return
	var idle: Array = _console.idle_settlers() if _console and rts else []
	_idle_button.visible = rts and not idle.is_empty()
	if not _idle_button.visible:
		return
	_idle_count.text = str(idle.size())
	_idle_button.position = Vector2(8, _left_column_bottom())


func _left_column_bottom() -> float:
	var frame := _info.get_parent() as Control
	var top := 8.0
	if frame.visible:
		top = frame.position.y + frame.size.y + IDLE_GAP
	if _shipments and _shipments.visible:
		top = _shipments.position.y + _shipments.size.y + IDLE_GAP
	return top


func _build_resource_bar() -> void:
	var panel := PanelContainer.new()
	var style := _style(Color(0.08, 0.06, 0.04, 0.78), Color(0.62, 0.48, 0.24, 0.9), 1, 6)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_top = 6.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_resources = HBoxContainer.new()
	_resources.add_theme_constant_override("separation", 14)
	_resources.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_resources)
	for kind: String in RESOURCE_ICONS:
		_resource_values[kind] = _resource_entry(RESOURCE_ICONS[kind], Economy.LABELS.get(kind, kind))
	_resource_values["Population"] = _resource_entry(POPULATION_ICON, "Population")
	_age_label = Label.new()
	_age_label.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	_age_label.add_theme_font_size_override("font_size", 16)
	_age_label.add_theme_color_override("font_color", UiArt.GOLD)
	_age_label.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	_age_label.add_theme_constant_override("outline_size", 3)
	_age_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resources.add_child(_age_label)


func _resource_entry(icon_art: String, fallback: String) -> Label:
	var icon_texture := UiArt.texture(icon_art)
	if icon_texture:
		var icon := TextureRect.new()
		icon.texture = icon_texture
		icon.custom_minimum_size = Vector2(32, 18)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.tooltip_text = fallback
		_resources.add_child(icon)
	var value := Label.new()
	if icon_texture:
		value.set_meta("icon", _resources.get_child(_resources.get_child_count() - 1))
	value.add_theme_font_size_override("font_size", 16)
	value.add_theme_color_override("font_color", UiArt.PARCHMENT)
	value.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	value.add_theme_constant_override("outline_size", 3)
	value.set_meta("prefix", "" if icon_texture else fallback + " ")
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resources.add_child(value)
	return value


func _build_menu_button() -> void:
	var button := TextureButton.new()
	button.texture_normal = UiArt.cropped(MENU_ART)
	button.texture_hover = UiArt.cropped(MENU_HOVER_ART)
	button.texture_pressed = UiArt.cropped(MENU_PRESSED_ART)
	button.tooltip_text = "Game menu (%s)" % _key("game_menu")
	button.focus_mode = Control.FOCUS_NONE
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	add_child(button)
	var art_size := button.texture_normal.get_size() if button.texture_normal else MENU_FALLBACK_SIZE
	var size := art_size * MENU_SCALE
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.offset_left = -MENU_MARGIN - size.x
	button.offset_right = -MENU_MARGIN
	button.offset_top = MENU_MARGIN
	button.offset_bottom = MENU_MARGIN + size.y
	var label := Label.new()
	label.text = "Menu"
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	label.add_theme_color_override("font_color", UiArt.INK)
	label.add_theme_color_override("font_outline_color", UiArt.INK_GLOW)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_font_size_override("font_size", 17)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	button.button_down.connect(func() -> void: label.position.y = 1.0)
	button.button_up.connect(func() -> void: label.position.y = 0.0)
	button.pressed.connect(open_menu)
	menu_button = button


func _update_resource_bar() -> void:
	var player := session.hero.player
	for kind: String in RESOURCE_ICONS:
		var label: Label = _resource_values[kind]
		label.text = str(label.get_meta("prefix", "")) + str(floori(Economy.amount(player, kind) + 0.01))
		if kind == Economy.EXPORT:
			var shown := Economy.uses_export(player)
			label.visible = shown
			var icon: Variant = label.get_meta("icon", null)
			if icon is Control:
				(icon as Control).visible = shown
	var population: Label = _resource_values["Population"]
	population.text = str(population.get_meta("prefix", "")) + "%d/%d" % [Economy.population(player), Economy.population_cap(player)]
	var progress := Economy.age_progress(player)
	_age_label.text = "Age %s" % Economy.AGE_NUMERALS[Economy.age(player)]
	if progress >= 0.0:
		_age_label.text += "  > %s %d %%" % [Economy.AGE_NUMERALS[Economy.age(player) + 1], floori(progress * 100.0)]


func _update_economy_panels(rts: bool) -> void:
	_update_resource_bar()
	_update_idle_button(rts)
	(_resources.get_parent() as Control).visible = not rts
	if _console:
		_console.visible = rts
	var placer := session.placer
	_placing.get_parent().visible = placer.active()
	if placer.active():
		var name_text := BuildPlacer.CampLights.display(placer.building_name) if BuildPlacer.CampLights.is_kind(placer.building_name) else str(AssetCache.unit(placer.building_name).get("display_name", placer.building_name))
		var hint := "left-click to place (Shift: more), right-click to cancel, B to pick another" if rts else "left-click to place, right-click to cancel, B to pick another building"
		_placing.text = "Placing %s (%s)%s  —  %s" % [name_text, Economy.cost_text(placer.cost()), "" if placer.valid else ": " + placer.reason, hint]
		_placing.add_theme_color_override("font_color", Color.WHITE if placer.valid else Color(1.0, 0.55, 0.5))


func _on_box_changed(rect: Rect2, shown: bool) -> void:
	_box.visible = shown
	_box.position = rect.position
	_box.size = rect.size


func _pin_right(panel: Control, at: Vector2) -> void:
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = at.x
	panel.offset_left = at.x
	panel.offset_top = at.y
	panel.offset_bottom = at.y


func _framed(size: int, preset: int, at: Vector2) -> Label:
	var panel := PanelContainer.new()
	var frame := UiArt.box(FRAME_ART, 6)
	frame.content_margin_left = 14
	frame.content_margin_right = 14
	frame.content_margin_top = 5
	frame.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", frame)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", UiArt.PARCHMENT)
	label.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	panel.set_anchors_preset(preset)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH if preset in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER] else \
		(Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT] else Control.GROW_DIRECTION_END)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_CENTER_BOTTOM, Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT] else Control.GROW_DIRECTION_END
	panel.position += at
	panel.resized.connect(func() -> void:
		var view := get_viewport().get_visible_rect().size
		if panel.grow_horizontal == Control.GROW_DIRECTION_BOTH:
			panel.position.x = (view.x - panel.size.x) * 0.5 + at.x
		if preset == Control.PRESET_CENTER:
			panel.position.y = view.y * 0.5 + at.y)
	return label


func _build_hero_card() -> void:
	_card = PanelContainer.new()
	var frame := UiArt.box(FRAME_ART, 6)
	frame.set_content_margin_all(8)
	_card.add_theme_stylebox_override("panel", frame)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_card.anchor_left = 0.0
	_card.anchor_right = 0.0
	_card.anchor_top = 1.0
	_card.anchor_bottom = 1.0
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_left = 10.0
	_card.offset_right = 10.0
	_card.offset_top = -10.0
	_card.offset_bottom = -10.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(row)
	_card_portrait = TextureRect.new()
	_card_portrait.custom_minimum_size = Vector2(CARD_PORTRAIT, CARD_PORTRAIT)
	_card_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_card_portrait)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	_card_name = Label.new()
	_card_name.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	_card_name.add_theme_font_size_override("font_size", 16)
	_card_name.add_theme_color_override("font_color", UiArt.GOLD)
	column.add_child(_card_name)
	_card_health = ProgressBar.new()
	_card_health.custom_minimum_size = Vector2(230, 10)
	_card_health.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.25, 0.75, 0.2)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.05, 0.03)
	back.border_color = UiArt.PANEL_EDGE
	back.set_border_width_all(1)
	_card_health.add_theme_stylebox_override("fill", fill)
	_card_health.add_theme_stylebox_override("background", back)
	column.add_child(_card_health)
	_weapon = Label.new()
	_weapon.add_theme_font_size_override("font_size", 13)
	_weapon.add_theme_color_override("font_color", UiArt.PARCHMENT)
	column.add_child(_weapon)
	_squad = Label.new()
	_squad.add_theme_font_size_override("font_size", 12)
	_squad.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	column.add_child(_squad)
	_squad_row = HBoxContainer.new()
	_squad_row.add_theme_constant_override("separation", 3)
	_squad_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_squad_row)
	for index in SQUAD_PORTRAITS:
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 1)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.custom_minimum_size = SQUAD_PORTRAIT_SIZE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(picture)
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(SQUAD_PORTRAIT_SIZE.x, SQUAD_BAR_HEIGHT)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(bar)
		slot.visible = false
		_squad_row.add_child(slot)
		_squad_slots.append({"slot": slot, "picture": picture, "bar": bar})
	_power_row = HBoxContainer.new()
	_power_row.add_theme_constant_override("separation", 4)
	_power_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_power_row)
	for index in POWER_SLOTS:
		var holder := Control.new()
		holder.custom_minimum_size = POWER_ICON_SIZE
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)
		var key := Label.new()
		key.add_theme_font_size_override("font_size", 10)
		key.add_theme_color_override("font_color", UiArt.GOLD)
		key.add_theme_color_override("font_outline_color", Color.BLACK)
		key.add_theme_constant_override("outline_size", 3)
		key.position = Vector2(1, -2)
		holder.add_child(key)
		var timer := Label.new()
		timer.add_theme_font_size_override("font_size", 12)
		timer.add_theme_color_override("font_outline_color", Color.BLACK)
		timer.add_theme_constant_override("outline_size", 3)
		timer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		holder.add_child(timer)
		holder.visible = false
		_power_row.add_child(holder)
		_power_slots.append({"holder": holder, "icon": icon, "key": key, "timer": timer})


func fade(color: Color, seconds: float, delay: float, to_color: bool) -> void:
	if _fade_rect == null:
		_fade_rect = ColorRect.new()
		_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fade_rect)
	if _fade_tween:
		_fade_tween.kill()
	var start := _fade_rect.color.a if _fade_rect.visible else (0.0 if to_color else 1.0)
	_fade_rect.color = Color(color.r, color.g, color.b, start)
	_fade_rect.visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_interval(maxf(delay, 0.0))
	_fade_tween.tween_property(_fade_rect, "color:a", 1.0 if to_color else 0.0, maxf(seconds, 0.05))
	if to_color:
		_fade_tween.tween_interval(FADE_HOLD_LIMIT)
		_fade_tween.tween_property(_fade_rect, "color:a", 0.0, maxf(seconds, 0.05))
	_fade_tween.tween_callback(func() -> void: _fade_rect.visible = _fade_rect.color.a > 0.01)


func _update_power_row(rts: bool) -> void:
	var abilities: Array = [] if rts or Powers.current == null else Powers.unit_abilities(session.hero)
	_power_row.visible = not abilities.is_empty()
	for index in _power_slots.size():
		var entry: Dictionary = _power_slots[index]
		var shown := index < abilities.size()
		(entry["holder"] as Control).visible = shown
		if not shown:
			continue
		var ability: Dictionary = abilities[index]
		var path: Variant = ability["power"].get("icon")
		var icon := entry["icon"] as TextureRect
		icon.texture = AssetCache.texture(path) if path is String and path != "" else null
		var left := Powers.current.cooldown_left(session.hero, str(ability["name"]))
		icon.modulate = Color.WHITE if left <= 0.0 else POWER_COOLING
		(entry["key"] as Label).text = _key(PlayerSession.POWER_ACTIONS[index])
		(entry["timer"] as Label).text = str(ceili(left)) if left > 0.0 else ""
		(entry["holder"] as Control).tooltip_text = "%s (%s)\n%s" % [str(ability["power"].get("display_name", "")), _key(PlayerSession.POWER_ACTIONS[index]), str(ability["power"].get("rollover", ""))]


func _update_squad_portraits(rts: bool) -> void:
	var units: Array[Unit] = []
	if not rts:
		units = session.squad.members()
	_squad_row.visible = not units.is_empty()
	for index in _squad_slots.size():
		var entry: Dictionary = _squad_slots[index]
		var shown := index < units.size() and is_instance_valid(units[index])
		(entry["slot"] as Control).visible = shown
		if not shown:
			continue
		var unit := units[index]
		var path := str(AssetCache.unit(unit.unit_name).get("ui", {}).get("icon", ""))
		(entry["picture"] as TextureRect).texture = AssetCache.texture(path) if path != "" else null
		var share := clampf(unit.hp / maxf(unit.max_hp, 1.0), 0.0, 1.0)
		var bar := entry["bar"] as ColorRect
		bar.custom_minimum_size.x = SQUAD_PORTRAIT_SIZE.x * share
		bar.color = SQUAD_HURT.lerp(SQUAD_WELL, share)


func _update_torch_hint(rts: bool) -> void:
	if _torch_hint == null:
		_torch_hint = _framed(14, Control.PRESET_CENTER, Vector2(0, 46))
	var panel := _torch_hint.get_parent() as Control
	if session.vessel:
		panel.visible = true
		var cooldown := session.vessel.combat.broadside_cooldown
		var broadside := "" if session.vessel.combat.broadside == null else ("  -  %s broadside" % _key("broadside") if cooldown <= 0.0 else "  -  broadside in %d s" % ceili(cooldown))
		_torch_hint.text = "%s  %d / %d  -  guns: %s%s  -  %s ashore" % [session.vessel.display_name(), ceili(session.vessel.hp), ceili(session.vessel.max_hp),
			session.helm.side_hint() if session.helm else "", broadside, _key("board")]
		return
	if not rts and session.hero.is_alive() and session.nearest_ship():
		panel.visible = true
		_torch_hint.text = "%s to board the %s" % [_key("board"), session.nearest_ship().display_name()]
		return
	if not rts and session.hero.is_alive() and is_instance_valid(session.hero.perch):
		panel.visible = true
		_torch_hint.text = "%s to %s the %s" % [_key("climb"), "leave" if session.hero.manning else "climb down from", session.hero.perch.display_name]
		return
	var perch: Building = null if rts or not session.hero.is_alive() else session.nearest_perch()
	if perch:
		panel.visible = true
		_torch_hint.text = "%s to %s the %s" % [_key("climb"), "man" if perch.can_man() else "climb onto", perch.display_name]
		return
	var site: Building = null if rts else session.direct.build_target()
	if site and session.hero.is_alive():
		panel.visible = true
		if site.is_complete():
			_torch_hint.text = "Hold the left mouse button to repair the %s  (%d%%)" % [site.display_name, floori(site.hp / maxf(site.max_hp, 1.0) * 100.0)]
		else:
			_torch_hint.text = "Hold the left mouse button to build the %s  (%d%%)" % [site.display_name, floori(site.percent())]
		return
	var target: Building = null if rts else session.direct.torch_target()
	panel.visible = target != null and session.hero.is_alive()
	if panel.visible:
		_torch_hint.text = "Hold %s to throw torches at the %s" % [_key("torch"), target.display_name]


func _build_target_bar() -> void:
	_target_panel = PanelContainer.new()
	var frame := UiArt.box(FRAME_ART, 6)
	frame.content_margin_left = 12
	frame.content_margin_right = 12
	frame.content_margin_top = 4
	frame.content_margin_bottom = 6
	_target_panel.add_theme_stylebox_override("panel", frame)
	_target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_target_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.add_child(column)
	_target_name = Label.new()
	_target_name.add_theme_font_size_override("font_size", 14)
	_target_name.add_theme_color_override("font_color", UiArt.PARCHMENT)
	_target_name.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	_target_name.add_theme_constant_override("outline_size", 3)
	_target_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_target_name)
	_target_bar = ProgressBar.new()
	_target_bar.custom_minimum_size = TARGET_BAR_SIZE
	_target_bar.show_percentage = false
	_target_fill = StyleBoxFlat.new()
	_target_fill.bg_color = TARGET_WELL
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.05, 0.03)
	_target_bar.add_theme_stylebox_override("fill", _target_fill)
	_target_bar.add_theme_stylebox_override("background", back)
	_target_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_target_bar)
	_target_panel.visible = false


func _update_target_bar(rts: bool, delta: float) -> void:
	if _target_panel == null:
		_build_target_bar()
	var hero := session.hero
	var aimed: Building = null if rts else session.direct.crosshair_building
	if is_instance_valid(aimed) and aimed.is_targetable() and GameConfig.is_enemy(hero.player, aimed.player):
		_target_building = aimed
		_target_left = TARGET_LINGER
	else:
		_target_left -= delta
	var shown := not rts and hero.is_alive() and _target_left > 0.0 and is_instance_valid(_target_building) and _target_building.is_targetable()
	_target_panel.visible = shown
	if not shown:
		return
	var share := clampf(_target_building.hp / maxf(_target_building.max_hp, 1.0), 0.0, 1.0)
	_target_name.text = "%s  %d / %d" % [_target_building.display_name, ceili(_target_building.hp), ceili(_target_building.max_hp)]
	_target_bar.value = share * 100.0
	_target_fill.bg_color = TARGET_HURT.lerp(TARGET_WELL, share)
	_target_panel.size = _target_panel.get_combined_minimum_size()
	var notice_panel := _notice.get_parent() as Control
	var top := notice_panel.position.y + notice_panel.size.y + TARGET_GAP
	_target_panel.position = Vector2((get_viewport().get_visible_rect().size.x - _target_panel.size.x) * 0.5, top).round()


func _key(action: String) -> String:
	var keys: Array = Settings.bindings(action)
	return OS.get_keycode_string(int(keys[0])) if not keys.is_empty() else action


func _update_hero_card(rts: bool) -> void:
	var hero := session.hero
	_card.visible = not rts
	if rts:
		return
	if _card_portrait.texture == null and hero.visual:
		_card_portrait.texture = hero.visual.portrait()
	var share := hero.hp / maxf(hero.max_hp, 1.0)
	_card_name.text = hero.display_name()
	if hero.manning and is_instance_valid(hero.perch):
		share = hero.perch.hp / maxf(hero.perch.max_hp, 1.0)
		_card_name.text = hero.perch.display_name
	_card_health.value = share * 100.0
	(_card_health.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.25, 0.75, 0.2).lerp(Color(0.85, 0.15, 0.1), 1.0 - share)


func _label(size: int, preset: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	return label


func _weapon_text() -> String:
	var hero := session.hero
	if hero.manning and is_instance_valid(hero.perch):
		var tower := hero.perch
		var guns := "reloading %.1f s" % tower.reload_left() if tower.reload_left() > 0.0 else "loaded"
		return "%s  %d / %d  —  Guns (%s)  %d dmg" % [tower.display_name, ceili(tower.hp), ceili(tower.max_hp), guns, roundi(tower.ranged_damage)]
	var status := "%s  %d / %d" % [hero.display_name(), ceili(hero.hp), ceili(hero.max_hp)]
	match hero.life:
		Unit.Life.KNOCKED_OUT:
			return "%s  —  knocked out, up in %d s" % [status, ceili(hero.life_timer)]
		Unit.Life.RECOVERING:
			return "%s  —  getting up" % status
	var attack := hero.combat.current()
	if attack == null:
		return status
	var weapon := _weapon_of(hero, attack)
	if attack.ranged:
		var state := "reloading %.1f s" % hero.combat.cooldown if hero.combat.reloading() else ("firing" if hero.combat.busy > 0.0 else "loaded")
		return "%s  —  %s (%s)  %d dmg" % [status, weapon, state, roundi(attack.damage)]
	return "%s  —  %s  %d dmg" % [status, weapon, roundi(attack.damage)]


func _weapon_of(hero: Unit, attack: Attack) -> String:
	var key := "%s|%s|%s" % [hero.unit_name, attack.name, attack.anim]
	if not _weapons.has(key):
		_weapons[key] = Attack.weapon_name(AssetCache.unit(hero.unit_name), attack)
	return _weapons[key]


func _style(background: Color, border: Color, width: int, padding := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_content_margin_all(padding)
	style.set_corner_radius_all(3 if padding > 0 else 0)
	return style


func _process(delta: float) -> void:
	if session == null:
		return
	var rig := session.rig
	var rts := session.in_rts()
	_hit_timer = maxf(0.0, _hit_timer - delta)
	_update_monopoly()
	_crosshair.text = "×" if _hit_timer > 0.0 else "+"
	_crosshair.add_theme_color_override("font_color", HIT_COLOR if _hit_timer > 0.0 else Color.WHITE)
	_weapon.text = _weapon_text()
	_status_wait -= delta
	if rts:
		_squad.text = ""
		_status_wait = 0.0
	elif _status_wait <= 0.0:
		_status_wait = STATUS_REFRESH
		_squad.text = session.squad.status_text()
	_squad_wait -= delta
	if _squad_wait <= 0.0 and _squad_row:
		_squad_wait = SQUAD_REFRESH
		_update_squad_portraits(rts)
		_update_power_row(rts)
	_update_hero_card(rts)
	_radial.visible = session.squad.menu_open and not rts
	_update_economy_panels(rts)
	if _radial.visible:
		_radial.queue_redraw()
	_crosshair.visible = not rts and not session.squad.menu_open
	_update_torch_hint(rts)
	_update_target_bar(rts, delta)
	var info_frame := _info.get_parent() as Control
	_shipments.position = Vector2(8, info_frame.position.y + info_frame.size.y + IDLE_GAP)
	var view := "RTS" if rts else ("1st" if rig.mode == CameraRig.Mode.FIRST_PERSON else "3rd")
	_info.get_parent().visible = true
	if bool(Settings.get_value("show_fps")):
		_info.text = "%s  |  %d FPS" % [view, Engine.get_frames_per_second()]
	else:
		_info.text = view
