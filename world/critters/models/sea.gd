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


# Webs span the three forward toes of each foot.
static func _webbing(m: MeshKit, r: float, toe: float, col: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * r * 0.38, toe * 0.69, r * 0.12 + toe * 3.2)
		K.blob(m, foot, Vector3(2.75, 0.57, 2.35) * toe, col, col.darkened(0.15), Basis.IDENTITY, 4, 9)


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
		# Toes of the upturned hind paws and small fingers gripping the shell.
		for i in [-1, 0, 1]:
			var toe := c + Vector3(sx * 0.09 + i * 0.029, 0.16, -0.462)
			K.blob(m, toe, Vector3(0.02, 0.021, 0.052), brown.darkened(0.22), K.NONE, Basis(Vector3.RIGHT, 0.7), 4, 7)
			K.ball(m, c + Vector3(sx * 0.041, 0.189 + i * 0.015, 0.142), 0.017, brown.darkened(0.17), 3, 6)
	var shell := c + Vector3(0, 0.163, 0.136)
	for i in 5:
		var a := (i - 2) * 0.32
		var d := Vector3(sin(a), cos(a), 0.15).normalized()
		K.blob(m, shell + d * 0.049, Vector3(0.026, 0.061, 0.013), Color("#ed719a"), Color("#ffd0d8"), K.frame(d, Vector3.BACK), 4, 7)
	var t := k.part("tail")
	k.pivot("tail", c + Vector3(0, 0, -r.z * 0.9))
	K.blob(t, c + Vector3(0, 0.02, -0.52), Vector3(0.08, 0.035, 0.16), brown.darkened(0.15))
	# A round pale face looking up at you.
	k.pivot("head", c + Vector3(0, 0.05, 0.32))
	var h := k.part("head")
	var hc := c + Vector3(0, 0.12, 0.44)
	var hr := 0.15
	var head_r := Vector3(hr, hr * 0.92, hr * 0.92)
	var rng := K.blob(h, hc, head_r, brown, pale, Basis.IDENTITY, 12, 18)
	K.paint(h, rng, hc, head_r, Vector3(0, 0.1, 1), 1.27, pale)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, rng, hc, head_r, Vector3(0.52 * sx, 0.15, 1), 0.48, Color("#b28059"))
		for i in 3:
			K.patch(h, hc, head_r, Vector3(sx * (0.71 + 0.154 * i), -0.114, 0.72), 0.005, brown)
	K.forelock(h, hc, head_r, brown, 0.83)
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
	_webbing(k.part("body"), b.R, 0.022, Color("#ff9640"))
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	for sx: float in [-1.0, 1.0]:
		K.paint(h, b.head_rng, hc, b.head_r, Vector3(sx * 0.73, -0.11, 0.67), 0.92, Color("#fff9f0"))
		K.paint(h, b.head_rng, hc, b.head_r, Vector3(sx * 0.57, 0.15, 0.91), 0.37, Color("#e35a35"))
		K.patch(h, hc, b.head_r, Vector3(sx * 0.66, 0.42, 0.8), 0.022, black, Basis.IDENTITY, 0.26, 1.44)
	# The stripy triangle beak, with three little fish.
	var bill := h.verts.size()
	var b0 := hc + Vector3(0, -hr * 0.125, hr * 0.963)
	K.blob(h, b0, Vector3(hr * 0.282, hr * 0.5, hr * 0.19), Color("#7a8aa8"))
	K.blob(h, b0 + Vector3(0, -hr * 0.02, hr * 0.13), Vector3(hr * 0.278, hr * 0.482, hr * 0.095), Color("#ffd23a"))
	K.blob(h, b0 + Vector3(0, -hr * 0.06, hr * 0.32), Vector3(hr * 0.22, hr * 0.42, hr * 0.3), Color("#ff6a2a"), Color("#ff8a3a"), Basis(Vector3.RIGHT, 0.35), 8, 12)
	(h as K.AnimalPart).coat(bill, K.Finish.LEATHER)
	for i in 3:
		var p := b0 + Vector3(0.012 * (i - 1), -hr * (0.32 + i * 0.12), hr * (0.36 - i * 0.03))
		var d := 1.0 if i % 2 == 0 else -1.0
		K.blob(h, p, Vector3(0.075, 0.016, 0.02), Color("#c8d4e2"), Color("#eef2f8"), Basis(Vector3.BACK, d * 0.25), 5, 9)
		K.blob(h, p + Vector3(-d * 0.08, -0.02, 0), Vector3(0.008, 0.025, 0.018), Color("#9aaabc"), K.NONE, Basis(Vector3.BACK, d * 0.25), 3, 6)
		K.bead(h, p + Vector3(d * 0.055, 0.013, 0.016), Vector3(0, 0, 1), 0.006)


