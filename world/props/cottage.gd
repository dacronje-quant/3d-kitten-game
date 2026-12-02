@tool
class_name Cottage
extends Node3D
## Her home: a cream cottage with a coral roof, round window, flower boxes and
## a chimney. The front door faces local +Z and swings open as she comes near.
##
## Inside it's cosy: her bed (nap to switch day and night), a crackling
## fireplace with a cushion in front, a rug, a bookshelf, a cat tree to climb,
## a window seat, food and water bowls, a wardrobe and the magic mirror (tap it
## to try another coat). The roof is still the sloped puzzle outside.

@export var size := Vector3(7.0, 3.2, 6.0):
	set(v):
		size = v
		_rebuild()
@export var wall_color := Color(0.98, 0.93, 0.82):
	set(v):
		wall_color = v
		_rebuild()
@export var roof_color := Color(0.9, 0.45, 0.42):
	set(v):
		roof_color = v
		_rebuild()
@export var wallpaper := Color(1.0, 0.86, 0.84)
@export var panel_color := Color(0.78, 0.6, 0.44)
@export var floor_color := Color(0.82, 0.62, 0.42)

const T := 0.22
const DOOR_W := 1.3
const DOOR_H := 2.15

var _door: Node3D
var _door_open := false
var _fire_light: OmniLight3D
var _flames: Node3D
var _t := 0.0


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children(true):
		if c.has_meta("_built"):
			remove_child(c)
			c.queue_free()
	var mk := MeshKit.new()
	var glow := MeshKit.new()
	glow.jitter = 0.0
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.set_meta("_built", true)
	var props := StaticBody3D.new()
	props.collision_layer = Layers.PLATFORM
	props.collision_mask = 0
	props.set_meta("_built", true)
	_exterior(mk, glow, body)
	_interior(mk, props)
	var mi := mk.make_instance(self, "Mesh")
	mi.set_meta("_built", true)
	var gm := glow.commit()
	if gm.get_surface_count() > 0:
		var gmat := StandardMaterial3D.new()
		gmat.vertex_color_use_as_albedo = true
		gmat.vertex_color_is_srgb = true
		gmat.disable_receive_shadows = true  # shaded so EMISSION counts (unshaded ignores it -> no bloom)
		gmat.emission_enabled = true
		gmat.emission = Color(1.0, 0.78, 0.45)
		gmat.emission_energy_multiplier = 1.2
		gm.surface_set_material(0, gmat)
		var gi := MeshInstance3D.new()
		gi.name = "WindowGlow"
		gi.mesh = gm
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.set_meta("_built", true)
		gi.add_to_group("night_lights")
		add_child(gi)
	add_child(body)
	add_child(props)
	_build_door()
	_build_fire()
	_build_activities()
	_build_zones()


