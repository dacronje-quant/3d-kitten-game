@tool
class_name Kitten
extends Node3D
## A fully procedural, rigged and animated kitten. Give it a [KittenBreed] and
## it builds its own skeleton, skinned mesh, shell fur and eyes.
##
## The kitten faces +Z (Vector3.MODEL_FRONT) and its paws rest at this node's origin.
## All animation is procedural, so it adapts to every body shape. The available
## states are idle, walk, run, sit, loaf, sleep and jump. Blinking, glances, ear
## twitches, breathing and tail sway run on top of all of them.
##
## [codeblock]
## var k := Kitten.new()
## k.breed = load("res://kittens/breeds/siamese.tres")
## add_child(k)
## k.anim = Kitten.Anim.SIT
## k.meow()
## [/codeblock]

signal rebuilt

enum Anim { IDLE, WALK, RUN, SIT, LOAF, SLEEP, JUMP, STRETCH, WAVE, ROLL, GROOM, DANCE, TRUMPET, MAGIC_SPELL, ROYAL_BOW, FLY }
enum Face { NORMAL, HAPPY, SURPRISED, SLEEPY }

const FUR_BASE_SHADER := preload("res://kittens/shaders/kitten_fur_base.gdshader")
const FUR_SHELL_SHADER := preload("res://kittens/shaders/kitten_fur_shell.gdshader")
const EYE_SHADER := preload("res://kittens/shaders/kitten_eye.gdshader")
const NOSE_SHADER := preload("res://kittens/shaders/kitten_nose.gdshader")
const WHISKER_SHADER := preload("res://kittens/shaders/kitten_whisker.gdshader")
const HORN_SHADER := preload("res://kittens/shaders/kittycorn_horn.gdshader")
const MANE_SHADER := preload("res://kittens/shaders/kittycorn_mane.gdshader")
## Fur shells per quality level: Off, Low (mobile), Medium, High.
const SHELLS_BY_QUALITY: PackedInt32Array = [0, 8, 14, 22]
const B := KittenBuilder.Bone
const BLEND_TIME := 0.28
## When each leg swings, in parts of a stride (front left and right, rear left and right).
const GALLOP: PackedFloat32Array = [0.0, 0.12, 0.5, 0.62]
const STROLL: PackedFloat32Array = [0.25, 0.75, 0.0, 0.5]
## How much of the sit tilt comes from bending the spine rather than the hips.
const SIT_SPINE_SHARE := 0.9
## Extra upward bend of the chest when sitting (does not change shoulder height).
const SIT_CHEST_LIFT := 0.35
## How many built kitten shapes rebuild() keeps for reuse.
const BUILD_CACHE := 16

static var _built: Dictionary = {}
static var _being_built: Dictionary = {}   # geometry hash -> true, while warm() is at it

@export var breed: KittenBreed:
	set(value):
		breed = value
		if is_inside_tree():
			rebuild()
@export var anim: Anim = Anim.IDLE
## 0 = no shells (flat fur), 1 = mobile, 2 = default, 3 = hero close-ups.
@export_range(0, 3) var fur_quality := 2:
	set(value):
		fur_quality = clampi(value, 0, 3)
		if is_inside_tree() and mesh_instance:
			refresh_materials()
## Blinking, glances, ear twitches and tail sway.
@export var alive := true
## When set, the head and eyes follow this node.
@export var look_target: Node3D
@export var animate_in_editor := true

## Multiplies walk and run cadence (match it to your movement speed).
var gait_speed := 1.0
var face: Face = Face.NORMAL
var air_vy := 0.0
var air_gliding := false
var air_dashing := false
## Flying on wings: how hard they beat (0 = she floats, 1 = going up) and how fast she
## goes forward (0 = on the spot, 1 = flat out). WingPair tells where in a beat they are.
var air_flying := false
var fly_up := 0.0
var fly_speed := 0.0
var wing_phase := 0.0
var skeleton: Skeleton3D
var mesh_instance: MeshInstance3D
var model: Node3D
var info: Dictionary = {}

var _surfaces: Dictionary = {}
var _rest_local: PackedVector3Array = PackedVector3Array()
var _fur_mats: Array[ShaderMaterial] = []
## How much of the fur is left out: 0 = nothing, 1 = every other layer, 2 = all but one.
var _coat := 0
var _face_timer := 0.0
var _face_happy := 0.0
var _face_surprised := 0.0
var _face_sleepy := 0.0
var _eye_mat: ShaderMaterial
var _nose_mat: ShaderMaterial
var _whisker_mat: ShaderMaterial
## Only a Kittycorn has these.
var _horn_mat: ShaderMaterial
var _mane_mat: ShaderMaterial
## How bright her horn shines: 0 as always, 1 casting a spell.
var horn_glow := 0.0
## A Kittycorn's horn is tucked away under a hat with no room for it (see OutfitBuilder).
var horn_tucked := false:
	set(value):
		horn_tucked = value
		if _horn_mat:
			_horn_mat.set_shader_parameter("tucked", value)
## How often she takes a new pose, in seconds (0 = every frame), see _look_from_camera().
var _pose_every := 0.0
var _owed := 0.0
var _lod_timer := 0.0
## What her bones and eyes were last set to, so that only what changes is sent again.
var _sent_rot: Array[Quaternion] = []
var _sent_off: Array[Vector3] = []
var _sent_scl: Array[Vector3] = []
var _sent_eyes := Vector4.INF
var _sent_glance := Vector2.INF
## Her tail and ears lag behind her on springs: x = tail sideways, y = tail up and down,
## z = ears back.
var _loose := Vector3.ZERO
var _loose_v := Vector3.ZERO
var _was_at := Vector3.INF
var _was_yaw := 0.0
var _head_was := Vector3.INF
var _blown := Vector3.ZERO
var _geo_hash := 0
var _mat_hash := 0
var _watch_timer := 0.0

var _t := 0.0
var _phase := 0.0
var _w: PackedFloat32Array = PackedFloat32Array()
var _sit_a := 0.4
var _sit_b := 0.2
var _sit_drop := 0.0
var _loaf_drop := 0.0
var _rng := RandomNumberGenerator.new()
var _blink_t := -1.0
var _blink_len := 0.16
var _blink_timer := 2.0
var _ear_tw: Array[float] = [0.0, 0.0]
var _ear_timer := 3.0
var _glance := Vector2.ZERO
var _glance_target := Vector2.ZERO
var _glance_timer := 1.5
var _tilt := 0.0
var _tilt_target := 0.0
var _look := Vector2.ZERO
var _look_point := Vector3.ZERO
var _has_look_point := false
var _meow_t := -1.0
var _mouth := 0.0
var _out_pose: Pose
var _tmp_pose: Pose


class Pose:
	var rot: Array[Quaternion] = []
	var off: Array[Vector3] = []
	var scl: Array[Vector3] = []

	func _init(count: int) -> void:
		rot.resize(count)
		off.resize(count)
		scl.resize(count)
		reset()

	func reset() -> void:
		rot.fill(Quaternion.IDENTITY)
		off.fill(Vector3.ZERO)
		scl.fill(Vector3.ONE)


