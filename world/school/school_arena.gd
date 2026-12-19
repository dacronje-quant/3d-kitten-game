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
		"title": "Copy Cat!",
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
var _stop_go_first_done := false
var _bonus_coins: Array[Dictionary] = []   # {node, pos: Vector2, taken: bool}
var _freeze_sparkle: CPUParticles3D
var stop_go_caught_count := 0

# Copy Teacher state
var copy_target_id := ""
var copy_sequence: Array[String] = []
var copy_step := 0
var _show_step := 0
var _show_gap := 0.0
var _copy_last_idx := -1
var _copy_turn_max := 6.0
var _submitting_move := false
var _copy_turn_t := 0.0

# Color Dash state
var dash_target_color := 0
var _dash_last_color := -1
var _dash_tiles: Array[Dictionary] = []   # {mesh, mat, pic, pos: Vector3, color_idx: int, tw}
var _dash_time_max := 4.2
var _dash_memory_round := false
var _dash_fast_ok := false
var _dash_fast_t := 0.0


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
	_hold_islands(true)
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
			player.camera.open_air = true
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


func _hold_islands(on: bool) -> void:
	var st := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer if is_inside_tree() else null
	if st:
		st.hold = on


func _exit_tree() -> void:
	if active == self:
		active = null
	_hold_islands(false)
	if player and is_instance_valid(player):
		player.void_level = _saved_void_level
		if player.camera and is_instance_valid(player.camera) and player.camera.camera:
			player.camera.camera.far = _saved_far
			player.camera.open_air = false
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
			"tumbling": false,
			"hop_cd": 0.0,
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

	_freeze_sparkle = CPUParticles3D.new()
	_freeze_sparkle.emitting = false
	_freeze_sparkle.one_shot = true
	_freeze_sparkle.amount = 20
	_freeze_sparkle.lifetime = 0.62
	_freeze_sparkle.explosiveness = 0.95
	_freeze_sparkle.direction = Vector3.UP
	_freeze_sparkle.spread = 110.0
	_freeze_sparkle.initial_velocity_min = 1.8
	_freeze_sparkle.initial_velocity_max = 4.2
	_freeze_sparkle.gravity = Vector3(0, -3.2, 0)
	var sqm := QuadMesh.new()
	sqm.size = Vector2(0.18, 0.18)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	FxMat.sprite(sqm, sm, "sparkle")
	_freeze_sparkle.mesh = sqm
	var sgrad := Gradient.new()
	sgrad.colors = PackedColorArray([Color(1.0, 0.96, 0.52), Color(0.55, 1.0, 0.84), Color(1.0, 1.0, 1.0)])
	sgrad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_freeze_sparkle.color_initial_ramp = sgrad
	add_child(_freeze_sparkle)


