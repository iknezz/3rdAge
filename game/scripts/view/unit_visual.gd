class_name UnitVisual
extends Node3D

const ROOT_GRIP_REACH := 0.5
const BIPED_ROOTS := ["bip01", "bip01 root"]
const LOCO_BLEND := &"parameters/loco/blend_position"
const LOCO_STRIDE := &"parameters/loco_speed/scale"
const AIM_BLEND := &"parameters/aim/blend_amount"
const WORK_BLEND := &"parameters/work/blend_amount"
const LOCO_SEND_STEP := 0.01
const AIM_IDLE_WEIGHT := 0.001
const UNIT_DISTANCE := 300.0
const DROPPED_TRACK_EPSILON := 0.001
const LOCOMOTION := {
	"idle": ["Idle", "Volley_standing_idle", "Defend_idle", "CombatIdle"],
	"walk": ["Walk", "Volley_walk", "Jog"],
	"run": ["Run", "Volley_run", "Jog", "Walk"],
}
const STANCES := {"charge": {"idle": ["Charge_idle"], "walk": ["Charge_walk", "Charge_jog"], "run": ["Charge_run", "Charge_jog"]}}
const HEAD_BONES := ["Bip01 Head", "HEAD", "Head"]
const UPPER_BODY_BONES := ["Bip01 Spine", "SPINE", "Spine"]
const MUZZLE_BONES := ["Bip01 Prop1", "Bip01 R Hand"]
const MUZZLE_FORWARD := 0.9
const HIT_REACTION := "Recoil"
const CHEER := "Cheer"
const DEATH_MELEE := "Death_by_melee"
const DEATH_RANGED := "Death_by_range"
const DEATH := "Death"
const KNOCKOUT := "Knockout"
const KNOCKOUT_IDLE := "KnockoutIdle"
const RECOVER := "Recover"
const COMBAT_IDLE := "CombatIdle"
const DEPLOYED_IDLE := "Bombard_ranged_idle"
const PARTICLE_TAG := "particles"
const BONE_PREFIXES := ["bip01 ", "bone_", "bone "]
const FIRE_START := 0.75
const IMPACT_WORD := "impact"
const DAMAGED_WORD := "damaged"
const FLAME_WORD := "/fire_"
const SMOKE_WORD := "smoke"
const MUSKET_SET := "musketshot"
const GUN_WEAPONS := ["Musket", "Rifle", "Pistol"]
const DEATH_EFFECT_SECONDS := 5.0
const DEPLOYED_KEY := "deployed_idle"
const AIM_POSE_RANGED := "ready_ranged"
const BOW_RELOAD := "bow_reload"
const AIM_BLEND_SPEED := 6.0
const READY_FIRE_DELAY := 0.06
const UPPER_FADE := 0.15
const FULL_FADE := 0.15
const FULL_ACTION_HEAD_FOLLOW := 0.3
const READY_WEAPON_PUSH := 0.25
const STOWED_WEAPON_PUSH := 0.25
const PUSH_SPEED := 6.0
const MUZZLE_CLEARANCE := 0.05
const LIBRARY := "aoe3"
const FALLBACK_HEAD_HEIGHT := 1.6
const HIT_REACTION_COOLDOWN := 0.8
const TEAM_SHADER := preload("res://shaders/team_color.gdshader")
const TEAM_CUTOUT_SHADER := preload("res://shaders/team_color_cutout.gdshader")
const TEAM_TWO_SIDED_SHADER := preload("res://shaders/team_color_two_sided.gdshader")

static var _team_materials: Dictionary = {}
static var _team_textures: Dictionary = {}

var manifest: Dictionary = {}
var model: Node3D = null
var skeleton: Skeleton3D = null
var tree: AnimationTree = null
var head_bone := -1
var head_hider: HeadHider = null
var fires_gun := true
var shoots_arrows := false
var locomotion_names: Dictionary = {}
var player := GameConfig.LOCAL_PLAYER
var _selectors: Dictionary = {}
var submodel := ""
var _ring: MeshInstance3D = null
var _stance := ""
var _anim_clock := 0.0
var _anim_frame := 0
var _anim_phase := 0
const ANIM_NEAR := 25.0
static var shot_effects := true
const ANIM_FAR := 150.0
const ANIM_MID_STEP := 3
const ANIM_FAR_STEP := 5
const ANIM_HIDDEN_STEP := 6
const ANIM_STEP_REFRESH := 8
const ANIM_CROWD := 200
const ANIM_NEAR_CROWD := 12.0
const ANIM_NEAR_CROWD_STEP := 2
var _anim_step_now := 1
var _attach_parents: Dictionary = {}
var _travel_shown := -1
var _spare_simulators: Dictionary = {}
const FRUSTUM_LIFT := 1.0
var _stances_ready: Dictionary = {}
var ring_hidden := false
var _aura_nodes: Array[Node3D] = []
const EFFECT_TEXTURES := "art/effects/"
const AURA_WORD := "aura"
const AURA_LIFT := 0.04
const EMBLEM_BRIGHTNESS := 2.6
const EMBLEM_OPACITY := 0.9
const SCALE_BONES := ["Bip01 L Calf", "Bip01 L Foot", "Bip01 R Calf", "Bip01 R Foot"]
const RIG_SCALE_TOLERANCE := 0.04
var _aura_grounds: Array[Array] = []
var _ring_wanted := false
var _library := AnimationLibrary.new()
var health := 1.0
var _fires: Array[Node] = []
static var _impact_cache: Dictionary = {}
var _root: AnimationNodeBlendTree = null
var _blend: AnimationNodeBlendSpace1D = null
var _variants: Dictionary = {}
var _attachments: Dictionary = {}
var _synced: Array[Dictionary] = []
var _attach_models: Dictionary = {}
var _ranged_keys: Array = []
var _stowed_keys: Array = []
var _first_person := false
var _own_view_hidden: Array[VisualInstance3D] = []
var _own_view_layers: Array[int] = []
var _ready_push := 0.0
var _anim_attach: Dictionary = {}
var _body_keys: Array[String] = []
var _loco_keys: Dictionary = {}
var _ready_keys: Dictionary = {}
var _ready_clips: Dictionary = {}
var _bow_cycle: Array = []
var _ready_reference: Dictionary = {}
var _action_keys: Array = []
var _state_keys: Array = []
var _shown: Array = [null]
var _life := "alive"
var _loco_sent := -1.0
var _stride_sent := -1.0
var _aim_sent := -1.0
var _work_sent := -1.0
var _loco_state := "idle"
var _walk_speed := 3.8
var _run_speed := 5.5
var aim_offset: AimOffset = null
var sounds: UnitSounds = null
var _aim_target := 0.0
var _aim_amount := 0.0
var _aim_rotation := Quaternion.IDENTITY
var _aim_ranged := true
var _work_anim := ""
var _work_target := 0.0
var _work_amount := 0.0
var _work_keys: Array = []
var _upper_key := ""
var _upper_clock := 0.0
var _upper_speed := 1.0
var _upper_weight := 0.0
var _full_weight := 0.0
var _head_anchor := Vector3.ZERO
var _attach_timer := 0.0
var _hit_cooldown := 0.0
var _random := RandomNumberGenerator.new()
var _travel: Node3D = null
var _travel_player: AnimationPlayer = null
const TRAVEL_FADE := 0.2
const SLOW_WALK_POINT := 0.3
const MIN_STRIDE_SCALE := 0.3
const STILL_SPEED := 0.05
const ROOT_BONE := "master"


func build(unit_name: String, selectors: Dictionary, owner_player := GameConfig.LOCAL_PLAYER) -> bool:
	player = owner_player
	manifest = AssetCache.unit(unit_name)
	if manifest.is_empty():
		push_error("unit %s is not in the asset cache" % unit_name)
		return false
	_selectors = Variants.selectors_for(Factions.resolve(selectors, unit_name, hash(unit_name) & 0x7fffffff))
	Variants.seed_random(_random)
	Variants.choose_variation(manifest.get("body", []), _selectors, _random)
	var variant := pick_variant(manifest.get("body", []))
	if variant.has("submodel"):
		submodel = variant["submodel"]
		var scope: Dictionary = manifest.get("submodels", {}).get(submodel, {})
		manifest = manifest.duplicate()
		manifest["anims"] = scope.get("anims", {})
		manifest["attachments"] = scope.get("attachments", {})
		variant = pick_variant(scope.get("body", []))
	sounds = UnitSounds.new()
	sounds.name = "Sounds"
	add_child(sounds)
	sounds.set_process(false)
	sounds.setup(self, manifest, _selectors)
	var models: Dictionary = manifest.get("models", {})
	if variant.is_empty() or variant.get("models", []).is_empty() or not models.has(variant["models"][0]):
		push_error("unit %s has no usable body model" % unit_name)
		return false
	model = AssetCache.instantiate(models[variant["models"][0]]["gltf"])
	if model == null:
		return false
	model.name = "Model"
	model.scale = Vector3.ONE * GameConfig.AOE3_UNIT_SCALE
	model.rotation.y = PI
	add_child(model)
	apply_team_color(model, player)
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	if skeleton == null:
		return true
	head_bone = _first_bone(HEAD_BONES)
	if head_bone >= 0:
		head_hider = HeadHider.new()
		head_hider.bone = head_bone
		head_hider.active = false
		skeleton.add_child(head_hider)
	var upper_root := _first_bone(UPPER_BODY_BONES)
	if upper_root >= 0:
		aim_offset = AimOffset.new()
		aim_offset.bone = upper_root
		aim_offset.reference = skeleton.get_bone_parent(upper_root)
		skeleton.add_child(aim_offset)
	for spec: Dictionary in variant.get("attach", []):
		_body_keys.append_array(_attach(spec))
	_choose_locomotion()
	for state: String in locomotion_names.keys():
		var anim_name: String = locomotion_names[state]
		_loco_keys[state] = _attach_for(anim_name)
		var animation := compose(anim_name, true)
		if animation:
			_library.add_animation(state, animation)
		else:
			locomotion_names.erase(state)
	_build_travel()
	return true