func _ready() -> void:
	_rng.randomize()
	_t = _rng.randf() * 10.0
	_w.resize(Anim.size())
	_w.fill(0.0)
	_w[anim] = 1.0
	rebuild()


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

func get_breed() -> KittenBreed:
	if breed == null:
		breed = KittenBreed.new()
	return breed


## Building a kitten's mesh takes longer than a frame. `await Kitten.warm(breed)` has a
## worker thread do it first, so that adding her to the game doesn't freeze it.
static func warm(br: KittenBreed) -> void:
	if br == null:
		return
	var gh := br.geometry_hash()
	# (Somebody may ask again every frame until she is there: that is still one job.)
	while _being_built.has(gh):
		await (Engine.get_main_loop() as SceneTree).process_frame
	if _built.has(gh):
		return
	_being_built[gh] = true
	var out: Array = [null]
	await Background.run(func() -> void: out[0] = KittenBuilder.new(br).build(), "kitten")
	keep_build(gh, out[0])
	_being_built.erase(gh)


static func keep_build(geometry_hash: int, res: KittenBuilder.Result) -> void:
	_built.erase(geometry_hash)
	if _built.size() >= BUILD_CACHE:
		_built.erase(_built.keys()[0])   # the oldest
	_built[geometry_hash] = res


## Rebuilds the skeleton, mesh and materials from the current breed.
func rebuild() -> void:
	var br := get_breed()
	# KittenBuilder only reads the shape settings, so kittens that differ just in
	# colours or coat (her coat changes, the wardrobe's coat pictures, look-alike
	# crowd kittens) share one built mesh instead of building it again.
	var gh := br.geometry_hash()
	var res: KittenBuilder.Result = _built.get(gh)
	if res == null:
		# (Built anew under a moving slider: she is right in front of the camera, and it has to be quick.)
		res = KittenBuilder.new(br).build(model == null)
		keep_build(gh, res)
	if model == null:
		model = Node3D.new()
		model.name = "Model"
		add_child(model, false, Node.INTERNAL_MODE_BACK)
		skeleton = Skeleton3D.new()
		skeleton.name = "Skeleton"
		model.add_child(skeleton)
		mesh_instance = MeshInstance3D.new()
		mesh_instance.name = "Mesh"
		skeleton.add_child(mesh_instance)
	skeleton.clear_bones()
	for i in res.bone_names.size():
		skeleton.add_bone(res.bone_names[i])
	_rest_local.resize(res.bone_names.size())
	for i in res.bone_names.size():
		var parent := res.bone_parents[i]
		var local := res.bone_rest[i]
		if parent >= 0:
			skeleton.set_bone_parent(i, parent)
			local -= res.bone_rest[parent]
		_rest_local[i] = local
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, local))
	skeleton.reset_bone_poses()
	_sent_rot.resize(res.bone_names.size())
	_sent_rot.fill(Quaternion.IDENTITY)
	_sent_off.resize(res.bone_names.size())
	_sent_off.fill(Vector3.ZERO)
	_sent_scl.resize(res.bone_names.size())
	_sent_scl.fill(Vector3.ONE)
	_out_pose = Pose.new(res.bone_names.size())
	_tmp_pose = Pose.new(res.bone_names.size())
	mesh_instance.mesh = res.mesh
	mesh_instance.skin = skeleton.create_skin_from_rest_transforms()
	mesh_instance.skeleton = NodePath("..")
	model.scale = Vector3.ONE * br.size
	_surfaces = res.surfaces
	info = res.info
	_compute_pose_constants()
	refresh_materials()
	_geo_hash = br.geometry_hash()
	_mat_hash = br.material_hash()
	rebuilt.emit()


## Re-applies colours, pattern, fur and eye settings without rebuilding the mesh.
func refresh_materials() -> void:
	if mesh_instance == null:
		return
	var br := get_breed()
	var shells := SHELLS_BY_QUALITY[fur_quality] if br.fur_length > 0.01 else 0
	if _fur_mats.size() != shells + 1:
		_fur_mats.clear()
		_coat = 0
		_lod_timer = 0.0
		var base := ShaderMaterial.new()
		base.shader = FUR_BASE_SHADER
		_fur_mats.append(base)
		var prev := base
		for i in shells:
			var m := ShaderMaterial.new()
			m.shader = FUR_SHELL_SHADER
			m.set_shader_parameter("shell_h", float(i + 1) / shells)
			prev.next_pass = m
			prev = m
			_fur_mats.append(m)
	if _eye_mat == null:
		_eye_mat = ShaderMaterial.new()
		_eye_mat.shader = EYE_SHADER
		_nose_mat = ShaderMaterial.new()
		_nose_mat.shader = NOSE_SHADER
		_whisker_mat = ShaderMaterial.new()
		_whisker_mat.shader = WHISKER_SHADER
	if _surfaces.has("fur"):
		mesh_instance.set_surface_override_material(_surfaces.fur, _fur_mats[0])
	if _surfaces.has("eyes"):
		mesh_instance.set_surface_override_material(_surfaces.eyes, _eye_mat)
	if _surfaces.has("nose"):
		mesh_instance.set_surface_override_material(_surfaces.nose, _nose_mat)
	if _surfaces.has("whiskers"):
		mesh_instance.set_surface_override_material(_surfaces.whiskers, _whisker_mat)
	if _surfaces.has("horn"):
		if _horn_mat == null:
			_horn_mat = ShaderMaterial.new()
			_horn_mat.shader = HORN_SHADER
			_horn_mat.set_shader_parameter("tucked", horn_tucked)
			_mane_mat = ShaderMaterial.new()
			_mane_mat.shader = MANE_SHADER
		mesh_instance.set_surface_override_material(_surfaces.horn, _horn_mat)
		mesh_instance.set_surface_override_material(_surfaces.mane, _mane_mat)

	var seed_rng := RandomNumberGenerator.new()
	seed_rng.seed = br.coat_seed
	var seed_off := Vector3(seed_rng.randf(), seed_rng.randf(), seed_rng.randf()) * 37.0
	var eye_offset: Vector3 = (info.eye_l - info.head_center) / info.head_radius
	var params := {
		"socket": Vector3(eye_offset.x, eye_offset.y, info.eye_radius / info.head_radius),
		"pattern": int(br.pattern), "skin": int(br.skin),
		"base_color": br.base_color, "secondary_color": br.secondary_color,
		"white_color": br.white_color, "inner_ear_color": br.inner_ear_color,
		"pad_color": br.paw_pad_color, "skin_color": br.skin_color,
		"mouth_color": _mouth_color(),
		"white_amount": br.white_amount, "white_patchiness": br.white_patchiness,
		"white_gloves": br.white_gloves,
		"pattern_scale": br.pattern_scale, "pattern_contrast": br.pattern_contrast,
		"belly_lighten": br.belly_lighten, "skin_intensity": br.skin_intensity,
		"seed_offset": seed_off,
		"fur_length": br.fur_metres(),
		"fur_density": br.fur_density, "fur_gravity": br.fur_softness,
		"root_shade": 0.84 if shells > 0 else 1.0,
		"mouth_open": _mouth,
		"kittycorn": 1.0 if br.kittycorn else 0.0,
	}
	for m in _fur_mats:
		for key in params:
			m.set_shader_parameter(key, params[key])
	_eye_mat.set_shader_parameter("iris_left", br.eye_color_left)
	_eye_mat.set_shader_parameter("iris_right", br.eye_color_right)
	_eye_mat.set_shader_parameter("pupil", br.pupil_size)
	_eye_mat.set_shader_parameter("round_pupil", 1.0 if br.kittycorn else 0.0)
	_eye_mat.set_shader_parameter("almond", br.eye_almond)
	_eye_mat.set_shader_parameter("lid_color", face_color())
	_nose_mat.set_shader_parameter("nose_color", br.nose_color)
	_nose_mat.set_shader_parameter("own", 1.0 if br.kittycorn else 0.0)
	_whisker_mat.set_shader_parameter("whisker_color", br.whisker_color)
	_mat_hash = br.material_hash()


