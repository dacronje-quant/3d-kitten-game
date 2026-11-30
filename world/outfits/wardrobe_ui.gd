class_name WardrobeUI
extends Control
## The wardrobe screen: five big tabs (hats, glasses, neck, back, coats) and a
## grid of every item she has won in that slot. Tap a chip to wear it (she
## changes instantly, the camera is looking at her), tap the empty chip to take
## that slot off, tap the big X (or jump) to close. Icons only, no reading.

signal closed
signal edit_cat_requested

const TAB_R := 40.0
const CHIP := 112.0
const GAP := 14.0
const FOOTER_H := 44.0

var slot := 0
var _scroll := 0.0
var _drag_start := Vector2.ZERO
var _dragging := false
var _moved := 0.0


func _ready() -> void:
	# It lives on its own CanvasLayer, where full-rect anchors left it 0 x 0:
	# size it to the screen directly (and again if the window changes).
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()
	get_viewport().size_changed.connect(_fit)
	Game.outfit_changed.connect(queue_redraw)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	queue_redraw()


func panel_rect() -> Rect2:
	return Rect2(Vector2(24, 80), Vector2(maxf(size.x * 0.42, 560.0), size.y - 110.0))


func _tab_center(i: int) -> Vector2:
	var r := panel_rect()
	return r.position + Vector2(56 + i * (TAB_R * 2.0 + 18.0), 56)


func _close_center() -> Vector2:
	var r := panel_rect()
	return Vector2(r.end.x - 46, r.position.y + 46)


func _grid_origin() -> Vector2:
	return panel_rect().position + Vector2(28, 118)


func _grid_bottom() -> float:
	return panel_rect().end.y - FOOTER_H - 12.0


func _edit_cat_rect() -> Rect2:
	var r := panel_rect()
	return Rect2(Vector2(r.end.x - 196.0, r.end.y - 48.0), Vector2(174.0, 40.0))


func _columns() -> int:
	return maxi(1, int((panel_rect().size.x - 40.0) / (CHIP + GAP)))


func _slot_items() -> Array[String]:
	var out: Array[String] = [""]
	for it in OutfitCatalog.items():
		if it.slot == slot and Game.owned.has(it.id):
			out.append(it.id)
	return out


func _chip_rect(i: int) -> Rect2:
	var cols := _columns()
	var o := _grid_origin() + Vector2((i % cols) * (CHIP + GAP), (i / cols) * (CHIP + GAP) - _scroll)
	return Rect2(o, Vector2(CHIP, CHIP))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# Touchscreens also send emulated mouse events for every touch: skip
	# those or every tap counts twice and drags scroll at double speed.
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
			var step := (CHIP + GAP) * 0.5
			_scroll = clampf(_scroll + (-step if event.button_index == MOUSE_BUTTON_WHEEL_UP else step), 0.0, _max_scroll())
			queue_redraw()
			get_viewport().set_input_as_handled()
		return
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _dragging:
		var rel: Vector2 = event.relative
		_scroll = clampf(_scroll - rel.y, 0.0, _max_scroll())
		_moved += rel.length()
		queue_redraw()
		return
	if released and not panel_rect().has_point(pos):
		_dragging = false
	if pos == Vector2.INF or not panel_rect().has_point(pos):
		return
	get_viewport().set_input_as_handled()
	if pressed:
		_dragging = true
		_moved = 0.0
		_drag_start = pos
	elif released:
		_dragging = false
		if _moved < 18.0:
			_tap(pos)


func _max_scroll() -> float:
	var rows := ceili(float(_slot_items().size()) / _columns())
	var view_h := _grid_bottom() - _grid_origin().y
	return maxf(0.0, rows * (CHIP + GAP) - view_h)


