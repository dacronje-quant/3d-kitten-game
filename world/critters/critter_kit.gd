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
const FUR_SHADER := preload("res://world/critters/critter_fur.gdshader")
const FUR_SHELLS := 6
## The longest fur there is (critter_fur.gdshader knows this number too).
const FLUFF := 0.04
const INK := Color(0.16, 0.12, 0.16)
const NONE := Color(0, 0, 0, 0)
## How finely the big body and head shapes are made: fine enough that a painted bib,
## mask or saddle has a soft clean edge instead of zig-zag triangles.
const FINE_RINGS := 14
const FINE_SEGS := 24

## Keep detail on the original animated surface. UV stores the finish and contact shade,
## UV2 holds local coordinates for corneas and flight feathers. This leaves COLOR.a free for the existing night lights.
enum Finish { FUR, DOWN, SCALE, SATIN, SHELL, JELLY, LEATHER, EYE, BEAD }

class AnimalPart extends MeshKit:
	var finish: int
	var surface := PackedVector2Array()
	var detail := PackedVector2Array()
	var volumes: Array[Transform3D] = []
	var fluff := PackedFloat32Array()   # how long the fur is on each vertex
	var fuzz := 1.0

	## Fur `len` long on the vertices from `from` up to `to`.
	func grow(from: int, to: int, len: float) -> void:
		fluff.resize(maxi(fluff.size(), to))
		for i in range(from, to):
			fluff[i] = len

	func fill(to: int, kind: int) -> void:
		var start := surface.size()
		surface.resize(to)
		for i in range(start, to):
			surface[i] = Vector2(kind, 1.0)

	func coat(from: int, kind: int) -> void:
		fill(from, finish)
		fill(verts.size(), kind)

	func bake(occluders: Array[Transform3D]) -> ArrayMesh:
		fill(verts.size(), finish)
		detail.resize(verts.size())
		fluff.resize(verts.size())
		for i in verts.size():
			if surface[i].x <= Finish.DOWN:
				surface[i].x += 0.45 * clampf(fluff[i] * fuzz / FLUFF, 0.0, 1.0)
		# Broad body and head volumes shade the nearby limbs, ears and neck in
		# the rest pose. No light maps or extra passes on mobile.
		for i in verts.size():
			if surface[i].x >= Finish.EYE:
				continue
			var p := verts[i]
			var shade := 1.0
			for inv in occluders:
				var q := inv * p
				var d := q.length_squared()
				if d > 2.0:
					continue
				var toward := -(inv.basis.transposed() * q).normalized()
				var facing := smoothstep(-0.87, 0.5, toward.dot(normals[i]))
				shade *= 1.0 - 0.47 * facing * (1.0 - smoothstep(0.85, 2.0, d))
			surface[i].y = maxf(shade, 0.45)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = surface
		arrays[Mesh.ARRAY_TEX_UV2] = detail
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


var finish_kind := Finish.FUR
var fuzz := 1.0
var species: String

func _init(id := "") -> void:
	species = id
	match id:
		"duck", "robin", "barn_owl", "pelican", "sandpiper", "woodpecker", "penguin", "snowy_owl", \
				"raven", "swan", "flamingo", "hummingbird", "peacock", "nightingale", "firebird", \
				"toucan", "scarlet_macaw", "golden_hen", "griffin", "golden_eagle", "swift", "puffin", "albatross", "phoenix":
			finish_kind = Finish.DOWN
		"turtle_hatchlings", "pufferfish", "kappa", "chameleon", "fire_salamander", "baby_dragon", \
				"pangolin", "qilin", "flying_fish", "nessie", "hippocampus", "zaratan":
			finish_kind = Finish.SCALE
		"garden_snail", "frog", "octopus", "tree_frog", "bookworm", "elephant_calf", "glowworm", \
				"manta_ray", "whale_shark", "humpback_calf", "baby_kraken":
			finish_kind = Finish.SATIN
		"ladybug", "hermit_crab", "coconut_crab", "firefly", "honeybee", "ant", "clockwork_mouse", \
				"blue_morpho", "dragonfly", "luna_moth":
			finish_kind = Finish.SHELL
		"jelly_bear", "gummy_worm", "potion_slime":
			finish_kind = Finish.JELLY
	match id:
		"arctic_fox", "yeti", "red_panda", "snowy_owl", "moon_rabbit", "cloud_puppy", "cu_sith", "golden_hen", \
				"ratatoskr", "dormouse", "tanuki", "barn_owl", "raiju":
			fuzz = 1.35
		"okapi", "fawn", "white_stag", "unicorn_foal", "pegasus", "baku", "sea_otter", "mole", "seal_pup", "selkie", \
				"sphinx", "puffin", "penguin", "hummingbird", "swift", "swan", "flamingo", "peacock", "sloth":
			fuzz = 0.7


static var _mat: ShaderMaterial
static var _fur_mat: ShaderMaterial

var parts: Dictionary = {}     # part name -> MeshKit
var pivots: Dictionary = {}    # part name -> Vector3, where it turns


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


## The same skin with its fluff over it, for critters close to the camera.
static func furry_material() -> ShaderMaterial:
	if _fur_mat == null:
		var skin := ShaderMaterial.new()
		skin.shader = SHADER
		skin.set_shader_parameter("fluffy", 1.0)
		var last := skin
		for i in FUR_SHELLS:
			var shell := ShaderMaterial.new()
			shell.shader = FUR_SHADER
			shell.set_shader_parameter("shell_h", (i + 1.0) / FUR_SHELLS)
			last.next_pass = shell
			last = shell
		_fur_mat = skin
	return _fur_mat


## Fluffs up a finished model, or makes it smooth again (it looks the same from afar).
static func fluff_up(model: Node3D, on := true) -> void:
	var shape := model.get_node_or_null("Shape")
	if shape == null:
		return
	for holder in shape.get_children():
		if holder.has_meta("furry"):
			(holder.get_child(0) as MeshInstance3D).material_override = furry_material() if on else material()


## How long fur grows on a shape that is `r` thick: long on a round tummy, short on legs,
## none at all on whiskers and claws.
static func pile(r: float) -> float:
	return clampf((r - 0.045) * 0.15, 0.0, 0.032)


static func _grow(m: MeshKit, from: int, r: float) -> void:
	if m is AnimalPart:
		(m as AnimalPart).grow(from, m.verts.size(), pile(r))


