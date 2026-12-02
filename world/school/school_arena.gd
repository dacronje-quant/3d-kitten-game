class_name SchoolArena
extends Node3D
## Dedicated floating Sky Schoolyard Arena ("takes you somewhere else") where
## Miss Whiskers hosts 3 school-type mini-games alongside 4 AI kitten classmates:
##   - "stop_go"       Stop / Go (Red Light, Green Light)
##   - "copy_teacher"  Copy Teacher (Simon Says emote class)
##   - "color_dash"    Color Dash (Chalkboard tile match)
##
## Spawned on demand at ARENA_ORIGIN (high above Home Meadow among the clouds)
## and cleanly freed on return to the Cat School.

static var active: SchoolArena = null


static func is_copy_game_active() -> bool:
	return active != null and is_instance_valid(active) and active.game_id == "copy_teacher" and not active._victory


static func is_victory_open() -> bool:
	return active != null and is_instance_valid(active) and active._victory

const ARENA_ORIGIN := Vector3(0.0, 180.0, 0.0)
const ARENA_W := 22.0
const ARENA_L := 36.0
const FINISH_Z := -10.0
const START_Z := 11.5
## How long the How-to-Play card waits before a class starts by itself.
const INTRO_SECS := 6.0
## Copy Teacher: how long Miss Whiskers shows each move, and when the hint paw appears.
const COPY_SHOW_SECS := 2.2
const COPY_HINT_DELAY := 1.8
## Copy Teacher: her little round stage, close in front of the class.
const STAGE_Z := -6.4
const STAGE_H := 0.62

const GAME_META := {
	"stop_go": {
		"title": "Stop / Go!",
		"star_flag": "school_star_stop_go",
		"badge_title": "Red Light Champ",
		"reward_item": "backpack_cherry",
	},
	"copy_teacher": {
		"title": "Copy Teacher!",
		"star_flag": "school_star_copy_teacher",
		"badge_title": "Star Student",
		"reward_item": "round_glasses_golden",
	},
	"color_dash": {
		"title": "Color Dash!",
		"star_flag": "school_star_color_dash",
		"badge_title": "Color Whiz",
		"reward_item": "beret_cherry",
	},
}

const COPY_MOVES := [
	{"id": "sit", "label": "Sit", "anim": Kitten.Anim.SIT, "note": 0},
	{"id": "wave", "label": "Wave", "anim": Kitten.Anim.WAVE, "note": 2},
	{"id": "dance", "label": "Dance", "anim": Kitten.Anim.DANCE, "note": 4},
	{"id": "roll", "label": "Roll", "anim": Kitten.Anim.ROLL, "note": 5},
]

const DASH_COLORS := [
	{"id": "red", "label": "Red Apple!", "color": Color(0.95, 0.34, 0.40)},
	{"id": "blue", "label": "Blue Fish!", "color": Color(0.30, 0.66, 0.98)},
	{"id": "yellow", "label": "Gold Star!", "color": Color(1.0, 0.80, 0.22)},
	{"id": "green", "label": "Mint Leaf!", "color": Color(0.32, 0.82, 0.50)},
]

var player: KittenPlayer
var school: Node3D
var game_id := "stop_go"
var hud: SchoolHud
var _hud_layer: CanvasLayer
var _flash_layer: CanvasLayer

var _return_xf := Transform3D.IDENTITY
var _saved_void_level := -INF
var _rng := RandomNumberGenerator.new()

var _game_props: Node3D
var _teacher_root: Node3D
var _teacher_kitten: Kitten
var _teacher_yaw := 0.0
var _teacher_target_yaw := 0.0
## What Miss Whiskers says, in balloon letters over her head.
var _cue_root: Node3D
var _cues: Dictionary = {}
var _cue_text := ""
var _saved_far := 1400.0
var _board_emblem_mat: StandardMaterial3D
var _board_pic: MeshInstance3D
var _teacher_tag: Label3D
var _confetti: CPUParticles3D
var _classmates: Array[Dictionary] = []

# Shared state
var phase := "idle"
var _phase_t := 0.0
var _round := 0
var _stars := 0
var _victory := false
## Seconds left on the How-to-Play card (the class waits while it's up).
var _intro_left := 0.0
## Classes already played in this visit (no How-to-Play card on a replay).
var _played: Dictionary = {}

# Stop / Go state
var _lamp_mats: Dictionary = {}   # "red"|"yellow"|"green" -> StandardMaterial3D
var _stop_go_cp_z := START_Z
var _red_grace := 0.0
var _red_anchor := Vector3.ZERO
var _red_caught_cd := 0.0
var _red_still_t := 0.0
var _red_bonus_given := false
var stop_go_caught_count := 0

# Copy Teacher state
var copy_target_id := ""
var _copy_last_idx := -1
var _copy_turn_max := 6.0
var _submitting_move := false
var _copy_turn_t := 0.0

# Color Dash state
var dash_target_color := 0
var _dash_last_color := -1
var _dash_tiles: Array[Dictionary] = []   # {mesh, mat, pos: Vector3, color_idx: int}
var _dash_time_max := 4.2


static func enter(p: KittenPlayer, from_school: Node3D, id: String) -> SchoolArena:
	if p == null:
		return null
	if active != null and is_instance_valid(active):
		active.start_game(id)
		return active
	var arena := SchoolArena.new()
	arena.name = "SchoolArena"
	arena.player = p
	arena.school = from_school
	arena.position = ARENA_ORIGIN
	arena._saved_void_level = p.void_level
	if from_school and from_school.has_method("return_transform"):
		arena._return_xf = from_school.return_transform()
	else:
		arena._return_xf = p.global_transform
	active = arena
	p.get_tree().current_scene.add_child(arena)
	arena.start_game(id)
	return arena


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.randomize()
	var clouds := CloudSea.new()
	clouds.position = Vector3(0, -26.0, 0)
	add_child(clouds)
	_build_courtyard()
	_build_teacher()
	_build_classmates()
	_build_confetti()
	_build_hud()
	if player:
		if player.camera and player.camera.camera:
			_saved_far = player.camera.camera.far
			player.camera.camera.far = 5200.0
		player.return_offer = 0.0
		player.void_level = ARENA_ORIGIN.y - 6.0
		player.close_emote_wheel()
		player.close_world_map()
		if not player.emoted.is_connected(_on_player_emoted):
			player.emoted.connect(_on_player_emoted)
	var dn := get_tree().get_first_node_in_group("day_night") as DayNight
	if dn:
		dn.refresh()
	_warp_flash(Color(1.0, 0.96, 0.80))
	Sfx.play("school_bell", null, 1.0, -3.0)
	Sfx.play("sparkle", null, 1.1, -4.0)


