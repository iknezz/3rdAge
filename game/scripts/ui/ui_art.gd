class_name UiArt
extends RefCounted

const GOLD := Color(0.96, 0.84, 0.52)
const GOLD_DIM := Color(0.75, 0.64, 0.4)
const PARCHMENT := Color(0.93, 0.89, 0.78)
const SHADOW := Color(0, 0, 0, 0.85)
const PANEL_FILL := Color(0.09, 0.07, 0.05, 0.92)
const PANEL_EDGE := Color(0.62, 0.48, 0.24)
const TITLE_FONT := "tt1141m_"
const BODY_FONT := "framd"
const INK := Color(0.16, 0.1, 0.05)
const INK_GLOW := Color(0.98, 0.93, 0.8, 0.55)

static var _fonts := {}
static var _theme: Theme = null


static func texture(art_path: String) -> Texture2D:
	var relative := "textures/" + art_path.trim_prefix("art/").get_basename().to_lower() + ".png"
	if not FileAccess.file_exists(AssetCache.cache_path(relative)):
		return null
	return AssetCache.texture(relative)


static func cropped(art_path: String) -> Texture2D:
	var source := texture(art_path)
	if source == null:
		return null
	var used := source.get_image().get_used_rect()
	if used.size == Vector2i.ZERO or used.size == Vector2i(source.get_size()):
		return source
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = Rect2(used)
	return atlas


static func font(font_name: String) -> Font:
	if _fonts.has(font_name):
		return _fonts[font_name]
	var relative := str(AssetCache.manifest.get("fonts", {}).get(font_name, ""))
	var result: Font = null
	if relative != "" and FileAccess.file_exists(AssetCache.cache_path(relative)):
		var file := FontFile.new()
		if file.load_dynamic_font(AssetCache.cache_path(relative)) == OK:
			result = file
	if result == null:
		result = ThemeDB.fallback_font
	_fonts[font_name] = result
	return result


static func box(art_path: String, margin := 8, fallback := PANEL_FILL) -> StyleBox:
	var source := texture(art_path)
	if source == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = fallback
		flat.border_color = PANEL_EDGE
		flat.set_border_width_all(2)
		flat.set_content_margin_all(margin)
		return flat
	var styled := StyleBoxTexture.new()
	styled.texture = source
	styled.set_texture_margin_all(margin)
	styled.set_content_margin_all(margin)
	return styled


static func panel_box() -> StyleBox:
	var flat := StyleBoxFlat.new()
	flat.bg_color = PANEL_FILL
	flat.border_color = PANEL_EDGE
	flat.set_border_width_all(2)
	flat.set_corner_radius_all(3)
	flat.set_content_margin_all(14)
	flat.shadow_color = Color(0, 0, 0, 0.5)
	flat.shadow_size = 8
	return flat


