@tool
class_name CapsuleMachine
extends Interactable
## A big round toy-capsule machine in the park. Tap it to trade fish coins for
## a surprise capsule: it wobbles, rattles, pops open, and out comes an outfit
## item she doesn't have yet. Not enough coins? It just shakes its head.

@export var price := 25
@export var color := Color(1.0, 0.5, 0.6)

var _globe: Node3D
var _busy := 0.0


func _init() -> void:
	icon = Icon.GIFT
	active_icon = Icon.GIFT
	zone_radius = 1.6
	prompt_height = 3.2


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	super()
	var mk := MeshKit.new()
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.75, 0.65, 1.3, 16, color, true, 1, color.lightened(0.1))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0.62)), Vector3(0.45, 0.35, 0.12), Color(0.95, 0.95, 1.0))
	mk.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.95, 0.66)), 0.14, 0.14, 0.12, 10, Color(1.0, 0.82, 0.35))
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0.64)), Vector3(0.4, 0.25, 0.1), Color(0.2, 0.2, 0.25))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)), 0.55, 0.62, 0.12, 16, Color(1.0, 0.82, 0.35))
	mk.sphere(Transform3D(Basis.IDENTITY, Vector3(0, 3.05, 0)), 0.18, Color(1.0, 0.82, 0.35), 4, 8)
	var mi := MeshInstance3D.new()
	mi.mesh = mk.commit()
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	# The see-through globe full of capsules.
	_globe = Node3D.new()
	_globe.position = Vector3(0, 2.15, 0)
	add_child(_globe, false, Node.INTERNAL_MODE_BACK)
	var caps := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 16:
		var p := Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.6, 0.1), rng.randf_range(-0.45, 0.45))
		var c: Color = [Color(1.0, 0.5, 0.55), Color(0.5, 0.75, 1.0), Color(1.0, 0.85, 0.35), Color(0.6, 0.9, 0.55), Color(0.8, 0.6, 1.0)][k % 5]
		caps.sphere(Transform3D(Basis.IDENTITY, p), 0.17, c, 4, 8, 0.0, 0.0, 1.0, Color(1, 1, 1))
	var ci := MeshInstance3D.new()
	ci.mesh = caps.commit()
	_globe.add_child(ci)
	var glass := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.8
	sm.height = 1.6
	glass.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.85, 0.95, 1.0, 0.25)
	gm.roughness = 0.1
	gm.metallic_specular = 0.9
	glass.material_override = gm
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_globe.add_child(glass)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.PLATFORM
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.8
	cyl.height = 3.0
	cs.shape = cyl
	cs.position.y = 1.5
	body.add_child(cs)
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	var tag := Label3D.new()
	tag.text = "%d" % price
	tag.font_size = 64
	tag.outline_size = 14
	tag.pixel_size = 0.006
	tag.modulate = Color(1.0, 0.85, 0.3)
	tag.position = Vector3(0, 1.05, 0.7)
	add_child(tag, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	if _globe == null or Engine.is_editor_hint():
		return
	_busy = maxf(0.0, _busy - delta)
	_globe.rotation.y += delta * (0.3 + _busy * 6.0)


func can_use(_p: KittenPlayer) -> bool:
	return _busy <= 0.0


func begin(p: KittenPlayer) -> void:
	if not Game.spend_coins(price):
		# Not enough fish coins: a little "no" wobble.
		var tw := create_tween()
		for k in 3:
			tw.tween_property(self, "rotation:z", 0.08, 0.08)
			tw.tween_property(self, "rotation:z", -0.08, 0.08)
		tw.tween_property(self, "rotation:z", 0.0, 0.08)
		Sfx.play("click", global_position, 0.6)
		p.end_activity()
		return
	_busy = 1.2
	Sfx.play("whee", global_position, 1.4, -6.0)
	var won := OutfitCatalog.roll(1, Game.owned)
	if not won.is_empty():
		Game.unlock_item(won[0], false, false)
	var from := global_position + global_transform.basis.z * 0.9 + Vector3.UP * 0.4
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if not won.is_empty() and is_instance_valid(p) and is_inside_tree():
			RewardPop.spawn(get_tree().current_scene, from, won[0], p))
	p.end_activity()
