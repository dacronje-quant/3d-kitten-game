@tool
class_name CatSchool
extends Node3D
## Whisker Isles Cat School on Home Meadow: a warm red-and-cream storybook
## schoolhouse with a rooftop golden bell tower, "CAT SCHOOL" signboard,
## hopscotch front yard, swinging front door, green chalkboard, student desks,
## classroom friends, a School Star Trophy Board, and Miss Whiskers (TeacherNpc)
## who warps you to the Sky Schoolyard for school mini-games!

@export var size := Vector3(8.4, 3.5, 7.2):
	set(v):
		size = v
		_rebuild()
@export var wall_color := Color(0.84, 0.34, 0.32):
	set(v):
		wall_color = v
		_rebuild()
@export var roof_color := Color(0.30, 0.40, 0.56):
	set(v):
		roof_color = v
		_rebuild()
@export var interior_wall := Color(0.88, 0.96, 0.88)
@export var panel_color := Color(0.96, 0.92, 0.82)
@export var floor_color := Color(0.82, 0.64, 0.44)

const T := 0.22
const DOOR_W := 1.6
const DOOR_H := 2.25

var teacher: TeacherNpc
var _door: Node3D
var _door_open := false
var _bell_pivot: Node3D
var _bell_t := 0.0
var _star_board: Node3D
var _player_inside := false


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
		gmat.disable_receive_shadows = true
		gmat.emission_enabled = true
		gmat.emission = Color(1.0, 0.82, 0.48)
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
	_build_bell_tower()
	_build_sign_and_lights()
	_build_star_board()
	_build_classroom_life()
	_build_zones()