func _tap(p: Vector2) -> void:
	if p.distance_to(_close_center()) < 40.0:
		Sfx.play("click")
		closed.emit()
		return
	if _edit_cat_rect().has_point(p):
		Sfx.play("click", null, 1.15)
		edit_cat_requested.emit()
		return
	for i in 5:
		if p.distance_to(_tab_center(i)) < TAB_R * 1.15:
			slot = i
			_scroll = 0.0
			Sfx.play("click", null, 1.2)
			queue_redraw()
			return
	var list := _slot_items()
	var bottom := _grid_bottom()
	for i in list.size():
		var r := _chip_rect(i)
		if r.position.y < _grid_origin().y - 4.0 or r.end.y > bottom:
			continue
		if r.has_point(p):
			if list[i] == "":
				Game.unequip(OutfitCatalog.SLOT_NAMES[slot])
			else:
				Game.equip(list[i])
			Sfx.play("sparkle", null, 1.2, -6.0)
			queue_redraw()
			return


func _draw() -> void:
	var r := panel_rect()
	draw_rect(r.grow(6), Color(1, 1, 1, 0.25))
	draw_rect(r, Color(0.98, 0.9, 0.95, 0.92))
	for i in 5:
		var c := _tab_center(i)
		draw_circle(c, TAB_R, Color(1.0, 0.75, 0.85) if i == slot else Color(1, 1, 1))
		draw_arc(c, TAB_R, 0, TAU, 32, Color(0.75, 0.5, 0.65), 3.0, true)
		draw_slot_icon(i, c, 0.85, [Color(0.7, 0.45, 0.62), Color(1, 1, 1)], "coat" if i == 4 else "")
	var cc := _close_center()
	draw_circle(cc, 34.0, Color(1.0, 0.55, 0.6))
	draw_line(cc + Vector2(-14, -14), cc + Vector2(14, 14), Color(1, 1, 1), 6.0, true)
	draw_line(cc + Vector2(14, -14), cc + Vector2(-14, 14), Color(1, 1, 1), 6.0, true)
	var list := _slot_items()
	var top := _grid_origin().y - 4.0
	var bottom := _grid_bottom()
	for i in list.size():
		var cr := _chip_rect(i)
		# Only whole chips (half-hidden ones would draw over the tabs or footer).
		if cr.position.y < top - 1.0 or cr.end.y > bottom:
			continue
		var id := list[i]
		var worn: bool = Game.equipped.get(OutfitCatalog.SLOT_NAMES[slot], "") == id
		if id == "":
			worn = not Game.equipped.has(OutfitCatalog.SLOT_NAMES[slot])
			draw_rect(cr, Color(1, 1, 1, 0.9))
			draw_arc(cr.get_center(), 30.0, 0, TAU, 24, Color(0.75, 0.6, 0.7), 5.0, true)
			draw_line(cr.get_center() + Vector2(-21, 21), cr.get_center() + Vector2(21, -21), Color(0.75, 0.6, 0.7), 5.0, true)
		else:
			var item := OutfitCatalog.get_item(id)
			var rc: Color = OutfitCatalog.RARITY_COLORS[item.rarity]
			draw_rect(cr, rc.lerp(Color(1, 1, 1), 0.55))
			draw_rect(cr, rc, false, 4.0)
			draw_slot_icon(slot, cr.get_center(), 1.1, item.colors, str(item.shape))
		if worn:
			draw_rect(cr.grow(3), Color(1.0, 0.8, 0.3), false, 6.0)
			draw_circle(cr.end - Vector2(14, 14), 13.0, Color(0.4, 0.8, 0.45))
			draw_polyline(PackedVector2Array([cr.end - Vector2(20, 14), cr.end - Vector2(14, 8), cr.end - Vector2(7, 20)]), Color(1, 1, 1), 3.5, true)
	# How many she has found, as two big numbers, plus an "Edit Cat" pill.
	var font := get_theme_default_font()
	var txt := "%d / %d" % [Game.owned.size(), OutfitCatalog.count()]
	draw_string(font, Vector2(r.position.x + 28, r.end.y - 16), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.6, 0.4, 0.55))
	var er := _edit_cat_rect()
	draw_rect(er, Color(0.96, 0.50, 0.48))
	draw_rect(er, Color(1, 1, 1, 0.85), false, 3.0)
	draw_string(font, Vector2(er.position.x, er.position.y + 28), "Edit Cat", HORIZONTAL_ALIGNMENT_CENTER, er.size.x, 22, Color.WHITE)