## The MeshKit for one part (made the first time it's asked for).
func part(name := "body") -> MeshKit:
	if not parts.has(name):
		var m := AnimalPart.new()
		m.finish = finish_kind
		m.fuzz = fuzz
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
	var volumes: Array[Transform3D] = []
	for name: String in parts:
		var m: AnimalPart = parts[name]
		volumes.append_array(m.volumes)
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
		mi.mesh = (parts[name] as AnimalPart).bake(volumes)
		mi.material_override = material()
		if (parts[name] as AnimalPart).finish <= Finish.DOWN:
			holder.set_meta("furry", true)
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

## Closed ellipsoid with shared seam and pole vertices. Its normals follow the
## inverse radii, including on very flat shapes like wings and painted spots.
static func blob(m: MeshKit, at: Vector3, r: Vector3, col: Color, under := NONE, rot := Basis.IDENTITY, rings := 8, segs := 14) -> Vector2i:
	var base := m.verts.size()
	var bottom := under if under.a > 0.0 else col.darkened(0.07)
	if rings >= FINE_RINGS and segs >= FINE_SEGS:
		var xf := Transform3D(rot * Basis.from_scale(r), at)
		(m as AnimalPart).volumes.append(xf.affine_inverse())
	var circle := PackedVector2Array()
	for j in segs:
		circle.append(Vector2.from_angle(TAU * j / segs))
	m.add_vertex(at + rot.y * r.y, rot.y, col)
	for i in range(1, rings):
		var lat := PI * i / rings
		var y := cos(lat)
		var rad := sin(lat)
		var tint := bottom.lerp(col, clampf(0.7 + 0.5 * y, 0.0, 1.0))
		for direction in circle:
			var v := Vector3(direction.x * rad, y, direction.y * rad)
			m.add_vertex(at + rot * (v * r), rot * (v / r).normalized(), tint)
	var last := m.add_vertex(at - rot.y * r.y, -rot.y, bottom.lerp(col, 0.2))
	for j in segs:
		var a := base + 1 + j
		var b := base + 1 + (j + 1) % segs
		m.add_tri_idx(base, a, b, rot.y)
		for i in rings - 2:
			var n := m.normals[a] + m.normals[b + segs]
			m.add_tri_idx(a, b, b + segs, n)
			m.add_tri_idx(a, b + segs, a + segs, n)
			a += segs
			b += segs
		m.add_tri_idx(a, b, last, -rot.y)
	_grow(m, base, minf(r.x, minf(r.y, r.z)))
	return Vector2i(base, last + 1)


static func ball(m: MeshKit, at: Vector3, r: float, col: Color, rings := 5, segs := 9) -> void:
	blob(m, at, Vector3.ONE * r, col, col.darkened(0.06), Basis.IDENTITY, rings, segs)


## A smooth oval rim, for glasses and puckered fish mouths.
static func oval(m: MeshKit, at: Vector3, width: float, height: float, radius: float, col: Color) -> void:
	var path := []
	for i in 25:
		var a := TAU * i / 24.0
		path.append(at + Vector3(cos(a) * width, sin(a) * height, 0))
	chain(m, path, radius, radius, col, NONE, 6)


## A rounded stick from `a` to `b`: legs, necks, beaks, antlers.
static func limb(m: MeshKit, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, segs := 9, round_ends := true) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	if round_ends:
		sweep(m, [a, b], [r0, r1], col, NONE, segs)
	else:
		m.cylinder(Transform3D(BuiltLandmark.basis_y(d), a), r0, r1, d.length(), segs, col, true, 1, col)


## A cone from `a` pointing to `b`.
static func cone(m: MeshKit, a: Vector3, b: Vector3, r: float, col: Color, segs := 9) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	m.cylinder(Transform3D(BuiltLandmark.basis_y(d), a), r, 0.0, d.length(), segs, col, true, 1, col)


## A bendy tube through `pts`, from radius r0 to r1. `stripe` paints every other
## segment (a tail's rings, a gummy worm).
static func chain(m: MeshKit, pts: Array, r0: float, r1: float, col: Color, stripe := NONE, segs := 9, every := 2) -> void:
	sweep(m, pts, taper(pts.size(), r0, r1), col, NONE, segs, stripe, every)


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
	# On fur the spot is as thick as the coat is deep: it lies in the fluff, not under it.
	var up := nap_depth(m, r)
	var rng := blob(m, hit[0] - n * size * flat * 0.6, Vector3(size * stretch, size * flat + up, size), col, col, b, 4, 9)
	if up > 0.0:
		(m as AnimalPart).grow(rng.x, rng.y, pile(minf(r.x, minf(r.y, r.z))) * 0.45)
		for i in range(rng.x, rng.y):
			m.normals[i] = (m.normals[i] + n * 2.0).normalized()


## How high something has to lie on a shape of size `r` to show above most of its fur.
static func nap_depth(m: MeshKit, r: Vector3) -> float:
	var skin := m as AnimalPart
	if skin == null or skin.finish > Finish.DOWN:
		return 0.0
	return minf(pile(minf(r.x, minf(r.y, r.z))) * skin.fuzz, FLUFF) * 0.75


## Lifts what was drawn on a furry shape since vertex `from` (a brow, a thin line) up out
## of the fluff.
static func lift(m: MeshKit, from: int, at: Vector3, r: Vector3, rot := Basis.IDENTITY) -> void:
	var up := nap_depth(m, r)
	for i in range(from, m.verts.size()):
		m.verts[i] += (on_blob(at, r, rot.transposed() * (m.verts[i] - at), rot)[1] as Vector3) * up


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

