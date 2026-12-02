@tool
class_name RidePicker
extends Interactable
## Beach signboard beside the Home Meadow dock. Tapping opens a Storybook Glass
## panel with illustrated Sea Friend icons, glowing Gemstone Skin swatches, and
## instant in-place selection updates (no UI rebuild flicker).

const RIDES := [
	["dolphin", "Dolphin", "", ""],
	["turtle", "Turtle", "beach_bay", ""],
	["orca", "Orca", "snowy_peaks", ""],
	["seahorse", "Seahorse", "mushroom_forest", ""],
	["narwhal", "Narwhal", "heart", "3"],
	["duck", "Duck", "star", "4"],
]

const SKINS := [
	["classic", "Classic", Color(0.42, 0.68, 0.94), "", ""],
	["candy", "Candy", Color(1.0, 0.54, 0.78), "candy_clouds", ""],
	["sapphire", "Sapphire", Color(0.18, 0.48, 0.96), "star", "5"],
	["emerald", "Emerald", Color(0.18, 0.78, 0.50), "star", "8"],
	["ruby", "Ruby", Color(0.92, 0.22, 0.38), "star", "12"],
	["amethyst", "Amethyst", Color(0.64, 0.34, 0.94), "star", "12"],
	["rainbow", "Rainbow", Color(1.0, 0.62, 0.52), "star", "12"],
	["galaxy", "Galaxy", Color(0.24, 0.18, 0.52), "star", "16"],
	["golden", "Golden", Color(0.98, 0.80, 0.26), "star", "16"],
	["starlight", "Starlight", Color(0.38, 0.44, 0.88), "star", "16"],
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

	root_ctrl.add_child(KidUi.backdrop(UiTheme.AQUA, 0.72))

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(820, 500)
	var sb := UiTheme.story_box(Color(0.99, 0.98, 0.96), UiTheme.AQUA, 34, 10.0, {
		"border_w": 4, "shadow": 22, "stitch": Color(0.24, 0.76, 0.96, 0.45), "stitch_inset": 11.0,
		"dots": Color(0.24, 0.76, 0.96, 0.07), "margin": 24.0})
	_panel.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	_panel.add_child(vbox)

	# Header: Folded Aqua Ribbon "Sea Friends" + Round Coral X!
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	vbox.add_child(hdr)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(56, 56)
	hdr.add_child(spacer)
	var rib := _RideRibbon.new()
	rib.text = "Sea Friends"
	rib.custom_minimum_size = Vector2(420, 62)
	rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(rib)
	var close_btn := KidUi.make_close_x(func() -> void:
		Sfx.play("click")
		p.end_activity(), 56.0)
	hdr.add_child(close_btn)

	# 3x2 Picture-First Sea Friends Grid!
	var rgrid := GridContainer.new()
	rgrid.columns = 3
	rgrid.add_theme_constant_override("h_separation", 14)
	rgrid.add_theme_constant_override("v_separation", 12)
	vbox.add_child(rgrid)
	for entry in RIDES:
		var id: String = entry[0]
		var unlocked: bool = Game.unlocked_rides.has(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(236, 98)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = ""
		b.disabled = not unlocked
		b.pressed.connect(func() -> void:
			Game.select_ride(id, Game.selected_ride_skin)
			Sfx.play("quack" if id == "duck" else "sparkle")
			_refresh_styles())
		var art := _RideTileArt.new()
		art.name = "Art"
		art.kind = id
		art.title = str(entry[1])
		art.unlocked = unlocked
		art.lock_icon = str(entry[2])
		art.lock_num = str(entry[3])
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(art)
		rgrid.add_child(b)
		_ride_buttons[id] = b

	# 5x2 Pure Glowing Gemstone Skin Swatch Grid (Zero text!).
	var sgrid := GridContainer.new()
	sgrid.columns = 5
	sgrid.add_theme_constant_override("h_separation", 12)
	sgrid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(sgrid)
	for entry in SKINS:
		var sid: String = entry[0]
		var ok: bool = Game.unlocked_ride_skins.has(sid)
		var col: Color = entry[2] if ok else Color(0.72, 0.74, 0.80)
		var b := Button.new()
		b.custom_minimum_size = Vector2(138, 72)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = ""
		b.disabled = not ok
		b.pressed.connect(func() -> void:
			Game.select_ride(Game.selected_ride, sid)
			Sfx.play("sparkle", null, 1.2)
			_refresh_styles())
		var gem := _GemTileArt.new()
		gem.name = "Art"
		gem.gem_color = col
		gem.unlocked = ok
		gem.lock_icon = str(entry[3])
		gem.lock_num = str(entry[4])
		gem.set_anchors_preset(Control.PRESET_FULL_RECT)
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(gem)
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
		var bg := UiTheme.AQUA.lerp(Color.WHITE, 0.65) if sel else Color.WHITE
		_style_chip(b, bg, sel)
		var art := b.get_node_or_null("Art") as _RideTileArt
		if art:
			art.selected = sel
			art.queue_redraw()
	for sid in _skin_buttons:
		var info: Dictionary = _skin_buttons[sid]
		var b: Button = info.btn
		var sel: bool = Game.selected_ride_skin == str(sid)
		var bg: Color = (info.col as Color).lerp(Color.WHITE, 0.72) if bool(info.ok) else Color(0.88, 0.89, 0.94)
		_style_chip(b, bg, sel)
		var art := b.get_node_or_null("Art") as _GemTileArt
		if art:
			art.selected = sel
			art.queue_redraw()


func _style_chip(b: Button, bg: Color, selected: bool) -> void:
	var rim := UiTheme.GOLD if selected else Color(0.80, 0.88, 0.96)
	var o := {"border_w": 4 if selected else 2, "shadow": 7 if selected else 5, "margin": 6.0}
	if selected:
		o["glow"] = Color(1.0, 0.84, 0.28, 0.40)
	var sb := UiTheme.story_box(bg, rim, 20, 6.0, o)
	var hov := o.duplicate()
	hov.glow = Color(0.6, 0.85, 1.0, 0.40)
	var prs := o.duplicate()
	prs.pressed = true
	var dis := UiTheme.story_box(Color(0.88, 0.89, 0.94, 0.94), Color(0.76, 0.80, 0.88), 20, 3.0, {"border_w": 2, "shadow": 0, "margin": 6.0})
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", UiTheme.story_box(bg.lightened(0.06), rim, 20, 6.0, hov))
	b.add_theme_stylebox_override("pressed", UiTheme.story_box(bg, rim, 20, 6.0, prs))
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", UiTheme.story_box(bg, UiTheme.GOLD, 20, 6.0, {"ring_only": true}))


class _RideRibbon extends Control:
	var text := "Sea Friends"

	func _draw() -> void:
		UiTheme.draw_ribbon(self, Rect2(Vector2(28, 4), Vector2(size.x - 56, size.y - 16)), text, UiTheme.AQUA, 26)


class _RideTileArt extends Control:
	var kind := "dolphin"
	var title := "Dolphin"
	var unlocked := true
	var selected := false
	var lock_icon := ""
	var lock_num := ""

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.40)
		var col := Color(0.24, 0.56, 0.88) if unlocked else Color(0.62, 0.65, 0.72)
		match kind:
			"turtle":
				col = Color(0.28, 0.68, 0.36) if unlocked else col
				draw_circle(c, 18.0, col)
				draw_circle(c + Vector2(18, 0), 7.5, col.lightened(0.2))
				for sx in [-1, 1]:
					for sy in [-1, 1]:
						draw_circle(c + Vector2(sx * 13, sy * 15), 5.5, col.lightened(0.18))
			"orca":
				col = Color(0.14, 0.16, 0.22) if unlocked else col
				draw_circle(c, 17.0, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -12), c + Vector2(2, -26), c + Vector2(9, -12)]), col)
				draw_circle(c + Vector2(7, -3), 4.8, Color.WHITE)
			"seahorse":
				col = Color(1.0, 0.52, 0.38) if unlocked else col
				draw_arc(c + Vector2(0, 7), 12.0, -0.3, PI + 0.5, 16, col, 7.0, true)
				draw_circle(c + Vector2(2, -12), 9.5, col)
				draw_line(c + Vector2(9, -12), c + Vector2(20, -9), col, 4.5, true)
			"narwhal":
				col = Color(0.56, 0.78, 0.96) if unlocked else col
				draw_circle(c + Vector2(-5, 2), 15.5, col)
				draw_line(c + Vector2(7, -2), c + Vector2(26, -16), UiTheme.GOLD if unlocked else col, 4.5, true)
			"duck":
				col = Color(1.0, 0.82, 0.16) if unlocked else col
				draw_circle(c + Vector2(-4, 7), 14.5, col)
				draw_circle(c + Vector2(7, -7), 11.0, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(15, -8), c + Vector2(26, -4), c + Vector2(15, -1)]), Color(1.0, 0.48, 0.14) if unlocked else col)
			_:
				draw_arc(c + Vector2(0, 5), 16.0, PI * 1.1, TAU - 0.1, 16, col, 9.5, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-2, -9), c + Vector2(-7, -22), c + Vector2(5, -10)]), col)
				draw_circle(c + Vector2(12, -2), 2.8, Color.WHITE)

		if unlocked:
			draw_string(UiTheme.font_bold(), Vector2(8.0, size.y - 16.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16.0, 17, UiTheme.INK)
			if selected:
				var bc := Vector2(size.x - 20.0, 18.0)
				UiTheme.draw_gloss_circle(self, bc, 12.0, UiTheme.MINT, Color.WHITE, false, 0.0, 2.0)
				KidUi.draw_icon(self, "check", bc, 6.5, Color.WHITE)
		else:
			# Pure visual unlock stamp at bottom: 🔒 + biome/heart/star icon (+ number if any)!
			var cy := size.y - 22.0
			var cx := size.x * 0.5
			if lock_icon != "":
				KidUi.draw_icon(self, "lock", Vector2(cx - 22.0, cy), 10.0, Color(0.56, 0.52, 0.68))
				var ic_col: Color = KidUi.BIOME_TINTS.get(lock_icon, UiTheme.CORAL if lock_icon == "heart" else RaceUiArt.GOLD_MID)
				KidUi.draw_icon(self, lock_icon, Vector2(cx + (2.0 if lock_num != "" else 14.0), cy), 11.0, ic_col)
				if lock_num != "":
					draw_string(UiTheme.font_bold(), Vector2(cx + 16.0, cy + 6.0), lock_num, HORIZONTAL_ALIGNMENT_LEFT, 30.0, 16, Color(0.42, 0.36, 0.56))
			else:
				KidUi.draw_lock_pin(self, Vector2(cx, cy), 12.0)


class _GemTileArt extends Control:
	var gem_color := Color.CORNFLOWER_BLUE
	var unlocked := true
	var selected := false
	var lock_icon := ""
	var lock_num := ""

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, (size.y - 6.0) * 0.5)
		var r := minf(size.x, size.y) * 0.34
		var pts := PackedVector2Array()
		for i in 6:
			var a := TAU * float(i) / 6.0 - PI * 0.5
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, gem_color)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 2.5, true)
		if unlocked:
			draw_circle(c + Vector2(-r * 0.25, -r * 0.28), r * 0.26, Color(1, 1, 1, 0.58))
			if selected:
				var bc := Vector2(size.x - 18.0, 16.0)
				UiTheme.draw_gloss_circle(self, bc, 11.0, UiTheme.MINT, Color.WHITE, false, 0.0, 2.0)
				KidUi.draw_icon(self, "check", bc, 6.0, Color.WHITE)
		else:
			KidUi.draw_lock_pin(self, Vector2(size.x - 18.0, size.y - 20.0), 11.0)
			if lock_icon != "":
				var ic := Vector2(18.0, size.y - 20.0)
				var ic_col: Color = KidUi.BIOME_TINTS.get(lock_icon, RaceUiArt.GOLD_MID)
				KidUi.draw_icon(self, lock_icon, ic, 9.5, ic_col)
				if lock_num != "":
					draw_string(UiTheme.font_bold(), Vector2(29.0, size.y - 14.0), lock_num, HORIZONTAL_ALIGNMENT_LEFT, 28.0, 14, Color(0.42, 0.36, 0.56))
