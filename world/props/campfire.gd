@tool
class_name Campfire
extends Node3D
## A crackling campfire ringed with stones, with log seats around it. It
## flickers by day and glows warmly at night. Each log is a Seat.

@export var seats := 3
@export var seat_radius := 2.3

var _light: OmniLight3D
var _flames: Node3D
var _t := 0.0


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mk := MeshKit.new()
	var stone := Color(0.62, 0.6, 0.58)
	for k in 10:
		var a := TAU * k / 10.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.75)), 0.22, stone.lerp(Color(0.72, 0.66, 0.6), float(k % 3) / 3.0), 3, 7, 0.15, k, 0.7)
	var wood := Color(0.55, 0.38, 0.26)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var b := Basis(Vector3(cos(a + PI * 0.5), 0, sin(a + PI * 0.5)), 1.1)
		mk.cylinder(Transform3D(b, Vector3(cos(a) * -0.35, 0.05, sin(a) * -0.35)), 0.09, 0.07, 0.8, 6, wood)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), 0.45, 0.4, 0.06, 10, Color(0.25, 0.2, 0.18))
	# Log seats.
	for k in seats:
		var a := TAU * k / seats + 0.5
		var p := Vector3(cos(a), 0, sin(a)) * seat_radius
		var along := Basis(Vector3.UP, -a - PI * 0.5)
		mk.cylinder(Transform3D(along * Basis(Vector3.BACK, PI * 0.5), p + along * Vector3(0.75, 0.32, 0)), 0.32, 0.32, 1.5, 10, wood, true, 1, Color(0.85, 0.7, 0.5))
		var seat := Seat.new()
		seat.name = "Log%d" % k
		seat.pose = Seat.Pose.SIT
		seat.position = p + Vector3.UP * 0.62
		seat.rotation.y = atan2(-p.x, -p.z)
		seat.hop_dir = Vector3(0, 0, -1)
		seat.zone_radius = 0.9
		seat.prompt_height = 1.5
		add_child(seat, false, Node.INTERNAL_MODE_BACK)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.PLATFORM
	body.collision_mask = 0
	for k in seats:
		var a := TAU * k / seats + 0.5
		var p := Vector3(cos(a), 0, sin(a)) * seat_radius
		var cs := CollisionShape3D.new()
		var cap := CylinderShape3D.new()
		cap.radius = 0.32
		cap.height = 1.5
		cs.shape = cap
		cs.transform = Transform3D(Basis(Vector3.UP, -a - PI * 0.5) * Basis(Vector3.BACK, PI * 0.5), p + Vector3(0.0, 0.32, 0))
		body.add_child(cs)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	# Flames: emissive cones that flicker.
	_flames = Node3D.new()
	add_child(_flames, false, Node.INTERNAL_MODE_BACK)
	var fm := MeshKit.new()
	fm.jitter = 0.0
	var cols := [Color(1.0, 0.45, 0.15), Color(1.0, 0.7, 0.2), Color(1.0, 0.9, 0.5)]
	for k in 3:
		var r := 0.38 - k * 0.1
		fm.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)), r, 0.0, 0.9 - k * 0.18, 8, cols[k], false)
	var fmesh := fm.commit()
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.vertex_color_is_srgb = true
	fmat.disable_receive_shadows = true  # shaded so EMISSION counts (unshaded ignores it -> no bloom)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.55, 0.2)
	fmat.emission_energy_multiplier = 1.5
	fmesh.surface_set_material(0, fmat)
	for k in 3:
		var f := MeshInstance3D.new()
		f.mesh = fmesh
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * k / 3.0
		f.position = Vector3(cos(a) * 0.12, 0, sin(a) * 0.12)
		_flames.add_child(f)
	_light = OmniLight3D.new()
	_light.distance_fade_enabled = true  # (mobile: max 8 omni lights per mesh)
	_light.distance_fade_begin = 30.0
	_light.distance_fade_length = 8.0
	_light.light_color = Color(1.0, 0.62, 0.3)
	_light.light_energy = 1.6
	_light.omni_range = 7.0
	_light.position = Vector3(0, 0.9, 0)
	add_child(_light, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	var sparks := CPUParticles3D.new()
	sparks.amount = 12
	sparks.lifetime = 1.4
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.25
	sparks.direction = Vector3.UP
	sparks.spread = 20.0
	sparks.gravity = Vector3(0, 0.8, 0)
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = 1.6
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.0, 0.75, 0.3)
	FxMat.sprite(qm, sm, "dot")
	sparks.mesh = qm
	sparks.position = Vector3(0, 0.6, 0)
	add_child(sparks, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _flames == null:
		return
	_t += delta
	for i in _flames.get_child_count():
		var f := _flames.get_child(i) as Node3D
		var s := 1.0 + 0.18 * sin(_t * (9.0 + i * 2.3) + i) + 0.08 * sin(_t * 23.0 + i * 4.0)
		f.scale = Vector3(1.0, s, 1.0)
	_light.light_energy = 1.6 + 0.35 * sin(_t * 11.0) + 0.2 * sin(_t * 27.0)
