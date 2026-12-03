class_name SchoolDiorama
extends Node3D
## Miss Whiskers' three classes as little toy scenes for the menus (see UiStage):
##   class:<id>         the whole class, playing by itself (the class picker)
##   class:<id>:<0-2>   one how-to-play step, posed for its picture
## Nothing here runs any game logic.

const RED := Color(0.97, 0.26, 0.30)
const AMBER := Color(1.0, 0.80, 0.18)
const GREEN := Color(0.24, 0.90, 0.46)
const TILES := [Color(0.95, 0.34, 0.40), Color(0.30, 0.66, 0.98), Color(1.0, 0.80, 0.22), Color(0.32, 0.82, 0.50)]

var class_id := "stop_go"
var step := -1
## What the camera should fit (the kittens' own boxes are no use for that).
var frame_box := AABB()

var _t := 0.0
var _lamps: Array[StandardMaterial3D] = []
var _cat: Kitten
var _teacher: Kitten
var _pads: Array[Node3D] = []
var _board_mat: StandardMaterial3D
var _emblems: Array[Node3D] = []
var _spin: Node3D

static var _emblem_meshes: Array[ArrayMesh] = []


func _ready() -> void:
	match class_id:
		"copy_teacher":
			_copy_teacher()
		"color_dash":
			_color_dash()
		_:
			_stop_go()
	if step < 0:
		var mk := MeshKit.new()
		var accent: Color = {"stop_go": UiTheme.MINT, "copy_teacher": UiTheme.LAVENDER}.get(class_id, UiTheme.AQUA)
		for k in 7:
			var a := TAU * float(k) / 7.0
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 2.6, -1.7 + 0.2 * float(k % 2), sin(a) * 2.1)), 1.25, Color.WHITE, 8, 14, 0.02, float(k), 0.66, accent.lerp(Color.WHITE, 0.72))
		var cl := mk.make_instance(self, "Cloud", false)
		cl.material_override = RaceDiorama._cloud_mat()
		cl.set_meta("keep_mat", true)
	RaceCourses.toyify(self)
	pose(0.0)


func _process(delta: float) -> void:
	_t += delta
	pose(_t)


# ---------------------------------------------------------------------------
# Pieces
# ---------------------------------------------------------------------------

## A rounded cushion lying on the ground: straight sides, a soft rolled edge.
static func pad(mk: MeshKit, xf: Transform3D, half: Vector2, h: float, bevel: float, col: Color, side := Color(0, 0, 0, 0), power := 6.0) -> void:
	var n := 40
	var lip := side if side.a > 0.0 else col.darkened(0.22)
	var rings := [[0.0, 0.0, 0.0, lip], [0.0, h - bevel, 0.0, lip], [bevel * 0.30, h - bevel * 0.30, 0.7, col.lightened(0.22)], [bevel, h, 1.0, col]]
	var idx: Array = []
	for r in rings:
		var row: Array[int] = []
		for i in n:
			var a := TAU * float(i) / n
			var c := Vector2(cos(a), sin(a))
			var p := Vector2(signf(c.x) * pow(absf(c.x), 2.0 / power), signf(c.y) * pow(absf(c.y), 2.0 / power))
			var out := Vector2(signf(p.x) * pow(absf(p.x), power - 1.0) / half.x, signf(p.y) * pow(absf(p.y), power - 1.0) / half.y).normalized()
			var q := Vector3(p.x * (half.x - r[0]), r[1], p.y * (half.y - r[0]))
			var nn := Vector3(out.x * (1.0 - r[2]), r[2], out.y * (1.0 - r[2])).normalized()
			row.append(mk.add_vertex(xf * q, (xf.basis * nn).normalized(), r[3]))
		idx.append(row)
	for k in rings.size() - 1:
		for i in n:
			var j := (i + 1) % n
			var a: int = idx[k][i]
			var nn: Vector3 = mk.normals[a]
			mk.add_tri_idx(a, idx[k][j], idx[k + 1][j], nn)
			mk.add_tri_idx(a, idx[k + 1][j], idx[k + 1][i], nn)
	var up := (xf.basis * Vector3.UP).normalized()
	var mid := mk.add_vertex(xf * Vector3(0, h, 0), up, col)
	for i in n:
		mk.add_tri_idx(mid, idx[rings.size() - 1][i], idx[rings.size() - 1][(i + 1) % n], up)


