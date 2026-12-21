extends Node

const CACHE_DIR := "user://aoe3_cache"
const MANIFEST := "manifest.json"
const SUPPORTED_LAYOUT := 1
const ALPHA_CUTOFF := 0.5
const IMPORTER_EXE := "Importer/3rdAge Importer.exe"
const LOW_DETAIL_PREFIX := "lp_"
const ALPHA_TEST_USAGE := 1

var manifest: Dictionary = {}
var _cutout_checked := {}
var _alpha_tested := {}
const OPAQUE_MATERIAL := "standard"
var error := ""
var _templates: Dictionary = {}
var _animations: Dictionary = {}
var _clip_rests: Dictionary = {}
var _textures: Dictionary = {}
var _mipmapped: Dictionary = {}
var _stand_ins: Dictionary = {}
var needs_clean := false
var _texture_stems: Dictionary = {}
var _units: Dictionary = {}
var _sounds: Dictionary = {}
var _soundsets: Dictionary = {}


func _ready() -> void:
	reload()


func _exit_tree() -> void:
	AoeParticles.reset()
	_forget()


func _forget() -> void:
	for template: Node in _templates.values():
		if template:
			template.free()
	for cached: Dictionary in [_templates, _animations, _clip_rests, _textures, _mipmapped, _stand_ins, _texture_stems,
			_units, _sounds, _soundsets, _cutout_checked, _alpha_tested]:
		cached.clear()


static func importer_path() -> String:
	if not OS.has_feature("template"):
		return ""
	var path := OS.get_executable_path().get_base_dir().path_join(IMPORTER_EXE)
	return path if FileAccess.file_exists(path) else ""


func importer_hint(clean := false) -> String:
	if importer_path() != "":
		return "Press the button below (or run %s%s) to build it from your Age of Empires III install." % [IMPORTER_EXE, " --clean" if clean else ""]
	return "Run the importer first:\n    python importer/main.py%s" % (" --clean" if clean else "")


func reload() -> bool:
	var had_manifest := not manifest.is_empty()
	manifest = {}
	error = ""
	needs_clean = false
	if had_manifest:
		_forget()
	_soundsets.clear()
	var path := cache_path(MANIFEST)
	if not FileAccess.file_exists(path):
		error = "No asset cache found in\n%s\n(user data folder: %s)\n\n%s" % [
			global_cache_dir(), OS.get_user_data_dir(), importer_hint()]
		return false
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		error = "Cannot read %s\n(%s)\n\nClose other programs using it and try again." % [
			ProjectSettings.globalize_path(path), error_string(FileAccess.get_open_error())]
		return false
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		needs_clean = true
		error = "The asset cache manifest is damaged:\n%s\nline %d: %s\n\n%s" % [
			ProjectSettings.globalize_path(path), json.get_error_line(), json.get_error_message(), importer_hint(true)]
		return false
	var data: Dictionary = json.data
	if int(data.get("cache_layout", 0)) != SUPPORTED_LAYOUT:
		needs_clean = true
		error = "The asset cache in %s has layout %s; this build needs %d.\n%s" % [
			global_cache_dir(), str(data.get("cache_layout")), SUPPORTED_LAYOUT, importer_hint(true)]
		return false
	manifest = data
	return true


func is_ready() -> bool:
	return not manifest.is_empty()


func cache_path(relative: String) -> String:
	return CACHE_DIR.path_join(relative)


func global_cache_dir() -> String:
	return ProjectSettings.globalize_path(CACHE_DIR)


func read_json(relative: String) -> Variant:
	var path := cache_path(relative)
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func unit(unit_name: String) -> Dictionary:
	if _units.has(unit_name):
		return _units[unit_name]
	var units: Dictionary = manifest.get("units", {})
	var relative: Variant = units.get(unit_name)
	if relative == null:
		for key: String in units:
			if key.to_lower() == unit_name.to_lower():
				relative = units[key]
	var data: Variant = read_json(relative) if relative is String else null
	_units[unit_name] = data if data is Dictionary else {}
	return _units[unit_name]


