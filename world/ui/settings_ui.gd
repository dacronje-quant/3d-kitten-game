class_name SettingsUI
extends Control
## 5-Year-Old Friendly Storybook Quick Settings overlay:
## - Top 2x2 Kid Grid: Easy Mode, Music, Sound, and 1-Tap Go Home
## - Bottom expandable Parent Drawer (gear): 120 FPS, Camera Speed (turtle/cat/bolt),
##   Gentle Vibration, and Left-Handed Touch Flip.
## Works with Touch, Mouse, Keyboard, and Gamepad.

signal closed
signal warp_home_requested

const KID_ITEMS := [
	{"id": "easy_mode", "label": "Easy", "icon": "easy", "kind": "toggle", "col": Color(1.0, 0.80, 0.28)},
	{"id": "music_vol", "label": "", "icon": "music", "kind": "slider", "col": Color(0.24, 0.76, 0.96)},
	{"id": "sfx_vol", "label": "", "icon": "sfx", "kind": "slider", "col": Color(0.24, 0.78, 0.56)},
	{"id": "warp_home", "label": "Home", "icon": "home", "kind": "action", "col": Color(0.96, 0.48, 0.54)},
]

const PARENT_ITEMS := [
	{"id": "fps_120", "label": "120 FPS", "icon": "fps", "kind": "fps"},
	{"id": "cam_sens", "label": "", "icon": "camera", "kind": "sens"},
	{"id": "haptics", "label": "Buzz", "icon": "haptics", "kind": "toggle"},
	{"id": "left_handed", "label": "Flip", "icon": "hands", "kind": "toggle"},
]

const SENS_STOPS := [0.7, 1.0, 1.4]
const SENS_ICONS := ["turtle", "cat", "bolt"]

var _selected := 0
var _parent_open := false
var _open_t := 0.0
var _open_age := 0.0
var _nav_cd := 0.0
var _dragging_item := -1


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


func _total_items() -> int:
	return 5 + (PARENT_ITEMS.size() if _parent_open else 0)


func card_rect() -> Rect2:
	var w := clampf(size.x * 0.54, 560.0, 680.0)
	var h := clampf(size.y * 0.84, 520.0, 640.0) if _parent_open else clampf(size.y * 0.62, 400.0, 460.0)
	return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))


func _close_center() -> Vector2:
	var r := card_rect()
	return Vector2(r.end.x - 42.0, r.position.y + 42.0)


func _kid_tile_rect(i: int) -> Rect2:
	var r := card_rect()
	var pad := 28.0
	var gap := 16.0
	var tw := (r.size.x - pad * 2.0 - gap) * 0.5
	var th := 108.0 if _parent_open else 124.0
	var col := i % 2
	var row := i / 2
	var top := r.position.y + 84.0
	return Rect2(Vector2(r.position.x + pad + float(col) * (tw + gap), top + float(row) * (th + gap)), Vector2(tw, th))


func _drawer_btn_rect() -> Rect2:
	var r := card_rect()
	var t2 := _kid_tile_rect(2)
	var w := 196.0
	return Rect2(Vector2(r.get_center().x - w * 0.5, t2.end.y + 16.0), Vector2(w, 46.0))


func _parent_row_rect(pi: int) -> Rect2:
	var r := card_rect()
	var db := _drawer_btn_rect()
	var top := db.end.y + 12.0
	var avail := maxf(160.0, r.end.y - top - 20.0)
	var step := avail / float(PARENT_ITEMS.size())
	return Rect2(Vector2(r.position.x + 28.0, top + float(pi) * step), Vector2(r.size.x - 56.0, step - 7.0))


func _kid_slider_rect(tr: Rect2) -> Rect2:
	return Rect2(Vector2(tr.position.x + 18.0, tr.end.y - 42.0), Vector2(tr.size.x - 36.0, 26.0))


