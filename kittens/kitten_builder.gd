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
##   UV2          (inner-ear mask or face-front, paw-pad mask)

enum Region { BODY, HEAD, FRONT_LEG, REAR_LEG, TAIL, EAR, PAW, NECK }

enum Bone {
	ROOT, HIPS, SPINE, CHEST, NECK, HEAD, EAR_L, EAR_R, EYE_L, EYE_R,
	FL_UPPER, FL_LOWER, FL_PAW, FR_UPPER, FR_LOWER, FR_PAW,
	RL_UPPER, RL_LOWER, RL_PAW, RR_UPPER, RR_LOWER, RR_PAW,
	TAIL_0, TAIL_1, TAIL_2, TAIL_3, TAIL_4, TAIL_5,
}

const TAIL_SEGMENTS := 6
## Her head at head_size = 1 (metres), and her eyes as a share of it.
const HEAD_R := 0.088
const EYE_R := 0.415
## How far her eyes bulge (1 = a ball).
const EYE_FLAT := 0.80
const EAR_H := 0.073
const EAR_W := 0.074
const EAR_D := 0.034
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
	## Vertex -> [normal, weight]: where one shape grows out of another (a leg out of the body)
	## it is lit like what it grows out of, so there is no crease.
	var soft_n: Dictionary = {}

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
		for i: int in soft_n:
			var to: Array = soft_n[i]
			n[i] = n[i].lerp(to[0], to[1]).normalized()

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
	_build_ear(fur, 1.0)
	_build_ear(fur, -1.0)
	_build_tufts(fur)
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
	var ear_l := _ear_frame(1.0)
	var ear_r := _ear_frame(-1.0)
	var ear_h := EAR_H * b.ear_size * b.head_size
	var ear_w := EAR_W * b.ear_size * b.head_size * b.ear_width
	var ear_top_y := (ear_l.base as Vector3).y + (ear_l.up as Vector3).y * ear_h * lerpf(1.0, 0.35, b.ear_fold)
	var head_top := head_surface(Vector3.UP)
	var head_side := head_surface(Vector3.RIGHT)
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
		# (In the face coordinates of the coat shader: UV of the head.)
		"eye_face": _eye_rim(),
		"eye_front_z": eye_centers[0].z + re * EYE_FLAT * 1.05,
		"ear_base_l": ear_l.base,
		"ear_base_r": ear_r.base,
		"ear_up_l": ear_l.up,
		"ear_up_r": ear_r.up,
		"ear_height": ear_h,
		"ear_width": ear_w,
		"ear_fold": b.ear_fold,
		"ear_top_y": ear_top_y,
		"ear_gap_x": maxf(0.014, (ear_l.base as Vector3).x - ear_w * 0.38),
		"neck_base": neck_a,
		"neck_top": neck_c,
		"neck_r_mid": neck_r_mid,
		"neck_r_base": neck_r_base,
		"chubby": b.chubby,
		"ruff": b.ruff,
		"spine_top_y": yb + 0.005 - 0.008 * b.chubby + ry * (1.0 + 0.08 * b.chubby),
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
	leg_h = 0.095 * b.leg_length
	ry = 0.068 * (1.0 + 0.3 * ch)
	rx = 0.06 * (1.0 + 0.45 * ch)
	L = 0.25 * b.body_length
	yb = leg_h + ry * 0.9
	Rh = HEAD_R * b.head_size
	hc = Vector3(0.0, yb + ry * 0.95 + Rh * 0.42, L * 0.5 + Rh * 0.32)
	flat = b.face_flat
	eye_dirs = [eye_dir(1.0, flat), eye_dir(-1.0, flat)]
	# Big kitten eyes, but never so big that they meet over her nose.
	re = minf(Rh * EYE_R * b.eye_size, head_surface(eye_dirs[0]).x * 0.93)
	muzzle_dir = Vector3(0.0, -0.42 + 0.12 * flat, 0.91).normalized()
	chin_dir = Vector3(0.0, -0.78, 0.62).normalized()
	cheek_dirs = [cheek_dir(1.0), cheek_dir(-1.0)]
	nose_dir = Vector3(0.0, -0.21 + 0.14 * flat, 1.0).normalized()

	eye_centers = []
	for i in 2:
		var d: Vector3 = eye_dirs[i]
		eye_centers.append(hc + head_surface(d) - d * re * 0.56)

	var ns := b.head_size * b.nose_size
	nose_r = Vector3(0.0165, 0.0115, 0.0095) * ns
	nose_pos = hc + head_surface(nose_dir) + nose_dir * 0.0015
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
		var pitch := deg_to_rad(KittycornParts.TAIL_PITCH[i] if b.kittycorn else 12.0 + 62.0 * pow(t, 1.4))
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
		var x := side * rx * 0.52
		var z := L * 0.36
		var ys := yb - ry * 0.2
		pts = PackedVector3Array([Vector3(x, ys, z), Vector3(x, ys * 0.5, z - 0.006 * ll),
			Vector3(x, 0.03, z + 0.003), Vector3(x, 0.014, z + 0.01)])
		radii = PackedVector2Array([Vector2(0.033, 0.041) * lt * (1.0 + 0.25 * ch),
			Vector2(0.0255, 0.028) * lt, Vector2(0.0215, 0.0225) * lt, Vector2(0.023, 0.0235) * lt])
	else:
		var x := side * rx * 0.48
		var z := -L * 0.3
		var yh := yb + ry * 0.05
		pts = PackedVector3Array([Vector3(x, yh, z), Vector3(x, yh * 0.5, z + 0.03 * ll),
			Vector3(x, maxf(0.045 * ll, 0.032), z - 0.02 * ll), Vector3(x, 0.014, z - 0.004)])
		radii = PackedVector2Array([Vector2(0.036, 0.057) * lt * (1.0 + 0.3 * ch),
			Vector2(0.0295, 0.038) * lt, Vector2(0.0195, 0.0225) * lt, Vector2(0.023, 0.0235) * lt])
	if b.kittycorn:
		# (Her legs end in hooves, which begin higher up.)
		pts[3].y = 0.026
		radii[2] *= 1.12
		radii[3] *= 1.10
	var paw_r := Vector3(0.0272 * lt, 0.0185, 0.0335 * lt)
	return {
		"pts": pts, "radii": radii, "side": side,
		"paw_r": paw_r, "paw_center": Vector3(pts[3].x, paw_r.y, pts[3].z + 0.008),
	}


