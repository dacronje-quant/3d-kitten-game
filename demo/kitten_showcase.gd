extends Node3D
## Kitten showcase and Kitten Maker preview.
##
## Drag to orbit, scroll or pinch to zoom, and tap a kitten to edit it. The Kitten
## Maker panel is generated from KittenBreed's exported properties, so new
## breed knobs show up automatically.
##
## Screenshot mode (for docs/CI):
##   godot --path . -- --shot=out.png [--focus=Siamese] [--anim=sit] [--yaw=20]
##        [--pitch=-12] [--dist=1.1] [--quality=3] [--noui] [--frames=40] [--meow]

const BREED_DIR := "res://kittens/breeds/"
const ANIM_NAMES: PackedStringArray = ["Idle", "Walk", "Run", "Sit", "Loaf", "Sleep", "Jump"]
const GALLERY_ANIMS := [Kitten.Anim.IDLE, Kitten.Anim.SIT, Kitten.Anim.IDLE, Kitten.Anim.LOAF,
	Kitten.Anim.SIT, Kitten.Anim.IDLE, Kitten.Anim.SIT, Kitten.Anim.SLEEP]
const ACCENT := Color(0.96, 0.55, 0.42)

## Show just this breed (file name without .tres) on a turntable instead of the whole gallery.
@export var only_breed := ""

var kittens: Array[Kitten] = []
var presets: Array[KittenBreed] = []
var labels: Dictionary = {}   # Kitten -> Label3D
var focus: Kitten
var cam: Camera3D

var _target := Vector3(0.0, 0.1, -0.8)
var _target_goal := Vector3(0.0, 0.1, -0.8)
var _yaw := 0.0
var _pitch := -0.36
var _dist := 4.5
var _dist_goal := 4.5
var _dragging := false
var _drag_moved := 0.0
var _touches: Dictionary = {}
var _pinch_last := 0.0

var _ui: Control
var _maker: PanelContainer
var _maker_box: VBoxContainer
var _title: Label
var _toast: Label
var _toast_time := 0.0
var _anim_buttons: Array[Button] = []
var _rebuild_pending := false

var _shot: Dictionary = {}
var _frames := 0
var _shot_done := false


func _ready() -> void:
	_parse_args()
	_setup_world()
	_load_presets()
	_spawn_lineup()
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.02
	add_child(cam)
	for k in kittens:
		if k.anim != Kitten.Anim.SLEEP:
			k.look_target = cam
	_setup_ui()
	if kittens.size() == 1:
		set_focus(kittens[0])
		_target = _target_goal
		_dist = _dist_goal
	_apply_shot_args()
	_update_camera(1.0)


# ---------------------------------------------------------------------------
# World
# ---------------------------------------------------------------------------

func _setup_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.66, 0.95)
	sky_mat.sky_horizon_color = Color(0.95, 0.88, 0.92)
	sky_mat.ground_horizon_color = Color(0.78, 0.8, 0.7)
	sky_mat.ground_bottom_color = Color(0.45, 0.55, 0.42)
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.87)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 10.0
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20.0, 140.0, 0.0)
	fill.light_color = Color(0.75, 0.82, 1.0)
	fill.light_energy = 0.4
	add_child(fill)

	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 9.0
	disc.bottom_radius = 9.0
	disc.height = 0.1
	disc.radial_segments = 96
	ground.mesh = disc
	ground.position.y = -0.05
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.46, 0.64, 0.4)
	gm.roughness = 1.0
	ground.material_override = gm
	add_child(ground)


func _load_presets() -> void:
	var dir := DirAccess.open(BREED_DIR)
	if dir == null:
		push_error("No breed folder at " + BREED_DIR)
		return
	if only_breed != "":
		var only := load(BREED_DIR + only_breed + ".tres") as KittenBreed
		if only:
			presets.append(only)
			return
	for f in dir.get_files():
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres") or file.ends_with(".res"):
			var br := load(BREED_DIR + file) as KittenBreed
			if br:
				presets.append(br)
	presets.sort_custom(func(a: KittenBreed, b: KittenBreed) -> bool: return a.sort_order < b.sort_order)


