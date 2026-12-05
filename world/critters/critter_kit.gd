class_name CritterKit
extends RefCounted
## Builds one hidden critter's model from a few soft shapes, in the same chubby toy
## style as the sea friends: big shiny eyes, rosy cheeks and a little smile.
##
## A model is made of parts that can move by themselves: body, head, tail, wing_l
## and wing_r, each a MeshKit that turns about its pivot. The recipes in
## `world/critters/models/` build facing +Z with the feet on y = 0, about one unit
## big, and `finish()` scales the whole critter to its size in metres.
##
## Safe on a worker thread: nothing here touches the scene tree.

const SHADER := preload("res://world/critters/critter.gdshader")
const PARTS: PackedStringArray = ["body", "head", "tail", "wing_l", "wing_r"]
const INK := Color(0.16, 0.12, 0.16)
const NONE := Color(0, 0, 0, 0)
## How finely the big body and head shapes are made: fine enough that a painted bib,
## mask or saddle has a soft clean edge instead of zig-zag triangles.
const FINE_RINGS := 14
const FINE_SEGS := 24

static var _mat: ShaderMaterial

var parts: Dictionary = {}     # part name -> MeshKit
var pivots: Dictionary = {}    # part name -> Vector3, where it turns


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


## The MeshKit for one part (made the first time it's asked for).
func part(name := "body") -> MeshKit:
	if not parts.has(name):
		var m := MeshKit.new()
		m.jitter = 0.0
		parts[name] = m
	return parts[name]


func pivot(name: String, at: Vector3) -> void:
	pivots[name] = at


## Puts the parts together and scales the critter so its longest side is `size` metres.
## The model's own `meta` says where its parts are and how tall it is.
func finish(size: float) -> Node3D:
	var box := AABB()
	var first := true
	for name: String in parts:
		var m: MeshKit = parts[name]
		for v in m.verts:
			if first:
				box = AABB(v, Vector3.ZERO)
				first = false
			else:
				box = box.expand(v)
	var root := Node3D.new()
	root.name = "Model"
	var s := size / maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, 0.001))
	var shape := Node3D.new()
	shape.name = "Shape"
	shape.scale = Vector3.ONE * s
	root.add_child(shape)
	var names: Array = Array(PARTS)
	for name: String in parts:
		if not names.has(name):
			names.append(name)
	for name: String in names:
		if not parts.has(name) or (parts[name] as MeshKit).verts.is_empty():
			continue
		var at: Vector3 = pivots.get(name, Vector3.ZERO)
		var holder := Node3D.new()
		holder.name = name
		holder.position = at
		var mi := MeshInstance3D.new()
		mi.mesh = (parts[name] as MeshKit).commit()
		mi.material_override = material()
		mi.position = -at
		holder.add_child(mi)
		shape.add_child(holder)
	root.set_meta("height", box.end.y * s)
	root.set_meta("bottom", box.position.y * s)
	root.set_meta("scale", s)
	# What it stands on, for its soft shadow: the spread of its lower half (not wings or
	# a tail held up high).
	var low := box.position.y + box.size.y * 0.6
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for name: String in parts:
		for v in (parts[name] as MeshKit).verts:
			if v.y <= low:
				lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.z))
				hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.z))
	if lo.x <= hi.x:
		root.set_meta("foot", (hi - lo) * s)
		root.set_meta("foot_at", (hi + lo) * 0.5 * s)
	return root


## How many vertices the critter has, to keep it cheap on the tablet.
func vertex_count() -> int:
	var n := 0
	for name: String in parts:
		n += (parts[name] as MeshKit).verts.size()
	return n


# ---------------------------------------------------------------------------
# Shapes
# ---------------------------------------------------------------------------

## A smooth squashed ball: centre `at`, radii `r`, turned by `rot`. `under` is the
## colour it fades to underneath (a lighter belly, a darker underside).
static func blob(m: MeshKit, at: Vector3, r: Vector3, col: Color, under := NONE, rot := Basis.IDENTITY, rings := 8, segs := 14) -> Vector2i:
	var xf := Transform3D(rot * Basis.from_scale(r), at)
	var from := m.verts.size()
	m.sphere(xf, 1.0, col, rings, segs, 0.0, 0.0, 1.0, under if under.a > 0.0 else col.darkened(0.07))
	var back := xf.affine_inverse()
	var turn := xf.basis.inverse().transposed()
	for i in range(from, m.verts.size()):
		m.normals[i] = (turn * (back * m.verts[i])).normalized()
	return Vector2i(from, m.verts.size())


## A round ball.
static func ball(m: MeshKit, at: Vector3, r: float, col: Color, rings := 5, segs := 9) -> void:
	m.sphere(Transform3D(Basis.IDENTITY, at), r, col, rings, segs, 0.0, 0.0, 1.0, col.darkened(0.06))


## A rounded stick from `a` to `b`: legs, necks, beaks, antlers.
static func limb(m: MeshKit, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, segs := 9, round_ends := true) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	m.cylinder(Transform3D(BuiltLandmark.basis_y(d), a), r0, r1, d.length(), segs, col, not round_ends, 1, col)
	if round_ends:
		if r0 > 0.004:
			ball(m, a, r0, col, 4, segs)
		if r1 > 0.004:
			ball(m, b, r1, col, 4, segs)


## A cone from `a` pointing to `b`.
static func cone(m: MeshKit, a: Vector3, b: Vector3, r: float, col: Color, segs := 9) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	m.cylinder(Transform3D(BuiltLandmark.basis_y(d), a), r, 0.0, d.length(), segs, col, true, 1, col)


## A bendy tube through `pts`, from radius r0 to r1. `stripe` paints every other
## segment (a tail's rings, a gummy worm).
static func chain(m: MeshKit, pts: Array, r0: float, r1: float, col: Color, stripe := NONE, segs := 9, every := 2) -> void:
	var n := pts.size()
	for i in n:
		var t := float(i) / maxf(n - 1, 1)
		var c := stripe if stripe.a > 0.0 and i % every == every - 1 else col
		var r := lerpf(r0, r1, t)
		if r > 0.004:
			ball(m, pts[i], r, c, 4, segs)
		if i < n - 1:
			var t1 := float(i + 1) / maxf(n - 1, 1)
			var d: Vector3 = pts[i + 1] - pts[i]
			if d.length() > 0.0001:
				m.cylinder(Transform3D(BuiltLandmark.basis_y(d), pts[i]), r, lerpf(r0, r1, t1), d.length(), segs, c, false, 1, c)


## Points along a soft curve from a through b to c (a quadratic Bezier).
static func curve(a: Vector3, b: Vector3, c: Vector3, n: int) -> Array:
	var out: Array = []
	for i in n:
		var t := float(i) / maxf(n - 1, 1)
		out.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return out


## A basis whose y runs along `up` and whose z faces `face` as far as it can.
static func frame(up: Vector3, face: Vector3) -> Basis:
	var y := up.normalized()
	var z := face - y * face.dot(y)
	if z.length() < 0.001:
		z = Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP
	z = z.normalized()
	var x := y.cross(z).normalized()
	return Basis(x, y, z)