## Surface point of the head relative to its centre, for a unit direction.
## This one function shapes the cheeks, muzzle, chin, eye sockets and flat faces.
func head_surface(d: Vector3) -> Vector3:
	return head_point(b, d)


## Which way her eyes sit on the head (side = 1 left, -1 right): low and wide apart, like a
## young kitten's.
static func eye_dir(side: float, flat_face: float) -> Vector3:
	return Vector3(side * 0.425, 0.025 + 0.05 * flat_face, 0.905).normalized()


static func cheek_dir(side: float) -> Vector3:
	return Vector3(side * 0.77, -0.38, 0.50).normalized()


## Static version of head_surface() so OutfitBuilder can conform straps and
## masks to the exact skull surface of any breed.
static func head_point(br: KittenBreed, d: Vector3) -> Vector3:
	var rh := HEAD_R * br.head_size
	var fl := br.face_flat
	# (Everything on her face is the same left and right, so one side does for both.)
	var a := Vector3(absf(d.x), d.y, d.z)
	var ed := eye_dir(1.0, fl)
	var m_dir := Vector3(0.0, -0.42 + 0.12 * fl, 0.91).normalized()
	var e := Vector3(d.x * 1.09 * br.head_width, d.y * 0.91, d.z * 0.95) * rh
	var add := 0.0
	# Full cheeks, low and to the sides.
	add += 0.115 * (0.38 + br.cheeks) * _g(a, cheek_dir(1.0), 0.36)
	# The muzzle: a snout with two round whisker pads and a small chin under them.
	add += (0.055 + 0.15 * br.muzzle) * (1.0 - 0.75 * fl) * _g(d, m_dir, 0.25)
	add += (0.070 + 0.055 * br.muzzle) * (1.0 - 0.45 * fl) * _g(a, Vector3(0.20, -0.41 + 0.1 * fl, 0.89).normalized(), 0.155)
	add += 0.055 * _g(d, Vector3(0.0, -0.74, 0.67).normalized(), 0.19)
	# Eye sockets under soft brows, and the dip between the eyes above the nose.
	add -= 0.085 * _g(a, ed, 0.21)
	add += 0.038 * _g(a, Vector3(0.36, 0.40, 0.84).normalized(), 0.24)
	add -= 0.030 * (1.0 - 0.5 * fl) * _g(d, Vector3(0.0, 0.10, 0.995).normalized(), 0.15)
	add += 0.022 * _g(d, Vector3(0.0, 0.55, 0.83).normalized(), 0.28)
	# A little flat between the ears.
	add -= 0.045 * _g(d, Vector3.UP, 0.42)
	var p := e + d * add * rh
	if p.z > 0.0:
		p.z *= 1.0 - 0.28 * fl
	return p


