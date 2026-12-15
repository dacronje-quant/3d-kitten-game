class_name CrittersBeach
extends RefCounted
## Beach Bay's critters, #12 to #21.

const K := preload("res://world/critters/critter_kit.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"hermit_crab": hermit_crab(k)
		"turtle_hatchlings": turtle_hatchlings(k)
		"pelican": pelican(k)
		"octopus": octopus(k)
		"coconut_crab": coconut_crab(k)
		"sandpiper": sandpiper(k)
		"pufferfish": pufferfish(k)
		"merkitten": merkitten(k)
		"kappa": kappa(k)
		"sphinx": sphinx(k)
		_: return false
	return true


## Eyes on stalks, on the right side (sx = 1) or the left.
static func _stalk_eye(m: MeshKit, base: Vector3, sx: float, h: float, r: float, col: Color) -> void:
	var tip := base + Vector3(sx * h * 0.25, h, h * 0.15)
	K.limb(m, base, tip, r * 0.32, r * 0.28, col, 7)
	K.eye(m, tip + Vector3(0, r * 0.4, 0), Vector3(sx * 0.3, 0.15, 1), r, Color("#3a2a20"))


## A crab's leg bending up at the knee.
static func _crab_leg(m: MeshKit, hip: Vector3, sx: float, reach: float, up: float, r: float, col: Color) -> void:
	var knee := hip + Vector3(sx * reach * 0.55, up, hip.z * 0.25)
	var foot := Vector3(hip.x + sx * reach, 0.0, hip.z * 1.45)
	var leg := K.smooth([hip, knee, foot + Vector3(0, r * 0.7, 0)], 3)
	K.sweep(m, leg, K.taper(leg.size(), r, r * 0.53), col, col.darkened(0.31), 8)
	K.ball(m, knee, r * 0.95, col.lightened(0.1), 5, 8)


## A claw: an arm out to `at`, then a fat pincer that opens a little.
static func _claw(m: MeshKit, from: Vector3, at: Vector3, size: float, col: Color, tip: Color) -> void:
	K.limb(m, from, at, size * 0.32, size * 0.36, col, 8)
	var d := (at - from).normalized()
	var b := K.frame(d, Vector3.UP)
	K.blob(m, at + d * size * 0.45, Vector3(size * 0.52, size * 0.62, size * 0.42), col, col.darkened(0.1), b, 6, 10)
	var tip_at := at + d * size * 0.95
	K.blob(m, tip_at + b.z * size * 0.12 + d * size * 0.25, Vector3(size * 0.2, size * 0.42, size * 0.18), tip, tip, K.frame(d + b.z * 0.3, Vector3.UP), 4, 8)
	K.blob(m, tip_at - b.z * size * 0.16 + d * size * 0.18, Vector3(size * 0.17, size * 0.34, size * 0.15), tip, tip, K.frame(d - b.z * 0.4, Vector3.UP), 4, 8)


static func hermit_crab(k: CritterKit) -> void:
	var red := Color("#ef5a3c")
	var m := k.part("body")
	K.spiral_shell(m, Vector3(0, 0.27, -0.172), 0.347, Color("#f7aac6"), Color("#cd5581"), 2.6, Vector3(0.64, 0.52, -0.68), 1.0)
	var bc := Vector3(0, 0.15, 0.223)
	K.limb(m, Vector3(0, 0.16, -0.09), bc, 0.122, 0.111, red, 12)
	var br := Vector3(0.17, 0.12, 0.13)
	K.blob(m, bc, br, red, red.darkened(0.15))
	K.face(m, bc, 0.12, {"eyes": false, "head_r": br, "mouth_y": -0.25, "smile_w": 0.6})
	for sx: float in [-1.0, 1.0]:
		_stalk_eye(m, bc + Vector3(sx * 0.06, 0.08, 0.06), sx, 0.15, 0.05, red)
		for i in 2:
			_crab_leg(m, bc + Vector3(sx * 0.12, -0.02, -0.02 - i * 0.07), sx, 0.18, 0.06, 0.022, red)
	_claw(m, bc + Vector3(0.13, -0.02, 0.06), bc + Vector3(0.2, -0.04, 0.2), 0.13, red, Color("#ffd2c0"))
	_claw(m, bc + Vector3(-0.13, -0.02, 0.06), bc + Vector3(-0.18, -0.05, 0.17), 0.09, red, Color("#ffd2c0"))


static func turtle_hatchlings(k: CritterKit) -> void:
	var m := k.part("body")
	var spots: Array[Vector3] = [Vector3(-0.3, 0, 0.06), Vector3(0.02, 0, -0.2), Vector3(0.34, 0, 0.1)]
	for i in 3:
		_hatchling(m, spots[i], 0.24, [0.35, -0.1, -0.3][i])


static func _hatchling(m: MeshKit, at: Vector3, s: float, turn: float) -> void:
	var rot := Basis(Vector3.UP, turn)
	var skin := Color("#8cbf72")
	var shell := Color("#5d8a4a")
	K.dome_shell(m, at + rot * Vector3(0, s * 0.32, 0), Vector3(s * 0.48, s * 0.28, s * 0.56), shell, Color("#47703a"), Color("#d8c98e"))
	var hc := at + rot * Vector3(0, s * 0.36, s * 0.7)
	var hr := s * 0.27
	K.blob(m, hc, Vector3(hr, hr * 0.9, hr), skin)
	K.face(m, hc, hr, {"eye": 0.3, "eye_x": 0.45, "iris": Color("#2a3a20")})
	for sx: float in [-1.0, 1.0]:
		K.blob(m, at + rot * Vector3(sx * s * 0.55, s * 0.2, s * 0.28), Vector3(s * 0.36, s * 0.05, s * 0.14), skin, skin.darkened(0.1), rot * Basis(Vector3.UP, sx * 0.55), 5, 9)
		K.blob(m, at + rot * Vector3(sx * s * 0.42, s * 0.16, -s * 0.42), Vector3(s * 0.18, s * 0.05, s * 0.1), skin, skin.darkened(0.1), rot * Basis(Vector3.UP, -sx * 0.5), 4, 8)


static func pelican(k: CritterKit) -> void:
	var orange := Color("#f6aa3a")
	var b := k.bird({"r": 0.32, "leg": 0.14, "col": Color("#f3f1ed"), "belly": Color("#ffffff"), "upright": 0.45, "head": 0.16,
		"neck": 0.14, "beak": "none", "wing_col": Color("#e7e3dc"), "wing_tip": Color("#3b3b45"), "tail": 0.12,
		"leg_col": Color("#f19a3a"), "leg_r": 0.025, "face": {"iris": Color("#5a4a30"), "eye_y": 0.2}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	var bill := hc + Vector3(0, -hr * 0.18, hr + 0.24)
	K.blob(h, bill, Vector3(hr * 0.36, hr * 0.16, 0.28), orange, orange.darkened(0.1))
	K.blob(h, bill + Vector3(0, -hr * 0.55, -0.03), Vector3(hr * 0.42, hr * 0.62, 0.24), Color("#f38d45"), Color("#e8743a"))
	K.ball(h, bill + Vector3(0, -hr * 0.12, 0.27), hr * 0.15, Color("#e8743a"), 4, 7)
	K.paint(h, b.head_rng, hc, b.head_r, Vector3(0, 1, -0.2), 0.6, Color("#fff3c8"))


static func octopus(k: CritterKit) -> void:
	var t := k.tentacles({"head": 0.4, "col": Color("#f37a5c"), "under": Color("#ffb49c"), "wave": [1, 6],
		"tip": Color("#ffc4ae"), "face": {"iris": Color("#3a2a6a"), "eye": 0.27}})
	var m := k.part("body")
	for d: Vector3 in [Vector3(0.4, 0.8, -0.3), Vector3(-0.5, 0.7, -0.2), Vector3(0.1, 0.9, -0.5), Vector3(0.6, 0.4, -0.6), Vector3(-0.3, 0.5, -0.8)]:
		K.patch(m, t.head, Vector3(t.hr, t.hr * 1.12, t.hr * 1.02), d, 0.05, Color("#ff9c80"), Basis(Vector3.RIGHT, -0.2))


static func coconut_crab(k: CritterKit) -> void:
	var col := Color("#5b5fca")
	var light := Color("#9a9ae6")
	var m := k.part("body")
	var bc := Vector3(0, 0.22, 0)
	var br := Vector3(0.3, 0.15, 0.25)
	K.blob(m, bc, br, col, light)
	K.blob(m, Vector3(0, 0.16, -0.3), Vector3(0.21, 0.12, 0.17), light, light.darkened(0.1))
	K.face(m, bc, 0.16, {"eyes": false, "head_r": br, "mouth_y": -0.35, "smile_w": 0.7})
	for sx: float in [-1.0, 1.0]:
		_stalk_eye(m, bc + Vector3(sx * 0.08, 0.1, 0.16), sx, 0.15, 0.06, col)
		for i in 3:
			_crab_leg(m, bc + Vector3(sx * 0.24, -0.02, 0.04 - i * 0.11), sx, 0.22, 0.08, 0.05, col)
		_claw(m, bc + Vector3(sx * 0.2, -0.04, 0.16), Vector3(sx * 0.2, 0.25, 0.46), 0.22, col, Color("#e6e6ff"))
	var nut := Vector3(0, 0.15, 0.68)
	K.ball(m, nut, 0.15, Color("#8a5a32"), 8, 14)
	for a in 3:
		K.ball(m, nut + Vector3(sin(a * 2.1) * 0.045, 0.1 + cos(a * 2.1) * 0.03, 0.1), 0.02, Color("#3a2416"), 3, 6)


static func sandpiper(k: CritterKit) -> void:
	var b := k.bird({"r": 0.18, "leg": 0.24, "col": Color("#a39c92"), "belly": Color("#ffffff"), "upright": 0.15, "head": 0.11,
		"beak_col": Color("#2b2b2b"), "beak_len": 0.17, "beak_r": 0.14, "leg_col": Color("#3a3a3a"), "leg_r": 0.011, "tail": 0.1,
		"wing_col": Color("#8f877c")})
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, -0.7, 0.6), 1.05, Color.WHITE, b.tilt)
	K.paint(k.part("head"), b.head_rng, b.head, b.head_r, Vector3(0, -0.8, 0.5), 0.7, Color.WHITE)


static func pufferfish(k: CritterKit) -> void:
	var col := Color("#ffd24a")
	var f := k.fish({"r": Vector3(0.3, 0.29, 0.33), "col": col, "belly": Color("#fff5cc"), "tail": 0.2, "back_fin": false,
		"side_fin": 0.45, "face_y": 0.2, "face": {"smile": false, "iris": Color("#2a3a6a"), "eye": 0.34}})
	var m := k.part("body")
	var c: Vector3 = f.c
	var r: Vector3 = f.r
	var n := 90
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.z > 0.55:
			continue
		var hit := K.on_blob(c, r, d)
		var nn: Vector3 = hit[1]
		K.cone(m, hit[0] - nn * 0.01, hit[0] + nn * 0.06, 0.016, Color("#f2b43a"), 5)
		if i % 4 == 0 and d.y > -0.2:
			K.patch(m, c, r, d, 0.035, Color("#b07838"))
	var mouth := c + Vector3(0, -0.02, K.front(r, 0.0, -0.02) + 0.005)
	K.blob(m, mouth, Vector3(0.034, 0.029, 0.01), Color("#703845"))
	K.oval(m, mouth + Vector3.BACK * 0.008, 0.035, 0.029, 0.013, Color("#f08a6a"))


static func merkitten(k: CritterKit) -> void:
	var cream := Color("#fdf1de")
	var orange := Color("#f3a04c")
	var dark := Color("#4a3c40")
	var teal := Color("#3ccac0")
	var m := k.part("body")
	var bc := Vector3(0, 0.42, 0.02)
	var br := Vector3(0.19, 0.22, 0.17)
	var rng := K.blob(m, bc, br, cream, cream, Basis.IDENTITY, 10, 16)
	K.paint(m, rng, bc, br, Vector3(-1, 0.3, -0.4), 0.7, orange, Basis.IDENTITY, 0.15)
	K.paint(m, rng, bc, br, Vector3(0.9, 0.5, -0.6), 0.5, dark, Basis.IDENTITY, 0.15)
	var tail_start := m.verts.size()
	var tail := K.smooth([Vector3(0, 0.26, 0.0), Vector3(0.05, 0.1, -0.2), Vector3(0.22, 0.08, -0.38), Vector3(0.38, 0.22, -0.42)], 4)
	K.sweep(m, tail, K.taper(tail.size(), 0.18, 0.05), teal, teal.lightened(0.25), 12, teal.darkened(0.12), 3)
	var end: Vector3 = tail[-1]
	var dir: Vector3 = (end - (tail[-2] as Vector3)).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	for s: float in [-1.0, 1.0]:
		K.fin(m, end, (dir + Vector3.UP * s * 0.9).normalized(), 0.2, 0.09, teal.lightened(0.2), side)
	(m as K.AnimalPart).coat(tail_start, K.Finish.SCALE)
	var h := k.part("head")
	k.pivot("head", Vector3(0, 0.6, 0.02))
	var hc := Vector3(0, 0.78, 0.05)
	var hr := 0.23
	var hrng := K.blob(h, hc, Vector3(hr, hr * 0.9, hr * 0.9), cream, cream, Basis.IDENTITY, 10, 16)
	K.paint(h, hrng, hc, Vector3(hr, hr * 0.9, hr * 0.9), Vector3(-0.8, 0.8, 0), 0.6, orange, Basis.IDENTITY, 0.15)
	K.whiskers(h, hc + Vector3(0, -hr * 0.23, hr * 0.65), Vector3(0.11, 0.07, 0.061), hr * 0.85, Color("#b5816a"))
	K.nose(h, hc + Vector3(0, -hr * 0.12, hr * 0.92), hr * 0.08, Color("#f28aa0"))
	K.face(h, hc, hr, {"head_r": Vector3(hr, hr * 0.9, hr * 0.9), "iris": Color("#2a9a9a"), "eye": 0.27, "mouth_y": -0.32, "smile_w": 0.3})
	K.ear_point(h, hc + Vector3(hr * 0.5, hr * 0.6, -hr * 0.1), Vector3(0.3, 1, -0.1).normalized(), Vector3.BACK, hr * 0.62, hr * 0.38, dark, Color("#f6b0bf"))
	K.ear_point(h, hc + Vector3(-hr * 0.5, hr * 0.6, -hr * 0.1), Vector3(-0.3, 1, -0.1).normalized(), Vector3.BACK, hr * 0.62, hr * 0.38, orange, Color("#f6b0bf"))
	K.star(h, hc + Vector3(hr * 0.55, hr * 0.62, hr * 0.32), Vector3(0.6, 0.4, 0.7), 0.07, Color("#ff8fb4"))
	for sx: float in [-1.0, 1.0]:
		K.limb(m, bc + Vector3(sx * 0.12, 0.08, 0.1), bc + Vector3(sx * 0.11, -0.16, 0.17), 0.05, 0.045, cream)
		K.ball(m, bc + Vector3(sx * 0.11, -0.17, 0.18), 0.055, cream, 5, 9)


static func kappa(k: CritterKit) -> void:
	var green := Color("#7cc65c")
	var u := k.upright({"r": Vector3(0.26, 0.3, 0.24), "col": green, "belly": Color("#f4e8a4"), "leg": 0.1, "head": 0.25,
		"face": {"iris": Color("#3a5020"), "smile_w": 0.5, "mouth_y": -0.38}})
	var m := k.part("body")
	var c: Vector3 = u.c
	var r: Vector3 = u.r
	K.dome_shell(m, c + Vector3(0, 0.02, -r.z * 0.7), Vector3(0.25, 0.3, 0.14), Color("#8f6c40"), Color("#6f5230"), Color("#c8a46a"))
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	var top := hc + Vector3(0, hr * 0.82, -hr * 0.05)
	for i in 14:
		var a := TAU * i / 14.0
		K.ball(h, top + Vector3(cos(a) * hr * 0.52, 0.0, sin(a) * hr * 0.5), hr * 0.12, Color("#f5ecd8"), 3, 6)
		K.cone(h, top + Vector3(cos(a) * hr * 0.6, -hr * 0.08, sin(a) * hr * 0.58), top + Vector3(cos(a) * hr * 0.85, -hr * 0.35, sin(a) * hr * 0.82), hr * 0.12, green.darkened(0.15), 5)
	K.blob(h, top + Vector3(0, hr * 0.03, 0), Vector3(hr * 0.48, hr * 0.06, hr * 0.46), K.glow(Color("#7ad4ff"), 0.3))
	K.blob(h, hc + Vector3(0, -hr * 0.16, hr * 0.92), Vector3(hr * 0.2, hr * 0.12, hr * 0.14), Color("#f2b04a"))


static func sphinx(k: CritterKit) -> void:
	var sand := Color("#e4c27c")
	var blue := Color("#3e62c6")
	var gold := Color("#f6d15a")
	var q := k.quad({"len": 1.2, "tall": 0.42, "wide": 0.52, "leg_r": 0.08, "head": 0.3, "snout": 0.06, "neck": 0.06, "lie": true,
		"col": sand, "belly": sand.lightened(0.15), "muzzle": sand.lightened(0.2), "nose": Color("#b07a50"),
		"face": {"iris": Color("#3a6ab0")}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	var cap_c := hc + Vector3(0, hr * 0.16, -hr * 0.26)
	var cap_r := Vector3(hr * 1.06, hr * 0.94, hr * 0.86)
	var rng := K.blob(h, cap_c, cap_r, blue, blue, Basis.IDENTITY, 12, 18)
	K.stripes(h, rng, cap_c, cap_r, Vector3.UP, 9.0, 0.45, gold)
	for sx: float in [-1.0, 1.0]:
		var lc := hc + Vector3(sx * hr * 0.82, -hr * 0.75, -hr * 0.02)
		var lr := Vector3(hr * 0.24, hr * 0.7, hr * 0.16)
		var lrng := K.blob(h, lc, lr, blue, blue, Basis.IDENTITY, 8, 12)
		K.stripes(h, lrng, lc, lr, Vector3.UP, 5.0, 0.45, gold)
		K.ear_point(h, hc + Vector3(sx * hr * 0.55, hr * 0.85, -hr * 0.2), Vector3(sx * 0.35, 1, 0).normalized(), Vector3.BACK, hr * 0.42, hr * 0.26, sand, Color("#f3c8a8"))
	K.cone(h, hc + Vector3(0, hr * 0.78, hr * 0.38), hc + Vector3(0, hr * 1.05, hr * 0.55), hr * 0.08, gold, 7)
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0.18, -0.12, -0.12), Vector3(0.34, 0.05, -0.3), Vector3(0.36, 0.05, 0.05)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.045, 0.035), sand, Color("#9a6a40"), 8)