## Where the ray from an ellipsoid's middle along `dir` comes out, and its normal there.
static func on_blob(at: Vector3, r: Vector3, dir: Vector3, rot := Basis.IDENTITY) -> Array:
	var d := dir.normalized()
	var t := 1.0 / sqrt(pow(d.x / r.x, 2) + pow(d.y / r.y, 2) + pow(d.z / r.z, 2))
	var p := d * t
	var n := Vector3(p.x / (r.x * r.x), p.y / (r.y * r.y), p.z / (r.z * r.z)).normalized()
	return [at + rot * p, (rot * n).normalized()]


## A flat round patch lying on an ellipsoid (spots, rosettes, a white bib).
static func patch(m: MeshKit, at: Vector3, r: Vector3, dir: Vector3, size: float, col: Color, rot := Basis.IDENTITY, flat := 0.3, stretch := 1.0) -> void:
	var hit := on_blob(at, r, dir, rot)
	var n: Vector3 = hit[1]
	var b := frame(n, Vector3.UP if absf(n.y) < 0.9 else Vector3.BACK)
	blob(m, hit[0] - n * size * flat * 0.6, Vector3(size * stretch, size * flat, size), col, col, b, 4, 9)


## Paints the side of a blob (its `rng` from blob()) that faces `dir`, within `angle`
## radians, softly at the edge: a white bib, a saddle, a mask. `dir` is in the blob's own
## frame, before `rot`.
static func paint(m: MeshKit, rng: Vector2i, at: Vector3, r: Vector3, dir: Vector3, angle: float, col: Color, rot := Basis.IDENTITY, soft := 0.3) -> void:
	var inv := Transform3D(rot * Basis.from_scale(r), at).affine_inverse()
	var d := dir.normalized()
	# The edge fades over at least a triangle and a bit: a sharper one than the shape
	# has vertices for comes out as smudgy zig-zags.
	soft = maxf(soft, 1.3 * TAU / sqrt(1.7 * maxf(rng.y - rng.x, 1)))
	var c0 := cos(angle)
	var c1 := cos(maxf(angle - soft, 0.0))
	for i in range(rng.x, rng.y):
		var t := (inv * m.verts[i]).normalized().dot(d)
		if t > c0:
			m.colors[i] = m.colors[i].lerp(col, clampf((t - c0) / maxf(c1 - c0, 0.0001), 0.0, 1.0))


## Bands across a blob along `axis` (in its own frame, -1 to 1 end to end): `count`
## of them, each `width` (0 to 1) of the space between. Only on the side facing `dir`
## within `angle`.
static func stripes(m: MeshKit, rng: Vector2i, at: Vector3, r: Vector3, axis: Vector3, count: float, width: float, col: Color, rot := Basis.IDENTITY, dir := Vector3.UP, angle := PI, phase := 0.0) -> void:
	var inv := Transform3D(rot * Basis.from_scale(r), at).affine_inverse()
	var a := axis.normalized()
	var d := dir.normalized()
	for i in range(rng.x, rng.y):
		var p := inv * m.verts[i]
		if p.normalized().dot(d) >= cos(angle) and fposmod((p.dot(a) + 1.0) * count * 0.5 + phase, 1.0) < width:
			m.colors[i] = col


# ---------------------------------------------------------------------------
# Faces
# ---------------------------------------------------------------------------

## A big friendly eye looking along `out`: white, coloured iris, pupil and two sparkles.
static func eye(m: MeshKit, at: Vector3, out: Vector3, r: float, iris := Color(0.36, 0.24, 0.14)) -> void:
	var o := out.normalized()
	var sx := signf(o.x) if absf(o.x) > 0.01 else 1.0
	ball(m, at, r, Color.WHITE, 6, 10)
	ball(m, at + o * r * 0.5, r * 0.66, iris, 6, 10)
	ball(m, at + o * r * 0.78, r * 0.4, Color(0.05, 0.05, 0.09), 5, 8)
	ball(m, at + o * r * 0.95 + Vector3(-sx * r * 0.12, r * 0.32, 0), r * 0.17, Color.WHITE, 3, 5)
	ball(m, at + o * r * 0.98 + Vector3(sx * r * 0.18, -r * 0.18, 0), r * 0.08, Color.WHITE, 3, 4)


## A shiny black bead eye with a sparkle (birds, bugs, small things).
static func bead(m: MeshKit, at: Vector3, out: Vector3, r: float, col := Color(0.06, 0.05, 0.08)) -> void:
	var o := out.normalized()
	var sx := signf(o.x) if absf(o.x) > 0.01 else 1.0
	ball(m, at, r, col, 5, 8)
	ball(m, at + o * r * 0.78 + Vector3(-sx * r * 0.15, r * 0.35, 0), r * 0.3, Color.WHITE, 3, 5)


## A pair of eyes on a head: `at` is the right eye (x > 0); the left mirrors it.
static func eyes(m: MeshKit, at: Vector3, r: float, iris := Color(0.36, 0.24, 0.14), look := 0.35, big := true, mid := 0.0) -> void:
	for sx: float in [-1.0, 1.0]:
		var p := Vector3(mid + (at.x - mid) * sx, at.y, at.z)
		var o := Vector3(sx * look, 0.1, 1.0 - look * 0.4)
		if big:
			eye(m, p, o, r, iris)
		else:
			bead(m, p, o, r)


static func blush(m: MeshKit, at: Vector3, r: float, mid := 0.0) -> void:
	for sx: float in [-1.0, 1.0]:
		blob(m, Vector3(mid + (at.x - mid) * sx, at.y, at.z), Vector3(r, r * 0.55, r * 0.6), Color(1.0, 0.6, 0.68), Color(1.0, 0.6, 0.68), Basis.IDENTITY, 3, 7)


## A smile: a little arc of beads `w` wide, lying on the front of the ellipsoid (c, r)
## at height `y` above its middle, sagging by `dip`.
static func smile(m: MeshKit, c: Vector3, r: Vector3, y: float, w: float, dip: float, br: float, col := INK) -> void:
	for i in 7:
		var t := float(i) / 6.0
		var x := lerpf(-w, w, t) * 0.5
		var yy := y - dip * sin(t * PI)
		var k := 1.0 - pow(x / r.x, 2) - pow(yy / r.y, 2)
		ball(m, c + Vector3(x, yy, r.z * sqrt(maxf(k, 0.0)) + br * 0.2), br, col, 3, 5)


## A little nose.
static func nose(m: MeshKit, at: Vector3, r: float, col := Color(0.25, 0.16, 0.18)) -> void:
	blob(m, at, Vector3(r * 1.25, r * 0.85, r * 0.8), col, col.darkened(0.2), Basis.IDENTITY, 4, 8)


## How far out the front of the ellipsoid (c, r) is at (x, y) from its middle.
static func front(r: Vector3, x: float, y: float) -> float:
	return r.z * sqrt(maxf(1.0 - pow(x / r.x, 2) - pow(y / r.y, 2), 0.0))


## A steady "random" number from 0 to 1 for `x` (the same every time).
static func hash01(x: float) -> float:
	return MeshKit.hash3(Vector3(x, 1.7, 3.1))


## A glowing colour: `amount` 1 is as bright as a lamp (see critter.gdshader).
static func glow(c: Color, amount := 1.0) -> Color:
	return Color(c.r, c.g, c.b, 1.0 - clampf(amount, 0.0, 1.0) * 0.9)