## How thick her body is along its length (0 = rump, 1 = chest): round haunches, a waist
## (a tummy, if she is chubby) and a proud chest.
static func body_knots(ch: float) -> Array:
	return [Vector2(0.0, 0.84), Vector2(0.2, 1.0), Vector2(0.48, 0.88 + 0.12 * ch),
		Vector2(0.78, 1.0), Vector2(1.0, 0.88)]


## Exact torso cross-section at parameter u in [0..1] (0 = rump, 1 = chest),
## matching _build_body() so fitted clothes and harnesses conform cleanly.
static func body_section(info: Dictionary, u: float) -> Dictionary:
	var uc := clampf(u, 0.0, 1.0)
	var ch: float = float(info.get("chubby", 0.35))
	var yb_v: float = float(info.get("body_y", 0.16))
	var rx_v: float = float(info.get("body_rx", 0.06))
	var ry_v: float = float(info.get("body_ry", 0.07))
	var len_v: float = float(info.get("body_length", 0.25))
	var g := _profile(uc, body_knots(ch))
	var sag := sin(PI * uc)
	var center := Vector3(0.0, yb_v + 0.005 * sag - 0.008 * ch * sag + 0.01 * uc * uc, -len_v * 0.5 + uc * len_v)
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

## The way her body faces at a point on it or near it.
func _body_normal(p: Vector3) -> Vector3:
	var n := Vector3(p.x / (rx * rx), (p.y - yb) / (ry * ry), (p.z - clampf(p.z, -L * 0.5, L * 0.5)) / (ry * ry))
	return n.normalized() if n.length_squared() > 1e-8 else Vector3.UP


func _build_body(part: Part) -> void:
	var ch := b.chubby
	var count := 22
	var knots := body_knots(ch)
	var pts := PackedVector3Array()
	var rad := PackedVector2Array()
	for i in count:
		var u := float(i) / (count - 1)
		var g := _profile(u, knots)
		var sag := sin(PI * u)
		pts.append(Vector3(0.0, yb + 0.005 * sag - 0.008 * ch * sag + 0.01 * u * u, -L * 0.5 + u * L))
		rad.append(Vector2(rx * g, ry * g * (1.0 + 0.08 * ch * sag + 0.05 * smoothstep(0.5, 0.95, u))))
	var ruff := b.ruff
	var cb := func(pt: Part, p: Vector3, nrm: Vector3, t: float, _s: float, ang: float, cap: float) -> int:
		var chest := clampf(smoothstep(0.62, 1.0, t) + (0.3 if cap > 0.0 else 0.0), 0.0, 1.0)
		var under := clampf(0.42 - 0.6 * nrm.y, 0.0, 1.0)
		under = clampf(under + 0.55 * chest * clampf(0.75 - nrm.y, 0.0, 1.0) * clampf(nrm.z + 0.4, 0.0, 1.0), 0.0, 1.0)
		var fur := 1.0 + 0.25 * under + ruff * 0.8 * chest
		var stripe := p.z - 0.35 * (p.y - yb)
		var presence := 1.0 - smoothstep(0.55, 0.9, under)
		var dorsal := smoothstep(0.7, 0.98, nrm.y)
		var ao := 1.0 - 0.15 * smoothstep(0.5, 1.0, -nrm.y)
		return pt.add(p, nrm, Region.BODY, Vector4(under, 0.0, fur, stripe), Vector2(ang / TAU, t),
			Vector2.ZERO, Color(presence, dorsal, ao, 0.0),
			_chain_w(t, [0.2, 0.5, 0.8], [Bone.HIPS, Bone.SPINE, Bone.CHEST]))
	_loft(part, pts, rad, PackedFloat32Array(), 26, Vector3.UP, 0.95, 0.8, cb)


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
		var fur := 1.0 + 1.6 * ruff
		var presence := 0.85 * (1.0 - smoothstep(0.55, 0.9, under))
		# (Shaded under her chin.)
		var i := pt.add(p, nrm, Region.NECK, Vector4(under, 0.0, fur, p.y), Vector2(ang / TAU, t),
			Vector2.ZERO, Color(presence, smoothstep(0.7, 0.98, nrm.y) * 0.6, 1.0 - 0.45 * smoothstep(0.35, 0.95, t), 0.0),
			_chain_w(t, [0.0, 0.5, 1.0], [Bone.CHEST, Bone.NECK, Bone.HEAD]))
		pt.soft_n[i] = [_body_normal(p), 0.75 * (1.0 - smoothstep(0.0, 0.5, t))]
		return i
	_loft(part, pts, rad, PackedFloat32Array(), 20, Vector3.UP, 0.6, 0.6, cb)


