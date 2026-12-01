class_name AoeParticles
extends RefCounted

const WORLD_SCALE := 0.85
const LEAF_WORD := "leaf"
const LEAF_REFERENCE_TEXELS := 128.0
const VISIBILITY := AABB(Vector3(-25.0, -5.0, -25.0), Vector3(50.0, 40.0, 50.0))
const EXTRA_LINGER := 0.5
const FX_DISTANCE := 140.0
const FX_FRUSTUM_MARGIN := 3.0
const MAX_LIVE_EFFECTS := 260
const SURFACE_FALLBACKS := {"terraindirt": "terraingrass", "terrainsand": "terraindirt", "terrainsnow": "terraingrass",
	"terrainstone": "terraingrass", "dirt": "terraingrass", "snow": "terraingrass", "wood": "stone", "stone": "terraingrass",
	"flesh": "dirt", "rooftile": "wood"}

static var _data: Dictionary = {}
static var _loaded := false
static var _templates: Dictionary = {}
static var cull_offscreen := true
static var live_effects := 0
static var _random := RandomNumberGenerator.new()


static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		var relative := str(AssetCache.manifest.get("effects", {}).get("file", ""))
		if relative != "" and FileAccess.file_exists(AssetCache.cache_path(relative)):
			var parsed: Variant = AssetCache.read_json(relative)
			_data = parsed if parsed is Dictionary else {}
	return _data


static func reset() -> void:
	_loaded = false
	_data = {}
	for template: Variant in _templates.values():
		if template is Node and is_instance_valid(template):
			(template as Node).free()
	_templates.clear()


static func fire_sets() -> Array:
	return data().get("fires", [])


static func attach_loop(parent: Node3D, set_key: String) -> int:
	var found: Dictionary = data().get("sets", {}).get(set_key.to_lower(), {})
	var count := 0
	for item: Dictionary in found.get("particles", []):
		var key := str(item["particle"])
		var definition: Dictionary = data().get("particles", {}).get(key, {})
		if definition.is_empty():
			continue
		if not _templates.has(key):
			_templates[key] = _build(definition)
		var template: GPUParticles3D = _templates[key]
		if template == null:
			continue
		var emitter := template.duplicate() as GPUParticles3D
		emitter.one_shot = false
		emitter.explosiveness = 0.0
		emitter.local_coords = false
		parent.add_child(emitter)
		emitter.emitting = true
		count += 1
	return count


static func attach_file_loop(parent: Node3D, file: String) -> int:
	var key := str(data().get("attachments", {}).get(file.to_lower(), ""))
	return attach_loop(parent, key) if key != "" else 0


static func has_set(set_name: String) -> bool:
	return data().get("sets", {}).has(set_name.to_lower())


static func play_set(scene: Node, set_name: String, where: Transform3D, linger := -1.0, bone_lookup := Callable()) -> bool:
	var found: Dictionary = data().get("sets", {}).get(set_name.to_lower(), {})
	if scene == null or found.is_empty():
		return false
	var played := false
	for item: Dictionary in found.get("particles", []):
		var at := where
		var bone := str(item.get("bone", ""))
		if bone != "" and bone_lookup.is_valid():
			var placed: Variant = bone_lookup.call(bone)
			if placed is Transform3D:
				at = placed
		played = _spawn(scene, str(item["particle"]), at, linger) or played
	return played


static func play_attachment(scene: Node, file: String, where: Transform3D, linger := -1.0) -> bool:
	var key := str(data().get("attachments", {}).get(file.to_lower(), ""))
	return key != "" and play_set(scene, key, where, linger)


static func play_impact(scene: Node, impact: String, point: Vector3, surface: String) -> bool:
	var surfaces: Dictionary = data().get("impacts", {}).get(impact.to_lower(), {})
	if surfaces.is_empty():
		return false
	var key := surface
	var guard := 0
	while not surfaces.has(key) and guard < 6:
		key = str(SURFACE_FALLBACKS.get(key, "terraingrass"))
		guard += 1
	var entries: Array = surfaces.get(key, [])
	if entries.is_empty():
		return false
	var entry := _weighted(entries)
	var where := Transform3D(Basis.IDENTITY, point)
	var played := false
	for set_name: String in entry.get("sets", []) + entry.get("secondary", []):
		played = play_set(scene, set_name, where) or played
	for sound: String in entry.get("sounds", []):
		Sfx.play_at(sound, point + Vector3.UP * 0.5)
	return played


