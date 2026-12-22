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
		"title": "Stop / Go!",
		"accent": Color(0.24, 0.78, 0.56),
	},
	"copy_teacher": {
		"title": "Copy Cat!",
		"accent": Color(0.65, 0.50, 0.98),
	},
	"color_dash": {
		"title": "Color Dash!",
		"accent": Color(0.24, 0.76, 0.96),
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
## Copy Teacher: combo sequence length and current step index (0-based).
var copy_seq_len := 1
var copy_seq_idx := 0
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
var _victory_lock := 0.0
var _copy_bar_rect := Rect2()
var _copy_centers: Array[Vector2] = []
var _copy_hover := -1
var _copy_shake: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _copy_burst: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
const COPY_BTN_R := 62.0
## The dimmed, sparkling backdrop behind the How-to-Play card.
var _intro_back: ColorRect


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
	_leave_btn = KidUi.make_close_x(func() -> void:
		Sfx.play("click")
		leave_requested.emit(), 72.0)
	_leave_btn.focus_mode = Control.FOCUS_NONE
	add_child(_leave_btn)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	if _leave_btn:
		_leave_btn.position = Vector2(18.0 + UiTheme.safe_margins(get_viewport()).x, 250.0)
	_update_copy_layout()
	_sync_touch_blocks()
	queue_redraw()


func _update_copy_layout() -> void:
	_copy_centers.clear()
	var gap := 148.0
	var start_x := size.x * 0.5 - gap * 1.5
	var cy := size.y - 110.0
	for i in COPY_MOVES.size():
		_copy_centers.append(Vector2(start_x + i * gap, cy))
	_copy_bar_rect = Rect2(Vector2(start_x - COPY_BTN_R - 24.0, cy - COPY_BTN_R - 30.0),
		Vector2(gap * 3.0 + (COPY_BTN_R + 24.0) * 2.0, (COPY_BTN_R + 30.0) * 2.0 + 8.0))


func _intro_rect() -> Rect2:
	var w := minf(1120.0, size.x - 80.0)
	var h := 540.0
	return Rect2(Vector2((size.x - w) * 0.5, maxf(150.0, size.y * 0.5 - h * 0.5 + 30.0)), Vector2(w, h))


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
	copy_seq_len = 1
	copy_seq_idx = 0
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
	if _intro_back == null:
		_intro_back = UiTheme.backdrop(INTRO[id].accent)
		_intro_back.show_behind_parent = true
		add_child(_intro_back)
	if _leave_btn:
		_leave_btn.visible = false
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
	if _intro_back:
		_intro_back.queue_free()
		_intro_back = null
	if _leave_btn:
		_leave_btn.visible = true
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
	_victory_lock = 1.2
	if _leave_btn:
		_leave_btn.visible = false
	_victory_root = Control.new()
	_victory_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_victory_root)

	_victory_root.add_child(UiTheme.backdrop(UiTheme.GOLD, 0.92))

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(900, 600)
	panel.add_theme_stylebox_override("panel", UiTheme.story_box(Color(1.0, 0.97, 0.90), UiTheme.GOLD, 46, 14.0, {
		"border_w": 6, "shadow": 28, "stitch": Color(0.92, 0.66, 0.16, 0.5), "stitch_inset": 13.0,
		"dots": Color(1.0, 0.78, 0.24, 0.10), "margin": 32.0}))
	_victory_root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	var ttl := _VictoryTitle.new()
	ttl.text = title
	ttl.custom_minimum_size = Vector2(820, 92)
	vb.add_child(ttl)

	var star_row := _StarRow.new()
	star_row.earned = earned_stars
	star_row.total = total_stars
	star_row.custom_minimum_size = Vector2(0, 136)
	vb.add_child(star_row)

	var chips := RaceHud._RewardChipsCtrl.new()
	chips.coins = coins_won
	chips.xp = xp_won
	chips.custom_minimum_size = Vector2(540, 76)
	chips.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(chips)

	if badge_text != "":
		var bdg := Label.new()
		bdg.text = badge_text
		bdg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bdg.add_theme_font_override("font", UiTheme.font_bold())
		bdg.add_theme_font_size_override("font_size", 38)
		UiTheme.puff_control(bdg, 38, func() -> Array: return [UiTheme.CORAL, UiTheme.CORAL.darkened(0.55), {"sticker": true, "shadow": 0.1}])
		vb.add_child(bdg)

	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 20)
	row1.modulate.a = 0.0
	vb.add_child(row1)
	var again := _pill_button("again", "AGAIN", UiTheme.MINT, 300, 88, "X", func() -> void:
		if _victory_lock > 0.0:
			return
		Sfx.play("click")
		play_again_requested.emit())
	var home_btn := _pill_button("home", "HOME", UiTheme.CORAL, 300, 88, "B", func() -> void:
		if _victory_lock > 0.0:
			return
		Sfx.play("click")
		leave_requested.emit())
	again.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_child(again)
	row1.add_child(home_btn)

	# The other two classes, as their pictures.
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 20)
	row2.modulate.a = 0.0
	vb.add_child(row2)
	for other_id: String in INTRO:
		if other_id == game_id:
			continue
		var b := Button.new()
		b.name = "Try_" + other_id
		b.custom_minimum_size = Vector2(190, 132)
		var acc: Color = INTRO[other_id].accent
		UiTheme.style_button(b, acc.lerp(Color.WHITE, 0.45), {"radius": 34, "depth": 10.0, "shadow": 10})
		var pic := _ClassPicture.new()
		pic.kind = other_id
		pic.accent = acc
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.pressed.connect(func() -> void:
			if _victory_lock > 0.0:
				return
			Sfx.play("click")
			switch_game_requested.emit(other_id))
		row2.add_child(b)

	var rtw := _victory_root.create_tween().set_parallel(true)
	rtw.tween_property(row1, "modulate:a", 1.0, 0.25).set_delay(0.85)
	rtw.tween_property(row2, "modulate:a", 1.0, 0.25).set_delay(0.95)

	var paper := RaceHud._Confetti.new()
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_root.add_child(paper)
	UiTheme.pop_in(panel)
	if Game.gamepad_mode:
		again.grab_focus.call_deferred()
	_sync_touch_blocks()
	queue_redraw()


