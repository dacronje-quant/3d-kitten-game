class_name CrittersFairy
extends RefCounted
## Fairy Ballet Isle's critters, #60 to #68.

const K := preload("res://world/critters/critter_kit.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"swan": swan(k)
		"flamingo": flamingo(k)
		"blue_morpho": blue_morpho(k)
		"hummingbird": hummingbird(k)
		"peacock": peacock(k)
		"nightingale": nightingale(k)
		"unicorn_foal": unicorn_foal(k)
		"dragonfly": dragonfly(k)
		"firebird": firebird(k)
		_: return false
	return true


static func swan(k: CritterKit) -> void:
	var white := Color("#fbfbff")
	var shade := Color("#dfe2ee")
	var m := k.part("body")
	var c := Vector3(0, 0.2, -0.05)
	var r := Vector3(0.27, 0.2, 0.42)
	K.blob(m, c, r, white, shade, Basis.IDENTITY, 10, 16)
	# A little upturned tail.
	K.blob(m, c + Vector3(0, 0.1, -0.4), Vector3(0.12, 0.06, 0.12), white, shade, Basis(Vector3.RIGHT, 0.6), 5, 10)
	# Wings folded but arched up over her back.
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := c + Vector3(sx * 0.2, 0.1, 0.2)
		k.pivot(wname, sh)
		K.wing(k.part(wname), sh, sx, 0.55, 0.36, white, shade, 0.0, 5, Basis(Vector3.RIGHT, 0.45))
	# A long S of a neck.
	k.pivot("head", c + Vector3(0, 0.1, 0.3))
	var h := k.part("head")
	var neck := K.smooth([c + Vector3(0, 0.06, 0.28), c + Vector3(0, 0.3, 0.44), c + Vector3(0, 0.5, 0.36), c + Vector3(0, 0.66, 0.3), c + Vector3(0, 0.74, 0.36)], 4)
	K.sweep(h, neck, K.taper(neck.size(), 0.1, 0.06), white, K.NONE, 12)
	var hr := 0.107
	var hc: Vector3 = neck[-1] + Vector3(0, 0.02, 0.03)
	var head_r := Vector3(hr, hr * 0.9, hr * 1.1)
	K.blob(h, hc, head_r, white)
	var b0 := hc + Vector3(0, -0.01, hr * 0.95)
	K.ball(h, b0 + Vector3(0, 0.008, -0.01), hr * 0.32, Color("#26222a"), 4, 8)
	K.blob(h, b0 + Vector3(0, -0.019, 0.061), Vector3(0.036, 0.023, 0.076), Color("#ff952e"), Color("#bc4720"), Basis(Vector3.RIGHT, 0.20))
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.3, "eye_x": 0.55, "look": 0.5, "smile": false, "iris": Color("#3a2a30")})


static func flamingo(k: CritterKit) -> void:
	var pink := Color("#ff8ab0")
	var deep := Color("#f2608e")
	var leg_col := Color("#f07a9a")
	var m := k.part("body")
	var c := Vector3(0, 0.66, -0.04)
	var r := Vector3(0.17, 0.15, 0.27)
	var tilt := Basis(Vector3.RIGHT, -0.15)
	K.blob(m, c, r, pink, pink.lightened(0.15), tilt, 10, 16)
	K.blob(m, c + Vector3(0, 0.0, -0.27), Vector3(0.08, 0.05, 0.1), deep, deep, tilt, 5, 9)
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := c + Vector3(sx * 0.13, 0.06, 0.12)
		k.pivot(wname, sh)
		K.wing(k.part(wname), sh, sx, 0.36, 0.22, deep, Color("#2a2228"), 0.0, 4, tilt)
	# Standing on one leg, the other tucked up.
	K.bird_leg(m, c + Vector3(0.05, -0.1, 0.0), Vector3(0.05, 0, 0.02), 0.016, leg_col)
	K.ball(m, Vector3(0.05, 0.33, 0.01), 0.024, leg_col, 4, 8)
	var knee := Vector3(-0.06, 0.42, 0.07)
	K.limb(m, c + Vector3(-0.05, -0.1, 0.0), knee, 0.016, 0.016, leg_col, 6)
	K.ball(m, knee, 0.024, leg_col, 4, 8)
	K.limb(m, knee, Vector3(-0.06, 0.5, -0.13), 0.016, 0.014, leg_col, 6)
	K.blob(m, Vector3(-0.06, 0.5, -0.15), Vector3(0.03, 0.012, 0.04), leg_col, leg_col, Basis.IDENTITY, 4, 7)
	# The S neck, a little head and the bent beak.
	k.pivot("head", c + Vector3(0, 0.08, 0.22))
	var h := k.part("head")
	var neck := K.smooth([c + Vector3(0, 0.06, 0.22), Vector3(0, 0.88, 0.3), Vector3(0, 1.0, 0.2), Vector3(0, 1.12, 0.18), Vector3(0, 1.2, 0.24)], 4)
	K.sweep(h, neck, K.taper(neck.size(), 0.055, 0.035), pink, K.NONE, 10)
	var hr := 0.065
	var hc: Vector3 = neck[-1] + Vector3(0, 0.015, 0.03)
	K.blob(h, hc, Vector3(hr, hr * 0.92, hr * 1.05), pink)
	var beak := K.smooth([hc + Vector3(0, -0.005, hr * 0.7), hc + Vector3(0, -0.01, 0.1), hc + Vector3(0, -0.04, 0.14), hc + Vector3(0, -0.085, 0.135)], 3)
	K.sweep(h, beak, K.taper(beak.size(), 0.026, 0.01), Color("#f8e4e8"), Color("#2a2228"), 8)
	K.face(h, hc, hr, {"head_r": Vector3(hr, hr * 0.92, hr * 1.05), "eye": 0.3, "eye_x": 0.55, "look": 0.5, "smile": false, "iris": Color("#e8b030")})


