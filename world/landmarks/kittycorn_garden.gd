@tool
class_name KittycornGarden
extends Node3D
## The garden on the Sky Castle's roof, where Kittycorn lives: a little meadow of flowers
## between columns with lights and two turrets, under a great rainbow that can be seen from
## far away. Stand on the rainbow heart and she turns your cat into a kittycorn, and back
## again (KittycornMagic).
##
## A child of the keep at the height of its top deck: Y = 0 is the deck, +Z is the front
## (where the cats are seen side by side, under the rainbow). The scene holds only the
## kitten ("Cat"); the rest is built here, on a worker thread (see Island.prepare).

const SIZE := 1.4
## Where she sits, where the other cat stands, and the rainbow.
const SEAT := Vector2(-1.2, -0.1)
const HEART := Vector2(1.2, 0.1)
const ARCH := Vector3(0.0, 1.35, -0.7)
const ARCH_R := 6.2
## How far round the columns stand from the front, and the turrets.
const COLUMNS: Array[float] = [1.02, 1.74]
const TURRET := 2.5

const CREAM := Color(1.0, 0.97, 0.94)
const PINK := Color(1.0, 0.68, 0.82)
const LILAC := Color(0.80, 0.70, 1.0)
const MINT := Color(0.62, 0.93, 0.83)
const GOLD := Color(1.0, 0.82, 0.38)
const LEAF := Color(0.44, 0.75, 0.40)
const PETALS: Array[Color] = [Color(1.0, 0.99, 0.96), Color(1.0, 0.46, 0.46), Color(1.0, 0.66, 0.84), Color(0.72, 0.58, 1.0), Color(1.0, 0.82, 0.42), Color(0.55, 0.78, 1.0)]

## Set when a worker thread already built it (see Island.prepare).
var prebuilt := false
var cat: NpcKitten
var player: KittenPlayer
var magic: KittycornMagic

var _hello := 0.0
var _pose_t := 0.0
var _glow := 0.0


func _enter_tree() -> void:
	cat = get_node_or_null("Cat") as NpcKitten
	if cat:
		cat.position = spot(SEAT)
		cat.rotation.y = 0.5
		cat.size = SIZE


func _ready() -> void:
	if not prebuilt:
		build()
	if Engine.is_editor_hint():
		return
	var keep := get_parent() as Landmark
	if keep:
		keep.roof_radius = 3.3
		keep.roof_yaw = atan2(global_basis.z.x, global_basis.z.z) + 0.1
	magic = KittycornMagic.new()
	magic.name = "Magic"
	magic.home = self
	add_child(magic)
	if cat:
		cat.was_petted.connect(func(_p: KittenPlayer) -> void: glow(1.0))


## How high the meadow is (from the middle outwards).
static func lawn(r: float) -> float:
	return 0.62 - 0.10 * smoothstep(0.6, 2.9, r) - 0.62 * smoothstep(2.6, 4.0, r)


static func spot(p: Vector2) -> Vector3:
	return Vector3(p.x, lawn(p.length()), p.y)


## So far round from the front (to the right), so far from the middle.
static func round_at(b: float, r: float) -> Vector3:
	return Vector3(sin(b) * r, lawn(r), cos(b) * r)


# ---------------------------------------------------------------------------
# Kittycorn
# ---------------------------------------------------------------------------

## Her horn lights up.
func glow(amount: float) -> void:
	_glow = maxf(_glow, amount)


func wave_hello(seconds := 2.4) -> void:
	_pose_t = seconds
	if cat:
		cat.pose = Kitten.Anim.WAVE


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or cat == null or cat.kitten == null:
		return
	_glow = move_toward(_glow, 0.0, delta * 0.6)
	cat.kitten.horn_glow = lerpf(cat.kitten.horn_glow, smoothstep(0.0, 1.0, _glow), 1.0 - exp(-delta * 8.0))
	if _pose_t > 0.0:
		_pose_t -= delta
		if _pose_t <= 0.0:
			cat.pose = Kitten.Anim.SIT
	_greet(delta)


