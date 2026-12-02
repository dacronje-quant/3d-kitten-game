@tool
class_name RaceGate
extends Interactable
## Themed Island Start Arch for Whisker Isles Paw Prix!
## - Tall biome-themed arch with fluttering checkered pennants, glowing
##   checkered launch mat, floating rotating Trophy Beacon, Gold Crown topper
##   (lights up radiant gold on 1st place!), and 2-3 AI rivals warming up.
## - Outer islands open a gorgeous 1-Tap Storybook Race Card.
## - Home Meadow opens the 2-Tab Paw Prix Pavilion Board:
##     Tab 1: Island Events (3x3 illustrated grid for all 9 islands)
##     Tab 2: 3-Round Whisker Cup (grand championship mode!)

@export var course_id := "home_meadow"

var _beacon: Node3D
var _crown_lit: Node3D
var _crown_dim: Node3D
var _crown_sparkles: CPUParticles3D
var _warmups: Array[Kitten] = []
var _t := 0.0

var _layer: CanvasLayer
var root_ctrl: Control
var _panel: PanelContainer
var _selected_id := "home_meadow"
var _active_tab := 0
var _go_btn: Button
var _tab_btns: Array[Button] = []
var _grid_btns: Dictionary = {}
var _preview_bar: Control
var _tab_content: Control


func _init() -> void:
	icon = Icon.TROPHY
	active_icon = Icon.TROPHY
	prompt_label = "Paw Prix"
	is_menu = true
	zone_radius = 2.6
	prompt_height = 2.6


func _ready() -> void:
	super()
	var c := RaceDefs.get_course(course_id)
	prompt_label = str(c.get("arch_title", "Paw Prix"))
	_selected_id = course_id
	_build_arch(c)
	_build_warmups(c)
	refresh_crown()


