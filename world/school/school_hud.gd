class_name SchoolHud
extends Control
## Storybook Glass HUD overlay while playing inside Miss Whiskers' Sky Schoolyard:
## - Top-center visual signal bar (Traffic Light for Stop/Go, Teacher Move for
##   Copy Teacher, Target Color Emblem for Color Dash) + Leave Class pill.
## - Bottom-center 4 big glossy icon buttons during Copy Teacher (also keys 1-4).
## - Celebratory Victory Card with Play Again, Switch Class, and Back to School.

signal leave_requested
signal play_again_requested
signal switch_game_requested(game_id: String)
signal copy_move_picked(move_id: String)

const COPY_MOVES := [
	{"id": "sit", "label": "Sit", "color": Color(0.36, 0.68, 1.0)},
	{"id": "wave", "label": "Wave", "color": Color(1.0, 0.48, 0.64)},
	{"id": "dance", "label": "Dance", "color": Color(1.0, 0.78, 0.24)},
	{"id": "roll", "label": "Roll", "color": Color(0.68, 0.50, 0.98)},
]
const COPY_PAD_GLYPHS := ["X", "Y", "B", "A"]
const COPY_PAD_COLORS := [
	Color(0.24, 0.56, 0.96),
	Color(0.96, 0.74, 0.16),
	Color(0.94, 0.30, 0.34),
	Color(0.26, 0.78, 0.44),
]

const DASH_COLORS := [
	{"id": "red", "label": "Red Apple", "color": Color(0.95, 0.34, 0.40)},
	{"id": "blue", "label": "Blue Fish", "color": Color(0.30, 0.66, 0.98)},
	{"id": "yellow", "label": "Gold Star", "color": Color(1.0, 0.80, 0.22)},
	{"id": "green", "label": "Mint Leaf", "color": Color(0.32, 0.82, 0.50)},
]

var controls: TouchControls
var game_id := "stop_go"
var status_text := ""
var banner_accent := UiTheme.MINT
var light_state := "countdown"   # countdown | green | yellow | red
var progress := 0.0
var stars := 0
var max_stars := 5
var target_move := ""
var target_color_idx := -1
var timer_frac := 0.0
var copy_buttons_active := false

var _flash_text := ""
var _flash_color := UiTheme.GOLD
var _flash_t := 0.0
var _pulse_t := 0.0

var _leave_btn: Button
var _victory_root: Control
var _copy_bar_rect := Rect2()
var _copy_centers: Array[Vector2] = []
var _copy_hover := -1
const COPY_BTN_R := 52.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_leave_button()
	_fit()
	get_viewport().size_changed.connect(_fit)
	Game.input_mode_changed.connect(_on_input_mode_changed)


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.disconnect(_fit)
	if is_instance_valid(Game) and Game.input_mode_changed.is_connected(_on_input_mode_changed):
		Game.input_mode_changed.disconnect(_on_input_mode_changed)
	_clear_touch_blocks()


func _on_input_mode_changed(_is_gamepad: bool) -> void:
	queue_redraw()


func _build_leave_button() -> void:
	_leave_btn = Button.new()
	_leave_btn.text = "Back to School"
	_leave_btn.custom_minimum_size = Vector2(174, 44)
	_leave_btn.add_theme_font_override("font", UiTheme.font_bold())
	_leave_btn.add_theme_font_size_override("font_size", 17)
	var sb := UiTheme.make_stylebox(UiTheme.CORAL, Color.WHITE, 20, 2, 8)
	_leave_btn.add_theme_stylebox_override("normal", sb)
	_leave_btn.add_theme_stylebox_override("hover", sb)
	_leave_btn.add_theme_stylebox_override("pressed", sb)
	_leave_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_leave_btn.add_theme_color_override("font_color", Color.WHITE)
	_leave_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_leave_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		leave_requested.emit())
	add_child(_leave_btn)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	if _leave_btn:
		_leave_btn.position = Vector2((size.x - 174.0) * 0.5, 112.0)
	_update_copy_layout()
	_sync_touch_blocks()
	queue_redraw()