## The usual face on a head centred at `c` (radius `hr`, or radii o.head_r), looking +Z.
## o.y0 lifts the whole face; the mouth sits on o.mouth_c / o.mouth_r for a muzzle.
static func face(m: MeshKit, c: Vector3, hr: float, o: Dictionary = {}) -> void:
	var r: Vector3 = o.get("head_r", Vector3(hr, hr, hr))
	var y0: float = o.get("y0", 0.0)
	var er: float = o.get("eye", 0.24) * hr
	var ex: float = o.get("eye_x", 0.42) * hr
	var ey: float = y0 + o.get("eye_y", 0.15) * hr
	var ez: float = front(r, ex, ey) - er * o.get("sink", 0.35)
	if o.get("eyes", true):
		eyes(m, c + Vector3(ex, ey, ez), er, o.get("iris", Color(0.36, 0.24, 0.14)), o.get("look", 0.35), o.get("big", true), c.x)
	if o.get("blush", true):
		var bx: float = hr * o.get("blush_x", 0.6)
		var by: float = y0 - hr * 0.12
		blush(m, c + Vector3(bx, by, front(r, bx, by) - hr * 0.06), hr * 0.15, c.x)
	if o.get("smile", true):
		var w: float = hr * o.get("smile_w", 0.36)
		var col: Color = o.get("mouth_col", INK)
		if o.has("mouth_c"):
			smile(m, o.mouth_c, o.mouth_r, o.get("mouth_y", -0.16) * hr, w, hr * 0.07, hr * 0.035, col)
		else:
			smile(m, c, r, y0 + o.get("mouth_y", -0.3) * hr, w, hr * 0.08, hr * 0.035, col)


## Spots scattered over the upper sides of a body (a fawn's dapples, star freckles).
static func spots(m: MeshKit, c: Vector3, r: Vector3, n: int, size: float, col: Color, seed := 1.0, min_y := 0.15, max_z := 0.8) -> void:
	for i in n * 3:
		var y := 1.0 - 2.0 * (i + 0.5) / (n * 3)
		var a := i * 2.39996 + seed
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.y < min_y or d.z > max_z or absf(d.x) < 0.12:
			continue
		patch(m, c, r, d, size * (0.75 + 0.5 * hash01(i + seed)), col)


## Puffy tufts of fur over a body's back and sides.
static func shag(m: MeshKit, c: Vector3, r: Vector3, n: int, size: float, col: Color, min_y := -0.2) -> void:
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.y < min_y:
			continue
		var hit := on_blob(c, r, d)
		blob(m, hit[0], Vector3.ONE * size * (0.8 + 0.4 * hash01(i)), col, col, Basis.IDENTITY, 4, 8)


# ---------------------------------------------------------------------------
# Ears, horns, tails, wings and feet
# ---------------------------------------------------------------------------

## A pointed ear standing on `at`, leaning along `up`, its open side to `face`.
static func ear_point(m: MeshKit, at: Vector3, up: Vector3, fwd: Vector3, h: float, w: float, col: Color, inner := NONE) -> void:
	var b := frame(up, fwd) * Basis.from_scale(Vector3(1.0, 1.0, 0.45))
	m.cylinder(Transform3D(b, at), w, 0.0, h, 10, col, true, 1, col)
	if inner.a > 0.0:
		var z := frame(up, fwd).z
		m.cylinder(Transform3D(b, at + z * w * 0.22 + up.normalized() * h * 0.06), w * 0.62, 0.0, h * 0.78, 8, inner, true, 1, inner)


## A long soft ear (bunnies, deer): a flat oval from `at` along `up`.
static func ear_long(m: MeshKit, at: Vector3, up: Vector3, fwd: Vector3, len: float, w: float, col: Color, inner := NONE) -> void:
	var b := frame(up, fwd)
	blob(m, at + b.y * len * 0.5, Vector3(w, len * 0.5, w * 0.42), col, col, b, 6, 10)
	if inner.a > 0.0:
		blob(m, at + b.y * len * 0.52 + b.z * w * 0.2, Vector3(w * 0.62, len * 0.4, w * 0.3), inner, inner, b, 5, 9)


## A round ear (mice, bears, pandas) facing `fwd`.
static func ear_round(m: MeshKit, at: Vector3, fwd: Vector3, r: float, col: Color, inner := NONE) -> void:
	var b := frame(Vector3.UP, fwd)
	blob(m, at, Vector3(r, r, r * 0.42), col, col, b, 5, 10)
	if inner.a > 0.0:
		blob(m, at + b.z * r * 0.2, Vector3(r * 0.66, r * 0.66, r * 0.25), inner, inner, b, 4, 9)


## Both ears of a kind, mirrored: `at` is the right one.
static func ears(m: MeshKit, kind: String, at: Vector3, size: float, col: Color, inner := NONE, tilt := 0.25, fwd := Vector3.BACK, mid := 0.0) -> void:
	for sx: float in [-1.0, 1.0]:
		var p := Vector3(mid + (at.x - mid) * sx, at.y, at.z)
		var up := Vector3(sx * tilt, 1.0, -0.1).normalized()
		var f := Vector3(fwd.x * sx, fwd.y, fwd.z)
		match kind:
			"point":
				ear_point(m, p, up, f, size, size * 0.55, col, inner)
			"long":
				ear_long(m, p, up, f, size, size * 0.24, col, inner)
			"round":
				ear_round(m, p, f, size, col, inner)


## A horn from `at` along `dir`, with a spiral of beads round it.
static func horn(m: MeshKit, at: Vector3, dir: Vector3, len: float, r: float, col: Color, spiral := NONE) -> void:
	var b := BuiltLandmark.basis_y(dir)
	m.cylinder(Transform3D(b, at), r, r * 0.08, len, 10, col, true, 1, col)
	if spiral.a > 0.0:
		for k in 12:
			var t := float(k) / 11.0
			var a := t * TAU * 2.5
			var rr := lerpf(r, r * 0.15, t)
			ball(m, at + b * Vector3(cos(a) * rr, t * len * 0.92, sin(a) * rr), lerpf(r * 0.32, r * 0.12, t), spiral, 3, 5)


## A deer's antler on the right side (sx = 1) or the left: a curving beam with tines
## that point up and out.
static func antler(m: MeshKit, at: Vector3, sx: float, size: float, col: Color, tines := 3) -> void:
	var beam := smooth([at, at + Vector3(sx * size * 0.35, size * 0.35, -size * 0.12), at + Vector3(sx * size * 0.6, size * 0.75, -size * 0.05), at + Vector3(sx * size * 0.62, size * 1.1, size * 0.08)], 3)
	sweep(m, beam, taper(beam.size(), size * 0.085, size * 0.045), col, NONE, 8)
	for i in tines:
		var t := 0.3 + 0.55 * float(i) / maxf(tines - 1, 1)
		var base: Vector3 = beam[int(t * (beam.size() - 1))]
		var out := Vector3(sx * (0.2 if i % 2 == 0 else -0.25), 1.0, 0.55 if i % 2 == 0 else -0.2).normalized()
		var tine := smooth([base, base + out * size * 0.2, base + out * size * 0.36 + Vector3(0, size * 0.06, 0)], 2)
		sweep(m, tine, taper(tine.size(), size * 0.06, size * 0.03), col, NONE, 7)


