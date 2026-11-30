class_name CatCreatorUI
extends Control
## Start-of-game (and anytime) Cat Creator screen for Whisker Isles.
##
## - First launch: opens straight into the full Cat Creator so she designs her
##   dream kitten right away (live 3D preview in sunny Home Meadow).
## - Returning launch: opens in a clean Welcome overlay showing her saved kitten
##   with a big "Play!" button and an "Edit My Cat" button.
## - Drag anywhere on the open right half to spin the camera 360°, pinch/wheel
##   to zoom, and tap Pose / Meow / Random anytime.

signal play_pressed
signal cancelled
signal breed_edited

const ACCENT := Color(0.96, 0.50, 0.48)
const MINT := Color(0.24, 0.76, 0.54)
const INK := Color(0.28, 0.20, 0.24)
const CREAM := Color(1.0, 0.96, 0.94, 0.94)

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

const SHAPE_SLIDERS := [
	["Size (Tiny -> Big)", "size", 0.55, 1.50, 0.01],
	["Chubby", "chubby", 0.0, 1.0, 0.01],
	["Fluffiness", "fur_length", 0.0, 1.0, 0.01],
	["Neck Ruff", "ruff", 0.0, 1.0, 0.01],
	["Tail Fluff", "tail_fluff", 0.0, 1.0, 0.01],
	["Leg Length", "leg_length", 0.55, 1.35, 0.01],
	["Tail Length", "tail_length", 0.0, 1.50, 0.01],
	["Head Size", "head_size", 0.80, 1.35, 0.01],
	["Eye Size", "eye_size", 0.75, 1.45, 0.01],
	["Ear Size", "ear_size", 0.55, 1.55, 0.01],
	["Folded Ears", "ear_fold", 0.0, 1.0, 0.01],
	["Ear Tufts", "ear_tufts", 0.0, 1.0, 0.01],
	["Flat Face", "face_flat", 0.0, 1.0, 0.01],
]

const STARTER_STYLE := [
	["", "No Accessory"],
	["bow_bubblegum", "Pink Bow"],
	["bell_collar_cherry", "Red Bell"],
	["bell_collar_sky", "Sky Bell"],
	["flower_crown_bubblegum", "Flower Crown"],
	["scarf_sunny", "Sunny Scarf"],
	["star_glasses_bubblegum", "Star Glasses"],
	["backpack_sky", "Sky Backpack"],
]

const TAB_NAMES := ["Breeds", "Colors", "Shape", "Style"]

var player: KittenPlayer
var working_breed: KittenBreed
var startup := true
var welcome_mode := false
var preview_anim: Kitten.Anim = Kitten.Anim.IDLE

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
var _name_edit: LineEdit
var _pose_buttons: Array[Button] = []
var _mute_btn: Button
var _grabber_tex: ImageTexture

var _touches: Dictionary = {}
var _pinch_last := 0.0
var _mouse_drag := false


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
	if player and player.kitten:
		_apply_live_breed(true)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	if _left_panel:
		_left_panel.custom_minimum_size.x = clampf(size.x * 0.43, 540.0, 680.0)


func _process(_delta: float) -> void:
	if _rebuild_pending and player and player.kitten:
		_rebuild_pending = false
		_apply_live_breed(true)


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

	# Top-center title card.
	var title_card := PanelContainer.new()
	title_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_card.offset_top = 28
	title_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_welcome_root.add_child(title_card)
	var tb := VBoxContainer.new()
	tb.alignment = BoxContainer.ALIGNMENT_CENTER
	tb.add_theme_constant_override("separation", 2)
	title_card.add_child(tb)
	var title := Label.new()
	title.text = "Whisker Isles"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", ACCENT.darkened(0.1))
	tb.add_child(title)
	var sub := Label.new()
	sub.name = "WelcomeSub"
	sub.text = working_breed.display_name
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", INK)
	tb.add_child(sub)

	# Bottom-center action row.
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_bottom = -42
	row.add_theme_constant_override("separation", 24)
	_welcome_root.add_child(row)

	var play_btn := _big_button("Let's Play!", MINT, Color.WHITE, Vector2(260, 82), 30)
	play_btn.pressed.connect(finish_and_play)
	row.add_child(play_btn)

	var edit_btn := _big_button("Edit My Cat", Color(1.0, 0.95, 0.92), INK, Vector2(230, 82), 26)
	edit_btn.pressed.connect(func() -> void:
		Sfx.play("click")
		welcome_mode = false
		_sync_mode())
	row.add_child(edit_btn)