func _spawn_lineup() -> void:
	var per_row := 6
	var pedestal_mat := StandardMaterial3D.new()
	pedestal_mat.albedo_color = Color(0.86, 0.78, 0.7)
	pedestal_mat.roughness = 0.85
	var ped_mesh := CylinderMesh.new()
	ped_mesh.top_radius = 0.3
	ped_mesh.bottom_radius = 0.32
	ped_mesh.height = 0.05
	ped_mesh.radial_segments = 48
	for i in presets.size():
		var row := i / per_row
		var col := i % per_row
		var pos := Vector3((col - (per_row - 1) * 0.5) * 0.7 + (row % 2) * 0.35, 0.0, -row * 0.95)
		if presets.size() == 1:
			pos = Vector3.ZERO
		var ped := MeshInstance3D.new()
		ped.mesh = ped_mesh
		ped.material_override = pedestal_mat
		ped.position = pos + Vector3(0.0, 0.025, 0.0)
		add_child(ped)
		var k := Kitten.new()
		k.breed = presets[i]
		k.position = pos + Vector3(0.0, 0.05, 0.0)
		k.anim = GALLERY_ANIMS[i % GALLERY_ANIMS.size()]
		k.rotation.y = deg_to_rad(randf_range(-12.0, 12.0))
		add_child(k)
		kittens.append(k)
		var label := Label3D.new()
		label.text = presets[i].display_name
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.0014
		label.font_size = 40
		label.outline_size = 10
		label.modulate = Color(0.32, 0.22, 0.2)
		label.outline_modulate = Color(1.0, 0.97, 0.92)
		label.no_depth_test = false
		add_child(label)
		labels[k] = label
		_place_label(k)


func _place_label(k: Kitten) -> void:
	var label: Label3D = labels.get(k)
	if label:
		label.text = k.get_breed().display_name
		label.position = k.position + Vector3(0.0, k.get_head_height() + 0.17 * k.get_breed().size, 0.0)


# ---------------------------------------------------------------------------
# Camera and input
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _rebuild_pending and focus:
		_rebuild_pending = false
		focus.rebuild()
		_place_label(focus)
	_update_camera(delta)
	_hide_occluders()
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time, 0.0, 1.0)
	if not _shot.is_empty() and not _shot_done:
		_frames += 1
		if _frames >= int(_shot.get("frames", 45)):
			_shot_done = true
			_take_screenshot()


func _update_camera(delta: float) -> void:
	var k := 1.0 - exp(-delta * 6.0)
	_target = _target.lerp(_target_goal, k)
	_dist = lerpf(_dist, _dist_goal, k)
	var basis := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	cam.position = _target + basis * Vector3(0.0, 0.0, _dist)
	cam.look_at(_target)


