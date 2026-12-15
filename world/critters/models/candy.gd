class_name CrittersCandy
extends RefCounted
## Candy Clouds' critters, #32 to #40: the Wonder island.

const K := preload("res://world/critters/critter_kit.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"honeybee": honeybee(k)
		"sugar_glider": sugar_glider(k)
		"marshmallow_sheep": marshmallow_sheep(k)
		"jelly_bear": jelly_bear(k)
		"ant": ant(k)
		"tamarin": tamarin(k)
		"chameleon": chameleon(k)
		"gummy_worm": gummy_worm(k)
		"cloud_whale": cloud_whale(k)
		_: return false
	return true


static func honeybee(k: CritterKit) -> void:
	var yellow := Color("#ffc832")
	var black := Color("#2c2428")
	var b := k.bug({"r": 0.3, "col": yellow, "abdomen": Vector3(0.22, 0.2, 0.3), "leg": 0.06, "head": 0.14,
		"thorax": Color("#e8a830"), "head_col": black, "dark": black})
	var m := k.part("body")
	K.stripes(m, b.body_rng, b.c, b.r, Vector3.BACK, 3.0, 0.42, black, Basis.IDENTITY, Vector3.UP, PI, 0.3)
	var th := Vector3(0, b.cy + 0.006, 0.216)
	for i in 14:
		var y := 1.0 - 2.0 * (i + 0.5) / 14.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), absf(y), sin(a) * sqrt(1.0 - y * y))
		K.ball(m, th + d * Vector3(0.12, 0.1, 0.09), 0.035, Color("#f2b83a"), 3, 6)
	K.cone(m, b.c + Vector3(0, -0.02, -0.28), b.c + Vector3(0, -0.03, -0.36), 0.025, black, 6)
	for sx: float in [-1.0, 1.0]:
		var w := k.part("wing_r" if sx > 0 else "wing_l")
		var at := Vector3(sx * 0.07, b.cy + 0.12, 0.2)
		K.bug_wing(w, at, Vector3(sx * 0.9, 0.55, -0.6), 0.34, 0.11, Color("#eef6ff"), Vector3(sx * -0.4, 1, 0))
		K.bug_wing(w, at + Vector3(0, -0.01, -0.06), Vector3(sx * 0.9, 0.3, -0.9), 0.24, 0.08, Color("#e2eefc"), Vector3(sx * -0.3, 1, 0))


static func sugar_glider(k: CritterKit) -> void:
	var grey := Color("#aaa5b6")
	var cream := Color("#f7f0e8")
	var dark := Color("#3e3844")
	var q := k.quad({"len": 0.34, "tall": 0.2, "wide": 0.24, "leg": 0.08, "leg_r": 0.03, "head": 0.16, "snout": 0.05, "neck": 0.0,
		"col": grey, "belly": cream, "muzzle": cream, "nose": Color("#f09ab0"),
		"face": {"iris": Color("#120c10"), "eye": 0.37, "eye_x": 0.47}})
	var m := k.part("body")
	K.paint(m, q.body_rng, q.c, q.r, Vector3.UP, 0.25, dark, Basis.IDENTITY, 0.08)
	var h := k.part("head")
	K.paint(h, q.head_rng, q.head, q.head_r, Vector3(0, 1, 0.15), 0.22, dark, Basis.IDENTITY, 0.08)
	K.ears(h, "round", q.head + Vector3(q.hr * 0.65, q.hr * 0.65, -q.hr * 0.2), q.hr * 0.36, grey, Color("#f6b8c6"), 0.4)
	for sx: float in [-1.0, 1.0]:
		K.blob(m, Vector3(sx * 0.16, q.cy - 0.025, 0.0), Vector3(0.09, 0.015, 0.15), grey, grey.darkened(0.08), Basis(Vector3.BACK, -sx * 0.35), 6, 10)
	var t: Vector3 = q.tail
	K.fluffy(k.part("tail"), [t, t + Vector3(0, 0.02, -0.16), t + Vector3(0.05, 0.08, -0.34), t + Vector3(0.1, 0.16, -0.42)], 0.05, grey, dark, 0.6)


