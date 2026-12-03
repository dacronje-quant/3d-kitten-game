@tool
class_name SkyKeep
extends BuiltLandmark
## The Sky Castle's keep: a white marble tower with golden bands, little
## turrets and a golden dome, floating high above the sea. The hardest climb.

const MARBLE := Color(0.96, 0.95, 0.98)
const MARBLE_2 := Color(0.88, 0.88, 0.95)
const GOLD := Color(1.0, 0.82, 0.35)


func _init() -> void:
	climb_top = 22.0
	deck_radius = 5.3
	camera_radius = 15.0
	glow_color = Color(1.0, 0.85, 0.5)


func _core(h: float) -> float:
	if h < 0.0:
		return 4.4
	if h > climb_top + 0.5:
		return 3.65
	return 3.0 + (0.25 if fmod(h, 5.5) < 0.5 and h > 1.0 else 0.0)


func _toppings() -> Array[Shape3D]:
	var top := climb_top + 0.5
	var out: Array[Shape3D] = [blob(Vector3(0.0, top + 0.5, 0.0), 2.8, 1.1)]
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		out.append(rounds(PackedVector2Array([Vector2(2.2, 0.8), Vector2(3.8, 0.0)]), Vector3(cos(a) * 3.3, top + 0.5, sin(a) * 3.3), 10))
	return out


func _shape(solid: MeshKit, deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.03
	var top := climb_top + 0.5
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.8, 0)), 4.4, 4.0, 1.0, 24, MARBLE_2, true, 1, MARBLE)
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), 3.0, 3.0, top, 24, MARBLE, true, 6, MARBLE_2)
	var y := 5.5
	while y < top:
		solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.2, 0)), 3.25, 3.25, 0.35, 24, GOLD)
		y += 5.5
	BuiltLandmark.windows(deco, 3.0, 3.0, 4, Color(0.55, 0.7, 1.0), 0.6, 1.1)
	BuiltLandmark.windows(deco, 14.0, 3.0, 4, Color(0.55, 0.7, 1.0), 0.6, 1.1, 0.8)
	# Top: a wider ring, turrets and a golden dome.
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, top, 0)), 3.6, 3.6, 0.5, 24, MARBLE)
	BuiltLandmark.crenels(solid, top + 0.5, 3.4, 12, Vector3(0.6, 0.6, 0.4), MARBLE)
	deco.sphere(Transform3D(Basis.IDENTITY, Vector3(0, top + 0.5, 0)), 2.8, GOLD, 8, 18, 0.0, 0.0, 1.1, GOLD.darkened(0.2))
	deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, top + 3.4, 0)), 0.12, 0.05, 1.6, 6, GOLD)
	glow.sphere(Transform3D(Basis.IDENTITY, Vector3(0, top + 5.1, 0)), 0.35, Color(1.0, 0.9, 0.55), 4, 8)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var p := Vector3(cos(a) * 3.3, top + 0.5, sin(a) * 3.3)
		solid.cylinder(Transform3D(Basis.IDENTITY, p), 0.6, 0.6, 2.2, 10, MARBLE)
		deco.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.2), 0.8, 0.0, 1.6, 10, Color(0.55, 0.65, 1.0))
		BuiltLandmark.flag(deco, p + Vector3.UP * 3.7, 1.2, GOLD)
	# Little clouds drifting round the keep.
	for k in 10:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(4.5, 7.0), rng.randf_range(2.0, 20.0), sin(a) * rng.randf_range(4.5, 7.0))
		if absf(p.y - climb_top) < 3.0:
			continue
		for t in 3:
			deco.sphere(Transform3D(Basis.IDENTITY, p + Vector3(t * 0.6 - 0.6, 0.0, 0.0)), 0.6 + 0.2 * (t % 2), Color(1, 1, 1), 4, 8, 0.05, t, 0.7)
