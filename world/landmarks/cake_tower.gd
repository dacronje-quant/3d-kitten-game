@tool
class_name CakeTower
extends BuiltLandmark
## Candy Clouds' landmark: a towering layer cake with dripping frosting,
## sprinkles and candles, topped with a cupcake and a cherry.

const TIERS := [[0.0, 5.0, 4.6, Color(1.0, 0.72, 0.8)], [5.0, 10.0, 3.6, Color(0.72, 0.95, 0.82)],
	[10.0, 14.5, 2.7, Color(0.8, 0.72, 1.0)], [14.5, 19.0, 1.9, Color(0.98, 0.9, 0.7)]]
const FROSTING := Color(1.0, 0.97, 0.95)
const SPRINKLES: Array[Color] = [Color(1.0, 0.4, 0.5), Color(1.0, 0.85, 0.3), Color(0.4, 0.75, 1.0), Color(0.5, 0.9, 0.5), Color(0.8, 0.5, 1.0)]


func _init() -> void:
	climb_top = 17.0
	deck_radius = 5.0
	camera_radius = 14.0


func _core(h: float) -> float:
	if h < 0.0:
		return 4.9
	for t in TIERS:
		if h >= t[0] and h < t[1]:
			return t[2] + 0.3
	return 0.0


func _toppings() -> Array[Shape3D]:
	return [rounds(PackedVector2Array([Vector2(19.0, 1.8), Vector2(21.1, 0.6)])), blob(Vector3(0.0, 21.6, 0.0), 0.55)]


func _shape(solid: MeshKit, deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.03
	for i in TIERS.size():
		var t: Array = TIERS[i]
		var y0: float = t[0]
		var y1: float = t[1]
		var r: float = t[2]
		var col: Color = t[3]
		solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0, 0)), r, r, y1 - y0, 28, col.darkened(0.05), true, 2, FROSTING)
		# A cream filling stripe and a frosting lip with drips.
		deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, lerpf(y0, y1, 0.45), 0)), r + 0.04, r + 0.04, 0.35, 28, FROSTING, false)
		solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y1 - 0.25, 0)), r + 0.18, r + 0.18, 0.3, 28, FROSTING, true, 1, FROSTING)
		for k in int(r * 5.0):
			var a := TAU * k / int(r * 5.0) + rng.randf() * 0.1
			var len := rng.randf_range(0.4, 1.1)
			var p := Vector3(cos(a) * (r + 0.1), y1 - 0.25 - len * 0.5, sin(a) * (r + 0.1))
			deco.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, len * 2.2, 1.0)), p), 0.22, FROSTING, 4, 6)
		for k in int(r * 9.0):
			var a := rng.randf() * TAU
			var d := rng.randf_range(maxf(r - 1.3, 0.2), r)
			var sb := Basis(Vector3.UP, rng.randf() * TAU)
			deco.box(Transform3D(sb, Vector3(cos(a) * d, y1 + 0.05, sin(a) * d)), Vector3(0.28, 0.08, 0.08), SPRINKLES[k % SPRINKLES.size()])
		# Candy buttons on the sides.
		for k in 6:
			var a := TAU * k / 6.0 + i * 0.5
			deco.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * (r + 0.05), lerpf(y0, y1, 0.75), sin(a) * (r + 0.05))), 0.3, SPRINKLES[(k + i) % SPRINKLES.size()], 4, 8, 0.0, 0.0, 0.7)
	# Cupcake swirl and cherry on top.
	for k in 3:
		deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 19.0 + k * 0.7, 0)), 1.8 - k * 0.55, 1.5 - k * 0.55, 0.7, 16, Color(1.0, 0.75, 0.88).lightened(k * 0.08))
	deco.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 21.6, 0)), 0.55, Color(0.92, 0.15, 0.25), 6, 10)
	deco.cylinder(Transform3D(Basis(Vector3.BACK, 0.4), Vector3(0, 22.0, 0)), 0.04, 0.03, 0.7, 4, Color(0.35, 0.6, 0.3))
	# Candles round the top tier, flames glowing.
	for k in 5:
		var a := TAU * k / 5.0
		var p := Vector3(cos(a) * 1.35, 19.0, sin(a) * 1.35)
		deco.cylinder(Transform3D(Basis.IDENTITY, p), 0.09, 0.09, 0.8, 6, SPRINKLES[k])
		glow.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1.6, 1)), p + Vector3.UP * 0.95), 0.1, Color(1.0, 0.8, 0.3), 3, 6)
