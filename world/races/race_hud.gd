class_name RaceHud
extends Control
## Broadcast-grade Storybook Glass HUD & 3-Step Podium Results Overlay for
## Whisker Isles Paw Prix. Never flat, never bare text — every pill, badge,
## countdown starburst, leaderboard chip, and reward card uses StoryBox depth,
## sticker typography, custom vector medals, and real OutfitIcons renders.

signal leave_requested
signal play_again_requested
signal next_cup_round_requested

const BANNER_BG := Color(0.14, 0.10, 0.28, 0.90)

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

var _leave_btn: Button
var _podium_root: Control
var _primary_btn: Button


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
	_leave_btn.custom_minimum_size = Vector2(138, 52)
	_leave_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(_leave_btn, UiTheme.CORAL, {"radius": 24, "depth": 5.0, "font_size": 20})
	_leave_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		leave_requested.emit())
	add_child(_leave_btn)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	_safe = UiTheme.safe_margins(get_viewport())
	if _leave_btn:
		_leave_btn.position = Vector2(size.x - 158.0 - _safe.z, 20.0 + _safe.y)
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
	_primary_btn = null
	if _leave_btn:
		_leave_btn.visible = true
	_sync_touch_blocks()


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

	# Subtle warm vignette dim so the 3D celebrating podium remains visible on the left!
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.07, 0.22, 0.34)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_podium_root.add_child(dim)

	var pw := clampf(size.x * 0.45, 530.0, 610.0)
	var ph := clampf(size.y * 0.84, 490.0, 600.0)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	var shift_x := clampf(size.x * 0.19, 0.0, 235.0)
	panel.offset_left = -pw * 0.5 + shift_x
	panel.offset_right = pw * 0.5 + shift_x
	panel.offset_top = -ph * 0.5
	panel.offset_bottom = ph * 0.5
	var accent_c: Color = course.get("accent", UiTheme.AQUA)
	var rim_col: Color = RaceUiArt.GOLD_MID if place == 1 else (RaceUiArt.SILVER_MID if place == 2 else (RaceUiArt.BRONZE_MID if place == 3 else accent_c))
	panel.add_theme_stylebox_override("panel", UiTheme.story_box(Color(1.0, 0.98, 0.93), rim_col, 34, 10.0, {
		"border_w": 4, "shadow": 24, "stitch": Color(rim_col.r, rim_col.g, rim_col.b, 0.45),
		"stitch_inset": 11.0, "dots": Color(rim_col.r, rim_col.g, rim_col.b, 0.07), "margin": 22.0}))
	_podium_root.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	# 1. Folded Title Ribbon!
	var title_txt := ""
	var rib_col := UiTheme.CORAL
	if is_cup_final:
		title_txt = "Whisker Cup Champion!" if place == 1 else ("Whisker Cup · %s Place!" % RaceDefs.ordinal(place))
		rib_col = RaceUiArt.GOLD_MID if place == 1 else UiTheme.LAVENDER
	elif is_cup_mid:
		title_txt = "Round %d / 3 · %s!" % [cup_round, RaceDefs.ordinal(place)]
		rib_col = course.get("accent", UiTheme.MINT)
	else:
		match place:
			1:
				title_txt = "1st Place! Gold Medal!"
				rib_col = RaceUiArt.GOLD_MID
			2:
				title_txt = "2nd Place! Silver Medal!"
				rib_col = UiTheme.AQUA
			3:
				title_txt = "3rd Place! Bronze Medal!"
				rib_col = UiTheme.CORAL
			_:
				title_txt = "Awesome Run! %s Place!" % RaceDefs.ordinal(place)
				rib_col = UiTheme.LAVENDER
	var rib := _RibbonCtrl.new()
	rib.text = title_txt
	rib.color = rib_col
	rib.custom_minimum_size = Vector2(pw - 64.0, 62)
	rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(rib)

	# 2. Hero Medal / Trophy + Outfit Reward Showcase Row!
	var hero := _PodiumHero.new()
	hero.medal_tier = medal_tier
	hero.is_cup_final = is_cup_final
	hero.unlocked_item = unlocked_item
	hero.unlocked_badge = unlocked_badge
	hero.first_gold = bool(result.get("first_gold", false))
	hero.custom_minimum_size = Vector2(pw - 64.0, 126 if unlocked_item != "" else 108)
	vb.add_child(hero)

	# 3. Glossy Mini-Leaderboard (Top 4 + Player if 5th-8th).
	var board := _StandingsCtrl.new()
	board.standings = standings
	board.cup_mode = cup_mode
	board.custom_minimum_size = Vector2(pw - 64.0, 132)
	vb.add_child(board)

	# 4. Reward Chips (+Coins, +XP).
	var chips := _RewardChipsCtrl.new()
	chips.coins = coins_won
	chips.xp = xp_won
	chips.custom_minimum_size = Vector2(pw - 64.0, 48)
	vb.add_child(chips)

	# 5. Chunky Action Buttons!
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 18)
	vb.add_child(brow)

	if is_cup_mid:
		_primary_btn = _make_btn("Next Round! (%d/3)" % (cup_round + 1), RaceUiArt.GOLD_MID, 250, 60, "A", func() -> void:
			Sfx.play("click", null, 1.2)
			next_cup_round_requested.emit())
		brow.add_child(_primary_btn)
		brow.add_child(_make_btn("Leave Cup", UiTheme.CORAL, 195, 60, "B", func() -> void:
			Sfx.play("click")
			leave_requested.emit()))
	else:
		var again_txt := "Play Cup Again" if is_cup_final else "Play Again"
		_primary_btn = _make_btn(again_txt, UiTheme.MINT, 230, 60, "A", func() -> void:
			Sfx.play("click", null, 1.2)
			play_again_requested.emit())
		brow.add_child(_primary_btn)
		brow.add_child(_make_btn("Back to Island", UiTheme.CORAL, 230, 60, "B", func() -> void:
			Sfx.play("click")
			leave_requested.emit()))

	# Spring pop entrance!
	panel.modulate.a = 0.0
	panel.scale = Vector2.ONE * 0.86
	(func() -> void:
		if is_instance_valid(panel):
			panel.pivot_offset = panel.size * 0.5).call_deferred()
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if Game.gamepad_mode and _primary_btn:
		_primary_btn.grab_focus.call_deferred()
	_sync_touch_blocks()
	queue_redraw()