func _exit_tree() -> void:
	if active == self:
		active = null
	if player and is_instance_valid(player):
		player.void_level = _saved_void_level
		if player.camera and is_instance_valid(player.camera) and player.camera.camera:
			player.camera.camera.far = _saved_far
		if player.emoted.is_connected(_on_player_emoted):
			player.emoted.disconnect(_on_player_emoted)
		if player.controls:
			player.controls.extra_block_rects.clear()
			player.controls.block_rect = Rect2()
	if _hud_layer and is_instance_valid(_hud_layer):
		_hud_layer.queue_free()
	if _flash_layer and is_instance_valid(_flash_layer):
		_flash_layer.queue_free()


# ---------------------------------------------------------------------------
# Courtyard environment, Teacher & 4 AI Classmates
# ---------------------------------------------------------------------------

func _build_courtyard() -> void:
	var mk := MeshKit.new()
	var grass := Color(0.46, 0.78, 0.38)
	var grass_top := Color(0.56, 0.86, 0.44)
	var earth := Color(0.68, 0.56, 0.42)
	var stone := Color(0.76, 0.74, 0.72)
	var cream := Color(0.98, 0.95, 0.88)
	var coral := Color(0.94, 0.44, 0.46)
	var wood := Color(0.72, 0.52, 0.34)
	var slate := Color(0.24, 0.38, 0.32)

	# Floating courtyard slab + stone rim + earth underside.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.45, 0)), Vector3(ARENA_W, 0.9, ARENA_L), grass, grass_top)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -1.5, 0)), Vector3(ARENA_W - 1.8, 1.3, ARENA_L - 2.2), earth)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -2.5, 0)), Vector3(ARENA_W - 5.2, 1.0, ARENA_L - 6.5), stone)
	# Fluffy sky clouds tucked under the floating courtyard.
	var cloud_pts := [
		Vector3(-9.5, -1.6, -14.0), Vector3(9.5, -1.5, -13.5), Vector3(-10.0, -1.7, 0.0),
		Vector3(10.0, -1.6, 1.0), Vector3(-9.2, -1.5, 14.0), Vector3(9.2, -1.7, 13.5),
		Vector3(0.0, -2.2, -16.2), Vector3(0.0, -2.2, 16.2), Vector3(-4.5, -2.8, -6.0), Vector3(4.5, -2.8, 7.0),
	]
	for k in cloud_pts.size():
		mk.sphere(Transform3D(Basis.IDENTITY, cloud_pts[k]), 3.2 + (k % 3) * 0.45, Color(1, 1, 1), 5, 10, 0.08, k * 5.0, 0.55, Color(0.86, 0.90, 0.98))

	# Cozy cream-and-coral picket fence around the perimeter.
	var fx := ARENA_W * 0.5 - 0.55
	var fz := ARENA_L * 0.5 - 0.65
	for side: float in [-1.0, 1.0]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(side * fx, 0.65, 0)), Vector3(0.14, 0.14, fz * 2.0), cream)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(side * fx, 0.30, 0)), Vector3(0.14, 0.14, fz * 2.0), cream)
		var n_posts := 15
		for i in n_posts:
			var z := lerpf(-fz, fz, float(i) / (n_posts - 1))
			mk.box(Transform3D(Basis.IDENTITY, Vector3(side * fx, 0.55, z)), Vector3(0.22, 1.1, 0.22), coral if i % 2 == 0 else cream)
	for side_z: float in [-1.0, 1.0]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.65, side_z * fz)), Vector3(fx * 2.0, 0.14, 0.14), cream)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.30, side_z * fz)), Vector3(fx * 2.0, 0.14, 0.14), cream)
		var n_posts := 11
		for i in n_posts:
			var x := lerpf(-fx, fx, float(i) / (n_posts - 1))
			mk.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.55, side_z * fz)), Vector3(0.22, 1.1, 0.22), coral if i % 2 == 0 else cream)

	# Giant decorative corner school pencils!
	var pencil_cols := [Color(1.0, 0.78, 0.24), Color(0.38, 0.76, 1.0), Color(1.0, 0.52, 0.68), Color(0.45, 0.86, 0.54)]
	var corners := [Vector3(-fx, 0, -fz), Vector3(fx, 0, -fz), Vector3(-fx, 0, fz), Vector3(fx, 0, fz)]
	for k in 4:
		var cp: Vector3 = corners[k]
		mk.cylinder(Transform3D(Basis.IDENTITY, cp), 0.36, 0.36, 3.2, 6, pencil_cols[k])
		mk.cylinder(Transform3D(Basis.IDENTITY, cp + Vector3(0, 3.2, 0)), 0.36, 0.05, 0.85, 6, Color(0.95, 0.84, 0.68))
		mk.cylinder(Transform3D(Basis.IDENTITY, cp + Vector3(0, 3.95, 0)), 0.08, 0.0, 0.22, 6, Color(0.22, 0.20, 0.26))

	# Festive bunting flags across the front and back skies.
	var flag_cols := [Color(1.0, 0.45, 0.55), Color(1.0, 0.82, 0.28), Color(0.38, 0.78, 1.0), Color(0.46, 0.88, 0.58), Color(0.76, 0.56, 1.0)]
	for fz_line in [-fz + 0.2, fz - 0.2]:
		for i in 12:
			var u := (float(i) + 0.5) / 12.0
			var x := lerpf(-fx + 0.6, fx - 0.6, u)
			var sag := sin(u * PI) * 0.75
			var y := 3.7 - sag
			mk.prism(Transform3D(Basis(Vector3.BACK, PI), Vector3(x, y, fz_line)), Vector3(0.65, 0.55, 0.08), flag_cols[i % flag_cols.size()])

	# Raised Teacher's Podium & giant Arena Chalkboard at the far (-Z) end.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.25, -12.6)), Vector3(4.6, 0.5, 2.6), wood, wood.lightened(0.12))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 2.3, -14.4)), Vector3(6.8, 3.6, 0.22), wood.darkened(0.1))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 2.3, -14.26)), Vector3(6.3, 3.1, 0.08), slate)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.72, -14.18)), Vector3(6.4, 0.14, 0.28), wood.lightened(0.1))
	# Gold stars along top of chalkboard frame.
	for k in 5:
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(-2.4 + k * 1.2, 4.18, -14.22)), 0.16, Color(1.0, 0.84, 0.24), 4, 8)
	mk.make_instance(self, "CourtyardMesh")

	# Glowing emblem panel on the Arena Chalkboard (used by Color Dash / Copy Teacher).
	var emb := MeshInstance3D.new()
	emb.name = "BoardEmblem"
	var bm := CylinderMesh.new()
	bm.top_radius = 1.12
	bm.bottom_radius = 1.20
	bm.height = 0.18
	bm.radial_segments = 48
	emb.mesh = bm
	emb.rotation.x = PI * 0.5
	_board_emblem_mat = StandardMaterial3D.new()
	_board_emblem_mat.albedo_color = Color(0.95, 0.85, 0.35)
	_board_emblem_mat.emission_enabled = true
	_board_emblem_mat.emission = Color(0.95, 0.85, 0.35)
	_board_emblem_mat.emission_energy_multiplier = 0.9
	emb.material_override = _board_emblem_mat
	emb.position = Vector3(-1.75, 2.45, -14.14)
	emb.visible = false
	add_child(emb)
	_board_pic = MeshInstance3D.new()
	_board_pic.position = Vector3(0, 0.10, 0)
	_board_pic.scale = Vector3(1.7, 1.3, 1.7)
	_board_pic.material_override = Text3D.toy(0.25, 0.35)
	emb.add_child(_board_pic)

	# Solid floor + perimeter safety walls (so the player can never jump off into the sky).
	var body := StaticBody3D.new()
	body.name = "CourtyardBody"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var add_box := func(sz: Vector3, pos: Vector3) -> void:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = sz
		cs.shape = b
		cs.position = pos
		body.add_child(cs)
	add_box.call(Vector3(ARENA_W, 1.0, ARENA_L), Vector3(0, -0.5, 0))
	add_box.call(Vector3(0.5, 6.0, ARENA_L), Vector3(-fx, 3.0, 0))
	add_box.call(Vector3(0.5, 6.0, ARENA_L), Vector3(fx, 3.0, 0))
	add_box.call(Vector3(ARENA_W, 6.0, 0.5), Vector3(0, 3.0, -fz))
	add_box.call(Vector3(ARENA_W, 6.0, 0.5), Vector3(0, 3.0, fz))
	add_box.call(Vector3(4.6, 0.5, 2.6), Vector3(0, 0.25, -12.6))
	add_child(body)

	# 4 cozy LampPosts (auto night_lights + mobile distance_fade) so night play stays bright.
	for lp_pos in [Vector3(-9.2, 0, -11.5), Vector3(9.2, 0, -11.5), Vector3(-9.2, 0, 11.5), Vector3(9.2, 0, 11.5)]:
		var lp := LampPost.new()
		lp.position = lp_pos
		add_child(lp)

	# And a stage light, so Miss Whiskers and her board are never a dark shape.
	var spot := OmniLight3D.new()
	spot.light_color = Color(1.0, 0.90, 0.74)
	spot.light_energy = 2.6
	spot.omni_range = 11.0
	spot.omni_attenuation = 0.8
	spot.position = Vector3(0, 4.4, -7.8)
	spot.visible = false
	spot.add_to_group("night_lights")
	add_child(spot)

	_game_props = Node3D.new()
	_game_props.name = "GameProps"
	add_child(_game_props)


