class_name CrittersForest
extends RefCounted
## Mushroom Forest's critters, #22 to #31.

const K := preload("res://world/critters/critter_kit.gd")
const Hoofed := preload("res://world/critters/hoofed.gd")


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
	var q := Hoofed.build(k, {"len": 0.78, "tall": 0.364, "wide": 0.296, "leg": 0.407, "leg_r": 0.042, "hoof": Color("#4a3426"),
		"head": 0.19, "snout": 0.064, "neck": 0.201, "neck_r": 0.092, "col": tan, "belly": cream, "muzzle": cream,
		"nose": Color("#2e2224"), "face": {"iris": Color("#3a2416"), "eye": 0.274}})
	# Two uneven rows of pale dapples on either side of the dorsal stripe.
	var m := k.part("body")
	var h := k.part("head")
	K.paint(m, q.body_rng, q.c, q.r, Vector3.UP, 0.75, Color("#9d5e36"))
	K.paint(h, q.head_rng, q.head, q.head_r, Vector3.UP, 1.12, Color("#a26039"))
	K.paint(h, q.head_rng, q.head, q.head_r, Vector3(0, -0.58, 1), 0.99, cream)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, q.head_rng, q.head, q.head_r, Vector3(sx * 0.48, 0.23, 0.85), 0.53, cream)
		for j in 2:
			for i in 5:
				var mark := Hoofed.flank(q, sx, -0.285 + i * 0.096 + 0.032*j, 0.245 + j * 0.48 + 0.11 * sin(i * 1.7))
				var r := 0.016 + 0.007 * K.hash01(i + 5 * j)
				K.blob(m, mark.origin, Vector3(r, 0.0045, r), Color("#fff4d9"), K.NONE, mark.basis, 4, 7)
	for sx: float in [-1.0, 1.0]:
		var base: Vector3 = q.head + Vector3(sx * 0.6, 0.55, -0.25) * q.hr
		K.ear_point(h, base, Vector3(sx, 0.61, -0.34), Vector3(sx*0.49, 0.2, 1), q.hr * 0.94, q.hr * 0.31, Color("#8a502e"), Color("#f6d3ba"))
	K.blob(k.part("tail"), q.tail + Vector3(0, 0.04, -0.02), Vector3(0.045, 0.07, 0.04), Color("#fffaf2"))


static func firefly(k: CritterKit) -> void:
	var dark := Color("#2e2428")
	var b := k.bug({"r": 0.3, "col": Color("#5a463a"), "abdomen": Vector3(0.19, 0.16, 0.34), "leg": 0.05, "head": 0.13,
		"thorax": Color("#f28a3a"), "head_col": dark, "dark": dark})
	var m := k.part("body")
	var c: Vector3 = b.c
	# Segments at the back of the abdomen form the lantern.
	var lantern := K.glow(Color("#ebff70"), 1.0)
	var base := c + Vector3(0, -0.014, -0.239)
	var r := Vector3(0.178, 0.15, 0.203)
	var span := K.blob(m, base, r, lantern, K.glow(Color("#97ff63"), 0.85), Basis.IDENTITY, 12, 20)
	for i in range(span.x, span.y):
		var z := (m.verts[i].z - base.z) / r.z
		var ring := smoothstep(0.19, 0.48, absf(z + 0.05))
		m.colors[i] = m.colors[i].lerp(K.glow(Color("#fcac33"), 0.7), ring * 0.4)
	for z: float in [-0.49, 0.05]:
		var band := []
		for i in 21:
			var a := TAU * i / 20.0
			var w := sqrt(1.0 - z * z)
			band.append(base + r * Vector3(w * cos(a), w * sin(a), z))
		K.chain(m, band, 0.007, 0.007, Color("#856129"), K.NONE, 5)
	for sx: float in [-1.0, 1.0]:
		K.patch(m, b.c, b.r, Vector3(sx, 0.04, 1), 0.054, Color("#f28a3a"))
		var h := k.part("head")
		K.patch(h, b.head, b.hr * Vector3(1, 0.92, 0.9), Vector3(sx, 0.72, 0.19), 0.044, Color("#ffbe4e"))
	for sx: float in [-1.0, 1.0]:
		var w := k.part("wing_r" if sx > 0 else "wing_l")
		var at := Vector3(sx * 0.06, c.y + 0.15, 0.14)
		K.bug_wing(w, at, Vector3(sx * 0.32, 0.17, -1), 0.38, 0.085, Color("#614533"), Vector3.UP)
		K.bug_wing(w, at + Vector3(sx * 0.04, 0.03, 0), Vector3(sx * 0.93, 0.35, -1), 0.44, 0.105, Color("#b7dbe9"), Vector3(sx * -0.3, 1, 0))