static func marshmallow_sheep(k: CritterKit) -> void:
	var m := k.part("body")
	var faces: Array[Color] = [Color("#ffb4ce"), Color("#a6ecd0"), Color("#fff09a")]
	var at: Array[Vector3] = [Vector3(-0.42, 0, 0.06), Vector3(0.0, 0, -0.14), Vector3(0.42, 0, 0.08)]
	for i in 3:
		_sheep(m, at[i], 0.42, faces[i], float(i))


static func _sheep(m: MeshKit, at: Vector3, s: float, face_col: Color, seed: float) -> void:
	var wool := Color("#fffbfd")
	var c := at + Vector3(0, s * 0.58, 0)
	var r := Vector3(s * 0.44, s * 0.34, s * 0.5)
	K.blob(m, c, r, wool, Color("#f6eef6"))
	for i in 16:
		var y := 1.0 - 2.0 * (i + 0.5) / 16.0
		var a := i * 2.39996 + seed
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.y < -0.4:
			continue
		var hit := K.on_blob(c, r, d)
		K.ball(m, hit[0], s * 0.17, wool, 5, 9)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			K.limb(m, at + Vector3(sx * s * 0.22, s * 0.36, sz * s * 0.26), at + Vector3(sx * s * 0.22, s * 0.04, sz * s * 0.26), s * 0.07, s * 0.07, face_col, 8)
	var hc := at + Vector3(0, s * 0.66, s * 0.5)
	var hr := s * 0.269
	K.blob(m, hc, Vector3(hr, hr * 0.92, hr * 0.85), face_col)
	K.face(m, hc, hr, {"head_r": Vector3(hr, hr * 0.92, hr * 0.85), "eye": 0.28, "iris": face_col.darkened(0.6)})
	for i in 3:
		K.ball(m, hc + Vector3((i - 1) * hr * 0.45, hr * 0.85, -hr * 0.2), hr * 0.38, wool, 5, 9)
	for sx: float in [-1.0, 1.0]:
		K.blob(m, hc + Vector3(sx * hr * 1.05, hr * 0.2, -hr * 0.2), Vector3(hr * 0.42, hr * 0.18, hr * 0.22), face_col, face_col, Basis(Vector3.BACK, sx * 0.4), 4, 8)


static func jelly_bear(k: CritterKit) -> void:
	var red := K.glow(Color("#ff4a60"), 0.18)
	var u := k.upright({"r": Vector3(0.26, 0.3, 0.22), "col": red, "belly": K.glow(Color("#ff7f90"), 0.22), "leg": 0.1, "head": 0.24,
		"leg_r": 0.1, "arm_r": 0.075, "face": {"iris": Color("#5a0a1a"), "mouth_col": Color("#8a1a2a")}})
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	K.ears(h, "round", hc + Vector3(hr * 0.7, hr * 0.68, -hr * 0.1), hr * 0.3, red, K.NONE, 0.4)
	K.nose(h, hc + Vector3(0, -hr * 0.12, hr * 0.92), hr * 0.1, Color("#c02040"))
	K.blob(k.part("body"), u.c + Vector3(0, 0.038, u.r.z * 1.045), Vector3(0.084, 0.054, 0.029), Color("#ed355e"))
	for sx: float in [-1.0, 1.0]:
		K.ball(k.part("body"), u.c + Vector3(sx * 0.037, 0.081, u.r.z * 1.044), 0.049, Color("#ed355e"), 6, 10)
	var shine := K.glow(Color("#ffe8ee"), 0.4)
	K.blob(h, hc + Vector3(-hr * 0.45, hr * 0.55, hr * 0.55), Vector3(hr * 0.14, hr * 0.08, hr * 0.06), shine, shine, Basis(Vector3.BACK, 0.6), 4, 7)
	var c: Vector3 = u.c
	var r: Vector3 = u.r
	K.blob(k.part("body"), c + Vector3(-r.x * 0.45, r.y * 0.4, r.z * 0.75), Vector3(r.x * 0.14, r.y * 0.1, 0.02), shine, shine, Basis(Vector3.BACK, 0.6), 4, 7)