## While editing, hide kittens that sit between the camera and the focused kitten.
func _hide_occluders() -> void:
	var focus_d := cam.global_position.distance_to(_target) if focus else INF
	for k in kittens:
		var show := true
		if focus and k != focus:
			show = cam.global_position.distance_to(k.global_position) > focus_d + 0.15
		if k.has_meta("solo_hidden"):
			show = false
		k.visible = show
		var label: Label3D = labels.get(k)
		if label:
			label.visible = show and (focus == null or k == focus)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch_last = 0.0
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var d: float = (pts[0] as Vector2).distance_to(pts[1])
			if _pinch_last > 0.0:
				_dist_goal = clampf(_dist_goal * _pinch_last / d, 0.35, 9.0)
			_pinch_last = d
			_drag_moved = 99.0
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = true
				_drag_moved = 0.0
			else:
				_dragging = false
				if _drag_moved < 6.0:
					_pick(event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_dist_goal = maxf(0.35, _dist_goal * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_dist_goal = minf(9.0, _dist_goal * 1.1)
	elif event is InputEventMouseMotion and _dragging and _touches.size() < 2:
		_drag_moved += event.relative.length()
		_yaw -= event.relative.x * 0.006
		_pitch = clampf(_pitch - event.relative.y * 0.005, -1.2, 0.15)


func _pick(screen_pos: Vector2) -> void:
	var best: Kitten = null
	var best_d := 120.0
	for k in kittens:
		var p := k.global_position + Vector3.UP * k.get_head_height() * 0.6
		if cam.is_position_behind(p):
			continue
		var d := cam.unproject_position(p).distance_to(screen_pos)
		if d < best_d:
			best_d = d
			best = k
	if best:
		set_focus(best)


func set_focus(k: Kitten) -> void:
	if k == null and kittens.size() == 1:
		k = kittens[0]
	focus = k
	if k == null:
		_target_goal = Vector3(0.0, 0.1, -0.8)
		_dist_goal = 4.5
		_maker.visible = false
		_title.text = "Whisker Isles · Kitten Gallery"
		_update_anim_buttons()
		return
	if not k.has_meta("own_breed"):
		k.breed = k.get_breed().duplicate()
		k.set_meta("own_breed", true)
	_target_goal = k.global_position + Vector3(0.0, k.get_head_height() * 0.62, 0.0)
	_dist_goal = 0.9 * k.get_breed().size + 0.25
	_maker.visible = true
	_title.text = "Kitten Maker · " + k.get_breed().display_name
	_build_maker()
	_update_anim_buttons()


# ---------------------------------------------------------------------------
# UI
# ---------------------------------------------------------------------------

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = _make_theme()
	layer.add_child(_ui)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16
	top.offset_right = -16
	top.offset_top = 12
	top.add_theme_constant_override("separation", 8)
	_ui.add_child(top)
	_title = Label.new()
	_title.text = "Whisker Isles · Kitten Gallery"
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color(0.3, 0.2, 0.18))
	_title.add_theme_color_override("font_outline_color", Color(1, 0.97, 0.92))
	_title.add_theme_constant_override("outline_size", 8)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)

	for i in ANIM_NAMES.size():
		var b := Button.new()
		b.text = ANIM_NAMES[i]
		b.toggle_mode = true
		b.pressed.connect(_on_anim.bind(i))
		top.add_child(b)
		_anim_buttons.append(b)
	top.add_child(_button("Meow", _on_meow))
	top.add_child(_button("Random", _on_random))
	var quality := OptionButton.new()
	for q in ["Fur: Off", "Fur: Mobile", "Fur: Medium", "Fur: High"]:
		quality.add_item(q)
	quality.select(2)
	quality.item_selected.connect(func(idx: int) -> void:
		for k in kittens:
			k.fur_quality = idx)
	top.add_child(quality)
	top.add_child(_button("Gallery", func() -> void: set_focus(null)))

	_maker = PanelContainer.new()
	_maker.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_maker.offset_left = 16
	_maker.offset_top = 70
	_maker.offset_bottom = -16
	_maker.custom_minimum_size.x = 380
	_maker.visible = false
	_ui.add_child(_maker)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_maker.add_child(scroll)
	_maker_box = VBoxContainer.new()
	_maker_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_maker_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_maker_box)

	var hint := Label.new()
	hint.text = "Drag to orbit · scroll/pinch to zoom · tap a kitten to customise it"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -18
	hint.offset_bottom = -12
	hint.add_theme_color_override("font_color", Color(0.3, 0.22, 0.2, 0.8))
	_ui.add_child(hint)

	_toast = Label.new()
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast.offset_bottom = -48
	_toast.add_theme_font_size_override("font_size", 22)
	_toast.add_theme_color_override("font_color", Color(0.3, 0.2, 0.18))
	_toast.add_theme_color_override("font_outline_color", Color(1, 0.97, 0.92))
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.modulate.a = 0.0
	_ui.add_child(_toast)
	_update_anim_buttons()


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 17
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(1.0, 0.97, 0.92, 0.9)
	panel.set_corner_radius_all(18)
	panel.set_content_margin_all(14)
	panel.shadow_color = Color(0.3, 0.2, 0.15, 0.18)
	panel.shadow_size = 10
	t.set_stylebox("panel", "PanelContainer", panel)
	var btn := StyleBoxFlat.new()
	btn.bg_color = Color(1.0, 0.96, 0.9, 0.95)
	btn.set_corner_radius_all(14)
	btn.set_content_margin_all(9)
	btn.content_margin_left = 14
	btn.content_margin_right = 14
	var hover := btn.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1.0, 0.88, 0.8)
	var pressed := btn.duplicate() as StyleBoxFlat
	pressed.bg_color = ACCENT
	for cls in ["Button", "OptionButton"]:
		t.set_stylebox("normal", cls, btn)
		t.set_stylebox("hover", cls, hover)
		t.set_stylebox("pressed", cls, pressed)
		t.set_stylebox("hover_pressed", cls, pressed)
		t.set_stylebox("focus", cls, StyleBoxEmpty.new())
		t.set_color("font_color", cls, Color(0.32, 0.22, 0.2))
		t.set_color("font_hover_color", cls, Color(0.32, 0.22, 0.2))
		t.set_color("font_pressed_color", cls, Color.WHITE)
		t.set_color("font_hover_pressed_color", cls, Color.WHITE)
	t.set_color("font_color", "Label", Color(0.32, 0.22, 0.2))
	return t


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	return b


