class_name Minimap
extends Control

signal clicked(world_point: Vector3)

const RESOLUTION := 160
const REFRESH := 0.2
const ALERT_REFRESH := 0.05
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
const ROUTE_COLOR := Color(0.95, 0.9, 0.74)
const ROUTE_STEP := 4
const ICON_FREE := Color(0.96, 0.94, 0.86)
const ICON_EDGE := Color(0, 0, 0, 0.9)
const POST_ICON := 5.0
const VILLAGE_ICON := 6.0
const TREASURE_ICON := 3.0
const TREASURE_COLOR := Color(1.0, 0.86, 0.2)
const TOWN_CENTER_DOT := 7.5
const TIP_REACH := 8.0
const ALERT_SECONDS := 6.0
const ALERT_MERGE := 18.0
const ALERT_COLOR := Color(1.0, 0.16, 0.1)
const ALERT_RADIUS := 13.0
const ALERT_RATE := 1.3
static var alerts: Array[Dictionary] = []
var _base: ImageTexture = null
var _timer := 0.0
var _view := Transform2D.IDENTITY
var _yaw := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_base = ImageTexture.create_from_image(_terrain_image())
	alerts.clear()
	get_tree().node_added.connect(_watch)
	for group: String in ["units", "buildings"]:
		for node in get_tree().get_nodes_in_group(group):
			_watch(node)


func _process(delta: float) -> void:
	_timer -= delta
	var yaw := _view_yaw()
	if absf(angle_difference(yaw, _yaw)) > YAW_STEP:
		_yaw = yaw
		_timer = 0.0
	if _timer <= 0.0 or (not alerts.is_empty() and _timer <= REFRESH - ALERT_REFRESH):
		_timer = REFRESH
		queue_redraw()


func _watch(node: Node) -> void:
	if node is Unit:
		if not (node as Unit).damaged.is_connected(_on_unit_hit.bind(node)):
			(node as Unit).damaged.connect(_on_unit_hit.bind(node))
	elif node is Building:
		if not (node as Building).damaged.is_connected(_on_building_hit):
			(node as Building).damaged.connect(_on_building_hit)


func _on_unit_hit(_amount: float, source: Node, unit: Unit) -> void:
	_alert(unit, unit.player, source)


func _on_building_hit(building: Building, _amount: float, source: Node) -> void:
	_alert(building, building.player, source)


func _alert(victim: Node3D, owner_player: int, source: Node) -> void:
	if owner_player != GameConfig.local_player or source == null or not is_instance_valid(source):
		return
	var attacker: Variant = source.get("player")
	if attacker == null or not GameConfig.is_enemy(owner_player, int(attacker)):
		return
	var until := Time.get_ticks_msec() / 1000.0 + ALERT_SECONDS
	var point := victim.global_position
	for entry: Dictionary in alerts:
		if (entry["point"] as Vector3).distance_to(point) < ALERT_MERGE:
			entry["until"] = until
			return
	alerts.append({"point": point, "until": until, "since": Time.get_ticks_msec() / 1000.0})


func _draw_alerts(now: float) -> void:
	alerts = alerts.filter(func(entry: Dictionary) -> bool: return float(entry["until"]) > now)
	for entry: Dictionary in alerts:
		var at := to_local_point(entry["point"])
		draw_circle(at, 2.5, Color.BLACK)
		draw_circle(at, 1.8, ALERT_COLOR)
		for wave in 2:
			var phase := fmod((now - float(entry["since"])) * ALERT_RATE + wave * 0.5, 1.0)
			var color := Color(ALERT_COLOR.r, ALERT_COLOR.g, ALERT_COLOR.b, 1.0 - phase)
			draw_arc(at, lerpf(2.5, ALERT_RADIUS, phase), 0.0, TAU, 28, Color(0, 0, 0, 0.5 * (1.0 - phase)), 3.5)
			draw_arc(at, lerpf(2.5, ALERT_RADIUS, phase), 0.0, TAU, 28, color, 2.0)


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
	_draw_routes()
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.is_targetable() and not (shrouded and not building.visible):
			if building.unit_name == TradeRoutes.POST and building.has_meta("socket_subciv"):
				continue
			var at := to_local_point(building.global_position)
			var town := Techs.types_of(building.unit_name).has(Victory.TOWN_CENTER_TYPE)
			var dot := TOWN_CENTER_DOT if town else BUILDING_DOT
			draw_rect(Rect2(at - Vector2.ONE * dot * 0.5, Vector2.ONE * dot), GameConfig.player_color(building.player))
			draw_rect(Rect2(at - Vector2.ONE * dot * 0.5, Vector2.ONE * dot), Color.WHITE if town else Color(0, 0, 0, 0.8), false, 1.0)
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and unit.is_alive() and not (shrouded and not unit.visible):
			var spot := to_local_point(unit.global_position)
			draw_rect(Rect2(spot - Vector2.ONE * (UNIT_DOT * 0.5 + UNIT_BACKING), Vector2.ONE * (UNIT_DOT + UNIT_BACKING * 2.0)), UNIT_BACKING_COLOR)
			draw_rect(Rect2(spot - Vector2.ONE * UNIT_DOT * 0.5, Vector2.ONE * UNIT_DOT), GameConfig.player_color(unit.player).lightened(0.15))
	if shrouded:
		draw_texture_rect(fog.overlay, Rect2(Vector2.ZERO, size), false)
	_draw_icons(fog)
	var now := Time.get_ticks_msec() / 1000.0
	_draw_remnants(now)
	_draw_alerts(now)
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


