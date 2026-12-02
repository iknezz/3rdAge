class_name ObjectVisual
extends Node3D

const MODE_IDLE := "Mode%d_Idle"
const MODE_MIN := 6.0
const MODE_MAX := 14.0
const GHOST_VALID := Color(0.3, 1.0, 0.4, 0.45)
const GHOST_INVALID := Color(1.0, 0.25, 0.2, 0.45)
const IDLE := "idle"
const STILL_DOT := 0.99995
const STILL_DISTANCE := 0.002
const FIRE_START := 0.75
const IMPACT_WORD := "impact"
const FLAME_WORD := "/fire_"
const SMOKE_WORD := "smoke"
const COLLAPSE := "collapse"
const GROUND_YAW := PI
const GROUND_DEPTH := 8.0
const GROUND_FADE := 0.15
const GROUND_UNBUILT := Color(0.8, 0.7, 0.55, 0.6)
const LOCKED_VARIATION := "variationlocked"
const DISTANCE_FADE := 0.08
const SCENERY_DISTANCE := 140.0
const RESOURCE_DISTANCE := 260.0
const DANCER_BONE := "dancer"
const FIRE_COMPONENT := "FireComp"
const IDLE_ANIM := "Idle"
const STATE_IDLE := "StateIdle1_Idle"
const STATE_PREFIX := "State"
const STATE_IDLE_WORD := "_Idle"
const TEAM_TWO_SIDED_SHADER := preload("res://shaders/team_color_two_sided.gdshader")
static var _closed_materials: Dictionary = {}
static var _still_cache: Dictionary = {}
const STATE_MIN := 0.5
var _states: Array[String] = []
var _state_timer := 0.0
var _fire_slots: Array[Dictionary] = []
var _dance_level := 0

signal model_changed
var manifest: Dictionary = {}
var model: Node3D = null
var player := 0
var selectors: Dictionary = {}
var model_file := ""
var model_stage := ""
var draw_distance := 0.0
var size_scale := 1.0
var _random := RandomNumberGenerator.new()
var _ghost: StandardMaterial3D = null
var _ring: MeshInstance3D = null
var animate := false
var animator: AnimationPlayer = null
var _walking := false
var _gait := "Walk"
var _modes: Dictionary = {}
var _mode := 1
var _mode_target := 1
var _mode_timer := 0.0
var _mode_transition := ""
var health := 1.0
var _fires: Array[Node] = []
var ground: Decal = null
var _ground_shade := 1.0
static var _idle_cache: Dictionary = {}


static func limit_distance(root: Node, distance: float) -> void:
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		geometry.visibility_range_end = distance
		geometry.visibility_range_end_margin = distance * DISTANCE_FADE
		geometry.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


static func close_backs(root: Node) -> void:
	for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh_instance.mesh == null:
			continue
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface)
			var closed := _two_sided(material)
			if closed != material:
				mesh_instance.set_surface_override_material(surface, closed)
		if mesh_instance.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


