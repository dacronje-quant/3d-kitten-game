@tool
class_name Swing
extends Interactable
## One swing seat hanging from a top bar. This node's origin is the pivot; the
## seat hangs `length` below it and rocks around the local X axis.
##
## Hop on and it swings by itself. Push the stick (or tap the push button) to
## go higher, then jump at the top of the swing to fly off it!

@export var length := 2.6
@export var swing_gravity := 18.0
@export var seat_color := Color(0.45, 0.7, 1.0)
@export var max_swing := 1.15

## Angle (radians) and angular speed of the seat.
var theta := 0.0
var omega := 0.0
## An NPC kitten riding it (it then swings gently on its own).
var npc: Node3D
var _target := 0.6
var _seat: Node3D


func _init() -> void:
	icon = Icon.SWING
	active_icon = Icon.PUSH
	zone_radius = 1.0
	zone_height = 1.6
	prompt_height = 1.5


func _ready() -> void:
	zone_offset = Vector3(0, -length - 0.55, 0)
	super()
	_seat = Node3D.new()
	add_child(_seat, false, Node.INTERNAL_MODE_BACK)
	var mk := MeshKit.new()
	var rope := Color(0.95, 0.9, 0.8)
	for sx: float in [-0.42, 0.42]:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx, -length, 0)), 0.035, 0.035, length, 5, rope, false)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -length - 0.04, 0)), Vector3(1.0, 0.1, 0.6), seat_color.darkened(0.15), seat_color)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_seat.add_child(mi)


func can_use(_p: KittenPlayer) -> bool:
	return rider == null and npc == null


func prompt_position() -> Vector3:
	return seat_position() + Vector3.UP * 1.5


## World position of the top of the seat right now.
func seat_position() -> Vector3:
	return global_transform * (Basis(Vector3.RIGHT, theta) * Vector3(0, -length + 0.02, 0))


## World yaw she faces on the seat (the swing's local +Z).
func seat_yaw() -> float:
	var z := global_transform.basis.z
	return atan2(z.x, z.z)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _seat == null:
		return
	if rider or npc:
		var e := 0.5 * omega * omega * length * length + swing_gravity * length * (1.0 - cos(theta))
		var e_t := swing_gravity * length * (1.0 - cos(_target))
		var pump := clampf((e_t - e) * 0.09, -1.2, 2.4)
		var dir := signf(omega) if absf(omega) > 0.05 else 1.0
		omega += (-(swing_gravity / length) * sin(theta) + pump * dir - 0.02 * omega) * delta
		if npc and rider == null:
			_target = 0.45
	else:
		omega += (-(swing_gravity / length) * sin(theta) - 0.9 * omega) * delta
	theta = clampf(theta + omega * delta, -1.4, 1.4)
	_seat.rotation.x = theta


func begin(p: KittenPlayer) -> void:
	_target = 0.6
	if absf(omega) < 0.1:
		omega = 1.2
	_place(p)
	Sfx.play("whee", seat_position(), 1.3, -8.0)


func drive(p: KittenPlayer, delta: float) -> void:
	# Pushing the stick pumps higher; letting go settles back to a gentle swing.
	var push := p.stick().length()
	if push > 0.3:
		_target = minf(_target + push * 0.5 * delta, max_swing)
	else:
		_target = maxf(_target - 0.08 * delta, 0.6)
	_place(p)


func _place(p: KittenPlayer) -> void:
	p.global_position = seat_position()
	p.set_facing(seat_yaw())
	p.kitten.anim = Kitten.Anim.SIT
	p.kitten.rotation.x = theta


## Push: swing higher.
func on_action(_p: KittenPlayer) -> void:
	_target = minf(_target + 0.2, max_swing)
	Sfx.play("pop", seat_position(), 0.8)


## Jump: fly off with the seat's speed (best at the top of the forward swing).
func on_jump(p: KittenPlayer) -> void:
	var v_local := Vector3(0.0, length * sin(theta) * omega, -length * cos(theta) * omega)
	var launch := global_transform.basis * v_local
	launch.y = maxf(launch.y, 0.0) + p.metrics.jump_velocity() * 0.55
	launch += global_transform.basis.z * 1.5
	var hv := Vector3(launch.x, 0.0, launch.z)
	if hv.length() > 0.5:
		p.set_facing(atan2(hv.x, hv.z))
	p.end_activity(launch)
	Sfx.play("whee", p.global_position, 1.0, -4.0)


func on_cancel(p: KittenPlayer) -> void:
	on_jump(p)
