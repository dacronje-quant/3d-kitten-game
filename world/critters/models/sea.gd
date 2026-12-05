class_name CrittersSea
extends RefCounted
## Whisker Sea's critters, #88 to #99.

const K := preload("res://world/critters/critter_kit.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"sea_otter": sea_otter(k)
		"puffin": puffin(k)
		"manta_ray": manta_ray(k)
		"whale_shark": whale_shark(k)
		"humpback_calf": humpback_calf(k)
		"flying_fish": flying_fish(k)
		"albatross": albatross(k)
		"nessie": nessie(k)
		"hippocampus": hippocampus(k)
		"selkie": selkie(k)
		"baby_kraken": baby_kraken(k)
		"zaratan": zaratan(k)
		_: return false
	return true


static func sea_otter(k: CritterKit) -> void:
	var brown := Color("#7a5236")
	var pale := Color("#ead8c0")
	var m := k.part("body")
	# Floating on her back, tummy up, holding a shell.
	var c := Vector3(0, 0.15, -0.05)
	var r := Vector3(0.2, 0.14, 0.4)
	K.blob(m, c, r, brown.darkened(0.1), brown.lightened(0.12), Basis.IDENTITY, 10, 16)
	K.blob(m, c + Vector3(0, 0.06, 0.02), Vector3(0.15, 0.1, 0.3), brown.lightened(0.15))
	for sx: float in [-1.0, 1.0]:
		K.blob(m, c + Vector3(sx * 0.09, 0.1, -0.4), Vector3(0.06, 0.03, 0.11), brown.darkened(0.15), brown.darkened(0.15), Basis(Vector3.RIGHT, 0.7), 5, 9)
		K.limb(m, c + Vector3(sx * 0.14, 0.08, 0.22), c + Vector3(sx * 0.07, 0.17, 0.16), 0.035, 0.03, brown, 8)
		K.ball(m, c + Vector3(sx * 0.06, 0.18, 0.16), 0.038, brown.darkened(0.1), 4, 8)
	var shell := c + Vector3(0, 0.2, 0.12)
	for i in 5:
		var a := (i - 2) * 0.32
		var d := Vector3(sin(a), cos(a), 0.15).normalized()
		K.blob(m, shell + d * 0.035, Vector3(0.022, 0.045, 0.01), Color("#f8a8b8"), Color("#ffd0d8"), K.frame(d, Vector3.BACK), 4, 7)
	var t := k.part("tail")
	k.pivot("tail", c + Vector3(0, 0, -r.z * 0.9))
	K.blob(t, c + Vector3(0, 0.02, -0.52), Vector3(0.08, 0.035, 0.16), brown.darkened(0.15))
	# A round pale face looking up at you.
	k.pivot("head", c + Vector3(0, 0.05, 0.32))
	var h := k.part("head")
	var hc := c + Vector3(0, 0.12, 0.44)
	var hr := 0.15
	var head_r := Vector3(hr, hr * 0.92, hr * 0.92)
	var rng := K.blob(h, hc, head_r, brown)
	K.paint(h, rng, hc, head_r, Vector3(0, 0.1, 1), 0.95, pale)
	K.ears(h, "round", hc + Vector3(hr * 0.75, hr * 0.55, -hr * 0.2), hr * 0.18, brown, brown.darkened(0.2), 0.0)
	var mc := hc + Vector3(0, -hr * 0.28, hr * 0.72)
	var mr := Vector3(hr * 0.45, hr * 0.3, hr * 0.3)
	K.blob(h, mc, mr, pale.lightened(0.2))
	K.nose(h, mc + Vector3(0, mr.y * 0.45, K.front(mr, 0, mr.y * 0.45)), hr * 0.14, Color("#2a1e1c"))
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var a := mc + Vector3(sx * mr.x * 0.6, -i * 0.012, mr.z * 0.5)
			K.limb(h, a, a + Vector3(sx * 0.1, (1 - i) * 0.015, -0.02), 0.003, 0.0025, Color("#fffaf0"), 4)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.24, "eye_x": 0.4, "iris": Color("#1a1210"), "mouth_c": mc, "mouth_r": mr, "smile_w": 0.32})


