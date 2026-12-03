@tool
class_name Rapunzel
extends Node3D
## Rapunzel, the kitten who lives at the very top of the Wizard's Tower, in a window with a
## balcony of her own. Her golden braid hangs over the railing all the way down to the grass
## and lies there in a big coil. Walk up to the coil and she pulls you up by it (HairRide);
## the first time she gives you golden fairy wings, so you can fly off her balcony. Going
## back down you can slide along the braid.
##
## A child of the tower at the wall's foot: +Z points out from the wall, Y is up. The scene
## holds only the kitten ("Cat"); the rest is built here, on a worker thread (see
## Island.prepare). The hair is HairMesh, moved and lit by golden_hair.gdshader.

## Her balcony: its floor, half its width, how far it sticks out, and the railing.
const DECK := 35.2
const HALF := 3.3
const OUT := 3.0
const RAIL := 0.7
## The braid hangs here...
const HAIR := Vector2(-1.25, 3.72)
## ...and lies on the ground in a coil round here.
const COIL := Vector3(-0.6, 0.0, 3.75)
const GROUND_RADIUS := 3.0
const RAIL_TOP := DECK + 1.2
const COIL_TOP := 1.4
const WIDTH := 1.26
const SEAT := Vector3(-0.3, DECK + 0.5, 1.0)
const FACING := 0.22
const SIZE := 1.3
## Where a cat that was pulled up comes to stand.
const WELCOME := Vector3(1.15, DECK + 0.05, 1.75)
const GIFT := "fairy_wings_golden"

## Her head (kittens/npc/rapunzel.tres) in metres: its radius, where its middle is (from its
## bone), and where that bone is and how it stands when she sits.
const HR := 0.0902 * 2.5 * SIZE
const HEAD_MIDDLE := Vector3(0.0, 0.0406, 0.0316) * 2.5 * SIZE
const HEAD_AT := Vector3(0.0, 0.5723, 0.1675) * SIZE
const HEAD_TILT := 0.12
const HEAD_SHAPE := Vector3(1.25, 1.0, 1.02)
## Where the braid begins, seen from the middle of her head (in head radii).
const NAPE := Vector3(0.0, -0.42, -1.12)

const CREAM := Color(1.0, 0.96, 0.9)
const PINK := Color(1.0, 0.72, 0.82)
const LILAC := Color(0.83, 0.74, 0.98)
const GOLD := Color(1.0, 0.8, 0.34)
const PETALS: Array[Color] = [Color(1.0, 0.56, 0.72), Color(0.8, 0.66, 1.0), Color(1.0, 0.98, 0.95), Color(0.6, 0.8, 1.0), Color(1.0, 0.72, 0.55)]

## Set when a worker thread already built it (see Island.prepare).
var prebuilt := false
var cat: NpcKitten
var player: KittenPlayer
## Metres along the braid where it goes over the railing.
var rail_s := 0.0

var _hair_mat: ShaderMaterial
var _flower_mat: ShaderMaterial
var _curls: ArrayMesh
var _posies: ArrayMesh
var _curl_mats: Array[ShaderMaterial] = []
var _head: BoneAttachment3D
var _t := 0.0
var _magic := 0.0
var _wave_s := -100.0
var _wave_speed := 0.0
var _wave := 0.0
var _hello := 0.0
var _pose_t := 0.0


func _enter_tree() -> void:
	cat = get_node_or_null("Cat") as NpcKitten
	if cat:
		cat.position = SEAT
		cat.rotation.y = FACING
		cat.size = SIZE


func _ready() -> void:
	# Moved in _process, after her (the hair goes where her head goes).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 5
	if not prebuilt:
		build()
	_put_on_hair()
	if Engine.is_editor_hint():
		return
	add_to_group("night_shader")
	var dark: Variant = (MeshKit.material() as ShaderMaterial).get_shader_parameter("night_amount")
	set_night_amount(float(dark) if dark != null else 0.0)
	for down: bool in [false, true]:
		var r := HairRide.new()
		r.name = "SlideDown" if down else "PullUp"
		r.home = self
		r.down = down
		add_child(r)
	if cat:
		cat.was_petted.connect(func(_p: KittenPlayer) -> void: glow())


# ---------------------------------------------------------------------------
# The hair, live
# ---------------------------------------------------------------------------

## How far the wind has moved the braid at height `y` (the same as in golden_hair.gdshaderinc).
func sway(y: float) -> Vector3:
	var u := clampf((RAIL_TOP - y) / (RAIL_TOP - COIL_TOP), 0.0, 1.0)
	var k := 4.0 * u * (1.0 - u)
	return Vector3(
		k * (0.42 * sin(_t * 0.83 - u * 5.0) + 0.13 * sin(_t * 1.9 - u * 11.0 + 1.3)), 0.0,
		k * (0.24 * sin(_t * 0.61 - u * 4.0 + 2.0) + 0.09 * sin(_t * 1.5 - u * 9.0 + 0.4)))


## The middle of the hanging braid at height `y` (above the foot of the tower), in the world.
func braid_at(y: float) -> Vector3:
	return to_global(Vector3(HAIR.x, y, HAIR.y) + sway(y))


## Out from the wall, in the world.
func outward() -> Vector3:
	return global_basis.z.normalized()


## A ring of light that runs along the hair: from height `y` at so many metres a second.
func light_from(y: float, speed: float, bright := 1.0) -> void:
	_wave_s = rail_s + RAIL_TOP - y
	_wave_speed = speed
	_wave = bright


## All of it lights up.
func glow() -> void:
	_magic = 1.0
	light_from(RAIL_TOP, 16.0)
	Sfx.play("sparkle", to_global(SEAT + Vector3.UP), 1.1, -2.0)


## Her hair glows in the dark (called by DayNight).
func set_night_amount(amount: float) -> void:
	for m: ShaderMaterial in [_hair_mat, _flower_mat] + _curl_mats:
		m.set_shader_parameter("night", amount)


