class_name CrittersJungle
extends RefCounted
## Jungle Forest's critters, #69 to #79.

const K := preload("res://world/critters/critter_kit.gd")
const Hoofed := preload("res://world/critters/hoofed.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"toucan": toucan(k)
		"tree_frog": tree_frog(k)
		"sloth": sloth(k)
		"spider_monkey": spider_monkey(k)
		"jaguar": jaguar(k)
		"scarlet_macaw": scarlet_macaw(k)
		"okapi": okapi(k)
		"elephant_calf": elephant_calf(k)
		"shisa": shisa(k)
		"pangolin": pangolin(k)
		"qilin": qilin(k)
		_: return false
	return true


static func toucan(k: CritterKit) -> void:
	var black := Color("#252636")
	var yellow := Color("#ffe45a")
	var b := k.bird({"r": 0.24, "leg": 0.1, "col": black, "belly": black, "upright": 0.6, "head": 0.17, "beak": "none",
		"tail": 0.31, "wing_tip": Color("#485379"), "tail_col": black, "leg_col": Color("#5a7ad0"), "leg_r": 0.016, "face": {"iris": Color("#1a1418"), "eye": 0.28}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	K.paint(h, b.head_rng, hc, b.head_r, Vector3(0, -0.55, 0.8), 1.04, yellow)
	K.paint(k.part("body"), b.body_rng, b.c, b.r, b.tilt.transposed() * Vector3(0, 0.43, 1), 0.88, yellow, b.tilt)
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, -0.84, -0.75), 0.62, Color("#e84432"), b.tilt)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, b.head_rng, hc, b.head_r, Vector3(sx * 0.61, 0.19, 0.79), 0.44, Color("#3ab9b0"))
	# The big rainbow beak: green at the root, orange, then a red tip.
	var b0 := hc + Vector3(0, -hr * 0.087, hr * 0.74)
	var beak := K.smooth([b0, b0 + Vector3(0, 0.0, 0.13), b0 + Vector3(0, -0.022, 0.26), b0 + Vector3(0, -0.097, 0.35)], 5)
	var first := h.verts.size()
	K.sweep(h, beak, K.swell(beak.size(), 0.079, 0.087, 0.017, 0.24), Color("#ffa22a"), K.NONE, 16)
	for i in range(first, h.verts.size()):
		var p := h.verts[i] - b0
		var v := p.z / 0.35
		var surface := Color("#a7cd42").lerp(Color("#ffb22c"), smoothstep(0.17, 0.42, v))
		surface = surface.lerp(Color("#cd3a32"), smoothstep(0.69, 0.81, v))
		h.colors[i] = surface.darkened(0.28 * smoothstep(0.005, 0.024, -p.y - 0.067 * v * v))
		h.verts[i].x = p.x * 0.74
		h.normals[i] = (h.normals[i] / Vector3(0.74, 1, 1)).normalized()
	(h as K.AnimalPart).coat(first, K.Finish.LEATHER)


static func tree_frog(k: CritterKit) -> void:
	var col := Color("#5ed84a")
	var toe := Color("#ff8a2a")
	var rb := k.round_body({"r": Vector3(0.3, 0.205, 0.347), "col": col, "belly": Color("#f4f6d8"), "feet": false, "show_face": false, "lift": 0.03})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	for sx: float in [-1.0, 1.0]:
		# Blue flanks with three crisp, lemon yellow bars below the eyes.
		K.paint(m, rb.body_rng, c, r, Vector3(sx, -0.1, 0.1), 0.83, Color("#287bd6"))
		for i in 3:
			var bar := []
			for j in 6:
				var y := -0.52 + 0.143 * j
				var z := -0.1 + 0.224 * i + 0.1 * y
				bar.append(K.on_blob(c, r, Vector3(sx, y, z))[0])
			K.chain(m, bar, 0.022, 0.008, Color("#ffe666"), K.NONE, 6)
		K.patch(m, c, r, Vector3(sx * 0.24, 0.265, 1), 0.009, Color("#22542f"))
	# Big red eyes on top.
	for sx: float in [-1.0, 1.0]:
		var e := c + Vector3(sx * 0.14, r.y * 0.82, r.z * 0.42)
		K.ball(m, e, 0.1, col, 6, 10)
		K.eye(m, e + Vector3(sx * 0.01, 0.025, 0.045), Vector3(sx * 0.4, 0.2, 1), 0.082, Color("#e8242a"))
	K.smile(m, c, r, r.y * 0.05, 0.2, 0.03, 0.014)
	K.blush(m, c + Vector3(0.2, 0.0, K.front(r, 0.2, 0.0) - 0.015), 0.045)
	# Legs with sticky orange toes.
	for sx: float in [-1.0, 1.0]:
		K.blob(m, c + Vector3(sx * r.x * 0.92, -r.y * 0.34, -r.z * 0.4), Vector3(0.108, 0.116, 0.203), col, Color("#409b38"), Basis(Vector3.RIGHT, -0.49))
		K.limb(m, Vector3(sx * 0.29, 0.083, -0.23), Vector3(sx * 0.27, 0.04, 0.05), 0.052, 0.03, col, 9)
		var back := Vector3(sx * r.x * 0.9, 0.025, r.z * 0.05)
		K.blob(m, back, Vector3(0.07, 0.025, 0.12), col.darkened(0.05))
		var front := Vector3(sx * r.x * 0.58, 0.02, r.z * 0.8)
		var elbow := Vector3(sx * 0.24, 0.083, 0.14)
		K.limb(m, c + Vector3(sx * 0.19, -0.022, 0.13), elbow, 0.052, 0.043, col)
		K.limb(m, elbow, front + Vector3(0, 0.01, -0.023), 0.041, 0.029, col)
		for foot: Vector3 in [front, back + Vector3(0, 0, 0.1)]:
			for i in 3:
				var a := (i - 1) * 0.6
				var pad := foot + Vector3(sin(a) * 0.088 + sx * 0.025, 0.012, cos(a) * 0.081)
				K.limb(m, foot + Vector3(0, 0.01, -0.02), pad, 0.012, 0.009, toe, 5)
				K.ball(m, pad, 0.023, toe, 4, 8)