## A cat that comes up gets a wave.
func _greet(delta: float) -> void:
	_hello = maxf(0.0, _hello - delta)
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as KittenPlayer
		return
	var p := to_local(player.global_position)
	if Vector2(p.x, p.z).length() > 6.0 or p.y < -1.0 or p.y > 4.0:
		return
	magic.get_ready(player)
	if _hello > 0.0 or player.activity or not player.is_on_floor():
		return
	_hello = 25.0
	wave_hello()
	glow(1.0)
	cat.kitten.meow()
	cat.kitten.set_face(Kitten.Face.HAPPY, 3.0)
	Sfx.play("meow", cat.global_position + Vector3.UP, 1.5, -3.0)
	var tune := create_tween()
	for k in 4:
		tune.tween_interval(0.16)
		tune.tween_callback(func() -> void: Sfx.play("chime", cat.global_position + Vector3.UP * 2.0, [1.0, 1.26, 1.5, 2.0][k], -10.0))


# ---------------------------------------------------------------------------
# Building
# ---------------------------------------------------------------------------

func build() -> void:
	for c in get_children(true):
		if c.has_meta("_gdn_built"):
			remove_child(c)
			c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var paint := ShaderMaterial.new()
	paint.shader = load("res://world/landmarks/soft_paint.gdshader")
	_build_lawn(paint, rng)
	_build_castle(paint)
	_build_flowers(paint, rng)
	_build_rainbow(paint, rng)
	_lamp(Vector3(0.0, 3.1, 1.6), Color(1.0, 0.80, 0.86), 2.2, 7.5)
	_lamp(Vector3(0.0, 2.6, -2.6), Color(0.84, 0.78, 1.0), 1.5, 6.0)


func _show(kit: MeshKit, mat: Material, what: String, shadow := true, reach := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = kit.commit()
	mi.mesh.surface_set_material(0, mat)
	mi.set_meta("_gdn_built", true)
	mi.visibility_range_end = reach
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	return mi


func _kit(shy := true) -> MeshKit:
	var k := MeshKit.new()
	k.jitter = 0.0
	k.shy = shy
	return k


func _body(what: String, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = what
	body.collision_layer = layer
	body.collision_mask = 0
	body.set_meta("_gdn_built", true)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	return body


func _solid(body: StaticBody3D, s: Shape3D, at := Transform3D.IDENTITY) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.transform = at
	body.add_child(cs)


func _build_lawn(paint: Material, rng: RandomNumberGenerator) -> void:
	var mk := _kit(false)
	var segs := 48
	var rows: Array[float] = [0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 2.8, 3.1, 3.4, 3.65, 3.85, 4.0]
	for r in rows.size():
		for i in segs + 1:
			var a := TAU * (i % segs) / segs
			var rr := rows[r]
			var slope := (lawn(rr + 0.02) - lawn(maxf(rr - 0.02, 0.0))) / 0.04
			var n := Vector3(-slope * sin(a), 1.0, -slope * cos(a)).normalized()
			var patch := 0.5 + 0.5 * sin(sin(a) * rr * 2.6 + 1.3) * cos(cos(a) * rr * 3.1)
			var col := Color(0.50, 0.80, 0.42).lerp(Color(0.66, 0.89, 0.48), patch)
			# A rim of pink and white tiles round it.
			if rr > 3.7:
				col = PINK if (i / 2) % 2 == 0 else CREAM
			mk.add_vertex(Vector3(sin(a) * rr, lawn(rr) - (0.06 if r == rows.size() - 1 else 0.0), cos(a) * rr), n, col)
	for r in rows.size() - 1:
		for i in segs:
			var a := r * (segs + 1) + i
			var c := a + segs + 1
			mk.add_tri_idx(a, a + 1, c + 1, Vector3.UP)
			mk.add_tri_idx(a, c + 1, c, Vector3.UP)
	var mi := _show(mk, paint, "Lawn")
	_solid(_body("Ground", Layers.WORLD), mi.mesh.create_trimesh_shape())
	# Grass.
	var grass := _kit()
	for k in 150:
		var b := rng.randf() * TAU
		var r := 3.55 * sqrt(rng.randf())
		var at := round_at(b, r)
		if _open(at, 0.1):
			continue
		var tall := rng.randf_range(0.10, 0.19)
		for j in 3:
			var lean := Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)) * 0.07
			var side := Vector3(cos(j * 2.1 + k), 0.0, sin(j * 2.1 + k)) * 0.026
			var foot := at + side * 1.4 - Vector3.UP * 0.02
			var tip := foot + lean + Vector3.UP * tall
			var col := Color(0.44, 0.77, 0.38).lerp(Color(0.70, 0.92, 0.50), rng.randf())
			for flip: float in [1.0, -1.0]:
				var n := (side.cross(Vector3.UP) * flip + Vector3.UP * 0.05).normalized()
				var v0 := grass.add_vertex(foot - side, n, col.darkened(0.15))
				var v1 := grass.add_vertex(foot + side, n, col.darkened(0.15))
				var v2 := grass.add_vertex(tip, n, col.lightened(0.1))
				grass.add_tri_idx(v0, v1, v2, n)
	_show(grass, paint, "Grass", false, 45.0)
	_build_heart(paint)