func _build_teacher() -> void:
	_teacher_root = Node3D.new()
	_teacher_root.name = "ArenaTeacher"
	_teacher_root.position = Vector3(0, 0.5, -12.6)
	add_child(_teacher_root)

	_teacher_kitten = Kitten.new()
	var br := load("res://kittens/breeds/birman.tres") as KittenBreed
	_teacher_kitten.breed = br if br else KittenBreed.random()
	_teacher_kitten.fur_quality = 1 if OS.has_feature("mobile") else 2
	_teacher_kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 1.18
	_teacher_root.add_child(_teacher_kitten)
	OutfitBuilder.dress(_teacher_kitten, {
		"hat": "beret_cherry",
		"face": "round_glasses_golden",
		"neck": "bow_tie_cherry",
	})

	var tag := Label3D.new()
	tag.text = "Miss Whiskers"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color(1.0, 0.96, 0.80)
	tag.outline_modulate = Color(0.32, 0.20, 0.42)
	UiTheme.tag3d(tag, 0.28, 60.0)
	tag.position = Vector3(0, 1.65, 0)
	_teacher_root.add_child(tag)
	_teacher_tag = tag

	_cue_root = Node3D.new()
	_cue_root.name = "Cue"
	_teacher_root.add_child(_cue_root)


## Shows `text` over her head ("" = nothing). Each one is built once.
func _cue(text: String, col := UiTheme.GOLD) -> void:
	if text == _cue_text or _cue_root == null:
		return
	_cue_text = text
	_teacher_tag.visible = game_id != "color_dash"
	for k in _cues:
		(_cues[k] as Node3D).visible = k == text
	if text == "":
		return
	if not _cues.has(text):
		var holder := Node3D.new()
		holder.add_child(Text3D.make(text, 0.86, col.lerp(Color.WHITE, 0.12), Color(0.36, 0.18, 0.52), 0.15, 6.0, 0.30))
		_cue_root.add_child(holder)
		_cues[text] = holder
	# Up close on her little stage in Copy Teacher, far off by the board otherwise.
	# (In Color Dash it's written on the board, beside the picture.)
	_cue_root.position = {"copy_teacher": Vector3(0, 2.15, 0.3), "color_dash": Vector3(1.35, 2.45, -0.9)}.get(game_id, Vector3(0, 2.65, 0.3))
	var n: Node3D = _cues[text]
	var full: float = {"copy_teacher": 0.52, "color_dash": 0.66}.get(game_id, 1.15)
	n.scale = Vector3.ONE * 0.05
	n.create_tween().tween_property(n, "scale", Vector3.ONE * full, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_classmates() -> void:
	_classmates.clear()
	var roster := [
		{"name": "Mochi", "breed": "siamese", "outfit": {"hat": "bow_bubblegum"}, "lane": -5.2, "speed": 4.2, "slip": 0.22},
		{"name": "Biscuit", "breed": "tuxedo", "outfit": {"back": "backpack_sky"}, "lane": -2.4, "speed": 4.7, "slip": 0.15},
		{"name": "Nutmeg", "breed": "ginger_tabby", "outfit": {"hat": "beanie_sunny"}, "lane": 2.4, "speed": 4.4, "slip": 0.28},
		{"name": "Clover", "breed": "scottish_fold", "outfit": {"neck": "bow_tie_mint"}, "lane": 5.2, "speed": 3.9, "slip": 0.18},
	]
	for r in roster:
		var root := Node3D.new()
		root.name = "Classmate_" + str(r.name)
		add_child(root)
		var k := Kitten.new()
		var br := load("res://kittens/breeds/%s.tres" % str(r.breed)) as KittenBreed
		k.breed = br if br else KittenBreed.random()
		k.fur_quality = 1 if OS.has_feature("mobile") else 2
		k.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 0.94
		root.add_child(k)
		OutfitBuilder.dress(k, r.outfit as Dictionary)
		var tag := Label3D.new()
		tag.text = str(r.name)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.modulate = Color(1, 1, 1)
		tag.outline_modulate = Color(0.28, 0.22, 0.42)
		UiTheme.tag3d(tag, 0.24, 40.0)
		tag.position = Vector3(0, 1.32, 0)
		root.add_child(tag)
		var hearts := Seat.make_hearts()
		root.add_child(hearts)
		_classmates.append({
			"root": root,
			"kitten": k,
			"hearts": hearts,
			"name": str(r.name),
			"lane": float(r.lane),
			"speed": float(r.speed),
			"slip": float(r.slip),
			"goal": Vector3.ZERO,
			"slipped": false,
		})


func _build_confetti() -> void:
	_confetti = CPUParticles3D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 70
	_confetti.lifetime = 2.0
	_confetti.explosiveness = 0.85
	_confetti.direction = Vector3.UP
	_confetti.spread = 65.0
	_confetti.initial_velocity_min = 5.0
	_confetti.initial_velocity_max = 9.0
	_confetti.gravity = Vector3(0, -6.5, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.16, 0.11)
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	cm.vertex_color_use_as_albedo = true
	qm.material = cm
	_confetti.mesh = qm
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 0.45, 0.58), Color(1, 0.84, 0.28), Color(0.38, 0.78, 1), Color(0.46, 0.90, 0.56)])
	grad.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	_confetti.color_initial_ramp = grad
	add_child(_confetti)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 6
	add_child(_hud_layer)
	hud = SchoolHud.new()
	hud.controls = player.controls if player else null
	_hud_layer.add_child(hud)
	hud.leave_requested.connect(return_to_school)
	hud.play_again_requested.connect(func() -> void: start_game(game_id))
	hud.switch_game_requested.connect(func(other_id: String) -> void: start_game(other_id))
	hud.copy_move_picked.connect(submit_copy_move)
	hud.intro_dismissed.connect(_on_intro_done)