func _make_btn(txt: String, col: Color, w: float, h: float, pad_glyph: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(w, h)
	UiTheme.style_button(b, col, {"radius": 24, "depth": 6.0, "font_size": 21})
	b.pressed.connect(cb)
	if pad_glyph != "":
		var bg := _PadBadgeCtrl.new()
		bg.glyph = pad_glyph
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.position = Vector2(w - 22.0, -10.0)
		bg.size = Vector2(30, 30)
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
	if _rank_pop > 0.0:
		_rank_pop = maxf(0.0, _rank_pop - delta * 2.8)
	if _countdown_t > 0.0:
		_countdown_t = maxf(0.0, _countdown_t - delta)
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

	# 1. Top-Left Rank Medallion Pill (+ optional Whisker Cup pill below).
	var rank_fill := RaceUiArt.GOLD_MID if rank == 1 else (RaceUiArt.SILVER_MID if rank == 2 else (RaceUiArt.BRONZE_MID if rank == 3 else Color(0.56, 0.36, 0.86)))
	var rr := Rect2(Vector2(20.0 + _safe.x, 18.0 + _safe.y), Vector2(156.0, 68.0))
	var rc := rr.get_center()
	var pop := 1.0 + sin(_rank_pop * PI) * 0.16 * _rank_pop
	draw_set_transform_matrix(Transform2D(0.0, rc) * Transform2D(0.0, Vector2.ONE * pop, 0.0, Vector2.ZERO) * Transform2D(0.0, -rc))
	UiTheme.draw_story_rect(self, rr, rank_fill, Color.WHITE, 26, 6.0, {"border_w": 3, "shadow": 10})
	RaceUiArt.draw_sticker_text(self, fb, Vector2(rr.position.x + 14.0, rr.position.y + 44.0), RaceDefs.ordinal(rank),
		HORIZONTAL_ALIGNMENT_LEFT, 92.0, 34, Color.WHITE, rank_fill.darkened(0.5), 6)
	RaceUiArt.draw_sticker_text(self, fb, Vector2(rr.position.x + 92.0, rr.position.y + 42.0), "/ 8",
		HORIZONTAL_ALIGNMENT_LEFT, 54.0, 21, Color(1, 1, 1, 0.92), rank_fill.darkened(0.45), 4)
	draw_set_transform_matrix(Transform2D.IDENTITY)

	if cup_mode:
		var cr := Rect2(Vector2(20.0 + _safe.x, 94.0 + _safe.y), Vector2(198.0, 40.0))
		UiTheme.draw_story_rect(self, cr, BANNER_BG, RaceUiArt.GOLD_MID, 18, 4.0, {"border_w": 2, "shadow": 6, "sheen": 0.10})
		RaceUiArt.draw_trophy(self, cr.position + Vector2(22.0, 18.0), 0.42, RaceUiArt.GOLD_MID)
		RaceUiArt.draw_sticker_text(self, fb, cr.position + Vector2(38.0, 25.0), "Cup R%d/3 · %d pts" % [cup_round, cup_total_pts],
			HORIZONTAL_ALIGNMENT_LEFT, 152.0, 16, RaceUiArt.GOLD_LIGHT, Color(0.10, 0.06, 0.20), 4)

	# 2. Top-Center Broadcast Banner (mode-specific!).
	var bw := clampf(size.x * 0.44, 420.0, 520.0)
	var bh := 88.0
	var top_r := Rect2(Vector2((size.x - bw) * 0.5, 16.0 + _safe.y), Vector2(bw, bh))
	UiTheme.draw_story_rect(self, top_r, BANNER_BG, accent, 28, 6.0, {
		"border_w": 3, "shadow": 12, "sheen": 0.12,
		"stitch": Color(accent.r, accent.g, accent.b, 0.48), "stitch_inset": 8.0})

	var fmt := int(course.get("format", RaceDefs.Format.RUN))
	var title := str(course.get("event_title", "Paw Prix"))
	RaceUiArt.draw_sticker_text(self, fb, Vector2(top_r.position.x + 18.0, top_r.position.y + 34.0), title,
		HORIZONTAL_ALIGNMENT_LEFT, bw - 140.0, 22, Color.WHITE, Color(0.10, 0.06, 0.20), 5)

	# Timer chip on top-right of banner.
	var t_val := elapsed if fmt == RaceDefs.Format.RUN else maxf(0.0, time_left)
	var t_txt := "%d:%04.1f" % [int(t_val) / 60, fmod(t_val, 60.0)]
	var tr := Rect2(Vector2(top_r.end.x - 114.0, top_r.position.y + 11.0), Vector2(96.0, 30.0))
	UiTheme.draw_glass_rect(self, tr, Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.42), 14, 0, 1)
	draw_string(fb, tr.position + Vector2(0, 21.0), t_txt, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 17, RaceUiArt.GOLD_LIGHT)

	match fmt:
		RaceDefs.Format.RUN:
			_draw_run_track(top_r, accent)
		RaceDefs.Format.POINTS:
			_draw_points_bar(top_r, fb)
		RaceDefs.Format.SURVIVAL:
			if course_id == "wizards_tower":
				_draw_hex_layers(top_r, fb)
			else:
				_draw_showdown_bar(top_r, fb)

	# 3. Dramatic Bursting Countdown ("3 - 2 - 1 - GO!").
	if _countdown_t > 0.0:
		var enter := clampf((_countdown_len - _countdown_t) / 0.22, 0.0, 1.0)
		var leave := clampf(_countdown_t / 0.16, 0.0, 1.0)
		var sc := lerpf(0.45, 1.08, UiTheme.ease_out_back(enter)) * leave
		var cc := Vector2(size.x * 0.5, size.y * 0.42)
		draw_set_transform_matrix(Transform2D(0.0, cc) * Transform2D(0.0, Vector2.ONE * sc, 0.0, Vector2.ZERO) * Transform2D(0.0, -cc))
		# Starburst disc!
		for i in 12:
			var a := TAU * float(i) / 12.0 + _pulse_t * 2.0
			var d := Vector2(cos(a), sin(a))
			draw_line(cc + d * 42.0, cc + d * 94.0, Color(_countdown_col.r, _countdown_col.g, _countdown_col.b, 0.55), 8.0, true)
		UiTheme.draw_gloss_circle(self, cc, 68.0, _countdown_col, Color.WHITE, false, 0.7, 8.0)
		var fs := 64 if _countdown_text.length() <= 1 else 46
		RaceUiArt.draw_sticker_text(self, fb, cc + Vector2(-70.0, float(fs) * 0.36), _countdown_text,
			HORIZONTAL_ALIGNMENT_CENTER, 140.0, fs, Color.WHITE, _countdown_col.darkened(0.52), 9)
		draw_set_transform_matrix(Transform2D.IDENTITY)

	# 4. Playful Flash Sticker ("CHECKPOINT! ★", "+5 GOLD RING!", "BOING!").
	if _flash_t > 0.0 and _countdown_t <= 0.0:
		var enter := clampf((_flash_len - _flash_t) / 0.20, 0.0, 1.0)
		var leave := clampf(_flash_t / 0.18, 0.0, 1.0)
		var pop_f := lerpf(0.70, 1.0, UiTheme.ease_out_back(enter)) * leave
		var fw := maxf(260.0, fb.get_string_size(_flash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 68.0)
		var fc := Vector2(size.x * 0.5, 148.0 + _safe.y)
		draw_set_transform_matrix(Transform2D(0.0, fc) * Transform2D(0.0, Vector2.ONE * pop_f, 0.0, Vector2.ZERO) * Transform2D(0.0, -fc))
		var fr := Rect2(fc - Vector2(fw * 0.5, 27.0), Vector2(fw, 54.0))
		UiTheme.draw_story_rect(self, fr, _flash_col, Color.WHITE, 26, 5.0, {"shadow": 10})
		RaceUiArt.draw_sticker_text(self, fb, Vector2(fr.position.x, fr.position.y + 34.0), _flash_text,
			HORIZONTAL_ALIGNMENT_CENTER, fw, 24, Color.WHITE, _flash_col.darkened(0.5), 6)
		draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_run_track(r: Rect2, accent: Color) -> void:
	var bar := Rect2(Vector2(r.position.x + 22.0, r.position.y + 52.0), Vector2(r.size.x - 62.0, 18.0))
	UiTheme.draw_glass_rect(self, bar, Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.45), 9, 0, 1)
	var fw := bar.size.x * clampf(progress, 0.0, 1.0)
	if fw > 4.0:
		UiTheme.draw_glass_rect(self, Rect2(bar.position + Vector2(1, 1), Vector2(fw - 2.0, bar.size.y - 2.0)), accent, Color(0, 0, 0, 0), 8, 0, 0)
	# Zone checkpoint dividers.
	for k in range(1, 4):
		var zx := bar.position.x + bar.size.x * (float(k) / 4.0)
		draw_line(Vector2(zx, bar.position.y + 2), Vector2(zx, bar.end.y - 2), Color(1, 1, 1, 0.40), 2.0, true)
	# Rival dots!
	for rd in rival_dots:
		var rx := bar.position.x + bar.size.x * clampf(float(rd.prog), 0.0, 1.0)
		draw_circle(Vector2(rx, bar.get_center().y), 5.5, rd.col as Color)
		draw_arc(Vector2(rx, bar.get_center().y), 5.5, 0.0, TAU, 12, Color.WHITE, 1.5, true)
	# Player cat-head marker!
	var px := bar.position.x + bar.size.x * clampf(progress, 0.0, 1.0)
	RaceUiArt.draw_cat_dot(self, Vector2(px, bar.get_center().y), 9.5, UiTheme.CORAL, true)
	# Checkered finish flag at right end!
	var fc := Vector2(bar.end.x + 18.0, bar.get_center().y)
	draw_line(fc + Vector2(-7, -12), fc + Vector2(-7, 12), Color.WHITE, 2.5, true)
	for k in 3:
		for j in 2:
			var col := Color(0.16, 0.14, 0.24) if (k + j) % 2 == 0 else Color.WHITE
			draw_rect(Rect2(fc + Vector2(-5 + k * 5.0, -12 + j * 5.0), Vector2(5, 5)), col)


