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

const WARMUPS := 2
## The level ground it needs: room for the mat and for the cats beside it.
const GROUND_RADIUS := 3.9

@export var course_id := "home_meadow"

## Build it a part per frame (its island is arriving); `built` says when it's all there.
var gradual := false
signal built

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
var _window: _CourseWindow
var _page_scale := 1.0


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
	if gradual:
		await _build_arch(c)
		await _build_warmups(c)
	else:
		_build_arch(c)
		_build_warmups(c)
	refresh_crown()
	built.emit()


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

	mk.jitter = 0.0
	for sx: float in [-1.0, 1.0]:
		var x := sx * span * 0.5
		# Fat striped balloon pillars on a round foot.
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, -0.1, 0)), 0.72, 0.60, 0.42, 20, cap_col)
		for k in 7:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 0.30 + float(k) * 0.64, 0)), 0.42, 0.42, 0.64, 18, p_col if k % 2 == 0 else cap_col, false)
		if course_id == "mushroom_forest":
			mk.dome(Transform3D(Basis.IDENTITY, Vector3(x, pill_h - 0.1, 0)), 1.05, 0.78, cap_col, 8, 22, Color.WHITE)
			for k in 5:
				var a := TAU * float(k) / 5.0
				mk.sphere(Transform3D(Basis.IDENTITY, Vector3(x + cos(a) * 0.62, pill_h + 0.42, sin(a) * 0.62)), 0.17, Color.WHITE, 6, 10)
		else:
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(x, pill_h + 0.18, 0)), 0.62, secondary if course_id != "mushroom_forest" else cap_col, 12, 20)
	# Overhead arch beam + checkered pennants.
	var lay := Basis(Vector3.BACK, -PI * 0.5)
	for i in 9:
		mk.cylinder(Transform3D(lay, Vector3(-span * 0.5 + span * float(i) / 9.0, pill_h + 0.06, 0)), 0.44, 0.44, span / 9.0, 18, cap_col if i % 2 == 0 else p_col, false)
	for i in 10:
		var u := (float(i) + 0.5) / 10.0
		var fx := lerpf(-span * 0.42, span * 0.42, u)
		var fc := Color(0.17, 0.14, 0.26) if i % 2 == 0 else Color.WHITE
		mk.prism(Transform3D(Basis(Vector3.BACK, PI), Vector3(fx, pill_h - 0.34, 0.0)), Vector3(0.38, 0.46, 0.08), fc)

	# Glowing Checkered Launch Mat on the ground!
	for ix in 6:
		for iz in 3:
			var mc := Color(0.18, 0.16, 0.28) if (ix + iz) % 2 == 0 else Color.WHITE
			mk.box(Transform3D(Basis.IDENTITY, Vector3(-1.75 + float(ix) * 0.7, 0.04, -0.7 + float(iz) * 0.7)), Vector3(0.70, 0.08, 0.70), mc)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), Vector3(4.5, 0.06, 2.5), accent)
	add_child(MeshKit.low_step(Vector2(4.5, 2.5), 0.08), false, Node.INTERNAL_MODE_BACK)
	var arch := mk.make_instance(self, "StartArchMesh")
	arch.material_override = RaceCourses.toy_material()
	if gradual:
		await get_tree().process_frame

	# The event's name in balloon letters, riding on the beam.
	var sign3 := Text3D.make(str(c.event_title), 0.62, Color.WHITE, accent.darkened(0.48), 0.18, span + 1.6, 0.2)
	sign3.position = Vector3(0, pill_h + 0.06, 0.62)
	add_child(sign3, false, Node.INTERNAL_MODE_BACK)
	if gradual:
		await get_tree().process_frame

	# Floating rotating Trophy Beacon high above the arch (visible from the beach!).
	_beacon = Node3D.new()
	_beacon.position = Vector3(0, pill_h + 2.5, 0)
	add_child(_beacon, false, Node.INTERNAL_MODE_BACK)
	var cup := Text3D.trophy()
	cup.scale = Vector3.ONE * 0.85
	_beacon.add_child(cup)
	if gradual:
		await get_tree().process_frame

	# Gold Crown Topper (lit when 1st place Gold Medal earned!): it sits on the cup.
	_crown_lit = Node3D.new()
	_crown_lit.position = Vector3(0, 1.45, 0)
	_beacon.add_child(_crown_lit)
	var cr := Text3D.crown()
	cr.scale = Vector3.ONE * 0.62
	_crown_lit.add_child(cr)
	if gradual:
		await get_tree().process_frame

	# Until then the cup waits on an empty cushion.
	_crown_dim = Node3D.new()
	_crown_dim.position = Vector3(0, pill_h + 0.62, 0)
	add_child(_crown_dim, false, Node.INTERNAL_MODE_BACK)
	var dmk := MeshKit.new()
	dmk.jitter = 0.0
	dmk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.36, 1.0)), Vector3(0, 0.10, 0)), 0.62, accent.lightened(0.2), 10, 18)
	dmk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 0.34, 0)), 0.11, RaceUiArt.GOLD_MID, 6, 10)
	var dmi := dmk.make_instance(_crown_dim, "Cushion", false)
	dmi.material_override = RaceCourses.toy_material()

	if not Engine.is_editor_hint():
		_crown_sparkles = CPUParticles3D.new()
		_crown_sparkles.position = Vector3(0, pill_h + 2.6, 0)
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


