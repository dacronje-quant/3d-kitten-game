extends RefCounted
## Anatomy shared by the deer, horses and other long-legged grazing animals.
## Distances are local to the model. The ground is Y=0 and the animal faces +Z.

const K := preload("res://world/critters/critter_kit.gd")

# From rump to brisket. Each section gives distance along the back, centre
# height, half width and half depth in fractions of the torso dimensions.
# The waist rises behind the ribs and the withers sit above the shoulders.
const BARREL := [
	Vector4(-0.50, 0.04, 0.02, 0.02), Vector4(-0.48, 0.04, 0.23, 0.24),
	Vector4(-0.43, 0.05, 0.37, 0.38), Vector4(-0.36, 0.06, 0.46, 0.44),
	Vector4(-0.29, 0.07, 0.48, 0.45), Vector4(-0.21, 0.06, 0.46, 0.42),
	Vector4(-0.13, 0.04, 0.44, 0.415), Vector4(-0.04, 0.005, 0.47, 0.44),
	Vector4(0.06, -0.02, 0.50, 0.47), Vector4(0.16, -0.01, 0.50, 0.51),
	Vector4(0.24, 0.015, 0.48, 0.54), Vector4(0.31, 0.02, 0.46, 0.51),
	Vector4(0.39, 0.015, 0.41, 0.45), Vector4(0.45, 0.00, 0.32, 0.36),
	Vector4(0.49, 0.02, 0.17, 0.21), Vector4(0.50, 0.03, 0.02, 0.03)
]


# Join elliptical sections with shared vertices and normals following both the
# changing radius and the bend of the centre line. Horizontal sections run up
# the leg or neck, vertical ones run forward through the barrel or muzzle.
static func _loft(m: MeshKit, at: Vector3, rings: Array, upright: bool, sides: int, col: Color, under: Color) -> Vector2i:
	var start := m.verts.size()
	for i in rings.size():
		var section: Vector4 = rings[i]
		var change: Vector4 = rings[mini(i+1, rings.size()-1)] - rings[maxi(0, i-1)]
		for j in sides:
			var d := Vector2.from_angle(j * TAU / sides)
			var u := section.y + section.w * d.y
			var du := change.y + change.w * d.y
			var p := Vector3(section.z * d.x, u, section.x)
			var tangent := Vector3(change.z * d.x, du, change.x)
			var around := Vector3(-section.z * d.y, section.w * d.x, 0)
			var n := around.cross(tangent).normalized()
			if upright:
				p = Vector3(p.x, p.z, p.y)
				n = Vector3(n.x, n.z, n.y)
			var tint := under.lerp(col, smoothstep(-0.98, -0.27, d.y)) if not upright else col
			m.add_vertex(at + p, n, tint)
		if i > 0:
			for j in sides:
				var a := start + (i - 1) * sides + j
				var b := start + (i - 1) * sides + (j + 1) % sides
				var out := m.normals[a] + m.normals[b + sides]
				m.add_tri_idx(a, b, b + sides, out)
				m.add_tri_idx(a, b + sides, a + sides, out)
	for end in [0, rings.size()-1]:
		var ring: Vector4 = rings[end]
		var axis := (Vector3.UP if upright else Vector3.BACK) * (-1 if end == 0 else 1)
		var base := at + (Vector3(0, ring.x, ring.y) if upright else Vector3(0, ring.y, ring.x))
		var centre := m.add_vertex(base, axis, col)
		var row: int = start + end * sides
		for j in sides:
			m.add_tri_idx(centre, row + j, row + (j + 1) % sides, axis)
	for i in rings.size():
		var ring: Vector4 = rings[i]
		(m as K.AnimalPart).grow(start + i * sides, start + (i + 1) * sides, K.pile(minf(ring.z, ring.w)))
	return Vector2i(start, m.verts.size())


# Markings must follow the real surface, including the narrower waist.
static func flank(q: Dictionary, side: float, z: float, angle: float) -> Transform3D:
	var sections: Array = q.sections
	var i := 1
	while i < sections.size() - 1 and sections[i].x < z:
		i += 1
	var a: Vector4 = sections[i-1]
	var b: Vector4 = sections[i]
	var s := a.lerp(b, clampf(inverse_lerp(a.x, b.x, z), 0, 1))
	var d := Vector2(side * cos(angle), sin(angle))
	var pos: Vector3 = q.c + Vector3(d.x * s.z, s.y + d.y * s.w, s.x)
	var tangent := Vector3(d.x * (b.z - a.z), b.y - a.y + d.y * (b.w - a.w), b.x - a.x)
	var normal := Vector3(-d.y * s.z, d.x * s.w, 0).cross(tangent)
	# The thigh can sit proud of the barrel. Dapples, stripes and scales
	# follow whichever surface is outside at this height.
	if z < -0.12 * q.L:
		var thigh: Array = q.haunch[side]
		var local := pos - foot(q, side, false)
		for j in range(thigh.size()-1):
			var lo: Vector4 = thigh[j]
			var hi: Vector4 = thigh[j+1]
			if local.y < lo.x or local.y > hi.x:
				continue
			var ring := lo.lerp(hi, inverse_lerp(lo.x, hi.x, local.y))
			var offset := (local.z - ring.y) / ring.w
			if absf(offset) < 1.0:
				var width := ring.z * sqrt(1.0 - offset*offset)
				pos.x = side * maxf(absf(pos.x), width + q.W * 0.256)
			break
	return Transform3D(K.frame(normal, Vector3.BACK), pos)