static func blue_morpho(k: CritterKit) -> void:
	var dark := Color("#2a2232")
	var blue := K.glow(Color("#3a9cff"), 0.25)
	var rim := Color("#1e1a2a")
	var m := k.part("body")
	var body := K.smooth([Vector3(0, 0.12, -0.26), Vector3(0, 0.13, -0.05), Vector3(0, 0.15, 0.1)], 3)
	K.sweep(m, body, K.swell(body.size(), 0.022, 0.04, 0.035, 0.6), dark, K.NONE, 10)
	K.blob(m, Vector3(0, 0.15, 0.1), Vector3(0.05, 0.05, 0.065), dark)
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var z := 0.14 - i * 0.045
			var knee := Vector3(sx * 0.07, 0.07, z + 0.02)
			K.limb(m, Vector3(sx * 0.02, 0.13, z), knee, 0.008, 0.007, dark, 5)
			K.limb(m, knee, Vector3(sx * 0.09, 0.0, z + 0.04), 0.007, 0.006, dark, 5)
	k.pivot("head", Vector3(0, 0.16, 0.15))
	var h := k.part("head")
	var hc := Vector3(0, 0.17, 0.2)
	var hr := 0.058
	K.blob(h, hc, Vector3.ONE * hr, dark)
	K.face(h, hc, hr, {"eye": 0.38, "eye_x": 0.48, "iris": Color("#3a8cff"), "mouth_col": Color("#d8c8e8")})
	for sx: float in [-1.0, 1.0]:
		var pts := K.curve(hc + Vector3(sx * 0.02, hr * 0.8, 0.0), hc + Vector3(sx * 0.05, hr * 2.6, 0.05), hc + Vector3(sx * 0.1, hr * 3.2, 0.13), 5)
		K.chain(h, pts, 0.006, 0.005, dark, K.NONE, 5)
		K.ball(h, pts[-1], 0.014, dark, 4, 7)
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		k.pivot(wname, Vector3(sx * 0.03, 0.16, 0.04))
		var w := k.part(wname)
		var up := Vector3(-sx * 0.45, 1.0, 0).normalized()
		var fore := Vector3(sx, 0.45, 0.45).normalized()
		var fa := Vector3(sx * 0.03, 0.16, 0.07)
		K.bug_wing(w, fa, fore, 0.42, 0.17, rim, up)
		K.bug_wing(w, fa + up * 0.006 + fore * 0.014, fore, 0.37, 0.14, blue, up)
		var hind := Vector3(sx, 0.3, -0.55).normalized()
		var ha := Vector3(sx * 0.03, 0.15, 0.0)
		K.bug_wing(w, ha, hind, 0.32, 0.15, rim, up)
		K.bug_wing(w, ha + up * 0.006 + hind * 0.012, hind, 0.28, 0.12, blue, up)
		for i in 2:
			var side := up.cross(fore).normalized()
			K.ball(w, fa + fore * (0.34 + i * 0.035) + side * (0.06 - i * 0.03) + up * 0.012, 0.012, Color("#fbf6ff"), 3, 6)