static func manta_ray(k: CritterKit) -> void:
	var navy := Color("#2e3c5e")
	var white := Color("#f4f6fa")
	var m := k.part("body")
	var c := Vector3(0, 0.12, 0)
	var r := Vector3(0.364, 0.125, 0.51)
	var skin := K.blob(m, c, r, navy, white, Basis.IDENTITY, 12, 20)
	K.paint(m, skin, c, r, Vector3.DOWN, 1.39, white)
	for sx: float in [-1.0, 1.0]:
		# Pale shoulder chevrons and the two rolled feeding fins.
		for j in 3:
			var dir := Vector3(sx * (0.16 + j * 0.29), 0.48, 0.68 - j * 0.15)
			K.patch(m, c, r, dir, 0.053 - 0.004 * j, white, Basis.IDENTITY, 0.25, 1.53)
		var base := c + Vector3(sx * 0.192, -0.025, 0.321)
		var curl := K.curve(base, base + Vector3(sx * 0.128, -0.077, 0.211), base + Vector3(sx * 0.021, 0.009, 0.289), 9)
		K.sweep(m, curl, K.taper(9, 0.063, 0.026), navy, Color("#7f9cb8"), 10)
		K.eye(m, c + Vector3(sx * 0.183, 0.051, 0.39), Vector3(sx * 0.57, 0.27, 1), 0.059, Color("#448cd3"))
		var wname := "wing_r" if sx > 0 else "wing_l"
		var sh := c + Vector3(sx * 0.234, 0.0, 0.0)
		k.pivot(wname, sh)
		var w := k.part(wname)
		var dir := Vector3(sx, 0.22, -0.38).normalized()
		K.vane(w, sh - dir * 0.21, dir * 1.04, Vector3.UP, 0.35, 0.084, navy, Color("#618bc0"), -0.109)
		for i in w.verts.size():
			var pale := 1.0 - smoothstep(-0.9, -0.15, w.normals[i].y)
			w.colors[i] = w.colors[i].lerp(white, pale)
	K.smile(m, c, r, -0.023, 0.262, 0.017, 0.015)
	K.vane(m, c + Vector3(0, 0.056, -0.34), Vector3(0, 0.11, -0.15), Vector3.RIGHT, 0.074, 0.022, navy, navy.lightened(0.12))
	var t := k.part("tail")
	k.pivot("tail", c + Vector3(0, 0, -r.z))
	var tail := K.smooth([c + Vector3(0, 0, -r.z * 0.9), c + Vector3(0, 0.0, -0.6), c + Vector3(0.04, -0.02, -0.85)], 3)
	K.sweep(t, tail, K.taper(tail.size(), 0.03, 0.01), navy, K.NONE, 6)


# Both large swimmers need a broad, low snout and a tapered tail stock.
# Map the strokes and facial landmarks through the same profile as the skin.
static func _profile(c: Vector3, r: Vector3, d: Vector3) -> Vector3:
	var width := 1.0 + 0.42 * minf(d.z, 0.0)
	var length := 1.4 + (0.4 * d.z if d.z < 0.0 else -0.4 * d.z * d.z)
	return c + r * Vector3(d.x * width, d.y * width, d.z * length)


static func _swimmer(m: MeshKit, c: Vector3, r: Vector3, top: Color, belly: Color, iris: Color) -> void:
	var rot := Basis(Vector3.RIGHT, PI * 0.5)
	var body := K.blob(m, c, Vector3(r.x, r.z, r.y), top, top, rot, 28, 28)
	for i in range(body.x, body.y):
		var d := (m.verts[i] - c) / r
		m.verts[i] = _profile(c, r, d)
		var width := 1.0 + 0.42 * minf(d.z, 0.0)
		var slope := 1.4 + (0.8 * d.z if d.z < 0.0 else -1.2 * d.z * d.z)
		var nz := d.z - (0.42 * (1.0 - d.z * d.z) / width if d.z < 0.0 else 0.0)
		m.normals[i] = (Vector3(d.x / width, d.y / width, nz / slope) / r).normalized()
		m.colors[i] = belly.lerp(top, smoothstep(-0.48, -0.22, d.y))
	# A curved lip which follows the flattened front even at the corners.
	var pts := []
	for i in 21:
		var x := (i - 10) * 0.063
		var y := -0.367 + 0.44 * x * x
		pts.append(_profile(c, r, Vector3(x, y, sqrt(1.0 - x * x - y * y))))
	K.chain(m, pts, 0.012, 0.012, Color("#27273d"), K.NONE, 7)
	for s: float in [-1.0, 1.0]:
		var cheek := _profile(c, r, Vector3(s * 0.763, 0.075, 0.642))
		var gaze := Vector3(s * 0.626, 0.086, 1).normalized()
		K.eye(m, cheek - gaze * 0.014, gaze, 0.064, iris)


