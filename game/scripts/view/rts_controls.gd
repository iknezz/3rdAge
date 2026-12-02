class_name RtsControls
extends Node

signal gather_point_set(building: Building, point: Vector3)
signal power_aimed(caster: Unit, power_name: String, target: Unit, point: Vector3)
signal selection_changed(units: Array[Unit])
signal box_changed(rect: Rect2, visible: bool)

const CLICK_PIXELS := 6.0
const RAY_LENGTH := 2000.0
const PICK_DEPTH := 24
const PICK_MARGIN := 0.15
const UNIT_SCREEN_HEIGHT := 0.9
const DOUBLE_CLICK_RADIUS := 40.0
const DELETE_ACTION := "delete_selected"
const INSPECT_COLOR := Color(0.92, 0.9, 0.82)
const INSPECT_RING := 1.35
const INSPECT_MIN_RING := 0.6

var rig: CameraRig = null
var pending_power: Dictionary = {}
var placer: BuildPlacer = null
var selected_building: Building = null
var inspected: Node3D = null
var player := GameConfig.LOCAL_PLAYER
var selected: Array[Unit] = []
var active := false:
	set(value):
		active = value
		if not active:
			_dragging = false
			box_changed.emit(Rect2(), false)
var _dragging := false
var _drag_start := Vector2.ZERO
var _drag_now := Vector2.ZERO
var _double_click := false
var _path: WaypointPath = null


func _unhandled_input(event: InputEvent) -> void:
	if GameConfig.controls_locked:
		return
	if not active or rig == null or GameConfig.ignore_player_input:
		return
	if placer and placer.active():
		_placement_input(event)
		return
	if event is InputEventMouseButton and not pending_power.is_empty() and (event as InputEventMouseButton).pressed:
		var press := event as InputEventMouseButton
		if press.button_index == MOUSE_BUTTON_LEFT:
			var aimed_point: Variant = ground_point(press.position)
			power_aimed.emit(pending_power["caster"], str(pending_power["power"]), pick_unit(press.position), aimed_point if aimed_point is Vector3 else Vector3.INF)
		pending_power = {}
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(DELETE_ACTION):
		if delete_selection() > 0:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_dragging = true
				_double_click = button.double_click
				_drag_start = button.position
				_drag_now = button.position
			elif _dragging:
				_dragging = false
				box_changed.emit(Rect2(), false)
				_finish_selection(button.shift_pressed)
		elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			order_at_screen(button.position, button.shift_pressed)
	elif event is InputEventMouseMotion and _dragging:
		_drag_now = (event as InputEventMouseMotion).position
		box_changed.emit(_drag_rect(), _drag_rect().size.length() >= CLICK_PIXELS)


func select_building(building: Building) -> void:
	if selected_building and is_instance_valid(selected_building):
		selected_building.set_selected(false)
	selected_building = building
	if building:
		select([], false)
		building.set_selected(true)
		if building.gather_spot != Vector3.INF:
			_marker(building.gather_spot, GameConfig.GATHER_POINT_COLOR)


func builders() -> Array:
	return selected.filter(func(unit: Unit) -> bool: return is_instance_valid(unit) and unit.can_build() and unit.is_alive())


func placement_yaw() -> float:
	return rig.rts_yaw + PI


func select(units: Array, additive := false, announce := false) -> void:
	if not additive or not units.is_empty():
		_set_inspected(null)
	if not units.is_empty() and selected_building:
		select_building(null)
	var next: Array[Unit] = []
	if additive:
		next.assign(selected)
	for item in units:
		var unit := item as Unit
		if unit and is_instance_valid(unit) and not next.has(unit):
			next.append(unit)
	for unit in selected:
		if is_instance_valid(unit) and not next.has(unit):
			unit.set_selected(false)
	for unit in next:
		unit.set_selected(true)
	selected = next
	selection_changed.emit(selected)
	if announce:
		speak(selected, "Select")


func select_in_rect(rect: Rect2, additive := false, announce := false) -> void:
	select(units_in_rect(rect), additive, announce)