func _draw_points_bar(r: Rect2, fb: Font) -> void:
	var bar := Rect2(Vector2(r.position.x + 22.0, r.position.y + 52.0), Vector2(r.size.x - 134.0, 20.0))
	UiTheme.draw_glass_rect(self, bar, Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.45), 10, 0, 1)
	var frac := clampf(float(score) / maxf(float(target_points), 1.0), 0.0, 1.0)
	if bar.size.x * frac > 4.0:
		UiTheme.draw_glass_rect(self, Rect2(bar.position + Vector2(1, 1), Vector2(bar.size.x * frac - 2.0, bar.size.y - 2.0)), RaceUiArt.GOLD_MID, Color(0, 0, 0, 0), 9, 0, 0)
	RaceUiArt.draw_sticker_text(self, fb, Vector2(bar.end.x + 12.0, r.position.y + 68.0), "%d / %d PTS" % [score, target_points],
		HORIZONTAL_ALIGNMENT_LEFT, 102.0, 19, RaceUiArt.GOLD_LIGHT, Color(0.10, 0.06, 0.20), 4)


func _draw_hex_layers(r: Rect2, fb: Font) -> void:
	var x0 := r.position.x + 24.0
	var cy := r.position.y + 60.0
	for i in 5:
		var c := Vector2(x0 + 18.0 + float(i) * 34.0, cy)
		var col: Color = RaceObstacles.RaceTileGrid.HEX_LAYER_COLORS[i]
		var active_l := (i + 1) == current_layer
		var rad := 13.5 if active_l else 10.0
		var pts := PackedVector2Array()
		for k in 6:
			var a := TAU * float(k) / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(pts, col if active_l else col.darkened(0.45))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE if active_l else Color(1, 1, 1, 0.35), 2.4 if active_l else 1.4, true)
	RaceUiArt.draw_sticker_text(self, fb, Vector2(x0 + 195.0, cy + 7.0), "Layer %d/5  ·  %d Cats Left" % [current_layer, survivors],
		HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 220.0, 17, Color.WHITE, Color(0.10, 0.06, 0.20), 4)


