class_name CrittersSnow
extends RefCounted
## Snowy Peaks' critters, #41 to #50.

const K := preload("res://world/critters/critter_kit.gd")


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
		K.blob(m, c + Vector3(sx * r.x * 0.95, r.y * 0.05, 0), Vector3(0.05, r.y * 0.55, 0.11), black, black, Basis(Vector3.BACK, sx * 0.25), 6, 10)
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	K.cone(h, hc + Vector3(0, -hr * 0.12, hr * 0.85), hc + Vector3(0, -hr * 0.2, hr * 1.25), hr * 0.17, orange, 8)
	K.paint(h, u.head_rng, hc, u.head_r, Vector3(0, 0.45, 1), 0.3, black, Basis.IDENTITY, 0.1)


static func arctic_fox(k: CritterKit) -> void:
	var white := Color("#f6f8fc")
	var q := k.quad({"len": 0.6, "tall": 0.34, "wide": 0.34, "leg": 0.18, "leg_r": 0.055, "head": 0.24, "snout": 0.13, "neck": 0.04,
		"col": white, "belly": white, "muzzle": Color("#ffffff"), "nose": Color("#2a2630"), "paw": Color("#eef0f6"),
		"face": {"iris": Color("#6a5030")}})
	var m := k.part("body")
	K.shag(m, q.c + Vector3(0, 0.02, q.L * 0.32), Vector3(q.W * 0.5, q.H * 0.5, q.L * 0.22), 22, 0.07, white, -0.3)
	var h := k.part("head")
	K.ears(h, "point", q.head + Vector3(q.hr * 0.5, q.hr * 0.62, -q.hr * 0.18), q.hr * 0.48, white, Color("#e8dce0"), 0.3)
	var t: Vector3 = q.tail
	K.fluffy(k.part("tail"), [t, t + Vector3(0.05, -0.1, -0.2), t + Vector3(0.18, -0.02, -0.42), t + Vector3(0.28, 0.16, -0.46)], 0.12, white, K.NONE, 0.45)


static func snowy_owl(k: CritterKit) -> void:
	var white := Color("#fbfbff")
	var b := k.bird({"r": 0.3, "leg": 0.05, "col": white, "belly": white, "upright": 1.0, "head": 0.24, "beak": "hook", "beak_r": 0.13,
		"beak_col": Color("#3a3a44"), "beak_len": 0.06, "wing_col": Color("#f4f4fa"), "tail": 0.1, "leg_col": white,
		"face": {"iris": Color("#ffcf2a"), "eye": 0.24, "eye_x": 0.38, "look": 0.2, "eye_y": 0.08}})
	var fleck := Color("#3a3a46")
	for i in 16:
		var d := Vector3(sin(i * 2.4) * 0.9, -0.3 + 0.08 * (i % 9), -0.2 - 0.5 * K.hash01(i))
		K.patch(k.part("body"), b.c, b.r, d, 0.022, fleck, b.tilt, 0.3, 1.8)
	for sx: float in [-1.0, 1.0]:
		var w := k.part("wing_r" if sx > 0 else "wing_l")
		for i in 6:
			K.ball(w, b.c + b.tilt * Vector3(sx * b.R * 0.92, b.R * (0.25 - i * 0.14), -b.R * (0.2 + 0.1 * (i % 2))), 0.018, fleck, 3, 5)


static func snow_leopard(k: CritterKit) -> void:
	var grey := Color("#dadce3")
	var spot := Color("#5c5c68")
	var q := k.quad({"len": 0.85, "tall": 0.36, "wide": 0.36, "leg": 0.24, "leg_r": 0.07, "head": 0.25, "snout": 0.06, "neck": 0.06,
		"col": grey, "belly": Color("#f6f6f8"), "muzzle": Color("#f6f6f8"), "nose": Color("#f0a0b0"),
		"face": {"iris": Color("#7aa6c4")}})
	var m := k.part("body")
	K.rosettes(m, q.c, q.r, 16, 0.045, spot, grey)
	var h := k.part("head")
	K.spots(h, q.head, q.head_r, 6, 0.018, spot, 2.0, 0.35, 0.3)
	K.ears(h, "round", q.head + Vector3(q.hr * 0.62, q.hr * 0.62, -q.hr * 0.25), q.hr * 0.24, grey, Color("#f0c8d0"), 0.3)
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0.05, -0.2, -0.22), t + Vector3(0.18, -0.25, -0.6), t + Vector3(0.36, -0.05, -0.78), t + Vector3(0.42, 0.15, -0.66)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.07, 0.085), grey, K.NONE, 12, spot, 4)