## Everything the coat shader wants to know about a spot on her head: which part of the mask,
## the belly colour and the stripes it belongs to, and how long the fur is there.
func _head_look(d: Vector3) -> Dictionary:
	var ruff := b.ruff
	var lp := head_surface(d)
	var front_dir := Vector3(0.0, -0.12, 1.0).normalized()
	var under := maxf(0.9 * _g(d, muzzle_dir, 0.3), 0.95 * _g(d, chin_dir, 0.33))
	var blaze := exp(-d.x * d.x / 0.01) * smoothstep(0.5, 0.9, d.z) * 0.62
	under = clampf(maxf(under, blaze) + 0.3 * maxf(0.0, -d.y - 0.3), 0.0, 1.0)
	# The mask of a Siamese: darkest round the nose, up between the eyes and out to the ears.
	var mask := maxf(_g(d, front_dir, 0.50), 0.72 * _g(d, Vector3(0.0, 0.42, 0.91).normalized(), 0.34))
	var point := smoothstep(0.10, 0.78, mask)
	var fur := 0.6 + 0.35 * maxf(0.0, -d.z)
	fur = lerpf(fur, 0.22, _g(d, front_dir, 0.42))
	var cheek := _g(d, cheek_dirs[0], 0.42) + _g(d, cheek_dirs[1], 0.42)
	fur += (0.2 + 0.9 * ruff) * cheek
	fur *= 1.0 - 0.9 * clampf(_g(d, eye_dirs[0], 0.19) + _g(d, eye_dirs[1], 0.19), 0.0, 1.0)
	# Round her eyes it stays short however fluffy she is, or it would hang over them.
	var rim := re / Rh
	var off := minf(d.angle_to(eye_dirs[0]), d.angle_to(eye_dirs[1]))
	fur = lerpf(minf(fur, 0.14), fur, smoothstep(rim * 0.95, rim * 1.8, off))
	fur *= 1.0 - 0.8 * _g(d, nose_dir, 0.14)
	var top := smoothstep(0.15, 0.6, d.y)
	var stripe := lerpf(lp.y, lp.x, top)
	var presence := (1.0 - _g(d, muzzle_dir, 0.42)) * (1.0 - 0.85 * _g(d, front_dir, 0.3))
	var dorsal := smoothstep(0.55, 0.95, d.y) * smoothstep(-0.3, 0.4, -d.z) * 0.6
	# Soft shade under her chin, round the eyes and beside the nose.
	var ao := 1.0 - 0.34 * smoothstep(0.55, 0.95, -d.y)
	ao -= 0.22 * clampf(_g(d, eye_dirs[0], 0.24) + _g(d, eye_dirs[1], 0.24), 0.0, 1.0)
	var face := Vector2(lp.x, lp.y - nose_bottom_y) / Rh
	return {
		"p": hc + lp, "mask": Vector4(under, point, fur, stripe), "uv": face,
		"uv2": Vector2(d.z, 0.0), "col": Color(presence, dorsal, ao, 0.0),
		"w": [Bone.HEAD, 0.75, Bone.NECK, 0.25] if d.y < -0.6 and d.z < 0.2 else [Bone.HEAD, 1.0],
	}


func _build_head(part: Part) -> void:
	var cb := func(pt: Part, d: Vector3) -> int:
		var at := _head_look(d)
		return pt.add(at.p, d, Region.HEAD, at.mask, at.uv, at.uv2, at.col, at.w)
	_sphere(part, 28, 40, cb)