static func puffin(k: CritterKit) -> void:
	var black := Color("#24222c")
	var b := k.bird({"r": 0.2, "leg": 0.07, "col": black, "belly": Color("#fbfbfd"), "upright": 0.75, "head": 0.16, "beak": "none",
		"head_col": black, "head_under": black, "tail": 0.1, "tail_col": black, "leg_col": Color("#ff7a2a"), "leg_r": 0.022,
		"face": {"iris": Color("#1a1418"), "eye": 0.24}})
	K.paint(k.part("body"), b.body_rng, b.c, b.r, Vector3(0, -0.15, 1), 0.95, Color("#fbfbfd"), b.tilt, 0.15)
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	for sx: float in [-1.0, 1.0]:
		K.paint(h, b.head_rng, hc, b.head_r, Vector3(sx * 0.8, -0.15, 0.55), 0.55, Color("#eceef2"))
	# The stripy triangle beak, with three little fish.
	var b0 := hc + Vector3(0, -hr * 0.12, hr * 0.78)
	K.blob(h, b0, Vector3(hr * 0.26, hr * 0.5, hr * 0.2), Color("#7a8aa8"))
	K.blob(h, b0 + Vector3(0, -hr * 0.02, hr * 0.13), Vector3(hr * 0.24, hr * 0.46, hr * 0.06), Color("#ffd23a"))
	K.blob(h, b0 + Vector3(0, -hr * 0.06, hr * 0.32), Vector3(hr * 0.22, hr * 0.42, hr * 0.3), Color("#ff6a2a"), Color("#ff8a3a"), Basis(Vector3.RIGHT, 0.35), 8, 12)
	for i in 3:
		var p := b0 + Vector3(0.012 * (i - 1), -hr * (0.32 + i * 0.12), hr * (0.36 - i * 0.03))
		var d := 1.0 if i % 2 == 0 else -1.0
		K.blob(h, p, Vector3(0.075, 0.016, 0.02), Color("#c8d4e2"), Color("#eef2f8"), Basis(Vector3.BACK, d * 0.25), 5, 9)
		K.blob(h, p + Vector3(-d * 0.08, -d * 0.02, 0), Vector3(0.008, 0.025, 0.018), Color("#9aaabc"), K.NONE, Basis(Vector3.BACK, d * 0.25), 3, 6)
		K.bead(h, p + Vector3(d * 0.055, d * 0.018, 0.016), Vector3(0, 0, 1), 0.006)


static func manta_ray(k: CritterKit) -> void:
	var navy := Color("#2e3c5e")
	var white := Color("#f4f6fa")
	var m := k.part("body")
	var c := Vector3(0, 0.12, 0)
	var r := Vector3(0.36, 0.1, 0.34)
	K.blob(m, c, r, navy, white, Basis.IDENTITY, 10, 16)
	for sx: float in [-1.0, 1.0]:
		K.patch(m, c, r, Vector3(sx * 0.6, 0.75, 0.25), 0.07, white, Basis.IDENTITY, 0.2, 1.5)
		K.blob(m, c + Vector3(sx * 0.2, 0.0, r.z * 0.92), Vector3(0.035, 0.03, 0.1), navy, navy, Basis(Vector3.UP, -sx * 0.3), 5, 9)
	K.blob(m, c + Vector3(0, -0.02, r.z * 0.96), Vector3(0.13, 0.028, 0.03), Color("#1a2030"))
	K.face(m, c, 0.1, {"head_r": r, "eye": 0.45, "eye_x": 2.2, "eye_y": 0.55, "smile": false, "blush_x": 1.6, "iris": Color("#1a2030")})
	# Wide flat wings with pointed tips.
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := c + Vector3(sx * 0.25, 0.0, 0.0)
		k.pivot(wname, sh)
		var w := k.part(wname)
		var dir := Vector3(sx, 0.1, -0.2).normalized()
		K.blob(w, sh + dir * 0.25, Vector3(0.24, 0.32, 0.06), navy, navy, K.frame(dir, Vector3.UP), 6, 12)
		var tip := Vector3(sx, 0.22, -0.5).normalized()
		K.blob(w, sh + dir * 0.42 + tip * 0.2, Vector3(0.09, 0.24, 0.035), navy, navy, K.frame(tip, Vector3.UP), 5, 10)
	var t := k.part("tail")
	k.pivot("tail", c + Vector3(0, 0, -r.z))
	var tail := K.smooth([c + Vector3(0, 0, -r.z * 0.9), c + Vector3(0, 0.0, -0.6), c + Vector3(0.04, -0.02, -0.85)], 3)
	K.sweep(t, tail, K.taper(tail.size(), 0.03, 0.01), navy, K.NONE, 6)


