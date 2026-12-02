class_name RaceHud
extends Control
## Broadcast-grade Storybook Glass HUD & 3-Step Podium Results Overlay for
## Whisker Isles Paw Prix. Never flat, never bare text — every pill, badge,
## countdown starburst, leaderboard chip, and reward card uses StoryBox depth,
## sticker typography, custom vector medals, and real OutfitIcons renders.

signal leave_requested
signal play_again_requested
signal next_cup_round_requested

var controls: TouchControls
var course_id := "home_meadow"
var course: Dictionary = {}
var cup_mode := false
var cup_round := 1
var cup_total_pts := 0

# Live telemetry updated by RaceArena
var rank := 1
var prev_rank := 1
var progress := 0.0
var rival_dots: Array[Dictionary] = []   # [{prog: float, col: Color}]
var score := 0
var target_points := 15
var current_layer := 1
var survivors := 8
var elapsed := 0.0
var time_left := 60.0
var duration := 60.0

var _countdown_text := ""
var _countdown_col := UiTheme.GOLD
var _countdown_t := 0.0
var _countdown_len := 0.9
var _rank_pop := 0.0
var _flash_text := ""
var _flash_col := UiTheme.GOLD
var _flash_t := 0.0
var _flash_len := 1.3
var _pulse_t := 0.0
var _safe := Vector4.ZERO
var _icon_ver := -1
## 0 while the countdown runs (the start gate shows the event's name in 3D),
## then the bars slide in.
var _bars := 0.0
var _confetti: Array = []

var _leave_btn: Button
var _podium_root: Control
var _primary_btn: Button
var _podium_panel: Control
var _podium_left := 0.0
var _second_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe = UiTheme.safe_margins(get_viewport())
	_build_leave_btn()
	_fit()
	get_viewport().size_changed.connect(_fit)
	Game.input_mode_changed.connect(_on_input_mode)


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.disconnect(_fit)
	if is_instance_valid(Game) and Game.input_mode_changed.is_connected(_on_input_mode):
		Game.input_mode_changed.disconnect(_on_input_mode)
	_clear_touch_blocks()


func _on_input_mode(_is_pad: bool) -> void:
	queue_redraw()


func _build_leave_btn() -> void:
	_leave_btn = Button.new()
	_leave_btn.text = "Leave"
	_leave_btn.custom_minimum_size = Vector2(150, 64)
	_leave_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(_leave_btn, UiTheme.CORAL, {"radius": 28, "depth": 7.0, "font_size": 24})
	_leave_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		leave_requested.emit())
	add_child(_leave_btn)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	_safe = UiTheme.safe_margins(get_viewport())
	if _leave_btn:
		_leave_btn.position = Vector2(size.x - 170.0 - _safe.z, 20.0 + _safe.y)
	_sync_touch_blocks()
	queue_redraw()


func _sync_touch_blocks() -> void:
	if controls == null or not is_instance_valid(controls):
		return
	if _podium_root != null and is_instance_valid(_podium_root):
		controls.block_rect = Rect2(Vector2.ZERO, size)
		controls.extra_block_rects.clear()
		return
	controls.block_rect = Rect2()
	var rects: Array[Rect2] = []
	if _leave_btn and _leave_btn.visible:
		rects.append(_leave_btn.get_global_rect().grow(8.0))
	controls.extra_block_rects = rects


func _clear_touch_blocks() -> void:
	if controls != null and is_instance_valid(controls):
		controls.extra_block_rects.clear()
		controls.block_rect = Rect2()


func set_course(cid: String, is_cup := false, c_round := 1, c_pts := 0) -> void:
	course_id = cid
	course = RaceDefs.get_course(cid)
	cup_mode = is_cup
	cup_round = c_round
	cup_total_pts = c_pts
	target_points = int(course.get("target_points", 15))
	duration = float(course.get("duration", 60.0))
	time_left = duration
	elapsed = 0.0
	rank = 1
	prev_rank = 1
	progress = 0.0
	score = 0
	current_layer = 1
	survivors = 8
	_bars = 0.0
	_flash_t = 0.0
	hide_podium()
	queue_redraw()


func set_rank(new_rank: int) -> void:
	if new_rank != rank:
		if new_rank < rank:
			_rank_pop = 1.0
		prev_rank = rank
		rank = new_rank


func show_countdown(txt: String, col: Color, dur := 0.85) -> void:
	_countdown_text = txt
	_countdown_col = col
	_countdown_t = dur
	_countdown_len = dur
	queue_redraw()


func show_flash(txt: String, col := UiTheme.GOLD, dur := 1.35) -> void:
	_flash_text = txt
	_flash_col = col
	_flash_t = dur
	_flash_len = dur
	queue_redraw()


func hide_podium() -> void:
	if _podium_root and is_instance_valid(_podium_root):
		_podium_root.queue_free()
	_podium_root = null
	_podium_panel = null
	_primary_btn = null
	if _leave_btn:
		_leave_btn.visible = true
	_sync_touch_blocks()


