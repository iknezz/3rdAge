class_name FogOfWar
extends Node

const CELL := 2.0
const INTERVAL := 0.25
const BUILDING_SIGHT := 18.0
const TOWN_CENTER_SIGHT := 30.0
const EXPLORED_SHADE := 0.45
const EXPLORED_OVERLAY := 140
const FULL_SCENERY_PASS := 12
const SCENERY_GROUP := "fog_scenery"
const MOVER_GROUP := "fog_movers"

static var current: FogOfWar = null
var session: PlayerSession = null
var field: Field = null
var columns := 0
var rows := 0
var visible_cells := PackedByteArray()
var explored_cells := PackedByteArray()
var _fog_bytes := PackedByteArray()
var _overlay_bytes := PackedByteArray()
var _hidden_scenery: Array[Node3D] = []
var _scenery_pass := 0
var texture: ImageTexture = null
var overlay: ImageTexture = null
var active := false
var revealed := false
var _image: Image = null
var _overlay_image: Image = null
var _timer := 0.0
var _hidden := {}
const STAMP_SNAP := 2.0
var _spans := PackedInt32Array()
var _stamped := {}
var _box := Rect2i()
var _full_pass := true


static func hides(point: Vector3) -> bool:
	return current != null and is_instance_valid(current) and current.active and not current.is_visible_at(point)


func _exit_tree() -> void:
	if current == self:
		current = null


func setup(player_session: PlayerSession, terrain: Field) -> void:
	current = self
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
	var shared := Powers.current != null and Powers.current.shares_los(me)
	var count := visible_cells.size()
	if _fog_bytes.size() != count * 2:
		_fog_bytes.resize(count * 2)
		_overlay_bytes.resize(count * 4)
		_overlay_bytes.fill(0)
		_spans.resize(rows * (columns + 1))
		_full_pass = true
	visible_cells.fill(0)
	_spans.fill(0)
	_stamped.clear()
	var before := _box
	_box = Rect2i()
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and (unit.player == me or (unit.player > 0 and (shared or not GameConfig.is_enemy(me, unit.player)))) and unit.life != Unit.Life.DEAD:
			_stamp(unit.global_position, unit.line_of_sight)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and (building.player == me or (building.player > 0 and (shared or not GameConfig.is_enemy(me, building.player)))):
			_stamp(building.global_position, TOWN_CENTER_SIGHT if building.unit_name == "TownCenter" else BUILDING_SIGHT + building.radius)
	if Powers.current:
		for entry: Dictionary in Powers.current.revealed_by(me):
			_stamp(entry["point"], float(entry["radius"]))
	var want := MatchSetup.fog_of_war and not revealed
	var area := before if before.has_area() else _box
	if before.has_area() and _box.has_area():
		area = before.merge(_box)
	if _full_pass:
		area = Rect2i(0, 0, columns, rows)
	_full_pass = false
	var wide := columns + 1
	for row in range(area.position.y, area.end.y):
		var open := 0
		var cell := row * columns + area.position.x
		var span := row * wide + area.position.x
		for column in area.size.x:
			open += _spans[span + column]
			var index := cell + column
			if open > 0:
				visible_cells[index] = 1
				explored_cells[index] = 1
				_fog_bytes[index * 2] = 255
				_fog_bytes[index * 2 + 1] = 255
				_overlay_bytes[index * 4 + 3] = 0
			else:
				var known := explored_cells[index] != 0
				_fog_bytes[index * 2] = 0
				_fog_bytes[index * 2 + 1] = 255 if known else 0
				_overlay_bytes[index * 4 + 3] = EXPLORED_OVERLAY if known else 255
	_image.set_data(columns, rows, false, Image.FORMAT_RG8, _fog_bytes)
	_overlay_image.set_data(columns, rows, false, Image.FORMAT_RGBA8, _overlay_bytes)
	texture.update(_image)
	overlay.update(_overlay_image)
	if want != active:
		active = want
		for material: ShaderMaterial in field.fog_materials():
			material.set_shader_parameter("fog_enabled", 1.0 if active else 0.0)
	_hide_objects(me)