static func whale_shark(k: CritterKit) -> void:
	var blue := Color("#4a6a8c")
	var f := k.fish({"r": Vector3(0.34, 0.26, 0.95), "col": blue, "belly": Color("#eef2f6"), "tail": 0.42, "fin_col": blue.darkened(0.1),
		"side_fin": 0.9, "face_r": 0.5, "face_y": 0.05, "face": {"eye": 0.24, "eye_x": 1.25, "smile": false, "iris": Color("#1a2030")}})
	var m := k.part("body")
	var c: Vector3 = f.c
	var r: Vector3 = f.r
	K.spots(m, c, r, 34, 0.028, Color("#f4f8ff"), 0.5, -0.15, 0.97)
	var mz := K.front(r, 0, -r.y * 0.28)
	K.blob(m, c + Vector3(0, -r.y * 0.28, mz - 0.03), Vector3(r.x * 0.6, 0.028, 0.05), Color("#2a3040"))
	# Little striped pilot fish swimming alongside.
	for i in 3:
		var p := c + Vector3(0.48 + i * 0.05, -0.12 + i * 0.12, 0.5 - i * 0.28)
		var prng := K.blob(m, p, Vector3(0.03, 0.035, 0.08), Color("#ffd23a"))
		K.stripes(m, prng, p, Vector3(0.03, 0.035, 0.08), Vector3.BACK, 3, 0.35, Color("#2a3040"))
		K.blob(m, p + Vector3(0, 0, -0.1), Vector3(0.008, 0.035, 0.025), Color("#ffd23a"))
		for sx: float in [-1.0, 1.0]:
			K.bead(m, p + Vector3(sx * 0.024, 0.01, 0.05), Vector3(sx, 0, 0.6), 0.008)


static func humpback_calf(k: CritterKit) -> void:
	var grey := Color("#4a5a74")
	var white := Color("#eef2f8")
	var m := k.part("body")
	var c := Vector3(0, 0.36, 0)
	var r := Vector3(0.36, 0.34, 0.95)
	var rng := K.blob(m, c, r, grey, white, Basis.IDENTITY, 12, 18)
	K.stripes(m, rng, c, r, Vector3.RIGHT, 7, 0.3, Color("#c4ccd8"), Basis.IDENTITY, Vector3.DOWN, 0.8)
	for i in 6:
		var d := Vector3((i % 3 - 1) * 0.22, 0.55 + (i / 3) * 0.12, 0.8 - (i / 3) * 0.12)
		var hit := K.on_blob(c, r, d)
		K.ball(m, hit[0], 0.035, grey.darkened(0.25), 4, 7)
	K.blob(m, c + Vector3(0, r.y * 0.92, -r.z * 0.45), Vector3(0.05, 0.06, 0.1), grey)
	# Long white flippers with bumpy front edges.
	for sx: float in [-1.0, 1.0]:
		var sh := c + Vector3(sx * 0.28, -0.12, 0.38)
		var dir := Vector3(sx, -0.3, -0.4).normalized()
		var fb := K.frame(dir, Vector3(0, 1, 0.3))
		K.blob(m, sh + dir * 0.4, Vector3(0.12, 0.42, 0.035), white, white.darkened(0.05), fb, 6, 12)
		for j in 3:
			K.ball(m, sh + dir * (0.18 + j * 0.2) + fb.x * -sx * 0.1, 0.028, white, 4, 7)
	K.face(m, c, 0.2, {"head_r": r, "eye": 0.22, "eye_x": 1.35, "eye_y": -0.3, "mouth_y": -0.85, "smile_w": 1.0, "blush_x": 1.0, "iris": Color("#1a1e28")})
	var t := k.part("tail")
	var t0 := c + Vector3(0, 0, -r.z * 0.8)
	k.pivot("tail", t0)
	var end := c + Vector3(0, 0.04, -r.z * 1.3)
	K.limb(t, t0, end, 0.17, 0.08, grey, 12)
	K.fin_tail(t, end + Vector3(0, 0, 0.04), 0.55, grey, false)


