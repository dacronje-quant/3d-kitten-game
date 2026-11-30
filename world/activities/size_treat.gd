@tool
class_name SizeTreat
extends Interactable
## Magic Milk (grow into a goofy Giant Kitty!) and Tiny Berry (shrink into a
## smol Mini Kitty!) consumables inspired by Roblox Kitten Game's Milk item.

enum Kind { MILK, TINY_BERRY }

@export var kind: Kind = Kind.MILK


func _init() -> void:
	icon = Icon.EAT
	active_icon = Icon.EAT
	zone_radius = 1.5
	prompt_height = 1.8


func _ready() -> void:
	super()
	_build_visuals()


func _build_visuals() -> void:
	var mk := MeshKit.new()
	mk.jitter = 0.01
	var stump := Color(0.58, 0.42, 0.28)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), 0.48, 0.42, 0.55, 10, stump, true, 1, stump.lightened(0.18))
	if kind == Kind.MILK:
		var white := Color(0.98, 0.99, 1.0)
		var blue := Color(0.45, 0.76, 1.0)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)), 0.22, 0.22, 0.48, 12, white)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.72, 0)), 0.23, 0.23, 0.16, 12, blue)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 1.03, 0)), 0.22, 0.11, 0.2, 12, white)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 1.23, 0)), 0.12, 0.12, 0.12, 10, Color(0.92, 0.78, 0.5))
	else:
		var berry := Color(0.95, 0.35, 0.78)
		var leaf := Color(0.35, 0.78, 0.42)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)), 0.28, 0.34, 0.18, 12, Color(0.75, 0.56, 0.36))
		for k in 6:
			var a := TAU * k / 6.0
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.16, 0.76, sin(a) * 0.16)), 0.11, berry if k % 2 == 0 else berry.lightened(0.18), 4, 8)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 0.84, 0)), 0.12, berry.darkened(0.08), 4, 8)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0.18, 0.82, 0)), 0.08, leaf, 3, 6)
	mk.make_instance(self, "Treat")

	var lbl := Label3D.new()
	lbl.text = "Magic Milk!" if kind == Kind.MILK else "Tiny Berries!"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 38
	lbl.outline_size = 10
	lbl.modulate = Color(0.95, 0.98, 1.0) if kind == Kind.MILK else Color(1.0, 0.82, 0.96)
	lbl.outline_modulate = Color(0.28, 0.22, 0.38)
	lbl.pixel_size = 0.005
	lbl.position = Vector3(0, 1.65, 0)
	add_child(lbl, false, Node.INTERNAL_MODE_BACK)


func begin(p: KittenPlayer) -> void:
	if kind == Kind.MILK:
		p.set_size_effect(1.7, 45.0)
	else:
		p.set_size_effect(0.55, 45.0)
	Sfx.play("sparkle", global_position, 0.85 if kind == Kind.MILK else 1.45)
	p.meow()
	p.end_activity()