func _warp_flash(col: Color) -> void:
	if _flash_layer and is_instance_valid(_flash_layer):
		_flash_layer.queue_free()
	_flash_layer = CanvasLayer.new()
	_flash_layer.layer = 9
	get_tree().current_scene.add_child(_flash_layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(col.r, col.g, col.b, 0.78)
	_flash_layer.add_child(rect)
	var fl := _flash_layer
	var tw := rect.create_tween()
	tw.tween_property(rect, "color:a", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(fl):
			fl.queue_free())


# ---------------------------------------------------------------------------
# Game setup & switching
# ---------------------------------------------------------------------------

func start_game(id: String) -> void:
	if not GAME_META.has(id):
		id = "stop_go"
	game_id = id
	_victory = false
	_round = 0
	_stars = 0
	stop_go_caught_count = 0
	_clear_game_props()
	if _board_emblem_mat and has_node("BoardEmblem"):
		$BoardEmblem.visible = false
	_cue("")
	if player:
		player.clear_emote()
		player.close_emote_wheel()
		player.close_world_map()
		if player.activity:
			player.end_activity()
	if hud:
		hud.set_game(id)
	if _teacher_root:
		_teacher_root.scale = Vector3.ONE
	# First time this visit: a How-to-Play card, and the class waits for it.
	var wants_intro := not _played.has(id)
	_played[id] = true
	_intro_left = INTRO_SECS if wants_intro else 0.0
	match id:
		"stop_go":
			_setup_stop_go()
		"copy_teacher":
			_setup_copy_teacher()
		"color_dash":
			_setup_color_dash()
	if wants_intro:
		if hud:
			hud.show_intro(id, INTRO_SECS)
		if _teacher_kitten:
			_teacher_kitten.anim = Kitten.Anim.WAVE


## Starts the class now (tests, or the card was tapped).
func skip_intro() -> void:
	if hud:
		hud.hide_intro(false)
	_on_intro_done()


## The How-to-Play card closed: the first round begins.
func _on_intro_done() -> void:
	_intro_left = 0.0
	if _victory or phase != "intro":
		return
	match game_id:
		"copy_teacher":
			_start_copy_round()
		"color_dash":
			_start_dash_round()


## While the How-to-Play card is up: Miss Whiskers waves hello.
func _wait_for_intro(status: String) -> void:
	phase = "intro"
	_phase_t = 0.0
	_teacher_kitten.anim = Kitten.Anim.WAVE
	_cue("Hello, class!")
	hud.status_text = status
	hud.banner_accent = UiTheme.GOLD
	hud.target_move = ""
	hud.copy_phase = ""
	hud.timer_frac = 0.0


func _clear_game_props() -> void:
	_lamp_mats.clear()
	_dash_tiles.clear()
	for c in _game_props.get_children():
		_game_props.remove_child(c)
		c.queue_free()


func _place_player_arena(local_pos: Vector3, face_yaw := PI, cam_pitch := -0.30) -> void:
	if player == null:
		return
	var wp := global_position + local_pos
	if player.camera:
		player.camera.yaw = face_yaw + PI
		player.camera.pitch = cam_pitch
	player.place_at(wp, face_yaw)


func return_to_school() -> void:
	if player and is_instance_valid(player):
		player.clear_emote()
		player.close_emote_wheel()
		player.close_world_map()
		if player.activity:
			player.end_activity()
		player.void_level = _saved_void_level
		if player.controls:
			player.controls.extra_block_rects.clear()
			player.controls.block_rect = Rect2()
		var yaw := _return_xf.basis.get_euler().y
		if player.camera:
			player.camera.yaw = yaw + PI
			player.camera.pitch = -0.35
		player.place_at(_return_xf.origin, yaw)
		_warp_flash(Color(1.0, 0.94, 0.78))
		Sfx.play("sparkle", _return_xf.origin, 1.15)
	if school and is_instance_valid(school) and school.has_method("refresh_stars"):
		school.refresh_stars()
	active = null
	queue_free()


# ---------------------------------------------------------------------------
# Mini-Game 1: Stop / Go (Red Light, Green Light)
# ---------------------------------------------------------------------------

func _setup_stop_go() -> void:
	_stop_go_cp_z = START_Z
	_teacher_root.position = Vector3(0, 0.5, -12.6)
	_teacher_yaw = 0.0
	_teacher_target_yaw = 0.0
	_teacher_kitten.rotation.y = 0.0
	_teacher_kitten.anim = Kitten.Anim.WAVE

	# Painted pastel track, start line, 2 checkpoint stripes, and checkered finish line.
	var mk := MeshKit.new()
	mk.jitter = 0.0
	# Painted flush with the grass (tops at most ~1.5 cm up), so paws stay on top.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.5)), Vector3(14.0, 0.012, 24.0), Color(0.96, 0.92, 0.82))
	# Five pastel lanes and their dividers
	var lanes := [[-5.75, 2.5, Color(1.0, 0.72, 0.76)], [-3.0, 3.0, Color(1.0, 0.88, 0.62)], [0.0, 3.0, Color(0.74, 0.94, 0.78)], [3.0, 3.0, Color(0.70, 0.90, 1.0)], [5.75, 2.5, Color(0.84, 0.78, 1.0)]]
	for l in lanes:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(l[0], 0.002, 0.5)), Vector3(l[1], 0.012, 24.0), l[2])
	for lx in [-4.5, -1.5, 1.5, 4.5]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(lx, 0.006, 0.5)), Vector3(0.12, 0.008, 22.0), Color(1, 1, 1))
	# Start line (sky blue)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.008, START_Z)), Vector3(14.0, 0.01, 0.7), Color(0.42, 0.76, 1.0))
	# Two gentle checkpoint stripes (mint & gold)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.008, 4.0)), Vector3(14.0, 0.01, 0.55), Color(0.45, 0.88, 0.62))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.008, -3.5)), Vector3(14.0, 0.01, 0.55), Color(1.0, 0.82, 0.34))
	# Checkered finish line at FINISH_Z
	for i in 14:
		var col := Color(0.18, 0.16, 0.24) if i % 2 == 0 else Color(1, 1, 1)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(-6.5 + i * 1.0, 0.009, FINISH_Z)), Vector3(1.0, 0.012, 0.9), col)
	mk.make_instance(_game_props, "StopGoTrack").material_override = Text3D.toy(0.06, 0.85)
	# The big traffic light beside Teacher's podium.
	var lamps := SchoolDiorama.traffic_light(_game_props, Vector3(4.1, 0.0, -12.2), 1.35)
	_lamp_mats = {"red": lamps[0], "yellow": lamps[1], "green": lamps[2]}

	_place_player_arena(Vector3(0, 0.15, START_Z), PI, -0.28)
	for cm in _classmates:
		var root: Node3D = cm.root
		root.position = Vector3(float(cm.lane), 0.012, START_Z + 0.2)
		(cm.kitten as Kitten).rotation.y = PI
		(cm.kitten as Kitten).anim = Kitten.Anim.IDLE
		cm.slipped = false

	hud.round_max = 1
	_set_stop_go_phase("countdown", 1.5)


