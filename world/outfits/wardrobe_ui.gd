class_name WardrobeUI
extends Control
## Crisp Storybook Glass Wardrobe screen:
## - Frosted rounded cream panel with smooth slide-in entrance
## - Glossy circular category tabs with active glow halo
## - Pixel-perfect clipped grid with smooth inertia scrolling & scroll indicator
## - Rounded rarity cards, golden equipped ring, item name footer & Edit Cat pill.

signal closed
signal edit_cat_requested

const TAB_R := 31.0
const CHIP := 112.0
const GAP := 14.0
const FOOTER_H := 70.0

var slot := 0
var _scroll := 0.0
var _scroll_vel := 0.0
var _open_t := 0.0
var _drag_start := Vector2.ZERO
var _dragging := false
var _moved := 0.0
var _grid_clip: _WardrobeGridClip
var _icon_version := -1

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
	_sync_clip_rect()
	queue_redraw()
	if _grid_clip:
		_grid_clip.queue_redraw()


func panel_rect() -> Rect2:
	return Rect2(Vector2(24, 98), Vector2(maxf(size.x * 0.44, 620.0), size.y - 122.0))


func _grid_rect() -> Rect2:
	var r := panel_rect()
	return Rect2(r.position + Vector2(22, 114), Vector2(r.size.x - 44, r.size.y - 114 - FOOTER_H - 10))


func _sync_clip_rect() -> void:
	if _grid_clip == null:
		return
	var gr := _grid_rect()
	var slide := (1.0 - UiTheme.ease_out_back(_open_t)) * -42.0
	_grid_clip.position = gr.position + Vector2(slide, 0.0)
	_grid_clip.size = gr.size


func _tab_center(i: int) -> Vector2:
	var r := panel_rect()
	var count := OutfitCatalog.SLOT_NAMES.size()
	var usable := r.size.x - 112.0
	var step := minf(TAB_R * 2.0 + 12.0, usable / float(count))
	return r.position + Vector2(24.0 + TAB_R + i * step, 56.0)


func _close_center() -> Vector2:
	var r := panel_rect()
	return Vector2(r.end.x - 46, r.position.y + 46)


func _edit_cat_rect() -> Rect2:
	var r := panel_rect()
	return Rect2(Vector2(r.end.x - 200.0, r.end.y - 74.0), Vector2(172.0, 50.0))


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


func _chip_local_rect(i: int) -> Rect2:
	var cols := _columns()
	var o := Vector2(8.0 + (i % cols) * (CHIP + GAP), 8.0 + (i / cols) * (CHIP + GAP) - _scroll)
	return Rect2(o, Vector2(CHIP, CHIP))