func instantiate(relative: String) -> Node3D:
	if not _templates.has(relative):
		_templates[relative] = _load_gltf(relative)
	var template: Node3D = _templates[relative]
	return template.duplicate() as Node3D if template else null


func animation(relative: String) -> Animation:
	if _animations.has(relative):
		return _animations[relative]
	var result: Animation = null
	var rests := {}
	var scene := _load_gltf(relative)
	if scene:
		for player: AnimationPlayer in scene.find_children("*", "AnimationPlayer", true, false):
			var names := player.get_animation_list()
			if names.size() > 0:
				result = player.get_animation(names[0])
				break
		for skeleton: Skeleton3D in scene.find_children("*", "Skeleton3D", true, false):
			for bone in skeleton.get_bone_count():
				rests[skeleton.get_bone_name(bone)] = skeleton.get_bone_rest(bone)
			break
		scene.free()
	_animations[relative] = result
	_clip_rests[relative] = rests
	return result


func clip_rest(relative: String) -> Dictionary:
	if not _clip_rests.has(relative):
		animation(relative)
	return _clip_rests.get(relative, {})


func texture(relative: String) -> Texture2D:
	if _textures.has(relative):
		return _textures[relative]
	var result: Texture2D = null
	var image := Image.load_from_file(cache_path(relative))
	if image:
		image.generate_mipmaps()
		result = ImageTexture.create_from_image(image)
	else:
		push_warning("texture missing from the asset cache: %s" % relative)
	_textures[relative] = result
	return result


func sound(relative: String) -> AudioStream:
	if relative == "":
		return null
	if _sounds.has(relative):
		return _sounds[relative]
	var stream: AudioStream = null
	if FileAccess.file_exists(cache_path(relative)):
		stream = AudioStreamWAV.load_from_file(cache_path(relative))
	if stream == null:
		push_warning("sound missing from the asset cache: %s" % relative)
	_sounds[relative] = stream
	return stream


func soundset(set_name: String) -> Dictionary:
	if _soundsets.is_empty():
		var sets: Dictionary = manifest.get("sounds", {}).get("soundsets", {})
		for key: String in sets:
			_soundsets[key.to_lower()] = sets[key]
	return _soundsets.get(set_name.to_lower(), {})


func impact_set(effect: String, material: String) -> String:
	var sets: Array = manifest.get("sounds", {}).get("impacts", {}).get(effect, {}).get(material, [])
	return str(sets[0]) if not sets.is_empty() else ""


func culture_of(civ: String) -> String:
	if Factions.is_faction(civ):
		return Factions.culture(civ)
	return str(manifest.get("cultures", {}).get(civ.to_lower(), ""))


func generic_set(key: String) -> String:
	return str(manifest.get("sounds", {}).get(key, ""))


