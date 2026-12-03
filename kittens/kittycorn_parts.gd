@tool
class_name KittycornParts
extends RefCounted
## What makes a kitten a Kittycorn (KittenBreed.kittycorn): a twisted rainbow horn, hooves,
## long lashes, and a silky mane and tail of pastel hair. KittenBuilder calls this; it all
## becomes part of her one mesh (surfaces "horn" and "mane"), so it goes wherever she goes:
## races, menus, pictures, every animation. Her heart and rosy cheeks are in kitten_coat.

const B := KittenBuilder.Bone
const PINK := Color(0.98, 0.48, 0.68)
const ROSE := Color(1.0, 0.60, 0.74)
const MINT := Color(0.42, 0.86, 0.76)
const SKY := Color(0.48, 0.74, 0.98)
const LILAC := Color(0.74, 0.60, 0.98)
const CREAM := Color(1.0, 0.84, 0.58)
## The horn from its foot to its tip.
const RAINBOW: Array[Color] = [Color(0.62, 0.42, 0.96), Color(0.36, 0.56, 1.0), Color(0.22, 0.80, 0.86), Color(0.38, 0.86, 0.46),
	Color(1.0, 0.86, 0.30), Color(1.0, 0.62, 0.28), Color(1.0, 0.36, 0.52)]
const HOOF := Color(0.98, 0.74, 0.86)
const LASH := Color(0.13, 0.08, 0.17)
## Which way her tail goes, from the root to the tip (degrees up): a fountain of hair.
const TAIL_PITCH: Array[float] = [66.0, 50.0, 6.0, -46.0, -58.0, -24.0]

enum Kind { HORN, HOOF, LASH }

var k: KittenBuilder
var rh := 0.08


func _init(builder: KittenBuilder) -> void:
	k = builder
	rh = k.Rh


static func rainbow(t: float) -> Color:
	var x := clampf(t, 0.0, 1.0) * (RAINBOW.size() - 1)
	var i := mini(int(x), RAINBOW.size() - 2)
	return RAINBOW[i].lerp(RAINBOW[i + 1], x - i)


# ---------------------------------------------------------------------------
# Horn, hooves and lashes
# ---------------------------------------------------------------------------

## Where her horn stands on her head, which way it points and how long it is.
func horn_frame() -> Dictionary:
	var d := Vector3(0.0, 0.95, 0.27).normalized()
	return {"base": k.hc + k.head_surface(d) * 0.93, "up": Vector3(0.0, 1.0, 0.11).normalized(), "height": rh * 1.34, "r": rh * 0.25}


func horn(part: KittenBuilder.Part) -> void:
	var f := horn_frame()
	var up: Vector3 = f.up
	var bx := Vector3.RIGHT
	var bz := bx.cross(up).normalized()
	var rings := 64
	var segs := 22
	var turns := 5.6
	var rows: Array[PackedInt32Array] = []
	for i in rings + 1:
		var t := float(i) / rings
		# One fat coil wound round and round, thinner and thinner.
		var full := float(f.r) * (1.0 - 0.93 * pow(t, 1.12))
		var row := PackedInt32Array()
		for j in segs:
			var a := TAU * j / segs
			var wind := fposmod(pow(t, 0.9) * turns - float(j) / segs, 1.0)
			var bulge := sqrt(maxf(sin(wind * PI), 0.0))
			var r := full * (0.76 + 0.30 * bulge)
			var out := bx * cos(a) + bz * sin(a)
			var p: Vector3 = (f.base as Vector3) + up * float(f.height) * t + out * r
			var c := rainbow(maxf(t * 1.06 - 0.06, 0.0)).darkened(0.20 * (1.0 - bulge))
			row.append(part.add(p, (out + up * 0.16).normalized(), Kind.HORN, Vector4(t, bulge, 0, 0), Vector2(float(j) / segs, t), Vector2.ZERO, c, [B.HEAD, 1.0]))
		rows.append(row)
	var tip := part.add((f.base as Vector3) + up * float(f.height) * 1.02, up, Kind.HORN, Vector4(1, 1, 0, 0), Vector2(0, 1), Vector2.ZERO, rainbow(1.0), [B.HEAD, 1.0])
	for i in rings:
		part.connect_rings(rows[i], rows[i + 1])
	part.connect_rings(rows[rings], PackedInt32Array([tip]))