## A smooth soft tube along `pts`, `radii[i]` thick at each point, rounded at both
## ends: tails, necks, trunks, worms. The colour goes from `col` to `tip` along the last
## quarter (a fox's white tail tip). `every` paints a band of `band` every few rings.
static func sweep(m: MeshKit, pts: Array, radii: Array, col: Color, tip := NONE, sides := 12, band := NONE, every := 0) -> void:
	var n := pts.size()
	if n < 2:
		return
	var t0: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized()
	var side := t0.cross(Vector3.UP if absf(t0.y) < 0.95 else Vector3.RIGHT).normalized()
	var base := m.verts.size()
	for i in n:
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		side = (side - t * side.dot(t)).normalized()
		var up := t.cross(side)
		var k := float(i) / (n - 1)
		var c := col
		if tip.a > 0.0:
			c = col.lerp(tip, smoothstep(0.62, 0.8, k))
		if every > 0 and band.a > 0.0 and i % every == every - 1:
			c = band
		var r: float = radii[i]
		for s in sides + 1:
			var a := TAU * float(s % sides) / sides
			var d := side * cos(a) + up * sin(a)
			m.add_vertex((pts[i] as Vector3) + d * r, d, c)
	for i in n - 1:
		for s in sides:
			var a := base + i * (sides + 1) + s
			var out := m.normals[a] + m.normals[a + sides + 2]
			m.add_tri_idx(a, a + 1, a + sides + 2, out)
			m.add_tri_idx(a, a + sides + 2, a + sides + 1, out)
	var c0 := m.colors[base]
	var c1 := m.colors[m.verts.size() - 1]
	if float(radii[0]) > 0.003:
		ball(m, pts[0], radii[0], c0, 5, sides)
	if float(radii[-1]) > 0.003:
		ball(m, pts[-1], radii[-1], c1, 5, sides)


## Points along a smooth line through all of `pts` (Catmull-Rom), `per` between each two.
static func smooth(pts: Array, per := 4) -> Array:
	var out: Array = []
	var n := pts.size()
	for i in n - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, n - 1)]
		for s in per:
			var t := float(s) / per
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(pts[-1])
	return out


## Radii for a tube of `n` points: `r0` at the root, swelling to `r` and back to `tip`.
static func swell(n: int, r0: float, r: float, tip: float, peak := 0.5) -> Array:
	var out: Array = []
	for i in n:
		var t := float(i) / maxf(n - 1, 1)
		out.append(lerpf(r0, r, smoothstep(0.0, peak, t)) if t < peak else lerpf(r, tip, smoothstep(peak, 1.0, t)))
	return out


## Radii going evenly from `a` to `b`.
static func taper(n: int, a: float, b: float) -> Array:
	var out: Array = []
	for i in n:
		out.append(lerpf(a, b, float(i) / maxf(n - 1, 1)))
	return out


## A fluffy tail through `pts`: a smooth tube, thin at the root, fat in the middle and
## rounded at the tip.
static func fluffy(m: MeshKit, pts: Array, r: float, col: Color, tip := NONE, root := 0.45) -> void:
	var line := smooth(pts, 4)
	sweep(m, line, swell(line.size(), r * root, r, r * 0.55, 0.55), col, tip, 14)


## A leg from `hip` to `foot` with a round paw.
static func leg(m: MeshKit, hip: Vector3, foot: Vector3, r: float, col: Color, paw := NONE) -> void:
	var pc := paw if paw.a > 0.0 else col
	limb(m, hip, foot + Vector3(0, r * 0.4, 0), r, r * 0.85, col, 9, false)
	ball(m, hip, r, col, 4, 9)
	blob(m, foot + Vector3(0, r * 0.55, r * 0.25), Vector3(r * 1.1, r * 0.75, r * 1.35), pc, pc.darkened(0.1), Basis.IDENTITY, 5, 9)


## A hoofed leg (deer, horses, goats).
static func hoof_leg(m: MeshKit, hip: Vector3, foot: Vector3, r: float, col: Color, hoof: Color) -> void:
	limb(m, hip, foot + Vector3(0, r * 1.4, 0), r * 1.2, r * 0.8, col, 9)
	m.cylinder(Transform3D(Basis.IDENTITY, foot), r * 1.05, r * 0.85, r * 1.5, 9, hoof, true, 1, hoof)


## A bird's thin leg with three toes.
static func bird_leg(m: MeshKit, hip: Vector3, foot: Vector3, r: float, col: Color) -> void:
	limb(m, hip, foot + Vector3(0, r, 0), r, r, col, 6)
	for k in 3:
		var a := (float(k) - 1.0) * 0.55
		limb(m, foot + Vector3(0, r, 0), foot + Vector3(sin(a), 0, cos(a)) * r * 6.0 + Vector3(0, r * 0.6, 0), r * 0.9, r * 0.7, col, 6)
	limb(m, foot + Vector3(0, r, 0), foot + Vector3(0, r * 0.6, -r * 3.5), r * 0.9, r * 0.7, col, 6)


## A feathered wing from the shoulder `at`, folded back along the body (open = 0) or
## spread out sideways (open = 1). `sx` is the side.
static func wing(m: MeshKit, at: Vector3, sx: float, span: float, chord: float, col: Color, tip := NONE, open := 0.0, feathers := 4, rot := Basis.IDENTITY) -> void:
	var tc := tip if tip.a > 0.0 else col.darkened(0.12)
	for k in feathers:
		var t := float(k) / maxf(feathers - 1, 1)
		var c := col.lerp(tc, t)
		var len := span * lerpf(0.62, 1.0, t)
		var w := chord * lerpf(0.5, 0.26, t)
		var dir: Vector3
		var flat_side: Vector3
		var off := Vector3.ZERO
		if open > 0.5:
			# Spread: the feathers fan from out-and-forward to out-and-back.
			dir = Vector3(sx, lerpf(0.25, 0.1, t), lerpf(0.1, -0.75, t)).normalized()
			flat_side = Vector3.UP
		else:
			# Folded: the feathers lie along her side, the long ones lowest.
			dir = Vector3(sx * 0.1, lerpf(-0.12, -0.3, t), -1.0).normalized()
			flat_side = Vector3(sx, 0, 0)
			off = Vector3(0, -t * chord * 0.08, 0)
		dir = rot * dir
		blob(m, at + dir * len * 0.46 + rot * off, Vector3(w, len * 0.5, chord * 0.08), c, c.darkened(0.08), frame(dir, rot * flat_side), 5, 10)



## A leathery wing (bats, dragons): finger bones from the shoulder with scalloped skin.
static func bat_wing(m: MeshKit, at: Vector3, sx: float, span: float, col: Color, skin: Color, lift := 0.35) -> void:
	var tips: Array = []
	for k in 4:
		var a := lerpf(0.15, -0.75, float(k) / 3.0)
		var d := Vector3(sx * cos(a), lift + sin(a) * 0.55, -0.25 - float(k) * 0.12).normalized()
		tips.append(at + d * span * lerpf(1.0, 0.7, float(k) / 3.0))
		limb(m, at, tips[k], span * 0.03, span * 0.015, col, 6)
	for k in 3:
		var a: Vector3 = tips[k]
		var b: Vector3 = tips[k + 1]
		var mid := (a + b + at) / 3.0
		var along := (a + b) * 0.5 - at
		var n := (a - at).cross(b - at).normalized()
		var bb := frame(along, n)
		blob(m, mid + along * 0.1, Vector3(a.distance_to(b) * 0.55, along.length() * 0.62, span * 0.025), skin, skin.darkened(0.12), bb, 5, 10)