## One lock of fur: a flat, bent cone that lies out from the coat. It is lit like the coat it
## grows from, so only its outline shows.
## [param look] is what the coat shader needs there: region, mask, uv, uv2, col, w.
func _tuft(part: Part, root: Vector3, nrm: Vector3, dir: Vector3, bend: Vector3, length: float, width: float, look: Dictionary) -> void:
	dir = dir.normalized()
	var side := dir.cross(nrm)
	side = side.normalized() if side.length_squared() > 1e-8 else Vector3.RIGHT
	var up := side.cross(dir).normalized()
	var mask: Vector4 = look.mask
	var rings: Array[PackedInt32Array] = []
	var steps := 4
	var segs := 6
	for k in steps + 1:
		var s := float(k) / steps
		var c := root + dir * length * s + bend * length * s * s
		if k == steps:
			var tip := part.add(c, dir, look.region, Vector4(mask.x, mask.y, 0.12, mask.w), look.uv, look.uv2, look.col, look.w)
			part.soft_n[tip] = [nrm, 0.55]
			rings.append(PackedInt32Array([tip]))
			break
		var r := width * sqrt(1.0 - s) * (0.85 + 0.5 * s * (1.0 - s))
		var ring := PackedInt32Array()
		for j in segs:
			var a := TAU * j / segs
			var out := side * cos(a) + up * sin(a)
			var i := part.add(c + side * cos(a) * r + up * sin(a) * r * 0.55, out, look.region,
				Vector4(mask.x, mask.y, lerpf(0.5, 0.15, s), mask.w), look.uv, look.uv2, look.col, look.w)
			part.soft_n[i] = [nrm, 0.62]
			ring.append(i)
		rings.append(ring)
	for i in rings.size() - 1:
		part.connect_rings(rings[i], rings[i + 1])


## Locks of fur that break up her outline: whiskery cheeks, a bib on her chest, and white
## fluff in her ears. The longer her coat, the longer they are; a Sphynx has none.
func _build_tufts(part: Part) -> void:
	if b.fur_length < 0.05 or b.kittycorn:
		return
	var fluffy := clampf(b.fur_length * 0.65 + b.ruff * 0.65, 0.0, 1.0)
	for side: float in [1.0, -1.0]:
		var cheeks := [[Vector3(0.90, -0.20, 0.16), 0.78], [Vector3(0.86, -0.40, 0.20), 1.0], [Vector3(0.74, -0.60, 0.24), 0.82]]
		# (On short fur they would stick out like fins.)
		for entry: Array in (cheeks if b.fur_length >= 0.45 else []):
			var d: Vector3 = (entry[0] as Vector3 * Vector3(side, 1.0, 1.0)).normalized()
			var look := _head_look(d)
			look.region = Region.HEAD
			_tuft(part, look.p - d * Rh * 0.10, d, Vector3(side * 0.80, -0.42, -0.34), Vector3(side * 0.05, 0.22, -0.18),
				Rh * (0.26 + 0.30 * fluffy) * float(entry[1]), Rh * 0.15, look)
		# In her ears.
		var f := _ear_frame(side)
		var es := b.ear_size * b.head_size
		var up: Vector3 = f.up
		var right: Vector3 = f.right
		var fwd: Vector3 = f.fwd
		var inward := right * (-1.0 if right.x * side > 0.0 else 1.0)
		if b.ear_fold < 0.5:
			var bone := Bone.EAR_L if side > 0.0 else Bone.EAR_R
			for k in 3:
				var look := {"region": Region.EAR, "mask": Vector4(1.0, 0.35, 0.4, 0.0), "uv": Vector2(0.0, 0.3),
					"uv2": Vector2(0.55, 0.0), "col": Color(0.0, 0.0, 1.0, 0.0), "w": [bone, 1.0]}
				var from: Vector3 = f.base + inward * EAR_W * es * (0.26 - 0.12 * k) + fwd * EAR_D * es * 0.10 + up * EAR_H * es * (0.08 + 0.03 * k)
				_tuft(part, from, fwd, up * 0.9 - inward * (0.34 - 0.16 * k) + fwd * 0.10, -inward * 0.25,
					EAR_H * es * (0.42 + 0.12 * fluffy - 0.05 * k), EAR_W * es * 0.075, look)
	# Her bib.
	var r_end := Vector2(rx, ry) * 0.88 * Vector2(1.0, 1.05)
	var mid := Vector3(0.0, yb + 0.01, L * 0.5)
	var half := Vector3(r_end.x, r_end.y, 0.8 * minf(r_end.x, r_end.y))
	for entry: Array in [[Vector3(0.0, 0.34, 0.94), 0.8], [Vector3(0.42, 0.16, 0.89), 0.85], [Vector3(-0.42, 0.16, 0.89), 0.85],
			[Vector3(0.0, -0.06, 1.0), 1.0], [Vector3(0.30, -0.28, 0.91), 0.8], [Vector3(-0.30, -0.28, 0.91), 0.8]]:
		var a: Vector3 = (entry[0] as Vector3).normalized()
		var root := mid + a * half
		var n := (a / half).normalized()
		var look := {"region": Region.BODY, "mask": Vector4(1.0, 0.0, 0.5, root.z - 0.35 * (root.y - yb)), "uv": Vector2.ZERO,
			"uv2": Vector2.ZERO, "col": Color(0.0, 0.0, 1.0, 0.0), "w": [Bone.CHEST, 1.0]}
		_tuft(part, root - n * ry * 0.10, n, Vector3(a.x * 0.35, -0.86, 0.40), Vector3(0.0, 0.10, 0.10),
			ry * (0.34 + 0.40 * fluffy) * float(entry[1]), ry * 0.21, look)


