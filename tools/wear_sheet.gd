extends Node3D
## Contact sheet of outfit items as WORN: one kitten per item, seen from the
## front three-quarter and from behind, in daylight, so the fit and finish of
## every garment can be checked at a glance (icon_sheet shows the wardrobe
## pictures instead).
##
##   godot --path . res://tools/wear_sheet.tscn -- --shapes=pumpkin_cape,hoodie --shot=worn.png
##
## Options: --breed=munchkin    any kittens/breeds/*.tres (default ginger_tabby)
##          --all-colours       every colourway, not just the first
##          --close             head and shoulders only (hats, faces, mouth items)
##          --back              one big view from behind and above (capes, wings)
##          --anim=walk         idle (default), walk, run, sit or loaf
##          --cols=4            items per row
##          --frames=10         take the picture sooner (45), for a computer without a GPU

var _shot := ""
var _frames := 0
var _shoot_at := 45


func _ready() -> void:
	var shapes := PackedStringArray()
	var breed := "ginger_tabby"
	var all_colours := false
	var close := false
	var back := false
	var anim := Kitten.Anim.IDLE
	var cols := 4
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.substr(7)
		elif a.begins_with("--shapes="):
			shapes = a.substr(9).split(",")
		elif a.begins_with("--breed="):
			breed = a.substr(8)
		elif a == "--all-colours":
			all_colours = true
		elif a == "--back":
			back = true
		elif a == "--close":
			close = true
		elif a.begins_with("--frames="):
			_shoot_at = maxi(3, int(a.substr(9)))
		elif a.begins_with("--cols="):
			cols = maxi(1, int(a.substr(7)))
		elif a.begins_with("--anim="):
			match a.substr(7):
				"walk": anim = Kitten.Anim.WALK
				"run": anim = Kitten.Anim.RUN
				"sit": anim = Kitten.Anim.SIT
				"loaf": anim = Kitten.Anim.LOAF

	var items: Array[Dictionary] = []
	var seen := {}
	for it in OutfitCatalog.items():
		if int(it.slot) == OutfitCatalog.Slot.COAT:
			continue
		if not shapes.is_empty() and not str(it.shape) in shapes:
			continue
		if not all_colours and seen.has(it.shape):
			continue
		seen[it.shape] = true
		items.append(it)

	_build_lights()
	var br := load("res://kittens/breeds/%s.tres" % breed) as KittenBreed
	# One kitten first, to measure her for the grid spacing.
	var probe := _kitten(br, anim)
	var h := probe.get_head_height() * MoveMetrics.KITTEN_SCALE
	var length := float(probe.info.get("body_length", 0.3)) * MoveMetrics.KITTEN_SCALE
	probe.queue_free()
	var pair_w := length * 2.6
	var cell := Vector2(pair_w + length * 0.5, h * 1.75)
	# Close-ups: one kitten per item, nearly facing us, rows overlapping (heads only).
	if close:
		cell = Vector2(h * 1.3, h * 1.05)
	elif back:
		cell = Vector2(length * 2.4, h * 1.5)
	for i in items.size():
		var it := items[i]
		var origin := Vector3((i % cols) * cell.x, -(i / cols) * cell.y, (i / cols) * length * 2.0)
		for view in (1 if close or back else 2):
			var k := _kitten(br, anim)
			k.position = origin + (Vector3.ZERO if close or back else Vector3((view - 0.5) * pair_w * 0.5, 0.0, 0.0))
			k.rotation.y = PI + 0.7 if back else ((-0.4 if close else -0.65) if view == 0 else PI + 0.55)
			OutfitBuilder.dress(k, {OutfitCatalog.SLOT_NAMES[int(it.slot)]: it.id})
		var lab := Label3D.new()
		lab.text = str(it.name)
		lab.font_size = 56
		lab.outline_size = 10
		lab.pixel_size = h * 0.0016
		lab.modulate = Color(0.30, 0.18, 0.32)
		lab.outline_modulate = Color(1, 1, 1, 0.9)
		lab.no_depth_test = true
		lab.position = origin + (Vector3(0.0, h * 0.12, length * 1.2) if close else Vector3(0.0, -h * 0.1, length))
		add_child(lab)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var rows := ceili(float(items.size()) / cols)
	var grid := Vector2(mini(items.size(), cols) * cell.x, rows * cell.y)
	var centre := Vector3((mini(items.size(), cols) - 1) * cell.x * 0.5, -(rows - 1) * cell.y * 0.5 + h * 0.45, 0.0)
	var aspect := 1600.0 / 960.0
	cam.size = maxf(grid.y, grid.x / aspect) * 1.02
	if close:
		# Frame the heads: from her chin to just above her ears, row by row.
		cam.size = maxf(rows * cell.y + h * 0.25, grid.x / aspect) * 1.02
		centre += Vector3(0.0, h * 0.42, (rows - 1) * length)
	cam.rotation = Vector3(-0.55 if back else -0.22, 0.0, 0.0)
	cam.position = centre + cam.basis * Vector3(0.0, 0.0, 30.0)
	add_child(cam)
	cam.make_current()


func _kitten(br: KittenBreed, anim: Kitten.Anim) -> Kitten:
	var k := Kitten.new()
	k.breed = br
	k.fur_quality = 2
	k.anim = anim
	k.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE
	add_child(k)
	if k.info.is_empty():
		k.rebuild()
	return k


func _build_lights() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.97, 0.92, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.86, 0.95)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)


func _process(_delta: float) -> void:
	_frames += 1
	if _shot != "" and _frames == _shoot_at:
		var img := get_viewport().get_texture().get_image()
		print("wear sheet -> %s %s" % [_shot, error_string(img.save_png(_shot))])
		get_tree().quit()
