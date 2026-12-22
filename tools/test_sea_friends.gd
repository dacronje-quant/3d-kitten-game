extends SceneTree
## godot --headless --script tools/test_sea_friends.gd -- --fresh
## Verify both the selectable rides and the whale used outside the picker.

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", detail)


func _check_mesh(mesh: ArrayMesh, id: String) -> int:
	_check(mesh.get_surface_count() == 1, id + " draw surfaces")
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var lens: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var eyes := 0
	for i in v.size():
		if not (v[i].is_finite() and n[i].is_normalized() and uv[i].is_finite() and lens[i].is_finite()):
			_check(false, id + " invalid vertex")
			break
		if uv[i].x >= CritterKit.Finish.EYE:
			eyes += 1
	return eyes


func _run() -> void:
	var rides = load("res://world/rides/dolphin.gd")
	var picker = load("res://world/rides/ride_picker.gd")
	var book = load("res://world/ui/pictures.res")
	var atlas := {}
	var count := 0
	for row in picker.RIDES:
		_check(row[0] in rides.ALL_KINDS, "missing ride " + str(row[0]))
	for row in picker.SKINS:
		_check(row[0] in rides.SKIN_PALETTES, "missing palette " + str(row[0]))
	for kind: String in rides.ALL_KINDS + ["whale"]:
		for skin: String in rides.SKIN_PALETTES:
			var id := kind + ":" + skin
			var model := SeaFriendModel.new(kind, skin, rides.SKIN_PALETTES[skin])
			var eyes := 0
			for mi: MeshInstance3D in model.get_children():
				_check(mi.material_override == CritterKit.material(), id + " material")
				eyes += _check_mesh(mi.mesh, id)
			_check(eyes > 0, id + " missing eyes")
			_check(model.paddles.size() == (4 if kind == "turtle" else 0), id + " paddles")
			_check(model.seat.is_finite() and model.seat.y + model.position.y > 0.62, id + " saddle")
			var pivot := model.tail.position
			for t in 12:
				model.stroke(t * 0.48)
				_check(model.tail.transform.is_finite() and model.tail.position == pivot, id + " tail pivot")
			model.free()
			count += 1
			if kind in rides.ALL_KINDS:
				var pic := Image.new()
				var bytes: PackedByteArray = book.pics.get("shot_ride:" + id, PackedByteArray())
				_check(not bytes.is_empty() and pic.load_webp_from_buffer(bytes) == OK and pic.get_used_rect().has_area(), id + " portrait")
				_check(not atlas.has(hash(bytes)), id + " duplicate portrait")
				atlas[hash(bytes)] = id
	var life = load("res://world/ocean/sea_life.gd")
	life.ensure_shared_assets()
	for mesh in [life._wild_dolphin_mesh, life._wild_whale_mesh, life._manta_mesh,
			life._fish_mesh, life._gull_mesh, life._jelly_mesh]:
		_check(_check_mesh(mesh, "wildlife") > 0, "wildlife eyes")
	print("%d rides and skins, %d portraits, 6 wild species, %d failures" % [count, atlas.size(), failures])
	quit(1 if failures else 0)