static func play_anim_attachments(scene: Node, scope: Dictionary, anim_name: String, where: Transform3D, linger: float) -> bool:
	var definition: Dictionary = scope.get("anims", {}).get(anim_name, {})
	var names: Array[String] = []
	for spec: Dictionary in definition.get("attach", []):
		names.append(str(spec.get("attachment", "")))
	for variant: Dictionary in definition.get("variants", []):
		for spec: Dictionary in variant.get("attach", []):
			names.append(str(spec.get("attachment", "")))
	var played := false
	var seen := {}
	for attachment_name: String in names:
		if seen.has(attachment_name):
			continue
		seen[attachment_name] = true
		var attachment: Dictionary = scope.get("attachments", {}).get(attachment_name, {})
		for component: Dictionary in attachment.get("components", {}).values():
			for variant: Dictionary in component.get("variants", []):
				for asset: Dictionary in variant.get("assets", []):
					if str(asset.get("type", "")).to_lower() != "particlesystem":
						continue
					for file: String in asset.get("files", []):
						played = play_attachment(scene, file, where, linger) or played
	return played


static func _weighted(entries: Array) -> Dictionary:
	var total := 0.0
	for entry: Dictionary in entries:
		total += maxf(float(entry.get("weight", 1.0)), 0.0)
	var roll := _random.randf() * total
	for entry: Dictionary in entries:
		roll -= maxf(float(entry.get("weight", 1.0)), 0.0)
		if roll <= 0.0:
			return entry
	return entries[0]


static func _spawn(scene: Node, key: String, where: Transform3D, linger: float) -> bool:
	var definition: Dictionary = data().get("particles", {}).get(key, {})
	if definition.is_empty():
		return false
	if FogOfWar.hides(where.origin):
		return true
	if cull_offscreen and not seen(scene, where.origin):
		return true
	if live_effects >= MAX_LIVE_EFFECTS:
		return true
	if not _templates.has(key):
		_templates[key] = _build(definition)
	var template: GPUParticles3D = _templates[key]
	if template == null:
		return false
	var emitter := template.duplicate() as GPUParticles3D
	scene.add_child(emitter)
	emitter.global_transform = where
	var dormancy := maxf(float(definition.get("dormancy", 0.0)), 0.0)
	var life := emitter.lifetime * (1.0 + clampf(float(definition.get("life_var", 0.0)), 0.0, 1.0))
	var emitting_for := linger if linger > 0.0 else (life if bool(definition.get("loop", false)) else 0.0)
	if dormancy > 0.0:
		emitter.emitting = false
		scene.get_tree().create_timer(dormancy, false).timeout.connect(emitter.restart)
	else:
		emitter.restart()
	if emitting_for > 0.0 and not emitter.one_shot:
		scene.get_tree().create_timer(dormancy + emitting_for, false).timeout.connect(func() -> void:
			if is_instance_valid(emitter):
				emitter.emitting = false)
	var total := dormancy + maxf(emitting_for, float(definition.get("emission_time", 0.0))) + life + EXTRA_LINGER
	live_effects += 1
	emitter.tree_exited.connect(func() -> void: live_effects -= 1)
	scene.get_tree().create_timer(total, false).timeout.connect(emitter.queue_free)
	return true


static func seen(scene: Node, point: Vector3) -> bool:
	var camera := scene.get_viewport().get_camera_3d() if scene and scene.is_inside_tree() else null
	if camera == null:
		return true
	if camera.global_position.distance_to(point) > FX_DISTANCE:
		return false
	return camera.is_position_in_frustum(point) or camera.is_position_in_frustum(point + Vector3.UP * FX_FRUSTUM_MARGIN)