func wave_hello(seconds := 2.6) -> void:
	_pose_t = seconds
	if cat:
		cat.pose = Kitten.Anim.WAVE


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_t += delta
	var off := cam.global_position - global_position
	off.y = 0.0
	if off.length() > 160.0:
		return
	_magic = move_toward(_magic, 0.0, delta * 0.45)
	if _wave > 0.0:
		_wave_s += _wave_speed * delta
		if _wave_s > rail_s + RAIL_TOP + 12.0 or _wave_s < 0.0:
			_wave = maxf(0.0, _wave - delta * 2.0)
	for m: ShaderMaterial in [_hair_mat, _flower_mat]:
		m.set_shader_parameter("now", _t)
	for m: ShaderMaterial in [_hair_mat, _flower_mat] + _curl_mats:
		m.set_shader_parameter("magic", smoothstep(0.0, 1.0, _magic))
	_hair_mat.set_shader_parameter("wave_at", _wave_s)
	_hair_mat.set_shader_parameter("wave", _wave)
	if _head and off.length() < 70.0:
		var at := global_transform.affine_inverse() * _head.global_transform
		at.basis = at.basis.orthonormalized()
		_hair_mat.set_shader_parameter("head", at * head_rest().affine_inverse())
	_greet(delta)


## She calls down to a cat that comes by, and light runs down her hair to show the way.
func _greet(delta: float) -> void:
	_hello = maxf(0.0, _hello - delta)
	if _pose_t > 0.0:
		_pose_t -= delta
		if _pose_t <= 0.0 and cat:
			cat.pose = Kitten.Anim.SIT
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as KittenPlayer
		return
	if _hello > 0.0 or cat == null or player.activity:
		return
	var p := to_local(player.global_position)
	if Vector2(p.x - COIL.x, p.z - COIL.z).length() > 11.0 or p.y > 12.0 or p.z < 0.0:
		return
	_hello = 22.0
	wave_hello()
	light_from(RAIL_TOP, 20.0)
	cat.kitten.meow()
	# (She is a long way up: let it be heard down here.)
	Sfx.play("meow", player.global_position + Vector3.UP * 5.0 - outward() * 3.0, 1.45, -6.0)
	var tune := create_tween()
	for k in 4:
		tune.tween_interval(0.3)
		tune.tween_callback(func() -> void: Sfx.play("chime", braid_at(lerpf(20.0, 2.0, k / 3.0)), [1.5, 1.34, 1.12, 1.0][k], -9.0))


## The cat she pulled up is on her balcony.
func welcome(p: KittenPlayer) -> void:
	_hello = 30.0
	wave_hello(2.2)
	glow()
	if cat:
		cat.kitten.meow()
		cat.kitten.set_face(Kitten.Face.HAPPY, 4.0)
		Sfx.play("meow", cat.global_position + Vector3.UP, 1.35, -2.0)
	if not Game.owned.has(GIFT):
		RewardPop.spawn(self, to_global(Vector3(0.55, DECK + 0.4, 1.5)), GIFT, p)


# ---------------------------------------------------------------------------
# Building
# ---------------------------------------------------------------------------

## Her head bone as she sits still, in our space.
static func head_rest() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, FACING), SEAT) * Transform3D(Basis(Vector3.RIGHT, -HEAD_TILT), HEAD_AT)


func build() -> void:
	for c in get_children(true):
		if c.has_meta("_rap_built"):
			remove_child(c)
			c.queue_free()
	_hair_mat = ShaderMaterial.new()
	_hair_mat.shader = load("res://world/landmarks/golden_hair.gdshader")
	_flower_mat = ShaderMaterial.new()
	_flower_mat.shader = load("res://world/landmarks/hair_flowers.gdshader")
	for m: ShaderMaterial in [_hair_mat, _flower_mat]:
		m.set_shader_parameter("hang", Vector2(COIL_TOP, RAIL_TOP))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_build_braid(rng)
	_build_balcony(rng)
	_lamp(Vector3(0.9, DECK + 2.3, 2.2), Color(1.0, 0.82, 0.6), 2.0, 7.5)
	_lamp(COIL + Vector3(0.3, 2.4, 1.2), Color(1.0, 0.84, 0.5), 1.5, 6.5)
	_build_curls()


