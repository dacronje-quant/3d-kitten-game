class_name CrittersTower
extends RefCounted
## Wizard's Tower's critters, #51 to #59.

const K := preload("res://world/critters/critter_kit.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"potion_slime": potion_slime(k)
		"raven": raven(k)
		"fruit_bat": fruit_bat(k)
		"fire_salamander": fire_salamander(k)
		"clockwork_mouse": clockwork_mouse(k)
		"bookworm": bookworm(k)
		"moon_rabbit": moon_rabbit(k)
		"glowworm": glowworm(k)
		"baby_dragon": baby_dragon(k)
		_: return false
	return true


static func potion_slime(k: CritterKit) -> void:
	var col := K.glow(Color("#8ff0b0"), 0.3)
	var rb := k.round_body({"r": Vector3(0.3, 0.24, 0.28), "col": col, "belly": K.glow(Color("#5ad890"), 0.3), "feet": false,
		"lift": 0.0, "face_y": 0.05, "face_r": 0.75, "face": {"big": false, "eye": 0.16, "eye_x": 0.36, "mouth_col": Color("#2a6a40")}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	var top := K.smooth([c + Vector3(0, r.y * 0.75, 0), c + Vector3(0, r.y * 1.08, 0), c + Vector3(0.04, r.y * 1.25, -0.02)], 3)
	K.sweep(m, top, K.taper(top.size(), 0.09, 0.02), col, K.NONE, 12)
	var shine := K.glow(Color("#f2fff6"), 0.6)
	for i in 7:
		var d := Vector3(sin(i * 2.3) * 0.8, 0.2 + 0.1 * (i % 4), cos(i * 1.7) * 0.5 - 0.3)
		var hit := K.on_blob(c, r, d)
		K.ball(m, hit[0], 0.018 + 0.012 * K.hash01(i), shine, 3, 6)
	K.blob(m, c + Vector3(-r.x * 0.5, r.y * 0.55, r.z * 0.45), Vector3(0.05, 0.025, 0.02), shine, shine, Basis(Vector3.BACK, 0.6), 4, 7)
	for sx: float in [-1.0, 1.0]:
		K.blob(m, Vector3(sx * r.x * 0.7, 0.03, r.z * 0.2), Vector3(0.09, 0.03, 0.1), col)


static func raven(k: CritterKit) -> void:
	var black := Color("#2c2c42")
	var b := k.bird({"r": 0.25, "leg": 0.12, "col": black, "belly": Color("#363652"), "upright": 0.4, "head": 0.17,
		"beak_col": Color("#1c1c26"), "beak_len": 0.16, "beak_r": 0.3, "leg_col": Color("#1c1c26"), "leg_r": 0.016, "tail": 0.24,
		"wing_col": Color("#262640"), "wing_tip": Color("#3a3a6a"), "face": {"iris": Color("#3a2a20")}})
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0.3, 1, 0.2), 0.5, Color("#4a4a80"), b.tilt)
	K.paint(k.part("head"), b.head_rng, b.head, b.head_r, Vector3(0.2, 1, 0.3), 0.5, Color("#4a4a80"))


static func fruit_bat(k: CritterKit) -> void:
	var brown := Color("#7c5a44")
	var gold := Color("#c8904e")
	var skin := Color("#9a7464")
	var m := k.part("body")
	var bc := Vector3(0, 0.34, 0)
	K.blob(m, bc, Vector3(0.16, 0.2, 0.15), brown, brown.darkened(0.1))
	K.blob(m, bc + Vector3(0, 0.12, 0.02), Vector3(0.15, 0.1, 0.14), gold, gold)
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := bc + Vector3(sx * 0.12, 0.08, 0)
		k.pivot(wname, sh)
		K.bat_wing(k.part(wname), sh, sx, 0.5, skin.darkened(0.35), skin, 0.6)
		K.limb(m, bc + Vector3(sx * 0.07, -0.16, 0), Vector3(sx * 0.08, 0.02, 0.02), 0.025, 0.02, skin, 6)
	var h := k.part("head")
	k.pivot("head", bc + Vector3(0, 0.18, 0))
	var hc := bc + Vector3(0, 0.28, 0.04)
	var hr := 0.13
	K.blob(h, hc, Vector3(hr, hr * 0.95, hr * 0.95), gold)
	var mc := hc + Vector3(0, -hr * 0.25, hr * 0.8)
	var mr := Vector3(hr * 0.45, hr * 0.35, hr * 0.5)
	K.blob(h, mc, mr, gold.lightened(0.1))
	K.nose(h, mc + Vector3(0, mr.y * 0.4, mr.z * 0.85), hr * 0.12, Color("#2a1a1a"))
	K.face(h, hc, hr, {"head_r": Vector3(hr, hr * 0.95, hr * 0.95), "iris": Color("#3a1a10"), "eye": 0.28, "mouth_c": mc, "mouth_r": mr, "smile_w": 0.4})
	K.ears(h, "point", hc + Vector3(hr * 0.55, hr * 0.6, -hr * 0.1), hr * 0.75, skin, Color("#e8a898"), 0.35)


static func fire_salamander(k: CritterKit) -> void:
	var black := Color("#25252c")
	var yellow := Color("#ffd02a")
	var m := k.part("body")
	var line := K.smooth([Vector3(0.12, 0.06, -0.5), Vector3(-0.06, 0.07, -0.25), Vector3(0.0, 0.09, 0.0), Vector3(0.04, 0.1, 0.18)], 4)
	var width := K.swell(line.size(), 0.02, 0.08, 0.07, 0.65)
	K.sweep(m, line, width, black, K.NONE, 12, yellow, 4)
	for i in 5:
		var p: Vector3 = line[3 + i * 2]
		var n := Vector3(0.4 if i % 2 == 0 else -0.4, 0.92, 0)
		K.blob(m, p + n * width[3 + i * 2] * 0.96, Vector3(0.028, 0.012, 0.038), yellow, yellow, K.frame(n, Vector3.BACK), 5, 9)
	for sx: float in [-1.0, 1.0]:
		for z: float in [0.12, -0.18]:
			var hip := line[10 if z > 0 else 5] as Vector3
			var foot := Vector3(sx * 0.15, 0.0, z + 0.05)
			var knee := hip.lerp(foot, 0.53) + Vector3(sx * 0.05, 0.054, -0.032)
			K.chain(m, K.curve(hip, knee, foot + Vector3(0, 0.02, 0), 6), 0.03, 0.021, black, K.NONE, 8)
			K.blob(m, foot + Vector3(0, 0.015, 0.01), Vector3(0.035, 0.012, 0.035), black, black, Basis.IDENTITY, 4, 7)
	var h := k.part("head")
	var neck: Vector3 = line[-1]
	k.pivot("head", neck)
	var hc := neck + Vector3(0, 0.02, 0.1)
	var hr := 0.1
	var hrr := Vector3(hr, hr * 0.7, hr * 1.1)
	K.blob(h, hc, hrr, black)
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, hrr, Vector3(sx * 0.5, 0.8, -0.2), 0.04, yellow)
	K.face(h, hc, hr, {"head_r": hrr, "eye_y": 0.32, "eye": 0.3, "eye_x": 0.48, "iris": Color("#1a1a1a"), "mouth_col": Color("#c8a0b0")})