func _ear_frame(side: float) -> Dictionary:
	var sp := b.ear_spread
	var d := Vector3(side * (0.5 + 0.16 * sp), 0.8 - 0.14 * sp, 0.08 - 0.06 * b.ear_fold).normalized()
	var base := hc + head_surface(d) * 0.86
	var up := Vector3(side * (0.3 + 0.45 * sp), 1.0, -0.06).normalized()
	var fwd := Vector3(side * 0.32, 0.0, 1.0)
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
	var H := EAR_H * es
	var W := EAR_W * es * b.ear_width
	var D := EAR_D * es
	# Its sides are rounded like a petal, not straight like a tent's.
	var belly := lerpf(2.3, 1.30, b.ear_pointiness)
	var taper := lerpf(0.60, 0.92, b.ear_pointiness)
	var fold := b.ear_fold
	var tufts := b.ear_tufts
	var bone := Bone.EAR_L if side > 0.0 else Bone.EAR_R
	var nv := 11
	var segs := 18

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
		var fur := lerpf(0.30, 0.55, inner) + tufts * 2.4 * smoothstep(0.72, 1.0, v)
		var i := part.add(p, h, Region.EAR, Vector4(0.0, 1.0, fur, 0.0), Vector2(0.0, v),
			Vector2(inner, 0.0), Color(0.0, 0.0, lerpf(1.0, 0.62 + 0.38 * smoothstep(0.1, 0.7, v), inner), 0.0), [bone, 1.0])
		if inner < 0.05:
			part.soft_n[i] = [(p - hc).normalized(), 0.7 * (1.0 - smoothstep(0.0, 0.34, v))]
		return i

	var rings: Array[PackedInt32Array] = []
	rings.append(PackedInt32Array([add_v.call(Vector3(0.0, -0.25 * H, -D * 0.15), Vector3(0.0, -1.0, 0.0), 0.0, 0.0)]))
	for k in nv:
		var v := float(k) / nv * 0.97
		var y := lerpf(-0.25 * H, H, v)
		var hw := W * 0.5 * pow(maxf(1.0 - pow(v, belly), 0.0), taper)
		var depth := D * (1.0 - 0.55 * v)
		var ring := PackedInt32Array()
		for j in segs:
			var a := TAU * j / segs
			var cx := cos(a)
			var sa := sin(a)
			var z: float
			if sa < 0.0:
				z = sa * depth * 0.5
			else:
				z = sa * depth * (0.25 * cx * cx - 0.1)
			var inner := smoothstep(0.3, 0.8, sa) * (1.0 - smoothstep(0.6, 0.95, absf(cx))) \
				* smoothstep(0.05, 0.2, v) * (1.0 - smoothstep(0.72, 0.93, v))
			ring.append(add_v.call(Vector3(cx * hw, y, z), Vector3(cx, 0.0, sa), v, inner))
		rings.append(ring)
	rings.append(PackedInt32Array([add_v.call(Vector3(0.0, H, 0.0), Vector3(0.0, 1.0, 0.0), 1.0, 0.0)]))
	for i in rings.size() - 1:
		part.connect_rings(rings[i], rings[i + 1])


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
		rad.append(radii[i].lerp(radii[i + 1], s - i))
	var front := leg < 2
	var first := Bone.FL_UPPER + leg * 3
	var ruff := b.ruff
	var cb := func(pt: Part, p: Vector3, nrm: Vector3, t: float, s: float, ang: float, _cap: float) -> int:
		var inner := maxf(0.0, -nrm.x * side)
		var under := clampf(0.12 + 0.88 * smoothstep(0.45, 1.0, t) + 0.25 * inner
			+ (0.15 * maxf(0.0, nrm.z) if front else 0.0), 0.0, 1.0)
		var point := 0.15 + 0.85 * smoothstep(0.1, 0.9, t)
		var fur := (0.7 - 0.35 * t) if front else (0.95 - 0.5 * t + 0.5 * ruff * (1.0 - t))
		if b.kittycorn:
			# Fluffy feathers over her hooves.
			fur = lerpf(fur, 1.0, smoothstep(0.45, 0.85, t))
		# (Darker between her legs, not where her shoulder goes over into her side.)
		var ao := 1.0 - 0.42 * inner * (1.0 - smoothstep(0.25, 0.8, t))
		var i := pt.add(p, nrm, Region.FRONT_LEG if front else Region.REAR_LEG,
			Vector4(under, point, fur, p.y), Vector2(ang / TAU, t), Vector2.ZERO,
			Color(0.9, 0.0, ao, 0.0), _chain_w(s, [0.5, 1.5, 2.5], [first, first + 1, first + 2]))
		pt.soft_n[i] = [_body_normal(p), 0.85 * (1.0 - smoothstep(0.10, 0.42 if front else 0.36, t))]
		return i
	_loft(part, pts, rad, params, 16, Vector3.BACK, 0.8, 0.6, cb)


