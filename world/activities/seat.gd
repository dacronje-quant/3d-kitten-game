@tool
class_name Seat
extends Interactable
## A cosy spot to sit, loaf or nap: log seats by the campfire, the window
## seat, the top of the cat tree. The node's origin is where she sits and she
## faces local +Z. Tap the action button (or jump) to get up again.

enum Pose { SIT, LOAF, SLEEP }

@export var pose: Pose = Pose.SIT
## Which way she hops off (local). Zero = forward.
@export var hop_dir := Vector3.ZERO
## Hearts and a purr while she's here.
@export var purr := false

var _t := 0.0
var _hearts: CPUParticles3D


func _init() -> void:
	icon = Icon.SIT
	active_icon = Icon.SIT


func _ready() -> void:
	super()
	if purr and not Engine.is_editor_hint():
		_hearts = Seat.make_hearts()
		add_child(_hearts)


func can_use(p: KittenPlayer) -> bool:
	return rider == null and not has_meta("npc")


func begin(p: KittenPlayer) -> void:
	_t = 0.0
	p.global_position = global_position
	var z := global_transform.basis.z
	p.set_facing(atan2(z.x, z.z))
	p.kitten.anim = _anim()
	if _hearts:
		_hearts.global_position = global_position + Vector3.UP * 1.1
		_hearts.emitting = true
	if purr:
		Sfx.play("purr", global_position)


func drive(p: KittenPlayer, delta: float) -> void:
	_t += delta
	p.global_position = global_position
	p.kitten.anim = _anim()


func finish(_p: KittenPlayer) -> void:
	if _hearts:
		_hearts.emitting = false


func _anim() -> Kitten.Anim:
	match pose:
		Pose.LOAF:
			return Kitten.Anim.LOAF
		Pose.SLEEP:
			return Kitten.Anim.SLEEP
	return Kitten.Anim.SIT


func _hop() -> Vector3:
	var d := global_transform.basis * hop_dir if hop_dir != Vector3.ZERO else global_transform.basis.z
	d.y = 0.0
	return d.normalized()


func on_jump(p: KittenPlayer) -> void:
	p.set_facing(atan2(_hop().x, _hop().z))
	p.end_activity(_hop() * 2.8 + Vector3.UP * p.metrics.jump_velocity() * 0.8, true)


func on_action(p: KittenPlayer) -> void:
	p.set_facing(atan2(_hop().x, _hop().z))
	p.end_activity(_hop() * 2.0 + Vector3.UP * 5.0)


## Little pink hearts that float up (purring, eating, friends).
static func make_hearts() -> CPUParticles3D:
	var h := CPUParticles3D.new()
	h.emitting = false
	h.amount = 6
	h.lifetime = 1.6
	h.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	h.emission_sphere_radius = 0.3
	h.direction = Vector3.UP
	h.spread = 25.0
	h.gravity = Vector3(0, 0.6, 0)
	h.initial_velocity_min = 0.4
	h.initial_velocity_max = 0.8
	h.scale_amount_min = 0.8
	h.scale_amount_max = 1.2
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var pink := Color(1.0, 0.45, 0.62)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(-0.055, 0.03, 0)), 0.075, pink, 4, 8)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0.055, 0.03, 0)), 0.075, pink, 4, 8)
	mk.tri(Vector3(-0.125, 0.02, 0), Vector3(0.125, 0.02, 0), Vector3(0, -0.13, 0), pink, Vector3.BACK)
	mk.tri(Vector3(-0.125, 0.02, 0), Vector3(0.125, 0.02, 0), Vector3(0, -0.13, 0), pink, Vector3.FORWARD)
	var mesh := mk.commit()
	var mat := StandardMaterial3D.new()
	# (Not the vertex colour: a particle that has just set off can be black for a moment.)
	mat.albedo_color = pink
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.surface_set_material(0, mat)
	h.mesh = mesh
	h.local_coords = false
	return h
