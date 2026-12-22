@tool
class_name KittenBuilder
extends RefCounted
## Builds a complete rigged kitten (bone layout + skinned ArrayMesh) from a
## [KittenBreed]. No external art is used. Every breed shares the same
## 28-bone skeleton, so animations, outfits and rides work for all of them.
##
## Frame: +Y is up, the kitten faces +Z (Vector3.MODEL_FRONT), and paws rest on y = 0.
## Units are metres at breed.size = 1. The [Kitten] node applies size as a uniform scale.
##
## Mesh surfaces: 0 = fur/skin, 1 = eyes, 2 = nose, 3 = whiskers (a Kittycorn also has a
## horn and a mane, see KittycornParts).
## Vertex data the coat shaders read:
##   CUSTOM0.xyz  rest-pose position (patterns stick to the body while it animates)
##   CUSTOM0.w    Region id
##   CUSTOM1      (underside, colour-point, fur-length multiplier, stripe coordinate)
##   COLOR        (stripe presence, dorsal line, ambient occlusion, tail tip)
##   UV           face coordinates (head) / bean coordinates (paws) / (around, along)
##   UV2          head direction (z, y), inner-ear mask (x) or paw-pad mask (y)

enum Region { BODY, HEAD, FRONT_LEG, REAR_LEG, TAIL, EAR, PAW, NECK }

enum Bone {
	ROOT, HIPS, SPINE, CHEST, NECK, HEAD, EAR_L, EAR_R, EYE_L, EYE_R,
	FL_UPPER, FL_LOWER, FL_PAW, FR_UPPER, FR_LOWER, FR_PAW,
	RL_UPPER, RL_LOWER, RL_PAW, RR_UPPER, RR_LOWER, RR_PAW,
	TAIL_0, TAIL_1, TAIL_2, TAIL_3, TAIL_4, TAIL_5,
}

const TAIL_SEGMENTS := 6
const BONE_NAMES: PackedStringArray = [
	"root", "hips", "spine", "chest", "neck", "head", "ear_l", "ear_r", "eye_l", "eye_r",
	"front_upper_l", "front_lower_l", "front_paw_l", "front_upper_r", "front_lower_r", "front_paw_r",
	"rear_upper_l", "rear_lower_l", "rear_paw_l", "rear_upper_r", "rear_lower_r", "rear_paw_r",
	"tail_0", "tail_1", "tail_2", "tail_3", "tail_4", "tail_5",
]
const BONE_PARENTS: PackedInt32Array = [
	-1, 0, 1, 2, 3, 4, 5, 5, 5, 5,
	3, 10, 11, 3, 13, 14,
	1, 16, 17, 1, 19, 20,
	1, 22, 23, 24, 25, 26,
]


## Output of [method build].
class Result:
	var mesh: ArrayMesh
	var bone_names: PackedStringArray
	var bone_parents: PackedInt32Array
	## Rest positions in model space. Every bone has an identity rest rotation.
	var bone_rest: PackedVector3Array
	## Surface name -> surface index.
	var surfaces: Dictionary = {}
	## Measurements the animator uses: body height, leg length, tail angles and so on.
	var info: Dictionary = {}


## A growing set of vertices with skinning and pattern data.
class Part:
	var v := PackedVector3Array()
	var hint := PackedVector3Array()
	var n := PackedVector3Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	var idx := PackedInt32Array()
	## Only for hair: which way the strands run. Parts that fill in `n` themselves keep it.
	var tan := PackedFloat32Array()

	## [param w] is a flat list [bone, weight, bone, weight, ...] with up to 4 influences.
	func add(p: Vector3, h: Vector3, region: int, m: Vector4, t_uv: Vector2, t_uv2: Vector2,
			c: Color, w: Array) -> int:
		v.append(p)
		hint.append(h)
		c0.append(p.x); c0.append(p.y); c0.append(p.z); c0.append(float(region))
		c1.append(m.x); c1.append(m.y); c1.append(m.z); c1.append(m.w)
		uv.append(t_uv)
		uv2.append(t_uv2)
		col.append(c)
		var total := 0.0
		for k in range(1, w.size(), 2):
			total += float(w[k])
		for k in 4:
			if k * 2 + 1 < w.size():
				bi.append(int(w[k * 2]))
				bw.append(float(w[k * 2 + 1]) / maxf(total, 1e-6))
			else:
				bi.append(0)
				bw.append(0.0)
		return v.size() - 1

	func set_c0(i: int, value: Vector4) -> void:
		c0[i * 4] = value.x
		c0[i * 4 + 1] = value.y
		c0[i * 4 + 2] = value.z
		c0[i * 4 + 3] = value.w

	## Adds a triangle facing the hint direction. Godot treats clockwise as the front face.
	func tri(a: int, b: int, c: int) -> void:
		var fn := (v[b] - v[a]).cross(v[c] - v[a])
		if fn.length_squared() < 1e-22:
			return
		if fn.dot(hint[a] + hint[b] + hint[c]) > 0.0:
			idx.append(a); idx.append(c); idx.append(b)
		else:
			idx.append(a); idx.append(b); idx.append(c)

	## Joins two rings of vertex indices. A ring of size 1 is a pole.
	func connect_rings(ra: PackedInt32Array, rb: PackedInt32Array) -> void:
		if ra.size() == 1 and rb.size() == 1:
			return
		if ra.size() == 1:
			for j in rb.size():
				tri(ra[0], rb[j], rb[(j + 1) % rb.size()])
		elif rb.size() == 1:
			for j in ra.size():
				tri(ra[j], ra[(j + 1) % ra.size()], rb[0])
		else:
			var count := ra.size()
			for j in count:
				var j2 := (j + 1) % count
				tri(ra[j], rb[j], rb[j2])
				tri(ra[j], rb[j2], ra[j2])

	func compute_normals() -> void:
		n.resize(v.size())
		n.fill(Vector3.ZERO)
		for i in range(0, idx.size(), 3):
			var a := idx[i]
			var b := idx[i + 1]
			var c := idx[i + 2]
			var fn := -(v[b] - v[a]).cross(v[c] - v[a])
			n[a] += fn
			n[b] += fn
			n[c] += fn
		for i in n.size():
			if n[i].length_squared() > 1e-24:
				n[i] = n[i].normalized()
			else:
				n[i] = hint[i].normalized()

	func is_empty() -> bool:
		return idx.is_empty()


var b: KittenBreed
# Layout, filled in by _layout().
var L := 0.25
var rx := 0.06
var ry := 0.07
var yb := 0.16
var leg_h := 0.1
var Rh := 0.08
var hc := Vector3.ZERO
var re := 0.025
var flat := 0.0
var ear_height: float
var ear_width: float
var eye_dirs: Array[Vector3] = []
var eye_centers: Array[Vector3] = []
var nose_dir := Vector3.FORWARD
var nose_pos := Vector3.ZERO
var nose_r := Vector3.ONE
var nose_bottom_y := 0.0
var muzzle_dir := Vector3.FORWARD
var chin_dir := Vector3.FORWARD
var cheek_dirs: Array[Vector3] = []
var bone_pos := PackedVector3Array()
var tail_pitch: Array[float] = []
var tail_pts := PackedVector3Array()
var leg_ctrl: Array = []   # per leg: {pts, radii, paw_center, paw_r, side}


