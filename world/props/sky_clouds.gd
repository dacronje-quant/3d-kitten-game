class_name SkyClouds
extends Node3D
## A ring of soft, puffy low-poly clouds far out round the world, drifting
## slowly. They're lit by the sun (so they glow at sunset and dim at night)
## and ignore the fog so they stay crisp against the sky.

@export var count := 22
@export var radius := 700.0
@export var drift := 0.004
@export var seed := 11


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var mk := MeshKit.new()
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.12, 0.12)
		var r := radius * rng.randf_range(0.75, 1.15)
		var c := Vector3(cos(a) * r, rng.randf_range(110.0, 190.0), sin(a) * r)
		var w := rng.randf_range(40.0, 75.0)
		# Each cloud is a row of overlapping squashed puffs along its tangent.
		var tangent := Vector3(-sin(a), 0, cos(a))
		var puffs := rng.randi_range(4, 7)
		for k in puffs:
			var u := (float(k) / (puffs - 1) - 0.5) * 2.0
			var pr := w * 0.32 * (1.0 - absf(u) * 0.45) * rng.randf_range(0.85, 1.15)
			var p := c + tangent * u * w * 0.55 + Vector3(0, rng.randf_range(-3.0, 6.0) + (1.0 - absf(u)) * pr * 0.3, 0)
			mk.sphere(Transform3D(Basis.IDENTITY, p), pr, Color(1, 1, 1), 5, 10, 0.06, i * 7 + k, 0.55, Color(0.82, 0.86, 0.95))
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.disable_fog = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.disable_receive_shadows = true
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 200.0
	add_child(mi)


func _process(delta: float) -> void:
	rotation.y += drift * delta
	# Stay centred on the camera so they always ring the horizon.
	var cam := get_viewport().get_camera_3d()
	if cam:
		global_position = Vector3(cam.global_position.x, 0.0, cam.global_position.z)