static func flying_fish(k: CritterKit) -> void:
	var blue := Color("#3a7ad8")
	var f := k.fish({"r": Vector3(0.1, 0.11, 0.32), "col": blue, "belly": Color("#e8f0f8"), "tail": 0.17, "side_fin": 0.0,
		"back_fin": false, "fin_col": blue.lightened(0.2), "face_r": 0.9, "face": {"eye": 0.38}})
	var c: Vector3 = f.c
	var glass := K.glow(Color("#a8d8ff"), 0.12)
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var at := c + Vector3(sx * 0.06, 0.03, 0.12)
		k.pivot(wname, at)
		var w := k.part(wname)
		var dir := Vector3(sx, 0.18, -0.4).normalized()
		K.bug_wing(w, at, dir, 0.44, 0.13, glass, Vector3(-sx * 0.15, 1, 0).normalized())
		for j in 3:
			var d2 := (dir + Vector3(0, 0, (j - 1) * 0.2)).normalized()
			K.limb(w, at + Vector3(0, 0.008, 0), at + d2 * 0.4 + Vector3(0, 0.008, 0), 0.004, 0.003, blue, 4)
		K.bug_wing(k.part("body"), c + Vector3(sx * 0.05, -0.04, -0.12), Vector3(sx, 0.05, -0.6).normalized(), 0.2, 0.07, glass, Vector3.UP)