func _build_creator() -> void:
	_creator_root = Control.new()
	_creator_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creator_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_creator_root)

	# Left panel: pastel cream customisation studio.
	_left_panel = PanelContainer.new()
	_left_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_left_panel.offset_left = 20
	_left_panel.offset_top = 20
	_left_panel.offset_bottom = -20
	_left_panel.custom_minimum_size.x = clampf(size.x * 0.43, 540.0, 680.0)
	_left_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_creator_root.add_child(_left_panel)

	var main_box := VBoxContainer.new()
	main_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_box.add_theme_constant_override("separation", 12)
	_left_panel.add_child(main_box)

	# Header: title + cat name + dice.
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	main_box.add_child(hdr)
	var heading := Label.new()
	heading.text = "Create Your Cat"
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", ACCENT.darkened(0.15))
	hdr.add_child(heading)

	_name_edit = LineEdit.new()
	_name_edit.text = working_breed.display_name
	_name_edit.placeholder_text = "Kitten Name"
	_name_edit.max_length = 18
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(150, 44)
	_name_edit.text_changed.connect(func(s: String) -> void:
		_custom_name_edited = true
		working_breed.display_name = s.strip_edges() if not s.strip_edges().is_empty() else "Kitten")
	hdr.add_child(_name_edit)

	var name_dice := _pill_button("Name", func() -> void:
		var pick: String = CUTE_NAMES[randi() % CUTE_NAMES.size()]
		_custom_name_edited = true
		working_breed.display_name = pick
		_name_edit.text = pick
		Sfx.play("click", null, 1.25))
	name_dice.custom_minimum_size = Vector2(82, 44)
	hdr.add_child(name_dice)

	# 4 big category tabs.
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	main_box.add_child(tab_row)
	_tab_buttons.clear()
	for i in TAB_NAMES.size():
		var b := Button.new()
		b.text = TAB_NAMES[i]
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 52
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_select_tab.bind(i))
		tab_row.add_child(b)
		_tab_buttons.append(b)

	# Scrollable tab body.
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_box.add_child(scroll)

	_tab_content = VBoxContainer.new()
	_tab_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_tab_content)

	# Top-right preview toolbar (poses, meow, random, mute).
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top_bar.offset_top = 22
	top_bar.offset_right = -24
	top_bar.add_theme_constant_override("separation", 8)
	_creator_root.add_child(top_bar)

	_pose_buttons.clear()
	var poses := [[Kitten.Anim.IDLE, "Stand"], [Kitten.Anim.SIT, "Sit"], [Kitten.Anim.LOAF, "Loaf"]]
	for p in poses:
		var pb := Button.new()
		pb.text = p[1]
		pb.toggle_mode = true
		pb.custom_minimum_size = Vector2(82, 48)
		pb.pressed.connect(func() -> void:
			preview_anim = p[0] as Kitten.Anim
			_update_pose_buttons()
			Sfx.play("click", null, 1.1))
		top_bar.add_child(pb)
		_pose_buttons.append(pb)

	var meow_btn := _pill_button("Meow!", func() -> void:
		if player:
			player.meow()
			player.kitten.slow_blink())
	meow_btn.custom_minimum_size = Vector2(92, 48)
	top_bar.add_child(meow_btn)

	var rand_btn := _pill_button("Random", _on_random)
	rand_btn.custom_minimum_size = Vector2(104, 48)
	top_bar.add_child(rand_btn)

	_mute_btn = _pill_button("Sound", func() -> void:
		Sfx.toggle_mute()
		_update_mute_label())
	_mute_btn.custom_minimum_size = Vector2(88, 48)
	top_bar.add_child(_mute_btn)

	# Bottom-right giant Play button + spin hint.
	var play_box := VBoxContainer.new()
	play_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	play_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	play_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	play_box.offset_right = -28
	play_box.offset_bottom = -28
	play_box.add_theme_constant_override("separation", 8)
	_creator_root.add_child(play_box)

	var hint := Label.new()
	hint.text = "Drag to spin your kitten"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color.WHITE)
	hint.add_theme_color_override("font_outline_color", Color(0.25, 0.18, 0.32))
	hint.add_theme_constant_override("outline_size", 8)
	play_box.add_child(hint)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 14)
	play_box.add_child(btn_row)

	if not startup:
		var cancel_btn := _big_button("Cancel", Color(0.95, 0.92, 0.94), INK, Vector2(150, 82), 24)
		cancel_btn.pressed.connect(cancel_and_close)
		btn_row.add_child(cancel_btn)

	var play_text := "Let's Play!" if startup else "Save & Play!"
	var play_btn := _big_button(play_text, MINT, Color.WHITE, Vector2(260, 82), 30)
	play_btn.pressed.connect(finish_and_play)
	btn_row.add_child(play_btn)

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


