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
	var col := K.glow(Color("#54dbad"), 0.3)
	var rb := k.round_body({"r": Vector3(0.3, 0.24, 0.28), "col": col, "belly": K.glow(Color("#0a8c87"), 0.3), "feet": false,
		"lift": 0.0, "face_y": 0.05, "face_r": 0.75, "face": {"big": true, "iris": Color("#156674"), "eye": 0.19, "eye_x": 0.36, "mouth_col": Color("#2a6a40")}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	# Let the drop spread out under its own weight and pool against the ground.
	for i in range(rb.body_rng.x, rb.body_rng.y):
		var v := m.verts[i]
		var t := 1.0 - smoothstep(0.0, c.y * 0.89, v.y)
		m.verts[i] = v * Vector3(1.0 + 0.44*t, 1.0 - 0.37*t, 1.0 + 0.4*t)
		m.colors[i] = m.colors[i].lerp(Color("#108d98"), t)
	for i in 8:
		var angle := TAU * i / 8
		var pos := Vector3(sin(angle) * 0.218, 0.04, cos(angle) * 0.209)
		K.blob(m, pos, Vector3(0.13, 0.04, 0.127 + 0.028 * cos(3*angle)), Color("#51e6b8"), Color("#188e96"), Basis(Vector3.UP, angle), 6, 12)
	var top := K.smooth([c + Vector3(0, r.y * 0.75, 0), c + Vector3(0, r.y * 1.08, 0), c + Vector3(0.04, r.y * 1.25, -0.02)], 3)
	K.sweep(m, top, K.taper(top.size(), 0.09, 0.02), col, K.NONE, 12)
	var shine := K.glow(Color("#f2fff6"), 0.6)
	# Trapped air bubbles have a dark lower rim and a tiny white catchlight.
	for i in 11:
		var angle := i * 2.4
		var d := Vector3(cos(angle), 0.33 + 0.24 * (i % 4), sin(angle))
		if d.z > 0.72 and d.y < 0.7:
			continue
		var hit := K.on_blob(c, r, d)
		var size := 0.014 + 0.017 * K.hash01(i)
		var centre: Vector3 = hit[0] - hit[1] * size * 0.5
		K.blob(m, centre, Vector3.ONE * size, Color("#b1ffe4"), Color("#1595a9"), Basis.IDENTITY, 5, 10)
		K.ball(m, centre + (hit[1] * 0.72 + Vector3.UP * 0.41) * size, size * 0.33, shine, 3, 6)
	K.patch(m, c, r, Vector3(-0.54, 0.66, 0.64), 0.035, shine, Basis.IDENTITY, 0.38, 1.85)
	K.ball(m, c + Vector3(0.068, 0.348, -0.016), 0.028, col)


static func raven(k: CritterKit) -> void:
	var black := Color("#23243d")
	var b := k.bird({"r": 0.25, "leg": 0.12, "col": black, "belly": Color("#363652"), "upright": 0.4, "head": 0.17,
		"beak_col": Color("#303344"), "beak_len": 0.19, "beak_r": 0.3, "leg_col": Color("#1c1c26"), "leg_r": 0.016, "tail": 0.24,
		"wing_col": Color("#262640"), "wing_tip": Color("#57587f"), "face": {"iris": Color("#3a2a20")}})
	# Purple-black throat hackles and the blue sheen on the shoulder.
	var m := k.part("body")
	for i in range(-3, 4):
		var n := Vector3(i * 0.28, 0.54, 1.0)
		var hit := K.on_blob(b.c, b.r, n, b.tilt)
		var base: Vector3 = hit[0] - hit[1] * 0.019
		var tip := Vector3(i * 0.008, -0.166 + absf(i) * 0.017, 0.061)
		K.vane(m, base, tip, hit[1], 0.048, 0.017, Color("#25233a"), Color("#484679"), 0.135)
	for side: float in [-1, 1]:
		var wing := k.part("wing_r" if side > 0 else "wing_l")
		var rib := Vector3(side * 0.20, b.cy + 0.05, 0.03)
		K.vane(wing, rib, Vector3(side * 0.033, -0.018, -0.3), Vector3(side, 0, 0), 0.065, 0.028, Color("#344775"), Color("#252544"))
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
	var fur := Vector3(hr, hr * 0.95, hr * 0.95)
	var head := K.blob(h, hc, fur, gold, brown, Basis.IDENTITY, 12, 18)
	for side: float in [-1, 1]:
		K.paint(h, head, hc, fur, Vector3(side*0.9, 0, 1), 0.67, Color("#573c39"))
		# The fox-like collar tapers down to the dark chest.
		for j in 3:
			var root := bc + Vector3(side * (0.026 + j * 0.04), 0.16, 0.137 - j * 0.020)
			K.vane(m, root, Vector3(side*0.018, -0.14 + j*0.02, 0.008), Vector3.BACK, 0.037, 0.022, gold, Color("#a35d34"))
		var foot := Vector3(side * 0.08, 0.02, 0.02)
		for j in [-1, 0, 1]:
			var toe := foot + Vector3(j * 0.018, 0, 0.05)
			K.chain(m, K.curve(foot, toe + Vector3.UP * 0.022, toe + Vector3.DOWN * 0.014, 4), 0.012, 0.004, brown.darkened(0.35), K.NONE, 5)
	var mc := hc + Vector3(0, -hr * 0.25, hr * 0.8)
	var mr := Vector3(hr * 0.45, hr * 0.35, hr * 0.5)
	K.blob(h, mc, mr, Color("#f5c179"), gold)
	K.nose(h, mc + Vector3(0, mr.y * 0.4, mr.z * 0.85), hr * 0.12, Color("#2a1a1a"))
	K.face(h, hc, hr, {"head_r": Vector3(hr, hr * 0.95, hr * 0.95), "iris": Color("#3a1a10"), "eye": 0.28, "mouth_c": mc, "mouth_r": mr, "smile_w": 0.4})
	K.ears(h, "point", hc + Vector3(hr * 0.55, hr * 0.6, -hr * 0.1), hr * 0.75, skin, Color("#e8a898"), 0.35)


static func fire_salamander(k: CritterKit) -> void:
	var black := Color("#25252c")
	var yellow := Color("#ffd02a")
	var m := k.part("body")
	var line := K.smooth([Vector3(0.12, 0.06, -0.5), Vector3(-0.06, 0.07, -0.25), Vector3(0.0, 0.09, 0.0), Vector3(0.04, 0.1, 0.18)], 4)
	var width := K.swell(line.size(), 0.02, 0.08, 0.07, 0.65)
	# Broken yellow markings follow the two rows of dorsal glands.
	K.sweep(m, line, width, black, K.NONE, 16)
	for sx: float in [-1.0, 1.0]:
		for i in range(1, line.size(), 2):
			var normal := Vector3(sx * 0.65, 0.76, 0)
			var along: Vector3 = (line[i+1] as Vector3) - line[i-1]
			var size: float = width[i]
			var pos: Vector3 = line[i] + normal * size * 0.91 + along * sx * (0.11 if i % 3 else -0.05)
			var rot := K.frame(normal, along)
			K.blob(m, pos, Vector3(size * 0.43, size * 0.161, 0.041 + 0.015 * sin(i + sx)), yellow, Color("#f09a14"), rot, 5, 10)
			K.ball(m, line[i] + Vector3(sx, 0, 0) * size * 0.95, size * 0.159, yellow, 4, 7)
	for sx: float in [-1.0, 1.0]:
		for z: float in [0.12, -0.18]:
			var hip := line[10 if z > 0 else 5] as Vector3
			var foot := Vector3(hip.x + sx * 0.157, 0.0, hip.z + 0.04)
			var knee := hip.lerp(foot, 0.53) + Vector3(sx * 0.05, 0.054, -0.032)
			K.chain(m, K.curve(hip, knee, foot + Vector3(0, 0.02, 0), 6), 0.03, 0.021, black, K.NONE, 8)
			K.blob(m, foot + Vector3(0, 0.015, 0.01), Vector3(0.035, 0.012, 0.035), black, black, Basis.IDENTITY, 4, 7)
			K.ball(m, hip.lerp(foot, 0.53) + Vector3(sx * 0.027, 0.056, -0.016), 0.019, yellow, 4, 8)
			# Splayed front and rear digits.
			var toes := 4 if z > 0 else 5
			for j in toes:
				var a := -0.72 + 2.2 * j / (toes - 1)
				var end := foot + Vector3(sx * sin(a) * 0.076, 0.008, cos(a) * 0.071)
				K.limb(m, foot + Vector3(0, 0.015, 0.008), end, 0.011, 0.006, black, 6)
	var h := k.part("head")
	var neck: Vector3 = line[-1]
	k.pivot("head", neck)
	var hc := neck + Vector3(0, 0.02, 0.1)
	var hr := 0.1
	var hrr := Vector3(hr, hr * 0.7, hr * 1.1)
	K.blob(h, hc, hrr, black)
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, hrr, Vector3(sx * 0.5, 0.8, -0.2), 0.036, yellow, Basis.IDENTITY, 0.39, 1.24)
		K.patch(h, hc, hrr, Vector3(sx * 0.23, 0.22, 1), 0.0055, Color("#080708"))
		K.patch(h, hc, hrr, Vector3(sx, -0.12, 0.1), 0.012, yellow)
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
		var b := Basis(Vector3.UP, sx * 0.42)
		K.blob(h, at, Vector3(0.065, 0.065, 0.02), brass.lightened(0.1), brass, b, 7, 14)
		K.blob(h, at + b.z * 0.012, Vector3(0.05, 0.05, 0.012), Color("#e69977"), Color("#884635"), b, 5, 12)
		for t in 8:
			var a := TAU * t / 8.0
			K.box(h, at + b * Vector3(cos(a), sin(a), 0) * 0.065, Vector3(0.021, 0.024, 0.025), copper, b * Basis(Vector3.BACK, a))
		K.ball(h, at + b.z * 0.022, 0.015, brass, 4, 8)
		K.box(h, at + b.z * 0.036, Vector3(0.019, 0.004, 0.004), copper.darkened(0.4), b * Basis(Vector3.BACK, 0.7))
	# A copper seam around the brass casing.
	var rim := []
	for j in 25:
		var angle := TAU * j / 24.0
		rim.append(q.c + q.r * Vector3(cos(angle), sin(angle), 0))
	K.chain(m, rim, 0.009, 0.009, copper, K.NONE, 6)
	var top: Vector3 = q.back
	K.limb(m, top, top + Vector3(0, 0.09, 0), 0.014, 0.014, copper, 6)
	for sx: float in [-1.0, 1.0]:
		K.oval(m, top + Vector3(sx * 0.042, 0.11, 0), 0.04, 0.032, 0.012, brass.lightened(0.13))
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
	var radii := K.taper(line.size(), 0.044, 0.084)
	_larva(m, line, radii, green, Color("#fff7ab"))
	for side: float in [-1, 1]:
		for j in [2, 4, 6, 8]:
			var at: Vector3 = line[j]
			K.blob(m, Vector3(at.x + side * 0.032, at.y * 0.53, at.z), Vector3(0.031, at.y * 0.53, 0.029), Color("#90cd4e"), Color("#547332"), Basis.IDENTITY, 5, 8)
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
	for side: float in [-1, 1]:
		var tip := hc + Vector3(side * 0.07, 0.147, 0.038)
		K.limb(h, hc + Vector3(side*0.032, 0.08, 0), tip, 0.012, 0.007, green, 6)
		K.ball(h, tip, 0.016, Color("#418a45"))
	var book := Vector3(0, 0.0, 0.27)
	for sx: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.BACK, sx * 0.14)
		K.box(m, book + tilt * Vector3(sx * 0.08, 0.008, 0), Vector3(0.16, 0.014, 0.22), Color("#c8423a"), tilt)
		K.box(m, book + tilt * Vector3(sx * 0.074, 0.026, 0), Vector3(0.14, 0.024, 0.2), Color("#fffaf0"), tilt)
		for i in 4:
			K.box(m, book + tilt * Vector3(sx * 0.074, 0.039, -0.06 + i * 0.04), Vector3(0.09, 0.004, 0.008), Color("#a89cb0"), tilt)


