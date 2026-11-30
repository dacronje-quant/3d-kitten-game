class_name CreatorStage
extends Node3D
## The little magic stage under her kitten while the Cat Creator is open:
## a soft glowing ring on the grass, sparkles drifting up round her, and a
## sparkle "poof" whenever she picks a new breed or rolls a random cat.

var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _sparks: CPUParticles3D
var _burst: CPUParticles3D


func _ready() -> void:
	_build_ring()
	_sparks = _make_particles(10, 2.0, false)
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparks.emission_ring_axis = Vector3.UP
	_sparks.emission_ring_radius = 0.95
	_sparks.emission_ring_inner_radius = 0.7
	_sparks.emission_ring_height = 0.05
	_sparks.direction = Vector3.UP
	_sparks.spread = 12.0
	_sparks.initial_velocity_min = 0.2
	_sparks.initial_velocity_max = 0.45
	_sparks.gravity = Vector3(0, 0.05, 0)
	_sparks.emitting = true
	_burst = _make_particles(24, 1.0, true)
	_burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_burst.emission_sphere_radius = 0.35
	_burst.position = Vector3.UP * 0.55
	_burst.direction = Vector3.UP
	_burst.spread = 180.0
	_burst.initial_velocity_min = 1.6
	_burst.initial_velocity_max = 3.0
	_burst.gravity = Vector3(0, -1.5, 0)
	scale = Vector3.ONE * 0.01
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A sparkle burst round her (new breed, random cat, ready to play).
func poof() -> void:
	if _burst:
		_burst.restart()


## Shrinks away, then frees itself.
func vanish() -> void:
	if _sparks:
		_sparks.emitting = false
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _build_ring() -> void:
	_ring = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.0, 3.0)
	_ring.mesh = pm
	_ring.position.y = 0.04
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 glow : source_color = vec3(1.0, 0.86, 0.55);
uniform vec3 rim : source_color = vec3(1.0, 0.62, 0.78);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float ang = atan(p.y, p.x);
	// Soft pool of light, a bright ring and a slowly turning dotted outer ring.
	float pool = (1.0 - smoothstep(0.0, 0.78, d)) * 0.32;
	float ring = 1.0 - smoothstep(0.0, 0.035, abs(d - 0.66));
	float dots = (1.0 - smoothstep(0.0, 0.03, abs(d - 0.86))) * step(0.55, fract(ang * 3.8197 + TIME * 0.12));
	float pulse = 0.85 + 0.15 * sin(TIME * 2.2);
	vec3 col = mix(glow, rim, smoothstep(0.55, 0.9, d));
	ALBEDO = col;
	ALPHA = clamp((pool + ring * 0.75 + dots * 0.6) * pulse, 0.0, 0.9) * (1.0 - smoothstep(0.9, 1.0, d));
}
"""
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = sh
	_ring.material_override = _ring_mat
	add_child(_ring)


func _make_particles(amount: int, life: float, one_shot: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = one_shot
	p.explosiveness = 1.0 if one_shot else 0.0
	p.emitting = false
	p.local_coords = false
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.2, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(1.0, 0.95, 0.7), Color(1.0, 0.72, 0.86), Color(0.7, 0.85, 1.0)])
	p.color_initial_ramp = grad
	var qm := QuadMesh.new()
	qm.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	FxMat.sprite(qm, m, "sparkle")
	p.mesh = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p