## Outlines of the Color Dash pictures (0 apple, 1 fish, 2 star, 3 leaf), about
## 1 across, y down: the tiles, the board and the HUD all draw the same shapes.
static func outline(idx: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	match idx:
		0:
			p = PackedVector2Array([Vector2(0, -0.16), Vector2(0.13, -0.27), Vector2(0.30, -0.26), Vector2(0.43, -0.10), Vector2(0.40, 0.16), Vector2(0.25, 0.40), Vector2(0.10, 0.42), Vector2(0, 0.37),
				Vector2(-0.10, 0.42), Vector2(-0.25, 0.40), Vector2(-0.40, 0.16), Vector2(-0.43, -0.10), Vector2(-0.30, -0.26), Vector2(-0.13, -0.27)])
		1:
			p = PackedVector2Array([Vector2(-0.50, 0.02), Vector2(-0.36, -0.20), Vector2(-0.10, -0.29), Vector2(0.14, -0.18), Vector2(0.25, -0.07), Vector2(0.50, -0.30), Vector2(0.43, 0.0),
				Vector2(0.50, 0.30), Vector2(0.25, 0.07), Vector2(0.14, 0.18), Vector2(-0.10, 0.29), Vector2(-0.36, 0.22)])
		2:
			for i in 10:
				var a := TAU * float(i) / 10.0 - PI * 0.5
				p.append(Vector2(cos(a), sin(a)) * (0.54 if i % 2 == 0 else 0.27))
		_:
			var a := Vector2(-0.26, 0.28)
			var b := Vector2(0.36, -0.42)
			var side := (b - a).normalized().orthogonal()
			for s: float in [1.0, -1.0]:
				for k in 7:
					var u := float(k) / 7.0 if s > 0.0 else 1.0 - float(k) / 7.0
					p.append(a.lerp(b, u) + side * s * 0.25 * pow(sin(u * PI), 0.8))
	# Round the corners off.
	for _pass in 2:
		var q := PackedVector2Array()
		for i in p.size():
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			q.append(a.lerp(b, 0.22))
			q.append(a.lerp(b, 0.78))
		p = q
	return p


## A biscuit of any outline lying on the ground, with a soft rolled edge.
static func relief(mk: MeshKit, pts: PackedVector2Array, h: float, bevel: float, col: Color, y := 0.0) -> void:
	var n := pts.size()
	var sgn := -1.0 if Geometry2D.is_polygon_clockwise(pts) else 1.0
	var rows: Array = []
	for r in [[0.0, 0.0, 0.15], [0.12, h * 0.62, 0.45], [0.45, h * 0.92, 0.85], [1.0, h, 1.0]]:
		var row: Array[int] = []
		for i in n:
			var t := (pts[(i + 1) % n] - pts[(i + n - 1) % n]).normalized()
			var out := Vector2(t.y, -t.x) * sgn
			var q := pts[i] - out * bevel * float(r[0])
			var up := float(r[2])
			row.append(mk.add_vertex(Vector3(q.x, y + float(r[1]), q.y), Vector3(out.x * (1.0 - up), up, out.y * (1.0 - up)).normalized(), col))
		rows.append(row)
	for k in rows.size() - 1:
		for i in n:
			var j := (i + 1) % n
			var nn: Vector3 = mk.normals[rows[k][i]]
			mk.add_tri_idx(rows[k][i], rows[k][j], rows[k + 1][j], nn)
			mk.add_tri_idx(rows[k][i], rows[k + 1][j], rows[k + 1][i], nn)
	# (From the outline itself: the rolled-in edge can cross over at sharp tips.)
	var tris := Geometry2D.triangulate_polygon(pts)
	for k in range(0, tris.size(), 3):
		mk.add_tri_idx(rows[-1][tris[k]], rows[-1][tris[k + 1]], rows[-1][tris[k + 2]], Vector3.UP)


## The same pictures as puffy reliefs about 1 m across and 10 cm high, facing up.
static func emblem_mesh(idx: int) -> ArrayMesh:
	if _emblem_meshes.is_empty():
		for k in 4:
			var mk := MeshKit.new()
			mk.jitter = 0.0
			relief(mk, outline(k), 0.10, 0.05, Color(1.0, 0.99, 0.95))
			match k:
				0:
					mk.cylinder(Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.06, -0.14)), 0.035, 0.045, 0.26, 10, Color(0.56, 0.36, 0.22))
					mk.sphere(Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3(0.15, 0.05, 0.07)), Vector3(0.18, 0.06, -0.36)), 1.0, Color(0.36, 0.80, 0.42), 8, 16)
				1:
					mk.sphere(Transform3D(Basis.from_scale(Vector3(1, 0.5, 1)), Vector3(-0.28, 0.10, -0.06)), 0.055, Color(0.22, 0.20, 0.40), 8, 14)
					mk.sphere(Transform3D(Basis(Vector3.UP, -0.5) * Basis.from_scale(Vector3(0.11, 0.025, 0.05)), Vector3(-0.02, 0.10, 0.04)), 1.0, Color(0.66, 0.86, 1.0), 8, 14)
				3:
					var a := Vector3(-0.38, 0.09, 0.415)
					var b := Vector3(0.20, 0.10, -0.24)
					mk.cylinder(Transform3D(BuiltLandmark.basis_y(b - a), a), 0.032, 0.014, a.distance_to(b), 10, Color(0.30, 0.68, 0.44))
			_emblem_meshes.append(mk.commit())
	return _emblem_meshes[idx]


