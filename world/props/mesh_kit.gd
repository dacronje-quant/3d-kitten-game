class_name MeshKit
extends RefCounted
## Tiny builder for low-poly, vertex-coloured meshes (no textures). Every prop,
## platform and landmark is assembled from these shapes and drawn with one
## shared material, which keeps draw calls and memory low on the Tab S9.

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
## Per-vertex colour noise (0 = flat colour). Gives surfaces a hand-painted wobble.
var jitter := 0.06
## Shapes added while this is on make room for the camera: each shrinks away as the
## camera comes up to it instead of filling the whole view. For treetops, bushes and
## other soft things nobody stands on or bumps into.
var shy := false
var _pivots := PackedFloat32Array()   # per vertex: the middle of its shape and its size

const WORLD_SHADER := preload("res://world/props/stylized_world.gdshader")
const WORLD_SHADER_2S := preload("res://world/props/stylized_world_2s.gdshader")
const WORLD_SHADER_SHY := preload("res://world/props/stylized_world_shy.gdshader")
const FOLIAGE_SHADER := preload("res://world/props/foliage_sway.gdshader")
## Baked by tools/make_textures.gd: painterly blotches, pebbly cells and grain.
const DETAIL_TEX := preload("res://world/props/detail_noise.png")

static var _material: ShaderMaterial
static var _material_cull_off: ShaderMaterial
static var _material_shy: ShaderMaterial
static var _foliage_mat: ShaderMaterial


static func material(double_sided := false) -> Material:
	if _material == null:
		_material = _world_mat(WORLD_SHADER)
		_material_cull_off = _world_mat(WORLD_SHADER_2S)
	return _material_cull_off if double_sided else _material


## For the shapes that make room for the camera (see `shy`).
static func shy_material() -> ShaderMaterial:
	if _material_shy == null:
		_material_shy = _world_mat(WORLD_SHADER_SHY)
		_material_shy.set_shader_parameter("night_amount", (material() as ShaderMaterial).get_shader_parameter("night_amount"))
	return _material_shy


## Tells the world's materials how dark it is (0 = day, 1 = night).
static func set_night(amount: float) -> void:
	for m: ShaderMaterial in [material(), material(true), shy_material()]:
		m.set_shader_parameter("night_amount", amount)
	GrassCarpet.set_night(amount)


static func _world_mat(sh: Shader) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("detail_tex", DETAIL_TEX)
	return sm


static func foliage_material() -> ShaderMaterial:
	if _foliage_mat == null:
		_foliage_mat = ShaderMaterial.new()
		_foliage_mat.shader = FOLIAGE_SHADER
		_foliage_mat.set_shader_parameter("detail_tex", DETAIL_TEX)
	return _foliage_mat