func _parent_ctrl_rect(rr: Rect2) -> Rect2:
	var cw := minf(210.0, rr.size.x * 0.42)
	var ch := minf(36.0, rr.size.y - 8.0)
	return Rect2(Vector2(rr.end.x - cw - 12.0, rr.position.y + (rr.size.y - ch) * 0.5), Vector2(cw, ch))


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
			_selected = posmod(_selected + (1 if vy > 0.0 else -1), _total_items())
			_nav_cd = 0.18
			Sfx.play("click", null, 1.1, -6.0)
			queue_redraw()
		elif absf(vx) > 0.45:
			_adjust_item(_selected, 1 if vx > 0.0 else -1)
			_nav_cd = 0.18
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact"):
		_activate_item(_selected)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		var pos: Vector2 = event.position
		var pressed: bool = event.pressed
		if not pressed:
			_dragging_item = -1
			return
		accept_event()
		if pos.distance_to(_close_center()) < 34.0 or not card_rect().has_point(pos):
			Sfx.play("click")
			closed.emit()
			return
		# Kid 2x2 tiles
		for i in 4:
			var tr := _kid_tile_rect(i)
			if tr.has_point(pos):
				_selected = i
				if KID_ITEMS[i].kind == "slider":
					_dragging_item = i
					_set_slider_from_x(i, pos.x)
				else:
					_activate_item(i)
				queue_redraw()
				return
		# Parent drawer toggle
		if _drawer_btn_rect().has_point(pos):
			_selected = 4
			_activate_item(4)
			return
		# Parent rows when expanded
		if _parent_open:
			for pi in PARENT_ITEMS.size():
				var rr := _parent_row_rect(pi)
				if rr.has_point(pos):
					_selected = 5 + pi
					if PARENT_ITEMS[pi].kind == "sens":
						var cr := _parent_ctrl_rect(rr)
						if cr.has_point(pos):
							var stop := clampi(int(((pos.x - cr.position.x) / maxf(cr.size.x, 1.0)) * 3.0), 0, 2)
							Game.set_setting("cam_sens", SENS_STOPS[stop])
							Sfx.play("click", null, 1.0 + stop * 0.12)
						else:
							_activate_item(5 + pi)
					else:
						_activate_item(5 + pi)
					queue_redraw()
					return
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _dragging_item >= 0:
		accept_event()
		_set_slider_from_x(_dragging_item, event.position.x)


func _set_slider_from_x(idx: int, px: float) -> void:
	var cr := _kid_slider_rect(_kid_tile_rect(idx))
	var t := clampf((px - cr.position.x) / maxf(cr.size.x, 1.0), 0.0, 1.0)
	var snapped_v := roundf(t * 5.0) / 5.0
	var key: String = KID_ITEMS[idx].id
	if absf(float(Game.get_setting(key, 1.0)) - snapped_v) > 0.01:
		Game.set_setting(key, snapped_v)
		Sfx.play("click", null, 0.85 + snapped_v * 0.4, -4.0)
		queue_redraw()


func _adjust_item(idx: int, dir: int) -> void:
	if idx < 4:
		var item: Dictionary = KID_ITEMS[idx]
		if item.kind == "slider":
			var cur := float(Game.get_setting(item.id, 1.0))
			var nxt := clampf(roundf((cur + dir * 0.2) * 5.0) / 5.0, 0.0, 1.0)
			Game.set_setting(item.id, nxt)
			Sfx.play("click", null, 0.85 + nxt * 0.4, -4.0)
		elif item.kind == "toggle":
			Game.set_setting(item.id, not bool(Game.get_setting(item.id, false)))
			Sfx.play("click", null, 1.15)
	elif idx >= 5 and _parent_open:
		var pi := idx - 5
		var item: Dictionary = PARENT_ITEMS[pi]
		if item.kind == "sens":
			var ni := clampi(_sens_index() + dir, 0, SENS_STOPS.size() - 1)
			Game.set_setting("cam_sens", SENS_STOPS[ni])
			Sfx.play("click", null, 1.0 + ni * 0.12)
		else:
			Game.set_setting(item.id, not bool(Game.get_setting(item.id, false)))
			Sfx.play("click", null, 1.15)
	queue_redraw()


