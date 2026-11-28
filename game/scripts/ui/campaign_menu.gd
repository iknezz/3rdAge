class_name CampaignMenu
extends Control

signal closed
signal launch

const WIDTH := 980.0
const HEIGHT := 640.0
const LIST_WIDTH := 300.0
const IMAGE_HEIGHT := 230.0
const STORY_MARK := "Story: "
const LOCKED_MARK := "  (locked)"
const ACT_PREFIX := "Act %d"

var _campaigns: Array = []
var _campaign_list: ItemList = null
var _node_list: ItemList = null
var _picture: TextureRect = null
var _title: Label = null
var _story: Label = null
var _play: Button = null
var _campaign: Dictionary = {}
var _node_index := -1
var _node_positions: Array[int] = []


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
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var heading := _label("Campaign", 26, UiArt.GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	var lists := VBoxContainer.new()
	lists.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	lists.add_theme_constant_override("separation", 8)
	row.add_child(lists)
	_campaign_list = ItemList.new()
	_campaign_list.custom_minimum_size = Vector2(LIST_WIDTH, 130)
	_campaign_list.item_selected.connect(_on_campaign)
	lists.add_child(_campaign_list)
	_node_list = ItemList.new()
	_node_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_node_list.item_selected.connect(_on_node)
	_node_list.item_activated.connect(func(_index: int) -> void: _start())
	lists.add_child(_node_list)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 8)
	row.add_child(details)
	_picture = TextureRect.new()
	_picture.custom_minimum_size = Vector2(0, IMAGE_HEIGHT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	details.add_child(_picture)
	_title = _label("", 20, UiArt.GOLD)
	details.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details.add_child(scroll)
	_story = _label("", 15, UiArt.PARCHMENT)
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_story)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	_play = _button("Play", _start)
	buttons.add_child(_play)
	buttons.add_child(_button("Back", close))
	_campaigns = CampaignBook.campaigns()
	for campaign: Dictionary in _campaigns:
		_campaign_list.add_item(str(campaign.get("title", campaign.get("id", ""))))
		_campaign_list.set_item_tooltip(_campaign_list.item_count - 1, str(campaign.get("rollover", "")))
	if _campaigns.is_empty():
		_title.text = "No campaigns in the asset cache"
		_story.text = "Re-run: python importer/main.py"
		_play.disabled = true
		return
	_campaign_list.select(_resume_campaign())
	_on_campaign(_campaign_list.get_selected_items()[0])


func close() -> void:
	closed.emit()
	queue_free()


func _resume_campaign() -> int:
	var best := 0
	for index in _campaigns.size():
		if CampaignBook.reached(str(_campaigns[index].get("id", ""))) > 0:
			best = index
	return best


func _on_campaign(index: int) -> void:
	_campaign = _campaigns[index]
	_node_list.clear()
	_node_positions.clear()
	var nodes: Array = _campaign.get("nodes", [])
	var act := -1
	var resume := 0
	for position in nodes.size():
		var node: Dictionary = nodes[position]
		if not CampaignBook.playable(node) and not bool(node.get("cinematic", false)):
			continue
		if int(node.get("act", 1)) != act:
			act = int(node.get("act", 1))
			_node_list.add_item(ACT_PREFIX % act)
			_node_list.set_item_disabled(_node_list.item_count - 1, true)
			_node_list.set_item_selectable(_node_list.item_count - 1, false)
			_node_positions.append(-1)
		var open := CampaignBook.unlocked(_campaign, position)
		var label := (STORY_MARK if bool(node.get("cinematic", false)) else "") + str(node.get("title", "")) + ("" if open else LOCKED_MARK)
		_node_list.add_item(label)
		_node_positions.append(position)
		if open and CampaignBook.playable(node):
			resume = _node_list.item_count - 1
	_node_list.select(resume)
	_on_node(resume)


func _on_node(item: int) -> void:
	if item < 0 or item >= _node_positions.size() or _node_positions[item] < 0:
		return
	_node_index = _node_positions[item]
	var nodes: Array = _campaign.get("nodes", [])
	var node: Dictionary = nodes[_node_index]
	var image: Variant = node.get("image")
	var story := str(node.get("story", ""))
	var back := _node_index - 1
	while (story == "" or not image is String) and back >= 0 and int(nodes[back].get("act", 1)) == int(node.get("act", 1)):
		if story == "":
			story = str(nodes[back].get("story", ""))
		if not image is String:
			image = nodes[back].get("image")
		back -= 1
	_picture.texture = AssetCache.texture(image) if image is String and image != "" else null
	_title.text = str(node.get("title", ""))
	_story.text = story
	var open := CampaignBook.unlocked(_campaign, _node_index)
	_play.disabled = not open or not CampaignBook.playable(node)
	_play.text = "Play" if open else "Locked"


func _start() -> void:
	if _node_index < 0 or _play.disabled:
		return
	var node: Dictionary = _campaign.get("nodes", [])[_node_index]
	MatchSetup.map_id = str(node.get("map", ""))
	MatchSetup.game_seed = 0
	launch.emit()


func _label(content: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_override("font", UiArt.font(UiArt.BODY_FONT))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", UiArt.SHADOW)
	label.add_theme_constant_override("outline_size", 3)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(170, 36)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button