## How much of the screen's width the results card leaves open for the podium.
func podium_open_fraction() -> float:
	if _podium_panel == null or not is_instance_valid(_podium_panel) or size.x <= 0.0:
		return 1.0
	return clampf(_podium_left / size.x, 0.0, 1.0)


## Joyful Storybook Podium Results Card (never Game Over — always celebratory!).
func show_podium(result: Dictionary) -> void:
	hide_podium()
	if _leave_btn:
		_leave_btn.visible = false
	var place := int(result.get("rank", 1))
	var standings: Array = result.get("standings", [])
	var coins_won := int(result.get("coins", 10))
	var xp_won := int(result.get("xp", 25))
	var unlocked_item := str(result.get("unlocked_item", ""))
	var unlocked_badge := str(result.get("unlocked_badge", ""))
	var is_cup_mid := bool(result.get("cup_mid", false))
	var is_cup_final := bool(result.get("cup_final", false))
	var medal_tier := place if place <= 3 else 0
	if unlocked_item != "":
		OutfitIcons.request(unlocked_item, true)

	_podium_root = Control.new()
	_podium_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_podium_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_podium_root)

	# The ceremony stays bright; only the side behind the card falls into shade.
	var shade := _SideShade.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_podium_root.add_child(shade)

	var want := Vector2(640, 860)
	var k := minf(1.0, minf((size.y - 36.0 - _safe.y - _safe.w) / want.y, (size.x * 0.46) / want.x))
	var accent_c: Color = course.get("accent", UiTheme.AQUA)
	var rim_col: Color = RaceUiArt.GOLD_MID if place == 1 else (RaceUiArt.SILVER_MID if place == 2 else (RaceUiArt.BRONZE_MID if place == 3 else accent_c))
	var panel := PanelContainer.new()
	panel.custom_minimum_size = want
	panel.size = want
	panel.position = Vector2(size.x - want.x * (0.5 + 0.5 * k) - 26.0 - _safe.z, (size.y - want.y) * 0.5)
	panel.pivot_offset = want * 0.5
	panel.add_theme_stylebox_override("panel", UiTheme.story_box(Color(1.0, 0.98, 0.94), rim_col, 42, 14.0, {
		"border_w": 5, "shadow": 30, "stitch": Color(rim_col.r, rim_col.g, rim_col.b, 0.50),
		"stitch_inset": 13.0, "dots": Color(rim_col.r, rim_col.g, rim_col.b, 0.07), "margin": 0.0}))
	_podium_root.add_child(panel)
	_podium_panel = panel
	_podium_left = size.x - want.x * k - 26.0 - _safe.z
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(page)

	# 1. The place, in letters as big as the moment.
	var title_txt := ""
	var sub_txt := str(course.get("event_title", ""))
	var t_col := UiTheme.LAVENDER
	if is_cup_final:
		title_txt = "Cup Champion!" if place == 1 else "%s in the Cup!" % RaceDefs.ordinal(place)
		sub_txt = "Whisker Cup"
		t_col = RaceUiArt.GOLD_MID if place == 1 else UiTheme.LAVENDER
	else:
		title_txt = ["1st place!", "2nd place!", "3rd place!"][place - 1] if place <= 3 else "%s! Good run!" % RaceDefs.ordinal(place)
		t_col = [RaceUiArt.GOLD_MID, UiTheme.AQUA, Color(0.98, 0.60, 0.32)][place - 1] if place <= 3 else UiTheme.LAVENDER
		if is_cup_mid:
			sub_txt = "Cup round %d of 3" % cup_round
	var hero := _PodiumHero.new()
	hero.size = Vector2(want.x, 396)
	hero.title = title_txt
	hero.subtitle = sub_txt
	hero.color = t_col
	hero.medal_tier = medal_tier
	hero.is_cup_final = is_cup_final
	hero.unlocked_item = unlocked_item
	hero.unlocked_badge = unlocked_badge
	hero.first_gold = bool(result.get("first_gold", false)) and not is_cup_mid and not is_cup_final
	hero.record = "New record:  %s" % str(result.get("record", "")) if bool(result.get("is_new_best", false)) and not is_cup_final else ""
	page.add_child(hero)

	# 2. Who came where.
	var board := _StandingsCtrl.new()
	board.position = Vector2(34, 404)
	board.size = Vector2(want.x - 68, 246)
	board.standings = standings
	page.add_child(board)

	# 3. Rewards, counting up.
	var chips := _RewardChipsCtrl.new()
	chips.position = Vector2(34, 660)
	chips.size = Vector2(want.x - 68, 72)
	chips.coins = coins_won
	chips.xp = xp_won
	page.add_child(chips)

	# 4. Chunky Action Buttons!
	var bh := 84.0
	var by := want.y - bh - 34.0
	if is_cup_mid:
		_primary_btn = _make_btn("Next round!", UiTheme.MINT, 330, bh, "A", func() -> void:
			Sfx.play("click", null, 1.2)
			next_cup_round_requested.emit())
		_second_btn = _make_btn("Leave", UiTheme.CORAL, 220, bh, "B", func() -> void:
			Sfx.play("click")
			leave_requested.emit())
	else:
		_primary_btn = _make_btn("Cup again!" if is_cup_final else "Again!", UiTheme.MINT, 290, bh, "A", func() -> void:
			Sfx.play("click", null, 1.2)
			play_again_requested.emit())
		_second_btn = _make_btn("Go back", UiTheme.CORAL, 260, bh, "B", func() -> void:
			Sfx.play("click")
			leave_requested.emit())
	_primary_btn.position = Vector2(36, by)
	_second_btn.position = Vector2(want.x - 36 - _second_btn.custom_minimum_size.x, by)
	page.add_child(_primary_btn)
	page.add_child(_second_btn)
	UiTheme.add_glint(_primary_btn, 34.0, 10.0, 2.8)

	# Swings in from the side once the winners have had their moment.
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.8, 0.7) * k
	panel.rotation = 0.10
	var home := panel.position
	panel.position = home + Vector2(220, 0)
	var tw := panel.create_tween().set_parallel(true)
	var wait := 0.45
	tw.tween_property(panel, "modulate:a", 1.0, 0.20).set_delay(wait)
	tw.tween_property(panel, "position", home, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
	tw.tween_property(panel, "scale", Vector2.ONE * k, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
	tw.tween_property(panel, "rotation", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(wait)
	if place <= 3:
		_throw_confetti()
	if Game.gamepad_mode and _primary_btn:
		_primary_btn.grab_focus.call_deferred()
	_sync_touch_blocks()
	queue_redraw()


## Paper confetti tumbling down the whole screen.
func _throw_confetti() -> void:
	var cf := _Confetti.new()
	cf.set_anchors_preset(Control.PRESET_FULL_RECT)
	cf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_podium_root.add_child(cf)


func _make_btn(txt: String, col: Color, w: float, h: float, pad_glyph: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(w, h)
	b.size = b.custom_minimum_size
	UiTheme.style_button(b, col, {"radius": 34, "depth": 10.0, "font_size": 34, "stitch": true, "stitch_inset": 8.0, "shadow": 12})
	b.pressed.connect(cb)
	if pad_glyph != "":
		var bg := _PadBadgeCtrl.new()
		bg.glyph = pad_glyph
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.position = Vector2(w - 26.0, -14.0)
		bg.size = Vector2(38, 38)
		bg.visible = Game.gamepad_mode
		b.add_child(bg)
	return b


func _input(event: InputEvent) -> void:
	if _podium_root != null and is_instance_valid(_podium_root):
		if event is InputEventJoypadButton and event.pressed:
			if event.button_index == JOY_BUTTON_A:
				var f := get_viewport().gui_get_focus_owner()
				if f is Button and _podium_root.is_ancestor_of(f):
					(f as Button).pressed.emit()
				elif _primary_btn and is_instance_valid(_primary_btn):
					_primary_btn.pressed.emit()
				get_viewport().set_input_as_handled()
			elif event.button_index == JOY_BUTTON_B:
				Sfx.play("click")
				leave_requested.emit()
				get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			Sfx.play("click")
			leave_requested.emit()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_pulse_t += delta
	if not RaceArena.is_countdown_locked():
		_bars = minf(1.0, _bars + delta / 0.5)
	if _rank_pop > 0.0:
		_rank_pop = maxf(0.0, _rank_pop - delta * 2.8)
	if _countdown_t > 0.0:
		_countdown_t = maxf(0.0, _countdown_t - delta)
	if _leave_btn and _leave_btn.visible:
		_leave_btn.modulate.a = clampf(_bars * 1.5, 0.0, 1.0)
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
	if _icon_ver != OutfitIcons.version or OutfitIcons.fading():
		_icon_ver = OutfitIcons.version
	queue_redraw()


func _draw() -> void:
	if _podium_root != null and is_instance_valid(_podium_root):
		return
	var fb := UiTheme.font_bold()
	var accent: Color = course.get("accent", UiTheme.MINT)
	var slide := (1.0 - UiTheme.ease_out_back(_bars)) * -170.0

	# 1. Her place, in big balloon letters (they hop when she overtakes someone).
	if _bars > 0.0:
		var r_col: Color = RaceUiArt.GOLD_MID if rank == 1 else (Color(0.86, 0.92, 1.0) if rank == 2 else (Color(1.0, 0.66, 0.38) if rank == 3 else Color(0.74, 0.60, 1.0)))
		var r_edge: Color = Color(0.58, 0.28, 0.04) if rank == 1 else (Color(0.30, 0.38, 0.58) if rank == 2 else (Color(0.48, 0.20, 0.06) if rank == 3 else Color(0.32, 0.18, 0.60)))
		var at := Vector2(34.0 + _safe.x, 92.0 + _safe.y + slide)
		var pop := 1.0 + sin(_rank_pop * PI) * 0.35
		var piv := at + Vector2(60, -30)
		draw_set_transform_matrix(Transform2D(0.0, piv) * Transform2D(-0.05 - sin(_rank_pop * PI) * 0.10, Vector2.ONE * pop, 0.0, Vector2.ZERO) * Transform2D(0.0, -piv))
		var big := RaceDefs.ordinal(rank)
		UiTheme.draw_puffy(self, at, big, HORIZONTAL_ALIGNMENT_LEFT, -1, 84, r_col, r_edge, {"sticker": true})
		var bx := fb.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 84).x
		draw_set_transform_matrix(Transform2D.IDENTITY)
		UiTheme.draw_puffy(self, at + Vector2(bx + 16.0, 0.0), "/ 8", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE, Color(0.30, 0.18, 0.46))

		if cup_mode:
			var cr := Rect2(Vector2(28.0 + _safe.x, 124.0 + _safe.y + slide), Vector2(250.0, 56.0))
			UiTheme.draw_story_rect(self, cr, Color(0.42, 0.28, 0.80), RaceUiArt.GOLD_LIGHT, 26, 6.0, {"border_w": 3, "shadow": 8})
			RaceUiArt.draw_trophy(self, cr.position + Vector2(32.0, 24.0), 0.80, RaceUiArt.GOLD_MID)
			UiTheme.draw_puffy(self, cr.position + Vector2(62.0, 33.0), "Round %d/3   %d pts" % [cup_round, cup_total_pts], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE, Color(0.20, 0.10, 0.44))

		# 2. Top-Center: how the event is going.
		var bw := clampf(size.x * 0.46, 480.0, 720.0)
		var top_r := Rect2(Vector2((size.x - bw) * 0.5, 18.0 + _safe.y + slide), Vector2(bw, 84.0))
		UiTheme.draw_story_rect(self, top_r, accent.lerp(Color(0.16, 0.10, 0.34), 0.62), Color.WHITE, 40, 9.0, {"border_w": 4, "shadow": 14, "sheen": 0.16})
		var fmt := int(course.get("format", RaceDefs.Format.RUN))
		var t_val := elapsed if fmt == RaceDefs.Format.RUN else maxf(0.0, time_left)
		var secs := int(t_val)
		var t_txt := "%d:%02d" % [secs / 60, secs % 60]
		var hurry := fmt != RaceDefs.Format.RUN and t_val <= 10.0
		var beat := 1.0 + (0.10 * maxf(0.0, sin(t_val * TAU)) if hurry else 0.0)
		# The clock hangs under the bar like a medal.
		var tc := Vector2(top_r.get_center().x, top_r.end.y + 12.0)
		var tr := Rect2(tc - Vector2(62.0, 20.0) * beat, Vector2(124.0, 44.0) * beat)
		UiTheme.draw_story_rect(self, tr, UiTheme.CORAL if hurry else Color(1.0, 0.97, 0.90), Color.WHITE if hurry else accent, 22, 6.0, {"border_w": 4, "shadow": 8})
		UiTheme.draw_puffy(self, Vector2(tr.position.x, tr.get_center().y + 6.0), t_txt, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 25, Color.WHITE, accent.darkened(0.45) if not hurry else UiTheme.CORAL.darkened(0.5), {"shadow": 0.0})
		match fmt:
			RaceDefs.Format.RUN:
				_draw_run_track(top_r, accent)
			RaceDefs.Format.POINTS:
				_draw_points_bar(top_r)
			RaceDefs.Format.SURVIVAL:
				if course_id == "wizards_tower":
					_draw_hex_layers(top_r)
				else:
					_draw_showdown_bar(top_r)

	# 3. The countdown: one enormous balloon numeral at a time.
	if _countdown_t > 0.0:
		var u := (_countdown_len - _countdown_t) / _countdown_len
		var enter := clampf(u / 0.28, 0.0, 1.0)
		var leave := clampf((1.0 - u) / 0.22, 0.0, 1.0)
		var sc := lerpf(2.1, 1.0, UiTheme.ease_out_back(enter)) * lerpf(0.55, 1.0, leave)
		var al := minf(enter * 2.0, leave)
		var cc := Vector2(size.x * 0.5, size.y * 0.36)
		var go := _countdown_text.length() > 1
		var fs := 190 if go else 250
		# A ring of light bursts out behind it.
		var rr := lerpf(60.0, 340.0, 1.0 - pow(1.0 - u, 3.0))
		draw_arc(cc, rr, 0.0, TAU, 64, Color(1, 1, 1, 0.55 * (1.0 - u)), lerpf(34.0, 4.0, u), true)
		for i in 16:
			var a := TAU * float(i) / 16.0 + 0.2
			var d := Vector2(cos(a), sin(a))
			RaceUiArt.draw_star5(self, cc + d * (rr * 1.05 + 20.0 * float(i % 2)), lerpf(22.0, 5.0, u), Color([_countdown_col, Color.WHITE, RaceUiArt.GOLD_LIGHT][i % 3], (1.0 - u)))
		draw_set_transform_matrix(Transform2D(0.0, cc) * Transform2D((1.0 - enter) * -0.35, Vector2.ONE * sc, 0.0, Vector2.ZERO) * Transform2D(0.0, -cc))
		UiTheme.draw_puffy(self, cc + Vector2(-500.0, float(fs) * 0.35), _countdown_text, HORIZONTAL_ALIGNMENT_CENTER, 1000.0, fs, Color(_countdown_col.lerp(Color.WHITE, 0.10), al), _countdown_col.darkened(0.58), {"sticker": true, "depth": 22.0, "outline": 26})
		draw_set_transform_matrix(Transform2D.IDENTITY)

	# 4. Cheers along the way ("CHECKPOINT!", "+5 GOLD RING!").
	if _flash_t > 0.0 and _countdown_t <= 0.0:
		var enter := clampf((_flash_len - _flash_t) / 0.22, 0.0, 1.0)
		var leave := clampf(_flash_t / 0.20, 0.0, 1.0)
		var sc := lerpf(0.4, 1.0, UiTheme.ease_out_back(enter)) * lerpf(0.7, 1.0, leave)
		var fc := Vector2(size.x * 0.5, 212.0 + _safe.y - (1.0 - leave) * 30.0)
		draw_set_transform_matrix(Transform2D(0.0, fc) * Transform2D(sin(_pulse_t * 9.0) * 0.02 - 0.03, Vector2.ONE * sc, 0.0, Vector2.ZERO) * Transform2D(0.0, -fc))
		UiTheme.draw_puffy(self, fc + Vector2(-600.0, 18.0), _flash_text, HORIZONTAL_ALIGNMENT_CENTER, 1200.0, 54, Color(_flash_col.lerp(Color.WHITE, 0.10), leave), _flash_col.darkened(0.58), {"sticker": true})
		draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_run_track(r: Rect2, accent: Color) -> void:
	var bar := Rect2(Vector2(r.position.x + 34.0, r.position.y + 25.0), Vector2(r.size.x - 106.0, 26.0))
	UiTheme.draw_tube(self, bar, progress, accent.lerp(Color.WHITE, 0.12))
	# Rivals as little cat heads, her own on top and bigger.
	for rd in rival_dots:
		var rx := bar.position.x + bar.size.x * clampf(float(rd.prog), 0.0, 1.0)
		RaceUiArt.draw_cat_dot(self, Vector2(rx, bar.get_center().y + 2.0), 11.0, rd.col as Color, false)
	var px := bar.position.x + bar.size.x * clampf(progress, 0.0, 1.0)
	var hop := absf(sin(_pulse_t * 9.0)) * 3.0 if progress > 0.0 else 0.0
	RaceUiArt.draw_cat_dot(self, Vector2(px, bar.get_center().y - 3.0 - hop), 20.0, UiTheme.CORAL, true)
	# Checkered finish flag at the right end, waving.
	var fp := Vector2(bar.end.x + 26.0, r.position.y + 62.0)
	draw_line(fp + Vector2(0, 3), fp + Vector2(0, -44), Color(0.10, 0.05, 0.22, 0.35), 6.0, true)
	draw_line(fp, fp + Vector2(0, -48), Color.WHITE, 5.0, true)
	for gx in 4:
		for gy in 3:
			var w0 := sin(_pulse_t * 5.0 + float(gx) * 0.9) * 2.5
			var w1 := sin(_pulse_t * 5.0 + float(gx + 1) * 0.9) * 2.5
			var x0 := fp.x + 2.0 + float(gx) * 8.5
			var y0 := fp.y - 46.0 + float(gy) * 8.5
			draw_colored_polygon(PackedVector2Array([Vector2(x0, y0 + w0), Vector2(x0 + 8.5, y0 + w1), Vector2(x0 + 8.5, y0 + 8.5 + w1), Vector2(x0, y0 + 8.5 + w0)]), Color(0.17, 0.14, 0.26) if (gx + gy) % 2 == 0 else Color.WHITE)


func _draw_points_bar(r: Rect2) -> void:
	var bar := Rect2(Vector2(r.position.x + 86.0, r.position.y + 25.0), Vector2(r.size.x - 250.0, 26.0))
	UiTheme.draw_tube(self, bar, float(score) / maxf(float(target_points), 1.0), RaceUiArt.GOLD_MID)
	for k in range(1, target_points):
		var x := bar.position.x + bar.size.x * float(k) / float(target_points)
		draw_line(Vector2(x, bar.position.y + 5.0), Vector2(x, bar.end.y - 5.0), Color(1, 1, 1, 0.22), 1.5, true)
	var star := UiStage.shot("star")
	var sc := Vector2(r.position.x + 50.0, r.position.y + 36.0)
	if star:
		draw_texture_rect(star, Rect2(sc - Vector2(34, 34), Vector2(68, 68)), false)
	else:
		RaceUiArt.draw_star5(self, sc, 26.0, RaceUiArt.GOLD_MID)
	UiTheme.draw_puffy(self, Vector2(bar.end.x + 18.0, r.position.y + 51.0), "%d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, RaceUiArt.GOLD_LIGHT, Color(0.50, 0.24, 0.04))
	var sx := UiTheme.font_bold().get_string_size("%d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	UiTheme.draw_puffy(self, Vector2(bar.end.x + 24.0 + sx, r.position.y + 50.0), "/ %d" % target_points, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE, Color(0.16, 0.08, 0.34))


## Cats still in, as a row of heads that fade as they drop out.
func _draw_cats_left(at: Vector2, step: float, r: float) -> void:
	for i in 8:
		var inn := i < survivors
		var c := at + Vector2(float(i) * step, 0.0)
		if inn:
			RaceUiArt.draw_cat_dot(self, c, r, UiTheme.CORAL if i == 0 else Color(1.0, 0.84, 0.62), i == 0)
		else:
			draw_circle(c, r * 0.62, Color(0.05, 0.02, 0.14, 0.45))


func _draw_hex_layers(r: Rect2) -> void:
	var cy := r.position.y + 38.0
	for i in 5:
		var c := Vector2(r.position.x + 46.0 + float(i) * 46.0, cy)
		var col: Color = RaceObstacles.RaceTileGrid.HEX_LAYER_COLORS[i]
		var here := (i + 1) == current_layer
		var gone := (i + 1) < current_layer
		var rad := (23.0 + sin(_pulse_t * 5.0) * 1.5) if here else 15.0
		var pts := PackedVector2Array()
		var low := PackedVector2Array()
		for k in 6:
			var a := TAU * float(k) / 6.0 + PI / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * rad)
			low.append(c + Vector2(cos(a), sin(a)) * rad + Vector2(0, rad * 0.28))
		draw_colored_polygon(low, col.darkened(0.45) if not gone else Color(0.05, 0.02, 0.14, 0.3))
		draw_colored_polygon(pts, col if not gone else Color(0.05, 0.02, 0.14, 0.45))
		if not gone:
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 1, 1, 1.0 if here else 0.5), 3.0 if here else 1.5, true)
		if here:
			UiTheme.draw_puffy(self, Vector2(c.x - 30.0, c.y + 9.0), str(current_layer), HORIZONTAL_ALIGNMENT_CENTER, 60.0, 25, Color.WHITE, col.darkened(0.6), {"shadow": 0.0})
	_draw_cats_left(Vector2(r.end.x - 48.0 - 7.0 * 33.0, cy + 2.0), 33.0, 11.0)


func _draw_showdown_bar(r: Rect2) -> void:
	var bar := Rect2(Vector2(r.position.x + 34.0, r.position.y + 25.0), Vector2(r.size.x - 360.0, 26.0))
	UiTheme.draw_tube(self, bar, elapsed / maxf(duration, 1.0), Color(0.98, 0.50, 0.78))
	_draw_cats_left(Vector2(r.end.x - 46.0 - 7.0 * 35.0, r.position.y + 40.0), 35.0, 12.0)


# ---------------------------------------------------------------------------
# Podium Card Custom Storybook Controls
# ---------------------------------------------------------------------------

## Darkens the side of the screen behind the results card, nothing else.
class _SideShade extends Control:
	func _draw() -> void:
		var x0 := size.x * 0.44
		var c := Color(0.10, 0.05, 0.26, 0.55)
		draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(size.x, 0), size, Vector2(x0, size.y)]),
			PackedColorArray([Color(c, 0.0), c, c, Color(c, 0.0)]))