func _set_stop_go_phase(p: String, dur: float) -> void:
	phase = p
	_phase_t = dur
	_set_traffic_light(p)
	match p:
		"countdown":
			_teacher_target_yaw = 0.0
			_cue("Ready...!")
			hud.light_state = "yellow"
			hud.status_text = "Get Ready!"
			hud.banner_accent = UiTheme.GOLD
			Sfx.note(0)
		"green":
			_teacher_target_yaw = PI
			_teacher_kitten.anim = Kitten.Anim.IDLE
			_cue("GO!", UiTheme.MINT)
			hud.light_state = "green"
			hud.status_text = "GREEN LIGHT · GO!"
			hud.banner_accent = UiTheme.MINT
			Sfx.note(4)
			if _red_bonus_given:
				_red_bonus_given = false
				Game.add_coins(1)
				hud.show_flash("Super Statue! +1 Coin", UiTheme.MINT, 1.1)
		"yellow":
			_teacher_target_yaw = PI * 0.55
			_cue("Slow...")
			hud.light_state = "yellow"
			hud.status_text = "GET READY TO FREEZE..."
			hud.banner_accent = UiTheme.GOLD
			Sfx.play("click", null, 1.35)
		"red":
			_teacher_target_yaw = 0.0
			_teacher_kitten.anim = Kitten.Anim.IDLE
			_teacher_kitten.meow()
			_cue("STOP!", UiTheme.CORAL)
			hud.light_state = "red"
			hud.status_text = "RED LIGHT · FREEZE!"
			hud.banner_accent = UiTheme.CORAL
			Sfx.play("whistle", null, 1.0, -3.0)
			_red_grace = 0.32
			_red_caught_cd = 0.0
			_red_still_t = 0.0
			_red_bonus_given = false
			_red_anchor = player.global_position if player else Vector3.ZERO
			for cm in _classmates:
				cm.slipped = _rng.randf() < float(cm.slip)


func _set_traffic_light(active_light: String) -> void:
	var cols := {"red": SchoolDiorama.RED, "yellow": SchoolDiorama.AMBER, "green": SchoolDiorama.GREEN}
	for k in _lamp_mats:
		SchoolDiorama.light_lamp(_lamp_mats[k], cols[k], k == active_light)


func _tick_stop_go(delta: float) -> void:
	if player == null:
		return
	var local_z := player.global_position.z - global_position.z
	hud.progress = clampf((START_Z - local_z) / (START_Z - FINISH_Z), 0.0, 1.0)

	# Update gentle checkpoints as player progresses.
	if local_z <= 4.0 and _stop_go_cp_z > 4.0:
		_stop_go_cp_z = 4.0
		Sfx.play("pop", player.global_position, 1.2)
		hud.show_flash("Checkpoint!", UiTheme.MINT, 0.9)
	elif local_z <= -3.5 and _stop_go_cp_z > -3.5:
		_stop_go_cp_z = -3.5
		Sfx.play("pop", player.global_position, 1.35)
		hud.show_flash("Almost There!", UiTheme.GOLD, 0.9)

	# Check finish line!
	if local_z <= FINISH_Z and phase != "countdown":
		_finish_stop_go()
		return

	_phase_t -= delta
	match phase:
		"countdown":
			_hold_behind_start_line()
			if _phase_t <= 0.0:
				_set_stop_go_phase("green", _green_secs(true))
		"green":
			_move_stop_go_classmates(delta, true)
			if _phase_t <= 0.0:
				_set_stop_go_phase("yellow", 0.95)
		"yellow":
			_move_stop_go_classmates(delta, false)
			if _phase_t <= 0.0:
				_set_stop_go_phase("red", _rng.randf_range(2.0, 2.7))
		"red":
			_move_stop_go_classmates(delta, false)
			_red_caught_cd = maxf(0.0, _red_caught_cd - delta)
			if _red_grace > 0.0:
				_red_grace -= delta
				if _red_grace <= 0.0:
					_red_anchor = player.global_position
			else:
				var moved := Vector2(player.global_position.x - _red_anchor.x, player.global_position.z - _red_anchor.z).length()
				var hspeed := Vector2(player.velocity.x, player.velocity.z).length()
				var jumped := not player.is_on_floor()
				if _red_caught_cd <= 0.0 and (moved > 0.42 or hspeed > 1.4 or jumped):
					_on_stop_go_caught()
				elif hspeed < 0.25 and player.is_on_floor():
					_red_still_t += delta
					if _red_still_t >= 0.35 and player.active_emote == "":
						player.active_emote = "loaf"
						player.kitten.anim = Kitten.Anim.LOAF
					if _red_still_t >= 1.15:
						_red_bonus_given = true
			if _phase_t <= 0.0:
				_set_stop_go_phase("green", _green_secs(false))


## How long a green light lasts. A kitten runs 6.5 m/s and the track is about
## 21.5 m, so greens are short (the race takes a few stop/go turns) and now and
## then one is a quick fake-out.
func _green_secs(first: bool) -> float:
	if not first and _rng.randf() < 0.25:
		return _rng.randf_range(0.7, 1.0)
	return _rng.randf_range(1.3, 2.0) if first else _rng.randf_range(1.2, 2.2)


