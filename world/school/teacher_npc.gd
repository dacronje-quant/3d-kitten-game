@tool
class_name TeacherNpc
extends Interactable
## Miss Whiskers — the friendly Teacher Cat NPC inside the Cat School.
## Walking up shows a paw bubble + Book icon; tapping opens a Storybook Glass
## Class Picker with 3 illustrated school mini-games that warp you to the
## floating Sky Schoolyard Arena!

const CLASSES := [
	{
		"id": "stop_go",
		"title": "Stop / Go!",
		"sub": "Red Light, Green Light\nFreeze when Teacher looks!",
		"accent": UiTheme.MINT,
		"star_flag": "school_star_stop_go",
	},
	{
		"id": "copy_teacher",
		"title": "Copy Teacher!",
		"sub": "Simon Says Emote Class\nMatch Miss Whiskers' moves!",
		"accent": UiTheme.LAVENDER,
		"star_flag": "school_star_copy_teacher",
	},
	{
		"id": "color_dash",
		"title": "Color Dash!",
		"sub": "Chalkboard Tile Match\nRun to the matching color!",
		"accent": UiTheme.AQUA,
		"star_flag": "school_star_color_dash",
	},
]

var school: Node3D
var kitten: Kitten
var _tag: Label3D
var _hearts: CPUParticles3D
var _player: KittenPlayer
var _reply := -1.0
var _wave_t := 0.0

var _layer: CanvasLayer
var root_ctrl: Control
var _panel: PanelContainer
var _class_buttons: Array[Button] = []


func _init() -> void:
	icon = Icon.BOOK
	active_icon = Icon.BOOK
	prompt_label = "Cat School"
	is_menu = true
	zone_radius = 2.5
	prompt_height = 2.15


func _ready() -> void:
	super()
	kitten = Kitten.new()
	var br := load("res://kittens/breeds/birman.tres") as KittenBreed
	kitten.breed = br if br else KittenBreed.random()
	kitten.fur_quality = 1 if (OS.has_feature("mobile") or Engine.is_editor_hint()) else 2
	kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 1.18
	kitten.anim = Kitten.Anim.IDLE
	add_child(kitten, false, Node.INTERNAL_MODE_BACK)
	OutfitBuilder.dress(kitten, {
		"hat": "beret_cherry",
		"face": "round_glasses_golden",
		"neck": "bow_tie_cherry",
	})

	_tag = Label3D.new()
	_tag.text = "Miss Whiskers"
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.font_size = 44
	_tag.outline_size = 12
	_tag.modulate = Color(1.0, 0.96, 0.80)
	_tag.outline_modulate = Color(0.32, 0.20, 0.42)
	_tag.pixel_size = 0.0058
	_tag.position = Vector3(0, 1.68, 0)
	add_child(_tag, false, Node.INTERNAL_MODE_BACK)

	if Engine.is_editor_hint():
		return
	_hearts = Seat.make_hearts()
	add_child(_hearts, false, Node.INTERNAL_MODE_BACK)
	_find_player.call_deferred()


func _find_player() -> void:
	if _player or not is_inside_tree():
		return
	_player = get_tree().get_first_node_in_group("player") as KittenPlayer
	if _player and not _player.meowed.is_connected(_on_player_meow):
		_player.meowed.connect(_on_player_meow)


func _on_player_meow() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if global_position.distance_to(_player.global_position) < 9.0:
		_reply = 0.38
		_wave_t = 1.6


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _wave_t > 0.0:
		_wave_t = maxf(0.0, _wave_t - delta)
		kitten.anim = Kitten.Anim.WAVE
	elif rider != null:
		kitten.anim = Kitten.Anim.WAVE
	else:
		kitten.anim = Kitten.Anim.IDLE
	if _player and is_instance_valid(_player):
		var d := global_position.distance_to(_player.global_position)
		if d < 6.5:
			kitten.look_at_point(_player.global_position + Vector3.UP * 0.7)
		else:
			kitten.clear_look()
	if _reply > 0.0:
		_reply -= delta
		if _reply <= 0.0:
			kitten.meow()
			Sfx.play("meow", global_position + Vector3.UP, 1.05, -3.0)
			if _hearts:
				_hearts.global_position = global_position + Vector3.UP * 1.4
				_hearts.one_shot = true
				_hearts.restart()
				_hearts.emitting = true