class _Confetti extends Control:
	var _bits: Array = []
	var _t := 0.0

	func _ready() -> void:
		var cols := [UiTheme.CORAL, RaceUiArt.GOLD_MID, UiTheme.MINT, UiTheme.AQUA, UiTheme.LAVENDER, Color.WHITE]
		for i in 110:
			_bits.append([randf(), randf_range(-1.1, -0.05), randf_range(0.16, 0.34), randf() * TAU, randf_range(2.0, 6.0), cols[i % cols.size()], randf_range(8.0, 17.0)])

	func _process(delta: float) -> void:
		_t += delta
		if _t > 9.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var fade := clampf((9.0 - _t) / 2.0, 0.0, 1.0)
		for b in _bits:
			var y := (float(b[1]) + _t * float(b[2])) * size.y
			if y < -20.0 or y > size.y + 20.0:
				continue
			var x := float(b[0]) * size.x + sin(_t * 1.4 + float(b[3])) * 34.0
			var flip := cos(_t * float(b[4]) + float(b[3]))
			var col: Color = b[5]
			# The paper turns over as it falls: thin edge-on, darker on its back.
			draw_set_transform(Vector2(x, y), float(b[3]) + _t * 0.7, Vector2(1.0, maxf(absf(flip), 0.08)))
			var w := float(b[6])
			draw_rect(Rect2(-w * 0.5, -w * 0.32, w, w * 0.64), Color(col if flip > 0.0 else col.darkened(0.22), fade))
		draw_set_transform(Vector2.ZERO)