func _build_arch(c: Dictionary) -> void:
	var accent: Color = c.accent
	var secondary: Color = c.secondary
	var mk := MeshKit.new()
	var pill_h := 4.8
	var span := 4.6

	# Biome-themed twin pillars & header beam!
	var p_col := accent
	var cap_col := secondary
	match course_id:
		"home_meadow":
			p_col = Color(0.68, 0.48, 0.30)
			cap_col = Color(0.32, 0.78, 0.42)
		"beach_bay":
			p_col = Color.WHITE
			cap_col = UiTheme.CORAL
		"mushroom_forest":
			p_col = Color(0.95, 0.92, 0.86)
			cap_col = Color(0.88, 0.30, 0.48)
		"candy_clouds":
			p_col = Color.WHITE
			cap_col = Color(0.98, 0.38, 0.56)
		"snowy_peaks":
			p_col = Color(0.58, 0.40, 0.26)
			cap_col = Color(0.92, 0.97, 1.0)
		"wizards_tower":
			p_col = Color(0.34, 0.26, 0.58)
			cap_col = RaceUiArt.GOLD_MID
		"fairy_ballet":
			p_col = Color(1.0, 0.74, 0.88)
			cap_col = RaceUiArt.GOLD_MID
		"jungle_forest":
			p_col = Color(0.54, 0.52, 0.42)
			cap_col = Color(0.28, 0.66, 0.32)
		"sky_castle":
			p_col = Color(0.98, 0.96, 0.92)
			cap_col = RaceUiArt.GOLD_MID

	for sx: float in [-1.0, 1.0]:
		var x := sx * span * 0.5
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), 0.42, 0.34, pill_h, 10, p_col)
		# Striped candy/beach bands or clover/vine rings.
		for k in 3:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 0.9 + float(k) * 1.35, 0)), 0.41, 0.41, 0.28, 10, cap_col)
		if course_id == "mushroom_forest":
			mk.dome(Transform3D(Basis.IDENTITY, Vector3(x, pill_h - 0.1, 0)), 1.05, 0.72, cap_col, 6, 12, Color.WHITE)
		else:
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(x, pill_h + 0.32, 0)), 0.46, cap_col, 6, 10)
	# Overhead arch beam + checkered pennants.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, pill_h, 0)), Vector3(span + 0.9, 0.55, 0.55), cap_col, p_col)
	for i in 8:
		var u := (float(i) + 0.5) / 8.0
		var fx := lerpf(-span * 0.44, span * 0.44, u)
		var fc := Color(0.16, 0.14, 0.24) if i % 2 == 0 else Color.WHITE
		mk.prism(Transform3D(Basis(Vector3.BACK, PI), Vector3(fx, pill_h - 0.30, 0.28)), Vector3(0.48, 0.44, 0.06), fc)

	# Glowing Checkered Launch Mat on the ground!
	for ix in 6:
		for iz in 3:
			var mc := Color(0.18, 0.16, 0.28) if (ix + iz) % 2 == 0 else Color.WHITE
			mk.box(Transform3D(Basis.IDENTITY, Vector3(-1.75 + float(ix) * 0.7, 0.04, -0.7 + float(iz) * 0.7)), Vector3(0.68, 0.08, 0.68), mc)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), Vector3(4.5, 0.06, 2.5), accent)
	mk.make_instance(self, "StartArchMesh")

	# Arch title sign.
	var sign_lbl := Label3D.new()
	sign_lbl.text = str(c.event_title)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign_lbl.font_size = 54
	sign_lbl.outline_size = 12
	sign_lbl.modulate = Color.WHITE
	sign_lbl.outline_modulate = accent.darkened(0.45)
	sign_lbl.pixel_size = 0.0068
	sign_lbl.position = Vector3(0, pill_h + 0.05, 0.34)
	add_child(sign_lbl, false, Node.INTERNAL_MODE_BACK)

	# Floating rotating Trophy Beacon high above the arch (visible from the beach!).
	_beacon = Node3D.new()
	_beacon.position = Vector3(0, pill_h + 2.2, 0)
	add_child(_beacon, false, Node.INTERNAL_MODE_BACK)
	var bmk := MeshKit.new()
	bmk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.45, 0)), 0.38, 0.56, 0.72, 10, RaceUiArt.GOLD_MID)
	bmk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.78, 0)), 0.44, 0.24, 0.35, 10, RaceUiArt.GOLD_DEEP)
	bmk.make_instance(_beacon, "TrophyBeacon")

	# Gold Crown Topper (lit when 1st place Gold Medal earned!).
	_crown_lit = Node3D.new()
	_crown_lit.position = Vector3(0, pill_h + 0.85, 0)
	add_child(_crown_lit, false, Node.INTERNAL_MODE_BACK)
	var cmk := MeshKit.new()
	cmk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.18, 0)), 0.52, 0.62, 0.38, 10, RaceUiArt.GOLD_MID)
	for k in 5:
		var a := TAU * float(k) / 5.0
		cmk.cylinder(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.5, 0.16, sin(a) * 0.5)), 0.14, 0.02, 0.42, 6, RaceUiArt.GOLD_LIGHT)
	cmk.make_instance(_crown_lit, "CrownLit")

	_crown_dim = Node3D.new()
	_crown_dim.position = Vector3(0, pill_h + 0.85, 0)
	add_child(_crown_dim, false, Node.INTERNAL_MODE_BACK)
	var dmk := MeshKit.new()
	dmk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.16, 0)), 0.48, 0.54, 0.30, 10, Color(0.68, 0.68, 0.76))
	dmk.make_instance(_crown_dim, "CrownDim")

	if not Engine.is_editor_hint():
		_crown_sparkles = CPUParticles3D.new()
		_crown_sparkles.position = Vector3(0, pill_h + 1.0, 0)
		_crown_sparkles.amount = 14
		_crown_sparkles.lifetime = 1.6
		_crown_sparkles.direction = Vector3.UP
		_crown_sparkles.spread = 45.0
		_crown_sparkles.initial_velocity_min = 0.8
		_crown_sparkles.initial_velocity_max = 1.8
		_crown_sparkles.gravity = Vector3.ZERO
		var qm := QuadMesh.new()
		qm.size = Vector2(0.18, 0.18)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.albedo_color = RaceUiArt.GOLD_LIGHT
		FxMat.sprite(qm, sm, "sparkle")
		_crown_sparkles.mesh = qm
		add_child(_crown_sparkles, false, Node.INTERNAL_MODE_BACK)


func _build_warmups(c: Dictionary) -> void:
	_warmups.clear()
	var rivals := RaceDefs.build_rivals_for(course_id)
	var count := 2
	for i in mini(count, rivals.size()):
		var r: Dictionary = rivals[i]
		var holder := Node3D.new()
		holder.position = Vector3(-3.3 if i == 0 else 3.3, 0.0, 0.8)
		holder.rotation.y = 0.45 if i == 0 else -0.45
		add_child(holder, false, Node.INTERNAL_MODE_BACK)
		var k := Kitten.new()
		var br := load("res://kittens/breeds/%s.tres" % str(r.breed)) as KittenBreed
		k.breed = br if br else KittenBreed.random()
		k.fur_quality = 1
		k.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 0.92
		holder.add_child(k)
		OutfitBuilder.dress(k, r.get("outfit", {}) as Dictionary)
		_warmups.append(k)
		var tag := Label3D.new()
		tag.text = str(r.name)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 34
		tag.outline_size = 9
		tag.modulate = RaceUiArt.GOLD_LIGHT if i == 0 else Color.WHITE
		tag.outline_modulate = Color(0.24, 0.16, 0.38)
		tag.pixel_size = 0.0052
		tag.position = Vector3(0, 1.32, 0)
		holder.add_child(tag)


