@tool
class_name IslandTerrain
extends Node3D
## Builds an island's ground mesh and trimesh collision from an IslandProfile.
## Use `height_at(x, z)` to stand props on the ground.

@export var profile: IslandProfile:
	set(v):
		if profile and profile.changed.is_connected(_queue_build):
			profile.changed.disconnect(_queue_build)
		profile = v
		if profile:
			profile.changed.connect(_queue_build)
		_queue_build()
@export_range(32, 256) var resolution := 150:
	set(v):
		resolution = v
		_queue_build()
@export var with_collision := true

var _noise := FastNoiseLite.new()
var _coast := FastNoiseLite.new()
var _mesh_instance: MeshInstance3D
var _body: StaticBody3D
var _pending := false
## The heights of the mesh's corners, once it is built.
var _hs := PackedFloat32Array()
## And their colours; alpha is how grassy the ground is there (0 = sand, rock or path).
var _cols := PackedColorArray()
## Set when a worker thread already built it (see Island.prepare).
var prebuilt := false
## Level spots for things that stand on the ground (see make_level).
var _level: Array[Dictionary] = []


func _ready() -> void:
	if not prebuilt:
		build()


func _queue_build() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		build()).call_deferred()


func _prof() -> IslandProfile:
	if profile == null:
		profile = IslandProfile.new()
	return profile


func set_up_noise() -> void:
	var p := _prof()
	_noise.seed = p.seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = p.hill_scale
	_noise.fractal_octaves = 3
	_coast.seed = p.seed + 101
	_coast.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_coast.frequency = 0.9
	_coast.fractal_octaves = 2


## Ground height at a local (x, z): that of the mesh itself once it is built, so what
## stands there neither sinks in nor floats.
func height_at(x: float, z: float) -> float:
	var n := resolution
	var e := extent()
	var fx := (x + e) / (2.0 * e) * n
	var fz := (z + e) / (2.0 * e) * n
	if _hs.size() != (n + 1) * (n + 1) or fx < 0.0 or fz < 0.0 or fx >= n or fz >= n:
		return _shape_at(x, z)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	# (Two triangles a cell, split from its first corner to the one across.)
	var a := _hs[j * (n + 1) + i]
	var d := _hs[(j + 1) * (n + 1) + i + 1]
	if fx >= fz:
		var b := _hs[j * (n + 1) + i + 1]
		return a + (b - a) * fx + (d - b) * fz
	var c := _hs[(j + 1) * (n + 1) + i]
	return a + (c - a) * fz + (d - c) * fx


func corner_heights() -> PackedFloat32Array:
	return _hs


func corner_colors() -> PackedColorArray:
	return _cols


## Grass grows here (nothing about what may stand on it).
func grassy_at(x: float, z: float) -> bool:
	var n := resolution
	var e := extent()
	var i := roundi((x + e) / (2.0 * e) * n)
	var j := roundi((z + e) / (2.0 * e) * n)
	if i < 0 or j < 0 or i > n or j > n or _cols.size() != (n + 1) * (n + 1):
		return false
	return _cols[j * (n + 1) + i].a > 0.3