static func white_stag(k: CritterKit) -> void:
	var white := Color("#f8f6f2")
	var gold := K.glow(Color("#f5cd55"), 0.35)
	var q := Hoofed.build(k, {"len": 1.13, "tall": 0.485, "wide": 0.39, "leg": 0.52, "leg_r": 0.054, "hoof": Color("#c99f53"),
		"head": 0.197, "snout": 0.123, "neck": 0.404, "neck_r": 0.116, "reach": 0.544,
		"col": white, "belly": Color("#e2d7d1"), "muzzle": Color("#fffdf8"),
		"nose": Color("#3a3036"), "face": {"iris": Color("#6a4a2a"), "eye": 0.241}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	for sx: float in [-1.0, 1.0]:
		# Brows, burrs, curved beams, a forward brow tine and paired crown forks.
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(sx * 0.5, 0.13, 0.9), 0.52, Color("#c1a593"))
		var base := hc + Vector3(sx * hr * 0.43, hr * 0.72, -hr * 0.15)
		var beam := K.smooth([base, base + Vector3(sx * 0.11, 0.15, -0.035),
			base + Vector3(sx * 0.29, 0.26, -0.145), base + Vector3(sx * 0.34, 0.45, -0.13),
			base + Vector3(sx * 0.305, 0.6, -0.038)], 4)
		K.sweep(h, beam, K.taper(beam.size(), 0.045, 0.011), gold.darkened(0.16), gold, 11)
		K.blob(h, beam[1], Vector3(0.06, 0.03, 0.06), gold, K.NONE, K.frame(beam[2] - base, Vector3.BACK), 6, 9)
		for i in 4:
			var root: Vector3 = beam[3 + i * 3]
			var tip := root + Vector3(sx * (0.1 if i == 3 else -0.058), 0.15 + i * 0.015, 0.19 - 0.047 * i)
			var bow := root.lerp(tip, 0.39) + Vector3(-0.044 * sx, -0.025, 0.025)
			K.sweep(h, K.curve(root, bow, tip, 7), K.taper(7, 0.031 - i * 0.003, 0.006), gold, Color("#fff4c4"), 8)
		# The throat ruff tapers into the brisket.
		for j in 3:
			var root: Vector3 = q.c + Vector3(sx * (0.025 + 0.034 * j), 0.39, 0.587 - 0.024*j)
			K.vane(k.part("body"), root, Vector3(sx * 0.014, -0.36 + 0.052*j, -0.025), Vector3.BACK, 0.062, 0.034, Color("#edddc9"), white, 0.125)
		var ear := hc + Vector3(sx * 0.68, 0.42, -0.26) * hr
		K.ear_point(h, ear, Vector3(sx, 0.47, -0.38), Vector3(sx*0.42, 0.12, 1), hr*1.08, hr*0.33, white, Color("#edc4ba"))
	K.blob(k.part("tail"), q.tail + Vector3(0, -0.021, -0.058), Vector3(0.062, 0.114, 0.059), white, Color("#e2d7d1"), Basis(Vector3.RIGHT, 0.48))


static func woodpecker(k: CritterKit) -> void:
	var black := Color("#2c2a32")
	var white := Color("#f7f4ee")
	var b := k.bird({"r": 0.2, "leg": 0.06, "col": black, "belly": white, "upright": 0.9, "head": 0.14, "beak_col": Color("#77777e"),
		"beak_len": 0.177, "beak_r": 0.18, "wing_col": black, "tail": 0.17, "leg_col": Color("#5a5a60")})
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, -0.1, 1), 0.95, white, b.tilt)
	var h := k.part("head")
	K.paint(h, b.head_rng, b.head, b.head_r, Vector3(0, 1, -0.2), 0.95, Color("#e5302a"), Basis.IDENTITY, 0.12)
	K.paint(h, b.head_rng, b.head, b.head_r, Vector3(0, -0.5, 0.8), 0.7, white, Basis.IDENTITY, 0.12)
	K.paint(h, b.head_rng, b.head, b.head_r, Vector3(0, -0.4, 0.9), 0.86, white)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, b.head_rng, b.head, b.head_r, Vector3(sx, -0.16, 0.03), 0.68, white)
		K.paint(h, b.head_rng, b.head, b.head_r, Vector3(sx * 0.68, 0.16, 0.8), 0.48, black)
		# Barring on the primaries and white scapulars.
		var wing := k.part("wing_r" if sx > 0 else "wing_l")
		for j in wing.verts.size():
			var p: Vector3 = b.tilt.transposed() * (wing.verts[j] - b.c)
			var mask := smoothstep(0.12, 0.91, cos(85.0 * p.z - 10.0 * p.y))
			wing.colors[j] = wing.colors[j].lerp(white, mask * smoothstep(0.031, 0.092, -p.z))
		var base: Vector3 = b.c + b.tilt * Vector3(sx * 0.15, 0.058, 0.065)
		K.vane(wing, base, b.tilt * Vector3(sx * 0.018, -0.04, -0.157), Vector3.RIGHT * sx, 0.058, 0.017, white, white, 0.29)
		for j in 2:
			var at: Vector3 = b.head + Vector3(sx * (0.026 + j * 0.03), 0.093, -0.045)
			K.vane(h, at, Vector3(0, 0.107 - 0.022 * j, -0.132), Vector3.RIGHT, 0.047, 0.036, Color("#cc1b29"), Color("#ff5c37"))