func _sparkle_burst(world_pos: Vector3) -> void:
	if _freeze_sparkle == null or not is_instance_valid(_freeze_sparkle):
		return
	_freeze_sparkle.global_position = world_pos
	_freeze_sparkle.restart()
	_freeze_sparkle.emitting = true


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
	for t in _dash_tiles:
		var tw: Tween = t.get("tw")
		if tw and is_instance_valid(tw):
			tw.kill()
	_dash_tiles.clear()
	_bonus_coins.clear()
	for cm in _classmates:
		var tw: Tween = cm.get("tumble_tw")
		if tw and is_instance_valid(tw):
			tw.kill()
		cm.tumble_tw = null
		cm.tumbling = false
		cm.hop_cd = 0.0
		var k: Kitten = cm.kitten
		if k and is_instance_valid(k):
			k.rotation.x = 0.0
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
	_stop_go_first_done = false
	_teacher_root.position = Vector3(0, 0.5, -12.6)
	_teacher_yaw = 0.0
	_teacher_target_yaw = 0.0
	_teacher_kitten.rotation.y = 0.0
	_teacher_kitten.anim = Kitten.Anim.WAVE

	# Painted pastel track, start line, 2 checkpoint stripes, and checkered finish line.
	var mk := MeshKit.new()
	mk.jitter = 0.0
	# Painted flush with the grass (tops at most ~1.5 cm up), so paws stay on top.
	# Five pastel lanes and their dividers
	var lanes := [[-5.75, 2.5, Color(1.0, 0.72, 0.76)], [-3.0, 3.0, Color(1.0, 0.88, 0.62)], [0.0, 3.0, Color(0.74, 0.94, 0.78)], [3.0, 3.0, Color(0.70, 0.90, 1.0)], [5.75, 2.5, Color(0.84, 0.78, 1.0)]]
	for l in lanes:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(l[0], -0.002, 0.5)), Vector3(l[1], 0.016, 24.0), l[2])
	for lx in [-4.5, -1.5, 1.5, 4.5]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(lx, 0.005, 0.5)), Vector3(0.12, 0.014, 22.0), Color(1, 1, 1))
	# Start line (sky blue)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.010, START_Z)), Vector3(14.0, 0.016, 0.7), Color(0.42, 0.76, 1.0))
	# Two gentle checkpoint stripes (mint & gold)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.010, 4.0)), Vector3(14.0, 0.016, 0.55), Color(0.45, 0.88, 0.62))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.010, -3.5)), Vector3(14.0, 0.016, 0.55), Color(1.0, 0.82, 0.34))
	# Checkered finish line at FINISH_Z
	for i in 14:
		var col := Color(0.18, 0.16, 0.24) if i % 2 == 0 else Color(1, 1, 1)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(-6.5 + i * 1.0, 0.012, FINISH_Z)), Vector3(1.0, 0.016, 0.9), col)
	mk.make_instance(_game_props, "StopGoTrack").material_override = Text3D.toy(0.06, 0.85)

	# 2 staggered tiny foam mini-hurdles (center lane stays clear for young kids).
	var hmk := MeshKit.new()
	hmk.jitter = 0.0
	var hurdle_body := StaticBody3D.new()
	hurdle_body.name = "MiniHurdles"
	hurdle_body.collision_layer = Layers.WORLD
	hurdle_body.collision_mask = 0
	var hurdle_spots := [Vector3(-3.0, 0.0, 6.5), Vector3(3.0, 0.0, -0.5)]
	var hurdle_cols := [Color(1.0, 0.58, 0.68), Color(0.42, 0.80, 1.0)]
	for hi in hurdle_spots.size():
		var hp: Vector3 = hurdle_spots[hi]
		var hcol: Color = hurdle_cols[hi]
		var bar_w := 2.2
		var bar_h := 0.34
		# Soft foam end uprights + rounded feet
		for sx: float in [-1.0, 1.0]:
			var px := hp.x + sx * (bar_w * 0.5 - 0.1)
			hmk.box(Transform3D(Basis.IDENTITY, Vector3(px, 0.05, hp.z)), Vector3(0.24, 0.10, 0.42), Color(1.0, 0.98, 0.94))
			hmk.box(Transform3D(Basis.IDENTITY, Vector3(px, bar_h * 0.5, hp.z)), Vector3(0.16, bar_h, 0.16), hcol)
		# Striped soft foam crossbar (top at 0.34 m)
		for si in 5:
			var seg_w := bar_w / 5.0
			var seg_x := hp.x - bar_w * 0.5 + (float(si) + 0.5) * seg_w
			var scol := hcol if si % 2 == 0 else Color(1.0, 0.98, 0.94)
			hmk.box(Transform3D(Basis.IDENTITY, Vector3(seg_x, bar_h - 0.07, hp.z)), Vector3(seg_w, 0.14, 0.18), scol)
		var hcs := CollisionShape3D.new()
		var hb := BoxShape3D.new()
		hb.size = Vector3(bar_w, bar_h, 0.22)
		hcs.shape = hb
		hcs.position = Vector3(hp.x, bar_h * 0.5, hp.z)
		hurdle_body.add_child(hcs)
	hmk.make_instance(_game_props, "FoamHurdlesMesh").material_override = Text3D.toy(0.12, 0.72)
	_game_props.add_child(hurdle_body)

	# 3 floating bonus Fish Coins placed on outer/hurdle lanes.
	_bonus_coins.clear()
	var coin_spots: Array[Vector2] = [Vector2(-3.0, 4.8), Vector2(3.0, -2.2), Vector2(-3.0, -5.8)]
	for ci in coin_spots.size():
		var cp := coin_spots[ci]
		var coin_mi := MeshInstance3D.new()
		coin_mi.name = "BonusCoin_%d" % ci
		coin_mi.mesh = FishCoin.fish_mesh()
		coin_mi.scale = Vector3.ONE * 1.15
		coin_mi.position = Vector3(cp.x, 0.58, cp.y)
		coin_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_game_props.add_child(coin_mi)
		_bonus_coins.append({"node": coin_mi, "pos": cp, "taken": false})

	# The big traffic light beside Teacher's podium.
	var lamps := SchoolDiorama.traffic_light(_game_props, Vector3(4.1, 0.0, -12.2), 1.35)
	_lamp_mats = {"red": lamps[0], "yellow": lamps[1], "green": lamps[2]}

	_place_player_arena(Vector3(0, 0.15, START_Z), PI, -0.28)
	for cm in _classmates:
		var root: Node3D = cm.root
		root.position = Vector3(float(cm.lane), 0.012, START_Z + 0.2)
		(cm.kitten as Kitten).rotation.y = PI
		(cm.kitten as Kitten).rotation.x = 0.0
		(cm.kitten as Kitten).anim = Kitten.Anim.IDLE
		cm.slipped = false
		cm.tumbling = false
		cm.hop_cd = 0.0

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
			hud.status_text = "Ready?"
			hud.banner_accent = UiTheme.GOLD
			Sfx.note(0)
		"green":
			_teacher_target_yaw = PI
			_teacher_kitten.anim = Kitten.Anim.IDLE
			_cue("GO!", UiTheme.MINT)
			hud.light_state = "green"
			hud.status_text = "GO!"
			hud.banner_accent = UiTheme.MINT
			Sfx.note(4)
			if _red_bonus_given:
				_red_bonus_given = false
				Game.add_coins(1)
				hud.show_flash("Super statue!", UiTheme.MINT, 1.1)
		"yellow":
			_teacher_target_yaw = PI * 0.55
			_cue("Slow...")
			hud.light_state = "yellow"
			hud.status_text = "Slow..."
			hud.banner_accent = UiTheme.GOLD
			Sfx.play("click", null, 1.35)
		"red":
			_teacher_target_yaw = 0.0
			_teacher_kitten.anim = Kitten.Anim.IDLE
			_teacher_kitten.meow()
			_cue("STOP!", UiTheme.CORAL)
			hud.light_state = "red"
			hud.status_text = "STOP!"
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
	var local_p := player.global_position - global_position
	var local_z := local_p.z
	hud.progress = clampf((START_Z - local_z) / (START_Z - FINISH_Z), 0.0, 1.0)

	# Collect floating bonus Fish Coins on outer/hurdle lanes.
	if phase != "countdown":
		var pxz := Vector2(local_p.x, local_z)
		for c in _bonus_coins:
			if c.taken:
				continue
			if pxz.distance_to(c.pos as Vector2) < 1.25:
				c.taken = true
				var cn := c.node as MeshInstance3D
				if cn and is_instance_valid(cn):
					Sfx.play("coin", cn.global_position, 1.15)
					_sparkle_burst(cn.global_position)
					cn.visible = false
				Game.add_coins(2)
				hud.show_flash("+2!", UiTheme.GOLD, 0.9)

	# Update gentle checkpoints as player progresses.
	if local_z <= 4.0 and _stop_go_cp_z > 4.0:
		_stop_go_cp_z = 4.0
		Sfx.play("pop", player.global_position, 1.2)
		hud.show_flash("Checkpoint!", UiTheme.MINT, 0.9)
	elif local_z <= -3.5 and _stop_go_cp_z > -3.5:
		_stop_go_cp_z = -3.5
		Sfx.play("pop", player.global_position, 1.35)
		hud.show_flash("Nearly there!", UiTheme.GOLD, 0.9)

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
				var y_dur := 0.95 if Game.is_easy_mode() else _rng.randf_range(0.55, 1.05)
				_set_stop_go_phase("yellow", y_dur)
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
					if _red_still_t >= 0.85 and not _red_bonus_given:
						_red_bonus_given = true
						_sparkle_burst(player.global_position + Vector3.UP * 0.65)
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
	hud.show_flash("Oops!", UiTheme.CORAL, 1.2)