## The coats of the two cats beside the arch.
static func warmup_breeds(course: String) -> Array[KittenBreed]:
	var out: Array[KittenBreed] = []
	for r: Dictionary in RaceDefs.build_rivals_for(course).slice(0, WARMUPS):
		out.append(load("res://kittens/breeds/%s.tres" % str(r.breed)) as KittenBreed)
	return out


func _build_warmups(_c: Dictionary) -> void:
	_warmups.clear()
	var rivals := RaceDefs.build_rivals_for(course_id)
	for i in mini(WARMUPS, rivals.size()):
		if gradual:
			await get_tree().process_frame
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
		tag.font = UiTheme.font_bold()
		tag.font_size = 44
		tag.outline_size = 14
		tag.modulate = RaceUiArt.GOLD_LIGHT if i == 0 else Color.WHITE
		tag.outline_modulate = Color(0.24, 0.16, 0.38)
		tag.pixel_size = 0.0044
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
		_beacon.position.y = 7.1 + sin(_t * 2.4) * 0.22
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
	_window = null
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
	var c := RaceDefs.get_course(course_id)
	root_ctrl.add_child(UiTheme.backdrop((c.accent as Color).lerp(Color(0.60, 0.62, 1.0), 0.35)))
	if course_id == "home_meadow":
		_build_hub_pavilion(p)
	else:
		_build_single_card(p)


## The page every race menu is printed on. Returns it, centred, `want` big (or
## as much as fits); everything on it is laid out in its own coordinates.
func _page(want: Vector2, rim: Color) -> Control:
	var vp := root_ctrl.size
	var safe := UiTheme.safe_margins(get_viewport())
	var k := minf(1.0, minf((vp.x - safe.x - safe.z - 24.0) / want.x, (vp.y - safe.y - safe.w - 24.0) / want.y))
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = want
	_panel.size = want
	_panel.position = (vp - want) * 0.5
	# Small screens shrink the whole page instead of squeezing what's on it.
	_page_scale = k
	_panel.add_theme_stylebox_override("panel", UiTheme.story_box(Color(1.0, 0.98, 0.94), rim, 40, 14.0, {
		"border_w": 5, "shadow": 30, "stitch": Color(rim.r, rim.g, rim.b, 0.50),
		"stitch_inset": 13.0, "dots": Color(rim.r, rim.g, rim.b, 0.07), "margin": 0.0}))
	root_ctrl.add_child(_panel)
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(page)
	return page


func _close_btn(page: Control, p: KittenPlayer, at: Vector2) -> void:
	var b := UiTheme.close_button()
	b.position = at - b.custom_minimum_size * 0.5
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		p.end_activity())
	page.add_child(b)