func _draw_showdown_bar(r: Rect2, fb: Font) -> void:
	var bar := Rect2(Vector2(r.position.x + 22.0, r.position.y + 52.0), Vector2(r.size.x - 160.0, 18.0))
	UiTheme.draw_glass_rect(self, bar, Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.45), 9, 0, 1)
	var frac := clampf(elapsed / maxf(duration, 1.0), 0.0, 1.0)
	if bar.size.x * frac > 4.0:
		UiTheme.draw_glass_rect(self, Rect2(bar.position + Vector2(1, 1), Vector2(bar.size.x * frac - 2.0, bar.size.y - 2.0)), Color(0.98, 0.50, 0.78), Color(0, 0, 0, 0), 8, 0, 0)
	RaceUiArt.draw_sticker_text(self, fb, Vector2(bar.end.x + 12.0, r.position.y + 68.0), "%d / 8 Cats" % survivors,
		HORIZONTAL_ALIGNMENT_LEFT, 128.0, 18, Color(1.0, 0.92, 0.98), Color(0.10, 0.06, 0.20), 4)


# ---------------------------------------------------------------------------
# Podium Card Custom Storybook Controls
# ---------------------------------------------------------------------------

class _RibbonCtrl extends Control:
	var text := ""
	var color := UiTheme.CORAL

	func _draw() -> void:
		UiTheme.draw_ribbon(self, Rect2(Vector2(30, 4), Vector2(size.x - 60, size.y - 16)), text, color, 25)


