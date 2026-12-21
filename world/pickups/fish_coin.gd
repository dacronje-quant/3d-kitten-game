@tool
class_name FishCoin
extends Area3D
## A spinning golden fish. Trails of these show the way along a climb.

const SPIN_SHADER := preload("res://world/pickups/pickup_spin.gdshader")
const STREAK_PITCH: Array[float] = [1.0, 1.1225, 1.2599, 1.4983, 1.6818, 2.0]
const MAGNET_RADIUS := 2.35

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial
static var _streak := 0
static var _last_coin_ms := 0

## Saved coins stay collected; non-persistent ones (re-rolled climbs, sea
## trails) come back next visit.
@export var persistent := true

var _taken := false
var _vis: MeshInstance3D
var _magnet: KittenPlayer
var _magnet_t := 0.0
var _magnet_max := 0.28


static func gold_material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SPIN_SHADER
		_mat.set_shader_parameter("spin_speed", 2.4)
		_mat.set_shader_parameter("bob_speed", 2.6)
		_mat.set_shader_parameter("bob_amp", 0.08)
		_mat.set_shader_parameter("metallic_val", 0.6)
		_mat.set_shader_parameter("roughness_val", 0.3)
		_mat.set_shader_parameter("emission_col", Color(1.0, 0.72, 0.2))
		_mat.set_shader_parameter("emission_energy", 0.35)
	return _mat


static func fish_mesh() -> ArrayMesh:
	if _mesh == null:
		var mk := MeshKit.new()
		mk.jitter = 0.0
		var gold := Color(1.0, 0.8, 0.25)
		var deep := Color(0.95, 0.6, 0.15)
		mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.11, 0.24, 0.34)), Vector3.ZERO), 1.0, gold, 6, 12, 0.0, 0.0, 1.0, deep)
		var tail := Vector3(0, 0, -0.3)
		mk.tri(tail, Vector3(0, 0.2, -0.55), Vector3(0, -0.2, -0.55), deep, Vector3.RIGHT)
		mk.tri(tail, Vector3(0, -0.2, -0.55), Vector3(0, 0.2, -0.55), deep, Vector3.LEFT)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0.09, 0.06, 0.18)), 0.04, Color(0.2, 0.12, 0.08), 3, 6)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(-0.09, 0.06, 0.18)), 0.04, Color(0.2, 0.12, 0.08), 3, 6)
		_mesh = mk.commit()
		_mesh.surface_set_material(0, gold_material())
	return _mesh


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	set_process(false)
	add_to_group("fish_coins")
	_vis = MeshInstance3D.new()
	_vis.mesh = fish_mesh()
	_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vis, false, Node.INTERNAL_MODE_BACK)
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = MAGNET_RADIUS
	cs.shape = sp
	add_child(cs, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	if persistent and Game.is_collected(Game.id_for(self)):
		queue_free()
		return
	body_entered.connect(_on_body)


func _process(delta: float) -> void:
	if _taken or _magnet == null or not is_instance_valid(_magnet):
		set_process(false)
		return
	_magnet_t += delta
	var goal := _magnet.global_position + Vector3.UP * 0.55
	var step := (10.0 + _magnet_t * 36.0) * delta
	global_position = global_position.move_toward(goal, step)
	if global_position.distance_to(goal) < 0.75 or _magnet_t > _magnet_max:
		set_process(false)
		_collect()


func _on_body(body: Node) -> void:
	if _taken or _magnet != null or not body is KittenPlayer:
		return
	var p := body as KittenPlayer
	if global_position.distance_to(p.global_position + Vector3.UP * 0.55) <= 0.95:
		_collect()
		return
	_magnet = p
	_magnet_t = 0.0
	set_process(true)


## In a FishFrenzy they come from further off.
func come_to(p: KittenPlayer) -> void:
	if _taken or _magnet != null or not is_inside_tree():
		return
	_magnet = p
	_magnet_t = 0.0
	_magnet_max = 0.7
	set_process(true)


func _collect() -> void:
	if _taken:
		return
	_taken = true
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_coin_ms < 1250:
		_streak = mini(_streak + 1, STREAK_PITCH.size() - 1)
	else:
		_streak = 0
	_last_coin_ms = now_ms
	var pitch: float = STREAK_PITCH[_streak]
	var worth := FishFrenzy.caught(global_position)
	if persistent:
		Game.collect_coin(Game.id_for(self), worth)
	else:
		Game.add_coins(worth, false)
	Sfx.play("coin", null, pitch, -6.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_vis, "position:y", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_vis, "scale", Vector3.ONE * 0.1, 0.25).set_delay(0.1)
	tw.chain().tween_callback(queue_free)