func _build_paw(part: Part, leg: int) -> void:
	var c: Dictionary = leg_ctrl[leg]
	var center: Vector3 = c.paw_center
	var r: Vector3 = c.paw_r
	var bone := Bone.FL_PAW + leg * 3
	var front := leg < 2
	var cb := func(pt: Part, d: Vector3) -> int:
		var psi := atan2(d.x, d.z)
		# Four round toes, with a crease between each two.
		var groove := 0.0
		for k: float in [-0.44, 0.0, 0.44]:
			groove += exp(-pow(psi - k, 2.0) / 0.012)
		var toe := 0.0
		for k: float in [-0.70, -0.22, 0.22, 0.70]:
			toe += exp(-pow(psi - k, 2.0) / 0.022)
		var ahead := smoothstep(0.15, 0.7, d.z) * smoothstep(-0.75, 0.1, d.y)
		var shrink := 1.0 + (0.075 * toe - 0.13 * groove) * ahead
		var p := center + Vector3(d.x * r.x, d.y * r.y, d.z * r.z) * shrink
		var h := Vector3(d.x / r.x, d.y / r.y, d.z / r.z).normalized()
		var pad := smoothstep(-0.35, -0.75, d.y)
		return pt.add(p, h, Region.PAW, Vector4(1.0, 1.0, 0.32, p.y), Vector2(d.x, d.z),
			Vector2(0.0, pad), Color(0.25, 0.0, (1.0 if front else 0.95) - 0.55 * minf(groove, 1.0) * ahead, 0.0), [bone, 1.0])
	_sphere(part, 12, 32, cb)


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
		var r := thick * (0.0175 + 0.008 * (1.0 - smoothstep(0.0, 0.20, t))) * (1.0 - 0.22 * smoothstep(0.55, 1.0, t))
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
		var fur := (0.9 + 1.4 * fluff) * (0.75 + 0.25 * sin(PI * t)) + 0.3 * t
		var tip := smoothstep(0.82, 0.97, t)
		var ao := 1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.12, t))
		var i := pt.add(p, nrm, Region.TAIL, Vector4(under, point, fur, t * tl), Vector2(ang / TAU, t),
			Vector2.ZERO, Color(1.0, 0.0, ao, tip), _chain_w(s, mids, bones))
		pt.soft_n[i] = [_body_normal(p), 0.7 * (1.0 - smoothstep(0.0, 0.12, t))]
		return i
	_loft(part, pts, rad, params, 14, Vector3.UP, 0.5, 1.7, cb)


## The way an eye looks: nearly straight ahead, a touch outwards.
static func _eye_frame(side: float) -> Basis:
	var f := Vector3(side * 0.16, 0.03, 1.0).normalized()
	var bx := Vector3.UP.cross(f).normalized()
	return Basis(bx, f.cross(bx), f)


