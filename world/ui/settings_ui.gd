class_name SettingsUI
extends Control
## Kid-friendly Storybook Glass Quick Settings overlay:
## Easy Mode, 60/120 FPS toggle, Music & SFX volume bars, Haptics toggle,
## Camera Speed selector, Left-Handed Touch Mirror, and a Warp Home button.
## Works with Touch, Mouse, Keyboard, and Gamepad.

signal closed
signal warp_home_requested

const ROWS := [
	{"id": "easy_mode", "title": "Easy Mode", "sub": "Wider jumps & gentler hazards", "kind": "toggle"},
	{"id": "fps_120", "title": "Smooth 120 FPS", "sub": "Extra smooth (uses more battery)", "kind": "fps"},
	{"id": "music_vol", "title": "Music Volume", "sub": "Island music level", "kind": "slider"},
	{"id": "sfx_vol", "title": "Sound Effects", "sub": "Meows, pawsteps & ambience", "kind": "slider"},
	{"id": "haptics", "title": "Gentle Vibration", "sub": "Haptic buzz on jumps & rewards", "kind": "toggle"},
	{"id": "cam_sens", "title": "Camera Speed", "sub": "Slow · Normal · Fast orbit", "kind": "sens"},
	{"id": "left_handed", "title": "Left-Handed Touch", "sub": "Swap thumbstick & jump side", "kind": "toggle"},
	{"id": "warp_home", "title": "Go to Home Meadow", "sub": "Return safely to the cottage hub", "kind": "action"},
]

const SENS_STOPS := [0.7, 1.0, 1.4]
const SENS_LABELS := ["Slow", "Normal", "Fast"]

var _selected := 0
var _open_t := 0.0
var _open_age := 0.0
var _nav_cd := 0.0
var _dragging_row := -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_STOP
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


func card_rect() -> Rect2:
	var w := clampf(size.x * 0.56, 540.0, 740.0)
	var h := clampf(size.y * 0.84, 520.0, 680.0)
	return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))


func _close_center() -> Vector2:
	var r := card_rect()
	return Vector2(r.end.x - 40.0, r.position.y + 40.0)


func _row_rect(idx: int) -> Rect2:
	var r := card_rect()
	var top := r.position.y + 84.0
	var avail := r.size.y - 112.0
	var step := avail / float(ROWS.size())
	var h := step - 8.0
	return Rect2(Vector2(r.position.x + 24.0, top + idx * step), Vector2(r.size.x - 48.0, h))


func _control_rect(row_r: Rect2) -> Rect2:
	var cw := minf(210.0, row_r.size.x * 0.38)
	var ch := minf(40.0, row_r.size.y - 12.0)
	return Rect2(Vector2(row_r.end.x - cw - 12.0, row_r.position.y + (row_r.size.y - ch) * 0.5), Vector2(cw, ch))


func _process(delta: float) -> void:
	_open_age += delta
	if _open_t < 1.0:
		_open_t = minf(1.0, _open_t + delta * 6.5)
		queue_redraw()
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
			_selected = posmod(_selected + (1 if vy > 0.0 else -1), ROWS.size())
			_nav_cd = 0.18
			Sfx.play("click", null, 1.1, -6.0)
			queue_redraw()
		elif absf(vx) > 0.45:
			_adjust_row(_selected, 1 if vx > 0.0 else -1)
			_nav_cd = 0.18
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact"):
		_activate_row(_selected)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		var pos: Vector2 = event.position
		var pressed: bool = event.pressed
		if not pressed:
			_dragging_row = -1
			return
		accept_event()
		if pos.distance_to(_close_center()) < 34.0 or not card_rect().has_point(pos):
			Sfx.play("click")
			closed.emit()
			return
		for i in ROWS.size():
			var rr := _row_rect(i)
			if rr.has_point(pos):
				_selected = i
				var kind: String = ROWS[i].kind
				if kind == "slider":
					_dragging_row = i
					_set_slider_from_x(i, pos.x)
				elif kind == "sens":
					var cr := _control_rect(rr)
					if cr.has_point(pos):
						var stop := clampi(int(((pos.x - cr.position.x) / maxf(cr.size.x, 1.0)) * 3.0), 0, 2)
						Game.set_setting("cam_sens", SENS_STOPS[stop])
						Sfx.play("click", null, 1.0 + stop * 0.12)
					else:
						_activate_row(i)
				else:
					_activate_row(i)
				queue_redraw()
				return
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _dragging_row >= 0:
		accept_event()
		_set_slider_from_x(_dragging_row, event.position.x)


