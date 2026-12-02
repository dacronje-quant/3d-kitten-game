class_name CatCreatorUI
extends Control
## Start-of-game (and anytime) Cat Creator screen for Whisker Isles, in the
## game's Storybook Glass look and made for little hands:
##
## - First launch: opens straight into the Cat Creator so she designs her dream
##   kitten right away, on a glowing little stage in sunny Home Meadow.
## - Returning launch: a Welcome card with her saved kitten, a big Play button
##   and an Edit My Cat button.
## - Everything is a big picture button: breeds show a little cat face painted in
##   that breed's colours, colours are round paint drops, poses are cat icons.
## - Drag on the open right side to spin the kitten, pinch / wheel to zoom.

signal play_pressed
signal cancelled
signal breed_edited

const ACCENT := Color(0.96, 0.50, 0.48)
const MINT := Color(0.24, 0.76, 0.54)
const INK := Color(0.28, 0.20, 0.24)
const CREAM := Color(1.0, 0.97, 0.95, 0.95)
const SOFT_INK := Color(0.52, 0.40, 0.48)

const CUTE_NAMES: PackedStringArray = [
	"Mochi", "Luna", "Muffin", "Biscuit", "Peach", "Clover", "Maple",
	"Starlight", "Coco", "Pip", "Daisy", "Marshmallow", "Noodle", "Waffles", "Sunny",
]

const FUR_COLORS: Array[Color] = [
	Color(0.95, 0.58, 0.24),  # Ginger
	Color(0.98, 0.91, 0.78),  # Cream
	Color(0.98, 0.97, 0.96),  # Snow White
	Color(0.10, 0.09, 0.12),  # Midnight
	Color(0.28, 0.28, 0.32),  # Charcoal
	Color(0.48, 0.54, 0.64),  # Russian Blue
	Color(0.62, 0.44, 0.28),  # Chestnut
	Color(0.36, 0.23, 0.17),  # Chocolate
	Color(0.76, 0.77, 0.80),  # Silver
	Color(0.86, 0.66, 0.42),  # Caramel
	Color(1.00, 0.78, 0.64),  # Peach
	Color(0.78, 0.68, 0.96),  # Lavender
	Color(1.00, 0.70, 0.82),  # Blossom Pink
	Color(0.62, 0.84, 0.98),  # Sky Blue
]

const MARK_COLORS: Array[Color] = [
	Color(0.62, 0.26, 0.08),  # Deep Ginger
	Color(0.12, 0.10, 0.12),  # Jet Black
	Color(0.26, 0.16, 0.10),  # Espresso
	Color(0.42, 0.30, 0.22),  # Mocha
	Color(0.34, 0.36, 0.44),  # Slate
	Color(0.95, 0.58, 0.24),  # Marmalade
	Color(0.98, 0.92, 0.80),  # Warm Cream
	Color(0.98, 0.97, 0.96),  # Pure White
	Color(0.92, 0.45, 0.62),  # Rose Pink
	Color(0.54, 0.42, 0.82),  # Plum
	Color(0.32, 0.64, 0.88),  # Ocean Blue
	Color(0.98, 0.78, 0.28),  # Honey Gold
]

const EYE_COLORS: Array[Color] = [
	Color(0.30, 0.72, 1.00),  # Sky Blue
	Color(0.36, 0.82, 0.42),  # Emerald
	Color(0.98, 0.74, 0.18),  # Golden Amber
	Color(0.94, 0.48, 0.14),  # Copper
	Color(0.66, 0.76, 0.28),  # Hazel
	Color(0.68, 0.46, 0.98),  # Violet
	Color(0.98, 0.50, 0.74),  # Bubblegum
	Color(0.32, 0.88, 0.78),  # Mint
]

const PATTERNS := [
	[KittenBreed.Pattern.SOLID, "Solid"],
	[KittenBreed.Pattern.TABBY, "Tabby"],
	[KittenBreed.Pattern.SPOTTED, "Spotted"],
	[KittenBreed.Pattern.TORTIE, "Calico"],
	[KittenBreed.Pattern.COLORPOINT, "Points"],
]

## Shape sliders, grouped: [section title, icon, [[label, prop, lo, hi, step], ...]]
const SHAPE_GROUPS := [
	["Body", "body", [
		["Size", "size", 0.55, 1.50, 0.01],
		["Chubby", "chubby", 0.0, 1.0, 0.01],
		["Leg Length", "leg_length", 0.55, 1.35, 0.01],
	]],
	["Fur & Tail", "fluff", [
		["Fluffiness", "fur_length", 0.0, 1.0, 0.01],
		["Neck Ruff", "ruff", 0.0, 1.0, 0.01],
		["Tail Fluff", "tail_fluff", 0.0, 1.0, 0.01],
		["Tail Length", "tail_length", 0.0, 1.50, 0.01],
	]],
	["Head & Ears", "cat", [
		["Head Size", "head_size", 0.80, 1.35, 0.01],
		["Eye Size", "eye_size", 0.75, 1.45, 0.01],
		["Ear Size", "ear_size", 0.55, 1.55, 0.01],
		["Folded Ears", "ear_fold", 0.0, 1.0, 0.01],
		["Ear Tufts", "ear_tufts", 0.0, 1.0, 0.01],
		["Flat Face", "face_flat", 0.0, 1.0, 0.01],
	]],
]

const STARTER_STYLE := [
	["", "None"],
	["bow_bubblegum", "Pink Bow"],
	["bell_collar_cherry", "Red Bell"],
	["bell_collar_sky", "Sky Bell"],
	["flower_crown_bubblegum", "Flowers"],
	["scarf_sunny", "Scarf"],
	["star_glasses_bubblegum", "Star Specs"],
	["backpack_sky", "Backpack"],
]

## [title, icon, colour]
const TABS := [
	["Breeds", "cat", Color(0.98, 0.52, 0.60)],
	["Colors", "palette", Color(0.30, 0.72, 0.96)],
	["Shape", "shape", Color(0.30, 0.78, 0.58)],
	["Style", "bow", Color(0.66, 0.52, 0.98)],
]

var player: KittenPlayer
var working_breed: KittenBreed
var startup := true
var welcome_mode := false
var preview_anim: Kitten.Anim = Kitten.Anim.IDLE
## Called on big changes (new breed, random cat, play) for a sparkle poof.
var on_big_change: Callable

var _tab := 0
var _presets: Array[Dictionary] = []   # [{path, slug, breed}]
var _selected_slug := ""
var _starter_item := ""
var _cleared_slots: Dictionary = {}
var _orig_breed: KittenBreed
var _orig_equipped: Dictionary = {}
var _odd_eyes := false
var _custom_name_edited := false
var _rebuild_pending := false

var _welcome_root: Control
var _creator_root: Control
var _left_panel: PanelContainer
var _tab_buttons: Array[Button] = []
var _tab_content: VBoxContainer
var _scroll: ScrollContainer
var _name_edit: LineEdit
var _pose_buttons: Array[Button] = []
var _mute_icon: CreatorIcon
var _spin_hint: Control
var _play_btn: Button
var _grabber_tex: ImageTexture

var _touches: Dictionary = {}
var _pinch_last := 0.0
var _mouse_drag := false
var _spun := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()
	get_viewport().size_changed.connect(_fit)
	_grabber_tex = _make_grabber_texture()
	theme = _make_theme()
	_load_presets()
	if player and player.breed:
		working_breed = player.breed.duplicate() as KittenBreed
	else:
		working_breed = Game.load_player_breed()
	_orig_breed = working_breed.duplicate() as KittenBreed
	_orig_equipped = Game.equipped.duplicate()
	_odd_eyes = not working_breed.eye_color_left.is_equal_approx(working_breed.eye_color_right)
	_detect_initial_slug()
	_detect_initial_starter()
	_build_ui()
	_sync_mode()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_animate_in.call_deferred()
	if player and player.kitten:
		_apply_live_breed(true)


func _exit_tree() -> void:
	if is_inside_tree() and get_viewport() and get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.disconnect(_fit)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	if _left_panel:
		_left_panel.custom_minimum_size.x = clampf(size.x * 0.44, 560.0, 700.0)


func _process(_delta: float) -> void:
	if _rebuild_pending and player and player.kitten:
		_rebuild_pending = false
		_apply_live_breed(true)