## True where the cats walk and stand (no flowers there).
func _open(at: Vector3, more := 0.0) -> bool:
	var p := Vector2(at.x, at.z)
	if p.distance_to(HEART) < 0.95 + more or p.distance_to(SEAT) < 0.8 + more:
		return true
	if absf(p.x) < 1.6 and absf(p.y) < 0.75:
		return true
	# The way in from the deck.
	var b := atan2(p.x, p.y)
	return p.length() > 0.5 and b > 0.22 - more * 0.3 and b < 0.94 + more * 0.3


## The rainbow heart to stand on: like the one on her forehead.
func _build_heart(paint: Material) -> void:
	var mk := _kit(false)
	var at := spot(HEART)
	var rim := PackedVector2Array()
	for i in 48:
		var t := TAU * i / 48.0
		rim.append(Vector2(0.80 * pow(sin(t), 3.0), -(0.65 * cos(t) - 0.25 * cos(2.0 * t) - 0.10 * cos(3.0 * t) - 0.05 * cos(4.0 * t)) - 0.06) * 0.98)
	# (How big, how high, and which colour.)
	var rows: Array[Vector3] = [Vector3(1.10, -0.06, 0), Vector3(1.10, 0.03, 0), Vector3(1.06, 0.07, 0), Vector3(0.98, 0.085, 0), Vector3(0.98, 0.085, 1), Vector3(0.82, 0.09, 1), Vector3(0.82, 0.09, 2),
		Vector3(0.66, 0.095, 2), Vector3(0.66, 0.095, 3), Vector3(0.50, 0.1, 3), Vector3(0.50, 0.1, 4), Vector3(0.34, 0.1, 4), Vector3(0.34, 0.1, 5), Vector3(0.0, 0.1, 5)]
	var cols: Array[Color] = [Color(1.0, 0.98, 0.95), Color(1.0, 0.46, 0.58), Color(1.0, 0.72, 0.36), Color(1.0, 0.92, 0.45), Color(0.48, 0.88, 0.58), Color(0.50, 0.72, 1.0)]
	for r in rows.size():
		for i in rim.size() + 1:
			var p := rim[i % rim.size()]
			var d := (rim[(i + 1) % rim.size()] - rim[posmod(i - 1, rim.size())]).orthogonal().normalized()
			if d.dot(p) < 0.0:
				d = -d
			var n := Vector3(d.x, 0.4, d.y).normalized() if r < 2 else (Vector3(d.x * 0.7, 1.0, d.y * 0.7).normalized() if r == 2 else Vector3.UP)
			mk.add_vertex(at + Vector3(p.x * rows[r].x, rows[r].y, p.y * rows[r].x), n, Color(cols[int(rows[r].z)], 0.72))
	var w := rim.size() + 1
	for r in rows.size() - 1:
		for i in rim.size():
			var a := r * w + i
			mk.add_tri_idx(a, a + 1, a + w + 1, mk.normals[a] + mk.normals[a + w])
			mk.add_tri_idx(a, a + w + 1, a + w, mk.normals[a] + mk.normals[a + w])
	_show(mk, paint, "Heart", false)
	var step := MeshKit.low_step(Vector2(1.2, 1.2), 0.1, true)
	step.position = at
	step.set_meta("_gdn_built", true)
	add_child(step, false, Node.INTERNAL_MODE_BACK)


func _build_castle(paint: Material) -> void:
	var mk := _kit()
	var soft := _body("Columns", Layers.PLATFORM)
	var high := _body("Roofs", Layers.HIGH)
	var tops: Array[Vector3] = []
	for side: float in [1.0, -1.0]:
		for b in COLUMNS:
			tops.append(_column(mk, soft, round_at(b * side, 3.45), PINK if b == COLUMNS[0] else LILAC))
		_turret(mk, soft, high, round_at(TURRET * side, 3.2), 4.0 if side > 0.0 else 3.4, LILAC if side > 0.0 else PINK)
	# Lights and leaves from one to the next, all the way round the back.
	var posts: Array[Vector3] = [tops[0], tops[1], round_at(TURRET, 3.2) + Vector3(0, 2.72, 0), round_at(-TURRET, 3.2) + Vector3(0, 2.72, 0), tops[3], tops[2]]
	for k in posts.size() - 1:
		_garland(mk, posts[k], posts[k + 1], k)
	_show(mk, paint, "Castle")


