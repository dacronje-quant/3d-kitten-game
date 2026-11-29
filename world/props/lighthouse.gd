@tool
class_name Lighthouse
extends Node3D
## A striped lighthouse with a glowing lamp: every island has one, so a kid at
## sea can always see which way to swim. The beacon slowly turns.

@export var stripe := Color(0.92, 0.32, 0.32)
@export var beam := Color(1.0, 0.92, 0.6)

var _lamp: Node3D


func _ready() -> void:
	var mk := MeshKit.new()
	for k in 4:
		var c := Color(1, 1, 1) if k % 2 == 0 else stripe
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.UP * k * 2.4), 1.4 - k * 0.17, 1.23 - k * 0.17, 2.4, 14, c, false)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 0)), 2.0, 1.7, 0.7, 14, Color(0.62, 0.6, 0.58), true, 1, Color(0.7, 0.68, 0.66))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 9.6, 0)), 1.2, 1.2, 0.2, 14, Color(0.3, 0.3, 0.35))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 11.0, 0)), 1.05, 0.0, 1.3, 12, stripe)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 1.33)), Vector3(0.8, 1.6, 0.1), Color(0.45, 0.32, 0.24))
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	var glass := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.85
	cyl.bottom_radius = 0.85
	cyl.height = 1.2
	cyl.radial_segments = 12
	glass.mesh = cyl
	var m := StandardMaterial3D.new()
	m.albedo_color = beam
	m.emission_enabled = true
	m.emission = beam
	m.emission_energy_multiplier = 2.0
	glass.material_override = m
	glass.position = Vector3(0, 10.4, 0)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass, false, Node.INTERNAL_MODE_BACK)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.4
	shape.height = 10.0
	cs.shape = shape
	cs.position.y = 5.0
	body.add_child(cs)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	_lamp = Node3D.new()
	_lamp.position = Vector3(0, 10.4, 0)
	add_child(_lamp, false, Node.INTERNAL_MODE_BACK)
	var light := OmniLight3D.new()
	light.light_color = beam
	light.light_energy = 2.0
	light.omni_range = 16.0
	light.add_to_group("night_lights")
	_lamp.add_child(light)


func _process(delta: float) -> void:
	if _lamp:
		_lamp.rotation.y += delta * 0.8
