class_name SettingsUI
extends Control
## Settings a five-year-old can use: four big tiles (easy mode, music, sounds, go
## home), each a picture. What's for the grown-up (120 FPS, camera speed, buzzing,
## left-handed) waits in a drawer behind the little gear.
## Works with Touch, Mouse, Keyboard, and Gamepad.

signal closed
signal warp_home_requested

## The first four are the tiles, the rest sit in the drawer.
const ITEMS := [
	{"id": "easy_mode", "label": "Easy", "icon": "easy", "kind": "toggle", "col": Color(1.0, 0.74, 0.28)},
	{"id": "music_vol", "label": "", "icon": "music", "kind": "slider", "col": Color(0.98, 0.48, 0.66)},
	{"id": "sfx_vol", "label": "", "icon": "sfx", "kind": "slider", "col": Color(0.28, 0.78, 0.56)},
	{"id": "warp_home", "label": "Home", "icon": "home", "kind": "action", "col": Color(0.96, 0.46, 0.54)},
	{"id": "fps_120", "label": "120 FPS", "icon": "fps", "kind": "fps", "col": Color(0.22, 0.74, 0.96)},
	{"id": "cam_sens", "label": "", "icon": "camera", "kind": "sens", "col": Color(0.64, 0.50, 0.98)},
	{"id": "haptics", "label": "Buzz", "icon": "haptics", "kind": "toggle", "col": Color(0.98, 0.58, 0.32)},
	{"id": "left_handed", "label": "Flip", "icon": "hands", "kind": "toggle", "col": Color(0.30, 0.62, 0.98)},
]
const TILES := 4
const SENS_STOPS := [0.7, 1.0, 1.4]
const SENS_ICONS := ["turtle", "cat", "bolt"]
const RIM := Color(0.40, 0.66, 1.0)

## Which item the gamepad is on; TILES = the drawer's own button.
var _selected := 0
var _more := false
var _more_t := 0.0
var _open_t := 0.0
var _open_age := 0.0
var _nav_cd := 0.0
var _dragging := -1
var _bg: ColorRect
## Each switch's knob, 0 (off) .. 1 (on), so it slides across instead of jumping.
var _knobs: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = UiTheme.backdrop(Color(0.56, 0.72, 1.0))
	_bg.show_behind_parent = true
	_bg.modulate.a = 0.0
	add_child(_bg)
	_fit()
	get_viewport().size_changed.connect(_fit)
	Game.input_mode_changed.connect(_on_refresh)
	Game.settings_changed.connect(_on_refresh)


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.disconnect(_fit)
	if is_instance_valid(Game):
		if Game.input_mode_changed.is_connected(_on_refresh):
			Game.input_mode_changed.disconnect(_on_refresh)
		if Game.settings_changed.is_connected(_on_refresh):
			Game.settings_changed.disconnect(_on_refresh)


func _on_refresh(_arg: Variant = null) -> void:
	queue_redraw()


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	queue_redraw()


# ---------------------------------------------------------------------------
# Where everything is
# ---------------------------------------------------------------------------

func card_rect() -> Rect2:
	var w := minf(900.0, size.x - 60.0)
	var h := minf(lerpf(628.0, 872.0, _more_t), size.y - 24.0)
	return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))


func _close_center() -> Vector2:
	var r := card_rect()
	return Vector2(r.end.x - 52.0, r.position.y + 52.0)


## Tile 0-3, or a drawer row (4-7), as drawn.
func item_rect(i: int) -> Rect2:
	var r := card_rect()
	var gap := 22.0
	var w := (r.size.x - 80.0 - gap) * 0.5
	var top := r.position.y + 106.0
	var pos := Vector2(r.position.x + 40.0 + float(i % 2) * (w + gap), top)
	if i < TILES:
		var h := 188.0
		return Rect2(pos + Vector2(0, float(i / 2) * (h + gap)), Vector2(w, h))
	var dh := (r.end.y - 34.0 - more_rect().end.y - 18.0 - 16.0) * 0.5
	return Rect2(Vector2(pos.x, more_rect().end.y + 18.0 + float((i - TILES) / 2) * (dh + 16.0)), Vector2(w, dh))


## The little gear that opens the drawer.
func more_rect() -> Rect2:
	var t := item_rect(2)
	return Rect2(Vector2(card_rect().get_center().x - 84.0, t.end.y + 16.0), Vector2(168.0, 62.0))


