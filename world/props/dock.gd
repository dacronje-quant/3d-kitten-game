@tool
class_name Dock
extends Node3D
## A wooden jetty from the beach out over the water (along local -Z). This is
## where the first dolphin will pop up once the hub chest is opened.

@export var length := 12.0:
	set(v):
		length = v
		_rebuild()
@export var width := 2.6:
	set(v):
		width = v
		_rebuild()
## Deck height above the node origin (put the origin at sea level).
@export var deck_height := 0.9:
	set(v):
		deck_height = v
		_rebuild()


func _ready() -> void:
	add_to_group("docks")
	_rebuild()


## World position of the top of the far end of the jetty (where dolphins drop her).
func end_point() -> Vector3:
	return global_transform * Vector3(0, deck_height, -length + 0.8)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children(true):
		if c.has_meta("_built"):
			remove_child(c)
			c.queue_free()
	var mk := MeshKit.new()
	var wood := Color(0.78, 0.6, 0.42)
	var dark := Color(0.52, 0.38, 0.28)
	var planks := int(length / 0.45)
	for k in planks:
		var z := -length * (k + 0.5) / planks
		var c := wood if k % 2 == 0 else wood.darkened(0.08)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, deck_height - 0.1, z)), Vector3(width, 0.2, length / planks - 0.05), dark, c)
	for k in int(length / 3.0) + 1:
		var z := -minf(k * 3.0, length - 0.2)
		for sx in [-1, 1]:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * (width * 0.5 - 0.1), -3.0, z)), 0.16, 0.16, deck_height + 3.6, 7, dark)
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * (width * 0.5 - 0.1), deck_height + 0.62, z)), 0.18, dark.lightened(0.1), 3, 7)
	# A life ring and a little flag with a dolphin colour.
	mk.cylinder(Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(width * 0.5 + 0.05, deck_height + 0.35, -length + 1.2)), 0.38, 0.38, 0.1, 14, Color(1.0, 0.45, 0.4), false)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(-width * 0.5 + 0.1, deck_height, -length + 0.4)), 0.05, 0.05, 2.6, 5, dark)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(-width * 0.5 + 0.55, deck_height + 2.3, -length + 0.4)), Vector3(0.8, 0.5, 0.04), Color(0.4, 0.75, 1.0))
	var mi := mk.make_instance(self, "Mesh")
	mi.set_meta("_built", true)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.set_meta("_built", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, 0.3, length)
	cs.shape = bs
	cs.position = Vector3(0, deck_height - 0.15, -length * 0.5)
	body.add_child(cs)
	add_child(body)
