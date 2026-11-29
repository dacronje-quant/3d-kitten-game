@tool
class_name MusicBoxTower
extends BuiltLandmark
## Fairy Ballet Isle's landmark: a giant tiered music box in pink, lilac and
## gold, with heart windows and a stage on top where a ballerina kitten twirls.

const PINK := Color(1.0, 0.76, 0.86)
const LILAC := Color(0.84, 0.74, 1.0)
const CREAM := Color(1.0, 0.97, 0.95)
const GOLD := Color(1.0, 0.82, 0.4)
const TIERS := [[0.0, 5.5, 4.6, PINK], [5.5, 10.5, 3.6, LILAC], [10.5, 15.0, 2.7, CREAM], [15.0, 18.6, 1.9, PINK]]


func _init() -> void:
	climb_top = 18.0
	deck_radius = 5.2
	camera_radius = 14.0
	glow_color = Color(1.0, 0.85, 0.95)


func _core(h: float) -> float:
	if h < 0.0:
		return 4.9
	for t in TIERS:
		if h >= t[0] and h < t[1]:
			return t[2] + 0.25
	return 1.2 if h < 21.0 else 0.0


func _shape(solid: MeshKit, deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.03
	for i in TIERS.size():
		var t: Array = TIERS[i]
		var y0: float = t[0]
		var y1: float = t[1]
		var r: float = t[2]
		var col: Color = t[3]
		solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0, 0)), r, r, y1 - y0, 28, col.darkened(0.04), true, 2, col.lightened(0.08))
		for y: float in [y0 + 0.15, y1 - 0.15]:
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.12, 0)), r + 0.12, r + 0.12, 0.24, 28, GOLD)
		# Heart windows that glow softly.
		for k in 5 - i:
			var a := TAU * k / (5 - i) + i * 0.6
			var p := Vector3(cos(a) * (r + 0.03), lerpf(y0, y1, 0.5), sin(a) * (r + 0.03))
			var b := Basis(Vector3.UP, -a + PI * 0.5)
			for sx: float in [-1.0, 1.0]:
				glow.sphere(Transform3D(b, p + b * Vector3(sx * 0.22, 0.15, 0.02)), 0.28, Color(1.0, 0.6, 0.78), 3, 8, 0.0, 0.0, 1.0)
			glow.tri(p + b * Vector3(-0.48, 0.1, 0.05), p + b * Vector3(0.48, 0.1, 0.05), p + b * Vector3(0, -0.55, 0.05), Color(1.0, 0.6, 0.78), b.z)
		# Little pearls round the rim.
		for k in int(r * 6.0):
			var a := TAU * k / int(r * 6.0)
			deco.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * (r + 0.1), y1 + 0.05, sin(a) * (r + 0.1))), 0.12, CREAM, 3, 6)
	# The winding key on the side and a pedestal for the ballerina.
	var key := Vector3(4.75, 2.6, 0)
	deco.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), key), 0.18, 0.18, 1.2, 8, GOLD)
	for sz: float in [-1.0, 1.0]:
		deco.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.3, 1.0, 1.0)), key + Vector3(1.25, 0, sz * 0.45)), 0.5, GOLD, 4, 8)
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 18.6, 0)), 1.2, 1.0, 0.6, 16, GOLD, true, 1, CREAM)
	# Fairy lights twinkling round the stage.
	for k in 14:
		var a := TAU * k / 14.0
		glow.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 2.05, 18.7, sin(a) * 2.05)), 0.1, [Color(1.0, 0.8, 0.9), Color(0.85, 0.8, 1.0), Color(1.0, 0.95, 0.7)][k % 3], 3, 6)
	# Ribbons streaming from the top tier.
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf() * 0.2
		var from := Vector3(cos(a) * 1.9, 18.4, sin(a) * 1.9)
		var to := Vector3(cos(a) * 4.5, 15.2, sin(a) * 4.5)
		deco.box(Transform3D(BuiltLandmark.basis_y(to - from), (from + to) * 0.5), Vector3(0.25, (to - from).length(), 0.03), [PINK, LILAC, Color(0.7, 0.9, 1.0)][k % 3])
