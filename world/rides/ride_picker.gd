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
var _hero: _Porthole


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
	lbl.modulate = Color(0.95, 0.99, 1.0)
	lbl.outline_modulate = Color(0.18, 0.35, 0.55)
	lbl.position = Vector3(0, 2.35, 0)
	UiTheme.tag3d(lbl, 0.26, 34.0)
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
	var aqua := Color(0.30, 0.74, 0.98)
	root_ctrl.add_child(UiTheme.backdrop(Color(0.44, 0.80, 1.0)))

	var want := Vector2(1280, 780)
	var vp := root_ctrl.size
	var k := minf(1.0, minf((vp.x - 40.0) / want.x, (vp.y - 40.0) / want.y))
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = want
	_panel.size = want
	_panel.position = (vp - want) * 0.5
	_panel.add_theme_stylebox_override("panel", UiTheme.story_box(Color(0.97, 0.99, 1.0), aqua, 42, 14.0, {
		"border_w": 5, "shadow": 30, "stitch": Color(aqua, 0.45), "stitch_inset": 13.0, "dots": Color(aqua, 0.08), "margin": 0.0}))
	root_ctrl.add_child(_panel)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.draw.connect(func() -> void:
		UiTheme.draw_puffy(page, Vector2(44, 74), "Sea Friends", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, aqua, Color(0.06, 0.24, 0.56), {"sticker": true})
		UiTheme.draw_puffy(page, Vector2(586, 440), "Colours", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(0.64, 0.50, 0.98), Color(0.24, 0.14, 0.50), {"sticker": true}))
	_panel.add_child(page)

	# Left: the chosen friend, live, splashing in a porthole.
	_hero = _Porthole.new()
	_hero.position = Vector2(36, 112)
	_hero.size = Vector2(520, 628)
	page.add_child(_hero)

	var close_btn := UiTheme.close_button()
	close_btn.position = Vector2(want.x - 50, 48) - close_btn.custom_minimum_size * 0.5
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		p.end_activity())
	page.add_child(close_btn)

	var cell := Vector2(218, 146)
	for i in RIDES.size():
		var entry: Array = RIDES[i]
		var id: String = entry[0]
		var ok: bool = Game.unlocked_rides.has(id)
		var b := Button.new()
		b.position = Vector2(584 + float(i % 3) * (cell.x + 12.0), 100 + float(i / 3) * (cell.y + 12.0))
		b.custom_minimum_size = cell
		b.size = cell
		b.pivot_offset = cell * 0.5
		b.disabled = not ok
		var art := _RideCard.new()
		art.kind = id
		art.title = entry[1]
		art.hint = entry[2]
		art.unlocked = ok
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(art)
		b.pressed.connect(func() -> void:
			Game.select_ride(id, Game.selected_ride_skin)
			Sfx.play("quack" if id == "duck" else "sparkle")
			_refresh_styles())
		page.add_child(b)
		_ride_buttons[id] = b

	var gem := Vector2(126, 130)
	for i in SKINS.size():
		var entry: Array = SKINS[i]
		var sid: String = entry[0]
		var ok: bool = Game.unlocked_ride_skins.has(sid)
		var b := Button.new()
		b.position = Vector2(584 + float(i % 5) * (gem.x + 12.0), 462 + float(i / 5) * (gem.y + 10.0))
		b.custom_minimum_size = gem
		b.size = gem
		b.disabled = not ok
		var sw := _GemSwatch.new()
		sw.gem_color = entry[2] if ok else Color(0.72, 0.74, 0.82)
		sw.unlocked = ok
		sw.title = entry[1]
		sw.hint = entry[3]
		sw.set_anchors_preset(Control.PRESET_FULL_RECT)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sw)
		b.pressed.connect(func() -> void:
			Game.select_ride(Game.selected_ride, sid)
			Sfx.play("sparkle", null, 1.2)
			_refresh_styles())
		page.add_child(b)
		_skin_buttons[sid] = {"btn": b, "col": entry[2], "ok": ok}

	_refresh_styles()
	UiTheme.pop_in(_panel)
	if k < 0.999:
		_panel.pivot_offset = want * 0.5
		root_ctrl.scale = Vector2.ONE * k
		root_ctrl.position = vp * (1.0 - k) * 0.5


func _refresh_styles() -> void:
	if _hero and is_instance_valid(_hero):
		_hero.show_ride(Game.selected_ride, Game.selected_ride_skin)
	for id in _ride_buttons:
		_style_chip(_ride_buttons[id], Color(0.80, 0.94, 1.0), Game.selected_ride == str(id), Color(0.30, 0.74, 0.98))
	for sid in _skin_buttons:
		var info: Dictionary = _skin_buttons[sid]
		var c: Color = info.col
		_style_chip(info.btn, c.lerp(Color.WHITE, 0.74), Game.selected_ride_skin == str(sid), c)