func _update_mute_label() -> void:
	if _mute_btn:
		_mute_btn.text = "Muted" if Game.has_flag("muted") else "Sound"


func _select_tab(idx: int) -> void:
	_tab = idx
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == idx)
	_rebuild_tab_content()


func _rebuild_tab_content() -> void:
	for c in _tab_content.get_children():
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
# Tab 0: Breeds
# ---------------------------------------------------------------------------

func _build_breeds_tab() -> void:
	if not Game.saved_my_cat.is_empty():
		var restore_btn := _pill_button("Restore My Saved Cat", func() -> void:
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
				if player:
					player.meow())
		restore_btn.custom_minimum_size.y = 46
		_tab_content.add_child(restore_btn)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_tab_content.add_child(grid)

	for entry in _presets:
		var slug: String = entry.slug
		var br: KittenBreed = entry.breed
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 74)
		card.toggle_mode = true
		card.set_pressed_no_signal(slug == _selected_slug)
		card.text = ""
		card.pressed.connect(func() -> void:
			select_breed_by_id(slug)
			Sfx.play("sparkle", null, 1.15, -5.0)
			if player:
				player.meow()
				player.kitten.slow_blink())

		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 8
		box.offset_right = -8
		box.offset_top = 8
		box.offset_bottom = -8
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 5)
		card.add_child(box)

		# 3-stripe coat colour preview bar.
		var bar := HBoxContainer.new()
		bar.custom_minimum_size.y = 20
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_constant_override("separation", 2)
		box.add_child(bar)
		var c1: Color = br.skin_color if br.skin != KittenBreed.SkinType.NATURAL else br.base_color
		var c2: Color = br.secondary_color if br.pattern != KittenBreed.Pattern.SOLID else br.base_color.lightened(0.15)
		var c3: Color = br.white_color if (br.white_amount > 0.08 or br.white_gloves > 0.08) else br.eye_color_left
		for col in [c1, c2, c3]:
			var cr := ColorRect.new()
			cr.color = col
			cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.add_child(cr)

		var lbl := Label.new()
		lbl.text = br.display_name
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color.WHITE if slug == _selected_slug else INK)
		box.add_child(lbl)

		grid.add_child(card)


# ---------------------------------------------------------------------------
# Tab 1: Coat & Colors
# ---------------------------------------------------------------------------

func _build_colors_tab() -> void:
	_add_section("Coat Pattern")
	var pat_row := HBoxContainer.new()
	pat_row.add_theme_constant_override("separation", 6)
	_tab_content.add_child(pat_row)
	for entry in PATTERNS:
		var pat: KittenBreed.Pattern = entry[0]
		var b := Button.new()
		b.text = entry[1]
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 44
		b.set_pressed_no_signal(working_breed.pattern == pat)
		b.pressed.connect(func() -> void:
			set_prop("pattern", pat)
			Sfx.play("click", null, 1.15)
			_rebuild_tab_content())
		pat_row.add_child(b)

	var shuffle_btn := _pill_button("Shuffle Markings", func() -> void:
		set_prop("coat_seed", randi() % 10000)
		Sfx.play("click", null, 1.25))
	shuffle_btn.custom_minimum_size.y = 42
	_tab_content.add_child(shuffle_btn)

	_add_section("Main Fur Color")
	_add_swatch_grid(FUR_COLORS, working_breed.base_color, func(c: Color) -> void:
		set_prop("base_color", c)
		_rebuild_tab_content())

	_add_section("Stripes & Patches Color")
	_add_swatch_grid(MARK_COLORS, working_breed.secondary_color, func(c: Color) -> void:
		set_prop("secondary_color", c)
		_rebuild_tab_content())

	_add_section("White Markings")
	_add_slider_row("White Fur", "white_amount", 0.0, 1.0, 0.01)
	_add_slider_row("Patchy Edges", "white_patchiness", 0.0, 1.0, 0.01)
	_add_slider_row("White Paws", "white_gloves", 0.0, 1.0, 0.01)

	var eye_hdr := HBoxContainer.new()
	_tab_content.add_child(eye_hdr)
	var eye_lbl := Label.new()
	eye_lbl.text = "Eye Color"
	eye_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eye_lbl.add_theme_font_size_override("font_size", 19)
	eye_lbl.add_theme_color_override("font_color", ACCENT.darkened(0.2))
	eye_hdr.add_child(eye_lbl)
	var odd_chk := CheckButton.new()
	odd_chk.text = "Two Eye Colors"
	odd_chk.button_pressed = _odd_eyes
	odd_chk.toggled.connect(func(on: bool) -> void:
		_odd_eyes = on
		if not on:
			set_prop("eye_color_right", working_breed.eye_color_left)
		_rebuild_tab_content())
	eye_hdr.add_child(odd_chk)

	_add_swatch_grid(EYE_COLORS, working_breed.eye_color_left, func(c: Color) -> void:
		set_prop("eye_color_left", c)
		if not _odd_eyes:
			set_prop("eye_color_right", c)
		_rebuild_tab_content())

	if _odd_eyes:
		_add_section("Right Eye Color")
		_add_swatch_grid(EYE_COLORS, working_breed.eye_color_right, func(c: Color) -> void:
			set_prop("eye_color_right", c)
			_rebuild_tab_content())


