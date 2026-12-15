class_name CrittersJungle
extends RefCounted
## Jungle Forest's critters, #69 to #79.

const K := preload("res://world/critters/critter_kit.gd")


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
	var black := Color("#25222c")
	var yellow := Color("#ffe45a")
	var b := k.bird({"r": 0.24, "leg": 0.1, "col": black, "belly": black, "upright": 0.6, "head": 0.17, "beak": "none",
		"tail": 0.24, "tail_col": black, "leg_col": Color("#5a7ad0"), "leg_r": 0.016, "face": {"iris": Color("#1a1418"), "eye": 0.28}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	K.paint(h, b.head_rng, hc, b.head_r, Vector3(0, -0.55, 0.8), 0.75, yellow)
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, 0.45, 1), 0.45, yellow, b.tilt)
	# The big rainbow beak: green at the root, orange, then a red tip.
	var b0 := hc + Vector3(0, -hr * 0.05, hr * 0.7)
	var beak := K.smooth([b0, b0 + Vector3(0, 0.0, 0.12), b0 + Vector3(0, -0.035, 0.24), b0 + Vector3(0, -0.09, 0.31)], 3)
	K.sweep(h, beak, K.swell(beak.size(), 0.07, 0.078, 0.02, 0.25), Color("#ffa22a"), Color("#ff3a2a"), 12)
	K.ball(h, b0 + Vector3(0, 0.0, 0.03), 0.074, Color("#7ad83a"), 6, 12)


static func tree_frog(k: CritterKit) -> void:
	var col := Color("#5ed84a")
	var toe := Color("#ff8a2a")
	var rb := k.round_body({"r": Vector3(0.3, 0.22, 0.32), "col": col, "belly": Color("#f4f6d8"), "feet": false, "show_face": false, "lift": 0.03})
	var m := k.part("body")
	var c: Vector3 = rb.c
	var r: Vector3 = rb.r
	for sx: float in [-1.0, 1.0]:
		K.paint(m, rb.body_rng, c, r, Vector3(sx, -0.1, -0.05), 0.75, Color("#3a7ae8"))
		K.stripes(m, rb.body_rng, c, r, Vector3.BACK, 5, 0.35, Color("#ffe04a"), Basis.IDENTITY, Vector3(sx, -0.1, -0.05), 0.6)
	# Big red eyes on top.
	for sx: float in [-1.0, 1.0]:
		var e := c + Vector3(sx * 0.14, r.y * 0.82, r.z * 0.42)
		K.ball(m, e, 0.1, col, 6, 10)
		K.eye(m, e + Vector3(sx * 0.01, 0.025, 0.045), Vector3(sx * 0.4, 0.2, 1), 0.082, Color("#e8242a"))
	K.smile(m, c, r, r.y * 0.05, 0.2, 0.03, 0.014)
	K.blush(m, c + Vector3(0.2, 0.0, K.front(r, 0.2, 0.0) - 0.015), 0.045)
	# Legs with sticky orange toes.
	for sx: float in [-1.0, 1.0]:
		K.blob(m, c + Vector3(sx * r.x * 0.82, -r.y * 0.35, -r.z * 0.3), Vector3(0.1, 0.11, 0.18), col)
		var back := Vector3(sx * r.x * 0.9, 0.025, r.z * 0.05)
		K.blob(m, back, Vector3(0.07, 0.025, 0.12), col.darkened(0.05))
		var front := Vector3(sx * r.x * 0.58, 0.02, r.z * 0.8)
		K.limb(m, c + Vector3(sx * r.x * 0.5, -r.y * 0.3, r.z * 0.5), front + Vector3(0, 0.01, -0.03), 0.035, 0.03, col)
		for foot: Vector3 in [front, back + Vector3(0, 0, 0.1)]:
			for i in 3:
				var a := (i - 1) * 0.6
				var pad := foot + Vector3(sin(a) * 0.055 + sx * 0.01, 0.012, cos(a) * 0.05)
				K.limb(m, foot + Vector3(0, 0.01, -0.02), pad, 0.012, 0.009, toe, 5)
				K.ball(m, pad, 0.02, toe, 4, 8)