func _big_go(page: Control, r: Rect2, picture: String, text: String, col: Color, fs: int) -> Button:
	var b := KidUi.make_icon_pill(picture, text, col, func() -> void: pass, r.size, fs, true)
	b.position = r.position
	page.add_child(b)
	# It breathes, so little ones see where to tap.
	b.pivot_offset = r.size * 0.5
	var tw := b.create_tween().set_loops()
	tw.tween_property(b, "scale", Vector2.ONE * 1.035, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(b, "scale", Vector2.ONE, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return b


# ---------------------------------------------------------------------------
# Outer Island: 1-Tap Storybook Race Card
# ---------------------------------------------------------------------------
func _build_single_card(p: KittenPlayer) -> void:
	var c := RaceDefs.get_course(course_id)
	var accent: Color = c.accent
	OutfitIcons.request(str(c.reward_item), true)
	var sz := Vector2(1120, 700)
	var page := _page(sz, accent)

	var win := _CourseWindow.new()
	win.position = Vector2(34, 92)
	win.size = Vector2(590, 448)
	page.add_child(win)
	win.show_course(course_id)

	var head := _PageHead.new()
	head.size = Vector2(sz.x, 110)
	head.title = str(c.event_title)
	head.color = accent
	head.fmt = int(c.format)
	page.add_child(head)
	_close_btn(page, p, Vector2(sz.x - 48, 46))

	var info := _CourseInfoPanel.new()
	info.position = Vector2(652, 100)
	info.size = Vector2(434, 440)
	info.course_id = course_id
	page.add_child(info)

	_go_btn = _big_go(page, Rect2(330, 572, 460, 96), "play", "GO!", UiTheme.MINT, 54)
	_go_btn.pressed.connect(func() -> void:
		Sfx.play("click", null, 1.25)
		launch_event(p, course_id, false))
	_spring_in(_panel)
	if Game.gamepad_mode:
		_go_btn.grab_focus.call_deferred()


# ---------------------------------------------------------------------------
# Home Meadow: 2-Tab Paw Prix Pavilion Board (Island Events + Whisker Cup)
# ---------------------------------------------------------------------------
func _build_hub_pavilion(p: KittenPlayer) -> void:
	for c in RaceDefs.COURSES:
		OutfitIcons.request(str(c.reward_item), false)
		UiStage.shot("course:" + str(c.id))
	OutfitIcons.request(RaceDefs.CUP_REWARD_ITEM, true)
	var sz := Vector2(1320, 800)
	var page := _page(sz, RaceUiArt.GOLD_MID)

	var head := _PageHead.new()
	head.size = Vector2(sz.x, 110)
	head.title = "Paw Prix"
	head.color = RaceUiArt.GOLD_MID
	head.fmt = -1
	head.medals = RaceDefs.total_medals()
	page.add_child(head)
	_close_btn(page, p, Vector2(sz.x - 50, 48))

	_tab_btns.clear()
	for i in 2:
		var tb := Button.new()
		tb.position = Vector2(802 + i * 192, 26)
		tb.custom_minimum_size = Vector2(180, 68)
		var tc := _TabPicture.new()
		tc.name = "Picture"
		tc.kind = ["flag", "trophy"][i]
		tc.num = ["9", "3"][i]
		tc.set_anchors_preset(Control.PRESET_FULL_RECT)
		tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_child(tc)
		tb.size = tb.custom_minimum_size
		var ti := i
		tb.pressed.connect(func() -> void:
			Sfx.play("click", null, 1.15)
			select_tab(ti))
		page.add_child(tb)
		_tab_btns.append(tb)

	_tab_content = Control.new()
	_tab_content.position = Vector2(0, 104)
	_tab_content.size = Vector2(sz.x, sz.y - 104)
	_tab_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_tab_content)
	_rebuild_hub_tab(p)
	_spring_in(_panel)


func _rebuild_hub_tab(p: KittenPlayer) -> void:
	for c in _tab_content.get_children():
		c.queue_free()
	_grid_btns.clear()
	_go_btn = null
	_window = null
	_preview_bar = null
	var tab_cols := [UiTheme.MINT, UiTheme.LAVENDER]
	for i in _tab_btns.size():
		var on := i == _active_tab
		UiTheme.style_button(_tab_btns[i], tab_cols[i] if on else Color(0.90, 0.87, 0.95), {"radius": 30, "depth": 9.0 if on else 4.0, "font_size": 24})
		var tc := _tab_btns[i].get_node("Picture") as _TabPicture
		tc.on = on
		tc.col = tab_cols[i]
		tc.queue_redraw()
	if _active_tab == 0:
		_build_hub_events_grid(p)
	else:
		_build_hub_cup_view(p)


func _build_hub_events_grid(p: KittenPlayer) -> void:
	# Left: the chosen event, live. Right: all nine as little 3D postcards.
	_window = _CourseWindow.new()
	_window.position = Vector2(34, 6)
	_window.size = Vector2(560, 396)
	_tab_content.add_child(_window)
	_window.show_course(_selected_id)

	_preview_bar = _SelectedCourseStrip.new()
	_preview_bar.position = Vector2(34, 418)
	_preview_bar.size = Vector2(560, 128)
	_preview_bar.course_id = _selected_id
	_tab_content.add_child(_preview_bar)

	_go_btn = _big_go(_tab_content, Rect2(104, 562, 420, 98), "play", "GO!", UiTheme.MINT, 54)
	_go_btn.pressed.connect(func() -> void:
		Sfx.play("click", null, 1.25)
		launch_event(p, _selected_id, false))

	var cell := Vector2(218, 208)
	var gap := 12.0
	var i := 0
	for c in RaceDefs.COURSES:
		var cid := str(c.id)
		var unlocked := RaceDefs.is_course_unlocked(cid)
		var b := Button.new()
		b.name = "Event_" + cid
		b.position = Vector2(614 + float(i % 3) * (cell.x + gap), 4 + float(i / 3) * (cell.y + gap))
		b.custom_minimum_size = cell
		b.size = cell
		b.pivot_offset = cell * 0.5
		_style_event_tile(b, c.accent as Color, unlocked, cid == _selected_id)
		var art := _EventTileArt.new()
		art.course_id = cid
		art.unlocked = unlocked
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(art)
		b.pressed.connect(func() -> void:
			if not unlocked:
				# A gentle "not yet": the postcard shakes its head.
				Sfx.play("click", null, 0.7)
				var tw := b.create_tween()
				for a: float in [0.05, -0.05, 0.03, 0.0]:
					tw.tween_property(b, "rotation", a, 0.06)
				return
			Sfx.play("click", null, 1.2)
			if _selected_id == cid:
				launch_event(p, cid, false)
			else:
				_selected_id = cid
				_refresh_grid_selection())
		_tab_content.add_child(b)
		_grid_btns[cid] = b
		# They deal themselves out one after another.
		b.scale = Vector2.ONE * 0.6
		b.modulate.a = 0.0
		var tw := b.create_tween().set_parallel(true)
		tw.tween_property(b, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.04 * i)
		tw.tween_property(b, "modulate:a", 1.0, 0.16).set_delay(0.04 * i)
		i += 1
	if Game.gamepad_mode and _grid_btns.has(_selected_id):
		(_grid_btns[_selected_id] as Button).grab_focus.call_deferred()


func _style_event_tile(b: Button, accent: Color, unlocked: bool, sel: bool) -> void:
	var fill := accent.lerp(Color.WHITE, 0.62) if unlocked else accent.lerp(Color(0.93, 0.91, 0.98), 0.66)
	var rim := RaceUiArt.GOLD_MID if sel else (Color.WHITE if unlocked else Color(0.97, 0.96, 1.0))
	var depth := 9.0 if unlocked else 6.0
	var opts := {"border_w": 6 if sel else 4, "shadow": 12 if unlocked else 8, "margin": 6.0, "lip": accent.darkened(0.12) if unlocked else accent.lerp(Color(0.74, 0.71, 0.84), 0.60)}
	if sel:
		opts["glow"] = Color(1.0, 0.84, 0.28, 0.55)
	b.add_theme_stylebox_override("normal", UiTheme.story_box(fill, rim, 28, depth, opts))
	var hov := opts.duplicate()
	hov["glow"] = Color(accent.r, accent.g, accent.b, 0.45)
	b.add_theme_stylebox_override("hover", UiTheme.story_box(fill.lightened(0.08), RaceUiArt.GOLD_MID if unlocked else rim, 28, depth, hov))
	var prs := opts.duplicate()
	prs["pressed"] = true
	b.add_theme_stylebox_override("pressed", UiTheme.story_box(fill.darkened(0.04), RaceUiArt.GOLD_MID, 28, depth, prs))
	b.add_theme_stylebox_override("focus", UiTheme.story_box(fill, RaceUiArt.GOLD_MID, 28, depth, {"ring_only": true}))


func _refresh_grid_selection() -> void:
	for c in RaceDefs.COURSES:
		var cid := str(c.id)
		if _grid_btns.has(cid):
			_style_event_tile(_grid_btns[cid] as Button, c.accent as Color, RaceDefs.is_course_unlocked(cid), cid == _selected_id)
	if _window and is_instance_valid(_window):
		_window.show_course(_selected_id)
	if _preview_bar and is_instance_valid(_preview_bar):
		_preview_bar.set("course_id", _selected_id)
		_preview_bar.queue_redraw()


func _build_hub_cup_view(p: KittenPlayer) -> void:
	_window = _CourseWindow.new()
	_window.position = Vector2(34, 6)
	_window.size = Vector2(560, 540)
	_tab_content.add_child(_window)
	_window.show_course("whisker_cup")

	var unlocked := RaceDefs.is_cup_unlocked()
	var show := _WhiskerCupShowcase.new()
	show.position = Vector2(624, 4)
	show.size = Vector2(660, 544)
	_tab_content.add_child(show)
	var prize := UiStage.make("outfit:" + RaceDefs.CUP_REWARD_ITEM)
	prize.position = Vector2(624 + 190, 4 + 268)
	prize.size = Vector2(280, 270)
	_tab_content.add_child(prize)

	_go_btn = _big_go(_tab_content, Rect2(400, 564, 520, 96), "trophy", "GO!", RaceUiArt.GOLD_MID, 54)
	_go_btn.disabled = not unlocked
	if not unlocked:
		# Two stamps to collect first: one for each island she visits.
		(_go_btn.get_node("Glint") as CanvasItem).visible = false
		(_go_btn.get_node("Pill") as CanvasItem).visible = false
		var stamps := Control.new()
		stamps.set_anchors_preset(Control.PRESET_FULL_RECT)
		stamps.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamps.draw.connect(func() -> void: KidUi.draw_stamp_slots(stamps, Rect2(Vector2.ZERO, stamps.size), RaceDefs.visited_outer_count(), 2))
		_go_btn.add_child(stamps)
	_go_btn.pressed.connect(func() -> void:
		Sfx.play("click", null, 1.25)
		launch_event(p, "home_meadow", true))
	if Game.gamepad_mode and unlocked:
		_go_btn.grab_focus.call_deferred()


func _spring_in(p_node: Control) -> void:
	var k := _page_scale
	p_node.modulate.a = 0.0
	p_node.pivot_offset = p_node.size * 0.5
	p_node.scale = Vector2(0.80, 0.70) * k
	p_node.rotation = -0.05
	var tw := p_node.create_tween().set_parallel(true)
	tw.tween_property(p_node, "modulate:a", 1.0, 0.16)
	tw.tween_property(p_node, "scale:x", k, 0.40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p_node, "scale:y", k, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p_node, "rotation", 0.0, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------------------
# Custom Storybook UI Controls for RaceGate
# ---------------------------------------------------------------------------

## Big balloon title across the top of the page, with the event's badge.
class _PageHead extends Control:
	var title := ""
	var color := UiTheme.CORAL
	var fmt := -1
	var medals := -1
	var _seen := -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		if UiStage.version != _seen:
			_seen = UiStage.version
			queue_redraw()

	func _draw() -> void:
		var x := 44.0
		if medals >= 0:
			var t := UiStage.shot("trophy")
			if t:
				draw_texture_rect(t, Rect2(26, -26, 132, 132), false)
			else:
				RaceUiArt.draw_trophy(self, Vector2(92, 46), 1.5)
			x = 170.0
		var room := 520.0 if medals >= 0 else size.x - 330.0
		var fs := 58
		var tw := UiTheme.font_bold().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if tw > room:
			fs = int(fs * room / tw)
			tw = room
		UiTheme.draw_puffy(self, Vector2(x, 52 + fs * 0.34), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color.lerp(Color.WHITE, 0.12), color.darkened(0.58), {"sticker": true})
		if fmt >= 0:
			KidUi.draw_format_badge(self, Vector2(x + tw + 62.0, 50.0), 32.0, fmt)
		if medals >= 0:
			var r := Rect2(Vector2(x + tw + 30.0, 24.0), Vector2(176, 58))
			UiTheme.draw_story_rect(self, r, Color(1.0, 0.92, 0.64), Color.WHITE, 28, 6.0, {"shadow": 8, "border_w": 4})
			RaceUiArt.draw_medal(self, r.position + Vector2(36, 25), 22.0, 1, 0.0)
			UiTheme.draw_puffy(self, r.position + Vector2(66, 36), "%d / 9" % medals, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE, Color(0.56, 0.32, 0.04))


## A picture window with a live 3D slice of the course floating out of it.
class _CourseWindow extends Control:
	var course_id := ""
	var _stage: UiStage
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_course(cid: String) -> void:
		if cid == course_id:
			return
		course_id = cid
		if _stage and is_instance_valid(_stage):
			var old := _stage
			var tw0 := old.create_tween().set_parallel(true)
			tw0.tween_property(old, "modulate:a", 0.0, 0.12)
			tw0.tween_property(old, "scale", Vector2.ONE * 0.85, 0.12)
			tw0.chain().tween_callback(old.queue_free)
		_stage = UiStage.make("course:" + cid)
		# Taller than its window: the top of the scene breaks out of the frame.
		_stage.position = Vector2(-8, -30)
		_stage.size = size + Vector2(16, 34)
		_stage.pivot_offset = _stage.size * Vector2(0.5, 0.8)
		add_child(_stage)
		_stage.scale = Vector2.ONE * 0.55
		_stage.modulate.a = 0.0
		var tw := _stage.create_tween().set_parallel(true)
		tw.tween_property(_stage, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_stage, "modulate:a", 1.0, 0.18)
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		RaceUiArt.draw_course_sky(self, Rect2(Vector2.ZERO, size), course_id, _t)
		if not UiStage.enabled():
			RaceUiArt.draw_course_art(self, Rect2(Vector2.ZERO, size), course_id, _t)


## Beside the window: her medal, the prize turning in its spotlight, and three
## pictures of what's in the course.
class _CourseInfoPanel extends Control:
	var course_id := "home_meadow"
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c := RaceDefs.get_course(course_id)
		var st := UiStage.make("outfit:" + str(c.reward_item))
		st.position = Vector2(size.x * 0.5 + 22.0, 34)
		st.size = Vector2(176, 206)
		add_child(st)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := RaceDefs.get_course(course_id)
		var accent: Color = c.accent
		var w := (size.x - 18.0) * 0.5
		var h := 272.0
		# Her best medal here.
		var mr := Rect2(Vector2.ZERO, Vector2(w, h))
		UiTheme.draw_story_rect(self, mr, accent.lerp(Color.WHITE, 0.76), Color.WHITE, 34, 10.0, {"border_w": 5, "shadow": 12})
		var medal := RaceDefs.medal_for(course_id)
		var mc := mr.get_center() - Vector2(0, 6)
		if medal > 0:
			_rays(mc, 96.0, Color.WHITE)
		RaceUiArt.draw_medal(self, mc, 76.0, medal, _t)
		# The prize, and whether she has it.
		var pr := Rect2(Vector2(w + 18.0, 0), Vector2(w, h))
		var rid := str(c.reward_item)
		var owned := Game.owned.has(rid)
		UiTheme.draw_story_rect(self, pr, Color(1.0, 0.92, 0.64), RaceUiArt.GOLD_MID, 34, 10.0, {"border_w": 5, "shadow": 12})
		_rays(pr.get_center() - Vector2(0, 6), 100.0, Color(1.0, 0.80, 0.26))
		if not UiStage.enabled():
			RaceUiArt.draw_outfit_medallion(self, pr.get_center(), 60.0, rid, _t, owned)
		var bc := Vector2(pr.end.x - 30.0, 30.0)
		if owned:
			UiTheme.draw_gloss_circle(self, bc, 24.0, UiTheme.MINT, Color.WHITE)
			KidUi.draw_icon(self, "check", bc, 15.0, Color.WHITE)
		else:
			KidUi.draw_icon(self, "gift", bc + Vector2(-4, 2), 27.0, UiTheme.CORAL)
		# 3 picture tips.
		var tips: Array = c.get("tips", [])
		var gap := 12.0
		var tw := (size.x - gap * 2.0) / 3.0
		for i in mini(tips.size(), 3):
			var tr := Rect2(Vector2(float(i) * (tw + gap), h + 20.0), Vector2(tw, size.y - h - 22.0))
			UiTheme.draw_story_rect(self, tr, accent.lerp(Color.WHITE, 0.72), Color.WHITE, 30, 9.0, {"border_w": 5, "shadow": 10, "lip": accent.darkened(0.08)})
			var tc := tr.get_center() + Vector2(0, -4.0 + sin(_t * 2.4 + float(i)) * 2.5)
			UiTheme.draw_gloss_circle(self, tc, 48.0, accent, Color.WHITE)
			RaceUiArt.draw_tip_glyph(self, str(tips[i][0]), tc, 48.0)

	func _rays(c: Vector2, r: float, col: Color) -> void:
		for i in 12:
			var a := TAU * float(i) / 12.0 + _t * 0.35
			draw_polygon(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a + 0.22), sin(a + 0.22)) * r]), PackedColorArray([Color(col, 0.60), Color(col, 0.0), Color(col, 0.0)]))