static func lamp_material(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.16
	m.emission_enabled = true
	m.emission = col
	return m


static func light_lamp(m: StandardMaterial3D, col: Color, on: bool) -> void:
	m.albedo_color = col if on else col.darkened(0.62)
	m.emission_energy_multiplier = 0.75 if on else 0.04


## A chunky traffic light standing on `pos` (about 3.6 m tall at scale 1), facing
## +Z. Returns its lamp materials, [red, amber, green].
static func traffic_light(parent: Node3D, pos: Vector3, s := 1.0, post := 0.9) -> Array[StandardMaterial3D]:
	var root := Node3D.new()
	root.name = "TrafficLight"
	root.position = pos
	root.scale = Vector3.ONE * s
	parent.add_child(root)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var dark := Color(0.25, 0.24, 0.40)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.52, 0.40, 0.18, 24, UiTheme.CORAL)
	for k in 5:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.16 + post * float(k) / 5.0, 0)), 0.15, 0.15, post / 5.0 + 0.02, 16, Color.WHITE if k % 2 == 0 else UiTheme.CORAL, false)
	# The housing: a rounded slab standing on its edge, with a gold rim behind it.
	var up := Basis(Vector3.RIGHT, PI * 0.5)
	var mid := Vector3(0, 0.10 + post + 1.38, 0)
	pad(mk, Transform3D(up, mid + Vector3(0, 0, -0.36)), Vector2(0.74, 1.46), 0.40, 0.12, UiTheme.GOLD, Color(0, 0, 0, 0), 5.0)
	pad(mk, Transform3D(up, mid + Vector3(0, 0, -0.14)), Vector2(0.60, 1.32), 0.40, 0.14, dark, Color(0, 0, 0, 0), 5.0)
	for sx: float in [-1.0, 1.0]:
		mk.cylinder(Transform3D(Basis(Vector3.BACK, -sx * 0.35), mid + Vector3(sx * 0.42, 1.28, -0.12)), 0.26, 0.02, 0.52, 14, UiTheme.GOLD)
	var lamps: Array[StandardMaterial3D] = []
	var cols := [RED, AMBER, GREEN]
	for i in 3:
		var c := mid + Vector3(0, 0.84 - 0.84 * float(i), 0.26)
		mk.cylinder(Transform3D(up, c + Vector3(0, 0, -0.06)), 0.43, 0.43, 0.10, 26, dark.lightened(0.14))
		# A little hood over each lamp.
		for k in 9:
			var a := lerpf(0.25, PI - 0.25, float(k) / 8.0)
			mk.sphere(Transform3D(Basis.from_scale(Vector3(1, 1, 2.2)), c + Vector3(cos(a) * 0.40, sin(a) * 0.40, 0.10)), 0.075, dark.lightened(0.06), 6, 10)
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.46
		sm.radial_segments = 28
		sm.rings = 12
		bulb.mesh = sm
		bulb.rotation.x = PI * 0.5
		bulb.position = c
		var m := lamp_material(cols[i])
		light_lamp(m, cols[i], false)
		bulb.material_override = m
		root.add_child(bulb)
		lamps.append(m)
	mk.make_instance(root, "Housing").material_override = RaceCourses.toy_material()
	return lamps


