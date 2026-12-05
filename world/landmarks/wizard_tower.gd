@tool
class_name WizardTower
extends BuiltLandmark
## The Wizard's Tower: a wide, hollow stone tower climbed on the INSIDE (30 m
## across, so glass bridges can span it wall to wall).
##
## The kitten walks in through the front door. Inside, five themed floors
## (Library, Potion Lab, Crystal Cave, Star Room, Clock Room) ring the inner
## wall, and the climb spirals up them to a balcony under a starry ceiling.
## The middle stays open: that's where the wizard floats and conjures each
## floor's platforms as she arrives (see TowerWizard).
##
## The wall is drawn twice (outside face and inside face) and both are
## collidable, so the kitten can't leave except through the door.

const STONE := Color(0.6, 0.58, 0.66)
const STONE_2 := Color(0.52, 0.5, 0.6)
const ROOF := Color(0.45, 0.32, 0.75)
## Inner wall radius and wall thickness.
const WALL := 15.0
const THICK := 0.9
const OUTER := WALL + THICK
## Floor heights (local). Each floor is 7 m: about seven hops.
const FLOOR_H := 7.0
const FLOORS := [0.0, 7.0, 14.0, 21.0, 28.0]
## Width of the top balcony ring.
const BALCONY := 3.0
## The doorway: angle (local, radians; +Z is the front), width and height.
const DOOR_ANGLE := PI * 0.5
const DOOR_W := 2.6
const DOOR_H := 3.2
const SEGS := 64

## Inner wall colour for each floor, bottom to top, then the observatory.
const INNER: Array[Color] = [Color(0.66, 0.52, 0.42), Color(0.46, 0.58, 0.52), Color(0.5, 0.55, 0.78),
	Color(0.2, 0.23, 0.42), Color(0.64, 0.5, 0.32), Color(0.16, 0.18, 0.36)]
## Window glow for each floor.
const GLOW: Array[Color] = [Color(0.95, 0.75, 0.4), Color(0.5, 1.0, 0.6), Color(0.6, 0.85, 1.0),
	Color(0.55, 0.6, 1.0), Color(1.0, 0.82, 0.45)]


func _init() -> void:
	climb_top = 35.0
	deck_radius = WALL
	camera_radius = OUTER + 1.0
	interior = true
	glow_color = Color(1.0, 0.8, 0.45)


## Nothing solid in the middle: only the wizard floats there.
func _core(_h: float) -> float:
	return 1.0


func wall_radius(_h: float) -> float:
	return WALL - 0.3


func open_radius() -> float:
	return 3.2


func deck_inner_radius() -> float:
	return WALL - BALCONY


## Height of the wall's top (the battlements sit on it).
func wall_top() -> float:
	return climb_top + 4.5


## Which floor (0-4) local height `h` is on.
static func floor_of(h: float) -> int:
	return clampi(int(h / FLOOR_H), 0, FLOORS.size() - 1)


## Local position just inside the door, facing in.
func door_inside_point() -> Vector3:
	return Vector3(cos(DOOR_ANGLE), 0.0, sin(DOOR_ANGLE)) * (WALL - 1.6) + Vector3.UP * 0.1


func _in_door(a: float) -> bool:
	return absf(wrapf(a - DOOR_ANGLE, -PI, PI)) < DOOR_W * 0.5 / WALL


## The roof: from outside to land on, from inside so that she stays in under the stars.
func _toppings() -> Array[Shape3D]:
	var y0 := wall_top() + 0.3
	var faces := PackedVector3Array()
	for i in 32:
		var a0 := TAU * i / 32.0
		var a1 := TAU * (i + 1) / 32.0
		faces.append_array([Vector3(cos(a0) * (OUTER + 0.7), y0, sin(a0) * (OUTER + 0.7)), Vector3(cos(a1) * (OUTER + 0.7), y0, sin(a1) * (OUTER + 0.7)), Vector3(0.0, y0 + 14.0, 0.0)])
	var roof := ConcavePolygonShape3D.new()
	roof.backface_collision = true
	roof.set_faces(faces)
	return [roof, blob(Vector3(0.0, y0 + 14.7, 0.0), 1.1)]