## A slim column with a ribbon wound round it and a little golden horn. Returns where garlands hang.
func _column(mk: MeshKit, soft: StaticBody3D, at: Vector3, col: Color) -> Vector3:
	var up := func(y: float) -> Transform3D: return Transform3D(Basis.IDENTITY, at + Vector3.UP * y)
	mk.cylinder(up.call(-0.2), 0.30, 0.25, 0.34, 16, CREAM, true)
	mk.ball(Transform3D(Basis.from_scale(Vector3(0.24, 0.07, 0.24)), at + Vector3.UP * 0.17), GOLD, 6, 16)
	mk.cylinder(up.call(0.15), 0.15, 0.125, 2.5, 14, CREAM, true, 4)
	var ribbon := PackedVector3Array()
	for i in 49:
		var t := i / 48.0
		var a := t * TAU * 3.0
		ribbon.append(at + Vector3(cos(a) * lerpf(0.155, 0.13, t), 0.24 + 2.32 * t, sin(a) * lerpf(0.155, 0.13, t)))
	mk.tube(ribbon, 0.042, col, 7)
	mk.ball(Transform3D(Basis.from_scale(Vector3(0.21, 0.07, 0.21)), at + Vector3.UP * 2.66), GOLD, 6, 16)
	mk.ball(Transform3D(Basis.from_scale(Vector3(0.25, 0.10, 0.25)), at + Vector3.UP * 2.76), CREAM, 6, 16)
	_horn(mk, at + Vector3.UP * 2.8, 0.19, 0.95, col)
	var c := CylinderShape3D.new()
	c.radius = 0.24
	c.height = 3.0
	_solid(soft, c, up.call(1.4))
	return at + Vector3.UP * 2.72


## A tower with a wound roof. `tall` to the edge of the roof.
func _turret(mk: MeshKit, soft: StaticBody3D, high: StaticBody3D, at: Vector3, tall: float, col: Color) -> void:
	var up := func(y: float) -> Transform3D: return Transform3D(Basis.IDENTITY, at + Vector3.UP * y)
	mk.cylinder(up.call(-0.3), 0.72, 0.62, 0.5, 20, CREAM, true)
	mk.cylinder(up.call(0.1), 0.52, 0.50, tall - 0.1, 20, CREAM, true, 4)
	for y: float in [0.2, 1.6, 2.72]:
		mk.ball(Transform3D(Basis.from_scale(Vector3(0.58, 0.07, 0.58)), at + Vector3.UP * y), GOLD if y != 1.6 else col, 6, 20)
	# A heart-shaped window with light in it, to the front.
	var out := Vector3(-at.x * 0.35, 0.0, 1.0).normalized()
	var b := MeshKit.facing(out)
	for s: float in [-1.0, 1.0]:
		mk.ball(Transform3D(b * Basis(Vector3.BACK, -s * 0.62) * Basis.from_scale(Vector3(0.125, 0.235, 0.06)), at + out * 0.485 + b.x * s * 0.088 + Vector3.UP * 2.2), Color(1.0, 0.86, 0.58, 0.0), 7, 14)
	mk.ball(Transform3D(Basis.from_scale(Vector3(0.72, 0.13, 0.72)), at + Vector3.UP * tall), CREAM, 7, 20)
	for k in 9:
		var a := TAU * k / 9.0
		mk.ball(Transform3D(Basis.from_scale(Vector3(0.075, 0.075, 0.075)), at + Vector3(cos(a) * 0.70, tall - 0.04, sin(a) * 0.70)), Color(1.0, 0.9, 0.62, 0.1), 5, 8)
	_horn(mk, at + Vector3.UP * (tall + 0.04), 0.66, 2.1, col)
	var c := CylinderShape3D.new()
	c.radius = 0.6
	c.height = tall + 0.4
	_solid(soft, c, up.call(tall * 0.5))
	_solid(high, Landmark.rounds(PackedVector2Array([Vector2(-0.12, 0.6), Vector2(0.0, 0.74), Vector2(0.8, 0.46), Vector2(2.2, 0.05)]), at + Vector3.UP * tall, 12))


