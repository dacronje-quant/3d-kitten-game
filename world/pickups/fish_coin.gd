@tool
class_name FishCoin
extends Area3D
## A spinning golden fish. Trails of these show the way along a climb.

static var _mesh: ArrayMesh
static var _mat: StandardMaterial3D

## Saved coins stay collected; non-persistent ones (re-rolled climbs, sea
## trails) come back next visit.
@export var persistent := true

var _t := 0.0
var _taken := false
var _vis: MeshInstance3D


static func gold_material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.metallic = 0.6
		_mat.roughness = 0.3
		_mat.emission_enabled = true
		_mat.emission = Color(1.0, 0.72, 0.2)
		_mat.emission_energy_multiplier = 0.35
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
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	_t = MeshKit.hash3(position) * 10.0
	_vis = MeshInstance3D.new()
	_vis.mesh = fish_mesh()
	_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vis, false, Node.INTERNAL_MODE_BACK)
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.75
	cs.shape = sp
	add_child(cs, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	if persistent and Game.is_collected(Game.id_for(self)):
		queue_free()
		return
	body_entered.connect(_on_body)


func _process(delta: float) -> void:
	_t += delta
	if _taken:
		return
	_vis.rotation.y = _t * 2.4
	_vis.position.y = sin(_t * 2.6) * 0.08


func _on_body(body: Node) -> void:
	if _taken or not body is KittenPlayer:
		return
	_taken = true
	if persistent:
		Game.collect_coin(Game.id_for(self))
		Sfx.play("coin", null, randf_range(0.97, 1.06), -6.0)
	else:
		Game.add_coins(1)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_vis, "position:y", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_vis, "scale", Vector3.ONE * 0.1, 0.25).set_delay(0.1)
	tw.chain().tween_callback(queue_free)