static func sloth(k: CritterKit) -> void:
	var fur := Color("#98725b")
	var cream := Color("#efe2c8")
	var dark := Color("#4a3628")
	var m := k.part("body")
	var branch := K.smooth([Vector3(-0.62, 0.98, -0.02), Vector3(0.0, 1.0, 0.0), Vector3(0.62, 0.96, 0.03)], 3)
	K.sweep(m, branch, K.taper(branch.size(), 0.05, 0.045), Color("#8a5a3a"), K.NONE, 10)
	for i in 3:
		K.blob(m, Vector3(-0.5 + i * 0.45, 1.05, 0.04 - i * 0.03), Vector3(0.06, 0.012, 0.11), Color("#5ab84a"), K.NONE, Basis(Vector3.UP, i * 0.9 + 0.4), 4, 8)
	var c := Vector3(0, 0.45, 0)
	var r := Vector3(0.235, 0.285, 0.21)
	var rng := K.blob(m, c, r, fur, fur.lightened(0.1), Basis.IDENTITY, 10, 16)
	K.paint(m, rng, c, r, Vector3(0, 0, 1), 0.6, fur.lightened(0.14))
	for row in 2:
		for i in 10:
			var a := (i + row * 0.5) * TAU / 10.0
			var n := Vector3(cos(a), 0, sin(a))
			var root := c + n * 0.177 + Vector3.UP * (0.136 - row * 0.15)
			var length := 0.181 + 0.05 * K.hash01(i + row)
			K.vane(m, root, n * (0.071 - 0.084 * row) + Vector3.DOWN * length, n, 0.077, 0.045, fur, Color("#c69d77"), 0.11)
	# Hanging on with all four, long hooky claws over the branch.
	for sx: float in [-1.0, 1.0]:
		var hand := Vector3(sx * 0.2, 0.98, 0.0)
		K.limb(m, c + Vector3(sx * 0.16, 0.16, 0.02), hand + Vector3(0, -0.05, 0.02), 0.06, 0.05, fur, 9)
		var foot := Vector3(sx * 0.46, 0.97, 0.0)
		var bent := K.smooth([c + Vector3(sx * 0.14, -0.155, 0.04), Vector3(sx * 0.414, 0.586, 0.015), foot + Vector3(0, -0.06, 0.03)], 4)
		K.sweep(m, bent, K.taper(bent.size(), 0.079, 0.043), fur, dark, 10)
		for grip: Vector3 in [hand, foot]:
			for i in 3:
				var cx := grip + Vector3((i - 1) * 0.026, 0, 0)
				var claw := K.smooth([cx + Vector3(0, -0.04, 0.045), cx + Vector3(0, 0.035, 0.055), cx + Vector3(0, 0.065, 0.0), cx + Vector3(0, 0.035, -0.05)], 2)
				K.sweep(m, claw, K.taper(claw.size(), 0.012, 0.006), Color("#e8dcc8"), K.NONE, 6)
	# A round head with the famous smiling mask.
	k.pivot("head", c + Vector3(0, 0.2, 0.05))
	var h := k.part("head")
	var hc := c + Vector3(0, 0.25, 0.12)
	var hr := 0.204
	var head_r := Vector3(hr, hr * 0.9, hr * 0.85)
	var hrng := K.blob(h, hc, head_r, fur, dark, Basis.IDENTITY, 14, 24)
	K.paint(h, hrng, hc, head_r, Vector3(0, -0.05, 1), 1.145, cream)
	for sx: float in [-1.0, 1.0]:
		var band := []
		for i in 8:
			var t := i / 7.0
			band.append(K.on_blob(hc, head_r, Vector3(sx * (0.42 + 0.57 * t), 0.12 - 0.41 * t, 0.78 - 0.54 * t))[0])
		K.chain(h, band, 0.053, 0.012, dark, K.NONE, 9)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.2, "eye_x": 0.38, "eye_y": 0.12, "iris": Color("#2a1a12"), "smile_w": 0.45, "mouth_y": -0.34})
	K.nose(h, hc + Vector3(0, -hr * 0.12, K.front(head_r, 0, -hr * 0.12)), hr * 0.176, dark)


