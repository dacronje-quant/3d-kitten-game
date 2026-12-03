@tool
class_name Pillar
extends BuiltLandmark
## A small landmark for a mini climb (a Golden Yarn Ball waits at the top):
## a palm tree, a sea stack, a lollipop, an ice column... one per island theme.

enum Kind { PALM, SEA_STACK, TOADSTOOL, CRYSTAL, LOLLIPOP, ICE, PINE, BOOKS, CLOUD, STATUE, FLOWER, BAMBOO }

@export var kind: Kind = Kind.PALM:
	set(v):
		kind = v
		_queue_build()
@export var height := 8.0:
	set(v):
		height = v
		climb_top = v
		_queue_build()
@export var thickness := 0.9


func _init() -> void:
	climb_top = 8.0
	deck_radius = 2.4
	camera_radius = 7.0


func _core(h: float) -> float:
	if h < 0.0:
		return thickness * 1.4
	return thickness if h < height + 3.0 else 0.0


func _shape(solid: MeshKit, deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	var h := height
	var r := thickness
	match kind:
		Kind.PALM:
			for k in 10:
				var y0 := h * k / 10.0
				# (Each ring tucks just inside the next: more overlap and they shimmer.)
				var under := 0.5 if k == 0 else 0.03
				solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0 - under, 0)), r * (1.0 - k * 0.02), r * (0.96 - k * 0.02), h / 10.0 + under, 10, Color(0.62, 0.48, 0.32).lerp(Color(0.7, 0.55, 0.38), float(k % 2)), false)
			deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.1, 0)), r * 0.62, r * 0.5, 2.5, 10, Color(0.66, 0.52, 0.35), false)
			for k in 7:
				var a := TAU * k / 7.0
				var dir := Vector3(cos(a), -0.25, sin(a)).normalized()
				deco.sphere(Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3(0.5, 0.12, 2.0)), Vector3(0, h + 2.4, 0) + dir * 1.6), 1.0, Color(0.35, 0.66, 0.3).lerp(Color(0.45, 0.75, 0.32), rng.randf()), 3, 8)
			for k in 3:
				deco.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(k * 2.1) * 0.45, h + 2.0, sin(k * 2.1) * 0.45)), 0.3, Color(0.5, 0.35, 0.22), 4, 6)
		Kind.SEA_STACK, Kind.STATUE:
			var col := Color(0.62, 0.6, 0.58) if kind == Kind.SEA_STACK else Color(0.98, 0.96, 1.0)
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -1.5, 0)), r * 1.5, r, h + 1.5, 10, col.darkened(0.15), true, 5, col, 0.12)
			if kind == Kind.STATUE:
				deco.sphere(Transform3D(Basis.IDENTITY, Vector3(0, h + 0.9, 0)), 0.7, Color(1.0, 0.82, 0.35), 6, 10)
				for sx: float in [-1.0, 1.0]:
					deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * 0.35, h + 1.4, 0)), 0.22, 0.0, 0.45, 4, Color(1.0, 0.82, 0.35))
			else:
				deco.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 0.3, 1)), Vector3(0, h + 0.05, 0)), r * 0.95, Color(0.45, 0.66, 0.32), 4, 10)
		Kind.TOADSTOOL, Kind.FLOWER:
			var stem := Color(0.95, 0.93, 0.85) if kind == Kind.TOADSTOOL else Color(0.5, 0.75, 0.4)
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), r * 1.2, r * 0.8, h + 0.5, 10, stem, false, 4)
			var cap := Color(0.55, 0.45, 0.95) if kind == Kind.TOADSTOOL else Color(1.0, 0.7, 0.85)
			deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.1, 0)), r * 0.55, r * 0.5, 2.2, 10, stem, false)
			deco.dome(Transform3D(Basis.IDENTITY, Vector3(0, h + 2.0, 0)), 2.4, 1.2, cap, 6, 16, cap.darkened(0.2))
			for k in 6:
				var a := TAU * k / 6.0
				glow.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.3, h + 2.8, sin(a) * 1.3)), 0.3, Color(1, 1, 0.95), 3, 6, 0.0, 0.0, 0.4)
		Kind.CRYSTAL:
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), r * 1.1, r * 0.7, h + 0.5, 6, Color(0.6, 0.5, 0.9), false, 3)
			deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.1, 0)), r * 0.55, 0.85, 1.65, 6, Color(0.6, 0.5, 0.9), false)
			glow.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h + 1.5, 0)), 0.9, 0.0, 2.2, 6, Color(0.7, 0.6, 1.0))
			for k in 5:
				var a := TAU * k / 5.0
				var p := Vector3(cos(a) * r, rng.randf_range(0.5, h * 0.7), sin(a) * r)
				glow.cylinder(Transform3D(BuiltLandmark.basis_y(Vector3(cos(a), 1.2, sin(a))), p), 0.25, 0.0, 1.0, 5, Color(0.55, 0.85, 1.0))
		Kind.LOLLIPOP:
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), r, r, h + 0.5, 10, Color(1, 1, 1), false)
			for k in 8:
				deco.cylinder(Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, h * k / 8.0, 0)), r + 0.02, r + 0.02, 0.2, 10, Color(1.0, 0.45, 0.55), false)
			var top := Vector3(0, h + 3.4, 0)
			deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.1, 0)), r * 0.45, r * 0.45, 1.4, 10, Color(1, 1, 1), false)
			deco.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), top + Vector3(0, 0, -0.4)), 2.2, 2.2, 0.8, 20, Color(1.0, 0.6, 0.8))
			for k in 4:
				deco.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), top + Vector3(0, 0, 0.41)), 2.0 - k * 0.5, 2.0 - k * 0.5, 0.02, 20, [Color(1, 1, 1), Color(0.6, 0.85, 1.0), Color(1, 1, 0.6), Color(1, 1, 1)][k], false)
		Kind.ICE:
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), r * 1.3, r * 0.9, h + 0.5, 7, Color(0.75, 0.9, 1.0), true, 4, Color(0.95, 0.98, 1.0), 0.12)
			glow.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h + 0.2, 0)), 0.5, 0.0, 1.6, 6, Color(0.8, 0.95, 1.0))
		Kind.PINE:
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), r, r * 0.8, h + 0.5, 8, Color(0.45, 0.33, 0.26), false)
			deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.1, 0)), r * 0.5, r * 0.4, 1.4, 8, Color(0.45, 0.33, 0.26), false)
			for k in 3:
				var y := h + 1.2 + k * 0.9
				deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), 2.0 - k * 0.5, 0.1, 1.7, 9, Color(0.25, 0.5, 0.38), true, 1, Color(0.95, 0.97, 1.0))
			# A few low boughs on the trunk (small enough to climb past).
			for k in 6:
				var a := rng.randf() * TAU
				var y := rng.randf_range(1.5, h - 1.0)
				deco.cylinder(Transform3D(BuiltLandmark.basis_y(Vector3(cos(a), 0.5, sin(a))), Vector3(0, y, 0)), 0.08, 0.0, 1.0, 4, Color(0.25, 0.5, 0.38))
		Kind.BOOKS:
			var y := -0.4
			var k := 0
			while y < h:
				var bh := rng.randf_range(0.5, 0.9)
				var col: Color = [Color(0.62, 0.3, 0.75), Color(0.3, 0.45, 0.85), Color(0.85, 0.35, 0.4), Color(0.3, 0.65, 0.5), Color(0.95, 0.8, 0.35)][k % 5]
				solid.box(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), Vector3(0, y + bh * 0.5, 0)), Vector3(r * 1.9, bh, r * 1.5), col, Color(0.98, 0.95, 0.85))
				y += bh
				k += 1
		Kind.CLOUD:
			solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), r, r, h + 0.5, 10, Color(1, 1, 1), false)
			for k in 12:
				var a := rng.randf() * TAU
				deco.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * r, rng.randf_range(0.0, h), sin(a) * r)), rng.randf_range(0.5, 0.9), Color(1, 1, 1), 4, 8, 0.05, k)
		Kind.BAMBOO:
			for k in 3:
				var off := Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * r * 0.45
				solid.cylinder(Transform3D(Basis.IDENTITY, off + Vector3(0, -0.5, 0)), r * 0.45, r * 0.42, h + 1.2 + k * 0.4, 8, Color(0.55, 0.75, 0.35), false, 6)
				for s in 6:
					deco.cylinder(Transform3D(Basis.IDENTITY, off + Vector3(0, s * (h / 6.0), 0)), r * 0.48, r * 0.48, 0.08, 8, Color(0.42, 0.6, 0.28), false)
