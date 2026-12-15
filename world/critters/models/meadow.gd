class_name CrittersMeadow
extends RefCounted
## Home Meadow's critters, #1 to #11, and #100 the Phoenix.

const K := preload("res://world/critters/critter_kit.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"ladybug": ladybug(k)
		"bunny": bunny(k)
		"duck": duck(k)
		"red_squirrel": red_squirrel(k)
		"house_mouse": house_mouse(k)
		"garden_snail": garden_snail(k)
		"robin": robin(k)
		"hedgehog": hedgehog(k)
		"barn_owl": barn_owl(k)
		"frog": frog(k)
		"baku": baku(k)
		"phoenix": phoenix(k)
		_: return false
	return true


static func ladybug(k: CritterKit) -> void:
	var b := k.bug({"r": 0.42, "col": Color("#e8392c"), "abdomen": Vector3(0.38, 0.3, 0.44), "leg": 0.05,
		"head": 0.16, "thorax": Color("#221c26"), "dark": Color("#221c26")})
	var m := k.part("body")
	var c: Vector3 = b.c
	var r: Vector3 = b.r
	# Scarlet elytra curl down over a black, scalloped abdomen.
	for i in range(b.body_rng.x, b.body_rng.y):
		var v := (m.verts[i] - c) / r
		var red := Color("#b4172b").lerp(Color("#fa5132"), smoothstep(-0.2, 0.87, v.y))
		m.colors[i] = K.INK.lerp(red, smoothstep(-0.45, -0.12, v.y))
	for sx: float in [-1.0, 1.0]:
		var rim := []
		for j in 23:
			var a := lerpf(-1.44, 1.36, j / 22.0)
			rim.append(c + r * Vector3(0.96 * sx * cos(a), -0.26, 0.96 * sin(a)))
		K.chain(m, rim, 0.013, 0.01, Color("#8b1a24"), K.NONE, 6)
		for j in 3:
			var z: float = b.R * (1.08 - j * 0.83)
			K.blob(m, Vector3(sx * 0.461, 0.02, z + 0.022), Vector3(0.024, 0.02, 0.046), K.INK, K.NONE, Basis.IDENTITY, 4, 7)
		var h := k.part("head")
		K.patch(h, b.head, Vector3(1, 0.92, 0.9) * b.hr, Vector3(sx, 0.56, 0.02), 0.052, Color("#fff0cf"))
	# The line where the wing cases meet, and seven spots.
	var seam := []
	for i in 25:
		var a := lerpf(-1.3, 1.35, i / 24.0)
		seam.append(c + Vector3(0, r.y * cos(a), r.z * sin(a)))
	K.chain(m, seam, 0.008, 0.009, K.INK, K.NONE, 5)
	for d: Vector3 in [Vector3(0.0, 0.5, 0.86), Vector3(0.5, 0.75, 0.3), Vector3(-0.5, 0.75, 0.3), Vector3(0.75, 0.5, -0.25),
			Vector3(-0.75, 0.5, -0.25), Vector3(0.35, 0.65, -0.7), Vector3(-0.35, 0.65, -0.7)]:
		K.patch(m, c, r, d, 0.086, K.INK)
	for sx: float in [-1.0, 1.0]:
		K.patch(m, Vector3(0, b.cy + 0.01, 0.3), Vector3(0.18, 0.15, 0.13), Vector3(sx * 0.8, 0.4, 0.5), 0.05, Color.WHITE)


static func bunny(k: CritterKit) -> void:
	var col := Color("#b4875f")
	var cream := Color("#f5e9d8")
	var q := k.quad({"len": 0.5, "tall": 0.4, "wide": 0.42, "leg": 0.06, "leg_r": 0.06, "head": 0.25, "snout": 0.04,
		"neck": 0.0, "col": col, "belly": cream, "muzzle": cream, "nose": Color("#f08ca0"), "face": {"iris": Color("#3a2a1c")}})
	var h := k.part("head")
	# A narrow blaze and a relaxed, asymmetrical pair of listening ears.
	for i in range(q.head_rng.x, q.head_rng.y):
		var v: Vector3 = (h.verts[i] - q.head) / q.head_r
		if v.z > 0.42:
			var w := 0.1 + 0.13 * absf(v.y)
			var mask := (1.0 - smoothstep(w, w + 0.12, absf(v.x))) * smoothstep(0.45, 0.68, v.z)
			h.colors[i] = h.colors[i].lerp(cream, mask)
	for sx: float in [-1.0, 1.0]:
		var ear: Vector3 = q.head + Vector3(sx * 0.35, 0.7, -0.2) * q.hr
		var axis := Vector3(sx * (0.41 if sx > 0 else 0.19), 1, -0.2)
		var start := h.verts.size()
		K.ear_long(h, ear, axis, Vector3(0.24 * sx, 0, 1), q.hr * 1.55, q.hr * 0.36, col, Color("#f4a4ac"))
		for i in range(start, h.verts.size()):
			var t: float = (h.verts[i] - ear).dot(axis.normalized()) / q.hr
			h.colors[i] = h.colors[i].lerp(Color("#704632"), smoothstep(1.24, 1.52, t) * 0.8)
	var m := k.part("body")
	for sx: float in [-1.0, 1.0]:
		K.blob(m, Vector3(sx * 0.18, q.cy - 0.03, -0.1), Vector3(0.1, 0.162, 0.17), col, cream, Basis.IDENTITY, 7, 12)
		K.blob(m, Vector3(sx * 0.17, 0.035, -0.0), Vector3(0.065, 0.04, 0.15), cream, K.NONE, Basis.IDENTITY, 6, 10)
	K.ball(k.part("tail"), q.tail + Vector3(0, 0.02, -0.03), 0.09, Color("#fdf8f0"), 6, 10)


static func duck(k: CritterKit) -> void:
	var b := k.bird({"r": 0.25, "leg": 0.0, "col": Color("#a98260"), "belly": Color("#dcc5a0"), "upright": -0.15, "head": 0.15,
		"neck": 0.07, "feathers": 3, "shape": Vector3(0.82, 0.8, 1.3), "head_col": Color("#8f6c4b"), "beak": "flat", "beak_col": Color("#f59b2f"),
		"beak_len": 0.17, "wing_col": Color("#8e6b4a"), "tail": 0.13})
	# Mallard hen. The eye stripe runs back through the buff cheeks.
	var h := k.part("head")
	for i in range(b.head_rng.x, b.head_rng.y):
		var p: Vector3 = (h.verts[i] - b.head) / b.head_r
		var y := p.y + p.z * 0.085
		var c := Color("#e1bd8a").lerp(Color("#714633"), smoothstep(0.42, 0.64, y))
		var brow := 1.0 - smoothstep(0.045, 0.2, absf(y - 0.18))
		h.colors[i] = c.lerp(Color("#553525"), brow * smoothstep(-0.92, -0.52, p.z))
	# Blue speculum on the folded flight feathers. It follows the wing flaps.
	for sx: float in [-1.0, 1.0]:
		var wing := k.part("wing_r" if sx > 0 else "wing_l")
		for i in wing.verts.size():
			var p: Vector3 = b.tilt.transposed() * (wing.verts[i] - b.c)
			if p.z < -0.152:
				wing.colors[i] = Color("#3852ad") if p.z > -0.215 else Color("#f1e4ca") if p.z > -0.25 else Color("#654534")
	var m := k.part("body")
	for i in 3:
		_chick(m, Vector3(0.24 + i * 0.13, 0, -0.34 - i * 0.27), 0.2, Color("#ffd84a"), Color("#f59b2f"))


## The whole family shares one model budget. Small eyes still get the
## cornea shader, with fewer rings than the mother's eyes.
static func _chick(m: MeshKit, at: Vector3, s: float, col: Color, beak: Color) -> void:
	K.blob(m, at + Vector3(0, s * 0.45, 0), Vector3(s * 0.5, s * 0.42, s * 0.58), col, col.lightened(0.2), Basis.IDENTITY, 6, 10)
	var hc := at + Vector3(0, s * 0.95, s * 0.28)
	var hr := s * 0.36
	var cap := K.blob(m, hc, Vector3.ONE * hr, col, col.lightened(0.2), Basis.IDENTITY, 7, 10)
	K.paint(m, cap, hc, Vector3.ONE * hr, Vector3(0, 1, -0.33), 1.1, Color("#995429"))
	K.blob(m, hc + Vector3(0, -hr * 0.2, hr * 0.98), Vector3(hr * 0.42, hr * 0.13, hr * 0.38), beak, K.NONE, Basis.IDENTITY, 4, 8)
	for sx: float in [-1.0, 1.0]:
		K.bead(m, hc + Vector3(sx * 0.48, 0.1, 0.79) * hr, Vector3(sx * 0.5, 0.1, 1), hr * 0.26, Color("#784620"))
		K.blob(m, at + Vector3(sx * s * 0.46, s * 0.5, -s * 0.05), Vector3(s * 0.1, s * 0.2, s * 0.3), col.darkened(0.08), K.NONE, Basis.IDENTITY, 4, 7)
	K.blob(m, at + Vector3(0, s * 0.62, -s * 0.56), Vector3(s * 0.14, s * 0.08, s * 0.14), col, K.NONE, Basis.IDENTITY, 3, 6)


static func red_squirrel(k: CritterKit) -> void:
	var col := Color("#cc5a2c")
	var cream := Color("#f6e4ca")
	var q := k.quad({"len": 0.42, "tall": 0.3, "wide": 0.28, "leg": 0.09, "leg_r": 0.045, "head": 0.18, "snout": 0.05,
		"neck": 0.03, "col": col, "belly": cream, "muzzle": cream, "nose": Color("#5a3428")})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.48, hr * 0.62, -hr * 0.12), hr * 0.62, col, Color("#f0b8a0"), 0.12)
	for sx: float in [-1.0, 1.0]:
		var root := hc + Vector3(sx * hr * 0.55, hr * 1.12, -hr * 0.16)
		K.vane(h, root, Vector3(sx * 0.08, 0.39, -0.12) * hr, Vector3.BACK, hr * 0.09, hr * 0.05, col, col.darkened(0.36))
	var t: Vector3 = q.tail
	K.paint(h, q.head_rng, hc, q.head_r, Vector3(0, -0.63, 0.79), 0.97, cream)
	# The guard hairs form a pale fringe along the arched brush.
	var tail := K.smooth([t, t + Vector3(0, 0.19, -0.17), t + Vector3(0, 0.46, -0.13),
		t + Vector3(0, 0.59, 0.045), t + Vector3(0, 0.58, 0.21)], 3)
	var brush := k.part("tail")
	K.sweep(brush, tail, K.swell(tail.size(), 0.052, 0.152, 0.031, 0.53), col, Color("#e99a5c"), 14)
	for i in brush.verts.size():
		var n := brush.normals[i]
		var fringe := smoothstep(0.1, 0.9, n.y - n.z)
		brush.colors[i] = brush.colors[i].lerp(Color("#ffcea0"), fringe * 0.85)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, q.head_rng, hc, q.head_r, Vector3(sx * 0.47, 0.17, 0.83), 0.48, cream)
	var m := k.part("body")
	var a: Vector3 = Vector3(0, 0.1, q.L * 0.5 + 0.05)
	K.blob(m, a, Vector3(0.04, 0.05, 0.04), Color("#b07a3e"), K.NONE, Basis.IDENTITY, 5, 8)
	K.blob(m, a + Vector3(0, 0.04, 0), Vector3(0.046, 0.024, 0.046), Color("#6b4a2a"), K.NONE, Basis.IDENTITY, 4, 8)
	K.limb(m, a + Vector3(0, 0.06, 0), a + Vector3(0, 0.085, 0), 0.008, 0.008, Color("#6b4a2a"), 5)