## Simple, readable silhouettes per slot (and per hat family), in the item's colours.
func draw_slot_icon(s: int, c: Vector2, k: float, colors: Array, shape: String) -> void:
	var a: Color = colors[0]
	var b: Color = colors[1]
	match s:
		0:
			if shape in ["party_hat", "wizard_hat", "witch_hat", "santa_hat"]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 22) * k, c + Vector2(26, 22) * k, c + Vector2(0, -32) * k]), a)
				draw_rect(Rect2(c + Vector2(-32, 18) * k, Vector2(64, 8) * k), b)
			elif shape in ["crown", "tiara"]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-28, 18) * k, c + Vector2(28, 18) * k, c + Vector2(28, -16) * k, c + Vector2(14, 0) * k, c + Vector2(0, -22) * k, c + Vector2(-14, 0) * k, c + Vector2(-28, -16) * k]), a)
				draw_circle(c + Vector2(0, 8) * k, 6.0 * k, b)
			elif shape in ["bunny_ears", "antlers", "headphones", "halo", "bow"]:
				draw_circle(c + Vector2(-16, -4) * k, 15.0 * k, a)
				draw_circle(c + Vector2(16, -4) * k, 15.0 * k, a)
				draw_circle(c + Vector2(0, 2) * k, 7.0 * k, b)
			elif shape in ["top_hat", "chef_hat"]:
				draw_rect(Rect2(c + Vector2(-18, -28) * k, Vector2(36, 44) * k), a)
				draw_rect(Rect2(c + Vector2(-30, 14) * k, Vector2(60, 9) * k), a)
				draw_rect(Rect2(c + Vector2(-18, 4) * k, Vector2(36, 8) * k), b)
			elif shape in ["flower_crown"]:
				for i in 5:
					draw_circle(c + Vector2(-28 + i * 14, 4 - absf(i - 2.0) * -3.0) * k, 9.0 * k, a if i % 2 == 0 else b)
			else:
				var pts := PackedVector2Array()
				for i in 13:
					var ang := PI + PI * i / 12.0
					pts.append(c + Vector2(cos(ang) * 28.0, sin(ang) * 26.0 + 12.0) * k)
				draw_colored_polygon(pts, a)
				draw_rect(Rect2(c + Vector2(-32, 10) * k, Vector2(64, 8) * k), b)
		1:
			if shape == "eye_patch":
				draw_line(c + Vector2(-30, -14) * k, c + Vector2(30, 6) * k, a.lightened(0.2), 4.0 * k, true)
				draw_circle(c + Vector2(12, 4) * k, 14.0 * k, a)
			else:
				for sx: float in [-1.0, 1.0]:
					draw_circle(c + Vector2(sx * 16, 0) * k, 13.0 * k, a)
					draw_circle(c + Vector2(sx * 16, 0) * k, 8.0 * k, Color(0.75, 0.9, 1.0) if shape != "sunglasses" else Color(0.15, 0.15, 0.2))
				draw_line(c + Vector2(-4, -2) * k, c + Vector2(4, -2) * k, a, 4.0 * k)
		2:
			draw_arc(c + Vector2(0, -6) * k, 24.0 * k, 0.2, PI - 0.2, 14, a, 12.0 * k, true)
			draw_rect(Rect2(c + Vector2(6, 8) * k, Vector2(12, 22) * k), b)
		3:
			for sx: float in [-1.0, 1.0]:
				var pts := PackedVector2Array([c + Vector2(sx * 4, 4) * k, c + Vector2(sx * 34, -22) * k, c + Vector2(sx * 30, 14) * k])
				draw_colored_polygon(pts, a)
				draw_circle(c + Vector2(sx * 22, -2) * k, 6.0 * k, b)
		4:
			draw_coat_icon(self, c, k, colors, shape)


## Distinct, icon-only artwork for each special coat (and the Coat tab icon).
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
