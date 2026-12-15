extends RefCounted
## One mesh per MultiMesh flock or school. Pale vertex paint takes the
## instance tint. The same lenses as the book stay clear under every tint.
const K := preload("res://world/critters/critter_kit.gd")
const SIDES := [-1.0, 1.0]
const ICE := Color("c2e8ff")


static func _part() -> K.AnimalPart:
	var m := K.AnimalPart.new()
	m.jitter = 0.0
	m.finish = K.Finish.SATIN
	return m


static func fish() -> ArrayMesh:
	var m := _part()
	K.blob(m, Vector3.ZERO, Vector3(0.105, 0.158, 0.285), Color.WHITE, ICE, Basis.IDENTITY, 7, 12)
	for s: float in SIDES:
		K.bead(m, Vector3(s*0.068, 0.036, 0.192), Vector3(s, 0.12, 0.71), 0.042)
		K.vane(m, Vector3(0, 0, -0.198), Vector3(0, s*0.14, -0.243), Vector3.RIGHT, 0.08, 0.023, ICE, Color.WHITE, 0)
	K.vane(m, Vector3(0, 0.13, 0.089), Vector3(0, 0.05, -0.24), Vector3.RIGHT, 0.07, 0.027, Color.WHITE, ICE, 0)
	return m.bake([])


static func manta() -> ArrayMesh:
	var m := _part()
	var r := Vector3(0.56, 0.225, 0.87)
	K.blob(m, Vector3.ZERO, r, Color.WHITE, ICE, Basis.IDENTITY, 12, 20)
	for s: float in SIDES:
		K.vane(m, Vector3(s*0.11, 0, 0.13), Vector3(1.51*s, 0.14, -0.64), Vector3.UP, 0.595, 0.125, Color.WHITE, ICE, -0.063)
		K.vane(m, Vector3(s*0.23, -0.026, 0.62), Vector3(s*0.12, 0.02, 0.426), Vector3.UP, 0.11, 0.071, ICE, Color.WHITE, -0.10)
		K.eye(m, Vector3(s*0.316, 0.088, 0.61), Vector3(s*0.62, 0.47, 1), 0.107)
		for i in 4:
			K.patch(m, Vector3.ZERO, r, Vector3(s*0.31, 0.23, -0.21*i), 0.057 - i*0.006, Color.WHITE)
	K.smile(m, Vector3.ZERO, r, 0.0, 0.32, 0.035, 0.018)
	K.chain(m, K.curve(Vector3(0, 0, -0.6), Vector3(0.27, -0.11, -1.57), Vector3(-0.16, 0.04, -2.35), 12), 0.079, 0.015, ICE)
	return m.bake([])


static func jellyfish() -> ArrayMesh:
	var m := _part()
	var c := Vector3(0, 0.074, 0)
	var r := Vector3(0.355, 0.276, 0.35)
	var dome := K.blob(m, c, r, Color.WHITE, ICE, Basis.IDENTITY, 10, 18)
	for i in range(dome.x, dome.y):
		if m.verts[i].y < 0:
			m.verts[i].y *= 0.36
	for i in 8:
		var a := i * TAU / 8
		var d := Vector3(sin(a), 0, cos(a))
		K.blob(m, d * 0.26, Vector3(0.117, 0.086, 0.117), Color.WHITE, ICE, Basis.IDENTITY, 4, 8)
		K.patch(m, c, r, d + Vector3.UP * (1.16 + 0.6 * (i % 2)), 0.038, Color.WHITE)
		if i % 2 == 0:
			continue
		var stem := d * 0.14
		var drift := Vector3(d.z, 0, -d.x) * 0.084
		var path := K.smooth([stem, stem + drift + Vector3.DOWN * 0.19,
			stem - drift + Vector3.DOWN * 0.41, stem + Vector3.DOWN * (0.61 + sin(a) * 0.083)], 3)
		K.chain(m, path, 0.039, 0.019, ICE, K.NONE, 6)
	K.eyes(m, Vector3(0.147, 0.12, 0.309), 0.066, Color.WHITE, 0.41, false)
	K.smile(m, c, r, -0.014, 0.103, 0.018, 0.01)
	return m.bake([])


static func gull() -> ArrayMesh:
	var m := _part()
	var grey := Color("91a6c4")
	K.blob(m, Vector3.ZERO, Vector3(0.147, 0.15, 0.343), Color.WHITE, ICE)
	K.ball(m, Vector3(0, 0.097, 0.257), 0.155, Color.WHITE, 8, 12)
	K.eyes(m, Vector3(0.092, 0.13, 0.366), 0.039, Color.WHITE, 0.58, false)
	K.blob(m, Vector3(0, 0.075, 0.423), Vector3(0.057, 0.04, 0.116), Color("ffb32a"))
	for s: float in SIDES:
		K.vane(m, Vector3(s*0.07, 0.018, 0.07), Vector3(s*0.61, 0, 0.067), Vector3.UP, 0.192, 0.055, Color.WHITE, grey, 0.08)
		for i in 3:
			var tip := Vector3(s*(0.567 - 0.073*i), -0.05, -0.239 - 0.069*i)
			K.vane(m, Vector3(s*0.438, 0.061, 0.14 - 0.062*i), tip, Vector3.UP, 0.093, 0.029, grey, Color("394266"), 0.045)
		K.vane(m, Vector3(0, 0, -0.18), Vector3(s*0.134, 0.03, -0.337), Vector3.UP, 0.096, 0.029, grey, Color.WHITE)
	return m.bake([])