## A see-through-looking bug wing: a thin oval from `at` along `dir`, flat side to `up`.
static func bug_wing(m: MeshKit, at: Vector3, dir: Vector3, len: float, w: float, col: Color, up := Vector3.UP) -> void:
	var b := frame(dir, up)
	blob(m, at + b.y * len * 0.5, Vector3(w, len * 0.5, maxf(w * 0.06, 0.004)), col, col.darkened(0.06), b, 5, 10)


## A fish's tail fin, two lobes behind `at` (pointing -Z).
static func fin_tail(m: MeshKit, at: Vector3, size: float, col: Color, upright := true) -> void:
	for s: float in [-1.0, 1.0]:
		var dir := Vector3(0, s * 0.75, -1.0).normalized() if upright else Vector3(s * 0.75, 0, -1.0).normalized()
		var b := frame(dir, Vector3.RIGHT if upright else Vector3.UP)
		blob(m, at + dir * size * 0.45, Vector3(size * 0.32, size * 0.5, size * 0.06), col, col.darkened(0.1), b, 5, 10)


## A flat fin from `at` along `dir`, its flat side facing `n`.
static func fin(m: MeshKit, at: Vector3, dir: Vector3, len: float, w: float, col: Color, n := Vector3.RIGHT) -> void:
	var b := frame(dir, n)
	blob(m, at + b.y * len * 0.5, Vector3(w, len * 0.5, w * 0.18), col, col.darkened(0.08), b, 5, 9)


# ---------------------------------------------------------------------------
# Bodies (the kits). Each builds the usual animal and returns where things are,
# so a recipe can add what makes it itself.
# ---------------------------------------------------------------------------

