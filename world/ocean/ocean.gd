@tool
class_name Ocean
extends MeshInstance3D
## An endless sea: one subdivided plane that follows the camera (snapped to its
## grid so the waves, computed in world space, never swim).

const SHADER := preload("res://world/ocean/ocean.gdshader")

@export var size := 1000.0
@export var cells := 100
@export var sea_level := 0.0


func _ready() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	pm.subdivide_width = cells
	pm.subdivide_depth = cells
	mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = sea_level


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var step := size / cells
	var p := cam.global_position
	global_position = Vector3(snappedf(p.x, step), sea_level, snappedf(p.z, step))
