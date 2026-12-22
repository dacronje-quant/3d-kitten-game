class_name SeaFriendModel
extends Node3D
## The same model is used at sea, by the dock and in the picture book.
## Built in metres, facing +Z. Only the tail and rowing flippers need
## separate surfaces. All colour, markings and contact shade ride with them.

const K := preload("res://world/critters/critter_kit.gd")
const SIDES := [-1.0, 1.0]
const CLASSIC := {
	"dolphin": ["499ed9", "e3fbff"],
	"whale": ["506bc0", "e5edff"],
	"orca": ["242340", "fff9ef"],
	"narwhal": ["9186e1", "f0faff"],
	"seahorse": ["fc8053", "ffdf88"],
	"turtle": ["37ae88", "ffedb2"],
	"duck": ["ffca36", "ff8525"],
}
const GOLD := Color("ffbf56")
const PEARL := Color("fff3c7")

var seat: Vector3
var tail: MeshInstance3D
var paddles: Array[MeshInstance3D] = []
var spout: Vector3

var _wild: bool
var _kind: String
var _skin: String
var _coat: Color
var _light: Color
var _body := K.AnimalPart.new()


func _init(kind: String, skin: String, palette: Array, wild := false) -> void:
	_wild = wild
	_kind = kind if CLASSIC.has(kind) else "dolphin"
	_skin = skin
	var classic: Array = CLASSIC[_kind]
	_coat = Color(classic[0]) if palette.is_empty() else palette[0]
	_light = Color(classic[1]) if palette.is_empty() else palette[1]
	_body.jitter = 0
	_body.finish = K.Finish.SATIN
	match _kind:
		"seahorse":
			_seahorse()
		"duck":
			_duck()
		"turtle":
			_turtle()
		_:
			_cetacean()
	_mesh(_body, "Body")
	_body = null


## Beat is accumulated phase, so changes in swimming speed never skip a stroke.
func stroke(beat: float) -> void:
	if _kind == "turtle":
		# Front flippers row, back ones paddle.
		for f in paddles:
			var sx: float = f.get_meta("side")
			var front: bool = f.get_meta("front")
			var w := sin(beat * 0.6)
			f.rotation = Vector3(0.0, sx * w * (0.5 if front else 0.25), sx * w * 0.45 if front else 0.0)
		tail.rotation.y = sin(beat * 0.3) * 0.15
	else:
		var slow := _kind in ["whale", "orca"]
		tail.rotation.x = sin(beat * (0.6 if slow else 1.0)) * (0.25 if slow else 0.35)


## Background pods share one mesh per species. Fold the tail into the
## body at rest, remove the saddle and reduce the hull tessellation.
static func wild_mesh(kind: String, size: float) -> ArrayMesh:
	var model := SeaFriendModel.new(kind, "classic", [], true)
	var st := SurfaceTool.new()
	for part: MeshInstance3D in model.get_children():
		st.append_from(part.mesh, 0, part.transform.scaled(Vector3.ONE * size))
	model.free()
	var mesh := st.commit()
	mesh.surface_set_material(0, K.material())
	return mesh