## The studio panel springs in from the left; the right-side buttons pop up.
func _animate_in() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if _left_panel and _creator_root.visible:
		var to_x := _left_panel.position.x
		_left_panel.position.x = -_left_panel.size.x - 40.0
		create_tween().tween_property(_left_panel, "position:x", to_x, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var k := 0
	for b in _pose_buttons:
		_pop_in(b, 0.15 + 0.05 * k)
		k += 1
	_pop_in(_play_btn, 0.35)


func _pop_in(c: Control, delay := 0.0) -> void:
	if c == null:
		return
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * 0.01
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _load_presets() -> void:
	_presets.clear()
	for path in MagicMirror.breed_paths():
		var br := load(path) as KittenBreed
		if br:
			_presets.append({
				"path": path,
				"slug": path.get_file().get_basename(),
				"breed": br,
			})


func _detect_initial_slug() -> void:
	var cur_name := working_breed.display_name.to_lower()
	for p in _presets:
		if (p.breed as KittenBreed).display_name.to_lower() == cur_name:
			_selected_slug = p.slug
			return


func _detect_initial_starter() -> void:
	for entry in STARTER_STYLE:
		var id: String = entry[0]
		if id == "":
			continue
		var item := OutfitCatalog.get_item(id)
		if not item.is_empty():
			var slot_name: String = OutfitCatalog.SLOT_NAMES[item.slot]
			if str(Game.equipped.get(slot_name, "")) == id:
				_starter_item = id
				return


# ---------------------------------------------------------------------------
# UI construction
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	_build_welcome()
	_build_creator()


func _build_welcome() -> void:
	_welcome_root = Control.new()
	_welcome_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_welcome_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_welcome_root)

	# Title ribbon with paw prints and her kitten's name.
	var title_card := PanelContainer.new()
	title_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_card.offset_top = 26
	title_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var tsb := UiTheme.story_box(CREAM, ACCENT.lightened(0.15), 46, 12.0, {"border_w": 5, "shadow": 24, "stitch": Color(ACCENT, 0.45), "stitch_inset": 12.0, "dots": Color(ACCENT, 0.07)})
	tsb.content_margin_left = 34
	tsb.content_margin_right = 34
	tsb.content_margin_top = 14
	tsb.content_margin_bottom = 28
	title_card.add_theme_stylebox_override("panel", tsb)
	_welcome_root.add_child(title_card)
	var row_t := HBoxContainer.new()
	row_t.alignment = BoxContainer.ALIGNMENT_CENTER
	row_t.add_theme_constant_override("separation", 16)
	title_card.add_child(row_t)
	row_t.add_child(_icon("paw", ACCENT, Vector2(44, 44)))
	var tb := VBoxContainer.new()
	tb.alignment = BoxContainer.ALIGNMENT_CENTER
	tb.add_theme_constant_override("separation", 0)
	row_t.add_child(tb)
	var title := Label.new()
	title.text = "Whisker Isles"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 82)
	UiTheme.puff_control(title, 82, func() -> Array: return [Color(1.0, 0.56, 0.62), Color(0.56, 0.12, 0.34), {"sticker": true}])
	tb.add_child(title)
	var sub := Label.new()
	sub.name = "WelcomeSub"
	sub.text = working_breed.display_name
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 28)
	sub.add_theme_color_override("font_color", SOFT_INK)
	tb.add_child(sub)
	row_t.add_child(_icon("paw", ACCENT, Vector2(44, 44)))

	# Bottom-centre: big Play and Edit buttons.
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -40
	row.add_theme_constant_override("separation", 26)
	_welcome_root.add_child(row)

	var play_btn := _big_button("Let's Play!", "paw", MINT, Color.WHITE, Vector2(340, 108), 34)
	play_btn.pressed.connect(finish_and_play)
	row.add_child(play_btn)
	_pulse(play_btn)

	var edit_btn := _big_button("Edit My Cat", "pencil", Color(1.0, 0.96, 0.93), INK, Vector2(320, 108), 30)
	edit_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		welcome_mode = false
		_sync_mode()
		_animate_in())
	row.add_child(edit_btn)


func _build_creator() -> void:
	_creator_root = Control.new()
	_creator_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creator_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_creator_root)

	# Left: the studio card.
	_left_panel = PanelContainer.new()
	_left_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_left_panel.offset_left = 20
	_left_panel.offset_top = 20
	_left_panel.offset_bottom = -20
	_left_panel.custom_minimum_size.x = clampf(size.x * 0.44, 560.0, 700.0)
	_left_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_creator_root.add_child(_left_panel)

	var main_box := VBoxContainer.new()
	main_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_box.add_theme_constant_override("separation", 14)
	_left_panel.add_child(main_box)

	# Header: paw + title, then her kitten's name with a dice for a random name.
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	main_box.add_child(hdr)
	hdr.add_child(_icon("paw", ACCENT, Vector2(40, 40)))
	var heading := Label.new()
	heading.text = "Create Your Cat"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size", 46)
	UiTheme.puff_control(heading, 46, func() -> Array: return [Color(1.0, 0.56, 0.62), Color(0.56, 0.12, 0.34), {"sticker": true}])
	hdr.add_child(heading)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	main_box.add_child(name_row)
	var tag := PanelContainer.new()
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tag_sb := UiTheme.story_box(Color.WHITE, Color(1.0, 0.72, 0.78), 28, 0.0, {"border_w": 4, "shadow": 0, "sheen": 0.0})
	tag_sb.content_margin_left = 14
	tag_sb.content_margin_right = 8
	tag.add_theme_stylebox_override("panel", tag_sb)
	name_row.add_child(tag)
	var tag_box := HBoxContainer.new()
	tag_box.add_theme_constant_override("separation", 8)
	tag.add_child(tag_box)
	tag_box.add_child(_icon("pencil", ACCENT, Vector2(30, 30)))
	_name_edit = LineEdit.new()
	_name_edit.text = working_breed.display_name
	_name_edit.placeholder_text = "Kitten Name"
	_name_edit.max_length = 18
	_name_edit.flat = true
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(150, 50)
	_name_edit.add_theme_font_size_override("font_size", 24)
	_name_edit.text_changed.connect(func(s: String) -> void:
		_custom_name_edited = true
		working_breed.display_name = s.strip_edges() if not s.strip_edges().is_empty() else "Kitten")
	tag_box.add_child(_name_edit)
	var dice := _round_icon_button("dice", Color(1.0, 0.78, 0.30), 56, func() -> void:
		var pick: String = CUTE_NAMES[randi() % CUTE_NAMES.size()]
		_custom_name_edited = true
		working_breed.display_name = pick
		_name_edit.text = pick
		Sfx.play("click", null, 1.25))
	name_row.add_child(dice)

	# Four big picture tabs.
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	main_box.add_child(tab_row)
	_tab_buttons.clear()
	for i in TABS.size():
		var b := _tab_button(i)
		tab_row.add_child(b)
		_tab_buttons.append(b)

	# Scrollable tab body.
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_box.add_child(_scroll)
	_tab_content = VBoxContainer.new()
	_tab_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_content.add_theme_constant_override("separation", 12)
	_scroll.add_child(_tab_content)

	# Top-right: pose & fun dock (picture buttons with tiny labels).
	var dock := PanelContainer.new()
	dock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dock.offset_top = 20
	dock.offset_right = -22
	dock.mouse_filter = Control.MOUSE_FILTER_STOP
	var dsb := UiTheme.story_box(Color(0.24, 0.16, 0.46, 0.84), Color(0.86, 0.80, 1.0), 36, 8.0, {"border_w": 4, "shadow": 12, "sheen": 0.14, "lip": Color(0.34, 0.24, 0.62, 0.95), "margin": 14.0})
	dock.add_theme_stylebox_override("panel", dsb)
	_creator_root.add_child(dock)
	var dock_row := HBoxContainer.new()
	dock_row.add_theme_constant_override("separation", 10)
	dock.add_child(dock_row)

	_pose_buttons.clear()
	var poses := [[Kitten.Anim.IDLE, "stand", "Stand"], [Kitten.Anim.SIT, "sit", "Sit"], [Kitten.Anim.LOAF, "loaf", "Loaf"]]
	for p in poses:
		var pb := _dock_button(p[1], p[2], Color(1.0, 0.66, 0.74))
		pb.toggle_mode = true
		pb.pressed.connect(func() -> void:
			preview_anim = p[0] as Kitten.Anim
			_update_pose_buttons()
			Sfx.play("click", null, 1.1))
		dock_row.add_child(pb)
		_pose_buttons.append(pb)
	var meow_btn := _dock_button("meow", "Meow!", Color(0.40, 0.72, 0.98))
	meow_btn.pressed.connect(func() -> void:
		if player:
			player.meow()
			player.kitten.slow_blink())
	dock_row.add_child(meow_btn)
	var rand_btn := _dock_button("dice", "Surprise", Color(1.0, 0.78, 0.30))
	rand_btn.pressed.connect(_on_random)
	dock_row.add_child(rand_btn)
	var mute_btn := _dock_button("sound_on", "Sound", Color(0.62, 0.64, 0.78))
	_mute_icon = mute_btn.find_child("Icon", true, false) as CreatorIcon
	mute_btn.pressed.connect(func() -> void:
		Sfx.toggle_mute()
		_update_mute_label())
	dock_row.add_child(mute_btn)

	# Bottom-right: spin hint, then Play (and Cancel when editing later).
	var play_box := VBoxContainer.new()
	play_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	play_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	play_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	play_box.offset_right = -28
	play_box.offset_bottom = -28
	play_box.alignment = BoxContainer.ALIGNMENT_END
	play_box.add_theme_constant_override("separation", 12)
	_creator_root.add_child(play_box)

	var hint := PanelContainer.new()
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hsb := UiTheme.story_box(Color(0.24, 0.16, 0.46, 0.84), Color(0.86, 0.80, 1.0), 24, 5.0, {"border_w": 3, "shadow": 8, "sheen": 0.14, "lip": Color(0.34, 0.24, 0.62, 0.95)})
	hsb.content_margin_left = 14
	hsb.content_margin_right = 16
	hsb.content_margin_top = 6
	hsb.content_margin_bottom = 11
	hint.add_theme_stylebox_override("panel", hsb)
	hint.add_child(_icon("spin", Color.WHITE, Vector2(44, 44)))
	play_box.add_child(hint)
	_spin_hint = hint

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 14)
	play_box.add_child(btn_row)
	if not startup:
		var cancel_btn := _round_icon_button("close", UiTheme.CORAL, 84, cancel_and_close)
		cancel_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn_row.add_child(cancel_btn)
	var play_text := "Let's Play!" if startup else "Save & Play!"
	_play_btn = _big_button(play_text, "paw", MINT, Color.WHITE, Vector2(340, 108), 34)
	_play_btn.pressed.connect(finish_and_play)
	btn_row.add_child(_play_btn)
	_pulse(_play_btn)

	_update_pose_buttons()
	_update_mute_label()
	_select_tab(0)


