@tool
class_name GiantOak
extends Landmark
## Home Meadow's landmark: an enormous friendly oak. Its ClimbPath spirals up the
## trunk to a treehouse deck under the canopy, where the treasure chest waits.

@export var trunk_radius := 2.3:
	set(v):
		trunk_radius = v
		_queue_build()
@export var top_radius := 1.35:
	set(v):
		top_radius = v
		_queue_build()
@export var root_flare := 1.7:
	set(v):
		root_flare = v
		_queue_build()
@export var canopy_size := 1.0:
	set(v):
		canopy_size = v
		_queue_build()
@export var seed := 3:
	set(v):
		seed = v
		_queue_build()

const BARK := Color(0.47, 0.33, 0.24)
const BARK_DARK := Color(0.36, 0.25, 0.19)
const LEAVES: Array[Color] = [Color(0.34, 0.62, 0.27), Color(0.42, 0.7, 0.3), Color(0.29, 0.55, 0.25), Color(0.5, 0.74, 0.32)]
const GROOVES := 9

var _built := false
## Root cylinders as built ({xf, r0, r1, len}), for the convex collision.
var _roots: Array[Dictionary] = []
## The balls of leaves (x, y, z, radius).
var _blobs: Array[Vector4] = []
var _pending := false


func _ready() -> void:
	build()


func _queue_build() -> void:
	if not _built or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		build()).call_deferred()


func trunk_height() -> float:
	return climb_top + 6.0


func _r(h: float) -> float:
	var t := clampf(h / trunk_height(), 0.0, 1.0)
	return lerpf(trunk_radius, top_radius, pow(t, 0.7)) + root_flare * exp(-maxf(h, 0.0) / 1.2)


func climb_radius(h: float) -> float:
	return _r(h) * 1.07


func build() -> void:
	_built = true
	for c in get_children(true):
		if c.has_meta("_oak_built"):
			c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed

	var bark := MeshKit.new()
	bark.jitter = 0.08
	_build_trunk(bark)
	_build_roots(bark, rng)
	var trunk_mesh := bark.commit()

	var crown := MeshKit.new()
	crown.jitter = 0.07
	_build_branches(crown, rng)
	_build_canopy(crown, rng)

	var mi := MeshInstance3D.new()
	mi.name = "Trunk"
	mi.mesh = trunk_mesh
	mi.set_meta("_oak_built", true)
	add_child(mi, false, Node.INTERNAL_MODE_BACK)

	var ci := MeshInstance3D.new()
	ci.name = "Crown"
	ci.mesh = crown.commit()
	# No canopy shadow: the treasure deck under it stays sunny and bright.
	ci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ci.set_meta("_oak_built", true)
	add_child(ci, false, Node.INTERNAL_MODE_BACK)

	var body := StaticBody3D.new()
	body.name = "TrunkBody"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.set_meta("_oak_built", true)
	# Convex pieces, not one triangle mesh: a trimesh's internal edges where a
	# root meets the flared trunk could pin her in place ("stuck in the tree").
	for shape in _collision_shapes():
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	var top_body := _top_body()
	top_body.set_meta("_oak_built", true)
	add_child(top_body, false, Node.INTERNAL_MODE_BACK)


func _toppings() -> Array[Shape3D]:
	var out: Array[Shape3D] = []
	for b in _blobs:
		out.append(blob(Vector3(b.x, b.y, b.z), b.w * 0.97, 0.78))
	return out


func _build_trunk(mk: MeshKit) -> void:
	var segs := GROOVES * 2
	var h_top := trunk_height()
	var rings := int(h_top / 0.8)
	var base := mk.verts.size()
	for j in rings + 1:
		var y := -1.5 + (h_top + 1.5) * float(j) / rings
		var r := _r(y)
		for i in segs + 1:
			var a := TAU * float(i % segs) / segs
			var p := _trunk_point(i, y, r)
			var n := Vector3(cos(a), 0.15, sin(a)).normalized()
			var col := BARK if (i % 2) == 0 else BARK_DARK
			col = col.lerp(Color(0.38, 0.5, 0.26), clampf(1.0 - y / 1.5, 0.0, 1.0) * 0.35)
			mk.add_vertex(p, n, col)
	for j in rings:
		for i in segs:
			var a := base + j * (segs + 1) + i
			var b := a + 1
			var c := a + segs + 1
			var d := c + 1
			mk.add_tri_idx(a, b, d, mk.normals[a])
			mk.add_tri_idx(a, d, c, mk.normals[a])