func _box_shape(body: StaticBody3D, size_v: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size_v
	cs.shape = bs
	cs.position = pos
	body.add_child(cs)


# ---------------------------------------------------------------------------
# Exterior
# ---------------------------------------------------------------------------

func _exterior(mk: MeshKit, glow: MeshKit, body: StaticBody3D) -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	var trim := Color(0.98, 0.95, 0.88)
	var timber := Color(0.56, 0.38, 0.26)
	var stone := Color(0.72, 0.70, 0.68)
	var glass := Color(0.64, 0.86, 0.96)
	var y0 := 0.5
	var yc := y0 + h * 0.5

	# Stone footing (top = y0 = interior floor).
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), Vector3(w + 0.35, 0.5, d + 0.35), stone)
	_box_shape(body, Vector3(w + 0.35, 0.5, d + 0.35), Vector3(0, 0.25, 0))

	# Walls with front doorway on +Z.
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

	# Cream corner pilasters & door frame.
	for sx: float in [-1, 1]:
		for sz: float in [-1, 1]:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(sx * w * 0.5, yc, sz * d * 0.5)), Vector3(0.30, h, 0.30), trim)
	var fz := d * 0.5 + 0.02
	for sx: float in [-1.0, 1.0]:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(sx * (DOOR_W * 0.5 + 0.08), y0 + DOOR_H * 0.5, fz)), Vector3(0.16, DOOR_H + 0.1, 0.12), trim)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y0 + DOOR_H + 0.08, fz)), Vector3(DOOR_W + 0.32, 0.16, 0.12), trim)

	# Gable ends & pitched slate-blue roof.
	var roof_y := y0 + h
	mk.prism(Transform3D(Basis.IDENTITY, Vector3(0, roof_y, 0)), Vector3(w, 2.5, d), wall_color, wall_color)
	var over := 0.58
	var ridge := Vector3(0, roof_y + 2.5, 0)
	for side: float in [-1.0, 1.0]:
		var eave := Vector3(side * (w * 0.5 + over), roof_y - over * 2.5 / (w * 0.5), 0)
		var run := eave - ridge
		var b := Basis(Vector3(0, 0, 1), atan2(run.y * side, run.x * side))
		var xf := Transform3D(b, (ridge + eave) * 0.5 + b.y * 0.11)
		mk.box(xf, Vector3(run.length() + 0.12, 0.22, d + over * 2.0), roof_color.darkened(0.12), roof_color)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, roof_y + 2.52, 0)), Vector3(0.36, 0.24, d + over * 2.0), roof_color.darkened(0.22))
	var rcs := CollisionShape3D.new()
	var roof := ConvexPolygonShape3D.new()
	roof.points = PackedVector3Array([
		Vector3(-w * 0.5 - over, roof_y, -d * 0.5 - over), Vector3(w * 0.5 + over, roof_y, -d * 0.5 - over),
		Vector3(-w * 0.5 - over, roof_y, d * 0.5 + over), Vector3(w * 0.5 + over, roof_y, d * 0.5 + over),
		Vector3(0, roof_y + 2.6, -d * 0.5 - over), Vector3(0, roof_y + 2.6, d * 0.5 + over)])
	rcs.shape = roof
	body.add_child(rcs)

	# Front stone steps & playful chalk hopscotch squares in the front yard.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.22, fz + 0.62)), Vector3(2.5, 0.44, 1.15), stone.lightened(0.1))
	_box_shape(body, Vector3(2.5, 0.44, 1.15), Vector3(0, 0.22, fz + 0.62))
	var hop_cols := [Color(1.0, 0.62, 0.72), Color(1.0, 0.86, 0.40), Color(0.55, 0.82, 1.0), Color(0.60, 0.90, 0.68)]
	for k in 4:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, fz + 1.9 + k * 0.72)), Vector3(0.62, 0.03, 0.62), hop_cols[k])

	# Hanging Cat-Ear School Signboard above the front door.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, roof_y + 0.45, fz + 0.16)), Vector3(2.9, 0.82, 0.12), trim)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, roof_y + 0.45, fz + 0.20)), Vector3(2.68, 0.62, 0.08), Color(0.22, 0.36, 0.30))
	for sx: float in [-0.95, 0.95]:
		mk.prism(Transform3D(Basis.IDENTITY, Vector3(sx, roof_y + 0.84, fz + 0.18)), Vector3(0.42, 0.36, 0.10), trim)

	# Large sunny schoolhouse windows + flower boxes.
	var wins: Array = [
		[Vector3(-w * 0.30, 2.35, d * 0.5), Basis.IDENTITY],
		[Vector3(w * 0.30, 2.35, d * 0.5), Basis.IDENTITY],
		[Vector3(w * 0.5, 2.35, -1.2), Basis(Vector3.UP, PI * 0.5)],
		[Vector3(w * 0.5, 2.35, 1.3), Basis(Vector3.UP, PI * 0.5)],
		[Vector3(-w * 0.5, 2.35, -1.2), Basis(Vector3.UP, -PI * 0.5)],
		[Vector3(-w * 0.5, 2.35, 1.3), Basis(Vector3.UP, -PI * 0.5)],
	]
	var flowers := [Color(1.0, 0.82, 0.28), Color(1.0, 0.54, 0.68), Color(0.55, 0.82, 1.0)]
	for wi in wins:
		var p: Vector3 = wi[0]
		var b: Basis = wi[1]
		for face: float in [0.02, -T - 0.02]:
			var fp := p + b * Vector3(0, 0, face)
			var outward := 1.0 if face > 0.0 else -1.0
			mk.box(Transform3D(b, fp), Vector3(1.45, 1.25, 0.1), trim)
			mk.box(Transform3D(b, fp + b * Vector3(0, 0, 0.03 * outward)), Vector3(1.20, 1.0, 0.08), glass)
			mk.box(Transform3D(b, fp + b * Vector3(0, 0, 0.07 * outward)), Vector3(0.08, 1.0, 0.04), trim)
			mk.box(Transform3D(b, fp + b * Vector3(0, 0, 0.07 * outward)), Vector3(1.20, 0.08, 0.04), trim)
		glow.box(Transform3D(b, p + b * Vector3(0, 0, 0.08)), Vector3(1.14, 0.94, 0.02), Color(1.0, 0.84, 0.52))
		mk.box(Transform3D(b, p + b * Vector3(0, -0.82, 0.22)), Vector3(1.5, 0.28, 0.34), timber)
		for k in 5:
			var fp := p + b * Vector3(-0.58 + k * 0.29, -0.60, 0.24)
			mk.sphere(Transform3D(Basis.IDENTITY, fp), 0.12, flowers[k % 3], 3, 6, 0.1, k)

	# Interior ceiling (keeps camera inside the classroom).
	var iw := w - 2.0 * T
	var idp := d - 2.0 * T
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y0 + h - 0.06, 0)), Vector3(iw, 0.12, idp), Color(1.0, 0.98, 0.92))
	_box_shape(body, Vector3(iw, 0.12, idp), Vector3(0, y0 + h - 0.06, 0))
	for k in 3:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(-iw * 0.33 + iw * 0.33 * k, y0 + h - 0.2, 0)), Vector3(0.18, 0.18, idp), timber.lightened(0.15))