static func clockwork_mouse(k: CritterKit) -> void:
	var brass := Color("#d9a94a")
	var copper := Color("#c27a42")
	var q := k.quad({"len": 0.36, "tall": 0.22, "wide": 0.22, "leg": 0.035, "leg_r": 0.028, "head": 0.15, "snout": 0.09, "neck": 0.0,
		"col": brass, "belly": brass.lightened(0.2), "muzzle": brass.lightened(0.15), "paw": copper, "nose": Color("#2a2228"),
		"face": {"iris": Color("#2a6ab0")}})
	var m := k.part("body")
	for i in 8:
		var d := Vector3(sin(i * 0.8) * 0.9, 0.3 + 0.08 * (i % 3), cos(i * 0.8))
		var hit := K.on_blob(q.c, q.r, d)
		K.ball(m, hit[0], 0.008, copper, 3, 5)
	var h := k.part("head")
	for sx: float in [-1.0, 1.0]:
		var at: Vector3 = q.head + Vector3(sx * q.hr * 0.65, q.hr * 0.72, -q.hr * 0.18)
		var b := K.frame(Vector3(sx * 0.3, 0, 1).normalized(), Vector3.UP)
		K.blob(h, at, Vector3(0.065, 0.065, 0.02), brass.lightened(0.1), brass, b * Basis(Vector3.RIGHT, PI * 0.5), 5, 10)
		for t in 8:
			var a := TAU * t / 8.0
			K.ball(h, at + Vector3(cos(a) * 0.07, sin(a) * 0.07, 0), 0.014, copper, 3, 5)
		K.ball(h, at + Vector3(0, 0, 0.02), 0.018, copper, 3, 6)
	var top: Vector3 = q.back
	K.limb(m, top, top + Vector3(0, 0.09, 0), 0.014, 0.014, copper, 6)
	for sx: float in [-1.0, 1.0]:
		K.blob(m, top + Vector3(sx * 0.045, 0.11, 0), Vector3(0.045, 0.035, 0.012), brass.lightened(0.1), brass, Basis.IDENTITY, 5, 9)
	var t: Vector3 = q.tail
	var coil: Array = []
	for i in 20:
		var a := i * 0.75
		coil.append(t + Vector3(sin(a) * 0.035, cos(a) * 0.035 - 0.02, -i * 0.012))
	K.sweep(k.part("tail"), coil, K.taper(20, 0.008, 0.006), copper, K.NONE, 5)