func _update_copy_layout() -> void:
	_copy_centers.clear()
	var gap := 124.0
	var start_x := size.x * 0.5 - gap * 1.5
	var cy := size.y - 96.0
	for i in COPY_MOVES.size():
		_copy_centers.append(Vector2(start_x + i * gap, cy))
	_copy_bar_rect = Rect2(Vector2(start_x - COPY_BTN_R - 22.0, cy - COPY_BTN_R - 18.0),
		Vector2(gap * 3.0 + (COPY_BTN_R + 22.0) * 2.0, (COPY_BTN_R + 24.0) * 2.0))


func _sync_touch_blocks() -> void:
	if controls == null or not is_instance_valid(controls):
		return
	if _victory_root != null and is_instance_valid(_victory_root):
		controls.block_rect = Rect2(Vector2.ZERO, size)
		controls.extra_block_rects.clear()
		return
	controls.block_rect = Rect2()
	var rects: Array[Rect2] = []
	if _leave_btn and _leave_btn.visible:
		rects.append(_leave_btn.get_global_rect().grow(6.0))
	if game_id == "copy_teacher":
		rects.append(_copy_bar_rect.grow(8.0))
	controls.extra_block_rects = rects


func _clear_touch_blocks() -> void:
	if controls != null and is_instance_valid(controls):
		controls.extra_block_rects.clear()
		controls.block_rect = Rect2()


func set_game(id: String) -> void:
	game_id = id
	hide_victory()
	status_text = ""
	light_state = "countdown"
	progress = 0.0
	stars = 0
	target_move = ""
	target_color_idx = -1
	timer_frac = 0.0
	copy_buttons_active = false
	_flash_t = 0.0
	_update_copy_layout()
	_sync_touch_blocks()
	queue_redraw()


func show_flash(text: String, col := UiTheme.GOLD, duration := 1.4) -> void:
	_flash_text = text
	_flash_color = col
	_flash_t = duration
	queue_redraw()


func show_victory(title: String, earned_stars: int, total_stars: int, coins_won: int, xp_won: int, badge_text: String) -> void:
	hide_victory()
	if _leave_btn:
		_leave_btn.visible = false
	_victory_root = Control.new()
	_victory_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_victory_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.08, 0.22, 0.50)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(600, 390)
	var sb := UiTheme.make_stylebox(UiTheme.CREAM, UiTheme.GOLD, 30, 4, 20)
	sb.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", sb)
	_victory_root.add_child(panel)

	var fb := UiTheme.font_bold()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = title
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", fb)
	hdr.add_theme_font_size_override("font_size", 34)
	hdr.add_theme_color_override("font_color", UiTheme.INK)
	vb.add_child(hdr)

	var star_str := ""
	for i in total_stars:
		star_str += "★ " if i < earned_stars else "☆ "
	var star_lbl := Label.new()
	star_lbl.text = star_str.strip_edges()
	star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star_lbl.add_theme_font_override("font", fb)
	star_lbl.add_theme_font_size_override("font_size", 40)
	star_lbl.add_theme_color_override("font_color", Color(0.96, 0.72, 0.14))
	vb.add_child(star_lbl)

	var rew := Label.new()
	rew.text = "+%d Fish Coins   ·   +%d XP" % [coins_won, xp_won]
	rew.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rew.add_theme_font_override("font", fb)
	rew.add_theme_font_size_override("font_size", 22)
	rew.add_theme_color_override("font_color", Color(0.24, 0.44, 0.66))
	vb.add_child(rew)

	if badge_text != "":
		var bdg := Label.new()
		bdg.text = badge_text
		bdg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bdg.add_theme_font_override("font", fb)
		bdg.add_theme_font_size_override("font_size", 20)
		bdg.add_theme_color_override("font_color", UiTheme.CORAL)
		vb.add_child(bdg)

	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 14)
	vb.add_child(row1)
	row1.add_child(_pill_button("Play Again", UiTheme.MINT, 210, 56, func() -> void:
		Sfx.play("click")
		play_again_requested.emit()))
	row1.add_child(_pill_button("Back to School", UiTheme.CORAL, 210, 56, func() -> void:
		Sfx.play("click")
		leave_requested.emit()))

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	vb.add_child(row2)
	var labels := {"stop_go": "Stop / Go", "copy_teacher": "Copy Teacher", "color_dash": "Color Dash"}
	for other_id in ["stop_go", "copy_teacher", "color_dash"]:
		if other_id == game_id:
			continue
		var oid: String = other_id
		row2.add_child(_pill_button("Try " + labels[oid], UiTheme.AQUA, 200, 46, func() -> void:
			Sfx.play("click")
			switch_game_requested.emit(oid)))

	panel.modulate.a = 0.0
	var tw := panel.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_sync_touch_blocks()
	queue_redraw()


