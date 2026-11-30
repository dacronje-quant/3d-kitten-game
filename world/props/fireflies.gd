@tool
class_name Fireflies
extends CPUParticles3D
## Drifting glowing fireflies over the meadow, only at night.

@export var area := Vector3(30, 2.5, 26)


func _ready() -> void:
	add_to_group("night_only")
	amount = 70
	lifetime = 6.0
	preprocess = 6.0
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = area * 0.5
	direction = Vector3.UP
	spread = 180.0
	gravity = Vector3.ZERO
	initial_velocity_min = 0.1
	initial_velocity_max = 0.4
	orbit_velocity_min = 0.0
	scale_amount_min = 0.6
	scale_amount_max = 1.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.1, 0.1)
	var m := StandardMaterial3D.new()
	m.disable_receive_shadows = true  # shaded so EMISSION counts (unshaded ignores it -> no bloom)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.85, 1.0, 0.45)
	m.emission_enabled = true
	m.emission = Color(0.85, 1.0, 0.45)
	m.emission_energy_multiplier = 3.0
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	FxMat.sprite(qm, m, "dot")
	mesh = qm
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.2, 1))
	curve.add_point(Vector2(0.8, 1))
	curve.add_point(Vector2(1, 0))
	scale_amount_curve = curve
	visible = false