static func mole(k: CritterKit) -> void:
	var black := Color("#3c3644")
	var pink := Color("#f6a2b6")
	var rb := k.round_body({"r": Vector3(0.28, 0.22, 0.38), "col": black, "belly": Color("#4c4656"), "feet": false, "face_y": 0.12,
		"face_r": 0.62, "face": {"eye": 0.225, "eye_x": 0.54, "eye_y": 0.3, "mouth_y": -0.3, "mouth_col": pink, "iris": Color("#2a2030")}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	var snout := c + Vector3(0, -0.01, r.z * 0.92)
	K.limb(m, snout, snout + Vector3(0, 0.0, 0.1), 0.069, 0.035, pink, 10)
	K.nose(m, snout + Vector3(0, 0.005, 0.12), 0.044, Color("#e8618a"))
	for sx: float in [-1.0, 1.0]:
		var paw := Vector3(sx * 0.273, 0.076, 0.16)
		K.limb(m, c + Vector3(sx * 0.16, -0.06, 0.11), paw, 0.091, 0.062, black, 10)
		K.limb(m, c + Vector3(sx * 0.11, -0.08, -0.18), Vector3(sx * 0.16, 0.056, -0.3), 0.078, 0.042, black, 8)
		var bend := Basis(Vector3.UP, sx * 0.4) * Basis(Vector3.BACK, sx * 0.3)
		K.blob(m, paw, Vector3(0.12, 0.045, 0.11), pink, pink.darkened(0.1), bend, 6, 10)
		for i in 5:
			var a := lerpf(-0.88, 0.88, i / 4.0)
			var dir := bend * Vector3(sx * sin(a), 0, cos(a))
			var toe := paw + dir * 0.105
			K.ball(m, toe, 0.026, pink.lightened(0.1), 4, 7)
			var tip := toe + dir * (0.057 - 0.014 * absf(a)) - Vector3.UP * 0.018
			K.chain(m, K.curve(toe, toe + dir * 0.035 + Vector3.UP * 0.013, tip, 4), 0.017, 0.004, Color("#ffe1c3"), K.NONE, 6)
		K.ball(m, snout + Vector3(sx * 0.019, 0.011, 0.154), 0.009, Color("#783247"), 4, 7)
		K.paint(m, rb.body_rng, c, r, Vector3(sx * 0.22, 0.1, 1), 0.47, Color("#765b65"))
		K.blob(m, Vector3(sx * 0.16, 0.03, -0.3), Vector3(0.06, 0.03, 0.08), pink)
	K.whiskers(m, snout + Vector3(0, 0, 0.034), Vector3(0.066, 0.057, 0.065), 0.115, Color("#eebbc4"))
	K.cone(k.part("tail"), c + Vector3(0, -0.04, -r.z * 0.95), c + Vector3(0, 0.02, -r.z - 0.1), 0.025, pink, 6)


static func cu_sith(k: CritterKit) -> void:
	var mint := Color("#8edcb8")
	var q := k.quad({"standing": true, "len": 0.956, "tall": 0.48, "wide": 0.46, "leg": 0.34, "leg_r": 0.086, "head": 0.286, "snout": 0.17, "neck": 0.08,
		"col": mint, "belly": Color("#c8f2dc"), "muzzle": Color("#d2f6e4"), "nose": Color("#2e3a36"), "paw": Color("#6cc09a"),
		"face": {"iris": Color("#2a6a5a")}})
	# Shaggy hound with long guard hairs following the ribs.
	var body := k.part("body")
	for sx: float in [-1.0, 1.0]:
		for j in 5:
			var d := Vector3(sx, 0.53 + 0.19 * sin(j), 1.13 - 0.55 * j)
			var hit := K.on_blob(q.c, q.r, d)
			var start: Vector3 = hit[0] - hit[1] * 0.04
			K.vane(body, start, Vector3(sx * 0.056, -0.16, -0.18), hit[1], 0.103, 0.043, Color("#55ae94"), mint.lightened(0.32), 0.25)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.paint(h, q.head_rng, hc, q.head_r, Vector3.UP, 1.33, Color("#52af95"))
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, q.head_r, Vector3(sx * 0.53, 0.58, 0.8), 0.038, Color("#dcffe2"), Basis.IDENTITY, 0.36, 1.42)
		for j in 3:
			var start := hc + Vector3(sx * (0.206 - j * 0.061), -0.103, 0.13)
			K.vane(h, start, Vector3(sx * 0.051, -0.205 - j * 0.045, -0.088), Vector3.BACK, 0.071, 0.045, mint, Color("#dffff3"), 0.26)
	for sx: float in [-1.0, 1.0]:
		K.ear_long(h, hc + Vector3(sx * hr * 0.78, hr * 0.45, -hr * 0.1), Vector3(sx * 0.55, -1, 0.1).normalized(), Vector3(sx, 0, 0.3), hr * 0.85, hr * 0.32, mint.darkened(0.12))
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0, 0.2, -0.1), t + Vector3(0, 0.38, 0.05), t + Vector3(0, 0.3, 0.2), t + Vector3(0, 0.2, 0.12)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.08, 0.06), mint.darkened(0.04), K.NONE, 10)