func refresh_crown() -> void:
	var has_gold := not Engine.is_editor_hint() and RaceDefs.medal_for(course_id) == 1
	if _crown_lit:
		_crown_lit.visible = has_gold
	if _crown_dim:
		_crown_dim.visible = not has_gold
	if _crown_sparkles:
		_crown_sparkles.emitting = has_gold


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _beacon:
		_beacon.rotation.y += delta * 1.25
		_beacon.position.y = 7.0 + sin(_t * 2.4) * 0.22
	if _crown_lit and _crown_lit.visible:
		_crown_lit.rotation.y += delta * 1.4
	for i in _warmups.size():
		var k := _warmups[i]
		if is_instance_valid(k):
			var cyc := int(_t * 0.65 + float(i) * 1.5) % 3
			k.anim = Kitten.Anim.WAVE if cyc == 0 else (Kitten.Anim.STRETCH if cyc == 1 else Kitten.Anim.DANCE)


# ---------------------------------------------------------------------------
# Interactable Lifecycle & Storybook Menu UI
# ---------------------------------------------------------------------------

func begin(p: KittenPlayer) -> void:
	Sfx.play("chime", global_position, 1.15, -4.0)
	_selected_id = course_id
	_layer = CanvasLayer.new()
	_layer.layer = 5
	get_tree().current_scene.add_child(_layer)
	_build_ui(p)
	if p.controls:
		p.controls.block_rect = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)


func drive(p: KittenPlayer, _delta: float) -> void:
	p.kitten.anim = Kitten.Anim.SIT


func on_jump(_p: KittenPlayer) -> void:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if f is Button and root_ctrl and root_ctrl.is_ancestor_of(f):
		(f as Button).pressed.emit()
	elif _go_btn and is_instance_valid(_go_btn) and not _go_btn.disabled:
		_go_btn.pressed.emit()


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
	_go_btn = null
	_tab_btns.clear()
	_grid_btns.clear()


func _exit_tree() -> void:
	super()
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.disconnect(_fit_root)
	if _layer and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null
	root_ctrl = null
	_panel = null


func _fit_root() -> void:
	if root_ctrl and is_instance_valid(root_ctrl):
		root_ctrl.position = Vector2.ZERO
		root_ctrl.size = get_viewport().get_visible_rect().size


func launch_event(p: KittenPlayer, cid: String, cup_mode := false) -> void:
	if p == null:
		return
	if p.activity == self:
		p.end_activity()
	Sfx.play("swoosh", global_position, 1.25)
	RaceArena.enter(p, self, cid, cup_mode)


func select_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, 1)
	if rider and root_ctrl and is_instance_valid(root_ctrl):
		_rebuild_hub_tab(rider)


func _build_ui(p: KittenPlayer) -> void:
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(root_ctrl)
	_fit_root()
	if not get_viewport().size_changed.is_connected(_fit_root):
		get_viewport().size_changed.connect(_fit_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.07, 0.22, 0.52)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(dim)

	if course_id == "home_meadow":
		_build_hub_pavilion(p)
	else:
		_build_single_card(p)


# ---------------------------------------------------------------------------
# Outer Island: 1-Tap Storybook Race Card
# ---------------------------------------------------------------------------
func _build_single_card(p: KittenPlayer) -> void:
	var c := RaceDefs.get_course(course_id)
	var accent: Color = c.accent
	OutfitIcons.request(str(c.reward_item), true)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(minf(860.0, root_ctrl.size.x - 60.0), minf(520.0, root_ctrl.size.y - 60.0))
	_panel.add_theme_stylebox_override("panel", UiTheme.story_box(Color(1.0, 0.98, 0.94), accent, 34, 10.0, {
		"border_w": 4, "shadow": 24, "stitch": Color(accent.r, accent.g, accent.b, 0.45),
		"stitch_inset": 11.0, "dots": Color(accent.r, accent.g, accent.b, 0.07), "margin": 24.0}))
	root_ctrl.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_panel.add_child(vb)

	# Header: Format Pill + Folded Biome Ribbon + Coral Close button!
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vb.add_child(hdr)

	var fpill := _FormatPillCtrl.new()
	fpill.fmt = int(c.format)
	fpill.custom_minimum_size = Vector2(168, 46)
	fpill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(fpill)

	var rib := _GateRibbonCtrl.new()
	rib.text = str(c.event_title)
	rib.color = accent
	rib.custom_minimum_size = Vector2(360, 62)
	rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(rib)

	var close_btn := Button.new()
	close_btn.text = "Done"
	close_btn.custom_minimum_size = Vector2(118, 54)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(close_btn, UiTheme.CORAL, {"radius": 22, "depth": 6.0, "font_size": 20})
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		p.end_activity())
	hdr.add_child(close_btn)

	# Center Split Hero: Left Animated Course Art + Right Medal & Reward Showcase!
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(body)

	var art := _CourseHeroArt.new()
	art.course_id = course_id
	art.custom_minimum_size = Vector2(350, 290)
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(art)

	var info := _CourseInfoPanel.new()
	info.course_id = course_id
	info.custom_minimum_size = Vector2(410, 290)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(info)

	# Bottom Big Juicy "GO!" Button!
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(foot)

	_go_btn = Button.new()
	_go_btn.text = "GO!  START RACE"
	_go_btn.custom_minimum_size = Vector2(320, 66)
	UiTheme.style_button(_go_btn, UiTheme.MINT, {"radius": 28, "depth": 8.0, "font_size": 26, "stitch": true})
	_go_btn.pressed.connect(func() -> void:
		Sfx.play("click", null, 1.25)
		launch_event(p, course_id, false))
	foot.add_child(_go_btn)

	_spring_in(_panel)
	if Game.gamepad_mode:
		_go_btn.grab_focus.call_deferred()