func _sync_mode() -> void:
	if _welcome_root:
		_welcome_root.visible = welcome_mode
		var sub := _welcome_root.find_child("WelcomeSub", true, false) as Label
		if sub:
			sub.text = working_breed.display_name
	if _creator_root:
		_creator_root.visible = not welcome_mode


func _update_pose_buttons() -> void:
	var anims := [Kitten.Anim.IDLE, Kitten.Anim.SIT, Kitten.Anim.LOAF]
	for i in _pose_buttons.size():
		_pose_buttons[i].set_pressed_no_signal(anims[i] == preview_anim)
		_pose_buttons[i].queue_redraw()


func _update_mute_label() -> void:
	if _mute_icon:
		_mute_icon.kind = "sound_off" if Game.has_flag("muted") else "sound_on"
		_mute_icon.queue_redraw()


func _select_tab(idx: int) -> void:
	_tab = idx
	for i in _tab_buttons.size():
		var on: bool = i == idx
		_tab_buttons[i].set_pressed_no_signal(on)
		var tb := _tab_buttons[i]
		create_tween().tween_property(tb, "scale", Vector2.ONE * (1.06 if on else 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_rebuild_tab_content()
	if _scroll:
		_scroll.scroll_vertical = 0
	# The new page fades in softly.
	_tab_content.modulate.a = 0.0
	create_tween().tween_property(_tab_content, "modulate:a", 1.0, 0.22)


func _rebuild_tab_content() -> void:
	for c in _tab_content.get_children():
		_tab_content.remove_child(c)
		c.queue_free()
	match _tab:
		0:
			_build_breeds_tab()
		1:
			_build_colors_tab()
		2:
			_build_shape_tab()
		3:
			_build_style_tab()


# ---------------------------------------------------------------------------
# Tab 0: Breeds (a cat-face picture card for each)
# ---------------------------------------------------------------------------

func _build_breeds_tab() -> void:
	if not Game.saved_my_cat.is_empty():
		var restore_btn := _wide_button("Restore My Saved Cat", "heart", func() -> void:
			var mine := Game.restore_my_cat()
			if mine:
				working_breed = mine
				_selected_slug = ""
				_odd_eyes = not working_breed.eye_color_left.is_equal_approx(working_breed.eye_color_right)
				if _name_edit:
					_name_edit.text = working_breed.display_name
				_apply_live_breed(true)
				_rebuild_tab_content()
				Sfx.play("sparkle", null, 1.2, -4.0)
				_big_change()
				if player:
					player.meow())
		_tab_content.add_child(restore_btn)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_tab_content.add_child(grid)

	for entry in _presets:
		var slug: String = entry.slug
		var br: KittenBreed = entry.breed
		var on: bool = slug == _selected_slug
		var card := _card_button(on, Vector2(0, 160))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(func() -> void:
			select_breed_by_id(slug)
			Sfx.play("sparkle", null, 1.15, -5.0)
			if player:
				player.meow()
				player.kitten.slow_blink())
		var box := _card_box(card)
		var face := CatFace.new()
		face.breed = br
		face.slug = slug
		face.custom_minimum_size = Vector2(98, 98)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(face)
		box.add_child(_card_label(br.display_name, on))
		if on:
			_add_check_badge(card)
		grid.add_child(card)


# ---------------------------------------------------------------------------
# Tab 1: Coat & Colors
# ---------------------------------------------------------------------------

func _build_colors_tab() -> void:
	_add_section("Coat Pattern", "cat")
	var pat_row := HBoxContainer.new()
	pat_row.add_theme_constant_override("separation", 8)
	_tab_content.add_child(pat_row)
	for entry in PATTERNS:
		var pat: KittenBreed.Pattern = entry[0]
		var on: bool = working_breed.pattern == pat
		var b := _card_button(on, Vector2(0, 112))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			set_prop("pattern", pat)
			Sfx.play("click", null, 1.15)
			_rebuild_tab_content())
		var box := _card_box(b)
		var face := CatFace.new()
		face.breed = working_breed
		face.pattern_override = pat
		face.custom_minimum_size = Vector2(64, 64)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(face)
		box.add_child(_card_label(entry[1], on, 15))
		pat_row.add_child(b)

	_tab_content.add_child(_wide_button("Shuffle Markings", "dice", func() -> void:
		set_prop("coat_seed", randi() % 10000)
		Sfx.play("click", null, 1.25)))

	_add_section("Fur Color", "palette")
	_add_swatch_grid(FUR_COLORS, working_breed.base_color, false, func(c: Color) -> void:
		set_prop("base_color", c)
		_rebuild_tab_content())

	_add_section("Stripes & Patches", "palette")
	_add_swatch_grid(MARK_COLORS, working_breed.secondary_color, false, func(c: Color) -> void:
		set_prop("secondary_color", c)
		_rebuild_tab_content())

	_add_section("White Markings", "paw")
	_add_slider_row("White Fur", "white_amount", 0.0, 1.0, 0.01)
	_add_slider_row("Patchy Edges", "white_patchiness", 0.0, 1.0, 0.01)
	_add_slider_row("White Paws", "white_gloves", 0.0, 1.0, 0.01)

	var eye_hdr := HBoxContainer.new()
	eye_hdr.add_theme_constant_override("separation", 10)
	_tab_content.add_child(eye_hdr)
	eye_hdr.add_child(_icon("eye", ACCENT.darkened(0.1), Vector2(30, 30)))
	var eye_lbl := Label.new()
	eye_lbl.text = "Eye Color"
	eye_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eye_lbl.add_theme_font_size_override("font_size", 21)
	eye_lbl.add_theme_color_override("font_color", ACCENT.darkened(0.2))
	eye_hdr.add_child(eye_lbl)
	var odd := _card_button(_odd_eyes, Vector2(190, 52))
	var odd_row := HBoxContainer.new()
	odd_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	odd_row.alignment = BoxContainer.ALIGNMENT_CENTER
	odd_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	odd_row.add_theme_constant_override("separation", 6)
	odd.add_child(odd_row)
	odd_row.add_child(_icon("odd_eyes", Color.WHITE if _odd_eyes else INK, Vector2(40, 30)))
	odd_row.add_child(_card_label("Two Colors", _odd_eyes, 16))
	odd.pressed.connect(func() -> void:
		_odd_eyes = not _odd_eyes
		if not _odd_eyes:
			set_prop("eye_color_right", working_breed.eye_color_left)
		Sfx.play("click", null, 1.15)
		_rebuild_tab_content())
	eye_hdr.add_child(odd)

	_add_swatch_grid(EYE_COLORS, working_breed.eye_color_left, true, func(c: Color) -> void:
		set_prop("eye_color_left", c)
		if not _odd_eyes:
			set_prop("eye_color_right", c)
		_rebuild_tab_content())

	if _odd_eyes:
		_add_section("Right Eye", "eye")
		_add_swatch_grid(EYE_COLORS, working_breed.eye_color_right, true, func(c: Color) -> void:
			set_prop("eye_color_right", c)
			_rebuild_tab_content())


# ---------------------------------------------------------------------------
# Tab 2: Shape & Fur (grouped chunky sliders)
# ---------------------------------------------------------------------------

func _build_shape_tab() -> void:
	for g in SHAPE_GROUPS:
		_add_section(g[0], g[1])
		for s in g[2]:
			_add_slider_row(s[0], s[1], s[2], s[3], s[4])


# ---------------------------------------------------------------------------
# Tab 3: Starter Style & Owned Coats (picture tiles)
# ---------------------------------------------------------------------------

func _build_style_tab() -> void:
	_add_section("Pick a Free Gift", "bow")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_tab_content.add_child(grid)
	for entry in STARTER_STYLE:
		var id: String = entry[0]
		var on: bool = id == _starter_item
		var b := _card_button(on, Vector2(0, 118))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			select_starter_accessory(id)
			Sfx.play("sparkle", null, 1.25, -6.0)
			_rebuild_tab_content())
		var box := _card_box(b)
		var pic := ItemIcon.new()
		pic.item = OutfitCatalog.get_item(id) if id != "" else {}
		pic.custom_minimum_size = Vector2(70, 64)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pic)
		box.add_child(_card_label(entry[1], on, 15))
		if on:
			_add_check_badge(b)
		grid.add_child(b)

	# Any special coats already unlocked on this save.
	var owned_coats: Array[Dictionary] = []
	for it in OutfitCatalog.items():
		if it.slot == OutfitCatalog.Slot.COAT and Game.owned.has(it.id):
			owned_coats.append(it)
	if not owned_coats.is_empty():
		_add_section("Magic Coats", "star")
		var cgrid := GridContainer.new()
		cgrid.columns = 4
		cgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cgrid.add_theme_constant_override("h_separation", 10)
		cgrid.add_theme_constant_override("v_separation", 10)
		_tab_content.add_child(cgrid)
		var cur_coat := str(Game.equipped.get("coat", ""))
		var natural := _card_button(cur_coat == "", Vector2(0, 118))
		natural.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		natural.pressed.connect(func() -> void:
			Game.unequip("coat")
			_apply_live_breed(true)
			_rebuild_tab_content())
		var nbox := _card_box(natural)
		var nface := CatFace.new()
		nface.breed = working_breed
		nface.custom_minimum_size = Vector2(64, 64)
		nface.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		nface.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nbox.add_child(nface)
		nbox.add_child(_card_label("Natural", cur_coat == "", 15))
		cgrid.add_child(natural)
		for it in owned_coats:
			var on: bool = cur_coat == it.id
			var cb := _card_button(on, Vector2(0, 118))
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.pressed.connect(func() -> void:
				Game.equip(it.id)
				_apply_live_breed(true)
				_big_change()
				_rebuild_tab_content())
			var cbox := _card_box(cb)
			var pic := ItemIcon.new()
			pic.item = it
			pic.custom_minimum_size = Vector2(70, 64)
			pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cbox.add_child(pic)
			cbox.add_child(_card_label(str(it.name).replace(" Coat", ""), on, 15))
			cgrid.add_child(cb)