func _set_slider_from_x(idx: int, px: float) -> void:
	var cr := _control_rect(_row_rect(idx))
	var t := clampf((px - cr.position.x) / maxf(cr.size.x, 1.0), 0.0, 1.0)
	var snapped_v := roundf(t * 5.0) / 5.0
	var key: String = ROWS[idx].id
	if absf(float(Game.get_setting(key, 1.0)) - snapped_v) > 0.01:
		Game.set_setting(key, snapped_v)
		Sfx.play("click", null, 0.85 + snapped_v * 0.4, -4.0)
		queue_redraw()


func _adjust_row(idx: int, dir: int) -> void:
	var row: Dictionary = ROWS[idx]
	var key: String = row.id
	match row.kind:
		"toggle", "fps":
			Game.set_setting(key, not bool(Game.get_setting(key, false)))
			Sfx.play("click", null, 1.15)
		"slider":
			var cur := float(Game.get_setting(key, 1.0))
			var nxt := clampf(roundf((cur + dir * 0.2) * 5.0) / 5.0, 0.0, 1.0)
			Game.set_setting(key, nxt)
			Sfx.play("click", null, 0.85 + nxt * 0.4, -4.0)
		"sens":
			var ci := _sens_index()
			var ni := clampi(ci + dir, 0, SENS_STOPS.size() - 1)
			Game.set_setting("cam_sens", SENS_STOPS[ni])
			Sfx.play("click", null, 1.0 + ni * 0.12)
	queue_redraw()


func _activate_row(idx: int) -> void:
	var row: Dictionary = ROWS[idx]
	var key: String = row.id
	match row.kind:
		"toggle", "fps":
			Game.set_setting(key, not bool(Game.get_setting(key, false)))
			Sfx.play("click", null, 1.15)
		"slider":
			var cur := float(Game.get_setting(key, 1.0))
			var nxt := 0.0 if cur >= 0.99 else clampf(roundf((cur + 0.2) * 5.0) / 5.0, 0.0, 1.0)
			Game.set_setting(key, nxt)
			Sfx.play("click", null, 0.85 + nxt * 0.4, -4.0)
		"sens":
			var ni := (_sens_index() + 1) % SENS_STOPS.size()
			Game.set_setting("cam_sens", SENS_STOPS[ni])
			Sfx.play("click", null, 1.0 + ni * 0.12)
		"action":
			Sfx.play("chime", null, 1.2)
			warp_home_requested.emit()
			closed.emit()
	queue_redraw()


func _sens_index() -> int:
	var cur := float(Game.get_setting("cam_sens", 1.0))
	var best := 1
	var best_d := INF
	for i in SENS_STOPS.size():
		var d := absf(cur - SENS_STOPS[i])
		if d < best_d:
			best_d = d
			best = i
	return best