## A continuous curved lens. The last rings wrap round the back of stalk eyes.
## Keep the pupil on the front and stretch the dark edge around the sides.
static func _lens(m: MeshKit, at: Vector3, out: Vector3, r: float, iris: Color, small: bool, snug := false) -> void:
	var o := out.normalized()
	var right := (Vector3.UP if absf(o.y) < 0.99 else Vector3.BACK).cross(o).normalized()
	var up := o.cross(right)
	var sides := 10 if small else 18
	var rings := 6 if small else 8
	var part_mesh := m as AnimalPart
	var start := m.verts.size()
	part_mesh.detail.resize(start)
	for i in rings + 1:
		var angle := PI * i / rings
		var rad := sin(angle)
		var depth := cos(angle)
		for j in sides:
			var a := TAU * j / sides
			var dir := Vector2(cos(a), sin(a))
			var xy := dir * rad
			# Slightly lift the outer corners and taper the upper lid on furry faces.
			var lid := 1.0
			if not small and part_mesh.finish in [Finish.FUR, Finish.DOWN]:
				lid -= 0.055 + 0.15 * xy.x * xy.x
			var p := right * xy.x + up * (xy.y * lid + 0.045 * xy.x * absf(xy.x) * signf(o.x))
			var pos := p * 1.18 + o * (depth * 0.52 + 0.10 if snug else depth * 0.67 + 0.16)
			m.add_vertex(at + pos * r, (p + o * depth * 1.4).normalized(), iris)
			part_mesh.detail.append(dir * (rad if depth >= 0.0 else 1.0 - depth))
	for i in range(1, rings + 1):
		for j in sides:
			var v := start + (i - 1) * sides + j
			var w := start + (i - 1) * sides + (j + 1) % sides
			var n := m.normals[v] + m.normals[w + sides]
			if i > 1:
				m.add_tri_idx(v, w, v + sides, n)
			if i < rings:
				m.add_tri_idx(w, w + sides, v + sides, n)
	part_mesh.coat(start, Finish.BEAD if small else Finish.EYE)


## `snug`: set flat into a cheek. Otherwise it's a whole ball, for eyes on stalks.
static func eye(m: MeshKit, at: Vector3, out: Vector3, r: float, iris := Color(0.36, 0.24, 0.14), snug := false) -> void:
	_lens(m, at, out, r, iris, false, snug)


static func bead(m: MeshKit, at: Vector3, out: Vector3, r: float, col := Color(0.06, 0.05, 0.08)) -> void:
	_lens(m, at, out, r, col, true)


## A pair of eyes on a head: `at` is the right eye (x > 0); the left mirrors it.
static func eyes(m: MeshKit, at: Vector3, r: float, iris := Color(0.36, 0.24, 0.14), look := 0.35, big := true, mid := 0.0) -> void:
	for sx: float in [-1.0, 1.0]:
		var p := Vector3(mid + (at.x - mid) * sx, at.y, at.z)
		var o := Vector3(sx * look, 0.1, 1.0 - look * 0.4)
		if big:
			eye(m, p, o, r, iris, true)
		else:
			bead(m, p, o, r)


static func blush(m: MeshKit, at: Vector3, r: float, mid := 0.0) -> void:
	for sx: float in [-1.0, 1.0]:
		blob(m, Vector3(mid + (at.x - mid) * sx, at.y, at.z), Vector3(r, r * 0.55, r * 0.6), Color(1.0, 0.6, 0.68), Color(1.0, 0.6, 0.68), Basis.IDENTITY, 3, 7)


## Continuous tapered strokes hug the curved face even at the corners.
static func smile(m: MeshKit, c: Vector3, r: Vector3, y: float, w: float, dip: float, br: float, col := INK, split := false) -> void:
	var pts := []
	var widths := []
	for i in 13:
		var t := (i - 6) / 6.0
		var x := t * w * 0.5
		var curve_y := sin(absf(t) * PI) if split else cos(t * PI * 0.5)
		var yy := y - dip * curve_y
		pts.append(c + Vector3(x, yy, front(r, x, yy) + br * 0.18))
		widths.append(br * (0.94 - 0.32 * pow(absf(t), 4)))
	sweep(m, pts, widths, col, NONE, 6)


## A rounded triangular nose with a softly shaded underside.
static func nose(m: MeshKit, at: Vector3, r: float, col := Color(0.25, 0.16, 0.18)) -> void:
	var span := blob(m, at, Vector3(r * 1.26, r * 0.89, r * 0.76), col, col.darkened(0.29), Basis.IDENTITY, 7, 12)
	for i in range(span.x, span.y):
		var p := m.verts[i] - at
		var pit := Vector2(absf(p.x) / r - 0.60, p.y / r + 0.08)
		var nostril := (1.0 - smoothstep(0.14, 0.52, pit.length())) * smoothstep(0.0, 0.45, p.z / r)
		m.verts[i].z -= r * nostril * 0.15
		m.colors[i] = m.colors[i].darkened(0.55 * nostril)
		m.verts[i].x += p.x * p.y * 0.41 / r
		m.normals[i] = (m.normals[i] - Vector3.UP * absf(p.x) * 0.25 / r).normalized()
	(m as AnimalPart).coat(span.x, Finish.LEATHER)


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
	var ez: float = front(r, ex, ey) - er * o.get("sink", 0.41)
	# Tint the skin itself. This follows the cheek in profile and keeps the
	# soft eye socket visible even when a portrait is only a few pixels high.
	var want_eyes: bool = o.get("eyes", true)
	var want_blush: bool = o.get("blush", true)
	var bx: float = hr * o.get("blush_x", 0.6)
	var by := y0 - hr * 0.17
	var cheek := Vector3(bx, by, front(r, bx, by))
	var orbit := Vector3(ex, ey, ez)
	var skin := m as AnimalPart
	var lips := Vector3(0, y0 + float(o.get("mouth_y", -0.3)) * hr, r.z)
	if o.has("mouth_c"):
		lips = (o.mouth_c as Vector3) - c + Vector3(0, 0, (o.mouth_r as Vector3).z)
	for i in m.verts.size():
		var p := m.verts[i] - c
		if p.z < 0.0 or m.normals[i].z <= 0.0:
			continue
		p.x = absf(p.x)
		var tint := m.colors[i]
		if want_eyes:
			var shade := 1.0 - smoothstep(er * 0.85, er * 1.72, p.distance_to(orbit))
			tint = tint.darkened(shade * 0.26)
		if want_blush:
			var d := (p - cheek) * Vector3(0.83, 1.48, 0.7)
			var warmth := 1.0 - smoothstep(0.045 * hr, 0.33 * hr, d.length())
			tint = tint.lerp(Color(1.0, 0.47, 0.48, tint.a), warmth * 0.54)
		m.colors[i] = tint
		# Short velvet round the eyes and mouth, so the fluff never hides its look.
		if skin and i < skin.fluff.size():
			if want_eyes:
				skin.fluff[i] *= smoothstep(er * 0.95, er * 2.1, p.distance_to(orbit))
			skin.fluff[i] *= smoothstep(hr * 0.16, hr * 0.62, p.distance_to(lips))
	if want_eyes:
		eyes(m, c + Vector3(ex, ey, ez), er, o.get("iris", Color(0.36, 0.24, 0.14)), o.get("look", 0.35), o.get("big", true), c.x)
	if o.get("smile", true):
		var w: float = hr * o.get("smile_w", 0.36)
		var col: Color = o.get("mouth_col", INK)
		if o.has("mouth_c"):
			var y: float = o.get("mouth_y", -0.08) * hr
			smile(m, o.mouth_c, o.mouth_r, y, w * 1.16, hr * 0.061, hr * 0.033, col, true)
			var join := []
			for i in 4:
				var yy := lerpf(y, o.mouth_r.y * 0.34, i / 3.0)
				join.append(o.mouth_c + Vector3(0, yy, front(o.mouth_r, 0, yy)))
			chain(m, join, hr * 0.023, hr * 0.021, col, NONE, 5)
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

