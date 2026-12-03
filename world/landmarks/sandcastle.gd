@tool
class_name Sandcastle
extends BuiltLandmark
## Beach Bay's landmark: a giant tiered sandcastle with battlements, shell
## windows and flags. The climb spirals up its tiers to a battlement ring
## round the keep, where the chest waits.

const SAND := Color(0.96, 0.83, 0.56)
const SAND_DARK := Color(0.86, 0.7, 0.45)
const TIERS := [[0.0, 4.5, 5.2], [4.5, 9.0, 4.0], [9.0, 13.5, 3.0], [13.5, 20.0, 2.1]]


func _init() -> void:
	climb_top = 16.0
	deck_radius = 4.8
	camera_radius = 14.0


func _core(h: float) -> float:
	if h < 0.0:
		return 5.6
	for t in TIERS:
		if h >= t[0] and h < t[1]:
			return t[2] + (0.15 if h > t[1] - 0.6 else 0.0)
	return 0.0


func _toppings() -> Array[Shape3D]:
	return [rounds(PackedVector2Array([Vector2(20.0, 1.4), Vector2(22.6, 0.0)]))]


func _shape(solid: MeshKit, deco: MeshKit, _glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.07
	# A little moat mound round the base.
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 0)), 6.4, 5.6, 0.7, 28, SAND_DARK, true, 1, SAND)
	for i in TIERS.size():
		var t: Array = TIERS[i]
		var y0: float = t[0]
		var y1: float = t[1]
		var r: float = t[2]
		var col := SAND if i % 2 == 0 else SAND.lerp(SAND_DARK, 0.35)
		solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0, 0)), r * 1.03, r, y1 - y0, 24, col.darkened(0.06), true, 3, col, 0.03)
		# Bucket-mould ridges.
		for k in 3:
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, lerpf(y0, y1, 0.25 + k * 0.25), 0)), r + 0.06, r + 0.06, 0.12, 24, SAND_DARK, false)
		if i < 3:
			BuiltLandmark.crenels(solid, y1, r - 0.2, 14 - i * 3, Vector3(0.55, 0.45, 0.4), col.lightened(0.05))
			BuiltLandmark.windows(deco, lerpf(y0, y1, 0.5), r, 5 - i, Color(0.35, 0.28, 0.22), 0.55, 0.9, rng.randf() * TAU)
	# The keep's top battlements above the deck, a pointy roof and flags.
	BuiltLandmark.crenels(solid, 20.0, 1.9, 8, Vector3(0.5, 0.5, 0.4), SAND)
	deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 20.0, 0)), 1.4, 0.0, 2.6, 12, Color(0.95, 0.42, 0.45))
	BuiltLandmark.flag(deco, Vector3(0, 22.5, 0), 2.6, Color(0.35, 0.65, 1.0))
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		BuiltLandmark.flag(deco, Vector3(cos(a) * 4.6, 4.95, sin(a) * 4.6), 1.8, [Color(1.0, 0.45, 0.5), Color(1.0, 0.85, 0.3), Color(0.5, 0.85, 0.6)][k])
	# Seashells and starfish pressed into the walls.
	for k in 26:
		var tier: Array = TIERS[k % 3]
		var a := rng.randf() * TAU
		var y := rng.randf_range(tier[0] + 0.5, tier[1] - 0.6)
		var r: float = tier[2]
		var p := Vector3(cos(a) * (r + 0.05), y, sin(a) * (r + 0.05))
		var c: Color = [Color(1.0, 0.75, 0.75), Color(1, 1, 1), Color(1.0, 0.6, 0.45)][k % 3]
		deco.sphere(Transform3D(Basis(Vector3.UP, -a).scaled(Vector3(0.5, 1.0, 1.0)), p), 0.16, c, 3, 7)
