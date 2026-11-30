@tool
class_name Checkpoint
extends Area3D
## A lantern on a post. Touching it lights it up; after a big drop from higher
## up the action button offers (never forces) a sparkly trip back here.

@export var lit := false:
	set(v):
		lit = v
		_update_light()
## Where the lantern post stands, relative to the respawn spot (the node origin).
@export var post_offset := Vector3(1.2, 0, 0)

var _lamp_mat: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	var mk := MeshKit.new()
	var wood := Color(0.55, 0.38, 0.26)
	var o := post_offset
	mk.cylinder(Transform3D(Basis.IDENTITY, o), 0.07, 0.06, 1.5, 6, wood)
	mk.box(Transform3D(Basis.IDENTITY, o + Vector3(0.18, 1.45, 0)), Vector3(0.4, 0.07, 0.07), wood)
	mk.box(Transform3D(Basis.IDENTITY, o + Vector3(0.36, 1.32, 0)), Vector3(0.05, 0.2, 0.05), Color(0.3, 0.3, 0.32))
	mk.prism(Transform3D(Basis.IDENTITY, o + Vector3(0.36, 1.18, 0)), Vector3(0.36, 0.14, 0.36), Color(0.28, 0.3, 0.34))
	mk.make_instance(self, "Post").set_meta("_cp", true)
	var lamp := MeshKit.new()
	lamp.jitter = 0.0
	lamp.box(Transform3D(Basis.IDENTITY, o + Vector3(0.36, 1.02, 0)), Vector3(0.26, 0.3, 0.26), Color(1.0, 0.9, 0.6))
	var lamp_mi := MeshInstance3D.new()
	lamp_mi.mesh = lamp.commit()
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.vertex_color_use_as_albedo = true
	_lamp_mat.vertex_color_is_srgb = true
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(1.0, 0.75, 0.35)
	lamp_mi.material_override = _lamp_mat
	add_child(lamp_mi, false, Node.INTERNAL_MODE_BACK)
	_light = OmniLight3D.new()
	_light.distance_fade_enabled = true  # (mobile: max 8 omni lights per mesh)
	_light.distance_fade_begin = 30.0
	_light.distance_fade_length = 8.0
	_light.position = o + Vector3(0.36, 1.0, 0)
	_light.light_color = Color(1.0, 0.8, 0.5)
	_light.omni_range = 4.0
	add_child(_light, false, Node.INTERNAL_MODE_BACK)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 2.0
	shape.height = 3.0
	cs.shape = shape
	cs.position.y = 1.0
	add_child(cs, false, Node.INTERNAL_MODE_BACK)
	_update_light()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body)


func _update_light() -> void:
	if _lamp_mat == null:
		return
	_lamp_mat.emission_energy_multiplier = 2.5 if lit else 0.15
	_light.visible = lit


## Where the kitten reappears.
func respawn_transform() -> Transform3D:
	return Transform3D(global_basis, global_position + Vector3.UP * 0.3)


func _on_body(body: Node) -> void:
	if body is KittenPlayer:
		(body as KittenPlayer).set_checkpoint(self)
		if not lit:
			lit = true
			Sfx.play("chime", global_position, 1.2, -4.0)
			var tw := create_tween()
			_light.light_energy = 3.0
			tw.tween_property(_light, "light_energy", 1.0, 0.6)