func _move_stop_go_classmates(delta: float, running: bool) -> void:
	for cm in _classmates:
		var root: Node3D = cm.root
		var k: Kitten = cm.kitten
		cm.hop_cd = maxf(0.0, float(cm.get("hop_cd", 0.0)) - delta)
		if cm.get("tumbling", false):
			continue
		if running:
			if root.position.z > FINISH_Z + 0.6:
				var prev_z := root.position.z
				root.position.z -= float(cm.speed) * delta
				k.rotation.y = PI
				# Cute little hop over the staggered foam hurdles on inner lanes.
				var hit_left := absf(root.position.x + 3.0) < 1.2 and prev_z > 6.5 and root.position.z <= 6.5
				var hit_right := absf(root.position.x - 3.0) < 1.2 and prev_z > -0.5 and root.position.z <= -0.5
				if (hit_left or hit_right) and float(cm.hop_cd) <= 0.0:
					cm.hop_cd = 0.55
					k.anim = Kitten.Anim.JUMP
					var htw := root.create_tween()
					htw.tween_property(root, "position:y", 0.52, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					htw.tween_property(root, "position:y", 0.012, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				elif float(cm.hop_cd) <= 0.2:
					k.anim = Kitten.Anim.RUN
					k.gait_speed = float(cm.speed) / 3.4
				if root.position.z <= FINISH_Z + 0.6:
					_stop_go_first_done = true
			else:
				_stop_go_first_done = true
				k.anim = Kitten.Anim.DANCE
		else:
			if phase == "red" and cm.slipped and root.position.z < START_Z - 1.5:
				cm.slipped = false
				cm.tumbling = true
				k.anim = Kitten.Anim.JUMP
				var target_z := minf(START_Z, root.position.z + 2.2)
				var old_tw: Tween = cm.get("tumble_tw")
				if old_tw and is_instance_valid(old_tw):
					old_tw.kill()
				var tw := root.create_tween().set_parallel(true)
				tw.tween_property(root, "position:z", target_z, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(root, "position:y", 0.85, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(root, "position:y", 0.012, 0.22).set_delay(0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(k, "rotation:x", TAU, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				tw.chain().tween_callback(func() -> void:
					if is_instance_valid(k):
						k.rotation.x = 0.0
					cm.tumbling = false
					cm.tumble_tw = null)
				cm.tumble_tw = tw
			else:
				k.anim = Kitten.Anim.LOAF if phase == "red" else Kitten.Anim.SIT


func _finish_stop_go() -> void:
	var earned := 3 if stop_go_caught_count == 0 else (2 if stop_go_caught_count <= 2 else 1)
	var first_place := not _stop_go_first_done
	var coins_won := 15 + (5 if first_place else 0)
	if first_place:
		hud.show_flash("1st Place!", UiTheme.GOLD, 1.4)
	_complete_class(earned, 3, coins_won, 40, true)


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
	copy_sequence.clear()
	copy_step = 0
	_show_step = 0
	_show_gap = 0.0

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
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, STAGE_H - 0.06, STAGE_Z)), 1.66, 1.66, 0.07, 28, Color(1.0, 0.82, 0.30))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, STAGE_H, STAGE_Z)), 1.5, 1.5, 0.024, 28, Color(1.0, 0.96, 0.88))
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
		_wait_for_intro("Ready?")
	else:
		_start_copy_round()