func inspectable(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		return false
	if target is ResourceSite:
		return (target as ResourceSite).is_available()
	if target is Unit:
		return (target as Unit).player != player and (target as Unit).life != Unit.Life.DEAD
	if target is Building:
		return (target as Building).player != player and not (target as Building).dying
	return false


func inspect(target: Node3D) -> void:
	select([], false)
	select_building(null)
	if inspectable(target):
		_set_inspected(target)


func _set_inspected(target: Node3D) -> void:
	if is_instance_valid(inspected) and inspected != target:
		_mark_inspected(inspected, false)
	inspected = target if is_instance_valid(target) else null
	if inspected:
		_mark_inspected(inspected, true)


func _mark_inspected(target: Node3D, shown: bool) -> void:
	if target is Unit:
		(target as Unit).set_selected(shown)
	elif target is Building:
		(target as Building).set_selected(shown)
	elif target is ResourceSite:
		var site := target as ResourceSite
		if site.visual:
			site.visual.set_selected(shown, INSPECT_COLOR, maxf(site.radius * INSPECT_RING, INSPECT_MIN_RING))


func delete_selection() -> int:
	var doomed: Array = []
	var kept: Array[Unit] = []
	if is_instance_valid(selected_building) and Demolition.allowed(selected_building, player):
		doomed.append(selected_building)
	for unit: Unit in selected:
		if Demolition.allowed(unit, player):
			doomed.append(unit)
		elif is_instance_valid(unit):
			kept.append(unit)
	if doomed.is_empty():
		return 0
	if doomed.has(selected_building):
		select_building(null)
	select(kept)
	return Demolition.request(doomed, player)


static func speak_order(units: Array, order: Command) -> bool:
	var speaker: Unit = null
	for item in units:
		var unit := item as Unit
		if unit == null or not is_instance_valid(unit) or not unit.is_alive():
			continue
		if speaker == null or (unit.is_hero and not speaker.is_hero):
			speaker = unit
	if speaker == null or speaker.visual == null:
		return false
	return speaker.visual.sounds.voice(speaker.visual.sounds.voice_for_order(order))


static func speak(units: Array, sound_type: String) -> bool:
	var speaker: Unit = null
	for item in units:
		var unit := item as Unit
		if unit == null or not is_instance_valid(unit) or not unit.is_alive():
			continue
		if speaker == null or (unit.is_hero and not speaker.is_hero):
			speaker = unit
	return speaker != null and speaker.visual != null and speaker.visual.sounds.voice(sound_type)


func units_in_rect(rect: Rect2) -> Array[Unit]:
	var result: Array[Unit] = []
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit.player != player or unit.life == Unit.Life.DEAD:
			continue
		var point := unit.global_position + Vector3.UP * UNIT_SCREEN_HEIGHT
		if rig.camera.is_position_behind(point):
			continue
		if rect.has_point(rig.camera.unproject_position(point)):
			result.append(unit)
	return result


func same_type_near(clicked: Unit) -> Array[Unit]:
	var result: Array[Unit] = [clicked]
	var view := get_viewport().get_visible_rect()
	for node in get_tree().get_nodes_in_group("units"):
		var unit := node as Unit
		if unit == null or unit == clicked or unit.player != player or unit.life == Unit.Life.DEAD:
			continue
		if unit.unit_name != clicked.unit_name or unit.is_hero != clicked.is_hero:
			continue
		if unit.global_position.distance_to(clicked.global_position) > DOUBLE_CLICK_RADIUS:
			continue
		var point := unit.global_position + Vector3.UP * UNIT_SCREEN_HEIGHT
		if rig.camera.is_position_behind(point) or not view.has_point(rig.camera.unproject_position(point)):
			continue
		result.append(unit)
	return result


func pick_object(screen: Vector2) -> Node3D:
	var origin := rig.camera.project_ray_origin(screen)
	var end := origin + rig.camera.project_ray_normal(screen) * RAY_LENGTH
	var query := PhysicsRayQueryParameters3D.create(origin, end, GameConfig.layer_bit(GameConfig.PHYSICS_WORLD) | GameConfig.layer_bit(GameConfig.PHYSICS_PICK) | GameConfig.layer_bit(GameConfig.PHYSICS_FOOTPRINT))
	var skipped: Array[RID] = []
	var first: Building = null
	for _step in PICK_DEPTH:
		query.exclude = skipped
		var hit := rig.get_world_3d().direct_space_state.intersect_ray(query)
		var struck: Object = hit.get("collider") if not hit.is_empty() else null
		var collider: Object = Building.owner_of(struck)
		if collider is ResourceSite:
			return collider as Node3D
		if not collider is Building:
			break
		if _model_hit(collider as Building, origin, end):
			return collider as Node3D
		if first == null:
			first = collider as Building
		skipped.append((struck as CollisionObject3D).get_rid())
	return first


func _model_hit(building: Building, origin: Vector3, end: Vector3) -> bool:
	for mesh: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var inverse := mesh.global_transform.affine_inverse()
		if mesh.get_aabb().grow(PICK_MARGIN).intersects_segment(inverse * origin, inverse * end):
			return true
	return false


func pick_unit(screen: Vector2) -> Unit:
	var hit := _ray(screen, GameConfig.layer_bit(GameConfig.PHYSICS_UNITS))
	return hit.get("collider") as Unit if not hit.is_empty() else null


func ground_point(screen: Vector2) -> Variant:
	var origin := rig.camera.project_ray_origin(screen)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + rig.camera.project_ray_normal(screen) * RAY_LENGTH, GameConfig.layer_bit(GameConfig.PHYSICS_WORLD))
	var skipped: Array[RID] = []
	for _step in PICK_DEPTH:
		query.exclude = skipped
		var hit := rig.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return null
		var collider: Object = hit.get("collider")
		if not (collider is Building or collider is ResourceSite):
			return hit["position"]
		skipped.append((collider as CollisionObject3D).get_rid())
	return null