func _show(mesh: Mesh, what: String, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = mesh
	mi.set_meta("_rap_built", true)
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	return mi


## From the nape of her neck across the balcony, over the railing, down, and round and round.
func _braid_points() -> PackedVector3Array:
	var nape := head_rest() * (HEAD_MIDDLE + NAPE * HR)
	var back := Basis(Vector3.UP, FACING) * Vector3.FORWARD
	var pts := PackedVector3Array([nape + back * -0.12 + Vector3.UP * 0.16, nape, nape + back * 0.2 + Vector3.DOWN * 0.22])
	for q: Vector3 in [Vector3(-0.62, 0.66, 0.42), Vector3(-1.1, 0.32, 0.46), Vector3(-1.8, 0.3, 0.7), Vector3(-2.3, 0.34, 1.25),
			Vector3(-2.15, 0.42, 1.85), Vector3(-1.65, 0.74, 2.35), Vector3(HAIR.x, 1.2, 2.95), Vector3(HAIR.x, 0.96, 3.48)]:
		pts.append(Vector3(q.x, DECK + q.y, q.z))
	var y := DECK
	while y > 3.0:
		pts.append(Vector3(HAIR.x, y, HAIR.y))
		y -= 3.0
	pts.append(Vector3(HAIR.x, 2.0, HAIR.y))
	# The coil: a small ring on top of a big one, and off to the side.
	for k in 27:
		var u := k / 26.0
		var a := PI - u * TAU * 2.25
		var out := smoothstep(0.4, 0.62, u)
		var r := lerpf(0.66, 1.42, out)
		pts.append(COIL + Vector3(cos(a) * r, lerpf(lerpf(1.02, 0.86, u * 2.0), 0.34, smoothstep(0.42, 0.66, u)), sin(a) * r))
	pts.append(COIL + Vector3(1.15, 0.32, 1.62))
	pts.append(COIL + Vector3(1.85, 0.3, 1.95))
	return pts


func _braid_width(s: float) -> float:
	return lerpf(0.27, WIDTH, smoothstep(0.0, 6.2, s)) * lerpf(1.0, 0.72, smoothstep(rail_s + RAIL_TOP - 6.0, rail_s + RAIL_TOP + 0.5, s))


func _build_braid(rng: RandomNumberGenerator) -> void:
	var line := HairMesh.smooth(_braid_points(), 0.105)
	var rail := 0
	for i in line.size():
		if line[i].z > 2.0 and line[i].y > (line[rail].y if rail > 0 else 0.0):
			rail = i
	rail_s = 0.0
	for i in rail:
		rail_s += line[i].distance_to(line[i + 1])
	var up := HairMesh.ups(line, rail, Vector3.UP)
	var hair := HairMesh.new()
	hair.braid(line, up, _braid_width, 10, func(s: float) -> float: return 1.0 - smoothstep(0.15, 1.5, s))
	# Below the bow it fans out into a soft brush.
	var n := line.size()
	var end := line[n - 1]
	var out := HairMesh.along(line, n - 1)
	var side := out.cross(Vector3.UP).normalized()
	for k in 11:
		var a := (k - 5) / 5.0
		var lift := 0.1 if k % 2 == 0 else 0.0
		var tip := HairMesh.smooth(PackedVector3Array([end - out * 0.15, end + out * 0.25 + side * a * 0.2 + Vector3.UP * (0.06 + lift),
			end + out * 0.62 + side * a * 0.42 + Vector3.UP * lift * 0.6, end + out * (1.05 - 0.2 * a * a) + side * a * 0.4 + Vector3.UP * (lift * 0.4 - 0.16)]), 0.08)
		hair.lock(tip, HairMesh.ups(tip, 0, Vector3.UP), func(t: float) -> float: return 0.15 * sqrt(maxf(1.0 - t * t, 0.0)) + 0.004,
			func(t: float) -> float: return 0.1 * sqrt(maxf(1.0 - t * t, 0.0)) + 0.003, 8, k)
	_show(hair.commit(_hair_mat), "Hair").extra_cull_margin = 1.0
	_build_flowers(line, up, rng)
	_build_sparkles()


func _build_flowers(line: PackedVector3Array, up: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var posy := HairMesh.new()
	var kinds: Array[MeshKit] = []
	for c in PETALS:
		kinds.append(flower(c))
	var s := 0.0
	var next := 2.4
	var bow := rail_s + 4.4
	var k := 0
	var n := line.size()
	for i in range(1, n - 6):
		s += line[i].distance_to(line[i - 1])
		var w := _braid_width(s)
		var t := HairMesh.along(line, i)
		var side := t.cross(up[i]).normalized()
		posy.tied = Vector4(line[i].x, line[i].y, line[i].z, w)
		if s > bow and s < rail_s + RAIL_TOP - 4.0:
			bow += 6.1
			next = s + 1.0
			ribbon_bow(posy, Transform3D(Basis(-side, -t, up[i]), line[i] + up[i] * 0.4 * w), 1.05, PINK if k % 2 == 0 else LILAC)
			k += 1
			continue
		if s < next:
			continue
		next = s + rng.randf_range(0.6, 1.1)
		k += 1
		var off := (1.0 if k % 2 == 0 else -1.0) * rng.randf_range(0.1, 0.42)
		var size := rng.randf_range(0.24, 0.4) * lerpf(0.5, 1.0, w / WIDTH)
		posy.add(kinds[(k * 3 + rng.randi() % 2) % kinds.size()], Transform3D(_facing((up[i] + side * off * 1.7).normalized(), rng.randf() * TAU).scaled_local(Vector3.ONE * size),
			line[i] + (up[i] * sqrt(1.0 - off * off) * 0.36 + side * off) * w))
	# A great big bow near its end.
	posy.tied = Vector4.ZERO
	var e := n - 5
	var along := HairMesh.along(line, e)
	ribbon_bow(posy, Transform3D(Basis(Vector3.UP.cross(along).normalized() * -1.0, -along, Vector3.UP).orthonormalized(), line[e] + Vector3.UP * 0.34), 1.3, PINK)
	# Flowers in the grass round the coil (not where she walks up, nor where the end lies).
	for j in 26:
		var a := TAU * j / 26.0 + rng.randf_range(-0.08, 0.08)
		if a > 0.3 and a < PI - 0.4:
			continue
		var r := rng.randf_range(2.1, 2.7)
		var h := rng.randf_range(0.16, 0.34)
		var at := COIL + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var stem := PackedVector3Array([at + Vector3.DOWN * 0.1, at + Vector3(0.01, h * 0.5, 0.0), at + Vector3(0.0, h, 0.02)])
		var thin := func(_t: float) -> float: return 0.018
		posy.paint = Color(0.42, 0.72, 0.38)
		posy.lock(stem, HairMesh.ups(stem, 0, Vector3.BACK), thin, thin, 5)
		posy.paint = Color(0, 0, 0, 0)
		posy.add(kinds[j % kinds.size()], Transform3D(_facing(Vector3(cos(a) * 0.35, 1.0, sin(a) * 0.35 + 0.3).normalized(), rng.randf() * TAU).scaled_local(Vector3.ONE * rng.randf_range(0.13, 0.2)), at + Vector3.UP * h))
	# ...and along the railing.
	for j in 31:
		var u := (j + 0.5) / 31.0
		var q := rim(u, 0.95)
		if absf(q.x - HAIR.x) < 0.75 and q.z > 2.0:
			continue
		var f := (rim(u, 1.1) - rim(u, 1.0)).normalized()
		var dip := 0.16 * sin(fmod(u * 6.0, 1.0) * PI)
		posy.add(kinds[(j * 2) % kinds.size()], Transform3D(_facing((f + Vector3.UP * 0.25).normalized(), j * 1.3).scaled_local(Vector3.ONE * rng.randf_range(0.15, 0.22)), q + f * 0.12 + Vector3.UP * (DECK + RAIL - 0.02 - dip)))
	_show(posy.commit(_flower_mat), "Posies", false).extra_cull_margin = 1.0


static func _facing(out: Vector3, turn: float) -> Basis:
	var x := (Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).cross(out).normalized()
	return Basis(x, out.cross(x).normalized(), out) * Basis(Vector3.BACK, turn)


## A squashed ball, smooth whichever way it is squashed.
static func _ball(mk: MeshKit, at: Transform3D, col: Color, rings := 4, segs := 8) -> void:
	var from := mk.verts.size()
	mk.sphere(at, 1.0, col, rings, segs, 0.0, 0.0, 1.0, col.darkened(0.06))
	var back := at.affine_inverse()
	var turn := at.basis.inverse().transposed()
	for i in range(from, mk.verts.size()):
		mk.normals[i] = (turn * (back * mk.verts[i])).normalized()


## A puffy flower of radius 1 that faces +Z, with two leaves.
static func flower(col: Color) -> MeshKit:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	for k in 2:
		var b := Basis(Vector3.BACK, 0.6 + k * 2.5)
		_ball(mk, Transform3D(b * Basis.from_scale(Vector3(0.62, 0.26, 0.08)), b * Vector3(0.85, 0.0, -0.12)), Color(0.45, 0.78, 0.42), 3, 7)
	for k in 5:
		var b := Basis(Vector3.BACK, TAU * k / 5.0) * Basis(Vector3.UP, -0.32)
		_ball(mk, Transform3D(b * Basis.from_scale(Vector3(0.48, 0.42, 0.17)), b * Vector3(0.52, 0.0, 0.0)), col, 4, 9)
	_ball(mk, Transform3D(Basis.from_scale(Vector3(0.3, 0.3, 0.2)), Vector3(0, 0, 0.14)), Color(1.0, 0.84, 0.36), 4, 9)
	return mk


## A puffy ribbon bow `size` wide that faces +Z (its tails hang down along -Y).
static func ribbon_bow(into: HairMesh, at: Transform3D, size: float, col: Color) -> void:
	into.paint = col
	var put := func(pts: Array) -> PackedVector3Array:
		var out := PackedVector3Array()
		for p: Vector3 in pts:
			out.append(at * (p * size))
		return HairMesh.smooth(out, 0.05 * size)
	var thin := func(_t: float) -> float: return size * 0.026
	for side: float in [-1.0, 1.0]:
		# (The ribbon runs out, round and back again.)
		var loop: PackedVector3Array = put.call([Vector3(0, 0, 0.02), Vector3(side * 0.22, 0.1, 0.12), Vector3(side * 0.46, 0.17, 0.17), Vector3(side * 0.6, 0.12, 0.08),
			Vector3(side * 0.56, 0.05, -0.04), Vector3(side * 0.32, 0.0, -0.05), Vector3(0, 0, -0.02)])
		into.lock(loop, HairMesh.ups(loop, 0, at.basis * Vector3(-side * 0.3, 0.0, 1.0)), func(t: float) -> float: return size * (0.05 + 0.15 * sin(PI * t)), thin, 8)
		var tail: PackedVector3Array = put.call([Vector3(0, 0, 0.02), Vector3(side * 0.12, -0.2, 0.08), Vector3(side * 0.2, -0.44, 0.03), Vector3(side * 0.3, -0.68, 0.06)])
		into.lock(tail, HairMesh.ups(tail, 0, at.basis * Vector3.BACK), func(t: float) -> float: return size * lerpf(0.05, 0.12, t), thin, 8)
	into.paint = Color(0, 0, 0, 0)
	var knot := MeshKit.new()
	knot.jitter = 0.0
	_ball(knot, Transform3D(Basis.from_scale(Vector3(0.11, 0.13, 0.1)), Vector3(0, 0, 0.05)), col.lightened(0.15), 6, 10)
	into.add(knot, Transform3D(at.basis.scaled_local(Vector3.ONE * size), at.origin))


## A light for when it is dark.
func _lamp(at: Vector3, col: Color, bright: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.light_energy = bright
	l.omni_range = reach
	l.distance_fade_enabled = true
	l.distance_fade_begin = 38.0
	l.distance_fade_length = 8.0
	l.add_to_group("night_lights")
	l.visible = false
	l.set_meta("_rap_built", true)
	add_child(l, false, Node.INTERNAL_MODE_BACK)


func _build_sparkles() -> void:
	var sp := CPUParticles3D.new()
	sp.name = "Sparkles"
	sp.amount = 46
	sp.lifetime = 3.2
	sp.preprocess = 3.2
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(1.0, (DECK - 1.0) * 0.5, 0.75)
	sp.position = Vector3(HAIR.x, DECK * 0.5 + 0.8, HAIR.y)
	sp.gravity = Vector3(0, -0.25, 0)
	sp.direction = Vector3(0, -1, 0)
	sp.spread = 60.0
	sp.initial_velocity_min = 0.1
	sp.initial_velocity_max = 0.4
	sp.scale_amount_min = 0.5
	sp.scale_amount_max = 1.3
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.0))
	swell.add_point(Vector2(0.3, 1.0))
	swell.add_point(Vector2(1.0, 0.0))
	sp.scale_amount_curve = swell
	var qm := QuadMesh.new()
	qm.size = Vector2(0.17, 0.17)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.0, 0.93, 0.62)
	FxMat.sprite(qm, sm, "sparkle")
	sp.mesh = qm
	sp.visibility_range_end = 90.0
	sp.set_meta("_rap_built", true)
	add_child(sp, false, Node.INTERNAL_MODE_BACK)


