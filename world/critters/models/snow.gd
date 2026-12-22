class_name CrittersSnow
extends RefCounted
## Snowy Peaks' critters, #41 to #50.

const K := preload("res://world/critters/critter_kit.gd")
const Hoofed := preload("res://world/critters/hoofed.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"penguin": penguin(k)
		"arctic_fox": arctic_fox(k)
		"snowy_owl": snowy_owl(k)
		"snow_leopard": snow_leopard(k)
		"red_panda": red_panda(k)
		"mountain_goat": mountain_goat(k)
		"seal_pup": seal_pup(k)
		"ratatoskr": ratatoskr(k)
		"wolpertinger": wolpertinger(k)
		"yeti": yeti(k)
		_: return false
	return true


static func penguin(k: CritterKit) -> void:
	var black := Color("#2b2e3e")
	var white := Color("#fbfbff")
	var orange := Color("#ff9a2e")
	var u := k.upright({"r": Vector3(0.26, 0.34, 0.24), "col": black, "belly": white, "leg": 0.04, "head": 0.21, "leg_r": 0.06,
		"foot": orange, "arms": false, "face_col": white, "face": {"iris": Color("#2a2030"), "mouth_y": -0.42}})
	var m := k.part("body")
	var c: Vector3 = u.c
	var r: Vector3 = u.r
	for sx: float in [-1.0, 1.0]:
		# A sloping paddle with a pale trailing edge, swept back from the shoulder.
		var shoulder := c + Vector3(sx * 0.19, 0.19, 0.035)
		K.vane(m, shoulder, Vector3(sx * 0.17, -0.39, -0.17), Vector3(sx, 0, 0), 0.105, 0.048, black, Color("#536585"), 0.12)
		K.blob(m, Vector3(sx * 0.14, 0.038, 0.135), Vector3(0.094, 0.036, 0.113), orange, Color("#dc6721"), Basis(Vector3.UP, sx * 0.2), 6, 12)
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	# Paired white face discs with the dark cap dipping between them.
	for sx: float in [-1.0, 1.0]:
		K.paint(h, u.head_rng, hc, u.head_r, Vector3(sx * 0.43, 0.05, 0.94), 0.68, white)
		K.paint(h, u.head_rng, hc, u.head_r, Vector3(sx, -0.34, 0.19), 0.42, Color("#ffbb50"))
	K.paint(h, u.head_rng, hc, u.head_r, Vector3(0, 0.53, 1), 0.32, black)
	var beak := hc + Vector3(0, -0.027, 0.193)
	K.blob(h, beak + Vector3(0, -0.019, 0.041), Vector3(0.052, 0.02, 0.064), Color("#d86e23"))
	K.blob(h, beak + Vector3(0, 0.003, 0.039), Vector3(0.056, 0.027, 0.076), orange, Color("#f08528"), Basis(Vector3.RIGHT, 0.12))


## Two tapered locks following each cheek, growing back from just under the eye.
static func _ruff(h: MeshKit, q: Dictionary, col: Color, tip: Color) -> void:
	var hr: float = q.hr
	for sx: float in [-1.0, 1.0]:
		for row in 2:
			var root: Vector3 = q.head + Vector3(sx * 0.72, 0.02 - row * 0.22, 0.21) * hr
			var axis := Vector3(sx * (0.45 - 0.085 * row), -0.2 - 0.1 * row, -0.27) * hr
			var lock := K.curve(root, root + axis * 0.54 + Vector3.DOWN * hr * 0.058, root + axis, 6)
			K.sweep(h, lock, K.taper(lock.size(), hr * 0.289, hr * 0.024), col, tip, 9)


static func arctic_fox(k: CritterKit) -> void:
	var white := Color("#f6f8fc")
	var silver := Color("#b3c6db")
	var q := k.quad({"standing": true, "len": 0.73, "tall": 0.357, "wide": 0.337, "leg": 0.236, "leg_r": 0.056, "head": 0.227, "snout": 0.13, "neck": 0.04,
		"col": silver.lightened(0.37), "head_col": silver.lightened(0.28), "belly": white, "muzzle": Color("#ffffff"), "nose": Color("#2a2630"), "paw": Color("#eef0f6"),
		"face": {"iris": Color("#6a5030")}})
	var m := k.part("body")
	for i in 9:
		var a := TAU * i / 9
		var out := Vector3(cos(a), sin(a), 0)
		var base: Vector3 = q.c + Vector3(0, 0, 0.272) + out * 0.091
		K.vane(m, base, out * 0.12 + Vector3(0, -0.03, -0.15), out, 0.073, 0.056, white, silver.lightened(0.4))
	var h := k.part("head")
	K.paint(h, q.head_rng, q.head, q.head_r, Vector3(0, -0.59, 0.75), 1.09, white)
	_ruff(h, q, white, silver.lightened(0.47))
	K.ears(h, "point", q.head + Vector3(q.hr * 0.5, q.hr * 0.62, -q.hr * 0.18), q.hr * 0.48, white, Color("#e8dce0"), 0.3)
	var t: Vector3 = q.tail
	K.fluffy(k.part("tail"), [t, t + Vector3(0.05, -0.1, -0.2), t + Vector3(0.18, -0.02, -0.42), t + Vector3(0.28, 0.16, -0.46)], 0.147, silver.lightened(0.25), white, 0.45)


static func snowy_owl(k: CritterKit) -> void:
	var white := Color("#fbfbff")
	var b := k.bird({"r": 0.3, "leg": 0.05, "col": white, "belly": white, "upright": 1.0, "head": 0.24, "beak": "hook", "beak_r": 0.18,
		"beak_col": Color("#3a3a44"), "beak_len": 0.091, "wing_col": Color("#f4f4fa"), "tail": 0.1, "leg_col": white,
		"face": {"iris": Color("#ffcf2a"), "eye": 0.24, "eye_x": 0.38, "look": 0.2, "eye_y": 0.08}})
	var fleck := Color("#6d6376")
	for i in 16:
		var d := Vector3(sin(i * 2.4) * 0.9, -0.3 + 0.08 * (i % 9), -0.2 - 0.5 * K.hash01(i))
		K.patch(k.part("body"), b.c, b.r, d, 0.022, fleck, b.tilt, 0.3, 1.8)
	K.paint(k.part("head"), b.head_rng, b.head, b.head_r, Vector3(0, 0.8, -0.12), 0.95, Color("#d4d5e2"))
	# Snowy owls have a white facial disc and dark crescent bars on chest and wings.
	var h := k.part("head")
	var hr: float = b.hr
	for sx: float in [-1.0, 1.0]:
		K.paint(h, b.head_rng, b.head, b.head_r, Vector3(sx * 0.43, 0.1, 1), 0.52, Color("#c2b9ae"))
		K.paint(h, b.head_rng, b.head, b.head_r, Vector3(sx * 0.43, 0.1, 1), 0.37, white)
		K.vane(h, b.head + Vector3(sx * 0.06, 0.27, 0.87) * hr, Vector3(sx * 0.68, 0.22, -0.35) * hr, Vector3.BACK, 0.041, 0.039, white, Color("#deddeb"))
		for i in 5:
			var y := (i - 2) * 0.243
			var path := []
			for step in 5:
				var t := (step - 2) * 0.5
				var x := sx * (0.47 + 0.14 * t + 0.28 * (i % 2))
				var d := Vector3(x, y + 0.062 * t * t - 0.09, 0.85)
				path.append(K.on_blob(b.c, b.r, b.tilt.transposed() * d, b.tilt)[0])
			var bar := k.part("body").verts.size()
			K.chain(k.part("body"), path, 0.011, 0.005, fleck, K.NONE, 5)
			K.lift(k.part("body"), bar, b.c, b.r, b.tilt)
		# Bar the exposed side of the folded flight feathers, following the wing when it flaps.
		var wing := k.part("wing_r" if sx > 0 else "wing_l")
		var shoulder: Vector3 = b.c + b.tilt * b.wing_at * Vector3(sx, 1, 1)
		for i in wing.verts.size():
			var p: Vector3 = b.tilt.transposed() * (wing.verts[i] - shoulder)
			if p.z < -0.15 and sin(61.0 * (p.z - 0.29 * p.y)) > 0.46:
				wing.colors[i] = fleck


static func snow_leopard(k: CritterKit) -> void:
	var grey := Color("#c4c9d1")
	var spot := Color("#5c5c68")
	var q := k.quad({"standing": true, "len": 0.925, "tall": 0.391, "wide": 0.387, "leg": 0.296, "leg_r": 0.071, "head": 0.231, "snout": 0.06, "neck": 0.06,
		"col": grey, "paw": Color("#f7f6f0"), "belly": Color("#f6f6f8"), "muzzle": Color("#f6f6f8"), "nose": Color("#f0a0b0"),
		"face": {"iris": Color("#7aa6c4")}})
	var m := k.part("body")
	K.rosettes(m, q.c, q.r, 16, 0.045, spot, grey)
	var h := k.part("head")
	K.spots(h, q.head, q.head_r, 14, 0.023, spot, 2.0, 0.31, 0.85)
	K.ears(h, "round", q.head + Vector3(q.hr * 0.62, q.hr * 0.62, -q.hr * 0.25), q.hr * 0.32, spot, Color("#efe2e3"), 0.3)
	_ruff(h, q, Color("#fcf9f6"), grey)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, q.head_rng, q.head, q.head_r, Vector3(0.46 * sx, 0.33, 0.83), 0.36, Color.WHITE)
		for i in 3:
			K.patch(h, q.head, q.head_r, Vector3((0.32 + 0.19 * i) * sx, 0.68 - 0.06 * i, 0.81), 0.017, spot)
			K.patch(h, q.head, q.head_r, Vector3(sx, 0.3 - i * 0.24, 0.34), 0.019, spot, Basis.IDENTITY, 0.31, 1.5)
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0.05, -0.2, -0.22), t + Vector3(0.18, -0.25, -0.6), t + Vector3(0.36, -0.05, -0.78), t + Vector3(0.42, 0.15, -0.66)], 4)
	K.sweep(k.part("tail"), tail, K.swell(tail.size(), 0.084, 0.105, 0.088, 0.67), grey, spot, 12, spot, 3)


