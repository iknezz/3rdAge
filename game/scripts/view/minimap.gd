class_name Minimap
extends Control

signal clicked(world_point: Vector3)

const RESOLUTION := 160
const REFRESH := 0.2
const YAW_STEP := 0.003
const UNIT_DOT := 2.0
const UNIT_BACKING := 0.5
const UNIT_BACKING_COLOR := Color(0, 0, 0, 0.45)
const BUILDING_DOT := 4.5
const RESOURCE_COLORS := {"AbstractMine": Color(0.95, 0.82, 0.25), "BerryBush": Color(0.85, 0.25, 0.35)}

var session: PlayerSession = null
static var flares: Array[Dictionary] = []
const FLARE_RADIUS := 7.0
const FLARE_COLOR := Color(1.0, 0.9, 0.2)
const FLARE_PULSE := 6.0
const REMNANT_RADIUS := 10.0
const REMNANT_DOT := 3.0
var _base: ImageTexture = null
var _timer := 0.0
var _view := Transform2D.IDENTITY
var _yaw := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_base = ImageTexture.create_from_image(_terrain_image())


func _process(delta: float) -> void:
	_timer -= delta
	var yaw := _view_yaw()
	if absf(angle_difference(yaw, _yaw)) > YAW_STEP:
		_yaw = yaw
		_timer = 0.0
	if _timer <= 0.0:
		_timer = REFRESH
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(to_world(event.position))
		accept_event()
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		clicked.emit(to_world(event.position))
		accept_event()


func _view_yaw() -> float:
	if session == null or session.rig == null or session.rig.camera == null:
		return 0.0
	var forward := -session.rig.camera.global_basis.z
	if Vector2(forward.x, forward.z).length() < 0.01:
		forward = session.rig.camera.global_basis.y
	return -PI * 0.5 - atan2(forward.z, forward.x)


func _view_transform() -> Transform2D:
	var fit := 1.0 / (absf(cos(_yaw)) + absf(sin(_yaw)))
	return Transform2D(_yaw, Vector2(fit, fit), 0.0, size * 0.5) * Transform2D(0.0, -size * 0.5)


func to_world(local: Vector2) -> Vector3:
	var extent := WorldMap.size()
	var fraction := (_view_transform().affine_inverse() * local / size).clamp(Vector2.ZERO, Vector2.ONE)
	return Vector3((fraction.x - 0.5) * extent.x, 0.0, (fraction.y - 0.5) * extent.y)


func to_local_point(world: Vector3) -> Vector2:
	var extent := WorldMap.size()
	return Vector2(world.x / extent.x + 0.5, world.z / extent.y + 0.5) * size


func _draw() -> void:
	_view = _view_transform()
	draw_set_transform_matrix(_view)
	if _base:
		draw_texture_rect(_base, Rect2(Vector2.ZERO, size), false)
	var fog: FogOfWar = get_tree().current_scene.get("fog") if get_tree().current_scene else null
	var shrouded := fog != null and fog.active
	for node in get_tree().get_nodes_in_group("resources"):
		var site := node as ResourceSite
		if site == null or (shrouded and not site.visible):
			continue
		for kind: String in RESOURCE_COLORS:
			if site.types.has(kind):
				draw_rect(Rect2(to_local_point(site.global_position) - Vector2.ONE * 1.5, Vector2.ONE * 3.0), RESOURCE_COLORS[kind])
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.is_targetable() and not (shrouded and not building.visible):
			var at := to_local_point(building.global_position)
			draw_rect(Rect2(at - Vector2.ONE * BUILDING_DOT * 0.5, Vector2.ONE * BUILDING_DOT), GameConfig.player_color(building.player))
			draw_rect(Rect2(at - Vector2.ONE * BUILDING_DOT * 0.5, Vector2.ONE * BUILDING_DOT), Color(0, 0, 0, 0.8), false, 1.0)
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.is_alive() and not (shrouded and not unit.visible):
			var spot := to_local_point(unit.global_position)
			draw_rect(Rect2(spot - Vector2.ONE * (UNIT_DOT * 0.5 + UNIT_BACKING), Vector2.ONE * (UNIT_DOT + UNIT_BACKING * 2.0)), UNIT_BACKING_COLOR)
			draw_rect(Rect2(spot - Vector2.ONE * UNIT_DOT * 0.5, Vector2.ONE * UNIT_DOT), GameConfig.player_color(unit.player).lightened(0.15))
	if shrouded:
		draw_texture_rect(fog.overlay, Rect2(Vector2.ZERO, size), false)
	var now := Time.get_ticks_msec() / 1000.0
	_draw_remnants(now)
	flares = flares.filter(func(entry: Dictionary) -> bool: return float(entry["until"]) > now)
	for entry: Dictionary in flares:
		var pulse := 0.6 + 0.4 * sin(now * FLARE_PULSE)
		draw_arc(to_local_point(entry["point"]), FLARE_RADIUS * pulse, 0.0, TAU, 20, FLARE_COLOR, 2.0)
	if session == null:
		return
	var hero_at := to_local_point(session.hero.global_position)
	draw_circle(hero_at, 3.5, GameConfig.HERO_COLOR)
	draw_arc(hero_at, 3.5, 0.0, TAU, 12, Color.BLACK, 1.0)
	if session.in_rts():
		var focus := _view * to_local_point(session.rig.rts_focus)
		var half := Vector2(28.0, 18.0) * (session.rig.rts_height / GameConfig.RTS_HEIGHT) / WorldMap.size() * size * _view.get_scale()
		draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_rect(Rect2(focus - half, half * 2.0), Color(1, 1, 1, 0.9), false, 1.0)
	else:
		var forward := -session.rig.camera.global_basis.z
		var tip := hero_at + Vector2(forward.x, forward.z).normalized() * 10.0
		draw_line(hero_at, tip, Color(1, 1, 1, 0.9), 1.5)