# ---------------------------------------------------------------------------
# The balcony
# ---------------------------------------------------------------------------

## The edge of the balcony, from its right end (0) round to its left one (1).
static func rim(u: float, k := 1.0) -> Vector3:
	var c := cos(PI * u)
	var s := sin(PI * u)
	return Vector3(signf(c) * pow(absf(c), 2.0 / 2.4) * HALF, 0.0, pow(maxf(s, 0.0), 2.0 / 2.4) * OUT) * k


func _build_balcony(rng: RandomNumberGenerator) -> void:
	var solid := MeshKit.new()
	solid.jitter = 0.0
	var deco := MeshKit.new()
	deco.jitter = 0.0
	deco.shy = true
	var y := Vector3.UP * DECK
	var segs := 36
	# The floor: rings of pink and cream tiles.
	var mid := Vector3(0, 0, -0.2)
	for r in 5:
		for i in segs:
			var k0 := maxf(r / 5.0, 0.001)
			var k1 := (r + 1) / 5.0
			var p0 := rim(float(i) / segs)
			var p1 := rim(float(i + 1) / segs)
			solid.quad(mid.lerp(p0, k0) + y, mid.lerp(p0, k1) + y, mid.lerp(p1, k1) + y, mid.lerp(p1, k0) + y,
				CREAM if (r + i / 3) % 2 == 0 else Color(1.0, 0.85, 0.9), Vector3.UP)
	# A rounded lip, and a bowl under it like the cup of a flower.
	_bowl(solid, [Vector3(1.0, 0.0, 0), Vector3(1.05, -0.06, 0), Vector3(1.07, -0.2, 0), Vector3(1.04, -0.34, 0), Vector3(0.98, -0.42, 0),
		Vector3(0.93, -0.72, 1), Vector3(0.83, -1.14, 1), Vector3(0.69, -1.6, 1), Vector3(0.52, -2.05, 1), Vector3(0.33, -2.5, 1), Vector3(0.15, -2.85, 1), Vector3(0.02, -3.0, 1)], segs)
	for i in 19:
		deco.sphere(Transform3D(Basis.IDENTITY, rim((i + 0.5) / 19.0) + y + Vector3.DOWN * 0.48), 0.13, GOLD, 7, 12)
	deco.sphere(Transform3D(Basis.IDENTITY, Vector3(0, DECK - 3.1, 0.12)), 0.3, GOLD, 10, 16)
	_ball(deco, Transform3D(Basis.from_scale(Vector3(0.14, 0.21, 0.14)), Vector3(0, DECK - 3.5, 0.12)), PINK, 7, 12)
	_railing(deco)
	_window(deco)
	# Her cushion.
	var seat := Vector3(SEAT.x, DECK, SEAT.z)
	_ball(deco, Transform3D(Basis.from_scale(Vector3(0.76, 0.27, 0.76)), seat + Vector3.UP * 0.25), Color(0.74, 0.58, 0.96), 10, 26)
	_ball(deco, Transform3D(Basis.from_scale(Vector3(0.63, 0.16, 0.63)), seat + Vector3.UP * 0.4), Color(0.98, 0.7, 0.84), 8, 26)
	for k in 10:
		var a := TAU * k / 10.0
		deco.sphere(Transform3D(Basis.IDENTITY, seat + Vector3(cos(a) * 0.73, 0.25, sin(a) * 0.73)), 0.055, GOLD, 6, 9)
	# A rose bush in a pot.
	var pot := Vector3(2.5, DECK, 0.62)
	deco.cylinder(Transform3D(Basis.IDENTITY, pot), 0.3, 0.42, 0.5, 16, PINK, true)
	deco.cylinder(Transform3D(Basis.IDENTITY, pot + Vector3.UP * 0.44), 0.47, 0.47, 0.12, 16, CREAM, true)
	for k in 7:
		var a := TAU * k / 6.0
		var at := pot + (Vector3(cos(a) * 0.27, 0.78 + 0.1 * (k % 2), sin(a) * 0.27) if k < 6 else Vector3(0, 1.08, 0))
		deco.sphere(Transform3D(Basis.IDENTITY, at), 0.32, Color(0.42, 0.74, 0.42), 8, 14)
		for j in 2:
			var d := Vector3(cos(a + j * 0.8), 0.5 + rng.randf() * 0.4, sin(a + j * 0.8)).normalized()
			deco.sphere(Transform3D(Basis.IDENTITY, at + d * 0.31), 0.085, PETALS[(k + j) % 2 * 2], 6, 10)
	var floor_mesh := solid.commit()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://world/landmarks/soft_paint.gdshader")
	var trim := deco.commit()
	for m: ArrayMesh in [floor_mesh, trim]:
		m.surface_set_material(0, paint)
	_show(floor_mesh, "Balcony")
	_show(trim, "BalconyTrim")
	_build_body(floor_mesh)