func _kitten(breed: String, outfit: Dictionary, s := 1.0) -> Kitten:
	var k := Kitten.new()
	var br := load("res://kittens/breeds/%s.tres" % breed) as KittenBreed
	k.breed = br if br else KittenBreed.random()
	k.fur_quality = 1
	k.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * s
	add_child(k)
	OutfitBuilder.dress(k, outfit)
	return k


func _miss_whiskers(s := 1.0) -> Kitten:
	return _kitten("birman", {"hat": "beret_cherry", "face": "round_glasses_golden", "neck": "bow_tie_cherry"}, s)


func _star(pos: Vector3, s: float) -> Node3D:
	var n := UiStage._star()
	n.position = pos
	n.scale = Vector3.ONE * s
	add_child(n)
	return n


func _slab(sz: Vector3, top: Color, side: Color) -> void:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	pad(mk, Transform3D(Basis.IDENTITY, Vector3(0, -sz.y, 0)), Vector2(sz.x, sz.z) * 0.5, sz.y, 0.16, top, side)
	_matte(mk.make_instance(self, "Slab"))


## Big flat tops: less shine, or the rim light washes their colour out.
func _matte(mi: MeshInstance3D) -> void:
	mi.material_override = Text3D.toy(0.10, 0.85)


func _board(pos: Vector3, w: float, h: float) -> void:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var up := Basis(Vector3.RIGHT, PI * 0.5)
	var wood := Color(0.90, 0.62, 0.34)
	var c := pos + Vector3(0, h * 0.5, 0)
	pad(mk, Transform3D(up, c + Vector3(0, 0, -0.16)), Vector2(w, h) * 0.5, 0.26, 0.10, wood, Color(0, 0, 0, 0), 9.0)
	pad(mk, Transform3D(up, c + Vector3(0, 0, 0.02)), Vector2(w - 0.36, h - 0.36) * 0.5, 0.12, 0.04, Color(0.20, 0.46, 0.40), Color(0, 0, 0, 0), 12.0)
	mk.box(Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.16, 0.22)), Vector3(w * 0.7, 0.09, 0.24), wood.lightened(0.12))
	for k in 3:
		mk.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), pos + Vector3(-0.4 + 0.45 * k, 0.25, 0.24)), 0.05, 0.05, 0.26, 10, [Color.WHITE, Color(1.0, 0.72, 0.82), Color(0.70, 0.90, 1.0)][k])
	mk.make_instance(self, "Board")


## A quaver pair chalked up as a puffy relief (facing +Z).
static func note(mk: MeshKit, c: Vector3, s: float, col: Color) -> void:
	for p in [[-0.30, -0.36], [0.30, -0.24]]:
		mk.sphere(Transform3D(Basis(Vector3.BACK, 0.35) * Basis.from_scale(Vector3(0.19, 0.145, 0.09) * s), c + Vector3(p[0], p[1], 0) * s), 1.0, col, 8, 16)
		mk.cylinder(Transform3D(Basis.IDENTITY, c + Vector3(p[0] + 0.15, p[1], 0) * s), 0.042 * s, 0.042 * s, 0.76 * s, 10, col)
	var a := c + Vector3(-0.15, 0.40, 0) * s
	var b := c + Vector3(0.45, 0.52, 0) * s
	mk.cylinder(Transform3D(BuiltLandmark.basis_y(b - a), a), 0.075 * s, 0.075 * s, a.distance_to(b), 12, col)


# ---------------------------------------------------------------------------
# Stop / Go
# ---------------------------------------------------------------------------

