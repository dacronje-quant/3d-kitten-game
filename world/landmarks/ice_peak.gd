@tool
class_name IcePeak
extends BuiltLandmark
## Snowy Peaks' landmark: a rocky mountain with a snowy top. The climb winds up
## icy ledges to a wooden lookout ring near the summit, with a flag on top.

const ROCK := Color(0.55, 0.58, 0.66)
const SNOW := Color(0.96, 0.98, 1.0)


func _init() -> void:
	climb_top = 20.0
	deck_radius = 5.4
	camera_radius = 16.0


func _cone(h: float) -> float:
	return 9.0 * pow(clampf(1.0 - h / 27.0, 0.0, 1.0), 1.2) + 1.3


func _core(h: float) -> float:
	return _cone(maxf(h, 0.0)) + 0.35


func _shape(solid: MeshKit, deco: MeshKit, _glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.06
	var rings := 18
	var segs := 22
	var base := solid.verts.size()
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 0.25
	for j in rings + 1:
		var y := -1.5 + 28.5 * float(j) / rings
		for i in segs + 1:
			var a := TAU * float(i % segs) / segs
			var lump := 1.0 + 0.09 * noise.get_noise_2d(cos(a) * 6.0, y)
			var r := _cone(y) * lump if y < 26.9 else 0.05
			var p := Vector3(cos(a) * r, y, sin(a) * r)
			var snow := smoothstep(9.0, 14.0, y + 2.5 * noise.get_noise_2d(a * 3.0, 50.0))
			var col := ROCK.lerp(Color(0.62, 0.64, 0.72), 0.5 + 0.5 * noise.get_noise_2d(a * 9.0, y * 2.0)).lerp(SNOW, snow)
			solid.add_vertex(p, Vector3(cos(a), 0.45, sin(a)).normalized(), col)
	for j in rings:
		for i in segs:
			var a := base + j * (segs + 1) + i
			var b := a + 1
			var c := a + segs + 1
			var d := c + 1
			solid.add_tri_idx(a, b, d, solid.normals[a])
			solid.add_tri_idx(a, d, c, solid.normals[a])
	# Snow drifts on little ledges, icicles under them.
	for k in 18:
		var a := rng.randf() * TAU
		var y := rng.randf_range(1.0, 18.0)
		var r := _cone(y)
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		deco.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.35, 1.0)), p), rng.randf_range(0.8, 1.4), SNOW, 4, 8, 0.1, rng.randf())
		for t in 3:
			var q := p + Vector3(cos(a + t * 0.25) * 0.4, -0.15, sin(a + t * 0.25) * 0.4)
			deco.cylinder(Transform3D(Basis(Vector3.RIGHT, PI), q), 0.08, 0.0, rng.randf_range(0.4, 0.8), 4, Color(0.75, 0.9, 1.0), false)
	BuiltLandmark.flag(deco, Vector3(0, 26.8, 0), 2.4, Color(0.95, 0.35, 0.35))
	# Pine trees round the foot of the mountain.
	for k in 10:
		var a := TAU * k / 10.0 + rng.randf() * 0.3
		var r := rng.randf_range(10.8, 12.5)
		var p := Vector3(cos(a) * r, -0.3, sin(a) * r)
		deco.cylinder(Transform3D(Basis.IDENTITY, p), 0.25, 0.2, 1.0, 6, Color(0.45, 0.33, 0.26))
		for t in 3:
			var c := Color(0.25, 0.5, 0.38).lerp(Color(0.32, 0.58, 0.42), t * 0.3)
			deco.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * (0.8 + t * 1.0)), 1.5 - t * 0.4, 0.05, 1.6, 8, c, true, 1, SNOW)