class _PodiumHero extends Control:
	var medal_tier := 1
	var is_cup_final := false
	var unlocked_item := ""
	var unlocked_badge := ""
	var first_gold := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var fb := UiTheme.font_bold()
		var fr := UiTheme.font_regular()
		var cy := size.y * 0.5
		if unlocked_item != "":
			# Split: Left Medal/Trophy + Right Unlocked Outfit & Badge Showcase!
			var mc := Vector2(size.x * 0.22, cy - 4.0)
			if is_cup_final:
				RaceUiArt.draw_trophy(self, mc, 1.45, RaceUiArt.GOLD_MID)
			else:
				RaceUiArt.draw_medal(self, mc, 40.0, medal_tier, _t)
			var box := Rect2(Vector2(size.x * 0.39, 4.0), Vector2(size.x * 0.59, size.y - 8.0))
			UiTheme.draw_story_rect(self, box, Color(1.0, 0.94, 0.76), RaceUiArt.GOLD_MID, 22, 5.0, {"border_w": 3, "shadow": 6})
			var oc := Vector2(box.position.x + 54.0, box.get_center().y - 2.0)
			RaceUiArt.draw_outfit_medallion(self, oc, 38.0, unlocked_item, _t, false)
			var item := OutfitCatalog.get_item(unlocked_item)
			var tx := box.position.x + 104.0
			var tw := box.size.x - 114.0
			draw_string(fb, Vector2(tx, box.position.y + 30.0), "NEW REWARD UNLOCKED!", HORIZONTAL_ALIGNMENT_LEFT, tw, 14, UiTheme.CORAL.darkened(0.15))
			draw_string(fb, Vector2(tx, box.position.y + 58.0), str(item.get("name", unlocked_item)), HORIZONTAL_ALIGNMENT_LEFT, tw, 20, UiTheme.INK)
			if unlocked_badge != "":
				draw_string(fr, Vector2(tx, box.position.y + 84.0), "Badge: %s" % unlocked_badge, HORIZONTAL_ALIGNMENT_LEFT, tw, 15, Color(0.42, 0.30, 0.54))
		else:
			var mc := Vector2(size.x * 0.5, cy - 6.0)
			for i in 10:
				var a := TAU * float(i) / 10.0 + _t * 0.6
				var d := Vector2(cos(a), sin(a))
				draw_line(mc + d * 24.0, mc + d * 56.0, Color(1.0, 0.84, 0.28, 0.26), 5.0, true)
			if is_cup_final:
				RaceUiArt.draw_trophy(self, mc, 1.55, RaceUiArt.GOLD_MID)
			elif medal_tier > 0:
				RaceUiArt.draw_medal(self, mc, 42.0, medal_tier, _t)
			else:
				RaceUiArt.draw_star5(self, mc, 36.0, RaceUiArt.GOLD_MID)
			if first_gold:
				RaceUiArt.draw_crown(self, mc + Vector2(68.0, -24.0), 0.72, true)
				draw_string(fb, Vector2(mc.x + 92.0, mc.y - 16.0), "Arch Crown Lit!", HORIZONTAL_ALIGNMENT_LEFT, 160.0, 16, RaceUiArt.GOLD_DEEP)