## `rows`: how big (as a part of the rim), how far down, and whether it has the scallops.
func _bowl(mk: MeshKit, rows: Array, segs: int) -> void:
	var base := mk.verts.size()
	for r in rows.size():
		var row: Vector3 = rows[r]
		var a: Vector3 = rows[maxi(r - 1, 0)]
		var b: Vector3 = rows[mini(r + 1, rows.size() - 1)]
		var slope := Vector2((b.x - a.x) * 3.0, b.y - a.y).normalized()
		for i in segs + 1:
			var u := float(i) / segs
			var fold := absf(sin(u * PI * 6.0)) * row.z
			var p := rim(u, row.x * (1.0 - 0.06 * (1.0 - fold) * row.z * sin(clampf(-row.y / 3.0, 0.0, 1.0) * PI)))
			p.z -= 0.1 * row.z
			var out := (rim(u, 1.02) - rim(u, 0.98)).normalized()
			mk.add_vertex(p + Vector3.UP * (DECK + row.y), (out * -slope.y + Vector3.UP * slope.x).normalized(),
				CREAM if row.z == 0.0 else PINK.lerp(LILAC, smoothstep(-0.5, -2.6, row.y)).lightened(0.3 * fold))
	for r in rows.size() - 1:
		for i in segs:
			var a := base + r * (segs + 1) + i
			var c := a + segs + 1
			var n := mk.normals[a] + mk.normals[c + 1]
			mk.add_tri_idx(a, a + 1, c + 1, n)
			mk.add_tri_idx(a, c + 1, c, n)