func _box_shape(body: StaticBody3D, size_v: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size_v
	cs.shape = bs
	cs.position = pos
	body.add_child(cs)


# ---------------------------------------------------------------------------
# Outside
# ---------------------------------------------------------------------------

func _exterior(mk: MeshKit, glow: MeshKit, body: StaticBody3D) -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	var timber := Color(0.6, 0.42, 0.3)
	var stone := Color(0.7, 0.68, 0.66)
	var glass := Color(0.62, 0.84, 0.95)
	var frame := Color(1.0, 1.0, 0.98)
	var y0 := 0.5
	var yc := y0 + h * 0.5
	# Stone footing (its top is the floor inside).
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), Vector3(w + 0.3, 0.5, d + 0.3), stone)
	_box_shape(body, Vector3(w + 0.3, 0.5, d + 0.3), Vector3(0, 0.25, 0))
	# Walls (the front one has a doorway).
	var walls := [
		[Vector3(0, yc, -d * 0.5 + T * 0.5), Vector3(w, h, T)],
		[Vector3(-w * 0.5 + T * 0.5, yc, 0), Vector3(T, h, d)],
		[Vector3(w * 0.5 - T * 0.5, yc, 0), Vector3(T, h, d)],
		[Vector3(-(w + DOOR_W) * 0.25, yc, d * 0.5 - T * 0.5), Vector3((w - DOOR_W) * 0.5, h, T)],
		[Vector3((w + DOOR_W) * 0.25, yc, d * 0.5 - T * 0.5), Vector3((w - DOOR_W) * 0.5, h, T)],
		[Vector3(0, y0 + (DOOR_H + h) * 0.5, d * 0.5 - T * 0.5), Vector3(DOOR_W, h - DOOR_H, T)],
	]
	for wl in walls:
		mk.box(Transform3D(Basis.IDENTITY, wl[0]), wl[1], wall_color)
		_box_shape(body, wl[1], wl[0])
	# Corner beams.
	for sx: float in [-1, 1]:
		for sz: float in [-1, 1]:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(sx * w * 0.5, yc, sz * d * 0.5)), Vector3(0.28, h, 0.28), timber)
	# Door frame.
	var fz := d * 0.5 + 0.02
	for sx: float in [-1.0, 1.0]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(sx * (DOOR_W * 0.5 + 0.06), y0 + DOOR_H * 0.5, fz)), Vector3(0.14, DOOR_H + 0.1, 0.1), timber.darkened(0.1))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y0 + DOOR_H + 0.06, fz)), Vector3(DOOR_W + 0.26, 0.14, 0.1), timber.darkened(0.1))
	# Gable ends and roof.
	var roof_y := y0 + h
	mk.prism(Transform3D(Basis.IDENTITY, Vector3(0, roof_y, 0)), Vector3(w, 2.4, d), wall_color, wall_color)
	var over := 0.55
	var ridge := Vector3(0, roof_y + 2.4, 0)
	for side: float in [-1.0, 1.0]:
		var eave := Vector3(side * (w * 0.5 + over), roof_y - over * 2.4 / (w * 0.5), 0)
		var run := eave - ridge
		var b := Basis(Vector3(0, 0, 1), atan2(run.y * side, run.x * side))
		var xf := Transform3D(b, (ridge + eave) * 0.5 + b.y * 0.11)
		mk.box(xf, Vector3(run.length() + 0.1, 0.22, d + over * 2.0), roof_color.darkened(0.15), roof_color)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, roof_y + 2.42, 0)), Vector3(0.35, 0.25, d + over * 2.0 + 0.04), roof_color.darkened(0.25))
	var rcs := CollisionShape3D.new()
	var roof := ConvexPolygonShape3D.new()
	roof.points = PackedVector3Array([
		Vector3(-w * 0.5 - over, roof_y, -d * 0.5 - over), Vector3(w * 0.5 + over, roof_y, -d * 0.5 - over),
		Vector3(-w * 0.5 - over, roof_y, d * 0.5 + over), Vector3(w * 0.5 + over, roof_y, d * 0.5 + over),
		Vector3(0, roof_y + 2.5, -d * 0.5 - over), Vector3(0, roof_y + 2.5, d * 0.5 + over)])
	rcs.shape = roof
	body.add_child(rcs)
	# Chimney, lined up with the fireplace inside.
	var cx := w * 0.2
	mk.box(Transform3D(Basis.IDENTITY, Vector3(cx, roof_y + 2.0, -d * 0.5 + 0.55)), Vector3(0.8, 2.2, 0.8), stone)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(cx, roof_y + 3.15, -d * 0.5 + 0.55)), Vector3(1.0, 0.2, 1.0), stone.darkened(0.15))
	# Round window above the door.
	mk.cylinder(Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, roof_y + 0.9, fz)), 0.55, 0.55, 0.1, 16, frame)
	mk.cylinder(Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, roof_y + 0.9, fz + 0.03)), 0.42, 0.42, 0.1, 16, glass)
	glow.cylinder(Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, roof_y + 0.9, fz + 0.05)), 0.42, 0.42, 0.1, 16, Color(1.0, 0.85, 0.55))
	# Front step.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, fz + 0.6)), Vector3(2.0, 0.4, 1.0), stone.lightened(0.1))
	_box_shape(body, Vector3(2.0, 0.4, 1.0), Vector3(0, 0.2, fz + 0.6))
	# Windows (both faces) with flower boxes outside.
	var wins: Array = [
		[Vector3(-w * 0.3, 2.2, d * 0.5), Basis.IDENTITY],
		[Vector3(w * 0.3, 2.2, d * 0.5), Basis.IDENTITY],
		[Vector3(w * 0.5, 2.2, 0), Basis(Vector3.UP, PI * 0.5)],
		[Vector3(-w * 0.5, 2.2, 0), Basis(Vector3.UP, -PI * 0.5)],
	]
	var flowers := [Color(1.0, 0.5, 0.65), Color(1.0, 0.85, 0.3), Color(0.75, 0.55, 1.0)]
	for wi in wins:
		var p: Vector3 = wi[0]
		var b: Basis = wi[1]
		for face: float in [0.02, -T - 0.02]:
			var fp := p + b * Vector3(0, 0, face)
			var outward := 1.0 if face > 0.0 else -1.0
			mk.box(Transform3D(b, fp), Vector3(1.3, 1.1, 0.1), frame)
			mk.box(Transform3D(b, fp + b * Vector3(0, 0, 0.03 * outward)), Vector3(1.05, 0.85, 0.08), glass)
			mk.box(Transform3D(b, fp + b * Vector3(0, 0, 0.07 * outward)), Vector3(0.08, 0.85, 0.04), frame)
		glow.box(Transform3D(b, p + b * Vector3(0, 0, 0.08)), Vector3(1.0, 0.8, 0.02), Color(1.0, 0.82, 0.5))
		mk.box(Transform3D(b, p + b * Vector3(0, -0.75, 0.22)), Vector3(1.4, 0.3, 0.35), timber)
		for k in 5:
			var fp := p + b * Vector3(-0.55 + k * 0.275, -0.52, 0.24)
			mk.sphere(Transform3D(Basis.IDENTITY, fp), 0.13, flowers[k % 3], 3, 6, 0.1, k)
	# Ceiling (keeps the camera inside the room).
	var iw := w - 2.0 * T
	var idp := d - 2.0 * T
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y0 + h - 0.066, 0)), Vector3(iw, 0.12, idp), Color(1.0, 0.97, 0.9))
	_box_shape(body, Vector3(iw, 0.12, idp), Vector3(0, y0 + h - 0.06, 0))
	for k in 3:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(-iw * 0.33 + iw * 0.33 * k, y0 + h - 0.2, 0)), Vector3(0.18, 0.18, idp), timber.lightened(0.15))