func _shape(solid: MeshKit, deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	solid.jitter = 0.05
	var top := wall_top()
	# Base: a gentle stone ramp all round whose top is the tower's ground floor.
	solid.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.7, 0)), OUTER + 1.4, OUTER + 0.15, 0.75, SEGS, STONE_2, true, 1, Color(0.62, 0.6, 0.66))
	_floor_tiles(deco, glow)

	# The wall, band by band (the bottom band has the doorway in it).
	var bands: Array[Vector2] = [Vector2(0.0, DOOR_H), Vector2(DOOR_H, 7.0)]
	for k in range(1, 5):
		bands.append(Vector2(k * FLOOR_H, (k + 1) * FLOOR_H))
	bands.append(Vector2(climb_top, top))
	for b in bands:
		var fi := mini(int((b.x + 0.01) / FLOOR_H), INNER.size() - 1)
		_wall_band(solid, b.x, b.y, STONE if int(b.x / 3.5) % 2 == 0 else STONE_2, INNER[fi], b.x < 0.1)
	_door(solid, deco)
	# Wall top and battlements.
	for i in SEGS:
		var a0 := TAU * i / SEGS
		var a1 := TAU * (i + 1) / SEGS
		var o0 := Vector3(cos(a0), 0, sin(a0))
		var o1 := Vector3(cos(a1), 0, sin(a1))
		var y := Vector3.UP * top
		solid.quad(o0 * WALL + y, o1 * WALL + y, o1 * OUTER + y, o0 * OUTER + y, STONE.lightened(0.05), Vector3.UP)
	BuiltLandmark.crenels(solid, top, OUTER - 0.35, 26, Vector3(1.1, 0.8, 0.6), STONE.lightened(0.05))

	# Outside: floor bands (open rings: a capped drum would put a disc across
	# the inside), glowing windows, ivy.
	for i in FLOORS.size():
		var f: float = FLOORS[i]
		if f > 0.0:
			deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, f - 0.3, 0)), OUTER + 0.3, OUTER + 0.3, 0.45, SEGS, STONE.lightened(0.1), false)
		for k in 6:
			var a := TAU * k / 6.0 + i * 0.7 + 0.3
			if i == 0 and _in_door(a):
				a += 0.6
			_window(deco, glow, a, f + 3.6, GLOW[i])
	deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, climb_top - 0.3, 0)), OUTER + 0.3, OUTER + 0.3, 0.45, SEGS, STONE.lightened(0.1), false)
	for k in 52:
		var a := rng.randf() * TAU
		if _in_door(a):
			continue
		var y := rng.randf_range(0.3, 9.0)
		deco.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * (OUTER + 0.05), y, sin(a) * (OUTER + 0.05))), rng.randf_range(0.25, 0.45), Color(0.35, 0.6, 0.35).lerp(Color(0.45, 0.7, 0.4), rng.randf()), 3, 6, 0.1, rng.randf())

	# Inside: each floor's own look on the inner wall.
	_library(deco, glow, rng)
	_potion_lab(deco, glow, rng)
	_crystal_cave(deco, glow, rng)
	_star_room(deco, glow, rng, 3)
	_clock_room(deco, glow, rng)
	_star_room(deco, glow, rng, 5)

	# Roof with a golden star, and a starry ceiling inside it.
	deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, top + 0.3, 0)), OUTER + 0.7, 0.0, 14.0, 32, ROOF, false, 4, ROOF.lightened(0.15), 0.0, 0.9)
	_ceiling(deco, glow, rng, top + 0.25)
	var star := Vector3(0.0, top + 15.0, 0)
	for k in 5:
		var a := TAU * k / 5.0 - PI * 0.5
		for n: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
			glow.tri(star, star + Vector3(cos(a), sin(a), 0) * 1.4, star + Vector3(cos(a + 0.6), sin(a + 0.6), 0) * 0.55, Color(1.0, 0.85, 0.3), n)
			glow.tri(star, star + Vector3(cos(a), sin(a), 0) * 1.4, star + Vector3(cos(a - 0.6), sin(a - 0.6), 0) * 0.55, Color(1.0, 0.85, 0.3), n)