func hide_victory() -> void:
	if _victory_root and is_instance_valid(_victory_root):
		_victory_root.queue_free()
	_victory_root = null
	_victory_lock = 0.0
	if _leave_btn:
		_leave_btn.visible = true
	_sync_touch_blocks()


func _pill_button(picture: String, word: String, col: Color, w: float, h: float, pad_glyph: String, cb: Callable) -> Button:
	var b := KidUi.make_icon_pill(picture, word, col, cb, Vector2(w, h), 40, true)
	if pad_glyph != "":
		var badge := _PadBadge.new()
		badge.glyph = pad_glyph
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(w - 30.0, -12.0)
		badge.size = Vector2(40, 40)
		badge.visible = Game.gamepad_mode
		b.add_child(badge)
	return b


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_pulse_t += delta
	if _victory_lock > 0.0:
		_victory_lock = maxf(0.0, _victory_lock - delta)
		if _victory_lock <= 0.0 and _victory_root and is_instance_valid(_victory_root):
			for n in _victory_root.find_children("*", "Button", true, false):
				(n as Control).mouse_filter = Control.MOUSE_FILTER_STOP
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
		if event is InputEventJoypadButton:
			if event.button_index == JOY_BUTTON_A:
				get_viewport().set_input_as_handled()
				return
			if _victory_lock > 0.0:
				if event.button_index == JOY_BUTTON_X or event.button_index == JOY_BUTTON_B:
					get_viewport().set_input_as_handled()
				return
			# X presses the focused button (D-pad moves focus); with nothing
			# focused it means Play Again. B always heads back to school.
			if event.pressed:
				if event.button_index == JOY_BUTTON_X:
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
		elif event is InputEventKey:
			if event.physical_keycode == KEY_SPACE:
				get_viewport().set_input_as_handled()
				return
			if _victory_lock > 0.0:
				if event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_ESCAPE:
					get_viewport().set_input_as_handled()
				return
			if event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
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
	var cx := size.x * 0.5

	# Top-center class banner: dark storybook glass with a coloured rim and lip.
	var bw := 560.0
	var bh := 112.0
	# (A touch to the left of the middle if the buttons in the corner need the room.)
	var dock_x := controls.dock_left() if controls and is_instance_valid(controls) else size.x
	var top_r := Rect2(Vector2(minf(cx - bw * 0.5, dock_x - bw - 14.0), 14.0), Vector2(bw, bh))
	UiTheme.draw_story_rect(self, top_r, BANNER_FILL, banner_accent, 36, 8.0, {"border_w": 4, "shadow": 14, "sheen": 0.14,
		"stitch": Color(banner_accent.r, banner_accent.g, banner_accent.b, 0.45), "stitch_inset": 9.0})

	match game_id:
		"stop_go":
			_draw_stop_go_banner(top_r)
		"copy_teacher":
			_draw_copy_banner(top_r)
			if not intro_visible():
				_draw_copy_buttons()
		"color_dash":
			_draw_color_dash_banner(top_r)

	# Feedback in balloon letters ("Oops! Freeze on Red!"): springs in, shrinks away.
	if _flash_t > 0.0 and not intro_visible():
		var enter := clampf((_flash_len - _flash_t) / 0.22, 0.0, 1.0)
		var leave := clampf(_flash_t / 0.18, 0.0, 1.0)
		var pop := lerpf(0.5, 1.0, UiTheme.ease_out_back(enter)) * leave
		var fs := UiTheme.fit_size(_flash_text, 52, size.x - 560.0)
		draw_set_transform(Vector2(cx, 258.0), sin(_pulse_t * 3.0) * 0.015 - 0.02, Vector2.ONE * maxf(pop, 0.01))
		UiTheme.draw_puffy(self, Vector2(-700.0, fs * 0.35), _flash_text, HORIZONTAL_ALIGNMENT_CENTER, 1400.0, fs, _flash_color.lerp(Color.WHITE, 0.08), _flash_color.darkened(0.60), {"sticker": true})
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if intro_visible():
		_draw_intro()


