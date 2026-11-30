class_name SchoolHud
extends Control
## Storybook HUD overlay while playing inside Miss Whiskers' Sky Schoolyard:
## - "How to Play" card when a class starts: three picture steps, tap / any
##   button (or wait) to begin.
## - Top-center class banner (Traffic Light for Stop/Go, the move to copy for
##   Copy Teacher, the target colour for Color Dash) + Back to School button.
## - Bottom-center 4 big chunky move buttons during Copy Teacher (also keys 1-4
##   and pad X/Y/B/A). While Miss Whiskers shows a move, its button lights up;
##   on your turn a bouncing paw points at it if you need a hint.
## - Celebratory Victory Card with Play Again, other classes and Back to School.

signal leave_requested
signal play_again_requested
signal switch_game_requested(game_id: String)
signal copy_move_picked(move_id: String)
signal intro_dismissed

const COPY_MOVES := [
	{"id": "sit", "label": "Sit", "color": Color(0.36, 0.68, 1.0)},
	{"id": "wave", "label": "Wave", "color": Color(1.0, 0.48, 0.64)},
	{"id": "dance", "label": "Dance", "color": Color(1.0, 0.72, 0.18)},
	{"id": "roll", "label": "Roll", "color": Color(0.68, 0.50, 0.98)},
]
const COPY_PAD_GLYPHS := ["X", "Y", "B", "A"]

const DASH_COLORS := [
	{"id": "red", "label": "Red Apple", "color": Color(0.95, 0.34, 0.40)},
	{"id": "blue", "label": "Blue Fish", "color": Color(0.30, 0.66, 0.98)},
	{"id": "yellow", "label": "Gold Star", "color": Color(1.0, 0.80, 0.22)},
	{"id": "green", "label": "Mint Leaf", "color": Color(0.32, 0.82, 0.50)},
]

const INTRO := {
	"stop_go": {
		"title": "How to play Stop / Go",
		"accent": Color(0.24, 0.78, 0.56),
		"steps": ["Green light:\nrun!", "Red light:\nfreeze!", "Reach the\nfinish line!"],
	},
	"copy_teacher": {
		"title": "How to play Copy Teacher",
		"accent": Color(0.65, 0.50, 0.98),
		"steps": ["Watch Miss\nWhiskers' move", "Tap the same\nmove button", "Copy 5 moves\nfor 5 stars!"],
	},
	"color_dash": {
		"title": "How to play Color Dash",
		"accent": Color(0.24, 0.76, 0.96),
		"steps": ["Look at the\ncolor she calls", "Run onto a tile\nof that color", "Get there before\ntime runs out!"],
	},
}

const BANNER_FILL := Color(0.16, 0.11, 0.28, 0.90)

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
## Copy Teacher: "show" (teacher demonstrates), "turn" (your go) or "pause".
var copy_phase := ""
## Copy Teacher: show the bouncing hint paw over the right button.
var hint_on := false
## Which move / round we're on (0-based) and how many there are.
var round_idx := 0
var round_max := 5

var _flash_text := ""
var _flash_color := UiTheme.GOLD
var _flash_t := 0.0
var _flash_len := 1.0
var _pulse_t := 0.0

var _intro_id := ""
var _intro_t := 0.0
var _intro_len := 6.0

var _leave_btn: Button
var _victory_root: Control
var _copy_bar_rect := Rect2()
var _copy_centers: Array[Vector2] = []
var _copy_hover := -1
var _copy_shake: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _copy_burst: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
const COPY_BTN_R := 56.0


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
	_leave_btn.custom_minimum_size = Vector2(190, 50)
	_leave_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(_leave_btn, UiTheme.CORAL, {"radius": 22, "depth": 5.0, "font_size": 18})
	_leave_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		leave_requested.emit())
	add_child(_leave_btn)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	if _leave_btn:
		_leave_btn.position = Vector2((size.x - 190.0) * 0.5, 120.0)
	_update_copy_layout()
	_sync_touch_blocks()
	queue_redraw()


func _update_copy_layout() -> void:
	_copy_centers.clear()
	var gap := 136.0
	var start_x := size.x * 0.5 - gap * 1.5
	var cy := size.y - 104.0
	for i in COPY_MOVES.size():
		_copy_centers.append(Vector2(start_x + i * gap, cy))
	_copy_bar_rect = Rect2(Vector2(start_x - COPY_BTN_R - 24.0, cy - COPY_BTN_R - 30.0),
		Vector2(gap * 3.0 + (COPY_BTN_R + 24.0) * 2.0, (COPY_BTN_R + 30.0) * 2.0 + 8.0))


func _intro_rect() -> Rect2:
	var w := minf(820.0, size.x - 80.0)
	var h := 370.0
	return Rect2(Vector2((size.x - w) * 0.5, maxf(170.0, size.y * 0.5 - h * 0.5 + 10.0)), Vector2(w, h))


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
	if intro_visible():
		rects.append(_intro_rect().grow(8.0))
	controls.extra_block_rects = rects


func _clear_touch_blocks() -> void:
	if controls != null and is_instance_valid(controls):
		controls.extra_block_rects.clear()
		controls.block_rect = Rect2()


func set_game(id: String) -> void:
	game_id = id
	hide_victory()
	hide_intro(false)
	status_text = ""
	light_state = "countdown"
	progress = 0.0
	stars = 0
	target_move = ""
	target_color_idx = -1
	timer_frac = 0.0
	copy_buttons_active = false
	copy_phase = ""
	hint_on = false
	round_idx = 0
	_flash_t = 0.0
	_update_copy_layout()
	_sync_touch_blocks()
	queue_redraw()