# ---------------------------------------------------------------------------
# Home Meadow: 2-Tab Paw Prix Pavilion Board (Island Events + Whisker Cup)
# ---------------------------------------------------------------------------
func _build_hub_pavilion(p: KittenPlayer) -> void:
	for c in RaceDefs.COURSES:
		OutfitIcons.request(str(c.reward_item), false)
	OutfitIcons.request(RaceDefs.CUP_REWARD_ITEM, true)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var pw := minf(960.0, root_ctrl.size.x - 48.0)
	var ph := minf(610.0, root_ctrl.size.y - 44.0)
	_panel.custom_minimum_size = Vector2(pw, ph)
	_panel.add_theme_stylebox_override("panel", UiTheme.story_box(Color(1.0, 0.98, 0.93), RaceUiArt.GOLD_MID, 34, 10.0, {
		"border_w": 4, "shadow": 24, "stitch": Color(0.96, 0.68, 0.14, 0.48),
		"stitch_inset": 11.0, "dots": Color(1.0, 0.78, 0.24, 0.08), "margin": 22.0}))
	root_ctrl.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_panel.add_child(vb)

	# Header: Medals Pill + Folded Gold Title Ribbon + Done button!
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vb.add_child(hdr)

	var mpill := _MedalCountPill.new()
	mpill.count = RaceDefs.total_medals()
	mpill.custom_minimum_size = Vector2(158, 54)
	mpill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(mpill)

	var rib := _GateRibbonCtrl.new()
	rib.text = "Whisker Isles Paw Prix"
	rib.color = RaceUiArt.GOLD_MID
	rib.custom_minimum_size = Vector2(400, 62)
	rib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(rib)

	var close_btn := Button.new()
	close_btn.text = "Done"
	close_btn.custom_minimum_size = Vector2(118, 54)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(close_btn, UiTheme.CORAL, {"radius": 22, "depth": 6.0, "font_size": 20})
	close_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		p.end_activity())
	hdr.add_child(close_btn)

	# Squishy 2-Tab Selector Row!
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 16)
	vb.add_child(tabs)
	_tab_btns.clear()
	var tab_specs := [["Island Events (9)", UiTheme.MINT], ["3-Round Whisker Cup", UiTheme.LAVENDER]]
	for i in 2:
		var tb := Button.new()
		tb.text = str(tab_specs[i][0])
		tb.custom_minimum_size = Vector2(260, 48)
		var ti := i
		tb.pressed.connect(func() -> void:
			Sfx.play("click", null, 1.15)
			select_tab(ti))
		tabs.add_child(tb)
		_tab_btns.append(tb)

	_tab_content = Control.new()
	_tab_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_tab_content)

	_rebuild_hub_tab(p)
	_spring_in(_panel)


func _rebuild_hub_tab(p: KittenPlayer) -> void:
	for c in _tab_content.get_children():
		c.queue_free()
	_grid_btns.clear()
	_go_btn = null
	var tab_cols := [UiTheme.MINT, UiTheme.LAVENDER]
	for i in _tab_btns.size():
		var active_t := i == _active_tab
		var col: Color = tab_cols[i] if active_t else Color(0.84, 0.80, 0.90)
		UiTheme.style_button(_tab_btns[i], col, {"radius": 22, "depth": 6.0 if active_t else 3.0, "font_size": 19})

	if _active_tab == 0:
		_build_hub_events_grid(p)
	else:
		_build_hub_cup_view(p)