## The banner's big line, as large as it fits.
func _status(r: Rect2, x: float, y: float) -> void:
	var w := r.end.x - 22.0 - x
	var fs := UiTheme.fit_size(status_text, 42, w)
	UiTheme.draw_puffy(self, Vector2(x, y), status_text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color.WHITE, Color(0.22, 0.12, 0.40), {"shadow": 0.15})


## One star for each go: earned ones in gold, the rest still dents; the one she's
## playing for now pulses.
func _stars_line(r: Rect2, x: float) -> void:
	var cy := r.position.y + 76.0
	var gap := 46.0
	var x0 := x + (r.end.x - 22.0 - x - gap * float(max_stars - 1)) * 0.5
	var pic := UiStage.shot("star")
	for i in max_stars:
		var c := Vector2(x0 + i * gap, cy)
		if i < stars and pic:
			draw_texture_rect(pic, Rect2(c - Vector2(25, 25), Vector2(50, 50)), false)
		else:
			RaceUiArt.draw_star5(self, c + Vector2(0, 2), 18.0, Color(0, 0, 0, 0.30))
			RaceUiArt.draw_star5(self, c, 17.0, UiTheme.GOLD if i < stars else Color(1, 1, 1, 0.22))


## Time left: a thin tube that hangs under the banner.
func _timer_tube(r: Rect2, col: Color) -> void:
	if timer_frac > 0.0:
		UiTheme.draw_tube(self, Rect2(Vector2(r.position.x + 44.0, r.end.y - 11.0), Vector2(r.size.x - 88.0, 20.0)), timer_frac, col)


func _draw_stop_go_banner(r: Rect2) -> void:
	# A little traffic light lying on its side at the left of the banner.
	var cy := r.position.y + (r.size.y - 8.0) * 0.5
	var house := Rect2(Vector2(r.position.x + 20.0, cy - 30.0), Vector2(168.0, 60.0))
	UiTheme.draw_story_rect(self, house, Color(0.26, 0.25, 0.42), UiTheme.GOLD, 30, 4.0, {"shadow": 0, "border_w": 4, "sheen": 0.12})
	var lamps := [["red", SchoolDiorama.RED], ["yellow", SchoolDiorama.AMBER], ["green", SchoolDiorama.GREEN]]
	for i in 3:
		var c := Vector2(house.position.x + 33.0 + i * 51.0, cy - 2.0)
		var on: bool = light_state == str(lamps[i][0])
		var col: Color = lamps[i][1]
		if on:
			for k in 3:
				draw_circle(c, 24.0 + k * 5.0 + sin(_pulse_t * 10.0) * 2.0, Color(col, 0.20))
		UiTheme.draw_gloss_circle(self, c, 21.0 if on else 18.0, col if on else col.lerp(Color(0.20, 0.18, 0.32), 0.74), Color.WHITE if on else Color(1, 1, 1, 0.30), false, 0.0, 2.0)
	_status(r, r.position.x + 202.0, r.position.y + 47.0)
	# How far she's got, with her own cat head and the flag at the end.
	var pb := Rect2(Vector2(r.position.x + 208.0, r.position.y + 64.0), Vector2(r.size.x - 274.0, 24.0))
	UiTheme.draw_tube(self, pb, progress, UiTheme.MINT)
	_draw_flag(Vector2(pb.end.x + 22.0, pb.position.y + 10.0))
	RaceUiArt.draw_cat_dot(self, Vector2(pb.position.x + pb.size.x * clampf(progress, 0.0, 1.0), pb.get_center().y - 1.0 - absf(sin(_pulse_t * 5.0)) * 3.0), 15.0, UiTheme.CORAL, true)


