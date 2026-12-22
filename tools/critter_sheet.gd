extends Node
## The hidden critters on a picture sheet, each in its own little studio, to check how
## they look after a change:
##   godot --path . res://tools/critter_sheet.tscn -- --place=home_meadow --shot=meadow.png
##   (or --from=1 --to=24, or --ids=bunny,frog; --yaw=2.5 turns them round; --big for
##   bigger pictures)

const COLS := 6
var _cell := Vector2i(300, 300)
const LABEL_H := 44


func _ready() -> void:
	var place := ""
	var from := 1
	var to := 100
	var ids := PackedStringArray()
	var shot := ""
	var yaw := 0.55
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			place = a.substr(8)
		elif a.begins_with("--from="):
			from = int(a.substr(7))
		elif a.begins_with("--to="):
			to = int(a.substr(5))
		elif a.begins_with("--ids="):
			ids = a.substr(6).split(",")
		elif a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--yaw="):
			yaw = float(a.substr(6))
		elif a == "--big":
			_cell = Vector2i(460, 460)
	var list: Array[Dictionary] = []
	for c in CritterCatalog.ALL:
		if (ids.is_empty() or ids.has(c.id)) and (place == "" or c.place == place) and c.n >= from and c.n <= to:
			list.append(c)
	var cols := mini(COLS, list.size())
	var rows := ceili(list.size() / float(cols))
	var sheet := SubViewport.new()
	sheet.size = Vector2i(cols * _cell.x + 20, rows * (_cell.y + LABEL_H) + 66)
	sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sheet)
	var bg := ColorRect.new()
	bg.color = Color(0.86, 0.92, 0.98)
	bg.size = sheet.size
	sheet.add_child(bg)
	var title := Label.new()
	title.text = "Hidden critters: " + (CritterCatalog.place_name(place) if place != "" else "#%d to #%d" % [list[0].n, list[-1].n])
	title.position = Vector2(14, 8)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.25, 0.22, 0.35))
	sheet.add_child(title)
	var total := 0
	for i in list.size():
		var c: Dictionary = list[i]
		var at := Vector2(10 + (i % cols) * _cell.x, 60 + (i / cols) * (_cell.y + LABEL_H))
		var card := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.75)
		sb.set_corner_radius_all(18)
		card.add_theme_stylebox_override("panel", sb)
		card.position = at + Vector2(4, 4)
		card.size = Vector2(_cell) + Vector2(-8, LABEL_H - 8)
		sheet.add_child(card)
		var box := SubViewportContainer.new()
		box.stretch = true
		box.position = at + Vector2(6, 6)
		box.size = Vector2(_cell) - Vector2(12, 12)
		sheet.add_child(box)
		var vp := UiStage.new_studio()
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		box.add_child(vp)
		var model := CritterModels.build(c.id)
		CritterKit.fluff_up(model)
		var piv := Node3D.new()
		vp.add_child(piv)
		piv.add_child(model)
		var verts: int = model.get_meta("verts", 0)
		total += verts
		var cam := Camera3D.new()
		cam.fov = 30.0
		vp.add_child(cam)
		var aabb := _box(model)
		UiStage.frame_camera(cam, aabb, Vector2(yaw, 0.32), 1.0, [0.0], 0.98)
		var name_label := Label.new()
		name_label.text = "#%d %s  %s" % [c.n, c.name, "*".repeat(c.stars)]
		name_label.position = at + Vector2(14, _cell.y - 6)
		name_label.add_theme_font_size_override("font_size", 19)
		name_label.add_theme_color_override("font_color", Color(0.22, 0.2, 0.3))
		sheet.add_child(name_label)
		var info := Label.new()
		info.text = "%s · %d verts · %s m" % [CritterCatalog.KIND_NAMES[c.kind], verts, str(c.size)]
		info.position = at + Vector2(14, _cell.y + 16)
		info.add_theme_font_size_override("font_size", 14)
		var over: bool = verts > [0, 3500, 5000, 6000, 8000][c.stars] * int(c.get("group", 1))
		info.add_theme_color_override("font_color", Color(0.85, 0.2, 0.2) if over else Color(0.45, 0.45, 0.55))
		sheet.add_child(info)
	print("critter sheet: %d critters, %d vertices" % [list.size(), total])
	if shot != "":
		for _f in 12:
			await RenderingServer.frame_post_draw
		sheet.get_texture().get_image().save_png(shot)
		print("saved ", shot)
		get_tree().quit()


## The box round everything in the model, in its own space.
func _box(model: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var xf := model.global_transform.affine_inverse() * mi.global_transform
		var b := xf * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out