static func _build(p: Dictionary) -> GPUParticles3D:
	var textures: Array = p.get("textures", [])
	if textures.is_empty():
		return null
	var texture := AssetCache.texture(str(textures[_random.randi() % textures.size()]))
	if texture == null:
		return null
	var node := GPUParticles3D.new()
	var life := maxf(float(p.get("life", 1.0)), 0.05)
	node.lifetime = life
	node.local_coords = bool(p.get("tied", false))
	node.visibility_aabb = VISIBILITY
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cap := maxi(int(p.get("max_particles", 1)), 1)
	var rate := maxf(float(p.get("rate", 0.0)), 0.0)
	var emission_time := maxf(float(p.get("emission_time", 0.0)), 0.0)
	if bool(p.get("loop", false)):
		node.amount = clampi(roundi(rate * life), 1, cap)
	else:
		var emitted := rate * emission_time
		node.amount = clampi(roundi(emitted) if emitted >= 1.0 else cap, 1, cap)
		node.one_shot = true
		node.explosiveness = clampf(1.0 - emission_time / life, 0.0, 1.0)
	node.emitting = false
	var process := ParticleProcessMaterial.new()
	var radius: Array = p.get("radius", [0.0, 0.0, 0.0])
	var extents := Vector3(float(radius[0]), float(radius[1]), float(radius[2])) * WORLD_SCALE
	if int(p.get("shape", -1)) == 2 and extents.x > 0.001:
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		process.emission_sphere_radius = extents.x
	elif extents.length() > 0.001:
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		process.emission_box_extents = extents
	process.emission_shape_offset = Vector3(0.0, float(p.get("center_height", 0.0)) * WORLD_SCALE, 0.0)
	process.direction = Vector3.UP
	process.spread = clampf(absf(float(p.get("off_axis", 0.0))) + absf(float(p.get("off_axis_spread", 0.0))) * 0.5, 0.0, 180.0)
	var velocity := float(p.get("velocity", 0.0)) * WORLD_SCALE
	var velocity_var := clampf(float(p.get("velocity_var", 0.0)), 0.0, 1.0)
	process.initial_velocity_min = velocity * (1.0 - velocity_var)
	process.initial_velocity_max = velocity * (1.0 + velocity_var)
	process.gravity = Vector3(0.0, -float(p.get("gravity", 0.0)) * WORLD_SCALE, 0.0)
	process.linear_accel_min = float(p.get("acceleration", 0.0)) * WORLD_SCALE
	process.linear_accel_max = process.linear_accel_min
	var speeds: Array = p.get("speed_stages", [])
	if speeds.size() >= 2:
		var first := float((speeds[0] as Dictionary).get("value", 1.0))
		var last := float((speeds[speeds.size() - 1] as Dictionary).get("value", 1.0))
		if last < first and first > 0.0:
			process.damping_min = velocity * (first - last) / first / life
			process.damping_max = process.damping_min
	var spin: Array = p.get("spin", [0.0, 0.0])
	var spin_max := absf(float(spin[1]))
	if spin_max > 0.0:
		process.angular_velocity_min = -spin_max
		process.angular_velocity_max = spin_max
	if bool(p.get("random_orientation", false)):
		process.angle_min = 0.0
		process.angle_max = 360.0
	var base := float(p.get("scale", 1.0)) * WORLD_SCALE
	if str(textures[0]).to_lower().contains(LEAF_WORD):
		base *= texture.get_width() / LEAF_REFERENCE_TEXELS
	var scale_var := clampf(float(p.get("scale_var", 0.0)), 0.0, 1.0)
	process.scale_min = base * (1.0 - scale_var)
	process.scale_max = base * (1.0 + scale_var)
	var scale_curve := _curve(p.get("scale_stages", []))
	if scale_curve:
		var curve_texture := CurveTexture.new()
		curve_texture.curve = scale_curve
		process.scale_curve = curve_texture
	var ramp := GradientTexture1D.new()
	ramp.gradient = _gradient(p)
	process.color_ramp = ramp
	process.lifetime_randomness = clampf(float(p.get("life_var", 0.0)), 0.0, 1.0)
	var frames := int(p.get("frames", 0))
	var frame_size: Array = p.get("frame_size", [0, 0])
	var columns := 1
	var rows := 1
	if frames > 1 and int(frame_size[0]) > 0 and int(frame_size[1]) > 0:
		columns = maxi(1, texture.get_width() / int(frame_size[0]))
		rows = maxi(1, ceili(float(frames) / columns))
		var fps := float(p.get("frame_rate", 0.0))
		var speed := life * fps / frames if fps > 0.0 else 1.0
		process.anim_speed_min = speed
		process.anim_speed_max = speed
	var orient := bool(p.get("orient_by_motion", false))
	if orient:
		process.particle_flag_align_y = true
	node.process_material = process
	var flat := int(p.get("appearance", 0)) == 2
	var mesh: PrimitiveMesh = null
	if flat:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		plane.orientation = PlaneMesh.FACE_Y
		mesh = plane
	else:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		mesh = quad
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if bool(p.get("additive", false)) else BaseMaterial3D.BLEND_MODE_MIX
	material.disable_fog = bool(p.get("additive", false))
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if not flat:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if orient and columns * rows == 1 else BaseMaterial3D.BILLBOARD_PARTICLES
		material.billboard_keep_scale = true
	if columns * rows > 1:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.particles_anim_h_frames = columns
		material.particles_anim_v_frames = rows
		material.particles_anim_loop = true
	mesh.material = material
	node.draw_pass_1 = mesh
	return node