static func spider_monkey(k: CritterKit) -> void:
	var fur := Color("#5a3c2c")
	var tan := Color("#e0b88a")
	var dark := fur.darkened(0.18)
	var m := k.part("body")
	var c := Vector3(0, 0.55, 0)
	K.blob(m, c, Vector3(0.164, 0.216, 0.14), fur, fur, Basis.IDENTITY, K.FINE_RINGS, K.FINE_SEGS)
	K.blob(m, c + Vector3(0, -0.013, 0.056), Vector3(0.131, 0.186, 0.095), tan, tan.darkened(0.04), Basis.IDENTITY, 14, 22)
	# Slightly bent knees over long, grasping feet.
	for sx: float in [-1.0, 1.0]:
		var hip := c + Vector3(sx * 0.077, -0.12, -0.018)
		var knee := Vector3(sx * 0.119, 0.244, 0.078)
		var ankle := Vector3(sx * 0.115, 0.055, -0.006)
		K.sweep(m, K.smooth([hip, knee, ankle], 3), [0.075, 0.072, 0.059, 0.047, 0.048, 0.039, 0.034], fur, fur.darkened(0.08), 10)
		var pad := ankle + Vector3(0, -0.024, 0.036)
		K.blob(m, pad, Vector3(0.046, 0.031, 0.078), dark, dark, Basis.IDENTITY, 6, 10)
		for i in 4:
			var toe := pad + Vector3(sx * (i - 1.5) * 0.022, -0.015, 0.056)
			K.limb(m, toe, toe + Vector3(sx * (i - 1.5) * 0.007, 0, 0.045 - 0.006 * i), 0.016, 0.014, dark, 5)
	# One long arm waving, the other hanging down to the knee.
	var hand_r := c + Vector3(0.353, 0.555, 0.088)
	var hand_l := c + Vector3(-0.226, -0.31, 0.16)
	for sx: float in [-1.0, 1.0]:
		var shoulder := c + Vector3(sx * 0.115, 0.106, 0)
		var elbow := c + (Vector3(0.32, 0.286, 0.013) if sx > 0 else Vector3(-0.228, -0.102, -0.03))
		var hand := hand_r if sx > 0 else hand_l
		K.sweep(m, K.smooth([shoulder, elbow, hand], 3), [0.053, 0.049, 0.039, 0.035, 0.039, 0.033, 0.026], fur, dark, 9)
		K.blob(m, hand, Vector3(0.043, 0.049, 0.032), dark, dark, Basis.IDENTITY, 5, 9)
	var h := k.part("head")
	k.pivot("head", c + Vector3(0, 0.184, 0))
	var hc := c + Vector3(0, 0.321, 0.033)
	var hr := 0.171
	var head_r := Vector3(hr, hr * 0.94, hr * 0.92)
	var head_rng := K.blob(h, hc, head_r, fur, fur, Basis.IDENTITY, K.FINE_RINGS, K.FINE_SEGS)
	K.paint(h, head_rng, hc, head_r, Vector3(0, -0.2, 1), 0.8, tan)
	K.face(h, hc, hr, {"head_r": head_r, "iris": Color("#3a2416"), "eye": 0.25, "smile_w": 0.4})
	K.ears(h, "round", hc + Vector3(hr * 0.99, hr * 0.12, -hr * 0.09), hr * 0.31, fur, tan, 0.0)
	K.forelock(h, hc, head_r, fur)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, head_rng, hc, head_r, Vector3(sx * 0.51, 0.125, 0.86), 0.66, tan)
		K.patch(h, hc, head_r, Vector3(sx * 0.088, -0.068, 1), 0.009, fur)
	# Splay the waving fingers and let the other hand curl naturally.
	for i in 4:
		var p := hand_r + Vector3((i - 1.5) * 0.017, 0.021, 0.014)
		var ray := Vector3((i - 1.5) * 0.014, 0.068 - absf(i - 1.5) * 0.014, 0.01)
		K.limb(m, p, p + ray, 0.012, 0.01, dark, 5)
		var finger := hand_l + Vector3((i - 1.5) * 0.019, -0.023, 0.008)
		var knuckle := finger + Vector3(0.002, -0.027, 0.007)
		var tip := knuckle + Vector3(0.016, -0.013 + 0.005 * absf(i - 1.5), 0.003)
		K.sweep(m, [finger, knuckle, tip], [0.012, 0.011, 0.01], dark, K.NONE, 6)
	# A long tail that curls up behind like a question mark.
	var t0 := c + Vector3(0, -0.12, -0.11)
	k.pivot("tail", t0)
	var tail := K.smooth([t0, Vector3(0.17, 0.31, -0.37), Vector3(0.38, 0.364, -0.53),
		Vector3(0.485, 0.482, -0.594), Vector3(0.496, 0.613, -0.558), Vector3(0.435, 0.698, -0.494),
		Vector3(0.359, 0.718, -0.399), Vector3(0.286, 0.679, -0.325), Vector3(0.264, 0.615, -0.3),
		Vector3(0.283, 0.56, -0.319), Vector3(0.344, 0.542, -0.375)], 3)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.039, 0.024), fur, dark, 8)