func _build_travel() -> void:
	var anims: Dictionary = manifest.get("anims", {})
	var idle_name := str(locomotion_names.get("idle", ""))
	var parts: Array = anims.get(idle_name, {}).get("components", [])
	var body_part := str(manifest.get("body_component", ""))
	if parts.is_empty() or body_part == "" or parts.has(body_part):
		return
	var listed: Dictionary = manifest.get("anim_models", {})
	var variants: Array = listed.get(idle_name, [])
	if variants.is_empty():
		for other: String in listed:
			if anims.get(other, {}).get("components", []) == parts:
				variants = listed[other]
				break
	if variants.is_empty():
		return
	var chosen := pick_variant(variants)
	var files: Array = chosen.get("models", [])
	var info: Dictionary = manifest.get("models", {}).get(files[0], {}) if not files.is_empty() else {}
	var made := AssetCache.instantiate(info.get("gltf", "")) if not info.is_empty() else null
	if made == null:
		return
	var found := made.find_children("*", "Skeleton3D", true, false)
	var library := AnimationLibrary.new()
	if not found.is_empty():
		for state: String in locomotion_names:
			var definition: Dictionary = anims.get(locomotion_names[state], {})
			var clips: Array = definition.get("variants", [])
			if clips.is_empty() or definition.get("components", []) != parts:
				continue
			var clip := build_animation(made, found[0] as Skeleton3D, manifest.get("clips", {}), _heaviest(clips).get("layers", []), true)
			if clip:
				library.add_animation(state, clip)
	if not library.has_animation("idle"):
		made.free()
		return
	made.name = "Travel"
	made.scale = model.scale
	made.rotation = model.rotation
	add_child(made)
	apply_team_color(made, player)
	_travel = made
	_travel_player = AnimationPlayer.new()
	_travel_player.name = "Animator"
	made.add_child(_travel_player)
	_travel_player.root_node = NodePath("..")
	_travel_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_travel_player.add_animation_library("", library)
	for spec: Dictionary in chosen.get("attach", []):
		_body_keys.append_array(_attach(spec, found[0] as Skeleton3D, manifest.get("attachments", {}), "travel>"))
	_show_travel(true)


func _show_travel(on: bool) -> void:
	if _travel == null:
		return
	if _travel_shown != int(on):
		_travel_shown = int(on)
		_travel.visible = on
		model.visible = not on
	if not on:
		return
	var state := _loco_state if _travel_player.has_animation(_loco_state) else "idle"
	if _travel_player.current_animation != state:
		_travel_player.play(state, TRAVEL_FADE)


func is_travelling() -> bool:
	return _travel != null and _travel.visible


func prepare_combat(combat: Combat) -> void:
	if combat.ranged:
		fires_gun = GUN_WEAPONS.has(Attack.weapon_name(manifest, combat.ranged))
		shoots_arrows = combat.ranged.fires_arrows()
	var names: Array[String] = [HIT_REACTION, CHEER, DEATH_MELEE, DEATH_RANGED, DEATH, KNOCKOUT, KNOCKOUT_IDLE, RECOVER, COMBAT_IDLE]
	for attack: Attack in [combat.ranged, combat.melee, combat.siege]:
		if attack:
			names.append(attack.anim)
			names.append(attack.reload_anim)
	for anim_name in names:
		if anim_name != "":
			_register(anim_name)
	if combat.ranged and _variants.has(combat.ranged.anim):
		var source: String = _variants[combat.ranged.anim][0]
		var length := _library.get_animation(source).length
		var release := length * combat.ranged.hit_time
		_library.add_animation(AIM_POSE_RANGED, _make_pose(source, maxf(0.0, release - READY_FIRE_DELAY) if shoots_arrows else release))
		_add_ready("ranged", AIM_POSE_RANGED, _anim_attach.get(combat.ranged.anim, []))
		if shoots_arrows and combat.ranged.reload_anim == "":
			_bow_cycle = [source, release, _anim_attach.get(combat.ranged.anim, [])]
	if _variants.has(COMBAT_IDLE):
		_add_ready("melee", _variants[COMBAT_IDLE][0], _anim_attach.get(COMBAT_IDLE, []))
	_find_weapon_keys(combat)


func _find_weapon_keys(combat: Combat) -> void:
	if combat.ranged == null:
		return
	_ranged_keys = _anim_attach.get(combat.ranged.anim, []).duplicate()
	var ranged_names := _ranged_keys.map(func(key: String) -> String: return key.get_slice("|", 0))
	var melee_anims: Array = [COMBAT_IDLE]
	if combat.melee:
		melee_anims.append(combat.melee.anim)
	for anim_name: String in melee_anims:
		for key: String in _anim_attach.get(anim_name, []):
			if ranged_names.has(key.get_slice("|", 0)) and not _ranged_keys.has(key) and not _stowed_keys.has(key):
				_stowed_keys.append(key)
	for key: String in _stowed_keys:
		for entry: Array in _attach_models.get(key, []):
			_hide_in_own_view(entry[0] as Node)


func finish(walk_speed: float, run_speed: float) -> void:
	_walk_speed = walk_speed
	_run_speed = run_speed
	for anim_name: String in GameConfig.WORK_ANIMS:
		if manifest.get("anims", {}).has(anim_name):
			_register(anim_name, true)
	_build_tree()
	configure_locomotion(walk_speed, run_speed)
	_refresh_attachments()
	_watch_skeletons(self)


func prepare_artillery() -> void:
	for anim_name: String in ["Limber", "Unlimber"]:
		if manifest.get("anims", {}).has(anim_name):
			_register(anim_name)
	var deployed := compose(DEPLOYED_IDLE, true)
	if deployed:
		_library.add_animation(DEPLOYED_KEY, deployed)


func has_action(anim_name: String) -> bool:
	return _variants.has(anim_name)


func set_stance(stance: String) -> void:
	if stance == _stance or _blend == null:
		return
	_stance = stance
	if stance != "" and not _stances_ready.has(stance):
		_stances_ready[stance] = true
		var lowered := {}
		for key: String in manifest.get("anims", {}):
			lowered[key.to_lower()] = key
		var clips: Dictionary = STANCES.get(stance, {})
		for state: String in clips:
			for candidate: String in clips[state]:
				if lowered.has(candidate.to_lower()):
					var animation := compose(lowered[candidate.to_lower()], true)
					if animation:
						_library.add_animation("%s_%s" % [stance, state], animation)
						break
	for index in _blend.get_blend_point_count():
		var node := _blend.get_blend_point_node(index) as AnimationNodeAnimation
		if node == null:
			continue
		var key := String(node.animation).get_file()
		for known: String in STANCES:
			key = key.trim_prefix(known + "_")
		if key == DEPLOYED_KEY:
			continue
		var wanted := "%s_%s" % [stance, key] if stance != "" else key
		node.animation = "%s/%s" % [LIBRARY, wanted if _library.has_animation(wanted) else key]


func set_deployed(on: bool) -> void:
	if _blend == null or not _library.has_animation(DEPLOYED_KEY):
		return
	for index in _blend.get_blend_point_count():
		var node := _blend.get_blend_point_node(index) as AnimationNodeAnimation
		if node and (String(node.animation).ends_with("/idle") or String(node.animation).ends_with("/" + DEPLOYED_KEY)):
			node.animation = "%s/%s" % [LIBRARY, DEPLOYED_KEY if on else "idle"]


func set_work(anim_name: String) -> void:
	if anim_name == _work_anim:
		return
	_work_anim = anim_name
	if anim_name == "" or not _variants.has(anim_name) or tree == null:
		_work_target = 0.0
		sounds.set_loop("", "", 0.0)
		return
	var names: Array = _variants[anim_name]
	var key: String = names[_random.randi() % names.size()]
	(_root.get_node("work_clip") as AnimationNodeAnimation).animation = "%s/%s" % [LIBRARY, key]
	_work_target = 1.0
	_work_keys = _anim_attach.get(anim_name, [])
	sounds.set_loop(anim_name, key, _library.get_animation(key).length)


func is_working() -> bool:
	return _work_target > 0.0


func set_aim(amount: float, rotation: Quaternion, ranged: bool) -> void:
	_aim_target = amount if _ready_clips.has("ranged" if ranged else "melee") else 0.0
	_aim_rotation = rotation
	if ranged != _aim_ranged and tree:
		_aim_ranged = ranged
		_set_aim_clip()
	_aim_ranged = ranged


func pick_variant(variants: Array) -> Dictionary:
	return Variants.pick(variants, _selectors, _random)


