class_name Field
extends StaticBody3D

const GROUND_THICKNESS := 2.0
const WALL_HEIGHT := 4.0
const FALLBACK_COLOR := Color(0.32, 0.45, 0.22)
const AGENT_RADIUS := 0.5
const AGENT_HEIGHT := 2.0
const AGENT_CLIMB := 0.25
const CELL_SIZE := 0.25
const REBAKE_DELAY := 0.4

var region: NavigationRegion3D = null
var bakes := 0
var _rebake_timer := -1.0


func build(texture_relative: String) -> void:
	collision_layer = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
	collision_mask = 0
	var size := GameConfig.FIELD_SIZE
	_box(Vector3(size, GROUND_THICKNESS, size), Vector3(0.0, -GROUND_THICKNESS * 0.5, 0.0))
	var half := size * 0.5
	for side: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var extent := Vector3(1.0 if side.x != 0.0 else size, WALL_HEIGHT, 1.0 if side.z != 0.0 else size)
		_box(extent, side * (half + 0.5) + Vector3.UP * WALL_HEIGHT * 0.5)
	var navigation := NavigationMesh.new()
	navigation.vertices = PackedVector3Array([Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half)])
	navigation.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	navigation.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation.geometry_collision_mask = GameConfig.layer_bit(GameConfig.PHYSICS_WORLD)
	navigation.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	navigation.geometry_source_group_name = GameConfig.NAVIGATION_GROUP
	navigation.agent_radius = AGENT_RADIUS
	navigation.agent_height = AGENT_HEIGHT
	navigation.agent_max_climb = AGENT_CLIMB
	navigation.cell_size = CELL_SIZE
	navigation.cell_height = CELL_SIZE
	navigation.filter_baking_aabb = AABB(Vector3(-half, -1.0, -half), Vector3(size, WALL_HEIGHT + 2.0, size))
	region = NavigationRegion3D.new()
	region.name = "Navigation"
	region.navigation_mesh = navigation
	region.bake_finished.connect(func() -> void: bakes += 1)
	add_child(region)
	add_to_group(GameConfig.NAVIGATION_GROUP)
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	var material := StandardMaterial3D.new()
	material.roughness = 1.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var repeats := size / GameConfig.GRASS_TILE_METERS
	material.uv1_scale = Vector3(repeats, repeats, 1.0)
	var texture := AssetCache.texture(texture_relative) if texture_relative != "" else null
	if texture:
		material.albedo_texture = texture
	else:
		material.albedo_color = FALLBACK_COLOR
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = plane
	ground.material_override = material
	add_child(ground)


func bake_now() -> void:
	_rebake_timer = -1.0
	region.bake_navigation_mesh(false)


func request_rebake() -> void:
	_rebake_timer = REBAKE_DELAY


func _process(delta: float) -> void:
	if _rebake_timer < 0.0:
		return
	_rebake_timer -= delta
	if _rebake_timer < 0.0 and not region.is_baking():
		region.bake_navigation_mesh(true)
	elif _rebake_timer < 0.0:
		_rebake_timer = REBAKE_DELAY


func _box(extent: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = extent
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	add_child(collider)