func _draw_flag(c: Vector2) -> void:
	draw_line(c + Vector2(-6, -14), c + Vector2(-6, 14), Color.WHITE, 2.5, true)
	for k in 3:
		for j in 2:
			var col := Color(0.16, 0.14, 0.24) if (k + j) % 2 == 0 else Color.WHITE
			draw_rect(Rect2(c + Vector2(-5 + k * 5.0, -14 + j * 5.0), Vector2(5, 5)), col)


func _draw_copy_banner(r: Rect2) -> void:
	var cy := r.position.y + (r.size.y - 8.0) * 0.5
	# The move to copy, big and bright in a bubble on the left.
	var mi := _move_index(target_move)
	var bc := Vector2(r.position.x + 62.0, cy)
	if mi >= 0:
		var mcol: Color = COPY_MOVES[mi].color
		var bob := sin(_pulse_t * 6.0) * 2.0 if copy_phase == "show" else 0.0
		UiTheme.draw_gloss_circle(self, bc + Vector2(0, bob), 42.0, mcol, Color.WHITE, false, 0.6 if copy_phase == "show" else 0.0, 5.0)
		_move_icon(str(COPY_MOVES[mi].id), bc + Vector2(0, bob - 1.0), 56.0)
	else:
		UiTheme.draw_gloss_circle(self, bc, 42.0, Color(0.44, 0.38, 0.64), Color(1, 1, 1, 0.8), false, 0.0, 5.0)
		if not UiPuff.draw(self, "school_eye", bc, 54.0, 44.0, _eye_art):
			_eye_art(self, bc, 1.15)
	_status(r, r.position.x + 116.0, r.position.y + 47.0)
	_stars_line(r, r.position.x + 116.0)
	# Combo step dots for multi-move Simon Says rounds.
	if copy_seq_len > 1:
		var dot_gap := 21.0
		var dot_y := r.position.y + 22.0
		var end_x := r.end.x - 28.0
		var pill_w := float(copy_seq_len - 1) * dot_gap + 24.0
		var pill_r := Rect2(Vector2(end_x - pill_w + 12.0, dot_y - 11.0), Vector2(pill_w, 22.0))
		UiTheme.draw_story_rect(self, pill_r, Color(0.10, 0.07, 0.20, 0.72), Color(1, 1, 1, 0.35), 11, 0.0, {"shadow": 0, "border_w": 2})
		for i in copy_seq_len:
			var dc := Vector2(end_x - float(copy_seq_len - 1 - i) * dot_gap, dot_y)
			var done := i < copy_seq_idx
			var cur := i == copy_seq_idx and (copy_phase == "show" or copy_phase == "turn")
			if done:
				draw_circle(dc, 9.5, Color(UiTheme.GOLD, 0.32))
				draw_circle(dc, 6.8, UiTheme.GOLD)
				draw_arc(dc, 6.8, 0.0, TAU, 16, Color.WHITE, 1.8, true)
			elif cur:
				var col := UiTheme.LAVENDER if copy_phase == "show" else UiTheme.MINT
				var pulse := 1.0 + sin(_pulse_t * 8.0) * 0.16
				draw_circle(dc, 10.5 * pulse, Color(col, 0.42))
				draw_circle(dc, 7.2 * pulse, col.lightened(0.15))
				draw_arc(dc, 7.2 * pulse, 0.0, TAU, 16, Color.WHITE, 2.0, true)
			else:
				draw_circle(dc, 5.6, Color(1, 1, 1, 0.22))
				draw_arc(dc, 5.6, 0.0, TAU, 16, Color(1, 1, 1, 0.45), 1.5, true)
	_timer_tube(r, UiTheme.MINT if timer_frac > 0.35 else UiTheme.CORAL)


static func _eye_art(ci: CanvasItem, c: Vector2, s: float) -> void:
	var pts := PackedVector2Array()
	for k in 17:
		var t := float(k) / 16.0
		pts.append(c + Vector2(lerpf(-20, 20, t), -sin(t * PI) * 12.0) * s)
	for k in range(15, 0, -1):
		var t := float(k) / 16.0
		pts.append(c + Vector2(lerpf(-20, 20, t), sin(t * PI) * 12.0) * s)
	ci.draw_colored_polygon(pts, Color.WHITE)
	ci.draw_circle(c, 8.0 * s, Color(0.30, 0.24, 0.48))
	ci.draw_circle(c + Vector2(-3, -3) * s, 2.6 * s, Color.WHITE)


