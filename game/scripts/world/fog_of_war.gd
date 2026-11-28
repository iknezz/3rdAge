class_name FogOfWar
extends Node

const CELL := 2.0
const INTERVAL := 0.25
const BUILDING_SIGHT := 18.0
const TOWN_CENTER_SIGHT := 30.0
const EXPLORED_SHADE := 0.45

var session: PlayerSession = null
var field: Field = null
var columns := 0
var rows := 0
var visible_cells := PackedByteArray()
var explored_cells := PackedByteArray()
var texture: ImageTexture = null
var overlay: ImageTexture = null
var active := false
var revealed := false
var _image: Image = null
var _overlay_image: Image = null
var _timer := 0.0
var _hidden := {}


func setup(player_session: PlayerSession, terrain: Field) -> void:
	session = player_session
	field = terrain
	var size := WorldMap.size()
	columns = int(ceil(size.x / CELL))
	rows = int(ceil(size.y / CELL))
	visible_cells.resize(columns * rows)
	explored_cells.resize(columns * rows)
	_image = Image.create(columns, rows, false, Image.FORMAT_RG8)
	texture = ImageTexture.create_from_image(_image)
	_overlay_image = Image.create(columns, rows, false, Image.FORMAT_RGBA8)
	overlay = ImageTexture.create_from_image(_overlay_image)
	for material: ShaderMaterial in field.fog_materials():
		material.set_shader_parameter("fog_map", texture)
		material.set_shader_parameter("fog_rect", Vector4(-size.x * 0.5, -size.y * 0.5, size.x, size.y))
		material.set_shader_parameter("fog_explored", EXPLORED_SHADE)
	_update()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = INTERVAL
	_update()


func cell_of(point: Vector3) -> int:
	var half := WorldMap.half_extents()
	var column := clampi(int((point.x + half.x) / CELL), 0, columns - 1)
	var row := clampi(int((point.z + half.y) / CELL), 0, rows - 1)
	return row * columns + column


func is_visible_at(point: Vector3) -> bool:
	return not active or visible_cells[cell_of(point)] != 0


func is_explored_at(point: Vector3) -> bool:
	return not active or explored_cells[cell_of(point)] != 0


func _update() -> void:
	if session == null or not is_instance_valid(session.hero):
		return
	var me := session.hero.player
	visible_cells.fill(0)
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and (unit.player == me or (unit.player > 0 and not GameConfig.is_enemy(me, unit.player))) and unit.life != Unit.Life.DEAD:
			_stamp(unit.global_position, unit.line_of_sight)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and (building.player == me or (building.player > 0 and not GameConfig.is_enemy(me, building.player))):
			_stamp(building.global_position, TOWN_CENTER_SIGHT if building.unit_name == "TownCenter" else BUILDING_SIGHT + building.radius)
	for index in visible_cells.size():
		if visible_cells[index] != 0:
			explored_cells[index] = 1
	var want := MatchSetup.fog_of_war and not revealed
	for index in visible_cells.size():
		var column := index % columns
		var row := index / columns
		var seen := visible_cells[index] != 0
		var known := explored_cells[index] != 0
		_image.set_pixel(column, row, Color(1.0 if seen else 0.0, 1.0 if known else 0.0, 0.0))
		_overlay_image.set_pixel(column, row, Color(0, 0, 0, 0.0 if seen else (0.55 if known else 1.0)))
	texture.update(_image)
	overlay.update(_overlay_image)
	if want != active:
		active = want
		for material: ShaderMaterial in field.fog_materials():
			material.set_shader_parameter("fog_enabled", 1.0 if active else 0.0)
	_hide_objects(me)


func reveal() -> void:
	revealed = true
	explored_cells.fill(1)
	_update()


func _stamp(point: Vector3, radius: float) -> void:
	var half := WorldMap.half_extents()
	var cx := (point.x + half.x) / CELL
	var cz := (point.z + half.y) / CELL
	var reach := radius / CELL
	var reach_squared := reach * reach
	for row in range(maxi(0, int(cz - reach)), mini(rows, int(cz + reach) + 1)):
		var dz := row + 0.5 - cz
		for column in range(maxi(0, int(cx - reach)), mini(columns, int(cx + reach) + 1)):
			var dx := column + 0.5 - cx
			if dx * dx + dz * dz <= reach_squared:
				visible_cells[row * columns + column] = 1


func _friendly(me: int, owner: int) -> bool:
	return owner == me or (owner > 0 and not GameConfig.is_enemy(me, owner))


func _hide_objects(me: int) -> void:
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and not _friendly(me, unit.player):
			_show(unit, not active or visible_cells[cell_of(unit.global_position)] != 0)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and not _friendly(me, building.player):
			_show(building, not active or explored_cells[cell_of(building.global_position)] != 0)
		if building and building.visual and building.visual.ground:
			var seen := not active or visible_cells[cell_of(building.global_position)] != 0
			building.visual.set_ground_shade(1.0 if seen else GameConfig.FOG_EXPLORED_SHADE)
	for group: String in ["resources", "props"]:
		for node in get_tree().get_nodes_in_group(group):
			var item := node as Node3D
			if item and not item is FieldSite:
				_show(item, not active or explored_cells[cell_of(item.global_position)] != 0)


func _show(node: Node3D, shown: bool) -> void:
	if node.visible != shown:
		node.visible = shown