static func ant(k: CritterKit) -> void:
	var red := Color("#b8432e")
	var m := k.part("body")
	_ant(m, Vector3.ZERO, 0.32, 0.0, red, true)
	var path := K.smooth([Vector3(0, 0, -0.18), Vector3(0.2, 0, -0.45), Vector3(0.05, 0, -0.75), Vector3(-0.25, 0, -1.0), Vector3(-0.2, 0, -1.3)], 3)
	for i in 7:
		var p: Vector3 = path[mini(1 + i * 2, path.size() - 1)]
		var q: Vector3 = path[maxi(i * 2, 0)]
		var d := (q - p).normalized()
		_ant(m, p, 0.16, atan2(d.x, d.z), red, false)


static func _ant(m: MeshKit, at: Vector3, s: float, turn: float, col: Color, leader: bool) -> void:
	var rot := Basis(Vector3.UP, turn)
	var dark := col.darkened(0.25)
	var rs := 10 if leader else 6
	K.blob(m, at + rot * Vector3(0, s * 0.34, -s * 0.44), Vector3(s * 0.24, s * 0.22, s * 0.3), col, dark, rot, rs / 2 + 1, rs)
	K.blob(m, at + rot * Vector3(0, s * 0.36, 0), Vector3(s * 0.13, s * 0.12, s * 0.2), col, dark, rot, 4, rs - 2)
	var hc := at + rot * Vector3(0, s * 0.44, s * 0.32)
	var hr := s * 0.22
	K.blob(m, hc, Vector3.ONE * hr, col, dark, Basis.IDENTITY, rs / 2 + 1, rs)
	if leader:
		K.face(m, hc, hr, {"eye": 0.3, "eye_x": 0.45, "iris": Color("#1a0a08")})
	else:
		for sx: float in [-1.0, 1.0]:
			K.bead(m, hc + rot * Vector3(sx * hr * 0.45, hr * 0.2, hr * 0.8), rot * Vector3(sx * 0.4, 0.1, 1), hr * 0.26)
	for sx: float in [-1.0, 1.0]:
		K.limb(m, hc + rot * Vector3(sx * hr * 0.3, hr * 0.7, hr * 0.3), hc + rot * Vector3(sx * hr * 0.9, hr * 1.8, hr * 0.9), s * 0.025, s * 0.02, dark, 4, false)
		for i in 3:
			var z := s * (0.12 - i * 0.12)
			var knee := at + rot * Vector3(sx * s * 0.3, s * 0.5, z + (i - 1) * s * 0.06)
			K.limb(m, at + rot * Vector3(sx * s * 0.08, s * 0.34, z), knee, s * 0.03, s * 0.028, dark, 4, false)
			K.limb(m, knee, at + rot * Vector3(sx * s * 0.42, 0.0, z + (i - 1) * s * 0.16), s * 0.028, s * 0.02, dark, 4, false)
	if leader:
		var top := hc + Vector3(0, hr * 1.25, -hr * 0.6)
		K.limb(m, top + Vector3(-s * 0.32, 0, 0), top + Vector3(s * 0.32, s * 0.06, 0.0), s * 0.09, s * 0.09, Color("#ff8fc4"), 10)


