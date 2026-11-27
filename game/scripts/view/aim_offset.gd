class_name AimOffset
extends SkeletonModifier3D

var bone := -1
var reference := -1
var reference_target := Quaternion.IDENTITY
var weight := 0.0
var aim_rotation := Quaternion.IDENTITY


func offset_rotation() -> Quaternion:
	var target := get_skeleton()
	var rotation := Quaternion.IDENTITY
	if target == null or bone < 0:
		return rotation
	if reference >= 0 and weight > 0.001:
		var current := target.get_bone_global_pose(reference).basis.get_rotation_quaternion()
		rotation = Quaternion.IDENTITY.slerp(reference_target * current.inverse(), minf(weight, 1.0))
	if not aim_rotation.is_equal_approx(Quaternion.IDENTITY):
		var space := target.global_basis.orthonormalized().get_rotation_quaternion()
		rotation = (space.inverse() * aim_rotation * space) * rotation
	return rotation


func apply_to(point: Vector3) -> Vector3:
	var target := get_skeleton()
	if target == null or bone < 0:
		return point
	var pivot := target.get_bone_global_pose(bone).origin
	return pivot + offset_rotation() * (point - pivot)


func _process_modification_with_delta(_delta: float) -> void:
	var target := get_skeleton()
	if target == null or bone < 0:
		return
	var rotation := offset_rotation()
	if rotation.is_equal_approx(Quaternion.IDENTITY):
		return
	var pose := target.get_bone_global_pose(bone)
	target.set_bone_global_pose(bone, Transform3D(Basis(rotation) * pose.basis, pose.origin))