static func bookworm(k: CritterKit) -> void:
	var green := Color("#88d860")
	var m := k.part("body")
	var line := K.smooth([Vector3(0.1, 0.06, -0.45), Vector3(-0.08, 0.07, -0.25), Vector3(0.0, 0.08, -0.05), Vector3(0.0, 0.2, 0.08), Vector3(0.0, 0.3, 0.1)], 4)
	K.sweep(m, line, K.taper(line.size(), 0.045, 0.075), green, K.NONE, 12, Color("#a8ec80"), 3)
	var h := k.part("head")
	var hc: Vector3 = line[-1] + Vector3(0, 0.07, 0.02)
	k.pivot("head", line[-1])
	var hr := 0.1
	K.blob(h, hc, Vector3.ONE * hr, green)
	K.face(h, hc, hr, {"eye": 0.24, "eye_x": 0.4, "iris": Color("#3a2a20"), "mouth_y": -0.42})
	var frame_col := Color("#3a2a30")
	for sx: float in [-1.0, 1.0]:
		var e := hc + Vector3(sx * hr * 0.4, hr * 0.15, hr * 0.98)
		K.oval(h, e + Vector3.BACK * hr * 0.044, hr * 0.345, hr * 0.346, hr * 0.039, frame_col)
		K.limb(h, e + Vector3(sx * hr * 0.3, 0, 0), hc + Vector3(sx * hr * 0.95, hr * 0.2, 0), hr * 0.03, hr * 0.03, frame_col, 4)
	K.limb(h, hc + Vector3(-hr * 0.1, hr * 0.15, hr * 1.0), hc + Vector3(hr * 0.1, hr * 0.15, hr * 1.0), hr * 0.04, hr * 0.04, frame_col, 4)
	K.ears(h, "point", hc + Vector3(hr * 0.35, hr * 0.85, 0), hr * 0.4, green, K.NONE, 0.3)
	var book := Vector3(0, 0.0, 0.27)
	for sx: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.BACK, sx * 0.14)
		K.box(m, book + tilt * Vector3(sx * 0.08, 0.008, 0), Vector3(0.16, 0.014, 0.22), Color("#c8423a"), tilt)
		K.box(m, book + tilt * Vector3(sx * 0.074, 0.026, 0), Vector3(0.14, 0.024, 0.2), Color("#fffaf0"), tilt)
		for i in 4:
			K.box(m, book + tilt * Vector3(sx * 0.074, 0.039, -0.06 + i * 0.04), Vector3(0.09, 0.004, 0.008), Color("#a89cb0"), tilt)


static func moon_rabbit(k: CritterKit) -> void:
	var white := K.glow(Color("#fbfaff"), 0.35)
	var q := k.quad({"len": 0.5, "tall": 0.4, "wide": 0.42, "leg": 0.06, "leg_r": 0.06, "head": 0.25, "snout": 0.04, "neck": 0.0,
		"col": white, "belly": white, "muzzle": white, "nose": Color("#f8a0b8"),
		"face": {"iris": Color("#8a7ad8")}})
	var h := k.part("head")
	K.ears(h, "long", q.head + Vector3(q.hr * 0.3, q.hr * 0.72, -q.hr * 0.2), q.hr * 1.6, white, Color("#f8c8e0"), 0.18)
	var m := k.part("body")
	for sx: float in [-1.0, 1.0]:
		K.blob(m, Vector3(sx * 0.18, q.cy - 0.03, -0.1), Vector3(0.09, 0.14, 0.15), white)
	var bowl := Vector3(0.0, 0.0, q.L * 0.5 + 0.17)
	m.cylinder(Transform3D(Basis.IDENTITY, bowl), 0.07, 0.11, 0.1, 14, Color("#b8a0e8"), true, 1, Color("#d8c8ff"))
	K.blob(m, bowl + Vector3(0, 0.1, 0), Vector3(0.095, 0.015, 0.095), K.glow(Color("#fff6c0"), 0.8))
	K.limb(m, bowl + Vector3(0.05, 0.06, 0.0), bowl + Vector3(0.12, 0.3, -0.06), 0.018, 0.024, Color("#c89a60"), 7)
	for i in 6:
		K.star(m, bowl + Vector3(sin(i * 2.0) * 0.12, 0.18 + 0.06 * (i % 3), cos(i * 2.0) * 0.06), Vector3(0, 0.2, 1), 0.025, K.glow(Color("#ffe27a"), 0.8))
	K.ball(k.part("tail"), q.tail + Vector3(0, 0.02, -0.03), 0.09, white, 6, 10)