func _railing(deco: MeshKit) -> void:
	var y := Vector3.UP * DECK
	for i in 17:
		# (Plump little pillars.)
		var q := rim(lerpf(0.035, 0.965, i / 16.0), 0.95) + y
		deco.cylinder(Transform3D(Basis.IDENTITY, q), 0.085, 0.06, RAIL, 8, CREAM)
		_ball(deco, Transform3D(Basis.from_scale(Vector3(0.115, 0.17, 0.115)), q + Vector3.UP * 0.28), CREAM, 6, 10)
		deco.sphere(Transform3D(Basis.IDENTITY, q + Vector3.UP * 0.53), 0.075, GOLD, 6, 10)
	var top := PackedVector3Array()
	for i in 45:
		top.append(rim(lerpf(0.02, 0.98, i / 44.0), 0.95) + y + Vector3.UP * RAIL)
	_tube(deco, top, 0.1, PINK, 12)
	# Lamps on four posts, with strings of little lights between them.
	var posts: Array[float] = [0.03, 0.31, 0.69, 0.97]
	for u in posts:
		var q := rim(u, 0.95) + y
		deco.cylinder(Transform3D(Basis.IDENTITY, q), 0.07, 0.05, 1.95, 8, GOLD)
		_ball(deco, Transform3D(Basis.from_scale(Vector3(0.14, 0.063, 0.14)), q + Vector3.UP * 1.97), GOLD, 6, 12)
		deco.sphere(Transform3D(Basis.IDENTITY, q + Vector3.UP * 2.16), 0.2, Color(1.0, 0.88, 0.62, 0.0), 10, 16)
		_ball(deco, Transform3D(Basis.from_scale(Vector3(0.09, 0.05, 0.09)), q + Vector3.UP * 2.36), GOLD, 6, 10)
	var cols: Array[Color] = [Color(1.0, 0.72, 0.85), Color(1.0, 0.92, 0.6), Color(0.78, 0.8, 1.0), Color(0.72, 1.0, 0.85)]
	# (None across the front: she looks out there, and cats hop in.)
	for s: int in [0, 2]:
		var string := PackedVector3Array()
		for i in 13:
			var t := i / 12.0
			var q := rim(lerpf(posts[s], posts[s + 1], t), 0.95) + y + Vector3.UP * (1.98 - 0.42 * 4.0 * t * (1.0 - t))
			string.append(q)
			if i % 2 == 1:
				deco.sphere(Transform3D(Basis.IDENTITY, q + Vector3.DOWN * 0.09), 0.075, Color(cols[(i / 2 + s) % 4], 0.0), 6, 9)
		_tube(deco, string, 0.014, Color(0.5, 0.42, 0.55), 4)


func _window(deco: MeshKit) -> void:
	var half := 1.25
	var spring := 2.0
	var line := PackedVector3Array([Vector3(half, DECK, 0.02), Vector3(half, DECK + spring * 0.5, 0.02)])
	for i in 25:
		var a := PI * i / 24.0
		line.append(Vector3(cos(a) * half, DECK + spring + sin(a) * half * 1.06, 0.02))
	line.append_array([Vector3(-half, DECK + spring * 0.5, 0.02), Vector3(-half, DECK, 0.02)])
	# Warm light in her room.
	for i in line.size() - 1:
		var b := deco.verts.size()
		deco.add_vertex(Vector3(0, DECK + 1.5, 0.05), Vector3.BACK, Color(1.0, 0.93, 0.7, 0.0))
		deco.add_vertex(line[i] + Vector3(0, 0, 0.03), Vector3.BACK, Color(1.0, 0.72, 0.5, 0.0))
		deco.add_vertex(line[i + 1] + Vector3(0, 0, 0.03), Vector3.BACK, Color(1.0, 0.72, 0.5, 0.0))
		deco.add_tri_idx(b, b + 1, b + 2, Vector3.BACK)
	_tube(deco, line, 0.17, CREAM, 14)
	for i in range(0, line.size(), 3):
		deco.sphere(Transform3D(Basis.IDENTITY, line[i] + Vector3(0, 0, 0.16)), 0.065, GOLD, 6, 9)
	# Bars, and curtains tied back.
	deco.box(Transform3D(Basis.IDENTITY, Vector3(0, DECK + 1.62, 0.08)), Vector3(0.09, 3.24, 0.07), CREAM)
	for h: float in [1.05, 2.1]:
		deco.box(Transform3D(Basis.IDENTITY, Vector3(0, DECK + h, 0.08)), Vector3(half * 2.0, 0.08, 0.06), CREAM)
	for side: float in [-1.0, 1.0]:
		_curtain(deco, side, half, spring)
	# A flower at the top, like a keystone.
	var big := flower(PETALS[0])
	var b0 := deco.verts.size()
	for i in big.verts.size():
		deco.add_vertex(big.verts[i] * 0.48 + Vector3(0, DECK + spring + half * 1.06 + 0.12, 0.26), big.normals[i], big.colors[i])
	for i in big.indices:
		deco.indices.append(b0 + i)


func _curtain(mk: MeshKit, side: float, half: float, spring: float) -> void:
	var cols := 22
	var rows := 16
	var pt := func(i: int, j: int) -> Vector3:
		var v := float(j) / rows
		var y := lerpf(DECK + spring + 1.12, DECK + 0.06, v)
		# Pulled in at the tie, loose below it, and as wide as the arch lets it at the top.
		var wide := lerpf(lerpf(1.05, 0.34, smoothstep(0.1, 0.56, v)), 0.5, smoothstep(0.6, 0.95, v))
		var edge := half - 0.05
		var over := y - DECK - spring
		if over > 0.0:
			edge = half * sqrt(maxf(1.0 - pow(over / (half * 1.06), 2.0), 0.0)) - 0.04
		var u := float(i) / cols
		return Vector3(side * maxf(edge - wide * u, 0.0), y, 0.16 + 0.05 * sin(u * TAU * 4.0) * (0.5 + 0.5 * v))
	var base := mk.verts.size()
	for j in rows + 1:
		for i in cols + 1:
			var dx: Vector3 = pt.call(mini(i + 1, cols), j) - pt.call(maxi(i - 1, 0), j)
			var dy: Vector3 = pt.call(i, maxi(j - 1, 0)) - pt.call(i, mini(j + 1, rows))
			var n := dx.cross(dy).normalized()
			if n.length_squared() < 0.5:
				n = Vector3.BACK
			mk.add_vertex(pt.call(i, j), n if n.z > 0.0 else -n, Color(0.98, 0.62, 0.78).lerp(Color(1.0, 0.8, 0.88), 0.5 + 0.5 * sin(float(i) / cols * TAU * 4.0)))
	for j in rows:
		for i in cols:
			var a := base + j * (cols + 1) + i
			var c := a + cols + 1
			mk.add_tri_idx(a, a + 1, c + 1, Vector3.BACK)
			mk.add_tri_idx(a, c + 1, c, Vector3.BACK)
	_ball(mk, Transform3D(Basis.from_scale(Vector3(0.2, 0.07, 0.08)), Vector3(side * (half - 0.2), DECK + 1.32, 0.2)), GOLD, 8, 14)