static func hash3(p: Vector3) -> float:
	var h := sin(p.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453
	return h - floorf(h)


func _col(c: Color, p: Vector3) -> Color:
	if jitter <= 0.0:
		return c
	var k := 1.0 + (hash3(p.snappedf(0.01)) - 0.5) * 2.0 * jitter
	return Color(c.r * k, c.g * k, c.b * k, c.a)


func add_vertex(p: Vector3, n: Vector3, c: Color) -> int:
	verts.append(p)
	normals.append(n)
	colors.append(_col(c, p))
	return verts.size() - 1


## The shape made of the vertices from `base` on is done.
func _shape_done(base: int) -> void:
	if not shy:
		return
	for i in range(_pivots.size(), base * 4):
		_pivots.append(0.0)
	var box := AABB(verts[base], Vector3.ZERO)
	for i in range(base + 1, verts.size()):
		box = box.expand(verts[i])
	var c := box.get_center()
	var r := 0.0
	for i in range(base, verts.size()):
		r = maxf(r, c.distance_to(verts[i]))
	# (A long thing that lies or leans would be gone long before the camera touches it.)
	if box.get_shortest_axis_size() < 0.02 or r > 3.4 or r > 2.2 * box.get_shortest_axis_size() and r > 1.2 and box.size.y > 1.6 * maxf(box.size.x, box.size.z):
		r = 0.0
	for i in range(base, verts.size()):
		_pivots.append_array([c.x, c.y, c.z, r])


## The same for a tube (a trunk, a chute), where every ring of vertices has a middle of its
## own: it gets thinner where the camera is, like a straw that is squeezed. `upright`: the
## whole height of it at once, so a trunk needs no more than two rings.
func pivot(from: int, middle: Vector3, size: float, upright := false) -> void:
	for i in range(_pivots.size(), from * 4):
		_pivots.append(0.0)
	for i in range(_pivots.size() / 4, verts.size()):
		_pivots.append_array([middle.x, middle.y, middle.z, -size if upright else size])


## The same for an upright thing made by hand (a door, a step): all vertices from `from` on.
func make_room(from: int) -> void:
	var box := AABB(verts[from], Vector3.ZERO)
	for i in range(from + 1, verts.size()):
		box = box.expand(verts[i])
	var c := box.get_center()
	var size := Vector2(box.size.x, box.size.z).length() * 0.5
	_pivots.resize(mini(_pivots.size(), from * 4))
	for i in range(_pivots.size(), from * 4):
		_pivots.append(0.0)
	for i in range(from, verts.size()):
		_pivots.append_array([c.x, verts[i].y, c.z, -size])


## Vertices from `from` on move along with these others.
func pivot_like(from: int, others: Array[int]) -> void:
	for i in others.size():
		for k in 4:
			_pivots.append(_pivots[others[i] * 4 + k])
	assert(_pivots.size() == (from + others.size()) * 4)


## Adds a triangle facing `n` (Godot draws clockwise triangles as front faces).
func add_tri_idx(a: int, b: int, c: int, n: Vector3) -> void:
	var cr := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if cr.dot(n) > 0.0:
		indices.append_array([a, c, b])
	else:
		indices.append_array([a, b, c])


func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, n := Vector3.ZERO) -> void:
	var fn := (b - a).cross(c - a).normalized()
	if n != Vector3.ZERO and fn.dot(n) < 0.0:
		fn = -fn
	var ia := add_vertex(a, fn, col)
	var ib := add_vertex(b, fn, col)
	var ic := add_vertex(c, fn, col)
	add_tri_idx(ia, ib, ic, fn)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n := Vector3.ZERO) -> void:
	var fn := (b - a).cross(c - a).normalized()
	if fn == Vector3.ZERO:
		fn = (c - a).cross(d - a).normalized()
	if n != Vector3.ZERO and fn.dot(n) < 0.0:
		fn = -fn
	var ia := add_vertex(a, fn, col)
	var ib := add_vertex(b, fn, col)
	var ic := add_vertex(c, fn, col)
	var id := add_vertex(d, fn, col)
	add_tri_idx(ia, ib, ic, fn)
	add_tri_idx(ia, ic, id, fn)


## Axis-aligned (in `xf`) box centred on xf.origin.
func box(xf: Transform3D, size: Vector3, col: Color, top_col := Color(0, 0, 0, 0)) -> void:
	var h := size * 0.5
	var c := [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
	]
	for i in c.size():
		c[i] = xf * c[i]
	var faces := [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]
	var dirs := [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN]
	for i in 6:
		var f: Array = faces[i]
		var fc := top_col if (i == 4 and top_col.a > 0.0) else (col.darkened(0.16) if i == 5 else col)
		quad(c[f[0]], c[f[1]], c[f[2]], c[f[3]], fc, xf.basis * (dirs[i] as Vector3))


