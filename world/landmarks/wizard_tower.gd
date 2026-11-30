@tool
class_name WizardTower
extends BuiltLandmark
## The Wizard's Tower: a tall stone tower with glowing windows, a floor band
## every few metres (Library, Potion Lab, Star Room, Clock Room) and a pointy
## purple roof with a golden star. The climb goes round the outside, floor by
## floor, to the balcony at the top.

const STONE := Color(0.6, 0.58, 0.66)
const STONE_2 := Color(0.52, 0.5, 0.6)
const ROOF := Color(0.45, 0.32, 0.75)
const FLOORS := [0.0, 5.0, 10.0, 15.0, 20.0]


func _init() -> void:
	climb_top = 25.0
	deck_radius = 4.8
	camera_radius = 15.0
	glow_color = Color(1.0, 0.8, 0.45)


func _core(h: float) -> float:
	if h < 0.0:
		return 4.0
	if h > climb_top + 0.6:
		return 3.4
	var r := lerpf(3.4, 3.0, h / climb_top)
	for f in FLOORS:
		if absf(h - f) < 0.4 and f > 0.0:
			r += 0.3
	return r


func _shape(solid: MeshKit, deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.06
	var top := climb_top + 0.6
	var rings := 14
	for j in rings:
		var y0 := -0.5 + (top + 0.5) * j / rings
		var y1 := -0.5 + (top + 0.5) * (j + 1) / rings
		var c := STONE if j % 2 == 0 else STONE_2
		solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0, 0)), lerpf(3.4, 3.0, y0 / climb_top), lerpf(3.4, 3.0, y1 / climb_top), y1 - y0, 20, c, false)
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.6, 0)), 4.2, 3.8, 0.9, 20, STONE_2, true, 1, STONE)
	# Floor bands and glowing windows for each floor.
	# Library, Potion Lab, Crystal Cave, Star Room, Clock Room.
	var floor_cols: Array[Color] = [Color(0.95, 0.75, 0.4), Color(0.5, 1.0, 0.6), Color(0.6, 0.85, 1.0), Color(0.55, 0.6, 1.0), Color(1.0, 0.82, 0.45)]
	for i in FLOORS.size():
		var f: float = FLOORS[i]
		if f > 0.0:
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, f - 0.3, 0)), lerpf(3.4, 3.0, f / climb_top) + 0.3, lerpf(3.4, 3.0, f / climb_top) + 0.3, 0.45, 20, STONE.lightened(0.1))
		var wy := f + 2.6
		var r := lerpf(3.4, 3.0, wy / climb_top)
		for k in 4:
			var a := TAU * k / 4.0 + i * 0.7
			var b := Basis(Vector3.UP, -a + PI * 0.5)
			var p := Vector3(cos(a) * (r + 0.03), wy, sin(a) * (r + 0.03))
			deco.box(Transform3D(b, p), Vector3(0.9, 1.4, 0.1), STONE_2.darkened(0.3))
			glow.box(Transform3D(b, p + Vector3(cos(a), 0, sin(a)) * 0.04), Vector3(0.7, 1.2, 0.04), floor_cols[i])
	# Front door.
	deco.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 3.42)), Vector3(1.4, 2.4, 0.12), Color(0.45, 0.3, 0.2))
	# Roof with a golden star (sitting on the battlements).
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, top, 0)), 3.3, 3.3, 0.4, 20, STONE)
	BuiltLandmark.crenels(solid, top + 0.4, 3.1, 12, Vector3(0.6, 0.6, 0.4), STONE.lightened(0.05))
	deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, top + 0.5, 0)), 3.0, 0.0, 6.5, 16, ROOF, true, 4, ROOF.lightened(0.15), 0.0, 0.6)
	for k in 6:
		var a := TAU * k / 6.0
		var p := Vector3(cos(a) * 2.0, top + 1.9 + (k % 2) * 1.2, sin(a) * 2.0) * Vector3(1.0 - (k % 2) * 0.25, 1.0, 1.0 - (k % 2) * 0.25)
		glow.sphere(Transform3D(Basis.IDENTITY, p), 0.14, Color(1.0, 0.9, 0.5), 3, 6)
	var star := Vector3(0.0, top + 7.4, 0)
	for k in 5:
		var a := TAU * k / 5.0 - PI * 0.5
		glow.tri(star, star + Vector3(cos(a), sin(a), 0) * 0.9, star + Vector3(cos(a + 0.6), sin(a + 0.6), 0) * 0.35, Color(1.0, 0.85, 0.3), Vector3.BACK)
		glow.tri(star, star + Vector3(cos(a + 0.6), sin(a + 0.6), 0) * 0.35, star + Vector3(cos(a), sin(a), 0) * 0.9, Color(1.0, 0.85, 0.3), Vector3.FORWARD)
		glow.tri(star, star + Vector3(cos(a), sin(a), 0) * 0.9, star + Vector3(cos(a - 0.6), sin(a - 0.6), 0) * 0.35, Color(1.0, 0.85, 0.3), Vector3.FORWARD)
		glow.tri(star, star + Vector3(cos(a - 0.6), sin(a - 0.6), 0) * 0.35, star + Vector3(cos(a), sin(a), 0) * 0.9, Color(1.0, 0.85, 0.3), Vector3.BACK)
	# Ivy on the lower floors.
	for k in 30:
		var a := rng.randf() * TAU
		var y := rng.randf_range(0.3, 9.0)
		var r := lerpf(3.4, 3.0, y / climb_top)
		deco.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * (r + 0.05), y, sin(a) * (r + 0.05))), rng.randf_range(0.2, 0.35), Color(0.35, 0.6, 0.35).lerp(Color(0.45, 0.7, 0.4), rng.randf()), 3, 6, 0.1, rng.randf())