## How big she is on the screen decides how much work she is worth. (Looked up a few times a
## second: a village has eighteen kittens in it, and nobody sees the back row wiggle an ear.)
##
## Her coat: from far away single hairs are finer than a pixel, and the fur shader closes them
## into a smooth coat. Only the outermost layer of that can be seen, so the others are left
## out: it looks exactly the same and is a fraction of the work. In between, half will do.
##
## Her pose: when she is small she takes a new one every second, third or fifth frame, and
## when she is not on the screen at all, five times a second.
func _look_from_camera() -> void:
	_pose_every = 0.0
	if not is_inside_tree():
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d()
	if cam == null or cam.projection != Camera3D.PROJECTION_PERSPECTIVE or cam.keep_aspect != Camera3D.KEEP_HEIGHT:
		_trim_coat(0.0)
		return
	var screen := Vector2((vp as Window).size if vp is Window else (vp as SubViewport).size)
	var big := mesh_instance.global_basis.get_scale().abs()
	var scl := maxf(big[big.max_axis_index()], 0.001)
	var at := cam.global_transform.affine_inverse() * global_position
	# The size of a pixel on her, at the spot nearest to the camera.
	var slope := 2.0 * tan(deg_to_rad(cam.fov) * 0.5)
	var px := slope * maxf(at.length() - 0.5 * scl, 0.0) / maxf(screen.y, 1.0)
	_trim_coat(px / maxf(vp.scaling_3d_scale, 0.01) / scl * 580.0 * get_breed().fur_density)
	# (She is about 0.4 of her scale tall, and may stick a tail into the picture.)
	var room := maxf(-at.z, 0.0) * slope * 0.5
	var aside := absf(at.x) > room * screen.x / maxf(screen.y, 1.0) + scl or absf(at.y) > room + scl
	if at.z > scl or aside:
		_pose_every = 0.18
		return
	var tall := 0.4 * scl / maxf(px, 0.00001)
	if tall < 30.0:
		_pose_every = 0.075
	elif tall < 60.0:
		_pose_every = 0.042
	elif tall < 110.0:
		_pose_every = 0.025


func _trim_coat(hairs: float) -> void:
	var shells := _fur_mats.size() - 1
	if shells < 2:
		return
	# (In the shader `close_up` goes from 1 to 0 between a footprint of 0.35 and of 0.85. The
	# steps lie a little apart, so that she doesn't flip to and fro on the edge of one.)
	var coat := 0
	if hairs > (1.22 if _coat == 2 else 1.3):
		coat = 2
	elif shells >= 6 and hairs > (0.92 if _coat >= 1 else 1.0):
		coat = 1
	if coat == _coat:
		return
	_coat = coat
	var layers: Array[int] = []
	match coat:
		0:
			layers.assign(range(1, shells + 1))
		1:
			# Half closed already: every second layer.
			layers.assign(range(2 - shells % 2, shells + 1, 2))
		2:
			layers.append(int(shells * 0.70))
	var prev := _fur_mats[0]
	for k in layers:
		(_fur_mats[k] as ShaderMaterial).set_shader_parameter("alone", 1.0 if coat == 2 else 0.0)
		prev.next_pass = _fur_mats[k]
		prev = _fur_mats[k]
	prev.next_pass = null


## Dark lips, or light ones on a black cat: her smile has to show.
func _mouth_color() -> Color:
	var br := get_breed()
	if br.base_color.get_luminance() < 0.2 and br.white_amount < 0.05:
		return br.nose_color.lightened(0.22)
	return br.nose_color.darkened(0.7)


## Roughly the fur colour around the eyes. Used for the eyelids.
func face_color() -> Color:
	var br := get_breed()
	match br.skin:
		KittenBreed.SkinType.GALAXY:
			return Color(0.12, 0.07, 0.3)
		KittenBreed.SkinType.GOLDEN:
			return Color(0.95, 0.72, 0.32)
		KittenBreed.SkinType.CANDY:
			return Color(1.0, 0.65, 0.82)
		KittenBreed.SkinType.SNOWFLAKE:
			return Color(0.85, 0.92, 1.0)
		KittenBreed.SkinType.RAINBOW:
			return Color(1.0, 0.8, 0.85)
	var c := br.base_color
	if br.pattern == KittenBreed.Pattern.COLORPOINT:
		c = br.base_color.lerp(br.secondary_color, br.pattern_contrast)
	return c * 0.92


func play(state: Anim) -> void:
	anim = state


func meow() -> void:
	_meow_t = 0.0


func blink() -> void:
	_blink_t = 0.0
	_blink_len = 0.16


func slow_blink() -> void:
	_blink_t = 0.0
	_blink_len = 0.9


func look_at_point(global_point: Vector3) -> void:
	_look_point = global_point
	_has_look_point = true


func clear_look() -> void:
	_has_look_point = false
	look_target = null


## Model-space height of the head, scaled by size (handy for name tags and cameras).
func get_head_height() -> float:
	var hc: Vector3 = info.get("head_center", Vector3(0, 0.3, 0))
	return hc.y * get_breed().size


# ---------------------------------------------------------------------------
# Frame update
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_editor_watch(delta)
		if not animate_in_editor:
			return
	if skeleton == null or skeleton.get_bone_count() == 0:
		return
	_owed += delta
	if not is_visible_in_tree():
		_owed = minf(_owed, 0.3)
		return
	_lod_timer -= delta
	if _lod_timer <= 0.0:
		_lod_timer = _rng.randf_range(0.12, 0.2)
		_look_from_camera()
	if _owed < _pose_every:
		return
	delta = _owed
	_owed = 0.0
	_t += delta
	var count := _rest_local.size()

	var step := delta / BLEND_TIME
	var live := 0
	for a in _w.size():
		_w[a] = move_toward(_w[a], 1.0 if a == anim else 0.0, step)
		if _w[a] >= 0.001:
			live += 1
	var w_walk := _w[Anim.WALK]
	var w_run := _w[Anim.RUN]
	var freq := 1.7
	if w_walk + w_run > 0.001:
		freq = (w_walk * 1.7 + w_run * 2.8) / (w_walk + w_run)
	_phase = fmod(_phase + delta * TAU * freq * gait_speed, TAU * 100.0)

	if _out_pose == null or _out_pose.rot.size() != count:
		_out_pose = Pose.new(count)
		_tmp_pose = Pose.new(count)
	else:
		_out_pose.reset()
	var out := _out_pose
	if live == 1:
		# Nearly always: just this one.
		_pose(_w.find(1.0) if _w[anim] < 0.001 else anim, out)
	else:
		var tmp := _tmp_pose
		var acc := 0.0
		for a in _w.size():
			var w := _w[a]
			if w < 0.001:
				continue
			tmp.reset()
			_pose(a, tmp)
			acc += w
			var k := w / acc
			for i in count:
				out.rot[i] = out.rot[i].slerp(tmp.rot[i], k)
				out.off[i] = out.off[i].lerp(tmp.off[i], k)
				out.scl[i] = out.scl[i].lerp(tmp.scl[i], k)
	_follow_through(out, delta)
	_overlay(out, delta)
	for i in count:
		var r := out.rot[i]
		if r != _sent_rot[i]:
			_sent_rot[i] = r
			skeleton.set_bone_pose_rotation(i, r.normalized())
		var o := out.off[i]
		if o != _sent_off[i]:
			_sent_off[i] = o
			skeleton.set_bone_pose_position(i, _rest_local[i] + o)
		var c := out.scl[i]
		if c != _sent_scl[i]:
			_sent_scl[i] = c
			skeleton.set_bone_pose_scale(i, c)
	if _surfaces.has("mane"):
		_move_mane(delta)