static func whale_shark(k: CritterKit) -> void:
	var blue := Color("#426d97")
	var m := k.part("body")
	var c := Vector3(0, 0.26, 0)
	var r := Vector3(0.34, 0.26, 0.95)
	_swimmer(m, c, r, blue, Color("#dbf4ff"), Color("#915f35"))
	var fin := blue.darkened(0.15)
	K.vane(m, c + Vector3(0, 0.18, -0.08), Vector3(0, 0.276, -0.158), Vector3.RIGHT, 0.128, 0.034, fin, blue)
	K.vane(m, c + Vector3(0, 0.09, -0.673), Vector3(0, 0.133, -0.111), Vector3.RIGHT, 0.054, 0.022, fin, blue)
	var t := k.part("tail")
	var root := c + Vector3(0, 0, -0.86)
	k.pivot("tail", root)
	K.limb(t, root, root + Vector3(0, 0, -0.182), 0.102, 0.06, blue)
	for sx: float in [-1.0, 1.0]:
		var height := 0.43 if sx > 0 else -0.296
		K.vane(t, root + Vector3(0, 0, -0.134), Vector3(0, height, -0.248), Vector3.RIGHT, 0.099, 0.029, fin, blue.lightened(0.26))
		K.vane(m, c + Vector3(sx * 0.24, -0.108, 0.22), Vector3(sx * 0.41, -0.083, -0.356), Vector3.UP, 0.121, 0.031, blue, fin)
		# Rows of white stars along the back and five curved gill slits.
		for j in 4:
			var a := 0.21 + j * 0.397
			for i in 10:
				var z := -0.75 + i * 0.17 + 0.05 * (j % 2)
				if j == 3 and z > 0.15 and z < 0.48:
					continue
				var d := Vector3(sx * sin(a), cos(a), 0) * sqrt(1.0 - z * z) + Vector3.BACK * z
				var hit := _profile(c, r, d)
				var radius := 0.021 + 0.003 * cos(i + j)
				K.blob(m, hit, Vector3(radius, radius * 0.39, radius), Color("#f4ffff"), K.NONE, K.frame(d, Vector3.BACK), 3, 6)
		for j in 5:
			var pts := []
			for i in 6:
				var y := -0.27 + i * 0.119
				var z := 0.222 + j * 0.045 + 0.24 * y * y
				pts.append(_profile(c, r, Vector3(sx * sqrt(1.0 - y * y - z * z), y, z)))
			K.chain(m, pts, 0.009, 0.004, Color("#27446a"), K.NONE, 5)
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
	_swimmer(m, c, r, grey, white, Color("#4685be"))
	# Ventral throat pleats wrap around the jaw. Tubercles follow the rostrum.
	for i in range(-4, 5):
		var pleat := []
		for j in 12:
			var angle := 0.13 + j * 0.088
			var x := i * (0.147 - 0.006 * j)
			var d := Vector3(x, -cos(angle) * sqrt(1.0 - x * x), sin(angle) * sqrt(1.0 - x * x))
			pleat.append(_profile(c, r, d))
		K.chain(m, pleat, 0.004, 0.006, Color("#8ea2bc"), K.NONE, 5)
	for i in [-1, 0, 1]:
		for j in 4:
			var x: float = i * (0.34 + 0.07 * j)
			var y := 0.21 + j * 0.124
			var p := _profile(c, r, Vector3(x, y, sqrt(1.0 - x * x - y * y)))
			K.ball(m, p, 0.023, grey.lightened(0.158), 4, 7)
	K.vane(m, c + Vector3(0, 0.203, -0.379), Vector3(0, 0.141, -0.224), Vector3.RIGHT, 0.061, 0.033, grey, grey.lightened(0.1))
	# Long white flippers with bumpy front edges.
	for sx: float in [-1.0, 1.0]:
		var sh := c + Vector3(sx * 0.28, -0.12, 0.38)
		var dir := Vector3(sx, -0.3, -0.4).normalized()
		var fb := K.frame(dir, Vector3(0, 1, 0.3))
		K.blob(m, sh + dir * 0.4, Vector3(0.12, 0.42, 0.035), white, white.darkened(0.05), fb, 6, 12)
		for j in 3:
			K.ball(m, sh + dir * (0.18 + j * 0.2) + fb.x * sx * 0.092, 0.028, white, 4, 7)
	var t := k.part("tail")
	var t0 := c + Vector3(0, 0, -r.z * 0.8)
	k.pivot("tail", t0)
	var end := c + Vector3(0, 0.04, -r.z * 1.3)
	var spine := K.curve(t0, t0.lerp(end, 0.52) + Vector3.DOWN * 0.065, end, 7)
	K.sweep(t, spine, K.taper(7, 0.17, 0.08), grey, grey.lightened(0.1), 16)
	for side: float in [-1.0, 1.0]:
		K.vane(t, end + Vector3(-side * 0.04, 0, 0.065), Vector3(side * 0.564, 0.103, -0.265), Vector3.UP,
				0.168, 0.041, grey, grey.lightened(0.2), -0.066)


