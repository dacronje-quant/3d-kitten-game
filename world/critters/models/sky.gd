class_name CrittersSky
extends RefCounted
## Sky Castle's critters, #80 to #87.

const K := preload("res://world/critters/critter_kit.gd")


static func make(id: String, k: CritterKit) -> bool:
	match id:
		"golden_hen": golden_hen(k)
		"griffin": griffin(k)
		"raiju": raiju(k)
		"golden_eagle": golden_eagle(k)
		"swift": swift(k)
		"cloud_puppy": cloud_puppy(k)
		"luna_moth": luna_moth(k)
		"pegasus": pegasus(k)
		_: return false
	return true


static func golden_hen(k: CritterKit) -> void:
	var gold := K.glow(Color("#f8b424"), 0.12)
	var red := Color("#e8302a")
	var b := k.bird({"r": 0.3, "leg": 0.0, "col": gold, "belly": K.glow(Color("#ffd870"), 0.12), "upright": 0.35, "head": 0.19,
		"beak_col": Color("#ff9a2a"), "beak_len": 0.08, "tail": 0.26, "tail_col": Color("#d8861a"),
		"wing_col": K.glow(Color("#e89a1a"), 0.12), "wing_tip": Color("#c87a10"), "face": {"iris": Color("#2a1a12")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	for i in 3:
		K.ball(h, hc + Vector3(0, hr * (0.95 + 0.08 * (1 - absi(i - 1))), hr * (0.3 - i * 0.3)), hr * 0.24, red, 5, 9)
	var b0: Vector3 = b.beak
	for sx: float in [-1.0, 1.0]:
		K.blob(h, b0 + Vector3(sx * hr * 0.1, -hr * 0.32, -hr * 0.05), Vector3(hr * 0.1, hr * 0.17, hr * 0.08), red)
	# Sitting in a straw nest, a golden egg beside her.
	var m := k.part("body")
	for i in 16:
		var a := TAU * i / 16.0
		K.ball(m, Vector3(cos(a) * 0.32, 0.06 + 0.02 * (i % 2), sin(a) * 0.36), 0.085, Color("#d8b060") if i % 2 == 0 else Color("#c89a48"), 4, 8)
	K.blob(m, Vector3(0.3, 0.1, 0.36), Vector3(0.075, 0.1, 0.075), K.glow(Color("#ffd84a"), 0.7), K.glow(Color("#ffb82a"), 0.6), Basis(Vector3.BACK, -0.3), 8, 12)


static func griffin(k: CritterKit) -> void:
	var tan := Color("#d8a860")
	var brown := Color("#8a5a3a")
	var white := Color("#fbf8f0")
	var gold := Color("#f0c040")
	var m := k.part("body")
	var c := Vector3(0, 0.55, 0)
	var r := Vector3(0.22, 0.24, 0.45)
	var rng := K.blob(m, c, r, tan, tan.lightened(0.2), Basis.IDENTITY, 10, 16)
	K.paint(m, rng, c, r, Vector3(0, 0.1, 1), 0.95, brown, Basis.IDENTITY, 0.35)
	# Eagle legs with talons in front, lion legs and paws behind.
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * 0.14, 0.0, 0.36)
		K.limb(m, Vector3(sx * 0.12, 0.42, 0.28), foot + Vector3(0, 0.05, 0), 0.06, 0.045, gold, 8)
		K.blob(m, Vector3(sx * 0.12, 0.42, 0.28), Vector3(0.08, 0.1, 0.09), brown)
		for i in 3:
			var a := (i - 1) * 0.5
			var toe := foot + Vector3(sin(a) * 0.08, 0.03, cos(a) * 0.08)
			K.limb(m, foot + Vector3(0, 0.04, 0), toe, 0.022, 0.02, gold, 6)
			K.cone(m, toe, toe + Vector3(sin(a) * 0.04, -0.03, cos(a) * 0.04), 0.016, Color("#3a3036"), 6)
		K.leg(m, Vector3(sx * 0.14, 0.45, -0.3), Vector3(sx * 0.15, 0.0, -0.32), 0.075, tan, tan.lightened(0.1))
	# The white eagle head on a feathery neck, ear tufts and a golden hooked beak.
	k.pivot("head", Vector3(0, 0.68, 0.35))
	var h := k.part("head")
	K.limb(h, Vector3(0, 0.66, 0.36), Vector3(0, 0.88, 0.48), 0.14, 0.11, white, 10)
	var hc := Vector3(0, 0.95, 0.52)
	var hr := 0.16
	K.blob(h, hc, Vector3(hr, hr * 0.95, hr), white)
	K.cone(h, hc + Vector3(0, 0.0, hr * 0.7), hc + Vector3(0, -0.1, hr * 1.75), hr * 0.38, gold)
	K.ears(h, "point", hc + Vector3(hr * 0.45, hr * 0.75, -hr * 0.3), hr * 0.55, white, brown.lightened(0.3), 0.35)
	K.face(h, hc, hr, {"eye": 0.27, "eye_x": 0.5, "look": 0.5, "smile": false, "iris": Color("#e8a020")})
	# Big wings raised high.
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := Vector3(sx * 0.18, 0.74, 0.2)
		k.pivot(wname, sh)
		K.wing(k.part(wname), sh, sx, 0.8, 0.42, brown, K.glow(Color("#f0d080"), 0.2), 1.0, 6, Basis(Vector3.BACK, sx * 0.55))
	var t0 := c + Vector3(0, 0.08, -r.z * 0.92)
	k.pivot("tail", t0)
	var tail := K.smooth([t0, t0 + Vector3(0.03, -0.15, -0.15), t0 + Vector3(0.08, -0.28, -0.32), t0 + Vector3(0.12, -0.2, -0.48)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.035, 0.028), tan, K.NONE, 8)
	K.blob(k.part("tail"), tail[-1], Vector3(0.05, 0.05, 0.08), brown, brown, K.frame(Vector3.UP, (tail[-1] as Vector3) - (tail[-2] as Vector3)), 5, 9)


static func raiju(k: CritterKit) -> void:
	var blue := Color("#a6d4ff")
	var bolt := K.glow(Color("#ffe84a"), 0.9)
	var q := k.quad({"len": 0.55, "tall": 0.26, "wide": 0.26, "leg": 0.16, "leg_r": 0.045, "head": 0.2, "snout": 0.07, "neck": 0.04,
		"col": blue, "belly": Color("#f4faff"), "muzzle": Color("#f4faff"), "nose": Color("#2a4a8a"), "paw": Color("#e8f4ff"),
		"face": {"iris": Color("#f0b800")}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.5, hr * 0.7, -hr * 0.2), hr * 0.75, blue, Color("#ffe8a0"), 0.3)
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, q.head_r, Vector3(sx * 0.7, -0.15, 0.7), hr * 0.16, bolt)
	# Lightning stripes on the back and a zigzag tail of lightning.
	var m := k.part("body")
	var c: Vector3 = q.c
	for sx: float in [-1.0, 1.0]:
		var z0 := 0.12
		var zig := [c + Vector3(sx * 0.12, 0.1, z0), c + Vector3(sx * 0.135, 0.02, z0 - 0.06), c + Vector3(sx * 0.13, 0.06, z0 - 0.12), c + Vector3(sx * 0.13, -0.04, z0 - 0.2)]
		K.sweep(m, zig, K.taper(zig.size(), 0.018, 0.01), bolt, K.NONE, 6)
	var t0: Vector3 = q.tail
	var tail := [t0, t0 + Vector3(0.0, 0.16, -0.06), t0 + Vector3(0.0, 0.1, -0.16), t0 + Vector3(0.0, 0.3, -0.22), t0 + Vector3(0.0, 0.22, -0.34), t0 + Vector3(0.0, 0.46, -0.4)]
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.045, 0.03), bolt, K.NONE, 8)
	for i in 4:
		var a := TAU * i / 4.0 + 0.3
		K.ball(k.part("tail"), t0 + Vector3(cos(a) * 0.12, 0.28 + sin(a) * 0.14, -0.22), 0.016, bolt, 3, 6)