static func house_mouse(k: CritterKit) -> void:
	var col := Color("#a7a3b2")
	var pink := Color("#f4a9b8")
	var q := k.quad({"len": 0.36, "tall": 0.22, "wide": 0.22, "leg": 0.035, "leg_r": 0.028, "head": 0.15, "snout": 0.09,
		"neck": 0.0, "col": col, "belly": Color("#e9e5ee"), "muzzle": Color("#dcd8e2"), "paw": pink, "nose": Color("#f07d98")})
	K.ears(k.part("head"), "round", q.head + Vector3(q.hr * 0.62, q.hr * 0.7, -q.hr * 0.18), q.hr * 0.55, col, pink, 0.3)
	var t: Vector3 = q.tail
	var line := K.curve(t, t + Vector3(0.2, -0.04, -0.25), t + Vector3(0.32, 0.12, -0.08), 10)
	K.sweep(k.part("tail"), line, K.taper(10, 0.022, 0.009), pink.darkened(0.21), pink.lightened(0.1), 8)
	var h := k.part("head")
	K.paint(h, q.head_rng, q.head, q.head_r, Vector3(0, -0.67, 0.77), 1.14, Color("#f8eee2"))
	K.paint(h, q.head_rng, q.head, q.head_r, Vector3.UP, 1.0, Color("#82737a"))
	for sx: float in [-1.0, 1.0]:
		var at: Vector3 = q.head + Vector3(sx * 0.63, 0.48, -0.04) * q.hr
		K.vane(h, at, Vector3(sx * 0.039, 0.049, 0.015), Vector3.BACK, 0.021, 0.012, col, Color("#f8eee2"))
		K.blob(k.part("body"), Vector3(sx * 0.077, 0.101, -0.088), Vector3(0.062, 0.086, 0.079), col, Color("#efded6"))
	var m := k.part("body")
	var cheese := Vector3(0.0, 0.035, q.L * 0.5 + 0.13)
	var cheese_r := Vector3(0.06, 0.035, 0.05)
	K.blob(m, cheese, cheese_r, Color("#ffdd59"), Color("#f2b93a"))
	for d in [Vector3(0.8, 0.5, 0.13), Vector3(-0.3, 0.4, 1), Vector3(0.32, 0.3, 1)]:
		K.patch(m, cheese, cheese_r, d, 0.011, Color("#c87822"))