## Tapered tube from xf.origin upward (local +Y) with optional caps.
## `bend` offsets the top sideways (local X) for a gentle curve.
func cylinder(xf: Transform3D, r0: float, r1: float, h: float, segs: int, col: Color,
		caps := true, rings := 1, top_col := Color(0, 0, 0, 0), wobble := 0.0, bend := 0.0) -> void:
	var base := verts.size()
	var tc := top_col if top_col.a > 0.0 else col
	var base_c := col.darkened(0.11) if top_col.a == 0.0 else col
	var thick := maxf(r0, r1) * xf.basis.x.length()
	var tall := h * xf.basis.y.length()
	var pole := shy and tall > thick * 3.0 and thick < 1.4 and tall < 9.0 and xf.basis.y.normalized().y > 0.9
	for j in rings + 1:
		var t := float(j) / rings
		var r := lerpf(r0, r1, t)
		var y := h * t
		var off := Vector3(bend * t * t, 0.0, 0.0)
		for i in segs + 1:
			var a := TAU * float(i % segs) / segs
			var w := 1.0 + wobble * (hash3(Vector3(i % segs, j, 3.1)) - 0.5) * 2.0
			var p := Vector3(cos(a) * r * w, y, sin(a) * r * w) + off
			var slope := (r0 - r1) / maxf(h, 0.001)
			var n := Vector3(cos(a), slope, sin(a)).normalized()
			add_vertex(xf * p, (xf.basis * n).normalized(), base_c.lerp(tc, t))
		if pole:
			pivot(base + j * (segs + 1), xf * (Vector3(0, y, 0) + off), thick, true)
	for j in rings:
		for i in segs:
			var a := base + j * (segs + 1) + i
			var b := a + 1
			var c := a + segs + 1
			var d := c + 1
			var n := normals[a]
			add_tri_idx(a, b, d, n)
			add_tri_idx(a, d, c, n)
	if caps:
		for end in 2:
			var y := 0.0 if end == 0 else h
			var r := r0 if end == 0 else r1
			if r <= 0.0001:
				continue
			var n := xf.basis * (Vector3.DOWN if end == 0 else Vector3.UP)
			var off := Vector3(bend if end == 1 else 0.0, 0.0, 0.0)
			var cap_c := col.darkened(0.16) if end == 0 else tc
			var cc := add_vertex(xf * (Vector3(0, y, 0) + off), n.normalized(), cap_c)
			var first := verts.size()
			for i in segs:
				var a := TAU * float(i) / segs
				add_vertex(xf * (Vector3(cos(a) * r, y, sin(a) * r) + off), n.normalized(), cap_c)
			for i in segs:
				add_tri_idx(cc, first + i, first + (i + 1) % segs, n)
			if pole:
				pivot(cc, xf * (Vector3(0, y, 0) + off), thick, true)
	if not pole:
		_shape_done(base)


## Lumpy sphere (smooth normals). `squash` scales Y.
func sphere(xf: Transform3D, r: float, col: Color, rings := 8, segs := 12,
		lump := 0.0, seed := 0.0, squash := 1.0, bottom_col := Color(0, 0, 0, 0)) -> void:
	var base := verts.size()
	var bc := bottom_col if bottom_col.a > 0.0 else col.darkened(0.14)
	for j in rings + 1:
		var v := float(j) / rings
		var phi := PI * v
		for i in segs + 1:
			var th := TAU * float(i % segs) / segs
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var k := 1.0
			if lump > 0.0:
				var key := Vector3(i % segs if j != 0 and j != rings else 0, j, seed)
				k += lump * (hash3(key) - 0.5) * 2.0
			var p := Vector3(d.x, d.y * squash, d.z) * r * k
			add_vertex(xf * p, (xf.basis * Vector3(d.x, d.y / squash, d.z)).normalized(), bc.lerp(col, clampf(d.y * 0.5 + 0.7, 0.0, 1.0)))
	for j in rings:
		for i in segs:
			var a := base + j * (segs + 1) + i
			var b := a + 1
			var c := a + segs + 1
			var e := c + 1
			var n := normals[a] + normals[e]
			if j != 0:
				add_tri_idx(a, b, e, n)
			if j != rings - 1:
				add_tri_idx(a, e, c, n)
	_shape_done(base)