static func red_panda(k: CritterKit) -> void:
	var rust := Color("#cc532b")
	var dark := Color("#3c2622")
	var white := Color("#fcf6ee")
	var q := k.quad({"len": 0.62, "tall": 0.32, "wide": 0.32, "leg": 0.16, "leg_r": 0.06, "head": 0.25, "snout": 0.08, "neck": 0.04,
		"col": rust, "belly": dark, "leg_col": dark, "paw": dark, "muzzle": white, "nose": dark,
		"face": {"iris": Color("#3a2416")}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	for sx: float in [-1.0, 1.0]:
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(sx * 0.4, 0.55, 0.75), 0.2, white, Basis.IDENTITY, 0.08)
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(sx * 0.65, -0.25, 0.7), 0.3, white, Basis.IDENTITY, 0.1)
	K.ears(h, "point", hc + Vector3(q.hr * 0.6, q.hr * 0.6, -q.hr * 0.2), q.hr * 0.42, white, rust, 0.4)
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0, -0.06, -0.2), t + Vector3(0.1, 0.0, -0.45), t + Vector3(0.18, 0.14, -0.55)], 4)
	K.sweep(k.part("tail"), tail, K.swell(tail.size(), 0.06, 0.1, 0.07, 0.5), rust, K.NONE, 12, Color("#8a3a20"), 3)


static func mountain_goat(k: CritterKit) -> void:
	var white := Color("#f7f5ef")
	var q := k.quad({"len": 0.75, "tall": 0.46, "wide": 0.42, "leg": 0.3, "leg_r": 0.07, "hooves": true, "hoof": Color("#2a2626"),
		"head": 0.22, "snout": 0.15, "neck": 0.1, "col": white, "belly": white, "muzzle": Color("#fffdf8"), "nose": Color("#3a3036"),
		"face": {"iris": Color("#c89a3a")}})
	var m := k.part("body")
	K.shag(m, q.c, q.r, 60, 0.09, white, -0.5)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	var chin := hc + Vector3(0, -hr * 0.55, hr * 0.9)
	K.cone(h, chin + Vector3(0, hr * 0.1, 0), chin + Vector3(0, -hr * 0.55, -hr * 0.1), hr * 0.18, white, 8)
	for sx: float in [-1.0, 1.0]:
		var base := hc + Vector3(sx * hr * 0.32, hr * 0.78, -hr * 0.05)
		var horn := K.smooth([base, base + Vector3(sx * 0.02, hr * 0.45, -hr * 0.2), base + Vector3(sx * 0.04, hr * 0.6, -hr * 0.55)], 3)
		K.sweep(h, horn, K.taper(horn.size(), hr * 0.12, hr * 0.03), Color("#2a2628"), K.NONE, 7)
		K.ear_long(h, hc + Vector3(sx * hr * 0.75, hr * 0.42, -hr * 0.3), Vector3(sx, 0.35, -0.2).normalized(), Vector3(0, 0.2, 1), hr * 0.55, hr * 0.2, white, Color("#f0d4cc"))
	K.blob(k.part("tail"), q.tail + Vector3(0, 0.03, -0.02), Vector3(0.05, 0.07, 0.04), white)


