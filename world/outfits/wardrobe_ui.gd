class_name WardrobeUI
extends Control
## Picture tabs and a scrolling collection beside the live kitten preview.
## Drawing and hit testing use the same rectangles, including during scrolling.

signal closed
signal edit_cat_requested

const TABS := ["Hats", "Face", "Mouth", "Neck", "Back", "Paws", "Coats"]
const INK := Color("343051")
const TEAL := Color("0e9989")
const GRID_TOP := 184.0
const CHIP := 112.0
const GAP := 14.0
const ROW_GAP := 10.0
const FOOTER_H := 88.0

var slot := 0
var _scroll := 0.0
var _scroll_vel := 0.0
var _open_t := 0.0
var _drag_start := Vector2.ZERO
var _dragging := false
var _moved := 0.0
var _grid_clip: _WardrobeGridClip
var _icon_version := -1
var _was_fading := false

const TAB_ITEMS := ["crown_golden", "heart_glasses_cherry", "lollipop_rainbow", "bow_tie_cherry", "butterfly_wings_sunny", "sneakers_cherry", "coat_rainbow"]
const TAB_COLS := [Color(1.0, 0.56, 0.72), Color(0.40, 0.72, 1.0), Color(1.0, 0.70, 0.34), Color(0.66, 0.52, 1.0), Color(0.34, 0.80, 0.62), Color(0.98, 0.48, 0.54), Color(0.36, 0.66, 0.96)]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid_clip = _WardrobeGridClip.new()
	_grid_clip.owner_ui = self
	_grid_clip.clip_contents = true
	_grid_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The item pictures are drawn a little smaller than they are rendered.
	_grid_clip.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_grid_clip)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wardrobe-slot="):
			slot = clampi(int(a.substr(16)), 0, OutfitCatalog.SLOT_NAMES.size() - 1)
	_fit()
	_prefetch_icons()
	get_viewport().size_changed.connect(_fit)
	Game.outfit_changed.connect(_on_outfit_changed)


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.disconnect(_fit)
	if is_instance_valid(Game) and Game.outfit_changed.is_connected(_on_outfit_changed):
		Game.outfit_changed.disconnect(_on_outfit_changed)


func _on_outfit_changed() -> void:
	queue_redraw()
	if _grid_clip:
		_grid_clip.queue_redraw()


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	_scroll = clampf(_scroll, 0.0, _max_scroll())
	_sync_clip_rect()
	queue_redraw()
	if _grid_clip:
		_grid_clip.queue_redraw()


func panel_rect() -> Rect2:
	return Rect2(Vector2(24, 98), Vector2(maxf(size.x * 0.44, 620.0), size.y - 122.0))


func _grid_rect() -> Rect2:
	var r := panel_rect()
	return Rect2(r.position + Vector2(19, GRID_TOP), Vector2(r.size.x - 38, r.size.y - GRID_TOP - FOOTER_H))


func _sync_clip_rect() -> void:
	if _grid_clip == null:
		return
	var gr := _grid_rect()
	var slide := (1.0 - UiTheme.ease_out_back(_open_t)) * -42.0
	_grid_clip.position = gr.position + Vector2(slide, 0.0)
	_grid_clip.size = gr.size


func _tab_rect(i: int) -> Rect2:
	var r := panel_rect()
	var step := (r.size.x - 40.0) / TABS.size()
	return Rect2(r.position + Vector2(24.0 + i * step, 78.0), Vector2(step - 8.0, 94.0))


func _tab_center(i: int) -> Vector2:
	return _tab_rect(i).get_center()


func _close_center() -> Vector2:
	var r := panel_rect()
	return Vector2(r.end.x - 46, r.position.y + 46)


func _edit_cat_rect() -> Rect2:
	var r := panel_rect()
	return Rect2(Vector2(r.end.x - 207.0, r.end.y - 76.0), Vector2(182.0, 56.0))


func _columns() -> int:
	return maxi(1, int((_grid_rect().size.x - 12.0) / (CHIP + GAP)))


## Queues pictures for everything in this tab, so they are ready as she scrolls.
func _prefetch_icons() -> void:
	for id in _slot_items():
		OutfitIcons.request(id)


func _slot_items() -> Array[String]:
	var out: Array[String] = [""]
	for it in OutfitCatalog.items():
		if it.slot == slot and Game.owned.has(it.id):
			out.append(it.id)
	return out


## Show whole rows at rest. Taller screens get more rows at the same touch size.
func _row_pitch() -> float:
	var usable := _grid_rect().size.y - 16.0 + ROW_GAP
	return usable / maxf(1, roundf(usable / (CHIP + 4.0)))


func _chip_local_rect(i: int) -> Rect2:
	var cols := _columns()
	var left := (_grid_rect().size.x - 10.0 - cols * (CHIP + GAP) + GAP) * 0.5
	var o := Vector2(left + (i % cols) * (CHIP + GAP), 8.0 + (i / cols) * _row_pitch() - _scroll)
	return Rect2(o, Vector2(CHIP, _row_pitch() - ROW_GAP))


func _max_scroll() -> float:
	var rows := ceili(float(_slot_items().size()) / _columns())
	var view_h := _grid_rect().size.y
	return maxf(0.0, 16.0 + rows * _row_pitch() - ROW_GAP - view_h)