## A chubby hoof, split in front.
func hoof(part: KittenBuilder.Part, leg: int) -> void:
	var c: Dictionary = k.leg_ctrl[leg]
	var mid: Vector3 = c.paw_center
	var pr: Vector3 = c.paw_r
	var bone := B.FL_PAW + leg * 3
	var high := 0.038
	# (How high, how wide, how far it leans to the front.)
	var rows: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.72, 0.0), Vector3(0.02, 0.92, 0.0), Vector3(0.09, 1.0, 0.0), Vector3(0.3, 0.99, -0.02),
		Vector3(0.55, 0.92, -0.07), Vector3(0.78, 0.84, -0.12), Vector3(0.92, 0.76, -0.15), Vector3(1.0, 0.58, -0.16), Vector3(1.02, 0.0, -0.16)]
	var lean: Array[float] = [-3.0, -1.4, -0.7, -0.1, 0.1, 0.25, 0.4, 0.8, 2.0, 3.0]
	var segs := 34
	var rings: Array[PackedInt32Array] = []
	for r in rows.size():
		var row := rows[r]
		if row.y == 0.0:
			rings.append(PackedInt32Array([part.add(Vector3(mid.x, row.x * high, mid.z + row.z * pr.z), Vector3.DOWN if r == 0 else Vector3.UP, Kind.HOOF,
				Vector4(row.x, 0, 0, 0), Vector2.ZERO, Vector2.ZERO, HOOF, [bone, 1.0])]))
			continue
		var ring := PackedInt32Array()
		for j in segs:
			# (It starts at the back; the points lie close together in front, at the split.)
			var a := TAU * j / segs
			a += 0.55 * sin(a)
			var out := Vector3(-sin(a), 0.0, -cos(a))
			var off := a - PI
			var split := exp(-off * off / 0.022) * (1.0 - smoothstep(0.5, 0.86, row.x)) * row.y
			var rad := row.y * (1.0 - 0.36 * split)
			var p := Vector3(mid.x + out.x * pr.x * 1.06 * rad, row.x * high, mid.z + row.z * pr.z + out.z * pr.z * rad)
			var n := (Vector3(out.x / pr.x, 0.0, out.z / pr.z).normalized() + Vector3.UP * lean[r]).normalized()
			ring.append(part.add(p, n, Kind.HOOF, Vector4(row.x, split, 0, 0), Vector2(float(j) / segs, row.x), Vector2.ZERO,
				HOOF.lerp(Color(0.86, 0.50, 0.74), clampf(split * 0.9 + 0.25 * (1.0 - smoothstep(0.0, 0.2, row.x)), 0.0, 1.0)), [bone, 1.0]))
		rings.append(ring)
	for r in rings.size() - 1:
		part.connect_rings(rings[r], rings[r + 1])


func lashes(part: KittenBuilder.Part) -> void:
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var c: Vector3 = k.eye_centers[i]
		var r := k.re
		for j in 3:
			var a := deg_to_rad([16.0, 33.0, 50.0][j])
			var long: float = r * [0.24, 0.30, 0.24][j]
			var out := Vector3(side * cos(a), sin(a), 0.0)
			# From the rim of her eye, out and curling up.
			var root := c + (out * 0.94 + Vector3(0, 0, 0.5)) * r
			var line := PackedVector3Array()
			var rad := PackedVector2Array()
			for n in 7:
				var t := n / 6.0
				line.append(root + out * long * t + Vector3(0.0, 0.5 * long * t * t, 0.20 * long * t))
				var w := r * 0.066 * (1.0 - t * 0.94)
				rad.append(Vector2(w, w))
			k._loft(part, line, rad, PackedFloat32Array(), 6, Vector3.BACK, 0.5, 0.5, func(pt: KittenBuilder.Part, p: Vector3, nrm: Vector3, _t: float, _s: float, _a: float, _c: float) -> int:
				return pt.add(p, nrm, Kind.LASH, Vector4(sin(a) * 0.94 + 0.17, 0, 0, 0), Vector2.ZERO, Vector2.ZERO, LASH, [B.HEAD, 1.0]))


# ---------------------------------------------------------------------------
# Mane and tail
# ---------------------------------------------------------------------------

## A point over her head: `d` is the way out from its middle, `up` how far off the fur (head radii).
func _on(d: Vector3, up := 0.0) -> Vector3:
	var n := d.normalized()
	return k.hc + k.head_surface(n) + n * up * rh


## Beside and below her head (head radii from its middle).
func _by(x: float, y: float, z: float) -> Vector3:
	return k.hc + Vector3(x, y, z) * rh