# ---------------------------------------------------------------------------
# Public actions (used by UI and --creatortest)
# ---------------------------------------------------------------------------

func select_breed_by_id(slug: String) -> void:
	for entry in _presets:
		if entry.slug == slug:
			_selected_slug = slug
			var prev_name := working_breed.display_name
			working_breed = (entry.breed as KittenBreed).duplicate() as KittenBreed
			if _custom_name_edited and not prev_name.is_empty():
				working_breed.display_name = prev_name
			elif _name_edit:
				_name_edit.text = working_breed.display_name
			_odd_eyes = not working_breed.eye_color_left.is_equal_approx(working_breed.eye_color_right)
			_apply_live_breed(true)
			_big_change()
			if _tab == 0:
				_rebuild_tab_content()
			breed_edited.emit()
			return


func set_prop(prop: String, value: Variant) -> void:
	working_breed.set(prop, value)
	if prop == "display_name":
		if _name_edit and _name_edit.text != str(value):
			_name_edit.text = str(value)
		return
	# If she edits fur colours/patterns while wearing a Magic Coat, switch to
	# Natural Fur so she immediately sees her colour choices on the kitten.
	if prop in ["pattern", "base_color", "secondary_color", "white_amount", "white_patchiness", "white_gloves", "coat_seed"]:
		if Game.equipped.has("coat"):
			Game.unequip("coat")
			_apply_live_breed(true)
			breed_edited.emit()
			return
	if working_breed.is_material_prop(prop):
		if player and player.kitten:
			player.kitten.breed.set(prop, value)
			player.kitten.refresh_materials()
			if prop == "fur_length":
				if _starter_item != "":
					select_starter_accessory(_starter_item)
				else:
					OutfitBuilder.dress(player.kitten, Game.equipped)
	else:
		_rebuild_pending = true
	breed_edited.emit()


func select_starter_accessory(id: String) -> void:
	var prev_id := _starter_item
	_starter_item = id
	if id == "":
		if prev_id != "":
			var prev := OutfitCatalog.get_item(prev_id)
			if not prev.is_empty():
				_cleared_slots[OutfitCatalog.SLOT_NAMES[prev.slot]] = true
	else:
		var it := OutfitCatalog.get_item(id)
		if not it.is_empty():
			_cleared_slots.erase(OutfitCatalog.SLOT_NAMES[it.slot])
	if player and player.kitten:
		var preview_eq := Game.equipped.duplicate()
		for slot_k in _cleared_slots:
			preview_eq.erase(slot_k)
		if id != "":
			var it := OutfitCatalog.get_item(id)
			if not it.is_empty():
				preview_eq[OutfitCatalog.SLOT_NAMES[it.slot]] = id
		OutfitBuilder.dress(player.kitten, preview_eq)


func finish_and_play() -> void:
	for slot_k in _cleared_slots:
		Game.unequip(slot_k)
	if _starter_item != "":
		Game.unlock_item(_starter_item, true, false)
	if player:
		player.set_custom_breed(working_breed, true)
		player.celebrate()
	else:
		Game.set_custom_breed(working_breed, true)
	Game.set_flag("created_cat", true)
	Sfx.play("chime")
	_big_change()
	play_pressed.emit()


func cancel_and_close() -> void:
	Game.equipped = _orig_equipped.duplicate()
	Game.outfit_changed.emit()
	if player and _orig_breed:
		player.breed = _orig_breed.duplicate() as KittenBreed
		if not player._apply_coat():
			player.kitten.breed = player.breed
		OutfitBuilder.dress(player.kitten, Game.equipped)
	Sfx.play("click")
	cancelled.emit()


func _on_random() -> void:
	var prev_name := working_breed.display_name
	working_breed = KittenBreed.random()
	if _custom_name_edited and not prev_name.is_empty():
		working_breed.display_name = prev_name
	else:
		working_breed.display_name = CUTE_NAMES[randi() % CUTE_NAMES.size()]
	if _name_edit:
		_name_edit.text = working_breed.display_name
	_selected_slug = ""
	_odd_eyes = not working_breed.eye_color_left.is_equal_approx(working_breed.eye_color_right)
	_apply_live_breed(true)
	_rebuild_tab_content()
	Sfx.play("sparkle", null, 1.2, -4.0)
	_big_change()
	if player:
		player.meow()


func _big_change() -> void:
	if on_big_change.is_valid():
		on_big_change.call()


func _apply_live_breed(rebuild_mesh: bool) -> void:
	if player == null or player.kitten == null:
		return
	var live := working_breed.duplicate() as KittenBreed
	var coat := OutfitCatalog.get_item(str(Game.equipped.get("coat", "")))
	if not coat.is_empty():
		live.skin = coat.skin
	if rebuild_mesh or player.kitten.breed == null:
		player.kitten.breed = live
	else:
		player.kitten.refresh_materials()
	# Re-apply any preview starter accessory on top of rebuilt skeleton.
	if _starter_item != "":
		select_starter_accessory(_starter_item)


# ---------------------------------------------------------------------------
# Camera orbit & pinch-zoom on the open 3D right half
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible or player == null or player.camera == null:
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if not _in_panel(event.position):
				_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch_last = 0.0
	elif event is InputEventScreenDrag:
		if not _touches.has(event.index):
			return
		_touches[event.index] = event.position
		_hide_spin_hint()
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var d: float = (pts[0] as Vector2).distance_to(pts[1])
			if _pinch_last > 0.0 and d > 1.0:
				player.camera.orbit_manual(Vector2.ZERO, _pinch_last / d)
			_pinch_last = d
		else:
			player.camera.orbit_manual(event.relative)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_mouse_drag = not _in_panel(event.position)
			else:
				_mouse_drag = false
		elif event.pressed and not _in_panel(event.position):
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				player.camera.orbit_manual(Vector2.ZERO, 0.9)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				player.camera.orbit_manual(Vector2.ZERO, 1.1)
	elif event is InputEventMouseMotion and _mouse_drag and _touches.is_empty():
		_hide_spin_hint()
		player.camera.orbit_manual(event.relative)


func _hide_spin_hint() -> void:
	if _spun or _spin_hint == null:
		return
	_spun = true
	create_tween().tween_property(_spin_hint, "modulate:a", 0.0, 0.4)


func _in_panel(pos: Vector2) -> bool:
	return not welcome_mode and _left_panel != null and _left_panel.get_global_rect().has_point(pos)


# ---------------------------------------------------------------------------
# Widget helpers
# ---------------------------------------------------------------------------

func _icon(kind: String, col: Color, sz: Vector2) -> CreatorIcon:
	var ic := CreatorIcon.new()
	ic.kind = kind
	ic.col = col
	ic.custom_minimum_size = sz
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return ic


func _add_section(title: String, icon_kind := "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if icon_kind != "":
		row.add_child(_icon(icon_kind, ACCENT.darkened(0.1), Vector2(30, 30)))
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 27)
	UiTheme.puff_control(l, 27, func() -> Array: return [Color(1.0, 0.58, 0.64), Color(0.56, 0.14, 0.34), {"sticker": true, "shadow": 0.08}])
	row.add_child(l)
	_tab_content.add_child(row)


