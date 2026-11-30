@tool
class_name LampPost
extends Node3D
## A little garden lamp that switches on at night.

@export var height := 2.2
@export var color := Color(0.32, 0.36, 0.42)
@export var glow := Color(1.0, 0.82, 0.5)


func _ready() -> void:
	var mk := MeshKit.new()
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.16, 0.12, 0.2, 8, color)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), 0.06, 0.05, height - 0.2, 6, color)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, height + 0.35, 0)), 0.28, 0.0, 0.25, 6, color)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, height + 0.62, 0)), 0.06, color, 3, 6)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	var bulb := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.2
	sp.height = 0.36
	# The default sphere is ~2k triangles; a tiny bulb needs far fewer.
	sp.radial_segments = 12
	sp.rings = 6
	bulb.mesh = sp
	var m := StandardMaterial3D.new()
	m.albedo_color = glow
	m.emission_enabled = true
	m.emission = glow
	m.emission_energy_multiplier = 0.4
	bulb.material_override = m
	bulb.position = Vector3(0, height + 0.15, 0)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bulb, false, Node.INTERNAL_MODE_BACK)
	var bright := MeshInstance3D.new()
	bright.mesh = sp
	var m2 := m.duplicate() as StandardMaterial3D
	m2.emission_energy_multiplier = 3.0
	bright.material_override = m2
	bright.position = bulb.position
	bright.scale = Vector3.ONE * 1.03
	bright.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bright.add_to_group("night_lights")
	add_child(bright, false, Node.INTERNAL_MODE_BACK)
	var light := OmniLight3D.new()
	# Mobile renders at most 8 omni lights per mesh: fade small lights out
	# with distance so only nearby ones count against the big terrain/sea meshes.
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24.0
	light.distance_fade_length = 6.0
	light.light_color = glow
	light.light_energy = 1.4
	light.omni_range = 6.5
	light.position = bulb.position
	light.add_to_group("night_lights")
	add_child(light, false, Node.INTERNAL_MODE_BACK)