# ---------------------------------------------------------------------------
# Inside
# ---------------------------------------------------------------------------

func _interior(mk: MeshKit, props: StaticBody3D) -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	var y0 := 0.5
	var ix := w * 0.5 - T
	var iz := d * 0.5 - T
	# Plank floor.
	var planks := 10
	for k in planks:
		var x := -ix + 2.0 * ix * (k + 0.5) / planks
		var c := floor_color if k % 2 == 0 else floor_color.darkened(0.07)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(x, y0 + 0.01, 0)), Vector3(2.0 * ix / planks - 0.02, 0.02, 2.0 * iz), c)
	# Wallpaper above a wooden panel, on every inside face.
	var panel_h := 0.9
	var faces := [
		[Vector3(0, 0, -iz), Vector3.BACK, 2.0 * ix],
		[Vector3(-ix, 0, 0), Vector3.RIGHT, 2.0 * iz],
		[Vector3(ix, 0, 0), Vector3.LEFT, 2.0 * iz],
	]
	for f in faces:
		var c: Vector3 = f[0]
		var n: Vector3 = f[1]
		var length: float = f[2]
		var b := Basis.looking_at(-n, Vector3.UP)
		mk.box(Transform3D(b, c + n * 0.012 + Vector3(0, y0 + panel_h + (h - panel_h) * 0.5, 0)), Vector3(length, h - panel_h, 0.02), wallpaper)
		mk.box(Transform3D(b, c + n * 0.02 + Vector3(0, y0 + panel_h * 0.5, 0)), Vector3(length, panel_h, 0.035), panel_color)
		mk.box(Transform3D(b, c + n * 0.04 + Vector3(0, y0 + panel_h, 0)), Vector3(length, 0.07, 0.06), panel_color.lightened(0.15))
	for sx: float in [-1.0, 1.0]:
		var seg := (w - DOOR_W) * 0.5 - T
		var cx := sx * (DOOR_W * 0.5 + seg * 0.5)
		var b := Basis.looking_at(Vector3.BACK, Vector3.UP)
		mk.box(Transform3D(b, Vector3(cx, y0 + panel_h + (h - panel_h) * 0.5, iz - 0.012)), Vector3(seg, h - panel_h, 0.02), wallpaper)
		mk.box(Transform3D(b, Vector3(cx, y0 + panel_h * 0.5, iz - 0.02)), Vector3(seg, panel_h, 0.035), panel_color)
	# Wallpaper dots.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 40:
		var side := k % 3
		var u := rng.randf_range(-0.92, 0.92)
		var v := rng.randf_range(y0 + panel_h + 0.25, y0 + h - 0.35)
		var dot := Color(1.0, 0.7, 0.74) if k % 2 == 0 else Color(1.0, 0.95, 0.75)
		var p: Vector3
		match side:
			0: p = Vector3(u * ix, v, -iz + 0.03)
			1: p = Vector3(-ix + 0.03, v, u * iz)
			_: p = Vector3(ix - 0.03, v, u * iz)
		mk.sphere(Transform3D(Basis.IDENTITY, p), 0.045, dot, 3, 6, 0.0, 0.0, 1.0)

	# Fireplace on the back wall (under the chimney).
	var fx := w * 0.2
	var stone := Color(0.72, 0.66, 0.62)
	var hearth_z := -iz + 0.3
	# A hollow hearth: two stone pillars and a lintel round a sooty firebox.
	for sx: float in [-1.0, 1.0]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(fx + sx * 0.75, y0 + 0.8, hearth_z)), Vector3(0.4, 1.6, 0.6), stone)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(fx, y0 + 1.3, hearth_z)), Vector3(1.1, 0.6, 0.6), stone)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(fx, y0 + 0.5, hearth_z - 0.25)), Vector3(1.1, 1.0, 0.1), Color(0.16, 0.12, 0.12))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(fx, y0 + 0.02, hearth_z)), Vector3(1.1, 0.04, 0.6), Color(0.22, 0.18, 0.17))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(fx, y0 + 1.62, hearth_z + 0.06)), Vector3(2.2, 0.14, 0.78), panel_color.darkened(0.1))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(fx, y0 + (h + 1.69) * 0.5, -iz + 0.2)), Vector3(1.3, h - 1.69, 0.4), stone.lightened(0.05))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(fx, y0 + 0.04, hearth_z + 0.55)), Vector3(2.0, 0.08, 0.5), stone.darkened(0.1))
	for k in 3:
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(fx - 0.6 + k * 0.6, y0 + 1.82, hearth_z)), 0.12, [Color(1.0, 0.6, 0.6), Color(0.6, 0.85, 1.0), Color(1.0, 0.9, 0.5)][k], 3, 8, 0.0, 0.0, 1.5)
	_box_shape(props, Vector3(1.9, 1.6, 0.6), Vector3(fx, y0 + 0.8, hearth_z))
	# Rug and the cushion in front of the fire.
	var rug_c := Vector3(0.4, y0 + 0.025, -0.4)
	mk.cylinder(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.78)), rug_c), 1.75, 1.75, 0.02, 24, Color(0.62, 0.78, 0.95), true, 1, Color(0.62, 0.78, 0.95))
	mk.cylinder(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.78)), rug_c + Vector3(0, 0.005, 0)), 1.25, 1.25, 0.02, 24, Color(0.98, 0.88, 0.62), true, 1, Color(0.98, 0.88, 0.62))
	mk.cylinder(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.78)), rug_c + Vector3(0, 0.01, 0)), 0.7, 0.7, 0.02, 24, Color(1.0, 0.7, 0.75), true, 1, Color(1.0, 0.7, 0.75))
	var cushion := Vector3(fx, y0, hearth_z + 1.15)
	mk.cylinder(Transform3D(Basis.IDENTITY, cushion), 0.62, 0.66, 0.16, 16, Color(0.72, 0.45, 0.6), true, 1, Color(0.86, 0.58, 0.74))
	mk.cylinder(Transform3D(Basis.IDENTITY, cushion + Vector3(0, 0.16, 0)), 0.66, 0.6, 0.12, 16, Color(0.86, 0.58, 0.74), false)
	# Toys on the rug: a yarn ball and a toy mouse.
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(-0.6, y0 + 0.17, 0.3)), 0.16, Color(0.55, 0.75, 1.0), 5, 8, 0.05, 2.0)
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.6, 0.5, 1.0)), Vector3(0.9, y0 + 0.08, 0.6)), 0.14, Color(0.7, 0.7, 0.75), 4, 8)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0.9, y0 + 0.14, 0.7)), 0.035, Color(1.0, 0.7, 0.75), 3, 6)

	# Bookshelf beside the fireplace.
	var bx := -0.55
	var shelf := panel_color.darkened(0.05)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(bx, y0 + 1.05, -iz + 0.2)), Vector3(1.45, 2.1, 0.4), shelf)
	var book_cols := [Color(0.9, 0.4, 0.4), Color(0.4, 0.6, 0.9), Color(0.95, 0.8, 0.35), Color(0.5, 0.8, 0.5), Color(0.75, 0.55, 0.95)]
	for row in 4:
		var y := y0 + 0.2 + row * 0.5
		mk.box(Transform3D(Basis.IDENTITY, Vector3(bx, y - 0.06, -iz + 0.42)), Vector3(1.4, 0.04, 0.06), shelf.lightened(0.1))
		var x := bx - 0.62
		var k := row * 3
		while x < bx + 0.6:
			var bw := rng.randf_range(0.08, 0.14)
			var bh := rng.randf_range(0.28, 0.4)
			mk.box(Transform3D(Basis.IDENTITY, Vector3(x + bw * 0.5, y + bh * 0.5 - 0.04, -iz + 0.38)), Vector3(bw - 0.01, bh, 0.06), book_cols[k % book_cols.size()])
			x += bw
			k += 1
	_box_shape(props, Vector3(1.45, 2.1, 0.4), Vector3(bx, y0 + 1.05, -iz + 0.2))

	# Window seat under the right window.
	var ws := Vector3(ix - 0.35, y0 + 0.375, 0)
	mk.box(Transform3D(Basis.IDENTITY, ws), Vector3(0.7, 0.75, 1.7), panel_color)
	mk.box(Transform3D(Basis.IDENTITY, ws + Vector3(0, 0.43, 0)), Vector3(0.68, 0.12, 1.62), Color(0.55, 0.72, 0.95))
	for k in 2:
		mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(0.5, 1.0, 1.0)), ws + Vector3(0.2, 0.68, -0.55 + k * 1.1)), 0.24, [Color(1.0, 0.8, 0.5), Color(1.0, 0.65, 0.72)][k], 4, 8)
	_box_shape(props, Vector3(0.7, 0.87, 1.7), ws + Vector3(0, 0.06, 0))

	# Cat tree in the front-right corner.
	var sisal := Color(0.85, 0.75, 0.55)
	var fluff := Color(0.62, 0.75, 0.95)
	var tiers := [Vector3(ix - 0.75, y0 + 0.6, iz - 0.75), Vector3(ix - 1.35, y0 + 1.25, iz - 1.05), Vector3(ix - 0.72, y0 + 1.9, iz - 1.25)]
	mk.box(Transform3D(Basis.IDENTITY, Vector3(ix - 0.95, y0 + 0.05, iz - 0.95)), Vector3(1.5, 0.1, 1.3), fluff.darkened(0.1))
	for k in tiers.size():
		var tp: Vector3 = tiers[k]
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(tp.x, y0, tp.z)), 0.11, 0.11, tp.y - y0 - 0.08, 8, sisal, false, 4)
		var r := 0.5 if k < 2 else 0.58
		mk.cylinder(Transform3D(Basis.IDENTITY, tp + Vector3(0, -0.14, 0)), r, r, 0.14, 14, fluff.darkened(0.15), true, 1, fluff)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = 0.16
		cs.shape = cyl
		cs.position = tp + Vector3(0, -0.08, 0)
		props.add_child(cs)
	var top: Vector3 = tiers[2]
	mk.cylinder(Transform3D(Basis.IDENTITY, top), 0.56, 0.6, 0.12, 14, fluff, false)
	mk.sphere(Transform3D(Basis.IDENTITY, tiers[0] + Vector3(0.35, -0.35, 0.0)), 0.1, Color(1.0, 0.5, 0.6), 3, 6)

	# Food and water bowls by the left wall.
	for k in 2:
		var bp := Vector3(-ix + 0.45, y0, iz - 0.45 - k * 0.55)
		var bc: Color = [Color(1.0, 0.55, 0.6), Color(0.5, 0.7, 1.0)][k]
		mk.cylinder(Transform3D(Basis.IDENTITY, bp), 0.22, 0.28, 0.16, 14, bc, true, 1, bc.lightened(0.2))
		var inside := Color(0.85, 0.55, 0.3) if k == 0 else Color(0.55, 0.8, 1.0)
		mk.cylinder(Transform3D(Basis.IDENTITY, bp + Vector3(0, 0.1, 0)), 0.2, 0.2, 0.065, 12, inside, false, 1, inside)
		mk.cylinder(Transform3D(Basis.IDENTITY, bp + Vector3(0, 0.165, 0)), 0.2, 0.2, 0.001, 12, inside, true, 1, inside)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(-ix + 0.45, y0 + 0.022, iz - 0.85)), Vector3(0.75, 0.02, 1.35), Color(0.95, 0.85, 0.55))

	# Wardrobe (outfits come later) between the mirror and the bowls.
	var wd := Vector3(-ix + 0.32, y0 + 1.1, 0.95)
	mk.box(Transform3D(Basis.IDENTITY, wd), Vector3(0.62, 2.2, 0.95), Color(0.85, 0.6, 0.75))
	mk.box(Transform3D(Basis.IDENTITY, wd + Vector3(0.32, 0.0, 0)), Vector3(0.02, 1.9, 0.02), Color(0.6, 0.4, 0.5))
	for sz: float in [-1.0, 1.0]:
		mk.sphere(Transform3D(Basis.IDENTITY, wd + Vector3(0.34, 0.0, sz * 0.08)), 0.04, Color(1.0, 0.85, 0.4), 3, 6)
	mk.box(Transform3D(Basis.IDENTITY, wd + Vector3(0.0, 1.13, 0)), Vector3(0.7, 0.08, 1.02), Color(0.75, 0.5, 0.65))
	_box_shape(props, Vector3(0.62, 2.2, 0.95), wd)

	# Pictures on the walls.
	var pics := [[Vector3(ix - 0.03, y0 + 2.1, -1.8), Basis(Vector3.UP, -PI * 0.5), Color(0.6, 0.85, 0.6)],
		[Vector3(-0.55, y0 + 2.6, -iz + 0.03), Basis.IDENTITY, Color(0.7, 0.8, 1.0)],
		[Vector3(-ix + 0.03, y0 + 2.2, -0.2 - 1.3), Basis(Vector3.UP, PI * 0.5), Color(1.0, 0.8, 0.6)]]
	for pc in pics:
		mk.box(Transform3D(pc[1], pc[0]), Vector3(0.8, 0.6, 0.05), Color(0.95, 0.8, 0.45))
		mk.box(Transform3D(pc[1], pc[0] + (pc[1] as Basis) * Vector3(0, 0, 0.03)), Vector3(0.62, 0.44, 0.02), pc[2])
		mk.sphere(Transform3D(pc[1], pc[0] + (pc[1] as Basis) * Vector3(0, -0.02, 0.05)), 0.11, Color(1.0, 0.7, 0.4), 3, 8, 0.0, 0.0, 0.8)
	# A potted plant by the door.
	var pot := Vector3(DOOR_W * 0.5 + 0.5, y0, iz - 0.4)
	mk.cylinder(Transform3D(Basis.IDENTITY, pot), 0.2, 0.26, 0.4, 10, Color(0.85, 0.5, 0.35))
	for k in 3:
		mk.sphere(Transform3D(Basis.IDENTITY, pot + Vector3(0.1 * (k - 1), 0.62 + 0.08 * k, 0.05 * k)), 0.22, Color(0.4, 0.68, 0.35), 4, 8, 0.15, k)
	# Ceiling lamp.
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0 + h - 0.55, 0)), 0.32, 0.12, 0.3, 12, Color(1.0, 0.9, 0.6))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0 + h - 0.25, 0)), 0.02, 0.02, 0.2, 4, Color(0.4, 0.4, 0.4), false)