## A glossy colour drop for each colour (eyes get an eye shape instead).
func _add_swatch_grid(colors: Array[Color], current: Color, eyes: bool, on_pick: Callable) -> void:
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_tab_content.add_child(grid)
	for col in colors:
		var b := Button.new()
		b.custom_minimum_size = Vector2(62, 62)
		b.flat = true
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var sw := Swatch.new()
		sw.col = col
		sw.eye = eyes
		sw.selected = col.is_equal_approx(current)
		sw.set_anchors_preset(Control.PRESET_FULL_RECT)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(sw)
		_bouncy(b)
		b.pressed.connect(func() -> void:
			Sfx.play("click", null, 1.2)
			on_pick.call(col))
		grid.add_child(b)


## A chunky slider with a paw-print knob between two pictures: a little, a lot.
func _add_slider_row(label: String, prop: String, lo: float, hi: float, step: float) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_tab_content.add_child(box)
	var lbl := Label.new()
	lbl.text = label
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", INK)
	box.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = float(working_breed.get(prop))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size.y = 46
	sl.add_theme_icon_override("grabber", _grabber_tex)
	sl.add_theme_icon_override("grabber_highlight", _grabber_tex)
	sl.value_changed.connect(func(v: float) -> void: set_prop(prop, v))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for high: bool in [false, true]:
		var pic := _ShapePicto.new()
		pic.prop = prop
		pic.high = high
		pic.custom_minimum_size = Vector2(50, 50)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(pic)
		if not high:
			sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(sl)


## A big rounded picture card (breeds, patterns, gifts). Toggle look when `on`.
func _card_button(on: bool, min_sz: Vector2) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.custom_minimum_size = min_sz
	b.text = ""
	var lip := Color(0.98, 0.76, 0.80)
	var normal := UiTheme.story_box(Color(1.0, 0.97, 0.96), Color.WHITE, 26, 8.0, {"border_w": 4, "shadow": 9, "lip": lip})
	var hover := UiTheme.story_box(Color(1.0, 0.93, 0.94), Color(1.0, 0.82, 0.86), 26, 8.0, {"border_w": 4, "shadow": 10, "lip": lip, "glow": Color(1.0, 0.70, 0.76, 0.35)})
	var pressed := UiTheme.story_box(Color(1.0, 0.62, 0.66), Color(1.0, 0.84, 0.32), 26, 8.0, {"border_w": 5, "shadow": 10, "glow": Color(1.0, 0.84, 0.28, 0.45)})
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_bouncy(b)
	return b


func _card_box(card: Button) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 6
	box.offset_right = -6
	box.offset_top = 8
	box.offset_bottom = -8
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	return box


func _card_label(text: String, on: bool, fs := 17) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", fs)
	if on:
		UiTheme.puff_control(lbl, fs, func() -> Array: return [Color.WHITE, Color(0.62, 0.16, 0.34), {"shadow": 0.0}])
	else:
		lbl.add_theme_color_override("font_color", INK)
	return lbl


func _add_check_badge(card: Control) -> void:
	var badge := CreatorIcon.new()
	badge.kind = "check_badge"
	badge.col = MINT
	badge.size = Vector2(30, 30)
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -34
	badge.offset_top = 4
	badge.offset_right = -4
	badge.offset_bottom = 34
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(badge)


## One of the four big category tabs: a glossy picture coin with a label.
func _tab_button(i: int) -> Button:
	var col: Color = TABS[i][2]
	var b := Button.new()
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 104
	var normal := UiTheme.story_box(col.lerp(Color.WHITE, 0.82), Color.WHITE, 28, 6.0, {"border_w": 4, "shadow": 8, "lip": col.lerp(Color.WHITE, 0.40)})
	var pressed := UiTheme.story_box(col.lerp(Color.WHITE, 0.30), Color(1.0, 0.88, 0.40), 28, 8.0, {"border_w": 5, "shadow": 12, "lip": col.darkened(0.15)})
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var box := _card_box(b)
	var coin := CreatorIcon.new()
	coin.kind = TABS[i][1]
	coin.col = col
	coin.coin = true
	coin.custom_minimum_size = Vector2(58, 58)
	coin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(coin)
	var lbl := Label.new()
	lbl.text = TABS[i][0]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 20)
	UiTheme.puff_control(lbl, 20, func() -> Array: return [Color.WHITE, col.darkened(0.45), {"shadow": 0.0}])
	box.add_child(lbl)
	b.pressed.connect(func() -> void:
		Sfx.play("click", null, 1.1)
		_select_tab(i))
	_bouncy(b, false)
	return b



## A round picture button on the top-right dock, with a tiny label under it.
func _dock_button(kind: String, label: String, col: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(72, 84)
	b.flat = true
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var box := _card_box(b)
	box.offset_top = 2
	box.offset_bottom = -2
	var ic := CreatorIcon.new()
	ic.name = "Icon"
	ic.kind = kind
	ic.col = col
	ic.coin = true
	ic.toggle_owner = b
	ic.custom_minimum_size = Vector2(54, 54)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ic)
	var lbl := Label.new()
	lbl.text = label
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	box.add_child(lbl)
	b.pressed.connect(ic.queue_redraw)
	_bouncy(b)
	return b


func _round_icon_button(kind: String, col: Color, d: float, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(d, d)
	b.flat = true
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var ic := CreatorIcon.new()
	ic.kind = kind
	ic.col = col
	ic.coin = true
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	b.pressed.connect(cb)
	_bouncy(b)
	return b


func _wide_button(text: String, kind: String, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size.y = 64
	b.text = ""
	var normal := UiTheme.story_box(Color(1.0, 0.88, 0.62), Color.WHITE, 30, 8.0, {"border_w": 4, "shadow": 9})
	var hover := UiTheme.story_box(Color(1.0, 0.92, 0.70), Color.WHITE, 30, 8.0, {"border_w": 4, "shadow": 11, "glow": Color(1.0, 0.84, 0.28, 0.4)})
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)
	row.add_child(_icon(kind, ACCENT, Vector2(30, 30)))
	var lbl := _card_label(text, false, 19)
	lbl.clip_text = false
	row.add_child(lbl)
	b.pressed.connect(cb)
	_bouncy(b)
	return b


func _big_button(text: String, kind: String, bg: Color, fg: Color, min_sz: Vector2, font_sz: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_sz
	b.text = ""
	var o := {"border_w": 5, "shadow": 16, "stitch": Color(1, 1, 1, 0.45), "stitch_inset": 9.0}
	var sb := UiTheme.story_box(bg, Color.WHITE, 44, 12.0, o)
	var ho := o.duplicate()
	ho["glow"] = Color(1, 0.96, 0.78, 0.40)
	var hov := UiTheme.story_box(bg.lightened(0.08), Color.WHITE, 44, 12.0, ho)
	var po := o.duplicate()
	po["pressed"] = true
	var prs := UiTheme.story_box(bg.darkened(0.04), Color.WHITE, 44, 12.0, po)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", prs)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = -12
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	b.add_child(row)
	row.add_child(_icon(kind, fg, Vector2(52, 52)))
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var big := font_sz + 6
	lbl.add_theme_font_size_override("font_size", big)
	var face := Color.WHITE if fg == Color.WHITE else Color(1.0, 0.56, 0.62)
	var edge := bg.darkened(0.55) if fg == Color.WHITE else Color(0.56, 0.12, 0.34)
	UiTheme.puff_control(lbl, big, func() -> Array: return [face, edge, {"sticker": fg != Color.WHITE}])
	row.add_child(lbl)
	UiTheme.add_glint(b, 44.0, 12.0, 3.2)
	_bouncy(b)
	return b


## Squash on press, spring back on release (always round its centre).
func _bouncy(b: Button, squash := true) -> void:
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		if squash:
			create_tween().tween_property(b, "scale", Vector2.ONE * 0.92, 0.08))
	b.button_up.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## A gentle breathing pulse on the Play button so it calls to be tapped.
func _pulse(b: Control) -> void:
	var tw := b.create_tween().set_loops()
	tw.tween_interval(1.2)
	tw.tween_callback(func() -> void: b.pivot_offset = b.size * 0.5)
	tw.tween_property(b, "scale", Vector2.ONE * 1.05, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


func _make_grabber_texture() -> ImageTexture:
	# A shiny coral dome with a white paw print: easy to find and grab.
	var sz := 56
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var dome := (UiTheme.dome_tex() as ImageTexture).get_image()
	dome.clear_mipmaps()
	dome.resize(sz - 8, sz - 8, Image.INTERPOLATE_LANCZOS)
	var c := Vector2(sz * 0.5, sz * 0.5 - 1.0)
	var toes := [Vector2(-9, -8), Vector2(-3.4, -12), Vector2(3.4, -12), Vector2(9, -8)]
	for y in sz:
		for x in sz:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c)
			var col := Color(0.30, 0.08, 0.24, 0.35 * (1.0 - smoothstep(22.0, 27.5, p.distance_to(c + Vector2(0, 3)))))
			var rim := 1.0 - smoothstep(24.2, 25.4, d)
			col = col.blend(Color(1, 1, 1, rim))
			var body := 1.0 - smoothstep(20.6, 21.8, d)
			col = col.blend(Color(ACCENT.r, ACCENT.g, ACCENT.b, body))
			if body > 0.0:
				var q := Vector2i((p - c) * ((sz - 8) * 0.5 / 21.5) + Vector2.ONE * (sz - 8) * 0.5)
				if q.x >= 0 and q.y >= 0 and q.x < sz - 8 and q.y < sz - 8:
					col = col.blend(dome.get_pixelv(q))
				var paw := 1.0 - smoothstep(7.0, 8.2, (p - (c + Vector2(0, 4))).length())
				for t: Vector2 in toes:
					paw = maxf(paw, 1.0 - smoothstep(3.2, 4.4, (p - (c + t)).length()))
				col = col.blend(Color(1, 1, 1, paw))
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = UiTheme.font_regular()
	t.default_font_size = 18
	t.set_font("font", "Button", UiTheme.font_bold())
	t.set_font("font", "Label", UiTheme.font_bold())
	t.set_font("font", "LineEdit", UiTheme.font_bold())

	var panel := UiTheme.story_box(CREAM, Color(1.0, 0.66, 0.72), 42, 13.0, {"border_w": 5, "shadow": 26, "stitch": Color(ACCENT, 0.42), "stitch_inset": 12.0, "dots": Color(ACCENT, 0.06), "margin": 26.0})
	t.set_stylebox("panel", "PanelContainer", panel)

	var btn := UiTheme.story_box(Color(1.0, 0.97, 0.96), Color.WHITE, 22, 6.0, {"margin": 10.0, "shadow": 6, "lip": Color(0.98, 0.76, 0.80)})
	var hover := UiTheme.story_box(Color(1.0, 0.93, 0.94), Color.WHITE, 22, 6.0, {"margin": 10.0, "shadow": 8, "lip": Color(0.98, 0.76, 0.80)})
	var pressed := UiTheme.story_box(ACCENT, Color.WHITE, 22, 6.0, {"margin": 10.0, "shadow": 6})
	t.set_stylebox("normal", "Button", btn)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("hover_pressed", "Button", pressed)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)

	var edit := StyleBoxEmpty.new()
	t.set_stylebox("normal", "LineEdit", edit)
	t.set_stylebox("focus", "LineEdit", edit)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.7, 0.6, 0.65))
	t.set_color("caret_color", "LineEdit", ACCENT)

	# Sliders: a dished groove and a jelly-filled tube.
	var track := UiTheme.story_box(Color(0.90, 0.80, 0.86), Color.WHITE, 13, 0.0, {"border_w": 3, "shadow": 2, "sheen": 0.0})
	track.content_margin_top = 13
	track.content_margin_bottom = 13
	var fill := UiTheme.story_box(ACCENT.lightened(0.10), Color(1.0, 0.86, 0.88), 13, 0.0, {"border_w": 3, "shadow": 0, "sheen": 0.45})
	fill.content_margin_top = 13
	fill.content_margin_bottom = 13
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)

	var sbar := UiTheme.story_box(Color(0.92, 0.84, 0.88, 0.8), Color(1, 1, 1, 0.8), 8, 0.0, {"border_w": 2, "shadow": 0, "sheen": 0.0})
	sbar.content_margin_left = 8
	sbar.content_margin_right = 8
	sbar.content_margin_top = 0
	sbar.content_margin_bottom = 0
	var grab := UiTheme.story_box(ACCENT.lightened(0.12), Color(1, 1, 1, 0.9), 8, 0.0, {"border_w": 2, "shadow": 2, "sheen": 0.4})
	t.set_stylebox("scroll", "VScrollBar", sbar)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)

	t.set_color("font_color", "Label", INK)
	return t