func hide_victory() -> void:
	if _victory_root and is_instance_valid(_victory_root):
		_victory_root.queue_free()
	_victory_root = null
	if _leave_btn:
		_leave_btn.visible = true
	_sync_touch_blocks()


func _pill_button(txt: String, col: Color, w: float, h: float, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_override("font", UiTheme.font_bold())
	b.add_theme_font_size_override("font_size", 19)
	var sb := UiTheme.make_stylebox(col, Color.WHITE, 22, 2, 8)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.pressed.connect(cb)
	return b


func _process(delta: float) -> void:
	_pulse_t += delta
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _victory_root != null and is_instance_valid(_victory_root):
		if event is InputEventJoypadButton and event.pressed:
			if event.button_index == JOY_BUTTON_A:
				Sfx.play("click")
				play_again_requested.emit()
				get_viewport().set_input_as_handled()
			elif event.button_index == JOY_BUTTON_B:
				Sfx.play("click")
				leave_requested.emit()
				get_viewport().set_input_as_handled()
		return
	if game_id != "copy_teacher":
		return
	if event is InputEventJoypadButton and event.pressed:
		var pidx := -1
		match event.button_index:
			JOY_BUTTON_X: pidx = 0
			JOY_BUTTON_Y: pidx = 1
			JOY_BUTTON_B: pidx = 2
			JOY_BUTTON_A: pidx = 3
		if pidx >= 0:
			copy_move_picked.emit(COPY_MOVES[pidx].id)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var idx := -1
		match event.physical_keycode:
			KEY_1: idx = 0
			KEY_2: idx = 1
			KEY_3: idx = 2
			KEY_4: idx = 3
		if idx >= 0:
			copy_move_picked.emit(COPY_MOVES[idx].id)
			return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion:
		var h := _hit_copy_btn(event.position)
		if h != _copy_hover:
			_copy_hover = h
			queue_redraw()
		return
	var pos := Vector2.INF
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	if pos == Vector2.INF:
		return
	var hit := _hit_copy_btn(pos)
	if hit >= 0:
		copy_move_picked.emit(COPY_MOVES[hit].id)


func _hit_copy_btn(p: Vector2) -> int:
	for i in _copy_centers.size():
		if p.distance_to(_copy_centers[i]) <= COPY_BTN_R * 1.15:
			return i
	return -1


func _draw() -> void:
	if _victory_root != null and is_instance_valid(_victory_root):
		return
	var fb := UiTheme.font_bold()
	var cx := size.x * 0.5

	# Top-center Class Signal Banner.
	var bw := 430.0
	var bh := 84.0
	var top_r := Rect2(Vector2(cx - bw * 0.5, 18.0), Vector2(bw, bh))
	UiTheme.draw_glass_rect(self, top_r, Color(0.14, 0.10, 0.24, 0.72), banner_accent, 26, 12, 3)

	match game_id:
		"stop_go":
			_draw_stop_go_banner(top_r, fb)
		"copy_teacher":
			_draw_copy_banner(top_r, fb)
			_draw_copy_buttons(fb)
		"color_dash":
			_draw_color_dash_banner(top_r, fb)

	# Playful transient feedback toast (e.g. "Oops! Freeze on Red!" or "Super Statue! +1").
	if _flash_t > 0.0:
		var a := clampf(_flash_t / 0.35, 0.0, 1.0)
		var fr := Rect2(Vector2(cx - 175.0, 168.0), Vector2(350.0, 48.0))
		UiTheme.draw_glass_rect(self, fr, Color(0.14, 0.10, 0.24, 0.84 * a), Color(_flash_color.r, _flash_color.g, _flash_color.b, a), 22, 10, 2)
		draw_string(fb, fr.position + Vector2(0, 32), _flash_text, HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, 22, Color(1, 1, 1, a))


func _draw_stop_go_banner(r: Rect2, fb: Font) -> void:
	# 3 Traffic Light lamps on the left of the pill.
	var lx := r.position.x + 42.0
	var cy := r.get_center().y
	var lamps := [
		["red", Color(0.96, 0.24, 0.28)],
		["yellow", Color(1.0, 0.80, 0.18)],
		["green", Color(0.24, 0.88, 0.46)],
	]
	for i in 3:
		var c := Vector2(lx + i * 38.0, cy)
		var on: bool = light_state == str(lamps[i][0])
		var col: Color = lamps[i][1]
		if on:
			draw_circle(c, 20.0 + sin(_pulse_t * 10.0) * 2.0, Color(col.r, col.g, col.b, 0.35))
		draw_circle(c, 14.5, col if on else Color(0.26, 0.24, 0.34))
		draw_arc(c, 14.5, 0.0, TAU, 24, Color.WHITE if on else Color(1, 1, 1, 0.3), 2.2, true)
	draw_string(fb, Vector2(r.position.x + 152.0, r.position.y + 39.0), status_text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 168.0, 26, Color.WHITE)
	# Progress bar toward finish line.
	var pb := Rect2(Vector2(r.position.x + 162.0, r.position.y + 52.0), Vector2(r.size.x - 186.0, 16.0))
	UiTheme.draw_glass_rect(self, pb, Color(1, 1, 1, 0.20), Color(1, 1, 1, 0.45), 8, 0, 1)
	var fw := pb.size.x * clampf(progress, 0.0, 1.0)
	if fw > 4.0:
		UiTheme.draw_glass_rect(self, Rect2(pb.position + Vector2(1, 1), Vector2(fw - 2.0, pb.size.y - 2.0)), UiTheme.MINT, Color(0, 0, 0, 0), 7, 0, 0)


func _draw_copy_banner(r: Rect2, fb: Font) -> void:
	draw_string(fb, Vector2(r.position.x + 16.0, r.position.y + 34.0), status_text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 32.0, 24, Color.WHITE)
	# 5 Star slots + timer bar.
	var sx0 := r.get_center().x - 72.0
	for i in max_stars:
		var sc := Vector2(sx0 + i * 36.0, r.position.y + 56.0)
		_draw_star5(sc, 12.0, UiTheme.GOLD if i < stars else Color(1, 1, 1, 0.25))
	if timer_frac > 0.0:
		var tb := Rect2(Vector2(r.position.x + 28.0, r.end.y - 10.0), Vector2((r.size.x - 56.0) * clampf(timer_frac, 0.0, 1.0), 5.0))
		draw_rect(tb, UiTheme.GOLD)


func _draw_copy_buttons(fb: Font) -> void:
	UiTheme.draw_glass_rect(self, _copy_bar_rect, UiTheme.GLASS_DARK, Color(1, 1, 1, 0.55), 34, 12, 2)
	for i in COPY_MOVES.size():
		var m: Dictionary = COPY_MOVES[i]
		var c := _copy_centers[i]
		var is_hint: bool = copy_buttons_active and str(m.id) == target_move
		var halo := (0.65 + 0.3 * sin(_pulse_t * 7.0)) if is_hint else (0.45 if i == _copy_hover else 0.0)
		var sc := 1.08 if i == _copy_hover else 1.0
		var col: Color = m.color
		if not copy_buttons_active:
			col = col.darkened(0.22)
		UiTheme.draw_gloss_circle(self, c, COPY_BTN_R * sc, col, Color.WHITE, false, halo)
		_draw_move_icon(m.id, c + Vector2(0, -4), 0.72 * sc, Color.WHITE)
		draw_string(fb, c + Vector2(-46, 39), m.label, HORIZONTAL_ALIGNMENT_CENTER, 92, 15, Color.WHITE)
		if Game.gamepad_mode:
			var bc := c + Vector2(36.0, -36.0)
			draw_circle(bc, 16.0, COPY_PAD_COLORS[i])
			draw_arc(bc, 16.0, 0.0, TAU, 20, Color.WHITE, 2.2, true)
			draw_string(fb, bc + Vector2(-14, 6), COPY_PAD_GLYPHS[i], HORIZONTAL_ALIGNMENT_CENTER, 28, 17, Color.WHITE)


func _draw_color_dash_banner(r: Rect2, fb: Font) -> void:
	# Target color circle on the left.
	var ic := Vector2(r.position.x + 48.0, r.get_center().y)
	var col := Color(0.5, 0.5, 0.6)
	if target_color_idx >= 0 and target_color_idx < DASH_COLORS.size():
		col = DASH_COLORS[target_color_idx].color
	draw_circle(ic, 28.0, col)
	draw_arc(ic, 28.0, 0.0, TAU, 28, Color.WHITE, 3.0, true)
	if target_color_idx >= 0:
		_draw_dash_emblem(target_color_idx, ic, 1.0)
	draw_string(fb, Vector2(r.position.x + 86.0, r.position.y + 34.0), status_text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 102.0, 24, Color.WHITE)
	var sx0 := r.position.x + 86.0 + (r.size.x - 102.0) * 0.5 - 72.0
	for i in max_stars:
		_draw_star5(Vector2(sx0 + i * 36.0, r.position.y + 56.0), 11.5, UiTheme.GOLD if i < stars else Color(1, 1, 1, 0.25))
	if timer_frac > 0.0:
		var tb := Rect2(Vector2(r.position.x + 92.0, r.end.y - 10.0), Vector2((r.size.x - 114.0) * clampf(timer_frac, 0.0, 1.0), 5.0))
		draw_rect(tb, col.lightened(0.25))


func _draw_dash_emblem(idx: int, c: Vector2, s: float) -> void:
	var w := Color(1, 1, 1, 0.96)
	match idx:
		0:  # Apple
			draw_circle(c + Vector2(0, 3) * s, 13.0 * s, w)
			draw_line(c + Vector2(0, -10) * s, c + Vector2(4, -17) * s, w, 3.0 * s, true)
		1:  # Fish
			draw_circle(c + Vector2(3, 0) * s, 10.0 * s, w)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 0) * s, c + Vector2(-16, -9) * s, c + Vector2(-16, 9) * s]), w)
		2:  # Star
			_draw_star5(c, 15.0 * s, w)
		_:  # Leaf
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -15) * s, c + Vector2(12, 2) * s, c + Vector2(0, 14) * s, c + Vector2(-12, 2) * s]), w)