func _draw_copy_buttons() -> void:
	var fb := UiTheme.font_bold()
	UiTheme.draw_story_rect(self, _copy_bar_rect, Color(0.30, 0.20, 0.52, 0.94), Color(0.78, 0.68, 1.0), 62, 10.0, {"border_w": 4, "shadow": 18, "sheen": 0.14, "stitch": Color(0.80, 0.70, 1.0, 0.40), "stitch_inset": 10.0})
	var watching := copy_phase == "show"
	var mi := _move_index(target_move)
	# Little caption tab above the bar: what to do right now.
	var cap := "WATCH" if watching else ("GO!" if copy_buttons_active and not hint_on else "")
	if cap != "":
		var tw := fb.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		var cw := tw + 118.0
		var cap_r := Rect2(Vector2(_copy_bar_rect.get_center().x - cw * 0.5, _copy_bar_rect.position.y - 46.0), Vector2(cw, 60.0))
		var cap_col := UiTheme.LAVENDER if watching else UiTheme.MINT
		UiTheme.draw_story_rect(self, cap_r, cap_col, Color.WHITE, 28, 7.0, {"shadow": 8, "border_w": 4})
		KidUi.draw_icon(self, "eye" if watching else "paw", cap_r.position + Vector2(48.0, 26.0), 20.0, Color.WHITE)
		UiTheme.draw_puffy(self, Vector2(cap_r.position.x + 82.0, cap_r.position.y + 39.0), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color.WHITE, cap_col.darkened(0.55), {"shadow": 0.15})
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
		_move_icon(str(m.id), bc + Vector2(0, -13) * sc, 62.0 * sc)
		UiTheme.draw_puffy(self, bc + Vector2(-60, 42), str(m.label), HORIZONTAL_ALIGNMENT_CENTER, 120, 23, Color.WHITE, Color(col.darkened(0.55), 1.0), {"shadow": 0.0})
		if Game.gamepad_mode:
			UiTheme.draw_pad_badge(self, bc + Vector2(44.0, -44.0), COPY_PAD_GLYPHS[i], 18.0)
		# Star burst for a correct copy.
		if _copy_burst[i] > 0.0:
			var t := 1.0 - _copy_burst[i]
			var pic := UiStage.shot("star")
			for k in 8:
				var a := TAU * k / 8.0 + 0.3
				var at := bc + Vector2(cos(a), sin(a)) * lerpf(COPY_BTN_R * 0.6, COPY_BTN_R * 2.1, t)
				var s := 22.0 + 26.0 * _copy_burst[i]
				if pic:
					draw_texture_rect(pic, Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, minf(1.0, _copy_burst[i] * 2.0)))
				else:
					RaceUiArt.draw_star5(self, at, s * 0.3, Color(1.0, 0.86, 0.30, _copy_burst[i]))
	# Bouncing paw pointing at the right move (hint).
	if copy_buttons_active and hint_on and mi >= 0:
		_draw_pointer_paw(_copy_centers[mi] + Vector2(0, -COPY_BTN_R - 44.0 - absf(sin(_pulse_t * 5.0)) * 16.0), 92.0)


func _draw_pointer_paw(c: Vector2, side: float) -> void:
	if not UiPuff.draw(self, "school_paw", c, side, 58.0, _paw_art):
		_paw_art(self, c, side / 70.0)


## A paw with an arrow under it, pointing down.
static func _paw_art(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 8) * s, c + Vector2(14, 8) * s, c + Vector2(0, 27) * s]), UiTheme.GOLD)
	ci.draw_circle(c + Vector2(0, -3) * s, 14.0 * s, Color.WHITE)
	for k in 4:
		var a := lerpf(-2.5, -0.64, k / 3.0)
		ci.draw_circle(c + Vector2(cos(a) * 19.0, sin(a) * 19.0 - 4.0) * s, 6.2 * s, Color.WHITE)