## One ring of wall from y0 to y1: an outer face, an inner face, and the doorway.
func _wall_band(mk: MeshKit, y0: float, y1: float, out_col: Color, in_col: Color, door: bool) -> void:
	for i in SEGS:
		var a0 := TAU * i / SEGS
		var a1 := TAU * (i + 1) / SEGS
		if door and _in_door((a0 + a1) * 0.5):
			continue
		var o0 := Vector3(cos(a0), 0, sin(a0))
		var o1 := Vector3(cos(a1), 0, sin(a1))
		var mid := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		var lo := Vector3.UP * y0
		var hi := Vector3.UP * y1
		mk.quad(o0 * OUTER + lo, o1 * OUTER + lo, o1 * OUTER + hi, o0 * OUTER + hi, out_col, mid)
		mk.quad(o0 * WALL + lo, o1 * WALL + lo, o1 * WALL + hi, o0 * WALL + hi, in_col, -mid)


## The doorway's sides and lintel, an arch outside and two open doors.
func _door(solid: MeshKit, deco: MeshKit) -> void:
	var edges: Array[float] = []
	for i in SEGS:
		var a0 := TAU * i / SEGS
		var a1 := TAU * (i + 1) / SEGS
		var inside := _in_door((a0 + a1) * 0.5)
		if inside:
			var o0 := Vector3(cos(a0), 0, sin(a0))
			var o1 := Vector3(cos(a1), 0, sin(a1))
			var y := Vector3.UP * DOOR_H
			solid.quad(o0 * WALL + y, o1 * WALL + y, o1 * OUTER + y, o0 * OUTER + y, STONE_2, Vector3.DOWN)
		var prev_in := _in_door(TAU * (i - 0.5) / SEGS)
		if inside != prev_in:
			edges.append(a0)
	for a in edges:
		var o := Vector3(cos(a), 0, sin(a))
		var t := Vector3(-sin(a), 0, cos(a))
		var n := t if wrapf(a - DOOR_ANGLE, -PI, PI) < 0.0 else -t
		solid.quad(o * WALL, o * OUTER, o * OUTER + Vector3.UP * DOOR_H, o * WALL + Vector3.UP * DOOR_H, STONE_2, n)
	# A carved arch round the outside of the door and the two doors, swung open.
	var out := Vector3(cos(DOOR_ANGLE), 0, sin(DOOR_ANGLE))
	var b := Basis(Vector3.UP, -DOOR_ANGLE + PI * 0.5)
	var tan := Vector3(-sin(DOOR_ANGLE), 0, cos(DOOR_ANGLE))
	for s: float in [-1.0, 1.0]:
		var post := deco.verts.size()
		deco.box(Transform3D(b, out * (OUTER + 0.12) + tan * s * (DOOR_W * 0.5 + 0.25) + Vector3.UP * DOOR_H * 0.5), Vector3(0.5, DOOR_H + 0.2, 0.3), STONE.lightened(0.12))
		deco.make_room(post)
		var door := deco.verts.size()
		var hinge := out * (OUTER + 0.05) + tan * s * (DOOR_W * 0.5 + 0.55)
		deco.box(Transform3D(b, hinge + tan * s * 0.6 + out * 0.1 + Vector3.UP * (DOOR_H - 0.4) * 0.5), Vector3(1.25, DOOR_H - 0.4, 0.12), Color(0.45, 0.3, 0.2))
		deco.make_room(door)
		deco.sphere(Transform3D(Basis.IDENTITY, hinge + tan * s * 1.0 + out * 0.2 + Vector3.UP * 1.3), 0.08, Color(1.0, 0.82, 0.35), 3, 6)
	deco.box(Transform3D(b, out * (OUTER + 0.12) + Vector3.UP * (DOOR_H + 0.25)), Vector3(DOOR_W + 1.0, 0.5, 0.3), STONE.lightened(0.12))
	deco.sphere(Transform3D(Basis.IDENTITY, out * (OUTER + 0.3) + Vector3.UP * (DOOR_H + 0.3)), 0.25, Color(1.0, 0.82, 0.35), 3, 8)