func _activate_item(idx: int) -> void:
	if idx < 4:
		var item: Dictionary = KID_ITEMS[idx]
		match item.kind:
			"toggle":
				Game.set_setting(item.id, not bool(Game.get_setting(item.id, false)))
				Sfx.play("click", null, 1.15)
			"slider":
				var cur := float(Game.get_setting(item.id, 1.0))
				var nxt := 0.0 if cur >= 0.99 else clampf(roundf((cur + 0.2) * 5.0) / 5.0, 0.0, 1.0)
				Game.set_setting(item.id, nxt)
				Sfx.play("click", null, 0.85 + nxt * 0.4, -4.0)
			"action":
				Sfx.play("chime", null, 1.2)
				warp_home_requested.emit()
				closed.emit()
	elif idx == 4:
		_parent_open = not _parent_open
		if not _parent_open and _selected > 4:
			_selected = 4
		Sfx.play("click", null, 1.2 if _parent_open else 0.95)
	elif _parent_open:
		var item: Dictionary = PARENT_ITEMS[idx - 5]
		if item.kind == "sens":
			var ni := (_sens_index() + 1) % SENS_STOPS.size()
			Game.set_setting("cam_sens", SENS_STOPS[ni])
			Sfx.play("click", null, 1.0 + ni * 0.12)
		else:
			Game.set_setting(item.id, not bool(Game.get_setting(item.id, false)))
			Sfx.play("click", null, 1.15)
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
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.07, 0.22, 0.56 * pop))
	var r := card_rect()
	var center := r.get_center()
	draw_set_transform_matrix(Transform2D(0.0, center) * Transform2D(0.0, Vector2.ONE * lerpf(0.92, 1.0, pop), 0.0, Vector2.ZERO) * Transform2D(0.0, -center))

	# Warm Creamy Storybook Card!
	UiTheme.draw_story_rect(self, r, Color(1.0, 0.98, 0.94), UiTheme.LAVENDER, 34, 10.0, {
		"border_w": 4, "shadow": 24, "stitch": Color(0.65, 0.50, 0.98, 0.42), "stitch_inset": 11.0,
		"dots": Color(0.65, 0.50, 0.98, 0.06)})

	# Folded Lavender Ribbon + Round Coral X!
	var rib_w := minf(340.0, r.size.x - 160.0)
	UiTheme.draw_ribbon(self, Rect2(Vector2(r.get_center().x - rib_w * 0.5, r.position.y + 14.0), Vector2(rib_w, 50.0)), "Settings", UiTheme.LAVENDER, 26)
	KidUi.draw_close_x_circle(self, _close_center(), 24.0)

	var fb := UiTheme.font_bold()

	# 1. Top 2x2 Kid-First Picture Tiles!
	for i in 4:
		var item: Dictionary = KID_ITEMS[i]
		var tr := _kid_tile_rect(i)
		var sel := i == _selected
		var col: Color = item.col
		var is_action := str(item.kind) == "action"
		var fill := col if is_action else col.lerp(Color.WHITE, 0.80)
		var rim := UiTheme.GOLD if sel else (Color.WHITE if is_action else col)
		UiTheme.draw_story_rect(self, tr, fill, rim, 24, 6.0, {"border_w": 4 if sel else 3, "shadow": 8})

		if item.kind == "slider":
			var ic := Vector2(tr.get_center().x, tr.position.y + 34.0)
			UiTheme.draw_gloss_circle(self, ic, 24.0, col, Color.WHITE, false, 0.0, 3.0)
			KidUi.draw_icon(self, str(item.icon), ic, 13.0, Color.WHITE)
			_draw_slider(_kid_slider_rect(tr), float(Game.get_setting(item.id, 1.0)), col)
		elif item.kind == "toggle":
			var on := bool(Game.get_setting(item.id, false))
			var ic := Vector2(tr.position.x + 42.0, tr.position.y + (tr.size.y - 6.0) * 0.5)
			UiTheme.draw_gloss_circle(self, ic, 26.0, col, Color.WHITE, false, 0.35 if on else 0.0, 3.0)
			KidUi.draw_icon(self, str(item.icon), ic, 14.0, Color.WHITE)
			draw_string(fb, Vector2(tr.position.x + 76.0, tr.position.y + 38.0), str(item.label), HORIZONTAL_ALIGNMENT_LEFT, tr.size.x - 90.0, 22, UiTheme.INK)
			var sr := Rect2(Vector2(tr.position.x + 76.0, tr.end.y - 54.0), Vector2(minf(124.0, tr.size.x - 96.0), 36.0))
			_draw_pill_toggle(sr, on, "ON", "OFF")
		else:
			# 1-Tap Coral Go Home Card!
			var cy := tr.position.y + (tr.size.y - 6.0) * 0.5
			KidUi.draw_icon(self, "home", Vector2(tr.get_center().x - 42.0, cy), 22.0, Color.WHITE)
			KidUi.draw_puffy(self, Vector2(tr.get_center().x - 10.0, cy + 10.0), str(item.label), HORIZONTAL_ALIGNMENT_LEFT, 120.0, 28, Color.WHITE, col.darkened(0.55), {"depth": 2.0, "outline": 4, "shadow": 0.16})

	# 2. Expandable Parent Gear Drawer Pill!
	var db := _drawer_btn_rect()
	var d_sel := _selected == 4
	UiTheme.draw_story_rect(self, db, Color(0.92, 0.90, 0.97), UiTheme.GOLD if d_sel else Color(0.76, 0.72, 0.88), 22, 4.0, {"border_w": 3 if d_sel else 2, "shadow": 4})
	var dcy := db.position.y + (db.size.y - 4.0) * 0.5
	KidUi.draw_icon(self, "gear", Vector2(db.position.x + 28.0, dcy), 12.0, Color(0.46, 0.38, 0.64))
	draw_string(fb, Vector2(db.position.x + 48.0, dcy + 7.0), "More  " + ("▴" if _parent_open else "▾"), HORIZONTAL_ALIGNMENT_LEFT, db.size.x - 56.0, 18, Color(0.36, 0.28, 0.54))

	# 3. Parent Rows (compact icon + control, zero sub-sentences!)
	if _parent_open:
		for pi in PARENT_ITEMS.size():
			var item: Dictionary = PARENT_ITEMS[pi]
			var rr := _parent_row_rect(pi)
			var psel := _selected == (5 + pi)
			UiTheme.draw_story_rect(self, rr, Color(0.96, 0.94, 0.99), UiTheme.GOLD if psel else Color(0.84, 0.80, 0.94), 16, 3.0, {"border_w": 3 if psel else 2, "shadow": 3})
			var rcy := rr.position.y + (rr.size.y - 3.0) * 0.5
			KidUi.draw_icon(self, str(item.icon), Vector2(rr.position.x + 28.0, rcy), 13.0, UiTheme.LAVENDER.darkened(0.18))
			if str(item.label) != "":
				draw_string(fb, Vector2(rr.position.x + 54.0, rcy + 7.0), str(item.label), HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 280.0, 18, UiTheme.INK)
			var cr := _parent_ctrl_rect(rr)
			match item.kind:
				"toggle":
					_draw_pill_toggle(cr, bool(Game.get_setting(item.id, false)), "ON", "OFF")
				"fps":
					_draw_pill_toggle(cr, bool(Game.get_setting(item.id, false)), "120", "60")
				"sens":
					_draw_sens_icons(cr, _sens_index())

	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_pill_toggle(cr: Rect2, on: bool, on_txt: String, off_txt: String) -> void:
	var fill := UiTheme.MINT if on else Color(0.72, 0.70, 0.82)
	UiTheme.draw_story_rect(self, cr, fill, Color.WHITE, int(cr.size.y * 0.5), 3.0, {"border_w": 2, "shadow": 3})
	var knob_r := (cr.size.y - 4.0) * 0.38
	var ky := cr.position.y + (cr.size.y - 3.0) * 0.5
	var kx := cr.end.x - knob_r - 6.0 if on else cr.position.x + knob_r + 6.0
	draw_circle(Vector2(kx, ky), knob_r, Color.WHITE)
	var tx := cr.position.x + (8.0 if on else knob_r * 2.0 + 6.0)
	var tw := cr.size.x - knob_r * 2.0 - 14.0
	draw_string(UiTheme.font_bold(), Vector2(tx, ky + 6.0), on_txt if on else off_txt, HORIZONTAL_ALIGNMENT_CENTER, tw, 15, Color.WHITE)


