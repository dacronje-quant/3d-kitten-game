@tool
class_name FloatingBase
extends Node3D
## The rocky underside of a floating island, with clouds clinging to it.

@export var radius := 30.0
@export var depth := 26.0
@export var seed := 5


func _ready() -> void:
	var mk := MeshKit.new()
	mk.jitter = 0.1
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var rock := Color(0.6, 0.58, 0.64)
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.5, 0)), radius, radius * 0.08, depth, 16, rock, true, 6, rock.darkened(0.3), 0.14)
	for k in 7:
		var a := rng.randf() * TAU
		var r := radius * rng.randf_range(0.3, 0.7)
		var y := -depth * rng.randf_range(0.25, 0.65)
		mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(cos(a) * r, y + 3.0, sin(a) * r)), rng.randf_range(1.5, 3.0), 0.1, rng.randf_range(4.0, 8.0), 7, rock.darkened(0.15), false)
	var clouds := MeshKit.new()
	clouds.jitter = 0.03
	for k in 12:
		var a := TAU * k / 12.0 + rng.randf() * 0.3
		var p := Vector3(cos(a) * radius * 1.02, rng.randf_range(-3.0, 0.5), sin(a) * radius * 1.02)
		clouds.sphere(Transform3D(Basis.IDENTITY, p), rng.randf_range(3.0, 5.0), Color(1, 1, 1), 5, 9, 0.08, k, 0.55, Color(0.85, 0.9, 1.0))
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	var ci := MeshInstance3D.new()
	ci.mesh = clouds.commit()
	ci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ci, false, Node.INTERNAL_MODE_BACK)
