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


# A short fan of overlapping breast feathers. The outer feathers sweep
# sideways into the shoulder while the inner ones make a long central point.
static func _ruff(m: MeshKit, at: Vector3, width: float, length: float, base: Color, tip: Color) -> void:
	for i in range(-4, 5):
		var f := i / 4.0
		var root := at + Vector3(f * width * 0.7, 0.0, -f*f * width * 0.38)
		var axis := Vector3(f * width * 0.33, -length * (1.0 - f*f * 0.33), width * 0.32)
		K.vane(m, root, axis, Vector3(f, 0, 1), width * 0.215, width * 0.13, base, tip, 0.09)


# Cream-edged coverts on the underside of the lifted wings. Use the same
# shoulder frame as K.wing so the smaller feathers flap with the primaries.
static func _coverts(m: MeshKit, at: Vector3, side: float, tilt: Basis, span: float, base: Color, tip: Color) -> void:
	for i in 5:
		var u := i * 0.25
		var start := at + tilt * Vector3(side*0.11, -0.035 + 0.05*(1-u), -u*0.125) * span
		var axis := tilt * Vector3(side * (0.53 - 0.11*u), 0.18 - 0.22*u, 0.021 - 0.27*u) * span
		K.vane(m, start, axis, -tilt.y, 0.091*span, 0.026*span, base, tip, 0.034)