static func sloth(k: CritterKit) -> void:
	var fur := Color("#a89070")
	var cream := Color("#efe2c8")
	var dark := Color("#4a3628")
	var m := k.part("body")
	var branch := K.smooth([Vector3(-0.62, 0.98, -0.02), Vector3(0.0, 1.0, 0.0), Vector3(0.62, 0.96, 0.03)], 3)
	K.sweep(m, branch, K.taper(branch.size(), 0.05, 0.045), Color("#8a5a3a"), K.NONE, 10)
	for i in 3:
		K.blob(m, Vector3(-0.5 + i * 0.45, 1.05, 0.04 - i * 0.03), Vector3(0.06, 0.012, 0.11), Color("#5ab84a"), K.NONE, Basis(Vector3.UP, i * 0.9 + 0.4), 4, 8)
	var c := Vector3(0, 0.45, 0)
	var r := Vector3(0.22, 0.27, 0.2)
	var rng := K.blob(m, c, r, fur, fur.lightened(0.1), Basis.IDENTITY, 10, 16)
	K.paint(m, rng, c, r, Vector3(0, 0, 1), 0.6, fur.lightened(0.14))
	# Hanging on with all four, long hooky claws over the branch.
	for sx: float in [-1.0, 1.0]:
		var hand := Vector3(sx * 0.2, 0.98, 0.0)
		K.limb(m, c + Vector3(sx * 0.16, 0.16, 0.02), hand + Vector3(0, -0.05, 0.02), 0.06, 0.05, fur, 9)
		var foot := Vector3(sx * 0.46, 0.97, 0.0)
		K.limb(m, c + Vector3(sx * 0.14, -0.15, 0.04), foot + Vector3(0, -0.06, 0.03), 0.065, 0.05, fur, 9)
		for grip: Vector3 in [hand, foot]:
			for i in 3:
				var cx := grip + Vector3((i - 1) * 0.026, 0, 0)
				var claw := K.smooth([cx + Vector3(0, -0.04, 0.045), cx + Vector3(0, 0.035, 0.055), cx + Vector3(0, 0.065, 0.0), cx + Vector3(0, 0.035, -0.05)], 2)
				K.sweep(m, claw, K.taper(claw.size(), 0.012, 0.006), Color("#e8dcc8"), K.NONE, 6)
	# A round head with the famous smiling mask.
	k.pivot("head", c + Vector3(0, 0.2, 0.05))
	var h := k.part("head")
	var hc := c + Vector3(0, 0.25, 0.12)
	var hr := 0.17
	var head_r := Vector3(hr, hr * 0.9, hr * 0.85)
	var hrng := K.blob(h, hc, head_r, fur)
	K.paint(h, hrng, hc, head_r, Vector3(0, -0.05, 1), 0.85, cream)
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, head_r, Vector3(sx * 0.55, 0.12, 0.8), hr * 0.22, dark, Basis.IDENTITY, 0.25, 1.8)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.2, "eye_x": 0.38, "eye_y": 0.12, "iris": Color("#2a1a12"), "smile_w": 0.45, "mouth_y": -0.34})
	K.nose(h, hc + Vector3(0, -hr * 0.12, K.front(head_r, 0, -hr * 0.12)), hr * 0.12, dark)


static func spider_monkey(k: CritterKit) -> void:
	var fur := Color("#5a3c2c")
	var tan := Color("#e0b88a")
	var u := k.upright({"r": Vector3(0.15, 0.2, 0.13), "col": fur, "belly": tan, "leg": 0.36, "leg_r": 0.04, "head": 0.16,
		"arms": false, "face_col": tan, "face": {"iris": Color("#3a2416"), "eye": 0.25, "smile_w": 0.4}})
	var m := k.part("body")
	var c: Vector3 = u.c
	# One long arm waving, the other hanging down to the knee.
	var sh_r := c + Vector3(0.12, 0.12, 0.0)
	var elbow := c + Vector3(0.32, 0.3, 0.04)
	var hand_r := c + Vector3(0.36, 0.58, 0.06)
	K.limb(m, sh_r, elbow, 0.035, 0.032, fur, 8)
	K.limb(m, elbow, hand_r, 0.032, 0.03, fur, 8)
	K.ball(m, hand_r, 0.042, fur.darkened(0.2), 4, 8)
	var hand_l := c + Vector3(-0.24, -0.32, 0.08)
	K.limb(m, c + Vector3(-0.12, 0.12, 0.0), hand_l, 0.035, 0.03, fur, 8)
	K.ball(m, hand_l, 0.042, fur.darkened(0.2), 4, 8)
	var h := k.part("head")
	var hc: Vector3 = u.head
	var hr: float = u.hr
	K.ears(h, "round", hc + Vector3(hr * 0.88, hr * 0.12, -hr * 0.1), hr * 0.24, fur, tan, 0.0)
	# A long tail that curls up behind like a question mark.
	var t0 := c + Vector3(0, -0.12, -0.11)
	var tail := K.smooth([t0, t0 + Vector3(0, -0.06, -0.2), t0 + Vector3(0.04, 0.18, -0.4), t0 + Vector3(0.08, 0.55, -0.36), t0 + Vector3(0.1, 0.7, -0.2), t0 + Vector3(0.1, 0.6, -0.1)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.032, 0.022), fur, K.NONE, 8)


