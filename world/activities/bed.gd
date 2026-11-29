@tool
class_name Bed
extends Seat
## Her own bed. Tap the moon to curl up: Zzz bubbles float up and, after a
## little nap, the day turns into a starry night (or the night into morning).
## Tap the sun (or jump) to wake up.
##
## The node's origin is where she lies (on the mattress); her head points
## local +Z, towards the pillow.

@export var nap_time := 2.6
@export var size := Vector3(1.5, 0.55, 2.0)
@export var quilt_color := Color(0.98, 0.62, 0.7)
@export var frame_color := Color(0.72, 0.5, 0.34)

var _zzz: CPUParticles3D
var _switched := false
var _blanket: MeshInstance3D


func _init() -> void:
	icon = Icon.SLEEP
	active_icon = Icon.WAKE
	pose = Pose.SLEEP
	hop_dir = Vector3(1, 0, 0)
	zone_radius = 1.5
	prompt_height = 1.4


func _ready() -> void:
	super()
	_build_bed()
	if Engine.is_editor_hint():
		return
	_zzz = CPUParticles3D.new()
	_zzz.emitting = false
	_zzz.amount = 4
	_zzz.lifetime = 2.2
	_zzz.direction = Vector3(0.3, 1, 0)
	_zzz.spread = 15.0
	_zzz.gravity = Vector3(0.1, 0.25, 0)
	_zzz.initial_velocity_min = 0.35
	_zzz.initial_velocity_max = 0.5
	_zzz.scale_amount_min = 0.7
	_zzz.scale_amount_max = 1.3
	_zzz.mesh = _z_mesh()
	_zzz.local_coords = false
	add_child(_zzz)


func begin(p: KittenPlayer) -> void:
	super(p)
	_switched = false
	_zzz.global_position = global_position + global_transform.basis.z * 0.4 + Vector3.UP * 0.9
	_zzz.emitting = true
	_blanket.visible = true
	Sfx.play("purr", global_position, 0.9)


func drive(p: KittenPlayer, delta: float) -> void:
	super(p, delta)
	if not _switched and _t > nap_time:
		_switched = true
		var dn := get_tree().get_first_node_in_group("day_night")
		if dn:
			dn.toggle()


func finish(p: KittenPlayer) -> void:
	super(p)
	_zzz.emitting = false
	_blanket.visible = false


func _build_bed() -> void:
	for c in get_children(true):
		if c.has_meta("_bed_built"):
			remove_child(c)
			c.queue_free()
	var mk := MeshKit.new()
	var w := size.x
	var top := 0.0
	var floor_y := -size.y
	var head_z := size.z * 0.5
	var foot_z := -size.z * 0.5
	var c := Vector3(0, 0, -0.15)
	# Frame, legs, head and foot boards.
	mk.box(Transform3D(Basis.IDENTITY, c + Vector3(0, floor_y + 0.25, 0)), Vector3(w + 0.1, 0.18, size.z + 0.1), frame_color)
	for sx: float in [-1, 1]:
		for sz: float in [-1, 1]:
			mk.box(Transform3D(Basis.IDENTITY, c + Vector3(sx * w * 0.5, floor_y + 0.15, sz * size.z * 0.5)), Vector3(0.14, 0.3, 0.14), frame_color.darkened(0.15))
	mk.box(Transform3D(Basis.IDENTITY, c + Vector3(0, floor_y + 0.65, head_z + 0.06)), Vector3(w + 0.16, 1.3, 0.12), frame_color, frame_color.lightened(0.1))
	mk.sphere(Transform3D(Basis.IDENTITY, c + Vector3(0, floor_y + 1.32, head_z + 0.06)), 0.22, frame_color.lightened(0.05), 4, 10, 0.0, 0.0, 0.6)
	mk.box(Transform3D(Basis.IDENTITY, c + Vector3(0, floor_y + 0.42, foot_z - 0.06)), Vector3(w + 0.16, 0.85, 0.12), frame_color, frame_color.lightened(0.1))
	# Mattress, quilt with patchwork squares, pillow.
	mk.box(Transform3D(Basis.IDENTITY, c + Vector3(0, top - 0.15, 0)), Vector3(w, 0.22, size.z), Color(0.97, 0.95, 0.9))
	var cols := [quilt_color, quilt_color.lightened(0.25), Color(1.0, 0.88, 0.6), Color(0.75, 0.85, 1.0)]
	var nx := 3
	var nz := 3
	for i in nx:
		for k in nz:
			var px := -w * 0.5 + w * (i + 0.5) / nx
			var pz := foot_z + (size.z * 0.68) * (k + 0.5) / nz
			mk.box(Transform3D(Basis.IDENTITY, c + Vector3(px, top - 0.02, pz)), Vector3(w / nx + 0.01, 0.06, size.z * 0.68 / nz + 0.01), cols[(i + k) % cols.size()])
	mk.box(Transform3D(Basis.IDENTITY, c + Vector3(0, top - 0.12, foot_z + size.z * 0.34)), Vector3(w + 0.08, 0.2, size.z * 0.69), quilt_color.darkened(0.08))
	mk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.45, 0.6)), c + Vector3(0, top + 0.05, head_z - 0.32)), w * 0.36, Color(1, 1, 1), 5, 12, 0.03, 3.0)
	var mi := mk.make_instance(self, "BedMesh")
	mi.set_meta("_bed_built", true)
	# Collision: a solid bed she can hop onto.
	var body := StaticBody3D.new()
	body.collision_layer = Layers.PLATFORM
	body.collision_mask = 0
	body.set_meta("_bed_built", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w + 0.1, size.y - 0.04, size.z + 0.1)
	cs.shape = bs
	cs.position = c + Vector3(0, floor_y + (size.y - 0.04) * 0.5, 0)
	body.add_child(cs)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	# A little blanket that tucks over her while she naps.
	var bk := MeshKit.new()
	bk.sphere(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.42, 1.1)), Vector3(0, 0.06, -0.4)), 0.62, quilt_color.lightened(0.15), 5, 12, 0.04, 9.0, 1.0, quilt_color.darkened(0.1))
	_blanket = MeshInstance3D.new()
	_blanket.mesh = bk.commit()
	_blanket.visible = false
	_blanket.set_meta("_bed_built", true)
	add_child(_blanket, false, Node.INTERNAL_MODE_BACK)


static func _z_mesh() -> ArrayMesh:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var col := Color(0.75, 0.82, 1.0)
	var r := 0.11
	var t := 0.035
	for seg: Array in [[Vector2(-r, r), Vector2(r, r)], [Vector2(r, r), Vector2(-r, -r)], [Vector2(-r, -r), Vector2(r, -r)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var n := (b - a).orthogonal().normalized() * t
		var q := [Vector3(a.x - n.x, a.y - n.y, 0), Vector3(b.x - n.x, b.y - n.y, 0), Vector3(b.x + n.x, b.y + n.y, 0), Vector3(a.x + n.x, a.y + n.y, 0)]
		mk.quad(q[0], q[1], q[2], q[3], col, Vector3.BACK)
		mk.quad(q[0], q[3], q[2], q[1], col, Vector3.FORWARD)
	var mesh := mk.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.surface_set_material(0, mat)
	return mesh