static func _two_sided(material: Material) -> Material:
	if material == null:
		return material
	var key := material.get_instance_id()
	if _closed_materials.has(key):
		return _closed_materials[key]
	var closed := material
	if material is BaseMaterial3D:
		var base := material as BaseMaterial3D
		if base.cull_mode == BaseMaterial3D.CULL_BACK and base.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA and base.blend_mode == BaseMaterial3D.BLEND_MODE_MIX:
			closed = base.duplicate()
			(closed as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	elif material is ShaderMaterial and (material as ShaderMaterial).shader == UnitVisual.TEAM_SHADER:
		closed = material.duplicate()
		(closed as ShaderMaterial).shader = TEAM_TWO_SIDED_SHADER
	_closed_materials[key] = closed
	_closed_materials[closed.get_instance_id()] = closed
	return closed


func build(unit_name: String, owner_player: int, progress := 100.0, overrides := {}) -> bool:
	set_process(not _modes.is_empty())
	manifest = AssetCache.unit(unit_name)
	if manifest.is_empty():
		push_error("%s is not in the asset cache" % unit_name)
		return false
	player = owner_player
	Variants.seed_random(_random)
	var wanted := overrides
	if owner_player > 0 and not overrides.has("Civ"):
		wanted = overrides.duplicate()
		wanted["Civ"] = Factions.visual_civ(Techs.civ_of(owner_player), unit_name, _place_salt())
	selectors = Variants.selectors_for(wanted)
	if owner_player > 0:
		selectors["Tech"] = Techs.visual_tech(owner_player, unit_name)
	selectors["Destruction"] = 100.0
	if Campaign.flags_of(manifest).has(LOCKED_VARIATION):
		Variants.first_variation(manifest.get("body", []), selectors)
	Variants.choose_variation(manifest.get("body", []), selectors, _random)
	return set_progress(progress)


func _place_salt() -> int:
	if not is_inside_tree():
		return 0
	return hash(Vector2i(roundi(global_position.x * 4.0), roundi(global_position.z * 4.0)))


func refresh_tech(unit_name: String) -> bool:
	if player <= 0:
		return false
	var tech := Techs.visual_tech(player, unit_name)
	if tech == str(selectors.get("Tech", "none")):
		return false
	selectors["Tech"] = tech
	var before := model_file
	set_progress(float(selectors.get("BuildingCompletion", 100.0)))
	return model_file != before


func set_progress(progress: float) -> bool:
	selectors["BuildingCompletion"] = clampf(progress, 0.0, 100.0)
	var files := _model_files()
	if files.is_empty():
		return model != null
	var stage := _stage()
	if files[0] == model_file and stage == model_stage:
		return true
	var info: Dictionary = manifest.get("models", {}).get(files[0], {})
	var next := AssetCache.instantiate(info.get("gltf", "")) if not info.is_empty() else null
	if next == null:
		return model != null
	if model:
		model.queue_free()
	_fires.clear()
	_fire_slots.clear()
	model = next
	model_file = files[0]
	model_stage = stage
	model.name = "Model"
	model.scale = Vector3.ONE * GameConfig.AOE3_UNIT_SCALE * size_scale
	model.rotation.y = PI
	add_child(model)
	if not _ghost:
		_add_scope_attachments()
	if draw_distance > 0.0:
		ObjectVisual.limit_distance(model, draw_distance)
	animator = null
	_update_ground()
	if _ghost:
		_apply_ghost()
	else:
		UnitVisual.apply_team_color(model, player)
		ObjectVisual.close_backs(model)
		if animate:
			_start_idle()
			_update_fires()
	model_changed.emit()
	return true


func _add_scope_attachments() -> void:
	var scope := _scope()
	var variant := Variants.pick(scope.get("body", []), selectors, _random)
	var definitions: Dictionary = scope.get("attachments", {})
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var bones: Skeleton3D = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	for spec: Variant in variant.get("attach", []):
		if not spec is Dictionary:
			continue
		var definition: Dictionary = definitions.get(str(spec.get("attachment", "")), {})
		if definition.is_empty():
			continue
		var parent: Node3D = model
		var bone := UnitVisual.find_bone(bones, str(spec.get("to_bone", ""))) if bones else -1
		if bone >= 0:
			var holder := BoneAttachment3D.new()
			bones.add_child(holder)
			holder.bone_name = bones.get_bone_name(bone)
			parent = holder
		_attach_definition(parent, definition)


func _attach_definition(parent: Node3D, definition: Dictionary) -> void:
	var components: Dictionary = definition.get("components", {})
	if components.keys().any(func(key: Variant) -> bool: return _fire_level_of(str(key)) >= 0):
		var holder := Node3D.new()
		parent.add_child(holder)
		var slot := {"parent": parent, "definition": definition, "holder": holder}
		_fire_slots.append(slot)
		_fill_fire(slot, _dance_level)
		return
	var idle: Array = definition.get("anims", {}).get(IDLE_ANIM, {}).get("components", [])
	var chosen_names: Array = components.keys() if idle.is_empty() else idle.filter(func(key: Variant) -> bool: return components.has(key))
	_attach_components(parent, definition, chosen_names)


func _attach_components(parent: Node3D, definition: Dictionary, chosen_names: Array) -> void:
	var components: Dictionary = definition.get("components", {})
	for key: Variant in chosen_names:
		var component: Variant = components.get(key)
		if not component is Dictionary:
			continue
		var chosen := Variants.pick(component.get("variants", []), selectors, _random)
		for asset: Variant in chosen.get("assets", []):
			if not asset is Dictionary:
				continue
			if str(asset.get("type", "")).to_lower() == "particlesystem":
				for file: String in asset.get("files", []):
					AoeParticles.attach_file_loop(parent, file)
				continue
			if asset.get("type") != "GrannyModel":
				continue
			for file: String in asset.get("files", []):
				var info: Dictionary = manifest.get("models", {}).get(file, {})
				var node := AssetCache.instantiate(info.get("gltf", "")) if not info.is_empty() else null
				if node:
					parent.add_child(node)
					UnitVisual.apply_team_color(node, player)
					ObjectVisual.close_backs(node)
		for spec: Variant in chosen.get("attach", []):
			var nested: Variant = definition.get("attachments", {}).get(str(spec.get("attachment", "")) if spec is Dictionary else "")
			if nested is Dictionary:
				for file: String in UnitVisual._particle_files(nested):
					AoeParticles.attach_file_loop(parent, file)


static func _fire_level_of(component_name: String) -> int:
	if not component_name.begins_with(FIRE_COMPONENT):
		return -1
	var digits := component_name.substr(FIRE_COMPONENT.length())
	return int(digits) if digits.is_valid_int() else -1


func _fill_fire(slot: Dictionary, level: int) -> void:
	var holder: Node3D = slot["holder"]
	for child in holder.get_children():
		child.queue_free()
	var definition: Dictionary = slot["definition"]
	var best := ""
	var best_level := -1
	for key: Variant in definition.get("components", {}).keys():
		var found := _fire_level_of(str(key))
		if found >= 0 and found <= level and found > best_level:
			best = str(key)
			best_level = found
	if best != "":
		_attach_components(holder, definition, [best])


func set_dance_level(level: int) -> void:
	if level == _dance_level:
		return
	_dance_level = level
	for slot: Dictionary in _fire_slots:
		if is_instance_valid(slot["holder"]):
			_fill_fire(slot, level)


func dancer_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	if model == null:
		return points
	for skeleton: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
		for bone in skeleton.get_bone_count():
			if skeleton.get_bone_name(bone).to_lower().contains(DANCER_BONE):
				points.append((skeleton.global_transform * skeleton.get_bone_global_rest(bone)).origin)
	return points


func set_health(fraction: float) -> void:
	health = clampf(fraction, 0.0, 1.0)
	selectors["Destruction"] = health * 100.0
	set_progress(float(selectors.get("BuildingCompletion", 100.0)))
	_update_fires()


func _impact_bones(skeleton: Skeleton3D) -> Array[int]:
	var result: Array[int] = []
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_name(bone).to_lower().contains(IMPACT_WORD):
			result.append(bone)
	return result


func _update_fires() -> void:
	if not animate or _ghost or model == null or not is_inside_tree():
		return
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var skeleton: Skeleton3D = skeletons[0] if not skeletons.is_empty() else null
	var bones: Array[int] = _impact_bones(skeleton) if skeleton else []
	var wanted := 0
	if health < FIRE_START and health > 0.0 and not bones.is_empty() and float(selectors.get("BuildingCompletion", 100.0)) >= 100.0:
		wanted = clampi(ceili((FIRE_START - health) / FIRE_START * bones.size()), 1, bones.size())
	while _fires.size() > wanted:
		var fire: Node = _fires.pop_back()
		if is_instance_valid(fire):
			fire.queue_free()
	var sets := AoeParticles.fire_sets()
	var flames := sets.filter(func(key: Variant) -> bool: return str(key).contains(FLAME_WORD))
	var smokes := sets.filter(func(key: Variant) -> bool: return str(key).contains(SMOKE_WORD))
	while _fires.size() < wanted and not flames.is_empty():
		var holder := BoneAttachment3D.new()
		holder.bone_idx = bones[_fires.size()]
		skeleton.add_child(holder)
		AoeParticles.attach_loop(holder, str(flames[_random.randi() % flames.size()]))
		if not smokes.is_empty():
			AoeParticles.attach_loop(holder, str(smokes[_random.randi() % smokes.size()]))
		_fires.append(holder)


func play_collapse() -> float:
	if model == null or _ghost:
		return 0.0
	var made := death_model(manifest, _scope(), "Death", selectors, _random)
	if made.is_empty():
		return 0.0
	var debris: Node3D = made[0]
	var clip: Animation = made[1]
	debris.name = "Collapse"
	debris.scale = model.scale
	debris.rotation = model.rotation
	add_child(debris)
	UnitVisual.apply_team_color(debris, player)
	model.queue_free()
	_fires.clear()
	model = debris
	model_file = str(made[2])
	animator = AnimationPlayer.new()
	animator.name = "Animator"
	debris.add_child(animator)
	animator.root_node = NodePath("..")
	var library := AnimationLibrary.new()
	library.add_animation(COLLAPSE, clip)
	animator.add_animation_library("", library)
	animator.play(COLLAPSE)
	return clip.length


static func death_model(source: Dictionary, scope: Dictionary, anim_name: String, choices: Dictionary, random: RandomNumberGenerator) -> Array:
	var variants: Array = scope.get("anim_models", {}).get(anim_name, [])
	var layers: Array = []
	for variant: Dictionary in scope.get("anims", {}).get(anim_name, {}).get("variants", []):
		if not variant.get("layers", []).is_empty():
			layers = variant["layers"]
			break
	if variants.is_empty() or layers.is_empty():
		return []
	var files: Array = Variants.pick(variants, choices, random).get("models", [])
	if files.is_empty():
		return []
	var info: Dictionary = source.get("models", {}).get(files[0], {})
	var debris := AssetCache.instantiate(info.get("gltf", "")) if not info.is_empty() else null
	if debris == null:
		return []
	var skeletons := debris.find_children("*", "Skeleton3D", true, false)
	var clip := UnitVisual.build_animation(debris, skeletons[0] as Skeleton3D, source.get("clips", {}), layers, false) if not skeletons.is_empty() else null
	if clip == null:
		debris.free()
		return []
	return [debris, clip, files[0]]


func make_ghost() -> void:
	_ghost = StandardMaterial3D.new()
	_ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost.albedo_color = GHOST_VALID
	_ghost.cull_mode = BaseMaterial3D.CULL_DISABLED
	_apply_ghost()
	_update_ground()


func set_ghost_valid(valid: bool) -> void:
	if _ghost:
		_ghost.albedo_color = GHOST_VALID if valid else GHOST_INVALID
		_update_ground()


func show_ground() -> bool:
	if ground:
		return true
	var info: Variant = manifest.get("decal", {})
	var path := str(manifest.get("ui", {}).get("shadow", ""))
	if not info is Dictionary or not (info as Dictionary).get("texture") is String or path == "":
		return false
	var extent := Vector2(float(info.get("width", 0.0)), float(info.get("height", 0.0))) * GameConfig.AOE3_UNIT_SCALE * size_scale
	var texture := AssetCache.texture(path)
	if texture == null or extent.x <= 0.0 or extent.y <= 0.0:
		return false
	ground = Decal.new()
	ground.name = "Ground"
	ground.texture_albedo = texture
	ground.size = Vector3(extent.x, GROUND_DEPTH, extent.y)
	ground.rotation.y = GROUND_YAW
	ground.cull_mask = GameConfig.layer_bit(GameConfig.RENDER_GROUND)
	ground.upper_fade = GROUND_FADE
	ground.lower_fade = GROUND_FADE
	add_child(ground)
	_update_ground()
	return true


func ground_size() -> Vector2:
	return Vector2(ground.size.x, ground.size.z) if ground else Vector2.ZERO


func ground_image() -> Image:
	return ground.texture_albedo.get_image() if ground and ground.texture_albedo else null


func set_ground_shade(shade: float) -> void:
	if not is_equal_approx(shade, _ground_shade):
		_ground_shade = shade
		_update_ground()


func _update_ground() -> void:
	if ground == null:
		return
	var tint := Color.WHITE
	if _ghost:
		tint = Color(_ghost.albedo_color, 0.7)
	elif float(selectors.get("BuildingCompletion", 100.0)) < 100.0:
		tint = GROUND_UNBUILT
	ground.modulate = Color(tint.r * _ground_shade, tint.g * _ground_shade, tint.b * _ground_shade, tint.a)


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
	var variant := Variants.pick(_scope().get("body", []), selectors, _random)
	return variant.get("models", [])


func _stage() -> String:
	return str(Variants.pick(manifest.get("body", []), selectors, _random).get("submodel", ""))


func active_scope() -> Dictionary:
	return _scope()


func _scope() -> Dictionary:
	var variant := Variants.pick(manifest.get("body", []), selectors, _random)
	if variant.has("submodel"):
		return manifest.get("submodels", {}).get(variant["submodel"], {})
	return manifest


func play_once(anim_name: String, loop := false) -> float:
	if model == null or _ghost:
		return 0.0
	var variants: Array = _scope().get("anims", {}).get(anim_name, {}).get("variants", [])
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if variants.is_empty() or skeletons.is_empty():
		return 0.0
	var variant: Dictionary = variants[_random.randi() % variants.size()]
	var animation := UnitVisual.build_animation(model, skeletons[0] as Skeleton3D, manifest.get("clips", {}), variant.get("layers", []), loop)
	if animation == null:
		return 0.0
	animation.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	if animator:
		animator.queue_free()
	var library := AnimationLibrary.new()
	library.add_animation(anim_name, animation)
	animator = AnimationPlayer.new()
	animator.name = "Animator"
	model.add_child(animator)
	animator.root_node = NodePath("..")
	animator.add_animation_library("", library)
	animator.play(anim_name)
	return animation.length


func set_walking(on: bool, gait := "Walk") -> void:
	if not _scope().get("anims", {}).has(gait):
		gait = "Walk"
	if (on == _walking and (not on or gait == _gait)) or model == null or _ghost:
		return
	_walking = on
	_gait = gait
	if not on:
		if animator:
			animator.queue_free()
			animator = null
		_start_idle()
		return
	var variants: Array = _scope().get("anims", {}).get(gait, {}).get("variants", [])
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if variants.is_empty() or skeletons.is_empty():
		return
	var animation := UnitVisual.build_animation(model, skeletons[0] as Skeleton3D, manifest.get("clips", {}), (variants[0] as Dictionary).get("layers", []), true)
	if animation == null:
		return
	if animator:
		animator.queue_free()
	var library := AnimationLibrary.new()
	library.add_animation("Walk", animation)
	animator = AnimationPlayer.new()
	animator.name = "Animator"
	model.add_child(animator)
	animator.root_node = NodePath("..")
	animator.add_animation_library("", library)
	animator.play("Walk")


func _start_modes() -> bool:
	var anims: Dictionary = _scope().get("anims", {})
	if anims.has("Idle") or not anims.has(MODE_IDLE % 1):
		return false
	_modes = anims
	_mode = 1
	_mode_transition = ""
	play_once(MODE_IDLE % _mode, true)
	_mode_timer = _random.randf_range(MODE_MIN, MODE_MAX)
	set_process(true)
	return true


func _start_states() -> bool:
	var anims: Dictionary = _scope().get("anims", {})
	if anims.has(IDLE_ANIM):
		return false
	_states.clear()
	var prefix := STATE_IDLE
	if not anims.keys().any(func(key: Variant) -> bool: return str(key).begins_with(STATE_IDLE)):
		prefix = ""
		for key: String in anims:
			if key.begins_with(STATE_PREFIX) and key.contains(STATE_IDLE_WORD):
				prefix = key.substr(0, key.find(STATE_IDLE_WORD) + STATE_IDLE_WORD.length())
				break
	if prefix == "":
		return false
	for key: String in anims:
		if key.begins_with(prefix):
			_states.append(key)
	if _states.is_empty():
		return false
	_next_state()
	set_process(true)
	return true


func _next_state() -> void:
	_state_timer = maxf(play_once(_states[_random.randi() % _states.size()], false), STATE_MIN)


func _process(delta: float) -> void:
	if not _states.is_empty() and model != null:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_next_state()
		return
	if _modes.is_empty() or model == null:
		set_process(false)
		return
	_mode_timer -= delta
	if _mode_timer > 0.0:
		return
	if _mode_transition != "":
		_mode = _mode_target
		_mode_transition = ""
		play_once(MODE_IDLE % _mode, true)
		_mode_timer = _random.randf_range(MODE_MIN, MODE_MAX)
		return
	var options: Array[String] = []
	for key: String in _modes:
		if key.begins_with("Mode%d_Mode" % _mode):
			options.append(key)
	if options.is_empty():
		_mode_timer = MODE_MAX
		return
	var pick := options[_random.randi() % options.size()]
	_mode_target = int(pick.get_slice("_", 1).trim_prefix("Mode"))
	_mode_transition = pick
	_mode_timer = maxf(play_once(pick, false), 0.1)


func _start_idle() -> void:
	if _start_modes() or _start_states():
		return
	var key := "%s|%s" % [manifest.get("unit", ""), model_file]
	if not _idle_cache.has(key):
		_idle_cache[key] = _compose_idle()
	var animation: Animation = _idle_cache[key]
	if animation == null:
		_hold_still_pose(key)
		return
	var library := AnimationLibrary.new()
	library.add_animation(IDLE, animation)
	animator = AnimationPlayer.new()
	animator.name = "Animator"
	model.add_child(animator)
	animator.root_node = NodePath("..")
	animator.add_animation_library("", library)
	animator.play(IDLE)
	animator.seek(_random.randf() * animation.length, true)


func _compose_idle() -> Animation:
	var variants: Array = _scope().get("anims", {}).get("Idle", {}).get("variants", [])
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if variants.is_empty() or skeletons.is_empty():
		return null
	var animation := UnitVisual.build_animation(model, skeletons[0] as Skeleton3D, manifest.get("clips", {}), (variants[0] as Dictionary).get("layers", []), true)
	return animation if animation and _moves(animation) else null


func _hold_still_pose(key: String) -> void:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	if not _still_cache.has(key):
		var variants: Array = _scope().get("anims", {}).get(IDLE_ANIM, {}).get("variants", [])
		_still_cache[key] = UnitVisual.build_animation(model, skeletons[0] as Skeleton3D, manifest.get("clips", {}), (variants[0] as Dictionary).get("layers", []), false) if not variants.is_empty() else null
	var still: Animation = _still_cache[key]
	if still == null:
		return
	var skeleton := skeletons[0] as Skeleton3D
	for track in still.get_track_count():
		if still.track_get_key_count(track) == 0:
			continue
		var bone := skeleton.find_bone(String(still.track_get_path(track).get_concatenated_subnames()))
		if bone < 0:
			continue
		var value: Variant = still.track_get_key_value(track, 0)
		match still.track_get_type(track):
			Animation.TYPE_POSITION_3D:
				skeleton.set_bone_pose_position(bone, value)
			Animation.TYPE_ROTATION_3D:
				skeleton.set_bone_pose_rotation(bone, value)
			Animation.TYPE_SCALE_3D:
				skeleton.set_bone_pose_scale(bone, value)


static func _moves(animation: Animation) -> bool:
	for track in animation.get_track_count():
		var count := animation.track_get_key_count(track)
		if count < 2:
			continue
		var first: Variant = animation.track_get_key_value(track, 0)
		for index in range(1, count):
			var value: Variant = animation.track_get_key_value(track, index)
			if value is Quaternion and absf((value as Quaternion).dot(first)) < STILL_DOT:
				return true
			if value is Vector3 and (value as Vector3).distance_to(first) > STILL_DISTANCE:
				return true
	return false


func _apply_ghost() -> void:
	if model == null:
		return
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _ghost
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