func _process(delta: float) -> void:
	var dirty := false
	if _open_t < 1.0:
		_open_t = minf(1.0, _open_t + delta / 0.22)
		dirty = true
	if not _dragging and absf(_scroll_vel) > 1.0:
		_scroll = clampf(_scroll + _scroll_vel * delta, 0.0, _max_scroll())
		_scroll_vel *= exp(-delta * 8.5)
		if _scroll <= 0.0 or _scroll >= _max_scroll():
			_scroll_vel = 0.0
		dirty = true
	# Draw the fully opaque frame even if a slow device skipped over the
	# end of a coat portrait's fade.
	var fading := OutfitIcons.fading()
	if OutfitIcons.version != _icon_version or fading or _was_fading:
		_icon_version = OutfitIcons.version
		dirty = true
	_was_fading = fading
	if dirty:
		_sync_clip_rect()
		queue_redraw()
		if _grid_clip:
			_grid_clip.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var pos := Vector2.INF
	var pressed := false
	var released := false
	if event is InputEventScreenTouch:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		if panel_rect().has_point(event.position):
			var step := _row_pitch()
			_scroll = clampf(_scroll + (-step if event.button_index == MOUSE_BUTTON_WHEEL_UP else step), 0.0, _max_scroll())
			_scroll_vel = 0.0
			queue_redraw()
			if _grid_clip:
				_grid_clip.queue_redraw()
			get_viewport().set_input_as_handled()
		return
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _dragging:
		var rel: Vector2 = event.relative
		_scroll = clampf(_scroll - rel.y, 0.0, _max_scroll())
		_scroll_vel = clampf(-rel.y * 28.0, -2400.0, 2400.0)
		_moved += rel.length()
		queue_redraw()
		if _grid_clip:
			_grid_clip.queue_redraw()
		return
	if released and not panel_rect().has_point(pos):
		_dragging = false
	if pos == Vector2.INF or not panel_rect().has_point(pos):
		return
	get_viewport().set_input_as_handled()
	if pressed:
		_dragging = true
		_scroll_vel = 0.0
		_moved = 0.0
		_drag_start = pos
	elif released:
		_dragging = false
		if _moved < 18.0:
			_tap(pos)


func _tap(p: Vector2) -> void:
	if p.distance_to(_close_center()) < 38.0:
		Sfx.play("click")
		closed.emit()
		return
	if _edit_cat_rect().has_point(p):
		Sfx.play("click", null, 1.15)
		edit_cat_requested.emit()
		return
	for i in OutfitCatalog.SLOT_NAMES.size():
		if _tab_rect(i).grow(3.0).has_point(p):
			slot = i
			_scroll = 0.0
			_scroll_vel = 0.0
			_prefetch_icons()
			Sfx.play("click", null, 1.2)
			queue_redraw()
			if _grid_clip:
				_grid_clip.queue_redraw()
			return
	var gr := _grid_rect()
	if not gr.has_point(p):
		return
	var local_p := p - gr.position
	var list := _slot_items()
	if list.size() == 1 and not Game.equipped.has(OutfitCatalog.SLOT_NAMES[slot]):
		return
	for i in list.size():
		if _chip_local_rect(i).has_point(local_p):
			if list[i] == "":
				Game.unequip(OutfitCatalog.SLOT_NAMES[slot])
			else:
				Game.equip(list[i])
			Sfx.play("sparkle", null, 1.2, -6.0)
			queue_redraw()
			if _grid_clip:
				_grid_clip.queue_redraw()
			return