## Levels the ground for something that needs `radius` metres of it round (x, z), so that
## no part of it ends up under the ground or in the air. Call it before the ground is built
## (from _enter_tree of what the terrain belongs to); then stand the thing at height_at.
## Trees, flowers and grass keep off such a spot by themselves.
func make_level(x: float, z: float, radius: float) -> void:
	set_up_noise()
	var at := Vector2(x, z)
	# Every corner of every triangle under it has to be level.
	var flat := radius + 1.45 * 2.0 * extent() / resolution
	var h := 0.0
	var mix := 0.0
	var steep := 0.0
	for ring: float in [0.0, 0.35, 0.7, 1.0]:
		for k in 12:
			var q := at + Vector2.from_angle(TAU * k / 12.0) * ring * radius
			h += _shape_at(q.x, q.y) * (ring + 0.1)
			mix += ring + 0.1
	h /= mix
	# (On a beach it stays clear of the waves.)
	h = maxf(h, 0.4)
	# So close to another one that they share ground: then they are equally high.
	for l in _level:
		if at.distance_to(l.at) < flat + float(l.flat):
			h = l.height
	for z4 in _prof().flat_zones:
		if at.distance_to(Vector2(z4.x, z4.y)) < flat + z4.z * 0.75:
			h = _prof().plateau_height + z4.w
	for k in 16:
		var q := at + Vector2.from_angle(TAU * k / 16.0) * (flat + 1.5)
		steep = maxf(steep, absf(_shape_at(q.x, q.y) - h))
	_level.append({"at": at, "radius": radius, "flat": flat, "height": h, "soft": clampf(steep * 2.2, 1.2, 5.0)})


## Where something growing at (x, z) has to go to keep `room` metres off whatever stands
## on the level spots: past their edge.
func clear_of_level(x: float, z: float, room: float) -> Vector2:
	var q := Vector2(x, z)
	# (Off one spot it may land on the next one.)
	for again in 8:
		var moved := false
		for l in _level:
			var r: float = float(l.radius) + room
			var off := q - (l.at as Vector2)
			if off.length() < r:
				q = (l.at as Vector2) + (off.normalized() if off.length() > 0.01 else Vector2.RIGHT) * sqrt(r * r + off.length_squared() * 0.5)
				moved = true
		if not moved:
			break
	return q


func _shape_at(x: float, z: float) -> float:
	var natural := wild_height_at(x, z)
	if _level.is_empty():
		return natural
	# The flat zones hold their own against the edge of a level spot, and the other way round.
	var hold := 1.0
	for z4 in _prof().flat_zones:
		hold += _pull(1.0 - smoothstep(z4.z * 0.75, z4.z * 1.35, Vector2(x - z4.x, z - z4.y).length()))
	var sum := natural * hold
	for l in _level:
		var w := _pull(1.0 - smoothstep(float(l.flat), float(l.flat) + float(l.soft), Vector2(x, z).distance_to(l.at)))
		sum += float(l.height) * w
		hold += w
	return sum / hold


## 0 at the far edge, endless in the middle: whoever is at home somewhere decides there.
func _pull(w: float) -> float:
	return w / (1.0 - w + 0.0001)


## The height it would have without the level spots.
func wild_height_at(x: float, z: float) -> float:
	var p := _prof()
	var q := Vector2(x / p.stretch.x, z / p.stretch.y) / p.radius
	var r := q.length()
	var ang := atan2(q.y, q.x)
	var coast := 1.0 + p.coast_noise * _coast.get_noise_2d(cos(ang) * 1.5, sin(ang) * 1.5)
	var rn := r / coast
	var hills := p.plateau_height + p.hill_height * _noise.get_noise_2d(x, z)
	var beach := lerpf(-0.9, 0.45, smoothstep(1.06, 0.9, rn))
	var h := lerpf(beach, hills, smoothstep(0.88, 0.7, rn))
	for z4 in p.flat_zones:
		var d := Vector2(x - z4.x, z - z4.y).length()
		var w := 1.0 - smoothstep(z4.z * 0.75, z4.z * 1.35, d)
		h = lerpf(h, p.plateau_height + z4.w, w)
	if rn > 1.0:
		h = lerpf(h, p.sea_depth, smoothstep(1.0, 1.45, rn))
	return h