## A hollow pinna with a padded lip. The same profile can be stretched for
## rabbit ears, or narrowed at the crown for a pointed fox ear.
static func _ear(m: MeshKit, at: Vector3, b: Basis, h: float, w: float, col: Color, inner: Color, point: bool) -> void:
	var start := m.verts.size()
	var lining := inner if inner.a > 0.0 else col.darkened(0.12)
	var sections := [Vector2(0, -0.42), Vector2(0.68, -0.32), Vector2(0.94, -0.13),
		Vector2(1.0, 0.09), Vector2(0.91, 0.3), Vector2(0.77, 0.34),
		Vector2(0.67, 0.24), Vector2(0.5, 0.09), Vector2(0, 0.02)]
	var segs := 16
	for i in sections.size():
		var v: Vector2 = sections[i]
		var tangent: Vector2 = sections[mini(i + 1, sections.size() - 1)] - sections[maxi(i - 1, 0)]
		for j in segs:
			var a := float(j) * TAU / segs
			var x := cos(a) * v.x
			var y := sin(a) * v.x
			var width := 1.0 - 0.56 * y if point else 1.0 + 0.09 * y
			var height := 0.5 * (1.0 + y)
			if point:
				height = 0.26 + y * (0.74 if y > 0 else 0.4)
			var p := Vector3(x * width * w, h * height, w * (v.y - y * y * 0.18))
			var n := Vector3(cos(a) / width, sin(a) * w * 2.0 / h, 0) * tangent.y - Vector3.BACK * tangent.x
			if v.x == 0.0:
				n = Vector3.FORWARD if i == 0 else Vector3.BACK
			var c := col.lightened(0.12) if i in [4, 5] else col
			if i >= 6:
				# Recessed concha at the base, warm thin skin towards the tip.
				var hollow := (0.14 if i == 6 else 0.0) + 0.23 * smoothstep(0.32, 0.82, -y)
				c = lining.darkened(hollow).lightened(maxf(0.0, y) * 0.32)
				p.z -= 0.14 * w * (1.0 - v.x)
			m.add_vertex(at + b * p, b * n.normalized(), c)
		if i == 0:
			continue
		for j in segs:
			var u := start + (i - 1) * segs + j
			var v2 := start + (i - 1) * segs + (j + 1) % segs
			var out := m.normals[u] + m.normals[v2 + segs]
			if i > 1:
				m.add_tri_idx(u, v2, u + segs, out)
			if i < sections.size() - 1:
				m.add_tri_idx(v2, v2 + segs, u + segs, out)


static func ear_point(m: MeshKit, at: Vector3, up: Vector3, fwd: Vector3, h: float, w: float, col: Color, inner := NONE) -> void:
	_ear(m, at, frame(up, fwd), h * 1.1, w, col, inner, true)


static func ear_long(m: MeshKit, at: Vector3, up: Vector3, fwd: Vector3, len: float, w: float, col: Color, inner := NONE) -> void:
	_ear(m, at, frame(up, fwd), len, w, col, inner, false)


static func ear_round(m: MeshKit, at: Vector3, fwd: Vector3, r: float, col: Color, inner := NONE) -> void:
	_ear(m, at - Vector3.UP * r, frame(Vector3.UP, fwd), r * 2.15, r * 1.1, col, inner, false)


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


## A horn from `at` along `dir`, with a raised spiral round it.
static func horn(m: MeshKit, at: Vector3, dir: Vector3, len: float, r: float, col: Color, spiral := NONE) -> void:
	var b := BuiltLandmark.basis_y(dir)
	m.cylinder(Transform3D(b, at), r, r * 0.08, len, 10, col, true, 1, col)
	if spiral.a > 0.0:
		var helix := []
		for k in 25:
			var t := float(k) / 24.0
			var a := t * TAU * 2.5
			var rr := lerpf(r, r * 0.15, t)
			helix.append(at + b * Vector3(cos(a) * rr, t * len * 0.92, sin(a) * rr))
		chain(m, helix, r * 0.24, r * 0.08, spiral, NONE, 6)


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


## Sweep a rounded profile with a parallel-transported frame. The last rings
## share their vertices with the end caps, avoiding seams along a tapered tail.
static func sweep(m: MeshKit, pts: Array, radii: Array, col: Color, tip := NONE, sides := 12, band := NONE, every := 0) -> void:
	var n := pts.size()
	if n < 2:
		return
	var side := Vector3.ZERO
	var base := m.verts.size()
	var cap := 3 if sides > 7 else 2
	for j in range(-cap, n + cap):
		var i := clampi(j, 0, n - 1)
		var prev := maxi(i - 1, 0)
		var next := mini(i + 1, n - 1)
		var axis: Vector3 = pts[next] - pts[prev]
		var t := axis.normalized()
		if t.is_zero_approx():
			t = Vector3.UP
		side -= t * side.dot(t)
		if side.length_squared() < 0.0001:
			side = t.cross(Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT)
		side = side.normalized()
		var up := t.cross(side)
		var k := float(i) / (n - 1)
		var c := col.lerp(tip, smoothstep(0.62, 0.84, k)) if tip.a > 0.0 else col
		if every > 0 and band.a > 0.0 and i % every == every - 1:
			c = band
		var a := (j - i) * PI * 0.5 / cap
		var slope := clampf((radii[prev] - radii[next]) / maxf(axis.length(), 0.0001), -0.85, 0.85)
		var center: Vector3 = pts[i] + t * sin(a) * radii[i]
		var radius: float = cos(a) * radii[i]
		var pole := j == -cap or j == n + cap - 1
		var ring := m.verts.size()
		if pole:
			m.add_vertex(center, t * signf(a), c)
		for s in (0 if pole else sides):
			var phi := TAU * s / sides
			var d := side * cos(phi) + up * sin(phi)
			var normal := (d * cos(a) + t * (sin(a) + slope * cos(a))).normalized()
			m.add_vertex(center + d * radius, normal, c)
		_grow(m, ring, radii[i])
		if j == -cap:
			continue
		if j == 1 - cap:
			for s in sides:
				m.add_tri_idx(base, base + 1 + s, base + 1 + (s + 1) % sides, -t)
			continue
		var row := base + 1 + (j + cap - 2) * sides
		for s in sides:
			var v := row + s
			var w := row + (s + 1) % sides
			if pole:
				m.add_tri_idx(v, w, row + sides, t)
			else:
				var out := m.normals[v] + m.normals[w + sides]
				m.add_tri_idx(v, w, w + sides, out)
				m.add_tri_idx(v, w + sides, v + sides, out)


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