static func jaguar(k: CritterKit) -> void:
	var gold := Color("#e8a64a")
	var spot := Color("#3a2a22")
	var q := k.quad({"len": 1.0, "tall": 0.4, "wide": 0.38, "leg": 0.24, "leg_r": 0.075, "head": 0.27, "snout": 0.07, "neck": 0.05,
		"col": gold, "belly": Color("#f8ecd4"), "muzzle": Color("#f8ecd4"), "nose": Color("#c87a6a"), "face": {"iris": Color("#c8a03a")}})
	K.rosettes(k.part("body"), q.c, q.r, 18, 0.05, spot, gold)
	var h := k.part("head")
	K.spots(h, q.head, q.head_r, 17, 0.026, spot, 2.0, 0.25, 0.85)
	K.ears(h, "round", q.head + Vector3(q.hr * 0.62, q.hr * 0.62, -q.hr * 0.25), q.hr * 0.34, gold, Color("#cd8262"), 0.3)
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
		K.paint(h, b.head_rng, hc, b.head_r, Vector3(sx * 0.75, 0.0, 0.65), 0.42, Color("#fbf6f0"))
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
	var q := k.quad({"len": 0.85, "tall": 0.42, "wide": 0.32, "leg": 0.55, "leg_r": 0.06, "hooves": true, "hoof": Color("#3a2a24"),
		"head": 0.21, "snout": 0.17, "neck": 0.3, "neck_r": 0.1, "col": choc, "belly": choc.lightened(0.08), "leg_col": white,
		"head_col": Color("#7a5a48"), "head_under": Color("#e8dccc"), "muzzle": Color("#e8dccc"), "nose": Color("#2a1e1c"),
		"face": {"iris": Color("#2a1812")}})
	var m := k.part("body")
	# Zebra stripes on the rump and the tops of the legs.
	K.stripes(m, q.body_rng, q.c, q.r, Vector3.UP, 5, 0.4, white, Basis.IDENTITY, Vector3(0, -0.2, -1), 0.9)
	var W: float = q.W
	var L: float = q.L
	var cy: float = q.cy
	var H: float = q.H
	for fx: float in [-1.0, 1.0]:
		for fz: float in [-1.0, 1.0]:
			var hip := Vector3(fx * W * 0.28, cy - H * 0.1, fz * L * 0.3)
			var foot := Vector3(fx * W * 0.3, 0.0, fz * L * 0.31 + (0.02 if fz > 0 else 0.0))
			for i in (3 if fz < 0 else 2):
				var t := 0.12 + i * 0.13
				var p := hip.lerp(foot, t)
				K.blob(m, p, Vector3(0.062, 0.016, 0.062) * lerpf(1.0, 0.75, t), choc, choc, Basis.IDENTITY, 3, 10)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "long", hc + Vector3(hr * 0.6, hr * 0.5, -hr * 0.3), hr * 0.8, Color("#7a5a48"), Color("#e8b8b0"), 1.1)
	for sx: float in [-1.0, 1.0]:
		K.horn(h, hc + Vector3(sx * hr * 0.3, hr * 0.78, -hr * 0.2), Vector3(sx * 0.1, 1.0, -0.3), hr * 0.38, hr * 0.08, choc)