static func albatross(k: CritterKit) -> void:
	var white := Color("#fbfbfd")
	var dark := Color("#3a3a46")
	var b := k.bird({"r": 0.26, "leg": 0.05, "col": white, "belly": white, "upright": 0.3, "head": 0.18, "beak_col": Color("#f4c8a0"),
		"beak_len": 0.22, "beak_r": 0.2, "wings": false, "tail": 0.14, "tail_col": dark, "leg_col": Color("#f0b0b8"), "leg_r": 0.02,
		"face": {"iris": Color("#1a1418")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	var tip: Vector3 = (b.beak as Vector3) + Vector3(0, -0.018, 0.22)
	K.cone(h, tip + Vector3(0, 0.012, -0.02), tip + Vector3(0, -0.03, 0.015), 0.016, Color("#e8a878"), 6)
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, b.head_r, Vector3(sx * 0.62, 0.42, 0.62), hr * 0.18, Color("#b8bcc8"), Basis.IDENTITY, 0.2, 1.6)
	var c: Vector3 = b.c
	var wa: Vector3 = b.wing_at
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh: Vector3 = c + b.tilt * Vector3(sx * wa.x, wa.y, wa.z)
		K.wing(k.part(wname), sh, sx, 1.25, 0.26, dark, dark.darkened(0.2), 1.0, 6, Basis(Vector3.BACK, sx * 0.14))


static func nessie(k: CritterKit) -> void:
	var green := Color("#5ab87a")
	var dark := Color("#3a8a5a")
	var m := k.part("body")
	# Three humps above the water, then a curly tail tip.
	for i in 3:
		var z0 := -0.15 - i * 0.42
		var s := 1.0 - i * 0.18
		var hump := K.smooth([Vector3(0, 0.05, z0), Vector3(0, 0.22 * s, z0 - 0.08), Vector3(0, 0.3 * s, z0 - 0.18), Vector3(0, 0.22 * s, z0 - 0.28), Vector3(0, 0.05, z0 - 0.36)], 3)
		K.sweep(m, hump, K.swell(hump.size(), 0.1 * s, 0.14 * s, 0.1 * s, 0.5), green, K.NONE, 12)
		var top: Vector3 = hump[hump.size() / 2]
		for sx: float in [-1.0, 1.0]:
			K.ball(m, top + Vector3(sx * 0.05 * s, 0.11 * s, -0.03), 0.028 * s, dark, 4, 7)
	k.pivot("tail", Vector3(0, 0.05, -1.4))
	var tail := K.smooth([Vector3(0, 0.05, -1.42), Vector3(0.04, 0.18, -1.5), Vector3(0.12, 0.26, -1.48), Vector3(0.16, 0.2, -1.4)], 3)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.07, 0.03), green, K.NONE, 10)
	for sx: float in [-1.0, 1.0]:
		K.blob(m, Vector3(sx * 0.24, 0.06, 0.12), Vector3(0.16, 0.03, 0.08), green.darkened(0.05), green.darkened(0.1), Basis(Vector3.UP, sx * 0.5), 5, 10)
	# The long neck rising up out of the loch.
	k.pivot("head", Vector3(0, 0.1, 0.15))
	var h := k.part("head")
	var neck := K.smooth([Vector3(0, 0.05, 0.12), Vector3(0, 0.4, 0.28), Vector3(0, 0.8, 0.3), Vector3(0, 1.05, 0.4), Vector3(0, 1.12, 0.52)], 4)
	K.sweep(h, neck, K.taper(neck.size(), 0.17, 0.09), green, K.NONE, 12)
	var hc := Vector3(0, 1.15, 0.6)
	var hr := 0.15
	var head_r := Vector3(hr, hr * 0.82, hr * 1.12)
	K.blob(h, hc, head_r, green, Color("#bfe8a8"))
	for sx: float in [-1.0, 1.0]:
		var stalk := hc + Vector3(sx * hr * 0.35, hr * 0.7, -hr * 0.3)
		K.limb(h, stalk, stalk + Vector3(sx * 0.02, 0.07, -0.01), 0.018, 0.016, green, 6)
		K.ball(h, stalk + Vector3(sx * 0.02, 0.08, -0.01), 0.026, dark, 4, 7)
		K.ball(h, hc + Vector3(sx * hr * 0.25, hr * 0.15, head_r.z * 0.97), 0.01, Color("#2a4a34"), 3, 6)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.3, "eye_x": 0.5, "eye_y": 0.25, "iris": Color("#3a2a1a"), "mouth_y": -0.3, "smile_w": 0.4})


