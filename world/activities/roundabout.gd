@tool
class_name Roundabout
extends AnimatableBody3D
## A spinning playground roundabout. Hop on and it carries her round; tap the
## spin button to push it faster (it slows back down by itself).

@export var radius := 2.1
@export var spin := 0.55
@export var colors: Array[Color] = [Color(1.0, 0.5, 0.55), Color(1.0, 0.84, 0.35), Color(0.45, 0.75, 1.0), Color(0.6, 0.88, 0.5)]

var boost := 0.0
var _push: RoundaboutPush


func _ready() -> void:
	sync_to_physics = true
	collision_layer = Layers.PLATFORM
	collision_mask = 0
	_build()
	if Engine.is_editor_hint():
		return
	_push = RoundaboutPush.new()
	_push.roundabout = self
	_push.zone_radius = radius + 0.9
	_push.zone_height = 2.4
	_push.prompt_height = 2.4
	_push.top_level = true
	add_child(_push, false, Node.INTERNAL_MODE_BACK)
	_push.global_position = global_position


func push() -> void:
	boost = minf(boost + 1.1, 3.0)
	Sfx.play("whee", global_position, 0.8, -6.0)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	rotation.y = wrapf(rotation.y + (spin + boost) * delta, -PI, PI)
	boost = move_toward(boost, 0.0, 0.3 * delta)


func _build() -> void:
	for c in get_children(true):
		if c.has_meta("_rb_built"):
			remove_child(c)
			c.queue_free()
	var mk := MeshKit.new()
	var segs := 8
	var y := 0.42
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var col: Color = colors[k % colors.size()]
		mk.tri(Vector3(0, y, 0), Vector3(cos(a0) * radius, y, sin(a0) * radius), Vector3(cos(a1) * radius, y, sin(a1) * radius), col, Vector3.UP)
		var d := Vector3(0, -0.16, 0)
		var p0 := Vector3(cos(a0) * radius, y, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, y, sin(a1) * radius)
		mk.quad(p0 + d, p1 + d, p1, p0, col.darkened(0.2), Vector3(cos(a0), 0, sin(a0)))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.35, 0.3, y - 0.16, 10, Color(0.6, 0.6, 0.65))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 0.12, 0.12, 1.3, 8, Color(0.95, 0.95, 1.0))
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, y + 1.35, 0)), 0.2, Color(1.0, 0.84, 0.35), 4, 8)
	# Handle bars from the centre post out to the rim.
	for k in 4:
		var a := TAU * k / 4.0 + PI / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var from := Vector3(0, y + 1.0, 0)
		var to := out * (radius - 0.25) + Vector3(0, y + 0.7, 0)
		var dir := to - from
		var yy := dir.normalized()
		var xx := yy.cross(Vector3.UP).normalized()
		mk.cylinder(Transform3D(Basis(xx, yy, xx.cross(yy)).orthonormalized(), from), 0.05, 0.05, dir.length(), 6, Color(0.95, 0.95, 1.0), false)
		mk.cylinder(Transform3D(Basis.IDENTITY, out * (radius - 0.25) + Vector3(0, y, 0)), 0.05, 0.05, 0.7, 6, Color(0.95, 0.95, 1.0), false)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	mi.set_meta("_rb_built", true)
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = 0.3
	cs.shape = cyl
	cs.position = Vector3(0, y - 0.15, 0)
	cs.set_meta("_rb_built", true)
	add_child(cs, false, Node.INTERNAL_MODE_BACK)
	var pole := CollisionShape3D.new()
	var pc := CylinderShape3D.new()
	pc.radius = 0.15
	pc.height = 1.4
	pole.shape = pc
	pole.position = Vector3(0, y + 0.7, 0)
	pole.set_meta("_rb_built", true)
	add_child(pole, false, Node.INTERNAL_MODE_BACK)