static func cait_sith(k: CritterKit) -> void:
	var black := Color("#2a2630")
	var q := k.quad({"standing": true, "len": 0.785, "tall": 0.38, "wide": 0.36, "leg": 0.27, "leg_r": 0.06, "head": 0.25, "snout": 0.05, "neck": 0.05,
		"col": black, "belly": Color("#34303c"), "muzzle": Color("#3c3846"), "nose": Color("#f08aa0"), "paw": black,
		"face": {"iris": K.glow(Color("#6cff7a"), 0.7), "eye": 0.28, "mouth_col": Color("#e0d8e8")}})
	var m := k.part("body")
	var chest: Vector3 = q.c + Vector3(0, -0.02, q.r.z * 0.98)
	K.star(m, chest + Vector3(0, -0.017, 0.004), Vector3(0, 0.1, 1), 0.09, Color.WHITE)
	for sx: float in [-1.0, 1.0]:
		for j in 3:
			var tuft := chest + Vector3(sx * (0.008 + 0.032 * j), 0.058, -0.021 - 0.019 * j)
			K.vane(m, tuft, Vector3(0.023 * sx, -0.16 + j * 0.031, -0.009), Vector3.BACK, 0.042, 0.025, Color("#d8cfde"), Color.WHITE, 0.23)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.5, hr * 0.62, -hr * 0.12), hr * 0.73, black, Color("#f4a6b8"), 0.22)
	K.forelock(h, hc, q.head_r, black, 0.87)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(0.61 * sx, -0.29, 0.7), 0.55, Color("#554961"))
		for j in 3:
			var base := hc + Vector3(sx * (0.217 - 0.014 * j), -0.029 - 0.034 * j, 0.067)
			K.vane(h, base, Vector3(sx * 0.125, -0.042 - j * 0.023, -0.108), Vector3.BACK, 0.058, 0.028, black, Color("#4b4053"))
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0, 0.12, -0.18), t + Vector3(0.02, 0.45, -0.24), t + Vector3(0.06, 0.6, -0.12), t + Vector3(0.1, 0.56, -0.03)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.055, 0.045), black, K.NONE, 10)