static func jaguar(k: CritterKit) -> void:
	var gold := Color("#e8a64a")
	var spot := Color("#3a2a22")
	var q := k.quad({"standing": true, "len": 1.016, "tall": 0.456, "wide": 0.429, "leg": 0.284, "leg_r": 0.082, "head": 0.246, "snout": 0.07, "neck": 0.05,
		"col": gold, "belly": Color("#f8ecd4"), "muzzle": Color("#f8ecd4"), "nose": Color("#c87a6a"), "face": {"iris": Color("#c8a03a")}})
	K.rosettes(k.part("body"), q.c, q.r, 18, 0.05, spot, gold)
	var h := k.part("head")
	K.spots(h, q.head, q.head_r, 17, 0.026, spot, 2.0, 0.25, 0.85)
	K.ears(h, "round", q.head + Vector3(q.hr * 0.62, q.hr * 0.62, -q.hr * 0.25), q.hr * 0.34, spot, Color("#d29267"), 0.3)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, q.head_rng, q.head, q.head_r, Vector3(0.55 * sx, -0.4, 0.71), 0.56, Color("#ffe4c2"))
		K.patch(h, q.head, q.head_r, Vector3(sx * 0.46, 0.49, 0.79), 0.024, Color("#ffefc8"), Basis.IDENTITY, 0.35, 1.63)
		for i in 3:
			K.patch(h, q.head, q.head_r, Vector3(sx, 0.31 - 0.209 * i, 0.54), 0.023, spot, Basis.IDENTITY, 0.3, 1.52)
			var p := Vector3(sx * 0.172, 0.424 - 0.076 * i, 0.322 - 0.009 * i)
			K.blob(k.part("body"), p, Vector3(0.014, 0.016, 0.024), spot, spot, Basis.IDENTITY, 4, 8)
		for i in 3:
			K.patch(h, q.head, q.head_r, Vector3(sx * (0.1 + 0.09 * i), 0.29 + 0.14 * i, 0.93), 0.013, spot)
	var t: Vector3 = q.tail
	var tail := K.smooth([t, t + Vector3(0.04, -0.2, -0.2), t + Vector3(0.1, -0.3, -0.5), t + Vector3(0.2, -0.22, -0.72), t + Vector3(0.24, -0.08, -0.8)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.065, 0.055), gold, spot, 12, spot, 4)