# ---------------------------------------------------------------------------
# How-to-play card
# ---------------------------------------------------------------------------

func show_intro(id: String, secs := 6.0) -> void:
	if not INTRO.has(id):
		return
	_intro_id = id
	_intro_len = secs
	_intro_t = secs
	Sfx.play("pop", null, 1.1, -4.0)
	_sync_touch_blocks()
	queue_redraw()


func intro_visible() -> bool:
	return _intro_id != "" and _intro_t > 0.0


## Hides the card; `notify` tells the arena to start the class right away.
func hide_intro(notify := true) -> void:
	if _intro_id == "":
		return
	_intro_id = ""
	_intro_t = 0.0
	_sync_touch_blocks()
	queue_redraw()
	if notify:
		Sfx.play("click", null, 1.2)
		intro_dismissed.emit()


func show_flash(text: String, col := UiTheme.GOLD, duration := 1.4) -> void:
	_flash_text = text
	_flash_color = col
	_flash_t = duration
	_flash_len = duration
	queue_redraw()


## Wobbles a Copy Teacher button (wrong move).
func shake_button(move_id: String) -> void:
	var i := _move_index(move_id)
	if i >= 0:
		_copy_shake[i] = 1.0


## Star burst out of a Copy Teacher button (right move).
func burst_button(move_id: String) -> void:
	var i := _move_index(move_id)
	if i >= 0:
		_copy_burst[i] = 1.0


func _move_index(move_id: String) -> int:
	for i in COPY_MOVES.size():
		if str(COPY_MOVES[i].id) == move_id:
			return i
	return -1


# ---------------------------------------------------------------------------
# Victory card
# ---------------------------------------------------------------------------

func show_victory(title: String, earned_stars: int, total_stars: int, coins_won: int, xp_won: int, badge_text: String) -> void:
	hide_victory()
	hide_intro(false)
	if _leave_btn:
		_leave_btn.visible = false
	_victory_root = Control.new()
	_victory_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_victory_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.08, 0.22, 0.52)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(640, 430)
	panel.add_theme_stylebox_override("panel", UiTheme.story_box(Color(1.0, 0.97, 0.90), UiTheme.GOLD, 34, 10.0, {
		"border_w": 4, "shadow": 22, "stitch": Color(0.92, 0.66, 0.16, 0.5), "stitch_inset": 11.0,
		"dots": Color(1.0, 0.78, 0.24, 0.10), "margin": 26.0}))
	_victory_root.add_child(panel)

	var fb := UiTheme.font_bold()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	var ribbon := _VictoryRibbon.new()
	ribbon.text = title
	ribbon.custom_minimum_size = Vector2(520, 70)
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(ribbon)

	var star_row := _StarRow.new()
	star_row.earned = earned_stars
	star_row.total = total_stars
	star_row.custom_minimum_size = Vector2(0, 74)
	vb.add_child(star_row)

	var chips := _RewardChips.new()
	chips.coins = coins_won
	chips.xp = xp_won
	chips.custom_minimum_size = Vector2(0, 52)
	vb.add_child(chips)

	if badge_text != "":
		var bdg := Label.new()
		bdg.text = badge_text
		bdg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bdg.add_theme_font_override("font", fb)
		bdg.add_theme_font_size_override("font_size", 21)
		bdg.add_theme_color_override("font_color", UiTheme.CORAL.darkened(0.15))
		bdg.add_theme_color_override("font_outline_color", Color.WHITE)
		bdg.add_theme_constant_override("outline_size", 6)
		vb.add_child(bdg)

	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 16)
	vb.add_child(row1)
	var again := _pill_button("Play Again", UiTheme.MINT, 220, 62, "A", func() -> void:
		Sfx.play("click")
		play_again_requested.emit())
	row1.add_child(again)
	row1.add_child(_pill_button("Back to School", UiTheme.CORAL, 220, 62, "B", func() -> void:
		Sfx.play("click")
		leave_requested.emit()))

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 14)
	vb.add_child(row2)
	var labels := {"stop_go": "Stop / Go", "copy_teacher": "Copy Teacher", "color_dash": "Color Dash"}
	for other_id in ["stop_go", "copy_teacher", "color_dash"]:
		if other_id == game_id:
			continue
		var oid: String = other_id
		row2.add_child(_pill_button("Try " + labels[oid], UiTheme.AQUA, 210, 52, "", func() -> void:
			Sfx.play("click")
			switch_game_requested.emit(oid)))

	panel.modulate.a = 0.0
	panel.scale = Vector2.ONE * 0.86
	(func() -> void:
		if is_instance_valid(panel):
			panel.pivot_offset = panel.size * 0.5).call_deferred()
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if Game.gamepad_mode:
		again.grab_focus.call_deferred()
	_sync_touch_blocks()
	queue_redraw()


func hide_victory() -> void:
	if _victory_root and is_instance_valid(_victory_root):
		_victory_root.queue_free()
	_victory_root = null
	if _leave_btn:
		_leave_btn.visible = true
	_sync_touch_blocks()


