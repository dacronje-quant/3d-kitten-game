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
var _bg: ColorRect
## Each switch's knob, 0 (off) .. 1 (on), so it slides across instead of jumping.
var _knobs: Dictionary = {}

const ROW_COLS := {
	"easy_mode": Color(1.0, 0.74, 0.28), "fps_120": Color(0.22, 0.74, 0.96), "music_vol": Color(0.98, 0.48, 0.66),
	"sfx_vol": Color(0.28, 0.78, 0.56), "haptics": Color(0.98, 0.58, 0.32), "cam_sens": Color(0.64, 0.50, 0.98),
	"left_handed": Color(0.30, 0.62, 0.98), "warp_home": Color(0.96, 0.46, 0.54),
}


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


func card_rect() -> Rect2:
	var w := clampf(size.x * 0.60, 600.0, 900.0)
	var h := clampf(size.y * 0.90, 560.0, 880.0)
	return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))


func _close_center() -> Vector2:
	var r := card_rect()
	return Vector2(r.end.x - 50.0, r.position.y + 48.0)


func _row_rect(idx: int) -> Rect2:
	var r := card_rect()
	var top := r.position.y + 100.0
	var avail := r.size.y - 138.0
	var step := avail / float(ROWS.size())
	var h := step - 10.0
	return Rect2(Vector2(r.position.x + 32.0, top + idx * step), Vector2(r.size.x - 64.0, h))


func _control_rect(row_r: Rect2) -> Rect2:
	var cw := minf(260.0, row_r.size.x * 0.36)
	var ch := minf(50.0, row_r.size.y - 18.0)
	return Rect2(Vector2(row_r.end.x - cw - 18.0, row_r.position.y + (row_r.size.y - 7.0 - ch) * 0.5), Vector2(cw, ch))


func _process(delta: float) -> void:
	_open_age += delta
	if _open_t < 1.0:
		_open_t = minf(1.0, _open_t + delta * 3.4)
		queue_redraw()
	for row in ROWS:
		if row.kind in ["toggle", "fps"]:
			var want := 1.0 if bool(Game.get_setting(row.id, false)) else 0.0
			var now := float(_knobs.get(row.id, want))
			if absf(now - want) > 0.004:
				now = lerpf(now, want, 1.0 - exp(-delta * 16.0))
				queue_redraw()
			else:
				now = want
			_knobs[row.id] = now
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
	# A finger also arrives as a pretend mouse click: counting both would flip every
	# switch straight back again.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event()
		return
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		var pos: Vector2 = event.position
		var pressed: bool = event.pressed
		if not pressed:
			_dragging_row = -1
			return
		accept_event()
		if pos.distance_to(_close_center()) < 42.0 or not card_rect().has_point(pos):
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
	var pop := UiTheme.ease_out_back(_open_t)
	_bg.modulate.a = clampf(_open_t * 2.0, 0.0, 1.0)
	var r := card_rect()
	var center := r.get_center()
	draw_set_transform_matrix(Transform2D(0.0, center) * Transform2D((1.0 - _open_t) * -0.06, Vector2(lerpf(0.82, 1.0, pop), lerpf(0.72, 1.0, pop)), 0.0, Vector2.ZERO) * Transform2D(0.0, -center))
	var rim := Color(0.40, 0.66, 1.0)
	UiTheme.draw_story_rect(self, r, Color(1.0, 0.98, 0.95), rim, 42, 14.0, {"border_w": 5, "shadow": 30, "stitch": Color(rim, 0.45), "stitch_inset": 13.0, "dots": Color(rim, 0.07)})
	UiTheme.draw_puffy(self, r.position + Vector2(44.0, 68.0), "Settings", HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(0.36, 0.66, 1.0), Color(0.12, 0.22, 0.56), {"sticker": true})
	UiTheme.draw_close(self, _close_center(), 32.0)

	var fb := UiTheme.font_bold()
	for i in ROWS.size():
		var row: Dictionary = ROWS[i]
		var rr := _row_rect(i)
		var sel := i == _selected
		var col: Color = ROW_COLS.get(row.id, UiTheme.AQUA)
		var act: bool = row.kind == "action"
		UiTheme.draw_story_rect(self, rr, col if act else col.lerp(Color.WHITE, 0.82), UiTheme.GOLD if sel else Color.WHITE, 28, 7.0,
			{"border_w": 5 if sel else 4, "shadow": 8, "lip": col.darkened(0.22) if act else col.lerp(Color.WHITE, 0.30)})
		var ih := minf(rr.size.y - 24.0, 58.0)
		var ic := Vector2(rr.position.x + 52.0, rr.position.y + (rr.size.y - 7.0) * 0.5)
		UiTheme.draw_gloss_circle(self, ic, ih * 0.5, col if not act else Color(1.0, 0.84, 0.42), Color.WHITE)
		var id: String = row.id
		if not UiPuff.draw(self, "set_" + id, ic, ih * 0.62, 32.0, func(ci: CanvasItem, at: Vector2, s: float) -> void: _draw_row_icon(ci, id, at, s)):
			_draw_row_icon(self, id, ic, ih / 50.0)
			draw_set_transform_matrix(Transform2D(0.0, center) * Transform2D(0.0, -center))
		var tx := rr.position.x + 98.0
		var mid := rr.position.y + (rr.size.y - 7.0) * 0.5
		if act:
			UiTheme.draw_puffy(self, Vector2(tx, mid + 11.0), row.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE, col.darkened(0.55))
			continue
		UiTheme.draw_puffy(self, Vector2(tx, mid + 1.0), row.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, col.lerp(Color.WHITE, 0.06), col.darkened(0.62), {"sticker": true, "shadow": 0.08})
		draw_string(fb, Vector2(tx, mid + 25.0), row.sub, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 400.0, 15, Color(0.44, 0.36, 0.56))

		var cr := _control_rect(rr)
		match row.kind:
			"toggle":
				_draw_switch(cr, float(_knobs.get(id, 0.0)), "On", "Off")
			"fps":
				_draw_switch(cr, float(_knobs.get(id, 0.0)), "120", "60")
			"slider":
				_draw_slider(cr, float(Game.get_setting(row.id, 1.0)), col)
			"sens":
				_draw_sens(cr, _sens_index(), col)

	draw_set_transform_matrix(Transform2D.IDENTITY)