static func garden_snail(k: CritterKit) -> void:
	var skin := Color("#f0d48a")
	var m := k.part("body")
	K.blob(m, Vector3(0, 0.075, -0.02), Vector3(0.13, 0.075, 0.42), skin, skin.darkened(0.12))
	var h := k.part("head")
	k.pivot("head", Vector3(0, 0.1, 0.25))
	K.limb(h, Vector3(0, 0.1, 0.24), Vector3(0, 0.22, 0.38), 0.1, 0.1, skin)
	var hc := Vector3(0, 0.25, 0.41)
	K.blob(h, hc, Vector3(0.115, 0.105, 0.1), skin)
	for sx: float in [-1.0, 1.0]:
		var tip := hc + Vector3(sx * 0.075, 0.2, 0.03)
		K.limb(h, hc + Vector3(sx * 0.045, 0.06, 0.0), tip, 0.018, 0.015, skin)
		K.eye(h, tip + Vector3(0, 0.02, 0), Vector3(sx * 0.3, 0.1, 1), 0.045, Color("#4a3020"))
		var feeler := hc + Vector3(sx * 0.146, -0.04, 0.117)
		K.limb(h, hc + Vector3(sx * 0.067, -0.036, 0.04), feeler, 0.018, 0.011, skin)
		K.ball(h, feeler, 0.016, skin.lightened(0.2))
		for j in 9:
			var t := j / 8.0
			var d := Vector3(sx, 0.23, lerpf(-2.7, 1.95, t))
			K.patch(m, Vector3(0, 0.075, -0.02), Vector3(0.13, 0.075, 0.42), d, 0.013, Color("#ae713b"))
	K.smile(h, hc, Vector3(0.115, 0.105, 0.1), -0.016, 0.055, 0.009, 0.004)
	K.blush(h, hc + Vector3(0.066, -0.02, 0.076), 0.016)
	var shell := Vector3(0, 0.33, -0.1)
	# Fine growth striations radiate from the whorl over the circumference.
	var span := K.blob(m, shell, Vector3(0.28, 0.18, 0.28), Color("#ce8140"), Color("#814038"), Basis(Vector3.BACK, PI * 0.5), 16, 36)
	for i in range(span.x, span.y):
		var p := m.verts[i] - shell
		var band := cos(atan2(p.y, p.z) * 14.0 + absf(p.x) * 38.0)
		m.colors[i] = m.colors[i].darkened(0.13 * (1.0 + band) * smoothstep(0, 0.2, Vector2(p.y, p.z).length()))
	for sx: float in [-1.0, 1.0]:
		var stripe := []
		for i in 41:
			var f := i / 40.0
			var a := f * 2.1 * TAU
			var radius := 0.96 - 0.91 * f
			var x := sqrt(1.0 - radius * radius)
			stripe.append(shell + Vector3(sx * x * 0.18, radius * sin(a) * 0.28, radius * cos(a) * 0.28))
		K.chain(m, stripe, 0.024, 0.009, Color("#ffcb77"), K.NONE, 8)


