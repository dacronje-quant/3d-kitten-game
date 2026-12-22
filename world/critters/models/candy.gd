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
	# Turn the mesh latitude rings across the abdomen for clean, continuous bands.
	for i in range(b.body_rng.x, b.body_rng.y):
		var u: Vector3 = (m.verts[i] - b.c) / b.r
		var d := Vector3(u.x, -u.z, u.y)
		var band := 1.0 - smoothstep(-0.30, 0.42, cos(acos(clampf(d.z, -1.0, 1.0)) * 7.0))
		var gold := Color("#ff9426").lerp(yellow, d.y * 0.5 + 0.5)
		m.colors[i] = gold.lerp(black, band)
		m.verts[i] = b.c + d * b.r
		m.normals[i] = (d / b.r).normalized()
	var th := Vector3(0, b.cy + 0.006, 0.216)
	for i in 14:
		var y := 1.0 - 2.0 * (i + 0.5) / 14.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), absf(y), sin(a) * sqrt(1.0 - y * y))
		K.ball(m, th + d * Vector3(0.12, 0.1, 0.09), 0.035, Color("#f2b83a"), 3, 6)
	K.cone(m, b.c + Vector3(0, -0.02, -0.28), b.c + Vector3(0, -0.03, -0.36), 0.025, black, 6)
	for sx: float in [-1.0, 1.0]:
		# Golden pollen baskets on the rear legs.
		K.blob(m, Vector3(sx * 0.286, 0.14, -0.19), Vector3(0.041, 0.064, 0.042), Color("#ffba31"), Color("#e26a12"), Basis(Vector3.BACK, sx * 0.26), 6, 10)
		K.patch(k.part("head"), b.head, Vector3(1, 0.92, 0.9) * b.hr, Vector3(sx * 0.72, 0.6, 0.64), 0.015, yellow)
		var w := k.part("wing_r" if sx > 0 else "wing_l")
		var at := Vector3(sx * 0.07, b.cy + 0.12, 0.2)
		K.bug_wing(w, at, Vector3(sx * 0.8, 0.85, -0.52), 0.38, 0.12, Color("#bde6ff"), Vector3(sx * -0.4, 1, 0))
		K.bug_wing(w, at + Vector3(0, -0.01, -0.06), Vector3(sx * 0.9, 0.3, -0.9), 0.24, 0.08, Color("#e2eefc"), Vector3(sx * -0.3, 1, 0))