static func scarlet_macaw(k: CritterKit) -> void:
	var red := Color("#e8302a")
	var blue := Color("#2a6ae8")
	var b := k.bird({"r": 0.22, "leg": 0.08, "col": red, "belly": red.darkened(0.05), "upright": 0.7, "head": 0.17, "beak": "hook",
		"beak_col": Color("#f4ecdc"), "beak_r": 0.34, "beak_len": 0.15, "wing_col": Color("#ffd23a"), "wing_tip": blue,
		"tail": 0.55, "tail_col": red, "leg_col": Color("#5a5060"), "leg_r": 0.018, "feathers": 5, "face": {"iris": Color("#f0e0a0"), "eye": 0.26}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	for sx: float in [-1.0, 1.0]:
		K.paint(h, b.head_rng, hc, b.head_r, Vector3(sx * 0.75, 0.0, 0.65), 0.77, Color("#fbf6f0"))
		for i in 3:
			var streak := []
			for j in 6:
				var dir := Vector3(sx * (0.71 + 0.13 * j), 0.26 - i * 0.19 - 0.035 * j, 0.59 - 0.063 * j)
				streak.append(K.on_blob(hc, b.head_r, dir)[0])
			var line := h.verts.size()
			K.chain(h, streak, 0.005, 0.003, Color("#ac342b"), K.NONE, 4)
			K.lift(h, line, b.head, b.head_r)
		var wing := k.part("wing_r" if sx > 0 else "wing_l")
		var shoulder: Vector3 = b.c + b.tilt * b.wing_at * Vector3(sx, 1, 1)
		for i in wing.verts.size():
			var d: Vector3 = b.tilt.transposed() * (wing.verts[i] - shoulder)
			var t := -d.z - 0.33 * d.y
			wing.colors[i] = red.lerp(Color("#ffcb33"), smoothstep(0.08, 0.133, t)).lerp(blue, smoothstep(0.17, 0.25, t))
	var b0: Vector3 = b.beak
	K.cone(h, b0 + Vector3(0, -hr * 0.28, -0.02), b0 + Vector3(0, -hr * 0.42, 0.07), hr * 0.22, Color("#2e2a30"))
	# Two long blue feathers in the middle of the tail.
	var t := k.part("tail")
	var ta: Vector3 = b.tail
	for s: float in [-1.0, 1.0]:
		var dir := Vector3(s * 0.06, -0.27, -1.0).normalized()
		K.blob(t, ta + dir * 0.33, Vector3(0.04, 0.33, 0.012), blue, blue.darkened(0.1), K.frame(dir, Vector3.UP), 4, 8)


static func okapi(k: CritterKit) -> void:
	var choc := Color("#5a3428")
	var white := Color("#f6f0e6")
	var q := Hoofed.build(k, {"len": 1.04, "tall": 0.481, "wide": 0.377, "leg": 0.515, "leg_r": 0.056, "hoof": Color("#3a2a24"),
		"head": 0.193, "snout": 0.122, "neck": 0.47, "neck_r": 0.114, "reach": 0.573, "col": choc, "belly": choc.lightened(0.08), "leg_col": white,
		"head_col": Color("#7a5a48"), "head_under": Color("#e8dccc"), "muzzle": Color("#e8dccc"), "nose": Color("#2a1e1c"),
		"face": {"iris": Color("#2a1812")}})
	var m := k.part("body")
	# Bands follow the curved hindquarters and the narrow part of each leg.
	for i in range(q.body_rng.y, m.verts.size()):
		var p := m.verts[i]
		if p.y > 0.15 and p.y < 0.54:
			var y := p.y + 0.18 * (absf(p.z) - 0.315)
			if y > (0.285 if p.z < 0.0 else 0.345) and sin(y * 56.0) > 0.0:
				m.colors[i] = choc
	for sx: float in [-1.0, 1.0]:
		for i in 4:
			var band := []
			for j in 10:
				var z := -0.491 + j*0.031
				var angle := 0.84 - 0.249*i - 0.021*j
				band.append(Hoofed.flank(q, sx, z, angle).origin)
			K.sweep(m, band, K.swell(band.size(), 0.009, 0.014, 0.004, 0.43), white, K.NONE, 7)
	var ta: Vector3 = q.tail
	var tail := K.curve(ta, ta + Vector3(0, -0.26, -0.11), ta + Vector3(0.074, -0.535, -0.012), 8)
	K.chain(k.part("tail"), tail, 0.025, 0.015, choc)
	K.vane(k.part("tail"), tail[-1], Vector3(0.026, -0.148, 0), Vector3.BACK, 0.048, 0.04, choc, K.INK)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "long", hc + Vector3(hr * 0.6, hr * 0.5, -hr * 0.3), hr * 1.08, Color("#7a5a48"), Color("#e8b8b0"), 0.93)
	K.sweep(m, q.crest, K.taper(q.crest.size(), 0.048, 0.023), choc.darkened(0.3), Color("#311e1a"), 8)
	K.paint(h, q.head_rng, hc, q.head_r, Vector3(0, 0.16, 1), 0.89, Color("#e8dccc"))
	for sx: float in [-1.0, 1.0]:
		K.horn(h, hc + Vector3(sx * hr * 0.3, hr * 0.78, -hr * 0.2), Vector3(sx * 0.1, 1.0, -0.3), hr * 0.38, hr * 0.08, choc)


static func elephant_calf(k: CritterKit) -> void:
	var grey := Color("#a4a6ba")
	var m := k.part("body")
	var c := Vector3(0, 0.58, 0)
	K.blob(m, c, Vector3(0.296, 0.303, 0.438), grey, grey.lightened(0.08), Basis.IDENTITY, K.FINE_RINGS, K.FINE_SEGS)
	# A calf stands on broad, padded columns. Keep the knees soft and the soles flat.
	for sx: float in [-1.0, 1.0]:
		for fz: float in [-1.0, 1.0]:
			var hip := c + Vector3(sx * 0.133, -0.015, fz * 0.248)
			var knee := Vector3(sx * 0.154, 0.319, fz * 0.243)
			var foot := Vector3(sx * 0.164, 0.041, fz * 0.27)
			var ankle := foot + Vector3(0, 0.106, -0.01)
			var leg := K.smooth([hip, knee, ankle], 3)
			leg.append(foot + Vector3.UP * 0.055)
			leg.append(foot)
			var start := m.verts.size()
			var thigh := 0.149 if fz > 0 else 0.165
			K.sweep(m, leg, [thigh, thigh, 0.139, 0.121, 0.112, 0.109, 0.11, 0.12, 0.123], grey, grey.lightened(0.05), 14)
			for i in range(start, m.verts.size()):
				if m.verts[i].y < foot.y:
					m.verts[i].y = foot.y + (m.verts[i].y - foot.y) / 3.0
					m.normals[i] = (m.normals[i] * Vector3(1, 3, 1)).normalized()
			for j in 3:
				var turn := Basis(Vector3.UP, sx * 0.17 + (j - 1) * 0.58)
				var nail := foot + turn * Vector3(0, -0.002, 0.109)
				K.blob(m, nail, Vector3(0.033, 0.029, 0.019), Color("#ede6df"), Color("#d3c5c2"), turn, 6, 10)
	var h := k.part("head")
	var neck := c + Vector3(0, 0.13, 0.356)
	k.pivot("head", neck)
	var hc := neck + Vector3(0, 0.159, 0.199)
	var hr := 0.362
	var head_r := Vector3(hr, hr * 0.92, hr * 0.94)
	K.blob(h, hc, head_r, grey, grey.lightened(0.08), Basis.IDENTITY, K.FINE_RINGS, K.FINE_SEGS)
	K.forelock(h, hc, head_r, grey, 0.93)
	K.face(h, hc, hr, {"head_r": head_r, "iris": Color("#3a2a2a"), "eye": 0.2, "eye_y": 0.2, "eye_x": 0.45, "smile": false})
	# Big flappy ears, pink inside.
	for sx: float in [-1.0, 1.0]:
		var b := K.frame(Vector3(sx * 0.15, 1, 0), Vector3(sx * 0.6, 0, 1))
		var at := hc + Vector3(sx * hr * 1.15, hr * 0.05, -hr * 0.3)
		var start := h.verts.size()
		K.ear_long(h, at - Vector3.UP * 0.34, b.y, b.z, 0.62, 0.263, grey, Color("#d8aec0"))
		# Broad upper edge narrowing to the soft lobe below.
		for i in range(start, h.verts.size()):
			var t := smoothstep(-0.28, 0.13, h.verts[i].y - at.y)
			h.verts[i].x -= sx * 0.087 * (1 - t)
			h.normals[i] = (h.normals[i] - Vector3.UP * sx * h.normals[i].x * 0.26).normalized()
	# The trunk, curled up at the end.
	var base := hc + Vector3(0, -hr * 0.2, hr * 0.8)
	var trunk := K.smooth([base, base + Vector3(0, -0.12, 0.08), base + Vector3(0, -0.28, 0.1), base + Vector3(0, -0.36, 0.18), base + Vector3(0, -0.3, 0.26)], 3)
	var first := h.verts.size()
	K.sweep(h, trunk, K.taper(trunk.size(), 0.1, 0.055), grey, grey.lightened(0.1), 16)
	for i in range(first, h.verts.size()):
		var p := h.verts[i] - base
		var crease := maxf(0.0, cos(p.y * 64)) * smoothstep(0.0, 0.07, -p.y) * (1.0 - smoothstep(0.29, 0.39, -p.y))
		h.colors[i] = h.colors[i].darkened(0.2 * crease)
		h.verts[i] -= h.normals[i] * (0.006 * crease)
	for j in 3:
		var fold := []
		for step in 11:
			var x := 0.074 * (step - 5)
			fold.append(K.on_blob(hc, head_r, Vector3(x, 0.51 + 0.151 * j - 0.76 * x * x, 1))[0])
		K.chain(h, fold, 0.0045, 0.0045, grey.darkened(0.19), K.NONE, 5)
	for sx: float in [-1.0, 1.0]:
		K.ball(h, trunk[-1] + Vector3(sx * 0.018, 0.034, 0.038), 0.012, grey.darkened(0.45), 4, 7)
	var ta := c + Vector3(0, 0.115, -0.406)
	k.pivot("tail", ta)
	K.limb(k.part("tail"), ta, ta + Vector3(0.02, -0.22, -0.08), 0.022, 0.016, grey, 6)
	K.blob(k.part("tail"), ta + Vector3(0.02, -0.25, -0.09), Vector3(0.03, 0.045, 0.03), Color("#4a4652"))


static func shisa(k: CritterKit) -> void:
	_shisa(k, Vector3(-0.42, 0, 0), true)
	_shisa(k, Vector3(0.42, 0, 0), false)


## One of the pair of lion-dogs, sitting up at `at`: one with its mouth open, one closed.
static func _shisa(k: CritterKit, at: Vector3, open: bool) -> void:
	var body_col := Color("#e8823a")
	var mane := Color("#c8402a")
	var gold := Color("#f8c84a")
	var m := k.part("body")
	var c := at + Vector3(0, 0.3, -0.02)
	K.blob(m, c, Vector3(0.17, 0.25, 0.17), body_col, body_col.lightened(0.1), Basis(Vector3.RIGHT, -0.15), 8, 12)
	for sx: float in [-1.0, 1.0]:
		K.leg(m, at + Vector3(sx * 0.08, 0.32, 0.1), at + Vector3(sx * 0.09, 0, 0.17), 0.05, body_col, body_col.lightened(0.1))
		K.blob(m, at + Vector3(sx * 0.15, 0.12, -0.06), Vector3(0.08, 0.12, 0.15), body_col)
		K.blob(m, at + Vector3(sx * 0.17, 0.03, 0.06), Vector3(0.05, 0.03, 0.07), body_col.lightened(0.1))
	K.ball(m, at + Vector3(0, 0.45, 0.15), 0.04, gold, 5, 9)
	# A curly flame tail up the back.
	var t0 := at + Vector3(0, 0.1, -0.17)
	var tail := K.smooth([t0, t0 + Vector3(0, 0.12, -0.1), t0 + Vector3(0, 0.32, -0.08), t0 + Vector3(0, 0.42, 0.0), t0 + Vector3(0, 0.36, 0.05)], 3)
	K.sweep(m, tail, K.swell(tail.size(), 0.03, 0.06, 0.03, 0.6), mane, K.NONE, 10)
	# A big head ringed with a curly mane.
	var h := k.part("head")
	var hc := at + Vector3(0, 0.66, 0.05)
	var hr := 0.2
	var head_r := Vector3(hr, hr * 0.92, hr * 0.9)
	for i in 10:
		var a := TAU * i / 10.0
		var out := Vector3(cos(a), sin(a), 0)
		var center := hc + out * hr * 0.99 - Vector3.BACK * hr * 0.28
		K.blob(h, center, Vector3(0.075, 0.077, 0.09), mane, Color("#9c2820"), Basis.IDENTITY, 6, 10)
		var curl := []
		for j in 12:
			var u := j / 11.0
			var phi := a + u * TAU * 1.12
			curl.append(center + Vector3(cos(phi), sin(phi), 0) * (0.064 - 0.061 * u) + Vector3.BACK * (0.054 + u * 0.041))
		K.chain(h, curl, 0.018, 0.008, Color("#f77b31"), K.NONE, 6)
	K.blob(h, hc, head_r, body_col)
	for sx: float in [-1.0, 1.0]:
		K.blob(h, hc + Vector3(sx * hr * 0.4, hr * 0.45, hr * 0.74), Vector3(hr * 0.22, hr * 0.08, hr * 0.1), mane, mane, Basis(Vector3.BACK, -sx * 0.3), 4, 8)
	var mc := hc + Vector3(0, -hr * 0.3, hr * 0.72)
	var mr := Vector3(hr * 0.5, hr * 0.32, hr * 0.3)
	K.blob(h, mc, mr, Color("#ffcb73"))
	K.whiskers(h, mc, mr, 0.119, Color("#ffd986"))
	K.nose(h, mc + Vector3(0, mr.y * 0.45, K.front(mr, 0, mr.y * 0.45)), hr * 0.12, mane.darkened(0.3))
	if open:
		var mouth := mc + Vector3(0, -mr.y * 0.95, mr.z * 0.35)
		K.blob(h, mouth, Vector3(hr * 0.3, hr * 0.15, hr * 0.15), Color("#8a2a2a"))
		K.blob(h, mouth + Vector3(0, -hr * 0.04, hr * 0.06), Vector3(hr * 0.16, hr * 0.06, hr * 0.1), Color("#f07a8a"))
		for sx: float in [-1.0, 1.0]:
			K.cone(h, mouth + Vector3(sx * hr * 0.18, hr * 0.1, hr * 0.08), mouth + Vector3(sx * hr * 0.18, -hr * 0.02, hr * 0.1), hr * 0.05, Color("#fffaf0"), 6)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.3, "eye_x": 0.42, "eye_y": 0.2, "iris": Color("#2a1a12"), "smile": not open,
		"mouth_c": mc, "mouth_r": mr, "smile_w": 0.4})