func mane(part: KittenBuilder.Part) -> void:
	# From her horn over to her left, past her cheek, and down over her shoulder in one long
	# wave that ends in a curl. (Every row goes across all of the hair there: its middle, and
	# from there to its front edge. The first ones lie on her head, given as ways out from it.)
	_sweep(part, [
		[Vector3(-0.10, 1.0, 0.16), Vector3(-0.03, 0.0, 0.18), 0.04],
		[Vector3(0.22, 0.96, 0.28), Vector3(-0.02, 0.0, 0.30), 0.13],
		[Vector3(0.64, 0.72, 0.38), Vector3(-0.06, 0.0, 0.34), 0.15],
		[Vector3(1.16, 0.26, 0.34), Vector3(-0.10, 0.02, 0.33)],
		[Vector3(1.31, -0.14, 0.34), Vector3(-0.16, 0.02, 0.33)],
		[Vector3(1.27, -0.54, 0.40), Vector3(-0.25, 0.02, 0.29)],
		[Vector3(1.06, -0.92, 0.50), Vector3(-0.32, 0.0, 0.23)],
		[Vector3(0.92, -1.26, 0.58), Vector3(-0.32, -0.06, 0.18)],
		[Vector3(1.00, -1.55, 0.60), Vector3(-0.24, -0.16, 0.12)],
		[Vector3(1.24, -1.70, 0.58), Vector3(-0.10, -0.19, 0.06)],
		[Vector3(1.48, -1.62, 0.54), Vector3(0.05, -0.12, 0.0)],
		[Vector3(1.58, -1.42, 0.50), Vector3(0.04, -0.02, 0.0)],
	], [PINK, MINT, ROSE, CREAM, LILAC, PINK, SKY, MINT], [1.0, 0.90, 0.97, 0.86, 1.0, 0.92, 0.84, 0.95], 0, _head_weight, 0.25)
	# Behind that ear, longer ones that fall over her shoulder from the back.
	_sweep(part, [
		[Vector3(-0.06, 1.0, -0.12), Vector3(0.0, 0.0, 0.16), 0.03],
		[Vector3(0.30, 0.92, -0.42), Vector3(0.05, 0.04, 0.18), 0.11],
		[Vector3(0.66, 0.60, -0.58), Vector3(0.12, 0.06, 0.24), 0.14],
		[Vector3(1.05, 0.12, -0.40), Vector3(0.10, 0.02, 0.34)],
		[Vector3(1.14, -0.30, -0.30), Vector3(0.08, 0.02, 0.40)],
		[Vector3(1.06, -0.70, -0.22), Vector3(0.04, 0.02, 0.42)],
		[Vector3(0.94, -1.06, -0.12), Vector3(0.02, 0.02, 0.38)],
		[Vector3(0.96, -1.36, 0.02), Vector3(-0.02, -0.05, 0.30)],
		[Vector3(1.12, -1.56, 0.18), Vector3(-0.04, -0.12, 0.18)],
		[Vector3(1.34, -1.52, 0.30), Vector3(0.0, -0.09, 0.06)],
		[Vector3(1.46, -1.36, 0.34), Vector3(0.0, -0.02, 0.01)],
	], [SKY, ROSE, LILAC, MINT, PINK, CREAM], [0.94, 1.0, 0.88, 0.96, 0.84, 1.0], 8, _head_weight, 0.25)
	# The fringe: low over her brow, and flipped out at her cheek.
	_sweep(part, [
		[Vector3(-0.06, 1.0, 0.34), Vector3(-0.05, 0.0, 0.10), 0.08],
		[Vector3(0.22, 0.90, 0.52), Vector3(-0.06, 0.0, 0.16), 0.19],
		[Vector3(0.58, 0.64, 0.62), Vector3(-0.10, -0.04, 0.18), 0.23],
		[Vector3(0.92, 0.30, 0.60), Vector3(-0.10, -0.10, 0.12), 0.23],
		[Vector3(1.32, 0.02, 0.60), Vector3(-0.07, -0.14, 0.06)],
		[Vector3(1.52, -0.06, 0.58), Vector3(0.0, -0.09, 0.03)],
		[Vector3(1.66, 0.04, 0.56), Vector3(0.02, -0.02, 0.0)],
	], [PINK, MINT, ROSE], [0.93, 1.0, 0.88], 14, _head_weight, 0.45)
	# A little to the other side, round her horn and behind that ear.
	_sweep(part, [
		[Vector3(0.10, 1.0, -0.06), Vector3(0.0, 0.0, 0.20), 0.05],
		[Vector3(-0.20, 0.98, -0.14), Vector3(0.0, 0.0, 0.24), 0.10],
		[Vector3(-0.44, 0.80, -0.46), Vector3(-0.10, 0.0, 0.18), 0.11],
		[Vector3(-0.52, 0.42, -0.80), Vector3(-0.16, 0.0, 0.10), 0.10],
		[Vector3(-0.44, 0.02, -0.96), Vector3(-0.12, 0.0, 0.04), 0.09],
		[Vector3(-0.36, -0.22, -0.98), Vector3(-0.04, 0.0, 0.01), 0.09],
	], [LILAC, ROSE, MINT, PINK], [0.9, 1.0, 0.94, 0.86], 17, _head_weight, 0.6)
	# Down the back of her neck.
	_sweep(part, [
		[Vector3(0.0, 1.0, -0.16), Vector3(0.16, 0.0, 0.0), 0.03],
		[Vector3(0.04, 0.80, -0.62), Vector3(0.36, 0.0, 0.0), 0.10],
		[Vector3(0.08, 0.34, -0.96), Vector3(0.50, 0.0, 0.0), 0.11],
		[Vector3(0.12, -0.12, -1.04), Vector3(0.54, 0.0, 0.0), 0.10],
		[Vector3(0.20, -0.50, -1.16), Vector3(0.44, 0.0, 0.04)],
		[Vector3(0.32, -0.78, -1.24), Vector3(0.26, 0.0, 0.06)],
		[Vector3(0.44, -0.94, -1.28), Vector3(0.06, 0.0, 0.02)],
	], [PINK, CREAM, SKY, LILAC, MINT, ROSE], [0.9, 1.0, 0.92, 1.0, 0.88, 0.96], 21, _neck_weight, 0.5)


