@tool
class_name RidePicker
extends Interactable
## Beach signboard beside the Home Meadow dock. Tapping opens a big-icon panel
## to pick any unlocked Sea Friend (Dolphin, Sea Turtle, Orca, Seahorse,
## Narwhal, Giant Rubber Duck) and Gemstone / Special Ride Skin.

const RIDES := [
	["dolphin", "Dolphin", "Starter"],
	["turtle", "Sea Turtle", "Beach Bay"],
	["orca", "Orca", "Snowy Peaks"],
	["seahorse", "Seahorse", "Mushroom"],
	["narwhal", "Narwhal", "3 Rescues"],
	["duck", "Rubber Duck", "Level 4"],
]

const SKINS := [
	["classic", "Classic", Color(0.45, 0.68, 0.92), "Starter"],
	["candy", "Candy", Color(1.0, 0.56, 0.78), "Candy Clouds"],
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


func _init() -> void:
	icon = Icon.PAW
	active_icon = Icon.PAW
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


func finish(p: KittenPlayer) -> void:
	if p.controls:
		p.controls.block_rect = Rect2()
	if get_viewport() and get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.disconnect(_fit_root)
	if _layer:
		_layer.queue_free()
		_layer = null
		root_ctrl = null
		_panel = null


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
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(root_ctrl)
	_fit_root()
	if not get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.connect(_fit_root)

	var bg_dim := ColorRect.new()
	bg_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_dim.color = Color(0.08, 0.12, 0.22, 0.42)
	bg_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(bg_dim)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(780, 480)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.96, 1.0, 0.96)
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(22)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.45, 0.78, 0.98)
	_panel.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	var title := Label.new()
	title.text = "Choose Your Sea Friend & Skin"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.18, 0.35, 0.56))
	hdr.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Done"
	close_btn.custom_minimum_size = Vector2(110, 48)
	close_btn.add_theme_font_size_override("font_size", 20)
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		p.end_activity())
	hdr.add_child(close_btn)

	var r_lbl := Label.new()
	r_lbl.text = "Sea Friends"
	r_lbl.add_theme_font_size_override("font_size", 20)
	r_lbl.add_theme_color_override("font_color", Color(0.28, 0.42, 0.62))
	vbox.add_child(r_lbl)

	var rgrid := GridContainer.new()
	rgrid.columns = 3
	rgrid.add_theme_constant_override("h_separation", 10)
	rgrid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(rgrid)
	for entry in RIDES:
		var id: String = entry[0]
		var unlocked: bool = Game.unlocked_rides.has(id)
		var b := Button.new()
		b.custom_minimum_size = Vector2(220, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		b.text = entry[1] if unlocked else "%s (%s)" % [entry[1], entry[2]]
		b.disabled = not unlocked
		_style_chip(b, Color(0.32, 0.76, 0.96) if Game.selected_ride == id else Color.WHITE, Game.selected_ride == id)
		b.pressed.connect(func() -> void:
			Game.select_ride(id, Game.selected_ride_skin)
			Sfx.play("quack" if id == "duck" else "sparkle")
			_rebuild(p))
		rgrid.add_child(b)

	var s_lbl := Label.new()
	s_lbl.text = "Ride Skins & Gemstone Dolphins"
	s_lbl.add_theme_font_size_override("font_size", 20)
	s_lbl.add_theme_color_override("font_color", Color(0.28, 0.42, 0.62))
	vbox.add_child(s_lbl)

	var sgrid := GridContainer.new()
	sgrid.columns = 5
	sgrid.add_theme_constant_override("h_separation", 8)
	sgrid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(sgrid)
	for entry in SKINS:
		var sid: String = entry[0]
		var ok: bool = Game.unlocked_ride_skins.has(sid)
		var b := Button.new()
		b.custom_minimum_size = Vector2(130, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		b.text = entry[1] if ok else "%s (%s)" % [entry[1], entry[3]]
		b.disabled = not ok
		var col: Color = entry[2] if ok else Color(0.72, 0.72, 0.76)
		_style_chip(b, col, Game.selected_ride_skin == sid)
		b.pressed.connect(func() -> void:
			Game.select_ride(Game.selected_ride, sid)
			Sfx.play("sparkle", null, 1.2)
			_rebuild(p))
		sgrid.add_child(b)


func _rebuild(p: KittenPlayer) -> void:
	if _layer:
		for c in _layer.get_children():
			c.queue_free()
		_build_ui(p)


func _style_chip(b: Button, bg: Color, selected: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(4 if selected else 2)
	sb.border_color = Color(1.0, 0.82, 0.25) if selected else Color(0.75, 0.82, 0.9)
	var dis := StyleBoxFlat.new()
	dis.bg_color = Color(0.84, 0.86, 0.90, 0.9)
	dis.set_corner_radius_all(14)
	dis.set_border_width_all(2)
	dis.border_color = Color(0.7, 0.74, 0.8)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var dark_bg := bg.get_luminance() < 0.55
	var fg := Color.WHITE if dark_bg else Color(0.2, 0.22, 0.3)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.46, 0.54))