## No head start: stay behind the blue start line until the first green light.
func _hold_behind_start_line() -> void:
	if player == null:
		return
	var local_z := player.global_position.z - global_position.z
	if local_z < START_Z - 0.9:
		player.global_position.z = global_position.z + START_Z - 0.9
		player.velocity.z = maxf(player.velocity.z, 0.0)


func _on_stop_go_caught() -> void:
	_red_caught_cd = 1.1
	_red_still_t = 0.0
	_red_bonus_given = false
	stop_go_caught_count += 1
	Sfx.play("boing", player.global_position, 1.15)
	_teacher_kitten.meow()
	var local_p := player.global_position - global_position
	var back_z := clampf(local_p.z + 3.5, FINISH_Z + 1.5, _stop_go_cp_z)
	player.clear_emote()
	player.place_at(global_position + Vector3(local_p.x, 0.15, back_z), PI)
	_red_anchor = player.global_position
	hud.show_flash("Oops! Freeze on Red!", UiTheme.CORAL, 1.2)


func _move_stop_go_classmates(delta: float, running: bool) -> void:
	for cm in _classmates:
		var root: Node3D = cm.root
		var k: Kitten = cm.kitten
		if running:
			if root.position.z > FINISH_Z + 0.6:
				root.position.z -= float(cm.speed) * delta
				k.rotation.y = PI
				k.anim = Kitten.Anim.RUN
				k.gait_speed = float(cm.speed) / 3.4
			else:
				k.anim = Kitten.Anim.DANCE
		else:
			if phase == "red" and cm.slipped and root.position.z < START_Z - 1.5:
				cm.slipped = false
				root.position.z = minf(START_Z, root.position.z + 2.2)
				k.anim = Kitten.Anim.JUMP
			else:
				k.anim = Kitten.Anim.LOAF if phase == "red" else Kitten.Anim.SIT


func _finish_stop_go() -> void:
	var earned := 3 if stop_go_caught_count == 0 else (2 if stop_go_caught_count <= 2 else 1)
	_complete_class(earned, 3, 15, 40, true)


# ---------------------------------------------------------------------------
# Mini-Game 2: Copy Teacher! (Simon Says Emote Class)
# ---------------------------------------------------------------------------

func _setup_copy_teacher() -> void:
	# Miss Whiskers stands on a little round stage right in front of the class,
	# a bit bigger than usual, so every move is easy to see.
	_teacher_root.position = Vector3(0, STAGE_H, STAGE_Z)
	_teacher_root.scale = Vector3.ONE * 1.4
	_teacher_yaw = 0.0
	_teacher_target_yaw = 0.0
	_teacher_kitten.rotation.y = 0.0
	_round = 0
	_stars = 0
	_copy_last_idx = -1

	# Cozy circular class rug + 5 colorful round mats, laid flush with the
	# grass (tops at most 2 cm up) so the kittens stand on them, not in them.
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.04, -2.5)), 7.2, 7.2, 0.045, 32, Color(0.96, 0.90, 0.78))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.04, -2.5)), 5.8, 5.8, 0.05, 32, Color(0.98, 0.80, 0.84))
	# Player center gold-rimmed mat
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.04, -1.5)), 1.25, 1.25, 0.055, 24, Color(1.0, 0.82, 0.26))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.04, -1.5)), 1.05, 1.05, 0.06, 24, Color(1.0, 0.96, 0.88))
	var mat_spots := [Vector3(-4.2, 0, -2.6), Vector3(-2.3, 0, -1.8), Vector3(2.3, 0, -1.8), Vector3(4.2, 0, -2.6)]
	var mat_cols := [Color(0.55, 0.82, 1.0), Color(0.55, 0.90, 0.70), Color(1.0, 0.76, 0.48), Color(0.78, 0.64, 1.0)]
	for i in 4:
		mk.cylinder(Transform3D(Basis.IDENTITY, mat_spots[i] + Vector3(0, -0.04, 0)), 1.05, 1.05, 0.055, 20, mat_cols[i])
		var cm := _classmates[i]
		(cm.root as Node3D).position = mat_spots[i] + Vector3(0, 0.015, 0)
		var to_t := _teacher_root.position - (cm.root as Node3D).position
		(cm.kitten as Kitten).rotation.y = atan2(to_t.x, to_t.z)
		(cm.kitten as Kitten).anim = Kitten.Anim.SIT
	# Teacher's stage: cream top, coral skirt, gold trim and stars around it.
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, STAGE_Z)), 1.75, 1.6, STAGE_H, 28, Color(0.94, 0.46, 0.50), true, 1, Color(0.96, 0.58, 0.60))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, STAGE_H - 0.06, STAGE_Z)), 1.66, 1.66, 0.08, 28, Color(1.0, 0.82, 0.30))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, STAGE_H, STAGE_Z)), 1.5, 1.5, 0.02, 28, Color(1.0, 0.96, 0.88))
	for k in 8:
		var a := TAU * k / 8.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.72, STAGE_H * 0.5, STAGE_Z + sin(a) * 1.72)), 0.09, Color(1.0, 0.86, 0.32), 4, 8)
	mk.make_instance(_game_props, "CopyMats").material_override = Text3D.toy(0.06, 0.8)

	var stage_body := StaticBody3D.new()
	stage_body.name = "TeacherStage"
	stage_body.collision_layer = Layers.WORLD
	stage_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.75
	cyl.height = STAGE_H
	cs.shape = cyl
	cs.position = Vector3(0, STAGE_H * 0.5, STAGE_Z)
	stage_body.add_child(cs)
	_game_props.add_child(stage_body)

	_place_player_arena(Vector3(0, 0.12, -1.5), PI, -0.20)
	hud.max_stars = 5
	hud.stars = 0
	hud.round_max = 5
	if _intro_left > 0.0:
		_wait_for_intro("Get ready for class!")
	else:
		_start_copy_round()


func _start_copy_round() -> void:
	if _round >= 5:
		_complete_class(_stars, 5, 6 + _stars * 2, 20 + _stars * 6, _stars >= 3)
		return
	var idx := _rng.randi() % COPY_MOVES.size()
	if idx == _copy_last_idx:
		idx = (idx + 1) % COPY_MOVES.size()
	_copy_last_idx = idx
	var m: Dictionary = COPY_MOVES[idx]
	copy_target_id = str(m.id)
	phase = "show"
	_phase_t = COPY_SHOW_SECS
	_copy_turn_t = 0.0
	_teacher_kitten.anim = m.anim as Kitten.Anim
	_teacher_kitten.meow()
	_cue(str(m.label) + "!", UiTheme.AQUA)
	Sfx.note(int(m.note))
	hud.target_move = copy_target_id
	hud.copy_buttons_active = false
	hud.copy_phase = "show"
	hud.hint_on = false
	hud.round_idx = _round
	hud.status_text = "Miss Whiskers does: %s!" % str(m.label)
	hud.banner_accent = UiTheme.LAVENDER
	hud.timer_frac = 0.0
	for cm in _classmates:
		(cm.kitten as Kitten).anim = Kitten.Anim.IDLE


