class_name BalloonGift
extends Area3D
## A balloon with a little present under it that drifts by. She hops into it, it goes POP:
## confetti, and fish for the counter. A golden one has something to wear in it.
## If nobody comes it floats up and away. BalloonDrift sends them.

const COLORS: Array[Color] = [Color(1.0, 0.42, 0.52), Color(0.36, 0.72, 1.0), Color(1.0, 0.76, 0.24), Color(0.52, 0.86, 0.46), Color(0.76, 0.54, 1.0)]
const GOLD := Color(1.0, 0.80, 0.26)
## The present hangs this high above the ground: a small hop.
const HANG := 1.55
const REACH := 0.85
const STAY := 70.0

signal popped(gift: BalloonGift)

static var _meshes: Dictionary = {}
static var _mat: ShaderMaterial

var color := COLORS[0]
var golden := false
var drift := Vector3.ZERO
var fish := 4
var _t := 0.0
var _done := false
var _leaving := false
var _ground := 0.0
var _feel := 0.0
var _vis: MeshInstance3D


static func _mesh(col: Color, gold: bool) -> ArrayMesh:
	if _meshes.has(col):
		return _meshes[col]
	var mk := MeshKit.new()
	mk.jitter = 0.0
	# (Its origin is the middle of the present.)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 1.45, 0)), 0.46, col, 10, 16, 0.0, 0.0, 1.16, col.darkened(0.18))
	mk.sphere(Transform3D(Basis(Vector3.BACK, 0.5), Vector3(-0.17, 1.72, 0.30)).scaled_local(Vector3(0.6, 1.0, 0.35)), 0.09, Color(1, 1, 1), 5, 8)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.86, 0)), 0.07, 0.025, 0.09, 8, col.darkened(0.12))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), 0.010, 0.010, 0.68, 5, Color(1, 1, 1))
	var box := Color(1.0, 0.97, 0.90) if not gold else Color(0.66, 0.44, 0.96)
	mk.box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(0.36, 0.30, 0.36), box)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.13, 0)), Vector3(0.40, 0.09, 0.40), box.lightened(0.2))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), Vector3(0.08, 0.312, 0.372), col)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), Vector3(0.372, 0.312, 0.08), col)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.134, 0)), Vector3(0.09, 0.094, 0.412), col)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.134, 0)), Vector3(0.412, 0.094, 0.09), col)
	for side: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis(Vector3.BACK, side * 0.6).scaled(Vector3(1.0, 0.6, 0.5)), Vector3(side * 0.09, 0.23, 0)), 0.10, col.lightened(0.08), 5, 8)
	var m := mk.commit()
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://world/pickups/balloon.gdshader")
	m.surface_set_material(0, _mat)
	_meshes[col] = m
	return m


func _ready() -> void:
	# Moved in _process, so not physics-interpolated.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	if golden:
		color = GOLD
	_vis = MeshInstance3D.new()
	_vis.mesh = _mesh(color, golden)
	_vis.scale = Vector3.ONE * 0.01
	add_child(_vis)
	create_tween().tween_property(_vis, "scale", Vector3.ONE * (1.2 if golden else 1.0), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = REACH
	cs.shape = sp
	cs.position = Vector3.UP * 0.55
	add_child(cs)
	_t = randf() * 10.0
	_ground = global_position.y - HANG
	body_entered.connect(func(b: Node3D) -> void:
		if b is KittenPlayer:
			pop(b as KittenPlayer))


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_feel -= delta
	if _feel <= 0.0 and not _leaving:
		_feel = 0.4
		_feel_ground()
	if _leaving:
		global_position.y += delta * 1.6
		_vis.scale = _vis.scale.move_toward(Vector3.ZERO, delta * 0.16)
		if _vis.scale.x < 0.05:
			queue_free()
	else:
		global_position += drift * delta
		global_position.y = lerpf(global_position.y, _ground + HANG + sin(_t * 1.5) * 0.12, 1.0 - exp(-delta * 2.0))
	_vis.rotation = Vector3(sin(_t * 1.1) * 0.10, _t * 0.35, cos(_t * 0.9) * 0.10)


## What is under it a little further on: at the sea, a wall or a cliff it turns round.
func _feel_ground() -> void:
	var ahead := global_position + drift * 1.2
	var y := BalloonDrift.ground_at(get_world_3d(), ahead, _ground)
	if is_nan(y):
		drift = -drift
	else:
		_ground = y


## Nobody came: up it goes.
func leave() -> void:
	_leaving = true


func pop(p: KittenPlayer) -> void:
	if _done or _leaving:
		return
	_done = true
	set_deferred("monitoring", false)
	Sfx.play("pop", global_position, 0.85, 2.0)
	Sfx.play("chime" if golden else "sparkle", global_position, 1.1, -4.0)
	Game.rumble(0.25, 0.4, 0.12)
	var b := KittycornMagic.make_burst(64 if golden else 38, 0.24)
	get_parent().add_child(b)
	b.global_position = global_position + Vector3.UP * 0.9
	b.finished.connect(b.queue_free)
	b.emitting = true
	for k in fish:
		HudFx.fly(global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 1.4), randf_range(-0.4, 0.4)), 1, k * 0.09)
	Game.add_coins(fish, false)
	Sfx.play("coin", null, 1.12, -6.0)
	if golden:
		var won := OutfitCatalog.roll(1, Game.owned)
		if not won.is_empty():
			Game.unlock_item(won[0], false)
	if p:
		p.kitten.set_face(Kitten.Face.HAPPY, 2.5)
	popped.emit(self)
	var tw := create_tween()
	tw.tween_property(_vis, "scale", Vector3(1.5, 1.5, 1.5), 0.06)
	tw.tween_property(_vis, "scale", Vector3.ZERO, 0.08)
	tw.tween_callback(queue_free)
