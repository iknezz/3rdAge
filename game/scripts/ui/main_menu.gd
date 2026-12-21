extends Control

const GAME_SCENE := "res://scenes/main.tscn"
const BUILD_CACHE_ARGUMENT := "--build-cache"
const FRAME_ART := "art/ui/pregame/pregame_menu_main"
const EXIT_ART := "art/ui/pregame/pregame_menu_exit"
const FRAME_CROP_TOP := 172
const FRAME_SCALE := 1.15
const MENU_LEFT := 70.0
const BUTTON_SIZE := Vector2(232, 34)
const DRIFT_SECONDS := 40.0
const SLOT_CENTERS := [25.5, 65.5, 105.5, 145.5, 185.5, 239.0]
const FRAME_BAND_TOP := 126
const FRAME_BAND := 40
const FactionEditor := preload("res://scripts/ui/faction_editor.gd")
const FACTION_SHOTS := preload("res://scripts/dev/faction_shots.gd")
const SLOT_LEFT := 30.0
const SLOT_RIGHT := 231.0
const SLOT_HEIGHT := 34.0
const GAME_TITLE := "Third Age"
const TAGLINE := "Your Empire awaits..."
const TITLE_WIDEN := 60.0

var _chooser: Control = null
var _background: TextureRect = null
var _lobby: Control = null
var _panel: Control = null


func _ready() -> void:
	if not AssetCache.is_ready():
		_missing_cache()
		return
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--autotest=") or argument == "--skip-menu":
			get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
			return
	theme = UiArt.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_menu()
	Music.play_category("interface")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--net-test="):
			var net_test := NetTest.new()
			net_test.role = argument.substr("--net-test=".length())
			for other in OS.get_cmdline_user_args():
				if other.begins_with("--out="):
					net_test.out_dir = other.substr("--out=".length())
			add_child(net_test)
		if argument.begins_with("--relay"):
			var relay := RelayServer.new()
			add_child(relay)
			relay.start(int(argument.get_slice("=", 1)) if argument.contains("=") else RelayPeer.DEFAULT_PORT)
		if argument.begins_with("--faction-shots="):
			var faction_shots: Node = FACTION_SHOTS.new()
			faction_shots.set("out_dir", argument.substr("--faction-shots=".length()))
			faction_shots.set("menu", self)
			add_child(faction_shots)
		if argument.begins_with("--deck-shots="):
			var decks := DeckShots.new()
			decks.out_dir = argument.substr("--deck-shots=".length())
			decks.menu = self
			add_child(decks)
		if argument.begins_with("--menu-shots="):
			var shots := MenuShots.new()
			shots.out_dir = argument.substr("--menu-shots=".length())
			for other in OS.get_cmdline_user_args():
				if other.begins_with("--menu-start="):
					shots.start_map = other.substr("--menu-start=".length())
			shots.menu = self
			add_child(shots)


func _build_background() -> void:
	var image := UiArt.mosaic("art/ui/load_screen/load_background_")
	_background = TextureRect.new()
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if image:
		_background.texture = ImageTexture.create_from_image(image)
	add_child(_background)
	_background.pivot_offset = get_viewport_rect().size * 0.5
	var drift := create_tween().set_loops()
	drift.tween_property(_background, "scale", Vector2.ONE * 1.08, DRIFT_SECONDS).set_trans(Tween.TRANS_SINE)
	drift.tween_property(_background, "scale", Vector2.ONE, DRIFT_SECONDS).set_trans(Tween.TRANS_SINE)
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0.65))
	gradient.set_color(1, Color(0, 0, 0, 0.0))
	var fill := GradientTexture2D.new()
	fill.gradient = gradient
	fill.width = 256
	fill.height = 4
	shade.texture = fill
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 560
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(shade)