# ---------------------------------------------------------------------------
# Little picture widgets
# ---------------------------------------------------------------------------

## A drawn icon; with `coin` it sits on a glossy coloured disc.
class CreatorIcon extends Control:
	var kind := "paw"
	var col := Color.WHITE
	var coin := false
	## When set, the coin looks pressed while this toggle button is down.
	var toggle_owner: Button

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		if kind == "check_badge":
			UiTheme.draw_gloss_circle(self, c, r * 0.9, col, Color.WHITE)
			CatCreatorUI.icon3d(self, "check", c, r * 0.55, Color.WHITE)
			return
		if coin:
			var on: bool = toggle_owner != null and toggle_owner.button_pressed
			UiTheme.draw_gloss_circle(self, c, r * 0.94, col.lightened(0.06) if not on else col.darkened(0.08), Color(1, 1, 1, 0.9), on, 0.6 if on else 0.0)
			CatCreatorUI.icon3d(self, kind, c, r * 0.60, Color.WHITE)
		else:
			CatCreatorUI.icon3d(self, kind, c, r * 0.9, col)


## A paint-drop colour swatch, or an eye for eye colours.
class Swatch extends Control:
	var col := Color.WHITE
	var eye := false
	var selected := false

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 4.0
		if selected:
			draw_circle(c, r + 3.5, Color(1.0, 0.82, 0.3))
		if eye:
			UiTheme.draw_gloss_circle(self, c, r * (1.0 if selected else 0.9), Color(1, 1, 1), Color(0.86, 0.78, 0.82))
			draw_circle(c, r * 0.62, col)
			draw_circle(c, r * 0.3, Color(0.1, 0.08, 0.12))
			draw_circle(c + Vector2(-r * 0.18, -r * 0.2), r * 0.12, Color(1, 1, 1, 0.95))
		else:
			UiTheme.draw_gloss_circle(self, c, r * (1.0 if selected else 0.9), col, Color(1, 1, 1, 0.95) if col.get_luminance() < 0.85 else Color(0.82, 0.74, 0.78))
		if selected:
			var ck := c + Vector2(r * 0.55, r * 0.55)
			UiTheme.draw_gloss_circle(self, ck, r * 0.36, Color(0.24, 0.76, 0.54), Color.WHITE)
			CatCreatorUI.draw_icon(self, "check", ck, r * 0.2, Color.WHITE)