func _update_anim_buttons() -> void:
	var current: int = focus.anim if focus else -1
	for i in _anim_buttons.size():
		_anim_buttons[i].set_pressed_no_signal(i == current)


func _targets() -> Array[Kitten]:
	if focus:
		return [focus]
	return kittens


func _on_anim(i: int) -> void:
	var targets := _targets()
	for k in targets:
		k.anim = i as Kitten.Anim
		k.look_target = null if i == Kitten.Anim.SLEEP else cam
	_update_anim_buttons()


func _on_meow() -> void:
	var targets := _targets()
	for k in targets:
		k.meow()


func _on_random() -> void:
	if focus == null:
		set_focus(kittens[randi() % kittens.size()])
	var br := KittenBreed.random()
	focus.breed = br
	focus.set_meta("own_breed", true)
	_place_label(focus)
	set_focus(focus)


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = 3.0


func _build_maker() -> void:
	for c in _maker_box.get_children():
		c.queue_free()
	var br := focus.get_breed()

	var presets_row := OptionButton.new()
	presets_row.add_item("Start from breed…")
	for p in presets:
		presets_row.add_item(p.display_name)
	presets_row.item_selected.connect(func(idx: int) -> void:
		if idx > 0:
			focus.breed = presets[idx - 1].duplicate()
			_place_label(focus)
			set_focus(focus))
	_maker_box.add_child(presets_row)

	var actions := HBoxContainer.new()
	actions.add_child(_button("Save .tres", _on_save))
	actions.add_child(_button("New coat seed", func() -> void:
		focus.get_breed().coat_seed = randi() % 10000
		focus.refresh_materials()))
	_maker_box.add_child(actions)

	for p in br.get_property_list():
		if p.usage & PROPERTY_USAGE_GROUP:
			if p.name == "Resource":
				continue
			var h := Label.new()
			h.text = p.name
			h.add_theme_font_size_override("font_size", 20)
			h.add_theme_color_override("font_color", ACCENT.darkened(0.25))
			_maker_box.add_child(h)
			continue
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_EDITOR):
			continue
		var prop: String = p.name
		if prop in ["description", "sort_order"]:
			continue
		var row := HBoxContainer.new()
		var name_label := Label.new()
		name_label.text = prop.capitalize()
		name_label.custom_minimum_size.x = 140
		name_label.clip_text = true
		row.add_child(name_label)
		var value: Variant = br.get(prop)
		match p.type:
			TYPE_FLOAT:
				var parts: PackedStringArray = String(p.hint_string).split(",")
				var slider := HSlider.new()
				slider.min_value = float(parts[0]) if parts.size() > 0 else 0.0
				slider.max_value = float(parts[1]) if parts.size() > 1 else 1.0
				slider.step = float(parts[2]) if parts.size() > 2 else 0.01
				slider.value = value
				slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				var num := Label.new()
				num.text = "%.2f" % value
				num.custom_minimum_size.x = 44
				slider.value_changed.connect(func(v: float) -> void:
					num.text = "%.2f" % v
					_set_prop(prop, v))
				row.add_child(slider)
				row.add_child(num)
			TYPE_INT:
				if p.hint == PROPERTY_HINT_ENUM:
					var opt := OptionButton.new()
					var items: PackedStringArray = String(p.hint_string).split(",")
					for idx in items.size():
						var item := items[idx].split(":")
						opt.add_item(item[0].capitalize(), int(item[1]) if item.size() > 1 else idx)
					opt.select(opt.get_item_index(int(value)))
					opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					opt.item_selected.connect(func(idx: int) -> void: _set_prop(prop, opt.get_item_id(idx)))
					row.add_child(opt)
				else:
					var spin := SpinBox.new()
					spin.max_value = 9999
					spin.value = value
					spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					spin.value_changed.connect(func(v: float) -> void: _set_prop(prop, int(v)))
					row.add_child(spin)
			TYPE_COLOR:
				var picker := ColorPickerButton.new()
				picker.color = value
				picker.edit_alpha = false
				picker.custom_minimum_size = Vector2(120, 30)
				picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				picker.color_changed.connect(func(c: Color) -> void: _set_prop(prop, c))
				row.add_child(picker)
			TYPE_STRING:
				var edit := LineEdit.new()
				edit.text = value
				edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				edit.text_changed.connect(func(s: String) -> void:
					_set_prop(prop, s)
					_title.text = "Kitten Maker · " + s
					_place_label(focus))
				row.add_child(edit)
			_:
				row.free()
				continue
		_maker_box.add_child(row)