static func tanuki(k: CritterKit) -> void:
	var brown := Color("#9c7c5c")
	var dark := Color("#3e3232")
	var cream := Color("#f1e2ca")
	var u := k.upright({"r": Vector3(0.32, 0.33, 0.3), "col": brown, "belly": cream, "leg": 0.08, "head": 0.27, "leg_r": 0.085,
		"foot": dark, "hand": dark, "face_col": cream, "face": {"iris": Color("#2a1e18"), "smile": false}})
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	for sx: float in [-1.0, 1.0]:
		K.paint(h, u.head_rng, hc, u.head_r, Vector3(sx, -0.35, 0.34), 0.75, cream)
		K.paint(h, u.head_rng, hc, u.head_r, Vector3(sx * 0.53, 0.12, 0.91), 0.61, dark, Basis.IDENTITY, 0.1)
		K.paint(h, u.head_rng, hc, u.head_r, Vector3(sx * 0.9, -0.02, 0.42), 0.52, dark)
		for j in 3:
			var at := hc + Vector3(sx * 0.225, -0.044 - j * 0.031, 0.008)
			K.vane(h, at, Vector3(sx * (0.161 - j * 0.011), -0.026 - j * 0.038, -0.07), Vector3.BACK, 0.076, 0.064, cream, Color("#d39c73"))
	var snout := hc + Vector3(0, -hr * 0.17, hr * 0.822)
	K.blob(h, snout, Vector3(0.098, 0.068, 0.08), cream, Color("#ebcda4"))
	K.nose(h, snout + Vector3(0, 0.026, 0.069), hr * 0.126, Color("#2a2226"))
	K.smile(h, snout, Vector3(0.098, 0.068, 0.08), -0.012, 0.044, 0.014, 0.008, dark, true)
	K.ears(h, "round", hc + Vector3(hr * 0.58, hr * 0.72, -hr * 0.2), hr * 0.26, dark, brown, 0.3)
	var c: Vector3 = u.c
	var tail := K.smooth([c + Vector3(0, -0.2, -0.22), c + Vector3(0.12, -0.28, -0.45), c + Vector3(0.28, -0.22, -0.55), c + Vector3(0.4, -0.06, -0.5)], 4)
	K.sweep(k.part("tail"), tail, K.swell(tail.size(), 0.07, 0.13, 0.08, 0.5), brown, dark, 12, dark, 4)