## One fat coil wound round and round, thinner and thinner, with a golden ball on it.
func _horn(mk: MeshKit, at: Vector3, r: float, h: float, col: Color) -> void:
	var base := mk.verts.size()
	var rings := 30
	var segs := 18
	for i in rings + 1:
		var t := float(i) / rings
		for j in segs + 1:
			var a := TAU * (j % segs) / segs
			var wind := fposmod(pow(t, 0.9) * 4.4 - float(j % segs) / segs, 1.0)
			var bulge := sqrt(maxf(sin(wind * PI), 0.0))
			var rr := r * (1.0 - 0.9 * pow(t, 1.1)) * (0.80 + 0.26 * bulge)
			var out := Vector3(cos(a), 0.0, sin(a))
			mk.add_vertex(at + out * rr + Vector3.UP * h * t, (out + Vector3.UP * (r / h + (0.5 - wind) * 0.5)).normalized(), col.lerp(Color.WHITE, 0.45 * (1.0 - bulge) + 0.25 * t))
	for i in rings:
		for j in segs:
			var a := base + i * (segs + 1) + j
			var b := a + segs + 1
			var n := mk.normals[a] + mk.normals[b + 1]
			mk.add_tri_idx(a, a + 1, b + 1, n)
			mk.add_tri_idx(a, b + 1, b, n)
	mk.ball(Transform3D(Basis.from_scale(Vector3.ONE * (0.05 + r * 0.14)), at + Vector3.UP * (h + r * 0.08)), GOLD, 7, 12)


func _garland(mk: MeshKit, from: Vector3, to: Vector3, id: int) -> void:
	var line := PackedVector3Array()
	var count := 25
	var dip := 0.10 * from.distance_to(to) + 0.1
	for i in count:
		var t := float(i) / (count - 1)
		line.append(from.lerp(to, t) + Vector3.DOWN * dip * 4.0 * t * (1.0 - t))
	mk.tube(line, 0.034, LEAF, 6)
	var lights: Array[Color] = [Color(1.0, 0.72, 0.85), Color(1.0, 0.92, 0.6), Color(0.78, 0.8, 1.0), Color(0.72, 1.0, 0.85)]
	for i in range(1, count - 1):
		var out := Vector3(line[i].x, 0.0, line[i].z).normalized() * (-1.0 if i % 2 == 0 else 1.0)
		if i % 4 == 2:
			mk.ball(Transform3D(Basis.from_scale(Vector3(0.07, 0.085, 0.07)), line[i] + Vector3.DOWN * 0.12), Color(lights[(i / 4 + id) % 4], 0.0), 6, 9)
		elif i % 4 == 0:
			for s: float in [-1.0, 1.0]:
				mk.add(bloom(PETALS[(i / 4 + id * 2) % PETALS.size()], 5, 3, 6), Transform3D(MeshKit.facing((Vector3(line[i].x, 0.0, line[i].z).normalized() * s + Vector3.DOWN * 0.1).normalized(), i).scaled_local(Vector3.ONE * 0.125), line[i] + Vector3(line[i].x, 0.0, line[i].z).normalized() * s * 0.04))
		else:
			mk.ball(Transform3D(MeshKit.facing((out + Vector3.DOWN * 0.6).normalized()) * Basis.from_scale(Vector3(0.05, 0.02, 0.11)), line[i] + out * 0.06 + Vector3.DOWN * 0.03), LEAF.lightened(0.12 * (i % 3)), 3, 6)


## A flower of radius 1 that faces +Z.
static func bloom(col: Color, petals: int, rings := 3, segs := 6, heart := Color(1.0, 0.80, 0.28)) -> MeshKit:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	for k in petals:
		var b := Basis(Vector3.BACK, TAU * k / petals) * Basis(Vector3.UP, -0.30)
		mk.ball(Transform3D(b * Basis.from_scale(Vector3(0.46, 2.1 / petals, 0.13)), b * Vector3(0.56, 0.0, 0.0)), col, rings, segs)
	mk.ball(Transform3D(Basis.from_scale(Vector3(0.28, 0.28, 0.19)), Vector3(0, 0, 0.1)), heart, rings, segs + 2)
	return mk