# ---------------------------------------------------------------------------
# Classroom Interior
# ---------------------------------------------------------------------------

func _interior(mk: MeshKit, props: StaticBody3D) -> void:
	var w := size.x
	var h := size.y
	var d := size.z
	var y0 := 0.5
	var ix := w * 0.5 - T
	var iz := d * 0.5 - T
	var wood := Color(0.68, 0.50, 0.34)
	var slate := Color(0.20, 0.36, 0.28)

	# Plank floor.
	var planks := 12
	for k in planks:
		var x := -ix + 2.0 * ix * (k + 0.5) / planks
		var c := floor_color if k % 2 == 0 else floor_color.darkened(0.06)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(x, y0 + 0.01, 0)), Vector3(2.0 * ix / planks - 0.02, 0.02, 2.0 * iz), c)

	# Sage-mint classroom walls above cream wainscoting.
	var panel_h := 0.95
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
		mk.box(Transform3D(b, c + n * 0.012 + Vector3(0, y0 + panel_h + (h - panel_h) * 0.5, 0)), Vector3(length, h - panel_h, 0.02), interior_wall)
		mk.box(Transform3D(b, c + n * 0.02 + Vector3(0, y0 + panel_h * 0.5, 0)), Vector3(length, panel_h, 0.035), panel_color)
		mk.box(Transform3D(b, c + n * 0.04 + Vector3(0, y0 + panel_h, 0)), Vector3(length, 0.07, 0.06), wood.lightened(0.1))
	for sx: float in [-1.0, 1.0]:
		var seg := (w - DOOR_W) * 0.5 - T
		var cx := sx * (DOOR_W * 0.5 + seg * 0.5)
		var b := Basis.looking_at(Vector3.BACK, Vector3.UP)
		mk.box(Transform3D(b, Vector3(cx, y0 + panel_h + (h - panel_h) * 0.5, iz - 0.012)), Vector3(seg, h - panel_h, 0.02), interior_wall)
		mk.box(Transform3D(b, Vector3(cx, y0 + panel_h * 0.5, iz - 0.02)), Vector3(seg, panel_h, 0.035), panel_color)

	# Big green Chalkboard on back wall (-Z) with oak frame, chalk tray & colored chalk.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y0 + 1.95, -iz + 0.07)), Vector3(3.6, 1.55, 0.08), wood)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y0 + 1.95, -iz + 0.11)), Vector3(3.35, 1.32, 0.04), slate)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, y0 + 1.18, -iz + 0.16)), Vector3(3.45, 0.09, 0.18), wood.lightened(0.1))
	var chalks := [Color(1, 1, 1), Color(1.0, 0.85, 0.35), Color(1.0, 0.58, 0.72), Color(0.55, 0.85, 1.0)]
	for k in chalks.size():
		mk.box(Transform3D(Basis.IDENTITY, Vector3(-0.9 + k * 0.45, y0 + 1.24, -iz + 0.17)), Vector3(0.24, 0.04, 0.04), chalks[k])
	for k in 5:
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(-1.2 + k * 0.6, y0 + 2.82, -iz + 0.10)), 0.09, Color(1.0, 0.84, 0.25), 3, 6)

	# Cozy round teaching rug in the center aisle.
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0 + 0.02, -0.9)), 1.35, 1.35, 0.02, 24, Color(0.98, 0.86, 0.52))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, y0 + 0.026, -0.9)), 0.92, 0.92, 0.02, 24, Color(0.55, 0.82, 0.98))

	# Teacher's Desk (back-left) with shiny red apple, stacked books & tiny brass bell.
	var td := Vector3(-1.85, y0, -iz + 0.95)
	mk.box(Transform3D(Basis.IDENTITY, td + Vector3(0, 0.42, 0)), Vector3(1.5, 0.84, 0.72), wood, wood.lightened(0.12))
	_box_shape(props, Vector3(1.5, 0.84, 0.72), td + Vector3(0, 0.42, 0))
	# Red apple + green leaf
	mk.sphere(Transform3D(Basis.IDENTITY, td + Vector3(0.42, 0.94, 0.12)), 0.11, Color(0.95, 0.22, 0.26), 4, 8)
	mk.sphere(Transform3D(Basis.IDENTITY, td + Vector3(0.46, 1.05, 0.12)), 0.045, Color(0.35, 0.78, 0.35), 3, 6)
	# Stack of colorful books
	mk.box(Transform3D(Basis.IDENTITY, td + Vector3(-0.38, 0.88, -0.05)), Vector3(0.42, 0.09, 0.32), Color(0.36, 0.62, 0.94))
	mk.box(Transform3D(Basis.IDENTITY, td + Vector3(-0.36, 0.96, -0.03)), Vector3(0.38, 0.08, 0.28), Color(1.0, 0.76, 0.26))
	# Tiny gold desk bell
	mk.dome(Transform3D(Basis.IDENTITY, td + Vector3(0.08, 0.84, 0.16)), 0.10, 0.09, Color(1.0, 0.82, 0.24), 4, 10)

	# 4 Student Desks & Cushioned Stools (2 on left, 2 on right; wide 3.5 m center aisle!).
	var cushion_cols := [Color(1.0, 0.62, 0.74), Color(0.55, 0.82, 1.0), Color(1.0, 0.84, 0.38), Color(0.58, 0.88, 0.68)]
	var desk_spots := [
		Vector3(-2.35, y0, 0.05),
		Vector3(-2.35, y0, 1.75),
		Vector3(2.35, y0, 0.05),
		Vector3(2.35, y0, 1.75),
	]
	for i in desk_spots.size():
		var dp: Vector3 = desk_spots[i]
		# Desk top & legs
		mk.box(Transform3D(Basis.IDENTITY, dp + Vector3(0, 0.68, 0)), Vector3(1.15, 0.09, 0.62), wood.lightened(0.14))
		for sx: float in [-0.48, 0.48]:
			for sz: float in [-0.24, 0.24]:
				mk.box(Transform3D(Basis.IDENTITY, dp + Vector3(sx, 0.34, sz)), Vector3(0.08, 0.68, 0.08), wood.darkened(0.1))
		# Little notebook on each desk
		mk.box(Transform3D(Basis.IDENTITY, dp + Vector3(0.1, 0.74, 0.02)), Vector3(0.34, 0.03, 0.24), Color(1, 1, 0.96))
		_box_shape(props, Vector3(1.15, 0.72, 0.62), dp + Vector3(0, 0.36, 0))
		# Cushioned stool behind desk (+Z)
		var sp := dp + Vector3(0, 0, 0.62)
		mk.cylinder(Transform3D(Basis.IDENTITY, sp), 0.28, 0.28, 0.34, 12, wood)
		mk.cylinder(Transform3D(Basis.IDENTITY, sp + Vector3(0, 0.34, 0)), 0.32, 0.32, 0.10, 14, cushion_cols[i])

	# Bookshelf / cubbies along the left wall.
	var cub := Vector3(-ix + 0.26, y0 + 0.95, -0.75)
	mk.box(Transform3D(Basis.IDENTITY, cub), Vector3(0.46, 1.9, 1.35), wood)
	_box_shape(props, Vector3(0.46, 1.9, 1.35), cub)
	var bcols := [Color(0.92, 0.38, 0.42), Color(0.38, 0.68, 0.96), Color(1.0, 0.80, 0.28), Color(0.44, 0.82, 0.54)]
	for r in 3:
		for k in 5:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(-ix + 0.42, y0 + 0.38 + r * 0.55, -1.25 + k * 0.24)), Vector3(0.12, 0.34, 0.14), bcols[(r + k) % bcols.size()])

	# Ceiling lamps (2 fixtures).
	for lx in [-1.8, 1.8]:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(lx, y0 + h - 0.55, 0)), 0.30, 0.12, 0.28, 12, Color(1.0, 0.92, 0.65))
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(lx, y0 + h - 0.27, 0)), 0.02, 0.02, 0.22, 4, Color(0.4, 0.4, 0.4), false)