static func red_panda(k: CritterKit) -> void:
	var rust := Color("#cc532b")
	var dark := Color("#3c2622")
	var white := Color("#fcf6ee")
	var q := k.quad({"standing": true, "len": 0.713, "tall": 0.356, "wide": 0.344, "leg": 0.19, "leg_r": 0.06, "head": 0.228, "snout": 0.08, "neck": 0.04,
		"col": rust, "belly": dark, "leg_col": dark, "paw": dark, "muzzle": white, "nose": dark,
		"face": {"iris": Color("#3a2416")}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	for sx: float in [-1.0, 1.0]:
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(sx * 0.42, -0.06, 0.85), 0.51, Color("#79332a"))
		K.patch(h, hc, q.head_r, Vector3(sx * 0.41, 0.55, 0.76), 0.031, white, Basis.IDENTITY, 0.39, 1.7)
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(sx * 0.86, -0.33, 0.62), 0.74, white, Basis.IDENTITY, 0.1)
	_ruff(h, q, white, Color("#ffe0bc"))
	K.ears(h, "point", hc + Vector3(q.hr * 0.6, q.hr * 0.6, -q.hr * 0.2), q.hr * 0.69, white, rust.darkened(0.14), 0.4)
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0, -0.06, -0.2), t + Vector3(0.1, 0.0, -0.45), t + Vector3(0.18, 0.14, -0.55)], 8)
	K.sweep(k.part("tail"), tail, K.swell(tail.size(), 0.07, 0.12, 0.078, 0.5), Color("#f4984b"), rust, 14, Color("#8c3522"), 4)