func _draw() -> void:
	var pop := 1.0 - pow(1.0 - _open_t, 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.05, 0.14, 0.56 * pop))
	var r := card_rect()
	var center := r.get_center()
	draw_set_transform_matrix(Transform2D(0.0, center) * Transform2D(0.0, Vector2.ONE * lerpf(0.92, 1.0, pop), 0.0, Vector2.ZERO) * Transform2D(0.0, -center))
	UiTheme.draw_glass_rect(self, r, Color(0.14, 0.10, 0.26, 0.92), Color(1.0, 1.0, 1.0, 0.55), 28, 18, 3)

	var fb := UiTheme.font_bold()
	var fr := UiTheme.font_regular()
	draw_string(fb, Vector2(r.position.x + 28.0, r.position.y + 50.0), "Settings", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 100.0, 30, Color(1, 1, 1, 0.97))

	# Close X circle.
	var cc := _close_center()
	UiTheme.draw_gloss_circle(self, cc, 22.0, Color(0.96, 0.42, 0.50, 0.9), Color(1, 1, 1, 0.85))
	draw_line(cc + Vector2(-8, -8), cc + Vector2(8, 8), Color.WHITE, 3.2, true)
	draw_line(cc + Vector2(8, -8), cc + Vector2(-8, 8), Color.WHITE, 3.2, true)

	for i in ROWS.size():
		var row: Dictionary = ROWS[i]
		var rr := _row_rect(i)
		var sel := i == _selected
		var bg := Color(0.26, 0.20, 0.44, 0.85) if sel else Color(0.18, 0.14, 0.32, 0.65)
		var border := Color(1.0, 0.85, 0.40, 0.92) if sel else Color(1.0, 1.0, 1.0, 0.22)
		if row.kind == "action":
			bg = Color(0.95, 0.46, 0.54, 0.92) if sel else Color(0.86, 0.38, 0.48, 0.84)
			border = Color(1.0, 0.96, 0.72, 0.96) if sel else Color(1.0, 1.0, 1.0, 0.65)
		UiTheme.draw_glass_rect(self, rr, bg, border, 16, 4, 2)

		var ic := Vector2(rr.position.x + 30.0, rr.get_center().y)
		_draw_row_icon(row.id, ic)
		var tx := rr.position.x + 60.0
		var tw := rr.size.x - 280.0 if row.kind != "action" else rr.size.x - 90.0
		draw_string(fb, Vector2(tx, rr.position.y + rr.size.y * 0.46), row.title, HORIZONTAL_ALIGNMENT_LEFT, tw, 19, Color.WHITE)
		draw_string(fr, Vector2(tx, rr.position.y + rr.size.y * 0.80), row.sub, HORIZONTAL_ALIGNMENT_LEFT, tw, 13, Color(0.92, 0.90, 1.0, 0.82))

		var cr := _control_rect(rr)
		match row.kind:
			"toggle":
				var on := bool(Game.get_setting(row.id, false))
				_draw_pill_toggle(cr, on, "ON", "OFF")
			"fps":
				var on := bool(Game.get_setting(row.id, false))
				_draw_pill_toggle(cr, on, "120 FPS", "60 FPS")
			"slider":
				var v := float(Game.get_setting(row.id, 1.0))
				_draw_slider(cr, v)
			"sens":
				_draw_sens(cr, _sens_index())

	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_pill_toggle(cr: Rect2, on: bool, on_txt: String, off_txt: String) -> void:
	var fill := Color(0.28, 0.82, 0.58, 0.95) if on else Color(0.32, 0.30, 0.46, 0.88)
	UiTheme.draw_glass_rect(self, cr, fill, Color(1, 1, 1, 0.72), int(cr.size.y * 0.5), 3, 2)
	var knob_r := cr.size.y * 0.38
	var kx := cr.end.x - knob_r - 6.0 if on else cr.position.x + knob_r + 6.0
	draw_circle(Vector2(kx, cr.get_center().y), knob_r, Color.WHITE)
	var fb := UiTheme.font_bold()
	draw_string(fb, Vector2(cr.position.x, cr.get_center().y + 6.0), on_txt if on else off_txt, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 16, Color.WHITE)


func _draw_slider(cr: Rect2, val: float) -> void:
	var steps := 5
	var gap := 6.0
	var bw := (cr.size.x - gap * float(steps - 1)) / float(steps)
	var filled := int(roundf(val * float(steps)))
	for k in steps:
		var br := Rect2(Vector2(cr.position.x + k * (bw + gap), cr.position.y + 6.0), Vector2(bw, cr.size.y - 12.0))
		var col := Color(0.38, 0.86, 0.98, 0.95) if k < filled else Color(0.28, 0.25, 0.42, 0.78)
		UiTheme.draw_glass_rect(self, br, col, Color(1, 1, 1, 0.55 if k < filled else 0.22), 8, 2, 1)