static func tamarin(k: CritterKit) -> void:
	var brown := Color("#5a4236")
	var white := Color("#fcf9f3")
	var u := k.upright({"r": Vector3(0.2, 0.24, 0.18), "col": brown, "belly": white, "leg": 0.1, "head": 0.18, "leg_r": 0.055,
		"arm_r": 0.04, "hand": Color("#3a2c2a"), "foot": Color("#3a2c2a"), "face_col": Color("#3c2e2c"),
		"face": {"iris": Color("#6a4a24"), "eye": 0.3, "mouth_col": white}})
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	for i in 9:
		var a := lerpf(-1.1, 1.1, i / 8.0)
		var base := hc + Vector3(sin(a) * hr * 0.6, hr * 0.62, -hr * 0.05 - absf(a) * hr * 0.1)
		var tip := base + Vector3(sin(a) * hr * 0.6, hr * 0.75 - absf(a) * hr * 0.2, -hr * 0.55)
		K.fluffy(h, [base, base.lerp(tip, 0.5) + Vector3(0, hr * 0.12, 0), tip], hr * 0.22, white, K.NONE, 0.8)
	var c: Vector3 = u.c
	var tail := K.smooth([c + Vector3(0, -0.16, -0.14), c + Vector3(0.05, -0.2, -0.4), c + Vector3(0.15, 0.05, -0.55), c + Vector3(0.2, 0.32, -0.5)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.04, 0.03), brown, Color("#3a2c2a"), 8)


static func chameleon(k: CritterKit) -> void:
	var green := Color("#3fc48a")
	var teal := Color("#2fa8d0")
	var orange := Color("#ff8a3a")
	var m := k.part("body")
	var branch := Color("#8a6040")
	K.limb(m, Vector3(-0.08, 0.05, -0.55), Vector3(0.06, 0.06, 0.55), 0.045, 0.04, branch, 8)
	var bc := Vector3(0, 0.3, -0.02)
	var br := Vector3(0.11, 0.16, 0.25)
	var rng := K.blob(m, bc, br, green, Color("#a6f0b8"), Basis.IDENTITY, 12, 18)
	K.stripes(m, rng, bc, br, Vector3.BACK, 4.0, 0.3, teal, Basis.IDENTITY, Vector3.UP, 1.3)
	K.stripes(m, rng, bc, br, Vector3.BACK, 4.0, 0.12, orange, Basis.IDENTITY, Vector3.UP, 1.3, 0.35)
	for i in 8:
		var z := lerpf(0.18, -0.22, i / 7.0)
		var top := bc + Vector3(0, br.y * sqrt(maxf(1.0 - pow((z - bc.z) / br.z, 2), 0.0)), z - bc.z)
		K.cone(m, top - Vector3(0, 0.01, 0), top + Vector3(0, 0.045, -0.01), 0.022, orange, 5)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var hip := bc + Vector3(sx * 0.08, -0.08, sz * 0.15)
			var knee := hip + Vector3(sx * 0.09, -0.02, sz * 0.03)
			K.limb(m, hip, knee, 0.03, 0.026, green, 7)
			K.limb(m, knee, Vector3(sx * 0.05, 0.08, hip.z + sz * 0.04), 0.026, 0.022, green, 7)
			K.blob(m, Vector3(sx * 0.04, 0.085, hip.z + sz * 0.04), Vector3(0.03, 0.03, 0.035), green.darkened(0.1))
	var tail: Array = []
	for i in 22:
		var t := i / 21.0
		var a := t * TAU * 1.15
		var rad := lerpf(0.13, 0.03, t)
		tail.append(Vector3(0, 0.2 + 0.0, -0.27) + Vector3(0, cos(a) * rad - 0.13 + 0.13 * (1.0 - t), -sin(a) * rad - 0.05 * (1.0 - t)))
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.07, 0.02), green, teal, 10, orange, 5)
	var h := k.part("head")
	k.pivot("head", bc + Vector3(0, 0.02, 0.2))
	var hc := Vector3(0, 0.34, 0.3)
	var hr := 0.11
	K.blob(h, hc, Vector3(hr, hr * 1.05, hr * 1.3), green, Color("#a6f0b8"))
	K.cone(h, hc + Vector3(0, hr * 0.6, -hr * 0.3), hc + Vector3(0, hr * 1.7, -hr * 1.3), hr * 0.55, green.darkened(0.08), 9)
	for sx: float in [-1.0, 1.0]:
		var e := hc + Vector3(sx * hr * 0.85, hr * 0.25, hr * 0.15)
		K.blob(h, e, Vector3(hr * 0.42, hr * 0.42, hr * 0.42), green.lightened(0.05))
		K.eye(h, e + Vector3(sx * hr * 0.25, 0, hr * 0.12), Vector3(sx, 0.1, 0.6), hr * 0.25, Color("#2a2a10"))
	K.smile(h, hc, Vector3(hr, hr * 1.05, hr * 1.3), -hr * 0.4, hr * 0.8, hr * 0.12, hr * 0.06)