static func golden_eagle(k: CritterKit) -> void:
	var brown := Color("#6a4a32")
	var b := k.bird({"r": 0.3, "leg": 0.16, "col": brown, "belly": Color("#7a5638"), "head_col": Color("#c8963a"), "head_under": Color("#b8823a"),
		"upright": 0.6, "head": 0.18, "beak": "hook", "beak_col": Color("#f0c040"), "beak_r": 0.24, "beak_len": 0.12, "wings": false,
		"tail": 0.3, "tail_col": brown.darkened(0.1), "leg_col": Color("#f0c040"), "leg_r": 0.022, "face": {"iris": Color("#c87a1a")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	K.ball(h, (b.beak as Vector3) + Vector3(0, -hr * 0.42, hr * 0.5), hr * 0.08, Color("#2a2228"), 4, 7)
	for sx: float in [-1.0, 1.0]:
		K.blob(h, hc + Vector3(sx * hr * 0.48, hr * 0.42, hr * 0.62), Vector3(hr * 0.2, hr * 0.07, hr * 0.12), Color("#5a3a24"), K.NONE, Basis(Vector3.BACK, sx * 0.25), 4, 8)
	var m := k.part("body")
	var c: Vector3 = b.c
	for sx: float in [-1.0, 1.0]:
		K.blob(m, c + Vector3(sx * 0.11, -0.22, 0.06), Vector3(0.08, 0.11, 0.09), brown.lightened(0.1))
	var wa: Vector3 = b.wing_at
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh: Vector3 = c + b.tilt * Vector3(sx * wa.x, wa.y, wa.z)
		K.wing(k.part(wname), sh, sx, 0.85, 0.42, brown, Color("#3a2a20"), 1.0, 6, Basis(Vector3.BACK, sx * 0.4))


static func swift(k: CritterKit) -> void:
	var dark := Color("#3a3440")
	var b := k.bird({"r": 0.16, "leg": 0.0, "col": dark, "belly": Color("#565060"), "upright": 0.05, "head": 0.13,
		"beak_col": Color("#2a2428"), "beak_len": 0.03, "wings": false, "tail": 0.0, "shape": Vector3(0.8, 0.85, 1.3),
		"face": {"iris": Color("#1a1418"), "eye": 0.32}})
	K.paint(k.part("head"), b.head_rng, b.head, b.head_r, Vector3(0, -0.7, 0.7), 0.45, Color("#d8d4dc"))
	# Long sickle wings swept back, and a forked tail.
	var c: Vector3 = b.c
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := c + Vector3(sx * 0.1, 0.06, 0.06)
		k.pivot(wname, sh)
		K.wing(k.part(wname), sh, sx, 0.55, 0.14, dark, dark.darkened(0.2), 1.0, 5, Basis(Vector3.UP, sx * 0.55))
	var t := k.part("tail")
	var ta: Vector3 = b.tail
	for sx: float in [-1.0, 1.0]:
		var dir := Vector3(sx * 0.35, 0.05, -1.0).normalized()
		K.blob(t, ta + dir * 0.12, Vector3(0.035, 0.12, 0.01), dark, dark, K.frame(dir, Vector3.UP), 4, 8)


static func cloud_puppy(k: CritterKit) -> void:
	var white := K.glow(Color("#ffffff"), 0.3)
	var shade := Color("#dfe8fa")
	var m := k.part("body")
	var c := Vector3(0, 0.3, -0.05)
	var r := Vector3(0.24, 0.19, 0.3)
	K.blob(m, c, r, white, shade, Basis.IDENTITY, 8, 14)
	for i in 14:
		var y := 1.0 - 2.0 * (i + 0.5) / 14.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.y < -0.35:
			continue
		var hit := K.on_blob(c, r, d)
		K.blob(m, hit[0], Vector3.ONE * (0.1 + 0.04 * K.hash01(i)), white, shade, Basis.IDENTITY, 5, 9)
	for sx: float in [-1.0, 1.0]:
		for fz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * 0.14, 0.0, fz * 0.17 - 0.03)
			K.leg(m, foot + Vector3(-sx * 0.03, 0.25, -fz * 0.03), foot, 0.066, shade, white)
	# A big puffy head with floppy cloud ears.
	k.pivot("head", c + Vector3(0, 0.12, 0.22))
	var h := k.part("head")
	var hc := c + Vector3(0, 0.24, 0.3)
	var hr := 0.2
	K.blob(h, hc, Vector3(hr, hr * 0.92, hr * 0.92), white, shade)
	for i in 5:
		var a := (i - 2) * 0.5
		K.ball(h, hc + Vector3(sin(a) * hr * 0.8, hr * 0.72 + cos(a) * 0.03, -hr * 0.15), hr * 0.32, white, 5, 9)
	for sx: float in [-1.0, 1.0]:
		var root := hc + Vector3(sx * hr * 0.7, hr * 0.44, -hr * 0.05)
		K.ear_long(h, root, Vector3(sx * 0.47, -1.0, 0.25), Vector3(sx, 0, 0.8), hr * 1.28, hr * 0.37, shade, Color("#c5d4fa"))
	var mc := hc + Vector3(0, -hr * 0.3, hr * 0.72)
	var mr := Vector3(hr * 0.45, hr * 0.32, hr * 0.32)
	K.blob(h, mc, mr, white)
	K.nose(h, mc + Vector3(0, mr.y * 0.45, K.front(mr, 0, mr.y * 0.45)), hr * 0.14, Color("#8ab8f0"))
	K.blob(h, mc + Vector3(0.0, -mr.y * 0.9, mr.z * 0.6), Vector3(hr * 0.12, hr * 0.06, hr * 0.12), Color("#f8a0b8"))
	K.face(h, hc, hr, {"eye": 0.28, "eye_x": 0.42, "eye_y": 0.18, "iris": Color("#5a8ad8"), "mouth_c": mc, "mouth_r": mr, "smile_w": 0.35})
	var t := k.part("tail")
	var ta := c + Vector3(0, 0.12, -r.z * 0.95)
	k.pivot("tail", ta)
	K.ball(t, ta + Vector3(0, 0.06, -0.05), 0.09, white, 5, 9)
	K.ball(t, ta + Vector3(0, 0.15, -0.04), 0.07, white, 5, 9)


static func luna_moth(k: CritterKit) -> void:
	var green := K.glow(Color("#c4f0a0"), 0.25)
	var edge := Color("#a8507a")
	var fur := Color("#f6f4ec")
	var m := k.part("body")
	var body := K.smooth([Vector3(0, 0.1, -0.2), Vector3(0, 0.12, -0.02), Vector3(0, 0.14, 0.1)], 3)
	K.sweep(m, body, K.swell(body.size(), 0.03, 0.055, 0.045, 0.6), fur, K.NONE, 10)
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			var z := 0.12 - i * 0.045
			var knee := Vector3(sx * 0.07, 0.06, z + 0.02)
			K.limb(m, Vector3(sx * 0.02, 0.11, z), knee, 0.008, 0.007, edge, 5)
			K.limb(m, knee, Vector3(sx * 0.09, 0.0, z + 0.04), 0.007, 0.006, edge, 5)
	k.pivot("head", Vector3(0, 0.14, 0.14))
	var h := k.part("head")
	var hc := Vector3(0, 0.15, 0.18)
	var hr := 0.06
	K.blob(h, hc, Vector3.ONE * hr, fur)
	K.face(h, hc, hr, {"eye": 0.38, "eye_x": 0.48, "iris": Color("#3a2a3a")})
	# Feathery antennae.
	for sx: float in [-1.0, 1.0]:
		var pts := K.curve(hc + Vector3(sx * 0.02, hr * 0.8, 0.0), hc + Vector3(sx * 0.06, hr * 2.4, 0.04), hc + Vector3(sx * 0.12, hr * 2.9, 0.1), 5)
		K.chain(h, pts, 0.008, 0.006, Color("#c89a4a"), K.NONE, 5)
		for i in range(1, 5):
			var p: Vector3 = pts[i]
			K.blob(h, p, Vector3(0.022, 0.01, 0.006), Color("#d8aa5a"), K.NONE, Basis(Vector3.BACK, sx * 0.6), 3, 6)
	# Wide pale-green wings, eyespots, and long swirly tails.
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		k.pivot(wname, Vector3(sx * 0.03, 0.14, 0.04))
		var w := k.part(wname)
		var up := Vector3(-sx * 0.2, 1.0, 0).normalized()
		var fore := Vector3(sx, 0.2, 0.4).normalized()
		var fa := Vector3(sx * 0.03, 0.14, 0.06)
		K.bug_wing(w, fa, fore, 0.38, 0.17, edge, up)
		K.bug_wing(w, fa + up * 0.006 + fore * 0.02, fore, 0.34, 0.15, green, up)
		var hind := Vector3(sx, 0.12, -0.6).normalized()
		var ha := Vector3(sx * 0.03, 0.13, -0.01)
		K.bug_wing(w, ha + up * 0.003, hind, 0.3, 0.15, green, up)
		for spot: Array in [[fa, fore, 0.2], [ha, hind, 0.16]]:
			var at: Vector3 = (spot[0] as Vector3) + (spot[1] as Vector3) * float(spot[2]) + up * 0.014
			K.blob(w, at, Vector3(0.032, 0.006, 0.032), Color("#ffd24a"), K.NONE, Basis.IDENTITY, 3, 8)
			K.blob(w, at + up * 0.004, Vector3(0.018, 0.006, 0.018), edge, K.NONE, Basis.IDENTITY, 3, 7)
		var tip := ha + hind * 0.28
		var tail := K.smooth([tip, tip + Vector3(sx * 0.03, -0.01, -0.1), tip + Vector3(-sx * 0.01, -0.03, -0.2), tip + Vector3(sx * 0.03, -0.02, -0.28)], 3)
		K.sweep(w, tail, K.swell(tail.size(), 0.03, 0.026, 0.02, 0.3), green, Color("#f0d88a"), 8)


static func pegasus(k: CritterKit) -> void:
	var white := Color("#fbfbff")
	var sky := K.glow(Color("#9ec8ff"), 0.3)
	var q := k.quad({"len": 0.85, "tall": 0.4, "wide": 0.34, "leg": 0.52, "leg_r": 0.06, "hooves": true, "hoof": K.glow(Color("#ffcf4a"), 0.5),
		"head": 0.22, "snout": 0.17, "neck": 0.28, "neck_r": 0.1, "col": white, "belly": white, "muzzle": Color("#f0f0f8"),
		"nose": Color("#8a8aa0"), "face": {"iris": Color("#4a8ae8")}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.42, hr * 0.72, -hr * 0.3), hr * 0.42, white, Color("#e8d8f0"), 0.25)
	var neck: Vector3 = q.neck
	var top := hc + Vector3(0, hr * 0.8, -hr * 0.4)
	var low := neck + Vector3(0, 0.1, -0.05)
	for i in 5:
		var p := top.lerp(low, i / 4.0)
		K.ball(h, p + Vector3(0, 0.02, -0.03), 0.07 - i * 0.004, sky, 5, 9)
	K.ball(h, hc + Vector3(0, hr * 0.85, hr * 0.15), 0.06, sky, 5, 9)
	K.fluffy(k.part("tail"), [q.tail, (q.tail as Vector3) + Vector3(0, 0.02, -0.14), (q.tail as Vector3) + Vector3(0.02, -0.18, -0.24), (q.tail as Vector3) + Vector3(0.04, -0.36, -0.22)], 0.08, sky)
	# Great feathered wings, held up.
	var cy: float = q.cy
	var H: float = q.H
	var L: float = q.L
	var W: float = q.W
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := Vector3(sx * W * 0.32, cy + H * 0.35, L * 0.18)
		k.pivot(wname, sh)
		K.wing(k.part(wname), sh, sx, 0.95, 0.45, white, K.glow(Color("#c8b8ff"), 0.2), 1.0, 6, Basis(Vector3.BACK, sx * 0.6))