func _build_door() -> void:
	var d := size.z
	_door = Node3D.new()
	_door.name = "Door"
	_door.set_meta("_built", true)
	_door.position = Vector3(-DOOR_W * 0.5, 0.5, d * 0.5 - T * 0.5)
	add_child(_door, false, Node.INTERNAL_MODE_BACK)
	var mk := MeshKit.new()
	var timber := Color(0.58, 0.40, 0.26).lightened(0.08)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(DOOR_W * 0.5, DOOR_H * 0.5, 0)), Vector3(DOOR_W - 0.04, DOOR_H - 0.02, 0.08), timber)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(DOOR_W * 0.5, DOOR_H * 0.68, 0.05)), Vector3(DOOR_W - 0.42, 0.65, 0.03), Color(0.68, 0.88, 0.98))
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(DOOR_W - 0.18, 1.05, 0.08)), 0.08, Color(1.0, 0.84, 0.30), 3, 6)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	_door.add_child(mi)


func _build_bell_tower() -> void:
	var roof_y := 0.5 + size.y + 2.45
	var cupola := Node3D.new()
	cupola.name = "BellTower"
	cupola.position = Vector3(0, roof_y, size.z * 0.22)
	cupola.set_meta("_built", true)
	add_child(cupola, false, Node.INTERNAL_MODE_BACK)

	var mk := MeshKit.new()
	var trim := Color(0.98, 0.95, 0.88)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), Vector3(1.55, 0.5, 1.55), trim)
	for sx: float in [-0.62, 0.62]:
		for sz: float in [-0.62, 0.62]:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(sx, 1.0, sz)), Vector3(0.16, 1.15, 0.16), trim)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0)), 1.15, 0.05, 1.0, 4, roof_color)
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 2.6, 0)), 0.14, Color(1.0, 0.84, 0.26), 4, 8)
	mk.make_instance(cupola, "Cupola")

	_bell_pivot = Node3D.new()
	_bell_pivot.position = Vector3(0, 1.48, 0)
	cupola.add_child(_bell_pivot)
	var bmk := MeshKit.new()
	var gold := Color(1.0, 0.82, 0.26)
	bmk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.58, 0)), 0.34, 0.16, 0.52, 12, gold)
	bmk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, -0.64, 0)), 0.11, gold.darkened(0.2), 3, 6)
	bmk.make_instance(_bell_pivot, "GoldBell")