func _set_prop(prop: String, value: Variant) -> void:
	if focus == null:
		return
	var br := focus.get_breed()
	br.set(prop, value)
	if prop == "display_name":
		return
	if br.is_material_prop(prop):
		focus.refresh_materials()
	else:
		_rebuild_pending = true
	if prop == "size":
		_target_goal = focus.global_position + Vector3(0.0, focus.get_head_height() * 0.62, 0.0)


func _on_save() -> void:
	if focus == null:
		return
	var br := focus.get_breed()
	DirAccess.make_dir_recursive_absolute("user://kitten_maker")
	var path := "user://kitten_maker/%s.tres" % br.display_name.to_snake_case()
	var err := ResourceSaver.save(br, path)
	if err == OK:
		_show_toast("Saved " + ProjectSettings.globalize_path(path))
	else:
		_show_toast("Save failed (%s)" % error_string(err))


# ---------------------------------------------------------------------------
# Screenshot mode
# ---------------------------------------------------------------------------

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var kv := a.substr(2).split("=", true, 1)
			_shot[kv[0]] = kv[1]
		elif a.begins_with("--"):
			_shot[a.substr(2)] = true
	if not _shot.has("shot"):
		_shot.clear()


func _apply_shot_args() -> void:
	if _shot.is_empty():
		return
	if _shot.has("quality"):
		for k in kittens:
			k.fur_quality = int(_shot.quality)
	if _shot.has("focus"):
		var want := str(_shot.focus).to_lower().replace("_", " ")
		for k in kittens:
			if k.get_breed().display_name.to_lower() == want:
				set_focus(k)
				_target = _target_goal
				_dist = _dist_goal
	if _shot.has("anim"):
		var idx := Array(ANIM_NAMES).map(func(s: String) -> String: return s.to_lower()).find(str(_shot.anim).to_lower())
		if idx >= 0:
			var targets := _targets()
			for k in targets:
				k.anim = idx as Kitten.Anim
			_update_anim_buttons()
	if _shot.has("yaw"):
		_yaw = deg_to_rad(float(_shot.yaw))
	if _shot.has("pitch"):
		_pitch = deg_to_rad(float(_shot.pitch))
	if _shot.has("dist"):
		_dist_goal = float(_shot.dist)
		_dist = _dist_goal
	if _shot.has("solo") and focus:
		for n in get_children():
			if n != focus and (n is Kitten or n is Label3D or (n is MeshInstance3D and (n as MeshInstance3D).mesh is CylinderMesh and n.position.y > 0.0)):
				n.visible = false
				n.set_meta("solo_hidden", true)
		focus.position.y = 0.0
		_target_goal.y -= 0.05
		_target = _target_goal
	if _shot.has("noui"):
		_ui.visible = false
	if _shot.has("meow"):
		for k in kittens:
			k.meow()


func _take_screenshot() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := str(_shot.shot)
	var err := img.save_png(path)
	print("screenshot ", path, " -> ", error_string(err))
	get_tree().quit()