func _init(breed: KittenBreed = null) -> void:
	b = breed if breed != null else KittenBreed.new()


## `far_too`: also makes the simpler meshes for far away, which takes about as long again.
func build(far_too := true) -> Result:
	_layout()
	var fur := Part.new()
	_build_body(fur)
	_build_neck(fur)
	_build_head(fur)
	if b.ruff > 0.45 and not b.kittycorn:
		_build_ruff(fur)
	_build_ear(fur, 1.0)
	_build_ear(fur, -1.0)
	var horn := Part.new()
	var mane := Part.new()
	var magic := KittycornParts.new(self) if b.kittycorn else null
	for leg in 4:
		_build_leg(fur, leg)
		if magic:
			magic.hoof(horn, leg)
		else:
			_build_paw(fur, leg)
	if magic:
		magic.horn(horn)
		magic.lashes(horn)
		magic.mane(mane)
		magic.tail(mane)
	else:
		_build_tail(fur)
	var eyes := Part.new()
	_build_eye(eyes, 1.0)
	_build_eye(eyes, -1.0)
	var nose := Part.new()
	_build_nose(nose)
	var whiskers := Part.new()
	_build_whiskers(whiskers)

	var res := Result.new()
	var made := ImporterMesh.new()
	var named := [["fur", fur], ["eyes", eyes], ["nose", nose], ["whiskers", whiskers], ["horn", horn], ["mane", mane]]
	for entry in named:
		var part: Part = entry[1]
		if part.is_empty():
			continue
		if part.n.size() != part.v.size():
			part.compute_normals()
		res.surfaces[entry[0]] = made.get_surface_count()
		_commit(made, part)
	# Simpler versions of the mesh for a kitten far away (the renderer picks one by itself).
	if far_too:
		made.generate_lods(60.0, 25.0, [])
	res.mesh = made.get_mesh()
	res.bone_names = BONE_NAMES
	res.bone_parents = BONE_PARENTS
	res.bone_rest = bone_pos
	var front_shoulder: Vector3 = bone_pos[Bone.FL_UPPER]
	var mid := body_section(_body_fit(), 0.5)
	var ear_l := _ear_frame(1.0)
	var ear_r := _ear_frame(-1.0)
	var ear_top_y := (ear_l.base as Vector3).y + (ear_l.up as Vector3).y * ear_height * lerpf(1.0, 0.35, b.ear_fold)
	var head_top := head_surface(Vector3.UP)
	var head_side := head_surface(Vector3.RIGHT)
	# Glasses curve back from their bridge. Find the first plane that
	# clears the entire fitted eye, including its raised inner corner.
	var curve_radius := maxf(head_side.x * 1.16, Rh * 0.95)
	var eye_front_z := -INF
	for point in eyes.v:
		eye_front_z = maxf(eye_front_z, point.z + point.x * point.x / (2.0 * curve_radius))
	var head_front := head_surface(Vector3.BACK)
	var head_back := head_surface(Vector3.FORWARD)
	var cheek_pt := head_surface(cheek_dirs[0])
	var brow_pt := head_surface(Vector3(0.0, 0.42, 0.91).normalized())
	var neck_a := Vector3(0.0, yb + ry * 0.35, L * 0.38)
	var neck_c := hc + Vector3(0.0, -Rh * 0.45, -Rh * 0.25)
	var neck_r_mid := 0.048 * (1.0 + 0.3 * b.chubby) + 0.016 * b.ruff
	var neck_r_base := 0.052 * (1.0 + 0.3 * b.chubby)
	var mouth_dir := Vector3(0.0, -0.34 + 0.12 * flat, 0.94).normalized()
	var mouth_surf := hc + head_surface(mouth_dir)
	var mouth_pos := Vector3(0.0, hc.y + nose_bottom_y - 0.085 * Rh, mouth_surf.z + 0.002)
	var paws_info: Array = []
	for leg in 4:
		var lc: Dictionary = leg_ctrl[leg]
		paws_info.append({
			"center": lc.paw_center,
			"ankle": (lc.pts as PackedVector3Array)[2],
			"paw_r": lc.paw_r,
			"ankle_r": (lc.radii as PackedVector2Array)[2],
			"side": lc.side,
			"front": leg < 2,
			"bone_paw": Bone.FL_PAW + leg * 3,
			"bone_lower": Bone.FL_LOWER + leg * 3,
		})
	res.info = {
		"body_y": yb, "body_ry": ry, "body_rx": rx, "body_length": L, "leg_height": leg_h,
		"head_radius": Rh, "head_center": hc, "eye_radius": re,
		"hips": bone_pos[Bone.HIPS], "spine": bone_pos[Bone.SPINE], "shoulder": front_shoulder,
		"front_leg_length": front_shoulder.y,
		"rump_bottom": Vector3(0.0, yb - ry * 0.9, -L * 0.5 - ry * 0.35),
		"belly_bottom": yb - ry * 0.98,
		"tail_pitch": tail_pitch.duplicate(),
		"tail_length": 0.24 * b.tail_length,
		# Extended anatomical fit metrics for outfits.
		"head_rx": head_side.x,
		"head_ry": head_top.y,
		"head_rz_front": head_front.z,
		"head_rz_back": -head_back.z,
		"head_width": b.head_width,
		"face_flat": b.face_flat,
		"cheeks": b.cheeks,
		"muzzle": b.muzzle,
		"cheek_x": cheek_pt.x,
		"brow_pt": brow_pt,
		"nose_pos": nose_pos,
		"nose_r": nose_r,
		"eye_l": eye_centers[0],
		"eye_r": eye_centers[1],
		"eye_front_z": eye_front_z,
		"ear_base_l": ear_l.base,
		"ear_base_r": ear_r.base,
		"ear_up_l": ear_l.up,
		"ear_up_r": ear_r.up,
		"ear_height": ear_height,
		"ear_width": ear_width,
		"ear_fold": b.ear_fold,
		"ear_top_y": ear_top_y,
		"ear_gap_x": maxf(0.014, (ear_l.base as Vector3).x - ear_width * 0.38),
		"neck_base": neck_a,
		"neck_top": neck_c,
		"neck_r_mid": neck_r_mid,
		"neck_r_base": neck_r_base,
		"chubby": b.chubby,
		"ruff": b.ruff,
		"spine_top_y": mid.center.y + mid.ry,
		"chest_front_z": L * 0.5 + ry * 0.78,
		"mouth_pos": mouth_pos,
		"paws": paws_info,
		"kittycorn": b.kittycorn,
	}
	if magic:
		var hf := magic.horn_frame()
		res.info["horn_tip"] = (hf.base as Vector3) + (hf.up as Vector3) * float(hf.height)
	return res


# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------

func _layout() -> void:
	var ch := b.chubby
	leg_h = 0.100 * b.leg_length
	ry = 0.065 * (1.0 + 0.3 * ch)
	rx = 0.06 * (1.0 + 0.45 * ch)
	L = 0.235 * b.body_length
	yb = leg_h + ry * 0.9
	Rh = 0.082 * b.head_size
	hc = Vector3(0.0, yb + ry * 0.95 + Rh * 0.42, L * 0.5 + Rh * 0.32)
	flat = b.face_flat
	ear_height = 0.073 * b.ear_size * b.head_size
	ear_width = 0.085 * b.ear_size * b.head_size * b.ear_width
	# Keep room for the nose bridge even on narrow faces with the largest eye setting.
	re = Rh * 0.285 * pow(b.eye_size, 0.6) * minf(b.head_width, 1.0)

	var eye_up := 0.063 + 0.04 * flat
	eye_dirs = [Vector3(0.45, eye_up, 0.90).normalized(), Vector3(-0.45, eye_up, 0.90).normalized()]
	muzzle_dir = Vector3(0.0, -0.42 + 0.12 * flat, 0.91).normalized()
	chin_dir = Vector3(0.0, -0.78, 0.62).normalized()
	cheek_dirs = [Vector3(0.72, -0.34, 0.6).normalized(), Vector3(-0.72, -0.34, 0.6).normalized()]
	nose_dir = Vector3(0.0, -0.19 + 0.12 * flat, 1.0).normalized()

	eye_centers = []
	for i in 2:
		var d: Vector3 = eye_dirs[i]
		eye_centers.append(hc + head_surface(d))

	var ns := b.head_size * b.nose_size
	nose_r = Vector3(0.0134, 0.0074, 0.006) * ns
	nose_pos = hc + head_surface(nose_dir) + nose_dir * 0.0021
	nose_bottom_y = (nose_pos - hc).y - nose_r.y * 0.9

	bone_pos.resize(BONE_NAMES.size())
	bone_pos[Bone.ROOT] = Vector3.ZERO
	bone_pos[Bone.HIPS] = Vector3(0.0, yb, -L * 0.3)
	bone_pos[Bone.SPINE] = Vector3(0.0, yb + 0.004, 0.0)
	bone_pos[Bone.CHEST] = Vector3(0.0, yb + 0.006, L * 0.3)
	bone_pos[Bone.NECK] = Vector3(0.0, yb + ry * 0.35, L * 0.4)
	bone_pos[Bone.HEAD] = hc + Vector3(0.0, -Rh * 0.45, -Rh * 0.35)
	bone_pos[Bone.EAR_L] = _ear_frame(1.0).base
	bone_pos[Bone.EAR_R] = _ear_frame(-1.0).base
	bone_pos[Bone.EYE_L] = eye_centers[0]
	bone_pos[Bone.EYE_R] = eye_centers[1]

	leg_ctrl = []
	for leg in 4:
		var c := _leg_layout(leg)
		leg_ctrl.append(c)
		var pts: PackedVector3Array = c.pts
		var first := Bone.FL_UPPER + leg * 3
		bone_pos[first] = pts[0]
		bone_pos[first + 1] = pts[1]
		bone_pos[first + 2] = pts[2]

	# The tail curls up in a gentle, happy question-mark shape.
	var tl := 0.24 * b.tail_length
	var seg := maxf(tl, 0.006) / TAIL_SEGMENTS
	tail_pts = PackedVector3Array([Vector3(0.0, yb + ry * 0.3, -L * 0.5 - ry * 0.3)])
	tail_pitch = []
	for i in TAIL_SEGMENTS:
		var t := (i + 0.5) / TAIL_SEGMENTS
		var pitch := deg_to_rad(KittycornParts.TAIL_PITCH[i] if b.kittycorn else 12.0 + 107.0 * smoothstep(0.0, 1.1, t))
		tail_pitch.append(pitch)
		tail_pts.append(tail_pts[i] + Vector3(0.0, sin(pitch), -cos(pitch)) * seg)
	for i in TAIL_SEGMENTS:
		bone_pos[Bone.TAIL_0 + i] = tail_pts[i]


func _leg_layout(leg: int) -> Dictionary:
	var side := 1.0 if leg % 2 == 0 else -1.0
	var lt := b.leg_thickness
	var ch := b.chubby
	var ll := b.leg_length
	var pts: PackedVector3Array
	var radii: PackedVector2Array
	if leg < 2:
		var x := side * rx * 0.54
		var z := L * 0.36
		var ys := yb - ry * 0.2
		pts = PackedVector3Array([Vector3(x, ys, z), Vector3(x, ys * 0.58, z - 0.004 * ll),
			Vector3(x, 0.03, z + 0.003), Vector3(x, 0.014, z + 0.01)])
		radii = PackedVector2Array([Vector2(0.031, 0.038) * lt * (1.0 + 0.25 * ch),
			Vector2(0.023, 0.024) * lt, Vector2(0.019, 0.02) * lt, Vector2(0.02, 0.02) * lt])
	else:
		var x := side * rx * 0.52
		var z := -L * 0.39
		var yh := yb + ry * 0.05
		pts = PackedVector3Array([Vector3(x, yh, z), Vector3(x, yh * 0.54, z + 0.021 * ll),
			Vector3(x, maxf(0.051 * ll, 0.032), z - 0.015 * ll), Vector3(x, 0.014, z - 0.004)])
		radii = PackedVector2Array([Vector2(0.036, 0.052) * lt * (1.0 + 0.3 * ch),
			Vector2(0.028, 0.032) * lt, Vector2(0.017, 0.019) * lt, Vector2(0.02, 0.02) * lt])
	if b.kittycorn:
		# (Her legs end in hooves, which begin higher up.)
		pts[3].y = 0.026
		radii[2] *= 1.12
		radii[3] *= 1.10
	var paw_r := Vector3(0.028 * lt, 0.019, 0.034 * lt)
	return {
		"pts": pts, "radii": radii, "side": side,
		"paw_r": paw_r, "paw_center": Vector3(pts[3].x, paw_r.y, pts[3].z + 0.008),
	}


## Surface point of the head relative to its centre, for a unit direction.
## This one function shapes the cheeks, muzzle, chin, eye sockets and flat faces.
func head_surface(d: Vector3) -> Vector3:
	return head_point(b, d)