static func dormouse(k: CritterKit) -> void:
	var gold := Color("#e9b565")
	var rb := k.round_body({"r": Vector3(0.24, 0.22, 0.23), "col": gold, "belly": Color("#fcedd2"), "face_r": 0.9, "face_y": 0.12,
		"face": {"eye": 0.325, "iris": Color("#6b3920"), "eye_x": 0.42, "smile": false}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	K.paint(m, rb.body_rng, c, r, Vector3(0, -0.5, 1), 0.7, Color("#fcedd2"))
	var snout := c + Vector3(0, -0.005, r.z * 0.93)
	var muzzle := Vector3(0.071, 0.065, 0.058)
	K.blob(m, snout, muzzle, Color("#fff5db"), Color("#fce3b9"))
	K.nose(m, snout + Vector3(0, 0.014, 0.054), 0.022, Color("#ed8392"))
	K.whiskers(m, snout, muzzle, 0.165, Color("#975a37"))
	K.smile(m, snout, muzzle, -0.022, 0.041, 0.008, 0.006, K.INK, true)
	for sx: float in [-1.0, 1.0]:
		K.paint(m, rb.body_rng, c, r, Vector3(sx * 0.49, 0.29, 0.8), 0.56, Color("#9a5534"))
		var arm := c + Vector3(0.116 * sx, -0.096, 0.151)
		K.blob(m, arm, Vector3(0.046, 0.095, 0.058), gold.darkened(0.12), gold, Basis(Vector3.BACK, -sx * 0.48))
		var paw := arm + Vector3(-0.042 * sx, -0.026, 0.061)
		K.blob(m, paw, Vector3(0.044, 0.035, 0.038), Color("#f6c898"))
		for j in 3:
			K.ball(m, paw + Vector3(0.019 * (j - 1), -0.013, 0.036), 0.012, Color("#f6c0a0"))
	K.ears(m, "round", c + Vector3(r.x * 0.55, r.y * 0.88, -r.z * 0.05), 0.07, gold, Color("#f6b8c0"), 0.4)
	var tail := K.smooth([c + Vector3(0, -0.12, -0.2), Vector3(0.24, 0.07, -0.12), Vector3(0.26, 0.06, 0.12), Vector3(0.05, 0.06, 0.27), Vector3(-0.12, 0.08, 0.26)], 4)
	K.sweep(k.part("tail"), tail, K.swell(tail.size(), 0.04, 0.075, 0.035, 0.5), gold.darkened(0.17), Color("#f9dcad"), 16)


static func kitsune(k: CritterKit) -> void:
	var white := Color("#fcf5e6")
	var gold := Color("#f2cc7a")
	var red := Color("#e2463c")
	var blue := K.glow(Color("#5ab8ff"), 0.85)
	var q := k.quad({"standing": true, "len": 0.808, "tall": 0.371, "wide": 0.333, "leg": 0.295, "leg_r": 0.056, "head": 0.229, "snout": 0.17, "neck": 0.07,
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
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(sx * 0.92, 0.15, 0.46), 0.53, Color("#e5935f"))
		for i in 3:
			var at := hc + Vector3(sx * (0.207 - i * 0.012), -0.035 - i * 0.031, 0.049)
			K.vane(h, at, Vector3(sx * 0.15, -0.031 - i * 0.04, -0.136), Vector3.BACK, 0.059, 0.053, white, Color("#edd39f"))
			var brow := hc + Vector3(sx * (0.145 + i * 0.035), 0.095, 0.118 - i * 0.034)
			K.vane(h, brow, Vector3(sx * 0.129, 0.05 - i * 0.021, -0.053), Vector3.BACK, 0.019, 0.012, red, Color("#a11121"))
	var t := k.part("tail")
	var root: Vector3 = q.tail
	for i in 9:
		var a := lerpf(-1.25, 1.25, i / 8.0)
		var pts := [root, root + Vector3(sin(a) * 0.12, 0.1, -0.14), root + Vector3(sin(a) * 0.42, cos(a) * 0.36 + 0.18, -0.28),
			root + Vector3(sin(a) * 0.6, cos(a) * 0.58 + 0.24, -0.22)]
		var length := 1.0 if i % 2 == 0 else 0.82
		pts[2] += Vector3(0, 0, 0.13 if i % 2 else -0.045)
		pts[3] = root + (pts[3] - root) * length
		var line := K.smooth(pts, 5)
		K.sweep(t, line, K.swell(line.size(), 0.026, 0.086, 0.012, 0.59), white, blue, 14, gold, 10)