func begin(p: KittenPlayer) -> void:
	_wave_t = 2.0
	if kitten:
		kitten.meow()
	if school and school.has_method("ring_bell"):
		school.ring_bell()
	Sfx.play("school_bell", global_position, 1.0, -3.0)
	_layer = CanvasLayer.new()
	_layer.layer = 5
	get_tree().current_scene.add_child(_layer)
	_build_picker_ui(p)
	if p.controls:
		p.controls.block_rect = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)


func drive(p: KittenPlayer, _delta: float) -> void:
	p.kitten.anim = Kitten.Anim.SIT


## Pad A (jump) picks the class card that has focus.
func on_jump(_p: KittenPlayer) -> void:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if f is Button and _class_buttons.has(f):
		(f as Button).pressed.emit()


func on_action(p: KittenPlayer) -> void:
	Sfx.play("click")
	p.end_activity()


func on_cancel(p: KittenPlayer) -> void:
	Sfx.play("click")
	p.end_activity()


func finish(p: KittenPlayer) -> void:
	if p.controls:
		p.controls.block_rect = Rect2()
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.disconnect(_fit_root)
	if _layer and is_instance_valid(_layer):
		UiTheme.dismiss(_layer, root_ctrl)
	_layer = null
	root_ctrl = null
	_panel = null
	_class_buttons.clear()


func _exit_tree() -> void:
	super()
	if _player and is_instance_valid(_player) and _player.meowed.is_connected(_on_player_meow):
		_player.meowed.disconnect(_on_player_meow)
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.disconnect(_fit_root)
	if _layer and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null
	root_ctrl = null
	_panel = null
	_class_buttons.clear()


func _fit_root() -> void:
	if root_ctrl and is_instance_valid(root_ctrl):
		root_ctrl.position = Vector2.ZERO
		root_ctrl.size = get_viewport().get_visible_rect().size


func launch_game(p: KittenPlayer, game_id: String) -> void:
	if p == null:
		return
	if p.activity == self:
		p.end_activity()
	SchoolArena.enter(p, school, game_id)


func _stars_earned() -> int:
	var n := 0
	for c in CLASSES:
		if Game.has_flag(str(c.star_flag)):
			n += 1
	return n


