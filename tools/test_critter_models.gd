extends SceneTree
## godot --headless --script tools/test_critter_models.gd -- --fresh
## Verify the same catalog entries, mesh surfaces and poses used by the world and book.

var failures := 0
var total := 0
var surfaces := 0


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, issue: String) -> void:
	if ok:
		return
	print("FAIL ", issue)
	failures += 1


func _check_hooves(id: String, pos: PackedVector3Array) -> void:
	# Hoofed builds the body around the origin with +Z forward. Each sole
	# must have a flat contact patch of its own, clear of the other legs.
	var contacts := [0, 0, 0, 0]
	var stance := AABB()
	for p in pos:
		if absf(p.y) > 0.0001:
			continue
		var foot := (1 if p.x > 0 else 0) + (2 if p.z > 0 else 0)
		contacts[foot] += 1
		stance = stance.expand(p)
	_check(contacts.min() >= 3, id + " missing a grounded hoof")
	_check(stance.size.z > 1.5 * stance.size.x, id + " fore and hind hooves too close")


func _run() -> void:
	_check_cancelled_load()
	var book = load("res://world/ui/pictures.res")
	var actor = load("res://world/critters/critter.gd")
	_check_pet_prompts(actor)
	var ids := {}
	for entry in CritterCatalog.ALL:
		var id: String = entry.id
		_check(not ids.has(id), id + " duplicate")
		ids[id] = true
		var model := CritterModels.build(id)
		var shape := model.get_node("Shape") as Node3D
		_check(shape.has_node("body"), id + " missing body")
		var bounds := AABB()
		var verts := 0
		var eyes := 0
		var feather_verts := 0
		var animal = actor.new()
		for node: Node3D in shape.get_children():
			animal._parts.append([node, node.transform, str(node.name)])
			var mi := node.get_child(0) as MeshInstance3D
			_check(mi.mesh.get_surface_count() == 1 and mi.material_override == CritterKit.material(), id + " material")
			surfaces += 1
			var a := mi.mesh.surface_get_arrays(0)
			var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if node.name == "body" and id in ["pegasus", "white_stag", "fawn", "unicorn_foal",
					"mountain_goat", "qilin", "okapi"]:
				_check_hooves(id, pos)
			var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var detail: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
			var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			_check(indices.size() > 0 and indices.size() % 3 == 0, id + " missing triangles")
			for idx in indices:
				if idx < 0 or idx >= pos.size():
					_check(false, id + " invalid triangle")
					break
			for i in pos.size():
				if not (pos[i].is_finite() and normals[i].is_normalized() and uv[i].is_finite() and detail[i].is_finite()):
					_check(false, id + " invalid vertex on " + node.name)
					break
				if uv[i].x >= CritterKit.Finish.EYE:
					eyes += 1
				elif uv[i].x == CritterKit.Finish.DOWN and detail[i] != Vector2.ZERO:
					_check(absf(detail[i].x) <= 1.001 and detail[i].y >= 1.0 and detail[i].y <= 2.0, id + " feather coordinates")
					feather_verts += 1
				var p := shape.transform * (node.transform * (mi.transform * pos[i]))
				bounds = AABB(p, Vector3.ZERO) if verts == 0 else bounds.expand(p)
				verts += 1
		_check(eyes > 0, id + " missing eyes")
		if id in ["golden_eagle", "hummingbird", "swift"]:
			_check(feather_verts > 0, id + " missing feather detail")
		_check(entry.size >= 0.37, id + " too small to spot")
		_check(is_equal_approx(bounds.get_longest_axis_size(), entry.size), id + " size")
		_check(absf(bounds.end.y - model.get_meta("height")) < 0.0001, id + " top")
		_check(absf(bounds.position.y - model.get_meta("bottom")) < 0.0001, id + " feet")
		_check(verts == model.get_meta("verts"), id + " vertex count")
		_check(verts <= [0, 3500, 5000, 6000, 8000][entry.stars] * entry.get("group", 1), id + " vertex budget")
		total += verts
		for excitement in [0.0, 1.0]:
			animal._excite = excitement
			for tick in 12:
				animal._t = tick * 0.31
				animal._animate()
				for part in animal._parts:
					_check(part[0].transform.is_finite() and part[0].position.is_equal_approx(part[1].origin), id + " animation pivot")
		animal.free()
		model.free()
		var portrait := Image.new()
		var key := "shot_critter:" + id
		_check(book.pics.has(key) and portrait.load_webp_from_buffer(book.pics[key]) == OK
				and portrait.get_used_rect().has_area(), id + " portrait")
	_check(ids.size() == 100, "roster size")
	print("%d critters, %d surfaces, %d vertices, %d failures" % [ids.size(), surfaces, total, failures])
	quit(1 if failures else 0)


func _check_cancelled_load() -> void:
	var island = load("res://world/islands/island.gd").new()
	var parent := Node3D.new()
	var pending := CritterModels.build("octopus")
	var placed := CritterModels.build("pelican")
	island._critter_models = {"octopus": pending, "pelican": placed}
	parent.add_child(placed)
	island.free()
	_check(not is_instance_valid(pending), "model leaked on cancelled arrival")
	_check(is_instance_valid(placed), "placed model freed on cancelled arrival")
	parent.free()


func _check_pet_prompts(actor: Script) -> void:
	# The bobbing paw must clear the animal even on flowers and nesting mounds.
	for id in ["ladybug", "honeybee", "turtle_hatchlings"]:
		var animal = actor.new()
		animal.critter_id = id
		root.add_child(animal)
		animal._become_friend()
		var top: float = animal.model.global_position.y + animal.height()
		_check(animal._pet.prompt_position().y - top >= 0.59, id + " pet prompt overlaps the animal")
		animal.free()
