extends Control
## Contact sheet of every outfit picture the wardrobe shows (OutfitIcons), on
## the same rarity-coloured cards, so all of them can be checked at a glance.
##
##   godot --path . res://tools/icon_sheet.tscn -- --shot=sheet.png
##   (--slot=3 shows just one wardrobe tab, bigger; --shapes=pumpkin_hat,rose
##   shows just those shapes, in every colourway, bigger; --one keeps one
##   colourway per shape)

const LABEL := 11

var _ids: Array[String] = []
var _shot := ""
var _frames := 0
var _cell := Vector2(100, 96)
var _cols := 16


func _ready() -> void:
	var only := -1
	var shapes: PackedStringArray = []
	var one := false
	var seen := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.substr(7)
		elif a.begins_with("--shapes="):
			shapes = a.substr(9).split(",")
		elif a == "--one":
			one = true
		elif a.begins_with("--slot="):
			only = int(a.substr(7))
	for it in OutfitCatalog.items():
		if (only < 0 or int(it.slot) == only) and (shapes.is_empty() or str(it.shape) in shapes) \
				and not (one and seen.has(it.shape)):
			seen[it.shape] = true
			_ids.append(it.id)
	if only >= 0 or not shapes.is_empty():
		_cell = Vector2(150, 150)
		_cols = 10
	for id in _ids:
		OutfitIcons.request(id)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready_count() -> int:
	var n := 0
	for id in _ids:
		if OutfitIcons._icons.has(id):
			n += 1
	return n


func _process(_delta: float) -> void:
	_frames += 1
	queue_redraw()
	var done := _ready_count() == _ids.size()
	if _shot != "" and (done or _frames > 1800):
		var path := _shot
		_shot = ""
		# A few more frames so the last sheet is on screen, then save and quit.
		await get_tree().process_frame
		await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		print("icon sheet: %d/%d ready in %d frames, %s -> %s %s" % [_ready_count(), _ids.size(), _frames,
			str(OutfitIcons.stats), path, error_string(img.save_png(path))])
		get_tree().quit(0 if done else 1)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.97, 0.92, 0.95))
	var font := UiTheme.font_regular()
	for i in _ids.size():
		var item := OutfitCatalog.get_item(_ids[i])
		var r := Rect2(Vector2(i % _cols, i / _cols) * _cell + Vector2(4, 4), _cell - Vector2(8, 8 + LABEL + 2))
		var rc: Color = OutfitCatalog.RARITY_COLORS[item.rarity]
		draw_rect(r, rc.lerp(Color.WHITE, 0.62))
		draw_rect(r, rc, false, 2.0)
		var pic := OutfitIcons._icons.get(_ids[i]) as Texture2D
		if pic:
			var s := minf(r.size.x, r.size.y)
			draw_texture_rect(pic, Rect2(r.get_center() - Vector2(s, s) * 0.5, Vector2(s, s)), false)
		draw_string(font, Vector2(r.position.x, r.end.y + LABEL), str(item.name), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, LABEL, Color(0.3, 0.2, 0.3))