func _tick_copy_teacher(delta: float) -> void:
	_phase_t -= delta
	match phase:
		"show":
			if _phase_t <= 0.0:
				phase = "turn"
				_phase_t = _copy_turn_max
				_copy_turn_t = 0.0
				hud.copy_buttons_active = true
				hud.copy_phase = "turn"
				hud.status_text = "Your turn! Do %s too!" % _copy_label(copy_target_id)
				hud.banner_accent = UiTheme.MINT
				Sfx.play("pop", null, 1.3, -6.0)
		"turn":
			_copy_turn_t += delta
			hud.hint_on = hud.hint_on or _copy_turn_t >= COPY_HINT_DELAY
			hud.timer_frac = clampf(_phase_t / _copy_turn_max, 0.0, 1.0)
			if _phase_t <= 0.0:
				hud.copy_buttons_active = false
				hud.copy_phase = "pause"
				hud.show_flash("Nice try! Next move!", UiTheme.GOLD, 1.0)
				_round += 1
				phase = "pause"
				_phase_t = 1.0
		"pause":
			hud.timer_frac = 0.0
			if _phase_t <= 0.0:
				_start_copy_round()


func _copy_label(id: String) -> String:
	for m in COPY_MOVES:
		if str(m.id) == id:
			return str(m.label)
	return id


func submit_copy_move(move_id: String) -> void:
	if _victory or game_id != "copy_teacher" or phase != "turn":
		return
	_submitting_move = true
	if player:
		player.play_emote(move_id)
	_submitting_move = false
	_evaluate_copy_move(move_id)


func _on_player_emoted(emote_id: String) -> void:
	if _submitting_move or _victory or game_id != "copy_teacher" or phase != "turn":
		return
	_evaluate_copy_move(emote_id)


func _evaluate_copy_move(move_id: String) -> void:
	if move_id == copy_target_id:
		_stars += 1
		hud.stars = _stars
		hud.copy_buttons_active = false
		hud.copy_phase = "pause"
		hud.burst_button(move_id)
		hud.status_text = "Purr-fect match!"
		hud.banner_accent = UiTheme.GOLD
		hud.show_flash("Awesome! ★", UiTheme.GOLD, 1.0)
		Sfx.play("chime", null, 1.15, -3.0)
		var anim := KittenPlayer._anim_for_emote(move_id)
		for cm in _classmates:
			(cm.kitten as Kitten).anim = anim
			var h: CPUParticles3D = cm.hearts
			h.global_position = (cm.root as Node3D).global_position + Vector3.UP * 1.1
			h.one_shot = true
			h.restart()
			h.emitting = true
		_round += 1
		phase = "pause"
		_phase_t = 1.15
	else:
		Sfx.play("quack", null, 1.25, -4.0)
		hud.shake_button(move_id)
		# Show which one she did straight away.
		hud.hint_on = true
		hud.show_flash("Oops! Try %s!" % _copy_label(copy_target_id), UiTheme.CORAL, 1.0)


# ---------------------------------------------------------------------------
# Mini-Game 3: Color Dash! (Chalkboard Tile Match)
# ---------------------------------------------------------------------------

func _setup_color_dash() -> void:
	_teacher_root.position = Vector3(0, 0.5, -12.6)
	_teacher_yaw = 0.0
	_teacher_target_yaw = 0.0
	_teacher_kitten.rotation.y = 0.0
	_round = 0
	_stars = 0
	_dash_last_color = -1
	_dash_tiles.clear()

	# 4x4 grid of 16 glossy colored playground pads.
	# Tiles sit almost flush with the grass (top 1.5 cm up) so paws stay on top.
	var cushion := MeshKit.new()
	cushion.jitter = 0.0
	SchoolDiorama.pad(cushion, Transform3D(Basis.IDENTITY, Vector3(0, -0.13, 0)), Vector2(1.45, 1.45), 0.16, 0.10, Color.WHITE, Color(0.72, 0.72, 0.78))
	var bm := cushion.commit()
	for row in 4:
		for col in 4:
			var pos := Vector3((col - 1.5) * 3.1, -0.015, -1.0 + (row - 1.5) * 3.1)
			var mi := MeshInstance3D.new()
			mi.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.roughness = 0.45
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.emission_enabled = true
			mat.emission_energy_multiplier = 0.25
			mi.material_override = mat
			mi.position = pos
			_game_props.add_child(mi)
			# A low white relief of the thing she calls (2 cm: paws still stand on top).
			var pic := MeshInstance3D.new()
			pic.position = Vector3(0, 0.03, 0)
			pic.scale = Vector3(1.75, 0.22, 1.75)
			pic.material_override = Text3D.toy(0.14, 0.6)
			pic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.add_child(pic)
			_dash_tiles.append({"mesh": mi, "mat": mat, "pic": pic, "pos": pos, "color_idx": (row * 4 + col) % 4})

	_shuffle_dash_tiles()
	_place_player_arena(Vector3(0, 0.16, 0.5), PI, -0.35)
	for i in _classmates.size():
		var cm := _classmates[i]
		(cm.root as Node3D).position = Vector3(-4.5 + i * 3.0, 0.02, 3.2)
		(cm.kitten as Kitten).rotation.y = PI
		(cm.kitten as Kitten).anim = Kitten.Anim.IDLE
	hud.max_stars = 5
	hud.stars = 0
	hud.round_max = 5
	if _intro_left > 0.0:
		_wait_for_intro("Get ready to dash!")
	else:
		_start_dash_round()