static func robin(k: CritterKit) -> void:
	var orange := Color("#f07a34")
	var b := k.bird({"r": 0.24, "leg": 0.1, "col": Color("#8d6c50"), "belly": Color("#f0e4d0"), "upright": 0.45, "head": 0.16,
		"beak_col": Color("#3a3030"), "beak_len": 0.08, "leg_col": Color("#6a4a3a"), "leg_r": 0.014, "tail": 0.18})
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, -0.62, 0.78), 1.12, Color("#f9ebcd"), b.tilt)
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, -0.05, 1), 0.99, orange, b.tilt)
	K.paint(k.part("head"), b.head_rng, b.head, b.head_r, Vector3(0, -0.28, 1), 1.35, Color("#8f9198"))
	K.paint(k.part("head"), b.head_rng, b.head, b.head_r, Vector3(0, -0.28, 1), 1.13, orange)
	for sx: float in [-1.0, 1.0]:
		var wing := k.part("wing_r" if sx > 0 else "wing_l")
		for i in wing.verts.size():
			var p: Vector3 = b.tilt.transposed() * (wing.verts[i] - b.c)
			wing.colors[i] = wing.colors[i].lerp(Color("#493732"), smoothstep(0.09, 0.23, -p.z))
		for i in 3:
			var base: Vector3 = b.c + b.tilt * Vector3(sx * 0.188, 0.076 - 0.028 * i, 0.04)
			var dir: Vector3 = b.tilt * Vector3(sx * 0.025, -0.018 - i * 0.025, -0.139)
			K.vane(wing, base, dir, Vector3.RIGHT * sx, 0.036, 0.014, Color("#9a704a"), Color("#eec889"), 0.31)


static func hedgehog(k: CritterKit) -> void:
	var tan := Color("#ead2ab")
	var rb := k.round_body({"r": Vector3(0.3, 0.23, 0.36), "col": tan, "belly": Color("#f6e7d0"), "lift": 0.03,
		"face_y": 0.0, "face_r": 0.8, "face": {"eye": 0.22, "iris": Color("#2a1e18"), "eye_x": 0.36, "eye_y": 0.15}})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	K.nose(m, c + Vector3(0, -0.01, r.z + 0.01), 0.035, Color("#3a2a2a"))
	var spikes := [Color("#7a5638"), Color("#5e4028"), Color("#a07a55")]
	K.paint(m, rb.body_rng, c, r, Vector3(0, 0.52, -0.88), 1.54, Color("#734b39"))
	for sx: float in [-1.0, 1.0]:
		K.paint(m, rb.body_rng, c, r, Vector3(sx * 0.32, 0.11, 1), 0.42, Color("#b27c56"))
		K.ear_round(m, c + Vector3(sx * 0.163, 0.155, 0.174), Vector3(sx * 0.48, 0, 1), 0.052, tan, Color("#a3654b"))
	var n := 202
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.z > 0.3 or d.y < -0.15:
			continue
		var hit := K.on_blob(c, r, d)
		var nn: Vector3 = hit[1]
		var out := (nn + Vector3(0, 0.15, -0.45)).normalized()
		var tip: Vector3 = hit[0] + out * (0.082 + 0.026 * K.hash01(i))
		K.sweep(m, [hit[0] - nn * 0.012, hit[0] + out * 0.061, tip], [0.049, 0.023, 0.006], spikes[i % 3], Color("#e7c89b"), 5)