## Static version of head_surface() so OutfitBuilder can conform straps and
## masks to the exact skull surface of any breed.
static func head_point(br: KittenBreed, d: Vector3) -> Vector3:
	var rh := 0.082 * br.head_size
	var fl := br.face_flat
	# Broad cheekbones taper into a small, rounded chin. Mirror each landmark
	# across the nose to keep the two sides identical.
	var q := Vector3(absf(d.x), d.y, d.z)
	var p := Vector3(d.x * 1.04 * br.head_width, d.y * 0.96, d.z * 0.94)
	var cheek := _g(q, Vector3(0.82, -0.27, 0.54).normalized(), 0.36)
	p.x *= 1.0 + (0.085 + 0.13 * br.cheeks) * cheek - 0.13 * maxf(0.0, -d.y)
	p.z += 0.06 * cheek
	var brow := _g(q, Vector3(0.43, 0.36, 0.83).normalized(), 0.21)
	var socket := _g(q, Vector3(0.435, 0.02, 0.90).normalized(), 0.25)
	p.z += 0.054 * brow - 0.05 * socket
	var pad := _g(q, Vector3(0.165, -0.335 + 0.06 * fl, 0.93).normalized(), 0.165)
	var bridge := _g(d, Vector3(0.0, -0.17 + 0.07 * fl, 0.98).normalized(), 0.19)
	var muzzle := _g(d, Vector3(0, -0.42, 0.91).normalized(), 0.32)
	var chin := _g(d, Vector3(0, -0.63, 0.77).normalized(), 0.18)
	p.z += (0.145 * pad + 0.082 * bridge + (0.078 + 0.151 * br.muzzle) * muzzle + 0.1 * chin) * (1.0 - 0.65 * fl)
	if p.z > 0.0:
		p.z *= 1.0 - 0.21 * fl
	return p * rh


## Exact torso cross-section at parameter u in [0..1] (0 = rump, 1 = chest),
## matching _build_body() so fitted clothes and harnesses conform cleanly.
static func body_section(info: Dictionary, u: float) -> Dictionary:
	var uc := clampf(u, 0.0, 1.0)
	var ch: float = float(info.get("chubby", 0.35))
	var yb_v: float = float(info.get("body_y", 0.16))
	var rx_v: float = float(info.get("body_rx", 0.06))
	var ry_v: float = float(info.get("body_ry", 0.07))
	var len_v: float = float(info.get("body_length", 0.25))
	var knots := [Vector2(0.0, 0.87), Vector2(0.15, 1.01), Vector2(0.46, 0.87 + 0.11 * ch),
		Vector2(0.79, 0.99), Vector2(1.0, 0.86)]
	var g := _profile(uc, knots)
	var sag := sin(PI * uc)
	var arch := (0.011 - 0.010 * ch) * sag + 0.008 * uc * uc + 0.008 * (1.0 - uc) * (1.0 - uc)
	var center := Vector3(0.0, yb_v + arch, (uc - 0.5) * len_v)
	return {
		"center": center,
		"rx": rx_v * g,
		"ry": ry_v * g * (1.0 + 0.08 * ch * sag + 0.05 * smoothstep(0.5, 0.95, uc)),
	}


## Angular gaussian bump centred on direction [param c] with width [param w] in radians.
static func _g(d: Vector3, c: Vector3, w: float) -> float:
	return exp(-(1.0 - d.dot(c)) / (w * w))


## Smooth piecewise curve through Vector2(u, value) knots sorted by u.
static func _profile(u: float, knots: Array) -> float:
	var first: Vector2 = knots[0]
	if u <= first.x:
		return first.y
	for i in knots.size() - 1:
		var k0: Vector2 = knots[i]
		var k1: Vector2 = knots[i + 1]
		if u <= k1.x:
			return lerpf(k0.y, k1.y, smoothstep(k0.x, k1.x, u))
	var last: Vector2 = knots[knots.size() - 1]
	return last.y


## Linear blend along a chain of segment owners. [param mids] holds the centre of each bone's segment.
static func _chain_w(t: float, mids: Array, bones: Array) -> Array:
	if t <= float(mids[0]):
		return [bones[0], 1.0]
	for i in mids.size() - 1:
		var m0 := float(mids[i])
		var m1 := float(mids[i + 1])
		if t <= m1:
			var k := (t - m0) / (m1 - m0)
			return [bones[i], 1.0 - k, bones[i + 1], k]
	return [bones[bones.size() - 1], 1.0]


## Catch-all smoothing: returns [points, params], where param = control index + fraction.
static func _smooth_path(ctrl: PackedVector3Array, sub: int) -> Array:
	var out := PackedVector3Array()
	var params := PackedFloat32Array()
	var count := ctrl.size()
	for i in count - 1:
		var p0 := ctrl[maxi(i - 1, 0)]
		var p1 := ctrl[i]
		var p2 := ctrl[i + 1]
		var p3 := ctrl[mini(i + 2, count - 1)]
		for s in sub:
			var t := float(s) / sub
			out.append(p1.cubic_interpolate(p2, p0, p3, t))
			params.append(i + t)
	out.append(ctrl[count - 1])
	params.append(count - 1)
	return [out, params]


# ---------------------------------------------------------------------------
# Generic generators
# ---------------------------------------------------------------------------

## Sweeps an elliptical cross-section along [param pts] with rounded end caps.
## [param cb] is called as (part, pos, normal_hint, t_arclength, param, angle, cap) -> int.
## cap < 0 is on the start cap and cap > 0 is on the end cap.
func _loft(part: Part, pts: PackedVector3Array, rad: PackedVector2Array, params: PackedFloat32Array,
		segs: int, up_hint: Vector3, cap0: float, cap1: float, cb: Callable) -> void:
	var count := pts.size()
	var tang := PackedVector3Array()
	tang.resize(count)
	for i in count:
		tang[i] = (pts[mini(i + 1, count - 1)] - pts[maxi(i - 1, 0)]).normalized()
	var xs := PackedVector3Array()
	var ys := PackedVector3Array()
	xs.resize(count)
	ys.resize(count)
	var x := up_hint.cross(tang[0])
	if x.length_squared() < 1e-8:
		x = Vector3.BACK.cross(tang[0])
	x = x.normalized()
	for i in count:
		var t := tang[i]
		x = (x - t * x.dot(t)).normalized()
		xs[i] = x
		ys[i] = t.cross(x)
	var acc := PackedFloat32Array()
	acc.resize(count)
	acc[0] = 0.0
	for i in range(1, count):
		acc[i] = acc[i - 1] + pts[i].distance_to(pts[i - 1])
	var total := maxf(acc[count - 1], 1e-6)
	var p_first := params[0] if not params.is_empty() else 0.0
	var p_last := params[count - 1] if not params.is_empty() else 1.0

	var rings: Array[PackedInt32Array] = []
	var steps := 4
	if cap0 > 0.0:
		var r0 := rad[0]
		var depth := cap0 * minf(r0.x, r0.y)
		for k in range(steps, 0, -1):
			var th := float(k) / steps * PI * 0.5
			var c := pts[0] - tang[0] * depth * sin(th)
			if k == steps:
				rings.append(PackedInt32Array([cb.call(part, c, -tang[0], 0.0, p_first, 0.0, -1.0)]))
			else:
				rings.append(_ring(part, c, xs[0], ys[0], -tang[0], th, r0 * cos(th), segs,
					0.0, p_first, -float(k) / steps, cb))
	for i in count:
		var p := params[i] if not params.is_empty() else acc[i] / total
		rings.append(_ring(part, pts[i], xs[i], ys[i], tang[i], 0.0, rad[i], segs,
			acc[i] / total, p, 0.0, cb))
	if cap1 > 0.0:
		var r1 := rad[count - 1]
		var depth := cap1 * minf(r1.x, r1.y)
		var tl := tang[count - 1]
		for k in range(1, steps + 1):
			var th := float(k) / steps * PI * 0.5
			var c := pts[count - 1] + tl * depth * sin(th)
			if k == steps:
				rings.append(PackedInt32Array([cb.call(part, c, tl, 1.0, p_last, 0.0, 1.0)]))
			else:
				rings.append(_ring(part, c, xs[count - 1], ys[count - 1], tl, th, r1 * cos(th), segs,
					1.0, p_last, float(k) / steps, cb))
	for i in rings.size() - 1:
		part.connect_rings(rings[i], rings[i + 1])