static func _tube(mk: MeshKit, line: PackedVector3Array, r: float, col: Color, sides: int) -> void:
	var up := HairMesh.ups(line, 0, Vector3.UP if absf(HairMesh.along(line, 0).y) < 0.9 else Vector3.BACK)
	var base := mk.verts.size()
	for i in line.size():
		var e := HairMesh.along(line, i).cross(up[i])
		for j in sides + 1:
			var a := TAU * (j % sides) / sides
			var n := e * cos(a) + up[i] * sin(a)
			mk.add_vertex(line[i] + n * r, n, col)
	for i in line.size() - 1:
		for j in sides:
			var a := base + i * (sides + 1) + j
			var b := a + sides + 1
			var n := mk.normals[a] + mk.normals[b + 1]
			mk.add_tri_idx(a, a + 1, b + 1, n)
			mk.add_tri_idx(a, b + 1, b, n)


## What she can stand on and bump into.
func _build_body(floor_mesh: Mesh) -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.set_meta("_rap_built", true)
	_add_shape(body, floor_mesh.create_trimesh_shape(), Vector3.ZERO)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	# The railing, her cushion, the pot and the hair: the camera sees past those.
	var soft := StaticBody3D.new()
	soft.name = "Furniture"
	soft.collision_layer = Layers.PLATFORM
	soft.collision_mask = 0
	soft.set_meta("_rap_built", true)
	var faces := PackedVector3Array()
	for i in 24:
		var a := rim(i / 24.0, 0.95) + Vector3.UP * (DECK - 0.1)
		var b := rim((i + 1) / 24.0, 0.95) + Vector3.UP * (DECK - 0.1)
		var h := Vector3.UP * (RAIL + 0.2)
		faces.append_array([a, b, b + h, a, b + h, a + h])
	var fence := ConcavePolygonShape3D.new()
	fence.backface_collision = true
	fence.set_faces(faces)
	_add_shape(soft, fence, Vector3.ZERO)
	_add_shape(soft, _drum(0.72, 0.5), Vector3(SEAT.x, DECK + 0.25, SEAT.z))
	_add_shape(soft, _drum(0.45, 1.3), Vector3(2.5, DECK + 0.65, 0.62))
	_add_shape(soft, _drum(1.6, 0.95), COIL + Vector3.UP * 0.475)
	var along: Array[Vector3] = [Vector3(-0.62, 0.3, 0.5), Vector3(-1.4, 0.3, 0.5), Vector3(-2.1, 0.3, 0.9), Vector3(-2.32, 0.32, 1.5), Vector3(-1.9, 0.36, 2.15), Vector3(-1.4, 0.7, 2.6)]
	for i in along.size() - 1:
		var a := along[i]
		var b := along[i + 1]
		var cap := CapsuleShape3D.new()
		cap.radius = 0.33
		cap.height = a.distance_to(b) + 0.66
		var cs := CollisionShape3D.new()
		cs.shape = cap
		cs.transform = Transform3D(BuiltLandmark.basis_y(b - a), (a + b) * 0.5 + Vector3.UP * DECK)
		soft.add_child(cs)
	add_child(soft, false, Node.INTERNAL_MODE_BACK)


static func _drum(r: float, h: float) -> CylinderShape3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return c


