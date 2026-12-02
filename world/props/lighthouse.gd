@tool
class_name Lighthouse
extends Node3D
## A striped lighthouse with a glowing lamp: every island has one, so a kid at
## sea can always see which way to swim. The beacon slowly turns.

## The level ground it needs.
const GROUND_RADIUS := 2.1

@export var stripe := Color(0.92, 0.32, 0.32)
@export var beam := Color(1.0, 0.92, 0.6)

var _lamp: Node3D

## Each island dresses its lighthouse to match (the classic red-and-white one
## would look odd up in the clouds): stripe, trim, beam and the top piece.
const THEMES := {
	"beach_bay": {"stripe": Color(0.92, 0.32, 0.32), "base": Color(1, 1, 1), "beam": Color(1.0, 0.92, 0.6), "top": "cone"},
	"mushroom_forest": {"stripe": Color(0.6, 0.45, 0.85), "base": Color(0.98, 0.94, 0.84), "beam": Color(0.75, 1.0, 0.7), "top": "mushroom"},
	"candy_clouds": {"stripe": Color(1.0, 0.45, 0.62), "base": Color(1, 1, 1), "beam": Color(1.0, 0.8, 0.95), "top": "sweet"},
	"snowy_peaks": {"stripe": Color(0.45, 0.68, 0.95), "base": Color(0.95, 0.98, 1.0), "beam": Color(0.75, 0.92, 1.0), "top": "snow"},
	"wizards_tower": {"stripe": Color(0.38, 0.28, 0.65), "base": Color(0.6, 0.58, 0.66), "beam": Color(0.7, 0.55, 1.0), "top": "crystal"},
	"fairy_ballet": {"stripe": Color(0.95, 0.68, 0.62), "base": Color(1.0, 0.95, 0.97), "beam": Color(1.0, 0.82, 0.9), "top": "flower"},
	"jungle_forest": {"stripe": Color(0.42, 0.62, 0.32), "base": Color(0.66, 0.5, 0.34), "beam": Color(1.0, 0.85, 0.5), "top": "leaves"},
	"sky_castle": {"stripe": Color(1.0, 0.8, 0.35), "base": Color(0.98, 0.96, 1.0), "beam": Color(1.0, 0.95, 0.7), "top": "sun"},
}
var _base := Color(1, 1, 1)
var _top := "cone"


func _island_id() -> String:
	var n := get_parent()
	while n:
		if n is Island:
			return (n as Island).island_id
		n = n.get_parent()
	return ""


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var th: Dictionary = THEMES.get(_island_id(), {})
	if not th.is_empty():
		stripe = th.stripe
		beam = th.beam
		_base = th.base
		_top = th.top
	var mk := MeshKit.new()
	for k in 4:
		var c := _base if k % 2 == 0 else stripe
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.UP * k * 2.4), 1.4 - k * 0.17, 1.23 - k * 0.17, 2.4, 14, c, false)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 0)), 2.0, 1.7, 0.7, 14, Color(0.62, 0.6, 0.58), true, 1, Color(0.7, 0.68, 0.66))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 9.6, 0)), 1.2, 1.2, 0.2, 14, Color(0.3, 0.3, 0.35))
	_roof(mk)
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


func _roof(mk: MeshKit) -> void:
	var y := 11.0
	match _top:
		"mushroom":
			mk.dome(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.1, 0)), 1.9, 1.1, Color(0.9, 0.3, 0.32), 5, 14, Color(0.95, 0.9, 0.85))
			for k in 6:
				var a := TAU * k / 6.0
				mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.1, y + 0.75, sin(a) * 1.1)), 0.2, Color(1, 1, 1), 3, 6)
		"sweet":
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 0.12, 0.12, 1.0, 6, Color(1, 1, 1), false)
			# A flat candy disc (squash 0 would give NaN normals).
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, y + 1.4, 0)), 0.85, stripe, 5, 12, 0.0, 0, 0.3, Color(1, 1, 1))
		"snow":
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 1.1, 0.0, 1.6, 12, Color(0.97, 0.99, 1.0))
		"crystal":
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 0.8, 0.0, 2.4, 6, Color(0.7, 0.55, 1.0))
		"flower":
			for k in 6:
				var a := TAU * k / 6.0
				mk.sphere(Transform3D(Basis.looking_at(Vector3(cos(a), 0.6, sin(a)), Vector3.UP).scaled(Vector3(0.6, 0.18, 1.0)), Vector3(cos(a) * 0.7, y + 0.3, sin(a) * 0.7)), 0.8, Color(1.0, 0.75, 0.85), 3, 8)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, y + 0.4, 0)), 0.45, Color(1.0, 0.85, 0.35), 4, 8)
		"leaves":
			for k in 7:
				var a := TAU * k / 7.0
				var dir := Vector3(cos(a), -0.3, sin(a)).normalized()
				mk.sphere(Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3(0.45, 0.1, 1.6)), Vector3(0, y + 0.4, 0) + dir * 1.0), 1.0, Color(0.35, 0.66, 0.3), 3, 8)
		"sun":
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 0.9, 0.0, 3.2, 12, Color(1.0, 0.82, 0.35))
			for k in 8:
				var a := TAU * k / 8.0
				mk.cylinder(Transform3D(BuiltLandmark.basis_y(Vector3(cos(a), 0.15, sin(a))), Vector3(0, y + 0.3, 0)), 0.14, 0.0, 1.6, 4, Color(1.0, 0.9, 0.5))
		_:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 1.05, 0.0, 1.3, 12, stripe)