func _stop_go() -> void:
	var track := Color(1.0, 0.72, 0.60)
	if step < 0:
		_slab(Vector3(6.4, 0.9, 4.4), Color(0.50, 0.84, 0.44), Color(0.78, 0.56, 0.36))
		var mk := MeshKit.new()
		mk.jitter = 0.0
		pad(mk, Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0.75)), Vector2(3.0, 1.05), 0.07, 0.03, track, Color(0, 0, 0, 0), 14.0)
		for k in 5:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(-2.2 + 0.85 * k, 0.055, 0.75)), Vector3(0.44, 0.012, 0.07), Color.WHITE)
		for i in 3:
			for j in 8:
				mk.box(Transform3D(Basis.IDENTITY, Vector3(2.12 + 0.25 * i, 0.058, -0.18 + 0.266 * j)), Vector3(0.25, 0.014, 0.266), Color(0.20, 0.17, 0.32) if (i + j) % 2 == 0 else Color.WHITE)
		_matte(mk.make_instance(self, "Track"))
		_lamps = traffic_light(self, Vector3(-1.55, 0, -1.05), 0.82, 0.55)
		_cat = _kitten("ginger_tabby", {"hat": "beanie_sunny"}, 1.6)
		return
	var mk2 := MeshKit.new()
	mk2.jitter = 0.0
	pad(mk2, Transform3D(Basis.IDENTITY, Vector3(0, -0.22, 0)), Vector2(1.9, 1.05), 0.22, 0.07, Color(0.56, 0.86, 0.50) if step < 2 else track, Color(0, 0, 0, 0), 4.0)
	if step == 2:
		for i in 12:
			for j in 4:
				mk2.box(Transform3D(Basis.IDENTITY, Vector3(-1.38 + 0.25 * i, 0.008, -0.36 + 0.25 * j)), Vector3(0.25, 0.016, 0.25), Color(0.20, 0.17, 0.32) if (i + j) % 2 == 0 else Color.WHITE)
	_matte(mk2.make_instance(self, "Pad"))
	if step < 2:
		_lamps = traffic_light(self, Vector3(-1.08, 0, -0.35), 0.72, 0.35)
		_lit(2 if step == 0 else 0)
		_cat = _kitten("ginger_tabby", {"hat": "beanie_sunny"}, 1.75)
		_cat.position = Vector3(0.62, 0, 0.15)
		_cat.rotation.y = 0.75 if step == 0 else 0.05
		frame_box = AABB(Vector3(-1.75, -0.22, -0.6), Vector3(3.5, 2.6, 1.2))
	else:
		_cat = _kitten("ginger_tabby", {"hat": "beanie_sunny"}, 1.75)
		_cat.position = Vector3(0, 0.02, 0)
		_star(Vector3(-1.18, 1.35, -0.1), 0.44).rotation.z = 0.25
		_star(Vector3(1.18, 1.35, -0.1), 0.44).rotation.z = -0.25
		frame_box = AABB(Vector3(-1.7, -0.22, -0.6), Vector3(3.4, 2.25, 1.2))


func _lit(i: int) -> void:
	var cols := [RED, AMBER, GREEN]
	for k in _lamps.size():
		light_lamp(_lamps[k], cols[k], k == i)


# ---------------------------------------------------------------------------
# Copy Teacher
# ---------------------------------------------------------------------------