func _build_sign_and_lights() -> void:
	var roof_y := 0.5 + size.y
	var fz := size.z * 0.5 + 0.02
	var sign_lbl := Label3D.new()
	sign_lbl.name = "SchoolSignLabel"
	sign_lbl.text = "CAT SCHOOL"
	sign_lbl.font_size = 56
	sign_lbl.outline_size = 10
	sign_lbl.modulate = Color(1.0, 0.96, 0.78)
	sign_lbl.outline_modulate = Color(0.16, 0.24, 0.20)
	sign_lbl.pixel_size = 0.0055
	sign_lbl.position = Vector3(0, roof_y + 0.45, fz + 0.26)
	sign_lbl.set_meta("_built", true)
	add_child(sign_lbl, false, Node.INTERNAL_MODE_BACK)

	var iz := size.z * 0.5 - T
	var chalk_lbl := Label3D.new()
	chalk_lbl.name = "ChalkboardLabel"
	chalk_lbl.text = "★  CAT SCHOOL  ★\nTalk to Miss Whiskers!"
	chalk_lbl.font_size = 44
	chalk_lbl.outline_size = 6
	chalk_lbl.modulate = Color(0.98, 0.98, 0.92)
	chalk_lbl.outline_modulate = Color(0.15, 0.26, 0.20)
	chalk_lbl.pixel_size = 0.0046
	chalk_lbl.position = Vector3(0, 0.5 + 1.96, -iz + 0.15)
	chalk_lbl.set_meta("_built", true)
	add_child(chalk_lbl, false, Node.INTERNAL_MODE_BACK)

	# Warm mobile-safe interior ceiling lamp (distance-faded so <= 8 omni lights per mesh).
	var lamp := OmniLight3D.new()
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 22.0
	lamp.distance_fade_length = 6.0
	lamp.light_color = Color(1.0, 0.90, 0.70)
	lamp.light_energy = 1.0
	lamp.omni_range = 7.5
	lamp.position = Vector3(0, 0.5 + size.y - 0.75, 0)
	lamp.set_meta("_built", true)
	add_child(lamp, false, Node.INTERNAL_MODE_BACK)


func _build_star_board() -> void:
	var ix := size.x * 0.5 - T
	_star_board = Node3D.new()
	_star_board.name = "SchoolStarBoard"
	_star_board.position = Vector3(ix - 0.06, 0.5 + 1.95, -1.2)
	_star_board.rotation.y = -PI * 0.5
	_star_board.set_meta("_built", true)
	add_child(_star_board, false, Node.INTERNAL_MODE_BACK)
	refresh_stars()


