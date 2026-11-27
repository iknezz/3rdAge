class_name HeadHider
extends SkeletonModifier3D

const HIDDEN_SCALE := Vector3(0.001, 0.001, 0.001)

var bone := -1


func _process_modification_with_delta(_delta: float) -> void:
	var target := get_skeleton()
	if target and bone >= 0 and bone < target.get_bone_count():
		target.set_bone_pose_scale(bone, HIDDEN_SCALE)