static func flying_fish(k: CritterKit) -> void:
	var blue := Color("#3a7ad8")
	var f := k.fish({"r": Vector3(0.1, 0.11, 0.32), "col": blue, "belly": Color("#e8f0f8"), "tail": 0.17, "side_fin": 0.0,
		"back_fin": false, "fin_col": blue.lightened(0.2), "face_r": 0.9, "face": {"eye": 0.38}})
	var c: Vector3 = f.c
	var glass := K.glow(Color("#7fc7f4"), 0.074)
	var m := k.part("body")
	K.paint(m, f.body_rng, c, f.r, Vector3.UP, 1.45, Color("#154690"), Basis.IDENTITY, 0.66)
	K.paint(m, f.body_rng, c, f.r, Vector3.DOWN, 1.48, Color("#d5faff"))
	for side: float in [-1.0, 1.0]:
		var line := []
		for j in 13:
			var a := 0.74 + j * 0.153
			line.append(c + f.r * Vector3(side * sin(a), 0.0, cos(a)))
		K.chain(m, line, 0.006, 0.003, Color("#6cfff5"), K.NONE, 5)
	for sx: float in [-1.0, 1.0]:
		var wname := "wing_r" if sx > 0 else "wing_l"
		var at := c + Vector3(sx * 0.06, 0.03, 0.12)
		k.pivot(wname, at)
		var w := k.part(wname)
		var dir := Vector3(sx, 0.18, -0.4).normalized()
		var up := Vector3(-sx * 0.15, 1, 0).normalized()
		K.bug_wing(w, at, dir, 0.44, 0.13, glass, up)
		var border := []
		for j in 11:
			var a := j * PI / 10.0
			border.append(at + K.frame(dir, up) * Vector3(sx * 0.13 * sin(a), 0.22 * (1.0 - cos(a)), 0))
		K.chain(w, border, 0.01, 0.005, blue, K.NONE, 6)
		for j in 3:
			var d2 := (dir + Vector3(0, 0, (j - 1) * 0.2)).normalized()
			K.limb(w, at + Vector3(0, 0.008, 0), at + d2 * 0.4 + Vector3(0, 0.008, 0), 0.004, 0.003, blue, 4)
		K.bug_wing(k.part("body"), c + Vector3(sx * 0.05, -0.04, -0.12), Vector3(sx, 0.05, -0.6).normalized(), 0.2, 0.07, glass, Vector3.UP)


static func albatross(k: CritterKit) -> void:
	var white := Color("#fbfbfd")
	var dark := Color("#3a3a46")
	var b := k.bird({"r": 0.26, "leg": 0.05, "col": white, "belly": white, "upright": 0.3, "head": 0.18, "beak_col": Color("#f4c8a0"),
		"beak_len": 0.24, "beak_r": 0.207, "shape": Vector3(0.76, 0.84, 1.33), "wings": false, "tail": 0.14, "tail_col": dark, "leg_col": Color("#f0b0b8"), "leg_r": 0.02,
		"face": {"iris": Color("#1a1418")}})
	var h := k.part("head")
	var hc: Vector3 = b.head
	var hr: float = b.hr
	_webbing(k.part("body"), b.R, 0.02, Color("#f2a88f"))
	var tip: Vector3 = (b.beak as Vector3) + Vector3(0, -0.018, 0.24)
	K.cone(h, tip + Vector3(0, 0.012, -0.02), tip + Vector3(0, -0.03, 0.015), 0.016, Color("#e8a878"), 6)
	for sx: float in [-1.0, 1.0]:
		var brow := []
		for j in 6:
			var a := 0.32 + j * 0.23
			brow.append(K.on_blob(hc, b.head_r, Vector3(sx * sin(a), 0.36 - 0.072 * j, cos(a)))[0])
		K.chain(h, brow, 0.017, 0.004, dark, K.NONE, 6)
		var wname := "wing_r" if sx > 0 else "wing_l"
		var wa: Vector3 = b.wing_at
		var sh: Vector3 = b.c + b.tilt * Vector3(sx * wa.x, wa.y, wa.z)
		# A long, continuous soaring wing with layered black primaries.
		var w := k.part(wname)
		var elbow := sh + Vector3(sx * 0.49, 0.129, -0.031)
		K.vane(w, sh - Vector3(sx * 0.108, 0, 0.02), Vector3(sx * 1.02, 0.169, -0.069), Vector3.UP, 0.19, 0.047, white, dark)
		K.vane(w, sh + Vector3(-sx * 0.037, -0.014, -0.12), Vector3(sx * 0.89, 0.174, -0.059), Vector3.UP, 0.111, 0.03, dark, dark)
		for j in 5:
			K.vane(w, elbow, Vector3(sx * (0.761 - 0.048 * j), 0.056 - j * 0.009, 0.084 - j * 0.091),
					Vector3.UP, 0.079, 0.024, Color("#686576"), dark, -0.026)


