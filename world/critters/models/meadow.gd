class_name CrittersMeadow
extends RefCounted
## Home Meadow's critters, #1 to #11, and #100 the Phoenix.

const K := preload("res://world/critters/critter_kit.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"ladybug": ladybug(k)
		"bunny": bunny(k)
		"duck": duck(k)
		"red_squirrel": red_squirrel(k)
		"house_mouse": house_mouse(k)
		"garden_snail": garden_snail(k)
		"robin": robin(k)
		"hedgehog": hedgehog(k)
		"barn_owl": barn_owl(k)
		"frog": frog(k)
		"baku": baku(k)
		"phoenix": phoenix(k)
		_: return false
	return true


static func ladybug(k: CritterKit) -> void:
	var b := k.bug({"r": 0.42, "col": Color("#e8392c"), "abdomen": Vector3(0.38, 0.3, 0.44), "leg": 0.05,
		"head": 0.16, "thorax": Color("#221c26"), "dark": Color("#221c26")})
	var m := k.part("body")
	var c: Vector3 = b.c
	var r: Vector3 = b.r
	# The line where the wing cases meet, and seven spots.
	var seam := []
	for i in 25:
		var a := lerpf(-1.3, 1.35, i / 24.0)
		seam.append(c + Vector3(0, r.y * cos(a), r.z * sin(a)))
	K.chain(m, seam, 0.008, 0.009, K.INK, K.NONE, 5)
	for d: Vector3 in [Vector3(0.0, 0.5, 0.86), Vector3(0.5, 0.75, 0.3), Vector3(-0.5, 0.75, 0.3), Vector3(0.75, 0.5, -0.25),
			Vector3(-0.75, 0.5, -0.25), Vector3(0.35, 0.65, -0.7), Vector3(-0.35, 0.65, -0.7)]:
		K.patch(m, c, r, d, 0.07, K.INK)
	for sx: float in [-1.0, 1.0]:
		K.patch(m, Vector3(0, b.cy + 0.01, 0.3), Vector3(0.18, 0.15, 0.13), Vector3(sx * 0.8, 0.4, 0.5), 0.05, Color.WHITE)


static func bunny(k: CritterKit) -> void:
	var col := Color("#b4875f")
	var cream := Color("#f5e9d8")
	var q := k.quad({"len": 0.5, "tall": 0.4, "wide": 0.42, "leg": 0.06, "leg_r": 0.06, "head": 0.25, "snout": 0.04,
		"neck": 0.0, "col": col, "belly": cream, "muzzle": cream, "nose": Color("#f08ca0"), "face": {"iris": Color("#3a2a1c")}})
	var h := k.part("head")
	K.ears(h, "long", q.head + Vector3(q.hr * 0.32, q.hr * 0.72, -q.hr * 0.2), q.hr * 1.55, col, Color("#f4b6c2"), 0.2)
	var m := k.part("body")
	for sx: float in [-1.0, 1.0]:
		K.blob(m, Vector3(sx * 0.18, q.cy - 0.03, -0.1), Vector3(0.09, 0.14, 0.15), col)
		K.blob(m, Vector3(sx * 0.17, 0.035, -0.0), Vector3(0.065, 0.04, 0.15), cream)
	K.ball(k.part("tail"), q.tail + Vector3(0, 0.02, -0.03), 0.09, Color("#fdf8f0"), 6, 10)


static func duck(k: CritterKit) -> void:
	var b := k.bird({"r": 0.25, "leg": 0.0, "col": Color("#a98260"), "belly": Color("#dcc5a0"), "upright": -0.15, "head": 0.15,
		"neck": 0.07, "feathers": 3, "shape": Vector3(0.82, 0.8, 1.3), "head_col": Color("#8f6c4b"), "beak": "flat", "beak_col": Color("#f59b2f"),
		"beak_len": 0.17, "wing_col": Color("#8e6b4a"), "tail": 0.13})
	for sx: float in [-1.0, 1.0]:
		K.patch(k.part("body"), b.c, b.r, Vector3(sx, 0.4, -0.3), 0.06, Color("#3f66cf"), b.tilt)
	var m := k.part("body")
	for i in 3:
		_chick(m, Vector3(0.24 + i * 0.13, 0, -0.34 - i * 0.27), 0.2, Color("#ffd84a"), Color("#f59b2f"))


## The whole family shares one model budget. Small eyes still get the
## cornea shader, with fewer rings than the mother's eyes.
static func _chick(m: MeshKit, at: Vector3, s: float, col: Color, beak: Color) -> void:
	K.blob(m, at + Vector3(0, s * 0.45, 0), Vector3(s * 0.5, s * 0.42, s * 0.58), col, col.lightened(0.2), Basis.IDENTITY, 6, 10)
	var hc := at + Vector3(0, s * 0.95, s * 0.28)
	var hr := s * 0.36
	K.ball(m, hc, hr, col, 7, 10)
	K.blob(m, hc + Vector3(0, -hr * 0.2, hr * 0.98), Vector3(hr * 0.42, hr * 0.13, hr * 0.38), beak, K.NONE, Basis.IDENTITY, 4, 8)
	for sx: float in [-1.0, 1.0]:
		K.bead(m, hc + Vector3(sx * 0.48, 0.1, 0.79) * hr, Vector3(sx * 0.5, 0.1, 1), hr * 0.26, Color("#784620"))
		K.blob(m, at + Vector3(sx * s * 0.46, s * 0.5, -s * 0.05), Vector3(s * 0.1, s * 0.2, s * 0.3), col.darkened(0.08), K.NONE, Basis.IDENTITY, 4, 7)
	K.blob(m, at + Vector3(0, s * 0.62, -s * 0.56), Vector3(s * 0.14, s * 0.08, s * 0.14), col, K.NONE, Basis.IDENTITY, 3, 6)


static func red_squirrel(k: CritterKit) -> void:
	var col := Color("#cc5a2c")
	var cream := Color("#f6e4ca")
	var q := k.quad({"len": 0.42, "tall": 0.3, "wide": 0.28, "leg": 0.09, "leg_r": 0.045, "head": 0.18, "snout": 0.05,
		"neck": 0.03, "col": col, "belly": cream, "muzzle": cream, "nose": Color("#5a3428")})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.48, hr * 0.62, -hr * 0.12), hr * 0.62, col, Color("#f0b8a0"), 0.12)
	for sx: float in [-1.0, 1.0]:
		var root := hc + Vector3(sx * hr * 0.55, hr * 1.12, -hr * 0.16)
		K.vane(h, root, Vector3(sx * 0.08, 0.39, -0.12) * hr, Vector3.BACK, hr * 0.09, hr * 0.05, col, col.darkened(0.36))
	var t: Vector3 = q.tail
	var pts := K.curve(t, t + Vector3(0, 0.26, -0.3), t + Vector3(0, 0.58, -0.08), 5)
	pts.append(t + Vector3(0, 0.66, 0.06))
	var tail := K.smooth(pts, 3)
	K.sweep(k.part("tail"), tail, K.swell(tail.size(), 0.056, 0.14, 0.077, 0.55), col.lightened(0.04), col.lightened(0.18), 12)
	var m := k.part("body")
	var a: Vector3 = Vector3(0, 0.1, q.L * 0.5 + 0.05)
	K.blob(m, a, Vector3(0.04, 0.05, 0.04), Color("#b07a3e"), K.NONE, Basis.IDENTITY, 5, 8)
	K.blob(m, a + Vector3(0, 0.04, 0), Vector3(0.046, 0.024, 0.046), Color("#6b4a2a"), K.NONE, Basis.IDENTITY, 4, 8)
	K.limb(m, a + Vector3(0, 0.06, 0), a + Vector3(0, 0.085, 0), 0.008, 0.008, Color("#6b4a2a"), 5)


