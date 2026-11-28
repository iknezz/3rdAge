class_name PinBones
extends RefCounted


static func far_bones(skeleton: Skeleton3D, reach: float) -> PackedInt32Array:
	var result := PackedInt32Array()
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_global_rest(bone).origin.length() > reach:
			result.append(bone)
	return result


static func strip(root: Node, reach: float) -> int:
	var removed := 0
	for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var skeleton := mesh_instance.get_node_or_null(mesh_instance.skeleton) as Skeleton3D
		if skeleton == null or mesh_instance.skin == null or not mesh_instance.mesh is ArrayMesh:
			continue
		var far := far_bones(skeleton, reach)
		if far.is_empty():
			continue
		var joint_bones := PackedInt32Array()
		for bind in mesh_instance.skin.get_bind_count():
			var bone := mesh_instance.skin.get_bind_bone(bind)
			if bone < 0:
				bone = skeleton.find_bone(mesh_instance.skin.get_bind_name(bind))
			joint_bones.append(bone)
		var source := mesh_instance.mesh as ArrayMesh
		var rebuilt := ArrayMesh.new()
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var keep := _kept_triangles(arrays, joint_bones, far)
			removed += int((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3) - int(keep.size() / 3) if arrays[Mesh.ARRAY_INDEX] != null else 0
			arrays[Mesh.ARRAY_INDEX] = keep
			rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			rebuilt.surface_set_material(rebuilt.get_surface_count() - 1, source.surface_get_material(surface))
		mesh_instance.mesh = rebuilt
	return removed


static func _kept_triangles(arrays: Array, joint_bones: PackedInt32Array, far: PackedInt32Array) -> PackedInt32Array:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vertices.size()))
	var joints: Variant = arrays[Mesh.ARRAY_BONES]
	var weights: Variant = arrays[Mesh.ARRAY_WEIGHTS]
	if joints == null or weights == null:
		return indices
	var per_vertex := int((joints as Array).size() / maxi(vertices.size(), 1)) if joints is Array else int(joints.size() / maxi(vertices.size(), 1))
	var dropped := PackedByteArray()
	dropped.resize(vertices.size())
	for vertex in vertices.size():
		var best := -1
		var best_weight := -1.0
		for slot in per_vertex:
			var weight := float(weights[vertex * per_vertex + slot])
			if weight > best_weight:
				best_weight = weight
				best = int(joints[vertex * per_vertex + slot])
		var bone := joint_bones[best] if best >= 0 and best < joint_bones.size() else -1
		dropped[vertex] = 1 if far.has(bone) else 0
	var keep := PackedInt32Array()
	for triangle in range(0, indices.size() - 2, 3):
		if dropped[indices[triangle]] == 0 and dropped[indices[triangle + 1]] == 0 and dropped[indices[triangle + 2]] == 0:
			keep.append(indices[triangle])
			keep.append(indices[triangle + 1])
			keep.append(indices[triangle + 2])
	return keep