func _style_chip(b: Button, bg: Color, selected: bool, col: Color) -> void:
	var rim := UiTheme.GOLD if selected else Color.WHITE
	var o := {"border_w": 5 if selected else 4, "shadow": 10, "margin": 6.0, "lip": col.lerp(Color.WHITE, 0.15)}
	if selected:
		o["glow"] = Color(1.0, 0.84, 0.28, 0.5)
	var hov := o.duplicate()
	hov.glow = Color(col, 0.45)
	var prs := o.duplicate()
	prs.pressed = true
	b.add_theme_stylebox_override("normal", UiTheme.story_box(bg, rim, 26, 8.0, o))
	b.add_theme_stylebox_override("hover", UiTheme.story_box(bg.lightened(0.06), rim, 26, 8.0, hov))
	b.add_theme_stylebox_override("pressed", UiTheme.story_box(bg, rim, 26, 8.0, prs))
	b.add_theme_stylebox_override("disabled", UiTheme.story_box(Color(0.84, 0.86, 0.92), Color(0.94, 0.95, 0.99), 26, 5.0, {"border_w": 4, "shadow": 4, "margin": 6.0}))
	b.add_theme_stylebox_override("focus", UiTheme.story_box(bg, UiTheme.GOLD, 26, 8.0, {"ring_only": true}))


