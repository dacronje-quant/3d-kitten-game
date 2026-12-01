@tool
class_name GoldenYarn
extends Area3D
## A Golden Yarn Ball: the big collectible (5 per island) that opens new islands
## and abilities. It glows and sparkles so it can be spotted from far away.

signal collected

## When false it ignores touches (the chest sets this while it pops out).
@export var pickable := true

const SPIN_SHADER := preload("res://world/pickups/pickup_spin.gdshader")

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial

var _taken := false
var _vis: Node3D


static func yarn_mesh() -> ArrayMesh:
	if _mesh == null:
		var mk := MeshKit.new()
		mk.jitter = 0.04
		var gold := Color(1.0, 0.82, 0.3)
		var wrap := Color(1.0, 0.92, 0.55)
		mk.sphere(Transform3D(), 0.42, gold, 8, 14, 0.03, 1.0, 1.0, gold.darkened(0.2))
		for k in 5:
			var b := Basis(Vector3(1, 0, 0), 0.6 * k).rotated(Vector3.UP, 1.1 * k)
			mk.cylinder(Transform3D(b, b * Vector3(0, -0.03, 0)), 0.43, 0.43, 0.06, 18, wrap, false)
		mk.cylinder(Transform3D(Basis(Vector3(0, 0, 1), 1.9), Vector3(0.35, -0.15, 0.1)), 0.035, 0.02, 0.5, 5, wrap)
		_mesh = mk.commit()
		_mat = ShaderMaterial.new()
		_mat.shader = SPIN_SHADER
		_mat.set_shader_parameter("spin_speed", 1.5)
		_mat.set_shader_parameter("bob_speed", 2.0)
		_mat.set_shader_parameter("bob_amp", 0.12)
		_mat.set_shader_parameter("metallic_val", 0.3)
		_mat.set_shader_parameter("roughness_val", 0.4)
		_mat.set_shader_parameter("emission_col", Color(1.0, 0.75, 0.25))
		_mat.set_shader_parameter("emission_energy", 0.8)
		_mesh.surface_set_material(0, _mat)
	return _mesh


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	set_process(false)
	_vis = Node3D.new()
	add_child(_vis, false, Node.INTERNAL_MODE_BACK)
	var mi := MeshInstance3D.new()
	mi.mesh = yarn_mesh()
	_vis.add_child(mi)
	var light := OmniLight3D.new()
	# Mobile renders at most 8 omni lights per mesh: fade small lights out
	# with distance so only nearby ones count against the big terrain/sea meshes.
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24.0
	light.distance_fade_length = 6.0
	light.light_color = Color(1.0, 0.8, 0.4)
	light.light_energy = 0.8
	light.omni_range = 3.0
	_vis.add_child(light)
	var sparks := CPUParticles3D.new()
	sparks.amount = 10
	sparks.lifetime = 1.2
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.6
	sparks.gravity = Vector3(0, 0.6, 0)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.12, 0.12)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.0, 0.95, 0.6)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	FxMat.sprite(qm, sm, "sparkle")
	sparks.mesh = qm
	_vis.add_child(sparks)
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.95
	cs.shape = sp
	add_child(cs, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	if Game.is_collected(Game.id_for(self)):
		queue_free()
		return
	body_entered.connect(_on_body)


func _on_body(body: Node) -> void:
	if not pickable or _taken or not body is KittenPlayer:
		return
	take(body)


## Saves the yarn straight away (chests call this the moment they open);
## take() then just plays the pick-up.
func credit() -> void:
	Game.collect_yarn(Game.id_for(self), false)


func take(player: Node3D) -> void:
	if _taken:
		return
	_taken = true
	Game.collect_yarn(Game.id_for(self))
	Sfx.play("chime")
	collected.emit()
	var tw := create_tween()
	tw.tween_property(self, "global_position", player.global_position + Vector3.UP * 1.6, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_vis, "scale", Vector3.ONE * 1.6, 0.15)
	tw.tween_property(_vis, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(queue_free)