static func find_bone(target: Skeleton3D, bone_name: String) -> int:
	if target == null or bone_name == "":
		return -1
	var index := target.find_bone(bone_name)
	if index >= 0:
		return index
	var wanted := bone_name.to_lower()
	for bone in target.get_bone_count():
		if target.get_bone_name(bone).to_lower() == wanted:
			return bone
	for prefix: String in BONE_PREFIXES:
		for bone in target.get_bone_count():
			if target.get_bone_name(bone).to_lower() == prefix + wanted:
				return bone
	return -1


func configure_locomotion(walk_speed: float, run_speed: float) -> void:
	if _blend == null:
		return
	while _blend.get_blend_point_count() > 0:
		_blend.remove_blend_point(0)
	var points := {"idle": 0.0, "walk": walk_speed, "run": run_speed}
	if run_speed <= walk_speed + 0.01:
		points.erase("run")
	for state: String in points:
		if locomotion_names.has(state):
			var node := AnimationNodeAnimation.new()
			node.animation = "%s/%s" % [LIBRARY, state]
			_blend.add_blend_point(node, points[state], -1, StringName(state))
	if locomotion_names.has("walk") and locomotion_names.has("idle") and walk_speed * SLOW_WALK_POINT > STILL_SPEED:
		var slow := AnimationNodeAnimation.new()
		slow.animation = "%s/walk" % LIBRARY
		_blend.add_blend_point(slow, walk_speed * SLOW_WALK_POINT, -1, &"walk_slow")
	_blend.min_space = 0.0
	_blend.max_space = maxf(maxf(walk_speed, run_speed), 0.1)


func set_locomotion_speed(speed: float) -> void:
	if sounds:
		sounds.speed = speed
	if tree and absf(speed - _loco_sent) > LOCO_SEND_STEP:
		_loco_sent = speed
		tree.set(LOCO_BLEND, speed)
		var stride := 1.0 if speed < STILL_SPEED or speed >= _walk_speed else clampf(speed / maxf(_walk_speed, 0.1), MIN_STRIDE_SCALE, 1.0)
		if absf(stride - _stride_sent) > LOCO_SEND_STEP:
			_stride_sent = stride
			tree.set(LOCO_STRIDE, stride)
	if speed < _walk_speed * SLOW_WALK_POINT * 0.5:
		_loco_state = "idle"
	elif speed < (_walk_speed + _run_speed) * 0.5 or not _loco_keys.has("run"):
		_loco_state = "walk"
	else:
		_loco_state = "run"


func locomotion_blend() -> float:
	return float(tree.get("parameters/loco/blend_position")) if tree else -1.0


func action_length(anim_name: String) -> float:
	var names: Array = _variants.get(anim_name, [])
	if names.is_empty():
		return 1.0
	return _library.get_animation(names[0]).length


func ready_lead(attack: Attack) -> float:
	if attack == null or not attack.ranged or not _aim_ranged or _aim_amount < 0.5 or not _ready_clips.has("ranged"):
		return 0.0
	return maxf(0.0, action_length(attack.anim) * attack.hit_time - READY_FIRE_DELAY)


func play_action(anim_name: String, upper_body: bool, duration := -1.0, start := 0.0) -> void:
	if anim_name == BOW_RELOAD and not _variants.has(BOW_RELOAD):
		_make_bow_reload()
	var names: Array = _variants.get(anim_name, [])
	if names.is_empty() or tree == null:
		return
	var key: String = names[0] if start > 0.0 else names[_random.randi() % names.size()]
	var animation := _library.get_animation(key)
	start = clampf(start, 0.0, animation.length * 0.95)
	var remaining := animation.length - start
	var speed := remaining / duration if duration > 0.0 else 1.0
	var prefix := "upper" if upper_body else "full"
	var clip := _root.get_node(prefix + "_clip") as AnimationNodeAnimation
	clip.animation = "%s/%s" % [LIBRARY, key]
	clip.use_custom_timeline = start > 0.0
	clip.start_offset = start
	clip.timeline_length = remaining
	clip.stretch_time_scale = false
	if upper_body:
		_upper_key = key
		_upper_clock = start
		_upper_speed = speed
	sounds.schedule(anim_name, key, start, animation.length, speed)
	_schedule_particles(anim_name, key, start, animation.length, speed)
	tree.set("parameters/%s_speed/scale" % prefix, speed)
	tree.set("parameters/%s/request" % prefix, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	var keys: Array = _anim_attach.get(anim_name, [])
	if not keys.is_empty():
		_action_keys = keys
		_attach_timer = remaining / speed
	_refresh_attachments()


func has_particle_tag(anim_name: String) -> bool:
	for variant: Dictionary in manifest.get("anims", {}).get(anim_name, {}).get("variants", []):
		for tag: Dictionary in variant.get("tags", []):
			if str(tag.get("type", "")).to_lower() == PARTICLE_TAG and AoeParticles.has_set(str(tag.get("particlename", ""))):
				return true
	return false


func bone_transform(bone_name: String) -> Variant:
	if skeleton == null:
		return null
	var bone := find_bone(skeleton, bone_name)
	if bone < 0:
		return null
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone)


func _schedule_particles(anim_name: String, key: String, start: float, length: float, playback_speed: float) -> void:
	var variants: Array = manifest.get("anims", {}).get(anim_name, {}).get("variants", [])
	var index := int(key.get_slice("_", key.get_slice_count("_") - 1))
	if index < 0 or index >= variants.size() or length <= 0.0 or not is_inside_tree():
		return
	for tag: Dictionary in variants[index].get("tags", []):
		if str(tag.get("type", "")).to_lower() != PARTICLE_TAG:
			continue
		var set_name := str(tag.get("particlename", ""))
		var at := float(tag.get("time", 0.0)) * length
		if set_name == "" or at + 0.001 < start or not AoeParticles.has_set(set_name):
			continue
		get_tree().create_timer(maxf((at - start) / maxf(playback_speed, 0.01), 0.0), false).timeout.connect(_emit_particles.bind(set_name))


func _emit_particles(set_name: String) -> void:
	if not is_inside_tree():
		return
	AoeParticles.play_set(get_tree().current_scene, set_name, global_transform, -1.0, bone_transform)


