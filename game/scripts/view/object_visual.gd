class_name ObjectVisual
extends Node3D

const GHOST_VALID := Color(0.3, 1.0, 0.4, 0.45)
const GHOST_INVALID := Color(1.0, 0.25, 0.2, 0.45)

var manifest: Dictionary = {}
var model: Node3D = null
var player := 0
var selectors: Dictionary = {}
var model_file := ""
var _random := RandomNumberGenerator.new()
var _ghost: StandardMaterial3D = null
var _ring: MeshInstance3D = null


func build(unit_name: String, owner_player: int, progress := 100.0, overrides := {}) -> bool:
	manifest = AssetCache.unit(unit_name)
	if manifest.is_empty():
		push_error("%s is not in the asset cache" % unit_name)
		return false
	player = owner_player
	_random.randomize()
	selectors = Variants.selectors_for(overrides)
	selectors["Destruction"] = 100.0
	Variants.choose_variation(manifest.get("body", []), selectors, _random)
	return set_progress(progress)


func set_progress(progress: float) -> bool:
	selectors["BuildingCompletion"] = clampf(progress, 0.0, 100.0)
	var files := _model_files()
	if files.is_empty():
		return model != null
	if files[0] == model_file:
		return true
	var info: Dictionary = manifest.get("models", {}).get(files[0], {})
	var next := AssetCache.instantiate(info.get("gltf", "")) if not info.is_empty() else null
	if next == null:
		return model != null
	if model:
		model.queue_free()
	model = next
	model_file = files[0]
	model.name = "Model"
	model.scale = Vector3.ONE * GameConfig.AOE3_UNIT_SCALE
	model.rotation.y = PI
	add_child(model)
	if _ghost:
		_apply_ghost()
	else:
		UnitVisual.apply_team_color(model, player)
	return true


func make_ghost() -> void:
	_ghost = StandardMaterial3D.new()
	_ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost.albedo_color = GHOST_VALID
	_ghost.cull_mode = BaseMaterial3D.CULL_DISABLED
	_apply_ghost()


func set_ghost_valid(valid: bool) -> void:
	if _ghost:
		_ghost.albedo_color = GHOST_VALID if valid else GHOST_INVALID


func bounds() -> AABB:
	var box := AABB()
	var found := false
	if model == null:
		return box
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part := global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	return box


func set_selected(selected: bool, color: Color, radius: float) -> void:
	if selected and _ring == null:
		_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = radius * 0.92
		torus.outer_radius = radius
		_ring.mesh = torus
		_ring.scale = Vector3(1.0, 0.05, 1.0)
		_ring.position.y = 0.05
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring.material_override = material
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
	if _ring:
		_ring.visible = selected
		(_ring.material_override as StandardMaterial3D).albedo_color = color


func portrait() -> Texture2D:
	var ui: Dictionary = manifest.get("ui", {})
	var relative: String = ui.get("portrait", ui.get("icon", ""))
	return AssetCache.texture(relative) if relative != "" else null


func _model_files() -> Array:
	var variant := Variants.pick(manifest.get("body", []), selectors, _random)
	if variant.has("submodel"):
		var scope: Dictionary = manifest.get("submodels", {}).get(variant["submodel"], {})
		variant = Variants.pick(scope.get("body", []), selectors, _random)
	return variant.get("models", [])


func _apply_ghost() -> void:
	if model == null:
		return
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _ghost
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