func _copy_seq_length(r: int) -> int:
	if Game.is_easy_mode():
		return 1 if r <= 2 else 2
	if r <= 1:
		return 1
	return 2 if r <= 3 else 3


func _copy_move_info(id: String) -> Dictionary:
	for m in COPY_MOVES:
		if str(m.id) == id:
			return m
	return COPY_MOVES[0]


func _present_copy_show_step(step_idx: int) -> void:
	if step_idx < 0 or step_idx >= copy_sequence.size():
		return
	var m := _copy_move_info(copy_sequence[step_idx])
	_teacher_kitten.anim = m.anim as Kitten.Anim
	if step_idx == 0:
		_teacher_kitten.meow()
	_cue(str(m.label) + "!", UiTheme.AQUA)
	Sfx.note(int(m.note), null, false)
	hud.target_move = str(m.id)
	hud.copy_seq_idx = step_idx
	hud.status_text = "%s!" % str(m.label)


func _start_copy_round() -> void:
	if _round >= 5:
		_complete_class(_stars, 5, 6 + _stars * 2, 20 + _stars * 6, _stars >= 3)
		return
	copy_sequence.clear()
	var seq_len := _copy_seq_length(_round)
	var prev_idx := _copy_last_idx
	for s in seq_len:
		var idx := _rng.randi() % COPY_MOVES.size()
		if idx == prev_idx:
			idx = (idx + 1 + (_rng.randi() % (COPY_MOVES.size() - 1))) % COPY_MOVES.size()
		prev_idx = idx
		if s == 0:
			_copy_last_idx = idx
		copy_sequence.append(str(COPY_MOVES[idx].id))
	copy_step = 0
	_show_step = 0
	_show_gap = 0.0
	copy_target_id = copy_sequence[0]
	phase = "show"
	_phase_t = 2.1 if seq_len == 1 else 1.45
	_copy_turn_t = 0.0
	hud.copy_seq_len = seq_len
	hud.copy_seq_idx = 0
	hud.copy_buttons_active = false
	hud.copy_phase = "show"
	hud.hint_on = false
	hud.round_idx = _round
	hud.banner_accent = UiTheme.LAVENDER
	hud.timer_frac = 0.0
	_present_copy_show_step(0)
	for cm in _classmates:
		(cm.kitten as Kitten).anim = Kitten.Anim.IDLE


