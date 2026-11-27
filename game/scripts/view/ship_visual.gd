class_name ShipVisual
extends Node3D

const HULL_COLOR := Color(0.36, 0.24, 0.14)
const DECK_COLOR := Color(0.55, 0.42, 0.28)
const MAST_COLOR := Color(0.3, 0.2, 0.12)
const SAIL_COLOR := Color(0.92, 0.89, 0.8)
const SINK_SECONDS := 6.0
const SINK_DEPTH := 6.0
const SIZES := {"FishingBoat": 0.45, "Caravel": 0.8, "Galley": 0.75, "Galleon": 1.0, "Fluyt": 0.9, "Frigate": 1.2, "Monitor": 0.95}

var length := 14.0
var _ring: MeshInstance3D = null
var _bob := 0.0


func build(unit_name: String, player: int) -> void:
	var scale_factor := float(SIZES.get(unit_name, 0.9))
	length = 14.0 * scale_factor
	var width := length * 0.3
	var hull := MeshInstance3D.new()
	var hull_mesh := PrismMesh.new()
	hull_mesh.size = Vector3(width, width * 0.55, length)
	hull_mesh.left_to_right = 0.5
	hull.mesh = hull_mesh
	hull.rotation = Vector3(PI, 0.0, 0.0)
	hull.position.y = width * 0.15
	hull.material_override = _material(HULL_COLOR)
	add_child(hull)
	var deck := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(width * 0.95, width * 0.12, length * 0.92)
	deck.mesh = deck_mesh
	deck.position.y = width * 0.42
	deck.material_override = _material(DECK_COLOR)
	add_child(deck)
	var bow := MeshInstance3D.new()
	var bow_mesh := PrismMesh.new()
	bow_mesh.size = Vector3(width * 0.95, width * 0.12, length * 0.22)
	bow.mesh = bow_mesh
	bow.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	bow.position = Vector3(0.0, width * 0.42, -length * 0.55)
	bow.material_override = _material(DECK_COLOR)
	add_child(bow)
	var masts := 1 if unit_name in ["FishingBoat", "Monitor"] else (2 if unit_name in ["Caravel", "Galley"] else 3)
	if unit_name == "Monitor":
		var turret := MeshInstance3D.new()
		var turret_mesh := CylinderMesh.new()
		turret_mesh.top_radius = width * 0.28
		turret_mesh.bottom_radius = width * 0.3
		turret_mesh.height = width * 0.35
		turret.mesh = turret_mesh
		turret.position = Vector3(0.0, width * 0.62, -length * 0.1)
		turret.material_override = _material(Color(0.25, 0.25, 0.27))
		add_child(turret)
		var gun := MeshInstance3D.new()
		var gun_mesh := CylinderMesh.new()
		gun_mesh.top_radius = width * 0.05
		gun_mesh.bottom_radius = width * 0.07
		gun_mesh.height = length * 0.3
		gun.mesh = gun_mesh
		gun.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		gun.position = Vector3(0.0, width * 0.65, -length * 0.28)
		gun.material_override = _material(Color(0.15, 0.15, 0.16))
		add_child(gun)
	for index in masts:
		var z := lerpf(-length * 0.25, length * 0.28, float(index) / maxf(masts - 1, 1)) if masts > 1 else -length * 0.05
		var height := length * (0.75 if index == 0 or masts == 1 else 0.62)
		var mast := MeshInstance3D.new()
		var mast_mesh := CylinderMesh.new()
		mast_mesh.top_radius = 0.06 * scale_factor
		mast_mesh.bottom_radius = 0.1 * scale_factor
		mast_mesh.height = height
		mast.mesh = mast_mesh
		mast.position = Vector3(0.0, width * 0.45 + height * 0.5, z)
		mast.material_override = _material(MAST_COLOR)
		add_child(mast)
		if unit_name == "Monitor":
			continue
		var sail := MeshInstance3D.new()
		var sail_mesh := QuadMesh.new()
		sail_mesh.size = Vector2(width * 1.5, height * 0.55)
		sail.mesh = sail_mesh
		sail.position = Vector3(0.0, width * 0.45 + height * 0.6, z + 0.05)
		var cloth := _material(SAIL_COLOR.lerp(GameConfig.player_color(player), 0.35))
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		sail.material_override = cloth
		add_child(sail)
	_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = length * 0.55
	ring_mesh.outer_radius = length * 0.6
	_ring.mesh = ring_mesh
	_ring.scale = Vector3(0.55, 0.05, 1.0)
	_ring.position.y = 0.3
	_ring.visible = false
	add_child(_ring)


func set_selected(selected: bool, color: Color) -> void:
	_ring.visible = selected
	_ring.material_override = _unshaded(color)


func sink() -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", -SINK_DEPTH, SINK_SECONDS)
	tween.tween_property(self, "rotation:z", 0.5, SINK_SECONDS)
	tween.tween_property(self, "rotation:x", -0.25, SINK_SECONDS)


func _process(delta: float) -> void:
	_bob += delta
	if position.y > -0.5:
		position.y = sin(_bob * 0.9) * 0.08
		rotation.z = sin(_bob * 0.7) * 0.025


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material


func _unshaded(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material
