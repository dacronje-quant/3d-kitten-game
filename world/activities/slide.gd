@tool
class_name Slide
extends Node3D
## A playground slide: steps up to a little tower, then a curly chute down.
## Walking into the chute's mouth starts the ride (no tap needed): she whooshes
## down the curve, faster on the steep bits, and flies off the end.
##
## With `tower = false` and `points` set, it is just a chute along any path
## (a water slide down a sandcastle, a sledge run down a mountain).

@export var deck_height := 3.4:
	set(v):
		deck_height = v
		_queue()
## Fraction of a full turn the chute spirals round (0 = straight).
@export_range(0.0, 1.0) var turn := 0.5:
	set(v):
		turn = v
		_queue()
@export var spiral_radius := 2.3:
	set(v):
		spiral_radius = v
		_queue()
@export var tower := true:
	set(v):
		tower = v
		_queue()
## Custom chute path (local points, top first). Empty = the tower's spiral.
@export var points: PackedVector3Array = PackedVector3Array():
	set(v):
		points = v
		_queue()
@export var chute_radius := 0.62
@export var chute_color := Color(1.0, 0.78, 0.25)
@export var chute_color_2 := Color(1.0, 0.6, 0.3)
@export var tower_color := Color(0.42, 0.64, 0.96)
@export var roof_color := Color(0.95, 0.42, 0.48)
@export var supports := true
## A zip line instead of a chute: a rope she hangs from and whizzes down.
@export var zipline := false
@export var auto_grab := false
@export var grab_radius := 0.55
@export var gravity := 22.0
@export var friction := 1.2
@export var launch_boost := 1.8

## How far each step of the tower reaches out, and the level ground their foot needs.
const STEP_RUN := 0.62
const GROUND_RADIUS := 1.6

var path: PackedVector3Array = PackedVector3Array()
var _lengths: PackedFloat32Array = PackedFloat32Array()
var _ride: SlideRide
var _pending := false


func _ready() -> void:
	_build()


func _queue() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		_build()).call_deferred()


func total_length() -> float:
	return _lengths[_lengths.size() - 1] if _lengths.size() > 0 else 0.0


## Local point and tangent at distance `s` along the chute.
func sample(s: float) -> Array:
	var n := path.size()
	if n < 2:
		return [Vector3.ZERO, Vector3.FORWARD]
	s = clampf(s, 0.0, total_length())
	var lo := 0
	var hi := n - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if _lengths[mid] <= s:
			lo = mid
		else:
			hi = mid
	var seg := maxf(_lengths[hi] - _lengths[lo], 0.0001)
	var t := (s - _lengths[lo]) / seg
	return [path[lo].lerp(path[hi], t), (path[hi] - path[lo]).normalized()]


## The way down, also before it is built.
func whole_path() -> PackedVector3Array:
	return path if not path.is_empty() else _make_path()


func _make_path() -> PackedVector3Array:
	if not points.is_empty() or not tower:
		return _smooth(points)
	var h := deck_height
	var out := PackedVector3Array()
	var start := Vector3(1.25, h - 0.06, 0)
	var lead := 0.8
	var r := spiral_radius
	var sweep := TAU * turn
	var c := start + Vector3(lead, 0, r)
	var spiral_len := sweep * r
	var run := 1.8
	var total := lead + spiral_len + run
	var end_y := 0.32
	var steps := int(total / 0.22)
	for i in steps + 1:
		var d := total * float(i) / steps
		var p: Vector3
		var dir := Vector3.RIGHT
		if d <= lead:
			p = start + Vector3(d, 0, 0)
		elif d <= lead + spiral_len:
			var phi := (d - lead) / r
			p = c + Vector3(sin(phi) * r, 0, -cos(phi) * r)
		else:
			var phi_end := sweep
			var e := c + Vector3(sin(phi_end) * r, 0, -cos(phi_end) * r)
			var tdir := Vector3(cos(phi_end), 0, sin(phi_end))
			p = e + tdir * (d - lead - spiral_len)
		# Height: gentle start, steep middle, flattening run-out.
		var u := d / total
		var drop := smoothstep(0.0, 1.0, clampf((u - 0.02) / 0.85, 0.0, 1.0))
		p.y = lerpf(start.y, end_y, drop)
		out.append(p)
	return out