func _shuffle_dash_tiles() -> void:
	var bag: Array[int] = [0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3]
	for i in range(bag.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var tmp := bag[i]
		bag[i] = bag[j]
		bag[j] = tmp
	for i in _dash_tiles.size():
		var t: Dictionary = _dash_tiles[i]
		t.color_idx = bag[i]
		var col: Color = DASH_COLORS[bag[i]].color
		(t.pic as MeshInstance3D).mesh = SchoolDiorama.emblem_mesh(bag[i])
		(t.pic as MeshInstance3D).visible = true
		var mat: StandardMaterial3D = t.mat
		mat.albedo_color = col
		mat.emission = col
		mat.emission_energy_multiplier = 0.22
		(t.mesh as Node3D).position.y = -0.015


func _start_dash_round() -> void:
	if _round >= 5:
		_complete_class(_stars, 5, 6 + _stars * 2, 20 + _stars * 6, _stars >= 3)
		return
	if _round > 0:
		_shuffle_dash_tiles()
	var c := _rng.randi() % DASH_COLORS.size()
	if c == _dash_last_color:
		c = (c + 1) % DASH_COLORS.size()
	_dash_last_color = c
	dash_target_color = c
	var info: Dictionary = DASH_COLORS[c]
	var col: Color = info.color

	phase = "call"
	_phase_t = 0.85
	_dash_time_max = maxf(3.2, 4.3 - _round * 0.22)
	_teacher_kitten.anim = Kitten.Anim.WAVE
	_teacher_kitten.meow()
	_cue(str(info.label), col)
	if has_node("BoardEmblem"):
		$BoardEmblem.visible = true
		_board_emblem_mat.albedo_color = col
		_board_emblem_mat.emission = col
		_board_emblem_mat.emission_energy_multiplier = 0.8
		_board_pic.mesh = SchoolDiorama.emblem_mesh(c)
	hud.target_color_idx = c
	hud.round_idx = _round
	hud.status_text = "Run to " + str(info.label)
	hud.banner_accent = col
	hud.timer_frac = 1.0
	Sfx.note(c * 2)

	# Assign each AI classmate a target tile (mostly right color, occasional silly mistake!).
	var matching: Array[Vector3] = []
	var wrong: Array[Vector3] = []
	for t in _dash_tiles:
		if int(t.color_idx) == c:
			matching.append(t.pos as Vector3)
		else:
			wrong.append(t.pos as Vector3)
	for i in _classmates.size():
		var cm := _classmates[i]
		var pick_right := _rng.randf() > float(cm.slip)
		var pool := matching if pick_right else wrong
		var g: Vector3 = pool[_rng.randi() % pool.size()]
		cm.goal = Vector3(g.x + _rng.randf_range(-0.6, 0.6), 0.02, g.z + _rng.randf_range(-0.6, 0.6))


func find_tile_position(color_idx: int) -> Vector3:
	for t in _dash_tiles:
		if int(t.color_idx) == color_idx:
			return global_position + (t.pos as Vector3) + Vector3.UP * 0.14
	return global_position + Vector3(0, 0.15, 0)


func _tick_color_dash(delta: float) -> void:
	_phase_t -= delta
	match phase:
		"call":
			if _phase_t <= 0.0:
				phase = "dash"
				_phase_t = _dash_time_max
		"dash":
			hud.timer_frac = clampf(_phase_t / _dash_time_max, 0.0, 1.0)
			_move_dash_classmates(delta)
			if _phase_t <= 0.0:
				_resolve_dash_round()
		"resolve":
			hud.timer_frac = 0.0
			if _phase_t <= 0.0:
				_round += 1
				_start_dash_round()


func _move_dash_classmates(delta: float) -> void:
	for cm in _classmates:
		var root: Node3D = cm.root
		var k: Kitten = cm.kitten
		var goal: Vector3 = cm.goal
		var d := Vector3(goal.x - root.position.x, 0.0, goal.z - root.position.z)
		if d.length() > 0.25:
			var step := d.normalized() * minf(float(cm.speed) * 1.15 * delta, d.length())
			root.position += step
			k.rotation.y = atan2(d.x, d.z)
			k.anim = Kitten.Anim.RUN
			k.gait_speed = 1.25
		else:
			k.anim = Kitten.Anim.SIT


func _resolve_dash_round() -> void:
	phase = "resolve"
	_phase_t = 1.25
	var local_p := (player.global_position - global_position) if player else Vector3.ZERO
	var on_right := false
	for t in _dash_tiles:
		var is_match := int(t.color_idx) == dash_target_color
		var mat: StandardMaterial3D = t.mat
		var mesh: Node3D = t.mesh
		if is_match:
			mat.emission_energy_multiplier = 1.5
			mesh.position.y = 0.0
			var tp: Vector3 = t.pos
			if absf(local_p.x - tp.x) <= 1.65 and absf(local_p.z - tp.z) <= 1.65:
				on_right = true
		else:
			mat.albedo_color = (DASH_COLORS[int(t.color_idx)].color as Color).darkened(0.55)
			mat.emission_energy_multiplier = 0.0
			mesh.position.y = -0.026
			(t.pic as MeshInstance3D).visible = false
	if on_right:
		_stars += 1
		hud.stars = _stars
		hud.show_flash("Great Catch! ★", UiTheme.MINT, 1.1)
		Sfx.play("coin", player.global_position, 1.15)
		if player:
			player.celebrate()
	else:
		hud.show_flash("Boing! Try the next color!", UiTheme.CORAL, 1.1)
		Sfx.play("boing", player.global_position, 1.05)
		if player and player.is_on_floor():
			player.velocity.y = 5.5


# ---------------------------------------------------------------------------
# Victory & Main Loop
# ---------------------------------------------------------------------------

func _complete_class(earned_stars: int, max_s: int, coins_won: int, xp_won: int, unlock_star: bool) -> void:
	if _victory:
		return
	_victory = true
	phase = "victory"
	var meta: Dictionary = GAME_META[game_id]
	var badge_text := ""
	Game.add_coins(coins_won)
	Game.add_xp(xp_won)
	if unlock_star and not Game.has_flag(str(meta.star_flag)):
		Game.set_flag(str(meta.star_flag), true)
		badge_text = "★ School Star Earned: %s!" % str(meta.badge_title)
		Game.toast.emit("badge", "School Star · " + str(meta.badge_title))
		var reward_id := str(meta.reward_item)
		if reward_id != "" and not Game.owned.has(reward_id):
			Game.unlock_item(reward_id, false, true)
	if _confetti and player:
		_confetti.global_position = player.global_position + Vector3.UP * 1.4
		_confetti.restart()
	Sfx.play("badge", null, 1.05, -2.0)
	_teacher_kitten.anim = Kitten.Anim.DANCE
	_teacher_target_yaw = 0.0
	_cue("Hooray!")
	for cm in _classmates:
		(cm.kitten as Kitten).anim = Kitten.Anim.DANCE
	if player:
		player.celebrate()
	if hud:
		hud.show_victory(str(meta.title).trim_suffix("!") + " complete!", earned_stars, max_s, coins_won, xp_won, badge_text)


func _process(delta: float) -> void:
	if _teacher_kitten:
		_teacher_yaw = lerp_angle(_teacher_yaw, _teacher_target_yaw, 1.0 - exp(-delta * 11.0))
		_teacher_kitten.rotation.y = _teacher_yaw
	if _cue_text != "":
		# The letters turn to face whoever is looking.
		var cam := get_viewport().get_camera_3d()
		if cam:
			var to := cam.global_position - _cue_root.global_position
			_cue_root.global_rotation = Vector3(0, atan2(to.x, to.z), sin(Time.get_ticks_msec() * 0.0022) * 0.03)
	if _victory:
		return
	if _intro_left > 0.0:
		_intro_left -= delta
		if game_id == "stop_go":
			_hold_behind_start_line()
		if _intro_left <= 0.0:
			if hud and hud.intro_visible():
				hud.hide_intro(false)
			_on_intro_done()
		return
	match game_id:
		"stop_go":
			_tick_stop_go(delta)
		"copy_teacher":
			_tick_copy_teacher(delta)
		"color_dash":
			_tick_color_dash(delta)
