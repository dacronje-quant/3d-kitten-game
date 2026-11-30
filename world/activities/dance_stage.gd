@tool
class_name DanceStage
extends Interactable
## Fairy Ballet Isle's round stage: tap the music button and she twirls a
## pirouette while a music-box tune plays and sparkles swirl round her.

@export var stage_radius := 2.6
@export var stage_color := Color(1.0, 0.8, 0.9)

const TUNE := [4, 5, 7, 5, 4, 2, 4, 0, 2, 4, 5, 4]

var _t := 0.0
var _note := 0
var _sparkle: CPUParticles3D


func _init() -> void:
	icon = Icon.MUSIC
	active_icon = Icon.MUSIC
	zone_radius = 2.4
	prompt_height = 2.2


func _ready() -> void:
	super()
	var mk := MeshKit.new()
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0)), stage_radius + 0.15, stage_radius, 0.4, 28, Color(1.0, 0.82, 0.4), true, 1, stage_color)
	for k in 3:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.36, 0)), stage_radius * (0.8 - k * 0.25), stage_radius * (0.8 - k * 0.25) + 0.08, 0.005, 28, [Color(1, 1, 1), Color(0.85, 0.75, 1.0), Color(1.0, 0.65, 0.8)][k], false)
	for k in 8:
		var a := TAU * k / 8.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * (stage_radius + 0.1), 0.38, sin(a) * (stage_radius + 0.1))), 0.12, Color(1, 1, 1), 3, 6)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.PLATFORM
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = stage_radius
	cyl.height = 0.4
	cs.shape = cyl
	cs.position.y = 0.15
	body.add_child(cs)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	_sparkle = CPUParticles3D.new()
	_sparkle.emitting = false
	_sparkle.amount = 40
	_sparkle.lifetime = 1.4
	_sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparkle.emission_ring_axis = Vector3.UP
	_sparkle.emission_ring_radius = 0.9
	_sparkle.emission_ring_inner_radius = 0.6
	_sparkle.emission_ring_height = 0.2
	_sparkle.gravity = Vector3(0, 1.0, 0)
	_sparkle.orbit_velocity_min = 0.6
	_sparkle.orbit_velocity_max = 0.9
	var qm := QuadMesh.new()
	qm.size = Vector2(0.12, 0.12)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.0, 0.85, 0.95)
	FxMat.sprite(qm, sm, "sparkle")
	_sparkle.mesh = qm
	_sparkle.local_coords = false
	add_child(_sparkle, false, Node.INTERNAL_MODE_BACK)


func begin(p: KittenPlayer) -> void:
	_t = 0.0
	_note = 0
	_sparkle.global_position = p.global_position + Vector3.UP * 0.3
	_sparkle.emitting = true


func drive(p: KittenPlayer, delta: float) -> void:
	_t += delta
	# Twirl faster and faster, then a graceful stop.
	var spin := TAU * 2.2 * delta * (0.5 + smoothstep(0.0, 1.0, _t / 1.0)) * (1.0 - smoothstep(2.6, 3.2, _t))
	p.set_facing(p.kitten.rotation.y + spin)
	p.kitten.anim = Kitten.Anim.IDLE if _t < 2.8 else Kitten.Anim.SIT
	p.kitten.position.y = absf(sin(_t * 4.0)) * 0.12
	if _note < TUNE.size() and _t > _note * 0.26:
		Sfx.note(TUNE[_note], global_position)
		_note += 1
	if _t > 3.4:
		p.kitten.position = Vector3.ZERO
		p.celebrate()
		p.end_activity()


func finish(_p: KittenPlayer) -> void:
	_sparkle.emitting = false
