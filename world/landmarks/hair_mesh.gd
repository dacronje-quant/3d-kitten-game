class_name HairMesh
extends RefCounted
## Golden hair as geometry: thick braids of three woven strands, and single locks. Drawn with
## golden_hair.gdshader (silky strands, a sheen, light that runs down it), which also sways it.
##
##   var h := HairMesh.new()
##   var line := HairMesh.smooth(points, 0.1)
##   var ups := HairMesh.ups(line, 0, Vector3.UP)
##   h.braid(line, ups, func(s: float) -> float: return 1.0)
##   mesh = h.commit()

## A strand goes once round in this many widths of the braid.
const PITCH := 2.05

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var tangents := PackedFloat32Array()
var colors := PackedColorArray()      # r = how deep in the braid (0 = in a crevice), g = which strand
var uvs := PackedVector2Array()       # round the strand (0 to 1), metres along the strand
var uv2s := PackedVector2Array()      # metres along the whole braid, how much it goes with her head
var middles := PackedFloat32Array()   # the middle of the braid here and its width (0 = stays put)
var indices := PackedInt32Array()
## Ribbons and stems: this colour instead of hair (for hair_flowers.gdshader).
var paint := Color(0, 0, 0, 0)
## ... and the bit of braid they are tied to: its middle, and its width.
var tied := Vector4.ZERO


# ---------------------------------------------------------------------------
# Lines
# ---------------------------------------------------------------------------

## A smooth line through `points`, as points that are `step` apart.
static func smooth(points: PackedVector3Array, step: float) -> PackedVector3Array:
	var fine := PackedVector3Array()
	var n := points.size()
	for i in n - 1:
		var a := points[i]
		var b := points[i + 1]
		var before := points[i - 1] if i > 0 else a * 2.0 - b
		var after := points[i + 2] if i + 2 < n else b * 2.0 - a
		# (Centripetal, so that no unevenly spaced point makes a loop.)
		var t0 := sqrt(maxf(before.distance_to(a), 0.001))
		var t1 := sqrt(maxf(a.distance_to(b), 0.001))
		var t2 := sqrt(maxf(b.distance_to(after), 0.001))
		var m1 := (b - a) + ((a - before) / t0 - (b - before) / (t0 + t1)) * t1
		var m2 := (b - a) + ((after - b) / t2 - (after - a) / (t1 + t2)) * t1
		var bits := maxi(6, ceili(a.distance_to(b) / step * 3.0))
		for k in bits:
			var t := float(k) / bits
			var tt := t * t
			var ttt := tt * t
			fine.append(a * (2.0 * ttt - 3.0 * tt + 1.0) + m1 * (ttt - 2.0 * tt + t) + b * (3.0 * tt - 2.0 * ttt) + m2 * (ttt - tt))
	fine.append(points[n - 1])
	var total := 0.0
	for i in fine.size() - 1:
		total += fine[i].distance_to(fine[i + 1])
	var count := maxi(2, roundi(total / step))
	var out := PackedVector3Array([fine[0]])
	var gap := total / count
	var left := gap
	for i in fine.size() - 1:
		var a := fine[i]
		var size := a.distance_to(fine[i + 1])
		var at := 0.0
		while size - at >= left and out.size() < count:
			at += left
			out.append(a.lerp(fine[i + 1], at / size))
			left = gap
		left -= size - at
	out.append(fine[fine.size() - 1])
	return out