func _build_picker_ui(p: KittenPlayer) -> void:
	_class_buttons.clear()
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(root_ctrl)
	_fit_root()
	if not get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.connect(_fit_root)

	var bg_dim := ColorRect.new()
	bg_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_dim.color = Color(0.10, 0.08, 0.22, 0.50)
	bg_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(bg_dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(880, 500)
	# Cream storybook page: chunky coral lip, felt stitching and faint polka dots.
	var sb := UiTheme.story_box(Color(1.0, 0.97, 0.93), UiTheme.CORAL, 34, 10.0, {
		"border_w": 4, "shadow": 22, "stitch": Color(0.96, 0.48, 0.54, 0.45), "stitch_inset": 11.0,
		"dots": Color(0.96, 0.48, 0.54, 0.07), "margin": 26.0})
	_panel.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(_panel)

	var fr := UiTheme.font_regular()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)

	# Header: star count, title ribbon, Done.
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	vbox.add_child(hdr)

	var star_pill := _StarPill.new()
	star_pill.stars = _stars_earned()
	star_pill.custom_minimum_size = Vector2(150, 58)
	star_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(star_pill)

	var ribbon := _Ribbon.new()
	ribbon.text = "Miss Whiskers' Cat School"
	ribbon.color = UiTheme.CORAL
	ribbon.custom_minimum_size = Vector2(420, 66)
	ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(ribbon)

	var close_btn := Button.new()
	close_btn.text = "Done"
	close_btn.custom_minimum_size = Vector2(124, 58)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(close_btn, UiTheme.CORAL, {"radius": 22, "depth": 6.0, "font_size": 22})
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		p.end_activity())
	hdr.add_child(close_btn)

	var sub_hdr := Label.new()
	sub_hdr.text = "Pick a class and warp up to the Sky Schoolyard!"
	sub_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_hdr.add_theme_font_override("font", fr)
	sub_hdr.add_theme_font_size_override("font_size", 20)
	sub_hdr.add_theme_color_override("font_color", Color(0.42, 0.32, 0.50))
	vbox.add_child(sub_hdr)

	# 3 big illustrated class cards side-by-side.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(row)

	for c in CLASSES:
		var cid: String = str(c.id)
		var accent: Color = c.accent
		var mastered := Game.has_flag(str(c.star_flag))
		var b := Button.new()
		b.name = "Class_" + cid
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(250, 318)
		b.text = ""
		var card_fill := accent.lerp(Color.WHITE, 0.80)
		var rim := UiTheme.GOLD if mastered else accent
		var opts := {"border_w": 4, "shadow": 12, "stitch": Color(accent.darkened(0.1), 0.40), "stitch_inset": 9.0, "margin": 12.0}
		b.add_theme_stylebox_override("normal", UiTheme.story_box(card_fill, rim, 28, 10.0, opts))
		var hov := opts.duplicate()
		hov.glow = Color(accent.r, accent.g, accent.b, 0.42)
		b.add_theme_stylebox_override("hover", UiTheme.story_box(accent.lerp(Color.WHITE, 0.70), UiTheme.GOLD, 28, 10.0, hov))
		var prs := opts.duplicate()
		prs.pressed = true
		b.add_theme_stylebox_override("pressed", UiTheme.story_box(accent.lerp(Color.WHITE, 0.66), UiTheme.GOLD, 28, 10.0, prs))
		b.add_theme_stylebox_override("hover_pressed", UiTheme.story_box(accent.lerp(Color.WHITE, 0.66), UiTheme.GOLD, 28, 10.0, prs))
		b.add_theme_stylebox_override("focus", UiTheme.story_box(card_fill, UiTheme.GOLD, 28, 10.0, {"ring_only": true}))
		b.pressed.connect(func() -> void:
			Sfx.play("click", null, 1.2)
			launch_game(p, cid))
		b.button_down.connect(func() -> void: _squash(b, 0.96))
		b.button_up.connect(func() -> void: _squash(b, 1.0))
		b.focus_entered.connect(func() -> void:
			Sfx.play("click", null, 1.5, -10.0)
			_squash(b, 1.03))
		b.focus_exited.connect(func() -> void: _squash(b, 1.0))

		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 16
		cv.offset_right = -16
		cv.offset_top = 14
		cv.offset_bottom = -22
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 6)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cv)

		var ic := _ClassIcon.new()
		ic.kind = cid
		ic.accent = accent
		ic.mastered = mastered
		ic.custom_minimum_size = Vector2(150, 132)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ic)

		var tl := Label.new()
		tl.text = str(c.title)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.add_theme_font_override("font", UiTheme.font_bold())
		tl.add_theme_font_size_override("font_size", 27)
		tl.add_theme_color_override("font_color", accent.darkened(0.45))
		tl.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.9))
		tl.add_theme_constant_override("outline_size", 8)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(tl)

		var dl := Label.new()
		dl.text = str(c.sub)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.add_theme_font_override("font", fr)
		dl.add_theme_font_size_override("font_size", 16)
		dl.add_theme_color_override("font_color", Color(0.36, 0.28, 0.44))
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(dl)

		var go := _PlayPill.new()
		go.text = "PLAY AGAIN" if mastered else "PLAY!"
		go.color = UiTheme.GOLD if mastered else accent
		go.custom_minimum_size = Vector2(176, 50)
		go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		go.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(go)

		row.add_child(b)
		_class_buttons.append(b)

	# Gamepad hint strip (only with a controller).
	var hint := _PadHints.new()
	hint.custom_minimum_size = Vector2(0, 34)
	hint.visible = Game.gamepad_mode
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hint)

	# Spring the page in, then pop the cards one after another.
	_panel.modulate.a = 0.0
	_panel.scale = Vector2.ONE * 0.9
	(func() -> void:
		if _panel and is_instance_valid(_panel):
			_panel.pivot_offset = _panel.size * 0.5).call_deferred()
	var tw := _panel.create_tween().set_parallel(true)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _class_buttons.size():
		var cb := _class_buttons[i]
		cb.modulate.a = 0.0
		var ctw := cb.create_tween()
		ctw.tween_interval(0.08 + 0.07 * i)
		ctw.tween_property(cb, "modulate:a", 1.0, 0.16)
	# With a controller, start on the first class still to master.
	if Game.gamepad_mode and not _class_buttons.is_empty():
		var first := _class_buttons[0]
		for i in CLASSES.size():
			if not Game.has_flag(str(CLASSES[i].star_flag)):
				first = _class_buttons[i]
				break
		first.grab_focus.call_deferred()