## The rim of her left eye, where it comes out of her head: middle (xy) and half its width
## and height (zw), in the face coordinates of the coat shader. Sideways, up and down along
## the eye, looks for the spot where it goes under her skin.
func _eye_rim() -> Vector4:
	var fr := _eye_frame(1.0)
	var spots: Array[Vector3] = []
	for ph in [0.0, 0.5 * PI, PI, 1.5 * PI]:
		var lo := 0.2
		var hi := deg_to_rad(112.0)
		var p := Vector3.ZERO
		for i in 9:
			var th := (lo + hi) * 0.5
			p = eye_centers[0] - hc + fr * Vector3(sin(th) * cos(ph), sin(th) * sin(ph), cos(th) * EYE_FLAT) * re
			if p.length() > head_surface(p.normalized()).length():
				lo = th
			else:
				hi = th
		spots.append(p)
	return Vector4((spots[0].x + spots[2].x) * 0.5, (spots[1].y + spots[3].y) * 0.5 - nose_bottom_y,
		(spots[0].x - spots[2].x) * 0.5, (spots[1].y - spots[3].y) * 0.5) / Rh


func _build_eye(part: Part, side: float) -> void:
	var i_side := 0 if side > 0.0 else 1
	var c: Vector3 = eye_centers[i_side]
	var fr := _eye_frame(side)
	var bx := fr.x
	var by := fr.y
	var f := fr.z
	var bone := Bone.EYE_L if side > 0.0 else Bone.EYE_R
	# Eye-local unit vectors: +Z looks out of the face. Rings from the middle of the pupil to
	# a bit past the rim; the back of the eye is inside her head.
	var rings: Array[PackedInt32Array] = []
	for k in 12:
		var th := deg_to_rad(112.0) * k / 11.0
		var ring := PackedInt32Array()
		for j in (1 if k == 0 else 26):
			var ph := TAU * j / 26.0
			var q := Vector3(sin(th) * cos(ph), sin(th) * sin(ph), cos(th))
			var w := bx * q.x + by * q.y + f * q.z
			var out := bx * q.x + by * q.y + f * q.z * EYE_FLAT
			var idx := part.add(c + out * re, w, 0, Vector4.ZERO, Vector2.ZERO, Vector2.ZERO, Color.WHITE, [bone, 1.0])
			part.set_c0(idx, Vector4(q.x, q.y, q.z, side))
			ring.append(idx)
		rings.append(ring)
	for i in rings.size() - 1:
		part.connect_rings(rings[i], rings[i + 1])


func _build_nose(part: Part) -> void:
	var nf := (nose_dir + Vector3(0.0, 0.25, 0.0)).normalized()
	var bx := Vector3.UP.cross(nf).normalized()
	var by := nf.cross(bx)
	var r := nose_r
	var cb := func(pt: Part, q: Vector3) -> int:
		var local := q   # +Z faces forward
		var x := local.x * r.x * lerpf(0.42, 1.0, (local.y + 1.0) * 0.5)
		var y := local.y * r.y
		var z := local.z * r.z * (1.0 if local.z > 0.0 else 0.5)
		var w := bx * x + by * y + nf * z
		var idx := pt.add(nose_pos + w, (bx * local.x + by * local.y + nf * local.z), 0, Vector4.ZERO,
			Vector2.ZERO, Vector2.ZERO, Color.WHITE, [Bone.HEAD, 1.0])
		pt.set_c0(idx, Vector4(local.x, local.y, local.z, 0.0))
		return idx
	_sphere(part, 10, 16, cb)


func _build_whiskers(part: Part) -> void:
	var length := 0.075 * maxf(b.whisker_length, 0.08) * b.head_size
	for side in [1.0, -1.0]:
		for k in 3:
			var root_dir := Vector3(side * 0.2, -0.3 - 0.045 * k + 0.1 * flat, 0.93).normalized()
			var root := hc + head_surface(root_dir) * 0.97
			var out := Vector3(side, 0.22 - 0.16 * k, 0.25 - 0.05 * k).normalized()
			var pts := PackedVector3Array()
			var rad := PackedVector2Array()
			for j in 7:
				var s := j / 6.0
				pts.append(root + out * length * s + Vector3.DOWN * length * 0.18 * s * s)
				var wr := 0.0012 * (1.0 - 0.8 * s)
				rad.append(Vector2(wr, wr))
			var cb := func(pt: Part, p: Vector3, nrm: Vector3, t: float, _s: float, _a: float, _c: float) -> int:
				return pt.add(p, nrm, 0, Vector4.ZERO, Vector2(t, 0.0), Vector2.ZERO, Color.WHITE, [Bone.HEAD, 1.0])
			_loft(part, pts, rad, PackedFloat32Array(), 4, Vector3.UP, 0.0, 1.0, cb)