func _draw_color_dash_banner(r: Rect2) -> void:
	var cy := r.position.y + (r.size.y - 8.0) * 0.5
	var ic := Vector2(r.position.x + 62.0, cy)
	var col := Color(0.5, 0.5, 0.6)
	if target_color_idx >= 0 and target_color_idx < DASH_COLORS.size():
		col = DASH_COLORS[target_color_idx].color
	UiTheme.draw_gloss_circle(self, ic, 42.0 + sin(_pulse_t * 6.0) * 1.5, col, Color.WHITE, false, 0.5 + 0.3 * sin(_pulse_t * 6.0), 5.0)
	if target_color_idx >= 0:
		_dash_emblem(target_color_idx, ic, 54.0)
	else:
		UiTheme.draw_puffy(self, ic + Vector2(-40, 17), "?", HORIZONTAL_ALIGNMENT_CENTER, 80, 48, Color.WHITE, Color(0.30, 0.28, 0.40), {"shadow": 0.0})
	_status(r, r.position.x + 116.0, r.position.y + 47.0)
	_stars_line(r, r.position.x + 116.0)
	_timer_tube(r, col.lightened(0.10))


func _draw_intro() -> void:
	var info: Dictionary = INTRO[_intro_id]
	var accent: Color = info.accent
	var enter := clampf((_intro_len - _intro_t) / 0.34, 0.0, 1.0)
	var leave := clampf(_intro_t / 0.2, 0.0, 1.0)
	var r := _intro_rect()
	var c := r.get_center()
	var pop := lerpf(0.70, 1.0, UiTheme.ease_out_back(enter)) * lerpf(0.6, 1.0, leave)
	draw_set_transform_matrix(Transform2D(0.0, c) * Transform2D((1.0 - enter) * -0.05, Vector2.ONE * pop, 0.0, Vector2.ZERO) * Transform2D(0.0, -c))
	UiTheme.draw_story_rect(self, r, Color(1.0, 0.97, 0.93), accent, 46, 14.0, {
		"border_w": 6, "shadow": 28, "stitch": Color(accent.r, accent.g, accent.b, 0.40), "stitch_inset": 13.0, "dots": Color(accent.r, accent.g, accent.b, 0.08)})
	UiTheme.draw_puffy(self, Vector2(r.position.x, r.position.y + 38.0), str(info.title), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 76, accent.lerp(Color.WHITE, 0.08), accent.darkened(0.64), {"sticker": true})

	# Three picture steps with arrows between.
	var gap := 40.0
	var tile_w := (r.size.x - 72.0 - gap * 2.0) / 3.0
	var tile_h := 336.0
	var ty := r.position.y + 72.0
	for i in 3:
		var show := clampf((_intro_len - _intro_t - 0.18 - i * 0.16) / 0.34, 0.0, 1.0)
		var tr := Rect2(Vector2(r.position.x + 36.0 + i * (tile_w + gap), ty), Vector2(tile_w, tile_h))
		UiTheme.draw_story_rect(self, tr, accent.lerp(Color.WHITE, 0.74), Color.WHITE, 34, 10.0, {"shadow": 10, "border_w": 5})
		var win := Rect2(tr.position + Vector2(14, 14), Vector2(tr.size.x - 28.0, tr.size.y - 38.0))
		RaceUiArt.draw_sky(self, win, accent.lerp(Color(0.36, 0.62, 1.0), 0.35), accent.lerp(Color.WHITE, 0.62), _pulse_t, 24)
		var pc := win.get_center() + Vector2(0, sin(_pulse_t * 2.6 + i * 1.3) * 3.0)
		var pic := UiStage.shot("class:%s:%d" % [_intro_id, i])
		if pic:
			var s := 284.0 * maxf(UiTheme.ease_out_back(show), 0.02)
			draw_texture_rect(pic, Rect2(pc - Vector2(s, s) * 0.5, Vector2(s, s)), false)
		else:
			_draw_intro_picture(_intro_id, i, win.get_center())
		# Step number sticker.
		UiTheme.draw_gloss_circle(self, tr.position + Vector2(16, 16), 25.0, accent.darkened(0.06), Color.WHITE)
		UiTheme.draw_puffy(self, tr.position + Vector2(-14, 27), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 60, 32, Color.WHITE, accent.darkened(0.55), {"shadow": 0.0})
		if i < 2:
			var ac := Vector2(tr.end.x + gap * 0.5 + sin(_pulse_t * 5.0) * 3.0, ty + tile_h * 0.5 - 6.0)
			var art := func(ci: CanvasItem, at: Vector2, s: float) -> void:
				ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-9, -13) * s, at + Vector2(13, 0) * s, at + Vector2(-9, 13) * s]), UiTheme.GOLD)
			if not UiPuff.draw(self, "school_next", ac, 46.0, 28.0, art):
				art.call(self, ac, 1.2)

	# GO! with a ring that runs out (or the pad's A badge).
	var go_r := Rect2(Vector2(c.x - 160.0, r.end.y - 112.0 + sin(_pulse_t * 5.0) * 2.5), Vector2(320.0, 84.0))
	UiTheme.draw_story_rect(self, go_r, UiTheme.MINT, Color.WHITE, 38, 10.0, {"shadow": 12, "border_w": 5})
	KidUi.draw_icon(self, "play", go_r.position + Vector2(106.0, 37.0), 23.0, Color.WHITE)
	UiTheme.draw_puffy(self, go_r.position + Vector2(146.0, 55.0), "GO!", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color.WHITE, UiTheme.MINT.darkened(0.58), {"shadow": 0.15})
	var ring_c := Vector2(go_r.end.x + 48.0, go_r.get_center().y - 4.0)
	if Game.gamepad_mode:
		UiTheme.draw_pad_badge(self, ring_c, "A", 26.0)
	else:
		draw_arc(ring_c, 22.0, 0.0, TAU, 36, Color(accent, 0.25), 9.0, true)
		draw_arc(ring_c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_intro_t / _intro_len, 0.0, 1.0), 36, accent.darkened(0.05), 9.0, true)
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
					_draw_pointer_paw(bc + Vector2(0, -54.0 + press * 6.0), 60.0)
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