## One vertex of the grooved trunk (shared by the mesh and its collision).
func _trunk_point(i: int, y: float, r: float) -> Vector3:
	var segs := GROOVES * 2
	var a := TAU * float(i % segs) / segs
	var groove := 1.0 + (0.06 if (i % 2) == 0 else -0.02)
	groove += 0.03 * sin(y * 0.7 + i * 1.3)
	return Vector3(cos(a) * r * groove, y, sin(a) * r * groove)


## Collision: the trunk as a stack of convex rings, each root as a convex hull.
func _collision_shapes() -> Array[Shape3D]:
	var out: Array[Shape3D] = []
	var segs := GROOVES * 2
	var h_top := trunk_height()
	var rings := int(h_top / 0.8)
	for j in rings:
		var pts := PackedVector3Array()
		for jj in [j, j + 1]:
			var y := -1.5 + (h_top + 1.5) * float(jj) / rings
			for i in segs:
				pts.append(_trunk_point(i, y, _r(y)))
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		out.append(hull)
	for root in _roots:
		var xf: Transform3D = root.xf
		var pts := PackedVector3Array()
		for k in 10:
			var a := TAU * k / 10.0
			pts.append(xf * Vector3(cos(a) * root.r0, 0.0, sin(a) * root.r0))
			pts.append(xf * Vector3(cos(a) * root.r1, root.len, sin(a) * root.r1))
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		out.append(hull)
	return out


func _basis_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	return Basis(x, y, z)


func _build_roots(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	_roots.clear()
	var count := 7
	for k in count:
		var a := TAU * (float(k) + rng.randf_range(-0.2, 0.2)) / count
		var out := Vector3(cos(a), 0.0, sin(a))
		var start := out * (_r(1.0) * 0.85) + Vector3.UP * 1.1
		var end := out * (trunk_radius + root_flare + rng.randf_range(1.6, 2.6)) + Vector3.DOWN * 0.45
		var dir := end - start
		var r0 := rng.randf_range(0.6, 0.8)
		var xf := Transform3D(_basis_y(dir), start)
		mk.cylinder(xf, r0, 0.18, dir.length(), 9, BARK, true, 3, BARK_DARK, 0.08)
		_roots.append({"xf": xf, "r0": r0, "r1": 0.18, "len": dir.length()})


func _build_branches(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var count := 5
	for k in count:
		var a := TAU * (float(k) + 0.5 + rng.randf_range(-0.2, 0.2)) / count
		var out := Vector3(cos(a), 0.0, sin(a))
		var y := climb_top + 2.0 + rng.randf_range(0.0, 2.5)
		var start := out * _r(y) * 0.6 + Vector3.UP * y
		var dir := out + Vector3.UP * rng.randf_range(0.6, 0.9)
		var length := rng.randf_range(5.5, 7.5) * canopy_size
		mk.cylinder(Transform3D(_basis_y(dir), start), 0.75, 0.28, length, 9, BARK, true, 3, BARK_DARK, 0.05)


func _build_canopy(mk: MeshKit, rng: RandomNumberGenerator) -> void:
	var s := canopy_size
	var top := climb_top
	var blobs: Array[Vector4] = []
	blobs.append(Vector4(0.0, top + 10.0 * s, 0.0, 6.5 * s))
	for k in 8:
		var a := TAU * (k + rng.randf_range(-0.15, 0.15)) / 8.0
		var rad := rng.randf_range(6.0, 7.5) * s
		blobs.append(Vector4(cos(a) * rad, top + rng.randf_range(7.0, 8.5) * s, sin(a) * rad, rng.randf_range(4.0, 5.0) * s))
	for k in 5:
		var a := TAU * (k + 0.5) / 5.0
		var rad := 3.5 * s
		blobs.append(Vector4(cos(a) * rad, top + rng.randf_range(11.5, 13.0) * s, sin(a) * rad, rng.randf_range(4.0, 4.8) * s))
	_blobs = blobs
	for b in blobs:
		var col: Color = LEAVES[rng.randi() % LEAVES.size()]
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(b.x, b.y, b.z)), b.w, col, 7, 11,
			0.12, rng.randf() * 100.0, 0.78, col.darkened(0.4))