func _mesh(m: K.AnimalPart, label: String, pivot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.position = pivot
	mi.mesh = m.bake(m.volumes)
	mi.material_override = K.material()
	add_child(mi, true)
	return mi


func _part() -> K.AnimalPart:
	var m := K.AnimalPart.new()
	m.jitter = 0.0
	m.finish = _body.finish
	return m


## Pigment flows from nose to tail. Keep it off the lenses and saddle.
func _wash(m: K.AnimalPart, back: float, nose: float, offset := 0.0) -> void:
	if _skin not in ["rainbow", "galaxy", "starlight", "candy"]:
		return
	for i in m.verts.size():
		var p := m.verts[i]
		var t := clampf(inverse_lerp(nose, back, p.z + offset - 0.28 * p.y), 0, 1)
		var c := m.colors[i]
		var dye: Color
		match _skin:
			"rainbow":
				dye = Color.from_hsv(fposmod(0.95 + t * 0.82, 1.0), 0.68, 1.0)
			"galaxy":
				dye = Color("302571").lerp(Color("bb61ee"), pow(sin(PI * t), 2))
			"starlight":
				dye = Color("364ab1").lerp(Color("48dfe5"), t)
			_:
				dye = _coat.lerp(Color("a177f1"), smoothstep(0.18, 0.95, t))
		var weight := 1.0 - smoothstep(0.18, 0.74, Vector3(c.r - _coat.r, c.g - _coat.g, c.b - _coat.b).length())
		m.colors[i] = Color(c.lerp(dye * (0.8 + c.v * 0.2), weight * 0.94), 1.0)


## Keep the eye rim, freckles and blush on the curved cheek.
func _face(c: Vector3, r: Vector3, spread: float, height: float, size: float, iris: Color) -> void:
	for side: float in SIDES:
		if _skin in ["galaxy", "starlight"]:
			var star := K.on_blob(c, r, Vector3(side * 0.57, 0.83, 0.67))
			K.star(_body, star[0], star[1], size * 0.42, K.glow(PEARL, 0.66))
			K.patch(_body, c, r, Vector3(side*0.19, 0.83, 0.71), size*0.09, K.glow(PEARL))
		var x := spread * r.x * side
		var y := height * r.y
		var p := Vector3(x, y, K.front(r, x, y))
		var n := (p / (r * r)).normalized()
		var gaze := (n + Vector3(0, 0.055, 0.18)).normalized()
		K.eye(_body, c + p - n * size * 0.225, gaze, size, iris, true)
		var cheek := p + Vector3(side * size * 0.27, -size * 1.46, 0)
		K.patch(_body, c, r, cheek, size * 0.34, Color("ff929c"), Basis.IDENTITY, 0.39, 1.65)
		for j in 3:
			var dir := cheek + Vector3(side * size * (0.68 + j * 0.24), size * (0.29 + (j % 2) * 0.27), -size * 0.42)
			K.patch(_body, c, r, dir, size * (0.115 if j == 1 else 0.08), PEARL)


## The sitting animation lifts the haunches above the foot origin.
## Sink the origin into the cushion and centre the hips over the pad.
func _cushion(at: Vector3, radius: float) -> void:
	var first := _body.verts.size()
	var fabric := Color("e24f65") if _skin not in ["candy", "ruby", "rainbow"] else Color("3b609e")
	var r := Vector3(radius, 0.092, radius * 0.95)
	K.blob(_body, at, r * Vector3(1.06, 0.85, 1.06), fabric.darkened(0.32), K.NONE, Basis.IDENTITY, 8, 28)
	K.blob(_body, at + Vector3.UP * 0.013, r * Vector3(1.075, 0.35, 1.075), GOLD, PEARL, Basis.IDENTITY, 6, 28)
	K.blob(_body, at + Vector3.UP * 0.038, r, fabric.lightened(0.16), fabric, Basis.IDENTITY, 9, 28)
	_body.coat(first, K.Finish.LEATHER)
	seat = at + Vector3(0, 0.027, 0.017)


## A swept, tapered blade with a rounded leading edge. Bend the normals
## with the outline so the highlight follows the curve of the fin.
static func _blade(m: K.AnimalPart, root: Vector3, axis: Vector3, outward: Vector3, width: float, thick: float, bend: Vector3, col: Color, tip: Color) -> void:
	var b := K.frame(axis, outward)
	var length := axis.length()
	var span := K.blob(m, root + axis * 0.5, Vector3(width, length * 0.5, thick), col, col, b, 12, 14)
	for i in range(span.x, span.y):
		var v := b.transposed() * (m.verts[i] - root)
		var t := clampf(v.y / length, 0, 1)
		var taper := 1.39 - t
		var n := b.transposed() * m.normals[i]
		n.x /= taper
		n.y += n.x * v.x / length
		v.x *= taper
		var world := b * n
		m.normals[i] = (world - b.y * (2.0 * t / length) * world.dot(bend)).normalized()
		m.verts[i] = root + b * v + bend * t * t
		m.colors[i] = col.lerp(tip, smoothstep(0.32, 0.96, t)).lightened(0.08 * maxf(0, n.z))


## A single continuous hull. The front is an ellipsoid for the face.
## Stretch and taper only the rear rings toward the hinge of the flukes.
func _hull(c: Vector3, r: Vector3, reach: float, drop: float) -> void:
	var b := Basis(Vector3.RIGHT, PI / 2)
	var span := K.blob(_body, c, Vector3(r.x, r.z, r.y), _coat, _coat, b, 18 if _wild else 34, 24 if _wild else 48)
	for i in range(span.x, span.y):
		var v := _body.verts[i] - c
		var t := maxf(-v.z / r.z, 0)
		# Re-space the vertices around each ring so the colour boundary
		# follows the flank, even on the orca's high contrast white flash.
		var radial := sqrt(maxf(0, 1.0 - pow(v.z / r.z, 2)))
		var edge := -0.25 - 0.14 * sin(t * 5.0)
		if _kind == "orca":
			edge += 0.44 * exp(-pow((t - 0.67) * 8.0, 2))
		var height := v.y / (r.y * maxf(radial, 0.0001))
		var yn := height + edge * (1 - height * height)
		v.x = signf(v.x) * radial * sqrt(maxf(0, 1.0 - yn*yn)) * r.x
		v.y = yn * radial * r.y
		_body.verts[i] = c + v
		_body.normals[i] = (v / (r * r)).normalized()
		var col := _coat.lerp(_coat.darkened(0.22), smoothstep(0.28, 0.99, yn))
		if _kind == "dolphin":
			col = col.lerp(Color("78e6ef") if _skin == "classic" else _light, 0.52 * smoothstep(edge, edge + 0.21, yn) * (1.0 - smoothstep(edge + 0.21, edge + 0.49, yn)))
		var under := 1.0 - smoothstep(-0.11, 0.095, height)
		if v.z > 0:
			# The last few rings converge on the tip of the nose.
			under = lerpf(under, 1.0 - smoothstep(-0.27, -0.14, v.y / r.y), smoothstep(0.53, 0.92, v.z / r.z))
		_body.colors[i] = col.lerp(_light, under * (1.0 - smoothstep(0.71, 0.90, t)))
		if t <= 0:
			continue
		var n := _body.normals[i]
		var narrow := 1.0 - 0.40 * t * t
		var dy := 2.0 * drop * t
		n.x /= narrow
		n.y /= narrow
		n.z = (n.z * r.z - (0.80 * t * (n.x * v.x + n.y * v.y) + n.y * dy)) / reach
		_body.normals[i] = n.normalized()
		_body.verts[i] = c + Vector3(v.x * narrow, v.y * narrow - drop * t * t, -t * reach)


func _cetacean() -> void:
	# radius, centre of forehead, length from forehead to tail joint, seat Z
	var r := Vector3(0.62, 0.56, 0.67)
	var c := Vector3(0, 0.32, 0.83)
	var length := 2.2
	var z := 0.03
	var iris := Color("24acbd")
	match _kind:
		"orca":
			r = Vector3(0.96, 0.81, 1.06)
			c = Vector3(0, 0.34, 1.08)
			length = 3.08
			z = 0.42
			iris = Color("cf8443")
		"whale":
			r = Vector3(1.13, 1.055, 1.13)
			c = Vector3(0, 0.37, 1.08)
			length = 3.26
			z = 0.46
			iris = Color("429fec")
		"narwhal":
			r = Vector3(0.71, 0.64, 0.73)
			iris = Color("7744db")
	var drop := r.y * 0.26
	_hull(c, r, length, drop)
	var base := c.z - length
	var top := c.y + r.y
	var accent := _coat.lerp(_light, 0.46)
	spout = Vector3(0, top, c.z + 0.27)
	if _kind != "narwhal":
		var tall := 1.11 if _kind == "orca" else (0.50 if _kind == "whale" else 0.69)
		_blade(_body, Vector3(0, c.y + r.y * 0.23, base * 0.47), Vector3(0, tall + 0.15, 0), Vector3.RIGHT, r.x * 0.38, r.x * 0.14, Vector3(0, 0, -0.50 * tall), _coat, _coat.darkened(0.27))
	for s: float in SIDES:
		_blade(_body, c + r * Vector3(s * 0.74, -0.29, -0.32), Vector3(s * 1.02, -0.69, -0.36) * r.x, Vector3.UP, r.x * 0.36, r.x * 0.12, Vector3(0, 0.22, -0.78) * r.x, _coat, accent if _kind != "orca" else _coat)
		if _kind == "orca":
			var spot := K.on_blob(c, r, Vector3(s, 0.485, 0.20))
			var normal: Vector3 = spot[1]
			K.blob(_body, spot[0] - normal*0.032, Vector3(0.308, 0.076, 0.146), _light, _light, K.frame(normal, Vector3.UP), 10, 22)
		else:
			for k in 5:
				var t := 0.08 + k * 0.125
				var a := 0.52 + (k % 2) * 0.28
				var radial := Vector3(s * sin(a), cos(a), 0)
				var spot := c + radial * r * sqrt(1.0 - t*t) * (1.0 - 0.4*t*t) - Vector3(0, drop*t*t, t*length)
				var radius := r.x * (0.087 if k % 2 == 0 else 0.049)
				K.blob(_body, spot - radial * 0.009, Vector3(radius, radius * 0.32, radius * 1.3), accent, accent, K.frame(radial, Vector3.BACK), 5, 10)
	var snout := c + r * Vector3(0, -0.18, 0.95)
	var beak := Vector3(0.285, 0.142, 0.43)
	if _kind == "dolphin":
		K.blob(_body, snout, beak, _coat.lightened(0.07), _light, Basis.IDENTITY, 14, 26)
	_wash(_body, base, c.z + r.z)
	_face(c, r, 0.67, 0.20, r.x * 0.247, iris)
	if _kind == "dolphin":
		K.smile(_body, snout, beak, 0.033, 0.55, 0.056, 0.019)
	else:
		K.smile(_body, c, r, -0.105 * r.y, r.x * 0.95, r.y * 0.127, r.x * 0.03)
	if _kind == "narwhal":
		var horn := c + Vector3(0, 0.33, 0.54)
		K.horn(_body, horn, Vector3(0, 0.57, 1), 1.13, 0.135, GOLD, PEARL)
		K.star(_body, c + Vector3(0, 0.526, 0.407), Vector3(0, 0.8, 0.6), 0.087, PEARL)
	if _kind == "whale":
		# Fine arcing throat pleats below the smile.
		for j in range(-3, 4):
			var path := []
			for i in 10:
				var a := 0.37 + i * 0.114
				var side := j * 0.177
				path.append(c + r * Vector3(sin(side)*cos(a), -sin(a), cos(side)*cos(a)) * 0.998)
			K.chain(_body, path, 0.014, 0.009, _light.darkened(0.185), K.NONE, 6)
	if _kind in ["whale", "orca"]:
		K.blob(_body, spout - Vector3.UP * 0.025, Vector3(0.106, 0.03, 0.063), _coat.darkened(0.65))
	var u := (c.z - z) / length
	var h := c.y - drop*u*u + r.y * sqrt(1.0 - u*u) * (1.0 - 0.4*u*u)
	if not _wild:
		_cushion(Vector3(0, h - 0.018, z), 0.32 if r.x < 0.8 else 0.38)
	_flukes(Vector3(0, c.y - drop, base + 0.19 * length), r.x, accent)


func _flukes(at: Vector3, scale_factor: float, accent: Color) -> void:
	var m := _part()
	var path := K.curve(Vector3(0, 0.106, 0.22), Vector3(0, -0.1, -1.12), Vector3(0, 0.32, -1.73), 12)
	K.sweep(m, path, K.taper(12, 0.454, 0.14), _coat, K.NONE, 18)
	for s: float in SIDES:
		_blade(m, Vector3(-s * 0.09, 0.29, -1.75), Vector3(s * 1.32, 0.11, 0.0), Vector3.UP, 0.365, 0.123, Vector3(0, 0.11, -0.59), _coat, accent)
	_wash(m, -2.2, 5.0)
	tail = _mesh(m, "Flukes", at)
	tail.scale = Vector3.ONE * scale_factor


func _turtle() -> void:
	position.y = 0.28
	_body.finish = K.Finish.SCALE
	var c := Vector3(0, 0.31, 1.34)
	var r := Vector3(0.47, 0.425, 0.47)
	var green := _coat.lightened(0.18)
	var dark := _coat.darkened(0.34)
	var shell := Color("12655e") if _skin == "classic" else dark
	var tile := Color("55b36b") if _skin == "classic" else _coat
	K.sweep(_body, K.curve(Vector3(0, 0.036, 0.76), Vector3(0, 0, 1.14), c, 6), K.taper(6, 0.29, 0.24), green)
	var face := K.blob(_body, c, r, green, _light, Basis.IDENTITY, 20, 32)
	K.paint(_body, face, c, r, Vector3(0, -1, 0.46), 1.02, _light)
	for s: float in SIDES:
		for k in 5:
			var dir := Vector3(s * (0.22 + 0.18*k), 0.91, 0.57 - 0.33*k)
			K.patch(_body, c, r, dir, 0.052 if k % 2 == 0 else 0.034, _coat.darkened(0.1))
		K.patch(_body, c, r, Vector3(s * 0.105, 0.035, 1), 0.018, dark)
	var first := _body.verts.size()
	K.blob(_body, Vector3(0, -0.053, 0), Vector3(0.963, 0.382, 1.14), _light, _light.darkened(0.17), Basis.IDENTITY, 12, 32)
	var cap := K.blob(_body, Vector3.ZERO, Vector3(0.965, 0.58, 1.14), shell, shell, Basis.IDENTITY, 16, 40)
	for i in range(cap.x, cap.y):
		if _body.verts[i].y < 0:
			_body.verts[i].y *= 0.42
	K.blob(_body, Vector3(0, 0.026, 0), Vector3(1.014, 0.115, 1.19), _light, _light.darkened(0.36), Basis.IDENTITY, 8, 40)
	# Rounded scutes following the vault, in two staggered rings.
	for ring in 2:
		var count := 8 if ring == 0 else 12
		for i in count:
			var a := TAU * (i + 0.5 * ring) / count
			_scute(a, PI / count, ring, tile.lightened(0.09 * (i % 2)))
	_body.coat(first, K.Finish.SHELL)
	_wash(_body, -1.0, 1.5)
	_face(c, r, 0.55, 0.22, 0.131, Color("925029"))
	K.smile(_body, c, r, -0.048, 0.34, 0.053, 0.016)
	_cushion(Vector3(0, 0.582, -0.055), 0.34)
	for s: float in SIDES:
		for front: bool in [true, false]:
			var m := _part()
			var hinge := Vector3(s * 0.63, -0.04, 0.59 if front else -0.57)
			var length := 1.22 if front else 0.73
			var axis := Vector3(s * length, -0.18, 0.21 if front else -0.6)
			var bend := Vector3(0, 0.05, -0.74 if front else -0.04)
			var width := 0.323 if front else 0.23
			_blade(m, Vector3.ZERO, axis, Vector3.UP, width, 0.093, bend, green, _coat)
			for j in m.verts.size():
				var p := m.verts[j]
				var u := p.x * s / length
				var spots := sin(18*u) * cos(12 * (p.z - u * axis.z - bend.z * u*u))
				m.colors[j] = m.colors[j].lerp(dark, smoothstep(0.1, 0.78, spots) * 0.61)
			_wash(m, -1.0, 1.5, hinge.z)
			var f := _mesh(m, "Paddle", hinge)
			f.set_meta("side", s)
			f.set_meta("front", front)
			paddles.append(f)
	var tk := _part()
	K.limb(tk, Vector3.ZERO, Vector3(0, -0.045, -0.49), 0.148, 0.026, green, 12)
	tail = _mesh(tk, "Tail", Vector3(0, -0.064, -0.94))


func _scute(angle: float, half_arc: float, ring: int, tile: Color) -> void:
	var lat := 0.629 if ring == 0 else 1.105
	for row in 9:
		for col in 9:
			var u := (col - 4.0) / 4.0
			var v := (row - 4.0) / 4.0
			var a := angle + half_arc * 0.96 * u * (1.0 - 0.16 * pow(v, 4))
			var b := lat + v * (0.242 if ring == 0 else 0.214) * (1.0 - 0.13 * pow(u, 4))
			var out := Vector3(sin(b)*sin(a), cos(b), sin(b)*cos(a))
			var r := Vector3(0.965, 0.58, 1.14)
			var n := (out / r).normalized()
			var edge := pow(u, 4) + pow(v, 4)
			var h := 0.038 - edge * 0.042
			var p := out * r + n * h
			var ink := tile.lightened(0.23 * smoothstep(0.02, 0.4, edge)).darkened(0.33 * smoothstep(0.45, 1, edge))
			var tangent := Vector3(cos(a), 0, -sin(a))
			n = (n + 0.48 * (tangent * u*u*u + n.cross(tangent) * v*v*v)).normalized()
			var i := _body.add_vertex(p, n, ink)
			if row > 0 and col > 0:
				_body.add_tri_idx(i - 10, i - 1, i, n)
				_body.add_tri_idx(i, i - 9, i - 10, n)


func _duck() -> void:
	position.y = 0.24
	_body.finish = K.Finish.DOWN
	var cream := _coat.lightened(0.54)
	var c := Vector3(0, 0.91, 0.93)
	var r := Vector3(0.68, 0.65, 0.65)
	K.blob(_body, Vector3(0, 0.056, 0), Vector3(0.91, 0.657, 1.27), _coat, cream, Basis.IDENTITY, 20, 32)
	K.blob(_body, c, r, _coat, cream, Basis.IDENTITY, 20, 32)
	K.forelock(_body, c, r, _coat.lightened(0.12), 1.4)
	for s: float in SIDES:
		K.blob(_body, Vector3(s*0.82, 0.14, 0.09), Vector3(0.207, 0.376, 0.562), _coat, _coat.darkened(0.09), Basis.IDENTITY, 10, 18)
		K.wing(_body, Vector3(s*0.961, 0.28, 0.387), s, 1.24, 0.84, _coat, cream)
	_wash(_body, -1.25, 1.45)
	_face(c, r, 0.53, 0.21, 0.169, Color("7e3d1e"))
	var first := _body.verts.size()
	var bill := Vector3(0, 0.767, 1.585)
	K.blob(_body, bill + Vector3(0, -0.107, -0.026), Vector3(0.335, 0.084, 0.311), _light.darkened(0.23))
	K.blob(_body, bill + Vector3(0, -0.058, 0), Vector3(0.356, 0.045, 0.343), Color("883d30"))
	K.blob(_body, bill, Vector3(0.373, 0.109, 0.371), _light.lightened(0.1), _light, Basis.IDENTITY, 10, 22)
	for s: float in SIDES:
		K.blob(_body, bill + Vector3(s*0.118, 0.101, 0.05), Vector3(0.024, 0.012, 0.042), _light.darkened(0.55))
	_body.coat(first, K.Finish.SATIN)
	_cushion(Vector3(0, 0.682, -0.217), 0.35)
	var m := _part()
	for j in [-1, 0, 1]:
		K.vane(m, Vector3(0, -0.14, 0.12), Vector3(j*0.32, 0.57 - absf(j)*0.18, -0.68), Vector3.UP, 0.293, 0.145, _coat, cream, -0.095)
	_wash(m, -1.25, 1.45, -0.95)
	tail = _mesh(m, "Feathers", Vector3(0, 0.255, -0.95))


func _seahorse() -> void:
	_body.finish = K.Finish.SCALE
	var c := Vector3(0, 1.424, 0.95)
	var r := Vector3(0.466, 0.475, 0.522)
	var crest := Color("e94667") if _skin == "classic" else _coat.darkened(0.29)
	var mid := Vector3(0, 0.354, -0.013)
	var belly := Vector3(0.57, 0.61, 0.92)
	var span := K.blob(_body, mid, belly, _coat, _light, Basis.IDENTITY, 20, 32)
	K.paint(_body, span, mid, belly, Vector3(0, -1, 1.06), 1.185, _light)
	var neck := K.smooth([Vector3(0, 0.34, 0.43), Vector3(0, 0.66, 0.646), Vector3(0, 1.08, 0.685), c])
	var throat := _body.verts.size()
	K.sweep(_body, neck, K.taper(neck.size(), 0.436, 0.269), _coat, K.NONE, 22)
	for i in range(throat, _body.verts.size()):
		var p := _body.verts[i]
		var bib := (1.0 - smoothstep(0.18, 0.72, p.y)) * smoothstep(0.52, 0.85, p.z)
		_body.colors[i] = _coat.lerp(_light, bib)
	for j in 5:
		var pt: Vector3 = neck[2+j]
		var radius := lerpf(0.436, 0.269, (2+j)/12.0)
		K.blob(_body, pt + Vector3(0, 0, radius*0.70), Vector3(radius*0.77, 0.101, radius*0.43), _light, _light.darkened(0.2), Basis(Vector3.RIGHT, -0.26))
	K.blob(_body, c, r, _coat, _coat.lightened(0.28), Basis.IDENTITY, 18, 30)
	var lip := Vector3(0, 1.308, 1.886)
	K.sweep(_body, [c + Vector3(0, -0.057, 0.305), Vector3(0, 1.332, 1.544), Vector3(0, 1.31, 1.739), lip], [0.226, 0.157, 0.118, 0.143], _coat.lightened(0.09), K.NONE, 18)
	for j in 5:
		var a := -0.33 + 0.347*j
		var d := Vector3(0, cos(a), -sin(a))
		var axis := d * (0.49 - 0.027*j)
		_blade(_body, c + d*0.31, axis, Vector3.RIGHT, 0.127, 0.086, Vector3(0, 0, -0.117), crest, _light)
	for s: float in SIDES:
		for i in 3:
			var d := Vector3(s * 0.29, 0.17 - i*0.155, -0.353)
			K.vane(_body, c + Vector3(s*0.356, -0.043, -0.17), d, Vector3(s, 0, 0), 0.096, 0.047, crest, _light)
		for i in 6:
			var a := -0.77 + i * 0.25
			K.patch(_body, mid, belly, Vector3(s, 0.15 + sin(a*4.0)*0.13, a), 0.059 if i%2 == 0 else 0.038, _light)
	_wash(_body, -1.22, 1.686)
	_face(c, r, 0.72, 0.16, 0.14, Color("33ba98"))
	K.oval(_body, lip + Vector3(0, 0, 0.094), 0.147, 0.127, 0.044, _light)
	K.blob(_body, lip + Vector3(0, 0, 0.115), Vector3(0.114, 0.097, 0.038), Color("893644"))
	_cushion(Vector3(0, 0.898, -0.247), 0.319)
	var m := _part()
	var curl := [Vector3(0, 0.13, 0.22), Vector3.ZERO]
	for i in 33:
		var a := i * 0.175
		var radius := 0.58 - i * 0.0134
		curl.append(Vector3(0, 0.082 - radius * sin(a), -0.625 + radius*cos(a)))
	K.sweep(m, curl, K.taper(curl.size(), 0.235, 0.073), _coat, _light, 16, _coat.lerp(_light, 0.39), 4)
	for j in 4:
		K.vane(m, Vector3(0, 0.16, 0.16), Vector3(0, 0.582 - 0.104*j, -0.20 - 0.136*j), Vector3.RIGHT, 0.125, 0.054, crest, _light)
	_wash(m, -1.22, 1.686, -0.754)
	tail = _mesh(m, "Curl", Vector3(0, 0.194, -0.754))