static func house_mouse(k: CritterKit) -> void:
	var col := Color("#a7a3b2")
	var pink := Color("#f4a9b8")
	var q := k.quad({"len": 0.36, "tall": 0.22, "wide": 0.22, "leg": 0.035, "leg_r": 0.028, "head": 0.15, "snout": 0.09,
		"neck": 0.0, "col": col, "belly": Color("#e9e5ee"), "muzzle": Color("#dcd8e2"), "paw": pink, "nose": Color("#f07d98")})
	K.ears(k.part("head"), "round", q.head + Vector3(q.hr * 0.62, q.hr * 0.7, -q.hr * 0.18), q.hr * 0.55, col, pink, 0.3)
	var t: Vector3 = q.tail
	var line := K.curve(t, t + Vector3(0.2, -0.04, -0.25), t + Vector3(0.32, 0.12, -0.08), 10)
	K.sweep(k.part("tail"), line, K.taper(10, 0.022, 0.009), pink, K.NONE, 8)
	var m := k.part("body")
	var cheese := Vector3(0.0, 0.035, q.L * 0.5 + 0.13)
	K.blob(m, cheese, Vector3(0.06, 0.035, 0.05), Color("#ffd659"), Color("#f2b93a"), Basis(Vector3.UP, 0.5), 5, 8)