func _pill_button(txt: String, col: Color, w: float, h: float, pad_glyph: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(w, h)
	UiTheme.style_button(b, col, {"radius": 24, "depth": 6.0, "font_size": 20})
	b.pressed.connect(cb)
	if pad_glyph != "":
		var badge := _PadBadge.new()
		badge.glyph = pad_glyph
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(w - 22.0, -10.0)
		badge.size = Vector2(30, 30)
		badge.visible = Game.gamepad_mode
		b.add_child(badge)
	return b


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_pulse_t += delta
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
	if _intro_t > 0.0:
		_intro_t -= delta
		if _intro_t <= 0.0:
			hide_intro(true)
	for i in 4:
		_copy_shake[i] = maxf(0.0, _copy_shake[i] - delta * 2.6)
		_copy_burst[i] = maxf(0.0, _copy_burst[i] - delta * 1.6)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _victory_root != null and is_instance_valid(_victory_root):
		if event is InputEventJoypadButton and event.pressed:
			# A presses the focused button (D-pad moves focus); with nothing
			# focused it means Play Again. B always heads back to school.
			if event.button_index == JOY_BUTTON_A:
				var f := get_viewport().gui_get_focus_owner()
				if f is Button and _victory_root.is_ancestor_of(f):
					(f as Button).pressed.emit()
				else:
					Sfx.play("click")
					play_again_requested.emit()
				get_viewport().set_input_as_handled()
			elif event.button_index == JOY_BUTTON_B:
				Sfx.play("click")
				leave_requested.emit()
				get_viewport().set_input_as_handled()
		return
	if intro_visible():
		var go := false
		if event is InputEventJoypadButton and event.pressed:
			go = true
		elif event is InputEventKey and event.pressed and not event.echo:
			go = true
		elif event is InputEventScreenTouch and event.pressed and _intro_rect().has_point(event.position):
			go = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
				and event.device != InputEvent.DEVICE_ID_EMULATION and _intro_rect().has_point(event.position):
			go = true
		if go:
			hide_intro(true)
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


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:
	if _victory_root != null and is_instance_valid(_victory_root):
		return
	var fb := UiTheme.font_bold()
	var cx := size.x * 0.5

	# Top-center class banner: dark storybook glass with a coloured rim and lip.
	var bw := 470.0
	var bh := 92.0
	var top_r := Rect2(Vector2(cx - bw * 0.5, 16.0), Vector2(bw, bh))
	UiTheme.draw_story_rect(self, top_r, BANNER_FILL, banner_accent, 28, 6.0, {"border_w": 3, "shadow": 12, "sheen": 0.12,
		"stitch": Color(banner_accent.r, banner_accent.g, banner_accent.b, 0.45), "stitch_inset": 8.0})

	match game_id:
		"stop_go":
			_draw_stop_go_banner(top_r, fb)
		"copy_teacher":
			_draw_copy_banner(top_r, fb)
			_draw_copy_buttons(fb)
		"color_dash":
			_draw_color_dash_banner(top_r, fb)

	# Playful feedback sticker (e.g. "Oops! Freeze on Red!"), pops in with a spring.
	if _flash_t > 0.0 and not intro_visible():
		# Springs in, shrinks away (no alpha fade, so the cached styles stay few).
		var a := 1.0
		var enter := clampf((_flash_len - _flash_t) / 0.22, 0.0, 1.0)
		var leave := clampf(_flash_t / 0.18, 0.0, 1.0)
		var pop := lerpf(0.7, 1.0, UiTheme.ease_out_back(enter)) * leave
		var fw := maxf(300.0, fb.get_string_size(_flash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 70.0)
		var fc := Vector2(cx, 206.0)
		draw_set_transform(fc, 0.0, Vector2.ONE * pop)
		var fr := Rect2(Vector2(-fw * 0.5, -28.0), Vector2(fw, 58.0))
		var fill := Color(_flash_color.r, _flash_color.g, _flash_color.b, a)
		UiTheme.draw_story_rect(self, fr, fill, Color(1, 1, 1, a), 26, 5.0, {"shadow": 10})
		var tc := UiTheme.text_on(_flash_color)
		if tc == Color.WHITE:
			draw_string_outline(fb, Vector2(fr.position.x, 9.0), _flash_text, HORIZONTAL_ALIGNMENT_CENTER, fw, 24, 6, Color(_flash_color.darkened(0.5), 0.85 * a))
		draw_string(fb, Vector2(fr.position.x, 9.0), _flash_text, HORIZONTAL_ALIGNMENT_CENTER, fw, 24, Color(tc.r, tc.g, tc.b, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if intro_visible():
		_draw_intro(fb)


func _shadow_text(fb: Font, pos: Vector2, text: String, w: float, fs: int, col := Color.WHITE) -> void:
	draw_string_outline(fb, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 6, Color(0.10, 0.06, 0.20, 0.75))
	draw_string(fb, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, col)


func _draw_stop_go_banner(r: Rect2, fb: Font) -> void:
	# Mini traffic light housing on the left of the banner.
	var cy := r.position.y + (r.size.y - 6.0) * 0.5
	var house := Rect2(Vector2(r.position.x + 18.0, cy - 22.0), Vector2(128.0, 44.0))
	UiTheme.draw_story_rect(self, house, Color(0.24, 0.24, 0.36), Color(1, 1, 1, 0.6), 22, 3.0, {"shadow": 0, "border_w": 2, "sheen": 0.10})
	var lamps := [
		["red", Color(0.96, 0.24, 0.28)],
		["yellow", Color(1.0, 0.80, 0.18)],
		["green", Color(0.24, 0.88, 0.46)],
	]
	for i in 3:
		var c := Vector2(house.position.x + 24.0 + i * 40.0, cy - 1.5)
		var on: bool = light_state == str(lamps[i][0])
		var col: Color = lamps[i][1]
		if on:
			draw_circle(c, 21.0 + sin(_pulse_t * 10.0) * 2.0, Color(col.r, col.g, col.b, 0.38))
		draw_circle(c, 14.5, col if on else Color(0.34, 0.32, 0.44))
		if on:
			draw_circle(c + Vector2(-4, -4), 4.5, Color(1, 1, 1, 0.6))
		draw_arc(c, 14.5, 0.0, TAU, 24, Color.WHITE if on else Color(1, 1, 1, 0.3), 2.2, true)
	_shadow_text(fb, Vector2(r.position.x + 152.0, r.position.y + 42.0), status_text, r.size.x - 168.0, 26)
	# Progress bar toward the finish line, with a little paw marker.
	var pb := Rect2(Vector2(r.position.x + 164.0, r.position.y + 56.0), Vector2(r.size.x - 206.0, 18.0))
	UiTheme.draw_glass_rect(self, pb, Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.45), 9, 0, 1)
	var fw := pb.size.x * clampf(progress, 0.0, 1.0)
	if fw > 4.0:
		UiTheme.draw_glass_rect(self, Rect2(pb.position + Vector2(1, 1), Vector2(fw - 2.0, pb.size.y - 2.0)), UiTheme.MINT, Color(0, 0, 0, 0), 8, 0, 0)
		draw_rect(Rect2(pb.position + Vector2(5, 3), Vector2(maxf(0.0, fw - 10.0), 4.0)), Color(1, 1, 1, 0.35))
	_draw_flag(Vector2(pb.end.x + 10.0, pb.position.y + 8.0))


func _draw_flag(c: Vector2) -> void:
	draw_line(c + Vector2(-6, -14), c + Vector2(-6, 14), Color.WHITE, 2.5, true)
	for k in 3:
		for j in 2:
			var col := Color(0.16, 0.14, 0.24) if (k + j) % 2 == 0 else Color.WHITE
			draw_rect(Rect2(c + Vector2(-5 + k * 5.0, -14 + j * 5.0), Vector2(5, 5)), col)


func _draw_copy_banner(r: Rect2, fb: Font) -> void:
	var cy := r.position.y + (r.size.y - 6.0) * 0.5
	# The move to copy, big and bright in a bubble on the left.
	var mi := _move_index(target_move)
	var bc := Vector2(r.position.x + 52.0, cy)
	if mi >= 0:
		var mcol: Color = COPY_MOVES[mi].color
		var bob := sin(_pulse_t * 6.0) * 2.0 if copy_phase == "show" else 0.0
		UiTheme.draw_gloss_circle(self, bc + Vector2(0, bob), 34.0, mcol, Color.WHITE, false, 0.6 if copy_phase == "show" else 0.0, 4.0)
		_draw_move_icon(str(COPY_MOVES[mi].id), bc + Vector2(0, bob - 2.0), 0.78, Color.WHITE)
	else:
		UiTheme.draw_gloss_circle(self, bc, 34.0, Color(0.40, 0.36, 0.56), Color(1, 1, 1, 0.6), false, 0.0, 4.0)
		_draw_eye(bc, 1.0)
	var line1 := status_text
	_shadow_text(fb, Vector2(r.position.x + 94.0, r.position.y + 38.0), line1, r.size.x - 110.0, 25)
	# Stars + "Move 2 of 5".
	var tx := r.position.x + 94.0
	var tw := r.size.x - 110.0
	var sx0 := tx + tw * 0.5 - 98.0
	for i in max_stars:
		var sc := Vector2(sx0 + i * 30.0, r.position.y + 62.0)
		_draw_star5(sc + Vector2(0, 1.5), 12.5, Color(0, 0, 0, 0.25))
		_draw_star5(sc, 12.0, UiTheme.GOLD if i < stars else Color(1, 1, 1, 0.22))
	draw_string(fb, Vector2(sx0 + max_stars * 30.0 - 4.0, r.position.y + 69.0), "Move %d of %d" % [mini(round_idx + 1, round_max), round_max],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.92, 0.72, 0.9))
	if timer_frac > 0.0:
		var full := r.size.x - 64.0
		var tb := Rect2(Vector2(r.position.x + 32.0, r.end.y - 16.0), Vector2(full, 6.0))
		draw_rect(tb, Color(1, 1, 1, 0.14))
		var tcol := UiTheme.MINT if timer_frac > 0.35 else UiTheme.CORAL
		draw_rect(Rect2(tb.position, Vector2(full * clampf(timer_frac, 0.0, 1.0), 6.0)), tcol)


func _draw_eye(c: Vector2, s: float) -> void:
	var pts := PackedVector2Array()
	for k in 17:
		var t := float(k) / 16.0
		pts.append(c + Vector2(lerpf(-20, 20, t), -sin(t * PI) * 12.0) * s)
	for k in range(15, 0, -1):
		var t := float(k) / 16.0
		pts.append(c + Vector2(lerpf(-20, 20, t), sin(t * PI) * 12.0) * s)
	draw_colored_polygon(pts, Color.WHITE)
	draw_circle(c, 8.0 * s, Color(0.30, 0.24, 0.48))
	draw_circle(c + Vector2(-3, -3) * s, 2.6 * s, Color.WHITE)


func _draw_copy_buttons(fb: Font) -> void:
	UiTheme.draw_story_rect(self, _copy_bar_rect, Color(0.16, 0.11, 0.28, 0.78), Color(1, 1, 1, 0.55), 40, 6.0, {"border_w": 2, "shadow": 14, "sheen": 0.10})
	var watching := copy_phase == "show"
	var mi := _move_index(target_move)
	# Little caption tab above the bar: what to do right now.
	var cap := "Watch Miss Whiskers..." if watching else ("Your turn! Tap the move!" if copy_buttons_active and not hint_on else "")
	if cap != "":
		var cw := fb.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 44.0
		var cap_r := Rect2(Vector2(_copy_bar_rect.get_center().x - cw * 0.5, _copy_bar_rect.position.y - 40.0), Vector2(cw, 44.0))
		var cap_col := UiTheme.LAVENDER if watching else UiTheme.MINT
		UiTheme.draw_story_rect(self, cap_r, cap_col, Color.WHITE, 20, 4.0, {"shadow": 6, "border_w": 2})
		draw_string_outline(fb, Vector2(cap_r.position.x, cap_r.position.y + 27.0), cap, HORIZONTAL_ALIGNMENT_CENTER, cw, 19, 6, Color(cap_col.darkened(0.5), 0.85))
		draw_string(fb, Vector2(cap_r.position.x, cap_r.position.y + 27.0), cap, HORIZONTAL_ALIGNMENT_CENTER, cw, 19, Color.WHITE)
	for i in COPY_MOVES.size():
		var m: Dictionary = COPY_MOVES[i]
		var c := _copy_centers[i]
		var is_target := i == mi
		var lit := (watching and is_target) or (copy_buttons_active and hint_on and is_target)
		var shake := sin(_copy_shake[i] * 28.0) * 9.0 * _copy_shake[i]
		var lift := -10.0 if (watching and is_target) else 0.0
		var bc := c + Vector2(shake, lift)
		var halo := (0.65 + 0.3 * sin(_pulse_t * 7.0)) if lit else (0.45 if i == _copy_hover else 0.0)
		var sc := 1.08 if (i == _copy_hover and copy_buttons_active) else 1.0
		if watching and is_target:
			sc = 1.10 + sin(_pulse_t * 6.0) * 0.03
		var col: Color = m.color
		if watching and not is_target:
			col = Color(col.lerp(Color(0.5, 0.5, 0.6), 0.55), 0.8)
		elif not copy_buttons_active and not watching:
			col = col.darkened(0.22)
		UiTheme.draw_gloss_circle(self, bc, COPY_BTN_R * sc, col, Color.WHITE, false, halo, 7.0)
		_draw_move_icon(m.id, bc + Vector2(0, -6), 0.76 * sc, Color.WHITE)
		draw_string_outline(fb, bc + Vector2(-50, 34), m.label, HORIZONTAL_ALIGNMENT_CENTER, 100, 17, 5, Color(col.darkened(0.5), 0.9))
		draw_string(fb, bc + Vector2(-50, 34), m.label, HORIZONTAL_ALIGNMENT_CENTER, 100, 17, Color.WHITE)
		if Game.gamepad_mode:
			UiTheme.draw_pad_badge(self, bc + Vector2(40.0, -40.0), COPY_PAD_GLYPHS[i], 16.0)
		# Star burst for a correct copy.
		if _copy_burst[i] > 0.0:
			var t := 1.0 - _copy_burst[i]
			for k in 8:
				var a := TAU * k / 8.0 + 0.3
				var d := lerpf(COPY_BTN_R * 0.6, COPY_BTN_R * 1.9, t)
				_draw_star5(bc + Vector2(cos(a), sin(a)) * d, 10.0 * _copy_burst[i] + 2.0, Color(1.0, 0.86, 0.30, _copy_burst[i]))
	# Bouncing paw pointing at the right move (hint).
	if copy_buttons_active and hint_on and mi >= 0:
		var pc := _copy_centers[mi] + Vector2(0, -COPY_BTN_R - 46.0 - absf(sin(_pulse_t * 5.0)) * 14.0)
		_draw_pointer_paw(pc)


func _draw_pointer_paw(c: Vector2) -> void:
	# Downward arrow + paw, white with a soft outline.
	var ink := Color(0.30, 0.20, 0.46, 0.85)
	var tri := PackedVector2Array([c + Vector2(-13, 14), c + Vector2(13, 14), c + Vector2(0, 32)])
	draw_colored_polygon(PackedVector2Array([tri[0] + Vector2(-3, -2), tri[1] + Vector2(3, -2), tri[2] + Vector2(0, 4)]), ink)
	draw_colored_polygon(tri, Color.WHITE)
	draw_circle(c + Vector2(0, 2), 15.0, ink)
	draw_circle(c + Vector2(0, 2), 12.5, Color.WHITE)
	for k in 4:
		var a := lerpf(-2.5, -0.64, k / 3.0)
		var tc := c + Vector2(cos(a), sin(a)) * 17.0 + Vector2(0, -1)
		draw_circle(tc, 6.5, ink)
		draw_circle(tc, 5.0, Color.WHITE)


func _draw_color_dash_banner(r: Rect2, fb: Font) -> void:
	var cy := r.position.y + (r.size.y - 6.0) * 0.5
	var ic := Vector2(r.position.x + 52.0, cy)
	var col := Color(0.5, 0.5, 0.6)
	if target_color_idx >= 0 and target_color_idx < DASH_COLORS.size():
		col = DASH_COLORS[target_color_idx].color
	UiTheme.draw_gloss_circle(self, ic, 32.0, col, Color.WHITE, false, 0.5 + 0.3 * sin(_pulse_t * 6.0), 4.0)
	if target_color_idx >= 0:
		_draw_dash_emblem(target_color_idx, ic, 1.05)
	_shadow_text(fb, Vector2(r.position.x + 94.0, r.position.y + 38.0), status_text, r.size.x - 110.0, 25)
	var tx := r.position.x + 94.0
	var tw := r.size.x - 110.0
	var sx0 := tx + tw * 0.5 - 98.0
	for i in max_stars:
		var sc := Vector2(sx0 + i * 30.0, r.position.y + 62.0)
		_draw_star5(sc + Vector2(0, 1.5), 12.5, Color(0, 0, 0, 0.25))
		_draw_star5(sc, 12.0, UiTheme.GOLD if i < stars else Color(1, 1, 1, 0.22))
	draw_string(fb, Vector2(sx0 + max_stars * 30.0 - 4.0, r.position.y + 69.0), "Round %d of %d" % [mini(round_idx + 1, round_max), round_max],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.92, 0.72, 0.9))
	if timer_frac > 0.0:
		var full := r.size.x - 64.0
		var tb := Rect2(Vector2(r.position.x + 32.0, r.end.y - 16.0), Vector2(full, 6.0))
		draw_rect(tb, Color(1, 1, 1, 0.14))
		draw_rect(Rect2(tb.position, Vector2(full * clampf(timer_frac, 0.0, 1.0), 6.0)), col.lightened(0.25))


func _draw_intro(fb: Font) -> void:
	var info: Dictionary = INTRO[_intro_id]
	var accent: Color = info.accent
	var enter := clampf((_intro_len - _intro_t) / 0.3, 0.0, 1.0)
	var leave := clampf(_intro_t / 0.2, 0.0, 1.0)
	var a := 1.0
	var r := _intro_rect()
	var c := r.get_center()
	var pop := lerpf(0.82, 1.0, UiTheme.ease_out_back(enter)) * lerpf(0.6, 1.0, leave)
	draw_set_transform_matrix(Transform2D(0.0, c) * Transform2D(0.0, Vector2.ONE * pop, 0.0, Vector2.ZERO) * Transform2D(0.0, -c))
	UiTheme.draw_story_rect(self, r, Color(1.0, 0.97, 0.93, 0.98 * a), Color(accent.r, accent.g, accent.b, a), 34, 10.0, {
		"border_w": 4, "shadow": 20, "stitch": Color(accent.r, accent.g, accent.b, 0.40 * a), "stitch_inset": 11.0})
	var rib := Rect2(Vector2(c.x - 250.0, r.position.y - 26.0), Vector2(500.0, 58.0))
	UiTheme.draw_ribbon(self, rib, str(info.title), accent, 24)

	# Three picture steps with arrows between.
	var steps: Array = info.steps
	var tile_w := (r.size.x - 120.0) / 3.0
	var tile_h := 196.0
	var ty := r.position.y + 52.0
	for i in 3:
		var tr := Rect2(Vector2(r.position.x + 30.0 + i * (tile_w + 30.0), ty), Vector2(tile_w, tile_h))
		var tint := accent.lerp(Color.WHITE, 0.82)
		UiTheme.draw_story_rect(self, tr, Color(tint.r, tint.g, tint.b, a), Color(accent.r, accent.g, accent.b, a), 24, 6.0, {"shadow": 6, "border_w": 3})
		# Step number sticker.
		var nc := tr.position + Vector2(22, 22)
		draw_circle(nc, 16.0, accent.darkened(0.15))
		draw_arc(nc, 16.0, 0.0, TAU, 20, Color.WHITE, 2.0, true)
		draw_string(fb, nc + Vector2(-16, 7), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 32, 19, Color.WHITE)
		_draw_intro_picture(_intro_id, i, tr.position + Vector2(tr.size.x * 0.5, 82.0))
		var lines: PackedStringArray = str(steps[i]).split("\n")
		for k in lines.size():
			draw_string(fb, Vector2(tr.position.x + 6.0, tr.position.y + 150.0 + k * 24.0), lines[k], HORIZONTAL_ALIGNMENT_CENTER, tr.size.x - 12.0, 20, accent.darkened(0.5))
		if i < 2:
			var ac := Vector2(tr.end.x + 15.0, ty + 82.0)
			draw_colored_polygon(PackedVector2Array([ac + Vector2(-8, -12), ac + Vector2(9, 0), ac + Vector2(-8, 12)]), accent.darkened(0.1))

	# "Let's go!" pill with a countdown ring (or the pad's A badge).
	var go_r := Rect2(Vector2(c.x - 110.0, r.end.y - 82.0), Vector2(220.0, 58.0))
	var bounce := sin(_pulse_t * 5.0) * 2.0
	go_r.position.y += bounce
	UiTheme.draw_story_rect(self, go_r, UiTheme.MINT, Color.WHITE, 26, 6.0, {"shadow": 8})
	draw_string_outline(fb, Vector2(go_r.position.x, go_r.position.y + 35.0), "Let's go!", HORIZONTAL_ALIGNMENT_CENTER, go_r.size.x, 24, 6, Color(UiTheme.MINT.darkened(0.5), 0.85))
	draw_string(fb, Vector2(go_r.position.x, go_r.position.y + 35.0), "Let's go!", HORIZONTAL_ALIGNMENT_CENTER, go_r.size.x, 24, Color.WHITE)
	var ring_c := Vector2(go_r.end.x + 34.0, go_r.get_center().y - 3.0)
	if Game.gamepad_mode:
		UiTheme.draw_pad_badge(self, ring_c, "A", 18.0)
	else:
		draw_circle(ring_c, 18.0, Color(accent.r, accent.g, accent.b, 0.22))
		draw_arc(ring_c, 18.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_intro_t / _intro_len, 0.0, 1.0), 28, accent.darkened(0.1), 4.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Little illustrations for the How-to-Play steps.
func _draw_intro_picture(id: String, step: int, c: Vector2) -> void:
	var t := _pulse_t
	match id:
		"stop_go":
			if step < 2:
				var lit := 2 if step == 0 else 0
				var house := Rect2(c + Vector2(-58, -24), Vector2(68, 50))
				UiTheme.draw_story_rect(self, house, Color(0.26, 0.28, 0.40), Color(1, 1, 1, 0.8), 14, 4.0, {"shadow": 4, "border_w": 2})
				var cols := [Color(0.96, 0.26, 0.30), Color(1.0, 0.80, 0.18), Color(0.26, 0.88, 0.48)]
				var lc := house.get_center() + Vector2(0, -2)
				draw_circle(lc, 19.0, Color(cols[lit].r, cols[lit].g, cols[lit].b, 0.35 + 0.15 * sin(t * 8.0)))
				draw_circle(lc, 14.0, cols[lit])
				draw_circle(lc + Vector2(-4, -4), 4.0, Color(1, 1, 1, 0.6))
				var kc := c + Vector2(40, 6)
				if step == 0:
					var hop := absf(sin(t * 8.0)) * 6.0
					_draw_cat_icon(kc + Vector2(0, -hop), 0.9, Color(1.0, 0.66, 0.36))
					for k in 3:
						draw_line(kc + Vector2(-40, -10 + k * 10), kc + Vector2(-26, -10 + k * 10), Color(0.3, 0.5, 0.4, 0.6), 3.0, true)
				else:
					_draw_cat_icon(kc, 0.9, Color(1.0, 0.66, 0.36))
					draw_arc(kc + Vector2(0, -2), 30.0, 0.0, TAU, 24, Color(0.96, 0.26, 0.30, 0.55), 3.0, true)
			else:
				for k in 6:
					for j in 3:
						var col := Color(0.18, 0.16, 0.26) if (k + j) % 2 == 0 else Color.WHITE
						draw_rect(Rect2(c + Vector2(-45 + k * 15.0, 10 + j * 10.0), Vector2(15, 10)), col)
				_draw_cat_icon(c + Vector2(0, -14), 1.0, Color(1.0, 0.66, 0.36))
				_draw_star5(c + Vector2(-34, -30), 10.0, UiTheme.GOLD)
				_draw_star5(c + Vector2(36, -34), 8.0, UiTheme.GOLD)
		"copy_teacher":
			match step:
				0:
					_draw_cat_icon(c + Vector2(-16, 4), 1.25, Color(0.96, 0.92, 0.98))
					draw_colored_polygon(PackedVector2Array([c + Vector2(-40, -26), c + Vector2(-20, -40), c + Vector2(4, -36), c + Vector2(8, -24)]), Color(0.90, 0.24, 0.32))
					var bc := c + Vector2(42, -18)
					UiTheme.draw_gloss_circle(self, bc, 24.0, COPY_MOVES[2].color, Color.WHITE, false, 0.0, 3.0)
					_draw_move_icon("dance", bc + Vector2(0, -2), 0.5, Color.WHITE)
				1:
					var bc := c + Vector2(0, 4)
					var press := absf(sin(t * 4.0))
					UiTheme.draw_gloss_circle(self, bc, 34.0, COPY_MOVES[2].color, Color.WHITE, press > 0.8, 0.5, 5.0)
					_draw_move_icon("dance", bc + Vector2(0, -3), 0.62, Color.WHITE)
					if Game.gamepad_mode:
						UiTheme.draw_pad_badge(self, bc + Vector2(30, -28), "B", 13.0)
					_draw_pointer_paw(bc + Vector2(0, -54.0 + press * 6.0))
				_:
					for k in 5:
						var sc := c + Vector2(-48 + k * 24.0, -4 + (0.0 if k % 2 == 0 else -10.0))
						_draw_star5(sc + Vector2(0, 2), 12.5, Color(0, 0, 0, 0.18))
						_draw_star5(sc, 12.0 + sin(t * 5.0 + k) * 1.2, UiTheme.GOLD)
		_:
			match step:
				0:
					var board := Rect2(c + Vector2(-50, -36), Vector2(100, 70))
					UiTheme.draw_story_rect(self, board, Color(0.24, 0.38, 0.32), Color(0.72, 0.52, 0.34), 10, 4.0, {"shadow": 4, "border_w": 4, "sheen": 0.06})
					var cc := board.get_center() + Vector2(0, -2)
					draw_circle(cc, 20.0, DASH_COLORS[0].color)
					_draw_dash_emblem(0, cc, 0.8)
				1:
					var cols := [DASH_COLORS[1].color, DASH_COLORS[0].color, DASH_COLORS[2].color, DASH_COLORS[3].color]
					for k in 4:
						var tr := Rect2(c + Vector2(-56 + (k % 2) * 58.0, -36 + floorf(k / 2.0) * 40.0), Vector2(52, 34))
						UiTheme.draw_story_rect(self, tr, cols[k], Color.WHITE, 8, 3.0, {"shadow": 3, "border_w": 2})
					var hop := absf(sin(t * 6.0)) * 6.0
					_draw_cat_icon(c + Vector2(30, -26 - hop), 0.72, Color(1.0, 0.66, 0.36))
				_:
					var cc := c + Vector2(0, -4)
					draw_circle(cc, 30.0, Color(1, 1, 1))
					draw_arc(cc, 30.0, 0.0, TAU, 32, Color(0.36, 0.30, 0.50), 4.0, true)
					draw_arc(cc, 22.0, -PI * 0.5, -PI * 0.5 + TAU * fposmod(t * 0.4, 1.0), 24, UiTheme.CORAL, 7.0, true)
					draw_rect(Rect2(cc + Vector2(-6, -40), Vector2(12, 8)), Color(0.36, 0.30, 0.50))
					_draw_star5(cc + Vector2(36, -26), 10.0, UiTheme.GOLD)


## Round cat face (used in the How-to-Play pictures).
func _draw_cat_icon(c: Vector2, s: float, col: Color) -> void:
	var ink := Color(0.36, 0.26, 0.48)
	for sx: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([c + Vector2(sx * 22, -6) * s, c + Vector2(sx * 17, -30) * s, c + Vector2(sx * 5, -17) * s]), col.darkened(0.08))
	draw_circle(c, 22.0 * s, col.darkened(0.12))
	draw_circle(c + Vector2(0, -1) * s, 21.0 * s, col)
	draw_circle(c + Vector2(-8, -3) * s, 3.0 * s, ink)
	draw_circle(c + Vector2(8, -3) * s, 3.0 * s, ink)
	draw_arc(c + Vector2(-4, 5) * s, 4.0 * s, 0.2, PI - 0.2, 8, ink, 2.0 * s, true)
	draw_arc(c + Vector2(4, 5) * s, 4.0 * s, 0.2, PI - 0.2, 8, ink, 2.0 * s, true)
	draw_circle(c + Vector2(-14, 6) * s, 4.0 * s, Color(1.0, 0.56, 0.64, 0.5))
	draw_circle(c + Vector2(14, 6) * s, 4.0 * s, Color(1.0, 0.56, 0.64, 0.5))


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