func _build_door() -> void:
	var d := size.z
	_door = Node3D.new()
	_door.name = "Door"
	_door.set_meta("_built", true)
	_door.position = Vector3(-DOOR_W * 0.5, 0.5, d * 0.5 - T * 0.5)
	add_child(_door, false, Node.INTERNAL_MODE_BACK)
	var mk := MeshKit.new()
	var timber := Color(0.6, 0.42, 0.3).lightened(0.1)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(DOOR_W * 0.5, DOOR_H * 0.5, 0)), Vector3(DOOR_W - 0.04, DOOR_H - 0.02, 0.08), timber)
	for k in 3:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(DOOR_W * 0.5, 0.35 + k * 0.7, 0.05)), Vector3(DOOR_W - 0.2, 0.08, 0.03), timber.darkened(0.15))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(DOOR_W * 0.5, 0.28, 0.06)), Vector3(0.45, 0.4, 0.03), timber.darkened(0.25))
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(DOOR_W - 0.16, 1.05, 0.08)), 0.07, Color(1.0, 0.82, 0.3), 3, 6)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_door.add_child(mi)


func _build_fire() -> void:
	var fx := size.x * 0.2
	var iz := size.z * 0.5 - T
	var p := Vector3(fx, 0.5, -iz + 0.3)
	_flames = Node3D.new()
	_flames.position = p
	_flames.set_meta("_built", true)
	add_child(_flames, false, Node.INTERNAL_MODE_BACK)
	var fm := MeshKit.new()
	fm.jitter = 0.0
	var cols := [Color(1.0, 0.45, 0.15), Color(1.0, 0.7, 0.2), Color(1.0, 0.9, 0.5)]
	for k in 3:
		fm.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), 0.26 - k * 0.07, 0.0, 0.65 - k * 0.14, 8, cols[k], false)
	fm.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.35, 0.05, 0.05)), 0.07, 0.07, 0.7, 6, Color(0.45, 0.3, 0.2))
	var mesh := fm.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_set_material(0, mat)
	for k in 2:
		var f := MeshInstance3D.new()
		f.mesh = mesh
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.position = Vector3(-0.15 + k * 0.3, 0, 0)
		_flames.add_child(f)
	_fire_light = OmniLight3D.new()
	_fire_light.distance_fade_enabled = true  # (mobile: max 8 omni lights per mesh)
	_fire_light.distance_fade_begin = 30.0
	_fire_light.distance_fade_length = 8.0
	_fire_light.light_color = Color(1.0, 0.6, 0.3)
	_fire_light.light_energy = 1.3
	_fire_light.omni_range = 5.5
	_fire_light.position = p + Vector3(0, 0.6, 0.5)
	_fire_light.set_meta("_built", true)
	add_child(_fire_light, false, Node.INTERNAL_MODE_BACK)
	var lamp := OmniLight3D.new()
	# Mobile renders at most 8 omni lights per mesh: fade small lights out
	# with distance so only nearby ones count against the big terrain/sea meshes.
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 24.0
	lamp.distance_fade_length = 6.0
	lamp.light_color = Color(1.0, 0.86, 0.65)
	lamp.light_energy = 0.9
	lamp.omni_range = 6.5
	lamp.position = Vector3(0, 0.5 + size.y - 0.75, 0)
	lamp.set_meta("_built", true)
	add_child(lamp, false, Node.INTERNAL_MODE_BACK)