# ---------------------------------------------------------------------------
# Tab 2: Shape & Fur
# ---------------------------------------------------------------------------

func _build_shape_tab() -> void:
	_add_section("Body, Ears & Fluff")
	for s in SHAPE_SLIDERS:
		_add_slider_row(s[0], s[1], s[2], s[3], s[4])


# ---------------------------------------------------------------------------
# Tab 3: Starter Style & Owned Coats
# ---------------------------------------------------------------------------

func _build_style_tab() -> void:
	_add_section("Pick a Free Starter Accessory")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_tab_content.add_child(grid)
	for entry in STARTER_STYLE:
		var id: String = entry[0]
		var title: String = entry[1]
		var b := Button.new()
		b.text = title
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 54
		b.set_pressed_no_signal(id == _starter_item)
		b.pressed.connect(func() -> void:
			select_starter_accessory(id)
			Sfx.play("sparkle", null, 1.25, -6.0)
			_rebuild_tab_content())
		grid.add_child(b)

	# Show any special coats already unlocked on this save.
	var owned_coats: Array[Dictionary] = []
	for it in OutfitCatalog.items():
		if it.slot == OutfitCatalog.Slot.COAT and Game.owned.has(it.id):
			owned_coats.append(it)
	if not owned_coats.is_empty():
		_add_section("Unlocked Magic Coats")
		var cgrid := GridContainer.new()
		cgrid.columns = 2
		cgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cgrid.add_theme_constant_override("h_separation", 10)
		cgrid.add_theme_constant_override("v_separation", 10)
		_tab_content.add_child(cgrid)
		var cur_coat := str(Game.equipped.get("coat", ""))
		var none_btn := Button.new()
		none_btn.text = "Natural Fur"
		none_btn.toggle_mode = true
		none_btn.custom_minimum_size.y = 48
		none_btn.set_pressed_no_signal(cur_coat == "")
		none_btn.pressed.connect(func() -> void:
			Game.unequip("coat")
			_apply_live_breed(true)
			_rebuild_tab_content())
		cgrid.add_child(none_btn)
		for it in owned_coats:
			var cb := Button.new()
			cb.text = str(it.name)
			cb.toggle_mode = true
			cb.custom_minimum_size.y = 48
			cb.set_pressed_no_signal(cur_coat == it.id)
			cb.pressed.connect(func() -> void:
				Game.equip(it.id)
				_apply_live_breed(true)
				_rebuild_tab_content())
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
	if player:
		player.meow()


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
		player.camera.orbit_manual(event.relative)


func _in_panel(pos: Vector2) -> bool:
	return not welcome_mode and _left_panel != null and _left_panel.get_global_rect().has_point(pos)


# ---------------------------------------------------------------------------
# Widget helpers & theme
# ---------------------------------------------------------------------------

func _add_section(title: String) -> void:
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", ACCENT.darkened(0.2))
	_tab_content.add_child(l)


