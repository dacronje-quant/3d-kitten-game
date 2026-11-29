extends SceneTree
## Headless smoke test: builds every breed and reports mesh size and build time.
## godot --headless --path . --script res://tools/test_kitten_build.gd

func _init() -> void:
	var dir := DirAccess.open("res://kittens/breeds")
	var failures := 0
	for f in dir.get_files():
		var file := f.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var breed: KittenBreed = load("res://kittens/breeds/" + file)
		var t0 := Time.get_ticks_usec()
		var res := KittenBuilder.new(breed).build()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var verts := 0
		var tris := 0
		for s in res.mesh.get_surface_count():
			var arr := res.mesh.surface_get_arrays(s)
			verts += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var ok := res.mesh.get_surface_count() >= 3 and res.bone_names.size() == 28
		if not ok:
			failures += 1
		print("%-16s %s  surfaces=%d verts=%d tris=%d  %.1f ms" % [breed.display_name,
			"OK " if ok else "BAD", res.mesh.get_surface_count(), verts, tris, ms])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
