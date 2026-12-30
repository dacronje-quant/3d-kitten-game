class_name GroundShade
extends RefCounted
## Two cheap touches that settle an island's scenery into the light, one draw call each:
## - `patches`: soft contact shade where things stand on the ground, laid over the terrain.
##   (The Mobile renderer has no screen-space ambient occlusion.)
## - `shafts`: beams of sun through the treetops (sun_shafts.gdshader).
## Both only read the terrain, so MeadowDecor may build them on a worker thread.

const PATCH_SHADER := preload("res://world/fx/ground_shade.gdshader")
const SHAFT_SHADER := preload("res://world/fx/sun_shafts.gdshader")
const SPOKES := 12
const LIFT := 0.035
const MAX_SHAFTS := 26

static var _patch_mat: ShaderMaterial
static var _shaft_mat: ShaderMaterial


## `spots`: x, z and the radius of what stands there, in the terrain's space.
static func patches(terrain: IslandTerrain, spots: Array[Vector3]) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for s in spots:
		var reach := s.z * 1.5 + 0.3
		var base := verts.size()
		_put(terrain, verts, cols, s.x, s.y, 1.0)
		# Rings close enough together to lie on the ground's own triangles.
		var rings := clampi(ceili(reach / 0.45), 2, 6)
		for r in range(1, rings + 1):
			var k := float(r) / rings
			# Dark as far as the thing itself reaches, then out softly.
			var dark := 1.0 - smoothstep(s.z / reach * 0.7, 1.0, k)
			for i in SPOKES:
				var a := TAU * i / SPOKES
				_put(terrain, verts, cols, s.x + cos(a) * reach * k, s.y + sin(a) * reach * k, dark)
		for i in SPOKES:
			var j := (i + 1) % SPOKES
			idx.append_array([base, base + 1 + i, base + 1 + j])
			for r in rings - 1:
				var p := base + 1 + r * SPOKES
				var q := p + SPOKES
				idx.append_array([p + i, q + i, q + j, p + i, q + j, p + j])
	if verts.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if _patch_mat == null:
		_patch_mat = ShaderMaterial.new()
		_patch_mat.shader = PATCH_SHADER
		# Before every other see-through thing, her own shadow and the critters' included.
		_patch_mat.render_priority = -2
	var mi := MeshInstance3D.new()
	mi.name = "GroundShade"
	mi.mesh = mesh
	mi.material_override = _patch_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 95.0
	return mi


static func _put(terrain: IslandTerrain, verts: PackedVector3Array, cols: PackedColorArray, x: float, z: float, dark: float) -> void:
	verts.append(Vector3(x, terrain.height_at(x, z) + LIFT, z))
	cols.append(Color(1, 1, 1, dark))


## `tops`: the foot of each tree, w = how high its crown is.
static func shafts(tops: Array[Vector4], rng: RandomNumberGenerator) -> MultiMeshInstance3D:
	var n := mini(tops.size(), MAX_SHAFTS)
	if n == 0:
		return null
	var quad := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(-0.5, 1, 0), Vector3(0.5, 1, 0)])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 1, 2, 3])
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = n
	# (One buffer, not two calls per beam: this runs while an island is streamed in.)
	var buf := PackedFloat32Array()
	buf.resize(n * 16)
	var box := AABB(Vector3(tops[0].x, tops[0].y, tops[0].z), Vector3.ZERO)
	for i in n:
		var t := tops[i]
		var foot := Vector3(t.x + rng.randf_range(-1.1, 1.1), t.y, t.z + rng.randf_range(-1.1, 1.1))
		box = box.expand(foot)
		var o := i * 16
		buf[o] = 1.0
		buf[o + 3] = foot.x
		buf[o + 5] = 1.0
		buf[o + 7] = foot.y
		buf[o + 10] = 1.0
		buf[o + 11] = foot.z
		buf[o + 12] = t.w * rng.randf_range(1.5, 1.9)
		buf[o + 13] = rng.randf_range(0.7, 1.35)
		buf[o + 14] = rng.randf()
	mm.buffer = buf
	if _shaft_mat == null:
		_shaft_mat = ShaderMaterial.new()
		_shaft_mat.shader = SHAFT_SHADER
	var mi := MultiMeshInstance3D.new()
	mi.name = "SunShafts"
	mi.multimesh = mm
	mi.material_override = _shaft_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = box.grow(12.0)
	return mi