## Curve the ankle back and give the haunches more weight than the shins.
static func _shank(m: MeshKit, hip: Vector3, ankle: Vector3, r: float, col: Color, hoof: bool) -> void:
	var hind := hip.z < 0.0
	var axis := Vector3.BACK * minf(1.35 * r, ankle.distance_to(hip) * 0.31)
	var knee := hip.lerp(ankle, 0.37) + axis * (0.65 if hind else -0.16)
	var hock := hip.lerp(ankle, 0.74) - axis * (0.52 if hind else 0.18)
	var line := smooth([hip, knee, hock, ankle], 2)
	var thick := 1.64 if hind else 1.28
	var thin := 0.63 if hoof else 0.82
	var calf := 1.31 if hind else 1.12
	sweep(m, line, [r * thick, r * thick, r * calf, r, r * thin * 1.1, r * thin, r * 0.92],
		col.darkened(0.06), col.lightened(0.04), 10)


static func leg(m: MeshKit, hip: Vector3, foot: Vector3, r: float, col: Color, paw := NONE) -> void:
	var pc := paw if paw.a > 0.0 else col
	_shank(m, hip, foot + Vector3.UP * r * 0.93, r, col, false)
	var center := foot + Vector3(0, 0.78, 0.31) * r
	blob(m, center, Vector3(1.19, 0.8, 1.36) * r, pc, pc.darkened(0.14), Basis.IDENTITY, 6, 12)
	for i in [-1, 0, 1]:
		var p := foot + Vector3(i * 0.61, 0.55, 1.21 - 0.22 * absf(i)) * r
		blob(m, p, Vector3(0.5, 0.55, 0.67) * r, pc.lightened(0.035), pc.darkened(0.12), Basis.IDENTITY, 4, 7)


static func hoof_leg(m: MeshKit, hip: Vector3, foot: Vector3, r: float, col: Color, hoof: Color) -> void:
	_shank(m, hip, foot + Vector3.UP * r * 1.58, r, col, true)
	var base := m.verts.size()
	var b := Basis.from_scale(Vector3(1.0, 1.0, 1.24))
	m.cylinder(Transform3D(b, foot + Vector3.BACK * r * 0.13), r * 1.15, r * 0.88, r * 1.44, 12, hoof.darkened(0.22), true, 1, hoof)
	blob(m, foot + Vector3.UP * r * 1.4, Vector3(1.02, 0.49, 1.09) * r, hoof.lightened(0.14), hoof, Basis.IDENTITY, 4, 10)
	(m as AnimalPart).coat(base, Finish.LEATHER)


## A bird's thin leg with three toes.
static func bird_leg(m: MeshKit, hip: Vector3, foot: Vector3, r: float, col: Color) -> void:
	limb(m, hip, foot + Vector3(0, r, 0), r, r, col, 6)
	for k in 3:
		var a := (float(k) - 1.0) * 0.55
		limb(m, foot + Vector3(0, r, 0), foot + Vector3(sin(a), 0, cos(a)) * r * 6.0 + Vector3(0, r * 0.6, 0), r * 0.9, r * 0.7, col, 6)
	limb(m, foot + Vector3(0, r, 0), foot + Vector3(0, r * 0.6, -r * 3.5), r * 0.9, r * 0.7, col, 6)


## Tapered vanes with a soft arch and two-tone tips. Also useful for fins.
static func vane(m: MeshKit, at: Vector3, axis: Vector3, normal: Vector3, w: float, depth: float, col: Color, tip: Color, bow := 0.08) -> void:
	var b := frame(axis, normal)
	var len := axis.length()
	var span := blob(m, at + axis * 0.5, Vector3(w, len * 0.5, depth), col, col, b, 7, 10)
	var part_mesh := m as AnimalPart
	part_mesh.detail.resize(span.y)
	for i in range(span.x, span.y):
		var p := b.transposed() * (m.verts[i] - at)
		var t := clampf(p.y / len, 0.0, 1.0)
		# The second coordinate starts at one to separate vanes from plain down.
		part_mesh.detail[i] = Vector2(p.x / w, 1.0 + t)
		var ridge := 1.0 - smoothstep(0.0, 0.86, absf(p.x / w))
		var taper_x := 1.14 - 0.46 * t
		var n := b.transposed() * m.normals[i]
		n.x /= taper_x
		n.y += n.x * 0.46 * p.x / len - n.z * bow * PI * cos(PI * t)
		p.x *= taper_x
		p.z += len * bow * sin(PI * t)
		m.verts[i] = at + b * p
		m.normals[i] = b * n.normalized()
		var c := col.lerp(tip, smoothstep(0.52, 1.0, t))
		m.colors[i] = c.lightened(0.055 * ridge).darkened(0.16 * (1.0 - ridge))