func _draw() -> void:
	var slide := (1.0 - UiTheme.ease_out_back(_open_t)) * -42.0
	draw_set_transform(Vector2(slide, 0.0), 0.0, Vector2.ONE)
	var r := panel_rect()
	UiTheme.draw_story_rect(self, r, Color("fff9ed"), Color("fffefa"), 40, 9.0,
		{"border_w": 5, "shadow": 23, "lip": Color("c5b6d8"), "sheen": 0.0})
	var font := UiTheme.font_bold()
	var hook := r.position + Vector2(52, 38)
	draw_arc(hook - Vector2(0, 7), 8, PI, TAU + PI * 0.5, 22, TEAL, 5.0, true)
	draw_polyline(PackedVector2Array([hook + Vector2(0, 1), hook + Vector2(-23, 15),
		hook + Vector2(23, 15), hook + Vector2(0, 1)]), TEAL, 5.0, true)
	_draw_star4(self, hook + Vector2(18, -9), 8.0, Color("ffae3a"))
	draw_string(font, r.position + Vector2(90, 55), "Wardrobe", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, INK)
	var count := "%d / %d" % [Game.owned.size(), OutfitCatalog.count()]
	var capsule := Rect2(r.end.x - 258, r.position.y + 21, 160, 43)
	UiTheme.draw_glass_rect(self, capsule, Color("eee6fc"), Color("ddd2f4"), 22, 0, 2)
	_draw_star4(self, capsule.position + Vector2(23, 21), 11, Color("8765c7"))
	draw_string(font, capsule.position + Vector2(36, 30), count, HORIZONTAL_ALIGNMENT_CENTER, 112, 23, INK)
	UiTheme.draw_close(self, _close_center(), 28.0)

	for i in TABS.size():
		var tab := _tab_rect(i)
		var active := i == slot
		var fill := (TAB_COLS[i] as Color).lerp(Color.WHITE, 0.42 if active else 0.78)
		UiTheme.draw_story_rect(self, tab, fill, INK if active else Color.WHITE, 21, 5.0,
			{"border_w": 3 if active else 2, "shadow": 4 if active else 0, "sheen": 0.07})
		var c := _tab_center(i) - Vector2(0, 14)
		var pic := OutfitIcons.icon(TAB_ITEMS[i])
		if pic:
			_picture(self, pic, c, 59.0 if active else 54.0)
		else:
			draw_slot_icon(self, i, c, 0.62, [INK, Color.WHITE], "coat" if i == OutfitCatalog.Slot.COAT else "")
		draw_string(font, tab.position + Vector2(2, 79), TABS[i], HORIZONTAL_ALIGNMENT_CENTER, tab.size.x - 4, 19, INK)

	var gr := _grid_rect()
	UiTheme.draw_glass_rect(self, gr, Color("e5def4"), Color("d7cde9"), 23, 0, 2)
	var max_s := _max_scroll()
	if max_s > 4.0:
		var track := Rect2(gr.end.x - 13, gr.position.y + 18, 7, gr.size.y - 36)
		var thumb_h := maxf(36.0, track.size.y * gr.size.y / (gr.size.y + max_s))
		var ty := track.position.y + (_scroll / max_s) * (track.size.y - thumb_h)
		UiTheme.draw_glass_rect(self, track, Color("d1c4e6"), Color.TRANSPARENT, 4, 0, 0)
		UiTheme.draw_glass_rect(self, Rect2(track.position.x, ty, 7, thumb_h), Color("8c73be"), Color.TRANSPARENT, 4, 0, 0)

	var id: String = Game.equipped.get(OutfitCatalog.SLOT_NAMES[slot], "")
	var item := OutfitCatalog.get_item(id)
	var name_text := str(item.get("name", "Nothing worn"))
	var er := _edit_cat_rect()
	var swatch := Vector2(r.position.x + 48, er.get_center().y - 2)
	if not item.is_empty():
		draw_circle(swatch, 16, INK, true, -1, true)
		draw_circle(swatch, 13, Color.WHITE, true, -1, true)
		draw_circle(swatch, 10.5, item.colors[0], true, -1, true)
	else:
		_none(self, swatch, 13)
	var room := er.position.x - swatch.x - 46.0
	var fs := UiTheme.fit_size(name_text, 28, room)
	draw_string(font, swatch + Vector2(26, fs * 0.34), name_text, HORIZONTAL_ALIGNMENT_LEFT, room, fs, INK)
	UiTheme.draw_story_rect(self, er, Color("52e1c6"), Color.WHITE, 25, 5.0,
		{"border_w": 3, "shadow": 5, "lip": TEAL, "sheen": 0.1})
	KidUi.draw_icon(self, "pencil", er.position + Vector2(33, 25), 17.0, Color(1.0, 0.86, 0.40))
	draw_string(font, er.position + Vector2(55, 35), "Edit cat", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _picture(canvas: CanvasItem, tex: Texture2D, center: Vector2, side: float, opacity := 1.0) -> void:
	var box := Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	var shadow := Rect2(box.position + Vector2(0, side * 0.042), box.size)
	canvas.draw_texture_rect(tex, shadow, false, Color(0.24, 0.12, 0.39, 0.17 * opacity))
	canvas.draw_texture_rect(tex, box, false, Color(1, 1, 1, opacity))


static func _none(canvas: CanvasItem, c: Vector2, radius: float) -> void:
	var d := Vector2(1, -1).normalized() * radius
	var stroke := maxf(3, radius * 0.18)
	canvas.draw_arc(c, radius, 0, TAU, 36, Color("807298"), stroke, true)
	canvas.draw_line(c - d, c + d, Color("807298"), stroke, true)


func _draw_grid_contents(canvas: CanvasItem) -> void:
	var list := _slot_items()
	var view_h := _grid_rect().size.y
	var equipped: String = Game.equipped.get(OutfitCatalog.SLOT_NAMES[slot], "")
	if list.size() == 1 and equipped == "":
		var c := _grid_clip.size * 0.5
		var sample := OutfitIcons.icon(TAB_ITEMS[slot])
		if sample:
			_picture(canvas, sample, c - Vector2(0, 54), 142.0)
		else:
			draw_slot_icon(canvas, slot, c - Vector2(0, 54), 1.25, [TEAL, Color.WHITE], "")
		canvas.draw_string(UiTheme.font_bold(), Vector2(0, c.y + 60), "Open treasure chests to find outfits!",
			HORIZONTAL_ALIGNMENT_CENTER, _grid_clip.size.x, 25, INK)
		return
	for i in list.size():
		var cr := _chip_local_rect(i)
		if cr.end.y < -10.0 or cr.position.y > view_h + 10.0:
			continue
		var id := list[i]
		var worn := equipped == id
		var item := OutfitCatalog.get_item(id)
		var rarity := int(item.get("rarity", 0))
		var rc: Color = OutfitCatalog.RARITY_COLORS[rarity]
		var fill := rc.lerp(Color.WHITE, 0.79 if rarity == 0 else 0.59)
		UiTheme.draw_story_rect(canvas, cr, Color("d4fff0") if worn else fill,
			TEAL if worn else Color.WHITE, 22, 4.0,
			{"border_w": 5 if worn else 3, "shadow": 3, "lip": TEAL if worn else rc, "sheen": 0.0})
		var center := cr.get_center() - Vector2(0, 2)
		if id == "":
			_none(canvas, center - Vector2(0, 11), 22)
			canvas.draw_string(UiTheme.font_bold(), cr.position + Vector2(0, cr.size.y * 0.5 + 32), "Off", HORIZONTAL_ALIGNMENT_CENTER, CHIP, 21, INK)
		else:
			var pic := OutfitIcons.icon(id)
			if pic:
				_picture(canvas, pic, center, minf(CHIP, cr.size.y) - 5.0, OutfitIcons.fade(id))
			elif not OutfitIcons.enabled():
				draw_slot_icon(canvas, slot, center, 1.06, item.colors, str(item.shape))
			else:
				canvas.draw_circle(center, CHIP * 0.21, Color(1, 1, 1, 0.55))
			if rarity >= OutfitCatalog.Rarity.EPIC:
				_draw_star4(canvas, cr.position + Vector2(17, 17), 10, rc.darkened(0.12))
		if worn:
			var tick := cr.end - Vector2(15, 15)
			canvas.draw_circle(tick, 17, Color.WHITE, true, -1, true)
			canvas.draw_circle(tick, 14.5, TEAL, true, -1, true)
			canvas.draw_polyline(PackedVector2Array([tick + Vector2(-7, -1), tick + Vector2(-1, 5),
				tick + Vector2(8, -6)]), Color.WHITE, 4.0, true)


## Simple, readable silhouettes per slot (and per item family), in the item's colours.
static func draw_slot_icon(canvas: CanvasItem, s: int, c: Vector2, k: float, colors: Array, shape: String) -> void:
	var a: Color = colors[0]
	var b: Color = colors[1]
	match s:
		OutfitCatalog.Slot.HAT:
			if shape in ["party_hat", "wizard_hat", "witch_hat", "santa_hat", "unicorn_horn"]:
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 22) * k, c + Vector2(26, 22) * k, c + Vector2(0, -32) * k]), a)
				canvas.draw_rect(Rect2(c + Vector2(-32, 18) * k, Vector2(64, 8) * k), b)
			elif shape in ["crown", "tiara"]:
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-28, 18) * k, c + Vector2(28, 18) * k, c + Vector2(28, -16) * k, c + Vector2(14, 0) * k, c + Vector2(0, -22) * k, c + Vector2(-14, 0) * k, c + Vector2(-28, -16) * k]), a)
				canvas.draw_circle(c + Vector2(0, 8) * k, 6.0 * k, b)
			elif shape == "pumpkin_hat":
				canvas.draw_circle(c + Vector2(-10, 4) * k, 18.0 * k, a)
				canvas.draw_circle(c + Vector2(10, 4) * k, 18.0 * k, a)
				canvas.draw_circle(c + Vector2(0, 4) * k, 19.0 * k, a.lightened(0.06))
				canvas.draw_rect(Rect2(c + Vector2(-4, -24) * k, Vector2(8, 12) * k), b)
				canvas.draw_circle(c + Vector2(-8, 2) * k, 4.0 * k, Color(1.0, 0.9, 0.25))
				canvas.draw_circle(c + Vector2(8, 2) * k, 4.0 * k, Color(1.0, 0.9, 0.25))
			elif shape == "ghost_hood":
				canvas.draw_circle(c + Vector2(0, -4) * k, 20.0 * k, a)
				canvas.draw_rect(Rect2(c + Vector2(-20, -4) * k, Vector2(40, 24) * k), a)
				canvas.draw_circle(c + Vector2(-7, -2) * k, 3.8 * k, Color(0.1, 0.1, 0.15))
				canvas.draw_circle(c + Vector2(7, -2) * k, 3.8 * k, Color(0.1, 0.1, 0.15))
			elif shape == "frog_hat":
				canvas.draw_circle(c + Vector2(0, 8) * k, 22.0 * k, a)
				for sx: float in [-1.0, 1.0]:
					canvas.draw_circle(c + Vector2(sx * 14, -12) * k, 9.0 * k, a)
					canvas.draw_circle(c + Vector2(sx * 14, -12) * k, 5.5 * k, Color.WHITE)
					canvas.draw_circle(c + Vector2(sx * 14, -12) * k, 2.8 * k, Color(0.1, 0.1, 0.12))
			elif shape == "mushroom_hat":
				var pts := PackedVector2Array()
				for i in 13:
					var ang := PI + PI * float(i) / 12.0
					pts.append(c + Vector2(cos(ang) * 30.0, sin(ang) * 24.0 + 10.0) * k)
				canvas.draw_colored_polygon(pts, a)
				canvas.draw_circle(c + Vector2(-10, -2) * k, 5.0 * k, Color.WHITE)
				canvas.draw_circle(c + Vector2(10, -4) * k, 4.5 * k, Color.WHITE)
				canvas.draw_circle(c + Vector2(0, -10) * k, 4.0 * k, Color.WHITE)
			elif shape == "astronaut_helmet":
				canvas.draw_circle(c, 24.0 * k, Color(a.r, a.g, a.b, 0.35))
				canvas.draw_arc(c, 24.0 * k, 0.0, TAU, 24, b, 4.0 * k, true)
				canvas.draw_rect(Rect2(c + Vector2(-18, 18) * k, Vector2(36, 7) * k), a)
			elif shape in ["bunny_ears", "antlers", "headphones", "halo", "bow", "devil_horns", "cat_ear_beanie"]:
				canvas.draw_circle(c + Vector2(-16, -4) * k, 15.0 * k, a)
				canvas.draw_circle(c + Vector2(16, -4) * k, 15.0 * k, a)
				canvas.draw_circle(c + Vector2(0, 2) * k, 7.0 * k, b)
			elif shape in ["top_hat", "chef_hat"]:
				canvas.draw_rect(Rect2(c + Vector2(-18, -28) * k, Vector2(36, 44) * k), a)
				canvas.draw_rect(Rect2(c + Vector2(-30, 14) * k, Vector2(60, 9) * k), a)
				canvas.draw_rect(Rect2(c + Vector2(-18, 4) * k, Vector2(36, 8) * k), b)
			elif shape in ["flower_crown", "easter_bonnet"]:
				for i in 5:
					canvas.draw_circle(c + Vector2(-28 + i * 14, 4 - absf(i - 2.0) * -3.0) * k, 9.0 * k, a if i % 2 == 0 else b)
			else:
				var pts := PackedVector2Array()
				for i in 13:
					var ang := PI + PI * i / 12.0
					pts.append(c + Vector2(cos(ang) * 28.0, sin(ang) * 26.0 + 12.0) * k)
				canvas.draw_colored_polygon(pts, a)
				canvas.draw_rect(Rect2(c + Vector2(-32, 10) * k, Vector2(64, 8) * k), b)
		OutfitCatalog.Slot.FACE:
			if shape == "eye_patch":
				canvas.draw_line(c + Vector2(-30, -14) * k, c + Vector2(30, 6) * k, a.lightened(0.2), 4.0 * k, true)
				canvas.draw_circle(c + Vector2(12, 4) * k, 14.0 * k, a)
				canvas.draw_circle(c + Vector2(18, -3) * k, 2.5 * k, Color(1.0, 0.85, 0.35))
			elif shape == "mustache":
				canvas.draw_circle(c + Vector2(-12, 2) * k, 11.0 * k, a)
				canvas.draw_circle(c + Vector2(12, 2) * k, 11.0 * k, a)
				canvas.draw_arc(c + Vector2(-22, -4) * k, 7.0 * k, 0.2, PI, 10, a, 5.0 * k, true)
				canvas.draw_arc(c + Vector2(22, -4) * k, 7.0 * k, 0.0, PI - 0.2, 10, a, 5.0 * k, true)
			elif shape == "blush_stickers":
				for sx: float in [-1.0, 1.0]:
					canvas.draw_circle(c + Vector2(sx * 16, 4) * k, 11.0 * k, a)
					_draw_star4(canvas, c + Vector2(sx * 16, 4) * k, 7.0 * k, b)
			elif shape == "heart_glasses":
				for sx: float in [-1.0, 1.0]:
					var hc := c + Vector2(sx * 16, 0) * k
					var pts := PackedVector2Array()
					for i in 20:
						var t := TAU * float(i) / 20.0
						var hx := pow(sin(t), 3.0) * 16.0
						var hy := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
						pts.append(hc + Vector2(hx, hy) * (0.78 * k))
					canvas.draw_colored_polygon(pts, Color(a.r, a.g, a.b, 0.25))
					pts.append(pts[0])
					canvas.draw_polyline(pts, a, 4.0 * k, true)
				canvas.draw_line(c + Vector2(-4, -2) * k, c + Vector2(4, -2) * k, a, 4.0 * k, true)
			elif shape == "star_glasses":
				for sx: float in [-1.0, 1.0]:
					var sc := c + Vector2(sx * 16, 0) * k
					var pts := PackedVector2Array()
					for i in 10:
						var ang := TAU * float(i) / 10.0 - PI * 0.5
						var rr := (15.0 if i % 2 == 0 else 7.0) * k
						pts.append(sc + Vector2(cos(ang), sin(ang)) * rr)
					canvas.draw_colored_polygon(pts, Color(b.r, b.g, b.b, 0.35))
					pts.append(pts[0])
					canvas.draw_polyline(pts, a, 3.5 * k, true)
				canvas.draw_line(c + Vector2(-4, -2) * k, c + Vector2(4, -2) * k, a, 3.5 * k, true)
			elif shape == "monocle":
				canvas.draw_circle(c + Vector2(4, -4) * k, 15.0 * k, Color(0.75, 0.9, 1.0, 0.45))
				canvas.draw_arc(c + Vector2(4, -4) * k, 15.0 * k, 0.0, TAU, 24, a, 4.0 * k, true)
				canvas.draw_line(c + Vector2(18, 2) * k, c + Vector2(22, 26) * k, b, 2.5 * k, true)
			elif shape in ["mask", "butterfly_mask"]:
				var pts := PackedVector2Array([
					c + Vector2(-32, -8) * k, c + Vector2(-16, -16) * k, c + Vector2(0, -8) * k,
					c + Vector2(16, -16) * k, c + Vector2(32, -8) * k, c + Vector2(26, 10) * k,
					c + Vector2(0, 6) * k, c + Vector2(-26, 10) * k,
				])
				canvas.draw_colored_polygon(pts, a)
				for sx: float in [-1.0, 1.0]:
					canvas.draw_circle(c + Vector2(sx * 14, -2) * k, 6.5 * k, Color(0.98, 0.96, 1.0))
			elif shape == "goggles":
				canvas.draw_line(c + Vector2(-32, 0) * k, c + Vector2(32, 0) * k, b, 7.0 * k, true)
				for sx: float in [-1.0, 1.0]:
					canvas.draw_circle(c + Vector2(sx * 15, 0) * k, 14.0 * k, a)
					canvas.draw_circle(c + Vector2(sx * 15, 0) * k, 9.5 * k, Color(0.72, 0.90, 1.0))
			else:
				for sx: float in [-1.0, 1.0]:
					canvas.draw_circle(c + Vector2(sx * 16, 0) * k, 13.0 * k, a)
					canvas.draw_circle(c + Vector2(sx * 16, 0) * k, 8.5 * k, Color(0.75, 0.9, 1.0) if not (shape in ["sunglasses", "pumpkin_shades"]) else Color(0.15, 0.15, 0.2))
				canvas.draw_line(c + Vector2(-4, -2) * k, c + Vector2(4, -2) * k, a, 4.0 * k)
		OutfitCatalog.Slot.MOUTH:
			if shape == "rose":
				canvas.draw_line(c + Vector2(-22, 18) * k, c + Vector2(10, -8) * k, Color(0.24, 0.68, 0.28), 5.0 * k, true)
				canvas.draw_circle(c + Vector2(12, -10) * k, 14.0 * k, a)
				canvas.draw_circle(c + Vector2(12, -10) * k, 6.5 * k, b)
			elif shape == "fish_snack":
				canvas.draw_circle(c + Vector2(6, 0) * k, 14.0 * k, a)
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 0) * k, c + Vector2(-24, -12) * k, c + Vector2(-24, 12) * k]), b)
				canvas.draw_circle(c + Vector2(12, -3) * k, 3.0 * k, Color(0.1, 0.1, 0.15))
			elif shape == "pumpkin_bucket":
				canvas.draw_arc(c + Vector2(0, -8) * k, 14.0 * k, PI, TAU, 14, Color(0.25, 0.22, 0.28), 4.0 * k, true)
				canvas.draw_circle(c + Vector2(0, 8) * k, 18.0 * k, a)
				canvas.draw_circle(c + Vector2(-6, 6) * k, 3.5 * k, Color(1.0, 0.9, 0.25))
				canvas.draw_circle(c + Vector2(6, 6) * k, 3.5 * k, Color(1.0, 0.9, 0.25))
			elif shape == "carrot":
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-24, 14) * k, c + Vector2(14, -16) * k, c + Vector2(22, -4) * k]), a)
				canvas.draw_circle(c + Vector2(22, -14) * k, 8.0 * k, Color(0.26, 0.72, 0.30))
			elif shape == "love_letter":
				canvas.draw_rect(Rect2(c + Vector2(-24, -15) * k, Vector2(48, 30) * k), Color(0.99, 0.96, 0.90))
				canvas.draw_circle(c, 7.0 * k, a)
			elif shape == "clover":
				for i in 4:
					var ang := TAU * float(i) / 4.0 + 0.4
					canvas.draw_circle(c + Vector2(cos(ang) * 11.0, sin(ang) * 11.0 - 4.0) * k, 9.0 * k, a)
				canvas.draw_line(c + Vector2(0, 6) * k, c + Vector2(0, 24) * k, a.darkened(0.15), 4.0 * k, true)
			elif shape == "candy_cane":
				canvas.draw_line(c + Vector2(0, -6) * k, c + Vector2(0, 24) * k, a, 8.0 * k, true)
				canvas.draw_arc(c + Vector2(8, -6) * k, 10.0 * k, PI, TAU, 12, b, 8.0 * k, true)
			elif shape == "mini_wand":
				canvas.draw_line(c + Vector2(-20, 20) * k, c + Vector2(8, -8) * k, b, 5.0 * k, true)
				_draw_star4(canvas, c + Vector2(10, -10) * k, 15.0 * k, a)
			else:
				# Lollipop / default Mouth tab icon!
				canvas.draw_line(c + Vector2(-16, 22) * k, c + Vector2(4, 2) * k, b, 5.0 * k, true)
				canvas.draw_circle(c + Vector2(8, -8) * k, 16.0 * k, a)
				canvas.draw_arc(c + Vector2(8, -8) * k, 9.0 * k, 0.0, TAU, 16, b, 4.0 * k, true)
		OutfitCatalog.Slot.NECK:
			if shape == "bow_tie":
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-28, -16) * k, c + Vector2(-4, 0) * k, c + Vector2(-28, 16) * k]), a)
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(28, -16) * k, c + Vector2(4, 0) * k, c + Vector2(28, 16) * k]), a)
				canvas.draw_circle(c, 8.0 * k, b)
			elif shape == "bell_collar":
				canvas.draw_arc(c + Vector2(0, -6) * k, 22.0 * k, 0.15, PI - 0.15, 16, a, 8.0 * k, true)
				canvas.draw_circle(c + Vector2(0, 16) * k, 10.0 * k, Color(1.0, 0.82, 0.28))
				canvas.draw_line(c + Vector2(-6, 17) * k, c + Vector2(6, 17) * k, Color(0.55, 0.36, 0.08), 2.5 * k, true)
			elif shape == "bandana":
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-28, -12) * k, c + Vector2(28, -12) * k, c + Vector2(0, 24) * k]), a)
				for px: float in [-10.0, 0.0, 10.0]:
					canvas.draw_circle(c + Vector2(px, -2) * k, 3.0 * k, b)
			elif shape in ["pearls", "gem_necklace", "easter_collar"]:
				for i in 9:
					var ang := lerpf(0.2, PI - 0.2, float(i) / 8.0)
					canvas.draw_circle(c + Vector2(cos(ang) * 24.0, sin(ang) * 20.0 - 6.0) * k, 5.5 * k, a.lightened(0.12) if i % 2 == 0 else b)
			elif shape in ["heart_locket", "star_pendant", "gold_chain", "bat_collar"]:
				canvas.draw_arc(c + Vector2(0, -8) * k, 22.0 * k, 0.15, PI - 0.15, 16, a, 5.0 * k, true)
				_draw_star4(canvas, c + Vector2(0, 16) * k, 11.0 * k, b if shape != "gold_chain" else a)
			elif shape == "lei":
				for i in 7:
					var ang := lerpf(0.15, PI - 0.15, float(i) / 6.0)
					canvas.draw_circle(c + Vector2(cos(ang) * 23.0, sin(ang) * 19.0 - 6.0) * k, 8.0 * k, a if i % 2 == 0 else b)
					canvas.draw_circle(c + Vector2(cos(ang) * 23.0, sin(ang) * 19.0 - 6.0) * k, 2.8 * k, Color(1.0, 0.88, 0.3))
			elif shape == "ruff":
				for i in 9:
					var ang := lerpf(0.0, PI, float(i) / 8.0)
					canvas.draw_circle(c + Vector2(cos(ang) * 24.0, sin(ang) * 16.0 - 4.0) * k, 9.0 * k, a if i % 2 == 0 else b)
			else:
				canvas.draw_arc(c + Vector2(0, -6) * k, 24.0 * k, 0.2, PI - 0.2, 14, a, 12.0 * k, true)
				canvas.draw_rect(Rect2(c + Vector2(6, 8) * k, Vector2(12, 22) * k), b)
		OutfitCatalog.Slot.BACK:
			if shape in ["sweater", "hoodie"]:
				canvas.draw_colored_polygon(PackedVector2Array([
					c + Vector2(-18, -22) * k, c + Vector2(18, -22) * k,
					c + Vector2(32, -4) * k, c + Vector2(24, 6) * k, c + Vector2(18, 0) * k,
					c + Vector2(18, 24) * k, c + Vector2(-18, 24) * k,
					c + Vector2(-18, 0) * k, c + Vector2(-24, 6) * k, c + Vector2(-32, -4) * k,
				]), a)
				canvas.draw_rect(Rect2(c + Vector2(-18, -2) * k, Vector2(36, 9) * k), b)
				canvas.draw_rect(Rect2(c + Vector2(-11, -24) * k, Vector2(22, 6) * k), b)
			elif shape == "sundress":
				canvas.draw_colored_polygon(PackedVector2Array([
					c + Vector2(-14, -24) * k, c + Vector2(14, -24) * k,
					c + Vector2(30, 24) * k, c + Vector2(-30, 24) * k,
				]), a)
				canvas.draw_rect(Rect2(c + Vector2(-16, -4) * k, Vector2(32, 7) * k), b)
			elif shape in ["cape", "pumpkin_cape"]:
				canvas.draw_colored_polygon(PackedVector2Array([
					c + Vector2(-14, -22) * k, c + Vector2(14, -22) * k,
					c + Vector2(28, 24) * k, c + Vector2(-28, 24) * k,
				]), a)
				canvas.draw_circle(c + Vector2(0, -18) * k, 5.5 * k, b if shape == "pumpkin_cape" else Color(1.0, 0.84, 0.32))
			elif shape in ["backpack", "easter_basket"]:
				canvas.draw_rect(Rect2(c + Vector2(-19, -20) * k, Vector2(38, 42) * k), a)
				canvas.draw_rect(Rect2(c + Vector2(-13, 2) * k, Vector2(26, 14) * k), b)
				canvas.draw_arc(c + Vector2(0, -20) * k, 9.0 * k, PI, TAU, 12, a.darkened(0.15), 4.0 * k, true)
			elif shape == "tutu":
				canvas.draw_colored_polygon(PackedVector2Array([
					c + Vector2(-16, -12) * k, c + Vector2(16, -12) * k,
					c + Vector2(32, 18) * k, c + Vector2(14, 14) * k, c + Vector2(0, 20) * k,
					c + Vector2(-14, 14) * k, c + Vector2(-32, 18) * k,
				]), a)
				canvas.draw_rect(Rect2(c + Vector2(-17, -14) * k, Vector2(34, 7) * k), b)
			elif shape == "jetpack":
				for sx: float in [-1.0, 1.0]:
					canvas.draw_rect(Rect2(c + Vector2(sx * 11 - 7, -18) * k, Vector2(14, 32) * k), a)
					canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(sx * 11 - 7, -18) * k, c + Vector2(sx * 11 + 7, -18) * k, c + Vector2(sx * 11, -28) * k]), b)
					canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(sx * 11 - 5, 16) * k, c + Vector2(sx * 11 + 5, 16) * k, c + Vector2(sx * 11, 28) * k]), Color(1.0, 0.65, 0.2))
			elif shape == "rainbow_cloud":
				canvas.draw_arc(c + Vector2(0, 6) * k, 24.0 * k, PI, TAU, 18, a, 6.0 * k, true)
				canvas.draw_arc(c + Vector2(0, 6) * k, 18.0 * k, PI, TAU, 16, b, 5.0 * k, true)
				canvas.draw_circle(c + Vector2(-12, 10) * k, 10.0 * k, Color.WHITE)
				canvas.draw_circle(c + Vector2(0, 8) * k, 12.0 * k, Color.WHITE)
				canvas.draw_circle(c + Vector2(12, 10) * k, 10.0 * k, Color.WHITE)
			elif shape == "guitar":
				canvas.draw_line(c + Vector2(-22, -22) * k, c + Vector2(4, 4) * k, Color(0.35, 0.22, 0.14), 6.0 * k, true)
				canvas.draw_circle(c + Vector2(10, 10) * k, 15.0 * k, a)
				canvas.draw_circle(c + Vector2(8, 8) * k, 5.0 * k, Color(0.15, 0.10, 0.08))
			elif shape == "shark_fin":
				canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-22, 20) * k, c + Vector2(22, 20) * k, c + Vector2(4, -24) * k]), a)
			elif shape == "shell":
				var pts := PackedVector2Array()
				for i in 13:
					var ang := PI + PI * float(i) / 12.0
					pts.append(c + Vector2(cos(ang) * 28.0, sin(ang) * 24.0 + 12.0) * k)
				canvas.draw_colored_polygon(pts, a)
				canvas.draw_circle(c + Vector2(0, 2) * k, 10.0 * k, b)
				canvas.draw_rect(Rect2(c + Vector2(-30, 10) * k, Vector2(60, 7) * k), b)
			else:
				for sx: float in [-1.0, 1.0]:
					var pts := PackedVector2Array([c + Vector2(sx * 4, 4) * k, c + Vector2(sx * 34, -22) * k, c + Vector2(sx * 30, 14) * k])
					canvas.draw_colored_polygon(pts, a)
					canvas.draw_circle(c + Vector2(sx * 22, -2) * k, 6.0 * k, b)
		OutfitCatalog.Slot.PAWS:
			# Cute boot/shoe/skate silhouette!
			canvas.draw_rect(Rect2(c + Vector2(-16, -22) * k, Vector2(18, 34) * k), a)
			canvas.draw_rect(Rect2(c + Vector2(-16, 0) * k, Vector2(36, 16) * k), a)
			canvas.draw_circle(c + Vector2(20, 8) * k, 8.0 * k, a)
			canvas.draw_rect(Rect2(c + Vector2(-18, -24) * k, Vector2(22, 7) * k), b)
			if shape == "roller_skates":
				canvas.draw_circle(c + Vector2(-10, 22) * k, 6.0 * k, b)
				canvas.draw_circle(c + Vector2(14, 22) * k, 6.0 * k, b)
			else:
				canvas.draw_rect(Rect2(c + Vector2(-18, 14) * k, Vector2(44, 6) * k), b)
		OutfitCatalog.Slot.COAT:
			draw_coat_icon(canvas, c, k, colors, shape)


