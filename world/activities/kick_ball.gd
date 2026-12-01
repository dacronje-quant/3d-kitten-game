@tool
class_name KickBall
extends RigidBody3D
## A big stripy beach ball. Running into it kicks it (harder the faster she
## runs). If it rolls into the sea or far away it pops back to its home spot.

@export var radius := 0.55
@export var colors: Array[Color] = [Color(1.0, 0.45, 0.5), Color(1, 1, 1), Color(0.4, 0.65, 1.0), Color(1, 1, 1), Color(1.0, 0.85, 0.3), Color(1, 1, 1)]
@export var max_wander := 40.0

var home := Vector3.ZERO
var _kick_cd := 0.0
var _reset := false


func _ready() -> void:
	collision_layer = Layers.PLATFORM
	collision_mask = Layers.WORLD | Layers.PLATFORM | Layers.PLAYER
	mass = 0.35
	linear_damp = 0.25
	angular_damp = 0.6
	continuous_cd = true
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.55
	pm.friction = 0.7
	physics_material_override = pm
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = radius
	cs.shape = sp
	add_child(cs, false, Node.INTERNAL_MODE_BACK)
	var mi := MeshInstance3D.new()
	mi.mesh = _ball_mesh()
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	if not Engine.is_editor_hint():
		home = global_position


func kick(dir: Vector3, speed: float, _who: Node) -> void:
	if _kick_cd > 0.0:
		return
	_kick_cd = 0.22
	dir = _aim_assist(dir)
	var v := dir * (2.0 + speed * 0.8) + Vector3.UP * (1.0 + speed * 0.18)
	linear_velocity = linear_velocity * 0.3 + v
	angular_velocity += dir.cross(Vector3.UP) * -speed * 2.0
	Sfx.play("pop", global_position, randf_range(0.7, 0.9))


## Kid-friendly aiming: a kick roughly towards a goal bends towards its mouth.
func _aim_assist(dir: Vector3) -> Vector3:
	for g in get_tree().get_nodes_in_group("goals"):
		var goal := g as Node3D
		var mouth := goal.global_position + goal.global_transform.basis.z * 0.3
		var to := mouth - global_position
		to.y = 0.0
		if to.length() > 16.0 or to.length() < 0.5:
			continue
		var want := to.normalized()
		if dir.dot(want) > cos(deg_to_rad(55.0)):
			return dir.lerp(want, 0.75).normalized()
	return dir


func send_home() -> void:
	_reset = true
	# A resting body never runs _integrate_forces, so wake it to reset.
	sleeping = false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_kick_cd = maxf(0.0, _kick_cd - delta)
	if global_position.y < -1.2 or global_position.distance_to(home) > max_wander:
		_reset = true


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _reset:
		_reset = false
		state.transform = Transform3D(Basis.IDENTITY, home + Vector3.UP * 0.6)
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		reset_physics_interpolation.call_deferred()


func _ball_mesh() -> ArrayMesh:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var rings := 10
	var segs := 18
	var base := mk.verts.size()
	for j in rings + 1:
		var phi := PI * j / rings
		for i in segs + 1:
			var th := TAU * float(i % segs) / segs
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var stripe := int(floor(float(i % segs) / segs * colors.size())) % colors.size()
			var col: Color = colors[stripe]
			if j <= 1 or j >= rings - 1:
				col = Color(1.0, 0.85, 0.3)
			mk.add_vertex(d * radius, d, col)
	for j in rings:
		for i in segs:
			var a := base + j * (segs + 1) + i
			var b := a + 1
			var c := a + segs + 1
			var e := c + 1
			var n := mk.normals[a] + mk.normals[e]
			mk.add_tri_idx(a, b, e, n)
			mk.add_tri_idx(a, e, c, n)
	return mk.commit()
