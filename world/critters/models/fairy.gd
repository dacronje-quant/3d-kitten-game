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
	var mask := Color("#363347")
	var head := K.blob(h, hc, head_r, white, shade, Basis.IDENTITY, 13, 24)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, head, hc, head_r, Vector3(sx * 0.35, 0.08, 1.0), 0.44, mask)
		# Smaller, scalloped coverts across the arched wing.
		var w := k.part("wing_r" if sx > 0 else "wing_l")
		for i in 4:
			var sh := c + Vector3(sx * 0.25, 0.105 - i * 0.029, 0.18 - i * 0.062)
			K.vane(w, sh, Vector3(sx * 0.011, 0.064, -0.19), Vector3(sx, 0, 0), 0.057, 0.018, white, Color("#bdc5e4"), 0.14)
	var b0 := hc + Vector3(0, -0.01, hr * 0.95)
	K.ball(h, b0 + Vector3(0, 0.008, -0.01), hr * 0.32, Color("#26222a"), 4, 8)
	K.blob(h, b0 + Vector3(0, -0.019, 0.061), Vector3(0.036, 0.023, 0.076), Color("#ff952e"), Color("#bc4720"), Basis(Vector3.RIGHT, 0.20))
	for sx: float in [-1.0, 1.0]:
		K.blob(h, b0 + Vector3(sx * 0.015, 0.003, 0.05), Vector3(0.004, 0.004, 0.012), mask, mask, Basis(Vector3.RIGHT, 0.2), 4, 7)
	K.blob(h, b0 + Vector3(0, -0.031, 0.126), Vector3(0.019, 0.009, 0.014), mask, mask, Basis.IDENTITY, 5, 10)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.3, "eye_x": 0.55, "look": 0.5, "smile": false, "iris": Color("#3a2a30")})


static func flamingo(k: CritterKit) -> void:
	var pink := Color("#ff8ab0")
	var deep := Color("#ec4571")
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
		var wing := k.part(wname)
		K.wing(wing, sh, sx, 0.41, 0.22, deep, Color("#33273c"), 0.0, 5, tilt)
		for i in 4:
			var at := sh + Vector3(0.046 * sx, 0.016 - i * 0.031, -0.022 * i)
			K.vane(wing, at, Vector3(0.008 * sx, -0.02, -0.159), Vector3(sx, 0, 0), 0.036, 0.015, pink, deep)
	# Standing on one leg, the other tucked up.
	K.bird_leg(m, c + Vector3(0.05, -0.1, 0.0), Vector3(0.05, 0, 0.02), 0.016, leg_col)
	K.blob(m, Vector3(0.05, 0.01, 0.076), Vector3(0.04, 0.009, 0.046), leg_col)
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
	var hr := 0.076
	var hc: Vector3 = neck[-1] + Vector3(0, 0.015, 0.03)
	var head_r := Vector3(hr, hr * 0.92, hr * 1.05)
	var head := K.blob(h, hc, head_r, pink, pink.lightened(0.21), Basis.IDENTITY, 12, 20)
	K.paint(h, head, hc, head_r, Vector3.BACK, 1.06, Color("#ffe2d4"))
	var beak := K.smooth([hc + Vector3(0, -0.005, hr * 0.7), hc + Vector3(0, -0.01, 0.1), hc + Vector3(0, -0.04, 0.14), hc + Vector3(0, -0.085, 0.135)], 3)
	K.sweep(h, beak, K.swell(beak.size(), 0.031, 0.036, 0.01, 0.43), Color("#fbced1"), Color("#2a2228"), 12)
	for sx: float in [-1.0, 1.0]:
		var edge := K.curve(hc + Vector3(sx * 0.029, -0.019, 0.068), hc + Vector3(sx * 0.037, -0.017, 0.13),
			hc + Vector3(sx * 0.017, -0.06, 0.14), 6)
		K.chain(h, edge, 0.0027, 0.001, Color("#68253a"), K.NONE, 5)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.3, "eye_x": 0.55, "look": 0.5, "smile": false, "iris": Color("#e8b030")})


static func blue_morpho(k: CritterKit) -> void:
	var dark := Color("#2a2232")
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
		_morpho_wing(w, Vector3(sx * 0.03, 0.16, 0.065), Vector3(sx, 0.94, 0.32), 0.49, 0.176)
		_morpho_wing(w, Vector3(sx * 0.03, 0.15, 0.0), Vector3(sx, 0.63, -0.59), 0.39, 0.163)


