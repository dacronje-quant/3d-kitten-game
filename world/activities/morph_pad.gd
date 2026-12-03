@tool
class_name MorphPad
extends Area3D
## Glowing Roblox-style Morph Pad on Home Meadow. Stepping onto it instantly
## transforms her into that breed with a sparkle burst and happy meow.

## The level ground it needs.
const GROUND_RADIUS := 1.2

@export var breed_slug := "calico"
@export var pad_color := Color(1.0, 0.72, 0.55)

var _ring: Node3D
var _cooldown := 0.0


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	_build_visuals()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body)


func _build_visuals() -> void:
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)), 1.05, 1.12, 0.12, 20, Color(0.96, 0.94, 0.98))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.125, 0)), 0.88, 0.88, 0.05, 20, pad_color)
	mk.make_instance(self, "Base")
	add_child(MeshKit.low_step(Vector2(2.1, 2.1), 0.15, true), false, Node.INTERNAL_MODE_BACK)

	_ring = Node3D.new()
	_ring.position.y = 0.25
	add_child(_ring, false, Node.INTERNAL_MODE_BACK)
	var rk := MeshKit.new()
	rk.jitter = 0.0
	for k in 12:
		var a := TAU * k / 12.0
		rk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.92, 0, sin(a) * 0.92)), 0.075, pad_color.lightened(0.25), 3, 6)
	var rmesh := rk.commit()
	var rmat := StandardMaterial3D.new()
	rmat.vertex_color_use_as_albedo = true
	rmat.vertex_color_is_srgb = true
	rmat.emission_enabled = true
	rmat.emission = pad_color
	rmat.emission_energy_multiplier = 1.1
	rmesh.surface_set_material(0, rmat)
	var rmi := MeshInstance3D.new()
	rmi.mesh = rmesh
	rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.add_child(rmi)

	var lbl := Label3D.new()
	if breed_slug == "__my_cat__":
		lbl.text = "My Cat"
	else:
		var br := load("res://kittens/breeds/%s.tres" % breed_slug) as KittenBreed
		lbl.text = br.display_name if br else breed_slug.capitalize()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color.WHITE
	lbl.outline_modulate = pad_color.darkened(0.45)
	lbl.position = Vector3(0, 1.25, 0)
	UiTheme.tag3d(lbl, 0.22, 15.0)  # (There are many of them close together.)
	add_child(lbl, false, Node.INTERNAL_MODE_BACK)

	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.95
	cyl.height = 1.4
	cs.shape = cyl
	cs.position.y = 0.6
	add_child(cs, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _ring:
		_ring.rotation.y += delta * 1.4


func _on_body(b: Node) -> void:
	var p := b as KittenPlayer
	if p == null or _cooldown > 0.0 or p.activity != null:
		return
	_cooldown = 2.5
	if breed_slug == "__my_cat__":
		var mine := Game.restore_my_cat()
		if mine == null:
			return
		p.set_morph_breed(mine)
	else:
		var path := "res://kittens/breeds/%s.tres" % breed_slug
		var br := load(path) as KittenBreed
		if br == null:
			return
		p.set_morph_breed(br)
	Sfx.play("sparkle", global_position)
	p.celebrate()
