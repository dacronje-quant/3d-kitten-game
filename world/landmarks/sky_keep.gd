@tool
class_name SkyKeep
extends BuiltLandmark
## The Sky Castle's keep: a white marble tower with golden bands, floating high above the
## sea. The hardest climb. Kittycorn lives on its roof (see KittycornGarden).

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


func _shape(solid: MeshKit, deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.03
	var top := climb_top + 0.5
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.8, 0)), 4.4, 4.0, 1.0, 24, MARBLE_2, true, 1, MARBLE)
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), 3.0, 3.0, climb_top, 24, MARBLE, true, 6, MARBLE_2)
	var y := 5.5
	while y < top:
		solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.2, 0)), 3.25, 3.25, 0.35, 24, GOLD)
		y += 5.5
	BuiltLandmark.windows(deco, 3.0, 3.0, 4, Color(0.55, 0.7, 1.0), 0.6, 1.1)
	BuiltLandmark.windows(deco, 14.0, 3.0, 4, Color(0.55, 0.7, 1.0), 0.6, 1.1, 0.8)
	# Little clouds drifting round the keep.
	for k in 10:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(4.5, 7.0), rng.randf_range(2.0, 20.0), sin(a) * rng.randf_range(4.5, 7.0))
		if absf(p.y - climb_top) < 3.0:
			continue
		for t in 3:
			deco.sphere(Transform3D(Basis.IDENTITY, p + Vector3(t * 0.6 - 0.6, 0.0, 0.0)), 0.6 + 0.2 * (t % 2), Color(1, 1, 1), 4, 8, 0.05, t, 0.7)
