extends SceneTree
## Headless stress test: builds every catalog item standalone (RewardPop mode)
## and dresses eight representative breeds in every wearable shape, verifying fit,
## non-empty surfaces, valid normals/tangents/UVs/skinning, and zero NaNs.
##   godot --headless --path . --script res://tools/test_outfits.gd
## Append -- --all-cats to include every preset and both story cats.

const TEST_BREEDS := [
	"ginger_tabby",
	"sphynx",
	"persian",
	"super_fluffy",
	"scottish_fold",
	"siamese",
	"maine_coon",
	"munchkin",
]


func _init() -> void:
	var failures := 0
	var items := OutfitCatalog.items()
	var t0 := Time.get_ticks_usec()
	for it in items:
		var m := OutfitBuilder.make_mesh(it)
		var err := _check_mesh(m, false)
		if err != "":
			print("FAIL standalone %s: %s" % [it.id, err])
			failures += 1
	var ms_all := (Time.get_ticks_usec() - t0) / 1000.0
	print("standalone catalog: %d items checked in %.1f ms (failures=%d)" % [items.size(), ms_all, failures])

	# Pick one representative item per wearable shape.
	var by_shape: Dictionary = {}
	for it in items:
		if int(it.slot) == OutfitCatalog.Slot.COAT:
			continue
		if not by_shape.has(it.shape):
			by_shape[it.shape] = it

	var slugs := PackedStringArray(TEST_BREEDS)
	if "--all-cats" in OS.get_cmdline_user_args():
		slugs.clear()
		for dir in ["res://kittens/breeds", "res://kittens/npc"]:
			for file in ResourceLoader.list_directory(dir):
				if file.ends_with(".tres"):
					slugs.append(file.get_basename())
		if slugs.is_empty():
			push_error("No cat presets found")
			quit(1)
			return
	var max_dress_ms := 0.0
	for slug in slugs:
		var br := load(KittenBreed.path_of(slug)) as KittenBreed
		var k := Kitten.new()
		k.breed = br
		k.fur_quality = 2
		root.add_child(k)
		k.rebuild()
		for shape in by_shape:
			var it: Dictionary = by_shape[shape]
			var slot_name: String = OutfitCatalog.SLOT_NAMES[int(it.slot)]
			var td := Time.get_ticks_usec()
			OutfitBuilder.dress(k, {slot_name: it.id})
			var dt_ms := (Time.get_ticks_usec() - td) / 1000.0
			max_dress_ms = maxf(max_dress_ms, dt_ms)
			var pieces: Array[Node] = []
			for c in k.skeleton.get_children():
				if c.has_meta(OutfitBuilder.META):
					pieces.append(c)
			if pieces.size() != 1:
				print("FAIL dress %s/%s: expected 1 piece, got %d" % [slug, shape, pieces.size()])
				failures += 1
				continue
			var node := pieces[0]
			var mi: MeshInstance3D = node as MeshInstance3D
			var is_skinned := mi != null
			if mi == null and node is BoneAttachment3D and node.get_child_count() > 0:
				mi = node.get_child(0) as MeshInstance3D
			if mi == null or mi.mesh == null:
				print("FAIL dress %s/%s: missing MeshInstance3D" % [slug, shape])
				failures += 1
				continue
			var err := _check_mesh(mi.mesh as ArrayMesh, is_skinned)
			if err == "":
				err = _check_fit(k, mi, it)
			if err != "":
				print("FAIL dress %s/%s: %s" % [slug, shape, err])
				failures += 1
		root.remove_child(k)
		k.free()
	print("breed dress matrix: %d breeds x %d shapes (max %.2f ms/equip, failures=%d)" % [
		slugs.size(), by_shape.size(), max_dress_ms, failures])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)


func _check_fit(k: Kitten, mi: MeshInstance3D, item: Dictionary) -> String:
	if item.slot == OutfitCatalog.Slot.PAWS:
		# One skinned mesh, but every paw needs its own shoe centred under it.
		var arrays := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var boxes := {}
		for i in verts.size():
			var bone := bones[i * 4]
			var box: AABB = boxes.get(bone, AABB(verts[i], Vector3.ZERO))
			boxes[bone] = box.expand(verts[i])
		for paw in k.info.paws:
			if not boxes.has(paw.bone_paw) or not boxes[paw.bone_paw].has_point(paw.center):
				return "shoe misses paw %d" % paw.bone_paw
	elif item.shape == "headphones":
		var bounds := mi.mesh.get_aabb()
		if bounds.end.y < 0.05 or bounds.position.y < -1.1:
			return "headphone band must arch over the crown"
	elif item.slot == OutfitCatalog.Slot.FACE and item.shape in [
			"round_glasses", "heart_glasses", "star_glasses", "sunglasses",
			"cat_eye_glasses", "monocle", "pumpkin_shades"]:
		if mi.mesh.get_surface_count() != 2:
			return "missing lens"
		var lens: PackedVector3Array = mi.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
		var rest := k.skeleton.get_bone_global_rest(k.skeleton.find_bone("head"))
		var r := maxf(k.info.head_rx * 1.16, k.info.head_radius * 0.95)
		for point in lens:
			var v := rest * (mi.transform * point)
			if v.z + v.x * v.x / (2.0 * r) < k.info.eye_front_z:
				return "lens intersects eye envelope"
	return ""


func _check_mesh(m: ArrayMesh, expect_skinned: bool) -> String:
	if m == null or m.get_surface_count() == 0:
		return "empty mesh"
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var tans: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if verts.is_empty() or idx.is_empty():
			return "surface %d has no verts/indices" % s
		if nrms.size() != verts.size() or uvs.size() != verts.size() or tans.size() != verts.size() * 4:
			return "surface %d attribute size mismatch" % s
		for v in verts:
			if not v.is_finite():
				return "surface %d has NaN/Inf vertex" % s
		for n in nrms:
			if not n.is_finite():
				return "surface %d has NaN normal" % s
		for uv in uvs:
			if not uv.is_finite():
				return "surface %d has invalid UV" % s
		for t in tans:
			if not is_finite(t):
				return "surface %d has invalid tangent" % s
		if expect_skinned:
			var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var bw: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			if bi.size() != verts.size() * 4 or bw.size() != verts.size() * 4:
				return "surface %d missing skinning arrays" % s
	return ""