func _smooth(pts: PackedVector3Array) -> PackedVector3Array:
	# Catmull-Rom through the given points, resampled every ~0.22 m.
	var out := PackedVector3Array()
	if pts.size() < 2:
		return pts
	for i in pts.size() - 1:
		var p0 := pts[maxi(i - 1, 0)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(i + 2, pts.size() - 1)]
		var n := maxi(2, int(p1.distance_to(p2) / 0.22))
		for k in n:
			var t := float(k) / n
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(pts[pts.size() - 1])
	return out


func _build() -> void:
	for c in get_children(true):
		if c.has_meta("_slide_built"):
			remove_child(c)
			c.queue_free()
	path = _make_path()
	_lengths = PackedFloat32Array()
	var acc := 0.0
	for i in path.size():
		if i > 0:
			acc += path[i].distance_to(path[i - 1])
		_lengths.append(acc)
	if path.size() < 2:
		return
	var mk := MeshKit.new()
	mk.jitter = 0.03
	var chute := MeshKit.new()
	chute.jitter = 0.02
	if zipline:
		_build_rope(mk)
	else:
		_build_chute(chute)
	# (Each a mesh of its own, so that only what the camera touches gives way: see CamFade.)
	var steps := MeshKit.new()
	steps.jitter = 0.03
	var posts := MeshKit.new()
	posts.jitter = 0.03
	if tower:
		_build_tower(mk, steps)
	if supports and not zipline:
		posts.shy = true
		_build_supports(posts)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.PLATFORM
	body.collision_mask = 0
	body.set_meta("_slide_built", true)
	var chute_mesh := chute.commit()
	if not zipline:
		var cs := CollisionShape3D.new()
		cs.shape = chute_mesh.create_trimesh_shape()
		body.add_child(cs)
	if tower:
		_tower_collision(body)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	for m: ArrayMesh in [mk.commit(), steps.commit(), posts.commit(), chute_mesh]:
		if m.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.set_meta("_slide_built", true)
		add_child(mi, false, Node.INTERNAL_MODE_BACK)
	_ride = SlideRide.new()
	if zipline:
		_ride.icon = Interactable.Icon.SLIDE
		_ride.auto_start = auto_grab
	_ride.slide = self
	_ride.name = "Ride"
	var first := sample(0.35)
	_ride.position = first[0] + (Vector3.DOWN * 2.0 if zipline else Vector3.ZERO)
	_ride.zone_radius = grab_radius if (zipline and grab_radius > 0.55) else 0.55
	_ride.zone_height = 2.0 if (zipline and auto_grab) else 1.4
	_ride.set_meta("_slide_built", true)
	add_child(_ride, false, Node.INTERNAL_MODE_BACK)