## Overlapping flight feathers and a shorter row of coverts at the shoulder.
static func wing(m: MeshKit, at: Vector3, sx: float, span: float, chord: float, col: Color, tip := NONE, open := 0.0, feathers := 4, rot := Basis.IDENTITY) -> void:
	var tc := tip if tip.a > 0.0 else col.darkened(0.17)
	var spread := open > 0.5
	var face_dir := rot * (Vector3.UP if spread else Vector3(sx, 0, 0))
	var start := m.verts.size()
	for layer in 2:
		var count := feathers if layer == 0 else mini(feathers - 1, 3)
		for k in count:
			var t := float(k) / maxf(count - 1, 1)
			var width := chord * (0.31 if spread else 0.29)
			var length := span * (1.0 - t * 0.32)
			var dir := Vector3(sx, 0.40 - 0.46 * t, 0.09 - 0.95 * t)
			var offset := Vector3(0, 0, -chord * t * 0.2)
			if not spread:
				dir = Vector3(sx * 0.075, 0.04 - 0.53 * t, -1.0)
				offset = Vector3(0, chord * (0.04 - 0.30 * t), 0)
			var shade := col.lerp(tc, 0.42 * t)
			if layer == 1:
				length *= 0.62
				width *= 1.13
				offset += rot.transposed() * face_dir * chord * 0.12
				shade = col.lightened(0.07)
			var edge := tc if layer == 0 else col.lerp(tc, 0.34)
			vane(m, at + rot * offset, rot * dir.normalized() * length, face_dir, width, chord * 0.105, shade, edge)
	(m as AnimalPart).coat(start, Finish.DOWN)


## Fold a continuous, two-sided sail between curved fingers. Each outer bay
## scoops inward between its tips and rises off the plane of the wing.
static func bat_wing(m: MeshKit, at: Vector3, sx: float, span: float, col: Color, skin: Color, lift := 0.35) -> void:
	var elbow := at + Vector3(sx * 0.44, lift * 0.88, -0.08) * span
	var tips := [at + Vector3(sx * 1.07, lift * 1.17, -0.34) * span,
		at + Vector3(sx * 0.85, lift * 0.36, -0.49) * span,
		at + Vector3(sx * 0.51, -0.07, -0.55) * span,
		at + Vector3(sx * 0.08, -0.32, -0.25) * span]
	limb(m, at, elbow, span * 0.058, span * 0.04, col, 8)
	var edges := []
	for i in 4:
		var mid: Vector3 = elbow.lerp(tips[i], 0.52) + Vector3(sx * 0.066, 0.09, 0.01) * span
		var edge := curve(elbow, mid, tips[i], 6)
		edges.append(edge)
		chain(m, edge, span * 0.035, span * 0.012, col, NONE, 6)
	edges.append(curve(elbow, elbow.lerp(at, 0.5), at, 6))
	for bay in 4:
		for side: float in [-1.0, 1.0]:
			var start := m.verts.size()
			for i in 6:
				var t := i / 5.0
				var a: Vector3 = edges[bay][i]
				var b: Vector3 = edges[bay + 1][i]
				var n := (a - elbow).cross(b - elbow).normalized()
				if i == 0:
					n = (edges[bay][1] - elbow).cross(edges[bay + 1][1] - elbow).normalized()
				for j in 7:
					var f := j / 6.0
					var wave := sin(PI * f)
					var v := a.lerp(b, f).lerp(elbow, 0.19 * wave * t * t)
					v += n * span * 0.06 * wave * sin(PI * t)
					var shade := skin.lerp(col, 0.34 * (1.0 - wave)).lightened(wave * 0.13)
					m.add_vertex(v, n * side, shade)
					if i > 0 and j > 0:
						var u := start + i * 7 + j
						m.add_tri_idx(u - 8, u - 1, u, n * side)
						if i > 1:
							m.add_tri_idx(u - 8, u, u - 7, n * side)
			(m as AnimalPart).coat(start, Finish.LEATHER)


## A see-through-looking bug wing: a thin oval from `at` along `dir`, flat side to `up`.
static func bug_wing(m: MeshKit, at: Vector3, dir: Vector3, len: float, w: float, col: Color, up := Vector3.UP) -> void:
	var b := frame(dir, up)
	var depth := maxf(w * 0.065, 0.004)
	blob(m, at + b.y * len * 0.5, Vector3(w, len * 0.5, depth), col.lightened(0.09), col.darkened(0.12), b, 9, 16)
	# Forked veins follow the oval of the membrane.
	for i in [-1, 0, 1]:
		var pts := []
		for j in 7:
			var t := j * 0.134 + 0.05
			var x: float = i * t * 0.77
			var z := depth * sqrt(maxf(0.0, 4.0 * t * (1.0 - t) - x * x))
			pts.append(at + b * Vector3(w * x, t * len, z))
		chain(m, pts, w * 0.032, w * 0.012, col.darkened(0.18), NONE, 4)


## A fish's tail fin, two lobes behind `at` (pointing -Z).
static func fin_tail(m: MeshKit, at: Vector3, size: float, col: Color, upright := true) -> void:
	for s: float in [-1.0, 1.0]:
		var dir := Vector3(0, s * 0.75, -1.0).normalized() if upright else Vector3(s * 0.75, 0, -1.0).normalized()
		var b := frame(dir, Vector3.RIGHT if upright else Vector3.UP)
		vane(m, at - dir * size * 0.15, dir * size * 1.22, b.z, size * 0.34, size * 0.084, col, col.lightened(0.21), 0.035)