func _load_gltf(relative: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
	var status := document.append_from_file(cache_path(relative), state)
	if status != OK:
		push_error("cannot load %s from the asset cache (error %d)" % [relative, status])
		return null
	var scene := document.generate_scene(state) as Node3D
	_convert_importer_meshes(scene)
	_drop_low_detail(scene)
	_prepare_materials(scene)
	return scene


func _drop_low_detail(scene: Node) -> void:
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	var names := {}
	for mesh: Node in meshes:
		names[str(mesh.name).to_lower()] = true
	for mesh: Node in meshes:
		var lowered := str(mesh.name).to_lower()
		if lowered.begins_with(LOW_DETAIL_PREFIX) and names.has(lowered.substr(LOW_DETAIL_PREFIX.length())):
			mesh.get_parent().remove_child(mesh)
			mesh.free()


func _convert_importer_meshes(node: Node) -> void:
	for child in node.get_children():
		_convert_importer_meshes(child)
	if node is ImporterMeshInstance3D:
		var importer := node as ImporterMeshInstance3D
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = importer.name
		mesh_instance.transform = importer.transform
		mesh_instance.mesh = importer.mesh.get_mesh()
		mesh_instance.skin = importer.skin
		mesh_instance.skeleton = importer.skeleton_path
		importer.replace_by(mesh_instance)
		importer.free()


func _prepare_materials(scene: Node) -> void:
	for mesh_instance: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if material == null:
				continue
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			var extras: Variant = material.get_meta("extras", {})
			if material.albedo_texture == null and extras is Dictionary and extras.has("aoe3_texture_missing"):
				material.albedo_texture = _stand_in_texture(str(extras["aoe3_texture_missing"]))
			material.albedo_texture = _with_mipmaps(material.albedo_texture)
			if extras is Dictionary and _is_cutout(extras, material.albedo_texture):
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.alpha_scissor_threshold = ALPHA_CUTOFF
				material.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
				material.cull_mode = BaseMaterial3D.CULL_DISABLED


func _index_textures(folder: String) -> void:
	var listing := DirAccess.open(cache_path(folder))
	if listing == null:
		return
	for file: String in listing.get_files():
		if file.get_extension().to_lower() == "png":
			var stem := file.get_basename().to_lower()
			if not _texture_stems.has(stem):
				_texture_stems[stem] = []
			(_texture_stems[stem] as Array).append(folder.path_join(file))
	for child: String in listing.get_directories():
		_index_textures(folder.path_join(child))


func _stand_in_texture(source: String) -> Texture2D:
	var stem := source.replace("\\", "/").get_file().get_basename().to_lower()
	if stem == "":
		return null
	if _texture_stems.is_empty():
		_index_textures("textures")
	if not _stand_ins.has(stem):
		var folders := source.replace("\\", "/").to_lower().get_base_dir().split("/")
		var found := ""
		var best := -1
		for relative: String in _texture_stems.get(stem, []):
			var shared := 0
			for folder: String in relative.get_base_dir().split("/"):
				if folders.has(folder):
					shared += 1
			if shared > best:
				best = shared
				found = relative
		_stand_ins[stem] = found
	var relative := str(_stand_ins[stem])
	return texture(relative) if relative != "" else null


func _is_cutout(extras: Dictionary, texture: Texture2D) -> bool:
	var flag := str(extras.get("aoe3_alpha", ""))
	if bool(extras.get("aoe3_alphatest", false)):
		return true
	if flag == "transparency" and (str(extras.get("aoe3_material", "")) != OPAQUE_MATERIAL or str(extras.get("aoe3_texture", "")).to_lower().begins_with("art/terrain")):
		return true
	if not str(extras.get("aoe3_texture", "")).to_lower().begins_with("art/terrain") or texture == null:
		return false
	var key := texture.get_instance_id()
	if not _cutout_checked.has(key):
		var image := texture.get_image()
		var transparent := false
		if image and image.detect_alpha() != Image.ALPHA_NONE:
			var probe := image.duplicate() as Image
			if probe.is_compressed():
				probe.decompress()
			probe.resize(32, 32, Image.INTERPOLATE_NEAREST)
			var clear := 0
			for y in 32:
				for x in 32:
					if probe.get_pixel(x, y).a < 0.25:
						clear += 1
			transparent = clear > 32 * 32 / 10
		_cutout_checked[key] = transparent
	return _cutout_checked[key]


func alpha_tested(art_path: String) -> bool:
	if art_path == "":
		return false
	if _alpha_tested.has(art_path):
		return _alpha_tested[art_path]
	var relative := art_path.replace("\\", "/")
	if relative.to_lower().begins_with("art/"):
		relative = relative.substr(4)
	var stem := relative.get_basename() if relative.get_file().contains(".") else relative
	var key := "textures/%s.png" % stem.to_lower()
	var meta: Variant = manifest.get("files", {}).get(key, {}).get("meta", {})
	var usage := int(meta.get("usage", 0)) if meta is Dictionary else 0
	_alpha_tested[art_path] = usage & ALPHA_TEST_USAGE != 0
	return _alpha_tested[art_path]


func _with_mipmaps(source: Texture2D) -> Texture2D:
	if source == null:
		return null
	var key := source.get_instance_id()
	if not _mipmapped.has(key):
		var image := source.get_image()
		if image and not image.has_mipmaps():
			image.generate_mipmaps()
			_mipmapped[key] = ImageTexture.create_from_image(image)
		else:
			_mipmapped[key] = source
	return _mipmapped[key]