## Loose ends come after: her tail swings wide in a turn, floats up in a fall and wags out
## when she stops, and the wind lays her ears back. (Springs, so they go a bit too far.)
func _follow_through(p: Pose, delta: float) -> void:
	var at := global_position
	var front := global_basis.z
	var yaw := atan2(front.x, front.z)
	var want := Vector3.ZERO
	if _was_at != Vector3.INF and _was_at.distance_squared_to(at) < 9.0 and delta > 0.0001:
		var v := (at - _was_at) / delta
		var turn := clampf(angle_difference(_was_yaw, yaw) / delta, -6.0, 6.0)
		want.x = clampf(-turn * 0.11, -0.5, 0.5)
		want.y = clampf(v.y * 0.03, -0.30, 0.22)
		want.z = clampf(v.dot(front.normalized()) * 0.035 - v.y * 0.02, -0.06, 0.32)
	_was_at = at
	_was_yaw = yaw
	if delta > 0.06 or not alive:
		_loose = want
		_loose_v = Vector3.ZERO
	else:
		_loose_v += ((want - _loose) * 130.0 - _loose_v * 9.5) * delta
		_loose += _loose_v * delta
	if _loose.length_squared() < 0.000004:
		return
	for i in KittenBuilder.TAIL_SEGMENTS:
		p.rot[B.TAIL_0 + i] = p.rot[B.TAIL_0 + i] * qy(_loose.x * (0.12 + 0.055 * i)) * qx(_loose.y * 0.2)
	p.rot[B.EAR_L] = p.rot[B.EAR_L] * qx(_loose.z)
	p.rot[B.EAR_R] = p.rot[B.EAR_R] * qx(_loose.z)


## The tip of her horn, in the world (her head, if she has none).
func horn_tip() -> Vector3:
	var at := skeleton.global_transform * skeleton.get_bone_global_pose(B.HEAD)
	if not info.has("horn_tip"):
		return at.origin
	return at * (skeleton.get_bone_global_rest(B.HEAD).affine_inverse() * (info.horn_tip as Vector3))


## Her hair streams behind her when she runs, and swings on when she stops.
func _move_mane(delta: float) -> void:
	var at := skeleton.global_transform * skeleton.get_bone_global_pose(B.HEAD)
	if _head_was == Vector3.INF or _head_was.distance_to(at.origin) > 4.0:
		_head_was = at.origin
	var v := (at.origin - _head_was) / maxf(delta, 0.001)
	_head_was = at.origin
	# (As seen by the mesh, in its own small metres.)
	var into := skeleton.global_basis.inverse()
	var want := into * (v * -0.052).limit_length(0.34)
	_blown = _blown.lerp(want, 1.0 - exp(-delta * 6.0))
	_mane_mat.set_shader_parameter("blown", _blown)
	_horn_mat.set_shader_parameter("glow", horn_glow)
	_horn_mat.set_shader_parameter("head_down", (into * at.basis.y).normalized() * -float(info.get("eye_radius", 0.03)))


func _editor_watch(delta: float) -> void:
	_watch_timer -= delta
	if _watch_timer > 0.0:
		return
	_watch_timer = 0.3
	var br := get_breed()
	if br.geometry_hash() != _geo_hash:
		rebuild()
	elif br.material_hash() != _mat_hash:
		refresh_materials()


func _compute_pose_constants() -> void:
	if info.is_empty():
		return
	# Sit: tip the body up around the hips and bend the spine until the shoulders
	# are exactly one front-leg length above the ground, with the rump on the ground.
	var hp: Vector3 = info.hips
	var sp: Vector3 = info.spine
	var sh: Vector3 = info.shoulder
	var rb: Vector3 = info.rump_bottom
	var target: float = float(info.front_leg_length) * 0.97
	var lo := 0.0
	var hi := 1.1
	for it in 24:
		var a := (lo + hi) * 0.5
		var rump := qx(-a) * (rb - hp)
		var shoulder := qx(-a) * ((sp - hp) + qx(-a * SIT_SPINE_SHARE) * (sh - sp))
		if shoulder.y - rump.y < target:
			lo = a
		else:
			hi = a
	_sit_a = (lo + hi) * 0.5
	_sit_b = _sit_a * SIT_SPINE_SHARE
	_sit_drop = -(qx(-_sit_a) * (rb - hp)).y - hp.y
	_loaf_drop = -(float(info.belly_bottom) - 0.004)


# ---------------------------------------------------------------------------
# Poses
# ---------------------------------------------------------------------------

static func qx(a: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT, a)


static func qy(a: float) -> Quaternion:
	return Quaternion(Vector3.UP, a)


static func qz(a: float) -> Quaternion:
	return Quaternion(Vector3.BACK, a)


func _pose(state: int, p: Pose) -> void:
	match state:
		Anim.IDLE:
			_pose_idle(p)
		Anim.WALK:
			_pose_gait(p, false)
		Anim.RUN:
			_pose_gait(p, true)
		Anim.SIT:
			_pose_sit(p)
		Anim.LOAF:
			_pose_loaf(p, false)
		Anim.SLEEP:
			_pose_loaf(p, true)
		Anim.JUMP:
			_pose_jump(p)
		Anim.STRETCH:
			_pose_stretch(p)
		Anim.WAVE:
			_pose_wave(p)
		Anim.ROLL:
			_pose_roll(p)
		Anim.GROOM:
			_pose_groom(p)
		Anim.DANCE:
			_pose_dance(p)
		Anim.TRUMPET:
			_pose_trumpet(p)
		Anim.MAGIC_SPELL:
			_pose_magic_spell(p)
		Anim.FLY:
			_pose_fly(p)
		Anim.ROYAL_BOW:
			_pose_royal_bow(p)


func _pose_idle(p: Pose) -> void:
	var shift := sin(_t * 0.6)
	p.rot[B.HIPS] = qz(0.015 * shift)
	p.rot[B.CHEST] = qz(-0.02 * shift)
	p.rot[B.NECK] = qx(-0.05)
	p.rot[B.TAIL_0] = qx(-0.15)
	p.rot[B.TAIL_1] = qx(-0.1)