static func nessie(k: CritterKit) -> void:
	var green := Color("#5ab87a")
	var dark := Color("#3a8a5a")
	var m := k.part("body")
	# Three humps above the water, then a curly tail tip.
	for i in 3:
		var z0 := -0.077 - i * 0.411
		var s := 1.0 - i * 0.18
		var hump := K.smooth([Vector3(0, 0.05, z0), Vector3(0, 0.22 * s, z0 - 0.08), Vector3(0, 0.3 * s, z0 - 0.18), Vector3(0, 0.22 * s, z0 - 0.28), Vector3(0, 0.05, z0 - 0.36)], 3)
		K.sweep(m, hump, K.swell(hump.size(), 0.1 * s, 0.14 * s, 0.1 * s, 0.5), green, K.NONE, 12)
		var top: Vector3 = hump[hump.size() / 2]
		for sx: float in [-1.0, 1.0]:
			for j in 3:
				var d := Vector3(sx * 0.115, 0.063, 0.056 - j * 0.056)
				K.ball(m, top + d * s, 0.024 * s, Color("#b8e494"), 4, 7)
		K.vane(m, top + Vector3.UP * 0.12 * s, Vector3(0, 0.114, -0.086) * s, Vector3.RIGHT,
				0.06 * s, 0.026 * s, dark, Color("#55d2ab"))
	k.pivot("tail", Vector3(0, 0.05, -1.4))
	var tail := K.smooth([Vector3(0, 0.05, -1.32), Vector3(0.04, 0.18, -1.5), Vector3(0.12, 0.26, -1.48), Vector3(0.16, 0.2, -1.4)], 3)
	K.sweep(k.part("tail"), tail, K.taper(tail.size(), 0.07, 0.03), green, K.NONE, 10)
	for sx: float in [-1.0, 1.0]:
		K.blob(m, Vector3(sx * 0.24, 0.06, 0.12), Vector3(0.16, 0.03, 0.08), green.darkened(0.05), green.darkened(0.1), Basis(Vector3.UP, sx * 0.5), 5, 10)
	# The long neck rising up out of the loch.
	k.pivot("head", Vector3(0, 0.1, 0.15))
	var h := k.part("head")
	var neck := K.smooth([Vector3(0, 0.05, 0.12), Vector3(0, 0.4, 0.28), Vector3(0, 0.8, 0.3), Vector3(0, 1.05, 0.4), Vector3(0, 1.12, 0.52)], 4)
	var start := h.verts.size()
	K.sweep(h, neck, K.taper(neck.size(), 0.176, 0.113), green, K.NONE, 16)
	# Pale throat blends into the jaw. The dark dorsal crest follows the neck.
	for i in range(start, h.verts.size()):
		var facing := h.normals[i].dot(Vector3(0, -0.36, 0.94))
		h.colors[i] = green.lerp(Color("#edecad"), smoothstep(0.48, 0.85, facing))
	for j in range(4, 14, 2):
		var p: Vector3 = neck[j] - Vector3.BACK * 0.11
		K.vane(h, p, Vector3(0, 0.082, -0.114), Vector3.RIGHT, 0.052, 0.019, dark, Color("#55d2ab"))
	var hc := Vector3(0, 1.15, 0.6)
	var hr := 0.175
	var head_r := Vector3(hr, hr * 0.82, hr * 1.12)
	K.blob(h, hc, head_r, green, Color("#bfe8a8"))
	for sx: float in [-1.0, 1.0]:
		for j in 3:
			K.patch(h, hc, head_r, Vector3(sx, 0.24 - j * 0.16, 0.34 - j * 0.21), 0.018, Color("#f2f2ab"))
		var stalk := hc + Vector3(sx * hr * 0.35, hr * 0.7, -hr * 0.3)
		K.limb(h, stalk, stalk + Vector3(sx * 0.02, 0.07, -0.01), 0.018, 0.016, green, 6)
		K.ball(h, stalk + Vector3(sx * 0.02, 0.08, -0.01), 0.026, dark, 4, 7)
		K.ball(h, hc + Vector3(sx * hr * 0.25, hr * 0.15, head_r.z * 0.97), 0.01, Color("#2a4a34"), 3, 6)
	K.face(h, hc, hr, {"head_r": head_r, "eye": 0.3, "eye_x": 0.5, "eye_y": 0.25, "iris": Color("#3a2a1a"), "mouth_y": -0.3, "smile_w": 0.4})