func _dash_emblem(idx: int, c: Vector2, side: float) -> void:
	draw_emblem(self, idx, c, side)


static func draw_emblem(canvas: CanvasItem, idx: int, c: Vector2, side: float) -> void:
	if not UiPuff.draw(canvas, "dash_%d" % idx, c, side, 36.0, func(ci: CanvasItem, at: Vector2, s: float) -> void: _emblem_art(ci, idx, at, s)):
		_emblem_art(canvas, idx, c, side / 42.0)


func _draw_dash_emblem(idx: int, c: Vector2, s: float) -> void:
	_emblem_art(self, idx, c, s)


static func _emblem_art(ci: CanvasItem, idx: int, c: Vector2, s: float) -> void:
	var w := Color(1.0, 0.99, 0.95)
	var pts := SchoolDiorama.outline(idx)
	for k in pts.size():
		pts[k] = c + pts[k] * 34.0 * s
	ci.draw_colored_polygon(pts, w)
	match idx:
		0:  # Apple: stalk and leaf
			ci.draw_line(c + Vector2(0, -5) * s, c + Vector2(2, -15) * s, Color(0.56, 0.36, 0.22), 3.0 * s, true)
			ci.draw_circle(c + Vector2(7, -13) * s, 3.6 * s, Color(0.36, 0.80, 0.42))
		1:  # Fish: eye
			ci.draw_circle(c + Vector2(-9.5, -2) * s, 2.2 * s, Color(0.22, 0.20, 0.40))
		3:  # Leaf: vein and stalk
			ci.draw_line(c + Vector2(-13, 14) * s, c + Vector2(7, -8) * s, Color(0.30, 0.68, 0.44), 2.2 * s, true)


func _move_icon(id: String, c: Vector2, side: float) -> void:
	if not UiPuff.draw(self, "move_" + id, c, side, 58.0, func(ci: CanvasItem, at: Vector2, s: float) -> void: _move_art(ci, id, at, s, Color.WHITE)):
		_move_art(self, id, c, side / 74.0, Color.WHITE)


func _draw_move_icon(id: String, c: Vector2, s: float, col: Color) -> void:
	_move_art(self, id, c, s, col)


static func _move_art(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color) -> void:
	match id:
		"sit":
			ci.draw_circle(c + Vector2(0, 10) * s, 16 * s, col)
			ci.draw_circle(c + Vector2(0, -12) * s, 12 * s, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -16) * s, c + Vector2(-9, -29) * s, c + Vector2(-2, -21) * s]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(11, -16) * s, c + Vector2(9, -29) * s, c + Vector2(2, -21) * s]), col)
		"wave":
			ci.draw_circle(c + Vector2(0, 8) * s, 15 * s, col)
			for k in 4:
				var a := lerpf(-2.4, -0.7, k / 3.0)
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * 22 * s + Vector2(0, 4) * s, 6.5 * s, col)
			ci.draw_arc(c + Vector2(18, -16) * s, 9 * s, -1.2, 0.6, 8, col, 4 * s, true)
		"dance":
			ci.draw_circle(c + Vector2(-11, 14) * s, 8 * s, col)
			ci.draw_circle(c + Vector2(11, 8) * s, 8 * s, col)
			ci.draw_line(c + Vector2(-3, 14) * s, c + Vector2(-3, -16) * s, col, 5 * s, true)
			ci.draw_line(c + Vector2(19, 8) * s, c + Vector2(19, -22) * s, col, 5 * s, true)
			ci.draw_line(c + Vector2(-3, -16) * s, c + Vector2(19, -22) * s, col, 6.5 * s, true)
		_:  # roll
			ci.draw_arc(c, 18 * s, 0.3, TAU - 0.5, 24, col, 5.5 * s, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(12, -13) * s, c + Vector2(25, -2) * s, c + Vector2(10, 4) * s]), col)