## Title, the spinning medal (or cup) in its rays, and what she just won.
class _PodiumHero extends Control:
	var title := ""
	var subtitle := ""
	var color := UiTheme.CORAL
	var medal_tier := 1
	var is_cup_final := false
	var unlocked_item := ""
	var unlocked_badge := ""
	var first_gold := false
	var record := ""
	var _t := 0.0
	var _mc := Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mc = Vector2(size.x * (0.27 if unlocked_item != "" else 0.5), 232.0)
		var what := "trophy" if is_cup_final else ("medal%d" % medal_tier if medal_tier > 0 else "star")
		var st := UiStage.make(what)
		st.position = _mc - Vector2(118, 124)
		st.size = Vector2(236, 236)
		st.pivot_offset = st.size * 0.5
		add_child(st)
		st.scale = Vector2.ZERO
		var tw := st.create_tween()
		tw.tween_interval(0.75)
		tw.tween_callback(func() -> void: Sfx.play("ring_score", null, 1.2, -4.0))
		tw.tween_property(st, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if unlocked_item != "":
			var pr := UiStage.make("outfit:" + unlocked_item)
			pr.position = Vector2(size.x * 0.70 - 88.0, 126.0)
			pr.size = Vector2(176, 176)
			pr.pivot_offset = pr.size * 0.5
			add_child(pr)
			pr.scale = Vector2.ZERO
			var tw2 := pr.create_tween()
			tw2.tween_interval(1.25)
			tw2.tween_callback(func() -> void: Sfx.play("sparkle", null, 1.2, -2.0))
			tw2.tween_property(pr, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _rays(c: Vector2, r: float, col: Color) -> void:
		for i in 14:
			var a := TAU * float(i) / 14.0 + _t * 0.35
			draw_polygon(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a + 0.22), sin(a + 0.22)) * r]), PackedColorArray([Color(col, 0.65), Color(col, 0.0), Color(col, 0.0)]))

	func _draw() -> void:
		var fb := UiTheme.font_bold()
		var fs := 62
		var tw := fb.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw > size.x - 70.0:
			fs = int(fs * (size.x - 70.0) / tw)
		var pop := UiTheme.ease_out_back(clampf((_t - 0.55) / 0.4, 0.0, 1.0))
		var pc := Vector2(size.x * 0.5, 62.0)
		draw_set_transform(pc, -0.025, Vector2.ONE * maxf(pop, 0.01))
		UiTheme.draw_puffy(self, Vector2(-size.x * 0.5, fs * 0.35), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, color.lerp(Color.WHITE, 0.10), color.darkened(0.60), {"sticker": true})
		draw_set_transform(Vector2.ZERO)
		draw_string(fb, Vector2(0, 116), subtitle, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(0.46, 0.36, 0.58))
		_rays(_mc, 150.0, RaceUiArt.GOLD_LIGHT)
		if not UiStage.enabled():
			RaceUiArt.draw_medal(self, _mc, 60.0, medal_tier, _t)
		if unlocked_item != "":
			var box := Rect2(Vector2(size.x * 0.47, 134.0), Vector2(size.x * 0.47, 250.0))
			UiTheme.draw_story_rect(self, box, Color(1.0, 0.92, 0.66), RaceUiArt.GOLD_MID, 30, 9.0, {"border_w": 4, "shadow": 12})
			_rays(Vector2(size.x * 0.70, 214.0), 92.0, Color.WHITE)
			var item := OutfitCatalog.get_item(unlocked_item)
			UiTheme.draw_puffy(self, Vector2(box.position.x, box.position.y + 10.0), "You won!", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 28, UiTheme.CORAL, UiTheme.CORAL.darkened(0.55), {"sticker": true})
			draw_multiline_string(fb, Vector2(box.position.x + 10.0, box.position.y + 188.0), str(item.get("name", unlocked_item)), HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 20.0, 21, 2, UiTheme.INK)
			if unlocked_badge != "":
				draw_string(UiTheme.font_regular(), Vector2(box.position.x + 8.0, box.position.y + 230.0), "+ %s badge" % unlocked_badge, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 16.0, 15, Color(0.50, 0.36, 0.24))
		var note := record
		if first_gold:
			note = "Your arch has its crown!"
		if note != "":
			UiTheme.draw_puffy(self, Vector2(0.0 if unlocked_item == "" else 14.0, 380.0), note, HORIZONTAL_ALIGNMENT_CENTER, size.x if unlocked_item == "" else size.x * 0.46, 22, RaceUiArt.GOLD_LIGHT, Color(0.56, 0.28, 0.06), {"shadow": 0.1})