## A ball of leaves (a treetop, a bush): a lumpy sphere like the one above, tiled with
## leaves that stick up a little from it. They are lit like the ball they are on, so it looks
## soft and full, not spiky. `size`: how long a leaf is, in parts of the radius.
func leaf_ball(xf: Transform3D, r: float, col: Color, leaves := 54, size := 0.36,
		lump := 0.12, seed := 0.0, squash := 0.85) -> void:
	var base := verts.size()
	var was_shy := shy
	shy = false
	var under := col.darkened(0.30).lerp(Color(0.16, 0.34, 0.36), 0.18)
	sphere(xf, r * 0.94, col.darkened(0.12), 6, 10, lump, seed, squash, under)
	shy = was_shy
	for k in leaves:
		# Evenly all over it (a sunflower's pattern wound round a ball), each a bit off its place.
		var h1 := hash3(Vector3(k, seed, 1.7))
		var h2 := hash3(Vector3(k, seed, 5.3))
		var h3 := hash3(Vector3(seed, k, 9.1))
		var y := 1.0 - 2.0 * (k + 0.5) / leaves
		var th := k * 2.399963 + h1 * 0.9
		var flat := sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(flat * cos(th), y, flat * sin(th))
		var at := Vector3(d.x, d.y * squash, d.z) * r * (0.92 + 0.10 * h2)
		# It hangs: its tip points down along the ball and away from it.
		var down := (Vector3.DOWN - d * Vector3.DOWN.dot(d))
		if down.length() < 0.2:
			down = Vector3(cos(th), 0.0, sin(th))
		down = down.normalized().rotated(d, (h3 - 0.5) * 1.7)
		var side := down.cross(d).normalized()
		var long := r * size * (0.75 + 0.5 * h2)
		var wide := long * 0.36
		var tip := at + down * long * 0.72 + d * long * 0.34
		var up := at - down * long * 0.34 - d * long * 0.02
		var mid := at + d * long * 0.17
		var light := clampf(d.y * 0.5 + 0.6, 0.0, 1.0)
		var c := under.lerp(col.lightened(0.05 + 0.10 * h3), light)
		var ct := under.lerp(col.lightened(0.18).lerp(Color(0.86, 0.92, 0.42), 0.16), light)
		var n := (xf.basis * Vector3(d.x, d.y / squash, d.z)).normalized()
		var a := add_vertex(xf * up, n, c.darkened(0.10))
		var b := add_vertex(xf * (mid - side * wide), n, c)
		var e := add_vertex(xf * tip, (n + (xf.basis * down).normalized() * 0.35).normalized(), ct)
		var f := add_vertex(xf * (mid + side * wide), n, c)
		add_tri_idx(a, b, e, n)
		add_tri_idx(a, e, f, n)
	_shape_done(base)


## A dome (the top half of a squashed sphere) rising from xf.origin: radius `r`,
## height `h`, with a flat bottom cap. Mushroom caps, cake tops.
func dome(xf: Transform3D, r: float, h: float, col: Color, rings := 6, segs := 16, rim_col := Color(0, 0, 0, 0)) -> void:
	var base := verts.size()
	var rc := rim_col if rim_col.a > 0.0 else col.darkened(0.09)
	for j in rings + 1:
		var phi := PI * 0.5 * float(j) / rings
		for i in segs + 1:
			var th := TAU * float(i % segs) / segs
			var p := Vector3(cos(th) * cos(phi) * r, sin(phi) * h, sin(th) * cos(phi) * r)
			var n := Vector3(cos(th) * cos(phi) / r, sin(phi) / maxf(h, 0.001), sin(th) * cos(phi) / r).normalized()
			add_vertex(xf * p, (xf.basis * n).normalized(), rc.lerp(col, float(j) / rings))
	for j in rings:
		for i in segs:
			var a := base + j * (segs + 1) + i
			var b := a + 1
			var c := a + segs + 1
			var d := c + 1
			var n := normals[a] + normals[d]
			add_tri_idx(a, b, d, n)
			if j != rings - 1:
				add_tri_idx(a, d, c, n)
			else:
				add_tri_idx(a, d, c, n)
	var cc := add_vertex(xf.origin, (xf.basis * Vector3.DOWN).normalized(), rc.darkened(0.2))
	for i in segs:
		add_tri_idx(cc, base + i, base + i + 1, xf.basis * Vector3.DOWN)
	_shape_done(base)


## A ball of radius 1 put at `at`, squashed as that says, and smooth however much it is squashed.
func ball(at: Transform3D, col: Color, rings := 4, segs := 8) -> void:
	var from := verts.size()
	sphere(at, 1.0, col, rings, segs, 0.0, 0.0, 1.0, col.darkened(0.06))
	var back := at.affine_inverse()
	var turn := at.basis.inverse().transposed()
	for i in range(from, verts.size()):
		normals[i] = (turn * (back * verts[i])).normalized()