func _draw_remnants(now: float) -> void:
	var victory: Victory = get_tree().current_scene.get("victory") if get_tree().current_scene else null
	if victory == null:
		return
	var pulse := 0.6 + 0.4 * sin(now * FLARE_PULSE)
	for player: int in victory.remnants:
		if not GameConfig.is_enemy(GameConfig.local_player, player):
			continue
		var color := GameConfig.player_color(player).lightened(0.25)
		for node: Node3D in victory.remnants[player]:
			if not is_instance_valid(node) or (node is Unit and not (node as Unit).is_targetable() and (node as Unit).garrisoned_in == null) or (node is Building and (node as Building).dying):
				continue
			var at := to_local_point(Victory.remnant_point(node))
			draw_circle(at, REMNANT_DOT + 1.0, Color.BLACK)
			draw_circle(at, REMNANT_DOT, color)
			draw_arc(at, REMNANT_RADIUS * pulse, 0.0, TAU, 24, Color(0, 0, 0, 0.7), 4.0)
			draw_arc(at, REMNANT_RADIUS * pulse, 0.0, TAU, 24, color, 2.0)


static func flare(point: Vector3, seconds: float) -> void:
	flares.append({"point": point, "until": Time.get_ticks_msec() / 1000.0 + seconds})


func _terrain_image() -> Image:
	var extent := WorldMap.size()
	var image := Image.create(RESOLUTION, RESOLUTION, false, Image.FORMAT_RGB8)
	var palette := _palette_colors()
	var low := INF
	var high := -INF
	var heights := PackedFloat32Array()
	heights.resize(RESOLUTION * RESOLUTION)
	for y in RESOLUTION:
		for x in RESOLUTION:
			var world := Vector3((x + 0.5) / RESOLUTION - 0.5, 0.0, (y + 0.5) / RESOLUTION - 0.5) * Vector3(extent.x, 0.0, extent.y)
			var h := WorldMap.height(world.x, world.z)
			heights[y * RESOLUTION + x] = h
			low = minf(low, h)
			high = maxf(high, h)
	for y in RESOLUTION:
		for x in RESOLUTION:
			var world := Vector3((x + 0.5) / RESOLUTION - 0.5, 0.0, (y + 0.5) / RESOLUTION - 0.5) * Vector3(extent.x, 0.0, extent.y)
			var color := Color(0.42, 0.5, 0.27)
			if WorldMap.data and not palette.is_empty():
				var tile := WorldMap.data.tile_at(world.x, world.z)
				var index := WorldMap.data.tile_texture[tile.x * WorldMap.data.depth + tile.y]
				color = palette.get(index, color)
			elif WorldMap.forest_weight(world.x, world.z) > 0.5:
				color = Color(0.22, 0.34, 0.16)
			var shade := inverse_lerp(low, high, heights[y * RESOLUTION + x]) if high > low else 0.5
			color = color.darkened(0.25 - shade * 0.35) if shade < 0.7 else color.lightened((shade - 0.7) * 0.4)
			if WorldMap.is_water(world.x, world.z):
				color = Color(0.16, 0.3, 0.42).lerp(Color(0.1, 0.18, 0.3), clampf(-WorldMap.height(world.x, world.z) * 0.1, 0.0, 1.0))
			image.set_pixel(x, y, color)
	return image


func _palette_colors() -> Dictionary:
	var result := {}
	if WorldMap.data == null:
		return result
	for index in WorldMap.data.textures.size():
		var path := WorldMap.data.texture_path(index)
		if str(WorldMap.data.textures[index]).contains("blackmap"):
			result[index] = Color(0.02, 0.02, 0.02)
			continue
		if str(WorldMap.data.textures[index]).contains("cave_top"):
			result[index] = Color(0.14, 0.13, 0.12)
			continue
		if path == "" or not FileAccess.file_exists(path):
			continue
		var image := Image.load_from_file(path)
		if image == null:
			continue
		image.convert(Image.FORMAT_RGB8)
		image.resize(1, 1, Image.INTERPOLATE_BILINEAR)
		result[index] = image.get_pixel(0, 0)
	return result