# Horizontal slices through the withers and poll share one skin. The shoulder
# is broad and low, the crest curves forward under the animated head.
static func _horse_section(t: float) -> Vector3:
	var rise := smoothstep(-0.46, 0.44, t)
	var poll := smoothstep(0.31, 0.83, t)
	var width := 0.248 - 0.086 * rise + 0.037 * poll
	var depth := 0.363 - 0.189 * rise + 0.058 * poll
	var spine := 0.077 + 0.137 * rise + 0.065 * poll
	return Vector3(width, depth, spine)


static func hippocampus(k: CritterKit) -> void:
	var teal := Color("#3cc0a8")
	var pale := Color("#b8f0e0")
	var gold := Color("#ffd04a")
	var m := k.part("body")
	var c := Vector3(0, 0.686, 0)
	var height := 0.427
	var chest := K.blob(m, c, Vector3(1, height, 1), teal, pale, Basis.IDENTITY, 28, 22)
	for i in range(chest.x, chest.y):
		var p := m.verts[i] - c
		var t := p.y / height
		var section := _horse_section(t)
		var slope := (_horse_section(t + 0.001) - _horse_section(t - 0.001)) * 500.0
		m.verts[i] = c + Vector3(p.x * section.x, p.y, section.z + p.z * section.y)
		var nx := p.x / section.x
		var nz := p.z / section.y
		var ny := (t - nx * p.x * slope.x - nz * (p.z * slope.y + slope.z)) / height
		m.normals[i] = Vector3(nx, ny, nz).normalized()
		var bib := smoothstep(0.63, 0.91, p.z - 0.22 * t)
		m.colors[i] = teal.darkened(0.17 * maxf(0, -p.z)).lerp(pale, bib * 0.88)

	# Rounded shoulders, bent knees, slim cannons and tipped golden hooves.
	for sx: float in [-1.0, 1.0]:
		for j in 4:
			var t := -0.02 - j * 0.1
			var section := _horse_section(t)
			var z := -0.29 - j * 0.151
			var x := sx * sqrt(1.0 - z * z - t * t)
			var p := c + Vector3(x * section.x, height * t, section.z + z * section.y)
			K.blob(m, p, Vector3(0.35, 1, 1) * (0.031 - j * 0.004), pale, pale, Basis(Vector3.UP, -sx * z), 5, 8)
		var stride := 0.5 + 0.5 * sx
		var shoulder := Vector3(sx * 0.113, 0.58, 0.192)
		var elbow := Vector3(sx * 0.148, 0.408 + stride * 0.038, 0.204)
		var knee := Vector3(sx * 0.137, 0.285 + stride * 0.066, 0.326 + stride * 0.096)
		var ankle := Vector3(sx * 0.131, 0.13 + stride * 0.085, 0.272 + stride * 0.096)
		var foot := ankle + Vector3(0, -0.061, 0.039)
		var leg := K.smooth([shoulder, elbow, knee, ankle, foot], 3)
		K.sweep(m, leg, [0.11, 0.103, 0.089, 0.073, 0.069, 0.061, 0.056, 0.043, 0.039, 0.044, 0.047, 0.042, 0.04],
				teal, pale, 12)
		var tilt := Basis(Vector3.RIGHT, 0.14 + stride * 0.28)
		var boot := m.verts.size()
		m.cylinder(Transform3D(tilt * Basis.from_scale(Vector3(1, 1, 1.28)), foot - tilt.y * 0.024 + tilt.z * 0.012),
				0.064, 0.05, 0.068, 14, Color("#d99736"), true, 2, gold)
		K.blob(m, foot + tilt.y * 0.041 + tilt.z * 0.009, Vector3(0.054, 0.021, 0.065), gold.lightened(0.26), gold, tilt, 5, 12)
		(m as K.AnimalPart).coat(boot, K.Finish.LEATHER)

	var tail := k.part("tail")
	var root := Vector3(0, 0.511, -0.056)
	k.pivot("tail", root)
	var line := K.smooth([root, Vector3(0, 0.341, -0.415), Vector3(0, 0.185, -0.695), Vector3(0, 0.229, -0.979), Vector3(0, 0.431, -1.098)], 5)
	K.sweep(tail, line, K.taper(line.size(), 0.207, 0.053), teal, K.NONE, 18, Color("#269c92"), 4)
	for s: float in [-1.0, 1.0]:
		var axis := Vector3(0, 0.12 + s * 0.216, -0.217 + s * 0.124)
		K.vane(tail, line[-1] - axis * 0.121, axis * 1.14, Vector3.RIGHT, 0.101, 0.028,
				Color("#e99f31"), K.glow(gold, 0.23), 0.019)

	var hc := Vector3(0, 1.029, 0.416)
	k.pivot("head", hc - Vector3.BACK * 0.097)
	var h := k.part("head")
	var hr := 0.19
	var head_r := Vector3(hr, hr * 0.92, hr * 0.99)
	var face := K.blob(h, hc, head_r, teal, pale, Basis.IDENTITY, 16, 28)
	K.paint(h, face, hc, head_r, Vector3(0, 0.61, 1), 0.35, pale)
	# Sloping nasal bridge between the cheeks, ending in a soft, broad muzzle.
	var mc := hc + Vector3(0, -0.107, 0.235)
	var mr := Vector3(0.101, 0.078, 0.085)
	var bridge := K.curve(hc + Vector3(0, 0.009, 0.074), hc + Vector3(0, -0.014, 0.175), mc, 11)
	K.sweep(h, bridge, K.taper(11, 0.117, 0.08), teal, pale, 16)
	K.blob(h, mc, mr, pale, Color("#90dcc9"), Basis.IDENTITY, 12, 18)
	for sx: float in [-1.0, 1.0]:
		K.patch(h, mc, mr, Vector3(sx * 0.54, 0.26, 1), 0.015, Color("#186155"), Basis.IDENTITY, 0.52, 0.79)
	K.ears(h, "point", hc + Vector3(hr * 0.49, hr * 0.68, -hr * 0.22), hr * 0.65, teal, K.glow(gold, 0.2), 0.34)
	K.face(h, hc, hr, {"head_r": head_r, "iris": Color("#1a5aa8"), "eye": 0.26, "eye_x": 0.57,
			"eye_y": 0.195, "look": 0.544, "blush_x": 0.74, "smile": false})
	K.smile(h, mc, mr, -0.019, 0.114, 0.014, 0.006)
	# The dorsal mane stays with the arch. The forelock turns with the ears.
	for i in 9:
		var t := 0.8 - i * 0.122
		var section := _horse_section(t)
		var root_z := section.z - section.y * sqrt(1.0 - t * t)
		var at := c + Vector3(0, t * height, root_z + 0.059)
		K.vane(m, at, Vector3(0, 0.137 - 0.015 * i, -0.253 + 0.012 * i), Vector3.RIGHT, 0.065, 0.033,
				Color("#e5993b"), K.glow(gold, 0.25), 0.036)
	K.forelock(h, hc, head_r, gold, 1.59)