static func sugar_glider(k: CritterKit) -> void:
	var grey := Color("#aaa5b6")
	var cream := Color("#f7f0e8")
	var dark := Color("#3e3844")
	var q := k.quad({"len": 0.34, "tall": 0.2, "wide": 0.24, "leg": 0.08, "leg_r": 0.03, "head": 0.16, "snout": 0.05, "neck": 0.0,
		"col": grey, "belly": cream, "muzzle": cream, "nose": Color("#f09ab0"),
		"face": {"iris": Color("#120c10"), "eye": 0.37, "eye_x": 0.47}})
	var m := k.part("body")
	var h := k.part("head")
	# A charcoal stripe runs over the nose and crown to the end of the back.
	for i in range(q.body_rng.x, q.body_rng.y):
		var d: Vector3 = (m.verts[i] - q.c) / q.r
		if d.y > 0:
			m.colors[i] = dark.lerp(m.colors[i], smoothstep(0.05, 0.26, absf(d.x)))
	for i in range(q.head_rng.x, q.head_rng.y):
		var d: Vector3 = (h.verts[i] - q.head) / q.head_r
		var mask := smoothstep(0.95, 1.0, d.dot(Vector3(0.55, 0.12, 0.82).normalized() * Vector3(signf(d.x), 1, 1)))
		var stripe := (1.0 - smoothstep(0.04, 0.22, absf(d.x))) * smoothstep(0.0, 0.34, d.y)
		var fur := grey.lerp(cream, smoothstep(0.5, 0.9, d.z))
		h.colors[i] = fur.lerp(dark, maxf(mask, stripe))
	K.ears(h, "round", q.head + Vector3(q.hr * 0.65, q.hr * 0.65, -q.hr * 0.2), q.hr * 0.41, dark, Color("#f6b8c6"), 0.4)
	for sx: float in [-1.0, 1.0]:
		# The folded gliding membrane joins the wrist to the ankle.
		var fold := K.curve(Vector3(sx * 0.079, 0.08, 0.125), Vector3(sx * 0.182, 0.13, 0), Vector3(sx * 0.077, 0.075, -0.11), 8)
		K.blob(m, Vector3(sx * 0.086, 0.125, 0), Vector3(0.066, 0.026, 0.129), grey, cream, Basis(Vector3.BACK, -sx * 0.43), 6, 12)
		K.chain(m, fold, 0.015, 0.018, dark, K.NONE, 7)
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
		var puff := s * (0.17 + K.hash01(i + seed) * 0.05)
		K.blob(m, hit[0], Vector3.ONE * puff, wool, face_col.lerp(Color("#dac6dc"), 0.5), Basis.IDENTITY, 6, 10)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var foot := at + Vector3(sx * s * 0.24, 0.0, sz * s * 0.28)
			K.hoof_leg(m, foot + Vector3(0, s * 0.42, 0), foot, s * 0.065, face_col, face_col.darkened(0.39))
	var hc := at + Vector3(0, s * 0.66, s * 0.5)
	var hr := s * 0.269
	K.blob(m, hc, Vector3(hr, hr * 0.92, hr * 0.85), face_col)
	var snout := hc + Vector3(0, -0.32, 0.72) * hr
	var muzzle := Vector3(0.44, 0.32, 0.27) * hr
	K.blob(m, snout, muzzle, face_col.lightened(0.5))
	K.nose(m, snout + Vector3(0, 0.10, 0.25) * hr, hr * 0.11, Color("#98586f"))
	K.face(m, hc, hr, {"head_r": Vector3(hr, hr * 0.92, hr * 0.85), "eye": 0.28, "iris": face_col.darkened(0.6),
		"mouth_c": snout, "mouth_r": muzzle, "smile_w": 0.31})
	for i in 3:
		K.ball(m, hc + Vector3((i - 1) * hr * 0.45, hr * 0.85, -hr * 0.2), hr * 0.38, wool, 5, 9)
	for sx: float in [-1.0, 1.0]:
		K.blob(m, hc + Vector3(sx * hr * 1.05, hr * 0.2, -hr * 0.2), Vector3(hr * 0.42, hr * 0.18, hr * 0.22), face_col, face_col, Basis(Vector3.BACK, sx * 0.4), 4, 8)


static func jelly_bear(k: CritterKit) -> void:
	var red := K.glow(Color("#ff4a60"), 0.18)
	var u := k.upright({"r": Vector3(0.26, 0.3, 0.22), "col": red, "belly": K.glow(Color("#ff7f90"), 0.22), "leg": 0.1, "head": 0.24,
		"leg_r": 0.1, "arm_r": 0.075, "face": {"iris": Color("#5a0a1a"), "smile": false}})
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	K.ears(h, "round", hc + Vector3(hr * 0.7, hr * 0.68, -hr * 0.1), hr * 0.33, red, Color("#9b1741"), 0.4)
	var snout := hc + Vector3(0, -0.27, 0.80) * hr
	var muzzle := Vector3(0.42, 0.34, 0.31) * hr
	K.blob(h, snout, muzzle, Color("#ffb5ad"), Color("#f7747e"))
	K.nose(h, snout + Vector3(0, 0.13, 0.29) * hr, hr * 0.125, Color("#871436"))
	K.smile(h, snout, muzzle, -hr * 0.067, hr * 0.43, hr * 0.064, hr * 0.032, Color("#7a1b37"), true)
	# A candy heart on its tummy: two slanting ovals that meet in a point.
	for sx: float in [-1.0, 1.0]:
		K.blob(k.part("body"), u.c + Vector3(sx * 0.027, 0.052, u.r.z * 1.06), Vector3(0.040, 0.068, 0.018), Color("#ffe3ea"),
			Color("#ffc4d2"), Basis(Vector3.BACK, sx * -0.72), 8, 14)
	var shine := K.glow(Color("#ffe8ee"), 0.4)
	K.blob(h, hc + Vector3(-hr * 0.45, hr * 0.55, hr * 0.55), Vector3(hr * 0.14, hr * 0.08, hr * 0.06), shine, shine, Basis(Vector3.BACK, 0.6), 4, 7)
	var c: Vector3 = u.c
	var r: Vector3 = u.r
	K.blob(k.part("body"), c + Vector3(-r.x * 0.45, r.y * 0.4, r.z * 0.75), Vector3(r.x * 0.14, r.y * 0.1, 0.02), shine, shine, Basis(Vector3.BACK, 0.6), 4, 7)