static func elephant_calf(k: CritterKit) -> void:
	var grey := Color("#a4a6ba")
	var q := k.quad({"len": 0.8, "tall": 0.6, "wide": 0.56, "leg": 0.28, "leg_r": 0.11, "head": 0.34, "snout": 0.0, "neck": 0.0,
		"col": grey, "belly": grey.lightened(0.08), "paw": grey.lightened(0.05),
		"face": {"iris": Color("#3a2a2a"), "eye": 0.2, "eye_y": 0.2, "eye_x": 0.45, "smile": false}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	# Big flappy ears, pink inside.
	for sx: float in [-1.0, 1.0]:
		var b := K.frame(Vector3(sx * 0.15, 1, 0), Vector3(sx * 0.6, 0, 1))
		var at := hc + Vector3(sx * hr * 1.15, hr * 0.05, -hr * 0.3)
		K.ear_round(h, at, b.z, 0.246, grey, Color("#edb1c1"))
	# The trunk, curled up at the end.
	var base := hc + Vector3(0, -hr * 0.2, hr * 0.8)
	var trunk := K.smooth([base, base + Vector3(0, -0.12, 0.08), base + Vector3(0, -0.28, 0.1), base + Vector3(0, -0.36, 0.18), base + Vector3(0, -0.3, 0.26)], 3)
	K.sweep(h, trunk, K.taper(trunk.size(), 0.1, 0.055), grey, grey.lightened(0.1), 16)
	for sx: float in [-1.0, 1.0]:
		K.ball(h, trunk[-1] + Vector3(sx * 0.018, 0.034, 0.038), 0.012, grey.darkened(0.45), 4, 7)
	var m := k.part("body")
	var W: float = q.W
	var L: float = q.L
	for fx: float in [-1.0, 1.0]:
		for fz: float in [-1.0, 1.0]:
			var foot := Vector3(fx * W * 0.3, 0.0, fz * L * 0.31 + (0.02 if fz > 0 else 0.0))
			for i in 3:
				K.ball(m, foot + Vector3((i - 1) * 0.062, 0.049, 0.173 - 0.012 * absi(i - 1)), 0.029, Color("#f2eee4"), 4, 7)
	var ta: Vector3 = q.tail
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
		K.ball(h, hc + Vector3(cos(a) * hr * 1.0, sin(a) * hr * 0.95, -hr * 0.3), hr * 0.36, mane, 4, 8)
	K.blob(h, hc, head_r, body_col)
	for sx: float in [-1.0, 1.0]:
		K.blob(h, hc + Vector3(sx * hr * 0.4, hr * 0.45, hr * 0.74), Vector3(hr * 0.22, hr * 0.08, hr * 0.1), mane, mane, Basis(Vector3.BACK, -sx * 0.3), 4, 8)
	var mc := hc + Vector3(0, -hr * 0.3, hr * 0.72)
	var mr := Vector3(hr * 0.5, hr * 0.32, hr * 0.3)
	K.blob(h, mc, mr, body_col.lightened(0.15))
	K.nose(h, mc + Vector3(0, mr.y * 0.45, K.front(mr, 0, mr.y * 0.45)), hr * 0.12, mane.darkened(0.3))
	if open:
		var mouth := mc + Vector3(0, -mr.y * 0.95, mr.z * 0.35)
		K.blob(h, mouth, Vector3(hr * 0.3, hr * 0.15, hr * 0.15), Color("#8a2a2a"))
		K.blob(h, mouth + Vector3(0, -hr * 0.04, hr * 0.06), Vector3(hr * 0.16, hr * 0.06, hr * 0.1), Color("#f07a8a"))
		for sx: float in [-1.0, 1.0]:
			K.cone(h, mouth + Vector3(sx * hr * 0.18, hr * 0.1, hr * 0.08), mouth + Vector3(sx * hr * 0.18, -hr * 0.02, hr * 0.1), hr * 0.05, Color("#fffaf0"), 6)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.3, "eye_x": 0.42, "eye_y": 0.2, "iris": Color("#2a1a12"), "smile": not open,
		"mouth_c": mc, "mouth_r": mr, "smile_w": 0.4})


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
	for row in 6:
		var z := lerpf(0.75, -0.8, row / 5.0)
		for j in 7:
			var a := lerpf(-1.25, 1.25, j / 6.0) + (0.18 if row % 2 == 1 else 0.0)
			var hit := K.on_blob(c, r, Vector3(sin(a), cos(a), z))
			var n: Vector3 = hit[1]
			var fb := K.frame(n, Vector3.BACK)
			var s := 0.085
			K.blob(m, (hit[0] as Vector3) + n * 0.016 - fb.z * 0.02, Vector3(s, s * 0.28, s), scale_b if (row + j) % 2 == 0 else scale_a, base, fb * Basis(Vector3.RIGHT, 0.3), 3, 7)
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
	for i in range(0, tail.size() - 1, 2):
		var p: Vector3 = tail[i]
		var dir: Vector3 = (tail[i + 1] as Vector3) - p
		var fb := K.frame(Vector3.UP, dir)
		var rr: float = radii[i]
		K.blob(t, p + Vector3(0, rr * 0.85, 0), Vector3(rr * 0.95, rr * 0.3, rr * 0.8), scale_b, base, fb, 3, 7)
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
	var q := k.quad({"len": 0.85, "tall": 0.36, "wide": 0.32, "leg": 0.5, "leg_r": 0.055, "hooves": true, "hoof": K.glow(gold, 0.6),
		"head": 0.22, "snout": 0.16, "neck": 0.24, "neck_r": 0.09, "col": jade, "belly": Color("#f8e8b0"), "muzzle": Color("#f8e8b0"),
		"nose": Color("#2a3a30"), "face": {"iris": Color("#c88a1a")}})
	var m := k.part("body")
	K.spots(m, q.c, q.r, 18, 0.045, K.glow(gold, 0.25), 1.3, 0.1, 0.9)
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	for sx: float in [-1.0, 1.0]:
		K.antler(h, hc + Vector3(sx * hr * 0.35, hr * 0.75, -hr * 0.2), sx, 0.24, K.glow(gold, 0.3), 2)
	K.ears(h, "point", hc + Vector3(hr * 0.7, hr * 0.45, -hr * 0.3), hr * 0.4, jade, Color("#f8c8a0"), 1.0)
	# Whiskers flowing back from the muzzle.
	var tip: Vector3 = q.nose
	for sx: float in [-1.0, 1.0]:
		var pts := K.smooth([tip + Vector3(sx * 0.05, -0.03, -0.03), tip + Vector3(sx * 0.16, -0.06, -0.08), tip + Vector3(sx * 0.26, -0.02, -0.2)], 3)
		K.sweep(h, pts, K.taper(pts.size(), 0.009, 0.005), K.glow(gold, 0.5), K.NONE, 5)
	# A flame mane along the neck and a flame tail.
	var neck: Vector3 = q.neck
	var top := hc + Vector3(0, hr * 0.7, -hr * 0.45)
	var low := neck + Vector3(0, 0.08, -0.04)
	for i in 5:
		var p := top.lerp(low, i / 4.0)
		var pts := K.smooth([p, p + Vector3(0, 0.06, -0.06), p + Vector3(0, 0.12, -0.16)], 3)
		K.sweep(h, pts, K.swell(pts.size(), 0.03, 0.045, 0.012, 0.35), K.glow(flame if i % 2 == 0 else gold, 0.45), K.glow(gold, 0.7), 8)
	var ta: Vector3 = q.tail
	K.fluffy(k.part("tail"), [ta, ta + Vector3(0, 0.1, -0.12), ta + Vector3(0, 0.05, -0.3), ta + Vector3(0, 0.15, -0.42)], 0.07, K.glow(flame, 0.45), K.glow(gold, 0.7))
	# Little clouds round the hooves.
	var W: float = q.W
	var L: float = q.L
	for fx: float in [-1.0, 1.0]:
		for fz: float in [-1.0, 1.0]:
			var f := Vector3(fx * W * 0.3, 0.03, fz * L * 0.31)
			for i in 3:
				var a := TAU * i / 3.0 + fx
				K.ball(m, f + Vector3(cos(a) * 0.065, 0.0, sin(a) * 0.065), 0.035, K.glow(Color("#ffffff"), 0.3), 4, 7)