static func barn_owl(k: CritterKit) -> void:
	var gold := Color("#c28b4e")
	var white := Color("#fcf6ea")
	var b := k.bird({"r": 0.3, "leg": 0.06, "col": gold, "belly": white, "upright": 1.0, "head": 0.25,
		"beak": "hook", "beak_r": 0.13, "beak_col": Color("#e6cdb8"), "beak_len": 0.07, "wing_col": Color("#cc9653"), "tail": 0.1,
		"leg_col": Color("#efe4d8"), "face": {"iris": Color("#573620"), "eye": 0.285, "eye_x": 0.36, "look": 0.2, "eye_y": 0.08}})
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, -0.2, 1), 1.05, white, b.tilt)
	var h := k.part("head")
	for d: Vector3 in [Vector3(0.4, 0.15, 1), Vector3(-0.4, 0.15, 1), Vector3(0, -0.35, 1)]:
		K.paint(h, b.head_rng, b.head, b.head_r, d, 0.735, white, Basis.IDENTITY, 0.18)
	# A heart-shaped facial disc with tawny edging and a pale mantle.
	for sx: float in [-1.0, 1.0]:
		var edge := []
		for i in 23:
			var a := PI * i / 22.0
			var x: float = sx * b.hr * 0.87 * sin(a) * (1.0 + 0.16 * cos(a))
			var y: float = b.hr * (0.85 * cos(a) - 0.42 * pow(1.0 - i / 22.0, 11))
			edge.append(b.head + Vector3(x, y, K.front(b.head_r, x, y)))
		K.chain(h, edge, 0.0095, 0.005, Color("#865339"), K.NONE, 6)
		for j in 3:
			for i in 3:
				var d := Vector3(sx * (0.19 + 0.28 * i), -0.45 - 0.25 * j, 1)
				K.patch(k.part("body"), b.c, b.r, d, 0.009 + 0.002 * j, Color("#986547"), b.tilt)
		var wing := k.part("wing_r" if sx > 0 else "wing_l")
		for i in wing.verts.size():
			var p: Vector3 = b.tilt.transposed() * (wing.verts[i] - b.c)
			var stripe := smoothstep(0.21, 0.95, cos(53 * p.z - 9 * p.y))
			wing.colors[i] = wing.colors[i].lerp(Color("#765c4f"), 0.69 * stripe)
	for d: Vector3 in [Vector3(0.6, 0.5, -0.4), Vector3(-0.5, 0.3, -0.6), Vector3(0.2, 0.7, -0.6)]:
		K.patch(k.part("body"), b.c, b.r, d, 0.025, Color("#7a5a3a"), b.tilt)


static func frog(k: CritterKit) -> void:
	var col := Color("#6cc24c")
	var rb := k.round_body({"r": Vector3(0.34, 0.24, 0.32), "col": col, "belly": Color("#eef2a8"), "feet": false, "show_face": false, "lift": 0.02})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	K.paint(m, rb.body_rng, c, r, Vector3(0, -0.7, 0.7), 0.8, Color("#f2f5b6"))
	for sx: float in [-1.0, 1.0]:
		var e := c + Vector3(sx * 0.15, r.y * 0.82, r.z * 0.42)
		K.ball(m, e, 0.1, col, 6, 10)
		K.eye(m, e + Vector3(sx * 0.01, 0.025, 0.045), Vector3(sx * 0.4, 0.2, 1), 0.078, Color("#b88a1e"))
	K.smile(m, c, r, r.y * 0.02, 0.36, 0.035, 0.013)
	K.blush(m, c + Vector3(0.2, 0.0, K.front(r, 0.2, 0.0) - 0.015), 0.045)
	for sx: float in [-1.0, 1.0]:
		K.blob(m, c + Vector3(sx * r.x * 0.82, -r.y * 0.35, -r.z * 0.3), Vector3(0.11, 0.12, 0.19), col)
		var heel := Vector3(sx * r.x * 0.86, 0.03, -0.063)
		K.limb(m, heel + Vector3(0, 0.108, -0.09), heel, 0.065, 0.046, col.darkened(0.15))
		K.blob(m, heel + Vector3(0, 0, 0.079), Vector3(0.08, 0.03, 0.13), col.darkened(0.05))
		for j in 3:
			var toe := heel + Vector3(sx * (0.021 + 0.044 * j), -0.013, 0.234 - 0.015 * j)
			K.limb(m, heel + Vector3(0, 0, 0.097), toe, 0.022, 0.017, col)
			K.ball(m, toe, 0.02, col.lightened(0.2))
		var fold := []
		for j in 14:
			var d := Vector3(sx * 0.79, 0.54, 0.42 - j * 0.146)
			fold.append(K.on_blob(c, r, d)[0])
		K.chain(m, fold, 0.019, 0.011, Color("#cfdf58"), K.NONE, 6)
		K.patch(m, c, r, Vector3(sx * 0.2, 0.38, 1), 0.012, Color("#335925"))
		K.patch(m, c, r, Vector3(sx, 0.29, 0.31), 0.041, Color("#478438"))
		K.patch(m, c, r, Vector3(sx, 0.29, 0.31), 0.028, Color("#a8d457"), Basis.IDENTITY, 0.63)
		K.limb(m, c + Vector3(sx * r.x * 0.5, -r.y * 0.3, r.z * 0.5), Vector3(sx * r.x * 0.56, 0.03, r.z * 0.72), 0.035, 0.03, col)
		var palm := Vector3(sx * r.x * 0.58, 0.02, r.z * 0.8)
		K.blob(m, palm, Vector3(0.05, 0.02, 0.05), col.darkened(0.05))
		for i in 3:
			var pad := palm + Vector3((i - 1) * 0.035, 0, 0.059 - absf(i - 1) * 0.016)
			K.limb(m, palm, pad, 0.014, 0.019, col.lightened(0.12), 6)
	for d: Vector3 in [Vector3(0.5, 0.8, -0.3), Vector3(-0.4, 0.85, -0.5), Vector3(0.1, 0.9, -0.6)]:
		K.patch(m, c, r, d, 0.035, col.darkened(0.2))