## A glowing window seen from both sides of the wall.
func _window(deco: MeshKit, glow: MeshKit, a: float, y: float, col: Color) -> void:
	var b := Basis(Vector3.UP, -a + PI * 0.5)
	var o := Vector3(cos(a), 0, sin(a))
	for side: float in [1.0, -1.0]:
		var r := OUTER + 0.04 if side > 0.0 else WALL - 0.04
		var p := o * r + Vector3.UP * y
		deco.box(Transform3D(b, p), Vector3(1.2, 1.9, 0.08), STONE_2.darkened(0.3))
		glow.box(Transform3D(b, p + o * side * 0.04), Vector3(0.95, 1.65, 0.04), col)
		glow.cylinder(Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3.UP * 0.82 - o * side * 0.02), 0.48, 0.48, 0.04, 8, col, true)


## Point on the inner wall at angle `a`, height `y`, `depth` metres out from it.
func _on_wall(a: float, y: float, depth := 0.0) -> Vector3:
	return Vector3(cos(a), 0, sin(a)) * (WALL - depth) + Vector3.UP * y


func _wall_basis(a: float) -> Basis:
	return Basis(Vector3.UP, -a + PI * 0.5)


## Stone flags on the ground floor and the wizard's rune circle in the middle.
func _floor_tiles(deco: MeshKit, glow: MeshKit) -> void:
	# Rings of flags from the rune circle out to the wall, each about 1.65 m wide.
	var rings := ceili((WALL - 3.2) / 1.65)
	var step := (WALL - 3.2) / rings
	for ring in rings:
		var r0 := 3.2 + ring * step
		var r1 := r0 + step - 0.05
		var n := 12 + ring * 6
		for k in n:
			var a0 := TAU * (k + 0.04) / n
			var a1 := TAU * (k + 0.96) / n
			var c := Color(0.6, 0.58, 0.64) if (k + ring) % 2 == 0 else Color(0.55, 0.53, 0.6)
			var y := Vector3.UP * 0.07
			deco.quad(Vector3(cos(a0), 0, sin(a0)) * r0 + y, Vector3(cos(a1), 0, sin(a1)) * r0 + y,
				Vector3(cos(a1), 0, sin(a1)) * r1 + y, Vector3(cos(a0), 0, sin(a0)) * r1 + y, c, Vector3.UP)
	deco.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), 3.1, 3.1, 0.04, 32, Color(0.35, 0.28, 0.55), true, 1, Color(0.32, 0.26, 0.5))
	for k in 2:
		var r := 2.7 - k * 0.9
		for i in 32:
			var a0 := TAU * i / 32.0
			var a1 := TAU * (i + 1) / 32.0
			var y := Vector3.UP * 0.1
			glow.quad(Vector3(cos(a0), 0, sin(a0)) * r + y, Vector3(cos(a1), 0, sin(a1)) * r + y,
				Vector3(cos(a1), 0, sin(a1)) * (r + 0.12) + y, Vector3(cos(a0), 0, sin(a0)) * (r + 0.12) + y, Color(0.75, 0.6, 1.0), Vector3.UP)
	# A five-pointed star drawn in the circle.
	for k in 5:
		var a := TAU * k / 5.0
		var b := TAU * (k + 2) / 5.0
		var p := Vector3(cos(a), 0, sin(a)) * 1.7 + Vector3.UP * 0.11
		var q := Vector3(cos(b), 0, sin(b)) * 1.7 + Vector3.UP * 0.11
		var side := (q - p).normalized().cross(Vector3.UP) * 0.05
		glow.quad(p - side, q - side, q + side, p + side, Color(1.0, 0.85, 0.45), Vector3.UP)


