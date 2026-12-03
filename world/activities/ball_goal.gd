@tool
class_name BallGoal
extends Node3D
## A little goal with a net. Kicking the beach ball in pops confetti, cheers
## with a chime and gives a fish coin; the ball then goes back to kick-off.
## The goal mouth faces local +Z.

signal scored

## The level ground it needs.
const GROUND_RADIUS := 2.0

@export var width := 3.2
@export var height := 1.7
@export var depth := 1.2
@export var color := Color(1, 1, 1)
@export var net_color := Color(0.85, 0.9, 1.0)

var goals := 0
var _confetti: CPUParticles3D
var _cooldown := 0.0


func _ready() -> void:
	add_to_group("goals")
	var mk := MeshKit.new()
	var hw := width * 0.5
	for sx: float in [-hw, hw]:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx, 0, 0)), 0.08, 0.08, height, 8, color)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx, 0, -depth)), 0.05, 0.05, height * 0.7, 6, color.darkened(0.1))
	mk.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(hw, height, 0)), 0.08, 0.08, width, 8, color)
	# Net: a grid of thin strings on the back, sides and top.
	var n := 8
	for k in n + 1:
		var x := -hw + width * k / n
		mk.box(Transform3D(Basis.IDENTITY, Vector3(x, height * 0.35, -depth)), Vector3(0.025, height * 0.7, 0.025), net_color)
		mk.box(Transform3D(Basis(Vector3.RIGHT, atan2(depth, height * 0.3)), Vector3(x, height * 0.85, -depth * 0.5)), Vector3(0.025, sqrt(depth * depth + height * height * 0.09), 0.025), net_color)
	for k in 5:
		var y := height * 0.7 * k / 4.0
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y, -depth)), Vector3(width, 0.025, 0.025), net_color)
		for sx: float in [-hw, hw]:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(sx, y, -depth * 0.5)), Vector3(0.025, 0.025, depth), net_color)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	# Solid net so the ball stays in, posts and bar.
	var body := StaticBody3D.new()
	body.collision_layer = Layers.PLATFORM
	body.collision_mask = 0
	var add := func(size: Vector3, pos: Vector3) -> void:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		cs.shape = b
		cs.position = pos
		body.add_child(cs)
	add.call(Vector3(width, height, 0.1), Vector3(0, height * 0.5, -depth - 0.05))
	for sx: float in [-hw - 0.05, hw + 0.05]:
		add.call(Vector3(0.1, height, depth), Vector3(sx, height * 0.5, -depth * 0.5))
	add.call(Vector3(width, 0.1, depth), Vector3(0, height + 0.05, -depth * 0.5))
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = Layers.PLATFORM
	area.monitorable = false
	var acs := CollisionShape3D.new()
	var ab := BoxShape3D.new()
	ab.size = Vector3(width - 0.3, height - 0.2, depth - 0.3)
	acs.shape = ab
	acs.position = Vector3(0, height * 0.5, -depth * 0.55)
	area.add_child(acs)
	add_child(area, false, Node.INTERNAL_MODE_BACK)
	area.body_entered.connect(_on_body)
	_confetti = CPUParticles3D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 50
	_confetti.lifetime = 1.6
	_confetti.explosiveness = 0.9
	_confetti.direction = Vector3.UP
	_confetti.spread = 50.0
	_confetti.initial_velocity_min = 4.0
	_confetti.initial_velocity_max = 7.0
	_confetti.gravity = Vector3(0, -6, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.12, 0.08)
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	cm.vertex_color_use_as_albedo = true
	qm.material = cm
	_confetti.mesh = qm
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 0.5, 0.6), Color(1, 0.85, 0.3), Color(0.5, 0.8, 1), Color(0.6, 0.9, 0.5)])
	grad.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	_confetti.color_initial_ramp = grad
	_confetti.position = Vector3(0, height + 0.3, 0)
	add_child(_confetti, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)


func _on_body(body: Node) -> void:
	if not body is KickBall or _cooldown > 0.0:
		return
	_cooldown = 2.5
	goals += 1
	_confetti.restart()
	Sfx.play("chime", global_position)
	Game.add_coins(1)
	Game.hit_stop(0.038, 0.16)
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	if p and p.kitten:
		p.kitten.set_face(Kitten.Face.HAPPY, 2.5)
	scored.emit()
	var ball := body as KickBall
	get_tree().create_timer(1.6).timeout.connect(ball.send_home)