static func hummingbird(k: CritterKit) -> void:
	var green := Color("#2fbf7a")
	var b := k.bird({"r": 0.2, "leg": 0.05, "col": green, "belly": Color("#eef4ea"), "upright": 0.6, "head": 0.15,
		"head_col": green, "beak_len": 0.26, "beak_r": 0.077, "beak_col": Color("#2a2430"), "wings": false, "tail": 0.14,
		"tail_col": Color("#1f8a5a"), "leg_col": Color("#3a3036"), "leg_r": 0.01, "face": {"iris": Color("#201820"), "eye": 0.3}})
	K.paint(k.part("head"), b.head_rng, b.head, b.head_r, Vector3(0, -0.75, 0.65), 0.6, K.glow(Color("#ff2a5a"), 0.2))
	var wa: Vector3 = b.wing_at
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh: Vector3 = b.c + b.tilt * Vector3(sx * wa.x, wa.y, wa.z)
		K.wing(k.part(wname), sh, sx, 0.42, 0.17, Color("#8ee0c8"), Color("#3aa888"), 1.0, 4, Basis(Vector3.BACK, sx * 0.6))


static func peacock(k: CritterKit) -> void:
	var blue := Color("#1f6ad8")
	var b := k.bird({"r": 0.22, "leg": 0.3, "col": blue, "belly": Color("#1a4aa0"), "upright": 0.55, "head": 0.11, "neck": 0.16,
		"head_col": Color("#2a7cf0"), "beak_col": Color("#b8a890"), "beak_len": 0.07, "wing_col": Color("#c8a070"), "wing_tip": Color("#6a4a30"),
		"tail": 0.0, "leg_col": Color("#9a8a84"), "leg_r": 0.016, "face": {"iris": Color("#2a1a10")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	for i in 4:
		var a := (i - 1.5) * 0.28
		var top := hc + Vector3(sin(a) * 0.06, hr * 1.9, -hr * 0.35)
		K.limb(h, hc + Vector3(0, hr * 0.8, -hr * 0.1), top, 0.006, 0.005, Color("#2a5ab8"), 5)
		K.ball(h, top, 0.02, Color("#3a8af8"), 4, 7)
	# The great fan, two rows of eyed feathers standing up behind her.
	var t := k.part("tail")
	var base: Vector3 = b.tail + Vector3(0, 0.04, 0)
	var green := Color("#2f9a58")
	var bronze := Color("#55bfa0")
	for row in 2:
		var n := 11 if row == 0 else 8
		var len := 0.82 if row == 0 else 0.6
		for i in n:
			var a := lerpf(-1.4, 1.4, float(i) / (n - 1))
			var dir := Vector3(sin(a), cos(a), -0.3 + row * 0.08).normalized()
			var fb := K.frame(dir, Vector3.BACK)
			var fwd := Vector3(0, 0, row * 0.03)
			K.vane(t, base + fwd, dir * len, fb.z, 0.106, 0.016, green, bronze, 0.012)
			var eye := base + dir * len * 0.84 + fb.z * 0.017 + fwd
			K.blob(t, eye, Vector3(0.06, 0.072, 0.01), Color("#e8c040"), K.NONE, fb, 3, 8)
			K.blob(t, eye + fb.z * 0.007, Vector3(0.036, 0.044, 0.01), Color("#1a6ab0"), K.NONE, fb, 3, 8)


static func nightingale(k: CritterKit) -> void:
	var b := k.bird({"r": 0.26, "leg": 0.1, "col": Color("#9a7458"), "belly": Color("#efe2cc"), "upright": 0.5, "head": 0.17,
		"beak_col": Color("#4a3a34"), "beak_len": 0.08, "tail": 0.26, "tail_col": Color("#b8683a"), "leg_col": Color("#c89a8a"),
		"leg_r": 0.013, "face": {"iris": Color("#2a1a14"), "eye": 0.3}})
	# Singing: the beak open, and golden notes floating up.
	var b0: Vector3 = b.beak
	K.cone(k.part("head"), b0 + Vector3(0, -0.02, -0.01), b0 + Vector3(0, -0.06, 0.06), 0.022, Color("#6a5448"))
	var hc: Vector3 = b.head
	k.pivot("notes", hc + Vector3(0.2, 0.1, 0))
	var m := k.part("notes")
	var gold := K.glow(Color("#ffd24a"), 0.9)
	for i in 3:
		var at := hc + Vector3(0.14 + i * 0.13, 0.12 + i * 0.1 + (i % 2) * 0.05, 0.06 - i * 0.04)
		K.blob(m, at, Vector3(0.042, 0.032, 0.03), gold, K.NONE, Basis(Vector3.BACK, 0.4), 5, 9)
		var top := at + Vector3(0.036, 0.16, 0)
		K.limb(m, at + Vector3(0.036, 0.0, 0), top, 0.008, 0.008, gold, 5)
		K.blob(m, top + Vector3(0.026, -0.035, 0), Vector3(0.012, 0.045, 0.01), gold, K.NONE, Basis(Vector3.BACK, 0.8), 4, 7)


static func unicorn_foal(k: CritterKit) -> void:
	var white := K.glow(Color("#fdfbff"), 0.15)
	var pastel := [Color("#ffa8d8"), Color("#c8a8ff"), Color("#9ad8ff"), Color("#ffe08a")]
	var q := k.quad({"len": 0.6, "tall": 0.34, "wide": 0.3, "leg": 0.44, "leg_r": 0.05, "hooves": true, "hoof": Color("#e8c46a"),
		"head": 0.21, "snout": 0.12, "neck": 0.2, "neck_r": 0.08, "col": white, "belly": white, "muzzle": Color("#fff0f4"),
		"nose": Color("#f0a0b8"), "face": {"iris": Color("#8a6ae8"), "eye": 0.3}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.45, hr * 0.7, -hr * 0.25), hr * 0.45, white, Color("#ffd0e4"), 0.3)
	K.horn(h, hc + Vector3(0, hr * 0.82, hr * 0.25), Vector3(0, 1, 0.45), hr * 1.1, hr * 0.17, K.glow(Color("#fff4d8"), 0.4), K.glow(Color("#ffc86a"), 0.5))
	# A pastel mane down the back of the neck, and a forelock.
	var neck: Vector3 = q.neck
	var top := hc + Vector3(0, hr * 0.8, -hr * 0.4)
	var low := neck + Vector3(0, 0.08, -0.05)
	for i in 5:
		var p := top.lerp(low, float(i) / 4.0)
		var pts := K.smooth([p, p + Vector3(0.035, 0.02, -0.07), p + Vector3(0.07, -0.05, -0.1)], 3)
		K.sweep(h, pts, K.swell(pts.size(), 0.035, 0.05, 0.02, 0.4), pastel[i % 4], K.NONE, 10)
	var lock := K.smooth([hc + Vector3(0, hr * 0.85, hr * 0.05), hc + Vector3(-0.03, hr * 0.8, hr * 0.5), hc + Vector3(-0.06, hr * 0.45, hr * 0.8)], 3)
	K.sweep(h, lock, K.swell(lock.size(), 0.03, 0.04, 0.015, 0.4), pastel[0], K.NONE, 10)
	var t := k.part("tail")
	var ta: Vector3 = q.tail
	for i in 3:
		var sx := float(i) - 1.0
		K.fluffy(t, [ta, ta + Vector3(sx * 0.04, -0.04, -0.12), ta + Vector3(sx * 0.07, -0.24, -0.17)], 0.055, pastel[i + 1])


static func dragonfly(k: CritterKit) -> void:
	var teal := Color("#2ab8c8")
	var dark := Color("#1e4a6a")
	var m := k.part("body")
	var tail := K.smooth([Vector3(0, 0.14, -0.62), Vector3(0, 0.15, -0.3), Vector3(0, 0.16, 0.0)], 4)
	K.sweep(m, tail, K.taper(tail.size(), 0.022, 0.036), teal, K.NONE, 8, dark, 2)
	K.blob(m, Vector3(0, 0.17, 0.06), Vector3(0.055, 0.058, 0.09), Color("#3a9ac8"), teal)
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var z := 0.11 - i * 0.04
			var knee := Vector3(sx * 0.07, 0.1, z + 0.02)
			K.limb(m, Vector3(sx * 0.02, 0.13, z), knee, 0.007, 0.006, dark, 5)
			K.limb(m, knee, Vector3(sx * 0.09, 0.0, z + 0.05), 0.006, 0.005, dark, 5)
	k.pivot("head", Vector3(0, 0.17, 0.13))
	var h := k.part("head")
	var hc := Vector3(0, 0.185, 0.19)
	var hr := 0.065
	K.blob(h, hc, Vector3(hr, hr * 0.85, hr * 0.75), teal)
	K.face(h, hc, hr, {"head_r": Vector3(hr, hr * 0.85, hr * 0.75), "eye": 0.52, "eye_x": 0.52, "eye_y": 0.25, "iris": Color("#1a5ad0")})
	var glass := K.glow(Color("#c4ecff"), 0.15)
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		k.pivot(wname, Vector3(sx * 0.03, 0.2, 0.05))
		var w := k.part(wname)
		for fore: bool in [true, false]:
			var at := Vector3(sx * 0.03, 0.2, 0.08 if fore else 0.02)
			var dir := Vector3(sx, 0.06, 0.18 if fore else -0.24).normalized()
			K.bug_wing(w, at, dir, 0.46, 0.068, glass, Vector3.UP)
			K.limb(w, at + dir * 0.02 + Vector3(0, 0.006, 0), at + dir * 0.4 + Vector3(0, 0.006, 0), 0.004, 0.003, Color("#7ab8d8"), 4)
			K.blob(w, at + dir * 0.4 + Vector3(0, 0.007, 0), Vector3(0.012, 0.006, 0.012), dark, K.NONE, Basis.IDENTITY, 3, 6)


static func firebird(k: CritterKit) -> void:
	var orange := Color("#ff7a1e")
	var gold := Color("#ffcf3a")
	var red := Color("#e8322a")
	var b := k.bird({"r": 0.26, "leg": 0.34, "col": K.glow(red, 0.12), "belly": K.glow(orange, 0.2), "upright": 0.45, "head": 0.15,
		"neck": 0.16, "shape": Vector3(0.8, 0.95, 1.25), "head_col": K.glow(Color("#ff6a2a"), 0.15), "head_under": K.glow(gold, 0.2),
		"beak_col": Color("#ffe07a"), "beak_len": 0.09, "beak": "hook", "beak_r": 0.18, "wing_col": K.glow(orange, 0.25),
		"wing_tip": K.glow(gold, 0.5), "feathers": 5, "span": 0.5, "chord": 0.3, "tail": 0.0,
		"leg_col": Color("#d89a3a"), "leg_r": 0.02, "face": {"iris": Color("#ff5a00")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	for i in 3:
		var a := (i - 1) * 0.6
		var pts := K.smooth([hc + Vector3(sin(a) * 0.03, hr * 0.8, -hr * 0.1), hc + Vector3(sin(a) * 0.1, hr * 1.7, -hr * 0.2), hc + Vector3(sin(a) * 0.18, hr * 2.2, -hr * 0.7)], 3)
		K.sweep(h, pts, K.taper(pts.size(), 0.016, 0.009), K.glow(gold, 0.6), K.NONE, 6)
		K.blob(h, pts[-1], Vector3(0.03, 0.045, 0.03), K.glow(gold, 1.0), K.NONE, K.frame(pts[-1] - pts[-2], Vector3.UP), 4, 7)
	# Long streamers that droop to the ground and curl up, each ending in a flame "eye".
	var t := k.part("tail")
	var p0: Vector3 = b.tail
	for i in 7:
		var a := (i - 3) * 0.26
		var len := 1.25 + (3 - absi(i - 3)) * 0.12
		var y0 := -p0.y + 0.05
		var pts := K.smooth([p0, p0 + Vector3(sin(a) * 0.15, -0.14, -0.28), p0 + Vector3(sin(a) * 0.45, y0 * 0.75, -0.65 * len),
			p0 + Vector3(sin(a) * 0.65, y0, -0.95 * len), p0 + Vector3(sin(a) * 0.72, y0 + 0.08, -1.12 * len)], 3)
		var col := K.glow(gold if i % 2 == 0 else orange, 0.55)
		K.sweep(t, pts, K.taper(pts.size(), 0.04, 0.018), col, K.glow(red, 0.5), 8)
		var fb := K.frame(pts[-1] - pts[-2], Vector3.UP)
		var tip: Vector3 = pts[-1] + fb.y * 0.07
		K.blob(t, tip, Vector3(0.06, 0.1, 0.02), K.glow(red, 0.7), K.NONE, fb, 4, 8)
		K.blob(t, tip + fb.z * 0.014, Vector3(0.035, 0.06, 0.02), K.glow(gold, 1.0), K.NONE, fb, 4, 8)
