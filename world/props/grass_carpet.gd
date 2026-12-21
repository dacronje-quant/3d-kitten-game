class_name GrassCarpet
extends MultiMeshInstance3D
## A thick lawn round the kitten, wherever she goes on an island. It is one draw call: a few
## thousand tufts that the graphics chip wraps round the camera like a carpet that is always
## rolled out under her (grass_carpet.gdshader). They stand exactly on the ground, have its
## colour, part for her paws and ripple when she lands.
##
## Where something stands on the ground no grass grows. Nobody has to say where that is: a few
## short rays per frame feel for it round the camera (`_feel`), nearest first, and later on
## now and then again, in case something has moved.
##
## MeadowDecor lays one on every island with grass on it.

const TILE := 30.0
const TUFTS := 5200
const BLADES := 5
## The spots that are felt out are this big, and are done in squares of so many.
const CELL := 0.5
const CHUNK := 8
## What feeling may take of a physics frame.
const FEEL_USEC := 600
## How high the grass is on each kind of island (none = no lawn).
const TALL := {
	MeadowDecor.Kind.MEADOW: 0.27, MeadowDecor.Kind.BEACH: 0.24, MeadowDecor.Kind.MUSHROOM: 0.25,
	MeadowDecor.Kind.CANDY: 0.19, MeadowDecor.Kind.WIZARD: 0.26, MeadowDecor.Kind.FAIRY: 0.23,
	MeadowDecor.Kind.JUNGLE: 0.34,
}

static var _tufts: MultiMesh
static var _night := 0.0
## The last thump on the ground: where, and when (see thump).
static var _thump_at := Vector3.INF
static var _thump_power := 0.0
static var _thump_id := 0

var terrain: IslandTerrain
var _mat: ShaderMaterial
var _free := PackedByteArray()
var _cells := 0
var _free_tex: ImageTexture
var _felt := PackedByteArray()      # per square: 1 = done
var _chunks := 0
var _near: Array[Vector2i] = []     # squares round the middle one, nearest first
var _middle := Vector2i(-99, -99)
var _next := 0
var _again := 0
var _centre := Vector2.ZERO
var _paws: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _paw_timer := 0.0
var _ripple_id := 0
var _ripple_t := 9.0


static func make(ground: IslandTerrain, kind: MeadowDecor.Kind) -> GrassCarpet:
	if not TALL.has(kind) or ground.corner_heights().is_empty():
		return null
	var g := GrassCarpet.new()
	g.name = "GrassCarpet"
	g.terrain = ground
	g._set_up(float(TALL[kind]))
	return g


## She lands: a ring runs through the grass. `power` 0 to 1.
static func thump(at: Vector3, power: float) -> void:
	_thump_at = at
	_thump_power = clampf(power, 0.0, 1.0)
	_thump_id += 1


static func set_night(amount: float) -> void:
	_night = amount


func _set_up(tall: float) -> void:
	if _tufts == null:
		_tufts = _make_tufts()
	multimesh = _tufts
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var e := terrain.extent()
	var n := terrain.resolution + 1
	_cells = ceili(2.0 * e / CELL)
	_chunks = ceili(float(_cells) / CHUNK)
	_free.resize(_cells * _cells)
	_felt.resize(_chunks * _chunks)
	_free_tex = ImageTexture.create_from_image(Image.create_from_data(_cells, _cells, false, Image.FORMAT_R8, _free))
	var hs := Image.create_from_data(n, n, false, Image.FORMAT_RF, terrain.corner_heights().to_byte_array())
	var cs := Image.create_from_data(n, n, false, Image.FORMAT_RGBAF, terrain.corner_colors().to_byte_array())
	cs.convert(Image.FORMAT_RGBA8)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://world/props/grass_carpet.gdshader")
	_mat.set_shader_parameter("heights", ImageTexture.create_from_image(hs))
	_mat.set_shader_parameter("lawn", ImageTexture.create_from_image(cs))
	_mat.set_shader_parameter("free_spots", _free_tex)
	_mat.set_shader_parameter("detail_tex", MeshKit.DETAIL_TEX)
	_mat.set_shader_parameter("extent", e)
	_mat.set_shader_parameter("tile", TILE)
	_mat.set_shader_parameter("tall", tall)
	material_override = _mat
	var reach := ceili(TILE * 0.5 / (CELL * CHUNK)) + 1
	for j in range(-reach, reach + 1):
		for i in range(-reach, reach + 1):
			if Vector2(i, j).length() <= reach:
				_near.append(Vector2i(i, j))
	_near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() < b.length_squared())
	visible = false