static func garden_snail(k: CritterKit) -> void:
	var skin := Color("#f0d48a")
	var m := k.part("body")
	K.blob(m, Vector3(0, 0.075, -0.02), Vector3(0.13, 0.075, 0.42), skin, skin.darkened(0.12))
	var h := k.part("head")
	k.pivot("head", Vector3(0, 0.1, 0.25))
	K.limb(h, Vector3(0, 0.1, 0.24), Vector3(0, 0.22, 0.38), 0.1, 0.1, skin)
	var hc := Vector3(0, 0.25, 0.41)
	K.blob(h, hc, Vector3(0.115, 0.105, 0.1), skin)
	for sx: float in [-1.0, 1.0]:
		var tip := hc + Vector3(sx * 0.075, 0.2, 0.03)
		K.limb(h, hc + Vector3(sx * 0.045, 0.06, 0.0), tip, 0.018, 0.015, skin)
		K.eye(h, tip + Vector3(0, 0.02, 0), Vector3(sx * 0.3, 0.1, 1), 0.045, Color("#4a3020"))
	K.face(h, hc, 0.11, {"eyes": false, "mouth_y": -0.15, "smile_w": 0.5})
	var shell := Vector3(0, 0.33, -0.1)
	K.blob(m, shell, Vector3(0.18, 0.28, 0.28), Color("#ce8140"), Color("#814038"), Basis.IDENTITY, 12, 20)
	for sx: float in [-1.0, 1.0]:
		var stripe := []
		for i in 41:
			var f := i / 40.0
			var a := f * 2.1 * TAU
			var radius := 0.96 - 0.91 * f
			var x := sqrt(1.0 - radius * radius)
			stripe.append(shell + Vector3(sx * x * 0.18, radius * sin(a) * 0.28, radius * cos(a) * 0.28))
		K.chain(m, stripe, 0.025, 0.009, Color("#ffcb77"), K.NONE, 8)


static func robin(k: CritterKit) -> void:
	var orange := Color("#f07a34")
	var b := k.bird({"r": 0.24, "leg": 0.1, "col": Color("#8d6c50"), "belly": Color("#f0e4d0"), "upright": 0.45, "head": 0.16,
		"beak_col": Color("#3a3030"), "beak_len": 0.08, "leg_col": Color("#6a4a3a"), "leg_r": 0.014, "tail": 0.18})
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, 0.15, 1), 0.85, orange, b.tilt)
	K.paint(k.part("head"), b.head_rng, b.head, b.head_r, Vector3(0, -0.6, 0.8), 0.75, orange)