static func selkie(k: CritterKit) -> void:
	var grey := K.glow(Color("#9aa4ba"), 0.1)
	var belly := Color("#d8dee8")
	var spark := K.glow(Color("#bff0ff"), 1.0)
	var m := k.part("body")
	var c := Vector3(0, 0.22, -0.1)
	var r := Vector3(0.24, 0.21, 0.5)
	var tilt := Basis(Vector3.RIGHT, -0.22)
	var body := K.blob(m, c, r, grey, belly, tilt, 14, 24)
	K.paint(m, body, c, r, Vector3.DOWN, 1.58, Color("#fff8e8"), tilt)
	# Dark spots, and magic sparkles that give her away.
	for sx: float in [-1.0, 1.0]:
		for d: Vector3 in [Vector3(0.5, 0.75, 0.1), Vector3(0.6, 0.5, -0.4), Vector3(0.35, 0.8, -0.65), Vector3(0.75, 0.35, 0.3)]:
			K.patch(m, c, r, Vector3(d.x * sx, d.y, d.z + sx * 0.08), 0.04, Color("#5a6278"), tilt)
		for d: Vector3 in [Vector3(0.2, 0.95, 0.25), Vector3(0.55, 0.7, -0.15), Vector3(0.25, 0.9, -0.45)]:
			var hit := K.on_blob(c, r, Vector3(d.x * sx, d.y, d.z - sx * 0.1), tilt)
			K.star(m, (hit[0] as Vector3) + (hit[1] as Vector3) * 0.01, hit[1], 0.05, spark)
	# One flipper up in a wave, the other down; flippers at the back.
	var shoulder := c + Vector3(0.132, 0.07, 0.273)
	var wave := Vector3(0.232, 0.328, 0.089)
	K.vane(m, shoulder, wave, Vector3.BACK, 0.099, 0.043, grey, grey.darkened(0.15))
	for j: int in [-1, 0, 1]:
		var root := shoulder + wave * 0.71
		var finger := wave * 0.331 + Vector3(0.049, -0.03, 0.0) * j
		K.vane(m, root, finger, Vector3.BACK, 0.033, 0.022, grey, grey.darkened(0.26))
	K.blob(m, c + Vector3(-0.20, -0.095, 0.26), Vector3(0.19, 0.045, 0.08), grey, grey, Basis(Vector3.UP, -0.5), 5, 9)
	var t := k.part("tail")
	k.pivot("tail", c + Vector3(0, -0.08, -0.45))
	for sx: float in [-1.0, 1.0]:
		K.vane(t, c + Vector3(sx * 0.032, -0.089, -0.4), Vector3(sx * 0.12, -0.066, -0.324),
				Vector3.UP, 0.102, 0.041, grey, grey.darkened(0.3))
	# Head up on a short neck, big dark seal eyes and whiskers.
	var neck0 := c + Vector3(0, 0.14, 0.32)
	k.pivot("head", neck0)
	var h := k.part("head")
	var hc := Vector3(0, 0.6, 0.4)
	var hr := 0.19
	var head_r := Vector3(hr, hr * 0.9, hr * 0.95)
	var neck := K.curve(neck0, neck0 + Vector3(0, 0.19, 0.048), hc, 9)
	var base := h.verts.size()
	K.sweep(h, neck, K.taper(9, 0.193, 0.136), grey, K.NONE, 16)
	for i in range(base, h.verts.size()):
		h.colors[i] = grey.lerp(belly, smoothstep(0.2, 0.84, h.normals[i].z))
	var mask := K.blob(h, hc, head_r, grey, belly, Basis.IDENTITY, 14, 24)
	for sx: float in [-1.0, 1.0]:
		K.paint(h, mask, hc, head_r, Vector3(sx * 0.45, 0.14, 0.9), 0.59, Color("#69617a"))
		for i in 3:
			K.patch(h, hc, head_r, Vector3(sx, 0.48 - 0.21 * i, 0.25 - 0.18 * i), 0.016 - i * 0.002, Color("#646a87"))
	var mc := hc + Vector3(0, -hr * 0.3, hr * 0.75)
	var mr := Vector3(hr * 0.42, hr * 0.3, hr * 0.28)
	K.blob(h, mc, mr, Color("#fff8ea"), belly)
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
	var mantle := Vector3(hr, hr * 1.12, hr * 1.02)
	K.paint(m, t.body_rng, hc, mantle, Vector3.UP, 1.476, Color("#622ea0"), rot, 1.04)
	for side: float in [-1.0, 1.0]:
		# Paired swimming fins and luminous dots around the mantle.
		var fin := hc + Vector3(side * 0.26, 0.27, -0.079)
		K.vane(m, fin, Vector3(side * 0.238, 0.169, -0.292), Vector3.UP, 0.176, 0.065, col, Color("#ff8ac8"), 0.135)
		for j in 5:
			K.patch(m, hc, mantle, Vector3(side * (0.19 + 0.2 * j), 0.97, 0.72 - j * 0.104),
					0.028 - j * 0.003, K.glow(Color("#faffe1"), 0.33), rot)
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
		K.vane(m, crown, dir * 0.51, Vector3.UP, 0.117, 0.022, Color("#268755"), Color("#99d044"), 0.269)
	for i in 3:
		var a := TAU * i / 3.0
		K.ball(m, crown + Vector3(cos(a) * 0.04, -0.05, sin(a) * 0.04), 0.035, Color("#7a4a2a"), 4, 7)
	# Four big flippers.
	for sx: float in [-1.0, 1.0]:
		var shoulder := Vector3(sx * 0.451, 0.08, 0.455)
		var axis := Vector3(sx * 0.754, 0.015, 0.435)
		K.vane(m, shoulder, axis, Vector3.UP, 0.216, 0.078, skin, Color("#3c7067"), 0.042)
		for j in 4:
			var p := shoulder + axis * (0.4 + j * 0.12)
			K.blob(m, p + Vector3.UP * (0.105 - j * 0.009), Vector3(0.047, 0.015, 0.046), Color("#c2d890"), skin, Basis.IDENTITY, 4, 8)
		K.blob(m, Vector3(sx * 0.72, 0.06, -0.75), Vector3(0.22, 0.05, 0.12), skin, skin.darkened(0.1), Basis(Vector3.UP, sx * 0.6), 5, 10)
	# A wise old head with sleepy eyelids and a seaweed beard.
	k.pivot("head", Vector3(0, 0.15, 0.9))
	var h := k.part("head")
	var hc := Vector3(0, 0.3, 1.22)
	var hr := 0.26
	var head_r := Vector3(hr, hr * 0.85, hr * 1.05)
	K.limb(h, Vector3(0, 0.12, 0.8), hc + Vector3(0, -0.05, -0.12), 0.2, 0.18, skin, 10)
	K.blob(h, hc, head_r, skin, Color("#ffe4b4"), Basis.IDENTITY, 12, 20)
	for sx: float in [-1.0, 1.0]:
		K.patch(h, hc, head_r, Vector3(sx * 0.12, 0.037, 1), 0.013, Color("#304945"))
		for j in 4:
			K.patch(h, hc, head_r, Vector3(sx * (0.51 + 0.188 * j), 0.66 - j * 0.087, 0.47 - j * 0.272),
					0.037 - j * 0.003, Color("#486456"))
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