func _build_flowers(paint: Material, rng: RandomNumberGenerator) -> void:
	var mk := _kit()
	var daisy := bloom(PETALS[0], 9)
	var kinds: Array[MeshKit] = [daisy, bloom(PETALS[1], 5, 4, 8, Color(0.35, 0.22, 0.30)), bloom(PETALS[2], 5), daisy, bloom(PETALS[5], 5), bloom(PETALS[4], 6, 3, 6, Color(1.0, 0.62, 0.28))]
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < 92 and tries < 2000:
		tries += 1
		var b := rng.randf() * TAU
		var r := lerpf(0.9, 3.72, sqrt(rng.randf()))
		var at := round_at(b, r)
		if _open(at, 0.12):
			continue
		# (Low ones in front, so that they never hide the cats.)
		var front := smoothstep(-0.4, 1.2, at.z)
		var close := false
		for q in placed:
			close = close or q.distance_to(at) < 0.27
		for s: float in [1.0, -1.0]:
			for c: float in [COLUMNS[0], COLUMNS[1]]:
				close = close or round_at(c * s, 3.45).distance_to(at) < 0.36
			close = close or round_at(TURRET * s, 3.2).distance_to(at) < 0.8
		if close:
			continue
		placed.append(at)
		var k := placed.size()
		if k % 4 == 0 and front < 0.5:
			_lavender(mk, at, rng)
			continue
		var h := rng.randf_range(0.20, 0.34) if front > 0.5 else rng.randf_range(0.26, 0.56)
		var size := rng.randf_range(0.115, 0.185)
		var lean := Vector3(rng.randf_range(-0.06, 0.06), 0.0, rng.randf_range(-0.06, 0.06))
		mk.tube(PackedVector3Array([at + Vector3.DOWN * 0.04, at + lean * 0.4 + Vector3.UP * h * 0.5, at + lean + Vector3.UP * h]), 0.014, LEAF, 5)
		for s: float in [-1.0, 1.0]:
			var d := Vector3(cos(k + s), 0.55, sin(k + s)).normalized()
			mk.ball(Transform3D(MeshKit.facing(d) * Basis.from_scale(Vector3(0.035, 0.012, 0.10)), at + d * 0.08 + Vector3.UP * h * (0.2 + 0.1 * s)), LEAF.lightened(0.1), 3, 6)
		mk.add(kinds[(k * 5 + rng.randi() % 2) % kinds.size()], Transform3D(MeshKit.facing(Vector3(rng.randf_range(-0.35, 0.35), 0.75, rng.randf_range(0.2, 0.8)).normalized(), rng.randf() * TAU).scaled_local(Vector3.ONE * size), at + lean + Vector3.UP * h))
	_show(mk, paint, "Flowers", false, 60.0)


func _lavender(mk: MeshKit, at: Vector3, rng: RandomNumberGenerator) -> void:
	for j in 3:
		var foot := at + Vector3(cos(j * 2.1), 0.0, sin(j * 2.1)) * 0.07
		var h := rng.randf_range(0.5, 0.82)
		var lean := Vector3(cos(j * 2.1), 0.0, sin(j * 2.1)) * 0.08
		mk.tube(PackedVector3Array([foot + Vector3.DOWN * 0.04, foot + lean * 0.4 + Vector3.UP * h * 0.5, foot + lean + Vector3.UP * h]), 0.013, LEAF, 5)
		for i in 7:
			var t := i / 6.0
			var p := foot + lean * lerpf(0.4, 1.0, t) + Vector3.UP * h * lerpf(0.5, 1.02, t)
			var fat := lerpf(0.062, 0.026, t)
			mk.ball(Transform3D(Basis.from_scale(Vector3(fat, 0.038, fat)), p), Color(0.62, 0.46, 0.96).lerp(Color(0.80, 0.68, 1.0), fposmod(t * 3.0, 1.0)), 3, 7)