## Library: tall bookshelves round the ground floor and a few higher up.
func _library(deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	var books: Array[Color] = [Color(0.75, 0.3, 0.35), Color(0.3, 0.45, 0.8), Color(0.35, 0.65, 0.45), Color(0.85, 0.7, 0.35), Color(0.6, 0.4, 0.75)]
	for k in 18:
		var a := TAU * (k + 0.5) / 18.0
		if _in_door(a) or _in_door(a - 0.12) or _in_door(a + 0.12):
			continue
		var y0 := 0.1 if k % 2 == 0 else 3.6
		var b := _wall_basis(a)
		deco.box(Transform3D(b, _on_wall(a, y0 + 1.4, 0.14)), Vector3(1.8, 2.8, 0.26), Color(0.45, 0.3, 0.2))
		for row in 4:
			var x := -0.75
			while x < 0.72:
				var w := rng.randf_range(0.1, 0.18)
				var h := rng.randf_range(0.42, 0.58)
				var t := Vector3(-sin(a), 0, cos(a))
				deco.box(Transform3D(b, _on_wall(a, y0 + 0.2 + row * 0.68 + h * 0.5, 0.2) + t * (x + w * 0.5)), Vector3(w - 0.02, h, 0.22), books[rng.randi() % books.size()])
				x += w
	# Two hanging lanterns.
	for k in 3:
		var a := TAU * k / 3.0 + 0.9
		glow.sphere(Transform3D(Basis.IDENTITY, _on_wall(a, 5.6, 0.35)), 0.22, Color(1.0, 0.85, 0.5), 4, 8)
		deco.box(Transform3D(_wall_basis(a), _on_wall(a, 5.95, 0.17)), Vector3(0.08, 0.08, 0.34), Color(0.3, 0.3, 0.32))


## Potion Lab: shelves of glowing bottles.
func _potion_lab(deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	var cols: Array[Color] = [Color(0.5, 1.0, 0.6), Color(1.0, 0.5, 0.8), Color(0.5, 0.8, 1.0), Color(1.0, 0.85, 0.35)]
	for k in 16:
		var a := TAU * (k + 0.3) / 16.0
		var y := FLOOR_H + 1.2 + (k % 3) * 1.8
		var b := _wall_basis(a)
		var t := Vector3(-sin(a), 0, cos(a))
		deco.box(Transform3D(b, _on_wall(a, y, 0.13)), Vector3(1.6, 0.1, 0.26), Color(0.42, 0.3, 0.22))
		for j in 4:
			var p := _on_wall(a, y + 0.05, 0.14) + t * (-0.55 + j * 0.37)
			var c: Color = cols[rng.randi() % cols.size()]
			var h := rng.randf_range(0.18, 0.3)
			glow.sphere(Transform3D(Basis.IDENTITY, p + Vector3.UP * h), h * 0.6, c, 4, 8)
			deco.cylinder(Transform3D(Basis.IDENTITY, p + Vector3.UP * h * 1.5), 0.04, 0.035, 0.12, 6, Color(0.75, 0.55, 0.38))


## Crystal Cave: clusters of glowing crystals hugging the wall.
func _crystal_cave(deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	var cols: Array[Color] = [Color(0.6, 0.85, 1.0), Color(0.8, 0.6, 1.0), Color(0.55, 1.0, 0.9)]
	for k in 34:
		var a := rng.randf() * TAU
		var y := 2.0 * FLOOR_H + rng.randf_range(0.4, 6.6)
		var c: Color = cols[rng.randi() % cols.size()]
		for j in 3:
			var tilt := Basis(Vector3(-sin(a), 0, cos(a)), rng.randf_range(-0.5, 0.5)) * Basis(Vector3(cos(a), 0, sin(a)), rng.randf_range(-0.3, 0.3))
			var p := _on_wall(a + rng.randf_range(-0.04, 0.04), y + rng.randf_range(-0.2, 0.2), 0.1)
			glow.cylinder(Transform3D(tilt, p), 0.12, 0.0, rng.randf_range(0.35, 0.6), 5, c)
		deco.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.5, 1.0)), _on_wall(a, y - 0.1, 0.05)), 0.25, Color(0.4, 0.42, 0.6), 3, 6)