func forget() -> void:
	explored_cells.fill(0)
	_full_pass = true


func adopt(material: ShaderMaterial) -> void:
	var size := WorldMap.size()
	material.set_shader_parameter("fog_map", texture)
	material.set_shader_parameter("fog_rect", Vector4(-size.x * 0.5, -size.y * 0.5, size.x, size.y))
	material.set_shader_parameter("fog_explored", EXPLORED_SHADE)
	material.set_shader_parameter("fog_enabled", 1.0 if active else 0.0)
	if not field.fog_materials().has(material):
		field.fog_materials().append(material)


func reveal() -> void:
	revealed = true
	explored_cells.fill(1)
	_full_pass = true
	_update()


func _stamp(point: Vector3, radius: float) -> void:
	var half := WorldMap.half_extents()
	var cx := (point.x + half.x) / CELL
	var cz := (point.z + half.y) / CELL
	var reach := radius / CELL
	var key := Vector3i(int(cx * STAMP_SNAP), int(cz * STAMP_SNAP), int(reach * STAMP_SNAP))
	if _stamped.has(key):
		return
	_stamped[key] = true
	var reach_squared := reach * reach
	var wide := columns + 1
	var first := maxi(0, int(cz - reach))
	var last := mini(rows, int(cz + reach) + 1)
	var left := columns
	var right := -1
	for row in range(first, last):
		var dz := row + 0.5 - cz
		var room := reach_squared - dz * dz
		if room < 0.0:
			continue
		var width := sqrt(room)
		var low := maxi(0, ceili(cx - width - 0.5))
		var high := mini(columns - 1, floori(cx + width - 0.5))
		if low > high:
			continue
		_spans[row * wide + low] += 1
		_spans[row * wide + high + 1] -= 1
		left = mini(left, low)
		right = maxi(right, high)
	if right >= left and last > first:
		var box := Rect2i(left, first, right - left + 1, last - first)
		_box = _box.merge(box) if _box.has_area() else box


func _friendly(me: int, owner: int) -> bool:
	return owner == me or (owner > 0 and not GameConfig.is_enemy(me, owner))


func _hide_objects(me: int) -> void:
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit and not _friendly(me, unit.player):
			_show(unit, unit.garrisoned_in == null and unit.visible_outside() and (not active or visible_cells[cell_of(unit.global_position)] != 0))
	for node in get_tree().get_nodes_in_group(MOVER_GROUP):
		var mover := node as Node3D
		if mover:
			_show(mover, not active or visible_cells[cell_of(mover.global_position)] != 0)
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and not _friendly(me, building.player):
			_show(building, not active or explored_cells[cell_of(building.global_position)] != 0)
		if building and building.visual and building.visual.ground:
			var seen := not active or visible_cells[cell_of(building.global_position)] != 0
			building.visual.set_ground_shade(1.0 if seen else GameConfig.FOG_EXPLORED_SHADE)
	_scenery_pass -= 1
	if _scenery_pass <= 0 or not active:
		_scenery_pass = FULL_SCENERY_PASS
		_hidden_scenery.clear()
		for group: String in ["resources", "props", SCENERY_GROUP]:
			for node in get_tree().get_nodes_in_group(group):
				var item := node as Node3D
				if item and not item is FieldSite:
					var shown := not active or explored_cells[cell_of(item.global_position)] != 0
					_show(item, shown)
					if not shown:
						_hidden_scenery.append(item)
		return
	var still: Array[Node3D] = []
	for item: Node3D in _hidden_scenery:
		if not is_instance_valid(item):
			continue
		if explored_cells[cell_of(item.global_position)] != 0:
			_show(item, true)
		else:
			still.append(item)
	_hidden_scenery = still


func _show(node: Node3D, shown: bool) -> void:
	if node.visible != shown:
		node.visible = shown