static func theme() -> Theme:
	if _theme:
		return _theme
	var result := Theme.new()
	result.default_font = font(BODY_FONT)
	result.default_font_size = 17
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var art: String = {"normal": "art/ui/core_ui/button_256x32_normal", "hover": "art/ui/core_ui/button_256x32_rollover",
			"pressed": "art/ui/core_ui/button_256x32_clicked", "disabled": "art/ui/core_ui/button_256x32_disabled",
			"focus": "art/ui/core_ui/button_256x32_rollover"}[state]
		var style := box(art, 6, Color(0.4, 0.08, 0.06))
		style.content_margin_left = 14
		style.content_margin_right = 14
		if state == "focus":
			style = StyleBoxEmpty.new()
		result.set_stylebox(state, "Button", style)
		result.set_stylebox(state, "OptionButton", box("art/ui/pregame/dropdown_middle_normal" if state != "hover" else "art/ui/pregame/dropdown_middle_rollover", 6, Color(0.3, 0.06, 0.05)) if state != "focus" else StyleBoxEmpty.new())
	result.set_color("font_color", "Button", GOLD)
	result.set_color("font_hover_color", "Button", Color(1, 0.95, 0.75))
	result.set_color("font_pressed_color", "Button", Color(1, 1, 1))
	result.set_color("font_disabled_color", "Button", Color(0.55, 0.5, 0.42))
	result.set_color("font_outline_color", "Button", SHADOW)
	result.set_constant("outline_size", "Button", 3)
	result.set_color("font_color", "OptionButton", GOLD)
	result.set_color("font_hover_color", "OptionButton", Color(1, 0.95, 0.75))
	result.set_color("font_outline_color", "OptionButton", SHADOW)
	result.set_constant("outline_size", "OptionButton", 3)
	result.set_color("font_color", "Label", PARCHMENT)
	result.set_color("font_outline_color", "Label", SHADOW)
	result.set_constant("outline_size", "Label", 3)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		result.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	result.set_color("font_color", "CheckBox", PARCHMENT)
	result.set_color("font_hover_color", "CheckBox", GOLD)
	result.set_color("font_pressed_color", "CheckBox", PARCHMENT)
	result.set_color("font_outline_color", "CheckBox", SHADOW)
	result.set_constant("outline_size", "CheckBox", 3)
	result.set_color("font_color", "LineEdit", PARCHMENT)
	var edit := StyleBoxFlat.new()
	edit.bg_color = Color(0.05, 0.04, 0.03, 0.9)
	edit.border_color = PANEL_EDGE
	edit.set_border_width_all(1)
	edit.set_content_margin_all(6)
	result.set_stylebox("normal", "LineEdit", edit)
	result.set_stylebox("focus", "LineEdit", edit)
	result.set_stylebox("panel", "PanelContainer", panel_box())
	result.set_stylebox("panel", "PopupMenu", panel_box())
	result.set_color("font_color", "PopupMenu", PARCHMENT)
	result.set_color("font_hover_color", "PopupMenu", GOLD)
	result.set_stylebox("hover", "PopupMenu", box("art/ui/pregame/dropdown_middle_rollover", 4, Color(0.4, 0.1, 0.05)))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.15, 0.1, 0.06)
	track.border_color = PANEL_EDGE
	track.set_border_width_all(1)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	result.set_stylebox("slider", "HSlider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.55, 0.12, 0.08)
	result.set_stylebox("grabber_area", "HSlider", fill)
	result.set_stylebox("grabber_area_highlight", "HSlider", fill)
	result.set_color("font_color", "ItemList", PARCHMENT)
	result.set_stylebox("panel", "ItemList", edit)
	result.set_color("default_color", "RichTextLabel", PARCHMENT)
	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color(0.06, 0.05, 0.04, 0.6)
	tab_panel.border_color = PANEL_EDGE
	tab_panel.set_border_width_all(1)
	tab_panel.set_content_margin_all(10)
	result.set_stylebox("panel", "TabContainer", tab_panel)
	result.set_stylebox("tab_selected", "TabContainer", box("art/ui/core_ui/button_128x32_rollover", 5, Color(0.45, 0.1, 0.06)))
	result.set_stylebox("tab_unselected", "TabContainer", box("art/ui/core_ui/button_128x32_normal", 5, Color(0.3, 0.06, 0.04)))
	result.set_stylebox("tab_hovered", "TabContainer", box("art/ui/core_ui/button_128x32_rollover", 5, Color(0.45, 0.1, 0.06)))
	result.set_color("font_selected_color", "TabContainer", GOLD)
	result.set_color("font_unselected_color", "TabContainer", GOLD_DIM)
	result.set_color("font_hovered_color", "TabContainer", Color(1, 0.95, 0.75))
	_theme = result
	return result


static func title_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font(TITLE_FONT))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", GOLD)
	label.add_theme_color_override("font_outline_color", SHADOW)
	label.add_theme_constant_override("outline_size", 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


static func mosaic(prefix: String, letters := "abcdefghijkl", columns := 4) -> Image:
	var tiles: Array[Image] = []
	for letter in letters:
		var source := texture(prefix + letter)
		if source == null:
			return null
		tiles.append(source.get_image())
	var tile := tiles[0].get_size()
	var rows := int(ceil(float(tiles.size()) / columns))
	var image := Image.create(tile.x * columns, tile.y * rows, false, Image.FORMAT_RGBA8)
	for index in tiles.size():
		var part := tiles[index]
		if part.is_compressed():
			part.decompress()
		part.convert(Image.FORMAT_RGBA8)
		image.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(index % columns, index / columns) * tile)
	return image