func _tick_copy_teacher(delta: float) -> void:
	match phase:
		"show":
			if _show_gap > 0.0:
				_show_gap -= delta
				if _show_gap <= 0.0:
					_show_step += 1
					_present_copy_show_step(_show_step)
					_phase_t = 1.45
				return
			_phase_t -= delta
			if _phase_t <= 0.0:
				if _show_step + 1 < copy_sequence.size():
					_show_gap = 0.15
					_teacher_kitten.anim = Kitten.Anim.IDLE
					_cue("")
					hud.target_move = ""
				else:
					phase = "turn"
					copy_step = 0
					if not copy_sequence.is_empty():
						copy_target_id = copy_sequence[0]
					_copy_turn_max = 5.0 + float(maxi(copy_sequence.size(), 1) - 1) * 3.0
					_phase_t = _copy_turn_max
					_copy_turn_t = 0.0
					hud.copy_buttons_active = true
					hud.copy_phase = "turn"
					hud.target_move = copy_target_id
					hud.copy_seq_idx = 0
					hud.status_text = "%s!" % _copy_label(copy_target_id)
					hud.banner_accent = UiTheme.MINT
					Sfx.play("pop", null, 1.3, -6.0)
		"turn":
			_phase_t -= delta
			_copy_turn_t += delta
			hud.hint_on = hud.hint_on or _copy_turn_t >= COPY_HINT_DELAY
			hud.timer_frac = clampf(_phase_t / _copy_turn_max, 0.0, 1.0)
			if _phase_t <= 0.0:
				hud.copy_buttons_active = false
				hud.copy_phase = "pause"
				hud.show_flash("Nice try!", UiTheme.GOLD, 1.0)
				_round += 1
				phase = "pause"
				_phase_t = 1.0
		"pause":
			_phase_t -= delta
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
		hud.burst_button(move_id)
		copy_step += 1
		_copy_turn_t = 0.0
		hud.hint_on = false
		if copy_step < copy_sequence.size():
			Sfx.note(2 + copy_step * 2, null, false)
			copy_target_id = copy_sequence[copy_step]
			hud.target_move = copy_target_id
			hud.copy_seq_idx = copy_step
			hud.status_text = "%s!" % _copy_label(copy_target_id)
			hud.show_flash("Nice!", UiTheme.MINT, 0.75)
		else:
			_stars += 1
			hud.stars = _stars
			hud.copy_seq_idx = copy_sequence.size()
			hud.copy_buttons_active = false
			hud.copy_phase = "pause"
			hud.status_text = "Purr-fect!"
			hud.banner_accent = UiTheme.GOLD
			hud.show_flash("Awesome!", UiTheme.GOLD, 1.0)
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
		hud.show_flash("Oops! %s!" % _copy_label(copy_target_id), UiTheme.CORAL, 1.0)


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
	_dash_memory_round = false
	_dash_fast_ok = false
	_dash_fast_t = 0.0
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
			_dash_tiles.append({"mesh": mi, "mat": mat, "pic": pic, "pos": pos, "color_idx": (row * 4 + col) % 4, "tw": null})

	_shuffle_dash_tiles()
	_place_player_arena(Vector3(0, 0.16, 0.5), PI, -0.35)
	for i in _classmates.size():
		var cm := _classmates[i]
		(cm.root as Node3D).position = Vector3(-4.5 + i * 3.0, 0.02, 3.2)
		(cm.kitten as Kitten).rotation.y = PI
		(cm.kitten as Kitten).rotation.x = 0.0
		(cm.kitten as Kitten).anim = Kitten.Anim.IDLE
	hud.max_stars = 5
	hud.stars = 0
	hud.round_max = 5
	if _intro_left > 0.0:
		_wait_for_intro("Ready?")
	else:
		_start_dash_round()