static func seal_pup(k: CritterKit) -> void:
	var white := Color("#fbfbfd")
	var rb := k.round_body({"r": Vector3(0.3, 0.24, 0.36), "col": white, "belly": Color("#eef0f6"), "feet": false, "face_y": 0.1,
		"face_r": 0.8, "face": {"eye": 0.34, "iris": Color("#0c0a10"), "eye_x": 0.48, "mouth_y": -0.36}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	K.nose(m, c + Vector3(0, r.y * 0.02, K.front(r, 0, r.y * 0.02) + 0.01), 0.028, Color("#3a3036"))
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var a := c + Vector3(sx * 0.05, r.y * (-0.04 - i * 0.05), K.front(r, 0.05, -r.y * 0.05))
			K.limb(m, a, a + Vector3(sx * 0.14, (1 - i) * 0.02, -0.02), 0.004, 0.003, Color("#c8c8d0"), 4)
		K.blob(m, Vector3(sx * 0.27, 0.05, 0.12), Vector3(0.12, 0.03, 0.07), white.darkened(0.04), white.darkened(0.08), Basis(Vector3.UP, sx * 0.6), 5, 9)
	var t := k.part("tail")
	K.blob(t, Vector3(0, 0.15, -0.42), Vector3(0.18, 0.13, 0.2), white)
	for sx: float in [-1.0, 1.0]:
		K.blob(t, Vector3(sx * 0.09, 0.07, -0.64), Vector3(0.07, 0.025, 0.12), white.darkened(0.05), white.darkened(0.1), Basis(Vector3.UP, sx * 0.4), 5, 9)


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
		K.ball(h, hc + Vector3(sx * hr * 0.55, hr * 1.3, -hr * 0.16), hr * 0.11, col.lightened(0.3), 4, 7)
	var t: Vector3 = q.tail
	K.fluffy(k.part("tail"), [t, t + Vector3(0, 0.26, -0.3), t + Vector3(0, 0.58, -0.08), t + Vector3(0, 0.66, 0.06)], 0.14, col, col.lightened(0.35), 0.4)
	var m := k.part("body")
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
	K.ears(h, "long", hc + Vector3(hr * 0.42, hr * 0.7, -hr * 0.25), hr * 1.2, col, Color("#f4b6c2"), 0.55)
	for sx: float in [-1.0, 1.0]:
		K.antler(h, hc + Vector3(sx * hr * 0.18, hr * 0.85, -hr * 0.05), sx, 0.2, Color("#e8d2a8"), 2)
		K.blob(k.part("body"), Vector3(sx * 0.18, q.cy - 0.03, -0.1), Vector3(0.09, 0.14, 0.15), col)
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := Vector3(sx * 0.16, q.cy + 0.16, 0.06)
		k.pivot(wname, sh)
		K.wing(k.part(wname), sh, sx, 0.3, 0.2, Color("#f2e4cc"), Color("#9a7048"), 1.0, 4)
	K.ball(k.part("tail"), q.tail + Vector3(0, 0.02, -0.03), 0.09, Color("#fdf8f0"), 6, 10)


static func yeti(k: CritterKit) -> void:
	var white := Color("#f6f8ff")
	var blue := Color("#8cbaf2")
	var u := k.upright({"r": Vector3(0.42, 0.44, 0.36), "col": white, "belly": white, "leg": 0.12, "head": 0.32, "leg_r": 0.13,
		"arm_r": 0.11, "hand": blue, "foot": blue, "face_col": blue, "arm": Vector3(-0.28, -0.12, 0.46),
		"face": {"iris": Color("#2a3a6a"), "mouth_col": Color("#2a3a6a"), "eye": 0.25}})
	K.shag(k.part("body"), u.c, u.r, 60, 0.11, white, -0.6)
	var h := k.part("head")
	K.shag(h, u.head + Vector3(0, u.hr * 0.1, -u.hr * 0.15), Vector3(u.hr, u.hr * 0.9, u.hr * 0.85), 26, 0.09, white, 0.25)
	for sx: float in [-1.0, 1.0]:
		K.cone(h, u.head + Vector3(sx * u.hr * 0.5, u.hr * 0.72, -u.hr * 0.1), u.head + Vector3(sx * u.hr * 0.62, u.hr * 1.08, -u.hr * 0.12), u.hr * 0.12, blue.lightened(0.2), 7)