func _ring(part: Part, c: Vector3, x: Vector3, y: Vector3, axis: Vector3, cap_th: float,
		r: Vector2, segs: int, t: float, param: float, cap: float, cb: Callable) -> PackedInt32Array:
	var ring := PackedInt32Array()
	for j in segs:
		var a := TAU * j / segs
		var radial := x * cos(a) + y * sin(a)
		var p := c + x * cos(a) * r.x + y * sin(a) * r.y
		var h := (radial * cos(cap_th) + axis * sin(cap_th)).normalized()
		ring.append(cb.call(part, p, h, t, param, a, cap))
	return ring


## Lat-long sphere. [param cb] is called as (part, unit_direction) -> vertex index.
func _sphere(part: Part, lat: int, lon: int, cb: Callable) -> void:
	var rings: Array[PackedInt32Array] = []
	rings.append(PackedInt32Array([cb.call(part, Vector3.UP)]))
	for k in range(1, lat):
		var th := PI * k / lat
		var ring := PackedInt32Array()
		for j in lon:
			var ph := TAU * j / lon
			ring.append(cb.call(part, Vector3(sin(th) * sin(ph), cos(th), sin(th) * cos(ph))))
		rings.append(ring)
	rings.append(PackedInt32Array([cb.call(part, Vector3.DOWN)]))
	for i in rings.size() - 1:
		part.connect_rings(rings[i], rings[i + 1])


func _commit(mesh: ImporterMesh, part: Part) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = part.v
	arrays[Mesh.ARRAY_NORMAL] = part.n
	arrays[Mesh.ARRAY_TEX_UV] = part.uv
	arrays[Mesh.ARRAY_TEX_UV2] = part.uv2
	arrays[Mesh.ARRAY_COLOR] = part.col
	arrays[Mesh.ARRAY_CUSTOM0] = part.c0
	arrays[Mesh.ARRAY_CUSTOM1] = part.c1
	arrays[Mesh.ARRAY_BONES] = part.bi
	arrays[Mesh.ARRAY_WEIGHTS] = part.bw
	arrays[Mesh.ARRAY_INDEX] = part.idx
	if not part.tan.is_empty():
		arrays[Mesh.ARRAY_TANGENT] = part.tan
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", flags)


# ---------------------------------------------------------------------------
# Body parts
# ---------------------------------------------------------------------------

func _body_fit() -> Dictionary:
	return {"chubby": b.chubby, "body_y": yb, "body_rx": rx, "body_ry": ry, "body_length": L}


## The neck and chest overlap as the cat bends. Use a common rest-space
## bib across both lofts so the throat stays continuous through the fur.
func _bib(p: Vector3, under: float) -> float:
	var front := smoothstep(0.40, 0.59, p.z / L) * smoothstep(-0.65, 0.0, (p.y - yb) / ry)
	var bib := 1.0 - smoothstep(0.34, 0.95, absf(p.x) / rx)
	return lerpf(under, bib, front)


# Both body and neck have fur over the bib. Give the strands a common
# shadow at the same height to avoid speckles where those layers overlap.
func _throat_ao(p: Vector3) -> float:
	return lerpf(0.94, 0.37, smoothstep(-0.3, 0.72, (p.y - yb) / ry))


func _build_body(part: Part) -> void:
	var count := 22
	var fit := _body_fit()
	var pts := PackedVector3Array()
	var rad := PackedVector2Array()
	for i in count:
		var section := body_section(fit, float(i) / (count - 1))
		pts.append(section.center)
		rad.append(Vector2(section.rx, section.ry))
	var ruff := b.ruff
	var cb := func(pt: Part, p: Vector3, nrm: Vector3, t: float, _s: float, ang: float, cap: float) -> int:
		var chest := clampf(smoothstep(0.62, 1.0, t) + (0.3 if cap > 0.0 else 0.0), 0.0, 1.0)
		var under := clampf(0.3 - 0.7 * nrm.y, 0.0, 1.0)
		under = clampf(under + 0.55 * chest * clampf(0.75 - nrm.y, 0.0, 1.0) * clampf(nrm.z + 0.4, 0.0, 1.0), 0.0, 1.0)
		under = _bib(p, under)
		var fur := 0.85 + 0.14 * under + ruff * 0.8 * chest
		var stripe := p.z - 0.35 * (p.y - yb)
		var presence := 1.0 - smoothstep(0.55, 0.9, under)
		var dorsal := smoothstep(0.7, 0.98, nrm.y)
		# Paint contact shade where the shoulder, head and tail overlap the torso.
		var chest_front := smoothstep(0.58, 0.96, t) * smoothstep(-0.54, -0.13, nrm.y)
		var tail_root := (1.0 - smoothstep(0.0, 0.14, t)) * maxf(-nrm.z, 0.0)
		var ao := (1.0 - 0.34 * smoothstep(0.24, 0.96, -nrm.y)) * (1.0 - 0.27 * tail_root)
		ao = lerpf(ao, _throat_ao(p), chest_front)
		return pt.add(p, nrm, Region.BODY, Vector4(under, 0.0, fur, stripe), Vector2(ang / TAU, t),
			Vector2.ZERO, Color(presence, dorsal, ao, 0.0),
			_chain_w(t, [0.2, 0.5, 0.8], [Bone.HIPS, Bone.SPINE, Bone.CHEST]))
	_loft(part, pts, rad, PackedFloat32Array(), 26, Vector3.UP, 0.90, 0.74, cb)