static func moon_rabbit(k: CritterKit) -> void:
	var white := K.glow(Color("#ece4fc"), 0.105)
	var q := k.quad({"len": 0.5, "tall": 0.4, "wide": 0.42, "leg": 0.06, "leg_r": 0.06, "head": 0.25, "snout": 0.04, "neck": 0.0,
		"col": white, "belly": Color("#a69bdc"), "muzzle": Color("#fff6f4"), "paw": Color("#fff6f4"), "nose": Color("#f8a0b8"),
		"face": {"iris": Color("#8a7ad8")}})
	var h := k.part("head")
	K.ears(h, "long", q.head + Vector3(q.hr * 0.3, q.hr * 0.72, -q.hr * 0.2), q.hr * 1.6, white, Color("#f8c8e0"), 0.18)
	var m := k.part("body")
	for sx: float in [-1.0, 1.0]:
		K.blob(m, Vector3(sx * 0.18, q.cy - 0.03, -0.1), Vector3(0.09, 0.14, 0.15), white)
		K.blob(m, Vector3(sx * 0.174, 0.048, -0.032), Vector3(0.083, 0.047, 0.155), white, Color("#ceb6d4"), Basis(Vector3.UP, sx * 0.2), 6, 12)
		K.paint(h, q.head_rng, q.head, q.head_r, Vector3(sx, 0.5, 0.0), 0.94, Color("#c1b8e9"))
	# Crescent nestled against the forehead above the eyes.
	var arc := []
	var thickness := []
	for i in 12:
		var a := lerpf(-1.9, 1.9, i / 11.0)
		var x := 0.049 * cos(a) - 0.016
		var y: float = q.hr * 0.67 + 0.045 * sin(a)
		arc.append(q.head + Vector3(x, y, K.front(q.head_r, x, y)))
		thickness.append(0.003 + sin(PI * i / 11.0) * 0.015)
	var moon := h.verts.size()
	K.sweep(h, arc, thickness, K.glow(Color("#ffb21d"), 0.35), K.NONE, 8)
	K.lift(h, moon, q.head, q.head_r)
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
		var len := 0.25 + 0.17 * K.hash01(i + 3.0)
		var top := Vector3(x, 0.81 + x * 0.06, 0.01)
		K.limb(m, top, top + Vector3(0, -len, 0), 0.003, 0.003, K.glow(Color("#d8faff"), 0.5), 4, false)
		for j in 5:
			var drop := top + Vector3(0, -len * (0.2 + j * 0.2), 0)
			var radius := 0.017 if j == 4 else 0.01
			K.blob(m, drop, Vector3(1, 1.55, 1) * radius, glow, Color("#37d9f3"), Basis.IDENTITY, 4, 6)
	var line := K.smooth([Vector3(-0.2, 0.88, 0.02), Vector3(0.0, 0.93, 0.04), Vector3(0.16, 0.89, 0.07)], 4)
	_larva(m, line, K.taper(line.size(), 0.051, 0.072), Color("#5cbfbb"), glow)
	K.ball(m, line.front(), 0.056, glow, 7, 12)
	for side: float in [-1, 1]:
		for j in [2, 4, 6]:
			var p: Vector3 = line[j]
			var end := Vector3(p.x, 0.815 + p.x * 0.068, 0.012 + side * 0.026)
			K.chain(m, K.curve(p, p + Vector3(0, -0.04, side * 0.085), end, 5), 0.014, 0.008, Color("#2e7672"), K.NONE, 6)
	K.vane(m, Vector3(-0.25, 0.81, 0), Vector3(-0.132, 0.097, 0), Vector3.BACK, 0.041, 0.013, Color("#276d67"), Color("#a3e78b"))
	var h := k.part("head")
	var hc: Vector3 = line[-1] + Vector3(0.04, 0.015, 0.02)
	k.pivot("head", line[-1])
	K.blob(h, hc, Vector3.ONE * 0.093, Color("#aaffe8"), Color("#54b8ac"))
	for sx: float in [-1.0, 1.0]:
		var tip := hc + Vector3(sx * 0.06, 0.124, 0.015)
		K.limb(h, hc + Vector3(sx * 0.025, 0.05, 0), tip, 0.007, 0.004, Color("#97b2a1"), 6)
		K.ball(h, tip, 0.015, glow)
	K.face(h, hc, 0.093, {"eye": 0.3, "eye_x": 0.42, "iris": Color("#1a1a2a"), "blush": false})


