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
		"sub": "Run on green,\nfreeze on red!",
		"accent": UiTheme.MINT,
		"star_flag": "school_star_stop_go",
	},
	{
		"id": "copy_teacher",
		"title": "Copy Teacher!",
		"sub": "Do the same moves\nas Miss Whiskers!",
		"accent": UiTheme.LAVENDER,
		"star_flag": "school_star_copy_teacher",
	},
	{
		"id": "color_dash",
		"title": "Color Dash!",
		"sub": "Run to the color\nshe calls!",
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
	_tag.modulate = Color(1.0, 0.96, 0.80)
	_tag.outline_modulate = Color(0.32, 0.20, 0.42)
	_tag.position = Vector3(0, 1.68, 0)
	UiTheme.tag3d(_tag, 0.26, 34.0)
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

	root_ctrl.add_child(UiTheme.backdrop(Color(1.0, 0.56, 0.62)))

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(1240, 700)
	# Cream storybook page: chunky coral lip, felt stitching and faint polka dots.
	var sb := UiTheme.story_box(Color(1.0, 0.97, 0.93), UiTheme.CORAL, 44, 14.0, {
		"border_w": 5, "shadow": 26, "stitch": Color(0.96, 0.48, 0.54, 0.45), "stitch_inset": 13.0,
		"dots": Color(0.96, 0.48, 0.54, 0.07), "margin": 30.0})
	_panel.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_panel.add_child(vbox)

	# Header: star count, the big balloon title, close.
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	vbox.add_child(hdr)

	var star_pill := _StarPill.new()
	star_pill.stars = _stars_earned()
	star_pill.custom_minimum_size = Vector2(176, 68)
	star_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(star_pill)

	var title := _Title.new()
	title.custom_minimum_size = Vector2(420, 112)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	# (As wide as the star count, so the title sits in the middle.)
	var corner := HBoxContainer.new()
	corner.custom_minimum_size = Vector2(176, 72)
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(corner)
	var close_btn := UiTheme.close_button(34.0)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		p.end_activity())
	corner.add_child(close_btn)

	# 3 big class cards side by side, each with the class going on inside it.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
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
		b.custom_minimum_size = Vector2(350, 500)
		b.text = ""
		var card_fill := accent.lerp(Color.WHITE, 0.72)
		var rim := UiTheme.GOLD if mastered else Color.WHITE
		var opts := {"border_w": 5, "shadow": 16, "stitch": Color(accent.darkened(0.1), 0.40), "stitch_inset": 11.0, "margin": 12.0}
		b.add_theme_stylebox_override("normal", UiTheme.story_box(card_fill, rim, 36, 14.0, opts))
		var hov := opts.duplicate()
		hov.glow = Color(accent.r, accent.g, accent.b, 0.42)
		b.add_theme_stylebox_override("hover", UiTheme.story_box(accent.lerp(Color.WHITE, 0.62), UiTheme.GOLD, 36, 14.0, hov))
		var prs := opts.duplicate()
		prs.pressed = true
		b.add_theme_stylebox_override("pressed", UiTheme.story_box(accent.lerp(Color.WHITE, 0.58), UiTheme.GOLD, 36, 14.0, prs))
		b.add_theme_stylebox_override("hover_pressed", UiTheme.story_box(accent.lerp(Color.WHITE, 0.58), UiTheme.GOLD, 36, 14.0, prs))
		b.add_theme_stylebox_override("focus", UiTheme.story_box(card_fill, UiTheme.GOLD, 36, 14.0, {"ring_only": true}))
		b.pressed.connect(func() -> void:
			Sfx.play("click", null, 1.2)
			launch_game(p, cid))
		b.button_down.connect(func() -> void: _squash(b, 0.96))
		b.button_up.connect(func() -> void: _squash(b, 1.0))
		b.focus_entered.connect(func() -> void:
			Sfx.play("click", null, 1.5, -10.0)
			_squash(b, 1.03))
		b.focus_exited.connect(func() -> void: _squash(b, 1.0))

		var ic := _ClassIcon.new()
		ic.kind = cid
		ic.title = str(c.title)
		ic.sub = str(c.sub)
		ic.accent = accent
		ic.mastered = mastered
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)

		row.add_child(b)
		_class_buttons.append(b)
		# Take the how-to-play photos now, so they're ready when the class starts.
		for k in 3:
			UiStage.shot("class:%s:%d" % [cid, k])

	# Gamepad hint strip (only with a controller).
	var hint := _PadHints.new()
	hint.custom_minimum_size = Vector2(0, 34)
	hint.visible = Game.gamepad_mode
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hint)

	# Spring the page in, then pop the cards one after another.
	UiTheme.pop_in(_panel)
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


## The name of the school in big balloon letters.
class _Title extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		UiTheme.draw_puffy(self, Vector2(0, 34), "Miss Whiskers'", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, UiTheme.GOLD, Color(0.56, 0.28, 0.06), {"sticker": true})
		UiTheme.draw_puffy(self, Vector2(0, 96), "Cat School", HORIZONTAL_ALIGNMENT_CENTER, size.x, 66, UiTheme.CORAL, UiTheme.CORAL.darkened(0.58), {"sticker": true})