func _build_neck(part: Part) -> void:
	var a: Vector3 = Vector3(0.0, yb + ry * 0.35, L * 0.38)
	var c := hc + Vector3(0.0, -Rh * 0.45, -Rh * 0.25)
	var pts := PackedVector3Array()
	var rad := PackedVector2Array()
	var thick := 1.0 + 0.3 * b.chubby
	for i in 7:
		var t := i / 6.0
		pts.append(a.lerp(c, t))
		var r := lerpf(0.052, 0.044, t) * thick + 0.016 * b.ruff * sin(PI * t)
		rad.append(Vector2(r, r * 1.05))
	var ruff := b.ruff
	var cb := func(pt: Part, p: Vector3, nrm: Vector3, t: float, _s: float, ang: float, _cap: float) -> int:
		var under := clampf(0.3 + 0.65 * nrm.z - 0.35 * nrm.y, 0.0, 1.0)
		under = _bib(p, under)
		var fur := 1.0 + 1.6 * ruff
		var presence := 0.85 * (1.0 - smoothstep(0.55, 0.9, under))
		return pt.add(p, nrm, Region.NECK, Vector4(under, 0.0, fur, p.y), Vector2(ang / TAU, t),
			Vector2.ZERO, Color(presence, smoothstep(0.7, 0.98, nrm.y) * 0.6, _throat_ao(p), 0.0),
			_chain_w(t, [0.0, 0.5, 1.0], [Bone.CHEST, Bone.NECK, Bone.HEAD]))
	_loft(part, pts, rad, PackedFloat32Array(), 20, Vector3.UP, 0.6, 0.6, cb)


func _build_head(part: Part) -> void:
	var front_dir := Vector3(0.0, -0.12, 1.0).normalized()
	var ruff := b.ruff
	var cb := func(pt: Part, d: Vector3) -> int:
		var lp := head_surface(d)
		var p := hc + lp
		var under := maxf(0.9 * _g(d, muzzle_dir, 0.3), 0.95 * _g(d, chin_dir, 0.33))
		var blaze := exp(-d.x * d.x / 0.014) * smoothstep(0.5, 0.9, d.z) * (1.0 - smoothstep(-0.15, 0.45, d.y)) * 0.67
		under = clampf(maxf(under, blaze) + 0.3 * maxf(0.0, -d.y - 0.3), 0.0, 1.0)
		var point := smoothstep(0.2, 0.7, _g(d, front_dir, 0.55))
		var fur := 0.48 + 0.4 * maxf(0.0, -d.z)
		fur = lerpf(fur, 0.035, smoothstep(0.45, 0.89, d.z))
		var cheek := _g(d, cheek_dirs[0], 0.42) + _g(d, cheek_dirs[1], 0.42)
		fur += (0.3 + 0.9 * ruff) * cheek
		# Keep the visible coat off the eyelids and the animated smile.
		# Apply the trim after the ruff so it also works on long-haired cats.
		var face := Vector2(lp.x, lp.y - nose_bottom_y) / Rh
		if d.z > 0.45:
			var rim := Vector2(absf(lp.x) - eye_centers[0].x, p.y - eye_centers[0].y)
			var lips := (face + Vector2(0.0, 0.08)).length()
			fur *= smoothstep(1.10, 1.62, rim.length() / re)
			fur *= smoothstep(0.26, 0.50, lips)
		var top := smoothstep(0.15, 0.6, d.y)
		var stripe := lerpf(lp.y, lp.x, top)
		var presence := (1.0 - _g(d, muzzle_dir, 0.42)) * (1.0 - 0.85 * _g(d, front_dir, 0.3))
		var dorsal := smoothstep(0.55, 0.95, d.y) * smoothstep(-0.3, 0.4, -d.z) * 0.6
		var ao := 1.0 - 0.41 * smoothstep(0.45, 0.99, -d.y)
		ao -= 0.29 * _g(Vector3(absf(d.x), d.y, d.z), Vector3(0.66, 0.72, 0.21).normalized(), 0.26)
		var w := [Bone.HEAD, 1.0]
		if d.y < -0.6 and d.z < 0.2:
			w = [Bone.HEAD, 0.75, Bone.NECK, 0.25]
		return pt.add(p, d, Region.HEAD, Vector4(under, point, fur, stripe), face,
			Vector2(d.z, d.y), Color(presence, dorsal, ao, 0.0), w)
	_sphere(part, 32, 48, cb)


func _ear_frame(side: float) -> Dictionary:
	var sp := b.ear_spread
	var d := Vector3(side * (0.56 + 0.16 * sp), 0.8 - 0.14 * sp, 0.055 - 0.06 * b.ear_fold).normalized()
	var base := hc + head_surface(d) * 0.86
	var up := Vector3(side * (0.28 + 0.32 * sp), 1.0, -0.06).normalized()
	var fwd := Vector3(side * 0.46, 0.0, 1.0)
	var right := up.cross(fwd).normalized()
	fwd = right.cross(up).normalized()
	return {"base": base, "up": up, "fwd": fwd, "right": right}


func _build_ear(part: Part, side: float) -> void:
	var f := _ear_frame(side)
	var base: Vector3 = f.base
	var up: Vector3 = f.up
	var fwd: Vector3 = f.fwd
	var right: Vector3 = f.right
	var es := b.ear_size * b.head_size
	var H := ear_height
	var W := ear_width
	var D := 0.03 * es
	var pointy := lerpf(0.36, 0.74, b.ear_pointiness)
	var fold := b.ear_fold
	var tufts := b.ear_tufts
	var bone := Bone.EAR_L if side > 0.0 else Bone.EAR_R
	var nv := 14
	var segs := 24

	# Bends the tip of the ear forward and down for Scottish Folds.
	var fold_xf := func(local: Vector3, v: float, is_dir: bool) -> Vector3:
		if fold <= 0.0:
			return local
		var ang := fold * 1.9 * smoothstep(0.25, 0.55, v)
		var hinge := 0.0 if is_dir else H * 0.3
		var dy := local.y - hinge
		return Vector3(local.x, hinge + dy * cos(ang) - local.z * sin(ang), dy * sin(ang) + local.z * cos(ang))
	var to_world := func(l: Vector3) -> Vector3:
		return right * l.x + up * l.y + fwd * l.z

	var add_v := func(local: Vector3, hint_local: Vector3, v: float, inner: float) -> int:
		var lp: Vector3 = fold_xf.call(local, v, false)
		var lh: Vector3 = fold_xf.call(hint_local, v, true)
		var p: Vector3 = base + to_world.call(lp)
		var h: Vector3 = to_world.call(lh)
		var tuft := tufts * smoothstep(0.69, 1.0, v)
		var fur := lerpf(0.27 - tuft * 0.18, 0.05, inner)
		var shade := lerpf(1.0, 0.84, inner) - 0.46 * tuft - 0.32 * (1.0 - smoothstep(0.13, 0.57, v))
		return part.add(p, h, Region.EAR, Vector4(0.0, 1.0, fur, 0.0), Vector2(local.x / W, v),
			Vector2(inner, 0.0), Color(0.0, 0.0, shade, 0.0), [bone, 1.0])

	var rings: Array[PackedInt32Array] = []
	rings.append(PackedInt32Array([add_v.call(Vector3(0.0, -0.25 * H, -D * 0.15), Vector3(0.0, -1.0, 0.0), 0.0, 0.0)]))
	for k in nv:
		var v := sin(float(k) / nv * PI * 0.5)
		var y := lerpf(-0.25 * H, H, v)
		var hw := W * 0.5 * pow(maxf(1.0 - v, 0.0), pointy)
		var depth := D * sqrt(1.0 - v)
		var ring := PackedInt32Array()
		for j in segs:
			var a := TAU * j / segs
			var cx := cos(a)
			var sa := sin(a)
			var z: float
			if sa < 0.0:
				z = sa * depth * 0.67
			else:
				z = sa * depth * (1.39 * cx * cx - 0.15)
			var inner := smoothstep(0.50, 0.79, sa) * smoothstep(0.0, 0.27, v) * (1.0 - smoothstep(0.69, 0.88, v))
			var bend := side * W * 0.09 * sin(v * PI)
			ring.append(add_v.call(Vector3(cx * hw + bend, y, z + depth * 0.25), Vector3(cx, 0.0, sa), v, inner))
		rings.append(ring)
	rings.append(PackedInt32Array([add_v.call(Vector3(0.0, H, 0.0), Vector3(0.0, 1.0, 0.0), 1.0, 0.0)]))
	for i in rings.size() - 1:
		part.connect_rings(rings[i], rings[i + 1])

	# Give the lynx tips a tapered shape even with fur shells disabled.
	if tufts > 0.0 and fold < 0.5:
		var tip: Vector3 = base + to_world.call(fold_xf.call(Vector3(0, H, 0), 1.0, false))
		var reach := H * tufts * (1.0 - 2.0 * fold)
		for i in 2:
			var sweep := right * side * (0.047 + 0.065 * i) - fwd * 0.068
			_fur_lock(part, tip - up * H * 0.16, tip + up * reach * 0.09,
				tip + (up * (0.222 - 0.084 * i) + sweep) * reach, H * (0.047 - 0.016 * i) * tufts, bone)