func _draw_star5(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


# ---------------------------------------------------------------------------
# Victory card pieces
# ---------------------------------------------------------------------------

class _VictoryTitle extends Control:
	var text := ""
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var fs := UiTheme.fit_size(text, 64, size.x - 60.0)
		draw_set_transform(size * 0.5, sin(_t * 1.6) * 0.012 - 0.015)
		UiTheme.draw_puffy(self, Vector2(-size.x * 0.5, fs * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, UiTheme.CORAL, UiTheme.CORAL.darkened(0.60), {"sticker": true})
		draw_set_transform(Vector2.ZERO)


## Stars that land one after another with a chime (earned ones gold, the rest dents).
class _StarRow extends Control:
	var earned := 0
	var total := 5
	var _t := 0.0
	var _rung := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		while _rung < earned and _t > 0.55 + _rung * 0.24:
			Sfx.note(_rung * 2)
			_rung += 1
		queue_redraw()

	func _draw() -> void:
		var s := minf(128.0, (size.x - 40.0) / float(maxi(total, 1)) - 12.0)
		var gap := s + 12.0
		var x0 := size.x * 0.5 - gap * (total - 1) * 0.5
		var pic := UiStage.shot("star")
		for i in total:
			var c := Vector2(x0 + i * gap, size.y * 0.5)
			RaceUiArt.draw_star5(self, c + Vector2(0, 3), s * 0.42, Color(1, 1, 1, 0.9))
			RaceUiArt.draw_star5(self, c, s * 0.42, Color(0.88, 0.80, 0.70))
			RaceUiArt.draw_star5(self, c + Vector2(0, 3), s * 0.36, Color(0.95, 0.89, 0.80))
			if i >= earned:
				continue
			var k := clampf((_t - 0.40 - i * 0.24) / 0.34, 0.0, 1.0)
			if k <= 0.0:
				continue
			# It drops in from above, big, then glows as it lands.
			var big := lerpf(2.2, 1.0, UiTheme.ease_out_back(k))
			var glow := clampf(1.0 - (_t - 0.74 - i * 0.24) / 0.5, 0.0, 1.0) if k >= 1.0 else 0.0
			if glow > 0.0:
				draw_circle(c, s * (0.95 - glow * 0.35), Color(1.0, 0.92, 0.50, glow * 0.45))
			draw_set_transform(c, (1.0 - k) * -0.7 + sin(_t * 2.0 + i) * 0.05, Vector2.ONE * big)
			if pic:
				draw_texture_rect(pic, Rect2(-Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, minf(1.0, k * 2.0)))
			else:
				RaceUiArt.draw_star5(self, Vector2.ZERO, s * 0.42, UiTheme.GOLD)
			draw_set_transform(Vector2.ZERO)


## A photo of one of the other classes.
class _ClassPicture extends Control:
	var kind := ""
	var accent := UiTheme.MINT
	var _seen := -1

	func _process(_d: float) -> void:
		if _seen != UiStage.version:
			_seen = UiStage.version
			queue_redraw()

	func _draw() -> void:
		RaceUiArt.draw_sky(self, Rect2(Vector2(10, 10), size - Vector2(20, 30)), accent.lerp(Color(0.36, 0.62, 1.0), 0.35), accent.lerp(Color.WHITE, 0.62), 0.0, 24)
		var t := UiStage.shot("class:%s:%d" % [kind, 1 if kind == "color_dash" else 0])
		var s := 136.0
		if t:
			draw_texture_rect(t, Rect2(Vector2((size.x - s) * 0.5, (size.y - s) * 0.5 - 12.0), Vector2(s, s)), false)
		else:
			KidUi.draw_icon(self, {"stop_go": "flag", "copy_teacher": "music"}.get(kind, "star"), size * 0.5 - Vector2(0, 5), 34.0, Color.WHITE)


class _PadBadge extends Control:
	var glyph := "A"

	func _draw() -> void:
		UiTheme.draw_pad_badge(self, size * 0.5, glyph, 18.0)