## "9 races" / "3 in a cup" on the tabs.
class _TabPicture extends Control:
	var kind := "flag"
	var num := "9"
	var on := true
	var col := UiTheme.MINT

	func _process(_d: float) -> void:
		if kind == "trophy" and _seen != UiStage.version:
			_seen = UiStage.version
			queue_redraw()
	var _seen := -1

	func _draw() -> void:
		var cy := (size.y - (9.0 if on else 4.0)) * 0.5
		KidUi.draw_icon(self, kind, Vector2(size.x * 0.5 - 30.0, cy), 25.0 if kind == "trophy" else 21.0, RaceUiArt.GOLD_MID if kind == "trophy" else (Color.WHITE if on else Color(0.62, 0.56, 0.76)))
		UiTheme.draw_puffy(self, Vector2(size.x * 0.5 + 8.0, cy + 15.0), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color.WHITE, col.darkened(0.55) if on else Color(0.52, 0.46, 0.66), {"shadow": 0.1})


## One event in the grid: a 3D postcard with its badge and medal.
class _EventTileArt extends Control:
	var course_id := "home_meadow"
	var unlocked := true
	var _seen := -1

	func _process(_d: float) -> void:
		if UiStage.version != _seen:
			_seen = UiStage.version
			queue_redraw()

	func _draw() -> void:
		var pic := Rect2(Vector2(11, 11), Vector2(size.x - 22.0, size.y - 32.0))
		if not unlocked:
			# A peek at it through the mist, the island's landmark and a padlock.
			var tint: Color = KidUi.BIOME_TINTS.get(course_id, UiTheme.LAVENDER)
			var peek := UiStage.shot("course:" + course_id)
			if peek:
				draw_texture_rect(peek, Rect2(pic.get_center() - Vector2(92, 98), Vector2(184, 184)), false, Color(1, 1, 1, 0.42))
			UiTheme.draw_gloss_circle(self, Vector2(36, 36), 27.0, tint, Color.WHITE)
			KidUi.draw_icon(self, course_id, Vector2(36, 36), 17.0, tint.lerp(Color.WHITE, 0.80))
			KidUi.draw_lock_pin(self, pic.end - Vector2(26, 26), 30.0)
			return
		RaceUiArt.draw_course_sky(self, pic, course_id, 0.0, 20)
		var t := UiStage.shot("course:" + course_id)
		var s := 196.0
		var pr := Rect2(Vector2(pic.get_center().x - s * 0.5, pic.get_center().y - s * 0.5 - 8.0), Vector2(s, s))
		if t:
			draw_texture_rect(t, Rect2(pr.position + Vector2(0, 6), pr.size), false, Color(0.10, 0.06, 0.24, 0.20))
			draw_texture_rect(t, pr, false)
		elif not UiStage.enabled():
			RaceUiArt.draw_course_art(self, pic, course_id, 0.0)
		KidUi.draw_format_badge(self, Vector2(30, 30), 23.0, int(RaceDefs.get_course(course_id).format))
		var medal := RaceDefs.medal_for(course_id)
		if medal > 0:
			RaceUiArt.draw_medal(self, Vector2(size.x - 32.0, 34.0), 32.0, medal, 0.0)