func _pose_gait(p: Pose, run: bool) -> void:
	var ph := _phase
	# Walk is a lateral sequence. Run is a bounding gallop.
	var offsets := GALLOP if run else STROLL
	var amp_f := 0.85 if run else 0.42
	var amp_r := 0.8 if run else 0.38
	for leg in 4:
		var o := offsets[leg] * TAU
		var s := sin(ph + o)
		var lift := maxf(0.0, cos(ph + o))
		var i := B.FL_UPPER + leg * 3
		if leg < 2:
			p.rot[i] = qx(-amp_f * s)
			p.rot[i + 1] = qx((1.4 if run else 1.2) * lift)
			p.rot[i + 2] = qx(0.8 * lift)
		else:
			p.rot[i] = qx(-amp_r * s - 0.25 * lift)
			p.rot[i + 1] = qx(0.9 * lift)
			p.rot[i + 2] = qx(-0.5 * lift)
	if run:
		var flex := sin(ph + PI * 0.25)
		p.off[B.HIPS] = Vector3(0.0, 0.017 * absf(sin(ph)), 0.0)
		p.rot[B.HIPS] = qx(0.13 * flex)
		p.rot[B.SPINE] = qx(-0.27 * flex)
		p.rot[B.NECK] = qx(0.12 * flex - 0.05)
		p.rot[B.TAIL_0] = qx(-0.1 + 0.2 * flex)
		p.rot[B.TAIL_1] = qx(-0.25)
		p.rot[B.TAIL_2] = qx(-0.25)
	else:
		# A bouncy little trot: hips and shoulders swing against each other, the head nods.
		var swing := sin(ph)
		p.off[B.HIPS] = Vector3(0.0, 0.0055 * sin(ph * 2.0), 0.0)
		p.rot[B.HIPS] = qz(0.055 * swing) * qy(-0.05 * swing)
		p.rot[B.CHEST] = qz(-0.075 * swing) * qy(0.075 * swing)
		p.rot[B.NECK] = qx(-0.06 + 0.05 * sin(ph * 2.0 + 0.5)) * qy(-0.03 * swing)
		p.rot[B.TAIL_0] = qx(0.35)
		p.rot[B.TAIL_1] = qx(0.1)


func _tail_flat(p: Pose, lift: float, curl: float) -> void:
	var pitches: Array = info.get("tail_pitch", [])
	if pitches.size() < KittenBuilder.TAIL_SEGMENTS:
		return
	if info.get("kittycorn", false):
		# A fountain of hair, whatever she sits on.
		p.rot[B.TAIL_0] = qy(curl * 1.1) * qx(lift - 0.12)
		for i in range(1, KittenBuilder.TAIL_SEGMENTS):
			p.rot[B.TAIL_0 + i] = qy(curl * 0.55)
		return
	p.rot[B.TAIL_0] = qy(curl * 0.6) * qx(lift - float(pitches[0]))
	for i in range(1, KittenBuilder.TAIL_SEGMENTS):
		p.rot[B.TAIL_0 + i] = qy(curl) * qx(-(float(pitches[i]) - float(pitches[i - 1])))


func _pose_sit(p: Pose) -> void:
	var a := _sit_a
	var tilt := _sit_a + _sit_b + SIT_CHEST_LIFT
	p.off[B.HIPS] = Vector3(0.0, _sit_drop, 0.0)
	p.rot[B.HIPS] = qx(-a)
	p.rot[B.SPINE] = qx(-_sit_b)
	p.rot[B.CHEST] = qx(-SIT_CHEST_LIFT)
	p.rot[B.NECK] = qx(tilt * 0.6)
	p.rot[B.HEAD] = qx(tilt * 0.32 - 0.05)
	for leg in [0, 1]:
		var i: int = B.FL_UPPER + leg * 3
		p.rot[i] = qx(tilt - 0.06)
		p.rot[i + 2] = qx(-0.15)
	# Haunches fold forward along the ground, hocks tuck back, feet point forward.
	for leg in [2, 3]:
		var i: int = B.FL_UPPER + leg * 3
		p.rot[i] = qx(-(1.5 - a)) * qz(0.06 if leg == 2 else -0.06)
		p.scl[i] = Vector3.ONE * 0.9
		p.rot[i + 1] = qx(2.85)
		p.scl[i + 1] = Vector3.ONE * 0.75
		p.rot[i + 2] = qx(-1.45)
	_tail_flat(p, a + 0.1, 0.32)


func _pose_loaf(p: Pose, sleeping: bool) -> void:
	p.off[B.ROOT] = Vector3(0.0, _loaf_drop, 0.0)
	for leg in [0, 1]:
		var i: int = B.FL_UPPER + leg * 3
		p.rot[i] = qx(-1.35)
		p.scl[i] = Vector3.ONE * 0.6
		p.rot[i + 1] = qx(0.25)
		p.rot[i + 2] = qx(0.9)
	for leg in [2, 3]:
		var i: int = B.FL_UPPER + leg * 3
		p.rot[i] = qx(-1.25)
		p.scl[i] = Vector3.ONE * 0.6
		p.rot[i + 1] = qx(1.6)
	if sleeping:
		p.rot[B.NECK] = qx(0.45) * qy(0.25)
		p.rot[B.HEAD] = qx(0.3) * qz(0.28)
		p.rot[B.EAR_L] = qz(-0.25)
		p.rot[B.EAR_R] = qz(0.25)
		_tail_flat(p, 0.06, 0.45)
	else:
		p.rot[B.NECK] = qx(0.12)
		_tail_flat(p, 0.06, 0.32)


func set_face(f: Face, duration := 0.0) -> void:
	face = f
	_face_timer = maxf(duration, 0.0)


