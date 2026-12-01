@tool
class_name Ocean
extends MeshInstance3D
## An endless sea: a subdivided square that follows the camera (snapped to its
## grid so the waves, computed in world space, never swim), with a flat skirt
## out to `skirt_radius` so the sea never shows a square edge at the horizon.

const SHADER := preload("res://world/ocean/ocean.gdshader")
const RIPPLES := preload("res://world/ocean/water_normal.png")

@export var size := 1000.0
@export var cells := 100
@export var sea_level := 0.0
@export var skirt_radius := 4000.0


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group("ocean")
	mesh = _build_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("ocean_size", size)
	mat.set_shader_parameter("ripple_tex", RIPPLES)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = sea_level


func _build_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var h := size * 0.5
	var step := size / cells
	var n := cells + 1
	for j in n:
		for i in n:
			verts.append(Vector3(-h + i * step, 0.0, -h + j * step))
	for j in cells:
		for i in cells:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	# The skirt: each edge vertex of the square joined to a far ring point.
	var ring: Array[int] = []
	for i in cells:
		ring.append(i)
	for j in cells:
		ring.append(j * n + cells)
	for i in range(cells, 0, -1):
		ring.append(cells * n + i)
	for j in range(cells, 0, -1):
		ring.append(j * n)
	var base := verts.size()
	for k in ring.size():
		var v := verts[ring[k]]
		verts.append(v.normalized() * skirt_radius)
	for k in ring.size():
		var k2 := (k + 1) % ring.size()
		var a := ring[k]
		var b := ring[k2]
		var fa := base + k
		var fb := base + k2
		idx.append_array([a, fa, b, b, fa, fb])
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.custom_aabb = AABB(Vector3(-skirt_radius, -4.0, -skirt_radius), Vector3(skirt_radius * 2.0, 8.0, skirt_radius * 2.0))
	return am


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var step := size / cells
	var p := cam.global_position
	global_position = Vector3(snappedf(p.x, step), sea_level, snappedf(p.z, step))