func _squash(b: Control, to: float) -> void:
	if b == null or not is_instance_valid(b):
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2.ONE * to, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Title ribbon across the top of the page.
class _Ribbon extends Control:
	var text := ""
	var color := UiTheme.CORAL

	func _draw() -> void:
		var r := Rect2(Vector2(34, 4), Vector2(size.x - 68, size.y - 18))
		UiTheme.draw_ribbon(self, r, text, color, 28)


## "★ 2 / 3" gold sticker.
class _StarPill extends Control:
	var stars := 0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size - Vector2(0, 4))
		UiTheme.draw_story_rect(self, r, Color(1.0, 0.92, 0.62), UiTheme.GOLD, 24, 5.0, {"shadow": 6})
		var sc := Vector2(32, r.size.y * 0.5 - 2)
		var pts := PackedVector2Array()
		for i in 10:
			var a := TAU * i / 10.0 - PI * 0.5
			pts.append(sc + Vector2(cos(a), sin(a)) * (15.0 if i % 2 == 0 else 6.8))
		draw_colored_polygon(pts, Color(0.98, 0.66, 0.10))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 1, 1, 0.9), 2.0, true)
		draw_string(UiTheme.font_bold(), Vector2(52, r.size.y * 0.5 + 6), "%d / 3" % stars, HORIZONTAL_ALIGNMENT_LEFT, size.x - 56, 22, Color(0.46, 0.28, 0.04))