# ---------------------------------------------------------------------------
# Victory card pieces
# ---------------------------------------------------------------------------

class _VictoryRibbon extends Control:
	var text := ""

	func _draw() -> void:
		UiTheme.draw_ribbon(self, Rect2(Vector2(34, 4), Vector2(size.x - 68, size.y - 18)), text, UiTheme.CORAL, 27)


## Stars that pop in one after another (earned ones gold, the rest empty).
class _StarRow extends Control:
	var earned := 0
	var total := 5
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t < 2.4:
			queue_redraw()

	func _draw() -> void:
		var gap := 66.0
		var x0 := size.x * 0.5 - gap * (total - 1) * 0.5
		for i in total:
			var c := Vector2(x0 + i * gap, size.y * 0.5)
			var k := clampf((_t - 0.25 - i * 0.16) / 0.3, 0.0, 1.0)
			var s := UiTheme.ease_out_back(k) if i < earned else 1.0
			_star(c + Vector2(0, 4), 27.0 * s, Color(0.30, 0.18, 0.04, 0.25))
			if i < earned:
				_star(c, 28.0 * s, Color(0.96, 0.62, 0.10))
				_star(c + Vector2(0, -2), 24.0 * s, Color(1.0, 0.82, 0.28))
				_star(c + Vector2(-5, -8), 7.0 * s, Color(1, 1, 1, 0.55))
			else:
				_star(c, 28.0, Color(0.86, 0.82, 0.78))
				_star(c, 21.0, Color(0.96, 0.94, 0.92))

	func _star(c: Vector2, r: float, col: Color) -> void:
		if r < 0.5:
			return
		var pts := PackedVector2Array()
		for i in 10:
			var a := TAU * i / 10.0 - PI * 0.5
			pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.48))
		draw_colored_polygon(pts, col)


