class_name InstallSetup
extends VBoxContainer

signal build_requested(arguments: PackedStringArray)

const LEGACY_EXES := ["age3.exe", "age3x.exe", "age3y.exe"]
const DE_MARKER := "Game/Art/ArtUnits.bar"
const MODEL_KEYS := ["legacy", "de"]
const MODEL_NAMES := ["Legacy: the original models", "Definitive Edition: remade models where they fit"]
const PATH_WIDTH := 420.0

var button_text := "Build the asset cache"
var can_build := true
var blocked_reason := ""
var legacy_path := ""
var de_path := ""
var models := ""
var _legacy_label: Label = null
var _de_label: Label = null
var _choice: OptionButton = null
var _build: Button = null
var _note: Label = null
var _thread: Thread = null
var _dialog: FileDialog = null
var _picking := ""


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var options: Variant = AssetCache.manifest.get("options", {})
	if options is Dictionary:
		if models == "" and MODEL_KEYS.has(str(options.get("models", ""))):
			models = str(options["models"])
		if de_path == "" and options.get("de_install") != null:
			de_path = str(options["de_install"])
	if models == "":
		models = "legacy"
	var info: Variant = AssetCache.manifest.get("aoe3", {})
	if legacy_path == "" and info is Dictionary:
		legacy_path = str(info.get("install", ""))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	_legacy_label = _install_row(grid, "Age of Empires III\n(required)", "legacy")
	_de_label = _install_row(grid, "Age of Empires III:\nDefinitive Edition (optional)", "de")
	var models_label := Label.new()
	models_label.text = "Unit and building models"
	grid.add_child(models_label)
	_choice = OptionButton.new()
	for label: String in MODEL_NAMES:
		_choice.add_item(label)
	_choice.custom_minimum_size.x = PATH_WIDTH
	_choice.selected = MODEL_KEYS.find(models)
	_choice.item_selected.connect(func(index: int) -> void:
		models = MODEL_KEYS[index]
		_refresh())
	grid.add_child(_choice)
	grid.add_child(Control.new())
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = 600
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	_build = Button.new()
	_build.text = button_text
	_build.custom_minimum_size = Vector2(320, 44)
	_build.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_build.pressed.connect(func() -> void: build_requested.emit(arguments()))
	add_child(_build)
	_refresh()
	_detect()


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


func arguments() -> PackedStringArray:
	var list := PackedStringArray(["--models", models])
	if legacy_path != "":
		list.append_array(["--install", legacy_path])
	if models == "de" and de_path != "":
		list.append_array(["--de-install", de_path])
	return list


func press() -> void:
	_build.pressed.emit()


func set_busy(busy: bool) -> void:
	_build.disabled = busy or not can_build
	_choice.disabled = busy


func _install_row(grid: GridContainer, title: String, kind: String) -> Label:
	var name_label := Label.new()
	name_label.text = title
	grid.add_child(name_label)
	var path_label := Label.new()
	path_label.custom_minimum_size.x = PATH_WIDTH
	path_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	grid.add_child(path_label)
	var pick := Button.new()
	pick.text = "Choose folder..."
	pick.pressed.connect(func() -> void: _pick(kind))
	grid.add_child(pick)
	return path_label


func _refresh() -> void:
	_legacy_label.text = legacy_path if legacy_path != "" else "Not found yet: the importer will ask for it."
	_de_label.text = de_path if de_path != "" else "Not found."
	if models == "de" and de_path == "":
		_note.text = "The Definitive Edition was not found, so the legacy models are used. Choose its folder (the one with AoE3DE_s.exe) to use its models."
	elif models == "de":
		_note.text = "Units and buildings use the Definitive Edition models wherever they fit the original animations; the rest stays legacy. Everything else (rules, maps, sounds, interface) always comes from the original game."
	else:
		_note.text = "Everything comes from your original Age of Empires III install."
	if not can_build and blocked_reason != "":
		_note.text += "\n" + blocked_reason
	_build.text = button_text
	_build.disabled = not can_build


func _detect() -> void:
	var importer := AssetCache.importer_path()
	if importer == "":
		return
	_thread = Thread.new()
	_thread.start(func() -> void:
		var output: Array = []
		OS.execute(importer, PackedStringArray(["--detect"]), output, true)
		_detected.call_deferred("\n".join(output)))


func _detected(text: String) -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null
	var found: Variant = null
	for line in text.split("\n"):
		if line.strip_edges().begins_with("{"):
			found = JSON.parse_string(line.strip_edges())
	if not found is Dictionary:
		return
	if legacy_path == "" and found.get("legacy") != null:
		legacy_path = str(found["legacy"])
	if de_path == "" and found.get("de") != null:
		de_path = str(found["de"])
	_refresh()


func _pick(kind: String) -> void:
	_picking = kind
	if _dialog == null:
		_dialog = FileDialog.new()
		_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
		_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_dialog.use_native_dialog = true
		_dialog.dir_selected.connect(_picked)
		add_child(_dialog)
	_dialog.title = "Choose the Age of Empires III folder" if kind == "legacy" else "Choose the Age of Empires III: Definitive Edition folder"
	var current := legacy_path if kind == "legacy" else de_path
	if current != "":
		_dialog.current_dir = current
	_dialog.popup_centered_ratio(0.6)


func _picked(folder: String) -> void:
	if _picking == "legacy":
		for exe: String in LEGACY_EXES:
			if FileAccess.file_exists(folder.path_join(exe)):
				legacy_path = folder
				_refresh()
				return
		_note.text = "No age3.exe in %s." % folder
		return
	for candidate: String in [folder, folder.get_base_dir()]:
		if FileAccess.file_exists(candidate.path_join(DE_MARKER)):
			de_path = candidate
			if models != "de":
				models = "de"
				_choice.selected = MODEL_KEYS.find(models)
			_refresh()
			return
	_note.text = "No Definitive Edition art in %s (looked for %s)." % [folder, DE_MARKER]