## "2 / 3" with a gold star.
class _StarPill extends Control:
	var stars := 0
	var _seen := -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		if _seen != UiStage.version:
			_seen = UiStage.version
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size - Vector2(0, 2))
		UiTheme.draw_story_rect(self, r, Color(1.0, 0.90, 0.56), UiTheme.GOLD, 30, 8.0, {"shadow": 8, "border_w": 4})
		var sc := Vector2(40, r.size.y * 0.5 - 4.0)
		var pic := UiStage.shot("star")
		if pic:
			draw_texture_rect(pic, Rect2(sc - Vector2(34, 34), Vector2(68, 68)), false)
		else:
			RaceUiArt.draw_star5(self, sc, 22.0, Color(0.98, 0.66, 0.10))
		UiTheme.draw_puffy(self, Vector2(78, r.size.y * 0.5 + 8.0), "%d / 3" % stars, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE, Color(0.56, 0.30, 0.04))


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
			draw_string(fb, Vector2(tx, cy + 6.0), str(it[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.40, 0.26, 0.46))
			x += widths[i]


## One class card: the class itself in 3D in a window of sky, its name, what you
## do, and PLAY.
class _ClassIcon extends Control:
	var kind := "stop_go"
	var title := ""
	var sub := ""
	var accent := UiTheme.MINT
	var mastered := false
	var _t := 0.0
	var _stage: UiStage
	var _go: _PlayPill

	func _ready() -> void:
		_stage = UiStage.make("class:" + kind)
		add_child(_stage)
		_go = _PlayPill.new()
		_go.text = "Play again" if mastered else "PLAY!"
		_go.color = UiTheme.GOLD if mastered else accent.lerp(Color(0.16, 0.74, 0.44), 0.35 if kind == "stop_go" else 0.0)
		_go.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_go)
		UiTheme.add_glint(_go, 30.0, 8.0)
		resized.connect(_fit)
		_fit()

	func _window() -> Rect2:
		return Rect2(Vector2(18, 18), Vector2(size.x - 36.0, size.y - 238.0))

	func _fit() -> void:
		var w := _window()
		# A little of the scene pokes out of its window, towards her.
		_stage.position = w.position + Vector2(-10, -16)
		_stage.size = w.size + Vector2(20, 24)
		_go.size = Vector2(minf(250.0, size.x - 60.0), 70)
		_go.position = Vector2((size.x - _go.size.x) * 0.5, size.y - 98.0)
		_go.pivot_offset = _go.size * 0.5

	func _process(delta: float) -> void:
		_t += delta
		_go.scale = Vector2.ONE * (1.0 + sin(_t * 3.2) * 0.018)
		queue_redraw()

	func _draw() -> void:
		var w := _window()
		RaceUiArt.draw_sky(self, w, accent.lerp(Color(0.36, 0.62, 1.0), 0.35), accent.lerp(Color.WHITE, 0.62), _t, 28)
		if not UiStage.enabled():
			_flat(w.get_center())
		var fs := UiTheme.fit_size(title, 42, size.x - 40.0)
		UiTheme.draw_puffy(self, Vector2(0, w.end.y + 50.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, accent.lerp(Color.WHITE, 0.10), accent.darkened(0.62), {"sticker": true})
		var lines := sub.split("\n")
		for i in lines.size():
			draw_string(UiTheme.font_bold(), Vector2(0, w.end.y + 84.0 + i * 25.0), lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Color(0.34, 0.24, 0.46))
		if mastered:
			var pic := UiStage.shot("star")
			var c := Vector2(size.x - 34.0, 34.0)
			if pic:
				var s := 104.0 + sin(_t * 2.2) * 4.0
				draw_set_transform(c, 0.22 + sin(_t * 1.3) * 0.06)
				draw_texture_rect(pic, Rect2(-Vector2(s, s) * 0.5, Vector2(s, s)), false)
				draw_set_transform(Vector2.ZERO)
			else:
				RaceUiArt.draw_star5(self, c, 26.0, UiTheme.GOLD)

	## Where nothing is rendered: a flat picture of it.
	func _flat(c: Vector2) -> void:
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


## The PLAY! button look at the bottom of each card (the whole card is the button).
class _PlayPill extends Control:
	var text := "PLAY!"
	var color := UiTheme.MINT

	func _draw() -> void:
		UiTheme.draw_story_rect(self, Rect2(Vector2.ZERO, size), color, Color.WHITE, 30, 9.0, {"shadow": 8, "border_w": 4})
		var fs := 34 if text.length() < 7 else 28
		var tw := UiTheme.font_bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var cy := (size.y - 9.0) * 0.5
		var x0 := (size.x - tw - 34.0) * 0.5
		var art := func(ci: CanvasItem, at: Vector2, s: float) -> void:
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-9, -12) * s, at + Vector2(13, 0) * s, at + Vector2(-9, 12) * s]), Color.WHITE)
		if not UiPuff.draw(self, "play_tri", Vector2(x0 + 11.0, cy), 30.0, 26.0, art):
			art.call(self, Vector2(x0 + 11.0, cy), 1.0)
		UiTheme.draw_puffy(self, Vector2(x0 + 34.0, cy + fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE, color.darkened(0.55), {"shadow": 0.15})