func _build_activities() -> void:
	var ix := size.x * 0.5 - T
	var iz := size.z * 0.5 - T
	var y0 := 0.5
	# Her bed in the back-left corner, pillow against the back wall.
	var bed := Bed.new()
	bed.name = "Bed"
	bed.position = Vector3(-ix + 0.82, y0 + 0.55, -iz + 0.98)
	bed.rotation.y = PI
	bed.hop_dir = Vector3(-1, 0, 0)
	bed.set_meta("_built", true)
	add_child(bed, false, Node.INTERNAL_MODE_BACK)
	var mirror := MagicMirror.new()
	mirror.name = "Mirror"
	mirror.position = Vector3(-ix + 0.25, y0, 0.0)
	mirror.rotation.y = PI * 0.5
	mirror.set_meta("_built", true)
	add_child(mirror, false, Node.INTERNAL_MODE_BACK)
	var wardrobe := WardrobeSpot.new()
	wardrobe.name = "Wardrobe"
	wardrobe.position = Vector3(-ix + 0.95, y0, 0.95)
	wardrobe.rotation.y = -PI * 0.5
	wardrobe.set_meta("_built", true)
	add_child(wardrobe, false, Node.INTERNAL_MODE_BACK)
	var window_seat := Seat.new()
	window_seat.name = "WindowSeat"
	window_seat.pose = Seat.Pose.SIT
	window_seat.position = Vector3(ix - 0.35, y0 + 0.87, 0)
	window_seat.rotation.y = PI * 0.5
	window_seat.hop_dir = Vector3(0, 0, -1)
	window_seat.zone_radius = 1.0
	window_seat.prompt_height = 1.4
	window_seat.set_meta("_built", true)
	add_child(window_seat, false, Node.INTERNAL_MODE_BACK)
	var perch := Seat.new()
	perch.name = "CatTreeTop"
	perch.pose = Seat.Pose.LOAF
	perch.purr = true
	perch.position = Vector3(ix - 0.72, y0 + 1.9, iz - 1.25)
	perch.rotation.y = -PI * 0.75
	perch.zone_radius = 0.65
	perch.zone_height = 1.0
	perch.prompt_height = 1.1
	perch.set_meta("_built", true)
	add_child(perch, false, Node.INTERNAL_MODE_BACK)
	var bowl := Seat.new()
	bowl.name = "FoodBowl"
	bowl.icon = Interactable.Icon.EAT
	bowl.active_icon = Interactable.Icon.EAT
	bowl.pose = Seat.Pose.LOAF
	bowl.purr = true
	bowl.position = Vector3(-ix + 1.05, y0, iz - 0.85)
	bowl.rotation.y = -PI * 0.5
	bowl.hop_dir = Vector3(0, 0, -1)
	bowl.zone_radius = 0.9
	bowl.prompt_height = 1.3
	bowl.set_meta("_built", true)
	add_child(bowl, false, Node.INTERNAL_MODE_BACK)
	# Badge wall on the front-left interior wall above the food bowls.
	var bw := BadgeWall.new()
	bw.name = "BadgeWall"
	bw.position = Vector3(-ix + 0.05, y0 + 1.95, iz - 0.85)
	bw.rotation.y = PI * 0.5
	bw.set_meta("_built", true)
	add_child(bw, false, Node.INTERNAL_MODE_BACK)