func _copy_teacher() -> void:
	if step < 0:
		_slab(Vector3(6.2, 0.9, 4.4), Color(1.0, 0.86, 0.62), Color(0.80, 0.58, 0.36))
		_board(Vector3(0, 0.0, -1.75), 4.6, 2.7)
		var mk := MeshKit.new()
		mk.jitter = 0.0
		note(mk, Vector3(1.45, 1.75, -1.52), 0.72, Color(1.0, 0.98, 0.92))
		note(mk, Vector3(-1.75, 2.0, -1.52), 0.5, Color(1.0, 0.74, 0.84))
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(-1.1, 0, -0.35)), 1.02, 0.94, 0.30, 32, UiTheme.CORAL)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(-1.1, 0.28, -0.35)), 0.98, 0.98, 0.05, 32, UiTheme.GOLD)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(-1.1, 0.32, -0.35)), 0.86, 0.86, 0.02, 32, Color(1.0, 0.97, 0.90))
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(1.35, 0, 0.95)), 0.88, 0.86, 0.05, 32, UiTheme.LAVENDER)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(1.35, 0.045, 0.95)), 0.70, 0.70, 0.02, 32, Color(0.92, 0.86, 1.0))
		_matte(mk.make_instance(self, "Stage"))
		_teacher = _miss_whiskers(1.75)
		_teacher.position = Vector3(-1.1, 0.34, -0.35)
		_teacher.rotation.y = 0.25
		_cat = _kitten("scottish_fold", {"neck": "bow_tie_mint"}, 1.4)
		_cat.position = Vector3(1.35, 0.07, 0.95)
		_cat.rotation.y = -0.2
		return
	var mk2 := MeshKit.new()
	mk2.jitter = 0.0
	match step:
		0:
			mk2.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.30, 0)), 1.15, 1.06, 0.26, 36, UiTheme.CORAL)
			mk2.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0)), 1.10, 1.10, 0.05, 36, UiTheme.GOLD)
			note(mk2, Vector3(1.12, 1.45, 0.0), 0.95, UiTheme.GOLD)
			note(mk2, Vector3(-1.22, 1.60, -0.1), 0.75, UiTheme.CORAL)
			_teacher = _miss_whiskers(1.85)
			frame_box = AABB(Vector3(-1.5, -0.30, -0.7), Vector3(3.0, 2.35, 1.4))
		1:
			# One of the big move buttons, with a paw about to press it.
			mk2.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.30, 0)), 1.30, 1.22, 0.30, 44, Color(0.36, 0.26, 0.60))
			mk2.dome(Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0)), 1.10, 0.52, Color(1.0, 0.72, 0.18), 14, 44, Color(0.90, 0.52, 0.08))
			var nk := MeshKit.new()
			nk.jitter = 0.0
			note(nk, Vector3.ZERO, 0.78, Color.WHITE)
			var ni := nk.make_instance(self, "Note")
			ni.position = Vector3(-0.06, 0.42, 1.02)
			ni.rotation.x = -0.22
			_cat = _kitten("scottish_fold", {"neck": "bow_tie_mint"}, 1.55)
			_cat.position = Vector3(0.95, -0.30, -1.05)
			_cat.rotation.y = -0.35
			frame_box = AABB(Vector3(-1.35, -0.30, -1.0), Vector3(3.0, 2.0, 2.0))
		_:
			mk2.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.12, 0)), 1.12, 1.06, 0.12, 36, UiTheme.LAVENDER)
			for k in 5:
				var a := lerpf(PI * 0.96, PI * 0.04, float(k) / 4.0)
				_star(Vector3(cos(a) * 1.50, 0.62 + sin(a) * 1.30, -0.2), 0.42).rotation.z = (a - PI * 0.5) * 0.45
			_cat = _kitten("scottish_fold", {"neck": "bow_tie_mint"}, 1.7)
			frame_box = AABB(Vector3(-1.9, -0.12, -0.5), Vector3(3.8, 2.5, 1.0))
	mk2.make_instance(self, "Bits")


# ---------------------------------------------------------------------------
# Color Dash
# ---------------------------------------------------------------------------