static func _morpho_wing(w: MeshKit, at: Vector3, axis: Vector3, length: float, width: float) -> void:
	# Two-sided blue scales darken to ink around the border.
	var frame := K.frame(axis, Vector3.UP)
	var c := at + frame.y * length * 0.5
	var r := Vector3(width, length * 0.5, 0.009)
	var span := K.blob(w, c, r, Color.WHITE, K.NONE, frame, 12, 20)
	for i in range(span.x, span.y):
		var p := (frame.transposed() * (w.verts[i] - c)) / r
		var blue := Color("#3045d1").lerp(Color("#59ebff"), absf(p.z))
		w.colors[i] = Color("#161432").lerp(blue, smoothstep(0.36, 0.57, absf(p.z)))
	# Veins fan out from the root. Pearly spots sit just inside the edge.
	for j in range(-2, 3):
		var a := j * 0.42
		var tip := Vector3(sin(a), cos(a), 0) * 0.94
		var vein := []
		for i in 6:
			var d := Vector3(0, -0.87, 0).lerp(tip, i / 5.0)
			d.z = sqrt(1.0 - d.length_squared())
			vein.append(c + frame * (d * r))
		K.chain(w, vein, 0.0042, 0.001, Color("#2b499f"), K.NONE, 4)
		K.blob(w, c + frame * (tip * r), Vector3(0.012, 0.009, 0.006), Color("#fff7e9"), K.NONE, frame, 3, 6)


static func hummingbird(k: CritterKit) -> void:
	var green := Color("#139c72")
	var b := k.bird({"r": 0.2, "leg": 0.05, "col": green, "belly": Color("#eef4ea"), "upright": 0.46, "head": 0.144, "shape": Vector3(0.75, 0.86, 1.29),
		"head_col": green, "beak_len": 0.31, "beak_r": 0.092, "beak_col": Color("#2a2430"), "wings": false, "tail": 0.0,
		"leg_col": Color("#3a3036"), "leg_r": 0.01, "face": {"iris": Color("#201820"), "eye": 0.3}})
	# A ruby gorget with a white crescent arcing beneath it.
	var body := k.part("body")
	var h := k.part("head")
	var throat := Vector3(0, -0.75, 0.65)
	K.paint(body, b.body_rng, b.c, b.r, Vector3(0, -0.25, 1.0), 1.1, Color("#ffefdc"), b.tilt)
	K.paint(h, b.head_rng, b.head, b.head_r, throat, 0.91, Color("#821633"))
	K.paint(h, b.head_rng, b.head, b.head_r, throat, 0.78, K.glow(Color("#fc2753"), 0.12))
	for sx: float in [-1.0, 1.0]:
		K.patch(h, b.head, b.head_r, Vector3(sx, 0.20, 0.22), 0.016, Color("#fcf4ef"), Basis.IDENTITY, 0.45, 1.8)
		for i in 3:
			var dir := Vector3(sx * (0.057 + i * 0.026), -0.07, -0.21 - i * 0.037)
			K.vane(k.part("tail"), b.tail + Vector3(0, 0.025, 0.045), dir, Vector3.UP, 0.042, 0.012, green, Color("#10375c"))
	var wa: Vector3 = b.wing_at
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh: Vector3 = b.c + b.tilt * Vector3(sx * wa.x, wa.y, wa.z)
		K.wing(k.part(wname), sh, sx, 0.49, 0.17, Color("#5db9b0"), Color("#233958"), 1.0, 7, Basis(Vector3.BACK, sx * 0.6))