static func hippocampus(k: CritterKit) -> void:
	var teal := Color("#3cc0a8")
	var pale := Color("#b8f0e0")
	var gold := Color("#ffd04a")
	var m := k.part("body")
	var c := Vector3(0, 0.55, 0.12)
	K.blob(m, c, Vector3(0.2, 0.22, 0.26), teal, pale, Basis(Vector3.RIGHT, 0.2), 10, 16)
	# Front legs that end in golden flipper-hooves.
	for sx: float in [-1.0, 1.0]:
		var knee := Vector3(sx * 0.1, 0.36, 0.32)
		K.limb(m, c + Vector3(sx * 0.1, -0.08, 0.12), knee, 0.05, 0.045, teal, 8)
		var foot := Vector3(sx * 0.11, 0.2, 0.46)
		K.limb(m, knee, foot, 0.045, 0.035, teal, 8)
		K.blob(m, foot + Vector3(0, -0.02, 0.05), Vector3(0.07, 0.02, 0.09), K.glow(gold, 0.3), gold.darkened(0.1), Basis(Vector3.RIGHT, 0.3), 5, 9)
	# A long fish tail with stripes and a golden tail fin.
	var t := k.part("tail")
	k.pivot("tail", c + Vector3(0, -0.05, -0.12))
	var tail := K.smooth([c + Vector3(0, -0.05, -0.12), Vector3(0, 0.32, -0.35), Vector3(0, 0.15, -0.68), Vector3(0, 0.22, -0.98), Vector3(0, 0.42, -1.12)], 4)
	K.sweep(t, tail, K.taper(tail.size(), 0.18, 0.05), teal, K.NONE, 12, Color("#2aa890"), 3)
	K.fin_tail(t, tail[-1], 0.3, K.glow(gold, 0.25))
	# The horse head on an arched neck, with a fin for a mane.
	var neck0 := c + Vector3(0, 0.12, 0.15)
	k.pivot("head", neck0)
	var h := k.part("head")
	var hc := c + Vector3(0, 0.48, 0.3)
	var hr := 0.17
	var head_r := Vector3(hr, hr * 0.92, hr * 0.94)
	K.limb(h, neck0, hc + Vector3(0, -0.08, -0.06), 0.12, 0.09, teal, 10)
	K.blob(h, hc, head_r, teal)
	var mc := hc + Vector3(0, -hr * 0.3, hr * 0.72 + 0.06)
	var mr := Vector3(hr * 0.48, hr * 0.36, 0.06 + hr * 0.28)
	K.blob(h, mc, mr, pale)
	K.nose(h, mc + Vector3(0, mr.y * 0.4, K.front(mr, 0, mr.y * 0.4)), hr * 0.1, Color("#1a6a5a"))
	K.ears(h, "point", hc + Vector3(hr * 0.42, hr * 0.72, -hr * 0.3), hr * 0.42, teal, K.glow(gold, 0.2), 0.25)
	K.face(h, hc, hr, {"head_r": head_r, "iris": Color("#1a5aa8"), "mouth_c": mc, "mouth_r": mr, "smile_w": 0.3})
	var top := hc + Vector3(0, hr * 0.75, -hr * 0.45)
	var low := neck0 + Vector3(0, 0.1, -0.14)
	for i in 5:
		K.fin(h, top.lerp(low, i / 4.0), Vector3(0, 0.6, -1.0), 0.13 - i * 0.012, 0.05, K.glow(gold, 0.3))