## Shape the longer side locks of a ruff, following the cheekbones back to the jaw.
func _build_ruff(part: Part) -> void:
	var scale := smoothstep(0.45, 1.0, b.ruff)
	for side in [-1.0, 1.0]:
		for i in 3:
			var d := Vector3(side, -0.028 - 0.218 * i, 0.40 - 0.06 * i).normalized()
			var root := head_surface(d)
			var sweep := Vector3(side * (0.376 - 0.046 * i), -0.219 - i * 0.068, -0.285)
			var end := root + sweep * Rh * scale
			var mid := root + Vector3(side * 0.28, -0.025, -0.04) * Rh * scale
			_fur_lock(part, hc + root * (1.0 - 0.23 * scale), hc + mid, hc + end, Rh * (0.189 - 0.011 * i) * scale, Bone.HEAD)


## Sweep flattened, tapered locks through the coat. Use the same masks and
## bone as the surrounding fur so they keep their markings during movement.
func _fur_lock(part: Part, a: Vector3, mid: Vector3, tip: Vector3, width: float, bone: int) -> void:
	var ear := bone != Bone.HEAD
	var rings: Array[PackedInt32Array] = []
	for i in 6:
		var t := i / 5.0
		var center := a.lerp(mid, t).lerp(mid.lerp(tip, t), t)
		var axis := (mid - a).lerp(tip - mid, t).normalized()
		var x := Vector3.BACK.cross(axis).normalized()
		var y := axis.cross(x)
		var r := width * (1.0 - t * t) * (1.0 - t * (0.58 if ear else 0.17))
		var ring := PackedInt32Array()
		for j in (1 if i == 5 else 8):
			var ang := TAU * j / 8.0
			var p := center + r * (x * cos(ang) + y * sin(ang) * 0.77)
			var h := (x * cos(ang) + y * sin(ang) + axis * 0.27).normalized() if i < 5 else axis
			var lp := p - hc
			var d := lp.normalized()
			var shade := 0.22 if ear else 0.92
			var face := Vector2(lp.x, lp.y - nose_bottom_y) / Rh
			ring.append(part.add(p, h, Region.EAR if ear else Region.HEAD,
				Vector4(0.0, float(ear), (0.22 if ear else 0.73) * (1.0 - t), lp.y),
				Vector2(0.0, 1.0) if ear else face, Vector2.ZERO if ear else Vector2(d.z, d.y),
				Color(0.95, 0.0, shade, 0.0), [bone, 1.0]))
		rings.append(ring)
		if i > 0:
			part.connect_rings(rings[i - 1], ring)


func _build_leg(part: Part, leg: int) -> void:
	var c: Dictionary = leg_ctrl[leg]
	var ctrl: PackedVector3Array = c.pts
	var radii: PackedVector2Array = c.radii
	var side: float = c.side
	var sm := _smooth_path(ctrl, 5)
	var pts: PackedVector3Array = sm[0]
	var params: PackedFloat32Array = sm[1]
	var rad := PackedVector2Array()
	for s in params:
		var i := mini(int(s), radii.size() - 2)
		var radius := radii[i].lerp(radii[i + 1], s - i)
		if leg >= 2:
			radius.y += 0.012 * sin(PI * clampf(s, 0.0, 1.0))
		rad.append(radius)
	var front := leg < 2
	var first := Bone.FL_UPPER + leg * 3
	var ruff := b.ruff
	var cb := func(pt: Part, p: Vector3, nrm: Vector3, t: float, s: float, ang: float, _cap: float) -> int:
		var inner := maxf(0.0, -nrm.x * side)
		var under := clampf(0.12 + 0.88 * smoothstep(0.41, 0.92, t) + 0.25 * inner
			+ (0.15 * maxf(0.0, nrm.z) if front else 0.0), 0.0, 1.0)
		var point := 0.15 + 0.85 * smoothstep(0.1, 0.9, t)
		var fur := (0.67 - 0.32 * t) if front else (0.95 - 0.5 * t + 0.5 * ruff * (1.0 - t))
		if b.kittycorn:
			# Fluffy feathers over her hooves.
			fur = lerpf(fur, 1.0, smoothstep(0.45, 0.85, t))
		var ao := 0.61 + 0.39 * smoothstep(0.08, 0.69, t) - 0.3 * inner
		ao -= 0.18 * smoothstep(0.84, 1.0, t)
		return pt.add(p, nrm, Region.FRONT_LEG if front else Region.REAR_LEG,
			Vector4(under, point, fur, p.y), Vector2(ang / TAU, t), Vector2.ZERO,
			Color(0.9, 0.0, ao, 0.0), _chain_w(s, [0.5, 1.5, 2.5], [first, first + 1, first + 2]))
	_loft(part, pts, rad, params, 16, Vector3.BACK, 0.8, 0.6, cb)