static func baku(k: CritterKit) -> void:
	var col := Color("#9f94bd")
	var q := k.quad({"len": 0.95, "tall": 0.55, "wide": 0.52, "leg": 0.2, "leg_r": 0.08, "head": 0.28, "snout": 0.12,
		"neck": 0.04, "col": col, "belly": Color("#dcd4ea"), "muzzle": col.lightened(0.12), "nose": Color("#7a6a8e"),
		"paw": Color("#857699"), "face": {"iris": Color("#5b4a8a")}})
	var m := k.part("body")
	K.paint(m, q.body_rng, q.c, q.r, Vector3(0, 0.55, -0.6), 1.15, Color("#f7f3fb"), Basis.IDENTITY, 0.12)
	var h := k.part("head")
	var tip: Vector3 = q.nose
	var trunk := K.curve(tip + Vector3(0, 0, -0.05), tip + Vector3(0, 0.018, 0.145), tip + Vector3(0, -0.123, 0.14), 13)
	K.sweep(h, trunk, K.taper(13, 0.089, 0.049), col, Color("#736082"), 14, col.darkened(0.11), 3)
	for sx: float in [-1.0, 1.0]:
		K.ball(h, trunk[-1] + Vector3(sx * 0.018, -0.036, 0.029), 0.012, K.INK)
		var base: Vector3 = q.head + Vector3(sx * 0.102, -0.121, 0.203)
		K.chain(h, K.curve(base, base + Vector3(sx * 0.06, -0.083, 0.111), base + Vector3(sx * 0.077, -0.002, 0.15), 9), 0.036, 0.006, Color("#fff0ce"))
		K.paint(h, q.head_rng, q.head, q.head_r, Vector3(sx * 0.75, -0.41, 0.61), 0.57, Color("#f7e7f8"))
	for i in 7:
		var p: Vector3 = q.head + q.head_r * Vector3(0, cos(i * 0.31), -sin(i * 0.31))
		K.vane(h, p.lerp(q.head, 0.12), Vector3(0, 0.1 - i * 0.011, -0.1), Vector3.RIGHT, 0.054, 0.047, Color("#7261ac"), Color("#c8b2f4"))
	K.ears(h, "round", q.head + Vector3(q.hr * 0.62, q.hr * 0.72, -q.hr * 0.25), q.hr * 0.3, col, Color("#ecc8e2"), 0.3)
	for d: Vector3 in [Vector3(0.7, 0.6, 0.25), Vector3(-0.6, 0.7, -0.1), Vector3(0.55, 0.5, -0.6), Vector3(-0.7, 0.4, 0.5)]:
		K.patch(m, q.c, q.r, d, 0.04, K.glow(Color("#ffe27a"), 0.4))
	K.ball(k.part("tail"), q.tail, 0.05, col, 4, 8)