static func peacock(k: CritterKit) -> void:
	var blue := Color("#1f6ad8")
	var b := k.bird({"r": 0.22, "leg": 0.3, "col": blue, "belly": Color("#1a4aa0"), "upright": 0.55, "head": 0.11, "neck": 0.16,
		"head_col": Color("#2a7cf0"), "beak_col": Color("#b8a890"), "beak_len": 0.07, "wing_col": Color("#c8a070"), "wing_tip": Color("#6a4a30"),
		"tail": 0.0, "leg_col": Color("#9a8a84"), "leg_r": 0.016, "face": {"iris": Color("#2a1a10")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	for sx: float in [-1.0, 1.0]:
		K.paint(h, b.head_rng, hc, b.head_r, Vector3(sx * 0.68, 0.24, 0.8), 0.55, Color("#fffbea"))
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3.UP, 1.2, Color("#1ba59a"), b.tilt)
	for i in 4:
		var a := (i - 1.5) * 0.28
		var top := hc + Vector3(sin(a) * 0.06, hr * 1.9, -hr * 0.35)
		K.limb(h, hc + Vector3(0, hr * 0.8, -hr * 0.1), top, 0.006, 0.005, Color("#2a5ab8"), 5)
		K.ball(h, top, 0.02, Color("#3a8af8"), 4, 7)
	# The great fan, two rows of eyed feathers standing up behind her.
	var t := k.part("tail")
	var base: Vector3 = b.tail + Vector3(0, 0.04, 0)
	var green := Color("#137865")
	var bronze := Color("#60b644")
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
			K.blob(t, eye, Vector3(0.06, 0.072, 0.01), Color("#edad37"), K.NONE, fb, 4, 9)
			K.blob(t, eye + fb.z * 0.007, Vector3(0.036, 0.044, 0.01), Color("#0ac2c6"), K.NONE, fb, 3, 9)
			K.blob(t, eye + fb.z * 0.014 - dir * 0.009, Vector3(0.022, 0.027, 0.008), Color("#222062"), K.NONE, fb, 3, 7)


static func nightingale(k: CritterKit) -> void:
	var b := k.bird({"r": 0.26, "leg": 0.1, "col": Color("#9a7458"), "belly": Color("#efe2cc"), "upright": 0.5, "head": 0.17,
		"beak": "none", "beak_len": 0.08, "tail": 0.32, "wing_tip": Color("#472e29"), "feathers": 6, "tail_col": Color("#b8683a"), "leg_col": Color("#c89a8a"),
		"leg_r": 0.013, "face": {"iris": Color("#2a1a14"), "eye": 0.3}})
	# Singing: the beak open, and golden notes floating up.
	var b0: Vector3 = b.beak
	var h := k.part("head")
	var beak := K.curve(b0, b0 + Vector3(0, 0.024, 0.088), b0 + Vector3(0, 0.009, 0.12), 6)
	K.chain(h, beak, 0.033, 0.003, Color("#3b2c2d"), K.NONE, 9)
	K.limb(h, b0 + Vector3(0, -0.036, -0.006), b0 + Vector3(0, -0.063, 0.09), 0.024, 0.006, Color("#ba7143"))
	K.blob(h, b0 + Vector3(0, -0.031, 0.042), Vector3(0.019, 0.011, 0.039), Color("#ee676a"))
	# Pale eyebrows and a creamy breast above the rust-coloured tail.
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3.BACK, 1.02, Color("#ffedd3"), b.tilt)
	K.paint(h, b.head_rng, b.head, b.head_r, Vector3(0, -0.61, 0.86), 0.83, Color("#ffe8c8"))
	for sx: float in [-1.0, 1.0]:
		K.paint(h, b.head_rng, b.head, b.head_r, Vector3(sx * 0.54, 0.24, 0.84), 0.53, Color("#ffd899"))
		for i in 4:
			K.patch(k.part("body"), b.c, b.r, Vector3(sx * (0.12 + i * 0.13), 0.09 - 0.10 * (i % 2), 1),
				0.012, Color("#ad7b5e"), b.tilt, 0.42, 0.73)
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
		"head": 0.19, "snout": 0.0, "neck": 0.2, "neck_r": 0.103, "col": white, "belly": white,
		"face": {"iris": Color("#8a6ae8"), "eye": 0.3, "smile": false, "eye_x": 0.52}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.48, hr * 0.72, -hr * 0.25), hr * 0.59, white, Color("#ed80ac"), 0.28)
	# Foal muzzle with two soft nostrils and round, dappled haunches.
	var snout := hc + Vector3(0, -0.43, 0.87) * hr
	var muzzle := Vector3(0.57, 0.44, 0.59) * hr
	K.blob(h, snout, muzzle, Color("#ffc8d4"), Color("#ee8aa7"), Basis.IDENTITY, 10, 16)
	K.smile(h, snout, muzzle, -0.14 * hr, hr * 0.48, hr * 0.069, 0.033 * hr, Color("#9c4d68"))
	for sx: float in [-1.0, 1.0]:
		K.patch(h, snout, muzzle, Vector3(sx * 0.52, 0.19, 1.0), hr * 0.091, Color("#9c4d68"), Basis.IDENTITY, 0.52, 0.81)
		var haunch := Vector3(sx * 0.067, q.cy - 0.025, -0.18)
		var r := Vector3(0.10, 0.16, 0.129)
		K.blob(k.part("body"), haunch, r, white, Color("#e4cffd"), Basis.IDENTITY, 8, 12)
		for i in 5:
			K.patch(k.part("body"), haunch, r, Vector3(sx, 0.25 + 0.44 * sin(i * 2.3), cos(i * 2.3) * 0.76), 0.014, pastel[i % 4])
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
	var glass := Color("#afe8f1")
	var vein := Color("#317b97")
	for sx: float in [-1.0, 1.0]:
		K.patch(m, Vector3(0, 0.17, 0.06), Vector3(0.055, 0.058, 0.09), Vector3(sx, 0.5, 0), 0.012, Color("#fbcc51"), Basis.IDENTITY, 0.54, 3.1)
		var wname := "wing_r" if sx > 0 else "wing_l"
		k.pivot(wname, Vector3(sx * 0.03, 0.2, 0.05))
		var w := k.part(wname)
		for fore: bool in [true, false]:
			var at := Vector3(sx * 0.03, 0.2, 0.08 if fore else 0.02)
			var dir := Vector3(sx, 0.27 if fore else 0.09, 0.32 if fore else -0.36).normalized()
			var span := 0.47 if fore else 0.42
			var width := 0.064 if fore else 0.082
			K.bug_wing(w, at, dir, span, width, glass, Vector3.UP)
			# Dark wing stigma, reinforced leading edge and tiny cross-veins.
			var basis := K.frame(dir, Vector3.UP)
			var leading := []
			for i in 9:
				var t := 0.04 + i * 0.115
				var x := sx * width * 0.93 * sqrt(4.0 * t * (1.0 - t))
				leading.append(at + basis * Vector3(x, t * span, 0.001))
				if i in [3, 5, 7]:
					K.limb(w, leading[i], at + basis * Vector3(0, t * span + 0.033, 0.006), 0.0028, 0.0016, vein, 4)
			K.chain(w, leading, 0.005, 0.002, vein, K.NONE, 5)
			K.blob(w, leading[7], Vector3(0.01, 0.025, 0.006), dark, dark, basis, 4, 8)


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
	# Layered, flame-coloured hackles frame the throat.
	var body := k.part("body")
	for i in range(-4, 5):
		var a := i * 0.46
		var normal := Vector3(sin(a), 0, cos(a))
		var neck: Vector3 = hc + normal * 0.051 + Vector3.DOWN * 0.068
		K.vane(body, neck, normal * 0.12 + Vector3.DOWN * (0.21 + cos(a) * 0.046), normal, 0.052, 0.023,
			K.glow(gold, 0.3), K.glow(orange, 0.17), 0.10)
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
		var col := K.glow(gold if i % 2 == 0 else orange, 0.32)
		# Flatten each plume between the shaft and the rim, curving with the tail.
		var depth := 0.43
		var path := []
		for p: Vector3 in pts:
			path.append(Vector3(p.x, p.y / depth, p.z))
		var start := t.verts.size()
		K.sweep(t, path, K.swell(path.size(), 0.034, 0.082, 0.031, 0.79), col, K.glow(red, 0.31), 10)
		for j in range(start, t.verts.size()):
			t.verts[j].y *= depth
			t.normals[j] = (t.normals[j] / Vector3(1, depth, 1)).normalized()
		var fb := K.frame(pts[-1] - pts[-2], Vector3.UP)
		var tip: Vector3 = pts[-1] + fb.y * 0.07
		K.blob(t, tip, Vector3(0.06, 0.1, 0.02), K.glow(red, 0.7), K.NONE, fb, 4, 8)
		K.blob(t, tip + fb.z * 0.014, Vector3(0.035, 0.06, 0.02), K.glow(gold, 1.0), K.NONE, fb, 4, 8)