## Four legs, a body, a neck and a head.
func quad(p: Dictionary) -> Dictionary:
	var L: float = p.get("len", 0.9)
	var H: float = p.get("tall", 0.42)
	var W: float = p.get("wide", 0.42)
	var lg: float = p.get("leg", 0.28)
	var lr: float = p.get("leg_r", 0.075)
	var col: Color = p.get("col", Color(0.7, 0.5, 0.3))
	var belly: Color = p.get("belly", col.lightened(0.35))
	var paw: Color = p.get("paw", col)
	var hr: float = p.get("head", 0.3)
	var sn: float = p.get("snout", 0.12)
	var neck: float = p.get("neck", 0.1)
	var head_col: Color = p.get("head_col", col)
	var body := part("body")
	var lie: bool = p.get("lie", false)
	if lie:
		lg = 0.0
	var cy := lg + H * 0.5
	var body_rng := blob(body, Vector3(0, cy, 0), Vector3(W * 0.5, H * 0.5, L * 0.5), col, belly, Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	if lie:
		# Lying down like a statue: front paws out in front, back legs tucked at the sides.
		for fx: float in [-1.0, 1.0]:
			limb(body, Vector3(fx * W * 0.26, H * 0.3, L * 0.3), Vector3(fx * W * 0.26, lr, L * 0.5 + lr * 2.5), lr * 1.15, lr, col, 10)
			blob(body, Vector3(fx * W * 0.26, lr * 0.8, L * 0.5 + lr * 3.0), Vector3(lr * 1.2, lr * 0.8, lr * 1.5), paw)
			blob(body, Vector3(fx * W * 0.4, H * 0.36, -L * 0.22), Vector3(W * 0.17, H * 0.34, L * 0.26), col)
			blob(body, Vector3(fx * W * 0.46, lr * 0.8, -L * 0.02), Vector3(lr * 1.1, lr * 0.8, lr * 1.6), paw)
	for fx: float in ([] if lie else [-1.0, 1.0]):
		for fz: float in [-1.0, 1.0]:
			var hip := Vector3(fx * W * 0.28, cy - H * 0.1, fz * L * 0.3)
			var foot := Vector3(fx * W * 0.3, 0.0, fz * L * 0.31 + (0.02 if fz > 0 else 0.0))
			if p.get("hooves", false):
				hoof_leg(body, hip, foot, lr * 0.8, p.get("leg_col", col), p.get("hoof", Color(0.24, 0.18, 0.16)))
			else:
				leg(body, hip, foot, lr, p.get("leg_col", col), paw)
	var neck_at := Vector3(0, cy + H * 0.22, L * 0.4)
	var head_c := neck_at + Vector3(0, neck + hr * 0.45, hr * 0.55 + neck * 0.3)
	pivot("head", neck_at)
	var h := part("head")
	if neck > 0.04:
		limb(h, neck_at, head_c + Vector3(0, -hr * 0.3, -hr * 0.2), p.get("neck_r", W * 0.26), hr * 0.5, col, 10)
	var head_rng := blob(h, head_c, Vector3(hr, hr * 0.92, hr * 0.94), head_col, p.get("head_under", belly), Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = Vector3(hr, hr * 0.92, hr * 0.94)
	var tip := head_c + Vector3(0, -hr * 0.1, hr * 0.94)
	if sn > 0.0:
		var mr := Vector3(hr * 0.48, hr * 0.36, sn * 0.5 + hr * 0.28)
		var mc := head_c + Vector3(0, -hr * 0.3, hr * 0.72 + sn * 0.45)
		blob(h, mc, mr, p.get("muzzle", belly), p.get("muzzle", belly))
		tip = mc + Vector3(0, mr.y * 0.4, front(mr, 0.0, mr.y * 0.4))
		nose(h, tip, hr * 0.1, p.get("nose", Color(0.25, 0.16, 0.18)))
		o["mouth_c"] = mc
		o["mouth_r"] = mr
		o["smile_w"] = o.get("smile_w", 0.3)
	face(h, head_c, hr, o)
	var tail_at := Vector3(0, cy + H * 0.2, -L * 0.48)
	pivot("tail", tail_at)
	return {"cy": cy, "L": L, "H": H, "W": W, "head": head_c, "hr": hr, "tail": tail_at,
		"back": Vector3(0, cy + H * 0.5, 0), "nose": tip, "neck": neck_at, "col": col, "belly": belly,
		"c": Vector3(0, cy, 0), "r": Vector3(W * 0.5, H * 0.5, L * 0.5), "head_r": Vector3(hr, hr * 0.92, hr * 0.94),
		"body_rng": body_rng, "head_rng": head_rng}


## An egg-shaped bird on two thin legs (or sitting, with `leg` 0).
func bird(p: Dictionary) -> Dictionary:
	var R: float = p.get("r", 0.36)
	var lg: float = p.get("leg", 0.2)
	var col: Color = p.get("col", Color(0.55, 0.42, 0.32))
	var belly: Color = p.get("belly", col.lightened(0.3))
	var up: float = p.get("upright", 0.35)      # 0 = level, 1 = standing straight up
	var hr: float = p.get("head", R * 0.62)
	var body := part("body")
	var cy := lg + R * 0.95
	var tilt := Basis(Vector3.RIGHT, -up * 0.9)
	var sh_k: Vector3 = p.get("shape", Vector3(0.86, 1.0, 1.18))
	var body_r := R * sh_k
	var body_rng := blob(body, Vector3(0, cy, 0), body_r, col, belly, tilt, FINE_RINGS, FINE_SEGS)
	if lg > 0.0:
		for sx: float in [-1.0, 1.0]:
			bird_leg(body, Vector3(sx * R * 0.35, cy - R * 0.7, R * 0.05), Vector3(sx * R * 0.38, 0, R * 0.12), p.get("leg_r", 0.025), p.get("leg_col", Color(1.0, 0.62, 0.25)))
	var neck_at := Vector3(0, cy + R * 0.55, R * 0.5) + Vector3(0, up * R * 0.3, -up * R * 0.3)
	var head_c := neck_at + Vector3(0, hr * 0.7 + p.get("neck", 0.0), hr * 0.35)
	pivot("head", neck_at)
	var h := part("head")
	if p.get("neck", 0.0) > 0.05:
		limb(h, neck_at, head_c, R * 0.32, hr * 0.6, p.get("head_col", col), 10)
	var head_rng := blob(h, head_c, Vector3(hr, hr * 0.95, hr), p.get("head_col", col), p.get("head_under", belly), Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	var bk: String = p.get("beak", "short")
	var bcol: Color = p.get("beak_col", Color(1.0, 0.68, 0.22))
	var bl: float = p.get("beak_len", hr * 0.7)
	var b0 := head_c + Vector3(0, -hr * 0.1, hr * 0.85)
	match bk:
		"none":
			pass
		"flat":
			blob(h, b0 + Vector3(0, -hr * 0.05, bl * 0.45), Vector3(hr * 0.42, hr * 0.14, bl * 0.55), bcol, bcol.darkened(0.1))
		"hook":
			cone(h, b0 + Vector3(0, hr * 0.05, -bl * 0.2), b0 + Vector3(0, -bl * 0.45, bl * 0.7), hr * p.get("beak_r", 0.3), bcol)
		"big":
			blob(h, b0 + Vector3(0, -hr * 0.05, bl * 0.48), Vector3(hr * 0.42, hr * 0.48, bl * 0.55), bcol, p.get("beak_under", bcol.darkened(0.1)))
		_:
			cone(h, b0, b0 + Vector3(0, -bl * 0.08, bl), hr * p.get("beak_r", 0.26), bcol)
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = Vector3(hr, hr * 0.95, hr)
	o["smile"] = false
	o["eye_x"] = o.get("eye_x", 0.5)
	o["look"] = o.get("look", 0.55)
	o["eye"] = o.get("eye", 0.27)
	face(h, head_c, hr, o)
	var wc: Color = p.get("wing_col", col.darkened(0.08))
	var open: float = p.get("open", 0.0)
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := Vector3(0, cy, 0) + tilt * Vector3(sx * R * 0.74, R * 0.32, R * 0.3)
		pivot(wname, sh)
		if not p.get("wings", true):
			continue
		wing(part(wname), sh, sx, p.get("span", R * 1.5), p.get("chord", R * 0.9), wc, p.get("wing_tip", NONE), open, p.get("feathers", 4), tilt if open < 0.5 else Basis.IDENTITY)
	var tail_at := Vector3(0, cy + R * 0.05 - up * R * 0.5, -R * 1.0 + up * R * 0.35)
	pivot("tail", tail_at)
	var tl: float = p.get("tail", R * 0.7)
	if tl > 0.0:
		var t := part("tail")
		var tc: Color = p.get("tail_col", wc)
		for k in 3:
			var a := (float(k) - 1.0) * 0.35
			var dir := Vector3(sin(a) * 0.6, 0.15 - up * 0.6, -1.0).normalized()
			blob(t, tail_at + dir * tl * 0.5, Vector3(R * 0.2, tl * 0.5, R * 0.05), tc, tc.darkened(0.1), frame(dir, Vector3.UP), 4, 8)
	return {"cy": cy, "R": R, "head": head_c, "hr": hr, "tail": tail_at, "col": col, "belly": belly, "beak": b0,
		"c": Vector3(0, cy, 0), "r": body_r, "tilt": tilt, "head_r": Vector3(hr, hr * 0.95, hr),
		"body_rng": body_rng, "head_rng": head_rng, "wing_at": Vector3(R * 0.74, R * 0.32, R * 0.3)}


## A little bug: head, round body, six legs and feelers. Wings are the recipe's.
func bug(p: Dictionary) -> Dictionary:
	var R: float = p.get("r", 0.35)
	var col: Color = p.get("col", Color(0.9, 0.2, 0.15))
	var dark: Color = p.get("dark", Color(0.12, 0.1, 0.12))
	var lg: float = p.get("leg", 0.12)
	var body := part("body")
	var cy := lg + R * 0.55
	var ab: Vector3 = p.get("abdomen", Vector3(R * 0.8, R * 0.6, R))
	var body_rng := blob(body, Vector3(0, cy, -R * 0.15), ab, col, p.get("under", dark), Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	blob(body, Vector3(0, cy + R * 0.02, R * 0.72), Vector3(R * 0.42, R * 0.36, R * 0.32), p.get("thorax", dark))
	for k in 3:
		for sx: float in [-1.0, 1.0]:
			var z := R * (0.75 - k * 0.45)
			var hip := Vector3(sx * R * 0.3, cy - R * 0.1, z)
			var knee := Vector3(sx * R * 0.85, cy + R * 0.05, z + (k - 1) * R * 0.15)
			var foot := Vector3(sx * R * 1.05, 0.02, z + (k - 1) * R * 0.3)
			limb(body, hip, knee, R * 0.055, R * 0.05, dark, 6)
			limb(body, knee, foot, R * 0.05, R * 0.04, dark, 6)
	var hc := Vector3(0, cy + R * 0.12, R * 1.08)
	pivot("head", Vector3(0, cy, R * 0.9))
	var h := part("head")
	var hr: float = p.get("head", R * 0.42)
	blob(h, hc, Vector3(hr, hr * 0.92, hr * 0.9), p.get("head_col", dark))
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = Vector3(hr, hr * 0.92, hr * 0.9)
	o["eye"] = o.get("eye", 0.36)
	o["eye_x"] = o.get("eye_x", 0.5)
	o["iris"] = o.get("iris", Color(0.1, 0.08, 0.12))
	face(h, hc, hr, o)
	if p.get("feelers", true):
		for sx: float in [-1.0, 1.0]:
			var pts := curve(hc + Vector3(sx * hr * 0.35, hr * 0.7, hr * 0.2), hc + Vector3(sx * hr * 0.6, hr * 1.9, hr * 0.6), hc + Vector3(sx * hr * 1.2, hr * 2.2, hr * 1.1), 5)
			chain(h, pts, hr * 0.06, hr * 0.05, dark, NONE, 6)
			ball(h, pts[-1], hr * 0.14, p.get("feeler_tip", dark), 4, 7)
	for sx: float in [-1.0, 1.0]:
		pivot("wing_r" if sx > 0 else "wing_l", Vector3(sx * R * 0.25, cy + R * 0.4, R * 0.55))
	return {"cy": cy, "R": R, "head": hc, "hr": hr, "back": Vector3(0, cy + ab.y, -R * 0.15), "ab": ab,
		"c": Vector3(0, cy, -R * 0.15), "r": ab, "body_rng": body_rng}


## A chubby ball that is all head and body, on stubby feet. The cutest and cheapest.
func round_body(p: Dictionary) -> Dictionary:
	var r: Vector3 = p.get("r", Vector3(0.5, 0.45, 0.5))
	var col: Color = p.get("col", Color(0.6, 0.8, 0.4))
	var belly: Color = p.get("belly", col.lightened(0.3))
	var lift: float = p.get("lift", 0.05)
	var body := part("body")
	var c := Vector3(0, r.y + lift, 0)
	var body_rng := blob(body, c, r, col, belly, Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	if p.get("feet", true):
		for sx: float in [-1.0, 1.0]:
			blob(body, Vector3(sx * r.x * 0.45, lift + r.y * 0.1, r.z * 0.55), Vector3(r.x * 0.24, r.y * 0.16, r.z * 0.3), p.get("foot", col.darkened(0.05)))
	var fr: float = minf(r.x, r.y) * p.get("face_r", 0.72)
	var y0: float = r.y * p.get("face_y", 0.2)
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = r
	o["y0"] = y0
	o["eye"] = o.get("eye", 0.3)
	o["eye_y"] = o.get("eye_y", 0.1)
	o["mouth_y"] = o.get("mouth_y", -0.22)
	if p.get("show_face", true):
		face(body, c, fr, o)
	pivot("tail", c + Vector3(0, 0, -r.z * 0.9))
	return {"c": c, "r": r, "fr": fr, "top": c + Vector3(0, r.y, 0), "col": col, "belly": belly,
		"front": c + Vector3(0, y0, r.z), "body_rng": body_rng}


## A spiral shell: a tube that gets thinner as it winds in to the middle. `axis` is the
## way the middle of the coil points (sideways for a snail, up for a hermit crab's cone),
## and `rise` how far the coil climbs along it. `line` paints a band every few steps.
static func spiral_shell(m: MeshKit, at: Vector3, r: float, col: Color, line := NONE, turns := 2.4, axis := Vector3.RIGHT, rise := 0.3) -> void:
	var b := frame(axis, Vector3.UP if absf(axis.normalized().y) < 0.9 else Vector3.BACK)
	var n := int(turns * 14.0)
	var pts: Array = []
	for k in n:
		var t := float(k) / (n - 1)
		var a := t * TAU * turns
		var rad := r * 0.6 * pow(1.0 - t, 1.1)
		pts.append(at + b.z * cos(a) * rad + b.x * sin(a) * rad + b.y * t * r * rise)
	sweep(m, pts, taper(n, r * 0.5, r * 0.08), col, NONE, 14, line, 4)


## A soft chain body (worms, lizards, sea serpents) through `pts`.
func long_body(p: Dictionary) -> Dictionary:
	var pts: Array = p.get("pts", curve(Vector3(0, 0.15, -0.8), Vector3(0, 0.15, 0), Vector3(0, 0.2, 0.6), 9))
	var r0: float = p.get("r0", 0.12)
	var r1: float = p.get("r1", 0.18)
	var col: Color = p.get("col", Color(0.4, 0.7, 0.35))
	var body := part("body")
	chain(body, pts, r0, r1, col, p.get("stripe", NONE), 10)
	var hc: Vector3 = pts[-1] + p.get("head_off", Vector3(0, 0.04, 0.12))
	var hr: float = p.get("head", r1 * 1.4)
	pivot("head", pts[-1])
	var h := part("head")
	var head_rng := blob(h, hc, Vector3(hr, hr * 0.85, hr * 1.05), p.get("head_col", col), p.get("head_under", col.lightened(0.25)))
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = Vector3(hr, hr * 0.85, hr * 1.05)
	o["eye_y"] = o.get("eye_y", 0.3)
	face(h, hc, hr, o)
	pivot("tail", pts[0])
	return {"head": hc, "hr": hr, "pts": pts, "head_rng": head_rng, "head_r": Vector3(hr, hr * 0.85, hr * 1.05)}


## A fish: a body along Z with a tail fin, a back fin and two side fins.
func fish(p: Dictionary) -> Dictionary:
	var r: Vector3 = p.get("r", Vector3(0.28, 0.34, 0.6))
	var col: Color = p.get("col", Color(0.4, 0.6, 0.9))
	var belly: Color = p.get("belly", col.lightened(0.4))
	var c := Vector3(0, p.get("y", r.y), 0)
	var body := part("body")
	var body_rng := blob(body, c, r, col, belly, Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	var tail_at := c + Vector3(0, 0, -r.z * 0.92)
	pivot("tail", tail_at)
	fin_tail(part("tail"), tail_at, p.get("tail", r.y * 1.2), p.get("fin_col", col.darkened(0.08)), p.get("upright_tail", true))
	if p.get("back_fin", true):
		fin(body, c + Vector3(0, r.y * 0.85, -r.z * 0.1), Vector3(0, 1, -0.7), r.y * 0.6, r.z * 0.3, p.get("fin_col", col.darkened(0.08)))
	for sx: float in ([-1.0, 1.0] if p.get("side_fin", 0.55) > 0.0 else []):
		fin(body, c + Vector3(sx * r.x * 0.8, -r.y * 0.25, r.z * 0.3), Vector3(sx, -0.4, -0.6), r.y * p.get("side_fin", 0.55), r.z * 0.18, p.get("fin_col", col.darkened(0.08)), Vector3.UP)
	var fr: float = minf(r.x, r.y) * p.get("face_r", 0.62)
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = r
	o["y0"] = r.y * p.get("face_y", 0.12)
	o["look"] = o.get("look", 0.6)
	o["eye_x"] = o.get("eye_x", 0.62)
	o["eye"] = o.get("eye", 0.32)
	if p.get("show_face", true):
		face(body, c, fr, o)
	return {"c": c, "r": r, "col": col, "belly": belly, "tail": tail_at, "body_rng": body_rng}


## Sits or stands on its back legs, with arms: penguins, monkeys, yetis.
func upright(p: Dictionary) -> Dictionary:
	var r: Vector3 = p.get("r", Vector3(0.36, 0.48, 0.32))
	var col: Color = p.get("col", Color(0.5, 0.35, 0.25))
	var belly: Color = p.get("belly", col.lightened(0.35))
	var lg: float = p.get("leg", 0.12)
	var hr: float = p.get("head", 0.3)
	var body := part("body")
	var c := Vector3(0, lg + r.y, 0)
	var body_rng := blob(body, c, r, col, col, Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	if p.get("bib", true):
		# A tummy of its own set into the front: a clean oval edge, where a painted one
		# blurs grey (a penguin's white front on black).
		blob(body, c + Vector3(0, -r.y * 0.06, r.z * 0.4), Vector3(r.x * 0.8, r.y * 0.86, r.z * 0.68), belly, belly.darkened(0.04), Basis.IDENTITY, 14, 22)
	for sx: float in [-1.0, 1.0]:
		var hip := Vector3(sx * r.x * 0.45, lg + r.y * 0.35, r.z * 0.1)
		leg(body, hip, Vector3(sx * r.x * 0.5, 0.0, r.z * 0.25), p.get("leg_r", r.x * 0.24), col, p.get("foot", col))
		if not p.get("arms", true):
			continue
		var sh := c + Vector3(sx * r.x * 0.88, r.y * 0.45, 0)
		var hand: Vector3 = sh + p.get("arm", Vector3(sx * r.x * 0.25, -r.y * 0.75, r.z * 0.45)) * Vector3(sx if p.has("arm") else 1.0, 1, 1)
		limb(body, sh, hand, p.get("arm_r", r.x * 0.2), p.get("arm_r", r.x * 0.2) * 0.9, col, 9)
		ball(body, hand, p.get("arm_r", r.x * 0.2) * 1.15, p.get("hand", col), 4, 9)
	var neck_at := c + Vector3(0, r.y * 0.85, 0)
	var hc := neck_at + Vector3(0, hr * 0.8, hr * 0.1)
	pivot("head", neck_at)
	var h := part("head")
	var head_rng := blob(h, hc, Vector3(hr, hr * 0.94, hr * 0.92), p.get("head_col", col), p.get("head_under", col), Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	var fcol: Color = p.get("face_col", NONE)
	if fcol.a > 0.0:
		paint(h, head_rng, hc, Vector3(hr, hr * 0.94, hr * 0.92), Vector3(0, -0.2, 1), 0.8, fcol)
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = Vector3(hr, hr * 0.94, hr * 0.92)
	face(h, hc, hr, o)
	pivot("tail", c + Vector3(0, -r.y * 0.6, -r.z * 0.9))
	return {"c": c, "r": r, "head": hc, "hr": hr, "col": col, "belly": belly, "body_rng": body_rng, "head_rng": head_rng,
		"head_r": Vector3(hr, hr * 0.94, hr * 0.92)}


## A round head with curly arms: octopus, kraken. `wave` lists the arms (0 is front
## left of middle, counting round) that curl up into the air.
func tentacles(p: Dictionary) -> Dictionary:
	var hr: float = p.get("head", 0.42)
	var col: Color = p.get("col", Color(1.0, 0.5, 0.35))
	var under: Color = p.get("under", col.lightened(0.3))
	var body := part("body")
	var hc := Vector3(0, hr * 1.25, 0)
	var body_rng := blob(body, hc, Vector3(hr, hr * 1.12, hr * 1.02), col, under, Basis(Vector3.RIGHT, -0.2), FINE_RINGS, FINE_SEGS)
	var arms: int = p.get("arms", 8)
	var wave: Array = p.get("wave", [])
	for k in arms:
		var a := TAU * (float(k) + 0.5) / arms
		var d := Vector3(sin(a), 0, cos(a))
		var s := d.cross(Vector3.UP) * (1.0 if k % 2 == 0 else -1.0)
		var pts: Array
		if wave.has(k):
			pts = [hc + d * hr * 0.5 + Vector3(0, -hr * 0.6, 0), hc + d * hr * 1.2 + Vector3(0, -hr * 0.6, 0),
				hc + d * hr * 1.65 + Vector3(0, hr * 0.05, 0), hc + d * hr * 1.55 + s * hr * 0.3 + Vector3(0, hr * 0.65, 0),
				hc + d * hr * 1.25 + s * hr * 0.4 + Vector3(0, hr * 0.6, 0)]
		else:
			pts = [hc + d * hr * 0.45 + Vector3(0, -hr * 0.6, 0), hc + d * hr * 1.15 + Vector3(0, -hr * 1.12, 0),
				hc + d * hr * 1.7 + Vector3(0, -hr * 1.12, 0), hc + d * hr * 1.95 + s * hr * 0.3 + Vector3(0, -hr * 0.82, 0),
				hc + d * hr * 1.72 + s * hr * 0.45 + Vector3(0, -hr * 0.68, 0)]
		var line := smooth(pts, 3)
		sweep(body, line, taper(line.size(), hr * 0.25, hr * 0.05), col, p.get("tip", NONE), 10)
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = Vector3(hr, hr * 1.12, hr * 1.02)
	o["y0"] = -hr * 0.15
	face(body, hc, hr, o)
	return {"head": hc, "hr": hr, "col": col, "body_rng": body_rng}


## A turtle's shell: a dome over `at` (radii `r`), plates painted on and a rim.
static func dome_shell(m: MeshKit, at: Vector3, r: Vector3, col: Color, plate := NONE, rim := NONE) -> void:
	var rng := blob(m, at, r, col, col.darkened(0.25), Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	var pc := plate if plate.a > 0.0 else col.darkened(0.18)
	patch(m, at, r, Vector3.UP, minf(r.x, r.z) * 0.28, pc, Basis.IDENTITY, 0.2)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		patch(m, at, r, Vector3(sin(a), 0.9, cos(a)), minf(r.x, r.z) * 0.24, pc, Basis.IDENTITY, 0.2)
	blob(m, at + Vector3(0, -r.y * 0.05, 0), Vector3(r.x * 1.07, r.y * 0.16, r.z * 1.07), rim if rim.a > 0.0 else col.darkened(0.12))


## A little five-pointed star (a hair clip, a magic sparkle) facing `out`.
static func star(m: MeshKit, at: Vector3, out: Vector3, r: float, col: Color) -> void:
	var b := frame(out, Vector3.UP if absf(out.normalized().y) < 0.9 else Vector3.BACK)
	ball(m, at, r * 0.42, col, 4, 8)
	for i in 5:
		var a := TAU * i / 5.0
		var d := b.x * sin(a) + b.z * cos(a)
		blob(m, at + d * r * 0.5, Vector3(r * 0.24, r * 0.5, r * 0.14), col, col, frame(d, b.y), 4, 7)


## A soft-edged box (books, blocks, crates) centred on `at`, `size` across, turned by `rot`.
static func box(m: MeshKit, at: Vector3, size: Vector3, col: Color, rot := Basis.IDENTITY, top := NONE) -> void:
	var b := rot * Basis.from_scale(size) * Basis(Vector3.UP, PI * 0.25)
	m.cylinder(Transform3D(b, at - rot * Vector3(0, size.y * 0.5, 0)), 0.7071, 0.7071, 1.0, 4, col, true, 1, top if top.a > 0.0 else col)


## Big-cat rosettes over the upper sides of a body: dark rings with the coat (a bit
## darker) showing in the middle.
static func rosettes(m: MeshKit, c: Vector3, r: Vector3, n: int, size: float, dark: Color, coat: Color) -> void:
	for i in n * 3:
		var y := 1.0 - 2.0 * (i + 0.5) / (n * 3)
		var a := i * 2.39996 + 0.4
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.y < -0.1 or d.z > 0.75 or absf(d.x) < 0.1:
			continue
		var s := size * (0.8 + 0.4 * hash01(i))
		patch(m, c, r, d, s, dark)
		var hit := on_blob(c, r, d)
		var nn: Vector3 = hit[1]
		blob(m, (hit[0] as Vector3) + nn * s * 0.09, Vector3(s * 0.55, s * 0.05, s * 0.55), coat.darkened(0.06), coat.darkened(0.06), frame(nn, Vector3.UP if absf(nn.y) < 0.9 else Vector3.BACK), 4, 8)