static func gummy_worm(k: CritterKit) -> void:
	var green := K.glow(Color("#7bf06a"), 0.2)
	var orange := K.glow(Color("#ff9a3c"), 0.2)
	var m := k.part("body")
	var line := K.smooth([Vector3(0.0, 0.06, -0.38), Vector3(0.14, 0.06, -0.1), Vector3(0.0, 0.08, 0.16), Vector3(-0.18, 0.22, 0.12),
		Vector3(-0.1, 0.42, -0.02), Vector3(0.08, 0.5, 0.04), Vector3(0.12, 0.5, 0.2)], 4)
	K.sweep(m, line, K.taper(line.size(), 0.055, 0.065), green, orange, 12)
	for i in 16:
		var p: Vector3 = line[(i * 5) % line.size()]
		K.ball(m, p + Vector3(sin(i * 1.7), cos(i * 2.3), sin(i * 0.9)).normalized() * 0.062, 0.008, K.glow(Color.WHITE, 0.4), 2, 4)
	var h := k.part("head")
	var hc: Vector3 = line[-1]
	k.pivot("head", hc)
	K.face(h, hc + Vector3(0, 0, 0.0), 0.07, {"eye": 0.32, "eye_x": 0.42, "eye_y": 0.2, "iris": Color("#5a2a0a"), "head_r": Vector3(0.068, 0.068, 0.068)})


static func cloud_whale(k: CritterKit) -> void:
	var white := Color("#fbfbff")
	var pink := Color("#f8c6e2")
	var lilac := Color("#d6c8fa")
	var f := k.fish({"r": Vector3(0.36, 0.34, 0.76), "col": white, "belly": pink, "tail": 0.5, "back_fin": false, "side_fin": 0.8,
		"upright_tail": false, "fin_col": lilac, "face_y": -0.08, "face_r": 0.5, "face": {"iris": Color("#6a5ab0"), "eye": 0.24, "eye_x": 0.8}})
	var m := k.part("body")
	var c: Vector3 = f.c
	var r: Vector3 = f.r
	K.paint(m, f.body_rng, c, r, Vector3.DOWN, 1.0, pink)
	for i in 26:
		var y := 1.0 - 2.0 * (i + 0.5) / 26.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), absf(y), sin(a) * sqrt(1.0 - y * y))
		if d.y < 0.25 or d.z > 0.6:
			continue
		var hit := K.on_blob(c, r, d)
		K.ball(m, hit[0], 0.1 + 0.05 * K.hash01(i), white, 5, 9)
	for i in 6:
		var d := Vector3(sin(i * 2.1) * 0.8, 0.1 + 0.15 * (i % 3), cos(i * 1.3) * 0.6)
		var hit := K.on_blob(c, r, d)
		K.star(m, hit[0], hit[1], 0.035, K.glow(Color("#ffe27a"), 0.6))
	var top := c + Vector3(0, r.y * 0.96, r.z * 0.35)
	var bands: Array[Color] = [Color("#ff6b6b"), Color("#ffb84a"), Color("#fff06a"), Color("#7be07b"), Color("#6ab8ff"), Color("#b48aff")]
	for i in 6:
		var off := Vector3(0, -i * 0.032, -i * 0.012)
		var arc := K.curve(top + off, top + Vector3(0, 0.45, 0.25) + off, top + Vector3(0, 0.12, 0.62) + off, 10)
		K.sweep(m, arc, K.taper(10, 0.018, 0.018), K.glow(bands[i], 0.35), K.NONE, 6)