## Each plate has a raised central keel, a dark root and a tapered ivory edge.
static func _scale(m: MeshKit, p: Vector3, fb: Basis, size: float, shade: Color) -> void:
	var center := p + fb.y * size * 0.16 - fb.z * size * 0.38
	var span := K.blob(m, center, Vector3(0.81, 0.261, 1.16) * size, shade, shade, fb, 4, 8)
	for i in range(span.x, span.y):
		var v := fb.transposed() * (m.verts[i] - center) / size
		v.x *= 0.87 + v.z * 0.33
		v.y -= 0.21 * v.z + 0.16 * absf(v.x)
		m.verts[i] = center + fb * v * size
		m.normals[i] = (m.normals[i] + fb.z * 0.21 + fb.x * v.x * 0.29).normalized()
		m.colors[i] = shade.darkened(0.32 * smoothstep(-0.17, 1, v.z)).lightened(0.26 * smoothstep(0.66, 1, -v.z))


static func pangolin(k: CritterKit) -> void:
	var scale_a := Color("#c8904e")
	var scale_b := Color("#e6b870")
	var base := Color("#7a5232")
	var skin := Color("#e8c8a8")
	var m := k.part("body")
	var c := Vector3(0, 0.24, 0)
	var r := Vector3(0.2, 0.19, 0.3)
	K.blob(m, c, r, base, skin, Basis.IDENTITY, 10, 16)
	# Overlapping scales in rows, like a pine cone.
	for row in 7:
		var z := lerpf(0.79, -0.79, row / 6.0)
		for j in 9:
			var a := lerpf(-1.45, 1.45, j / 8.0) + (0.18 if row % 2 == 1 else 0.0)
			var dir := Vector3(sin(a) * sqrt(1 - z * z), cos(a) * sqrt(1 - z * z), z)
			var hit := K.on_blob(c, r, dir * r)
			var n: Vector3 = hit[1]
			var fb := K.frame(n, Vector3.BACK)
			var s := 0.085 - absf(z) * 0.026
			var shade := scale_a.lerp(scale_b, 0.39 * K.hash01(row * 9 + j))
			_scale(m, hit[0], fb, s, shade)
	for sx: float in [-1.0, 1.0]:
		for fz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * 0.15, 0.0, fz * 0.17)
			K.leg(m, Vector3(sx * 0.13, 0.16, fz * 0.15), foot, 0.045, skin.darkened(0.1), skin.darkened(0.15))
			if fz > 0:
				for i in 3:
					K.cone(m, foot + Vector3((i - 1) * 0.022, 0.02, 0.06), foot + Vector3((i - 1) * 0.026, 0.005, 0.1), 0.01, Color("#5a4636"), 5)
	# A long scaly tail down to the ground.
	var t := k.part("tail")
	var t0 := c + Vector3(0, -0.02, -r.z * 0.85)
	k.pivot("tail", t0)
	var tail := K.smooth([t0, t0 + Vector3(0, -0.08, -0.18), t0 + Vector3(0.03, -0.16, -0.36), t0 + Vector3(0.06, -0.2, -0.52)], 3)
	var radii := K.taper(tail.size(), 0.13, 0.04)
	K.sweep(t, tail, radii, base, K.NONE, 12)
	for i in range(1, tail.size() - 1):
		var p: Vector3 = tail[i]
		var rr: float = radii[i]
		var axis: Vector3 = (tail[i - 1] - tail[i + 1]).normalized()
		for side in [-1.0, 0.0, 1.0]:
			var n := (Vector3.UP.rotated(axis, side * 0.87))
			_scale(t, p + n * rr, K.frame(n, axis), rr * 0.97, scale_a)
	# A small pointy head peeking out at the front.
	var h := k.part("head")
	var hc := c + Vector3(0, -0.03, r.z + 0.04)
	k.pivot("head", hc + Vector3(0, 0, -0.06))
	var hr := 0.09
	var head_r := Vector3(hr, hr * 0.85, hr * 1.25)
	K.blob(h, hc, head_r, skin)
	K.limb(h, hc + Vector3(0, -0.01, hr * 0.8), hc + Vector3(0, -0.03, hr * 1.7), hr * 0.42, hr * 0.22, skin, 8)
	K.ball(h, hc + Vector3(0, -0.03, hr * 1.72), hr * 0.2, Color("#c87a7a"), 4, 8)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.3, "eye_x": 0.5, "eye_y": 0.3, "iris": Color("#2a1a12"), "mouth_y": -0.45, "smile_w": 0.3})