static func _make_tufts() -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in BLADES:
		var at := Vector3.ZERO if b == 0 else Vector3(rng.randf_range(0.07, 0.19), 0.0, 0.0).rotated(Vector3.UP, TAU * b / (BLADES - 1.0) + rng.randf())
		var wide := Vector3(rng.randf_range(0.026, 0.038), 0.0, 0.0).rotated(Vector3.UP, rng.randf() * TAU)
		var lean := Vector3(at.x, 0.0, at.z) * rng.randf_range(0.5, 1.1)
		var h := rng.randf_range(0.7, 1.1)
		# Two levels and a tip, curving outwards.
		var pts := [[at - wide, 0.0], [at + wide, 0.0],
			[at - wide * 0.72 + lean * 0.30 + Vector3(0, h * 0.52, 0), 0.52], [at + wide * 0.72 + lean * 0.30 + Vector3(0, h * 0.52, 0), 0.52],
			[at + lean + Vector3(0, h, 0), 1.0]]
		for t: int in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.0, pts[t][1]))
			st.add_vertex(pts[t][0])
	st.index()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = TUFTS
	# Spread evenly: one tuft somewhere in each little square of the tile.
	var side := ceili(sqrt(float(TUFTS)))
	var buf := PackedFloat32Array()
	buf.resize(TUFTS * 16)
	var order := range(side * side)
	for i in TUFTS:
		var j := rng.randi_range(i, order.size() - 1)
		var k: int = order[j]
		order[j] = order[i]
		var o := i * 16
		buf[o] = 1.0
		buf[o + 5] = 1.0
		buf[o + 10] = 1.0
		buf[o + 12] = (k % side + rng.randf()) / side
		buf[o + 13] = (k / side + rng.randf()) / side
		buf[o + 14] = rng.randf()
		buf[o + 15] = rng.randf()
	mm.buffer = buf
	return mm


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var shown := false
	if cam and is_instance_valid(terrain):
		var here := terrain.global_transform.affine_inverse() * cam.global_transform
		# (Not from high up in the air, where it would be a round spot on the island.)
		var e := terrain.extent()
		var front := Vector2(-here.basis.z.x, -here.basis.z.z)
		if front.length() < 0.05:
			front = Vector2(-here.basis.y.x, -here.basis.y.z) * -signf(here.basis.z.y)
		_centre = Vector2(here.origin.x, here.origin.z) + front.normalized() * TILE * 0.27
		if absf(_centre.x) < e and absf(_centre.y) < e:
			var ground := terrain.height_at(_centre.x, _centre.y)
			shown = here.origin.y > ground - 6.0 and here.origin.y < ground + 16.0 and ground > 0.3
			if shown:
				custom_aabb = AABB(Vector3(_centre.x - TILE * 0.5, ground - 6.0, _centre.y - TILE * 0.5), Vector3(TILE, 12.0, TILE))
	if visible != shown:
		visible = shown
	if not shown:
		return
	_mat.set_shader_parameter("centre", _centre)
	_mat.set_shader_parameter("night_amount", _night)
	_move_paws(delta)


## She pushes the grass aside, and it takes a moment to stand up again behind her.
func _move_paws(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null:
		return
	var inv := terrain.global_transform.affine_inverse()
	var at := inv * p.global_position
	_paw_timer -= delta
	if _paw_timer <= 0.0:
		_paw_timer = 0.16
		for i in range(3, 0, -1):
			_paws[i] = _paws[i - 1]
	_paws[0] = Vector4(at.x, at.y, at.z, 1.0)
	for i in range(1, 4):
		_paws[i].w = move_toward(_paws[i].w, 0.0, delta * 1.7)
	_mat.set_shader_parameter("paws", _paws)
	if _ripple_id != _thump_id:
		_ripple_id = _thump_id
		_ripple_t = 0.0
	if _ripple_t < 1.0:
		_ripple_t = minf(_ripple_t + delta * 1.6, 1.0)
		var q := inv * _thump_at
		_mat.set_shader_parameter("ripple", Vector4(q.x, q.z, 0.3 + 4.2 * _ripple_t * (0.5 + 0.5 * _thump_power),
			_thump_power * (1.0 - _ripple_t)))


func _physics_process(_delta: float) -> void:
	if not visible or not is_visible_in_tree():
		return
	var e := terrain.extent()
	var m := Vector2i(((_centre + Vector2(e, e)) / (CELL * CHUNK)).floor())
	if m != _middle:
		_middle = m
		_next = 0
	var until := Time.get_ticks_usec() + FEEL_USEC
	var changed := false
	while _next < _near.size() and Time.get_ticks_usec() < until:
		var c := _middle + _near[_next]
		_next += 1
		if c.x >= 0 and c.y >= 0 and c.x < _chunks and c.y < _chunks and _felt[c.y * _chunks + c.x] == 0:
			_felt[c.y * _chunks + c.x] = 1
			changed = _feel(c) or changed
	if _next >= _near.size() and not changed:
		# All done: look again at one square every now and then.
		_again += 1
		if _again % 24 == 0:
			var c := _middle + _near[(_again / 24) % _near.size()]
			if c.x >= 0 and c.y >= 0 and c.x < _chunks and c.y < _chunks:
				changed = _feel(c)
	if changed:
		_free_tex.update(Image.create_from_data(_cells, _cells, false, Image.FORMAT_R8, _free))


## Finds out for one square where something stands on the ground. True if that is news.
func _feel(chunk: Vector2i) -> bool:
	var e := terrain.extent()
	var to_world := terrain.global_transform
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = Layers.WORLD
	var changed := false
	for j in range(chunk.y * CHUNK, mini((chunk.y + 1) * CHUNK, _cells)):
		for i in range(chunk.x * CHUNK, mini((chunk.x + 1) * CHUNK, _cells)):
			var x := -e + (i + 0.5) * CELL
			var z := -e + (j + 0.5) * CELL
			var bare := 0
			if terrain.grassy_at(x, z):
				var y := terrain.height_at(x, z)
				ray.from = to_world * Vector3(x, y + 1.0, z)
				ray.to = to_world * Vector3(x, y - 0.3, z)
				var hit := space.intersect_ray(ray)
				bare = 255 if hit.is_empty() or terrain.is_ancestor_of(hit.collider) else 0
			var k := j * _cells + i
			if _free[k] != bare:
				_free[k] = bare
				changed = true
	return changed