## A chunky light switch: a dished track and a big shiny knob.
func _draw_switch(cr: Rect2, k: float, on_txt: String, off_txt: String) -> void:
	var track := Rect2(Vector2(cr.end.x - 150.0, cr.position.y), Vector2(150.0, cr.size.y))
	var fill := Color(0.70, 0.68, 0.80).lerp(Color(0.26, 0.82, 0.54), k)
	var rad := int(track.size.y * 0.5)
	UiTheme.draw_story_rect(self, track, fill, Color.WHITE, rad, 0.0, {"border_w": 4, "shadow": 4, "sheen": 0.0})
	StoryBox._shade(get_canvas_item(), track.grow(-4.0), float(rad - 4), Color(0.10, 0.04, 0.24, 0.34), Color(0.10, 0.04, 0.24, 0.0), 0.0, 0.55)
	var kr := track.size.y * 0.5 + 1.0
	var kx := lerpf(track.position.x + kr + 1.0, track.end.x - kr - 1.0, k)
	var lbl := on_txt if k > 0.5 else off_txt
	var lx := track.position.x + (12.0 if k > 0.5 else kr * 2.0 - 4.0)
	UiTheme.draw_puffy(self, Vector2(lx, track.get_center().y + 8.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, track.size.x - kr * 2.0 - 8.0, 23, Color.WHITE, fill.darkened(0.5), {"shadow": 0.0})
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


func _draw_sens(cr: Rect2, active: int, col: Color) -> void:
	var gap := 6.0
	var bw := (cr.size.x - gap * 2.0) / 3.0
	for k in 3:
		var br := Rect2(Vector2(cr.position.x + k * (bw + gap), cr.position.y), Vector2(bw, cr.size.y))
		var on := k == active
		UiTheme.draw_story_rect(self, br, col if on else Color(0.90, 0.88, 0.96), Color.WHITE, 18, 5.0 if on else 3.0, {"border_w": 3, "shadow": 5})
		if on:
			UiTheme.draw_puffy(self, Vector2(br.position.x, br.get_center().y + 4.0), SENS_LABELS[k], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 18, Color.WHITE, col.darkened(0.5), {"shadow": 0.0})
		else:
			draw_string(UiTheme.font_bold(), Vector2(br.position.x, br.get_center().y + 4.0), SENS_LABELS[k], HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 17, Color(0.50, 0.44, 0.62))


func _draw_row_icon(ci: CanvasItem, id: String, c: Vector2, s: float) -> void:
	ci.draw_set_transform(c, 0.0, Vector2.ONE * s)
	c = Vector2.ZERO
	var w := Color(1, 1, 1, 0.95)
	match id:
		"easy_mode":
			ci.draw_circle(c + Vector2(0, 4), 8.0, w)
			for k in 4:
				var a := lerpf(-2.4, -0.74, float(k) / 3.0)
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * 13.0 + Vector2(0, 2), 3.6, w)
		"fps_120":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(3, -14), c + Vector2(-8, 1), c + Vector2(0, 1), c + Vector2(-3, 14), c + Vector2(9, -2), c + Vector2(1, -2)]), w)
		"music_vol":
			ci.draw_circle(c + Vector2(-5, 7), 5.0, w)
			ci.draw_line(c + Vector2(0, 7), c + Vector2(0, -11), w, 2.8, true)
			ci.draw_line(c + Vector2(0, -11), c + Vector2(10, -7), w, 3.6, true)
		"sfx_vol":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -4), c + Vector2(-4, -4), c + Vector2(2, -10), c + Vector2(2, 10), c + Vector2(-4, 4), c + Vector2(-10, 4)]), w)
			ci.draw_arc(c + Vector2(3, 0), 6.0, -0.9, 0.9, 8, w, 2.4, true)
		"haptics":
			ci.draw_rect(Rect2(c + Vector2(-6, -10), Vector2(12, 20)), w, false, 2.6)
			ci.draw_arc(c + Vector2(-10, 0), 5.0, PI * 0.65, PI * 1.35, 6, w, 2.4, true)
			ci.draw_arc(c + Vector2(10, 0), 5.0, -PI * 0.35, PI * 0.35, 6, w, 2.4, true)
		"cam_sens":
			ci.draw_arc(c, 10.5, 0.0, TAU, 20, w, 2.4, true)
			ci.draw_circle(c, 4.0, Color(0.75, 0.68, 1.0))
		"left_handed":
			ci.draw_line(c + Vector2(-12, 0), c + Vector2(12, 0), w, 2.6, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-6, -6), c + Vector2(-12, 0), c + Vector2(-6, 6)]), w, 2.6, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(6, -6), c + Vector2(12, 0), c + Vector2(6, 6)]), w, 2.6, true)
		"warp_home":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 0), c + Vector2(0, -13), c + Vector2(13, 0)]), w)
			ci.draw_rect(Rect2(c + Vector2(-9, 0), Vector2(18, 12)), w)
			ci.draw_rect(Rect2(c + Vector2(-3, 4), Vector2(6, 8)), Color(0.86, 0.38, 0.48))
	ci.draw_set_transform(Vector2.ZERO)