# Stagger opposite feet slightly. The hind stifle bends forward, the hock
# bends back, and both pasterns slope forward onto a flat hoof.
static func foot(q: Dictionary, side: float, front: bool) -> Vector3:
	var stride := side * (0.036 if front else -0.044)
	return Vector3(side * q.W * 0.256, 0, q.L * ((0.31 if front else -0.335) + stride))


static func _leg(m: MeshKit, q: Dictionary, side: float, front: bool, p: Dictionary) -> void:
	var at := foot(q, side, front)
	var r: float = p.leg_r
	var c: float = q.cy
	var h: float = q.H
	var z: float = q.L * (0.285 if front else -0.31) - at.z
	var pastern := r * 1.38
	var shin := c - pastern
	var path := [
		Vector4(0.78*r, 0, 0.77*r, 0.88*r),
		Vector4(pastern, -0.23*r, 0.81*r, 0.91*r),
		Vector4(pastern + 0.08*shin, -0.43*r, 0.81*r, 0.90*r),
		Vector4(pastern + 0.16*shin, -0.41*r, 0.66*r, 0.72*r),
	]
	if front:
		path.append_array([
			Vector4(pastern + 0.37*shin, z*0.30, 0.61*r, 0.72*r),
			Vector4(pastern + 0.45*shin, z*0.42 - 0.10*r, 0.73*r, 0.82*r),
			Vector4(pastern + 0.55*shin, z*0.62 - 0.27*r, 0.84*r, 0.97*r),
			Vector4(pastern + 0.68*shin, z*0.88 - 0.28*r, 1.08*r, 1.31*r),
			Vector4(c - h*0.29, z - 0.24*r, 1.31*r, 1.68*r),
			Vector4(c, z + 0.07*r, q.W*0.235, q.L*0.119),
			Vector4(c + h*0.25, z, q.W*0.194, q.L*0.089),
			Vector4(c + h*0.37, z - 0.3*r, q.W*0.093, q.L*0.045)])
	else:
		path.append_array([
			Vector4(pastern + 0.30*shin, z*0.3 - 0.70*r, 0.65*r, 0.74*r),
			Vector4(pastern + 0.39*shin, z*0.36 - 0.86*r, 0.83*r, 1.01*r),
			Vector4(pastern + 0.49*shin, z*0.6 - 0.50*r, 0.85*r, 1.17*r),
			Vector4(pastern + 0.62*shin, z*0.83 + 0.44*r, 1.16*r, 1.54*r),
			Vector4(c - h*0.38, z + 0.73*r, 1.40*r, 1.95*r),
			Vector4(c - h*0.16, z + 0.36*r, q.W*0.235, q.L*0.149),
			Vector4(c + h*0.06, z, q.W*0.255, q.L*0.153),
			Vector4(c + h*0.26, z, q.W*0.219, q.L*0.116),
			Vector4(c + h*0.40, z, q.W*0.124, q.L*0.066)])
	if not front:
		q.haunch[side] = path
	var leg := _loft(m, at, path, true, 12, p.col, p.col)
	if p.has("leg_col"):
		for i in range(leg.x, leg.y):
			m.colors[i] = p.leg_col.lerp(p.col, smoothstep(c - h*0.62, c, m.verts[i].y))
	var hoof: Color = p.hoof
	var ring := _loft(m, at, [Vector4(0, 0.17*r, 0.94*r, 1.17*r),
		Vector4(0.14*r, 0.18*r, 1.01*r, 1.26*r), Vector4(0.96*r, 0.03*r, 0.9*r, 0.99*r),
		Vector4(1.11*r, 0.01*r, 0.79*r, 0.92*r)], true, 12, hoof, hoof)
	for i in range(ring.x, ring.y):
		m.colors[i] = hoof.darkened(0.22 * (1.0 - smoothstep(0, r, m.verts[i].y)))
	(m as K.AnimalPart).coat(ring.x, K.Finish.LEATHER)