func _dash_safe_count(r: int) -> int:
	var ri := clampi(r, 0, 4)
	var counts := [4, 4, 3, 3, 2] if Game.is_easy_mode() else [4, 4, 3, 2, 1]
	return counts[ri]


func _shuffle_dash_tiles(target_c := -1, safe_count := 4) -> void:
	var bag: Array[int] = []
	if target_c >= 0:
		var safe := clampi(safe_count, 1, 16)
		for _s in safe:
			bag.append(target_c)
		var others: Array[int] = []
		for ci in DASH_COLORS.size():
			if ci != target_c:
				others.append(ci)
		var rem := 16 - safe
		for k in rem:
			bag.append(others[k % others.size()])
	else:
		bag = [0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3]
	for i in range(bag.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var tmp := bag[i]
		bag[i] = bag[j]
		bag[j] = tmp
	for i in _dash_tiles.size():
		var t: Dictionary = _dash_tiles[i]
		var old_tw: Tween = t.get("tw")
		if old_tw and is_instance_valid(old_tw):
			old_tw.kill()
		t.tw = null
		t.color_idx = bag[i]
		var col: Color = DASH_COLORS[bag[i]].color
		(t.pic as MeshInstance3D).mesh = SchoolDiorama.emblem_mesh(bag[i])
		(t.pic as MeshInstance3D).visible = true
		var mat: StandardMaterial3D = t.mat
		mat.albedo_color = col
		mat.emission = col
		mat.emission_energy_multiplier = 0.22
		var mesh: Node3D = t.mesh
		mesh.rotation = Vector3.ZERO
		mesh.position.y = -0.015


func _start_dash_round() -> void:
	if _round >= 5:
		_complete_class(_stars, 5, 6 + _stars * 2, 20 + _stars * 6, _stars >= 3)
		return
	var c := _rng.randi() % DASH_COLORS.size()
	if c == _dash_last_color:
		c = (c + 1) % DASH_COLORS.size()
	_dash_last_color = c
	dash_target_color = c
	var safe_n := _dash_safe_count(_round)
	_shuffle_dash_tiles(c, safe_n)
	var info: Dictionary = DASH_COLORS[c]
	var col: Color = info.color

	_dash_memory_round = not Game.is_easy_mode() and _round >= 3
	_dash_fast_ok = false
	_dash_fast_t = 0.0
	var timers := [3.9, 3.5, 3.1, 2.8, 2.6]
	_dash_time_max = timers[clampi(_round, 0, 4)] + (0.8 if Game.is_easy_mode() else 0.0)
	if _dash_memory_round:
		for t in _dash_tiles:
			(t.mat as StandardMaterial3D).emission_energy_multiplier = 0.45

	phase = "call"
	_phase_t = 1.45 if _dash_memory_round else 0.85
	_teacher_kitten.anim = Kitten.Anim.WAVE
	_teacher_kitten.meow()
	_cue("Remember!" if _dash_memory_round else str(info.label), col)
	if has_node("BoardEmblem"):
		$BoardEmblem.visible = true
		_board_emblem_mat.albedo_color = col
		_board_emblem_mat.emission = col
		_board_emblem_mat.emission_energy_multiplier = 0.8
		_board_pic.mesh = SchoolDiorama.emblem_mesh(c)
	hud.target_color_idx = c
	hud.round_idx = _round
	hud.status_text = "Remember!" if _dash_memory_round else str(info.label)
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
		var old_tw: Tween = cm.get("tumble_tw")
		if old_tw and is_instance_valid(old_tw):
			old_tw.kill()
		cm.tumble_tw = null
		var root: Node3D = cm.root
		root.position.y = 0.02
		(cm.kitten as Kitten).rotation.x = 0.0
		var pick_right := _rng.randf() > float(cm.slip)
		var pool := matching if (pick_right and not matching.is_empty()) else wrong
		var g: Vector3 = pool[_rng.randi() % pool.size()]
		cm.goal = Vector3(g.x + _rng.randf_range(-0.6, 0.6), 0.02, g.z + _rng.randf_range(-0.6, 0.6))


func find_tile_position(color_idx: int) -> Vector3:
	for t in _dash_tiles:
		if int(t.color_idx) == color_idx:
			return global_position + (t.pos as Vector3) + Vector3.UP * 0.14
	return global_position + Vector3(0, 0.15, 0)


func _is_on_matching_tile(local_p: Vector3) -> bool:
	for t in _dash_tiles:
		if int(t.color_idx) == dash_target_color:
			var tp: Vector3 = t.pos
			if absf(local_p.x - tp.x) <= 1.65 and absf(local_p.z - tp.z) <= 1.65:
				return true
	return false


func _tick_color_dash(delta: float) -> void:
	_phase_t -= delta
	match phase:
		"call":
			if _phase_t <= 0.0:
				phase = "dash"
				_phase_t = _dash_time_max
				_dash_fast_ok = false
				_dash_fast_t = 0.0
				var info: Dictionary = DASH_COLORS[dash_target_color]
				hud.status_text = str(info.label)
				_cue(str(info.label), info.color)
				if _dash_memory_round:
					var cream := Color(0.95, 0.93, 1.0)
					for t in _dash_tiles:
						var mat: StandardMaterial3D = t.mat
						mat.albedo_color = cream
						mat.emission = cream
						mat.emission_energy_multiplier = 0.08
						(t.pic as MeshInstance3D).visible = false
		"dash":
			hud.timer_frac = clampf(_phase_t / _dash_time_max, 0.0, 1.0)
			if player:
				var local_p := player.global_position - global_position
				if _is_on_matching_tile(local_p):
					_dash_fast_t += delta
					if _phase_t > _dash_time_max * 0.40:
						_dash_fast_ok = true
				elif _dash_fast_ok:
					_dash_fast_ok = false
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
		var c_idx := int(t.color_idx)
		var is_match := c_idx == dash_target_color
		var real_col: Color = DASH_COLORS[c_idx].color
		var mat: StandardMaterial3D = t.mat
		var mesh: Node3D = t.mesh
		var old_tw: Tween = t.get("tw")
		if old_tw and is_instance_valid(old_tw):
			old_tw.kill()
		var tw := mesh.create_tween().set_parallel(true)
		if is_match:
			mat.albedo_color = real_col
			mat.emission = real_col
			mat.emission_energy_multiplier = 1.6
			(t.pic as MeshInstance3D).visible = true
			tw.tween_property(mesh, "position:y", 0.08, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(mesh, "rotation:x", 0.0, 0.14)
			var tp: Vector3 = t.pos
			if absf(local_p.x - tp.x) <= 1.65 and absf(local_p.z - tp.z) <= 1.65:
				on_right = true
		else:
			mat.albedo_color = real_col.darkened(0.55)
			mat.emission = real_col
			mat.emission_energy_multiplier = 0.0
			(t.pic as MeshInstance3D).visible = false
			tw.tween_property(mesh, "rotation:x", 0.72, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(mesh, "position:y", -0.32, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tw = tw

	# Boing classmates on wrong tiles visibly into the air!
	for cm in _classmates:
		var root: Node3D = cm.root
		var k: Kitten = cm.kitten
		if _is_on_matching_tile(root.position):
			k.anim = Kitten.Anim.DANCE
		else:
			k.anim = Kitten.Anim.JUMP
			var old_tw: Tween = cm.get("tumble_tw")
			if old_tw and is_instance_valid(old_tw):
				old_tw.kill()
			var btw := root.create_tween()
			btw.tween_property(root, "position:y", 1.35, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			btw.tween_property(root, "position:y", 0.02, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			cm.tumble_tw = btw

	if on_right:
		_stars += 1
		hud.stars = _stars
		if _dash_fast_ok:
			Game.add_coins(1)
			hud.show_flash("Super Fast!", UiTheme.GOLD, 1.15)
		else:
			hud.show_flash("Great catch!", UiTheme.MINT, 1.1)
		Sfx.play("coin", player.global_position, 1.15)
		if player:
			player.celebrate()
	else:
		hud.show_flash("Boing!", UiTheme.CORAL, 1.1)
		Sfx.play("boing", player.global_position, 1.05)
		if player and player.is_on_floor():
			player.velocity.y = 6.2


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
		badge_text = str(meta.badge_title) + "!"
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
		hud.show_victory("Hooray!", earned_stars, max_s, coins_won, xp_won, badge_text)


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