## A whole head of hair in one wave: `rows` as in mane(), one lock for each of `cols` from the
## front edge to the back, each as long as `ends` says (1 = to the last row).
func _sweep(part: KittenBuilder.Part, rows: Array, cols: Array, ends: Array, id: int, weight: Callable, tied: float) -> void:
	var bands := cols.size()
	var steps := rows.size() * 4
	# (One line more on both sides, so that the outer locks know which way is across.)
	var lines: Array[PackedVector3Array] = []
	for j in range(-1, bands + 1):
		var s := 1.0 - 2.0 * (j + 0.5) / bands
		var pts := PackedVector3Array()
		for row: Array in rows:
			var p: Vector3 = row[0] + row[1] * s
			pts.append(_on(p, row[2]) if row.size() > 2 else _by(p.x, p.y, p.z))
		var line := PackedVector3Array()
		for i in steps + 1:
			var x := float(i) / steps * (pts.size() - 1)
			var q := mini(int(x), pts.size() - 2)
			line.append(pts[q].cubic_interpolate(pts[q + 1], pts[q - 1] if q > 0 else pts[0] * 2.0 - pts[1], pts[q + 2] if q + 2 < pts.size() else pts[q + 1] * 2.0 - pts[q], x - q))
		lines.append(line)
	for j in bands:
		var s := 1.0 - 2.0 * (j + 0.5) / bands
		var count := int(steps * float(ends[j])) + 1
		var line := PackedVector3Array()
		var up := PackedVector3Array()
		var wide := PackedFloat32Array()
		var thick := PackedFloat32Array()
		for i in count:
			var across := lines[j][i] - lines[j + 2][i]
			var go := HairMesh.along(lines[j + 1], i)
			var out := go.cross(across).normalized()
			if i == 0 or up.size() == 0:
				if out.dot(lines[j + 1][i] - k.hc) < 0.0:
					out = -out
			elif out.dot(up[i - 1]) < 0.0:
				out = -out
			up.append(out)
			var t := float(i) / (count - 1)
			var full := sqrt(clampf(t / 0.08, 0.05, 1.0)) * sqrt(maxf(1.0 - pow(t, 5.0), 0.0))
			wide.append((across.length() * 0.25 * 1.55 + 0.022 * rh) * full + 0.003 * rh)
			thick.append((0.055 + 0.045 * minf(across.length() / (rh * 0.2), 1.0)) * rh * full + 0.003 * rh)
			# Fullest in the middle, and not all at the same height.
			line.append(lines[j + 1][i] + out * rh * ((1.0 - s * s) * 0.07 + (0.035 if j % 2 == 0 else 0.0)) * smoothstep(0.0, 0.2, t))
		_lock(part, line, up, wide, thick, cols[j], cols[(j + 1) % bands], id + j, weight, tied)


