@tool
class_name JungleTemple
extends BuiltLandmark
## Jungle Forest's landmark: a stepped stone temple swallowed by the jungle,
## draped in vines and moss, with a huge tree growing out of the top shrine.

const STONE := Color(0.62, 0.6, 0.5)
const STONE_2 := Color(0.52, 0.52, 0.44)
const MOSS := Color(0.38, 0.62, 0.3)
const TIERS := [[0.0, 3.5, 5.6], [3.5, 7.0, 4.7], [7.0, 10.5, 3.8], [10.5, 14.0, 2.9], [14.0, 17.5, 2.1]]


## The balls of leaves of the tree on top (x, y, z, radius).
var _tree: Array[Vector4] = []


func _init() -> void:
	climb_top = 17.5
	deck_radius = 5.0
	camera_radius = 15.0


func _core(h: float) -> float:
	if h < 0.0:
		return 6.0
	for t in TIERS:
		if h >= t[0] and h < t[1]:
			# Octagonal tiers: use the corner radius.
			return t[2] / cos(PI / 8.0)
	return 1.4 if h < 22.0 else 0.0


func _toppings() -> Array[Shape3D]:
	var out: Array[Shape3D] = [rounds(PackedVector2Array([Vector2(17.5, 1.3), Vector2(23.5, 0.9)]))]
	for b in _tree:
		out.append(blob(Vector3(b.x, b.y, b.z), b.w * 0.97, 0.7))
	return out


func _shape(solid: MeshKit, deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.08
	for i in TIERS.size():
		var t: Array = TIERS[i]
		var y0: float = t[0]
		var y1: float = t[1]
		var r: float = t[2] / cos(PI / 8.0)
		var col := STONE if i % 2 == 0 else STONE_2
		var xf := Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3(0, y0, 0))
		solid.cylinder(xf, r, r * 0.97, y1 - y0, 8, col, true, 2, MOSS)
		# Carved stripe and glowing glyphs.
		deco.cylinder(Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3(0, lerpf(y0, y1, 0.55), 0)), r * 0.985 + 0.05, r * 0.985 + 0.05, 0.25, 8, STONE_2.darkened(0.2), false)
		for k in 4:
			var a := TAU * k / 4.0 + i * 0.4
			var ap: float = t[2] + 0.03
			var p := Vector3(cos(a) * ap, lerpf(y0, y1, 0.3), sin(a) * ap)
			glow.box(Transform3D(Basis(Vector3.UP, -a + PI * 0.5), p), Vector3(0.5, 0.5, 0.06), Color(0.45, 1.0, 0.7))
		# Moss tufts spilling over the edge, and hanging vines.
		for k in 10:
			var a := rng.randf() * TAU
			var p := Vector3(cos(a) * t[2], y1, sin(a) * t[2])
			deco.sphere(Transform3D(Basis.IDENTITY, p), rng.randf_range(0.3, 0.55), MOSS.lerp(Color(0.45, 0.7, 0.35), rng.randf()), 3, 7, 0.15, rng.randf(), 0.6)
			if k % 2 == 0:
				var len := rng.randf_range(1.2, 2.8)
				deco.cylinder(Transform3D(Basis(Vector3.RIGHT, PI), p + Vector3(cos(a), 0, sin(a)) * 0.15), 0.05, 0.03, len, 4, Color(0.3, 0.55, 0.25), false)
				deco.sphere(Transform3D(Basis.IDENTITY, p + Vector3(cos(a), 0, sin(a)) * 0.15 + Vector3.DOWN * len), 0.12, Color(1.0, 0.5, 0.6), 3, 6)
	# The shrine on top and the great tree growing out of it.
	_tree = [Vector4(0.0, 26.0, 0.0, 3.3)]
	deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 17.5, 0)), 1.3, 0.9, 6.0, 9, Color(0.45, 0.35, 0.25), true, 3, Color(0.4, 0.32, 0.24), 0.06)
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf() * 0.3
		var p := Vector3(cos(a) * 3.2, 23.5 + rng.randf_range(-0.6, 1.2), sin(a) * 3.2)
		var br := rng.randf_range(2.4, 3.2)
		_tree.append(Vector4(p.x, p.y, p.z, br))
		deco.leaf_ball(Transform3D(Basis.IDENTITY, p), br, [Color(0.3, 0.6, 0.3), Color(0.36, 0.68, 0.32), Color(0.28, 0.55, 0.3)][k % 3], 80, 0.28, 0.12, rng.randf() * 9.0, 0.7)
	deco.leaf_ball(Transform3D(Basis.IDENTITY, Vector3(0, 26.0, 0)), 3.3, Color(0.34, 0.65, 0.32), 80, 0.28, 0.12, 3.0, 0.7)
	# Steps carved up the front face.
	for k in 6:
		var step := deco.verts.size()
		deco.box(Transform3D(Basis.IDENTITY, Vector3(0, k * 0.55 + 0.27, 5.6 + 1.6 - k * 0.32)), Vector3(2.2, 0.55, 0.6), STONE.lightened(0.05), MOSS)
		deco.make_room(step)