## Where the switch, beans or speed buttons of item `i` are.
func control_rect(i: int) -> Rect2:
	var r := item_rect(i)
	if i < TILES:
		return Rect2(Vector2(r.position.x + 128.0, r.position.y + 96.0), Vector2(r.size.x - 156.0, 52.0)) if ITEMS[i].kind == "toggle" \
			else Rect2(Vector2(r.position.x + 128.0, r.position.y + 62.0), Vector2(r.size.x - 156.0, 62.0))
	var h := minf(54.0, r.size.y - 20.0)
	var w := 150.0 if ITEMS[i].kind != "sens" else r.size.x - 108.0
	return Rect2(Vector2(r.end.x - w - 18.0, r.position.y + (r.size.y - 7.0 - h) * 0.5), Vector2(w, h))


func _count() -> int:
	return ITEMS.size() + 1 if _more else TILES + 1


## Item number -> place in the gamepad's order (tiles, gear, drawer).
func _item_at(sel: int) -> int:
	return sel if sel < TILES else (sel - 1 if sel > TILES else -1)


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_open_age += delta
	if _open_t < 1.0:
		_open_t = minf(1.0, _open_t + delta * 3.4)
		queue_redraw()
	var want_more := 1.0 if _more else 0.0
	if _more_t != want_more:
		_more_t = move_toward(_more_t, want_more, delta * 5.5)
		queue_redraw()
	for it in ITEMS:
		if it.kind in ["toggle", "fps"]:
			var want := 1.0 if bool(Game.get_setting(it.id, false)) else 0.0
			var now := float(_knobs.get(it.id, want))
			if absf(now - want) > 0.004:
				now = lerpf(now, want, 1.0 - exp(-delta * 16.0))
				queue_redraw()
			else:
				now = want
			_knobs[it.id] = now
	_nav_cd = maxf(0.0, _nav_cd - delta)
	if _open_age < 0.12:
		return
	if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("settings"):
		Sfx.play("click")
		closed.emit()
		return
	var vy := Input.get_axis("move_forward", "move_back")
	var vx := Input.get_axis("move_left", "move_right")
	if _nav_cd <= 0.0:
		if absf(vy) > 0.45:
			_selected = posmod(_selected + (1 if vy > 0.0 else -1), _count())
			_nav_cd = 0.18
			Sfx.play("click", null, 1.1, -6.0)
			queue_redraw()
		elif absf(vx) > 0.45:
			_adjust(_item_at(_selected), 1 if vx > 0.0 else -1)
			_nav_cd = 0.18
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact"):
		if _selected == TILES:
			_toggle_more()
		else:
			_activate(_item_at(_selected))


func _gui_input(event: InputEvent) -> void:
	# A finger also arrives as a pretend mouse click: counting both would flip every
	# switch straight back again.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event()
		return
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		var pos: Vector2 = event.position
		if not event.pressed:
			_dragging = -1
			return
		accept_event()
		if pos.distance_to(_close_center()) < 44.0 or not card_rect().has_point(pos):
			Sfx.play("click")
			closed.emit()
			return
		if more_rect().grow(8.0).has_point(pos):
			_selected = TILES
			_toggle_more()
			return
		for i in (ITEMS.size() if _more else TILES):
			if not item_rect(i).has_point(pos):
				continue
			_selected = i if i < TILES else i + 1
			var cr := control_rect(i)
			if ITEMS[i].kind == "slider":
				_dragging = i
				_slide_to(i, pos.x)
			elif ITEMS[i].kind == "sens" and cr.has_point(pos):
				_set_speed(clampi(int(((pos.x - cr.position.x) / maxf(cr.size.x, 1.0)) * 3.0), 0, 2))
			else:
				_activate(i)
			queue_redraw()
			return
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _dragging >= 0:
		accept_event()
		_slide_to(_dragging, event.position.x)


func _toggle_more() -> void:
	_more = not _more
	Sfx.play("click", null, 1.2 if _more else 0.95)
	queue_redraw()


func _slide_to(i: int, px: float) -> void:
	var cr := control_rect(i)
	_set_volume(i, clampf((px - cr.position.x) / maxf(cr.size.x, 1.0) + 0.08, 0.0, 1.0))


func _set_volume(i: int, v: float) -> void:
	v = roundf(v * 5.0) / 5.0
	if absf(float(Game.get_setting(ITEMS[i].id, 1.0)) - v) > 0.01:
		Game.set_setting(ITEMS[i].id, v)
		Sfx.play("click", null, 0.85 + v * 0.4, -4.0)
		queue_redraw()


func _set_speed(n: int) -> void:
	Game.set_setting("cam_sens", SENS_STOPS[n])
	Sfx.play("click", null, 1.0 + n * 0.12)
	queue_redraw()