## A little cat face painted in a breed's colours (and pattern).
class CatFace extends Control:
	var breed: KittenBreed
	var pattern_override := -1
	## Set for the ready-made breeds: shows a portrait of the real kitten instead.
	var slug := ""
	var _seen := -1

	func _process(_d: float) -> void:
		if slug == "" or not UiStage.enabled():
			set_process(false)
		elif UiStage.version != _seen:
			_seen = UiStage.version
			queue_redraw()

	func _draw() -> void:
		if breed == null:
			return
		if slug != "":
			var pic := UiStage.shot("cat:" + slug)
			if pic:
				var side := minf(size.x, size.y) * 1.14
				var at := (size - Vector2(side, side)) * 0.5 + Vector2(0, -7)
				draw_texture_rect(pic, Rect2(at + Vector2(0, 5), Vector2(side, side)), false, Color(0.16, 0.06, 0.26, 0.20))
				draw_texture_rect(pic, Rect2(at, Vector2(side, side)), false)
				return
		var c := size * 0.5 + Vector2(0, size.y * 0.06)
		var r := minf(size.x, size.y) * 0.36
		var base := breed.skin_color if breed.skin != KittenBreed.SkinType.NATURAL else breed.base_color
		var sec := breed.secondary_color
		var white := breed.white_color
		var pat: int = breed.pattern if pattern_override < 0 else pattern_override
		var ink := Color(0.22, 0.16, 0.2)
		var points := pat == KittenBreed.Pattern.COLORPOINT
		var ear_col := sec if points else base
		var fold := breed.ear_fold > 0.5
		var ear_k := clampf(breed.ear_size, 0.6, 1.5)
		# Ears.
		for sx: float in [-1.0, 1.0]:
			var e0 := c + Vector2(sx * r * 0.82, -r * 0.35)
			var e1 := c + Vector2(sx * r * 0.28, -r * 0.82)
			var tip := c + Vector2(sx * r * 0.78, -r * (0.95 + 0.4 * ear_k)) if not fold else c + Vector2(sx * r * 0.98, -r * 0.62)
			draw_colored_polygon(PackedVector2Array([e0, e1, tip]), ear_col)
			if not fold:
				var inner := PackedVector2Array([e0.lerp(tip, 0.25).lerp(e1, 0.35), e1.lerp(tip, 0.2).lerp(e0, 0.3), tip.lerp(c, 0.28)])
				draw_colored_polygon(inner, Color(1.0, 0.72, 0.78))
		# Head (a touch wider when chubby or flat-faced).
		var wide := 1.0 + breed.chubby * 0.12 + breed.face_flat * 0.08
		var head := PackedVector2Array()
		for i in 32:
			var a := TAU * i / 32.0
			head.append(c + Vector2(cos(a) * r * wide, sin(a) * r * 0.92))
		draw_colored_polygon(head, base)
		# Fluffy cheeks for long fur.
		if breed.fur_length > 0.55:
			for sx: float in [-1.0, 1.0]:
				for k in 3:
					var a := PI * 0.5 - sx * (0.55 + k * 0.32)
					var p := c + Vector2(cos(a) * r * wide * 1.02, sin(a) * r * 0.9)
					draw_colored_polygon(PackedVector2Array([p, p + Vector2(sx * r * 0.22, -r * 0.05), p + Vector2(sx * r * 0.06, r * 0.18)]), base)
		# Markings.
		match pat:
			KittenBreed.Pattern.TABBY:
				for k in 3:
					var x := (k - 1) * r * 0.26
					draw_line(c + Vector2(x, -r * 0.86), c + Vector2(x * 0.7, -r * 0.48), sec, maxf(2.0, r * 0.11), true)
				for sx: float in [-1.0, 1.0]:
					for k in 2:
						var y := r * (0.0 + k * 0.2)
						draw_line(c + Vector2(sx * r * wide * 0.98, y), c + Vector2(sx * r * 0.62, y + r * 0.04), sec, maxf(2.0, r * 0.09), true)
			KittenBreed.Pattern.SPOTTED:
				for p: Vector2 in [Vector2(-0.45, -0.5), Vector2(0.35, -0.6), Vector2(0.0, -0.75), Vector2(-0.7, 0.05), Vector2(0.72, -0.05)]:
					draw_circle(c + p * r, r * 0.11, sec)
			KittenBreed.Pattern.TORTIE:
				var patch := PackedVector2Array()
				for i in 14:
					var a := TAU * i / 14.0
					patch.append(c + Vector2(-r * 0.42, -r * 0.42) + Vector2(cos(a), sin(a)) * r * (0.36 + 0.06 * sin(a * 3.0)))
				draw_colored_polygon(patch, sec)
				draw_circle(c + Vector2(r * 0.55, -r * 0.1), r * 0.22, white)
			KittenBreed.Pattern.COLORPOINT:
				var mask := PackedVector2Array()
				for i in 20:
					var a := TAU * i / 20.0
					mask.append(c + Vector2(0, r * 0.2) + Vector2(cos(a) * r * 0.5, sin(a) * r * 0.42))
				draw_colored_polygon(mask, sec.lerp(base, 0.25))
		# White muzzle and chest.
		if breed.white_amount > 0.12 or breed.white_gloves > 0.4:
			var muz := PackedVector2Array()
			for i in 20:
				var a := TAU * i / 20.0
				muz.append(c + Vector2(0, r * 0.32) + Vector2(cos(a) * r * 0.42, sin(a) * r * 0.34))
			draw_colored_polygon(muz, white)
		# Eyes.
		for sx: float in [-1.0, 1.0]:
			var ec := c + Vector2(sx * r * 0.38, -r * 0.08)
			var ecol := breed.eye_color_left if sx < 0.0 else breed.eye_color_right
			var er := r * 0.2 * clampf(breed.eye_size, 0.8, 1.4)
			draw_circle(ec, er, Color.WHITE)
			draw_circle(ec, er * 0.82, ecol)
			draw_circle(ec, er * 0.42, ink)
			draw_circle(ec + Vector2(-er * 0.3, -er * 0.32), er * 0.22, Color(1, 1, 1, 0.95))
		# Nose and smile.
		var nc := c + Vector2(0, r * 0.2)
		draw_colored_polygon(PackedVector2Array([nc + Vector2(-r * 0.09, -r * 0.05), nc + Vector2(r * 0.09, -r * 0.05), nc + Vector2(0, r * 0.06)]), Color(1.0, 0.56, 0.66))
		draw_arc(nc + Vector2(-r * 0.09, r * 0.08), r * 0.09, 0.2, PI - 0.2, 8, ink, maxf(1.5, r * 0.05), true)
		draw_arc(nc + Vector2(r * 0.09, r * 0.08), r * 0.09, 0.2, PI - 0.2, 8, ink, maxf(1.5, r * 0.05), true)
		# Whiskers.
		for sx: float in [-1.0, 1.0]:
			for k in 2:
				var w0 := nc + Vector2(sx * r * 0.26, r * (0.06 + k * 0.08))
				draw_line(w0, w0 + Vector2(sx * r * 0.5, r * (-0.06 + k * 0.08)), Color(1, 1, 1, 0.85), maxf(1.0, r * 0.03), true)


## An outfit item picture (from the wardrobe's icon set); "None" shows a crossed circle.
class ItemIcon extends Control:
	var item: Dictionary = {}
	var _seen := -1

	func _process(_d: float) -> void:
		if _seen != OutfitIcons.version:
			_seen = OutfitIcons.version
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var k := minf(size.x, size.y) / 72.0
		if item.is_empty():
			draw_arc(c, 22.0 * k, 0.0, TAU, 32, Color(0.75, 0.6, 0.7), 5.0 * k, true)
			draw_line(c + Vector2(-15, 15) * k, c + Vector2(15, -15) * k, Color(0.75, 0.6, 0.7), 5.0 * k, true)
			return
		var pic := OutfitIcons.icon(str(item.get("id", "")))
		if pic:
			var side := minf(size.x, size.y) * 1.15
			draw_texture_rect(pic, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false)
			return
		if int(item.slot) == OutfitCatalog.Slot.COAT:
			WardrobeUI.draw_coat_icon(self, c, k, item.colors, str(item.get("shape", "coat")))
		else:
			WardrobeUI.draw_slot_icon(self, int(item.slot), c, k, item.colors, str(item.get("shape", "")))


# ---------------------------------------------------------------------------
# Icon drawing (shared by the little widgets)
# ---------------------------------------------------------------------------

## An icon puffed up by UiPuff (flat until its picture is ready).
static func icon3d(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color) -> void:
	if not UiPuff.draw(ci, "cc_%s_%s" % [kind, col.to_html(false)], c, r * 2.1, 2.1, func(to: CanvasItem, at: Vector2, s: float) -> void: draw_icon(to, kind, at, s, col)):
		draw_icon(ci, kind, c, r, col)