func _pad_at(i: int, half: float, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	pad(mk, Transform3D(Basis.IDENTITY, Vector3(0, -0.34, 0)), Vector2(half, half), 0.34, 0.12, TILES[i])
	_matte(mk.make_instance(n, "Pad"))
	var e := MeshInstance3D.new()
	e.mesh = emblem_mesh(i)
	e.scale = Vector3(1, 0.7, 1) * half * 1.15
	n.add_child(e)
	_pads.append(n)
	return n


func _call_board(pos: Vector3, w: float, h: float) -> void:
	_board(pos, w, h)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = h * 0.31
	cm.bottom_radius = h * 0.33
	cm.height = 0.16
	cm.radial_segments = 40
	disc.mesh = cm
	disc.rotation.x = PI * 0.5
	disc.position = pos + Vector3(0, h * 0.52, 0.20)
	_board_mat = lamp_material(TILES[0])
	_board_mat.emission_energy_multiplier = 0.35
	disc.material_override = _board_mat
	add_child(disc)
	for i in 4:
		var e := MeshInstance3D.new()
		e.mesh = emblem_mesh(i)
		e.scale = Vector3(1, 1.0, 1) * h * 0.50
		e.position = Vector3(0, 0.09, 0)
		e.visible = i == 0
		disc.add_child(e)
		_emblems.append(e)


func _color_dash() -> void:
	if step < 0:
		_slab(Vector3(6.2, 0.9, 4.8), Color(0.50, 0.84, 0.44), Color(0.78, 0.56, 0.36))
		_call_board(Vector3(0, 0.0, -2.0), 3.4, 2.3)
		for i in 4:
			_pad_at(i, 0.86, Vector3(-0.95 + 1.9 * (i % 2), 0.16, -0.50 + 1.80 * floorf(i / 2.0)))
		_cat = _kitten("tuxedo", {"back": "backpack_sky"}, 1.45)
		return
	match step:
		0:
			_call_board(Vector3(0, 0, 0), 2.9, 2.1)
		1:
			for i in 4:
				_pad_at(i, 0.80, Vector3(-0.86 + 1.72 * (i % 2), 0.10 if i == 0 else 0.0, 0.86 - 1.72 * floorf(i / 2.0)))
			_cat = _kitten("tuxedo", {"back": "backpack_sky"}, 1.6)
			_cat.position = Vector3(-0.86, 0.12, 0.86)
			_cat.rotation.y = 0.35
			frame_box = AABB(Vector3(-1.7, -0.34, -1.7), Vector3(3.4, 1.9, 3.4))
		_:
			_clock()


## A big golden stopwatch, its red slice ticking down.
func _clock() -> void:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var up := Basis(Vector3.RIGHT, PI * 0.5)
	mk.cylinder(Transform3D(up, Vector3(0, 0, -0.18)), 1.02, 1.02, 0.36, 48, UiTheme.GOLD)
	mk.cylinder(Transform3D(up, Vector3(0, 0, 0.17)), 1.02, 0.90, 0.07, 48, Color(1.0, 0.90, 0.54))
	mk.cylinder(Transform3D(up, Vector3(0, 0, 0.16)), 0.82, 0.82, 0.10, 48, Color.WHITE)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0)), 0.13, 0.13, 0.22, 18, Color(0.96, 0.62, 0.12))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 1.18, 0)), 0.26, 0.24, 0.18, 22, UiTheme.CORAL)
	for sx: float in [-1.0, 1.0]:
		mk.cylinder(Transform3D(Basis(Vector3.BACK, -sx * 0.72), Vector3(sx * 0.66, 0.74, 0)), 0.11, 0.11, 0.30, 16, UiTheme.CORAL)
	for k in 12:
		var a := TAU * float(k) / 12.0
		mk.sphere(Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3(cos(a) * 0.70, sin(a) * 0.70, 0.26)), 0.05 if k % 3 else 0.075, Color(0.36, 0.28, 0.56), 6, 10)
	# The time that's left.
	for k in 30:
		var a := PI * 0.5 - TAU * 0.68 * float(k) / 30.0
		var b := PI * 0.5 - TAU * 0.68 * float(k + 1) / 30.0
		mk.tri(Vector3(0, 0, 0.275), Vector3(cos(a), sin(a), 0) * 0.60 + Vector3(0, 0, 0.275), Vector3(cos(b), sin(b), 0) * 0.60 + Vector3(0, 0, 0.275), Color(1.0, 0.42, 0.48), Vector3(0, 0, 1))
	mk.cylinder(Transform3D(Basis(Vector3.BACK, TAU * 0.32), Vector3(0, 0, 0.31)), 0.06, 0.035, 0.60, 12, Color(0.36, 0.28, 0.56))
	mk.sphere(Transform3D(Basis.from_scale(Vector3(1, 1, 0.6)), Vector3(0, 0, 0.31)), 0.12, Color(0.36, 0.28, 0.56), 8, 14)
	mk.make_instance(self, "Clock")
	_star(Vector3(0.98, -0.66, 0.30), 0.42).rotation.z = -0.25
	frame_box = AABB(Vector3(-1.15, -1.1, -0.3), Vector3(2.5, 2.5, 0.7))


