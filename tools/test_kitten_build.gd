extends SceneTree
## Exercise the player breeds and both story cats, including their fitted eye geometry.
## godot --headless --path . --script res://tools/test_kitten_build.gd

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures := 0
	var tested := 0
	for dir in ["res://kittens/breeds", "res://kittens/npc"]:
		for file in ResourceLoader.list_directory(dir):
			if not file.ends_with(".tres"):
				continue
			var breed := load(dir.path_join(file)) as KittenBreed
			if breed == null or not _check(breed):
				push_error("Failed to build or pose " + file)
				failures += 1
			tested += 1
	print("%d cats, %d poses each, failures: %d" % [tested, Kitten.Anim.size(), failures])
	quit(1 if failures > 0 or tested == 0 else 0)


func _check(breed: KittenBreed) -> bool:
	var t0 := Time.get_ticks_usec()
	var res := KittenBuilder.new(breed).build()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var verts := 0
	var tris := 0
	for s in res.mesh.get_surface_count():
		var arr := res.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if points.is_empty() or indices.is_empty() or indices.size() % 3 != 0:
			return false
		if normals.size() != points.size() or bones.size() != points.size() * 4 or weights.size() != bones.size():
			return false
		for i in points.size():
			if not points[i].is_finite() or not normals[i].is_finite() or absf(normals[i].length_squared() - 1.0) > 0.001:
				return false
			var total := 0.0
			for j in range(i * 4, i * 4 + 4):
				if bones[j] < 0 or bones[j] >= res.bone_names.size() or weights[j] < 0.0:
					return false
				total += weights[j]
			# Godot packs the four influences into 16-bit values.
			if not is_finite(total) or absf(total - 1.0) > 0.0001:
				return false
		for index in indices:
			if index < 0 or index >= points.size():
				return false
		verts += points.size()
		tris += indices.size() / 3
	print("%-16s surfaces=%d verts=%d tris=%d  %.1f ms" % [breed.display_name,
		res.mesh.get_surface_count(), verts, tris, ms])
	if res.bone_names.size() != 28 or not res.surfaces.has_all(["fur", "eyes", "nose", "whiskers"]):
		return false
	if breed.kittycorn and not res.surfaces.has_all(["horn", "mane"]):
		return false
	# The lens plane must clear both corneas, even on flat faces.
	var eyes: PackedVector3Array = res.mesh.surface_get_arrays(res.surfaces.eyes)[Mesh.ARRAY_VERTEX]
	var lens_radius := maxf(res.info.head_rx * 1.16, res.info.head_radius * 0.95)
	for v in eyes:
		var lens_z: float = res.info.eye_front_z + res.info.head_radius * 0.055 - v.x * v.x / (2.0 * lens_radius)
		if v.z > lens_z:
			return false
	Kitten.keep_build(breed.geometry_hash(), res)
	var k := Kitten.new()
	k.breed = breed
	k.alive = false
	root.add_child(k)
	var valid := true
	for pose in Kitten.Anim.values():
		k.anim = pose
		k._process(Kitten.BLEND_TIME + 0.01)
		for bone in k.skeleton.get_bone_count():
			if not k.skeleton.get_bone_global_pose(bone).is_finite():
				valid = false
	k.free()
	return valid