## A brass porthole onto the sea with the chosen friend bobbing in it.
class _Porthole extends Control:
	var _now := ""
	var _kind := "dolphin"
	var _skin := "classic"
	var _stage: UiStage
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_ride(kind: String, skin: String) -> void:
		var key := "ride:%s:%s" % [kind, skin]
		if key == _now:
			return
		_now = key
		_kind = kind
		_skin = skin
		if _stage and is_instance_valid(_stage):
			_stage.queue_free()
		_stage = UiStage.make(key)
		_stage.turn_time = 0.0
		_stage.sway = 0.7
		_stage.view = Vector2(0.0, 0.22)
		_stage.size = Vector2(size.x + 40.0, size.x + 10.0)
		_stage.pivot_offset = _stage.size * 0.5
		add_child(_stage)
		_stage.scale = Vector2.ONE * 0.5
		_stage.create_tween().tween_property(_stage, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_t += delta
		if _stage and is_instance_valid(_stage):
			_stage.position = Vector2(-20.0, 4.0 + sin(_t * 1.7) * 9.0)
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.x * 0.5)
		var r := size.x * 0.5
		UiTheme.draw_gloss_circle(self, c, r, Color(1.0, 0.80, 0.34), Color.WHITE, false, 0.0, 14.0)
		for i in 12:
			var a := TAU * float(i) / 12.0
			UiTheme.draw_gloss_circle(self, c + Vector2(cos(a), sin(a)) * (r - 17.0), 8.0, Color(0.98, 0.66, 0.20), Color(1, 1, 1, 0.7))
		var rr := r - 34.0
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for i in 64:
			var a := TAU * float(i) / 64.0
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
			cols.append(Color(0.56, 0.90, 1.0).lerp(Color(0.08, 0.36, 0.78), 0.5 + 0.5 * sin(a)))
		draw_polygon(pts, cols)
		for i in 9:
			var a := PI * 0.5 + (float(i) - 4.0) * 0.17 + sin(_t * 0.3) * 0.05
			draw_polygon(PackedVector2Array([c + Vector2(0, -rr * 0.96), c + Vector2(0, -rr * 0.96) + Vector2(cos(a), sin(a)) * rr * 1.5, c + Vector2(0, -rr * 0.96) + Vector2(cos(a + 0.07), sin(a + 0.07)) * rr * 1.5]),
				PackedColorArray([Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))
		for i in 12:
			var bx := sin(float(i) * 2.4) * rr * 0.72
			var by := rr * 0.80 - fposmod(_t * (34.0 + 9.0 * float(i % 4)) + float(i) * 47.0, rr * 1.6)
			if Vector2(bx, by).length() < rr - 12.0:
				draw_arc(c + Vector2(bx, by), 4.0 + float(i % 3) * 2.5, 0.0, TAU, 16, Color(1, 1, 1, 0.55), 2.0, true)
		draw_arc(c, rr, 0.0, TAU, 72, Color(0.66, 0.40, 0.08, 0.55), 7.0, true)
		# Her name on a plate below.
		var plate := Rect2(Vector2(40.0, size.x + 6.0), Vector2(size.x - 80.0, 92.0))
		var title := ""
		for e in RidePicker.RIDES:
			if e[0] == _kind:
				title = e[1]
		var sk := ""
		for e in RidePicker.SKINS:
			if e[0] == _skin:
				sk = e[1]
		UiTheme.draw_story_rect(self, plate, Color(0.30, 0.74, 0.98), Color.WHITE, 32, 9.0, {"border_w": 5, "shadow": 12})
		UiTheme.draw_puffy(self, Vector2(plate.position.x, plate.position.y + 47.0), title, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 36, Color.WHITE, Color(0.06, 0.28, 0.58))
		UiTheme.draw_puffy(self, Vector2(plate.position.x, plate.position.y + 73.0), sk, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 19, Color(1.0, 0.95, 0.70), Color(0.06, 0.28, 0.58), {"shadow": 0.0})


class _RideCard extends Control:
	var kind := "dolphin"
	var title := ""
	var hint := ""
	var unlocked := true
	var _seen := -1

	func _process(_d: float) -> void:
		if UiStage.version != _seen:
			_seen = UiStage.version
			queue_redraw()

	func _draw() -> void:
		var t := UiStage.shot("ride:%s:classic" % kind)
		var side := 116.0
		var at := Vector2(size.x * 0.5 - side * 0.5, -10.0)
		if t:
			draw_texture_rect(t, Rect2(at + Vector2(0, 7), Vector2(side, side)), false, Color(0.06, 0.10, 0.30, 0.22))
			draw_texture_rect(t, Rect2(at, Vector2(side, side)), false, Color.WHITE if unlocked else Color(0.42, 0.46, 0.60, 0.80))
		if unlocked:
			UiTheme.draw_puffy(self, Vector2(0, size.y - 20.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Color.WHITE, Color(0.08, 0.30, 0.60))
		else:
			UiTheme.draw_puffy(self, Vector2(0, size.y - 32.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, Color.WHITE, Color(0.42, 0.46, 0.62), {"shadow": 0.0})
			draw_string(UiTheme.font_bold(), Vector2(0, size.y - 13.0), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(0.40, 0.42, 0.56))


## A cut gem in this colour: lit facets round a bright table.
class _GemSwatch extends Control:
	var gem_color := Color.CORNFLOWER_BLUE
	var unlocked := true
	var title := ""
	var hint := ""

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 46.0)
		var r := 31.0
		for k in 8:
			var a0 := TAU * float(k) / 8.0 + PI / 8.0
			var a1 := TAU * float(k + 1) / 8.0 + PI / 8.0
			var o0 := c + Vector2(cos(a0), sin(a0)) * r
			var o1 := c + Vector2(cos(a1), sin(a1)) * r
			var i0 := c + Vector2(cos(a0), sin(a0)) * r * 0.56
			var i1 := c + Vector2(cos(a1), sin(a1)) * r * 0.56
			var am := (a0 + a1) * 0.5
			var lit := 0.5 + 0.5 * Vector2(cos(am), sin(am)).dot(Vector2(-0.5, -0.86))
			draw_colored_polygon(PackedVector2Array([o0 + Vector2(0, 5), o1 + Vector2(0, 5), o1, o0]), gem_color.darkened(0.45))
			draw_colored_polygon(PackedVector2Array([o0, o1, i1, i0]), gem_color.darkened(0.32).lerp(gem_color.lightened(0.55), lit))
		var table := PackedVector2Array()
		for k in 8:
			var a := TAU * float(k) / 8.0 + PI / 8.0
			table.append(c + Vector2(cos(a), sin(a)) * r * 0.57)
		draw_colored_polygon(table, gem_color.lightened(0.18))
		draw_colored_polygon(PackedVector2Array([table[3], table[4], table[5], table[6]]), Color(1, 1, 1, 0.38))
		var ring := PackedVector2Array()
		for k in 9:
			var a := TAU * float(k) / 8.0 + PI / 8.0
			ring.append(c + Vector2(cos(a), sin(a)) * r)
		draw_polyline(ring, Color(1, 1, 1, 0.9), 2.5, true)
		if unlocked:
			RaceUiArt.draw_sparkle4(self, c + Vector2(-13, -14), 10.0, Color.WHITE)
			UiTheme.draw_puffy(self, Vector2(0, size.y - 24.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color.WHITE, gem_color.darkened(0.58), {"shadow": 0.0})
		else:
			draw_string(UiTheme.font_bold(), Vector2(0, size.y - 32.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.42, 0.44, 0.58))
			draw_string(UiTheme.font_bold(), Vector2(0, size.y - 14.0), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.48, 0.50, 0.62))