static func hedgehog(k: CritterKit) -> void:
	var tan := Color("#ead2ab")
	var rb := k.round_body({"r": Vector3(0.3, 0.23, 0.36), "col": tan, "belly": Color("#f6e7d0"), "lift": 0.03,
		"face_y": 0.0, "face_r": 0.8, "face": {"eye": 0.22, "iris": Color("#2a1e18"), "eye_x": 0.36, "eye_y": 0.15}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	K.nose(m, c + Vector3(0, -0.01, r.z + 0.01), 0.035, Color("#3a2a2a"))
	var spikes := [Color("#7a5638"), Color("#5e4028"), Color("#a07a55")]
	var n := 226
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.z > 0.3 or d.y < -0.15:
			continue
		var hit := K.on_blob(c, r, d)
		var nn: Vector3 = hit[1]
		var out := (nn + Vector3(0, 0.15, -0.45)).normalized()
		K.limb(m, hit[0] - nn * 0.006, hit[0] + out * (0.082 + 0.026 * K.hash01(i)), 0.043, 0.013, spikes[i % 3], 6)


static func barn_owl(k: CritterKit) -> void:
	var gold := Color("#c28b4e")
	var white := Color("#fcf6ea")
	var b := k.bird({"r": 0.3, "leg": 0.06, "col": gold, "belly": white, "upright": 1.0, "head": 0.25,
		"beak": "hook", "beak_r": 0.13, "beak_col": Color("#e6cdb8"), "beak_len": 0.07, "wing_col": Color("#cc9653"), "tail": 0.1,
		"leg_col": Color("#efe4d8"), "face": {"iris": Color("#573620"), "eye": 0.285, "eye_x": 0.36, "look": 0.2, "eye_y": 0.08}})
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, -0.2, 1), 1.05, white, b.tilt)
	var h := k.part("head")
	for d: Vector3 in [Vector3(0.4, 0.15, 1), Vector3(-0.4, 0.15, 1), Vector3(0, -0.35, 1)]:
		K.paint(h, b.head_rng, b.head, b.head_r, d, 0.735, white, Basis.IDENTITY, 0.18)
	for d: Vector3 in [Vector3(0.6, 0.5, -0.4), Vector3(-0.5, 0.3, -0.6), Vector3(0.2, 0.7, -0.6)]:
		K.patch(k.part("body"), b.c, b.r, d, 0.025, Color("#7a5a3a"), b.tilt)


static func frog(k: CritterKit) -> void:
	var col := Color("#6cc24c")
	var rb := k.round_body({"r": Vector3(0.34, 0.24, 0.32), "col": col, "belly": Color("#eef2a8"), "feet": false, "show_face": false, "lift": 0.02})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	K.paint(m, rb.body_rng, c, r, Vector3(0, -0.7, 0.7), 0.8, Color("#f2f5b6"))
	for sx: float in [-1.0, 1.0]:
		var e := c + Vector3(sx * 0.15, r.y * 0.82, r.z * 0.42)
		K.ball(m, e, 0.1, col, 6, 10)
		K.eye(m, e + Vector3(sx * 0.01, 0.025, 0.045), Vector3(sx * 0.4, 0.2, 1), 0.078, Color("#b88a1e"))
	K.smile(m, c, r, r.y * 0.02, 0.36, 0.035, 0.013)
	K.blush(m, c + Vector3(0.2, 0.0, K.front(r, 0.2, 0.0) - 0.015), 0.045)
	for sx: float in [-1.0, 1.0]:
		K.blob(m, c + Vector3(sx * r.x * 0.82, -r.y * 0.35, -r.z * 0.3), Vector3(0.11, 0.12, 0.19), col)
		K.blob(m, Vector3(sx * r.x * 0.86, 0.025, r.z * 0.05), Vector3(0.08, 0.025, 0.13), col.darkened(0.05))
		K.limb(m, c + Vector3(sx * r.x * 0.5, -r.y * 0.3, r.z * 0.5), Vector3(sx * r.x * 0.56, 0.03, r.z * 0.72), 0.035, 0.03, col)
		var palm := Vector3(sx * r.x * 0.58, 0.02, r.z * 0.8)
		K.blob(m, palm, Vector3(0.05, 0.02, 0.05), col.darkened(0.05))
		for i in 3:
			var pad := palm + Vector3((i - 1) * 0.035, 0, 0.059 - absf(i - 1) * 0.016)
			K.limb(m, palm, pad, 0.014, 0.019, col.lightened(0.12), 6)
	for d: Vector3 in [Vector3(0.5, 0.8, -0.3), Vector3(-0.4, 0.85, -0.5), Vector3(0.1, 0.9, -0.6)]:
		K.patch(m, c, r, d, 0.035, col.darkened(0.2))