func _build_chute(mk: MeshKit) -> void:
	var r := chute_radius
	var ring := 11
	var n := path.size()
	var inner_base := mk.verts.size()
	var frames: Array = []
	for i in n:
		var t := (path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := t.cross(Vector3.UP).normalized()
		if side == Vector3.ZERO:
			side = Vector3.RIGHT
		var up := side.cross(t).normalized()
		frames.append([t, side, up])
	for pass_i in 2:
		var rr := r if pass_i == 0 else r + 0.09
		var base := mk.verts.size()
		for i in n:
			var f: Array = frames[i]
			var side: Vector3 = f[1]
			var up: Vector3 = f[2]
			var stripe := chute_color if (i / 6) % 2 == 0 else chute_color_2
			for k in ring:
				var phi := lerpf(-PI * 0.5 - 0.3, PI * 0.5 + 0.3, float(k) / (ring - 1))
				var off := side * sin(phi) * rr - up * cos(phi) * rr
				var p := path[i] + up * r + off
				var nrm := -off.normalized() if pass_i == 0 else off.normalized()
				mk.add_vertex(p, nrm, stripe if pass_i == 0 else stripe.darkened(0.12))
			mk.pivot(base + i * ring, path[i] + up * r * 0.4, r)
		for i in n - 1:
			for k in ring - 1:
				var a := base + i * ring + k
				var b := a + 1
				var c := a + ring
				var d := c + 1
				var nrm := mk.normals[a]
				mk.add_tri_idx(a, b, d, nrm)
				mk.add_tri_idx(a, d, c, nrm)
	# Rims joining the inner and outer surfaces.
	var outer_base := inner_base + n * ring
	for edge: int in [0, ring - 1]:
		for i in n - 1:
			var a: int = inner_base + i * ring + edge
			var b: int = inner_base + (i + 1) * ring + edge
			var c: int = outer_base + (i + 1) * ring + edge
			var d: int = outer_base + i * ring + edge
			var f: Array = frames[i]
			var nrm: Vector3 = f[2]
			var rim := mk.verts.size()
			mk.quad(mk.verts[a], mk.verts[b], mk.verts[c], mk.verts[d], chute_color.lightened(0.2), nrm)
			mk.pivot_like(rim, [a, b, c, d])


func _build_supports(mk: MeshKit) -> void:
	var step := 2.4
	var s := 1.6
	var total := total_length()
	while s < total - 0.8:
		var smp := sample(s)
		var p: Vector3 = smp[0]
		if p.y > 0.7:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(p.x, minf(0.0, p.y - 6.0), p.z)), 0.1, 0.1, p.y - minf(0.0, p.y - 6.0) - 0.05, 6, tower_color.darkened(0.1))
		s += step


func _build_tower(mk: MeshKit, steps: MeshKit) -> void:
	var h := deck_height
	var wood := Color(0.92, 0.74, 0.5)
	var hw := 1.25
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(sx * hw, (h + 2.3) * 0.5, sz * hw)), Vector3(0.22, h + 2.3, 0.22), tower_color)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.1, 0)), Vector3(hw * 2 + 0.2, 0.2, hw * 2 + 0.2), wood.darkened(0.15), wood)
	# Railings on the two closed sides.
	for sz: float in [-1.0, 1.0]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, h + 0.85, sz * hw)), Vector3(hw * 2, 0.12, 0.12), tower_color.lightened(0.15))
		for k in 5:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(-hw + hw * 2 * (k + 0.5) / 5, h + 0.42, sz * hw)), Vector3(0.08, 0.85, 0.08), Color(1, 1, 1))
	# Pointy roof.
	var top := Vector3(0, h + 3.3, 0)
	var o := hw + 0.35
	var y := h + 2.3
	var corners := [Vector3(-o, y, -o), Vector3(o, y, -o), Vector3(o, y, o), Vector3(-o, y, o)]
	for k in 4:
		var a: Vector3 = corners[k]
		var b: Vector3 = corners[(k + 1) % 4]
		var mid := (a + b) * 0.5
		var col := roof_color if k % 2 == 0 else roof_color.lightened(0.2)
		mk.tri(a, b, top, col, (mid - Vector3(0, y, 0)).normalized() + Vector3.UP * 0.5)
		mk.tri(a, top, b, col.darkened(0.3), Vector3.DOWN)
	mk.sphere(Transform3D(Basis.IDENTITY, top + Vector3.UP * 0.12), 0.18, Color(1.0, 0.85, 0.35), 4, 8)
	# Steps down the -X side (a ramp underneath makes them easy to walk up).
	var n := _step_count()
	var rise := h / n
	var run := STEP_RUN
	for k in n:
		# (The last step stands a little proud of the grass, not level with it.)
		var top_y := maxf(h - (k + 1) * rise, 0.05)
		var x0 := -hw - k * run
		var col := wood if k % 2 == 0 else wood.darkened(0.06)
		steps.box(Transform3D(Basis.IDENTITY, Vector3(x0 - run * 0.5, top_y - 0.09, 0)), Vector3(run + 0.02, 0.18, 1.3), wood.darkened(0.2), col)
	var foot := Vector3(-hw - n * run, 0.0, 0)
	var head := Vector3(-hw, h, 0)
	for sz: float in [-0.7, 0.7]:
		var a := foot + Vector3(0, 0.1, sz)
		var b := head + Vector3(0, 0.1, sz)
		var dir := b - a
		var x := dir.normalized()
		var bx := Basis(x, Vector3.BACK.cross(x), Vector3.BACK)
		steps.box(Transform3D(bx, (a + b) * 0.5), Vector3(dir.length(), 0.3, 0.1), tower_color)
		steps.box(Transform3D(bx, (a + b) * 0.5 + Vector3.UP * 0.85), Vector3(dir.length(), 0.1, 0.1), tower_color.lightened(0.15))