## A round tube along `line`.
func tube(line: PackedVector3Array, r: float, col: Color, sides: int) -> void:
	var up := HairMesh.ups(line, 0, Vector3.UP if absf(HairMesh.along(line, 0).y) < 0.9 else Vector3.BACK)
	var base := verts.size()
	for i in line.size():
		var e := HairMesh.along(line, i).cross(up[i])
		for j in sides + 1:
			var a := TAU * (j % sides) / sides
			var n := e * cos(a) + up[i] * sin(a)
			add_vertex(line[i] + n * r, n, col)
	for i in line.size() - 1:
		for j in sides:
			var a := base + i * (sides + 1) + j
			var b := a + sides + 1
			var n := normals[a] + normals[b + 1]
			add_tri_idx(a, a + 1, b + 1, n)
			add_tri_idx(a, b + 1, b, n)


## Everything in another kit, put at `at`.
func add(kit: MeshKit, at: Transform3D) -> void:
	var base := verts.size()
	var turn := at.basis.orthonormalized()
	for i in kit.verts.size():
		verts.append(at * kit.verts[i])
		normals.append(turn * kit.normals[i])
		colors.append(kit.colors[i])
	for i in kit.indices:
		indices.append(base + i)
	_shape_done(base)


## A basis whose +Z points to `out`, turned round it.
static func facing(out: Vector3, turn := 0.0) -> Basis:
	var x := (Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).cross(out).normalized()
	return Basis(x, out.cross(x).normalized(), out) * Basis(Vector3.BACK, turn)


## Triangular prism (a roof): width along X, peak height Y, length along Z. Base at xf.origin.
func prism(xf: Transform3D, size: Vector3, col: Color, end_col := Color(0, 0, 0, 0)) -> void:
	var w := size.x * 0.5
	var l := size.z * 0.5
	var ec := end_col if end_col.a > 0.0 else col
	var p := func(v: Vector3) -> Vector3: return xf * v
	var a0: Vector3 = p.call(Vector3(-w, 0, -l))
	var b0: Vector3 = p.call(Vector3(w, 0, -l))
	var c0: Vector3 = p.call(Vector3(0, size.y, -l))
	var a1: Vector3 = p.call(Vector3(-w, 0, l))
	var b1: Vector3 = p.call(Vector3(w, 0, l))
	var c1: Vector3 = p.call(Vector3(0, size.y, l))
	var up := xf.basis.y
	var sx := xf.basis.x
	quad(a0, c0, c1, a1, col, up - sx * 0.5)
	quad(b0, b1, c1, c0, col, up + sx * 0.5)
	tri(a0, b0, c0, ec, -xf.basis.z)
	tri(a1, c1, b1, ec, xf.basis.z)
	quad(a0, a1, b1, b0, col.darkened(0.3), -up)


func commit(mesh: ArrayMesh = null) -> ArrayMesh:
	var m := mesh if mesh else ArrayMesh.new()
	if verts.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices
	if _pivots.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, material())
		return m
	for i in range(_pivots.size(), verts.size() * 4):
		_pivots.append(0.0)
	arr[Mesh.ARRAY_CUSTOM0] = _pivots
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(m.get_surface_count() - 1, shy_material())
	return m


## The collision of a mat or a pad lying on the ground: she walks up its gentle edge and
## stands on it, not in it.
static func low_step(size: Vector2, height: float, is_round := false) -> StaticBody3D:
	var pts := PackedVector3Array()
	var rim := height * 2.5
	for i in (16 if is_round else 4):
		var d := Vector2.from_angle(TAU * i / 16.0) if is_round else Vector2(1 if i & 1 else -1, 1 if i & 2 else -1)
		var top := d * size * 0.5
		var foot := top + d * rim
		pts.append(Vector3(top.x, height, top.y))
		pts.append(Vector3(foot.x, 0.0, foot.y))
		pts.append(Vector3(foot.x, -0.2, foot.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shape
	var body := StaticBody3D.new()
	body.name = "Step"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.add_child(cs)
	return body


## Convenience: a MeshInstance3D child with this mesh.
func make_instance(parent: Node, node_name := "Mesh", cast_shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = commit()
	if not cast_shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