static func mountain_goat(k: CritterKit) -> void:
	var white := Color("#f7f5ef")
	var q := Hoofed.build(k, {"len": 0.92, "tall": 0.464, "wide": 0.42, "leg": 0.355, "leg_r": 0.061, "hoof": Color("#423735"),
		"head": 0.201, "snout": 0.094, "neck": 0.172, "neck_r": 0.119, "col": white, "belly": Color("#e1d9ce"),
		"muzzle": Color("#fffdf8"), "nose": Color("#3a3036"), "face": {"iris": Color("#c89a3a")}})
	var m := k.part("body")
	# Long guard hairs hang down from a heavier winter coat at the shoulders.
	for sx: float in [-1.0, 1.0]:
		for i in 4:
			var shoulder := Hoofed.flank(q, sx, 0.228 - 0.154*i, 0.57).origin
			K.vane(m, shoulder, Vector3(sx * 0.016, -0.321 + 0.021 * i, -0.11), Vector3(sx, 0, 0), 0.098, 0.053, white, Color("#ded2c6"), 0.04)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	var chin := hc + Vector3(0, -hr * 0.67, hr * 1.08)
	K.vane(h, chin, Vector3(0, -0.19, -0.077), Vector3.BACK, 0.066, 0.042, white, Color("#dacbbf"))
	for sx: float in [-1.0, 1.0]:
		var base := hc + Vector3(sx * hr * 0.32, hr * 0.78, -hr * 0.05)
		var horn := K.smooth([base, base + Vector3(sx * 0.02, hr * 0.45, -hr * 0.2), base + Vector3(sx * 0.04, hr * 0.87, -hr * 0.65)], 3)
		K.sweep(h, horn, K.taper(horn.size(), hr * 0.12, hr * 0.03), Color("#554444"), Color("#221e27"), 7)
		K.ear_long(h, hc + Vector3(sx * hr * 0.69, hr * 0.32, -hr * 0.24), Vector3(sx, 0.35, -0.2).normalized(), Vector3(0, 0.2, 1), hr * 0.83, hr * 0.26, white, Color("#edb9ae"))
	K.blob(k.part("tail"), q.tail + Vector3(0, 0.03, -0.02), Vector3(0.05, 0.07, 0.04), white)


