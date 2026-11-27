class_name HudBars
extends Control

const WORLD_BAR_SIZE := Vector2(38, 5)
const WORLD_BAR_HEIGHT := 2.15
const WORLD_BAR_RANGE := 70.0
const HERO_BAR_SIZE := Vector2(260, 14)
const HERO_BAR_MARGIN := Vector2(16, 64)
const RELOAD_BAR_SIZE := Vector2(54, 4)
const RELOAD_BAR_OFFSET := 26.0
const BACKGROUND := Color(0, 0, 0, 0.6)
const HEALTHY := Color(0.25, 0.85, 0.3)
const HURT := Color(0.9, 0.25, 0.2)

var session: PlayerSession = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if session == null or session.rig == null or session.rig.camera == null:
		return
	var camera := session.rig.camera
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.life == Unit.Life.DEAD:
			continue
		var knocked := unit.life == Unit.Life.KNOCKED_OUT
		if not knocked and unit.hp >= unit.max_hp:
			continue
		if unit == session.hero and session.rig.mode == CameraRig.Mode.FIRST_PERSON:
			continue
		var head := unit.global_position + Vector3.UP * WORLD_BAR_HEIGHT
		if camera.is_position_behind(head) or camera.global_position.distance_to(head) > WORLD_BAR_RANGE:
			continue
		var center := camera.unproject_position(head)
		var rect := Rect2(center - WORLD_BAR_SIZE * 0.5, WORLD_BAR_SIZE)
		var fraction := unit.life_timer / GameConfig.KNOCKOUT_SECONDS if knocked else unit.hp / unit.max_hp
		var color := GameConfig.HERO_COLOR if knocked else GameConfig.player_color(unit.player).lightened(0.25)
		_bar(rect, fraction, color)
	_draw_hero()


func _draw_hero() -> void:
	var hero := session.hero
	if hero == null:
		return
	var screen := get_viewport_rect().size
	var rect := Rect2(Vector2(HERO_BAR_MARGIN.x, screen.y - HERO_BAR_MARGIN.y), HERO_BAR_SIZE)
	var fraction := hero.hp / hero.max_hp
	_bar(rect, fraction, HEALTHY.lerp(HURT, 1.0 - fraction))
	if session.rig.is_direct() and hero.combat.reloading() and hero.combat.reload_total > 0.0:
		var progress := 1.0 - hero.combat.cooldown / hero.combat.reload_total
		var bar := Rect2(screen * 0.5 + Vector2(-RELOAD_BAR_SIZE.x * 0.5, RELOAD_BAR_OFFSET), RELOAD_BAR_SIZE)
		_bar(bar, progress, Color(0.95, 0.85, 0.5))


func _bar(rect: Rect2, fraction: float, color: Color) -> void:
	draw_rect(rect.grow(1.0), BACKGROUND)
	var fill := rect
	fill.size.x = rect.size.x * clampf(fraction, 0.0, 1.0)
	draw_rect(fill, color)