## The "PLAY!" button-look pill at the bottom of each class card.
class _PlayPill extends Control:
	var text := "PLAY!"
	var color := UiTheme.MINT

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		UiTheme.draw_story_rect(self, r, color, Color.WHITE, 22, 5.0, {"shadow": 5, "border_w": 3})
		var fb := UiTheme.font_bold()
		var ty := (r.size.y - 5.0) * 0.5 + 8.0
		# Little play triangle before the word.
		var tw := fb.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		var x0 := (r.size.x - tw - 22.0) * 0.5
		var tri_c := Vector2(x0 + 7.0, (r.size.y - 5.0) * 0.5)
		draw_colored_polygon(PackedVector2Array([tri_c + Vector2(-6, -8), tri_c + Vector2(8, 0), tri_c + Vector2(-6, 8)]), Color.WHITE)
		draw_string_outline(fb, Vector2(x0 + 22.0, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 6, Color(color.darkened(0.45), 0.85))
		draw_string(fb, Vector2(x0 + 22.0, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)


## "Ⓐ Pick  ·  ◀▶ Choose  ·  Ⓑ Close" with real button badges.
class _PadHints extends Control:
	func _draw() -> void:
		var fb := UiTheme.font_bold()
		var items := [["left", "right", "Choose"], ["A", "", "Pick"], ["B", "", "Close"]]
		var widths: Array[float] = []
		var total := 0.0
		for it in items:
			var w := (60.0 if it[1] != "" else 32.0) + fb.get_string_size(str(it[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 30.0
			widths.append(w)
			total += w
		var x := (size.x - total) * 0.5
		var cy := size.y * 0.5
		for i in items.size():
			var it: Array = items[i]
			UiTheme.draw_pad_badge(self, Vector2(x + 14.0, cy), str(it[0]), 13.0)
			var tx := x + 34.0
			if it[1] != "":
				UiTheme.draw_pad_badge(self, Vector2(x + 44.0, cy), str(it[1]), 13.0)
				tx = x + 64.0
			draw_string(fb, Vector2(tx, cy + 6.0), str(it[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.40, 0.30, 0.50))
			x += widths[i]


class _ClassIcon extends Control:
	var kind := "stop_go"
	var accent := UiTheme.MINT
	var mastered := false

	func _draw() -> void:
		var c := size * 0.5
		# Soft halo disc behind every illustration.
		draw_circle(c + Vector2(0, 6), 60.0, Color(accent.r, accent.g, accent.b, 0.18))
		draw_circle(c + Vector2(0, 4), 54.0, Color(1, 1, 1, 0.55))
		match kind:
			"stop_go":
				# Chunky traffic light: housing with lip, glowing lamps with shine.
				var hr := Rect2(c + Vector2(-27, -56), Vector2(54, 108))
				UiTheme.draw_story_rect(self, hr, Color(0.26, 0.28, 0.40), Color(1, 1, 1, 0.85), 18, 6.0, {"shadow": 6})
				var lamps := [Color(0.98, 0.28, 0.32), Color(1.0, 0.82, 0.22), Color(0.26, 0.90, 0.48)]
				for i in 3:
					var lc := c + Vector2(0, -32 + i * 30)
					draw_circle(lc, 16.0, Color(lamps[i].r, lamps[i].g, lamps[i].b, 0.35))
					draw_circle(lc, 12.5, lamps[i])
					draw_circle(lc + Vector2(-4, -4), 4.0, Color(1, 1, 1, 0.7))
			"copy_teacher":
				# Smiling teacher cat with a red beret and a music note.
				var col := Color(0.96, 0.92, 0.98)
				var ink := Color(0.40, 0.30, 0.56)
				for sx: float in [-1.0, 1.0]:
					draw_colored_polygon(PackedVector2Array([c + Vector2(sx * 36, -4), c + Vector2(sx * 28, -42), c + Vector2(sx * 8, -24)]), col)
					draw_colored_polygon(PackedVector2Array([c + Vector2(sx * 30, -10), c + Vector2(sx * 26, -32), c + Vector2(sx * 14, -22)]), Color(1.0, 0.72, 0.80))
				draw_circle(c + Vector2(0, 10), 40.0, ink)
				draw_circle(c + Vector2(0, 8), 38.0, col)
				# Beret.
				draw_colored_polygon(PackedVector2Array([c + Vector2(-30, -22), c + Vector2(-8, -40), c + Vector2(26, -34), c + Vector2(30, -20)]), Color(0.90, 0.24, 0.32))
				draw_circle(c + Vector2(4, -40), 4.5, Color(0.90, 0.24, 0.32))
				# Glasses, eyes, smile, blush.
				for sx: float in [-1.0, 1.0]:
					draw_arc(c + Vector2(sx * 14, 4), 10.0, 0.0, TAU, 18, Color(0.88, 0.66, 0.18), 3.0, true)
					draw_circle(c + Vector2(sx * 14, 4), 4.0, ink)
					draw_circle(c + Vector2(sx * 24, 20), 6.0, Color(1.0, 0.60, 0.68, 0.6))
				draw_line(c + Vector2(-4, 4), c + Vector2(4, 4), Color(0.88, 0.66, 0.18), 2.5, true)
				draw_arc(c + Vector2(-5, 20), 5.0, 0.2, PI - 0.2, 8, ink, 2.6, true)
				draw_arc(c + Vector2(5, 20), 5.0, 0.2, PI - 0.2, 8, ink, 2.6, true)
				# Music note sparkle.
				var nc := c + Vector2(48, -30)
				draw_circle(nc + Vector2(0, 14), 7.0, accent.darkened(0.2))
				draw_line(nc + Vector2(6, 14), nc + Vector2(6, -8), accent.darkened(0.2), 3.5, true)
				draw_line(nc + Vector2(6, -8), nc + Vector2(16, -2), accent.darkened(0.2), 4.5, true)
			_:
				# 4 glossy playground tiles (Red, Blue, Yellow, Green) with a little paw.
				var cols := [Color(0.95, 0.34, 0.40), Color(0.30, 0.66, 0.98), Color(1.0, 0.80, 0.22), Color(0.32, 0.82, 0.50)]
				for i in 4:
					var ox := -40.0 if (i % 2 == 0) else 4.0
					var oy := -42.0 if (i < 2) else 2.0
					UiTheme.draw_story_rect(self, Rect2(c + Vector2(ox, oy), Vector2(36, 38)), cols[i], Color.WHITE, 10, 4.0, {"shadow": 4, "border_w": 2})
				var pc := c + Vector2(22, 22)
				draw_circle(pc + Vector2(0, 4), 8.0, Color.WHITE)
				for k in 3:
					var a := lerpf(-2.3, -0.84, k / 2.0)
					draw_circle(pc + Vector2(cos(a), sin(a)) * 11.0, 4.0, Color.WHITE)
		if mastered:
			var sc := c + Vector2(52, -46)
			draw_circle(sc + Vector2(0, 3), 19.0, Color(0.70, 0.46, 0.06))
			draw_circle(sc, 19.0, UiTheme.GOLD)
			draw_arc(sc, 19.0, 0.0, TAU, 20, Color.WHITE, 2.5, true)
			var pts := PackedVector2Array()
			for i in 10:
				var a := TAU * i / 10.0 - PI * 0.5
				pts.append(sc + Vector2(cos(a), sin(a)) * (12.0 if i % 2 == 0 else 5.4))
			draw_colored_polygon(pts, Color.WHITE)