static func selkie(k: CritterKit) -> void:
	var grey := K.glow(Color("#9aa4ba"), 0.1)
	var belly := Color("#d8dee8")
	var spark := K.glow(Color("#bff0ff"), 1.0)
	var m := k.part("body")
	var c := Vector3(0, 0.22, -0.1)
	var r := Vector3(0.24, 0.21, 0.5)
	var tilt := Basis(Vector3.RIGHT, -0.22)
	K.blob(m, c, r, grey, belly, tilt, 10, 16)
	# Dark spots, and magic sparkles that give her away.
	for sx: float in [-1.0, 1.0]:
		for d: Vector3 in [Vector3(0.5, 0.75, 0.1), Vector3(0.6, 0.5, -0.4), Vector3(0.35, 0.8, -0.65), Vector3(0.75, 0.35, 0.3)]:
			K.patch(m, c, r, Vector3(d.x * sx, d.y, d.z + sx * 0.08), 0.04, Color("#5a6278"), tilt)
		for d: Vector3 in [Vector3(0.2, 0.95, 0.25), Vector3(0.55, 0.7, -0.15), Vector3(0.25, 0.9, -0.45)]:
			var hit := K.on_blob(c, r, Vector3(d.x * sx, d.y, d.z - sx * 0.1), tilt)
			K.star(m, (hit[0] as Vector3) + (hit[1] as Vector3) * 0.01, hit[1], 0.05, spark)
	# One flipper up in a wave, the other down; flippers at the back.
	K.blob(m, c + Vector3(0.3, 0.22, 0.36), Vector3(0.075, 0.19, 0.035), grey, grey, K.frame(Vector3(0.5, 0.85, 0.2), Vector3(0, 0, 1)), 5, 9)
	K.blob(m, c + Vector3(-0.24, -0.15, 0.28), Vector3(0.14, 0.03, 0.07), grey, grey, Basis(Vector3.UP, -0.5), 5, 9)
	var t := k.part("tail")
	k.pivot("tail", c + Vector3(0, -0.08, -0.45))
	for sx: float in [-1.0, 1.0]:
		K.blob(t, c + Vector3(sx * 0.09, -0.15, -0.6), Vector3(0.07, 0.025, 0.13), grey, grey, Basis(Vector3.UP, sx * 0.4), 5, 9)
	# Head up on a short neck, big dark seal eyes and whiskers.
	var neck0 := c + Vector3(0, 0.14, 0.32)
	k.pivot("head", neck0)
	var h := k.part("head")
	var hc := Vector3(0, 0.6, 0.4)
	var hr := 0.19
	var head_r := Vector3(hr, hr * 0.9, hr * 0.95)
	K.limb(h, neck0, hc + Vector3(0, -0.06, -0.04), 0.17, 0.14, grey, 10)
	K.blob(h, hc, head_r, grey)
	var mc := hc + Vector3(0, -hr * 0.3, hr * 0.75)
	var mr := Vector3(hr * 0.42, hr * 0.3, hr * 0.28)
	K.blob(h, mc, mr, belly)
	K.nose(h, mc + Vector3(0, mr.y * 0.4, K.front(mr, 0, mr.y * 0.4)), hr * 0.12, Color("#3a3446"))
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var a := mc + Vector3(sx * mr.x * 0.6, -i * 0.012, mr.z * 0.5)
			K.limb(h, a, a + Vector3(sx * 0.12, (1 - i) * 0.015, -0.02), 0.003, 0.0025, Color("#e8ecf4"), 4)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.32, "eye_x": 0.44, "iris": Color("#0c0a10"), "mouth_c": mc, "mouth_r": mr, "smile_w": 0.3})


static func baby_kraken(k: CritterKit) -> void:
	var col := Color("#b86ad8")
	var t := k.tentacles({"head": 0.42, "col": col, "under": Color("#f0c0ec"), "arms": 8, "wave": [1, 2, 5, 6], "tip": Color("#ff8ac8"),
		"face": {"eye": 0.32, "iris": Color("#ffb020"), "eye_y": 0.25}})
	var m := k.part("body")
	var hc: Vector3 = t.head
	var hr: float = t.hr
	var rot := Basis(Vector3.RIGHT, -0.2)
	for d: Vector3 in [Vector3(0.3, 0.9, -0.2), Vector3(-0.45, 0.7, -0.4), Vector3(0.6, 0.5, -0.5), Vector3(-0.1, 0.85, -0.6), Vector3(-0.65, 0.45, 0.1), Vector3(0.7, 0.4, 0.2)]:
		K.patch(m, hc, Vector3(hr, hr * 1.12, hr * 1.02), d, hr * 0.13, col.lightened(0.3), rot)


