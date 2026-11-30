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


func on_jump(_p: KittenPlayer) -> void:
	pass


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
	bg_dim.color = Color(0.10, 0.08, 0.22, 0.46)
	bg_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(bg_dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(820, 460)
	var sb := UiTheme.make_stylebox(UiTheme.CREAM, UiTheme.CORAL, 30, 4, 20)
	sb.set_content_margin_all(24)
	_panel.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(_panel)

	var fb := UiTheme.font_bold()
	var fr := UiTheme.font_regular()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	_panel.add_child(vbox)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)
	var title := Label.new()
	title.text = "Miss Whiskers' Cat School"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", fb)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UiTheme.INK)
	hdr.add_child(title)

	var star_pill := PanelContainer.new()
	var sp_sb := UiTheme.make_stylebox(Color(1.0, 0.94, 0.74), UiTheme.GOLD, 18, 2, 4)
	sp_sb.set_content_margin_all(8)
	star_pill.add_theme_stylebox_override("panel", sp_sb)
	var star_lbl := Label.new()
	star_lbl.text = "  ★ %d / 3 Stars  " % _stars_earned()
	star_lbl.add_theme_font_override("font", fb)
	star_lbl.add_theme_font_size_override("font_size", 19)
	star_lbl.add_theme_color_override("font_color", Color(0.42, 0.26, 0.04))
	star_pill.add_child(star_lbl)
	hdr.add_child(star_pill)

	var close_btn := Button.new()
	close_btn.text = "Done"
	close_btn.custom_minimum_size = Vector2(114, 48)
	close_btn.add_theme_font_override("font", fb)
	close_btn.add_theme_font_size_override("font_size", 20)
	var done_sb := UiTheme.make_stylebox(UiTheme.CORAL, Color.WHITE, 20, 2, 6)
	close_btn.add_theme_stylebox_override("normal", done_sb)
	close_btn.add_theme_stylebox_override("hover", done_sb)
	close_btn.add_theme_stylebox_override("pressed", done_sb)
	close_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	close_btn.add_theme_color_override("font_color", Color.WHITE)
	close_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		p.end_activity())
	hdr.add_child(close_btn)

	var sub_hdr := Label.new()
	sub_hdr.text = "Pick a class to warp up to the Sky Schoolyard!"
	sub_hdr.add_theme_font_override("font", fr)
	sub_hdr.add_theme_font_size_override("font_size", 19)
	sub_hdr.add_theme_color_override("font_color", Color(0.42, 0.32, 0.50))
	vbox.add_child(sub_hdr)

	# 3 big illustrated class cards side-by-side.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(row)

	for c in CLASSES:
		var cid: String = str(c.id)
		var accent: Color = c.accent
		var mastered := Game.has_flag(str(c.star_flag))
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(240, 290)
		b.text = ""
		var card_bg := accent.lerp(Color.WHITE, 0.80)
		var card_sb := UiTheme.make_stylebox(card_bg, UiTheme.GOLD if mastered else accent, 24, 4 if mastered else 3, 10)
		var hov_sb := UiTheme.make_stylebox(accent.lerp(Color.WHITE, 0.68), UiTheme.GOLD, 24, 4, 14)
		b.add_theme_stylebox_override("normal", card_sb)
		b.add_theme_stylebox_override("hover", hov_sb)
		b.add_theme_stylebox_override("pressed", hov_sb)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(func() -> void:
			Sfx.play("click", null, 1.2)
			launch_game(p, cid))

		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 14
		cv.offset_right = -14
		cv.offset_top = 14
		cv.offset_bottom = -14
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 8)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cv)

		var ic := _ClassIcon.new()
		ic.kind = cid
		ic.mastered = mastered
		ic.custom_minimum_size = Vector2(120, 120)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ic)

		var tl := Label.new()
		tl.text = str(c.title)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.add_theme_font_override("font", fb)
		tl.add_theme_font_size_override("font_size", 24)
		tl.add_theme_color_override("font_color", UiTheme.INK)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(tl)

		var dl := Label.new()
		dl.text = str(c.sub)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.add_theme_font_override("font", fr)
		dl.add_theme_font_size_override("font_size", 15)
		dl.add_theme_color_override("font_color", Color(0.36, 0.28, 0.44))
		dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(dl)

		var go_lbl := Label.new()
		go_lbl.text = "★ PLAY AGAIN" if mastered else "PLAY!"
		go_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		go_lbl.add_theme_font_override("font", fb)
		go_lbl.add_theme_font_size_override("font_size", 18)
		go_lbl.add_theme_color_override("font_color", accent.darkened(0.28))
		go_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(go_lbl)

		row.add_child(b)
		_class_buttons.append(b)

	_panel.modulate.a = 0.0
	var tw := _panel.create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


class _ClassIcon extends Control:
	var kind := "stop_go"
	var mastered := false

	func _draw() -> void:
		var c := size * 0.5
		match kind:
			"stop_go":
				# Cute rounded traffic light illustration.
				draw_rect(Rect2(c + Vector2(-24, -48), Vector2(48, 96)), Color(0.22, 0.24, 0.34))
				draw_circle(c + Vector2(0, -28), 13.0, Color(0.96, 0.26, 0.30))
				draw_circle(c + Vector2(0, 0), 13.0, Color(1.0, 0.82, 0.20))
				draw_circle(c + Vector2(0, 28), 13.0, Color(0.24, 0.88, 0.46))
			"copy_teacher":
				# Cute smiling cat face with musical sparkle.
				var col := UiTheme.LAVENDER
				draw_colored_polygon(PackedVector2Array([c + Vector2(-32, -8), c + Vector2(-24, -40), c + Vector2(-6, -22)]), col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(32, -8), c + Vector2(24, -40), c + Vector2(6, -22)]), col)
				draw_circle(c + Vector2(0, 6), 34.0, col)
				draw_circle(c + Vector2(-12, 0), 4.5, Color.WHITE)
				draw_circle(c + Vector2(12, 0), 4.5, Color.WHITE)
				draw_arc(c + Vector2(-6, 12), 6.0, 0.2, PI - 0.2, 8, Color.WHITE, 3.0, true)
				draw_arc(c + Vector2(6, 12), 6.0, 0.2, PI - 0.2, 8, Color.WHITE, 3.0, true)
			_:
				# 4 bright playground tiles (Red, Blue, Yellow, Green).
				var cols := [Color(0.95, 0.34, 0.40), Color(0.30, 0.66, 0.98), Color(1.0, 0.80, 0.22), Color(0.32, 0.82, 0.50)]
				for i in 4:
					var ox := -34.0 if (i % 2 == 0) else 4.0
					var oy := -34.0 if (i < 2) else 4.0
					draw_rect(Rect2(c + Vector2(ox, oy), Vector2(30, 30)), cols[i])
		if mastered:
			var sc := c + Vector2(38, -38)
			draw_circle(sc, 16.0, UiTheme.GOLD)
			draw_arc(sc, 16.0, 0.0, TAU, 20, Color.WHITE, 2.5, true)
			var pts := PackedVector2Array()
			for i in 10:
				var a := TAU * i / 10.0 - PI * 0.5
				pts.append(sc + Vector2(cos(a), sin(a)) * (10.0 if i % 2 == 0 else 4.5))
			draw_colored_polygon(pts, Color.WHITE)