func _step_count() -> int:
	return int(ceil(deck_height / 0.42))


## Where the steps come down to the ground (in its own space), or ZERO without a tower.
## The ground has to be level there (see IslandTerrain.make_level).
func steps_foot() -> Vector3:
	return Vector3(-1.25 - _step_count() * STEP_RUN, 0, 0) if tower else Vector3.ZERO


func _tower_collision(body: StaticBody3D) -> void:
	var h := deck_height
	var hw := 1.25
	var add := func(size: Vector3, xf: Transform3D) -> void:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		cs.shape = b
		cs.transform = xf
		body.add_child(cs)
	add.call(Vector3(hw * 2 + 0.2, 0.2, hw * 2 + 0.2), Transform3D(Basis.IDENTITY, Vector3(0, h - 0.1, 0)))
	for sz: float in [-1.0, 1.0]:
		add.call(Vector3(hw * 2, 1.0, 0.15), Transform3D(Basis.IDENTITY, Vector3(0, h + 0.5, sz * hw)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			add.call(Vector3(0.22, h + 2.3, 0.22), Transform3D(Basis.IDENTITY, Vector3(sx * hw, (h + 2.3) * 0.5, sz * hw)))
	# The stair ramp.
	var n := _step_count()
	var run := STEP_RUN
	var foot := Vector3(-hw - n * run, 0.0, 0)
	var head := Vector3(-hw + 0.1, h, 0)
	var dir := head - foot
	var ang := atan2(dir.y, -dir.x)
	var bx := Basis(Vector3.BACK, -ang)
	var center := (foot + head) * 0.5 + bx * Vector3(0, -0.15, 0)
	add.call(Vector3(dir.length(), 0.3, 1.3), Transform3D(bx, center))


## The chute ride itself.
func ride_step(p: KittenPlayer, state: Dictionary, delta: float) -> bool:
	var s: float = state.s
	var v: float = state.v
	var smp := sample(s)
	var t: Vector3 = smp[1]
	var tg := global_transform.basis * t
	v += (gravity * -tg.y - friction) * delta
	v = clampf(v, 2.8, 17.0)
	s += v * delta
	state.s = s
	state.v = v
	var total := total_length()
	var here := sample(s)
	var tw: Vector3 = global_transform.basis * (here[1] as Vector3)
	p.global_position = global_transform * (here[0] as Vector3) + (Vector3.DOWN * 1.15 if zipline else Vector3.UP * 0.04)
	var hz := Vector3(tw.x, 0, tw.z)
	if hz.length() > 0.05:
		p.set_facing(atan2(hz.x, hz.z))
	p.kitten.anim = Kitten.Anim.JUMP if zipline else Kitten.Anim.SIT
	p.kitten.rotation.x = 0.0 if zipline else clampf(asin(clampf(-tw.y, -1.0, 1.0)) * 0.8, -0.6, 0.6)
	if s >= total - 0.01:
		p.end_activity(tw * v + Vector3.UP * launch_boost)
		Sfx.play("pop", p.global_position, 0.7)
		return false
	return true


func _build_rope(mk: MeshKit) -> void:
	var rope := Color(0.85, 0.75, 0.5)
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		mk.cylinder(Transform3D(BuiltLandmark.basis_y(b - a), a), 0.04, 0.04, a.distance_to(b), 4, rope, false)
	for end in [path[0], path[path.size() - 1]]:
		var e: Vector3 = end
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(e.x, minf(e.y - 8.0, -1.0), e.z)), 0.18, 0.15, e.y + 0.6 - minf(e.y - 8.0, -1.0), 8, tower_color)
		mk.sphere(Transform3D(Basis.IDENTITY, e + Vector3.UP * 0.7), 0.25, roof_color, 4, 8)