func _build_hub_events_grid(p: KittenPlayer) -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 12)
	_tab_content.add_child(vb)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)

	for c in RaceDefs.COURSES:
		var cid := str(c.id)
		var unlocked := RaceDefs.is_course_unlocked(cid)
		var accent: Color = c.accent
		var b := Button.new()
		b.name = "Event_" + cid
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(250, 96)
		b.text = ""
		var sel := cid == _selected_id
		_style_event_tile(b, accent, unlocked, sel)
		var tile_art := _EventTileArt.new()
		tile_art.course_id = cid
		tile_art.unlocked = unlocked
		tile_art.set_anchors_preset(Control.PRESET_FULL_RECT)
		tile_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tile_art)
		b.pressed.connect(func() -> void:
			Sfx.play("click", null, 1.2)
			if not unlocked:
				return
			if _selected_id == cid:
				launch_event(p, cid, false)
			else:
				_selected_id = cid
				_refresh_grid_selection())
		grid.add_child(b)
		_grid_btns[cid] = b

	# Bottom Gleaming Launch Strip (Selected Course + Reward Outfit + GO!)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 14)
	strip.custom_minimum_size = Vector2(0, 82)
	vb.add_child(strip)

	_preview_bar = _SelectedCourseStrip.new()
	_preview_bar.course_id = _selected_id
	_preview_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	strip.add_child(_preview_bar)

	_go_btn = Button.new()
	_go_btn.text = "GO!"
	_go_btn.custom_minimum_size = Vector2(180, 74)
	UiTheme.style_button(_go_btn, UiTheme.MINT, {"radius": 26, "depth": 7.0, "font_size": 28, "stitch": true})
	_go_btn.pressed.connect(func() -> void:
		Sfx.play("click", null, 1.25)
		launch_event(p, _selected_id, false))
	strip.add_child(_go_btn)
	if Game.gamepad_mode and _grid_btns.has(_selected_id):
		(_grid_btns[_selected_id] as Button).grab_focus.call_deferred()


func _style_event_tile(b: Button, accent: Color, unlocked: bool, sel: bool) -> void:
	var fill := accent.lerp(Color.WHITE, 0.78) if unlocked else Color(0.90, 0.89, 0.94)
	var rim := RaceUiArt.GOLD_MID if sel else (accent if unlocked else Color(0.76, 0.74, 0.84))
	var opts := {"border_w": 4 if sel else 3, "shadow": 8 if sel else 5, "margin": 6.0}
	if sel:
		opts["glow"] = Color(1.0, 0.84, 0.28, 0.42)
	b.add_theme_stylebox_override("normal", UiTheme.story_box(fill, rim, 22, 6.0, opts))
	var hov := opts.duplicate()
	hov["glow"] = Color(accent.r, accent.g, accent.b, 0.35)
	b.add_theme_stylebox_override("hover", UiTheme.story_box(fill.lightened(0.06), RaceUiArt.GOLD_MID, 22, 6.0, hov))
	var prs := opts.duplicate()
	prs["pressed"] = true
	b.add_theme_stylebox_override("pressed", UiTheme.story_box(fill.darkened(0.04), RaceUiArt.GOLD_MID, 22, 6.0, prs))
	b.add_theme_stylebox_override("focus", UiTheme.story_box(fill, RaceUiArt.GOLD_MID, 22, 6.0, {"ring_only": true}))


func _refresh_grid_selection() -> void:
	for c in RaceDefs.COURSES:
		var cid := str(c.id)
		if _grid_btns.has(cid):
			_style_event_tile(_grid_btns[cid] as Button, c.accent as Color, RaceDefs.is_course_unlocked(cid), cid == _selected_id)
	if _preview_bar and is_instance_valid(_preview_bar):
		_preview_bar.set("course_id", _selected_id)
		_preview_bar.queue_redraw()


func _build_hub_cup_view(p: KittenPlayer) -> void:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_content.add_child(vb)

	var cup_panel := _WhiskerCupShowcase.new()
	cup_panel.unlocked = RaceDefs.is_cup_unlocked()
	cup_panel.visited_count = RaceDefs.visited_outer_count()
	cup_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cup_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(cup_panel)

	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(brow)

	var unlocked := RaceDefs.is_cup_unlocked()
	_go_btn = Button.new()
	_go_btn.text = "START WHISKER CUP!" if unlocked else "Visit 2 Islands to Unlock (%d / 2)" % RaceDefs.visited_outer_count()
	_go_btn.disabled = not unlocked
	_go_btn.custom_minimum_size = Vector2(380, 64)
	UiTheme.style_button(_go_btn, RaceUiArt.GOLD_MID if unlocked else UiTheme.LAVENDER, {"radius": 28, "depth": 8.0, "font_size": 24, "stitch": true})
	_go_btn.pressed.connect(func() -> void:
		Sfx.play("click", null, 1.25)
		launch_event(p, "home_meadow", true))
	brow.add_child(_go_btn)
	if Game.gamepad_mode and unlocked:
		_go_btn.grab_focus.call_deferred()