func order_at_screen(screen: Vector2, queue := false) -> void:
	_prune()
	if selected.is_empty():
		if selected_building and is_instance_valid(selected_building) and selected_building.player == player:
			set_gather_point(screen)
		return
	var clicked := pick_unit(screen)
	if clicked and GameConfig.is_enemy(player, clicked.player) and clicked.is_targetable():
		order_attack(clicked, queue)
		return
	var object := pick_object(screen) if clicked == null else null
	if object is ResourceSite:
		order_gather(object as ResourceSite, queue)
		return
	if object is Building and (object as Building).player == player and (object as Building).field_site:
		order_gather((object as Building).field_site, queue)
		return
	if object is Building and (object as Building).player == player and (object as Building).needs_work() 			and selected.any(func(unit: Unit) -> bool: return unit.can_work_on(object as Building)):
		order_build(object as Building, queue)
		return
	if object is Building and GameConfig.is_enemy(player, (object as Building).player) and (object as Building).is_targetable():
		order_attack_building(object as Building, queue)
		return
	if clicked and clicked.player == player and not selected.has(clicked):
		var healers := selected.filter(func(unit: Unit) -> bool: return unit.can_heal() and unit.heals(clicked))
		for unit in selected:
			_command(unit, Command.heal(clicked) if healers.has(unit) else Command.follow(clicked), queue)
		_marker(clicked.global_position)
		speak(selected, "Acknowledge")
		return
	var point: Variant = ground_point(screen)
	if point is Vector3:
		var field := field_at(point)
		if field and selected.any(func(unit: Unit) -> bool: return unit.can_gather()):
			order_gather(field, queue)
			return
		order_move(point, queue)
		speak(selected, "Acknowledge")


func set_gather_point(screen: Vector2) -> void:
	var building := selected_building
	var object := pick_object(screen)
	if object == building:
		building.set_option(Building.GATHER_POINT_OPTION, "")
		gather_point_set.emit(building, Vector3.INF)
		return
	var site: Node3D = null
	if object is ResourceSite:
		site = object
	elif object is Building and (object as Building).player == player and (object as Building).field_site:
		site = (object as Building).field_site
	var point: Variant = ground_point(screen)
	if site == null and point is Vector3:
		site = field_at(point)
	if site == null and not point is Vector3:
		return
	var spot: Vector3 = site.global_position if site else point
	building.set_option(Building.GATHER_POINT_OPTION, Building.gather_point_text(spot, site != null))
	_marker(spot, GameConfig.GATHER_POINT_COLOR)
	gather_point_set.emit(building, spot)


func field_at(point: Vector3) -> FieldSite:
	for node in get_tree().get_nodes_in_group("buildings"):
		var building := node as Building
		if building and building.player == player and building.field_site and building.field_site.covers(point):
			return building.field_site
	return null


func order_attack(victim: Unit, queue := false) -> void:
	_prune()
	for unit in selected:
		_command(unit, Command.attack(victim), queue)
	_marker(victim.global_position, GameConfig.player_color(victim.player))
	speak(selected, "Attack")


func order_attack_building(structure: Building, queue := false) -> void:
	_prune()
	for unit in selected:
		_command(unit, Command.attack(structure), queue)
	_marker(structure.global_position, GameConfig.player_color(structure.player))
	speak(selected, "Attack")


func order_gather(site: ResourceSite, queue := false) -> void:
	_prune()
	for unit in selected:
		if unit.can_gather():
			_command(unit, Command.gather(site), queue)
	_marker(site.global_position, GameConfig.ORDER_COLOR)
	speak_order(selected.filter(func(unit: Unit) -> bool: return unit.can_gather()), Command.gather(site))