# Build the broad neck into the shoulders. Its crest curves into the poll,
# leaving the head free to turn without swinging the whole neck or mane.
static func _neck(m: MeshKit, q: Dictionary, p: Dictionary) -> void:
	var rise: float = q.head.y - q.cy
	var z: float = q.head.z
	var r: float = p.neck_r
	var L: float = q.L
	var W: float = q.W
	var hr: float = q.hr
	var path := [
		Vector4(-q.H*0.29, L*0.32, W*0.26, L*0.115),
		Vector4(-q.H*0.12, L*0.336, W*0.37, L*0.145),
		Vector4(0, L*0.34, W*0.41, L*0.162),
		Vector4(0.23*rise, L*0.346, W*0.41, L*0.159),
		Vector4(0.43*rise, L*0.37, W*0.377, L*0.157),
		Vector4(0.62*rise, lerpf(L*0.38,z,0.2), r*1.18, r*1.33),
		Vector4(0.82*rise, z-hr*0.69, r*1.02, r*1.14),
		Vector4(rise, z-hr*0.51, r, r*1.02),
		Vector4(rise + 0.36*hr, z-hr*0.38, r*0.89, r*0.93),
		Vector4(rise + 0.57*hr, z-hr*0.29, r*0.62, r*0.7)]
	var neck := _loft(m, q.c, path, true, 16, p.col, p.col)
	for i in range(neck.x, neck.y):
		var front := smoothstep(0.42, 0.96, m.normals[i].z)
		m.colors[i] = m.colors[i].lerp(p.belly, 0.38 * front * smoothstep(0.05, 0.32, (m.verts[i].y-q.cy) / rise))
	q.crest = []
	for i in range(3, path.size()):
		var s: Vector4 = path[i]
		q.crest.append(q.c + Vector3(0, s.x, s.y - s.w))


static func _head(k: CritterKit, q: Dictionary, p: Dictionary) -> void:
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	var horse: bool = p.get("equine", false)
	var coat: Color = p.get("head_col", p.col)
	var under: Color = p.get("head_under", p.belly)
	var muzzle: Color = p.muzzle
	k.pivot("head", hc + Vector3(0, -0.21, -0.58) * hr)
	var skull := Vector3(0.94, 0.95, 1.0) * hr
	q.head_r = skull
	q.head_rng = K.blob(h, hc, skull, coat, under, Basis.IDENTITY, K.FINE_RINGS, K.FINE_SEGS)
	var opts: Dictionary = p.face.duplicate()
	opts.head_r = skull
	opts.smile = false
	opts.eye_x = opts.get("eye_x", 0.49)
	opts.eye_y = opts.get("eye_y", 0.12)
	opts.look = 0.48
	K.face(h, hc, hr, opts)
	# The bridge slopes continuously from between the eyes to a soft nose.
	var reach: float = 0.76 * hr + p.snout
	var drop := hr * (0.64 if horse else 0.48)
	var radius := Vector3(0.455, 0.37, 0.47) * hr if horse else Vector3(0.46, 0.36, 0.48) * hr
	var mc := hc + Vector3(0, -drop, reach)
	var bridge := _loft(h, hc, [
		Vector4(hr*0.16, -0.21*hr, 0.79*hr, 0.69*hr),
		Vector4(hr*0.46, -0.27*hr, 0.71*hr, 0.62*hr),
		Vector4(hr*0.73, -0.30*hr, 0.52*hr, 0.58*hr),
		Vector4(hr*0.94, -drop*0.55, 0.48*hr, 0.52*hr),
		Vector4(lerpf(hr*0.94, reach, 0.6), -drop*0.83, radius.x*0.92, radius.y*1.04),
		Vector4(reach, -drop, radius.x*0.94, radius.y*0.94)], false, 16, coat, under)
	for i in range(bridge.x, bridge.y):
		h.colors[i] = h.colors[i].lerp(muzzle, smoothstep(reach - 0.52*hr, reach, h.verts[i].z - hc.z))
	K.blob(h, mc, radius, muzzle, muzzle.darkened(0.10), Basis.IDENTITY, 8, 16)
	K.smile(h, mc, radius, -0.085*hr, 0.45*hr, 0.05*hr, 0.026*hr, p.nose)
	q.nose = mc + Vector3(0, radius.y * 0.38, radius.z * 0.94)
	if horse:
		for sx: float in [-1.0, 1.0]:
			K.patch(h, mc, radius, Vector3(sx * 0.72, 0.34, 0.85), hr*0.052, p.nose, Basis.IDENTITY, 0.4, 0.75)
	else:
		K.nose(h, q.nose, hr*0.15, p.nose)


static func build(k: CritterKit, p: Dictionary) -> Dictionary:
	var L: float = p.len
	var H: float = p.tall
	var W: float = p.wide
	var cy: float = p.leg + H * 0.5
	var c := Vector3(0, cy, 0)
	var m := k.part("body")
	var sections := []
	for s: Vector4 in BARREL:
		sections.append(s * Vector4(L, H, W, H))
	var body := _loft(m, c, sections, false, 20, p.col, p.belly)
	var r := Vector3(W, H, L) * 0.5
	(m as K.AnimalPart).volumes.append(Transform3D(Basis.from_scale(r), c).affine_inverse())
	var q := {"cy": cy, "c": c, "r": r, "L": L, "W": W, "H": H,
		"body_rng": body, "sections": sections, "haunch": {}, "hr": p.head,
		"head": c + Vector3(0, H * 0.48 + p.neck, L * p.get("reach", 0.58)),
		"tail": c + Vector3(0, H * 0.25, -L * 0.454)}
	k.pivot("tail", q.tail)
	for sx: float in [-1.0, 1.0]:
		_leg(m, q, sx, false, p)
		_leg(m, q, sx, true, p)
	_neck(m, q, p)
	_head(k, q, p)
	return q