func cancel_upper_action() -> void:
	if tree:
		tree.set("parameters/upper/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func cancel_full_action() -> void:
	if tree:
		tree.set("parameters/full/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func cheer() -> bool:
	if not _variants.has(CHEER) or tree == null or _life != "alive":
		return false
	if tree.get("parameters/full/active") or tree.get("parameters/upper/active"):
		return false
	play_action(CHEER, false)
	return true


func play_hit() -> void:
	if _hit_cooldown > 0.0 or not _variants.has(HIT_REACTION) or tree == null:
		return
	if tree.get("parameters/full/active") or tree.get("parameters/upper/active"):
		return
	_hit_cooldown = HIT_REACTION_COOLDOWN
	play_action(HIT_REACTION, true)


func play_death(damage_type: String) -> void:
	var anim_name := DEATH
	if damage_type.to_lower() == "hand" and _variants.has(DEATH_MELEE):
		anim_name = DEATH_MELEE
	elif _variants.has(DEATH_RANGED):
		anim_name = DEATH_RANGED
	if _swap_to_death_model(anim_name):
		sounds.play("Death")
		if is_inside_tree():
			AoeParticles.play_anim_attachments(get_tree().current_scene, manifest, anim_name, global_transform, DEATH_EFFECT_SECONDS)
		return
	_enter_state("dead", "dead_clip", anim_name)
	sounds.play("Death")
	if is_inside_tree():
		AoeParticles.play_anim_attachments(get_tree().current_scene, manifest, anim_name, global_transform, DEATH_EFFECT_SECONDS)


func _swap_to_death_model(anim_name: String) -> bool:
	if model == null:
		return false
	var made := ObjectVisual.death_model(manifest, manifest, anim_name, {}, _random)
	if made.is_empty() and anim_name != DEATH:
		made = ObjectVisual.death_model(manifest, manifest, DEATH, {}, _random)
	if made.is_empty():
		return false
	var wreck: Node3D = made[0]
	wreck.name = "Wreck"
	wreck.scale = model.scale
	wreck.rotation = model.rotation
	add_child(wreck)
	apply_team_color(wreck, player)
	if _travel:
		_travel.visible = false
		_travel = null
	model.visible = false
	if tree:
		tree.active = false
	var player_node := AnimationPlayer.new()
	wreck.add_child(player_node)
	player_node.root_node = NodePath("..")
	var library := AnimationLibrary.new()
	library.add_animation("death", made[1])
	player_node.add_animation_library("", library)
	player_node.play("death")
	_life = "dead"
	return true


func play_knockout() -> void:
	if not _variants.has(KNOCKOUT_IDLE):
		play_death("Ranged")
		return
	_enter_state("down", "down_idle", KNOCKOUT_IDLE)
	sounds.play("Grunt")
	if _variants.has(KNOCKOUT):
		var key: String = _variants[KNOCKOUT][0]
		(_root.get_node("down_fall") as AnimationNodeAnimation).animation = "%s/%s" % [LIBRARY, key]
		tree.set("parameters/down/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		sounds.schedule(KNOCKOUT, key, 0.0, _library.get_animation(key).length, 1.0)


func play_recover() -> float:
	if not _variants.has(RECOVER):
		play_alive()
		return 0.5
	_enter_state("recover", "recover_clip", RECOVER)
	return action_length(RECOVER)


func play_alive() -> void:
	_life = "alive"
	if tree:
		tree.set("parameters/life/transition_request", "alive")
	_refresh_attachments()


func show_shot(direction: Vector3, end: Vector3, hit_unit: bool) -> void:
	if not shot_effects:
		return
	var scene := get_tree().current_scene
	var muzzle := muzzle_position(direction)
	if shoots_arrows:
		Effects.arrow(scene, muzzle, end, Combat.arrow_flight(muzzle.distance_to(end)), hit_unit)
		return
	var aim := Basis.looking_at(direction, Vector3.UP) if absf(direction.normalized().dot(Vector3.UP)) < 0.99 else Basis.IDENTITY
	if fires_gun and not AoeParticles.play_set(scene, MUSKET_SET, Transform3D(aim, muzzle)):
		Effects.muzzle(scene, muzzle, direction)
	if not AoeParticles.play_impact(scene, "gun", end, "flesh" if hit_unit else "terraingrass"):
		Effects.impact(scene, end, hit_unit)
	Sfx.play_at(AssetCache.impact_set("gun", "flesh" if hit_unit else "terraingrass"), end)
	Sfx.near_miss(AssetCache.generic_set("near_miss"), muzzle, end)


func show_strike(point: Vector3) -> void:
	Sfx.play_at(AssetCache.impact_set("melee", "flesh"), point)


func loco_state() -> String:
	return _loco_state


func is_alive_visual() -> bool:
	return _life == "alive"


func clip_length(clip: String) -> float:
	return _library.get_animation(clip).length if _library.has_animation(clip) else 0.0


func muzzle_position(direction: Vector3) -> Vector3:
	var best := -INF
	var tip := Vector3.ZERO
	for key: String in _ranged_keys:
		var holder := _attachments.get(key) as Node3D
		if holder == null or not holder.visible:
			continue
		for mesh: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			var box := mesh.get_aabb()
			for corner in 8:
				var point := mesh.global_transform * box.get_endpoint(corner)
				if point.dot(direction) > best:
					best = point.dot(direction)
					tip = point
	if best > -INF:
		return tip + direction * MUZZLE_CLEARANCE
	var bone := _first_bone(MUZZLE_BONES)
	if bone >= 0:
		return skeleton.global_transform * _posed_origin(bone) + direction * MUZZLE_FORWARD
	return global_position + Vector3.UP * 1.3 + direction * MUZZLE_FORWARD


func set_ring_hidden(hidden: bool) -> void:
	ring_hidden = hidden
	if _ring:
		_ring.visible = _ring_wanted and not ring_hidden
	_aura_nodes = _aura_nodes.filter(func(node: Node3D) -> bool: return is_instance_valid(node))
	for node in _aura_nodes:
		node.visible = not ring_hidden


static func is_effect_model(root: Node) -> bool:
	for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
			var extras: Variant = material.get_meta("extras", {}) if material else {}
			if extras is Dictionary and str(extras.get("aoe3_texture", "")).to_lower().begins_with(EFFECT_TEXTURES):
				return true
	return false


func set_selected(selected: bool, color: Color) -> void:
	_ring_wanted = selected
	if selected and _ring == null:
		_ring = _make_ring()
	if _ring:
		_ring.visible = selected and not ring_hidden
		(_ring.material_override as StandardMaterial3D).albedo_color = color


func portrait() -> Texture2D:
	var ui: Dictionary = manifest.get("ui", {})
	var relative: String = ui.get("portrait", ui.get("icon", ""))
	return AssetCache.texture(relative) if relative != "" else null


func set_first_person(enabled: bool) -> void:
	if head_hider:
		head_hider.active = enabled
	_first_person = enabled
	for index in _own_view_hidden.size():
		var visual := _own_view_hidden[index]
		if is_instance_valid(visual):
			visual.layers = GameConfig.layer_bit(GameConfig.RENDER_FIRST_PERSON_HIDDEN) if enabled else _own_view_layers[index]


func head_global_position() -> Vector3:
	var owner_node := get_parent() as Node3D
	if skeleton == null or head_bone < 0 or owner_node == null:
		return global_position + Vector3.UP * FALLBACK_HEAD_HEIGHT
	var raw := skeleton.get_bone_global_pose(head_bone).origin
	var hold := _full_weight * (1.0 - FULL_ACTION_HEAD_FOLLOW)
	if hold > 0.0:
		raw = raw.lerp(_head_anchor, hold)
	var head := skeleton.global_transform * (aim_offset.apply_to(raw) if aim_offset else raw)
	var local := owner_node.global_transform.affine_inverse() * head
	return owner_node.get_global_transform_interpolated() * local


func _process(frame_delta: float) -> void:
	_anim_clock += frame_delta
	_anim_frame += 1
	if _anim_frame % ANIM_STEP_REFRESH == _anim_phase % ANIM_STEP_REFRESH or _anim_frame == 1:
		_anim_step_now = _anim_step()
	var step := _anim_step_now
	if step > 1 and _anim_frame % step != _anim_phase % step:
		return
	var delta := _anim_clock
	_anim_clock = 0.0
	_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	_attach_timer = maxf(0.0, _attach_timer - delta)
	_aim_amount = move_toward(_aim_amount, _aim_target if _life == "alive" else 0.0, AIM_BLEND_SPEED * delta)
	var upper_active := tree != null and _upper_key != "" and bool(tree.get("parameters/upper/active"))
	if upper_active:
		_upper_clock += delta * _upper_speed
	_upper_weight = move_toward(_upper_weight, 1.0 if upper_active else 0.0, delta / UPPER_FADE)
	var full_active := tree != null and bool(tree.get("parameters/full/active"))
	_full_weight = move_toward(_full_weight, 1.0 if full_active else 0.0, delta / FULL_FADE)
	if _full_weight <= 0.0 and skeleton and head_bone >= 0:
		_head_anchor = skeleton.get_bone_global_pose(head_bone).origin
	_work_amount = move_toward(_work_amount, _work_target if _life == "alive" else 0.0, AIM_BLEND_SPEED * delta)
	if tree:
		if _aim_amount != _aim_sent:
			_aim_sent = _aim_amount
			tree.set(AIM_BLEND, _aim_amount)
		if _work_amount != _work_sent:
			_work_sent = _work_amount
			tree.set(WORK_BLEND, _work_amount)
		tree.advance(delta)
	if aim_offset:
		_update_aim_offset()
	sounds.advance(delta)
	_refresh_attachments()
	if _travel and _travel.visible:
		_travel_player.advance(delta)
	_push_weapons(delta)
	_ground_auras()


func _ground_auras() -> void:
	for entry: Array in _aura_grounds:
		var node := entry[0] as Node3D
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var low := node.global_transform * (entry[1] as Vector3)
		node.global_position += Vector3.UP * (global_position.y + AURA_LIFT - low.y)


static func _lowest_point(node: Node3D) -> Vector3:
	var inner := node.find_children("*", "Skeleton3D", true, false)
	if inner.is_empty():
		return Vector3.ZERO
	var bones := inner[0] as Skeleton3D
	var frame := _path_transform(node, bones)
	var result := Vector3.ZERO
	for bone in bones.get_bone_count():
		var point := frame * bones.get_bone_global_rest(bone).origin
		if point.length() > result.length():
			result = point
	return result


func _anim_step() -> int:
	var owner_unit := get_parent() as Unit
	if owner_unit and owner_unit.is_hero:
		return 1
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return 1
	if not camera.is_position_in_frustum(global_position + Vector3.UP * FRUSTUM_LIFT):
		return ANIM_HIDDEN_STEP
	var distance := camera.global_position.distance_to(global_position)
	var crowded := get_tree().get_node_count_in_group("units") > ANIM_CROWD
	if distance < (ANIM_NEAR_CROWD if crowded else ANIM_NEAR):
		return 1
	if distance < ANIM_NEAR:
		return ANIM_NEAR_CROWD_STEP
	if distance >= ANIM_FAR:
		return ANIM_FAR_STEP
	return ANIM_MID_STEP + 1 if crowded else ANIM_MID_STEP


func _push_weapons(delta: float) -> void:
	var target := _aim_amount if fires_gun and _aim_ranged and _life == "alive" else 0.0
	_ready_push = move_toward(_ready_push, target, PUSH_SPEED * delta)
	for key: String in _ranged_keys:
		_slide(key, READY_WEAPON_PUSH * _ready_push)
	for key: String in _stowed_keys:
		_push(key, STOWED_WEAPON_PUSH)


func ready_push() -> float:
	return _ready_push


func _slide(key: String, distance: float) -> void:
	var holder := _attachments.get(key) as Node3D
	if holder == null or not holder.visible:
		return
	var scale := maxf(holder.global_basis.get_scale().x, 0.001)
	for entry: Array in _attach_models.get(key, []):
		var base: Transform3D = entry[1]
		var forward: Vector3 = entry[2]
		(entry[0] as Node3D).transform = Transform3D(base.basis, base.origin - forward * (distance / scale))


func _push(key: String, distance: float) -> void:
	var holder := _attachments.get(key) as Node3D
	if holder == null or not holder.visible:
		return
	var back := global_basis.z.normalized()
	if aim_offset:
		back = aim_offset.aim_rotation * back
	var local := holder.global_basis.inverse() * (back * distance)
	for entry: Array in _attach_models.get(key, []):
		var base: Transform3D = entry[1]
		(entry[0] as Node3D).transform = Transform3D(base.basis, base.origin + local)


func _long_axis(node: Node3D) -> Vector3:
	var box := AABB()
	var found := false
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var relative := Transform3D.IDENTITY
		var current: Node = mesh
		while current != node and current is Node3D:
			relative = (current as Node3D).transform * relative
			current = current.get_parent()
		var part := relative * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	if not found:
		return Vector3.ZERO
	var axis := box.get_longest_axis_index()
	var direction := Vector3.ZERO
	direction[axis] = 1.0 if box.end[axis] >= -box.position[axis] else -1.0
	return direction


func _update_aim_offset() -> void:
	var target: Quaternion = _ready_reference.get("ranged" if _aim_ranged else "melee", Quaternion.IDENTITY)
	if _upper_weight > 0.0 and aim_offset.reference >= 0 and _library.has_animation(_upper_key):
		var upper := _pose_rotation(_library.get_animation(_upper_key), aim_offset.reference, _upper_clock)
		target = target.slerp(upper, _upper_weight) if _aim_amount > 0.0 else upper
	aim_offset.reference_target = target
	aim_offset.weight = maxf(_aim_amount, _upper_weight * (1.0 - _full_weight))
	aim_offset.aim_rotation = Quaternion.IDENTITY.slerp(_aim_rotation, _aim_amount)
	var needed := aim_offset.weight > AIM_IDLE_WEIGHT or not aim_offset.aim_rotation.is_equal_approx(Quaternion.IDENTITY)
	if aim_offset.active != needed:
		aim_offset.active = needed


func _posed_origin(bone: int) -> Vector3:
	var origin := skeleton.get_bone_global_pose(bone).origin
	if aim_offset and _is_under(bone, aim_offset.bone):
		origin = aim_offset.apply_to(origin)
	return origin


func _enter_state(state: String, clip_node: String, anim_name: String) -> void:
	if tree == null:
		return
	var names: Array = _variants.get(anim_name, [])
	sounds.clear()
	if not names.is_empty():
		var key: String = names[_random.randi() % names.size()]
		(_root.get_node(clip_node) as AnimationNodeAnimation).animation = "%s/%s" % [LIBRARY, key]
		sounds.schedule(anim_name, key, 0.0, _library.get_animation(key).length, 1.0)
	tree.set("parameters/upper/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
	tree.set("parameters/full/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
	tree.set("parameters/life/transition_request", state)
	_life = state
	var keys: Array = _anim_attach.get(anim_name, [])
	_state_keys = keys if not keys.is_empty() else _loco_keys.get("idle", [])
	_attach_timer = 0.0
	_refresh_attachments()
	if _ring:
		_ring.visible = _ring.visible and state != "dead"


func _register(anim_name: String, loop := false) -> void:
	if _variants.has(anim_name):
		return
	var definition: Dictionary = manifest.get("anims", {}).get(anim_name, {})
	var variants: Array = definition.get("variants", [])
	var keys: Array[String] = []
	for index in variants.size():
		var animation := compose(anim_name, loop or anim_name == KNOCKOUT_IDLE, index)
		if animation:
			var key := "%s_%d" % [anim_name.to_lower(), index]
			_library.add_animation(key, animation)
			keys.append(key)
	if not keys.is_empty():
		_variants[anim_name] = keys
		_anim_attach[anim_name] = _attach_for(anim_name)


func _attach_for(anim_name: String) -> Array[String]:
	var keys: Array[String] = []
	for spec: Dictionary in _anim_specs(manifest.get("anims", {}).get(anim_name, {})):
		for key in _attach(spec):
			if not keys.has(key):
				keys.append(key)
	for entry: Dictionary in _synced:
		var definition: Dictionary = entry["definition"]
		for spec: Dictionary in _anim_specs(definition.get("anims", {}).get(anim_name, {})):
			for key in _attach(spec, entry["skeleton"], definition.get("attachments", {}), entry["tag"]):
				if not keys.has(key):
					keys.append(key)
	return keys


func _anim_specs(definition: Dictionary) -> Array:
	var specs: Array = definition.get("attach", []).duplicate()
	var variants: Array = definition.get("variants", [])
	if not variants.is_empty():
		specs.append_array(_heaviest(variants).get("attach", []))
	return specs


func _refresh_attachments() -> void:
	var keys: Array
	var travelling := false
	if _attach_timer > 0.0:
		keys = _action_keys
	elif _life != "alive":
		keys = _state_keys
	elif _work_amount > 0.5:
		keys = _work_keys
	elif _aim_amount > 0.5:
		keys = _ready_keys.get("ranged" if _aim_ranged else "melee", [])
	else:
		keys = _loco_keys.get(_loco_state, _loco_keys.get("idle", []))
		travelling = true
	_show_travel(travelling)
	if keys == _shown:
		return
	_shown = keys.duplicate()
	for key: String in _attachments:
		var holder := _attachments[key] as Node3D
		var on := keys.has(key) or _body_keys.has(key)
		holder.visible = on
		var home := _attach_parents.get(key) as Node
		if home == null:
			continue
		if on and holder.get_parent() == null:
			home.add_child(holder)
		elif not on and holder.get_parent() == home:
			home.remove_child(holder)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for holder: Variant in _attachments.values():
			if is_instance_valid(holder) and (holder as Node).get_parent() == null and not (holder as Node).is_inside_tree():
				(holder as Node).free()
		for spare: Variant in _spare_simulators.values():
			if is_instance_valid(spare) and (spare as Node).get_parent() == null:
				(spare as Node).free()
		_spare_simulators.clear()


func _watch_skeletons(root: Node) -> void:
	var found := root.find_children("*", "Skeleton3D", true, false)
	if root is Skeleton3D:
		found.append(root)
	for bones: Skeleton3D in found:
		var id := bones.get_instance_id()
		if _spare_simulators.has(id):
			continue
		_spare_simulators[id] = null
		bones.tree_entered.connect(_drop_simulator.bind(bones), CONNECT_DEFERRED)
		_drop_simulator(bones)


func _drop_simulator(bones: Skeleton3D) -> void:
	if not is_instance_valid(bones) or not bones.is_inside_tree():
		return
	var id := bones.get_instance_id()
	for child: Node in bones.get_children(true):
		if child is PhysicalBoneSimulator3D and child.get_child_count(true) == 0:
			var before: Variant = _spare_simulators.get(id)
			bones.remove_child(child)
			_spare_simulators[id] = child
			if is_instance_valid(before) and before != child and (before as Node).get_parent() == null:
				(before as Node).free()
			return


func visible_attachments() -> Array[String]:
	var names: Array[String] = []
	for key: String in _attachments:
		if (_attachments[key] as Node3D).visible:
			names.append(key)
	return names


func aim_amount() -> float:
	return _aim_amount


func _add_ready(kind: String, clip: String, keys: Array) -> void:
	_ready_clips[kind] = clip
	_ready_keys[kind] = keys
	if aim_offset and aim_offset.reference >= 0:
		_ready_reference[kind] = _pose_rotation(_library.get_animation(clip), aim_offset.reference, 0.0)


func _set_aim_clip() -> void:
	var kind := "ranged" if _aim_ranged else "melee"
	if _root == null or not _ready_clips.has(kind):
		return
	(_root.get_node("aim_clip") as AnimationNodeAnimation).animation = "%s/%s" % [LIBRARY, _ready_clips[kind]]


func _make_pose(source_key: String, time: float) -> Animation:
	var source := _library.get_animation(source_key)
	var pose := Animation.new()
	pose.length = 1.0
	pose.loop_mode = Animation.LOOP_LINEAR
	for track in source.get_track_count():
		var target := pose.add_track(source.track_get_type(track))
		pose.track_set_path(target, source.track_get_path(track))
		_copy_pose_key(source, track, time, pose, target, 0.0)
	return pose


func _make_bow_reload() -> void:
	if _bow_cycle.is_empty() or not _library.has_animation(_bow_cycle[0]):
		return
	var source := _library.get_animation(_bow_cycle[0])
	var start: float = _bow_cycle[1]
	var length := source.length
	var cycle := Animation.new()
	cycle.length = length
	for track in source.get_track_count():
		var kind := source.track_get_type(track)
		if kind not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			continue
		var target := cycle.add_track(kind)
		cycle.track_set_path(target, source.track_get_path(track))
		for key in source.track_get_key_count(track):
			var time := source.track_get_key_time(track, key)
			_copy_pose_key(source, track, time, cycle, target, time - start if time >= start else time + length - start)
		_copy_pose_key(source, track, start, cycle, target, 0.0)
		_copy_pose_key(source, track, start, cycle, target, length)
	_library.add_animation(BOW_RELOAD, cycle)
	_variants[BOW_RELOAD] = [BOW_RELOAD]
	_anim_attach[BOW_RELOAD] = _bow_cycle[2]


static func _copy_pose_key(source: Animation, track: int, time: float, into: Animation, target: int, at: float) -> void:
	match source.track_get_type(track):
		Animation.TYPE_POSITION_3D:
			into.position_track_insert_key(target, at, source.position_track_interpolate(track, time))
		Animation.TYPE_ROTATION_3D:
			into.rotation_track_insert_key(target, at, source.rotation_track_interpolate(track, time))
		Animation.TYPE_SCALE_3D:
			into.scale_track_insert_key(target, at, source.scale_track_interpolate(track, time))


func _pose_rotation(animation: Animation, bone: int, time: float) -> Quaternion:
	var skeleton_path := String(model.get_path_to(skeleton))
	var result := Quaternion.IDENTITY
	while bone >= 0:
		var local := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		var track := animation.find_track(NodePath("%s:%s" % [skeleton_path, skeleton.get_bone_name(bone)]), Animation.TYPE_ROTATION_3D)
		if track >= 0:
			local = animation.rotation_track_interpolate(track, time)
		result = local * result
		bone = skeleton.get_bone_parent(bone)
	return result


func _first_bone(candidates: Array) -> int:
	for candidate: String in candidates:
		var bone := find_bone(skeleton, candidate)
		if bone >= 0:
			return bone
	return -1


func _choose_locomotion() -> void:
	var anims: Dictionary = manifest.get("anims", {})
	var lowered: Dictionary = {}
	for key: String in anims:
		lowered[key.to_lower()] = key
	for state: String in LOCOMOTION:
		for candidate: String in LOCOMOTION[state]:
			if lowered.has(candidate.to_lower()):
				locomotion_names[state] = lowered[candidate.to_lower()]
				break
	if locomotion_names.has("walk"):
		return
	var tactics: Variant = manifest.get("tactics")
	var data: Dictionary = tactics.get("data", {}) if tactics is Dictionary else {}
	var listed: Variant = data.get("tactic", [])
	for tactic: Variant in (listed if listed is Array else [listed]):
		if not tactic is Dictionary or str(tactic.get("walkanim", "")) == "":
			continue
		for pair: Array in [["idle", "idleanim"], ["walk", "walkanim"], ["run", "runanim"]]:
			var wanted := str(tactic.get(pair[1], "")).to_lower()
			if lowered.has(wanted):
				locomotion_names[pair[0]] = lowered[wanted]
		break


func _heaviest(variants: Array) -> Dictionary:
	var best: Dictionary = variants[0]
	var best_weight := -1.0
	for variant: Dictionary in variants:
		var weight: float = variant["weight"] if variant.get("weight") != null else 1.0
		if weight > best_weight:
			best = variant
			best_weight = weight
	return best


func _is_under(bone: int, ancestor: int) -> bool:
	while bone >= 0:
		if bone == ancestor:
			return true
		bone = skeleton.get_bone_parent(bone)
	return false


func _attach(spec: Dictionary, target: Skeleton3D = null, definitions: Dictionary = {}, tag := "") -> Array[String]:
	var keys: Array[String] = []
	var bones := target if target else skeleton
	var source := definitions if target else manifest.get("attachments", {}) as Dictionary
	var attachment_name: String = spec.get("attachment", "")
	var to_bone := find_bone(bones, spec.get("to_bone", ""))
	var definition: Dictionary = source.get(attachment_name, {})
	if definition.is_empty() or (to_bone < 0 and str(spec.get("to_bone", "")).to_lower() != ROOT_BONE):
		return keys
	var key := "%s%s|%d" % [tag, attachment_name, to_bone]
	keys.append(key)
	if _attachments.has(key):
		return keys
	var holder: Node3D = BoneAttachment3D.new() if to_bone >= 0 else Node3D.new()
	holder.name = "Attach_%s%s_%d" % [tag.validate_node_name(), attachment_name.validate_node_name(), maxi(to_bone, 0)]
	bones.add_child(holder)
	if to_bone >= 0:
		(holder as BoneAttachment3D).bone_name = bones.get_bone_name(to_bone)
	holder.visible = false
	_attachments[key] = holder
	_attach_models[key] = []
	var synced_before := _synced.size()
	var on_head := target == null and to_bone >= 0 and _is_under(to_bone, head_bone)
	for component: Dictionary in definition.get("components", {}).values():
		var chosen := pick_variant(component.get("variants", []))
		for asset: Dictionary in chosen.get("assets", []):
			if asset.get("type") != "GrannyModel":
				continue
			for file: String in asset.get("files", []):
				var node := _add_attachment_model(holder, file, spec.get("from_bone", ""), on_head)
				if node:
					_attach_models[key].append([node, node.transform, (node.transform.basis * _long_axis(node)).normalized()])
					if target == null and bool(spec.get("sync_anims", false)) and not (definition.get("anims", {}) as Dictionary).is_empty():
						_add_synced(node, definition)
					if target == null:
						_attach_inner(node, chosen.get("attach", []), definition.get("attachments", {}))
	_attach_particles(holder, definition, target == null and bool(spec.get("sync_anims", false)) and not (definition.get("anims", {}) as Dictionary).is_empty())
	_watch_skeletons(holder)
	if _synced.size() == synced_before:
		_attach_parents[key] = bones
		bones.remove_child(holder)
	return keys


func _attach_inner(node: Node3D, specs: Array, definitions: Dictionary) -> void:
	var inner := node.find_children("*", "Skeleton3D", true, false)
	if specs.is_empty() or inner.is_empty():
		return
	var bones := inner[0] as Skeleton3D
	for spec: Dictionary in specs:
		var definition: Dictionary = definitions.get(str(spec.get("attachment", "")), {})
		var to_bone := find_bone(bones, str(spec.get("to_bone", "")))
		if definition.is_empty() or to_bone < 0:
			continue
		var holder := BoneAttachment3D.new()
		holder.name = "Inner_%s_%d" % [str(spec.get("attachment", "")).validate_node_name(), to_bone]
		bones.add_child(holder)
		holder.bone_name = bones.get_bone_name(to_bone)
		for component: Dictionary in definition.get("components", {}).values():
			var chosen := pick_variant(component.get("variants", []))
			for asset: Dictionary in chosen.get("assets", []):
				if asset.get("type") != "GrannyModel":
					continue
				for file: String in asset.get("files", []):
					var child := _add_attachment_model(holder, file, str(spec.get("from_bone", "")), false)
					if child and bool(spec.get("sync_anims", false)) and not (definition.get("anims", {}) as Dictionary).is_empty():
						_add_synced(child, definition)
		_attach_particles(holder, definition, bool(spec.get("sync_anims", false)) and not (definition.get("anims", {}) as Dictionary).is_empty())


func _add_synced(node: Node3D, definition: Dictionary) -> void:
	var inner := node.find_children("*", "Skeleton3D", true, false)
	if inner.is_empty():
		return
	_synced.append({"skeleton": inner[0], "definition": definition, "tag": "%d>" % _synced.size()})


func _attach_particles(holder: Node3D, definition: Dictionary, synced := false) -> void:
	for file: String in _particle_files(definition):
		AoeParticles.attach_file_loop(holder, file)
	if synced:
		return
	var nested_bones := {}
	for anim: Dictionary in definition.get("anims", {}).values():
		for spec: Dictionary in anim.get("attach", []):
			nested_bones[str(spec.get("attachment", ""))] = str(spec.get("to_bone", ""))
		for variant: Dictionary in anim.get("variants", []):
			for spec: Dictionary in variant.get("attach", []):
				nested_bones[str(spec.get("attachment", ""))] = str(spec.get("to_bone", ""))
	for nested_name: String in definition.get("attachments", {}):
		var parent: Node3D = holder
		var bone_name: String = nested_bones.get(nested_name, "")
		if bone_name != "":
			for inner: Skeleton3D in holder.find_children("*", "Skeleton3D", true, false):
				var bone := find_bone(inner, bone_name)
				if bone >= 0:
					var tip := BoneAttachment3D.new()
					inner.add_child(tip)
					tip.bone_name = inner.get_bone_name(bone)
					parent = tip
					break
		for file: String in _particle_files(definition["attachments"][nested_name]):
			AoeParticles.attach_file_loop(parent, file)


static func _particle_files(definition: Dictionary) -> Array[String]:
	var files: Array[String] = []
	for component: Dictionary in definition.get("components", {}).values():
		for variant: Dictionary in component.get("variants", []):
			for asset: Dictionary in variant.get("assets", []):
				if str(asset.get("type", "")).to_lower() == "particlesystem":
					for file: String in asset.get("files", []):
						files.append(file)
	return files


func set_health(fraction: float) -> void:
	health = clampf(fraction, 0.0, 1.0)
	if model == null or _life != "alive" or not is_inside_tree():
		return
	var points := _impact_points()
	var wanted := 0
	if health < FIRE_START and health > 0.0 and not points.is_empty():
		wanted = clampi(ceili((FIRE_START - health) / FIRE_START * points.size()), 1, points.size())
	while _fires.size() > wanted:
		var fire: Node = _fires.pop_back()
		if is_instance_valid(fire):
			fire.queue_free()
	var sets := AoeParticles.fire_sets()
	var flames := sets.filter(func(key: Variant) -> bool: return str(key).contains(FLAME_WORD))
	var smokes := sets.filter(func(key: Variant) -> bool: return str(key).contains(SMOKE_WORD))
	while _fires.size() < wanted and not flames.is_empty():
		var marker := Node3D.new()
		marker.transform = points[_fires.size()]
		model.add_child(marker)
		AoeParticles.attach_loop(marker, str(flames[_random.randi() % flames.size()]))
		if not smokes.is_empty():
			AoeParticles.attach_loop(marker, str(smokes[_random.randi() % smokes.size()]))
		_fires.append(marker)


func _impact_points() -> Array:
	var unit_key := str(manifest.get("unit", ""))
	if _impact_cache.has(unit_key):
		return _impact_cache[unit_key]
	var points: Array = []
	for variant: Dictionary in manifest.get("body", []):
		for file: String in variant.get("models", []):
			if points.is_empty() and file.to_lower().contains(DAMAGED_WORD):
				var info: Dictionary = manifest.get("models", {}).get(file, {})
				var damaged := AssetCache.instantiate(info.get("gltf", "")) if not info.is_empty() else null
				if damaged == null:
					continue
				for inner: Skeleton3D in damaged.find_children("*", "Skeleton3D", true, false):
					var base := damaged.global_transform.affine_inverse() * inner.global_transform if inner.is_inside_tree() else _path_transform(damaged, inner)
					for bone in inner.get_bone_count():
						if inner.get_bone_name(bone).to_lower().contains(IMPACT_WORD):
							points.append(base * inner.get_bone_global_rest(bone))
				damaged.free()
	_impact_cache[unit_key] = points
	return points


static func _path_transform(root_node: Node3D, node: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var current: Node = node
	while current != root_node and current is Node3D:
		result = (current as Node3D).transform * result
		current = current.get_parent()
	return result


func _add_attachment_model(holder: Node3D, file: String, from_bone_name: String, on_head: bool) -> Node3D:
	var info: Dictionary = manifest.get("models", {}).get(file, {})
	if info.is_empty():
		return null
	var node := AssetCache.instantiate(info["gltf"])
	if node == null:
		return null
	var offset := Transform3D.IDENTITY
	var inner := node.find_children("*", "Skeleton3D", true, false)
	if not inner.is_empty():
		var from_bone := find_bone(inner[0], from_bone_name)
		if from_bone < 0:
			from_bone = (inner[0] as Skeleton3D).get_parentless_bones()[0] if (inner[0] as Skeleton3D).get_bone_count() > 0 else -1
			if from_bone >= 0 and (inner[0] as Skeleton3D).get_bone_global_rest(from_bone).origin.length() > ROOT_GRIP_REACH:
				from_bone = -1
			if from_bone >= 0 and BIPED_ROOTS.has((inner[0] as Skeleton3D).get_bone_name(from_bone).to_lower()):
				from_bone = -1
		if from_bone >= 0:
			var grip := (inner[0] as Skeleton3D).get_bone_global_rest(from_bone)
			offset = Transform3D(grip.basis.orthonormalized(), grip.origin).affine_inverse()
	node.transform = offset
	holder.add_child(node)
	apply_team_color(node, player)
	if is_effect_model(node):
		_aura_nodes.append(node)
		node.visible = not ring_hidden
		if from_bone_name.to_lower().contains(AURA_WORD):
			_aura_grounds.append([node, _lowest_point(node)])
			_apply_emblem(node, player)
			for visual: VisualInstance3D in node.find_children("*", "VisualInstance3D", true, false):
				visual.layers = GameConfig.layer_bit(GameConfig.RENDER_RTS_ONLY)
	if on_head:
		_hide_in_own_view(node)
	return node


func _hide_in_own_view(node: Node) -> void:
	for visual: VisualInstance3D in node.find_children("*", "VisualInstance3D", true, false):
		if _own_view_hidden.has(visual):
			continue
		_own_view_hidden.append(visual)
		_own_view_layers.append(visual.layers)
		if _first_person:
			visual.layers = GameConfig.layer_bit(GameConfig.RENDER_FIRST_PERSON_HIDDEN)


static func apply_team_color(root: Node, owner_player: int) -> void:
	var color := GameConfig.player_color(owner_player)
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	for mesh_instance: MeshInstance3D in meshes:
		_note_team_textures(mesh_instance.mesh)
	for mesh_instance: MeshInstance3D in meshes:
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if material == null:
				continue
			var extras: Variant = material.get_meta("extras", {})
			if extras is Dictionary and str(extras.get("aoe3_texture", "")).to_lower().begins_with(EFFECT_TEXTURES):
				mesh_instance.set_surface_override_material(surface, _glow_material(material, color))
				mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			if not extras is Dictionary or extras.get("aoe3_alpha") != "player_color":
				continue
			if owner_player == 0 and str(extras.get("aoe3_texture", "")).to_lower().begins_with("art/terrain"):
				mesh_instance.set_surface_override_material(surface, _cutout_material(material))
				continue
			var see_through := bool(extras.get("aoe3_alphatest", false)) or AssetCache.alpha_tested(str(extras.get("aoe3_texture", "")))
			var plain := bool(extras.get("aoe3_unmasked", false)) or (not bool(extras.get("aoe3_team", false)) and _team_textures.has(str(extras.get("aoe3_texture", "")).to_lower()))
			if plain:
				if see_through:
					mesh_instance.set_surface_override_material(surface, _cutout_material(material))
				continue
			mesh_instance.set_surface_override_material(surface, _team_material(material, color, see_through, bool(extras.get("aoe3_two_sided", false))))


static func _note_team_textures(mesh: Mesh) -> void:
	for surface in mesh.get_surface_count():
		var material := mesh.surface_get_material(surface)
		var extras: Variant = material.get_meta("extras", {}) if material else {}
		if extras is Dictionary and bool(extras.get("aoe3_team", false)):
			_team_textures[str(extras.get("aoe3_texture", "")).to_lower()] = true


static func _glow_material(material: BaseMaterial3D, color: Color) -> BaseMaterial3D:
	var key := "glow:%d:%s" % [material.get_instance_id(), color.to_html()]
	if not _team_materials.has(key):
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		glow.cull_mode = BaseMaterial3D.CULL_DISABLED
		glow.albedo_texture = material.albedo_texture
		glow.albedo_color = color.lightened(0.35)
		_team_materials[key] = glow
	return _team_materials[key]


static func _apply_emblem(root: Node, owner_player: int) -> void:
	var color := GameConfig.player_color(owner_player)
	for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if material:
				mesh_instance.set_surface_override_material(surface, _emblem_material(material, color))


static func _emblem_material(material: BaseMaterial3D, color: Color) -> BaseMaterial3D:
	var key := "emblem:%d:%s" % [material.get_instance_id(), color.to_html()]
	if not _team_materials.has(key):
		var emblem := StandardMaterial3D.new()
		emblem.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		emblem.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		emblem.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		emblem.cull_mode = BaseMaterial3D.CULL_DISABLED
		emblem.albedo_texture = material.albedo_texture
		emblem.albedo_color = Color(color.r * EMBLEM_BRIGHTNESS, color.g * EMBLEM_BRIGHTNESS, color.b * EMBLEM_BRIGHTNESS, EMBLEM_OPACITY)
		_team_materials[key] = emblem
	return _team_materials[key]


static func rig_scale(skeleton: Skeleton3D, rests: Dictionary) -> float:
	var own := 0.0
	var theirs := 0.0
	for bone_name: String in SCALE_BONES:
		var bone := find_bone(skeleton, bone_name)
		var rest: Variant = _rest_named(rests, bone_name)
		if bone < 0 or rest == null:
			continue
		own += skeleton.get_bone_rest(bone).origin.length()
		theirs += (rest as Transform3D).origin.length()
	if own <= 0.0 or theirs <= 0.0:
		return 1.0
	var ratio := own / theirs
	return ratio if absf(ratio - 1.0) > RIG_SCALE_TOLERANCE else 1.0


static func _rest_named(rests: Dictionary, bone_name: String) -> Variant:
	if rests.has(bone_name):
		return rests[bone_name]
	var wanted := bone_name.to_lower()
	for key: String in rests:
		if key.to_lower() == wanted:
			return rests[key]
	return null


static func _cutout_material(material: BaseMaterial3D) -> BaseMaterial3D:
	var key := "cutout:%d" % material.get_instance_id()
	if not _team_materials.has(key):
		var cutout := material.duplicate() as BaseMaterial3D
		cutout.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		cutout.alpha_scissor_threshold = AssetCache.ALPHA_CUTOFF
		cutout.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		cutout.cull_mode = BaseMaterial3D.CULL_DISABLED
		_team_materials[key] = cutout
	return _team_materials[key]


static func _team_material(material: BaseMaterial3D, color: Color, see_through := false, two_sided := false) -> ShaderMaterial:
	var key := "%d:%s:%s:%s" % [material.get_instance_id(), color.to_html(), see_through, two_sided]
	if not _team_materials.has(key):
		var shader_material := ShaderMaterial.new()
		shader_material.shader = TEAM_CUTOUT_SHADER if see_through else (TEAM_TWO_SIDED_SHADER if two_sided else TEAM_SHADER)
		shader_material.set_shader_parameter("albedo_texture", material.albedo_texture)
		shader_material.set_shader_parameter("team_color", color)
		_team_materials[key] = shader_material
	return _team_materials[key]


func _upper_body_paths() -> Array[NodePath]:
	var paths: Array[NodePath] = []
	var root_bone := _first_bone(UPPER_BODY_BONES)
	if root_bone < 0:
		return paths
	var skeleton_path := String(model.get_path_to(skeleton))
	for bone in skeleton.get_bone_count():
		if _is_under(bone, root_bone):
			paths.append(NodePath("%s:%s" % [skeleton_path, skeleton.get_bone_name(bone)]))
	return paths


func _build_tree() -> void:
	if _library.get_animation_list().is_empty():
		return
	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_anim_phase = get_instance_id() % ANIM_FAR_STEP
	model.add_child(tree)
	tree.add_animation_library(LIBRARY, _library)
	_root = AnimationNodeBlendTree.new()
	_blend = AnimationNodeBlendSpace1D.new()
	_root.add_node("loco", _blend)
	var fallback := "%s/%s" % [LIBRARY, _library.get_animation_list()[0]]
	for clip in ["upper_clip", "full_clip", "dead_clip", "down_idle", "down_fall", "recover_clip"]:
		var node := AnimationNodeAnimation.new()
		node.animation = fallback
		_root.add_node(clip, node)
	_root.add_node("work_clip", AnimationNodeAnimation.new())
	_root.add_node("work", AnimationNodeBlend2.new())
	_root.add_node("aim_clip", AnimationNodeAnimation.new())
	var aim := AnimationNodeBlend2.new()
	aim.filter_enabled = true
	_root.add_node("aim", aim)
	_root.add_node("upper_speed", AnimationNodeTimeScale.new())
	_root.add_node("full_speed", AnimationNodeTimeScale.new())
	var upper := AnimationNodeOneShot.new()
	upper.fadein_time = 0.1
	upper.fadeout_time = 0.2
	upper.filter_enabled = true
	for path in _upper_body_paths():
		upper.set_filter_path(path, true)
		aim.set_filter_path(path, true)
	_root.add_node("upper", upper)
	var full := AnimationNodeOneShot.new()
	full.fadein_time = 0.08
	full.fadeout_time = 0.25
	_root.add_node("full", full)
	var down := AnimationNodeOneShot.new()
	down.fadein_time = 0.05
	down.fadeout_time = 0.3
	_root.add_node("down", down)
	var life := AnimationNodeTransition.new()
	life.xfade_time = 0.2
	for state in ["alive", "dead", "down", "recover"]:
		life.add_input(state)
	_root.add_node("life", life)
	_root.connect_node("upper_speed", 0, "upper_clip")
	_root.add_node("loco_speed", AnimationNodeTimeScale.new())
	_root.connect_node("loco_speed", 0, "loco")
	_root.connect_node("work", 0, "loco_speed")
	_root.connect_node("work", 1, "work_clip")
	_root.connect_node("aim", 0, "work")
	_root.connect_node("aim", 1, "aim_clip")
	_root.connect_node("upper", 0, "aim")
	_root.connect_node("upper", 1, "upper_speed")
	_root.connect_node("full_speed", 0, "full_clip")
	_root.connect_node("full", 0, "upper")
	_root.connect_node("full", 1, "full_speed")
	_root.connect_node("down", 0, "down_idle")
	_root.connect_node("down", 1, "down_fall")
	_root.connect_node("life", 0, "full")
	_root.connect_node("life", 1, "dead_clip")
	_root.connect_node("life", 2, "down")
	_root.connect_node("life", 3, "recover_clip")
	_root.connect_node("output", 0, "life")
	(_root.get_node("aim_clip") as AnimationNodeAnimation).animation = fallback
	(_root.get_node("work_clip") as AnimationNodeAnimation).animation = fallback
	tree.tree_root = _root
	_set_aim_clip()
	tree.active = true
	tree.set("parameters/life/transition_request", "alive")
	tree.set("parameters/aim/blend_amount", 0.0)
	tree.set("parameters/work/blend_amount", 0.0)


func compose(anim_name: String, loop: bool, variant_index := -1) -> Animation:
	var definition: Dictionary = manifest.get("anims", {}).get(anim_name, {})
	var variants: Array = definition.get("variants", [])
	if variants.is_empty() or skeleton == null:
		return null
	var variant: Dictionary = _heaviest(variants) if variant_index < 0 else variants[variant_index]
	var result := build_animation(model, skeleton, manifest.get("clips", {}), variant.get("layers", []), loop)
	if result == null:
		return null
	for entry: Dictionary in _synced:
		var rider_variants: Array = (entry["definition"] as Dictionary).get("anims", {}).get(anim_name, {}).get("variants", [])
		if rider_variants.is_empty():
			continue
		var rider: Dictionary = rider_variants[variant_index] if variant_index >= 0 and variant_index < rider_variants.size() else _heaviest(rider_variants)
		build_animation(model, entry["skeleton"], manifest.get("clips", {}), rider.get("layers", []), loop, result)
	return result


static func build_animation(model: Node3D, skeleton: Skeleton3D, clips: Dictionary, layers: Array, loop: bool, into: Animation = null) -> Animation:
	var skeleton_path := String(model.get_path_to(skeleton))
	var result: Animation = into
	var covered: Dictionary = {}
	for layer: String in layers:
		var clip: Dictionary = clips.get(layer, {})
		if clip.is_empty():
			continue
		var source := AssetCache.animation(clip["gltf"])
		if source == null or source.length <= 0.0:
			continue
		if result == null:
			result = Animation.new()
			result.length = source.length
		var time_scale := result.length / source.length
		var size_ratio := rig_scale(skeleton, AssetCache.clip_rest(clip["gltf"]))
		for track in source.get_track_count():
			var bone := find_bone(skeleton, String(source.track_get_path(track).get_concatenated_subnames()))
			var kind := source.track_get_type(track)
			if bone < 0 or kind not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
				continue
			var key := "%s:%d:%d" % [skeleton_path, bone, kind]
			if covered.has(key):
				continue
			covered[key] = true
			var target := result.add_track(kind)
			result.track_set_path(target, NodePath("%s:%s" % [skeleton_path, skeleton.get_bone_name(bone)]))
			result.track_set_interpolation_type(target, source.track_get_interpolation_type(track))
			for index in source.track_get_key_count(track):
				var time := source.track_get_key_time(track, index) * time_scale
				var value: Variant = source.track_get_key_value(track, index)
				match kind:
					Animation.TYPE_POSITION_3D:
						result.position_track_insert_key(target, time, (value as Vector3) * size_ratio)
					Animation.TYPE_ROTATION_3D:
						result.rotation_track_insert_key(target, time, value)
					Animation.TYPE_SCALE_3D:
						result.scale_track_insert_key(target, time, value)
	if result and into != null and not layers.is_empty():
		var first: Dictionary = clips.get(layers[0], {})
		if not first.is_empty():
			var first_rests := AssetCache.clip_rest(first["gltf"])
			_fill_dropped_tracks(result, skeleton, skeleton_path, first_rests, covered, rig_scale(skeleton, first_rests))
	if result and into == null:
		result.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	return result


static func _fill_dropped_tracks(result: Animation, skeleton: Skeleton3D, skeleton_path: String, rests: Dictionary, covered: Dictionary, size_ratio := 1.0) -> void:
	for bone_name: String in rests:
		var bone := find_bone(skeleton, bone_name)
		if bone < 0:
			continue
		var clip_rest: Transform3D = rests[bone_name]
		var own_rest := skeleton.get_bone_rest(bone)
		var path := NodePath("%s:%s" % [skeleton_path, skeleton.get_bone_name(bone)])
		if skeleton.get_bone_parent(bone) < 0 and not covered.has("%s:%d:%d" % [skeleton_path, bone, Animation.TYPE_POSITION_3D]) and (clip_rest.origin * size_ratio).distance_to(own_rest.origin) > DROPPED_TRACK_EPSILON:
			var track := result.add_track(Animation.TYPE_POSITION_3D)
			result.track_set_path(track, path)
			result.position_track_insert_key(track, 0.0, clip_rest.origin * size_ratio)
		var clip_rotation := clip_rest.basis.get_rotation_quaternion()
		if not covered.has("%s:%d:%d" % [skeleton_path, bone, Animation.TYPE_ROTATION_3D]) and clip_rotation.angle_to(own_rest.basis.get_rotation_quaternion()) > DROPPED_TRACK_EPSILON:
			var track := result.add_track(Animation.TYPE_ROTATION_3D)
			result.track_set_path(track, path)
			result.rotation_track_insert_key(track, 0.0, clip_rotation)


func _make_ring() -> MeshInstance3D:
	var ui: Dictionary = manifest.get("ui", {})
	var size: Array = ui.get("decal_size", [1.0, 1.0])
	var diameter := maxf(float(size[0]), float(size[1])) * GameConfig.AOE3_UNIT_SCALE * GameConfig.SELECTION_RING_SCALE
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := MeshInstance3D.new()
	ring.name = "SelectionRing"
	var texture: Texture2D = AssetCache.texture(ui["selection"]) if ui.has("selection") else null
	if texture:
		var plane := PlaneMesh.new()
		plane.size = Vector2(diameter, diameter)
		ring.mesh = plane
		material.albedo_texture = texture
	else:
		var torus := TorusMesh.new()
		torus.inner_radius = diameter * 0.42
		torus.outer_radius = diameter * 0.5
		ring.mesh = torus
		ring.scale = Vector3(1.0, 0.05, 1.0)
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.04
	add_child(ring)
	return ring