func _head_weight(t: float) -> Array:
	var c := 0.30 * smoothstep(0.45, 1.0, t)
	return [B.HEAD, 1.0 - c, B.NECK, c]


func _neck_weight(t: float) -> Array:
	var n := smoothstep(0.35, 1.0, t)
	return [B.HEAD, 1.0 - n, B.NECK, n]


## A fountain of hair: slim at the root, a great soft brush, and all together into one curl.
func tail(part: KittenBuilder.Part) -> void:
	var length := 0.24 * k.b.tail_length
	var pts := PackedVector3Array(k.tail_pts)
	for pitch: float in [18.0, 72.0, 124.0]:
		var a := deg_to_rad(pitch)
		pts.append(pts[pts.size() - 1] + Vector3(0.0, sin(a), -cos(a)) * length * 0.135)
	var axis := HairMesh.smooth(pts, 0.011)
	var n := axis.size()
	var up := HairMesh.ups(axis, 0, Vector3.UP)
	var cols := [PINK, ROSE, MINT, SKY, LILAC, PINK, CREAM, MINT, LILAC]
	var bands := cols.size()
	var ends := [1.0, 0.92, 0.97, 0.88, 1.0, 0.94, 0.86, 0.98, 0.90]
	for j in bands:
		var line := PackedVector3Array()
		var ups := PackedVector3Array()
		var wide := PackedFloat32Array()
		var thick := PackedFloat32Array()
		var count := int((n - 1) * float(ends[j])) + 1
		for i in count:
			var t := float(i) / (n - 1)
			var side := HairMesh.along(axis, i).cross(up[i]).normalized()
			var fat := length * (0.020 + 0.112 * smoothstep(0.0, 0.42, t)) * (1.0 - 0.94 * smoothstep(0.58, 1.0, t))
			var a := TAU * j / bands + 0.9 * t + 0.18 * sin(t * 8.0 + j)
			var out := (side * cos(a) + up[i] * sin(a) * 0.9).normalized()
			line.append(axis[i] + (side * cos(a) + up[i] * sin(a) * 0.9) * fat * (1.0 if j % 2 == 0 else 0.88))
			ups.append(out)
			var own := float(i) / (count - 1)
			var full := sqrt(clampf(own / 0.08, 0.05, 1.0)) * sqrt(maxf(1.0 - pow(own, 6.0), 0.0))
			wide.append((fat * TAU / bands * 0.80 + length * 0.006) * full + 0.0003)
			thick.append((fat * 0.34 + length * 0.006) * full + 0.0003)
		_lock(part, line, ups, wide, thick, cols[j], cols[(j + 1) % bands], 28 + j, _tail_weight, 0.2)


func _tail_weight(t: float) -> Array:
	var mids := []
	var bones := []
	for i in KittenBuilder.TAIL_SEGMENTS:
		mids.append((i + 0.5) / KittenBuilder.TAIL_SEGMENTS)
		bones.append(B.TAIL_0 + i)
	return KittenBuilder._chain_w(t * 1.4, mids, bones)


## One silky lock along `line`, its flat side towards `up`, half its width and thickness in
## metres, from `col` at the root to a little of `col2`. From `tied` (0 to 1) on the wind and
## her running move it.
func _lock(part: KittenBuilder.Part, line: PackedVector3Array, up: PackedVector3Array, wide: PackedFloat32Array, thick: PackedFloat32Array, col: Color, col2: Color, id: int, weight: Callable, tied: float) -> void:
	var count := line.size()
	for i in count:
		var t := HairMesh.along(line, i)
		up[i] = (up[i] - t * up[i].dot(t)).normalized()
	var h := HairMesh.new()
	var sides := 10
	h.lock(line, up, func(t: float) -> float: return wide[roundi(t * (count - 1))], func(t: float) -> float: return thick[roundi(t * (count - 1))], sides, id)
	var base := part.v.size()
	for v in h.verts.size():
		var t := float(v / (sides + 1)) / (count - 1)
		part.add(h.verts[v], h.normals[v], id, Vector4(t, 0, 0, 0), Vector2(h.uvs[v].x, h.uvs[v].y / rh), Vector2(smoothstep(tied, 1.0, t), id * 0.618),
			col.lerp(col2, 0.45 * smoothstep(0.4, 1.0, t)), weight.call(t))
		part.n.append(h.normals[v])
		part.tan.append_array([h.tangents[v * 4], h.tangents[v * 4 + 1], h.tangents[v * 4 + 2], 1.0])
	for i in h.indices:
		part.idx.append(base + i)