static func draw_coat_icon(canvas: CanvasItem, c: Vector2, k: float, colors: Array, shape: String) -> void:
	var a: Color = colors[0]
	var b: Color = colors[1]
	match shape:
		"coat_galaxy":
			canvas.draw_circle(c, 26.0 * k, a)
			canvas.draw_circle(c + Vector2(-6, -4) * k, 11.0 * k, b)
			canvas.draw_circle(c + Vector2(-1, -7) * k, 9.5 * k, a)
			for p: Vector2 in [Vector2(11, -10), Vector2(14, 4), Vector2(-12, 12), Vector2(4, 14)]:
				canvas.draw_circle(c + p * k, 3.0 * k, Color(1, 1, 1))
		"coat_golden":
			canvas.draw_circle(c, 26.0 * k, a)
			canvas.draw_arc(c, 24.0 * k, 0, TAU, 24, b, 3.5 * k, true)
			_draw_star4(canvas, c, 15.0 * k, b)
		"coat_glow":
			canvas.draw_circle(c, 28.0 * k, Color(a.r, a.g, a.b, 0.35))
			canvas.draw_circle(c, 20.0 * k, a)
			canvas.draw_circle(c, 11.0 * k, b)
			canvas.draw_arc(c, 25.0 * k, 0, TAU, 24, b, 2.5 * k, true)
		"coat_candy":
			canvas.draw_circle(c, 26.0 * k, a)
			for i in 3:
				var off := (-12.0 + i * 12.0) * k
				canvas.draw_line(c + Vector2(-16.0 * k, off + 8.0 * k), c + Vector2(16.0 * k, off - 8.0 * k), b, 5.5 * k, true)
			canvas.draw_arc(c, 26.0 * k, 0, TAU, 24, Color(1, 1, 1), 3.0 * k, true)
		"coat_snowflake":
			canvas.draw_circle(c, 26.0 * k, a)
			for i in 3:
				var ang := PI * i / 3.0
				var d := Vector2(cos(ang), sin(ang)) * 18.0 * k
				canvas.draw_line(c - d, c + d, b, 3.5 * k, true)
			canvas.draw_circle(c, 5.0 * k, b)
		"coat_sparkle":
			canvas.draw_circle(c, 26.0 * k, a)
			_draw_star4(canvas, c + Vector2(-4, -3) * k, 14.0 * k, b)
			_draw_star4(canvas, c + Vector2(12, 10) * k, 8.0 * k, Color(1, 1, 1))
			_draw_star4(canvas, c + Vector2(11, -13) * k, 6.5 * k, b)
		_:
			var rainbow: Array[Color] = [Color(1, 0.45, 0.5), Color(1, 0.85, 0.3), Color(0.5, 0.85, 0.5), Color(0.45, 0.65, 1), Color(0.75, 0.5, 1)]
			for i in 5:
				canvas.draw_circle(c + Vector2(cos(TAU * i / 5.0 - PI * 0.5), sin(TAU * i / 5.0 - PI * 0.5)) * 18.0 * k, 9.0 * k, rainbow[i])
			canvas.draw_circle(c, 11.0 * k, Color(1, 1, 1))


static func _draw_star4(canvas: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var ang := TAU * i / 8.0 - PI * 0.5
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if i % 2 == 0 else r * 0.32))
	canvas.draw_colored_polygon(pts, col)


class _WardrobeGridClip extends Control:
	var owner_ui: WardrobeUI
	func _draw() -> void:
		if owner_ui:
			owner_ui._draw_grid_contents(self)