# Round segments with a pinched crease, lateral spots and a dusky underside.
static func _larva(m: MeshKit, line: Array, radii: Array, coat: Color, spot: Color) -> void:
	for i in line.size():
		var at: Vector3 = line[i]
		var tangent: Vector3 = line[mini(i+1, line.size()-1)] - line[maxi(i-1, 0)]
		var radius: float = radii[i]
		var depth := maxf(radius * 0.74, tangent.length() * 0.39)
		# The body curves in different planes, so orient each ring along the path.
		var rot := K.frame(tangent, Vector3.RIGHT if absf(tangent.normalized().x) < 0.88 else Vector3.UP)
		K.blob(m, at, Vector3(radius, depth, radius), coat.lightened(0.074 * (i % 2)), coat.darkened(0.24), rot, 6, 10)
		if i % 2 == 1:
			for side: float in [-1, 1]:
				var out := Vector3.RIGHT if absf(tangent.normalized().x) < 0.88 else Vector3.BACK
				K.ball(m, at + out * side * radius * 0.9, radius * 0.218, spot, 4, 7)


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
		var root := hc + Vector3(sx * hr * 0.44, hr * 0.69, -hr * 0.19)
		var horn := K.curve(root, root + Vector3(sx*0.019, 0.12, -0.022), root + Vector3(sx*0.08, 0.161, -0.125), 7)
		K.sweep(h, horn, K.taper(horn.size(), 0.056, 0.004), Color("#e4af74"), Color("#fff4d8"), 10)
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(sx, 0.45, -0.28), 1.03, Color("#419e96"))
		for j in 4:
			K.patch(h, hc, q.head_r, Vector3(sx, 0.4 + 0.24*(j%2), 0.48 - 0.22*j), 0.028 - j*0.003, Color("#fcdf93"))
		for fz: float in [-1.0, 1.0]:
			var foot := Vector3(sx*q.W*0.3, 0, fz*q.L*0.31 + (0.02 if fz > 0 else 0.0))
			for j in [-1, 0, 1]:
				var claw: Vector3 = foot + Vector3(j*0.049, 0.036, 0.125 - absf(j)*0.017)
				K.limb(m, claw, claw + Vector3(j*0.006, -0.023, 0.042), 0.016, 0.003, Color("#ffe9bc"), 7)
		K.ear_point(h, hc + Vector3(sx * hr * 0.85, hr * 0.3, -hr * 0.2), Vector3(sx, 0.4, -0.3).normalized(), Vector3(0, 0.3, 1), hr * 0.54, hr * 0.25, mint, lilac)
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := Vector3(sx * q.W * 0.3, q.cy + q.H * 0.4, 0.06)
		k.pivot(wname, sh)
		K.bat_wing(k.part(wname), sh, sx, 0.55, mint.darkened(0.15), lilac.darkened(0.12), 0.7)
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0.05, -0.15, -0.2), t + Vector3(0.18, -0.2, -0.4), t + Vector3(0.3, -0.12, -0.5)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.11, 0.04), mint, K.NONE, 12)
	for j in range(2, 12, 2):
		var pos: Vector3 = tail[j] + Vector3.UP * (0.089 - j*0.005)
		K.vane(k.part("tail"), pos, Vector3(0.016, 0.111 - j*0.004, -0.046), Vector3.RIGHT, 0.036, 0.019, Color("#9985da"), lilac)
	var end: Vector3 = tail[-1]
	var d: Vector3 = (end - (tail[-2] as Vector3)).normalized()
	K.blob(k.part("tail"), end + d * 0.05, Vector3(0.07, 0.07, 0.02), lilac, lilac, K.frame(d, Vector3.UP) * Basis(Vector3.UP, PI * 0.25) * Basis(Vector3.RIGHT, PI * 0.5), 5, 8)