static func along(line: PackedVector3Array, i: int) -> Vector3:
	return (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()


## Which way the flat side of it faces, everywhere on the line: `up` at number `from`,
## carried along both ways without twisting.
static func ups(line: PackedVector3Array, from: int, up: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(line.size())
	var t := along(line, from)
	out[from] = (up - t * up.dot(t)).normalized()
	for dir: int in [1, -1]:
		var i := from + dir
		while i >= 0 and i < line.size():
			var a := along(line, i - dir)
			var b := along(line, i)
			var v: Vector3 = out[i - dir]
			var axis := a.cross(b)
			if axis.length_squared() > 1e-10:
				v = v.rotated(axis.normalized(), a.angle_to(b))
			out[i] = (v - b * v.dot(b)).normalized()
			i += dir
	return out


# ---------------------------------------------------------------------------
# Hair
# ---------------------------------------------------------------------------

## Three strands woven round `line`. `width` gives its width so many metres along, `head`
## how much it goes with her head there (0 to 1).
func braid(line: PackedVector3Array, up: PackedVector3Array, width: Callable, sides := 10, head := Callable()) -> void:
	var n := line.size()
	var w := PackedFloat32Array()
	var turn := PackedFloat32Array()
	var far := PackedFloat32Array()
	var s := 0.0
	var phi := 0.0
	for i in n:
		if i > 0:
			var d := line[i].distance_to(line[i - 1])
			s += d
			phi += TAU * d / (PITCH * maxf(w[i - 1], 0.05))
		w.append(width.call(s))
		turn.append(phi)
		far.append(s)
	for k in 3:
		var mid := PackedVector3Array()
		var ru := PackedFloat32Array()
		var rn := PackedFloat32Array()
		for i in n:
			var side := along(line, i).cross(up[i]).normalized()
			var a := turn[i] + TAU * k / 3.0
			mid.append(line[i] + side * sin(a) * 0.265 * w[i] + up[i] * sin(2.0 * a) * 0.15 * w[i])
			ru.append(0.265 * w[i])
			rn.append(0.205 * w[i])
		_strand(mid, up, ru, rn, sides, k, line, w, far, head)


## One lock of hair: a flat, rounded strand that tapers off. `wide` and `thick` give half its
## width and thickness from 0 (root) to 1 (tip).
func lock(line: PackedVector3Array, up: PackedVector3Array, wide: Callable, thick: Callable, sides := 8, tint := 0, s0 := 0.0) -> void:
	var ru := PackedFloat32Array()
	var rn := PackedFloat32Array()
	var far := PackedFloat32Array()
	var s := s0
	for i in line.size():
		var t := float(i) / (line.size() - 1)
		if i > 0:
			s += line[i].distance_to(line[i - 1])
		ru.append(wide.call(t))
		rn.append(thick.call(t))
		far.append(s)
	_strand(line, up, ru, rn, sides, tint, line, PackedFloat32Array(), far, Callable())


func _strand(mid: PackedVector3Array, up: PackedVector3Array, ru: PackedFloat32Array, rn: PackedFloat32Array, sides: int, tint: int,
		line: PackedVector3Array, w: PackedFloat32Array, far: PackedFloat32Array, head: Callable) -> void:
	var base := verts.size()
	var n := mid.size()
	var size := 0.0
	for i in n:
		if i > 0:
			size += mid[i].distance_to(mid[i - 1])
		var t := along(mid, i)
		var en := (up[i] - t * up[i].dot(t)).normalized()
		var eu := t.cross(en)
		var go: float = head.call(far[i]) if head.is_valid() else 0.0
		# How it narrows here, so that a tip is shaded round.
		var slope := (ru[mini(i + 1, n - 1)] - ru[maxi(i - 1, 0)]) / maxf(mid[mini(i + 1, n - 1)].distance_to(mid[maxi(i - 1, 0)]), 0.001)
		for j in sides + 1:
			var a := TAU * float(j % sides) / sides
			var c := cos(a)
			var sn := sin(a)
			var p := mid[i] + eu * c * ru[i] + en * sn * rn[i]
			verts.append(p)
			normals.append(((eu * c * rn[i] + en * sn * ru[i]).normalized() - t * clampf(slope, -2.0, 2.0)).normalized())
			tangents.append_array([t.x, t.y, t.z, 1.0])
			var deep := 1.0
			if not w.is_empty():
				deep = clampf((p.distance_to(line[i]) / w[i] - 0.1) / 0.3, 0.0, 1.0)
			colors.append(Color(deep, (tint % 8) / 8.0, 0.0) if paint.a == 0.0 else paint.darkened(0.1 * (0.5 - 0.5 * sn)))
			uvs.append(Vector2(float(j) / sides, size))
			uv2s.append(Vector2(far[i], go))
			if tied.w > 0.0:
				middles.append_array([tied.x, tied.y, tied.z, tied.w])
			else:
				middles.append_array([line[i].x, line[i].y, line[i].z, w[i] if not w.is_empty() else 0.0])
	for i in n - 1:
		for j in sides:
			var a := base + i * (sides + 1) + j
			var b := a + sides + 1
			indices.append_array([a, a + 1, b, a + 1, b + 1, b])


## A flower or the like made with a MeshKit, put at `at`.
func add(kit: MeshKit, at: Transform3D) -> void:
	var base := verts.size()
	var turn := at.basis.orthonormalized()
	for i in kit.verts.size():
		verts.append(at * kit.verts[i])
		normals.append(turn * kit.normals[i])
		tangents.append_array([1.0, 0.0, 0.0, 1.0])
		colors.append(kit.colors[i])
		uvs.append(Vector2.ZERO)
		uv2s.append(Vector2.ZERO)
		middles.append_array([tied.x, tied.y, tied.z, tied.w])
	for i in kit.indices:
		indices.append(base + i)


func commit(mat: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_CUSTOM0] = middles
	arr[Mesh.ARRAY_INDEX] = indices
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, mat)
	return m