class _SelectedCourseStrip extends Control:
	var course_id := "home_meadow"
	var _t := 0.0
	var _seen := -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := RaceDefs.get_course(course_id)
		var accent: Color = c.accent
		UiTheme.draw_story_rect(self, Rect2(Vector2.ZERO, size), accent.lerp(Color.WHITE, 0.76), Color.WHITE, 36, 10.0, {"border_w": 5, "shadow": 12})
		var rid := str(c.reward_item)
		var owned := Game.owned.has(rid)
		RaceUiArt.draw_outfit_medallion(self, Vector2(72.0, 58.0), 48.0, rid, _t, owned)
		if not owned:
			KidUi.draw_icon(self, "gift", Vector2(114.0, 24.0), 19.0, UiTheme.CORAL)
		var title := str(c.event_title)
		var fs := UiTheme.fit_size(title, 44, size.x - 260.0)
		UiTheme.draw_puffy(self, Vector2(142.0, 58.0 + fs * 0.36), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, accent.lerp(Color.WHITE, 0.10), accent.darkened(0.60), {"sticker": true, "shadow": 0.1})
		RaceUiArt.draw_medal(self, Vector2(size.x - 60.0, 58.0), 44.0, RaceDefs.medal_for(course_id), _t)


## Flag, then rings, then crown: three stepping stones up to the grand prize.
class _WhiskerCupShowcase extends Control:
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var stages := [["flag", UiTheme.MINT], ["target", UiTheme.AQUA], ["crown", RaceUiArt.GOLD_MID]]
		var at: Array[Vector2] = []
		for i in 3:
			at.append(Vector2(110.0 + float(i) * 220.0, 150.0 - float(i) * 22.0))
		for i in 2:
			for d in 4:
				var p := at[i].lerp(at[i + 1], (float(d) + 1.6) / 6.2)
				UiTheme.draw_gloss_circle(self, p, 9.0, Color(0.80, 0.70, 1.0), Color.WHITE, false, 0.0, 2.0)
		for i in 3:
			var col: Color = stages[i][1]
			var c := at[i] + Vector2(0, sin(_t * 2.2 + float(i) * 0.9) * 4.0)
			UiTheme.draw_gloss_circle(self, c, 74.0, col, Color.WHITE, false, 0.35)
			KidUi.draw_icon(self, stages[i][0], c, 44.0, Color.WHITE)
			UiTheme.draw_gloss_circle(self, c + Vector2(-54, -52), 25.0, Color(1.0, 0.98, 0.94), col)
			UiTheme.draw_puffy(self, c + Vector2(-84, -41), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 60.0, 32, col, col.darkened(0.55), {"shadow": 0.0})
		# The grand prize.
		var pr := Rect2(Vector2(0.0, 260.0), Vector2(size.x, size.y - 262.0))
		UiTheme.draw_story_rect(self, pr, Color(1.0, 0.92, 0.66), RaceUiArt.GOLD_MID, 40, 12.0, {"border_w": 6, "shadow": 14})
		var pc := pr.get_center() - Vector2(0, 6)
		for i in 16:
			var a := TAU * float(i) / 16.0 + _t * 0.3
			draw_polygon(PackedVector2Array([pc, pc + Vector2(cos(a), sin(a)) * 132.0, pc + Vector2(cos(a + 0.20), sin(a + 0.20)) * 132.0]), PackedColorArray([Color(1.0, 0.76, 0.20, 0.65), Color(1.0, 0.82, 0.30, 0.0), Color(1.0, 0.82, 0.30, 0.0)]))
		if not UiStage.enabled():
			RaceUiArt.draw_outfit_medallion(self, pc, 80.0, RaceDefs.CUP_REWARD_ITEM, _t, false)
		KidUi.draw_icon(self, "trophy", pc + Vector2(-226, 0), 84.0, RaceUiArt.GOLD_MID)
		if Game.has_flag("whisker_cup_won"):
			UiTheme.draw_gloss_circle(self, pc + Vector2(226, 0), 52.0, UiTheme.MINT, Color.WHITE)
			KidUi.draw_icon(self, "check", pc + Vector2(226, 0), 32.0, Color.WHITE)
		else:
			KidUi.draw_icon(self, "gift", pc + Vector2(226, 0), 62.0 + sin(_t * 3.0) * 3.0, UiTheme.CORAL)