func _pose_jump(p: Pose) -> void:
	if air_dashing:
		# Streamlined horizontal pounce-dash lunge.
		p.rot[B.HIPS] = qx(0.14)
		p.rot[B.SPINE] = qx(0.08)
		p.rot[B.FL_UPPER] = qx(-1.15)
		p.rot[B.FR_UPPER] = qx(-1.15)
		p.rot[B.FL_LOWER] = qx(0.1)
		p.rot[B.FR_LOWER] = qx(0.1)
		p.rot[B.RL_UPPER] = qx(1.15)
		p.rot[B.RR_UPPER] = qx(1.15)
		p.rot[B.RL_LOWER] = qx(0.15)
		p.rot[B.RR_LOWER] = qx(0.15)
		p.rot[B.NECK] = qx(-0.22)
		p.rot[B.TAIL_0] = qx(0.75)
		p.rot[B.EAR_L] = qx(0.35) * qz(-0.22)
		p.rot[B.EAR_R] = qx(0.35) * qz(0.22)
		p.off[B.ROOT] = Vector3(0.0, 0.02, 0.0)
		return
	if air_gliding:
		# Flying-squirrel starfish float.
		p.rot[B.HIPS] = qx(0.02)
		p.rot[B.SPINE] = qx(0.02)
		p.rot[B.FL_UPPER] = qx(-0.55) * qz(-0.52)
		p.rot[B.FR_UPPER] = qx(-0.55) * qz(0.52)
		p.rot[B.FL_LOWER] = qx(0.18)
		p.rot[B.FR_LOWER] = qx(0.18)
		p.rot[B.RL_UPPER] = qx(0.55) * qz(-0.48)
		p.rot[B.RR_UPPER] = qx(0.55) * qz(0.48)
		p.rot[B.RL_LOWER] = qx(0.2)
		p.rot[B.RR_LOWER] = qx(0.2)
		p.rot[B.NECK] = qx(-0.18)
		p.rot[B.TAIL_0] = qx(0.15) * qy(sin(_t * 4.5) * 0.18)
		p.rot[B.EAR_L] = qz(-0.12)
		p.rot[B.EAR_R] = qz(0.12)
		p.off[B.ROOT] = Vector3(0.0, 0.02, 0.0)
		return
	# Multi-phase jump: rising tuck -> apex arch -> falling spread.
	var rise := clampf(air_vy / 5.0, -1.0, 1.0)
	var fall_k := maxf(-rise, 0.0)
	var rise_k := maxf(rise, 0.0)
	p.rot[B.HIPS] = qx(-0.20 * rise_k + 0.16 * fall_k)
	p.rot[B.FL_UPPER] = qx(lerpf(-0.90, -0.45, fall_k)) * qz(-0.28 * fall_k)
	p.rot[B.FR_UPPER] = qx(lerpf(-0.85, -0.45, fall_k)) * qz(0.28 * fall_k)
	p.rot[B.FL_LOWER] = qx(lerpf(0.25, 0.12, fall_k))
	p.rot[B.FR_LOWER] = qx(lerpf(0.25, 0.12, fall_k))
	p.rot[B.RL_UPPER] = qx(lerpf(0.80, 0.45, fall_k)) * qz(-0.22 * fall_k)
	p.rot[B.RR_UPPER] = qx(lerpf(0.75, 0.45, fall_k)) * qz(0.22 * fall_k)
	p.rot[B.RL_LOWER] = qx(lerpf(0.40, 0.22, fall_k))
	p.rot[B.RR_LOWER] = qx(lerpf(0.40, 0.22, fall_k))
	p.rot[B.SPINE] = qx(0.05)
	p.rot[B.NECK] = qx(-0.18)
	p.rot[B.TAIL_0] = qx(lerpf(0.50, -0.32, fall_k))
	p.off[B.ROOT] = Vector3(0.0, 0.02, 0.0)
	p.rot[B.EAR_L] = qx(lerpf(-0.08, 0.28, fall_k))
	p.rot[B.EAR_R] = qx(lerpf(-0.08, 0.28, fall_k))


## Flying: stretched out like a superhero when she goes somewhere, sitting in the air with
## paddling paws when she doesn't.
func _pose_fly(p: Pose) -> void:
	var go := smoothstep(0.1, 0.75, fly_speed)
	var kick := sin(_t * 5.2) * lerpf(0.26, 0.07, go)
	var kick2 := sin(_t * 5.2 + 1.9) * lerpf(0.22, 0.07, go)
	p.rot[B.HIPS] = qx(lerpf(-0.62, -0.06, go))
	p.rot[B.SPINE] = qx(lerpf(-0.10, 0.03, go))
	p.rot[B.FL_UPPER] = qx(lerpf(-0.30, -1.28, go) + kick) * qz(lerpf(-0.16, -0.10, go))
	p.rot[B.FR_UPPER] = qx(lerpf(-0.30, -1.16, go) - kick) * qz(lerpf(0.16, 0.10, go))
	p.rot[B.FL_LOWER] = qx(lerpf(0.55, 0.10, go))
	p.rot[B.FR_LOWER] = qx(lerpf(0.55, 0.14, go))
	p.rot[B.RL_UPPER] = qx(lerpf(0.42, 1.22, go) + kick2) * qz(-0.10)
	p.rot[B.RR_UPPER] = qx(lerpf(0.42, 1.10, go) - kick2) * qz(0.10)
	p.rot[B.RL_LOWER] = qx(lerpf(0.50, 0.16, go))
	p.rot[B.RR_LOWER] = qx(lerpf(0.50, 0.22, go))
	p.rot[B.NECK] = qx(lerpf(0.34, -0.26, go))
	p.rot[B.HEAD] = qx(lerpf(0.16, -0.06, go))
	# Her tail streams out behind her in a lazy wave.
	p.rot[B.TAIL_0] = qx(lerpf(-0.35, 0.10, go))
	for i in KittenBuilder.TAIL_SEGMENTS:
		p.rot[B.TAIL_0 + i] = p.rot[B.TAIL_0 + i] * qy(sin(_t * 3.6 - i * 0.75) * 0.14) * qx(sin(_t * 2.7 - i * 0.6) * 0.05)
	var blown := lerpf(0.04, 0.34, go)
	p.rot[B.EAR_L] = qx(blown) * qz(-0.10)
	p.rot[B.EAR_R] = qx(blown) * qz(0.10)
	# Every beat of the wings lifts her a little.
	p.off[B.ROOT] = Vector3(0.0, 0.02 + cos(wing_phase) * lerpf(0.010, 0.022, fly_up), 0.0)


func _pose_stretch(p: Pose) -> void:
	# Cute play-bow: front chest dips low, front paws stretch out, hips & tail high.
	p.off[B.HIPS] = Vector3(0.0, 0.01, 0.0)
	p.rot[B.HIPS] = qx(0.35)
	p.rot[B.SPINE] = qx(0.32)
	p.rot[B.CHEST] = qx(-0.15)
	p.rot[B.NECK] = qx(-0.55)
	p.rot[B.HEAD] = qx(-0.2)
	for leg in [0, 1]:
		var i: int = B.FL_UPPER + leg * 3
		p.rot[i] = qx(-1.15)
		p.rot[i + 1] = qx(0.2)
		p.rot[i + 2] = qx(0.35)
	p.rot[B.TAIL_0] = qx(-0.55)
	p.rot[B.TAIL_1] = qx(-0.35)


func _pose_wave(p: Pose) -> void:
	_pose_sit(p)
	var w := sin(_t * 8.0)
	p.rot[B.FR_UPPER] = qx(-1.35) * qz(-0.25 + w * 0.25)
	p.rot[B.FR_LOWER] = qx(0.35)
	p.rot[B.FR_PAW] = qz(w * 0.35)
	p.rot[B.HEAD] = p.rot[B.HEAD] * qz(-0.12 + w * 0.08)


func _pose_roll(p: Pose) -> void:
	var w := sin(_t * 4.5)
	p.off[B.ROOT] = Vector3(0.0, _loaf_drop * 0.72, 0.0)
	p.rot[B.ROOT] = qz(2.15 + w * 0.42)
	p.rot[B.FL_UPPER] = qx(-0.55 + w * 0.25)
	p.rot[B.FR_UPPER] = qx(-0.55 - w * 0.25)
	p.rot[B.RL_UPPER] = qx(0.45 - w * 0.2)
	p.rot[B.RR_UPPER] = qx(0.45 + w * 0.2)
	p.rot[B.HEAD] = qx(-0.2) * qz(-0.25 * w)


