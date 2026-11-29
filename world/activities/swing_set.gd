@tool
class_name SwingSet
extends Node3D
## A wooden A-frame with a row of swings. The top bar runs along local X; the
## swings rock along local Z. Each seat is a `Swing` she can hop onto.

@export var seats := 3:
	set(v):
		seats = v
		_queue()
@export var bar_height := 3.4:
	set(v):
		bar_height = v
		_queue()
@export var width := 6.4:
	set(v):
		width = v
		_queue()
@export var frame_color := Color(0.95, 0.55, 0.4)
@export var seat_colors: Array[Color] = [Color(0.45, 0.7, 1.0), Color(1.0, 0.82, 0.35), Color(0.7, 0.55, 1.0), Color(0.55, 0.85, 0.5)]

var _swings: Array[Swing] = []
var _pending := false


func _ready() -> void:
	_build()


func _queue() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		_build()).call_deferred()


func get_swing(i: int) -> Swing:
	return _swings[clampi(i, 0, _swings.size() - 1)] if not _swings.is_empty() else null


func _build() -> void:
	for c in get_children(true):
		if c.has_meta("_set_built"):
			remove_child(c)
			c.queue_free()
	_swings.clear()
	var mk := MeshKit.new()
	var h := bar_height
	var half := width * 0.5
	var splay := 1.5
	var body := StaticBody3D.new()
	body.collision_layer = Layers.PLATFORM
	body.collision_mask = 0
	body.set_meta("_set_built", true)
	for sx: float in [-1.0, 1.0]:
		var top := Vector3(sx * half, h, 0)
		for sz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * (half + 0.25), 0.0, sz * splay)
			_beam(mk, foot, top, 0.13, frame_color)
			var cs := CollisionShape3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.14
			cap.height = (top - foot).length()
			cs.shape = cap
			cs.transform = _beam_xf((foot + top) * 0.5, top - foot)
			body.add_child(cs)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(sx * (half + 0.12), h * 0.38, 0)), Vector3(0.12, 0.12, splay * 1.25), frame_color.darkened(0.1))
		mk.sphere(Transform3D(Basis.IDENTITY, top + Vector3(sx * 0.1, 0.05, 0)), 0.2, Color(1.0, 0.85, 0.4), 4, 8)
	_beam(mk, Vector3(-half - 0.15, h, 0), Vector3(half + 0.15, h, 0), 0.14, frame_color.lightened(0.1))
	var bar := CollisionShape3D.new()
	var bcap := CapsuleShape3D.new()
	bcap.radius = 0.15
	bcap.height = width + 0.3
	bar.shape = bcap
	bar.transform = _beam_xf(Vector3(0, h, 0), Vector3.RIGHT)
	body.add_child(bar)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	mi.set_meta("_set_built", true)
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	for i in seats:
		var sw := Swing.new()
		sw.name = "Swing%d" % i
		sw.length = h - 0.75
		sw.seat_color = seat_colors[i % seat_colors.size()]
		sw.position = Vector3(-half + width * (i + 0.5) / seats, h, 0)
		sw.set_meta("_set_built", true)
		add_child(sw, false, Node.INTERNAL_MODE_BACK)
		_swings.append(sw)


func _beam(mk: MeshKit, from: Vector3, to: Vector3, r: float, col: Color) -> void:
	var dir := to - from
	mk.cylinder(Transform3D(_basis_y(dir), from), r, r, dir.length(), 8, col, true, 1, col.lightened(0.05))


func _basis_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y)).orthonormalized()


func _beam_xf(center: Vector3, dir: Vector3) -> Transform3D:
	return Transform3D(_basis_y(dir), center)