## Stick left / right on item `i`.
func _adjust(i: int, dir: int) -> void:
	if i < 0:
		return
	match ITEMS[i].kind:
		"slider":
			_set_volume(i, clampf(float(Game.get_setting(ITEMS[i].id, 1.0)) + dir * 0.2, 0.0, 1.0))
		"sens":
			_set_speed(clampi(_speed() + dir, 0, SENS_STOPS.size() - 1))
		"toggle", "fps":
			_activate(i)


func _activate(i: int) -> void:
	if i < 0:
		return
	var id: String = ITEMS[i].id
	match ITEMS[i].kind:
		"toggle", "fps":
			Game.set_setting(id, not bool(Game.get_setting(id, false)))
			Sfx.play("click", null, 1.15)
		"slider":
			var cur := float(Game.get_setting(id, 1.0))
			_set_volume(i, 0.0 if cur >= 0.99 else cur + 0.2)
		"sens":
			_set_speed((_speed() + 1) % SENS_STOPS.size())
		"action":
			Sfx.play("chime", null, 1.2)
			warp_home_requested.emit()
			closed.emit()
	queue_redraw()


func _speed() -> int:
	var cur := float(Game.get_setting("cam_sens", 1.0))
	var best := 1
	var best_d := INF
	for i in SENS_STOPS.size():
		var d := absf(cur - SENS_STOPS[i])
		if d < best_d:
			best_d = d
			best = i
	return best


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:
	var pop := UiTheme.ease_out_back(_open_t)
	_bg.modulate.a = clampf(_open_t * 2.0, 0.0, 1.0)
	var r := card_rect()
	var center := r.get_center()
	draw_set_transform_matrix(Transform2D(0.0, center) * Transform2D((1.0 - _open_t) * -0.06, Vector2(lerpf(0.82, 1.0, pop), lerpf(0.72, 1.0, pop)), 0.0, Vector2.ZERO) * Transform2D(0.0, -center))
	UiTheme.draw_story_rect(self, r, Color(1.0, 0.98, 0.95), RIM, 46, 14.0, {"border_w": 5, "shadow": 30, "stitch": Color(RIM, 0.45), "stitch_inset": 13.0, "dots": Color(RIM, 0.07)})
	UiTheme.draw_puffy(self, r.position + Vector2(46.0, 74.0), "Settings", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color(0.36, 0.66, 1.0), Color(0.12, 0.22, 0.56), {"sticker": true})
	UiTheme.draw_close(self, _close_center(), 34.0)
	for i in TILES:
		_draw_tile(i)
	_draw_more()
	if _more_t > 0.7:
		for i in range(TILES, ITEMS.size()):
			_draw_row(i)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_tile(i: int) -> void:
	var it: Dictionary = ITEMS[i]
	var tr := item_rect(i)
	var col: Color = it.col
	var act: bool = it.kind == "action"
	var sel := Game.gamepad_mode and _selected == i
	UiTheme.draw_story_rect(self, tr, col if act else col.lerp(Color.WHITE, 0.74), UiTheme.GOLD if sel else Color.WHITE, 38, 12.0,
		{"border_w": 7 if sel else 5, "shadow": 12, "lip": col.darkened(0.24) if act else col.lerp(Color.WHITE, 0.22)})
	var cy := tr.position.y + (tr.size.y - 12.0) * 0.5
	if act:
		var fs := 54
		var tw := UiTheme.font_bold().get_string_size(it.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x0 := tr.get_center().x - (tw + 106.0) * 0.5
		KidUi.draw_icon(self, it.icon, Vector2(x0 + 43.0, cy), 43.0, Color.WHITE)
		UiTheme.draw_puffy(self, Vector2(x0 + 106.0, cy + fs * 0.36), it.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE, col.darkened(0.55))
		return
	var ic := Vector2(tr.position.x + 72.0, cy)
	UiTheme.draw_gloss_circle(self, ic, 47.0, col, Color.WHITE)
	KidUi.draw_icon(self, it.icon, ic, 30.0, Color.WHITE)
	var cr := control_rect(i)
	if it.kind == "toggle":
		UiTheme.draw_puffy(self, Vector2(cr.position.x, cr.position.y - 18.0), it.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, col.lerp(Color.WHITE, 0.06), col.darkened(0.62), {"sticker": true, "shadow": 0.08})
		_draw_switch(Rect2(cr.position, Vector2(172.0, cr.size.y)), float(_knobs.get(it.id, 0.0)))
	else:
		_draw_slider(cr, float(Game.get_setting(it.id, 1.0)), col)


func _draw_more() -> void:
	var db := more_rect()
	var sel := Game.gamepad_mode and _selected == TILES
	var col := Color(0.78, 0.74, 0.92)
	UiTheme.draw_story_rect(self, db, col, UiTheme.GOLD if sel else Color.WHITE, 30, 7.0, {"border_w": 6 if sel else 4, "shadow": 8})
	var cy := db.position.y + 27.0
	KidUi.draw_icon(self, "gear", Vector2(db.position.x + 58.0, cy), 20.0, Color.WHITE)
	var c := Vector2(db.position.x + 116.0, cy)
	var k := 1.0 - _more_t * 2.0
	for w: Array in [[13.0, col.darkened(0.45)], [7.0, Color.WHITE]]:
		draw_polyline(PackedVector2Array([c + Vector2(-14, -7.0 * k), c + Vector2(0, 8.0 * k), c + Vector2(14, -7.0 * k)]), w[1], w[0], true)


func _draw_row(i: int) -> void:
	var it: Dictionary = ITEMS[i]
	var rr := item_rect(i)
	var col: Color = it.col
	var sel := Game.gamepad_mode and _selected == i + 1
	UiTheme.draw_story_rect(self, rr, col.lerp(Color.WHITE, 0.80), UiTheme.GOLD if sel else Color.WHITE, 28, 7.0, {"border_w": 6 if sel else 4, "shadow": 8, "lip": col.lerp(Color.WHITE, 0.30)})
	var ic := Vector2(rr.position.x + 48.0, rr.position.y + (rr.size.y - 7.0) * 0.5)
	UiTheme.draw_gloss_circle(self, ic, 29.0, col, Color.WHITE)
	KidUi.draw_icon(self, it.icon, ic, 18.0, Color.WHITE)
	if it.label != "":
		UiTheme.draw_puffy(self, Vector2(rr.position.x + 92.0, ic.y + 11.0), it.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col.lerp(Color.WHITE, 0.06), col.darkened(0.62), {"sticker": true, "shadow": 0.08})
	var cr := control_rect(i)
	if it.kind == "sens":
		_draw_speeds(cr, _speed(), col)
	else:
		_draw_switch(cr, float(_knobs.get(it.id, 0.0)))


## A chunky light switch: a dished track and a big shiny knob.
func _draw_switch(track: Rect2, k: float) -> void:
	var fill := Color(0.70, 0.68, 0.80).lerp(Color(0.26, 0.82, 0.54), k)
	var rad := int(track.size.y * 0.5)
	UiTheme.draw_story_rect(self, track, fill, Color.WHITE, rad, 0.0, {"border_w": 4, "shadow": 4, "sheen": 0.0})
	StoryBox._shade(get_canvas_item(), track.grow(-4.0), float(rad - 4), Color(0.10, 0.04, 0.24, 0.34), Color(0.10, 0.04, 0.24, 0.0), 0.0, 0.55)
	var kr := track.size.y * 0.5 + 1.0
	var kx := lerpf(track.position.x + kr + 1.0, track.end.x - kr - 1.0, k)
	if k > 0.5:
		KidUi.draw_icon(self, "check", Vector2(track.position.x + (track.size.x - kr * 2.0) * 0.5, track.get_center().y), 17.0, Color.WHITE)
	UiTheme.draw_gloss_circle(self, Vector2(kx, track.get_center().y - 1.0), kr, Color(1.0, 0.98, 0.94), Color.WHITE)


## Five jelly beans that light up one by one, each a bit taller.
func _draw_slider(cr: Rect2, val: float, col: Color) -> void:
	var steps := 5
	var gap := 8.0
	var bw := (cr.size.x - gap * float(steps - 1)) / float(steps)
	var filled := int(roundf(val * float(steps)))
	for k in steps:
		var h := lerpf(cr.size.y * 0.52, cr.size.y + 4.0, float(k) / float(steps - 1))
		var br := Rect2(Vector2(cr.position.x + k * (bw + gap), cr.end.y + 2.0 - h), Vector2(bw, h))
		var on := k < filled
		UiTheme.draw_story_rect(self, br, col if on else Color(0.80, 0.78, 0.88), Color.WHITE, 14, 5.0 if on else 2.0, {"border_w": 3, "shadow": 5 if on else 2})


## Slow turtle, cat, lightning.
func _draw_speeds(cr: Rect2, active: int, col: Color) -> void:
	var gap := 8.0
	var bw := (cr.size.x - gap * 2.0) / 3.0
	for k in 3:
		var br := Rect2(Vector2(cr.position.x + k * (bw + gap), cr.position.y), Vector2(bw, cr.size.y))
		var on := k == active
		UiTheme.draw_story_rect(self, br, col if on else Color(0.90, 0.88, 0.96), Color.WHITE, 20, 6.0 if on else 3.0, {"border_w": 3, "shadow": 5})
		KidUi.draw_icon(self, SENS_ICONS[k], br.get_center() - Vector2(0, 2), 18.0, Color.WHITE if on else Color(0.66, 0.60, 0.80))