static func glowworm(k: CritterKit) -> void:
	var m := k.part("body")
	var twig := Color("#7a5a40")
	K.limb(m, Vector3(-0.3, 0.8, 0), Vector3(0.3, 0.84, 0.02), 0.025, 0.02, twig, 8)
	var glow := K.glow(Color("#9af0ff"), 0.9)
	for i in 6:
		var x := lerpf(-0.24, 0.24, i / 5.0)
		var len := 0.35 + 0.3 * K.hash01(i + 3.0)
		var top := Vector3(x, 0.81 + x * 0.06, 0.01)
		K.limb(m, top, top + Vector3(0, -len, 0), 0.003, 0.003, K.glow(Color("#d8faff"), 0.5), 4, false)
		for j in 5:
			K.ball(m, top + Vector3(0, -len * (0.2 + j * 0.2), 0), 0.012 + 0.004 * (j % 2), glow, 3, 5)
	var line := K.smooth([Vector3(-0.2, 0.88, 0.02), Vector3(0.0, 0.93, 0.04), Vector3(0.16, 0.89, 0.07)], 4)
	K.sweep(m, line, K.taper(line.size(), 0.05, 0.055), Color("#e8e0d0"), K.glow(Color("#b8f8ff"), 1.0), 10)
	var h := k.part("head")
	var hc: Vector3 = line[-1] + Vector3(0.04, 0.015, 0.02)
	k.pivot("head", line[-1])
	K.blob(h, hc, Vector3.ONE * 0.078, Color("#e8e0d0"))
	for sx: float in [-1.0, 1.0]:
		var tip := hc + Vector3(sx * 0.06, 0.124, 0.015)
		K.limb(h, hc + Vector3(sx * 0.025, 0.05, 0), tip, 0.007, 0.004, Color("#97b2a1"), 6)
		K.ball(h, tip, 0.015, glow)
	K.face(h, hc, 0.078, {"eye": 0.3, "eye_x": 0.42, "iris": Color("#1a1a2a"), "blush": false})


static func baby_dragon(k: CritterKit) -> void:
	var mint := Color("#8fe0b2")
	var lilac := Color("#d8c8fa")
	var q := k.quad({"len": 0.6, "tall": 0.46, "wide": 0.48, "leg": 0.12, "leg_r": 0.08, "head": 0.3, "snout": 0.12, "neck": 0.04,
		"col": mint, "belly": lilac, "muzzle": mint.lightened(0.12), "nose": Color("#3a6a50"), "paw": mint.darkened(0.08),
		"face": {"iris": Color("#7a4ad8"), "eye": 0.27}})
	var m := k.part("body")
	K.paint(m, q.body_rng, q.c, q.r, Vector3(0, -0.4, 1), 0.8, lilac)
	for i in 6:
		var z := lerpf(0.18, -0.26, i / 5.0)
		var top := Vector3(0, q.cy + q.H * 0.5 * sqrt(maxf(1.0 - pow(z / (q.L * 0.5), 2), 0.0)), z)
		K.cone(m, top - Vector3(0, 0.02, 0), top + Vector3(0, 0.07, -0.02), 0.04, lilac.darkened(0.08), 6)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	for sx: float in [-1.0, 1.0]:
		K.cone(h, hc + Vector3(sx * hr * 0.42, hr * 0.7, -hr * 0.2), hc + Vector3(sx * hr * 0.55, hr * 1.12, -hr * 0.45), hr * 0.13, Color("#fff4d8"), 7)
		K.ear_point(h, hc + Vector3(sx * hr * 0.85, hr * 0.3, -hr * 0.2), Vector3(sx, 0.4, -0.3).normalized(), Vector3(0, 0.3, 1), hr * 0.54, hr * 0.25, mint, lilac)
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := Vector3(sx * q.W * 0.3, q.cy + q.H * 0.4, 0.06)
		k.pivot(wname, sh)
		K.bat_wing(k.part(wname), sh, sx, 0.55, mint.darkened(0.15), lilac.darkened(0.12), 0.7)
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0.05, -0.15, -0.2), t + Vector3(0.18, -0.2, -0.4), t + Vector3(0.3, -0.12, -0.5)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.11, 0.04), mint, K.NONE, 12)
	var end: Vector3 = tail[-1]
	var d: Vector3 = (end - (tail[-2] as Vector3)).normalized()
	K.blob(k.part("tail"), end + d * 0.05, Vector3(0.07, 0.07, 0.02), lilac, lilac, K.frame(d, Vector3.UP) * Basis(Vector3.UP, PI * 0.25) * Basis(Vector3.RIGHT, PI * 0.5), 5, 8)