func _build_zones() -> void:
	if Engine.is_editor_hint():
		return
	var d := size.z
	var door_zone := Area3D.new()
	door_zone.collision_layer = 0
	door_zone.collision_mask = Layers.PLAYER
	door_zone.monitorable = false
	door_zone.set_meta("_built", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.0, 2.5, 4.5)
	cs.shape = bs
	cs.position = Vector3(0, 1.5, d * 0.5)
	door_zone.add_child(cs)
	add_child(door_zone, false, Node.INTERNAL_MODE_BACK)
	door_zone.body_entered.connect(func(b: Node) -> void:
		if b is KittenPlayer:
			_set_door(true))
	door_zone.body_exited.connect(func(b: Node) -> void:
		if b is KittenPlayer:
			_set_door(false))
	# Inside the room the camera tucks in close.
	var room := Area3D.new()
	room.collision_layer = 0
	room.collision_mask = Layers.PLAYER
	room.monitorable = false
	room.set_meta("_built", true)
	var rs := CollisionShape3D.new()
	var rb := BoxShape3D.new()
	rb.size = Vector3(size.x - 2.0 * T - 0.1, size.y - 0.2, size.z - 2.0 * T - 0.1)
	rs.shape = rb
	rs.position = Vector3(0, 0.5 + size.y * 0.5, 0)
	room.add_child(rs)
	add_child(room, false, Node.INTERNAL_MODE_BACK)
	room.body_entered.connect(func(b: Node) -> void:
		if b is KittenPlayer and (b as KittenPlayer).camera:
			(b as KittenPlayer).camera.indoor += 1)
	room.body_exited.connect(func(b: Node) -> void:
		if b is KittenPlayer and (b as KittenPlayer).camera:
			(b as KittenPlayer).camera.indoor = maxi(0, (b as KittenPlayer).camera.indoor - 1))


func _set_door(open: bool) -> void:
	if open == _door_open or _door == null:
		return
	_door_open = open
	var tw := create_tween()
	tw.tween_property(_door, "rotation:y", 1.65 if open else 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("click", _door.global_position, 0.7)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _flames == null:
		return
	_t += delta
	for i in _flames.get_child_count():
		var f := _flames.get_child(i) as Node3D
		f.scale = Vector3(1.0, 1.0 + 0.2 * sin(_t * (10.0 + i * 3.0) + i) + 0.08 * sin(_t * 25.0 + i), 1.0)
	_fire_light.light_energy = 1.3 + 0.11 * sin(_t * 2.7) + 0.06 * sin(_t * 5.1)
