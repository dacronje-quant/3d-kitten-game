@tool
class_name Trampoline
extends StaticBody3D
## A big round trampoline. Every landing bounces her; holding jump as she lands
## goes higher each time (up to `max_height`), letting go settles her down.
## High bounces turn into somersaults.

@export var radius := 1.9:
	set(v):
		radius = v
		_queue()
@export var mat_height := 0.8:
	set(v):
		mat_height = v
		_queue()
@export var max_height := 7.5
@export var first_bounce := 2.4
@export var frame_color := Color(0.42, 0.7, 1.0)
@export var pad_color := Color(1.0, 0.82, 0.35)
@export var mat_color := Color(0.28, 0.3, 0.42)

var _height := 0.0
var _last := -10.0
var _squash := 0.0
var _mat: Node3D
var _pending := false


func _ready() -> void:
	collision_layer = Layers.PLATFORM
	collision_mask = 0
	_build()
	set_physics_process(false)


func _queue() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		_build()).call_deferred()


func is_bouncy() -> bool:
	return true


func bounce() -> float:
	return first_bounce


## The player landed: returns the bounce height (0 = she just lands).
func bounce_for(p: KittenPlayer) -> float:
	var now := Time.get_ticks_msec() * 0.001
	var held := p.jump_is_held()
	# Fresh start after a pause, or after settling to a stop (else a quick
	# re-hop would stay stuck at no bounce).
	if now - _last > 1.6 or _height <= 0.0:
		_height = first_bounce + (0.6 if held else 0.0)
	elif held:
		_height = minf(_height + 1.1, max_height)
	else:
		_height *= 0.55
	_last = now
	_squash = clampf(_height / 4.0, 0.4, 1.0)
	set_physics_process(true)
	if _height < 0.8:
		_height = 0.0
		return 0.0
	Sfx.play("boing", global_position, lerpf(0.85, 1.45, _height / max_height))
	var rk := clampf(_height / max_height, 0.2, 1.0)
	Game.rumble(0.2 + 0.35 * rk, 0.15 + 0.4 * rk, 0.10 + 0.06 * rk)
	if p.camera:
		p.camera.add_trauma(0.14 + 0.24 * rk)
	if _height > 4.6:
		var g := p.metrics.gravity_up()
		var up := sqrt(2.0 * _height / g)
		p.flip(up * 1.7)
		Game.hit_stop(0.032, 0.18)
		if p.kitten:
			p.kitten.set_face(Kitten.Face.SURPRISED, 1.4)
	return _height


func _physics_process(delta: float) -> void:
	if _mat == null or _squash <= 0.0:
		set_physics_process(false)
		return
	_squash = maxf(0.0, _squash - delta * 2.5)
	var s := sin(_squash * PI * 3.0) * _squash * 0.25
	_mat.position.y = -s * 0.6
	_mat.scale = Vector3(1.0 + s * 0.1, 1.0, 1.0 + s * 0.1)
	if _squash <= 0.0:
		set_physics_process(false)


func _build() -> void:
	for c in get_children(true):
		if c.has_meta("_tramp_built"):
			remove_child(c)
			c.queue_free()
	var mk := MeshKit.new()
	var h := mat_height
	# Legs (bent hoops) and frame.
	for k in 6:
		var a := TAU * k / 6.0
		var p := Vector3(cos(a), 0, sin(a)) * (radius + 0.1)
		mk.cylinder(Transform3D(Basis.IDENTITY, p), 0.07, 0.07, h - 0.05, 6, frame_color.darkened(0.15))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.18, 0)), radius + 0.15, radius + 0.15, 0.12, 28, frame_color, false)
	# Soft padded rim in alternating colours.
	var segs := 16
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var col := pad_color if k % 2 == 0 else Color(1.0, 0.55, 0.62)
		var r0 := radius - 0.32
		var r1 := radius + 0.2
		var y := h + 0.02
		var q := [Vector3(cos(a0) * r0, y, sin(a0) * r0), Vector3(cos(a0) * r1, y, sin(a0) * r1),
			Vector3(cos(a1) * r1, y, sin(a1) * r1), Vector3(cos(a1) * r0, y, sin(a1) * r0)]
		mk.quad(q[0], q[1], q[2], q[3], col, Vector3.UP)
		var d := Vector3(0, -0.14, 0)
		mk.quad(q[1] + d, q[2] + d, q[2], q[1], col.darkened(0.15), Vector3(cos(a0), 0, sin(a0)))
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	mi.set_meta("_tramp_built", true)
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	# The stretchy mat (moves when she lands).
	var mm := MeshKit.new()
	mm.jitter = 0.02
	mm.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.04, 0)), radius - 0.3, radius - 0.3, 0.04, 28, mat_color, true, 1, mat_color.lightened(0.08))
	for k in 3:
		mm.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h + 0.002, 0)), (radius - 0.3) * (0.3 + 0.25 * k), (radius - 0.3) * (0.3 + 0.25 * k) + 0.04, 0.003, 28, Color(0.95, 0.95, 1.0), false)
	_mat = Node3D.new()
	_mat.set_meta("_tramp_built", true)
	add_child(_mat, false, Node.INTERNAL_MODE_BACK)
	var mmi := MeshInstance3D.new()
	mmi.mesh = mm.commit()
	_mat.add_child(mmi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius + 0.2
	cyl.height = 0.3
	cs.shape = cyl
	cs.position = Vector3(0, h - 0.13, 0)
	cs.set_meta("_tramp_built", true)
	add_child(cs, false, Node.INTERNAL_MODE_BACK)
