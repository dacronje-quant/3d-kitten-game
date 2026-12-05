class_name CrittersForest
extends RefCounted
## Mushroom Forest's critters, #22 to #31.

const K := preload("res://world/critters/critter_kit.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"fawn": fawn(k)
		"firefly": firefly(k)
		"white_stag": white_stag(k)
		"woodpecker": woodpecker(k)
		"mole": mole(k)
		"cu_sith": cu_sith(k)
		"cait_sith": cait_sith(k)
		"tanuki": tanuki(k)
		"dormouse": dormouse(k)
		"kitsune": kitsune(k)
		_: return false
	return true


static func fawn(k: CritterKit) -> void:
	var tan := Color("#c98d55")
	var cream := Color("#f7e8d0")
	var q := k.quad({"len": 0.62, "tall": 0.34, "wide": 0.3, "leg": 0.42, "leg_r": 0.05, "hooves": true, "hoof": Color("#4a3426"),
		"head": 0.2, "snout": 0.12, "neck": 0.16, "neck_r": 0.075, "col": tan, "belly": cream, "muzzle": cream,
		"nose": Color("#2e2224"), "face": {"iris": Color("#3a2416"), "eye": 0.29}})
	K.spots(k.part("body"), q.c, q.r, 14, 0.032, Color("#fff8ec"), 0.7, 0.2, 0.6)
	var h := k.part("head")
	for sx: float in [-1.0, 1.0]:
		K.ear_long(h, q.head + Vector3(sx * q.hr * 0.6, q.hr * 0.55, -q.hr * 0.25), Vector3(sx * 1.0, 0.55, -0.1).normalized(), Vector3(0, 0.2, 1), q.hr * 0.85, q.hr * 0.36, tan, Color("#f3c9b8"))
	K.blob(k.part("tail"), q.tail + Vector3(0, 0.04, -0.02), Vector3(0.045, 0.07, 0.04), Color("#fffaf2"))


static func firefly(k: CritterKit) -> void:
	var dark := Color("#2e2428")
	var b := k.bug({"r": 0.3, "col": Color("#5a463a"), "abdomen": Vector3(0.19, 0.16, 0.34), "leg": 0.05, "head": 0.13,
		"thorax": Color("#f28a3a"), "head_col": dark, "dark": dark})
	var m := k.part("body")
	var c: Vector3 = b.c
	K.blob(m, c + Vector3(0, -0.02, -0.24), Vector3(0.16, 0.13, 0.15), K.glow(Color("#eaff6a"), 1.0), K.glow(Color("#d8ff40"), 1.0))
	for sx: float in [-1.0, 1.0]:
		var w := k.part("wing_r" if sx > 0 else "wing_l")
		var at := Vector3(sx * 0.06, c.y + 0.15, 0.14)
		K.bug_wing(w, at, Vector3(sx * 0.12, 0.05, -1), 0.4, 0.09, Color("#4a382e"), Vector3.UP)
		K.bug_wing(w, at + Vector3(sx * 0.04, 0.03, 0), Vector3(sx * 0.6, 0.3, -1), 0.38, 0.1, Color("#e6eeff"), Vector3(sx * -0.3, 1, 0))


static func white_stag(k: CritterKit) -> void:
	var white := Color("#f8f6f2")
	var gold := K.glow(Color("#f5cd55"), 0.35)
	var q := k.quad({"len": 0.85, "tall": 0.42, "wide": 0.36, "leg": 0.6, "leg_r": 0.06, "hooves": true, "hoof": Color("#d8b050"),
		"head": 0.22, "snout": 0.16, "neck": 0.3, "neck_r": 0.1, "col": white, "belly": white, "muzzle": Color("#fffdf8"),
		"nose": Color("#3a3036"), "face": {"iris": Color("#6a4a2a")}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	for sx: float in [-1.0, 1.0]:
		K.antler(h, hc + Vector3(sx * hr * 0.4, hr * 0.72, -hr * 0.15), sx, 0.5, gold, 3)
		K.ear_long(h, hc + Vector3(sx * hr * 0.7, hr * 0.4, -hr * 0.3), Vector3(sx, 0.4, -0.1).normalized(), Vector3(0, 0.2, 1), hr * 0.7, hr * 0.3, white, Color("#f6d8d0"))
	K.blob(k.part("tail"), q.tail + Vector3(0, 0.03, -0.02), Vector3(0.05, 0.08, 0.04), white)


static func woodpecker(k: CritterKit) -> void:
	var black := Color("#2c2a32")
	var white := Color("#f7f4ee")
	var b := k.bird({"r": 0.2, "leg": 0.06, "col": black, "belly": white, "upright": 0.9, "head": 0.14, "beak_col": Color("#77777e"),
		"beak_len": 0.14, "beak_r": 0.22, "wing_col": black, "tail": 0.17, "leg_col": Color("#5a5a60")})
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, -0.1, 1), 0.95, white, b.tilt)
	var h := k.part("head")
	K.paint(h, b.head_rng, b.head, b.head_r, Vector3(0, 1, -0.2), 0.95, Color("#e5302a"), Basis.IDENTITY, 0.12)
	K.paint(h, b.head_rng, b.head, b.head_r, Vector3(0, -0.5, 0.8), 0.7, white, Basis.IDENTITY, 0.12)
	for sx: float in [-1.0, 1.0]:
		var w := k.part("wing_r" if sx > 0 else "wing_l")
		for i in 3:
			K.ball(w, b.c + b.tilt * Vector3(sx * b.R * 0.9, b.R * (0.1 - i * 0.3), -b.R * 0.35), 0.022, white, 3, 6)


static func mole(k: CritterKit) -> void:
	var black := Color("#3c3644")
	var pink := Color("#f6a2b6")
	var rb := k.round_body({"r": Vector3(0.28, 0.22, 0.38), "col": black, "belly": Color("#4c4656"), "feet": false, "face_y": 0.12,
		"face_r": 0.62, "face": {"eye": 0.17, "eye_x": 0.42, "eye_y": 0.3, "mouth_y": -0.3, "mouth_col": pink, "iris": Color("#2a2030")}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	var snout := c + Vector3(0, -0.01, r.z * 0.92)
	K.limb(m, snout, snout + Vector3(0, 0.0, 0.1), 0.065, 0.05, pink, 10)
	K.ball(m, snout + Vector3(0, 0.005, 0.12), 0.05, Color("#ff8aa6"), 5, 9)
	for sx: float in [-1.0, 1.0]:
		var paw := Vector3(sx * 0.3, 0.07, 0.16)
		K.blob(m, paw, Vector3(0.12, 0.045, 0.11), pink, pink.darkened(0.1), Basis(Vector3.UP, sx * 0.4) * Basis(Vector3.BACK, sx * 0.3), 6, 10)
		for i in 5:
			var a := lerpf(-0.7, 0.7, i / 4.0)
			K.ball(m, paw + Basis(Vector3.UP, sx * 0.4) * Vector3(sx * sin(a) * 0.1, 0.0, cos(a) * 0.11), 0.026, pink.lightened(0.1), 3, 6)
		K.blob(m, Vector3(sx * 0.16, 0.03, -0.3), Vector3(0.06, 0.03, 0.08), pink)
	K.cone(k.part("tail"), c + Vector3(0, -0.04, -r.z * 0.95), c + Vector3(0, 0.02, -r.z - 0.1), 0.025, pink, 6)


static func cu_sith(k: CritterKit) -> void:
	var mint := Color("#8edcb8")
	var q := k.quad({"len": 0.85, "tall": 0.48, "wide": 0.46, "leg": 0.3, "leg_r": 0.085, "head": 0.3, "snout": 0.17, "neck": 0.08,
		"col": mint, "belly": Color("#c8f2dc"), "muzzle": Color("#d2f6e4"), "nose": Color("#2e3a36"), "paw": Color("#6cc09a"),
		"face": {"iris": Color("#2a6a5a")}})
	K.shag(k.part("body"), q.c, q.r, 46, 0.1, mint.lightened(0.04), 0.0)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.shag(h, hc + Vector3(0, hr * 0.15, -hr * 0.2), Vector3(hr, hr * 0.85, hr * 0.8), 18, 0.08, mint.lightened(0.04), 0.35)
	for sx: float in [-1.0, 1.0]:
		K.ear_long(h, hc + Vector3(sx * hr * 0.78, hr * 0.45, -hr * 0.1), Vector3(sx * 0.55, -1, 0.1).normalized(), Vector3(sx, 0, 0.3), hr * 0.85, hr * 0.32, mint.darkened(0.12))
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0, 0.2, -0.1), t + Vector3(0, 0.38, 0.05), t + Vector3(0, 0.3, 0.2), t + Vector3(0, 0.2, 0.12)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.08, 0.06), mint.darkened(0.04), K.NONE, 10)