func _spring_in(p_node: Control) -> void:
	p_node.modulate.a = 0.0
	p_node.scale = Vector2.ONE * 0.90
	(func() -> void:
		if is_instance_valid(p_node):
			p_node.pivot_offset = p_node.size * 0.5).call_deferred()
	var tw := p_node.create_tween().set_parallel(true)
	tw.tween_property(p_node, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(p_node, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------------------
# Custom Storybook UI Controls for RaceGate
# ---------------------------------------------------------------------------

class _GateRibbonCtrl extends Control:
	var text := ""
	var color := UiTheme.CORAL

	func _draw() -> void:
		UiTheme.draw_ribbon(self, Rect2(Vector2(28, 4), Vector2(size.x - 56, size.y - 16)), text, color, 26)


class _FormatPillCtrl extends Control:
	var fmt := 0

	func _draw() -> void:
		RaceUiArt.draw_format_pill(self, Rect2(Vector2.ZERO, size), fmt)


class _MedalCountPill extends Control:
	var count := 0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size - Vector2(0, 4))
		UiTheme.draw_story_rect(self, r, Color(1.0, 0.93, 0.68), RaceUiArt.GOLD_MID, 22, 5.0, {"shadow": 6})
		RaceUiArt.draw_medal(self, Vector2(28.0, r.size.y * 0.5 - 3.0), 14.0, 1, 0.0)
		draw_string(UiTheme.font_bold(), Vector2(52.0, r.size.y * 0.5 + 6.0), "%d / 9" % count, HORIZONTAL_ALIGNMENT_LEFT, size.x - 58.0, 22, Color(0.46, 0.28, 0.04))


class _CourseHeroArt extends Control:
	var course_id := "home_meadow"
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := RaceDefs.get_course(course_id)
		var art_r := Rect2(Vector2.ZERO, Vector2(size.x, size.y - 12.0))
		RaceUiArt.draw_course_art(self, art_r, course_id, _t)
		# Star Rival sticker pill tucked cleanly at bottom of illustration!
		var stars: Array = c.get("star_rivals", ["Mochi"])
		var rinfo := RaceDefs.get_rival(str(stars[0]))
		var sr := Rect2(Vector2(14.0, art_r.end.y - 54.0), Vector2(art_r.size.x - 28.0, 42.0))
		UiTheme.draw_story_rect(self, sr, Color(0.16, 0.11, 0.30, 0.88), RaceUiArt.GOLD_MID, 18, 4.0, {"border_w": 2, "shadow": 6, "sheen": 0.10})
		RaceUiArt.draw_cat_dot(self, Vector2(sr.position.x + 24.0, sr.position.y + 19.0), 11.0, rinfo.get("dot", UiTheme.CORAL), false)
		RaceUiArt.draw_sticker_text(self, UiTheme.font_bold(), Vector2(sr.position.x + 44.0, sr.position.y + 26.0),
			"vs %s & 7 Rival Cats!" % str(stars[0]), HORIZONTAL_ALIGNMENT_LEFT, sr.size.x - 54.0, 17, Color.WHITE, Color(0.10, 0.06, 0.20), 4)


class _CourseInfoPanel extends Control:
	var course_id := "home_meadow"
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := RaceDefs.get_course(course_id)
		var accent: Color = c.accent
		var fb := UiTheme.font_bold()
		var fr := UiTheme.font_regular()
		var medal := RaceDefs.medal_for(course_id)
		var best := RaceDefs.best_record(course_id)

		# 1. Best Medal & Record Plaque.
		var mr := Rect2(Vector2(0, 0), Vector2(size.x, 86.0))
		UiTheme.draw_story_rect(self, mr, Color(0.96, 0.94, 0.99), accent.lerp(Color.WHITE, 0.35), 22, 5.0, {"border_w": 3, "shadow": 5})
		RaceUiArt.draw_medal(self, Vector2(44.0, 40.0), 26.0, medal, _t)
		var m_lbl := "Gold Champion!" if medal == 1 else ("Silver Medalist!" if medal == 2 else ("Bronze Medalist!" if medal == 3 else "No Medal Yet"))
		draw_string(fb, Vector2(84.0, 34.0), m_lbl, HORIZONTAL_ALIGNMENT_LEFT, size.x - 150.0, 20, UiTheme.INK)
		draw_string(fr, Vector2(84.0, 60.0), "Best: " + RaceDefs.format_record(course_id, best), HORIZONTAL_ALIGNMENT_LEFT, size.x - 150.0, 17, Color(0.42, 0.32, 0.52))
		RaceUiArt.draw_crown(self, Vector2(size.x - 42.0, 40.0), 0.78, medal == 1)

		# 2. First-Win Top-3 Outfit & Badge Showcase!
		var rr := Rect2(Vector2(0, 96.0), Vector2(size.x, 118.0))
		var rid := str(c.reward_item)
		var owned := Game.owned.has(rid)
		UiTheme.draw_story_rect(self, rr, Color(1.0, 0.95, 0.80), RaceUiArt.GOLD_MID, 22, 5.0, {"border_w": 3, "shadow": 6})
		RaceUiArt.draw_outfit_medallion(self, Vector2(58.0, rr.position.y + 56.0), 38.0, rid, _t, owned)
		var item := OutfitCatalog.get_item(rid)
		draw_string(fb, Vector2(110.0, rr.position.y + 32.0), "TOP-3 REWARD" if not owned else "REWARD OWNED!", HORIZONTAL_ALIGNMENT_LEFT, size.x - 122.0, 14, UiTheme.MINT.darkened(0.2) if owned else UiTheme.CORAL.darkened(0.15))
		draw_string(fb, Vector2(110.0, rr.position.y + 60.0), str(item.get("name", rid)), HORIZONTAL_ALIGNMENT_LEFT, size.x - 122.0, 21, UiTheme.INK)
		draw_string(fr, Vector2(110.0, rr.position.y + 88.0), "Badge: %s" % str(c.badge_title), HORIZONTAL_ALIGNMENT_LEFT, size.x - 122.0, 16, Color(0.44, 0.32, 0.54))

		# 3. 3 Mini Visual Tip Pills!
		var tips: Array = c.get("tips", [])
		if not tips.is_empty():
			var gap := 8.0
			var tw := (size.x - gap * float(tips.size() - 1)) / float(tips.size())
			for i in tips.size():
				var tr := Rect2(Vector2(float(i) * (tw + gap), 226.0), Vector2(tw, 56.0))
				UiTheme.draw_story_rect(self, tr, accent.lerp(Color.WHITE, 0.84), accent, 16, 4.0, {"border_w": 2, "shadow": 4})
				RaceUiArt.draw_tip_icon(self, str(tips[i][0]), Vector2(tr.position.x + 18.0, tr.position.y + 26.0), 11.0, accent)
				draw_string(fb, Vector2(tr.position.x + 33.0, tr.position.y + 31.0), str(tips[i][1]), HORIZONTAL_ALIGNMENT_LEFT, tw - 36.0, 13, UiTheme.INK)


class _EventTileArt extends Control:
	var course_id := "home_meadow"
	var unlocked := true

	func _draw() -> void:
		var c := RaceDefs.get_course(course_id)
		var fb := UiTheme.font_bold()
		var fr := UiTheme.font_regular()
		# Mini bespoke course art thumbnail on left!
		var thumb := Rect2(Vector2(8.0, 9.0), Vector2(64.0, size.y - 22.0))
		if unlocked:
			RaceUiArt.draw_course_art(self, thumb, course_id, 0.0)
		else:
			UiTheme.draw_story_rect(self, thumb, Color(0.80, 0.78, 0.88), Color.WHITE, 14, 3.0, {"shadow": 2, "border_w": 2})
			draw_string(fb, thumb.position + Vector2(0, thumb.size.y * 0.5 + 8.0), "?", HORIZONTAL_ALIGNMENT_CENTER, thumb.size.x, 28, Color(0.55, 0.50, 0.68))

		var tx := 79.0
		var tw := (size.x - 116.0) if unlocked else (size.x - 88.0)
		draw_string(fb, Vector2(tx, 34.0), str(c.event_title), HORIZONTAL_ALIGNMENT_LEFT, tw, 15, UiTheme.INK if unlocked else Color(0.50, 0.46, 0.60))
		var sub := str(c.island_title) + " · " + str(c.format_label) if unlocked else ("Visit " + str(c.island_title) + "!")
		draw_string(fr, Vector2(tx, 57.0), sub, HORIZONTAL_ALIGNMENT_LEFT, tw, 12, Color(0.42, 0.34, 0.54))

		# Earned vector medal pin at right!
		if unlocked:
			var medal := RaceDefs.medal_for(course_id)
			RaceUiArt.draw_medal(self, Vector2(size.x - 22.0, size.y * 0.5 - 3.0), 14.0, medal, 0.0)


class _SelectedCourseStrip extends Control:
	var course_id := "home_meadow"
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := RaceDefs.get_course(course_id)
		var accent: Color = c.accent
		var fb := UiTheme.font_bold()
		var fr := UiTheme.font_regular()
		var r := Rect2(Vector2.ZERO, size)
		UiTheme.draw_story_rect(self, r, Color(0.98, 0.96, 1.0), accent, 24, 5.0, {"border_w": 3, "shadow": 6})
		var rid := str(c.reward_item)
		RaceUiArt.draw_outfit_medallion(self, Vector2(44.0, (r.size.y - 5.0) * 0.5), 28.0, rid, _t, Game.owned.has(rid))
		draw_string(fb, Vector2(88.0, 32.0), "%s  (%s)" % [str(c.event_title), str(c.format_label)], HORIZONTAL_ALIGNMENT_LEFT, size.x - 210.0, 20, UiTheme.INK)
		var item := OutfitCatalog.get_item(rid)
		var best_s := RaceDefs.format_record(course_id, RaceDefs.best_record(course_id))
		draw_string(fr, Vector2(88.0, 56.0), "Best: %s  ·  Prize: %s" % [best_s, str(item.get("name", rid))], HORIZONTAL_ALIGNMENT_LEFT, size.x - 210.0, 16, Color(0.40, 0.30, 0.54))
		RaceUiArt.draw_medal(self, Vector2(size.x - 42.0, (r.size.y - 5.0) * 0.5), 20.0, RaceDefs.medal_for(course_id), _t)


class _WhiskerCupShowcase extends Control:
	var unlocked := false
	var visited_count := 0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var fb := UiTheme.font_bold()
		var fr := UiTheme.font_regular()
		# Left: Animated Whisker Cup Art!
		var art_r := Rect2(Vector2(4, 4), Vector2(size.x * 0.36, size.y - 12.0))
		RaceUiArt.draw_course_art(self, art_r, "whisker_cup", _t)

		# Right: 3-Round Journey Track + Champion Grand Prize!
		var rx := art_r.end.x + 18.0
		var rw := size.x - rx - 4.0
		var tr := Rect2(Vector2(rx, 4.0), Vector2(rw, 152.0))
		UiTheme.draw_story_rect(self, tr, Color(0.97, 0.95, 1.0), UiTheme.LAVENDER, 24, 5.0, {"border_w": 3, "shadow": 6})
		draw_string(fb, Vector2(rx + 20.0, 34.0), "3 Back-to-Back Rounds · Most Cup Points Wins!", HORIZONTAL_ALIGNMENT_LEFT, rw - 40.0, 19, UiTheme.INK)
		var stages := [["Round 1", "Obstacle Run", UiTheme.MINT], ["Round 2", "Survival / Points", UiTheme.AQUA], ["Round 3", "Crown Finale!", RaceUiArt.GOLD_MID]]
		var sw := (rw - 60.0) / 3.0
		for i in 3:
			var sr := Rect2(Vector2(rx + 18.0 + float(i) * (sw + 12.0), 50.0), Vector2(sw, 82.0))
			var scol: Color = stages[i][2]
			UiTheme.draw_story_rect(self, sr, scol.lerp(Color.WHITE, 0.80), scol, 18, 4.0, {"border_w": 2, "shadow": 4})
			draw_string(fb, Vector2(sr.position.x, sr.position.y + 32.0), str(stages[i][0]), HORIZONTAL_ALIGNMENT_CENTER, sw, 18, scol.darkened(0.45))
			draw_string(fr, Vector2(sr.position.x, sr.position.y + 58.0), str(stages[i][1]), HORIZONTAL_ALIGNMENT_CENTER, sw, 15, UiTheme.INK)

		# Grand Prize: Silver Toy Jetpack!
		var pr := Rect2(Vector2(rx, 168.0), Vector2(rw, size.y - 178.0))
		var won := Game.has_flag("whisker_cup_won")
		UiTheme.draw_story_rect(self, pr, Color(1.0, 0.94, 0.76), RaceUiArt.GOLD_MID, 24, 6.0, {"border_w": 3, "shadow": 6})
		RaceUiArt.draw_outfit_medallion(self, Vector2(rx + 66.0, pr.get_center().y - 3.0), 42.0, RaceDefs.CUP_REWARD_ITEM, _t, won)
		draw_string(fb, Vector2(rx + 124.0, pr.position.y + 38.0), "CUP CHAMPION PRIZE!" if not won else "WHISKER CUP CHAMPION!", HORIZONTAL_ALIGNMENT_LEFT, rw - 138.0, 16, UiTheme.MINT.darkened(0.2) if won else UiTheme.CORAL.darkened(0.15))
		draw_string(fb, Vector2(rx + 124.0, pr.position.y + 70.0), "Silver Toy Jetpack", HORIZONTAL_ALIGNMENT_LEFT, rw - 138.0, 24, UiTheme.INK)
		draw_string(fr, Vector2(rx + 124.0, pr.position.y + 100.0), "1st = 8 pts · 2nd = 7 pts · 3rd = 6 pts ...  + Champion Badge!", HORIZONTAL_ALIGNMENT_LEFT, rw - 138.0, 15, Color(0.44, 0.32, 0.54))