func order_build(building: Building, queue := false) -> void:
	_prune()
	for unit in selected:
		if unit.can_work_on(building):
			_command(unit, Command.build(building), queue)
	_marker(building.global_position, GameConfig.ORDER_COLOR)
	speak_order(selected.filter(func(unit: Unit) -> bool: return unit.can_work_on(building)), Command.build(building))


func order_move(point: Vector3, queue := false) -> void:
	_prune()
	if selected.is_empty():
		return
	var slots := formation(point, selected.size(), queue)
	for pair: Array in Formation.assign(selected, slots, point):
		_command(pair[0], Command.move_to(pair[1]), queue)
	_marker(point)


func formation(point: Vector3, count: int, queued := false) -> Array[Vector3]:
	var local := Formation.local_slots(count, Formation.columns_for(count), GameConfig.FORMATION_SPACING)
	return Formation.world_slots(point, _formation_forward(point, queued), local)


func _formation_forward(point: Vector3, queued := false) -> Vector3:
	var center := Vector3.ZERO
	for unit in selected:
		center += unit.global_position
	center /= maxf(1.0, selected.size())
	if queued:
		var route := WaypointPath.route_of(selected)
		if route.size() >= 2:
			center = route[route.size() - 1]
	var forward := Vector3(point.x - center.x, 0.0, point.z - center.z)
	if forward.length() < 0.5:
		forward = -rig.camera.global_basis.z
		forward.y = 0.0
	return forward.normalized()


func _command(unit: Unit, command: Command, queue: bool) -> void:
	var ai := unit.controller as AIController
	if ai:
		ai.command(command, queue)


func _marker(point: Vector3, color := GameConfig.ORDER_COLOR) -> void:
	MoveMarker.spawn(get_tree().current_scene, point, color)


func _finish_selection(additive: bool) -> void:
	var rect := _drag_rect()
	if rect.size.length() < CLICK_PIXELS:
		var unit := pick_unit(_drag_now)
		var object := pick_object(_drag_now) if unit == null else null
		var looked: Node3D = object
		if unit:
			looked = unit
		if unit and unit.player == player and unit.life != Unit.Life.DEAD:
			select(same_type_near(unit) if _double_click else [unit], additive, true)
		elif object is Building and (object as Building).player == player and not additive:
			select_building(object as Building)
		elif not additive and inspectable(looked):
			inspect(looked)
		elif not additive:
			select([], false)
			select_building(null)
	else:
		select_in_rect(rect, additive, true)


func _drag_rect() -> Rect2:
	return Rect2(_drag_start, _drag_now - _drag_start).abs()


func _ray(screen: Vector2, mask: int) -> Dictionary:
	var origin := rig.camera.project_ray_origin(screen)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + rig.camera.project_ray_normal(screen) * RAY_LENGTH, mask)
	return rig.get_world_3d().direct_space_state.intersect_ray(query)


func _prune() -> void:
	var before := selected.size()
	selected.assign(selected.filter(func(unit: Unit) -> bool: return is_instance_valid(unit) and unit.life != Unit.Life.DEAD and unit.garrisoned_in == null and unit.visible_outside()))
	if selected.size() != before:
		selection_changed.emit(selected)


func _placement_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var point: Variant = ground_point((event as InputEventMouseMotion).position)
		if point is Vector3:
			placer.update(point, placement_yaw())
	elif event is InputEventMouseButton and event.pressed:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			var point: Variant = ground_point(button.position)
			if point is Vector3:
				placer.update(point, placement_yaw())
			placer.confirm(builders(), button.shift_pressed)
			get_viewport().set_input_as_handled()
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			placer.cancel()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("release_mouse"):
		placer.cancel()


func _process(delta: float) -> void:
	if not selected.is_empty():
		_prune()
	_show_waypoints(delta)
	if selected_building and not is_instance_valid(selected_building):
		selected_building = null
	if not is_instance_valid(inspected):
		inspected = null
	elif not inspectable(inspected):
		_set_inspected(null)


func _show_waypoints(delta: float) -> void:
	if not active or selected.is_empty():
		if _path:
			_path.clear()
		return
	var route := WaypointPath.route_of(selected)
	if route.size() < 3 and not Input.is_key_pressed(KEY_SHIFT):
		if _path:
			_path.clear()
		return
	if _path == null:
		_path = WaypointPath.new()
		add_child(_path)
	_path.show_route(route, GameConfig.ORDER_COLOR, delta)