static func ant(k: CritterKit) -> void:
	var red := Color("#b8432e")
	var m := k.part("body")
	_ant(m, Vector3.ZERO, 0.32, 0.0, red, true)
	var path := K.smooth([Vector3(0, 0, -0.24), Vector3(0.37, 0, -0.51), Vector3(0.14, 0, -0.83), Vector3(-0.31, 0, -1.04), Vector3(-0.19, 0, -1.46)], 4)
	for i in 7:
		var p: Vector3 = path[mini(1 + i * 2, path.size() - 1)]
		var q: Vector3 = path[maxi(i * 2, 0)]
		var d := (q - p).normalized()
		_ant(m, p, 0.16, atan2(d.x, d.z), red, false)


static func _ant(m: MeshKit, at: Vector3, s: float, turn: float, col: Color, leader: bool) -> void:
	var rot := Basis(Vector3.UP, turn)
	var dark := col.darkened(0.45)
	K.ball(m, at + rot * Vector3(0, s * 0.37, -s * 0.21), s * 0.095, dark, 4, 6)
	var rs := 10 if leader else 6
	K.blob(m, at + rot * Vector3(0, s * 0.34, -s * 0.44), Vector3(s * 0.24, s * 0.22, s * 0.3), Color("#81332a"), Color("#462038"), rot, rs / 2 + 1, rs)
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
		var elbow := hc + rot * Vector3(sx * hr * 0.75, hr * 1.63, hr * 0.52)
		var tip := hc + rot * Vector3(sx * hr * 1.33, hr * 1.38, hr * 1.14)
		K.chain(m, [hc + rot * Vector3(sx * hr * 0.3, hr * 0.7, hr * 0.3), elbow, tip], s * 0.029, s * 0.019, dark, K.NONE, 5)
		K.ball(m, tip, s * 0.036, dark, 3, 5)
		for i in 3:
			var z := s * (0.12 - i * 0.12)
			var knee := at + rot * Vector3(sx * s * 0.3, s * 0.5, z - (i - 1) * s * 0.06)
			K.limb(m, at + rot * Vector3(sx * s * 0.08, s * 0.34, z), knee, s * 0.03, s * 0.028, dark, 4, false)
			K.limb(m, knee, at + rot * Vector3(sx * s * 0.42, 0.0, z - (i - 1) * s * 0.19), s * 0.028, s * 0.02, dark, 4, false)
	if leader:
		var top := hc + Vector3(0, hr * 1.18, -hr * 0.6)
		K.limb(m, top + Vector3(-s * 0.32, 0, 0), top + Vector3(s * 0.32, s * 0.06, 0.0), s * 0.09, s * 0.09, Color("#ff8fc4"), 10)