static func cait_sith(k: CritterKit) -> void:
	var black := Color("#2a2630")
	var q := k.quad({"len": 0.7, "tall": 0.36, "wide": 0.34, "leg": 0.24, "leg_r": 0.06, "head": 0.27, "snout": 0.05, "neck": 0.05,
		"col": black, "belly": Color("#34303c"), "muzzle": Color("#3c3846"), "nose": Color("#f08aa0"), "paw": black,
		"face": {"iris": K.glow(Color("#6cff7a"), 0.7), "eye": 0.28, "mouth_col": Color("#e0d8e8")}})
	var m := k.part("body")
	var chest: Vector3 = q.c + Vector3(0, -0.02, q.r.z * 0.98)
	K.star(m, chest, Vector3(0, 0.1, 1), 0.1, Color.WHITE)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.5, hr * 0.62, -hr * 0.12), hr * 0.62, black, Color("#f4a6b8"), 0.22)
	for sx: float in [-1.0, 1.0]:
		for i in 2:
			var a: Vector3 = hc + Vector3(sx * hr * 0.32, -hr * (0.32 + i * 0.1), hr * 0.98)
			K.limb(h, a, a + Vector3(sx * hr * 0.55, hr * (0.08 - i * 0.12), -hr * 0.1), 0.006, 0.004, Color("#f0ecf4"), 4)
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0, 0.12, -0.18), t + Vector3(0.02, 0.45, -0.24), t + Vector3(0.06, 0.6, -0.12), t + Vector3(0.1, 0.56, -0.03)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.055, 0.045), black, K.NONE, 10)