static func seal_pup(k: CritterKit) -> void:
	var white := Color("#fbfbfd")
	var pearl := Color("#c8d6e1")
	var rb := k.round_body({"r": Vector3(0.3, 0.24, 0.36), "col": pearl, "belly": white, "feet": false, "face_y": 0.1,
		"face_r": 0.8, "face": {"eye": 0.34, "iris": Color("#0c0a10"), "eye_x": 0.48, "mouth_y": -0.36}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	K.paint(m, rb.body_rng, c, r, Vector3(0, -0.26, 1), 1.04, white)
	K.spots(m, c, r, 15, 0.022, Color("#a6b7cc"), 2.1, -0.12, 0.41)
	K.nose(m, c + Vector3(0, r.y * 0.02, K.front(r, 0, r.y * 0.02) + 0.01), 0.028, Color("#3a3036"))
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var a := c + Vector3(sx * 0.05, r.y * (-0.04 - i * 0.05), K.front(r, 0.05, -r.y * 0.05))
			K.ball(m, a, 0.006, Color("#645c64"), 3, 6)
			K.chain(m, K.curve(a, a + Vector3(sx * 0.08, 0.01, 0.024), a + Vector3(sx * 0.17, (1 - i) * 0.032, -0.01), 6), 0.005, 0.001, Color("#a8a5b9"), K.NONE, 4)
		K.blob(m, Vector3(sx * 0.24, 0.126, 0.115), Vector3(0.17, 0.053, 0.091), white.darkened(0.04), white.darkened(0.14), Basis(Vector3.BACK, -sx * 0.49) * Basis(Vector3.UP, -sx * 0.3), 8, 14)
	var t := k.part("tail")
	K.blob(t, Vector3(0, 0.17, -0.36), Vector3(0.221, 0.155, 0.29), pearl, white)
	for sx: float in [-1.0, 1.0]:
		K.blob(t, Vector3(sx * 0.08, 0.115, -0.59), Vector3(0.085, 0.043, 0.15), pearl, white, Basis(Vector3.UP, -sx * 0.44), 6, 10)
		for i in 3:
			K.vane(t, Vector3(sx * 0.063, 0.12, -0.52), Vector3(sx * (0.01 + 0.058 * i), 0.065 + i * 0.011, -0.225), Vector3.UP, 0.048, 0.032, pearl, Color("#8faac2"))


static func ratatoskr(k: CritterKit) -> void:
	var col := Color("#9db3dc")
	var cream := Color("#eef2fb")
	var q := k.quad({"len": 0.42, "tall": 0.3, "wide": 0.28, "leg": 0.09, "leg_r": 0.045, "head": 0.18, "snout": 0.05, "neck": 0.03,
		"col": col, "belly": cream, "muzzle": cream, "nose": Color("#3a3050"), "face": {"iris": Color("#3a4a8a")}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.48, hr * 0.62, -hr * 0.12), hr * 0.62, col, Color("#e0d0f0"), 0.12)
	for sx: float in [-1.0, 1.0]:
		K.vane(h, hc + Vector3(sx * hr * 0.52, hr, -hr * 0.16), Vector3(sx * 0.029, 0.098, -0.038), Vector3.BACK, 0.023, 0.017, col, cream)
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(sx * 0.62, -0.36, 0.69), 0.59, cream)
	var t: Vector3 = q.tail
	K.fluffy(k.part("tail"), [t, t + Vector3(0, 0.26, -0.3), t + Vector3(0, 0.58, -0.08), t + Vector3(0, 0.66, 0.06)], 0.14, col, col.lightened(0.35), 0.4)
	var m := k.part("body")
	for sx: float in [-1.0, 1.0]:
		for i in 4:
			var base := t + Vector3(sx * 0.071, 0.211 + i * 0.08, -0.3 + i * i * 0.013)
			var lock := K.curve(base, base + Vector3(sx * 0.064, 0.135, -0.051), base + Vector3(sx * 0.077, 0.221, 0.038), 6)
			K.sweep(k.part("tail"), lock, K.taper(lock.size(), 0.081, 0.01), col, cream, 8)
	var bag: Vector3 = q.c + Vector3(q.W * 0.5 + 0.02, -0.04, 0.0)
	K.blob(m, bag, Vector3(0.04, 0.07, 0.08), Color("#9a6a3a"), Color("#7a4e28"), Basis.IDENTITY, 6, 10)
	K.blob(m, bag + Vector3(0.012, 0.045, 0), Vector3(0.035, 0.03, 0.08), Color("#7a4e28"), Color("#7a4e28"), Basis.IDENTITY, 4, 8)
	K.ball(m, bag + Vector3(0.042, 0.02, 0), 0.014, Color("#ffd24a"), 3, 6)
	var strap: Array = []
	for i in 9:
		var a := lerpf(-0.2, PI + 0.2, i / 8.0)
		strap.append(q.c + Vector3(cos(a) * (q.W * 0.5 + 0.015), sin(a) * (q.H * 0.5 + 0.015), 0.02))
	K.sweep(m, strap, K.taper(9, 0.01, 0.01), Color("#7a4e28"), K.NONE, 5)


static func wolpertinger(k: CritterKit) -> void:
	var col := Color("#a97c55")
	var cream := Color("#f5e9d8")
	var q := k.quad({"len": 0.5, "tall": 0.4, "wide": 0.42, "leg": 0.06, "leg_r": 0.06, "head": 0.25, "snout": 0.04, "neck": 0.0,
		"col": col, "belly": cream, "muzzle": cream, "nose": Color("#f08ca0"), "face": {"iris": Color("#3a2a1c")}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.paint(h, q.head_rng, hc, q.head_r, Vector3(0, 0.44, 1.0), 0.45, Color("#e5bc91"))
	K.paint(h, q.head_rng, hc, q.head_r, Vector3(0, -0.62, 0.7), 1.1, cream)
	_ruff(h, q, cream, col)
	K.ears(h, "long", hc + Vector3(hr * 0.42, hr * 0.7, -hr * 0.25), hr * 1.2, col, Color("#f4b6c2"), 0.55)
	for sx: float in [-1.0, 1.0]:
		K.antler(h, hc + Vector3(sx * hr * 0.23, hr * 0.82, hr * 0.21), sx, 0.27, Color("#84543a"), 3)
		K.blob(k.part("body"), Vector3(sx * 0.18, q.cy - 0.03, -0.1), Vector3(0.09, 0.14, 0.15), col)
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := Vector3(sx * 0.16, q.cy + 0.16, 0.06)
		k.pivot(wname, sh)
		K.wing(k.part(wname), sh, sx, 0.375, 0.22, Color("#f2e4cc"), Color("#775638"), 1.0, 4, Basis(Vector3.BACK, sx * 0.37))
	K.ball(k.part("tail"), q.tail + Vector3(0, 0.02, -0.03), 0.09, Color("#fdf8f0"), 6, 10)


static func yeti(k: CritterKit) -> void:
	var white := Color("#f6f8ff")
	var blue := Color("#8cbaf2")
	var u := k.upright({"r": Vector3(0.42, 0.44, 0.36), "col": white, "belly": white, "leg": 0.12, "head": 0.32, "leg_r": 0.13,
		"arm_r": 0.11, "hand": blue, "foot": blue, "face_col": blue, "arm": Vector3(-0.28, -0.12, 0.46),
		"face": {"iris": Color("#2a3a6a"), "mouth_col": Color("#2a3a6a"), "eye": 0.25}})
	var h := k.part("head")
	# A long shaggy pelt with the tips following the curve of the body.
	for row in 3:
		var y := 0.71 - row * 0.47
		for i in 12:
			var a := TAU * (i + 0.5 * (row % 2)) / 12.0
			if row > 0 and sin(a) > 0.47:
				continue
			var out := Vector3(cos(a), 0, sin(a))
			var tuft: Vector3 = u.c + (out * sqrt(1 - y * y) * 0.91 + Vector3.UP * y) * u.r
			var length := 0.267 + 0.074 * K.hash01(i + 19 * row)
			K.vane(k.part("body"), tuft, out * (0.156 - row * 0.105) + Vector3.DOWN * length, out, 0.131, 0.054, white, Color("#d1e1f7"), 0.093)
	K.forelock(h, u.head, u.head_r, white)
	_ruff(h, u, white, Color("#dce7fa"))
	K.nose(h, u.head + Vector3(0, -0.018, 0.292), 0.036, Color("#456bae"))
	for sx: float in [-1.0, 1.0]:
		K.cone(h, u.head + Vector3(sx * u.hr * 0.5, u.hr * 0.72, -u.hr * 0.1), u.head + Vector3(sx * u.hr * 0.62, u.hr * 1.08, -u.hr * 0.12), u.hr * 0.12, blue.lightened(0.2), 7)