static func tamarin(k: CritterKit) -> void:
	var brown := Color("#5a4236")
	var white := Color("#fcf9f3")
	var u := k.upright({"r": Vector3(0.2, 0.24, 0.18), "col": brown, "belly": white, "leg": 0.1, "head": 0.18, "leg_r": 0.055,
		"arm_r": 0.04, "hand": Color("#3a2c2a"), "foot": Color("#3a2c2a"), "face_col": Color("#7d6051"),
		"face": {"iris": Color("#6a4a24"), "eye": 0.3, "mouth_col": Color("#2c1d1c")}})
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	for i in 9:
		var a := lerpf(-1.1, 1.1, i / 8.0)
		var base := hc + Vector3(sin(a) * hr * 0.6, hr * 0.62, -hr * 0.05 - absf(a) * hr * 0.1)
		var tip := base + Vector3(sin(a) * hr * 0.75, hr * (0.62 + 0.16 * (i % 2)) - absf(a) * hr * 0.25, -hr * (0.35 + 0.3 * (i % 2)))
		K.fluffy(h, [base, base.lerp(tip, 0.5) + Vector3(0, hr * 0.12, 0), tip], hr * 0.25, white, K.NONE, 0.8)
	# The cotton-top's white sideburns sweep down over small dark ears.
	for sx: float in [-1.0, 1.0]:
		K.ear_round(h, hc + Vector3(sx * 0.94, 0.11, -0.14) * hr, Vector3(sx, 0, 0.66), hr * 0.245, brown, Color("#c58376"))
		var tuft := K.curve(hc + Vector3(sx * 0.59, 0.6, 0.39) * hr, hc + Vector3(sx, 0.2, 0.5) * hr,
			hc + Vector3(sx * 0.74, -0.65, 0.36) * hr, 7)
		K.sweep(h, tuft, K.swell(7, hr * 0.09, hr * 0.15, hr * 0.034), white, Color("#dfc7ae"), 8)
		K.paint(h, u.head_rng, hc, u.head_r, Vector3(sx * 0.40, 0.5, 0.8), 0.26, Color("#e5d4bb"))
	K.nose(h, hc + Vector3(0, -0.12, 0.92) * hr, hr * 0.11, Color("#261920"))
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
	# Oblique bands sit under a broken lemon stripe on both flanks.
	for i in range(rng.x, rng.y):
		var d := (m.verts[i] - bc) / br
		var band := smoothstep(-0.32, 0.39, cos(PI * (d.z * 4.0 - d.y * 0.53)))
		m.colors[i] = m.colors[i].lerp(teal, band * smoothstep(-0.71, -0.18, d.y))
	for sx: float in [-1.0, 1.0]:
		for i in 8:
			var angle := -1.12 + 0.32 * i
			K.patch(m, bc, br, Vector3(sx * cos(angle), 0.04 * (i % 3), sin(angle)) * br, 0.013, Color("#ffe887"), Basis.IDENTITY, 0.48, 1.7)
	for i in 8:
		var z := lerpf(0.18, -0.22, i / 7.0)
		var top := bc + Vector3(0, br.y * sqrt(maxf(1.0 - pow((z - bc.z) / br.z, 2), 0.0)), z - bc.z)
		K.cone(m, top - Vector3(0, 0.01, 0), top + Vector3(0, 0.045, -0.01), 0.022, orange, 5)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var hip := bc + Vector3(sx * 0.08, -0.08, sz * 0.15)
			var knee := hip + Vector3(sx * 0.09, -0.02, sz * 0.03)
			K.limb(m, hip, knee, 0.03, 0.026, green, 7)
			var z := hip.z + sz * 0.04
			var grip := Vector3(sx * 0.039 - 0.01 + z * 0.127, 0.086, z)
			K.limb(m, knee, grip, 0.026, 0.022, green, 7)
			K.blob(m, grip, Vector3(0.026, 0.021, 0.031), green.darkened(0.1))
			for side: float in [-1.0, 1.0]:
				var toe := K.curve(grip, grip + Vector3(sx * 0.026, -0.021, side * 0.024), grip + Vector3(0, -0.058, side * 0.028), 5)
				K.chain(m, toe, 0.016, 0.008, Color("#b0d864"), K.NONE, 6)
	# Leave a clear opening between the two turns of the prehensile tail.
	var tail := [bc + Vector3(0, 0.0, -0.21)]
	for i in 31:
		var t := i / 30.0
		var a := t * TAU * 1.27 - 0.46
		var rad := lerpf(0.148, 0.026, t)
		tail.append(Vector3(0, 0.23 + cos(a) * rad, -0.402 - sin(a) * rad))
	k.pivot("tail", tail[0])
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.056, 0.015), green, teal, 10, orange, 5)
	var h := k.part("head")
	k.pivot("head", bc + Vector3(0, 0.02, 0.2))
	var hc := Vector3(0, 0.34, 0.3)
	var hr := 0.11
	K.blob(h, hc, Vector3(hr, hr * 1.05, hr * 1.3), green, Color("#a6f0b8"))
	K.cone(h, hc + Vector3(0, hr * 0.6, -hr * 0.3), hc + Vector3(0, hr * 1.7, -hr * 1.3), hr * 0.55, green.darkened(0.08), 9)
	for sx: float in [-1.0, 1.0]:
		var e := hc + Vector3(sx * hr * 0.85, hr * 0.25, hr * 0.15)
		K.blob(h, e, Vector3.ONE * hr * 0.42, Color("#ebce3f"), orange)
		K.patch(h, hc, Vector3(hr, hr * 1.05, hr * 1.3), Vector3(sx * 0.32, 0.11, 1.0), hr * 0.067, Color("#13634c"))
		K.eye(h, e + Vector3(sx * hr * 0.25, 0, hr * 0.12), Vector3(sx, 0.1, 0.6), hr * 0.25, Color("#2a2a10"))
	K.smile(h, hc, Vector3(hr, hr * 1.05, hr * 1.3), -hr * 0.4, hr * 0.8, hr * 0.12, hr * 0.06)