## Star Room / observatory: glowing stars and a moon on a night-blue wall.
func _star_room(deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator, band: int) -> void:
	var y0 := band * FLOOR_H if band < 5 else climb_top
	var y1 := y0 + (FLOOR_H if band < 5 else wall_top() - climb_top)
	for k in 100:
		var a := rng.randf() * TAU
		var y := rng.randf_range(y0 + 0.2, y1 - 0.2)
		var r := rng.randf_range(0.04, 0.11)
		glow.box(Transform3D(_wall_basis(a) * Basis(Vector3.BACK, PI * 0.25), _on_wall(a, y, 0.02)), Vector3(r, r, 0.02), Color(1.0, 0.95, 0.75))
	if band == 3:
		var a := 1.3
		glow.cylinder(Transform3D(_wall_basis(a) * Basis(Vector3.RIGHT, PI * 0.5), _on_wall(a, y0 + 4.0, 0.03)), 0.9, 0.9, 0.04, 16, Color(1.0, 0.95, 0.7), true)
		deco.cylinder(Transform3D(_wall_basis(a) * Basis(Vector3.RIGHT, PI * 0.5), _on_wall(a, y0 + 4.15, 0.05) + Vector3(-sin(a), 0, cos(a)) * 0.35), 0.75, 0.75, 0.04, 16, INNER[3], true)


## Clock Room: big brass gears and a clock face on the wall.
func _clock_room(deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator) -> void:
	var brass := Color(0.85, 0.68, 0.35)
	for k in 12:
		var a := TAU * k / 12.0 + 0.2
		var y := 4.0 * FLOOR_H + rng.randf_range(1.2, 5.8)
		var r := rng.randf_range(0.5, 1.1)
		var b := _wall_basis(a) * Basis(Vector3.RIGHT, PI * 0.5)
		var p := _on_wall(a, y, 0.06)
		deco.cylinder(Transform3D(b, p), r, r, 0.08, 14, brass.darkened(rng.randf() * 0.2), true)
		for t in 10:
			var ta := TAU * t / 10.0
			deco.box(Transform3D(_wall_basis(a) * Basis(Vector3.BACK, ta), p + _wall_basis(a) * Vector3(cos(ta) * r, sin(ta) * r, 0)), Vector3(r * 0.25, r * 0.25, 0.1), brass)
		deco.cylinder(Transform3D(b, p - Vector3(cos(a), 0, sin(a)) * 0.02), r * 0.25, r * 0.25, 0.1, 8, Color(0.5, 0.5, 0.55), true)
	var ca := 4.4
	var cb := _wall_basis(ca) * Basis(Vector3.RIGHT, PI * 0.5)
	glow.cylinder(Transform3D(cb, _on_wall(ca, 4.0 * FLOOR_H + 3.5, 0.04)), 1.3, 1.3, 0.04, 20, Color(1.0, 0.95, 0.8), true)
	for h in 12:
		var ha := TAU * h / 12.0
		deco.box(Transform3D(_wall_basis(ca), _on_wall(ca, 4.0 * FLOOR_H + 3.5, 0.08) + _wall_basis(ca) * Vector3(cos(ha) * 1.05, sin(ha) * 1.05, 0)), Vector3(0.1, 0.1, 0.04), Color(0.3, 0.25, 0.2))


## Inside of the roof: a night-blue cone sprinkled with glowing stars.
func _ceiling(deco: MeshKit, glow: MeshKit, rng: RandomNumberGenerator, y0: float) -> void:
	var h := 13.5
	var r0 := WALL + 0.2
	for i in 32:
		var a0 := TAU * i / 32.0
		var a1 := TAU * (i + 1) / 32.0
		var p0 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
		var p1 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
		var apex := Vector3(0, y0 + h, 0)
		var mid := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		deco.tri(p0, p1, apex, INNER[5], -mid + Vector3.DOWN * 0.5)
	for k in 90:
		var a := rng.randf() * TAU
		var t := rng.randf_range(0.05, 0.85)
		var p := Vector3(cos(a) * r0 * (1.0 - t), y0 + h * t - 0.05, sin(a) * r0 * (1.0 - t))
		glow.sphere(Transform3D(Basis.IDENTITY, p), rng.randf_range(0.05, 0.13), Color(1.0, 0.95, 0.75), 2, 4)