func _build_rainbow(paint: Material, rng: RandomNumberGenerator) -> void:
	var mk := _kit(false)
	var cols: Array[Color] = [Color(0.76, 0.60, 1.0), Color(0.52, 0.70, 1.0), Color(0.48, 0.88, 0.90), Color(0.58, 0.92, 0.60), Color(1.0, 0.93, 0.50), Color(1.0, 0.74, 0.46), Color(1.0, 0.56, 0.68)]
	var high := _body("Rainbow", Layers.HIGH)
	var segs := 60
	for k in cols.size():
		var r := ARCH_R + k * 0.185
		var line := PackedVector3Array()
		for i in segs + 1:
			var a := PI * i / segs
			line.append(ARCH + Vector3(cos(a) * r, sin(a) * r, 0.0))
		var from := mk.verts.size()
		mk.tube(line, 0.118, Color(cols[k], 0.55), 10)
		for i in segs + 1:
			mk.pivot(from + i * 11, line[i], 0.12)
	for i in 14:
		var a0 := PI * i / 14.0
		var a1 := PI * (i + 1) / 14.0
		var pts := PackedVector3Array()
		for a: float in [a0, a1]:
			for r: float in [ARCH_R - 0.12, ARCH_R + 1.23]:
				for z: float in [-0.12, 0.12]:
					pts.append(ARCH + Vector3(cos(a) * r, sin(a) * r, z))
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		_solid(high, hull)
	_show(mk, paint, "RainbowArch", false)
	# It ends in clouds.
	var puffs := _kit()
	for s: float in [-1.0, 1.0]:
		var mid := ARCH + Vector3(s * (ARCH_R + 0.55), -0.1, 0.0)
		var lumps: Array[Vector4] = [Vector4(0, 0, 0, 0.86), Vector4(0.75, -0.12, 0.1, 0.62), Vector4(-0.72, -0.15, 0.12, 0.6), Vector4(0.25, 0.05, 0.62, 0.6), Vector4(-0.3, 0.1, -0.6, 0.62),
			Vector4(1.2, -0.26, -0.05, 0.4), Vector4(-1.1, -0.28, 0.0, 0.4), Vector4(0.6, 0.1, -0.5, 0.5)]
		for l in lumps:
			puffs.ball(Transform3D(Basis.from_scale(Vector3(l.w, l.w * 0.78, l.w)), mid + Vector3(l.x * s, l.y, l.z)), Color(1.0, 0.97, 1.0).lerp(PINK, 0.22 * rng.randf()), 9, 16)
		_solid(high, Landmark.blob(mid, 1.15, 0.6))
	_show(puffs, paint, "Clouds", false)
	_build_sparkles()


func _build_sparkles() -> void:
	var along := PackedVector3Array()
	for i in 90:
		var a := PI * i / 89.0
		var r := ARCH_R + 0.55 + 0.7 * sin(i * 7.3)
		along.append(ARCH + Vector3(cos(a) * r, sin(a) * r, 0.4 * sin(i * 3.1)))
	_twinkle("ArchSparkles", 46, 0.26, along)
	var low := PackedVector3Array()
	for i in 60:
		var at := round_at(i * 2.4, 3.6 * sqrt(i / 60.0))
		low.append(at + Vector3.UP * (0.3 + 1.6 * fposmod(i * 0.37, 1.0)))
	_twinkle("GardenSparkles", 26, 0.12, low)
	# Little lights that rise from the heart, to show where to stand.
	var ring := PackedVector3Array()
	for i in 32:
		ring.append(spot(HEART) + Vector3(cos(i * 2.4) * 0.75, 0.15, sin(i * 2.4) * 0.65))
	var up := _twinkle("HeartSparkles", 20, 0.14, ring)
	up.gravity = Vector3(0, 0.7, 0)
	up.lifetime = 1.8


func _twinkle(what: String, amount: int, size: float, points: PackedVector3Array) -> CPUParticles3D:
	var sp := CPUParticles3D.new()
	sp.name = what
	sp.amount = amount
	sp.lifetime = 2.6
	sp.preprocess = 2.6
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	sp.emission_points = points
	sp.gravity = Vector3(0, 0.05, 0)
	sp.spread = 180.0
	sp.initial_velocity_min = 0.02
	sp.initial_velocity_max = 0.12
	sp.scale_amount_min = 0.45
	sp.scale_amount_max = 1.3
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.0))
	swell.add_point(Vector2(0.35, 1.0))
	swell.add_point(Vector2(1.0, 0.0))
	sp.scale_amount_curve = swell
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * size
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.0, 0.97, 0.86)
	FxMat.sprite(qm, sm, "sparkle")
	sp.mesh = qm
	sp.visibility_range_end = 90.0
	sp.set_meta("_gdn_built", true)
	add_child(sp, false, Node.INTERNAL_MODE_BACK)
	return sp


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
	l.set_meta("_gdn_built", true)
	add_child(l, false, Node.INTERNAL_MODE_BACK)