func _build_menu() -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var title := UiArt.title_label(GAME_TITLE, 64)
	title.position = Vector2(MENU_LEFT - 30 - TITLE_WIDEN, 48)
	title.size = Vector2(340 + TITLE_WIDEN * 2.0, 80)
	_panel.add_child(title)
	var subtitle := Label.new()
	subtitle.text = TAGLINE
	subtitle.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	subtitle.add_theme_color_override("font_color", UiArt.GOLD_DIM)
	subtitle.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	subtitle.add_theme_constant_override("outline_size", 3)
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.position = Vector2(MENU_LEFT - 30 - TITLE_WIDEN, 122)
	subtitle.size = Vector2(340 + TITLE_WIDEN * 2.0, 30)
	_panel.add_child(subtitle)
	var frame_texture := UiArt.texture(FRAME_ART)
	var frame_top := 168.0
	var slots := Control.new()
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scale_factor := 1.0
	if frame_texture:
		var stitched := _menu_frame(frame_texture)
		var frame := TextureRect.new()
		frame.texture = stitched
		frame.position = Vector2(MENU_LEFT, frame_top)
		frame.size = Vector2(stitched.get_size()) * FRAME_SCALE
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		_panel.add_child(frame)
		scale_factor = FRAME_SCALE
	slots.position = Vector2(MENU_LEFT, frame_top)
	_panel.add_child(slots)
	var entries := [["Single Player", _open_single_player], ["LAN Game", func() -> void: _open_lobby(true)], ["Edit Empire", _open_empire],
		["Custom Faction", open_factions], ["Options", _open_options], ["Help & Credits", _show_credits]]
	for index in entries.size():
		var rect := Rect2(SLOT_LEFT, SLOT_CENTERS[index] - SLOT_HEIGHT * 0.5, SLOT_RIGHT - SLOT_LEFT, SLOT_HEIGHT)
		_menu_button(slots, entries[index][0], entries[index][1], Rect2(rect.position * scale_factor, rect.size * scale_factor))
	var exit_button := TextureButton.new()
	var exit_texture := UiArt.texture(EXIT_ART)
	var exit_label := Label.new()
	exit_label.text = "Exit Game"
	exit_label.add_theme_color_override("font_color", UiArt.GOLD)
	exit_label.add_theme_font_size_override("font_size", 18)
	exit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	exit_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	exit_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if exit_texture:
		exit_button.texture_normal = exit_texture
		exit_button.ignore_texture_size = true
		exit_button.stretch_mode = TextureButton.STRETCH_SCALE
		exit_button.custom_minimum_size = Vector2(256, 64)
	exit_button.size = Vector2(256, 64)
	exit_button.anchor_top = 1.0
	exit_button.anchor_bottom = 1.0
	exit_button.offset_left = MENU_LEFT
	exit_button.offset_right = MENU_LEFT + 256
	exit_button.offset_top = -100
	exit_button.offset_bottom = -36
	exit_button.add_child(exit_label)
	exit_button.pressed.connect(func() -> void: get_tree().quit())
	exit_button.mouse_entered.connect(func() -> void: exit_label.add_theme_color_override("font_color", Color(1, 0.97, 0.8)))
	exit_button.mouse_exited.connect(func() -> void: exit_label.add_theme_color_override("font_color", UiArt.GOLD))
	_panel.add_child(exit_button)
	var version := Label.new()
	version.text = "3rdAge %s  -  not affiliated with Microsoft" % ProjectSettings.get_setting("application/config/version", "dev")
	version.add_theme_font_size_override("font_size", 12)
	version.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	version.anchor_left = 1.0
	version.anchor_right = 1.0
	version.anchor_top = 1.0
	version.anchor_bottom = 1.0
	version.offset_left = -420
	version.offset_right = -16
	version.offset_top = -28
	version.offset_bottom = -8
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(version)


static func _menu_frame(source: Texture2D) -> Texture2D:
	var image := source.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var width := image.get_width()
	var height := image.get_height() - FRAME_CROP_TOP
	var split := FRAME_BAND_TOP + FRAME_BAND
	var result := Image.create(width, height + FRAME_BAND, false, Image.FORMAT_RGBA8)
	result.blit_rect(image, Rect2i(0, FRAME_CROP_TOP, width, split), Vector2i.ZERO)
	result.blit_rect(image, Rect2i(0, FRAME_CROP_TOP + FRAME_BAND_TOP, width, FRAME_BAND), Vector2i(0, split))
	result.blit_rect(image, Rect2i(0, FRAME_CROP_TOP + split, width, height - split), Vector2i(0, split + FRAME_BAND))
	return ImageTexture.create_from_image(result)