func _max_scroll() -> float:
	var rows := ceili(float(_slot_items().size()) / _columns())
	var view_h := _grid_rect().size.y
	return maxf(0.0, 16.0 + rows * (CHIP + GAP) - view_h)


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
	if OutfitIcons.version != _icon_version or OutfitIcons.fading():
		_icon_version = OutfitIcons.version
		dirty = true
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
			var step := (CHIP + GAP) * 0.55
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
		if p.distance_to(_tab_center(i)) < TAB_R * 1.15:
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
	UiTheme.draw_story_rect(self, r, Color(1.0, 0.96, 0.97), Color(1.0, 0.60, 0.76), 40, 12.0, {
		"border_w": 5, "shadow": 26, "stitch": Color(0.96, 0.56, 0.72, 0.45), "stitch_inset": 11.0,
		"dots": Color(0.96, 0.56, 0.72, 0.07)})

	# Category tabs (7 slots: Hat, Face, Mouth, Neck, Back, Paws, Coat).
	for i in OutfitCatalog.SLOT_NAMES.size():
		var c := _tab_center(i)
		var active := i == slot
		var fill: Color = TAB_COLS[i] if active else (TAB_COLS[i] as Color).lerp(Color.WHITE, 0.66)
		UiTheme.draw_gloss_circle(self, c, TAB_R * (1.08 if active else 1.0), fill, UiTheme.GOLD if active else Color.WHITE, false, 0.6 if active else 0.0)
		# A real piece of that kind of outfit on each tab.
		var pic := OutfitIcons.icon(TAB_ITEMS[i])
		if pic:
			var side := TAB_R * (1.86 if active else 1.62)
			draw_texture_rect(pic, Rect2(c - Vector2(side, side) * 0.5 + Vector2(0, 2), Vector2(side, side)), false, Color(0.20, 0.06, 0.26, 0.28))
			draw_texture_rect(pic, Rect2(c - Vector2(side, side) * 0.5 - Vector2(0, 1), Vector2(side, side)), false)
		else:
			draw_slot_icon(self, i, c, 0.68, [Color(0.54, 0.28, 0.48) if not active else Color.WHITE, Color(1, 1, 1)], "coat" if i == OutfitCatalog.Slot.COAT else "")

	# Close X button.
	var cc := _close_center()
	UiTheme.draw_close(self, cc, 30.0)

	# Subtle recessed grid backdrop.
	var gr := _grid_rect()
	UiTheme.draw_story_rect(self, gr, Color(0.96, 0.84, 0.91), Color.WHITE, 24, 0.0, {"border_w": 4, "shadow": 0, "sheen": 0.0})
	StoryBox._shade(get_canvas_item(), gr.grow(-4.0), 20.0, Color(0.40, 0.10, 0.30, 0.16), Color(0.40, 0.10, 0.30, 0.0), 0.0, 0.08)

	# Thin scrollbar thumb if scrollable.
	var max_s := _max_scroll()
	if max_s > 4.0:
		var thumb_h := clampf(gr.size.y * (gr.size.y / (gr.size.y + max_s)), 36.0, gr.size.y - 24.0)
		var ty := gr.position.y + 8.0 + (_scroll / max_s) * (gr.size.y - thumb_h - 16.0)
		UiTheme.draw_glass_rect(self, Rect2(Vector2(gr.end.x - 10.0, ty), Vector2(7.0, thumb_h)), Color(0.98, 0.52, 0.70, 0.9), Color(1, 1, 1, 0.9), 4, 0, 1)

	# Footer: owned count + currently equipped item name + Edit Cat pill.
	var fb := UiTheme.font_bold()
	var worn_id := str(Game.equipped.get(OutfitCatalog.SLOT_NAMES[slot], ""))
	var worn_name := ""
	if worn_id != "":
		var it := OutfitCatalog.get_item(worn_id)
		worn_name = str(it.get("name", ""))
	var count_txt := "%d / %d" % [Game.owned.size(), OutfitCatalog.count()]
	UiTheme.draw_puffy(self, Vector2(r.position.x + 28, r.end.y - 34), count_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color(1.0, 0.58, 0.74), Color(0.54, 0.12, 0.36), {"sticker": true, "shadow": 0.08})
	if worn_name != "":
		draw_string(fb, Vector2(r.position.x + 186, r.end.y - 35), worn_name, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 396, 18, UiTheme.INK)

	var er := _edit_cat_rect()
	UiTheme.draw_story_rect(self, er, UiTheme.CORAL, Color.WHITE, 24, 7.0, {"border_w": 4, "shadow": 8})
	UiTheme.draw_puffy(self, Vector2(er.position.x, er.position.y + er.size.y * 0.5 + 4.0), "Edit Cat", HORIZONTAL_ALIGNMENT_CENTER, er.size.x, 23, Color.WHITE, UiTheme.CORAL.darkened(0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_grid_contents(canvas: CanvasItem) -> void:
	var list := _slot_items()
	var view_h := _grid_rect().size.y
	for i in list.size():
		var cr := _chip_local_rect(i)
		if cr.end.y < -10.0 or cr.position.y > view_h + 10.0:
			continue
		var id := list[i]
		var worn: bool = Game.equipped.get(OutfitCatalog.SLOT_NAMES[slot], "") == id
		if id == "":
			worn = not Game.equipped.has(OutfitCatalog.SLOT_NAMES[slot])
			UiTheme.draw_story_rect(canvas, cr, Color.WHITE, Color.WHITE, 22, 7.0, {"border_w": 3, "shadow": 6, "lip": Color(0.86, 0.72, 0.82)})
			canvas.draw_arc(cr.get_center(), 26.0, 0, TAU, 24, Color(0.72, 0.56, 0.68), 4.5, true)
			canvas.draw_line(cr.get_center() + Vector2(-18, 18), cr.get_center() + Vector2(18, -18), Color(0.72, 0.56, 0.68), 4.5, true)
		else:
			var item := OutfitCatalog.get_item(id)
			var rc: Color = OutfitCatalog.RARITY_COLORS[item.rarity]
			var bg := rc.lerp(Color.WHITE, 0.62)
			UiTheme.draw_story_rect(canvas, cr, bg, Color.WHITE, 22, 7.0, {"border_w": 3, "shadow": 6, "lip": rc})
			# A picture of the real item, faded in over a soft placeholder while
			# it is made (simple silhouettes only where nothing renders at all).
			var pic := OutfitIcons.icon(id)
			var f := OutfitIcons.fade(id) if pic else 0.0
			if f < 1.0 and OutfitIcons.enabled():
				canvas.draw_circle(cr.get_center(), CHIP * 0.24, Color(1, 1, 1, 0.45 * (1.0 - f)))
			if pic:
				# It stands a little proud of its card, with a shadow under it.
				var pr := Rect2(cr.position - Vector2(1, 5), cr.size + Vector2(2, 2))
				canvas.draw_texture_rect(pic, Rect2(pr.position + Vector2(0, 7), pr.size), false, Color(0.16, 0.06, 0.28, 0.24 * f))
				canvas.draw_texture_rect(pic, pr, false, Color(1, 1, 1, f))
			elif not OutfitIcons.enabled():
				draw_slot_icon(canvas, slot, cr.get_center(), 1.06, item.colors, str(item.shape))
		if worn:
			UiTheme.draw_glass_rect(canvas, cr.grow(2), Color(0, 0, 0, 0), UiTheme.GOLD, 24, 0, 6)
			UiTheme.draw_gloss_circle(canvas, cr.end - Vector2(14, 14), 15.0, UiTheme.MINT, Color.WHITE)
			canvas.draw_polyline(PackedVector2Array([cr.end - Vector2(20, 14), cr.end - Vector2(14, 8), cr.end - Vector2(7, 19)]), Color.WHITE, 3.2, true)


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