func _pose_groom(p: Pose) -> void:
	_pose_sit(p)
	var g := sin(_t * 5.5)
	p.rot[B.FL_UPPER] = qx(-1.55 + g * 0.18) * qz(0.35)
	p.rot[B.FL_LOWER] = qx(1.15 - g * 0.22)
	p.rot[B.HEAD] = p.rot[B.HEAD] * qy(0.25) * qx(0.18 + g * 0.08)


func _pose_dance(p: Pose) -> void:
	var beat := sin(_t * 8.5)
	var hop := absf(sin(_t * 4.25))
	p.off[B.ROOT] = Vector3(0.0, 0.045 * hop, 0.0)
	p.rot[B.HIPS] = qz(0.16 * beat)
	p.rot[B.CHEST] = qz(-0.18 * beat) * qy(0.16 * beat)
	p.rot[B.HEAD] = qz(0.14 * beat) * qx(-0.12)
	p.rot[B.FL_UPPER] = qx(-0.85 * maxf(0.0, beat))
	p.rot[B.FR_UPPER] = qx(-0.85 * maxf(0.0, -beat))
	p.rot[B.TAIL_0] = qx(-0.45) * qy(0.45 * beat)
	p.rot[B.TAIL_1] = qy(0.35 * beat)


func _pose_trumpet(p: Pose) -> void:
	_pose_sit(p)
	var toot := sin(_t * 7.5)
	p.rot[B.CHEST] = p.rot[B.CHEST] * qx(-0.1 - 0.08 * toot)
	p.rot[B.HEAD] = p.rot[B.HEAD] * qx(-0.22 - 0.1 * toot)
	p.rot[B.FL_UPPER] = qx(-0.85) * qz(0.18)
	p.rot[B.FR_UPPER] = qx(-0.85) * qz(-0.18)


func _pose_magic_spell(p: Pose) -> void:
	_pose_sit(p)
	var sw := sin(_t * 6.0)
	p.rot[B.FR_UPPER] = qx(-1.45) * qz(-0.15 + sw * 0.25)
	p.rot[B.FR_LOWER] = qx(0.15)
	p.rot[B.HEAD] = p.rot[B.HEAD] * qx(-0.18) * qy(0.12 * sw)
	p.rot[B.TAIL_0] = p.rot[B.TAIL_0] * qx(-0.35)


func _pose_royal_bow(p: Pose) -> void:
	p.rot[B.HIPS] = qx(0.28)
	p.rot[B.SPINE] = qx(0.32)
	p.rot[B.NECK] = qx(0.28)
	p.rot[B.HEAD] = qx(0.25)
	p.rot[B.FL_UPPER] = qx(-1.0)
	p.rot[B.FR_UPPER] = qx(-1.0)
	p.rot[B.TAIL_0] = qx(-0.5) * qy(0.35)


## Attaches or removes a temporary emote prop ("trumpet", "wand", or "").
func set_emote_prop(prop_name: String) -> void:
	if skeleton == null or info.is_empty():
		return
	for c in skeleton.get_children():
		if c.has_meta("_emote_prop"):
			skeleton.remove_child(c)
			c.queue_free()
	if prop_name == "":
		return
	var rh: float = info.get("head_radius", 0.08)
	var hc: Vector3 = info.get("head_center", Vector3(0, 0.3, 0.1))
	var bone := "head" if prop_name == "trumpet" else "front_paw_r"
	var idx := skeleton.find_bone(bone)
	if idx < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	att.set_meta("_emote_prop", true)
	skeleton.add_child(att)
	var om := OutfitMesh.new()
	var gold := Color(1.0, 0.82, 0.28)
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if prop_name == "trumpet":
		# Mini polished brass trumpet pointing forward (+Z) from the muzzle.
		var bz := Basis(Vector3.RIGHT, PI * 0.5)
		om.set_style(OutfitMesh.Mat.METAL, OutfitMesh.Pat.NONE, 6.0, gold.lightened(0.2), 0.08)
		om.lathe(Transform3D(bz, Vector3(0, 0, 0.08)), [
			Vector2(0.11, 0.0), Vector2(0.055, 0.10), Vector2(0.085, 0.20),
			Vector2(0.10, 1.05), Vector2(0.16, 1.38), Vector2(0.32, 1.62), Vector2(0.44, 1.75),
		], 18, gold, {"cap_bottom": true, "top_col": gold.lightened(0.14)})
		# Brass tuning slide loop & 3 pearl-topped valve pistons.
		om.torus(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, -0.14, 0.72)), 0.14, 0.032, 16, 6, gold)
		for k in 3:
			var vz := 0.48 + float(k) * 0.16
			om.lathe(Transform3D(Basis.IDENTITY, Vector3(0, 0.08, vz)), [Vector2(0.042, 0.0), Vector2(0.042, 0.18)], 8, gold)
			om.set_style(OutfitMesh.Mat.GEM_PEARL, OutfitMesh.Pat.NONE, 6.0, Color.WHITE, 0.18)
			om.ellipsoid(Transform3D(Basis.IDENTITY, Vector3(0, 0.27, vz)), Vector3(0.05, 0.025, 0.05), Color(1, 0.97, 0.90), 5, 8)
			om.set_style(OutfitMesh.Mat.METAL, OutfitMesh.Pat.NONE, 6.0, gold.lightened(0.2), 0.08)
		mi.mesh = om.commit()
		var rest := skeleton.get_bone_global_rest(idx).origin
		mi.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rh), hc + Vector3(0, -rh * 0.22, rh * 0.96) - rest)
	else:
		# Satin-wrapped magic star wand held by front paw with gleaming faceted 3D star!
		var stick := Color(0.58, 0.34, 0.88)
		om.set_style(OutfitMesh.Mat.SATIN_SILK, OutfitMesh.Pat.STRIPES, 7.0, gold)
		om.lathe(Transform3D.IDENTITY, [Vector2(0.065, 0.0), Vector2(0.052, 0.8), Vector2(0.045, 1.55)], 12, stick, {"cap_bottom": true})
		om.set_style(OutfitMesh.Mat.METAL, OutfitMesh.Pat.NONE, 6.0, gold, 0.45)
		om.star3d(Transform3D(Basis.IDENTITY, Vector3(0, 1.72, 0)), 0.38, 0.17, 0.14, 5, gold)
		om.set_style(OutfitMesh.Mat.GEM_PEARL, OutfitMesh.Pat.NONE, 6.0, Color(1.0, 0.72, 0.92), 0.55)
		om.gem(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.72, 0.08)), 0.12, 0.06, 6, Color(1.0, 0.52, 0.84))
		mi.mesh = om.commit()
		mi.transform = Transform3D(Basis(Vector3.RIGHT, 0.9).scaled(Vector3.ONE * rh), Vector3(0, 0, rh * 0.22))
	att.add_child(mi)


# ---------------------------------------------------------------------------
# Life layer: look, blink, ears, breathing, tail, meow
# ---------------------------------------------------------------------------