func _menu_button(parent: Control, text: String, action: Callable, rect: Rect2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", UiArt.font(UiArt.TITLE_FONT))
	button.add_theme_font_size_override("font_size", 19)
	var empty := StyleBoxEmpty.new()
	for state: String in ["normal", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, empty)
	var glow := StyleBoxFlat.new()
	glow.bg_color = Color(1.0, 0.85, 0.45, 0.14)
	glow.set_corner_radius_all(2)
	button.add_theme_stylebox_override("hover", glow)
	var pressed := glow.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(1.0, 0.85, 0.45, 0.24)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_hover_color", Color(1, 0.98, 0.85))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _open_single_player() -> void:
	if _lobby or _chooser:
		return
	_chooser = Control.new()
	_chooser.theme = UiArt.theme()
	_chooser.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chooser.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_chooser)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chooser.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	for entry: Array in [["Skirmish", func() -> void:
			_close_chooser()
			_open_lobby()], ["Campaign", func() -> void:
			_close_chooser()
			_open_campaign()], ["Back", _close_chooser]]:
		var button := Button.new()
		button.text = str(entry[0])
		button.custom_minimum_size = Vector2(240, 40)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(entry[1])
		column.add_child(button)


func _close_chooser() -> void:
	if _chooser:
		_chooser.queue_free()
		_chooser = null


func _open_campaign() -> void:
	_panel.visible = false
	var menu := CampaignMenu.new()
	menu.closed.connect(func() -> void: _panel.visible = true)
	menu.launch.connect(_launch)
	add_child(menu)


func _open_lobby(lan := false) -> void:
	if _lobby:
		return
	_panel.visible = false
	_lobby = SkirmishLobby.new()
	_lobby.start_lan = lan
	_lobby.closed.connect(func() -> void:
		_lobby = null
		_panel.visible = true)
	_lobby.launch.connect(_launch)
	add_child(_lobby)


func _open_options() -> void:
	var options := OptionsMenu.new()
	options.can_rebuild = AssetCache.importer_path() != ""
	options.rebuild_requested.connect(func(arguments: PackedStringArray) -> void:
		for child in get_children():
			child.queue_free()
		_import_screen(arguments))
	add_child(options)


func _open_empire() -> void:
	var nation := str(HomeCity.career.get("nation", "British")).to_lower()
	add_child(HomeCityView.new() if not HomeCity.scene_of(nation).is_empty() else EditEmpire.new())


func open_factions() -> Control:
	var editor: Control = FactionEditor.new()
	add_child(editor)
	return editor


func _show_credits() -> void:
	add_child(CreditsScreen.new())


func _launch() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _missing_cache() -> void:
	_import_screen()


func _import_screen(arguments := PackedStringArray()) -> void:
	theme = null
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.07, 0.06)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	var label := Label.new()
	label.text = "3rdAge\n\n" + AssetCache.error if not AssetCache.is_ready() else "3rdAge"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 20)
	column.add_child(label)
	var importer := AssetCache.importer_path()
	if importer == "":
		return
	var center := CenterContainer.new()
	column.add_child(center)
	var setup := InstallSetup.new()
	center.add_child(setup)
	setup.build_requested.connect(func(chosen: PackedStringArray) -> void:
		var full := PackedStringArray(["--clean"] if AssetCache.needs_clean else [])
		full.append_array(chosen)
		if OS.get_cmdline_user_args().has(BUILD_CACHE_ARGUMENT):
			full.append("--no-pause")
		var pid := OS.create_process(importer, full, true)
		if pid <= 0:
			label.text = "3rdAge\n\nCould not start %s." % importer
			return
		setup.set_busy(true)
		label.text = "3rdAge\n\nBuilding the asset cache from your Age of Empires III install.\nFollow the importer window; the first run takes a few minutes.\nThe menu opens by itself when it is done."
		_watch_importer(pid, label, setup))
	if not arguments.is_empty():
		setup.build_requested.emit(arguments)
	elif OS.get_cmdline_user_args().has(BUILD_CACHE_ARGUMENT):
		setup.press()


func _watch_importer(pid: int, label: Label, setup: InstallSetup) -> void:
	while OS.is_process_running(pid):
		await get_tree().create_timer(1.0).timeout
	if AssetCache.reload():
		get_tree().reload_current_scene()
		return
	label.text = "3rdAge\n\n" + AssetCache.error
	setup.set_busy(false)