func _add_swatch_grid(colors: Array[Color], current: Color, on_pick: Callable) -> void:
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_tab_content.add_child(grid)
	for col in colors:
		var b := Button.new()
		b.custom_minimum_size = Vector2(48, 48)
		var active := col.is_equal_approx(current)
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(4 if active else 2)
		sb.border_color = Color(1.0, 0.82, 0.2) if active else Color(0.75, 0.68, 0.72)
		var hover := sb.duplicate() as StyleBoxFlat
		hover.border_width_left = 4
		hover.border_width_right = 4
		hover.border_width_top = 4
		hover.border_width_bottom = 4
		hover.border_color = Color.WHITE
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(func() -> void:
			Sfx.play("click", null, 1.2)
			on_pick.call(col))
		grid.add_child(b)


func _add_slider_row(label: String, prop: String, lo: float, hi: float, step: float) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 46
	row.add_theme_constant_override("separation", 12)
	_tab_content.add_child(row)

	var lbl := Label.new()
	lbl.text = label
	lbl.custom_minimum_size.x = 165
	lbl.add_theme_font_size_override("font_size", 18)
	row.add_child(lbl)

	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = float(working_breed.get(prop))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size.y = 40
	sl.add_theme_icon_override("grabber", _grabber_tex)
	sl.add_theme_icon_override("grabber_highlight", _grabber_tex)
	sl.value_changed.connect(func(v: float) -> void: set_prop(prop, v))
	row.add_child(sl)


func _pill_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	return b


func _big_button(text: String, bg: Color, fg: Color, min_sz: Vector2, font_sz: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", font_sz)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(24)
	sb.set_border_width_all(3)
	sb.border_color = Color(1, 1, 1, 0.85)
	sb.shadow_color = Color(0.2, 0.15, 0.25, 0.25)
	sb.shadow_size = 10
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = bg.lightened(0.08)
	var prs := sb.duplicate() as StyleBoxFlat
	prs.bg_color = bg.darkened(0.08)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", prs)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	return b


func _make_grabber_texture() -> ImageTexture:
	var sz := 30
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(sz * 0.5, sz * 0.5)
	for y in sz:
		for x in sz:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= 11.0:
				img.set_pixel(x, y, ACCENT)
			elif d <= 14.0:
				img.set_pixel(x, y, Color.WHITE)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = UiTheme.font_regular()
	t.default_font_size = 18
	t.set_font("font", "Button", UiTheme.font_bold())
	t.set_font("font", "Label", UiTheme.font_bold())
	t.set_font("font", "LineEdit", UiTheme.font_bold())

	var panel := UiTheme.make_stylebox(UiTheme.CREAM, Color(1, 1, 1, 0.85), 28, 3, 18)
	panel.set_content_margin_all(20)
	t.set_stylebox("panel", "PanelContainer", panel)

	var btn := StyleBoxFlat.new()
	btn.bg_color = Color(1.0, 1.0, 1.0, 0.92)
	btn.set_corner_radius_all(16)
	btn.set_content_margin_all(10)
	btn.set_border_width_all(2)
	btn.border_color = Color(0.88, 0.78, 0.82)
	var hover := btn.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1.0, 0.90, 0.92)
	var pressed := btn.duplicate() as StyleBoxFlat
	pressed.bg_color = ACCENT
	pressed.border_color = ACCENT.darkened(0.15)
	for cls in ["Button", "CheckButton"]:
		t.set_stylebox("normal", cls, btn)
		t.set_stylebox("hover", cls, hover)
		t.set_stylebox("pressed", cls, pressed)
		t.set_stylebox("hover_pressed", cls, pressed)
		t.set_stylebox("focus", cls, StyleBoxEmpty.new())
		t.set_color("font_color", cls, INK)
		t.set_color("font_hover_color", cls, INK)
		t.set_color("font_pressed_color", cls, Color.WHITE)
		t.set_color("font_hover_pressed_color", cls, Color.WHITE)

	var edit := StyleBoxFlat.new()
	edit.bg_color = Color.WHITE
	edit.set_corner_radius_all(12)
	edit.set_content_margin_all(8)
	edit.set_border_width_all(2)
	edit.border_color = Color(0.86, 0.74, 0.8)
	t.set_stylebox("normal", "LineEdit", edit)
	t.set_stylebox("focus", "LineEdit", edit)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.6, 0.5, 0.55))

	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.88, 0.80, 0.84)
	track.set_corner_radius_all(6)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = ACCENT.lightened(0.15)
	fill.set_corner_radius_all(6)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)

	t.set_color("font_color", "Label", INK)
	return t