func _draw_slider(cr: Rect2, val: float, accent: Color) -> void:
	var steps := 5
	var gap := 6.0
	var bw := (cr.size.x - gap * float(steps - 1)) / float(steps)
	var filled := int(roundf(val * float(steps)))
	for k in steps:
		var br := Rect2(Vector2(cr.position.x + k * (bw + gap), cr.position.y), Vector2(bw, cr.size.y))
		var col := accent if k < filled else Color(0.84, 0.82, 0.92)
		UiTheme.draw_story_rect(self, br, col, Color.WHITE, 9, 2.0, {"border_w": 2, "shadow": 2})


func _draw_sens_icons(cr: Rect2, active: int) -> void:
	var gap := 6.0
	var bw := (cr.size.x - gap * 2.0) / 3.0
	for k in 3:
		var br := Rect2(Vector2(cr.position.x + float(k) * (bw + gap), cr.position.y), Vector2(bw, cr.size.y))
		var col := UiTheme.LAVENDER if k == active else Color(0.86, 0.84, 0.94)
		UiTheme.draw_story_rect(self, br, col, Color.WHITE, 12, 2.0, {"border_w": 2, "shadow": 2})
		KidUi.draw_icon(self, SENS_ICONS[k], Vector2(br.get_center().x, br.position.y + (br.size.y - 2.0) * 0.5), 11.0, Color.WHITE if k == active else Color(0.46, 0.40, 0.62))