static func draw_icon(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color) -> void:
	var w := maxf(2.0, r * 0.16)
	match kind:
		"paw":
			ci.draw_circle(c + Vector2(0, r * 0.32), r * 0.42, col)
			for i in 4:
				var a := lerpf(-2.5, -0.64, float(i) / 3.0)
				var d := r * (0.78 if i == 0 or i == 3 else 0.86)
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * d + Vector2(0, r * 0.22), r * 0.2, col)
		"cat":
			for sx: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(sx * r * 0.86, -r * 0.1), c + Vector2(sx * r * 0.3, -r * 0.62), c + Vector2(sx * r * 0.82, -r * 1.0)]), col)
			ci.draw_circle(c + Vector2(0, r * 0.08), r * 0.78, col)
			var dark := Color(0.25, 0.2, 0.3, 0.85) if col.get_luminance() > 0.5 else Color.WHITE
			ci.draw_circle(c + Vector2(-r * 0.3, 0), r * 0.1, dark)
			ci.draw_circle(c + Vector2(r * 0.3, 0), r * 0.1, dark)
			ci.draw_arc(c + Vector2(-r * 0.12, r * 0.28), r * 0.12, 0.3, PI - 0.3, 8, dark, maxf(1.5, w * 0.6), true)
			ci.draw_arc(c + Vector2(r * 0.12, r * 0.28), r * 0.12, 0.3, PI - 0.3, 8, dark, maxf(1.5, w * 0.6), true)
		"palette":
			var pts := PackedVector2Array()
			for i in 24:
				var a := TAU * i / 24.0
				pts.append(c + Vector2(cos(a) * r * 0.95, sin(a) * r * 0.78))
			ci.draw_colored_polygon(pts, col)
			ci.draw_circle(c + Vector2(r * 0.42, r * 0.3), r * 0.17, Color(0, 0, 0, 0.18))
			var dots := [Color(1.0, 0.45, 0.5), Color(1.0, 0.82, 0.3), Color(0.4, 0.85, 0.55), Color(0.45, 0.6, 1.0)]
			for i in 4:
				var a := lerpf(-2.6, -0.4, float(i) / 3.0)
				ci.draw_circle(c + Vector2(cos(a) * r * 0.5, sin(a) * r * 0.42), r * 0.16, dots[i])
		"shape":
			ci.draw_colored_polygon(_ellipse(c + Vector2(r * 0.05, r * 0.32), r * 0.7, r * 0.42), col)
			ci.draw_circle(c + Vector2(-r * 0.48, -r * 0.18), r * 0.36, col)
			for sx: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.48 + sx * r * 0.3, -r * 0.36), c + Vector2(-r * 0.48 + sx * r * 0.05, -r * 0.42), c + Vector2(-r * 0.48 + sx * r * 0.3, -r * 0.72)]), col)
			ci.draw_arc(c + Vector2(r * 0.72, r * 0.05), r * 0.32, -1.2, 1.2, 10, col, w, true)
			# A little sparkle: "change me".
			_star(ci, c + Vector2(r * 0.55, -r * 0.62), r * 0.26, col)
		"bow":
			ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(-r * 0.95, -r * 0.6), c + Vector2(-r * 0.95, r * 0.6)]), col)
			ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(r * 0.95, -r * 0.6), c + Vector2(r * 0.95, r * 0.6)]), col)
			ci.draw_circle(c, r * 0.26, col)
		"stand":
			ci.draw_colored_polygon(_ellipse(c + Vector2(r * 0.05, r * 0.05), r * 0.62, r * 0.3), col)
			ci.draw_circle(c + Vector2(-r * 0.62, -r * 0.3), r * 0.3, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.82, -r * 0.42), c + Vector2(-r * 0.62, -r * 0.5), c + Vector2(-r * 0.8, -r * 0.82)]), col)
			for x: float in [-0.42, -0.12, 0.2, 0.48]:
				ci.draw_line(c + Vector2(r * x, r * 0.2), c + Vector2(r * x, r * 0.72), col, w * 1.3, true)
			ci.draw_arc(c + Vector2(r * 0.7, -r * 0.2), r * 0.32, -1.6, 0.8, 10, col, w, true)
		"sit":
			ci.draw_colored_polygon(_ellipse(c + Vector2(0, r * 0.35), r * 0.5, r * 0.5), col)
			ci.draw_circle(c + Vector2(0, -r * 0.35), r * 0.34, col)
			for sx: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(sx * r * 0.32, -r * 0.5), c + Vector2(sx * r * 0.08, -r * 0.62), c + Vector2(sx * r * 0.3, -r * 0.95)]), col)
			ci.draw_arc(c + Vector2(r * 0.55, r * 0.55), r * 0.3, PI, PI * 1.9, 8, col, w, true)
		"loaf":
			ci.draw_colored_polygon(_ellipse(c + Vector2(0, r * 0.18), r * 0.9, r * 0.52), col)
			for sx: float in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(sx * r * 0.5, -r * 0.2), c + Vector2(sx * r * 0.18, -r * 0.3), c + Vector2(sx * r * 0.48, -r * 0.7)]), col)
			var dark := Color(0.25, 0.2, 0.3, 0.6)
			ci.draw_arc(c + Vector2(-r * 0.25, -r * 0.02), r * 0.1, 0.2, PI - 0.2, 6, dark, maxf(1.5, w * 0.5), true)
			ci.draw_arc(c + Vector2(r * 0.25, -r * 0.02), r * 0.1, 0.2, PI - 0.2, 6, dark, maxf(1.5, w * 0.5), true)
		"meow":
			var pts := _ellipse(c + Vector2(0, -r * 0.1), r * 0.92, r * 0.66)
			ci.draw_colored_polygon(pts, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, r * 0.4), c + Vector2(-r * 0.62, r * 0.92), c + Vector2(-r * 0.05, r * 0.5)]), col)
			var dark := Color(0.25, 0.35, 0.6)
			ci.draw_circle(c + Vector2(-r * 0.12, r * 0.08), r * 0.15, dark)
			ci.draw_line(c + Vector2(r * 0.02, r * 0.08), c + Vector2(r * 0.02, -r * 0.42), dark, w * 0.8, true)
			ci.draw_line(c + Vector2(r * 0.02, -r * 0.42), c + Vector2(r * 0.32, -r * 0.3), dark, w * 0.9, true)
		"dice":
			_rounded_square(ci, c, r * 0.82, col)
			var pip := Color(0.85, 0.45, 0.2) if col.get_luminance() > 0.7 else Color(0.3, 0.2, 0.25)
			if col == Color.WHITE:
				pip = Color(0.95, 0.6, 0.25)
			for p: Vector2 in [Vector2(-0.38, -0.38), Vector2(0.38, 0.38), Vector2(0, 0), Vector2(0.38, -0.38), Vector2(-0.38, 0.38)]:
				ci.draw_circle(c + p * r, r * 0.13, pip)
		"sound_on", "sound_off":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.8, -r * 0.3), c + Vector2(-r * 0.38, -r * 0.3), c + Vector2(0, -r * 0.72), c + Vector2(0, r * 0.72), c + Vector2(-r * 0.38, r * 0.3), c + Vector2(-r * 0.8, r * 0.3)]), col)
			if kind == "sound_on":
				ci.draw_arc(c + Vector2(r * 0.05, 0), r * 0.42, -0.85, 0.85, 8, col, w, true)
				ci.draw_arc(c + Vector2(r * 0.05, 0), r * 0.75, -0.85, 0.85, 10, col, w, true)
			else:
				ci.draw_line(c + Vector2(r * 0.3, -r * 0.35), c + Vector2(r * 0.95, r * 0.35), Color(1.0, 0.45, 0.5), w * 1.1, true)
				ci.draw_line(c + Vector2(r * 0.3, r * 0.35), c + Vector2(r * 0.95, -r * 0.35), Color(1.0, 0.45, 0.5), w * 1.1, true)
		"pencil":
			var a := c + Vector2(-r * 0.7, r * 0.7)
			var b := c + Vector2(r * 0.6, -r * 0.6)
			var n := (b - a).normalized().orthogonal() * r * 0.22
			ci.draw_colored_polygon(PackedVector2Array([a + (b - a) * 0.22 + n, b + n, b - n, a + (b - a) * 0.22 - n]), col)
			ci.draw_colored_polygon(PackedVector2Array([a, a + (b - a) * 0.22 + n, a + (b - a) * 0.22 - n]), col.darkened(0.25))
			ci.draw_colored_polygon(PackedVector2Array([b + n, b - n, b + (b - a).normalized() * r * 0.25]), Color(1.0, 0.65, 0.72))
		"heart":
			ci.draw_circle(c + Vector2(-r * 0.36, -r * 0.18), r * 0.42, col)
			ci.draw_circle(c + Vector2(r * 0.36, -r * 0.18), r * 0.42, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.76, 0), c + Vector2(r * 0.76, 0), c + Vector2(0, r * 0.85)]), col)
		"eye":
			ci.draw_colored_polygon(_ellipse(c, r * 0.95, r * 0.55), col)
			ci.draw_circle(c, r * 0.38, Color.WHITE)
			ci.draw_circle(c, r * 0.2, col.darkened(0.4))
		"odd_eyes":
			ci.draw_circle(c + Vector2(-r * 0.45, 0), r * 0.4, Color(0.3, 0.72, 1.0))
			ci.draw_circle(c + Vector2(r * 0.45, 0), r * 0.4, Color(0.98, 0.74, 0.18))
			ci.draw_arc(c + Vector2(-r * 0.45, 0), r * 0.4, 0, TAU, 16, col, maxf(1.5, w * 0.6), true)
			ci.draw_arc(c + Vector2(r * 0.45, 0), r * 0.4, 0, TAU, 16, col, maxf(1.5, w * 0.6), true)
		"body":
			ci.draw_colored_polygon(_ellipse(c + Vector2(0, r * 0.2), r * 0.85, r * 0.5), col)
			ci.draw_line(c + Vector2(-r * 0.95, -r * 0.65), c + Vector2(r * 0.95, -r * 0.65), col, w * 0.8, true)
			ci.draw_line(c + Vector2(-r * 0.95, -r * 0.85), c + Vector2(-r * 0.95, -r * 0.45), col, w * 0.8, true)
			ci.draw_line(c + Vector2(r * 0.95, -r * 0.85), c + Vector2(r * 0.95, -r * 0.45), col, w * 0.8, true)
		"fluff":
			for i in 7:
				var a := TAU * i / 7.0
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.5, r * 0.36, col)
			ci.draw_circle(c, r * 0.5, col)
		"star":
			_star(ci, c, r, col)
		"spin":
			ci.draw_arc(c, r * 0.7, 0.4, TAU - 0.5, 24, col, w, true)
			var tip := c + Vector2(cos(0.4), sin(0.4)) * r * 0.7
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-r * 0.35, -r * 0.05), tip + Vector2(r * 0.25, -r * 0.2), tip + Vector2(0, r * 0.35)]), col)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.8, 0), c + Vector2(-r * 0.2, r * 0.6), c + Vector2(r * 0.85, -r * 0.6)]), col, maxf(2.5, r * 0.32), true)
		"close":
			ci.draw_line(c + Vector2(-r * 0.6, -r * 0.6), c + Vector2(r * 0.6, r * 0.6), col, w * 1.4, true)
			ci.draw_line(c + Vector2(r * 0.6, -r * 0.6), c + Vector2(-r * 0.6, r * 0.6), col, w * 1.4, true)
		_:
			ci.draw_circle(c, r * 0.6, col)


static func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(pts, col)


static func _rounded_square(ci: CanvasItem, c: Vector2, h: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var rr := h * 0.32
	for q in 4:
		var cc := c + Vector2((h - rr) * (1.0 if q in [0, 3] else -1.0), (h - rr) * (1.0 if q in [0, 1] else -1.0))
		for i in 6:
			var a := PI * 0.5 * q + PI * 0.5 * float(i) / 5.0
			pts.append(cc + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)


## One end of a shape slider, as a picture.
class _ShapePicto extends Control:
	var prop := "size"
	var high := false

	func _draw() -> void:
		KidUi.draw_shape_picto(self, prop, size * 0.5, minf(size.x, size.y) * 0.5, high, Color(0.66, 0.52, 0.98))
