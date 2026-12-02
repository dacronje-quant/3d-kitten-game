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
## Set when a worker thread already built it (see Island.prepare).
var prebuilt := false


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


## Ground height at a local (x, z), matching the mesh.
func height_at(x: float, z: float) -> float:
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
			hs[j * (n + 1) + i] = height_at(-e + i * step, -e + j * step)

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
	if h > 0.6:
		c = c.lerp(p.path_color, _path_weight(x, z) * 0.9)
	return c