# ---------------------------------------------------------------------------
# Movement
# ---------------------------------------------------------------------------

## Moves everything to where it is `t` seconds in.
func pose(t: float) -> void:
	if step >= 0:
		_pose_step()
		return
	match class_id:
		"stop_go":
			_pose_stop_go(t)
		"copy_teacher":
			_pose_copy(t)
		_:
			_pose_dash(t)


func _pose_step() -> void:
	match "%s%d" % [class_id, step]:
		"stop_go0":
			_cat.anim = Kitten.Anim.RUN
			_cat.gait_speed = 1.1
		"stop_go1":
			_cat.anim = Kitten.Anim.SIT
			_cat.face = Kitten.Face.SURPRISED
		"copy_teacher0":
			_teacher.anim = Kitten.Anim.DANCE
		"copy_teacher1":
			_cat.anim = Kitten.Anim.WAVE
			_cat.face = Kitten.Face.HAPPY
		"color_dash1":
			_cat.anim = Kitten.Anim.WAVE
			_cat.face = Kitten.Face.HAPPY
		_:
			if _cat:
				_cat.anim = Kitten.Anim.DANCE
				_cat.face = Kitten.Face.HAPPY


## Green: she runs. Red: she freezes. Over the line: she dances.
func _pose_stop_go(t: float) -> void:
	var c := fmod(t, 7.4)
	var x := -2.2
	var lamp := 2
	var anim := Kitten.Anim.RUN
	var yaw := PI * 0.42
	if c < 1.6:
		x = lerpf(-2.2, 0.0, c / 1.6)
	elif c < 2.9:
		x = 0.0
		lamp = 1 if c < 1.85 else 0
		anim = Kitten.Anim.IDLE
		yaw = PI * 0.30
	elif c < 4.4:
		x = lerpf(0.0, 2.3, (c - 2.9) / 1.5)
	else:
		x = 2.3
		anim = Kitten.Anim.DANCE
		yaw = 0.0
	_lit(lamp)
	var pop := minf(smoothstep(0.0, 0.25, c), 1.0 - smoothstep(7.1, 7.35, c))
	_cat.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 1.6 * maxf(pop, 0.02)
	_cat.position = Vector3(x, 0.06, 0.75)
	_cat.rotation.y = lerp_angle(_cat.rotation.y, yaw, 0.18)
	_cat.anim = anim
	_cat.gait_speed = 1.1


## Miss Whiskers shows a move; half a second later her pupil does it too.
func _pose_copy(t: float) -> void:
	var moves := [Kitten.Anim.WAVE, Kitten.Anim.DANCE, Kitten.Anim.SIT]
	_teacher.anim = moves[int(t / 2.6) % 3]
	_cat.anim = moves[int(maxf(t - 0.6, 0.0) / 2.6) % 3]


## A colour comes up on the board and she hops over to it.
func _pose_dash(t: float) -> void:
	var order := [0, 3, 1, 2]
	var n := int(t / 2.4)
	var u := fmod(t, 2.4)
	var now: int = order[n % 4]
	var was: int = order[(n + 3) % 4]
	_board_mat.albedo_color = TILES[now]
	_board_mat.emission = TILES[now]
	for i in 4:
		_emblems[i].visible = i == now
		var up := 0.0
		if i == now:
			up = smoothstep(1.15, 1.35, u) * 0.10
		elif i == was:
			up = (1.0 - smoothstep(0.0, 0.3, u)) * 0.10
		_pads[i].position.y = 0.16 + up
	var k := clampf((u - 0.55) / 0.6, 0.0, 1.0)
	var a := _pads[was].position
	var b := _pads[now].position
	_cat.position = a.lerp(b, smoothstep(0.0, 1.0, k)) + Vector3.UP * (0.02 + sin(k * PI) * 0.75)
	var d := b - a
	var yaw := atan2(d.x, d.z) if k > 0.0 and k < 1.0 else 0.0
	_cat.rotation.y = lerp_angle(_cat.rotation.y, yaw, 0.2)
	_cat.anim = Kitten.Anim.JUMP if k > 0.0 and k < 1.0 else (Kitten.Anim.WAVE if u > 1.2 else Kitten.Anim.IDLE)
