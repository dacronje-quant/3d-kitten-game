@tool
class_name RidePicker
extends Interactable
## Beach signboard beside the Home Meadow dock. Tapping opens a Storybook Glass
## panel with illustrated Sea Friend icons, glowing Gemstone Skin swatches, and
## instant in-place selection updates (no UI rebuild flicker).

const RIDES := [
	["dolphin", "Dolphin", "Starter"],
	["turtle", "Sea Turtle", "Beach Bay"],
	["orca", "Orca", "Snowy Peaks"],
	["seahorse", "Seahorse", "Mushroom"],
	["narwhal", "Narwhal", "3 Rescues"],
	["duck", "Rubber Duck", "Level 4"],
]

const SKINS := [
	["classic", "Classic", Color(0.42, 0.68, 0.94), "Starter"],
	["candy", "Candy", Color(1.0, 0.54, 0.78), "Candy Clouds"],
	["sapphire", "Sapphire", Color(0.18, 0.48, 0.96), "Level 5"],
	["emerald", "Emerald", Color(0.18, 0.78, 0.50), "Level 8"],
	["ruby", "Ruby", Color(0.92, 0.22, 0.38), "Level 12"],
	["amethyst", "Amethyst", Color(0.64, 0.34, 0.94), "Level 12"],
	["rainbow", "Rainbow", Color(1.0, 0.62, 0.52), "Level 12"],
	["galaxy", "Galaxy", Color(0.24, 0.18, 0.52), "Level 16"],
	["golden", "Golden", Color(0.98, 0.80, 0.26), "Level 16"],
	["starlight", "Starlight", Color(0.38, 0.44, 0.88), "Level 16"],
]

var _layer: CanvasLayer
var root_ctrl: Control
var _panel: PanelContainer
var _ride_buttons: Dictionary = {}   # id -> Button
var _skin_buttons: Dictionary = {}   # id -> {btn: Button, col: Color}


func _init() -> void:
	icon = Icon.PAW
	active_icon = Icon.PAW
	is_menu = true
	zone_radius = 1.8
	prompt_height = 2.4


func _ready() -> void:
	super()
	var mk := MeshKit.new()
	var wood := Color(0.66, 0.48, 0.32)
	var aqua := Color(0.32, 0.76, 0.95)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), 0.12, 0.1, 1.9, 8, wood)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0.06)), Vector3(1.5, 0.92, 0.12), Color(0.96, 0.92, 0.84))
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.45, 0.25, 0.1)), Vector3(0, 1.58, 0.14)), 1.0, aqua, 4, 8)
	mk.make_instance(self, "Sign")
	var lbl := Label3D.new()
	lbl.text = "Sea Friends"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 42
	lbl.outline_size = 10
	lbl.modulate = Color(0.95, 0.99, 1.0)
	lbl.outline_modulate = Color(0.18, 0.35, 0.55)
	lbl.pixel_size = 0.0055
	lbl.position = Vector3(0, 2.35, 0)
	add_child(lbl, false, Node.INTERNAL_MODE_BACK)


func begin(p: KittenPlayer) -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	get_tree().current_scene.add_child(_layer)
	_build_ui(p)
	if p.controls:
		p.controls.block_rect = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	Sfx.play("click", global_position)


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
	if get_viewport() and get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.disconnect(_fit_root)
	if _layer:
		UiTheme.dismiss(_layer, root_ctrl)
		_layer = null
		root_ctrl = null
		_panel = null
		_ride_buttons.clear()
		_skin_buttons.clear()


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.disconnect(_fit_root)
	if _layer and is_instance_valid(_layer):
		_layer.queue_free()
		_layer = null
		root_ctrl = null


func _fit_root() -> void:
	if root_ctrl and is_instance_valid(root_ctrl):
		root_ctrl.position = Vector2.ZERO
		root_ctrl.size = get_viewport().get_visible_rect().size