func _build_paw(part: Part, leg: int) -> void:
	var c: Dictionary = leg_ctrl[leg]
	var center: Vector3 = c.paw_center
	var r: Vector3 = c.paw_r
	var bone := Bone.FL_PAW + leg * 3
	var front := leg < 2
	var cb := func(pt: Part, d: Vector3) -> int:
		var psi := atan2(d.x, d.z)
		var groove := 0.0
		for k in [-PI / 5.0, 0.0, PI / 5.0]:
			groove += exp(-pow(psi - k, 2.0) / 0.019)
		groove *= smoothstep(-0.82, -0.25, d.y) * smoothstep(0.21, 0.77, d.z)
		var toe := Vector3(d.x * (1.0 + 0.11 * d.z), d.y, d.z)
		toe.z *= 1.0 - 0.125 * groove
		toe.y = maxf(-1.0, d.y * 1.19) if d.y < 0.0 else d.y * (1.0 - 0.18 * groove)
		var p := center + toe * r
		var h := Vector3(d.x / r.x, d.y / r.y, d.z / r.z).normalized()
		var pad := smoothstep(0.35, 0.75, -d.y)
		return pt.add(p, h, Region.PAW, Vector4(1.0, 1.0, 0.18, p.y), Vector2(d.x, d.z),
			Vector2(0.0, pad), Color(0.0, 0.0, (1.0 if front else 0.95) - 0.54 * groove
				- 0.22 * smoothstep(0.67, 1.0, d.y) - 0.24 * maxf(-d.y, 0.0), 0.0), [bone, 1.0])
	_sphere(part, 12, 30, cb)


func _build_tail(part: Part) -> void:
	var tl := 0.24 * b.tail_length
	if tl < 0.01:
		return
	var sm := _smooth_path(tail_pts, 4)
	var pts: PackedVector3Array = sm[0]
	var params: PackedFloat32Array = sm[1]
	var thick := b.tail_thickness
	var rad := PackedVector2Array()
	for s in params:
		var t := s / TAIL_SEGMENTS
		var plume := smoothstep(0.25, 1.0, b.tail_fluff)
		var r := thick * (0.019 + (0.004 + 0.007 * plume) * sin(PI * t) - 0.0045 * smoothstep(0.58, 1.0, t))
		rad.append(Vector2(r, r))
	var mids := []
	var bones := []
	for i in TAIL_SEGMENTS:
		mids.append(i + 0.5)
		bones.append(Bone.TAIL_0 + i)
	var fluff := b.tail_fluff
	var cb := func(pt: Part, p: Vector3, nrm: Vector3, t: float, s: float, ang: float, _cap: float) -> int:
		var under := 0.05 + 0.15 * maxf(0.0, -nrm.y) + 0.5 * pow(t, 8.0)
		var point := 0.55 + 0.45 * t
		var fur := (0.88 + 1.4 * fluff) * (0.69 + 0.43 * sin(PI * t)) + 0.2 * t
		var tip := smoothstep(0.82, 0.97, t)
		var ao := 1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.12, t))
		return pt.add(p, nrm, Region.TAIL, Vector4(under, point, fur, t * tl), Vector2(ang / TAU, t),
			Vector2.ZERO, Color(1.0, 0.0, ao, tip), _chain_w(s, mids, bones))
	_loft(part, pts, rad, params, 16, Vector3.UP, 0.5, 1.0, cb)


## Sample the eye in model space. The outer ring sinks into the socket.
## Lashes use the same surface, so their roots follow changes to the face sliders.
func eye_point(index: int, uv: Vector2) -> Vector3:
	var axis := eye_dirs[index]
	var across := Vector3.UP.cross(axis).normalized()
	var up := axis.cross(across)
	var offset := (across * uv.x + up * uv.y) * re
	var r := uv.length()
	var cap := eye_centers[index] + offset
	cap.z += re * (0.42 - 0.32 * r * r)
	if r <= 0.54:
		return cap
	var ray := (axis + offset / Rh).normalized()
	var socket := hc + head_surface(ray) + ray * re * (1.066 - r) * 0.58
	return cap.lerp(socket, smoothstep(0.54, 1.13, r))


func _build_eye(part: Part, side: float) -> void:
	# The cornea stays on the head. The shader moves the iris under the lids.
	var index := 0 if side > 0.0 else 1
	var last := PackedInt32Array()
	for i in 9:
		var r := float(i) / 8.0 * 1.12
		var ring := PackedInt32Array()
		for j in (1 if i == 0 else 36):
			var a := TAU * j / 36.0
			var uv := Vector2(cos(a), sin(a)) * r
			var pt := eye_point(index, uv)
			var idx := part.add(pt, eye_dirs[index], 0, Vector4.ZERO, uv, Vector2.ZERO, Color.WHITE, [Bone.HEAD, 1.0])
			part.set_c0(idx, Vector4(uv.x, uv.y, 0.0, side))
			ring.append(idx)
		if i > 0:
			part.connect_rings(last, ring)
		last = ring


func _build_nose(part: Part) -> void:
	var nf := (nose_dir + Vector3(0.0, 0.25, 0.0)).normalized()
	var bx := Vector3.UP.cross(nf).normalized()
	var by := nf.cross(bx)
	var r := nose_r
	var cb := func(pt: Part, q: Vector3) -> int:
		var local := q   # +Z faces forward
		var x := local.x * r.x * lerpf(0.26, 1.23, (local.y + 1.0) * 0.5)
		var y := local.y * r.y * (1.0 - 0.15 * maxf(local.y, 0.0))
		var z := local.z * r.z * (1.0 if local.z > 0.0 else 0.5)
		var w := bx * x + by * y + nf * z
		var idx := pt.add(nose_pos + w, (bx * local.x + by * local.y + nf * local.z), 0, Vector4.ZERO,
			Vector2.ZERO, Vector2.ZERO, Color.WHITE, [Bone.HEAD, 1.0])
		pt.set_c0(idx, Vector4(local.x, local.y, local.z, 0.0))
		return idx
	_sphere(part, 12, 20, cb)


func _build_whiskers(part: Part) -> void:
	var length := 0.093 * maxf(b.whisker_length, 0.08) * b.head_size
	for side in [1.0, -1.0]:
		for k in 3:
			var root_dir := Vector3(side * (0.24 + 0.025 * k), -0.285 - 0.064 * k + 0.1 * flat, 0.93).normalized()
			var root := hc + head_surface(root_dir) * 0.978
			var out := Vector3(side, 0.16 - 0.134 * k, 0.12 - 0.042 * k).normalized()
			var span: float = length * [0.94, 1.05, 0.84][k]
			var pts := PackedVector3Array()
			var rad := PackedVector2Array()
			for j in 7:
				var s := j / 6.0
				pts.append(root + out * span * s + Vector3.DOWN * span * (0.13 + 0.043 * k) * s * s)
				var wr := 0.00068 * (1.0 - 0.91 * s)
				rad.append(Vector2(wr, wr))
			var cb := func(pt: Part, p: Vector3, nrm: Vector3, t: float, _s: float, _a: float, _c: float) -> int:
				return pt.add(p, nrm, 0, Vector4.ZERO, Vector2(t, 0.0), Vector2.ZERO, Color.WHITE, [Bone.HEAD, 1.0])
			_loft(part, pts, rad, PackedFloat32Array(), 4, Vector3.UP, 0.0, 1.0, cb)