## A flat fin from `at` along `dir`, its flat side facing `n`.
static func fin(m: MeshKit, at: Vector3, dir: Vector3, len: float, w: float, col: Color, n := Vector3.RIGHT) -> void:
	var b := frame(dir, n)
	vane(m, at - b.y * len * 0.08, b.y * len * 1.12, n, w, w * 0.21, col, col.lightened(0.16), 0.035)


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
	var hr: float = p.get("head", 0.3) * 1.065
	var sn: float = p.get("snout", 0.12)
	var neck: float = p.get("neck", 0.1)
	var head_col: Color = p.get("head_col", col)
	var standing: bool = p.get("standing", false)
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
			var hip := Vector3(fx * W * 0.245, cy - H * 0.06, fz * L * 0.3)
			var foot := Vector3(fx * W * 0.3, 0.0, fz * L * 0.31 + (0.02 if fz > 0 else 0.0))
			if standing:
				# Let the upper leg merge with the ribs. A light step separates
				# left and right paws without moving any of the soles off the floor.
				hip.y += 0.108 * H
				foot.z += (fx * fz * 0.036 + fz * 0.014) * L
				foot.x *= 0.90
			leg(body, hip, foot, lr, p.get("leg_col", col), paw)
	var neck_at := Vector3(0, cy + H * 0.22, L * 0.4)
	var head_c := neck_at + Vector3(0, neck + hr * 0.45, hr * 0.55 + neck * 0.3)
	if standing:
		# Withers run into the back of the skull. Turn at the upper neck,
		# so a sideways glance never leaves a gap behind the cheek.
		head_c.z += L * 0.048
		var shoulder := Vector3(0, cy + H*0.095, L*0.286)
		neck_at = head_c - Vector3(0, hr*0.32, hr*0.53)
		limb(body, shoulder, neck_at, W*0.435, W*0.35, col, 14)
	pivot("head", neck_at)
	var h := part("head")
	if not standing and neck > 0.04:
		limb(h, neck_at, head_c + Vector3(0, -hr * 0.3, -hr * 0.2), p.get("neck_r", W * 0.26), hr * 0.5, col, 10)
	var head_rng := blob(h, head_c, Vector3(hr, hr * 0.92, hr * 0.94), head_col, p.get("head_under", belly), Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = Vector3(hr, hr * 0.92, hr * 0.94)
	if species in ["bunny", "moon_rabbit", "wolpertinger", "arctic_fox", "red_squirrel", "ratatoskr", "cu_sith"]:
		forelock(h, head_c, o.head_r, head_col, 0.93)
	var tip := head_c + Vector3(0, -hr * 0.1, hr * 0.94)
	if sn > 0.0:
		var mr := Vector3(hr * 0.51, hr * 0.38, sn * 0.45 + hr * 0.26)
		var mc := head_c + Vector3(0, -hr * 0.3, hr * 0.68 + sn * 0.36)
		var muzzle: Color = p.get("muzzle", belly)
		blob(h, mc, mr, muzzle, muzzle.darkened(0.09), Basis.IDENTITY, 10, 18)
		tip = mc + Vector3(0, mr.y * 0.4, front(mr, 0.0, mr.y * 0.4))
		nose(h, tip, hr * 0.112, p.get("nose", Color(0.25, 0.16, 0.18)))
		if species in ["bunny", "moon_rabbit", "wolpertinger", "sugar_glider", "red_squirrel", "ratatoskr", "house_mouse", "clockwork_mouse", "arctic_fox", "cait_sith", "snow_leopard", "jaguar", "kitsune", "red_panda", "sphinx"]:
			whiskers(h, mc, mr, hr * 0.79, Color("#fff2e2") if head_col.v < 0.92 else Color("#b89997"))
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
	var hr: float = p.get("head", R * 0.62) * 1.08
	var body := part("body")
	var cy := lg + R * 0.95
	var tilt := Basis(Vector3.RIGHT, -up * 0.9)
	var sh_k: Vector3 = p.get("shape", Vector3(0.86, 1.0, 1.18))
	var body_r := R * sh_k
	var family := species == "duck"
	var body_rng := blob(body, Vector3(0, cy, 0), body_r, col, belly, tilt, 11 if family else FINE_RINGS, 18 if family else FINE_SEGS)
	if lg > 0.0:
		for sx: float in [-1.0, 1.0]:
			bird_leg(body, Vector3(sx * R * 0.35, cy - R * 0.7, R * 0.05), Vector3(sx * R * 0.38, 0, R * 0.12), p.get("leg_r", 0.025), p.get("leg_col", Color(1.0, 0.62, 0.25)))
	var neck_at := Vector3(0, cy + R * 0.55, R * 0.5) + Vector3(0, up * R * 0.3, -up * R * 0.3)
	var head_c := neck_at + Vector3(0, hr * 0.7 + p.get("neck", 0.0), hr * 0.35)
	pivot("head", neck_at)
	var h := part("head")
	if p.get("neck", 0.0) > 0.05:
		limb(h, neck_at, head_c, R * 0.32, hr * 0.6, p.get("head_col", col), 10)
	var head_rng := blob(h, head_c, Vector3(hr, hr * 0.95, hr), p.get("head_col", col), p.get("head_under", belly), Basis.IDENTITY, 12 if family else FINE_RINGS, 20 if family else FINE_SEGS)
	if species in ["duck", "robin", "sandpiper", "pelican", "raven", "nightingale", "woodpecker", "scarlet_macaw", "golden_eagle", "swift", "albatross"]:
		var crown: Color = p.get("head_col", col)
		forelock(h, head_c, Vector3(hr, hr * 0.95, hr), Color("#db2934") if species == "woodpecker" else crown)
	var bk: String = p.get("beak", "short")
	var bcol: Color = p.get("beak_col", Color(1.0, 0.68, 0.22))
	var bl: float = p.get("beak_len", hr * 0.7)
	var b0 := head_c + Vector3(0, -hr * 0.1, hr * 0.85)
	var beak_start := h.verts.size()
	match bk:
		"none":
			pass
		"flat":
			for side in [-1, 1]:
				var offset := Vector3(0, hr * (side * 0.066 - 0.05), bl * 0.45)
				var bill := bcol if side > 0 else bcol.darkened(0.20)
				blob(h, b0 + offset, Vector3(hr * 0.44, hr * 0.101, bl * 0.57), bill, bill.darkened(0.15))
				ball(h, b0 + Vector3(hr * side * 0.17, hr * 0.10, bl * 0.39), hr * 0.042, bcol.darkened(0.38), 3, 6)
		"big":
			blob(h, b0 + Vector3(0, -hr * 0.05, bl * 0.48), Vector3(hr * 0.42, hr * 0.48, bl * 0.55), bcol, p.get("beak_under", bcol.darkened(0.1)))
		_:
			var hook := bk == "hook"
			var rad: float = hr * p.get("beak_r", 0.3 if hook else 0.25)
			var bend := -0.44 if hook else -0.10
			var bill := curve(b0, b0 + Vector3(0, rad * 0.48, bl * 0.87), b0 + Vector3(0, bend * bl, bl), 7)
			sweep(h, bill, taper(bill.size(), rad, rad * 0.08), bcol, bcol.darkened(0.17), 12)
			var base := b0 - Vector3.UP * rad * 0.44
			limb(h, base, b0 + Vector3(0, bend * bl - rad * 0.11, bl * 0.81), rad * 0.81, rad * 0.13, bcol.darkened(0.24))
	if h.verts.size() > beak_start:
		(h as AnimalPart).coat(beak_start, Finish.LEATHER)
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
			vane(t, tail_at - dir * tl * 0.22, dir * tl * 1.31, Vector3.UP, R * 0.21, R * 0.055, tc, tc.darkened(0.2))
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
			var z := R * (0.78 - k * 0.53)
			var hip := Vector3(sx * R * 0.3, cy - R * 0.1, z)
			var knee := Vector3(sx * R * 0.85, cy + R * 0.05, z - (k - 1) * R * 0.15)
			var foot := Vector3(sx * R * 1.05, 0.02, z - (k - 1) * R * 0.3)
			var toe := foot + Vector3(sx * R * 0.04, -0.003, R * 0.08)
			var line := smooth([hip, knee, foot, toe], 2)
			sweep(body, line, taper(line.size(), R * 0.068, R * 0.04), dark, NONE, 7)
	var hc := Vector3(0, cy + R * 0.12, R * 1.08)
	pivot("head", Vector3(0, cy, R * 0.9))
	var h := part("head")
	var hr: float = p.get("head", R * 0.42) * 1.105
	blob(h, hc, Vector3(hr, hr * 0.92, hr * 0.9), p.get("head_col", dark))
	var o: Dictionary = (p.get("face", {}) as Dictionary).duplicate()
	o["head_r"] = Vector3(hr, hr * 0.92, hr * 0.9)
	o["eye"] = o.get("eye", 0.315)
	o["eye_x"] = o.get("eye_x", 0.5)
	o["iris"] = o.get("iris", Color("#5aa9c5"))
	o["mouth_col"] = o.get("mouth_col", Color("#ffe6c8"))
	o["mouth_y"] = -0.36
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
			blob(body, Vector3(sx * r.x * 0.42, lift + r.y * 0.16, r.z * 0.49), Vector3(r.x * 0.26, r.y * 0.24, r.z * 0.32), p.get("foot", col.darkened(0.05)))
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
	var hr: float = p.get("head", 0.3) * 1.07
	var body := part("body")
	var c := Vector3(0, lg + r.y, 0)
	var body_rng := blob(body, c, r, col, col, Basis.IDENTITY, FINE_RINGS, FINE_SEGS)
	if p.get("bib", true):
		# A tummy of its own set into the front: a clean oval edge, where a painted one
		# blurs grey (a penguin's white front on black).
		blob(body, c + Vector3(0, -r.y * 0.06, r.z * 0.4), Vector3(r.x * 0.8, r.y * 0.86, r.z * 0.68), belly, belly.darkened(0.04), Basis.IDENTITY, 14, 22)
		# No dark hairs through the edge of a white tummy.
		var coat := body as AnimalPart
		for i in range(body_rng.x, mini(body_rng.y, coat.fluff.size())):
			var q := (body.verts[i] - c - Vector3(0, -r.y * 0.06, r.z * 0.4)) / Vector3(r.x * 0.8, r.y * 0.86, r.z * 0.68)
			coat.fluff[i] *= smoothstep(1.02, 1.32, q.length())
	for sx: float in [-1.0, 1.0]:
		var hip := Vector3(sx * r.x * 0.45, lg + r.y * 0.35, r.z * 0.1)
		leg(body, hip, Vector3(sx * r.x * 0.5, 0.0, r.z * 0.25), p.get("leg_r", r.x * 0.24), col, p.get("foot", col))
		if not p.get("arms", true):
			continue
		var sh := c + Vector3(sx * r.x * 0.88, r.y * 0.45, 0)
		var hand: Vector3 = sh + p.get("arm", Vector3(sx * r.x * 0.25, -r.y * 0.75, r.z * 0.45)) * Vector3(sx if p.has("arm") else 1.0, 1, 1)
		var arm_r: float = p.get("arm_r", r.x * 0.2)
		var elbow := sh.lerp(hand, 0.52) + Vector3(sx * arm_r, 0, -arm_r * 0.64)
		var arm := curve(sh, elbow, hand, 6)
		sweep(body, arm, taper(6, arm_r * 1.21, arm_r * 0.88), col, NONE, 10)
		var glove: Color = p.get("hand", col)
		blob(body, hand, Vector3(1.1, 1.27, 1.1) * arm_r, glove, glove.darkened(0.1), Basis.IDENTITY, 6, 10)
		ball(body, hand + Vector3(-sx * 0.7, 0.2, 0.69) * arm_r, arm_r * 0.58, glove)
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
		var sizes := taper(line.size(), hr * 0.26, hr * 0.05)
		sweep(body, line, sizes, col, p.get("tip", NONE), 10)
		if wave.has(k):
			for i in range(4, 11, 2):
				var tangent: Vector3 = (line[i + 1] - line[i - 1]).normalized()
				var toward := (Vector3.BACK - tangent * tangent.z).normalized()
				var cup: Vector3 = line[i] + toward * sizes[i] * 0.92
				var rad: float = sizes[i] * 0.50
				blob(body, cup, Vector3(rad, rad * 0.4, rad), under, under, frame(toward, tangent), 4, 8)
				ball(body, cup + toward * rad * 0.26, rad * 0.35, col, 3, 6)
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


## Curved, tapered whiskers rooted in the actual muzzle surface.
static func whiskers(m: MeshKit, c: Vector3, r: Vector3, reach: float, col: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var x := sx * r.x * (0.59 + 0.04 * (i % 2))
			var y := r.y * (0.11 - 0.22 * i)
			var p := c + Vector3(x, y, front(r, x, y))
			var end := p + Vector3(sx, 0.14 - 0.175 * i, -0.21) * reach
			var mid := p.lerp(end, 0.5) + Vector3(0, 0.064, 0.109) * reach
			chain(m, curve(p, mid, end, 6), reach * 0.014, reach * 0.003, col, NONE, 4)


## A small cluster of swept locks that grows out of the crown.
static func forelock(m: MeshKit, c: Vector3, r: Vector3, col: Color, amount := 1.0) -> void:
	for i: int in [-1, 0, 1]:
		var start := c + r * Vector3(i * 0.105, 0.83, 0.2)
		var len := amount * r.y * (0.48 - absf(i) * 0.095)
		var axis := Vector3(0.31 + i * 0.24, 0.61, -0.64).normalized()
		vane(m, start, axis * len, Vector3.BACK, r.x * 0.106, r.y * 0.103, col, col.lightened(0.18), 0.095)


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
		var middle := blob(m, (hit[0] as Vector3) + nn * (s * 0.09 + nap_depth(m, r)), Vector3(s * 0.55, s * 0.05, s * 0.55), coat.darkened(0.06), coat.darkened(0.06), frame(nn, Vector3.UP if absf(nn.y) < 0.9 else Vector3.BACK), 4, 8)
		if nap_depth(m, r) > 0.0:
			(m as AnimalPart).grow(middle.x, middle.y, pile(minf(r.x, minf(r.y, r.z))) * 0.45)