static func tanuki(k: CritterKit) -> void:
	var brown := Color("#9c7c5c")
	var dark := Color("#3e3232")
	var cream := Color("#f1e2ca")
	var u := k.upright({"r": Vector3(0.32, 0.33, 0.3), "col": brown, "belly": cream, "leg": 0.08, "head": 0.27, "leg_r": 0.085,
		"foot": dark, "hand": dark, "face_col": cream, "face": {"iris": Color("#2a1e18")}})
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	for sx: float in [-1.0, 1.0]:
		K.paint(h, u.head_rng, hc, u.head_r, Vector3(sx * 0.45, 0.12, 0.9), 0.36, dark, Basis.IDENTITY, 0.1)
	K.nose(h, hc + Vector3(0, -hr * 0.12, hr * 0.93), hr * 0.1, Color("#2a2226"))
	K.ears(h, "round", hc + Vector3(hr * 0.58, hr * 0.72, -hr * 0.2), hr * 0.26, dark, brown, 0.3)
	var c: Vector3 = u.c
	var tail := K.smooth([c + Vector3(0, -0.2, -0.22), c + Vector3(0.12, -0.28, -0.45), c + Vector3(0.28, -0.22, -0.55), c + Vector3(0.4, -0.06, -0.5)], 4)
	K.sweep(k.part("tail"), tail, K.swell(tail.size(), 0.07, 0.13, 0.08, 0.5), brown, dark, 12, dark, 4)


static func dormouse(k: CritterKit) -> void:
	var gold := Color("#e9b565")
	var rb := k.round_body({"r": Vector3(0.24, 0.22, 0.23), "col": gold, "belly": Color("#fcedd2"), "face_r": 0.9, "face_y": 0.12,
		"face": {"eye": 0.4, "iris": Color("#120c10"), "eye_x": 0.42, "mouth_y": -0.42, "smile_w": 0.28}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	K.paint(m, rb.body_rng, c, r, Vector3(0, -0.5, 1), 0.7, Color("#fcedd2"))
	K.nose(m, c + Vector3(0, r.y * 0.0, K.front(r, 0, 0) + 0.005), 0.022, Color("#f28aa0"))
	K.ears(m, "round", c + Vector3(r.x * 0.55, r.y * 0.88, -r.z * 0.05), 0.07, gold, Color("#f6b8c0"), 0.4)
	var tail := K.smooth([c + Vector3(0, -0.12, -0.2), Vector3(0.24, 0.07, -0.12), Vector3(0.26, 0.06, 0.12), Vector3(0.05, 0.06, 0.27), Vector3(-0.12, 0.08, 0.26)], 4)
	K.sweep(k.part("tail"), tail, K.swell(tail.size(), 0.04, 0.075, 0.055, 0.5), gold.darkened(0.05), K.NONE, 12)


static func kitsune(k: CritterKit) -> void:
	var white := Color("#fcf5e6")
	var gold := Color("#f2cc7a")
	var red := Color("#e2463c")
	var blue := K.glow(Color("#5ab8ff"), 0.85)
	var q := k.quad({"len": 0.72, "tall": 0.34, "wide": 0.32, "leg": 0.26, "leg_r": 0.055, "head": 0.25, "snout": 0.17, "neck": 0.07,
		"col": white, "belly": Color("#fffaf0"), "muzzle": Color("#fffaf0"), "nose": Color("#3a2a30"), "paw": gold,
		"face": {"iris": Color("#c63a2a"), "eye": 0.26}})
	var m := k.part("body")
	K.paint(m, q.body_rng, q.c, q.r, Vector3(0, 1, 0), 0.75, gold)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.paint(h, q.head_rng, hc, q.head_r, Vector3(0, 1, -0.5), 0.6, gold)
	K.ears(h, "point", hc + Vector3(hr * 0.5, hr * 0.6, -hr * 0.15), hr * 0.8, gold, white, 0.25)
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, q.head_r, Vector3(sx * 0.3, 0.62, 0.72), 0.03, red, Basis.IDENTITY, 0.3, 2.2)
	var t := k.part("tail")
	var root: Vector3 = q.tail
	for i in 9:
		var a := lerpf(-1.25, 1.25, i / 8.0)
		var pts := [root, root + Vector3(sin(a) * 0.12, 0.1, -0.14), root + Vector3(sin(a) * 0.42, cos(a) * 0.36 + 0.18, -0.28),
			root + Vector3(sin(a) * 0.6, cos(a) * 0.58 + 0.24, -0.22)]
		K.fluffy(t, pts, 0.075, white, blue, 0.35)