class _StandingsCtrl extends Control:
	var standings: Array = []
	var cup_mode := false

	func _draw() -> void:
		var fb := UiTheme.font_bold()
		var shown: Array = []
		for i in mini(standings.size(), 4):
			shown.append(standings[i])
		# Always include the player row if she placed 5th-8th!
		var has_player := false
		for s in shown:
			if bool(s.get("is_player", false)):
				has_player = true
		if not has_player:
			for s in standings:
				if bool(s.get("is_player", false)):
					if shown.size() >= 4:
						shown[3] = s
					else:
						shown.append(s)
					break

		var cols := 2
		var gap := 10.0
		var cw := (size.x - gap) * 0.5
		var ch := 56.0
		for i in shown.size():
			var s: Dictionary = shown[i]
			var row := i / cols
			var col := i % cols
			var r := Rect2(Vector2(float(col) * (cw + gap), float(row) * (ch + 10.0)), Vector2(cw, ch))
			var is_p := bool(s.get("is_player", false))
			var bg := Color(1.0, 0.92, 0.62) if is_p else Color(0.95, 0.93, 0.98)
			var bd := RaceUiArt.GOLD_MID if is_p else Color(0.84, 0.80, 0.92)
			UiTheme.draw_story_rect(self, r, bg, bd, 18, 4.0, {"shadow": 4, "border_w": 2})
			var rk := int(s.get("rank", i + 1))
			RaceUiArt.draw_cat_dot(self, Vector2(r.position.x + 28.0, r.position.y + 26.0), 11.0, s.get("dot", UiTheme.CORAL), is_p)
			draw_string(fb, Vector2(r.position.x + 48.0, r.position.y + 33.0), "%s  %s" % [RaceDefs.ordinal(rk), str(s.get("name", "Cat"))],
				HORIZONTAL_ALIGNMENT_LEFT, cw - 122.0, 17, UiTheme.INK)
			var val_txt := str(s.get("detail", ""))
			draw_string(fb, Vector2(r.end.x - 86.0, r.position.y + 33.0), val_txt,
				HORIZONTAL_ALIGNMENT_RIGHT, 74.0, 16, Color(0.38, 0.26, 0.54))