static func phoenix(k: CritterKit) -> void:
	# The 100th friend, so the grandest of all: a tall fire bird with her chest out on a
	# long neck, a crown of flame plumes, wings raised high like the rising sun and a
	# long train of flame feathers sweeping out behind her.
	var crimson := Color("#b8102c")
	var red := Color("#ec3424")
	var orange := Color("#ff7c1c")
	var gold := Color("#ffc23a")
	var flame := Color("#fff0a0")
	var neck := 0.22
	var b := k.bird({"r": 0.25, "leg": 0.24, "leg_r": 0.022, "col": K.glow(red, 0.16), "belly": K.glow(orange, 0.32),
		"upright": 0.82, "shape": Vector3(0.78, 1.0, 1.42), "head": 0.17, "neck": neck,
		"head_col": K.glow(Color("#f04a2a"), 0.18), "head_under": K.glow(gold, 0.36),
		"beak": "hook", "beak_col": Color("#ffd65a"), "beak_len": 0.085, "beak_r": 0.21,
		"wings": false, "tail": 0.0, "leg_col": Color("#e9a23c"),
		"face": {"iris": Color("#ff8a00"), "eye": 0.25}})
	var body := k.part("body")
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	var neck_at: Vector3 = hc - Vector3(0, hr * 0.7 + neck, hr * 0.35)
	# A golden breast and temples, and flames streaming back from her face.
	K.paint(body, b.body_rng, b.c, b.r, Vector3(0, 0.1, 1), 0.85, K.glow(gold.lerp(orange, 0.35), 0.4), b.tilt)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, b.head_rng, hc, b.head_r, Vector3(0.85 * sx, 0.3, -0.25), 0.55, K.glow(gold, 0.45))
		for i in 2:
			var at := hc + Vector3(0.12 * sx, 0.035 - 0.05 * i, -0.03)
			K.vane(h, at, Vector3(0.07 * sx, 0.07 - 0.05 * i, -0.26 + 0.05 * i), Vector3(sx, 0.3, 0), 0.04, 0.014,
				K.glow(orange, 0.4), K.glow(flame, 0.9), 0.12)
	# A crown of five flame plumes, the middle one tallest, over a swept-back crest.
	for i in 5:
		var a := (i - 2) * 0.32
		var top := hc + Vector3(sin(a) * 0.03, hr * 0.82, -hr * 0.12)
		var rise := 0.4 - 0.06 * absi(i - 2)
		var pts := K.curve(top, top + Vector3(sin(a) * 0.08, rise * 0.6, 0.02), top + Vector3(sin(a) * 0.19, rise, -0.16), 7)
		K.sweep(h, pts, K.taper(pts.size(), 0.016, 0.008), K.glow(gold, 0.55), K.NONE, 6)
		var tip_dir: Vector3 = (pts[-1] - pts[-2]).normalized()
		K.vane(h, pts[-1] - tip_dir * 0.02, tip_dir * 0.19, Vector3(sin(a), 0, 1).normalized(), 0.038, 0.012,
			K.glow(gold, 0.7), K.glow(flame, 1.0), 0.05)
	for i in 3:
		var at := hc + Vector3(0, hr * (0.78 - 0.22 * i), -hr * (0.35 + 0.28 * i))
		K.vane(h, at, Vector3(0, 0.13 - 0.04 * i, -0.2), Vector3.RIGHT, 0.06, 0.016, K.glow(red, 0.3), K.glow(gold, 0.8), 0.1)
	# A proud chest: broad up top, slimmer at the waist.
	for i in range(b.body_rng.x, b.body_rng.y):
		var q: Vector3 = body.verts[i] - b.c
		var low := smoothstep(0.05, -0.3, q.y)
		var chest := smoothstep(-0.05, 0.25, q.y) * smoothstep(-0.1, 0.2, q.z)
		var sc := Vector3(1.0 - 0.3 * low + 0.1 * chest, 1.0, 1.0 - 0.22 * low)
		body.verts[i] = b.c + q * sc + Vector3(0, 0, 0.05 * chest)
		body.normals[i] = (body.normals[i] / sc).normalized()
	# A mane of flame hackles in two rings hides her neck and flares over her shoulders.
	for ring in 2:
		var count := 11 if ring == 0 else 9
		for i in count:
			var a := TAU * (i + 0.5 * ring) / count
			var out := Vector3(sin(a), 0, cos(a))
			var at := neck_at.lerp(hc, 0.45 + 0.3 * ring) + out * 0.06
			var len := 0.3 - 0.08 * ring
			K.vane(h, at, out * len * (0.62 - 0.2 * ring) + Vector3.DOWN * len, out, 0.075 - 0.01 * ring, 0.018,
				K.glow(crimson.lerp(red, 0.5 * ring), 0.25), K.glow(gold.lerp(flame, 0.3 * ring), 0.65), 0.14)
	# Wings held up high: the flight feathers fan out from straight up at the wrist to out
	# and down by her shoulder, with two rows of coverts over their roots.
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var wing := k.part(wname)
		var sh: Vector3 = b.c + b.tilt * (b.wing_at * Vector3(sx, 1, 1)) + Vector3(-0.02 * sx, 0.07, -0.04)
		k.pivot(wname, sh)
		var out := Vector3(sx, 0, -0.32).normalized()
		var up := Vector3(0, 1, -0.18).normalized()
		var face := out.cross(up) * sx
		var arm := K.smooth([sh, sh + out * 0.22 + up * 0.22, sh + out * 0.46 + up * 0.54], 4)
		var edge := []
		for p: Vector3 in arm:
			edge.append(p + face * 0.012)
		K.sweep(wing, edge, K.taper(edge.size(), 0.055, 0.028), K.glow(crimson, 0.18), K.glow(red, 0.3), 10)
		# [count, length, lift off the wing, root colour, tip colour, half width, fan from, fan to, arch]
		var rows := [[8, 1.0, 0.0, crimson, gold, 0.105, 1.28, -0.62, 0.03], [6, 0.5, 0.045, crimson, gold, 0.1, 1.12, -0.5, 0.04]]
		for row: Array in rows:
			var count: int = row[0]
			for i in count:
				var f := float(i) / (count - 1)
				var root: Vector3 = _along(arm, lerpf(1.0, 0.1, f)) + face * (row[2] + 0.006 * i)
				var ang := lerpf(row[6], row[7], f)
				var dir := (out * cos(ang) + up * sin(ang)).normalized()
				var len: float = lerpf(0.86, 0.52, f) * (0.9 if i == 0 else 1.0) * row[1]
				var root_col: Color = (row[3] as Color).lerp(orange, 0.45 * (1.0 - f))
				var tip_col: Color = (row[4] as Color).lerp(flame, 0.3 * (1.0 - f))
				K.vane(wing, root, dir * len, face, row[5], 0.016, K.glow(root_col, 0.2), K.glow(tip_col, 0.75), row[8])
	# Tail coverts, then a long train of flame plumes, each with a glowing eye.
	var t := k.part("tail")
	var p0: Vector3 = b.tail
	for i in 5:
		var a := (i - 2) * 0.3
		K.vane(t, p0 + Vector3(sin(a) * 0.04, 0.03, 0.02), Vector3(sin(a) * 0.12, -0.08, -0.34), Vector3(0, 1, 0.3).normalized(),
			0.07, 0.018, K.glow(red, 0.2), K.glow(gold, 0.7), 0.06)
	for i in 7:
		var a := (i - 3) * 0.3
		var len := 1.2 + (3 - absi(i - 3)) * 0.05
		var lift := 0.018 * (3 - absi(i - 3))
		var pts := K.smooth([p0, p0 + Vector3(sin(a) * 0.1, 0.06, -0.3), p0 + Vector3(sin(a) * 0.34, 0.16 + lift - p0.y, -0.62 * len),
			p0 + Vector3(sin(a) * 0.55, 0.06 + lift - p0.y, -0.86 * len), p0 + Vector3(sin(a) * 0.66, 0.2 + 0.07 * (i % 2) + lift - p0.y, -len)], 3)
		var n := pts.size()
		var w := K.swell(n, 0.024, 0.105, 0.006, 0.74)
		var d := K.taper(n, 0.016, 0.007)
		_plume(t, pts, w, d, K.glow(crimson, 0.25), K.glow(orange, 0.45), K.glow(gold.lerp(flame, 0.4), 0.9))
		var at: Vector3 = _along(pts, 0.74)
		var fb := K.frame(_along(pts, 0.76) - _along(pts, 0.72), Vector3.UP)
		K.blob(t, at + fb.z * 0.01, Vector3(0.08, 0.12, 0.012), K.glow(gold.lerp(flame, 0.3), 0.9), K.NONE, fb, 4, 8)
		K.blob(t, at + fb.z * 0.017, Vector3(0.056, 0.084, 0.011), K.glow(orange, 0.5), K.NONE, fb, 4, 8)
		K.blob(t, at + fb.z * 0.024, Vector3(0.032, 0.048, 0.01), K.glow(Color("#9c0c28"), 0.3), K.NONE, fb, 4, 8)