static func baku(k: CritterKit) -> void:
	var col := Color("#9f94bd")
	var q := k.quad({"len": 0.95, "tall": 0.55, "wide": 0.52, "leg": 0.2, "leg_r": 0.08, "head": 0.28, "snout": 0.12,
		"neck": 0.04, "col": col, "belly": Color("#dcd4ea"), "muzzle": col.lightened(0.12), "nose": Color("#7a6a8e"),
		"paw": Color("#857699"), "face": {"iris": Color("#5b4a8a")}})
	var m := k.part("body")
	K.paint(m, q.body_rng, q.c, q.r, Vector3(0, 0.55, -0.6), 1.15, Color("#f7f3fb"), Basis.IDENTITY, 0.12)
	var h := k.part("head")
	var tip: Vector3 = q.nose
	K.chain(h, K.curve(tip + Vector3(0, -0.01, -0.04), tip + Vector3(0, 0.0, 0.08), tip + Vector3(0, -0.1, 0.13), 4), 0.06, 0.045, col)
	K.ears(h, "round", q.head + Vector3(q.hr * 0.62, q.hr * 0.72, -q.hr * 0.25), q.hr * 0.3, col, Color("#ecc8e2"), 0.3)
	for d: Vector3 in [Vector3(0.7, 0.6, 0.25), Vector3(-0.6, 0.7, -0.1), Vector3(0.55, 0.5, -0.6), Vector3(-0.7, 0.4, 0.5)]:
		K.patch(m, q.c, q.r, d, 0.04, K.glow(Color("#ffe27a"), 0.4))
	K.ball(k.part("tail"), q.tail, 0.05, col, 4, 8)


static func phoenix(k: CritterKit) -> void:
	var red := Color("#f03c2c")
	var gold := Color("#ffca3c")
	var b := k.bird({"r": 0.32, "leg": 0.14, "col": K.glow(red, 0.25), "belly": K.glow(Color("#ff9b3c"), 0.3), "upright": 0.5,
		"head": 0.2, "beak_col": Color("#ffd36a"), "beak_len": 0.1, "wing_col": K.glow(red, 0.3), "wing_tip": K.glow(gold, 0.6),
		"open": 1.0, "span": 1.0, "chord": 0.55, "feathers": 5, "tail": 0.0, "leg_col": Color("#ffb347"),
		"face": {"iris": Color("#ff9a00")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	for i in 3:
		var a := (i - 1) * 0.4
		var pts := K.curve(hc + Vector3(0, hr * 0.8, -hr * 0.1), hc + Vector3(sin(a) * 0.05, hr * 1.5, -hr * 0.4), hc + Vector3(sin(a) * 0.12, hr * 1.75, -hr * 0.95), 5)
		K.chain(h, pts, 0.03, 0.014, K.glow(gold, 0.6), K.NONE, 7)
		K.blob(h, pts[-1], Vector3(0.03, 0.045, 0.03), K.glow(gold, 0.9), K.NONE, Basis.IDENTITY, 4, 7)
	var t := k.part("tail")
	for i in 5:
		var a := (i - 2) * 0.3
		var p0: Vector3 = b.tail
		var pts := K.curve(p0, p0 + Vector3(sin(a) * 0.25, -0.2, -0.3), p0 + Vector3(sin(a) * 0.55, -0.12 + absf(i - 2) * 0.08, -0.75 - (2 - absi(i - 2)) * 0.12), 8)
		var col := K.glow(red.lerp(gold, 0.15 + (i % 2) * 0.6), 0.7)
		K.chain(t, pts, 0.05, 0.018, col, K.NONE, 7)
		K.blob(t, pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.04, Vector3(0.04, 0.07, 0.04), K.glow(gold, 1.0), K.NONE, K.frame(pts[-1] - pts[-2], Vector3.UP), 4, 7)