static func gummy_worm(k: CritterKit) -> void:
	var green := K.glow(Color("#7bf06a"), 0.2)
	var orange := K.glow(Color("#ff9a3c"), 0.2)
	var m := k.part("body")
	var line := K.smooth([Vector3(0.0, 0.06, -0.38), Vector3(0.14, 0.06, -0.1), Vector3(0.0, 0.08, 0.16), Vector3(-0.18, 0.22, 0.12),
		Vector3(-0.1, 0.42, -0.02), Vector3(0.08, 0.5, 0.04), Vector3(0.12, 0.5, 0.2)], 4)
	# Soft corrugations and a plump collar just behind the head.
	var tube := K.smooth(line, 3)
	var radii := K.taper(tube.size(), 0.044, 0.074)
	for i in tube.size():
		radii[i] *= 1.13 if i > 44 and i < 54 else (0.93 if i % 4 == 0 else 1.06)
	K.sweep(m, tube, radii, green, orange, 12)
	for i in 16:
		var p: Vector3 = tube[(i * 17) % tube.size()]
		K.ball(m, p + Vector3(sin(i * 1.7), cos(i * 2.3), sin(i * 0.9)).normalized() * 0.062, 0.008, K.glow(Color.WHITE, 0.4), 2, 4)
	var h := k.part("head")
	var hc: Vector3 = line[-1]
	k.pivot("head", hc)
	K.ball(h, hc, 0.081, orange, 10, 16)
	K.face(h, hc, 0.081, {"eye": 0.32, "eye_x": 0.42, "eye_y": 0.2, "iris": Color("#5a2a0a"), "head_r": Vector3.ONE * 0.081})


static func cloud_whale(k: CritterKit) -> void:
	var white := Color("#fbfbff")
	var pink := Color("#f8c6e2")
	var lilac := Color("#d6c8fa")
	var f := k.fish({"r": Vector3(0.36, 0.34, 0.76), "col": white, "belly": pink, "tail": 0.57, "back_fin": false, "side_fin": 0.0,
		"upright_tail": false, "fin_col": lilac, "face_y": -0.08, "face_r": 0.79, "face": {"iris": Color("#6a5ab0"), "eye": 0.29, "eye_x": 0.71, "sink": 0.28, "mouth_y": -0.14, "smile_w": 0.69}})
	var m := k.part("body")
	var c: Vector3 = f.c
	var r: Vector3 = f.r
	K.paint(m, f.body_rng, c, r, Vector3.DOWN, 1.0, pink)
	# Sweep the flippers back and curve the ventral pleats under the jaw.
	for sx: float in [-1.0, 1.0]:
		var sh := c + Vector3(sx * 0.285, -0.076, 0.17)
		K.vane(m, sh, Vector3(sx * 0.32, -0.12, -0.42), Vector3.UP, 0.104, 0.041, lilac, Color("#957cdd"), 0.038)
		for j in 3:
			var grooves := []
			var a := 0.11 + j * 0.23
			for i in 12:
				var t := 0.4 + i * 0.11
				grooves.append(c + Vector3(sx * sin(a) * sin(t), -cos(a) * sin(t), cos(t)) * r)
			K.chain(m, grooves, 0.005, 0.009, Color("#d38eb0"), K.NONE, 5)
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