class _RewardChipsCtrl extends Control:
	var coins := 0
	var xp := 0

	func _draw() -> void:
		var fb := UiTheme.font_bold()
		var items := [["+%d Fish Coins" % coins, Color(1.0, 0.86, 0.42)], ["+%d XP" % xp, Color(0.62, 0.86, 1.0)]]
		var total := 0.0
		var widths: Array[float] = []
		for it in items:
			var w := fb.get_string_size(str(it[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 68.0
			widths.append(w)
			total += w
		total += 16.0
		var x := (size.x - total) * 0.5
		for i in items.size():
			var r := Rect2(Vector2(x, 2), Vector2(widths[i], size.y - 4))
			UiTheme.draw_story_rect(self, r, items[i][1] as Color, Color.WHITE, 20, 4.0, {"shadow": 5, "border_w": 2})
			var ic := r.position + Vector2(24.0, (r.size.y - 4.0) * 0.5)
			if i == 0:
				var body := PackedVector2Array()
				for k in 14:
					var a := TAU * float(k) / 14.0
					body.append(ic + Vector2(cos(a) * 11.0, sin(a) * 7.5))
				draw_colored_polygon(body, Color(0.98, 0.60, 0.14))
			else:
				RaceUiArt.draw_star5(self, ic, 11.5, Color(1.0, 0.98, 0.86))
			draw_string(fb, Vector2(r.position.x + 44.0, r.position.y + (r.size.y - 4.0) * 0.5 + 7.0), str(items[i][0]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiTheme.INK)
			x += widths[i] + 16.0


class _PadBadgeCtrl extends Control:
	var glyph := "A"

	func _draw() -> void:
		UiTheme.draw_pad_badge(self, size * 0.5, glyph, 14.0)