func _draw_sens(cr: Rect2, active: int) -> void:
	var fb := UiTheme.font_bold()
	var gap := 4.0
	var bw := (cr.size.x - gap * 2.0) / 3.0
	for k in 3:
		var br := Rect2(Vector2(cr.position.x + k * (bw + gap), cr.position.y + 2.0), Vector2(bw, cr.size.y - 4.0))
		var col := Color(0.68, 0.52, 0.98, 0.95) if k == active else Color(0.26, 0.23, 0.40, 0.78)
		UiTheme.draw_glass_rect(self, br, col, Color(1, 1, 1, 0.8 if k == active else 0.25), 10, 2, 1)
		draw_string(fb, Vector2(br.position.x, br.get_center().y + 5.0), SENS_LABELS[k], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 13, Color.WHITE)


func _draw_row_icon(id: String, c: Vector2) -> void:
	var w := Color(1, 1, 1, 0.95)
	match id:
		"easy_mode":
			draw_circle(c + Vector2(0, 4), 8.0, Color(1.0, 0.86, 0.42))
			for k in 4:
				var a := lerpf(-2.4, -0.74, float(k) / 3.0)
				draw_circle(c + Vector2(cos(a), sin(a)) * 13.0 + Vector2(0, 2), 3.6, Color(1.0, 0.86, 0.42))
		"fps_120":
			draw_colored_polygon(PackedVector2Array([c + Vector2(3, -14), c + Vector2(-8, 1), c + Vector2(0, 1), c + Vector2(-3, 14), c + Vector2(9, -2), c + Vector2(1, -2)]), Color(0.55, 0.96, 1.0))
		"music_vol":
			draw_circle(c + Vector2(-5, 7), 5.0, w)
			draw_line(c + Vector2(0, 7), c + Vector2(0, -11), w, 2.8, true)
			draw_line(c + Vector2(0, -11), c + Vector2(10, -7), w, 3.6, true)
		"sfx_vol":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -4), c + Vector2(-4, -4), c + Vector2(2, -10), c + Vector2(2, 10), c + Vector2(-4, 4), c + Vector2(-10, 4)]), w)
			draw_arc(c + Vector2(3, 0), 6.0, -0.9, 0.9, 8, w, 2.4, true)
		"haptics":
			draw_rect(Rect2(c + Vector2(-6, -10), Vector2(12, 20)), w, false, 2.6)
			draw_arc(c + Vector2(-10, 0), 5.0, PI * 0.65, PI * 1.35, 6, Color(1.0, 0.82, 0.45), 2.4, true)
			draw_arc(c + Vector2(10, 0), 5.0, -PI * 0.35, PI * 0.35, 6, Color(1.0, 0.82, 0.45), 2.4, true)
		"cam_sens":
			draw_arc(c, 10.5, 0.0, TAU, 20, w, 2.4, true)
			draw_circle(c, 4.0, Color(0.75, 0.68, 1.0))
		"left_handed":
			draw_line(c + Vector2(-12, 0), c + Vector2(12, 0), w, 2.6, true)
			draw_polyline(PackedVector2Array([c + Vector2(-6, -6), c + Vector2(-12, 0), c + Vector2(-6, 6)]), w, 2.6, true)
			draw_polyline(PackedVector2Array([c + Vector2(6, -6), c + Vector2(12, 0), c + Vector2(6, 6)]), w, 2.6, true)
		"warp_home":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 0), c + Vector2(0, -13), c + Vector2(13, 0)]), w)
			draw_rect(Rect2(c + Vector2(-9, 0), Vector2(18, 12)), w)
			draw_rect(Rect2(c + Vector2(-3, 4), Vector2(6, 8)), Color(0.86, 0.38, 0.48))