## "+14 Fish Coins" and "+44 XP" sticker chips.
class _RewardChips extends Control:
	var coins := 0
	var xp := 0

	func _draw() -> void:
		var fb := UiTheme.font_bold()
		var items := [["+%d Fish Coins" % coins, Color(1.0, 0.86, 0.42)], ["+%d XP" % xp, Color(0.62, 0.86, 1.0)]]
		var widths: Array[float] = []
		var total := 0.0
		for it in items:
			var w := fb.get_string_size(str(it[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 74.0
			widths.append(w)
			total += w
		total += 18.0
		var x := (size.x - total) * 0.5
		for i in items.size():
			var r := Rect2(Vector2(x, 2), Vector2(widths[i], size.y - 6))
			var col: Color = items[i][1]
			UiTheme.draw_story_rect(self, r, col, Color.WHITE, 22, 5.0, {"shadow": 6, "border_w": 3})
			var ic := r.position + Vector2(28, (r.size.y - 5.0) * 0.5)
			if i == 0:
				_fish(ic)
			else:
				var pts := PackedVector2Array()
				for k in 10:
					var a := TAU * k / 10.0 - PI * 0.5
					pts.append(ic + Vector2(cos(a), sin(a)) * (13.0 if k % 2 == 0 else 5.8))
				draw_colored_polygon(pts, Color(1.0, 0.98, 0.86))
			draw_string(fb, Vector2(r.position.x + 50, r.position.y + (r.size.y - 5.0) * 0.5 + 8.0), str(items[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, UiTheme.INK)
			x += widths[i] + 18.0

	func _fish(c: Vector2) -> void:
		var body := PackedVector2Array()
		for k in 16:
			var a := TAU * k / 16.0
			body.append(c + Vector2(cos(a) * 13.0, sin(a) * 8.5))
		draw_colored_polygon(body, Color(0.98, 0.62, 0.14))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 0), c + Vector2(-20, -8), c + Vector2(-20, 8)]), Color(0.92, 0.46, 0.10))
		draw_circle(c + Vector2(6, -2), 2.0, Color(0.2, 0.12, 0.08))


class _PadBadge extends Control:
	var glyph := "A"

	func _draw() -> void:
		UiTheme.draw_pad_badge(self, size * 0.5, glyph, 14.0)