func _draw_routes() -> void:
	var trade := TradeRoutes.current
	if trade == null or not is_instance_valid(trade):
		return
	for route: Dictionary in trade.routes:
		var points: PackedVector3Array = route["points"]
		var line := PackedVector2Array()
		for index in range(0, points.size(), ROUTE_STEP):
			line.append(to_local_point(points[index]))
		if points.size() > 0:
			line.append(to_local_point(points[points.size() - 1]))
		if line.size() >= 2:
			draw_polyline(line, Color(0, 0, 0, 0.55), 3.0)
			draw_polyline(line, ROUTE_COLOR, 1.2)


func _markers(fog: FogOfWar) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var shrouded := fog != null and fog.active
	var trade := TradeRoutes.current
	if trade and is_instance_valid(trade):
		for socket: Dictionary in trade.sockets:
			var at: Vector3 = socket["at"]
			if shrouded and not fog.is_explored_at(at):
				continue
			var post: Building = socket["post"] as Building if is_instance_valid(socket["post"]) else null
			var known := post != null and not post.dying and (not shrouded or post.visible)
			var tribe := str(socket["subciv"])
			var tribe_name := Techs.native_name(tribe) if Techs.native_name(tribe) != "" else tribe
			var label := "Trade route site" if tribe == "" else "%s village" % tribe_name
			if known:
				label = "%s (%s)" % ["Trading Post" if tribe == "" else "%s Trading Post" % tribe_name, str(MatchSetup.slot_of(post.player).get("name", "Player %d" % post.player))]
			result.append({"kind": "post" if tribe == "" else "village", "at": at, "color": GameConfig.player_color(post.player) if known else ICON_FREE, "owned": known, "label": label})
	var scene := get_tree().current_scene
	var treasures: Treasures = scene.get("treasures") if scene else null
	if treasures:
		for treasure: Dictionary in treasures.treasures:
			var at: Vector3 = treasure["at"]
			if bool(treasure["done"]) or (shrouded and not fog.is_explored_at(at)):
				continue
			result.append({"kind": "treasure", "at": at, "color": TREASURE_COLOR, "owned": false, "label": "Treasure: %s" % str(treasure["nugget"].get("name", "unknown"))})
	return result


func _draw_icons(fog: FogOfWar) -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for marker: Dictionary in _markers(fog):
		var spot: Vector2 = _view * to_local_point(marker["at"])
		var color: Color = marker["color"]
		match str(marker["kind"]):
			"post":
				var shape := PackedVector2Array([spot + Vector2(0, -POST_ICON), spot + Vector2(POST_ICON, 0), spot + Vector2(0, POST_ICON), spot + Vector2(-POST_ICON, 0)])
				_draw_shape(shape, color, bool(marker["owned"]))
			"village":
				var shape := PackedVector2Array([spot + Vector2(0, -VILLAGE_ICON), spot + Vector2(VILLAGE_ICON * 0.9, VILLAGE_ICON * 0.7), spot + Vector2(-VILLAGE_ICON * 0.9, VILLAGE_ICON * 0.7)])
				_draw_shape(shape, color, bool(marker["owned"]))
			"treasure":
				for width: float in [3.5, 1.5]:
					var ink := ICON_EDGE if width > 2.0 else color
					var reach := TREASURE_ICON + (0.8 if width > 2.0 else 0.0)
					draw_line(spot - Vector2(reach, reach), spot + Vector2(reach, reach), ink, width)
					draw_line(spot + Vector2(-reach, reach), spot + Vector2(reach, -reach), ink, width)
	draw_set_transform_matrix(_view)


func _draw_shape(shape: PackedVector2Array, color: Color, owned: bool) -> void:
	var closed := shape.duplicate()
	closed.append(shape[0])
	draw_colored_polygon(shape, color if owned else Color(0.1, 0.09, 0.07, 0.85))
	draw_polyline(closed, ICON_EDGE, 3.5)
	draw_polyline(closed, Color.WHITE if owned else color, 1.5)


func _get_tooltip(at_position: Vector2) -> String:
	var scene := get_tree().current_scene
	var fog: FogOfWar = scene.get("fog") if scene else null
	var best := ""
	var nearest := TIP_REACH
	for marker: Dictionary in _markers(fog):
		var distance := (_view_transform() * to_local_point(marker["at"])).distance_to(at_position)
		if distance < nearest:
			nearest = distance
			best = str(marker["label"])
	return best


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
