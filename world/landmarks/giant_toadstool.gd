@tool
class_name GiantToadstool
extends BuiltLandmark
## Mushroom Forest's landmark: an enormous spotted toadstool. The climb winds
## up the stalk past glowing mini mushrooms to the frilly ring (the deck)
## under the huge cap.

@export var cap_color := Color(0.92, 0.3, 0.35)
@export var cap_radius := 9.0

const STALK := Color(0.96, 0.93, 0.86)


func _init() -> void:
	climb_top = 16.0
	deck_radius = 5.0
	camera_radius = 15.0
	glow_color = Color(0.55, 1.0, 0.9)


func _stalk(h: float) -> float:
	return lerpf(2.5, 1.9, clampf(h / 19.0, 0.0, 1.0)) + 1.2 * exp(-maxf(h, 0.0) / 1.4)


func _core(h: float) -> float:
	if h > 18.8:
		return cap_radius
	return _stalk(h)


func _shape(solid: MeshKit, deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.05
	# The stalk, in rings so it bulges at the bottom.
	var rings := 16
	for j in rings:
		var y0 := -1.0 + 20.5 * j / rings
		var y1 := -1.0 + 20.5 * (j + 1) / rings
		solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0, 0)), _stalk(y0), _stalk(y1), y1 - y0, 20, STALK.darkened(0.04 * (j % 2)), false)
	# The cap: a squashed dome with a flat gilled underside.
	var cy := 19.4
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, cy, 0)), cap_radius * 0.98, cap_radius, 0.35, 32, Color(0.95, 0.88, 0.78), true, 1, cap_color)
	solid.dome(Transform3D(Basis.IDENTITY, Vector3(0, cy + 0.3, 0)), cap_radius, cap_radius * 0.42, cap_color, 8, 32, cap_color.darkened(0.15))
	for k in 18:
		var a := TAU * k / 18.0
		deco.box(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * cap_radius * 0.55, cy - 0.02, sin(a) * cap_radius * 0.55)), Vector3(cap_radius * 0.8, 0.04, 0.06), Color(0.85, 0.75, 0.65))
	# Big white spots on the cap.
	for k in 22:
		var a := rng.randf() * TAU
		var t := sqrt(rng.randf()) * 0.85
		var d := cap_radius * t
		var h := cap_radius * 0.42 * sqrt(maxf(0.0, 1.0 - t * t))
		glow.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * d, cy + 0.3 + h, sin(a) * d)), rng.randf_range(0.45, 0.9), Color(1, 0.98, 0.95), 3, 8, 0.0, 0.0, 0.35)
	# Glowing baby mushrooms sprouting from the stalk and roots.
	for k in 14:
		var a := rng.randf() * TAU
		var y := rng.randf_range(0.2, 15.0)
		var r := _stalk(y)
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		var out := Vector3(cos(a), 0.4, sin(a)).normalized()
		var s := rng.randf_range(0.25, 0.5)
		deco.cylinder(Transform3D(BuiltLandmark.basis_y(out), p), s * 0.25, s * 0.2, s * 1.2, 6, Color(0.95, 0.95, 0.9))
		glow.sphere(Transform3D(Basis.IDENTITY, p + out * s * 1.2), s * 0.7, [Color(0.5, 1.0, 0.9), Color(0.75, 0.6, 1.0), Color(0.6, 0.85, 1.0)][k % 3], 4, 8, 0.0, 0.0, 0.5)
	# Roots spreading into the moss.
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf() * 0.4
		var from := Vector3(cos(a) * 2.6, 0.8, sin(a) * 2.6)
		var to := Vector3(cos(a) * 6.0, -0.6, sin(a) * 6.0)
		solid.cylinder(Transform3D(BuiltLandmark.basis_y(to - from), from), 0.55, 0.15, (to - from).length(), 8, STALK.darkened(0.08))