func refresh_stars() -> void:
	if _star_board == null or not is_instance_valid(_star_board):
		return
	for c in _star_board.get_children():
		_star_board.remove_child(c)
		c.queue_free()
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(1.5, 0.72, 0.06), Color(0.62, 0.44, 0.28))
	var gold_mk := MeshKit.new()
	gold_mk.jitter = 0.0
	var b := Basis(Vector3.RIGHT, PI * 0.5)
	var flags := ["school_star_stop_go", "school_star_copy_teacher", "school_star_color_dash"]
	for i in 3:
		var pos := Vector3((i - 1) * 0.44, 0.0, 0.05)
		var earned := not Engine.is_editor_hint() and Game.has_flag(flags[i])
		if earned:
			gold_mk.cylinder(Transform3D(b, pos), 0.16, 0.16, 0.04, 14, Color(1.0, 0.84, 0.24))
		else:
			mk.cylinder(Transform3D(b, pos), 0.14, 0.14, 0.03, 12, Color(0.40, 0.34, 0.30))
	mk.make_instance(_star_board, "StarPlaque")
	var gm := gold_mk.commit()
	if gm.get_surface_count() > 0:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.84, 0.30)
		mat.emission_energy_multiplier = 0.85
		gm.surface_set_material(0, mat)
		var gi := MeshInstance3D.new()
		gi.name = "EarnedStars"
		gi.mesh = gm
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_star_board.add_child(gi)


func _build_classroom_life() -> void:
	var y0 := 0.5
	var iz := size.z * 0.5 - T

	# Miss Whiskers — Teacher Cat NPC standing in front of the chalkboard.
	teacher = TeacherNpc.new()
	teacher.name = "MissWhiskers"
	teacher.school = self
	teacher.position = Vector3(0.4, y0, -iz + 1.15)
	teacher.set_meta("_built", true)
	add_child(teacher, false, Node.INTERNAL_MODE_BACK)

	# 2 interactive student desk seats on the right side.
	for idx in 2:
		var seat := Seat.new()
		seat.name = "DeskSeat%d" % (idx + 1)
		seat.pose = Seat.Pose.SIT
		seat.position = Vector3(2.35, y0 + 0.44, 0.67 if idx == 0 else 2.37)
		seat.rotation.y = PI
		seat.hop_dir = Vector3(-1, 0, 0)
		seat.zone_radius = 0.95
		seat.prompt_height = 1.35
		seat.set_meta("_built", true)
		add_child(seat, false, Node.INTERNAL_MODE_BACK)

	# 2 friendly AI student kittens sitting at the left-side desks.
	var students := [
		["Nutmeg", "res://kittens/breeds/ginger_tabby.tres", PackedStringArray(["backpack_sky"]), Vector3(-2.35, y0 + 0.44, 0.67)],
		["Clover", "res://kittens/breeds/scottish_fold.tres", PackedStringArray(["bow_bubblegum"]), Vector3(-2.35, y0 + 0.44, 2.37)],
	]
	for st in students:
		var npc := NpcKitten.new()
		npc.name = "Student_" + str(st[0])
		npc.display_name = str(st[0])
		npc.breed = load(str(st[1])) as KittenBreed
		npc.outfit = st[2] as PackedStringArray
		npc.mode = NpcKitten.Mode.SPOT
		npc.pose = 3
		npc.position = st[3] as Vector3
		npc.rotation.y = PI
		npc.set_meta("_built", true)
		add_child(npc, false, Node.INTERNAL_MODE_BACK)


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
	bs.size = Vector3(3.4, 2.6, 4.6)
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

	# Indoor camera zone with guarded boolean so teleporting to/from Sky Arena never drifts camera.indoor.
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
		if b is KittenPlayer and not _player_inside:
			_player_inside = true
			if (b as KittenPlayer).camera:
				(b as KittenPlayer).camera.indoor += 1)
	room.body_exited.connect(func(b: Node) -> void:
		if b is KittenPlayer and _player_inside:
			_player_inside = false
			if (b as KittenPlayer).camera:
				(b as KittenPlayer).camera.indoor = maxi(0, (b as KittenPlayer).camera.indoor - 1))


func _set_door(open: bool) -> void:
	if open == _door_open or _door == null:
		return
	_door_open = open
	var tw := create_tween()
	tw.tween_property(_door, "rotation:y", 1.65 if open else 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("click", _door.global_position, 0.7)


func ring_bell() -> void:
	_bell_t = 1.8


func return_transform() -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.65, 0.55))


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _bell_pivot == null:
		return
	if _bell_t > 0.0:
		_bell_t = maxf(0.0, _bell_t - delta)
		_bell_pivot.rotation.z = sin(_bell_t * 22.0) * 0.45 * clampf(_bell_t / 0.8, 0.0, 1.0)
	else:
		_bell_pivot.rotation.z = 0.0