static func _add_shape(body: StaticBody3D, s: Shape3D, at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.position = at
	body.add_child(cs)


# ---------------------------------------------------------------------------
# The hair on her head
# ---------------------------------------------------------------------------

## A point of her hairdo: `d` is the way out from the middle of her head, `k` how far off it.
static func _on_head(d: Vector3, k: float) -> Vector3:
	return HEAD_MIDDLE + d.normalized() * HEAD_SHAPE * HR * k


func _build_curls() -> void:
	var h := HairMesh.new()
	var nape := HEAD_MIDDLE + NAPE * HR
	# Back over her head, between her ears, and down to where the braid begins.
	for k in 7:
		var x := (k - 3) / 3.0
		_lock(h, [_on_head(Vector3(0.1 + x * 0.2, 0.9, 0.46), 1.02), _on_head(Vector3(x * 0.34, 1.0, 0.1), 1.1), _on_head(Vector3(x * 0.52, 0.86, -0.5), 1.17),
			_on_head(Vector3(x * 0.72, 0.3, -1.0), 1.2), _on_head(Vector3(x * 0.5, -0.16, -1.0), 1.2), nape + Vector3(x * 0.1, -0.06, -0.02)], 0.23, 0.12, 0.5, k)
	for side: float in [-1.0, 1.0]:
		# Round her ears to the back.
		for k in 3:
			var d := k * 0.13
			_lock(h, [_on_head(Vector3(0.1 + side * 0.06, 0.9, 0.46 + d * 0.3), 1.02), _on_head(Vector3(side * (0.5 + d * 0.3), 0.74 - d * 0.5, 0.52), 1.08),
				_on_head(Vector3(side * 0.95, 0.3 - d, 0.34), 1.1), _on_head(Vector3(side * 1.0, 0.0 - d * 1.6, -0.2), 1.14),
				_on_head(Vector3(side * 0.7, -0.2 - d, -0.8), 1.17), nape + Vector3(side * 0.08, -0.08, 0.0)], 0.2, 0.11, 0.5, 7 + k)
		# Behind her ears, and under them.
		_lock(h, [_on_head(Vector3(side * 0.34, 0.95, -0.1), 1.05), _on_head(Vector3(side * 0.66, 0.72, -0.55), 1.15), _on_head(Vector3(side * 0.95, 0.2, -0.6), 1.16),
			_on_head(Vector3(side * 0.75, -0.25, -0.85), 1.17), nape + Vector3(side * 0.06, -0.05, 0.0)], 0.22, 0.11, 0.5, 11)
		_lock(h, [_on_head(Vector3(side * 0.3, 0.98, -0.12), 1.03), _on_head(Vector3(side * 0.74, 0.74, -0.3), 1.08), _on_head(Vector3(side * 1.0, 0.36, -0.32), 1.11),
			_on_head(Vector3(side * 0.96, -0.1, -0.55), 1.14), nape + Vector3(side * 0.07, -0.06, 0.0)], 0.24, 0.1, 0.5, 13)
		_lock(h, [_on_head(Vector3(side * 0.42, 0.86, 0.5), 1.04), _on_head(Vector3(side * 0.88, 0.5, 0.34), 1.08), _on_head(Vector3(side * 1.04, 0.22, -0.04), 1.1),
			_on_head(Vector3(side * 0.95, -0.04, -0.5), 1.14), nape + Vector3(side * 0.07, -0.05, 0.0)], 0.22, 0.1, 0.5, 14)
		# Long waves beside her cheeks, one behind the other.
		for k in 3:
			var z := 0.5 - k * 0.2
			var pts := [_on_head(Vector3(0.1 + side * 0.05, 0.9, 0.48), 1.02), _on_head(Vector3(side * (0.52 + k * 0.1), 0.72, 0.6 - k * 0.12), 1.1),
				_on_head(Vector3(side * 0.96, 0.24, z + 0.02), 1.12 + k * 0.02)]
			for j in 7:
				var y := -0.35 - j * (0.27 + 0.02 * k)
				pts.append(HEAD_MIDDLE + Vector3(side * (1.2 + 0.04 * k + (0.06 + 0.02 * j) * sin(j * 1.75 + k * 1.2)), y, z + 0.08 + 0.1 * cos(j * 1.75 + k * 1.2) + j * 0.03) * HR)
			_lock(h, pts, [0.24, 0.26, 0.24][k], 0.15, 0.0, 12 + k)
	# Her fringe, swept to both sides.
	_lock(h, [_on_head(Vector3(0.12, 0.92, 0.42), 1.04), _on_head(Vector3(-0.1, 0.78, 0.74), 1.12), _on_head(Vector3(-0.42, 0.56, 0.84), 1.13), _on_head(Vector3(-0.8, 0.3, 0.7), 1.12), _on_head(Vector3(-0.98, 0.02, 0.6), 1.13)], 0.25, 0.12, 0.0, 13)
	_lock(h, [_on_head(Vector3(0.1, 0.94, 0.36), 1.06), _on_head(Vector3(-0.22, 0.84, 0.62), 1.15), _on_head(Vector3(-0.58, 0.62, 0.7), 1.15), _on_head(Vector3(-0.9, 0.34, 0.58), 1.13)], 0.18, 0.1, 0.0, 14)
	_lock(h, [_on_head(Vector3(0.12, 0.92, 0.42), 1.04), _on_head(Vector3(0.34, 0.76, 0.74), 1.12), _on_head(Vector3(0.64, 0.5, 0.76), 1.12), _on_head(Vector3(0.93, 0.18, 0.64), 1.13)], 0.23, 0.12, 0.0, 15)
	var gold := ShaderMaterial.new()
	gold.shader = _hair_mat.shader
	gold.set_shader_parameter("shimmer", 0.0)
	var soft := ShaderMaterial.new()
	soft.shader = _flower_mat.shader
	_curl_mats = [gold, soft]
	_curls = h.commit(gold)
	# Flowers across her hair like a crown, and a bow where the braid begins.
	var posy := HairMesh.new()
	for k in 7:
		var x := (k - 3) / 3.0
		var d := Vector3(x * 0.78, 0.92 - 0.1 * x * x, 0.62).normalized()
		posy.add(flower(PETALS[[1, 0, 2, 0, 2, 0, 1][k]]), Transform3D(_facing((d + Vector3(0, 0, 0.35)).normalized(), k * 1.1).scaled_local(Vector3.ONE * HR * lerpf(0.3, 0.22, absf(x))), _on_head(d, 1.2)))
	ribbon_bow(posy, Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), nape + Vector3(0, -0.02, -0.14)), 0.5, PINK)
	_posies = posy.commit(soft)


func _lock(h: HairMesh, pts: Array, wide: float, thick: float, tip: float, id: int) -> void:
	var line := HairMesh.smooth(PackedVector3Array(pts), 0.035)
	var up := PackedVector3Array()
	for i in line.size():
		var t := HairMesh.along(line, i)
		var out := (line[i] - HEAD_MIDDLE).normalized()
		up.append((out - t * out.dot(t)).normalized())
	# Thin at the root, then full; at the tip it ends in a point, or joins the others.
	var full := func(t: float) -> float:
		var k := sqrt(clampf(t / 0.12, 0.05, 1.0)) * lerpf(1.0, tip, smoothstep(0.35, 1.0, t))
		return k * sqrt(maxf(1.0 - pow(t, 6.0), 0.0)) if tip == 0.0 else k
	h.lock(line, up, func(t: float) -> float: return wide * HR * float(full.call(t)) + 0.002, func(t: float) -> float: return thick * HR * float(full.call(t)) + 0.002, 8, id, id * 0.7)


func _put_on_hair() -> void:
	if cat == null or cat.kitten == null or cat.kitten.skeleton == null or _curls == null:
		return
	_head = BoneAttachment3D.new()
	_head.bone_name = "head"
	cat.kitten.skeleton.add_child(_head)
	for m: ArrayMesh in [_curls, _posies]:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		# (They are made in metres, for her as big as she is.)
		mi.scale = Vector3.ONE / (MoveMetrics.KITTEN_SCALE * SIZE)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_head.add_child(mi)