func _overlay(p: Pose, delta: float) -> void:
	var w_sleep := _w[Anim.SLEEP]
	var calm := _w[Anim.IDLE] + _w[Anim.SIT] + _w[Anim.LOAF]

	# Breathing.
	var breath_rate := lerpf(0.45, 0.25, w_sleep)
	var breath := sin(_t * TAU * breath_rate)
	p.off[B.SPINE] += Vector3(0.0, 0.0012 * breath * (1.0 + w_sleep), 0.0)
	p.scl[B.CHEST] = p.scl[B.CHEST] * (1.0 + 0.012 * breath * (1.0 + w_sleep))

	# Tail sway.
	var amp := _w[Anim.IDLE] * 0.22 + _w[Anim.WALK] * 0.14 + _w[Anim.RUN] * 0.05 \
		+ _w[Anim.SIT] * 0.1 + _w[Anim.LOAF] * 0.08 + w_sleep * 0.02 + _w[Anim.JUMP] * 0.05
	if not alive:
		amp *= 0.3
	for i in KittenBuilder.TAIL_SEGMENTS:
		var a := amp * (0.35 + i * 0.18) * sin(_t * 1.3 - i * 0.55)
		p.rot[B.TAIL_0 + i] = p.rot[B.TAIL_0 + i] * qy(a)
	p.rot[B.TAIL_5] = p.rot[B.TAIL_5] * qx(0.25 * sin(_t * 0.7) * (1.0 - w_sleep))

	# Gaze: look target, look point or idle glances.
	var target := Vector2.ZERO
	var want_look := false
	var tgt := Vector3.ZERO
	if look_target != null and is_instance_valid(look_target):
		tgt = look_target.global_position
		want_look = true
	elif _has_look_point:
		tgt = _look_point
		want_look = true
	if want_look and skeleton.is_inside_tree():
		var head_pose := skeleton.get_bone_global_pose(B.HEAD).origin
		var local := skeleton.global_transform.affine_inverse() * tgt - head_pose
		var yaw := atan2(local.x, local.z)
		var pitch := -atan2(local.y, Vector2(local.x, local.z).length())
		var fade := 1.0 - smoothstep(1.4, 2.0, absf(yaw))
		target = Vector2(clampf(yaw, -1.1, 1.1), clampf(pitch, -0.6, 0.5)) * fade
	if alive:
		_glance_timer -= delta
		if _glance_timer <= 0.0:
			_glance_timer = _rng.randf_range(1.5, 4.5)
			_glance_target = Vector2(_rng.randf_range(-0.55, 0.55), _rng.randf_range(-0.25, 0.15))
			if want_look:
				_glance_target *= 0.25
			if _rng.randf() < 0.3:
				_tilt_target = _rng.randf_range(-0.3, 0.3)
			else:
				_tilt_target = 0.0
		_glance = _glance.lerp(_glance_target, 1.0 - exp(-delta * 4.0))
		_tilt = lerpf(_tilt, _tilt_target, 1.0 - exp(-delta * 3.0))
		target += _glance * clampf(calm, 0.0, 1.0)
	target *= 1.0 - w_sleep
	_look = _look.lerp(target, 1.0 - exp(-delta * 5.0))
	var tilt := _tilt * (1.0 - w_sleep)
	p.rot[B.NECK] = p.rot[B.NECK] * qy(_look.x * 0.45) * qx(_look.y * 0.4)
	p.rot[B.HEAD] = p.rot[B.HEAD] * qy(_look.x * 0.55) * qx(_look.y * 0.6) * qz(tilt)
	var eye_rot := qy(_glance.x * 0.35) * qx(_glance.y * 0.3)
	p.rot[B.EYE_L] = eye_rot
	p.rot[B.EYE_R] = eye_rot

	# Ear twitches.
	if alive:
		_ear_timer -= delta
		if _ear_timer <= 0.0:
			_ear_timer = _rng.randf_range(2.0, 6.0)
			_ear_tw[_rng.randi() % 2] = 0.001
	for e in 2:
		if _ear_tw[e] > 0.0:
			_ear_tw[e] += delta / 0.28
			if _ear_tw[e] >= 1.0:
				_ear_tw[e] = 0.0
		var tw := sin(_ear_tw[e] * PI) if _ear_tw[e] > 0.0 else 0.0
		var side := 1.0 if e == 0 else -1.0
		var bone := B.EAR_L if e == 0 else B.EAR_R
		p.rot[bone] = p.rot[bone] * qz(-side * 0.35 * tw) * qx(-0.2 * tw) * qy(side * _look.x * 0.15)

	# Meow: open mouth, lift the chin, flick the ears back.
	if _meow_t >= 0.0:
		_meow_t += delta
		var k := _meow_t / 0.75
		if k >= 1.0:
			_meow_t = -1.0
			_mouth = 0.0
		else:
			_mouth = pow(sin(k * PI), 0.7)
		for m in _fur_mats:
			m.set_shader_parameter("mouth_open", _mouth)
		p.rot[B.HEAD] = p.rot[B.HEAD] * qx(-0.28 * _mouth)
		p.rot[B.EAR_L] = p.rot[B.EAR_L] * qx(-0.2 * _mouth)
		p.rot[B.EAR_R] = p.rot[B.EAR_R] * qx(-0.2 * _mouth)

	# Blinking.
	var lids := 0.0
	if alive:
		_blink_timer -= delta
		if _blink_timer <= 0.0 and _blink_t < 0.0:
			_blink_timer = _rng.randf_range(2.0, 5.5)
			_blink_t = 0.0
			_blink_len = 0.9 if (calm > 0.5 and _rng.randf() < 0.2) else 0.16
	if _blink_t >= 0.0:
		_blink_t += delta
		var k := _blink_t / _blink_len
		if k >= 1.0:
			_blink_t = -1.0
		else:
			lids = sin(k * PI)
			if _blink_len > 0.5:
				lids = minf(1.0, lids * 1.6) * 0.85
	lids = maxf(lids, w_sleep)
	if _face_timer > 0.0:
		_face_timer -= delta
		if _face_timer <= 0.0:
			_face_timer = 0.0
			face = Face.NORMAL
	var t_happy := 1.0 if face == Face.HAPPY else 0.0
	var t_surp := 1.0 if face == Face.SURPRISED else 0.0
	var t_sleepy := 1.0 if face == Face.SLEEPY else (0.55 if (face == Face.NORMAL and anim == Anim.LOAF) else 0.0)
	var fk := 1.0 - exp(-delta * 10.0)
	_face_happy = lerpf(_face_happy, t_happy, fk)
	_face_surprised = lerpf(_face_surprised, t_surp, fk)
	_face_sleepy = lerpf(_face_sleepy, t_sleepy, fk)
	var eyes := Vector4(lids, _face_happy, _face_surprised, _face_sleepy)
	if _eye_mat and not (eyes.is_equal_approx(_sent_eyes) and _glance.distance_squared_to(_sent_glance) < 0.000004):
		_sent_eyes = eyes
		_sent_glance = _glance
		_eye_mat.set_shader_parameter("blink", lids)
		_eye_mat.set_shader_parameter("glance", Vector2(_glance.x * 0.45, -_glance.y * 0.5))
		_eye_mat.set_shader_parameter("happy", _face_happy)
		_eye_mat.set_shader_parameter("surprised", _face_surprised)
		_eye_mat.set_shader_parameter("sleepy", _face_sleepy)
	if _horn_mat:
		_horn_mat.set_shader_parameter("shut", maxf(maxf(lids, _face_happy), _face_sleepy * 0.4))