static func qilin(k: CritterKit) -> void:
	var jade := Color("#5ac89a")
	var gold := Color("#ffd04a")
	var flame := Color("#ff8a3a")
	var q := Hoofed.build(k, {"len": 1.04, "tall": 0.46, "wide": 0.38, "leg": 0.45, "leg_r": 0.054, "hoof": K.glow(gold, 0.6),
		"head": 0.212, "snout": 0.103, "neck": 0.31, "neck_r": 0.11, "col": jade, "belly": Color("#f8e8b0"),
		"muzzle": Color("#f8e8b0"), "nose": Color("#2a3a30"), "face": {"iris": Color("#c88a1a")}})
	var m := k.part("body")
	# Scalloped jade scales, highlighted along their rear edges.
	for side: float in [-1.0, 1.0]:
		for row in 3:
			for i in 6:
				var z := -0.355 + 0.119*i + (row%2)*0.059
				var hit := Hoofed.flank(q, side, z, 1.04 - row*0.433)
				_scale(m, hit.origin, hit.basis, 0.078, jade.lerp(gold, 0.19 * row))
		K.paint(m, q.body_rng, q.c, q.r, Vector3(side, -0.15, 0), 0.66, Color("#48ab83"))
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, q.head_r, Vector3(sx * 0.48, 0.48, 0.82), 0.02, gold, Basis.IDENTITY, 0.37, 2.01)
		K.vane(h, hc + Vector3(sx * 0.15, -0.073, 0.071), Vector3(sx * 0.089, -0.067, -0.124), Vector3.BACK, 0.065, 0.037, jade, gold)
		K.antler(h, hc + Vector3(sx * hr * 0.35, hr * 0.75, -hr * 0.2), sx, 0.24, K.glow(gold, 0.3), 2)
	K.ears(h, "point", hc + Vector3(hr * 0.7, hr * 0.45, -hr * 0.3), hr * 0.4, jade, Color("#f8c8a0"), 1.0)
	# Whiskers flowing back from the muzzle.
	var tip: Vector3 = q.nose
	for sx: float in [-1.0, 1.0]:
		var pts := K.smooth([tip + Vector3(sx * 0.05, -0.03, -0.03), tip + Vector3(sx * 0.16, -0.06, -0.08), tip + Vector3(sx * 0.26, -0.02, -0.2)], 3)
		K.sweep(h, pts, K.taper(pts.size(), 0.009, 0.005), K.glow(gold, 0.5), K.NONE, 5)
	# A flame mane along the neck and a flame tail.
	for i in 5:
		var p: Vector3 = q.crest[5-i]
		var pts := K.smooth([p, p + Vector3(0, 0.06, -0.06), p + Vector3(0, 0.12, -0.16)], 3)
		K.sweep(m, pts, K.swell(pts.size(), 0.044, 0.058, 0.012, 0.35), K.glow(flame if i % 2 == 0 else gold, 0.45), K.glow(gold, 0.7), 8)
	var ta: Vector3 = q.tail
	K.fluffy(k.part("tail"), [ta, ta + Vector3(0, 0.1, -0.12), ta + Vector3(0, 0.05, -0.3), ta + Vector3(0, 0.15, -0.42)], 0.07, K.glow(flame, 0.45), K.glow(gold, 0.7))
	# Little clouds round the hooves.
	for fx: float in [-1.0, 1.0]:
		for front in [false, true]:
			var f := Hoofed.foot(q, fx, front) + Vector3.UP * 0.039
			for i in 3:
				var a := TAU * i / 3.0 + fx
				K.ball(m, f + Vector3(cos(a) * 0.065, 0.0, sin(a) * 0.065), 0.035, K.glow(Color("#ffffff"), 0.3), 4, 7)