func _build_ui(p: KittenPlayer) -> void:
	_ride_buttons.clear()
	_skin_buttons.clear()
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(root_ctrl)
	_fit_root()
	if not get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.connect(_fit_root)

	var bg_dim := ColorRect.new()
	bg_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_dim.color = Color(0.08, 0.12, 0.24, 0.46)
	bg_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(bg_dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(820, 520)
	var sb := UiTheme.story_box(Color(0.97, 0.98, 1.0), Color(0.42, 0.80, 0.98), 32, 10.0, {
		"border_w": 4, "shadow": 22, "stitch": Color(0.42, 0.80, 0.98, 0.45), "stitch_inset": 11.0,
		"dots": Color(0.42, 0.80, 0.98, 0.07), "margin": 24.0})
	_panel.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(_panel)

	var fb := UiTheme.font_bold()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	var title := Label.new()
	title.text = "Choose Your Sea Friend & Skin"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", fb)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.16, 0.34, 0.56))
	hdr.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Done"
	close_btn.custom_minimum_size = Vector2(118, 48)
	UiTheme.style_button(close_btn, UiTheme.MINT, {"radius": 22, "depth": 6.0, "font_size": 20})
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		p.end_activity())
	hdr.add_child(close_btn)

	var r_lbl := Label.new()
	r_lbl.text = "Sea Friends"
	r_lbl.add_theme_font_override("font", fb)
	r_lbl.add_theme_font_size_override("font_size", 20)
	r_lbl.add_theme_color_override("font_color", Color(0.28, 0.44, 0.64))
	vbox.add_child(r_lbl)

	var rgrid := GridContainer.new()
	rgrid.columns = 3
	rgrid.add_theme_constant_override("h_separation", 12)
	rgrid.add_theme_constant_override("v_separation", 12)
	vbox.add_child(rgrid)
	for entry in RIDES:
		var id: String = entry[0]
		var unlocked: bool = Game.unlocked_rides.has(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(236, 70)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = ""
		b.disabled = not unlocked
		b.pressed.connect(func() -> void:
			Game.select_ride(id, Game.selected_ride_skin)
			Sfx.play("quack" if id == "duck" else "sparkle")
			_refresh_styles())
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 10
		row.offset_right = -10
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		b.add_child(row)
		var ic := _RideIcon.new()
		ic.kind = id
		ic.unlocked = unlocked
		ic.custom_minimum_size = Vector2(46, 46)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
		var lb := Label.new()
		lb.name = "Lbl"
		lb.text = entry[1] if unlocked else "%s\n(%s)" % [entry[1], entry[2]]
		lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lb.add_theme_font_override("font", fb)
		lb.add_theme_font_size_override("font_size", 17 if unlocked else 14)
		row.add_child(lb)
		rgrid.add_child(b)
		_ride_buttons[id] = b

	var s_lbl := Label.new()
	s_lbl.text = "Ride Skins & Gemstone Dolphins"
	s_lbl.add_theme_font_override("font", fb)
	s_lbl.add_theme_font_size_override("font_size", 20)
	s_lbl.add_theme_color_override("font_color", Color(0.28, 0.44, 0.64))
	vbox.add_child(s_lbl)

	var sgrid := GridContainer.new()
	sgrid.columns = 5
	sgrid.add_theme_constant_override("h_separation", 10)
	sgrid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(sgrid)
	for entry in SKINS:
		var sid: String = entry[0]
		var ok: bool = Game.unlocked_ride_skins.has(sid)
		var col: Color = entry[2] if ok else Color(0.72, 0.74, 0.80)
		var b := Button.new()
		b.custom_minimum_size = Vector2(142, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = ""
		b.disabled = not ok
		b.pressed.connect(func() -> void:
			Game.select_ride(Game.selected_ride, sid)
			Sfx.play("sparkle", null, 1.2)
			_refresh_styles())
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -6
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		b.add_child(row)
		var gem := _GemSwatch.new()
		gem.gem_color = col
		gem.unlocked = ok
		gem.custom_minimum_size = Vector2(28, 28)
		gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(gem)
		var lb := Label.new()
		lb.name = "Lbl"
		lb.text = entry[1] if ok else "%s\n%s" % [entry[1], entry[3]]
		lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lb.add_theme_font_override("font", fb)
		lb.add_theme_font_size_override("font_size", 15 if ok else 12)
		row.add_child(lb)
		sgrid.add_child(b)
		_skin_buttons[sid] = {"btn": b, "col": col, "ok": ok}

	_refresh_styles()
	# Smooth pop-in animation.
	_panel.modulate.a = 0.0
	var tw := _panel.create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _refresh_styles() -> void:
	for id in _ride_buttons:
		var b: Button = _ride_buttons[id]
		var sel: bool = Game.selected_ride == str(id)
		var bg := UiTheme.AQUA if sel else Color.WHITE
		_style_chip(b, bg, sel)
	for sid in _skin_buttons:
		var info: Dictionary = _skin_buttons[sid]
		var b: Button = info.btn
		var sel: bool = Game.selected_ride_skin == str(sid)
		var bg: Color = (info.col as Color).lerp(Color.WHITE, 0.72) if bool(info.ok) else Color(0.86, 0.88, 0.92)
		_style_chip(b, bg, sel)


func _style_chip(b: Button, bg: Color, selected: bool) -> void:
	var rim := UiTheme.GOLD if selected else Color(0.80, 0.88, 0.96)
	var o := {"border_w": 4 if selected else 2, "shadow": 6, "margin": 6.0}
	var sb := UiTheme.story_box(bg, rim, 18, 6.0, o)
	var hov := o.duplicate()
	hov.glow = Color(0.6, 0.85, 1.0, 0.40)
	var prs := o.duplicate()
	prs.pressed = true
	var dis := UiTheme.story_box(Color(0.86, 0.88, 0.92, 0.92), Color(0.74, 0.78, 0.84), 18, 3.0, {"border_w": 2, "shadow": 0, "margin": 6.0})
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", UiTheme.story_box(bg.lightened(0.06), rim, 18, 6.0, hov))
	b.add_theme_stylebox_override("pressed", UiTheme.story_box(bg, rim, 18, 6.0, prs))
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", UiTheme.story_box(bg, UiTheme.GOLD, 18, 6.0, {"ring_only": true}))
	var dark_bg := bg.get_luminance() < 0.52
	var fg := Color.WHITE if dark_bg else UiTheme.INK
	var lb := b.find_child("Lbl", true, false) as Label
	if lb:
		lb.add_theme_color_override("font_color", fg if not b.disabled else Color(0.45, 0.48, 0.56))


class _RideIcon extends Control:
	var kind := "dolphin"
	var unlocked := true

	func _draw() -> void:
		var c := size * 0.5
		var col := Color(0.24, 0.56, 0.88) if unlocked else Color(0.55, 0.58, 0.65)
		match kind:
			"turtle":
				col = Color(0.28, 0.68, 0.36) if unlocked else col
				draw_circle(c, 15.0, col)
				draw_circle(c + Vector2(15, 0), 6.0, col.lightened(0.2))
				for sx in [-1, 1]:
					for sy in [-1, 1]:
						draw_circle(c + Vector2(sx * 11, sy * 13), 4.5, col.lightened(0.18))
			"orca":
				col = Color(0.14, 0.16, 0.22) if unlocked else col
				draw_circle(c, 14.0, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -10), c + Vector2(2, -22), c + Vector2(8, -10)]), col)
				draw_circle(c + Vector2(6, -3), 4.0, Color.WHITE)
			"seahorse":
				col = Color(1.0, 0.52, 0.38) if unlocked else col
				draw_arc(c + Vector2(0, 6), 10.0, -0.3, PI + 0.5, 16, col, 6.0, true)
				draw_circle(c + Vector2(2, -10), 8.0, col)
				draw_line(c + Vector2(8, -10), c + Vector2(17, -8), col, 4.0, true)
			"narwhal":
				col = Color(0.56, 0.78, 0.96) if unlocked else col
				draw_circle(c + Vector2(-4, 2), 13.0, col)
				draw_line(c + Vector2(6, -2), c + Vector2(22, -14), UiTheme.GOLD, 4.0, true)
			"duck":
				col = Color(1.0, 0.82, 0.16) if unlocked else col
				draw_circle(c + Vector2(-3, 6), 12.0, col)
				draw_circle(c + Vector2(6, -6), 9.0, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(13, -7), c + Vector2(22, -4), c + Vector2(13, -1)]), Color(1.0, 0.48, 0.14))
			_:
				# Dolphin silhouette.
				draw_arc(c + Vector2(0, 4), 13.0, PI * 1.1, TAU - 0.1, 16, col, 8.0, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-2, -8), c + Vector2(-6, -18), c + Vector2(4, -9)]), col)
				draw_circle(c + Vector2(10, -2), 2.2, Color.WHITE)


class _GemSwatch extends Control:
	var gem_color := Color.CORNFLOWER_BLUE
	var unlocked := true

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		var pts := PackedVector2Array()
		for i in 6:
			var a := TAU * float(i) / 6.0 - PI * 0.5
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, gem_color)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 2.0, true)
		if unlocked:
			draw_circle(c + Vector2(-r * 0.25, -r * 0.28), r * 0.24, Color(1, 1, 1, 0.55))