static func zaratan(k: CritterKit) -> void:
	var skin := Color("#7a9a8a")
	var sand := Color("#ecd49a")
	var grass := Color("#6ac85a")
	var m := k.part("body")
	var at := Vector3(0, 0.08, 0)
	var r := Vector3(0.85, 0.42, 1.0)
	K.dome_shell(m, at, r, sand, Color("#d8bc80"), Color("#5a7a6a"))
	# A little island on her back: grass, rocks, flowers and a palm tree.
	for d: Vector3 in [Vector3(0.0, 1.0, 0.0), Vector3(0.5, 0.8, 0.3), Vector3(-0.5, 0.8, -0.2), Vector3(0.2, 0.8, -0.6), Vector3(-0.3, 0.75, 0.55)]:
		K.patch(m, at, r, d, 0.24, grass, Basis.IDENTITY, 0.2)
	for d: Vector3 in [Vector3(0.55, 0.7, -0.45), Vector3(-0.6, 0.65, 0.2)]:
		var hit := K.on_blob(at, r, d)
		K.blob(m, hit[0], Vector3(0.12, 0.08, 0.1), Color("#9a9aa8"), Color("#7a7a88"), Basis(Vector3.UP, d.x), 5, 9)
	for i in 6:
		var a := i * 2.4
		var hit := K.on_blob(at, r, Vector3(cos(a) * 0.5, 0.85, sin(a) * 0.5))
		K.ball(m, (hit[0] as Vector3) + Vector3(0, 0.03, 0), 0.03, Color("#ff9ac8") if i % 2 == 0 else Color("#fff27a"), 4, 7)
	var base: Vector3 = K.on_blob(at, r, Vector3(-0.15, 1.0, -0.1))[0]
	var trunk := K.smooth([base, base + Vector3(0.05, 0.35, 0.0), base + Vector3(0.15, 0.7, 0.03), base + Vector3(0.3, 0.95, 0.05)], 3)
	K.sweep(m, trunk, K.taper(trunk.size(), 0.06, 0.035), Color("#a87a4a"), K.NONE, 8, Color("#8a5e36"), 2)
	var crown: Vector3 = trunk[-1]
	for i in 7:
		var a := TAU * i / 7.0
		var dir := Vector3(cos(a), -0.35, sin(a)).normalized()
		K.blob(m, crown + dir * 0.2 + Vector3(0, 0.02, 0), Vector3(0.07, 0.24, 0.015), Color("#4ab04a"), Color("#6ad05a"), K.frame(dir, Vector3.UP), 4, 8)
	for i in 3:
		var a := TAU * i / 3.0
		K.ball(m, crown + Vector3(cos(a) * 0.04, -0.05, sin(a) * 0.04), 0.035, Color("#7a4a2a"), 4, 7)
	# Four big flippers.
	for sx: float in [-1.0, 1.0]:
		K.blob(m, Vector3(sx * 0.8, 0.06, 0.55), Vector3(0.34, 0.05, 0.15), skin, skin.darkened(0.1), Basis(Vector3.UP, -sx * 0.5), 6, 12)
		K.blob(m, Vector3(sx * 0.72, 0.06, -0.75), Vector3(0.22, 0.05, 0.12), skin, skin.darkened(0.1), Basis(Vector3.UP, sx * 0.6), 5, 10)
	# A wise old head with sleepy eyelids and a seaweed beard.
	k.pivot("head", Vector3(0, 0.15, 0.9))
	var h := k.part("head")
	var hc := Vector3(0, 0.3, 1.22)
	var hr := 0.26
	var head_r := Vector3(hr, hr * 0.85, hr * 1.05)
	K.limb(h, Vector3(0, 0.12, 0.8), hc + Vector3(0, -0.05, -0.12), 0.2, 0.18, skin, 10)
	K.blob(h, hc, head_r, skin, skin.lightened(0.15))
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.22, "eye_x": 0.42, "eye_y": 0.18, "iris": Color("#c8901a"), "mouth_y": -0.38, "smile_w": 0.45})
	var er := 0.22 * hr
	var ex := 0.42 * hr
	var ey := 0.18 * hr
	var ez := K.front(head_r, ex, ey) - er * 0.35
	for sx: float in [-1.0, 1.0]:
		K.blob(h, hc + Vector3(sx * ex, ey + er * 0.5, ez + er * 0.15), Vector3(er * 1.25, er * 0.6, er * 1.1), skin.darkened(0.06), skin.darkened(0.06), Basis.IDENTITY, 5, 9)
	for i in 3:
		var x := (i - 1) * 0.07
		var p := hc + Vector3(x, -hr * 0.72, hr * 0.6)
		var weed := K.smooth([p, p + Vector3(x * 0.3, -0.08, 0.02), p + Vector3(x * 0.5 + 0.02, -0.16, 0.0)], 3)
		K.sweep(h, weed, K.taper(weed.size(), 0.022, 0.012), Color("#3a9a5a"), K.NONE, 6)