## The point `f` of the way along a line of points.
static func _along(pts: Array, f: float) -> Vector3:
	var x := clampf(f, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], x - i)


## A flat, curving flame plume through `pts`: `w` wide and `d` thick at each point, its
## flat side turned towards `face`. Shaded with a feather's shaft and barbs.
static func _plume(m: MeshKit, pts: Array, w: Array, d: Array, col: Color, mid: Color, tip: Color, face := Vector3.UP, sides := 8) -> void:
	var part := m as CritterKit.AnimalPart
	var n := pts.size()
	var base := m.verts.size()
	part.detail.resize(base)
	var side := Vector3.ZERO
	var first := Vector3.ZERO
	var last := Vector3.ZERO
	for i in n:
		var tan: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var s := tan.cross(face)
		if s.length() > 0.05:
			side = s.normalized()
		var up := side.cross(tan).normalized()
		var f := float(i) / (n - 1)
		var c := col.lerp(mid, smoothstep(0.0, 0.55, f)).lerp(tip, smoothstep(0.6, 1.0, f))
		for j in sides:
			var phi := TAU * j / sides
			var r := Vector2(cos(phi), sin(phi))
			m.add_vertex(pts[i] + side * r.x * w[i] + up * r.y * d[i], (side * r.x / w[i] + up * r.y / d[i]).normalized(), c)
			part.detail.append(Vector2(r.x, 1.0 + f))
		if i == 0:
			first = -tan
		last = tan
	for i in n - 1:
		for j in sides:
			var a := base + i * sides + j
			var bb := base + i * sides + (j + 1) % sides
			var out := m.normals[a] + m.normals[bb + sides]
			m.add_tri_idx(a, bb, bb + sides, out)
			m.add_tri_idx(a, bb + sides, a + sides, out)
	var cap0 := m.add_vertex(pts[0], first, col)
	part.detail.append(Vector2(0, 1.0))
	var cap1 := m.add_vertex(pts[-1], last, tip)
	part.detail.append(Vector2(0, 2.0))
	var end := base + (n - 1) * sides
	for j in sides:
		m.add_tri_idx(cap0, base + j, base + (j + 1) % sides, first)
		m.add_tri_idx(cap1, end + j, end + (j + 1) % sides, last)