func _path_weight(x: float, z: float) -> float:
	var p := _prof()
	var best := INF
	var pt := Vector2(x, z)
	for line in p.paths:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var ab := b - a
			var t := clampf((pt - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			best = minf(best, pt.distance_to(a + ab * t))
	var wob := 0.25 * _noise.get_noise_2d(x * 9.0, z * 9.0)
	return 1.0 - smoothstep(p.path_width * 0.5 - 0.2, p.path_width * 0.5 + 0.25, best + wob)


func extent() -> float:
	var p := _prof()
	return p.radius * 1.5 * maxf(p.stretch.x, p.stretch.y)


func build() -> void:
	set_up_noise()
	var p := _prof()
	var n := resolution
	var e := extent()
	var step := 2.0 * e / n
	var hs := PackedFloat32Array()
	hs.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			hs[j * (n + 1) + i] = _shape_at(-e + i * step, -e + j * step)
	_hs = hs

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	verts.resize(hs.size())
	normals.resize(hs.size())
	colors.resize(hs.size())
	for j in n + 1:
		for i in n + 1:
			var k := j * (n + 1) + i
			var x := -e + i * step
			var z := -e + j * step
			var h := hs[k]
			var hl := hs[j * (n + 1) + maxi(i - 1, 0)]
			var hr := hs[j * (n + 1) + mini(i + 1, n)]
			var hd := hs[maxi(j - 1, 0) * (n + 1) + i]
			var hu := hs[mini(j + 1, n) * (n + 1) + i]
			var nrm := Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
			verts[k] = Vector3(x, h, z)
			normals[k] = nrm
			var concav := (hl + hr + hd + hu) * 0.25 - h
			var ao := clampf(1.0 - maxf(concav, 0.0) * 1.45, 0.80, 1.0) * clampf(0.92 + nrm.y * 0.08, 0.90, 1.0)
			var col := _ground_color(x, z, h, nrm)
			colors[k] = Color(col.r * ao, col.g * ao, col.b * ao, col.a)

	_cols = colors

	var idx := PackedInt32Array()
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			var b := a + 1
			var c := a + n + 1
			var d := c + 1
			if hs[a] < p.sea_depth + 0.2 and hs[b] < p.sea_depth + 0.2 and hs[c] < p.sea_depth + 0.2 and hs[d] < p.sea_depth + 0.2:
				continue
			# Clockwise when seen from above (+Y), which Godot treats as the front face.
			idx.append_array([a, b, d, a, d, c])

	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, MeshKit.material())

	if _mesh_instance == null:
		_mesh_instance = MeshInstance3D.new()
		_mesh_instance.name = "Ground"
		add_child(_mesh_instance, false, Node.INTERNAL_MODE_BACK)
	_mesh_instance.mesh = mesh

	if with_collision:
		if _body == null:
			_body = StaticBody3D.new()
			_body.name = "GroundBody"
			_body.collision_layer = Layers.WORLD
			_body.collision_mask = 0
			add_child(_body, false, Node.INTERNAL_MODE_BACK)
			var cs := CollisionShape3D.new()
			_body.add_child(cs)
		(_body.get_child(0) as CollisionShape3D).shape = mesh.create_trimesh_shape()


func _ground_color(x: float, z: float, h: float, nrm: Vector3) -> Color:
	var p := _prof()
	var tint := 0.5 + 0.5 * _noise.get_noise_2d(x * 3.1 + 40.0, z * 3.1)
	var grass := p.grass_color.lerp(p.grass_color_2, tint)
	var sand_w := 1.0 - smoothstep(0.55, 1.05, h + 0.25 * _noise.get_noise_2d(x * 4.0, z * 4.0))
	var c := grass.lerp(p.sand_color, sand_w)
	if h < -0.4:
		c = c.lerp(p.seabed_color, smoothstep(-0.4, -3.0, h))
	var steep := smoothstep(0.82, 0.62, nrm.y)
	c = c.lerp(p.rock_color, steep)
	var path := _path_weight(x, z) if h > 0.6 else 0.0
	c = c.lerp(p.path_color, path * 0.9)
	# (The ground's shader has no use for alpha; the grass on it has.)
	c.a = (1.0 - sand_w) * (1.0 - steep) * (1.0 - path)
	for l in _level:
		if Vector2(x, z).distance_to(l.at) < float(l.radius):
			c.a = 0.0
	return c