## Four rows: the top three and her (or the top four if she's among them).
class _StandingsCtrl extends Control:
	var standings: Array = []
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		if _t < 2.6:
			queue_redraw()

	func _draw() -> void:
		var fb := UiTheme.font_bold()
		var shown: Array = []
		for i in mini(standings.size(), 4):
			shown.append(standings[i])
		var has_player := false
		for s in shown:
			has_player = has_player or bool(s.get("is_player", false))
		if not has_player:
			for s in standings:
				if bool(s.get("is_player", false)):
					if shown.size() >= 4:
						shown[3] = s
					else:
						shown.append(s)
					break
		var rh := 54.0
		for i in shown.size():
			var s: Dictionary = shown[i]
			var u := clampf((_t - 0.85 - 0.10 * float(shown.size() - 1 - i)) / 0.35, 0.0, 1.0)
			if u <= 0.0:
				continue
			var r := Rect2(Vector2((1.0 - UiTheme.ease_out_back(u)) * 260.0, float(i) * (rh + 8.0)), Vector2(size.x, rh))
			var is_p := bool(s.get("is_player", false))
			var rk := int(s.get("rank", i + 1))
			var m_col: Color = [RaceUiArt.GOLD_MID, RaceUiArt.SILVER_MID, RaceUiArt.BRONZE_MID][rk - 1] if rk <= 3 else UiTheme.LAVENDER
			var bg := Color(1.0, 0.90, 0.56) if is_p else Color(0.95, 0.93, 0.99)
			UiTheme.draw_story_rect(self, r, bg, RaceUiArt.GOLD_MID if is_p else Color.WHITE, 24, 6.0, {"shadow": 6, "border_w": 4 if is_p else 3})
			UiTheme.draw_gloss_circle(self, r.position + Vector2(34.0, 23.0), 19.0, m_col, Color.WHITE)
			UiTheme.draw_puffy(self, r.position + Vector2(4.0, 32.0), str(rk), HORIZONTAL_ALIGNMENT_CENTER, 60.0, 25, Color.WHITE, m_col.darkened(0.55), {"shadow": 0.0})
			RaceUiArt.draw_cat_dot(self, r.position + Vector2(84.0, 27.0), 15.0, s.get("dot", UiTheme.CORAL), is_p)
			draw_string(fb, r.position + Vector2(114.0, 33.0), str(s.get("name", "Cat")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 270.0, 24, UiTheme.INK)
			draw_string(fb, r.position + Vector2(size.x - 152.0, 32.0), str(s.get("detail", "")), HORIZONTAL_ALIGNMENT_RIGHT, 130.0, 20, Color(0.44, 0.32, 0.60))


class _RewardChipsCtrl extends Control:
	var coins := 0
	var xp := 0
	var _t := 0.0
	var _ticked := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		if _t > 4.0:
			return
		var n := int(_count() * 10.0)
		if n != _ticked:
			_ticked = n
			Sfx.play("coin", null, 1.0 + 0.06 * float(n), -14.0)
		queue_redraw()

	func _count() -> float:
		return clampf((_t - 1.5) / 1.0, 0.0, 1.0)

	func _draw() -> void:
		var k := _count()
		var pop := sin(clampf((_t - 2.4) / 0.35, 0.0, 1.0) * PI) * 0.12
		var w := (size.x - 18.0) * 0.5
		var items := [["fish", "+%d" % roundi(coins * k), Color(1.0, 0.80, 0.34), Color(0.58, 0.28, 0.04)], ["star", "+%d XP" % roundi(xp * k), Color(0.50, 0.80, 1.0), Color(0.08, 0.28, 0.60)]]
		for i in 2:
			var it: Array = items[i]
			var r := Rect2(Vector2(float(i) * (w + 18.0), 2.0), Vector2(w, size.y - 4.0))
			UiTheme.draw_story_rect(self, r, it[2], Color.WHITE, 30, 8.0, {"shadow": 8, "border_w": 4})
			var ic := r.position + Vector2(46.0, 30.0)
			var pic := UiStage.shot(str(it[0]))
			var s := 62.0 * (1.0 + pop)
			if pic:
				draw_texture_rect(pic, Rect2(ic - Vector2(s, s) * 0.5, Vector2(s, s)), false)
			else:
				RaceUiArt.draw_star5(self, ic, 18.0, Color.WHITE)
			UiTheme.draw_puffy(self, Vector2(r.position.x + 82.0, r.position.y + 43.0), str(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE, it[3])


class _PadBadgeCtrl extends Control:
	var glyph := "A"

	func _draw() -> void:
		UiTheme.draw_pad_badge(self, size * 0.5, glyph, 18.0)