static func _timeline(stages: Array) -> Array:
	var points: Array = []
	var time := 0.0
	for index in stages.size():
		var stage: Dictionary = stages[index]
		points.append([time, float(stage.get("value", stage.get("color", 0.0)))])
		time += maxf(float(stage.get("hold", 0.0)), 0.0)
		if float(stage.get("hold", 0.0)) > 0.0 and index < stages.size() - 1:
			points.append([time, float(stage.get("value", stage.get("color", 0.0)))])
		time += maxf(float(stage.get("fade", 0.0)), 0.0)
	if points.is_empty():
		return points
	var total := time if time > 0.0 else float(maxi(points.size() - 1, 1))
	for index in points.size():
		points[index][0] = clampf(points[index][0] / total if time > 0.0 else float(index) / total, 0.0, 1.0)
	return points


static func _curve(stages: Array) -> Curve:
	if stages.size() < 2:
		return null
	var points := _timeline(stages)
	var curve := Curve.new()
	var highest := 1.0
	for point: Array in points:
		highest = maxf(highest, float(point[1]))
	curve.max_value = highest
	for point: Array in points:
		curve.add_point(Vector2(float(point[0]), maxf(float(point[1]), 0.0)))
	return curve


static func _color_of(value: int) -> Color:
	return Color8((value >> 16) & 255, (value >> 8) & 255, value & 255)


static func _sample(points: Array, at: float, fallback: float) -> float:
	if points.is_empty():
		return fallback
	if at <= float(points[0][0]):
		return float(points[0][1])
	for index in range(1, points.size()):
		if at <= float(points[index][0]):
			var start: Array = points[index - 1]
			var finish: Array = points[index]
			var span := float(finish[0]) - float(start[0])
			var weight := (at - float(start[0])) / span if span > 0.0 else 1.0
			return lerpf(float(start[1]), float(finish[1]), weight)
	return float(points[points.size() - 1][1])


static func _gradient(p: Dictionary) -> Gradient:
	var opacity_points := _timeline(p.get("opacity_stages", []))
	var color_stages: Array = p.get("color_stages", [])
	var color_points: Array = []
	var time := 0.0
	var colors: Array[Color] = []
	for stage: Dictionary in color_stages:
		color_points.append(time)
		colors.append(_color_of(int(stage.get("color", 16777215))))
		time += maxf(float(stage.get("hold", 0.0)), 0.0) + maxf(float(stage.get("fade", 0.0)), 0.0)
	for index in color_points.size():
		color_points[index] = clampf(color_points[index] / time if time > 0.0 else float(index) / maxf(color_points.size() - 1, 1.0), 0.0, 1.0)
	var offsets: Array[float] = [0.0, 1.0]
	for point: Array in opacity_points:
		offsets.append(float(point[0]))
	for offset: float in color_points:
		offsets.append(offset)
	offsets.sort()
	var gradient := Gradient.new()
	var base_opacity := clampf(float(p.get("opacity", 1.0)), 0.0, 1.0)
	if bool(p.get("additive", false)) and not opacity_points.is_empty():
		base_opacity = 1.0
	var tint := _color_of(int(p.get("emissive", 16777215)))
	var offsets_done: Array[float] = []
	var colors_out: PackedColorArray = PackedColorArray()
	var offsets_out: PackedFloat32Array = PackedFloat32Array()
	for offset: float in offsets:
		if not offsets_done.is_empty() and absf(offsets_done[offsets_done.size() - 1] - offset) < 0.0005:
			continue
		offsets_done.append(offset)
		var color := tint
		if not colors.is_empty():
			color = colors[0]
			for index in range(1, colors.size()):
				if offset >= color_points[index]:
					color = colors[index]
				elif offset > color_points[index - 1]:
					var span: float = color_points[index] - color_points[index - 1]
					color = colors[index - 1].lerp(colors[index], (offset - color_points[index - 1]) / span if span > 0.0 else 1.0)
					break
		color.a = clampf(_sample(opacity_points, offset, 1.0) * base_opacity, 0.0, 1.0)
		offsets_out.append(offset)
		colors_out.append(color)
	gradient.offsets = offsets_out
	gradient.colors = colors_out
	return gradient