static func golden_hen(k: CritterKit) -> void:
	var gold := K.glow(Color("#f8b424"), 0.12)
	var red := Color("#e8302a")
	var b := k.bird({"r": 0.3, "leg": 0.0, "col": gold, "belly": K.glow(Color("#ffd870"), 0.12), "upright": 0.35, "head": 0.19,
		"beak_col": Color("#ff9a2a"), "beak_len": 0.08, "tail": 0.0, "tail_col": Color("#d8861a"),
		"wing_col": K.glow(Color("#e89a1a"), 0.12), "wing_tip": Color("#c87a10"), "face": {"iris": Color("#2a1a12")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	for i in 3:
		var root := hc + Vector3(0, hr * 0.81, hr * (0.28 - i * 0.3))
		var axis := Vector3(0, hr * (0.48 + 0.085 * (i % 2)), -hr * 0.15)
		K.blob(h, root + axis * 0.5, Vector3(0.027, axis.length() * 0.55, 0.042), red, Color("#ab2430"), K.frame(axis, Vector3.BACK), 6, 10)
	var b0: Vector3 = b.beak
	for sx: float in [-1.0, 1.0]:
		K.blob(h, b0 + Vector3(sx * hr * 0.1, -hr * 0.32, -hr * 0.05), Vector3(hr * 0.1, hr * 0.17, hr * 0.08), red)
	# Sitting in a straw nest, a golden egg beside her.
	var m := k.part("body")
	_ruff(h, hc + Vector3(0, -0.087, 0.135), 0.16, 0.198, Color("#e78b18"), Color("#ffdf80"))
	for i in range(-2, 3):
		var root: Vector3 = b.tail + Vector3(i*0.033, 0.052, 0.07)
		var axis := Vector3(i*0.043, 0.35 - 0.053 * absf(i), -0.285)
		K.vane(k.part("tail"), root, axis, Vector3.UP, 0.087, 0.027, Color("#dd7911"), Color("#a64919"))
	# Interlaced straw over a continuous russet nest.
	var rim := []
	for i in 33:
		var a := TAU * i / 32
		rim.append(Vector3(cos(a)*0.31, 0.077, sin(a)*0.35))
	K.chain(m, rim, 0.066, 0.066, Color("#995124"), K.NONE, 9)
	for i in 38:
		var a := TAU * i / 38
		var rise := 0.048 if i % 2 else -0.046
		var straw := Color("#f7ce6d") if i % 3 else Color("#bf7a2b")
		var pts := []
		for j in 5:
			var angle := a + 0.175 * j
			var level := 0.079 + rise * (j*0.5 - 1) + 0.016 * sin(i*2.0)
			pts.append(Vector3(cos(angle)*0.368, level, sin(angle)*0.407))
		K.chain(m, pts, 0.019, 0.01, straw, K.NONE, 5)
	K.blob(m, Vector3(0.268, 0.106, 0.31), Vector3(0.075, 0.1, 0.075), K.glow(Color("#ffd84a"), 0.7), K.glow(Color("#ffb82a"), 0.6), Basis(Vector3.BACK, -0.3), 8, 12)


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
	K.blob(h, hc, Vector3(hr, hr * 0.95, hr), white, Color("#c9bec7"), Basis.IDENTITY, 12, 18)
	_ruff(h, hc + Vector3(0, -0.078, 0.075), 0.154, 0.299, white, Color("#ecd9c8"))
	var bill := hc + Vector3(0, -0.018, hr * 0.78)
	var hook := K.curve(bill, bill + Vector3(0, 0.053, 0.13), bill + Vector3(0, -0.098, 0.141), 8)
	K.sweep(h, hook, K.taper(hook.size(), hr*0.394, 0.006), gold, Color("#bc6424"))
	K.limb(h, bill + Vector3(0, -0.045, 0), bill + Vector3(0, -0.072, 0.1), 0.044, 0.017, Color("#d58123"))
	K.ears(h, "point", hc + Vector3(hr * 0.45, hr * 0.75, -hr * 0.3), hr * 0.55, white, brown.lightened(0.3), 0.35)
	K.face(h, hc, hr, {"eye": 0.27, "eye_x": 0.5, "look": 0.5, "smile": false, "iris": Color("#e8a020")})
	# Big wings raised high.
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := Vector3(sx * 0.18, 0.74, 0.2)
		k.pivot(wname, sh)
		var tilt := Basis(Vector3.BACK, sx * 0.55)
		K.wing(k.part(wname), sh, sx, 0.8, 0.42, brown, K.glow(Color("#f0d080"), 0.2), 1.0, 6, tilt)
		_coverts(k.part(wname), sh, sx, tilt, 0.8, Color("#78482b"), Color("#d48439"))
		for j in 3:
			var base := Vector3(sx*0.126, 0.18 + j*0.051, 0.329 - j*0.01)
			K.blob(m, base, Vector3(0.053, 0.02, 0.053), Color("#e39a26"), gold, Basis.IDENTITY, 4, 8)
	var t0 := c + Vector3(0, 0.08, -r.z * 0.92)
	k.pivot("tail", t0)
	var tail := K.smooth([t0, t0 + Vector3(0.03, -0.15, -0.15), t0 + Vector3(0.08, -0.28, -0.32), t0 + Vector3(0.12, -0.2, -0.48)], 4)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.035, 0.028), tan, K.NONE, 8)
	K.blob(k.part("tail"), tail[-1], Vector3(0.05, 0.05, 0.08), brown, brown, K.frame(Vector3.UP, (tail[-1] as Vector3) - (tail[-2] as Vector3)), 5, 9)


static func raiju(k: CritterKit) -> void:
	var blue := Color("#85bff5")
	var bolt := K.glow(Color("#ffe84a"), 0.9)
	var q := k.quad({"len": 0.55, "tall": 0.26, "wide": 0.26, "leg": 0.16, "leg_r": 0.045, "head": 0.2, "snout": 0.07, "neck": 0.04,
		"col": blue, "belly": Color("#f4faff"), "muzzle": Color("#f4faff"), "nose": Color("#2a4a8a"), "paw": Color("#e8f4ff"),
		"face": {"iris": Color("#f0b800")}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.paint(h, q.head_rng, hc, q.head_r, Vector3.UP, 1.14, Color("#4e78bd"))
	K.forelock(h, hc, q.head_r, Color("#3464a3"), 1.16)
	K.ears(h, "point", hc + Vector3(hr * 0.5, hr * 0.7, -hr * 0.2), hr * 0.75, blue, Color("#ffe8a0"), 0.3)
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, q.head_r, Vector3(sx * 0.78, -0.15, 0.61), hr * 0.14, bolt)
		for j in 3:
			var root := hc + Vector3(sx * 0.155, 0.015 - 0.044*j, 0.044)
			var tip := Vector3(sx * (0.124 - 0.016*j), -0.024 - j*0.034, -0.073)
			K.vane(h, root, tip, Vector3.BACK, 0.044, 0.028, Color("#b2dfff"), Color("#ecfbff"))
		K.patch(h, hc, q.head_r, Vector3(sx * 0.44, 0.63, 0.98), 0.023, Color("#eafaff"), Basis.IDENTITY, 0.4, 1.42)
	# Lightning stripes on the back and a zigzag tail of lightning.
	var m := k.part("body")
	var c: Vector3 = q.c
	for sx: float in [-1.0, 1.0]:
		K.paint(m, q.body_rng, c, q.r, Vector3(sx, 0.6, 0), 1.24, Color("#3f74b6"))
		var z0 := 0.12
		var zig := [c + Vector3(sx * 0.12, 0.1, z0), c + Vector3(sx * 0.135, 0.02, z0 - 0.06), c + Vector3(sx * 0.13, 0.06, z0 - 0.12), c + Vector3(sx * 0.13, -0.04, z0 - 0.2)]
		K.sweep(m, zig, K.taper(zig.size(), 0.018, 0.01), bolt, K.NONE, 6)
	var t0: Vector3 = q.tail
	var tail := [t0, t0 + Vector3(0.0, 0.16, -0.06), t0 + Vector3(0.0, 0.1, -0.16), t0 + Vector3(0.0, 0.3, -0.22), t0 + Vector3(0.0, 0.22, -0.34), t0 + Vector3(0.0, 0.46, -0.4)]
	K.sweep(k.part("tail"), tail, [0.057, 0.045, 0.035, 0.04, 0.032, 0.006], bolt, K.NONE, 10)
	for side: float in [-1, 1]:
		K.vane(k.part("tail"), t0, Vector3(side*0.05, 0.132, -0.085), Vector3(side, 0, 0), 0.048, 0.033, blue, Color("#ecfbff"))
	for i in 4:
		var a := TAU * i / 4.0 + 0.3
		K.ball(k.part("tail"), t0 + Vector3(cos(a) * 0.12, 0.28 + sin(a) * 0.14, -0.22), 0.016, bolt, 3, 6)


static func golden_eagle(k: CritterKit) -> void:
	var brown := Color("#6a4a32")
	var b := k.bird({"r": 0.3, "leg": 0.16, "col": brown, "belly": Color("#7a5638"), "head_col": Color("#c8963a"), "head_under": Color("#b8823a"),
		"upright": 0.6, "head": 0.18, "beak": "hook", "beak_col": Color("#f0c040"), "beak_r": 0.33, "beak_len": 0.156, "wings": false,
		"tail": 0.3, "tail_col": brown.darkened(0.1), "leg_col": Color("#f0c040"), "leg_r": 0.022, "face": {"iris": Color("#c87a1a")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	var beak: Vector3 = b.beak
	# Shade the hooked bill itself so its dark tip follows the same silhouette.
	for i in h.verts.size():
		var depth := h.verts[i].z - beak.z
		if depth > 0.065:
			h.colors[i] = h.colors[i].lerp(Color("#413137"), smoothstep(0.065, 0.13, depth))
	K.paint(h, b.head_rng, hc, b.head_r, Vector3(0, -0.27, 1), 1.38, Color("#80502e"), Basis.IDENTITY, 0.57)
	_ruff(h, hc + Vector3(0, -0.089, 0.117), 0.154, 0.202, Color("#673a25"), Color("#d69a49"))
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
		var tilt := Basis(Vector3.BACK, sx * 0.4)
		K.wing(k.part(wname), sh, sx, 0.85, 0.42, brown, Color("#2f2327"), 1.0, 6, tilt)
		_coverts(k.part(wname), sh, sx, tilt, 0.85, Color("#764631"), Color("#b9855d"))
		for j in [-1, 0, 1]:
			var a: float = j * 0.55
			var toe := Vector3(sx*0.114 + sin(a)*0.132, 0.014, 0.036 + cos(a)*0.132)
			K.limb(m, toe, toe + Vector3(sin(a)*0.035, -0.011, cos(a)*0.035), 0.014, 0.003, Color("#372632"), 5)


static func swift(k: CritterKit) -> void:
	var dark := Color("#263244")
	var b := k.bird({"r": 0.16, "leg": 0.0, "col": dark, "belly": Color("#7e8193"), "upright": 0.05, "head": 0.13,
		"beak_col": Color("#2a2428"), "beak_len": 0.03, "wings": false, "tail": 0.0, "shape": Vector3(0.8, 0.85, 1.3),
		"face": {"iris": Color("#1a1418"), "eye": 0.32}})
	K.paint(k.part("head"), b.head_rng, b.head, b.head_r, Vector3(0, -0.78, 0.65), 0.77, Color("#ede3d9"))
	# Long sickle wings swept back, and a forked tail.
	var c: Vector3 = b.c
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := c + Vector3(sx * 0.1, 0.06, 0.06)
		k.pivot(wname, sh)
		var w := k.part(wname)
		var elbow := sh + Vector3(sx*0.251, 0.054, -0.052)
		K.vane(w, sh - Vector3(0, 0, 0.067), elbow - sh, Vector3.UP, 0.129, 0.029, dark, Color("#394e6a"))
		for j in 7:
			var t := j / 6.0
			var start := elbow - Vector3(sx*(0.063 + t*0.152), 0.025*t, 0.088*t)
			var axis := Vector3(sx*(0.302 - t*0.249), 0.129 - 0.085*t, -0.328 + t*0.19)
			K.vane(w, start, axis, Vector3.UP, 0.063, 0.015, Color("#364668"), Color("#241e32"))
		for j in 4:
			K.vane(w, sh + Vector3(sx*0.061*j, 0.018*j, 0.009), Vector3(sx*0.109, 0.026, -0.142), Vector3.UP, 0.056, 0.024, Color("#263144"), Color("#637299"))
	var t := k.part("tail")
	var ta: Vector3 = b.tail
	for sx: float in [-1.0, 1.0]:
		var dir := Vector3(sx * 0.35, 0.05, -1.0).normalized()
		K.vane(t, ta + Vector3(0, 0, 0.062), dir * 0.324, Vector3.UP, 0.063, 0.019, dark, Color("#262443"))


static func cloud_puppy(k: CritterKit) -> void:
	var white := K.glow(Color("#fffdf3"), 0.085)
	var shade := Color("#c2d8fa")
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
	var ruff := Vector3(hr, hr * 0.92, hr * 0.92)
	var head := K.blob(h, hc, ruff, white, shade, Basis.IDENTITY, 12, 20)
	K.paint(h, head, hc, ruff, Vector3(0.62, 0.26, 0.8), 0.87, Color("#8baae1"))
	for i in 5:
		var a := (i - 2) * 0.5
		K.ball(h, hc + Vector3(sin(a) * hr * 0.8, hr * 0.72 + cos(a) * 0.03, -hr * 0.15), hr * 0.32, white, 5, 9)
	for sx: float in [-1.0, 1.0]:
		var root := hc + Vector3(sx * hr * 0.7, hr * 0.44, -hr * 0.05)
		K.ear_long(h, root, Vector3(sx * 0.47, -1.0, 0.25), Vector3(sx, 0, 0.8), hr * 1.28, hr * 0.37, shade, Color("#c5d4fa"))
	var mc := hc + Vector3(0, -hr * 0.3, hr * 0.72)
	var mr := Vector3(hr * 0.45, hr * 0.32, hr * 0.32)
	K.blob(h, mc, mr, white)
	K.nose(h, mc + Vector3(0, mr.y * 0.45, K.front(mr, 0, mr.y * 0.45)), hr * 0.14, Color("#344989"))
	K.blob(h, mc + Vector3(0.0, -mr.y * 0.9, mr.z * 0.6), Vector3(hr * 0.12, hr * 0.06, hr * 0.12), Color("#f8a0b8"))
	K.face(h, hc, hr, {"eye": 0.28, "eye_x": 0.42, "eye_y": 0.18, "iris": Color("#5a8ad8"), "mouth_c": mc, "mouth_r": mr, "smile_w": 0.35})
	var t := k.part("tail")
	var ta := c + Vector3(0, 0.12, -r.z * 0.95)
	k.pivot("tail", ta)
	# The plume coils back over the haunches.
	var curl := [ta, ta + Vector3(0, 0.064, -0.108), ta + Vector3(0.024, 0.187, -0.11),
		ta + Vector3(0.055, 0.216, 0.002), ta + Vector3(0.067, 0.135, 0.048)]
	K.fluffy(t, curl, 0.075, shade, white, 0.68)
	K.ball(t, curl[2], 0.079, white, 5, 9)


static func luna_moth(k: CritterKit) -> void:
	var green := K.glow(Color("#8ce795"), 0.08)
	var edge := Color("#873668")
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
		var up := Vector3(-sx * 0.53, 1.0, 0).normalized()
		var fore := Vector3(sx, 0.53, 0.38).normalized()
		var fa := Vector3(sx * 0.03, 0.14, 0.06)
		K.bug_wing(w, fa, fore, 0.38, 0.17, edge, up)
		K.bug_wing(w, fa + up * 0.006 + fore * 0.02, fore, 0.34, 0.15, green, up)
		var hind := Vector3(sx, 0.53, -0.6).normalized()
		var ha := Vector3(sx * 0.03, 0.13, -0.01)
		K.bug_wing(w, ha + up * 0.003, hind, 0.3, 0.15, green, up)
		# The luna's four stained-glass eyespots sit flush with each tilted wing.
		for spot: Array in [[fa, fore, 0.204], [ha, hind, 0.161]]:
			var at: Vector3 = spot[0] + spot[1] * spot[2] + up * 0.015
			var basis := K.frame(up, spot[1])
			K.blob(w, at, Vector3(0.046, 0.006, 0.051), edge, edge, basis, 4, 12)
			K.blob(w, at + up * 0.003, Vector3(0.037, 0.006, 0.039), Color("#ffda6e"), edge, basis, 4, 12)
			K.blob(w, at + up * 0.007, Vector3(0.023, 0.006, 0.022), Color("#44264d"), edge, basis, 4, 10)
			K.blob(w, at + up * 0.012 + basis.x*0.007, Vector3(0.009, 0.003, 0.013), fur, fur, basis, 3, 8)
		var tip := ha + hind * 0.28
		var tail := K.smooth([tip, tip + Vector3(sx * 0.03, -0.01, -0.1), tip + Vector3(-sx * 0.01, -0.03, -0.2), tip + Vector3(sx * 0.03, -0.02, -0.28)], 3)
		K.sweep(w, tail, K.swell(tail.size(), 0.03, 0.024, 0.009, 0.3), green, Color("#f0d88a"), 8)
		K.vane(w, tail[4], tail[-1] - tail[4], up, 0.041, 0.011, green, Color("#fde79b"), 0.04)
		for j in 3:
			var root := Vector3(sx*0.022, 0.158, 0.116 - j*0.026)
			K.vane(m, root, Vector3(sx*0.055, 0.068, -0.037), Vector3.BACK, 0.023, 0.015, Color("#dbc793"), fur)


static func pegasus(k: CritterKit) -> void:
	var white := Color("#ecf0ff")
	var sky := Color("#739eee")
	var q := k.quad({"len": 0.85, "tall": 0.4, "wide": 0.34, "leg": 0.52, "leg_r": 0.06, "hooves": true, "hoof": K.glow(Color("#ffcf4a"), 0.5),
		"head": 0.22, "snout": 0.0, "neck": 0.28, "neck_r": 0.128, "col": white, "belly": Color("#acb9e5"),
		"face": {"iris": Color("#4a8ae8"), "smile": false}})
	var h := k.part("head")
	var hc: Vector3 = q.head
	var hr: float = q.hr
	K.ears(h, "point", hc + Vector3(hr * 0.42, hr * 0.72, -hr * 0.3), hr * 0.42, white, Color("#e8d8f0"), 0.25)
	var neck: Vector3 = q.neck
	var top := hc + Vector3(0, hr * 0.8, -hr * 0.4)
	var low := neck + Vector3(0, 0.06, -0.085)
	var violet := Color("#8c76dc")
	# A rounded equine muzzle with two nostrils above the smile.
	var muzzle := hc + Vector3(0, -0.124, 0.244)
	var radius := Vector3(0.144, 0.109, 0.132)
	K.blob(h, muzzle, radius, Color("#ecdce6"), Color("#cdbad7"), Basis.IDENTITY, 10, 18)
	K.smile(h, muzzle, radius, -0.022, 0.065, 0.015, 0.006, Color("#825477"))
	for side: float in [-1, 1]:
		K.patch(h, muzzle, radius, Vector3(side * 0.45, 0.28, 1), 0.022, Color("#6a4b6c"), Basis.IDENTITY, 0.41, 0.69)
		var hip := Vector3(side*0.081, q.cy, -0.227)
		K.blob(k.part("body"), hip, Vector3(0.104, 0.198, 0.145), white, Color("#bfbde5"), Basis(Vector3.RIGHT, -0.39))
		for i in 5:
			var root := top.lerp(low, i*0.244)
			var tip := root + Vector3(side * (0.127 - i*0.008), -0.187, -0.151)
			var lock := K.curve(root, root + Vector3(side*0.139, 0.026, -0.099), tip, 6)
			K.sweep(h, lock, K.swell(lock.size(), 0.036, 0.058, 0.009, 0.35), sky.lerp(violet, i*0.231), Color("#d4b4ff"), 9)
		var t: Vector3 = q.tail
		K.fluffy(k.part("tail"), [t, t + Vector3(side * 0.032, 0.058, -0.146),
			t + Vector3(side * 0.049, -0.18, -0.29), t + Vector3(side * 0.04, -0.435 + side*0.065, -0.33)], 0.08, sky if side == 1 else violet, Color("#deb5ff"))
	for i in [-1, 0, 1]:
		var root := top + Vector3(i*0.058, 0, 0.027)
		var fringe := K.curve(root, root + Vector3(0.012, 0.132, 0.125), hc + Vector3(i*0.052 + 0.033, 0.093 + absf(i)*0.042, 0.2), 9)
		K.sweep(h, fringe, K.swell(fringe.size(), 0.051, 0.061, 0.009, 0.42), sky, Color("#a392f6"), 10)
	# Great feathered wings, held up.
	var cy: float = q.cy
	var H: float = q.H
	var L: float = q.L
	var W: float = q.W
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := Vector3(sx * W * 0.32, cy + H * 0.35, L * 0.18)
		k.pivot(wname, sh)
		var tilt := Basis(Vector3.BACK, sx * 0.6)
		K.wing(k.part(wname), sh, sx, 0.95, 0.45, white, Color("#a39ceb"), 1.0, 6, tilt)
		_coverts(k.part(wname), sh, sx, tilt, 0.95, Color("#a5beef"), white)