func _draw_move_icon(id: String, c: Vector2, s: float, col: Color) -> void:
	match id:
		"sit":
			draw_circle(c + Vector2(0, 10) * s, 16 * s, col)
			draw_circle(c + Vector2(0, -12) * s, 12 * s, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -16) * s, c + Vector2(-9, -29) * s, c + Vector2(-2, -21) * s]), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(11, -16) * s, c + Vector2(9, -29) * s, c + Vector2(2, -21) * s]), col)
		"wave":
			draw_circle(c + Vector2(0, 8) * s, 15 * s, col)
			for k in 4:
				var a := lerpf(-2.4, -0.7, k / 3.0)
				draw_circle(c + Vector2(cos(a), sin(a)) * 22 * s + Vector2(0, 4) * s, 6.5 * s, col)
			draw_arc(c + Vector2(18, -16) * s, 9 * s, -1.2, 0.6, 8, col, 4 * s, true)
		"dance":
			draw_circle(c + Vector2(-11, 14) * s, 8 * s, col)
			draw_circle(c + Vector2(11, 8) * s, 8 * s, col)
			draw_line(c + Vector2(-3, 14) * s, c + Vector2(-3, -16) * s, col, 5 * s, true)
			draw_line(c + Vector2(19, 8) * s, c + Vector2(19, -22) * s, col, 5 * s, true)
			draw_line(c + Vector2(-3, -16) * s, c + Vector2(19, -22) * s, col, 6.5 * s, true)
		_:  # roll
			draw_arc(c, 18 * s, 0.3, TAU - 0.5, 24, col, 5.5 * s, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(12, -13) * s, c + Vector2(25, -2) * s, c + Vector2(10, 4) * s]), col)


func _draw_star5(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
