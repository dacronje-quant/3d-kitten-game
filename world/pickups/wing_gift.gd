class_name WingGift
extends Area3D
## A pair of fairy wings floating over a glowing pad, waiting for her: she walks in, they
## fly onto her back, and off she goes (see FairyFlight). Gone once she has them.

## The level ground it needs.
const GROUND_RADIUS := 1.5

var item_id := "fairy_wings_lavender"

## The test cats walk on by (they would fly up wherever they should jump), but for FlyTest.
static var for_bots := false

var _wings: Node3D
var _ring: Node3D
var _glow: Node3D
var _taken := false
var _t := 0.0


func _ready() -> void:
	# Moved in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	if Game.owned.has(item_id):
		queue_free()
		return
	_build()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.0
	cyl.height = 2.2
	cs.shape = cyl
	cs.position.y = 1.0
	add_child(cs)
	body_entered.connect(_on_body)


func _build() -> void:
	var item := OutfitCatalog.get_item(item_id)
	var col: Color = item.colors[0]
	var mk := MeshKit.new()
	mk.jitter = 0.0
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)), 1.05, 1.12, 0.12, 24, Color(0.98, 0.95, 1.0))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.125, 0)), 0.88, 0.88, 0.05, 24, col)
	mk.make_instance(self, "Base")
	add_child(MeshKit.low_step(Vector2(2.1, 2.1), 0.15, true))
	_ring = Node3D.new()
	_ring.position.y = 0.25
	add_child(_ring)
	var rk := MeshKit.new()
	rk.jitter = 0.0
	for k in 12:
		var a := TAU * k / 12.0
		rk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.92, 0, sin(a) * 0.92)), 0.075, col.lightened(0.3), 3, 6)
	var rmesh := rk.commit()
	var rmat := StandardMaterial3D.new()
	rmat.vertex_color_use_as_albedo = true
	rmat.vertex_color_is_srgb = true
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 1.1
	rmesh.surface_set_material(0, rmat)
	var rmi := MeshInstance3D.new()
	rmi.mesh = rmesh
	rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.add_child(rmi)
	# The wings themselves, beating slowly.
	_wings = Node3D.new()
	_wings.position.y = 1.25
	add_child(_wings)
	var mi := MeshInstance3D.new()
	mi.mesh = OutfitBuilder.make_mesh(item, {"icon": true, "part": "harness"})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * 0.74
	# (Worn they lie back along her; here they stand up and face you.)
	mi.rotation.x = 0.35
	_wings.add_child(mi)
	var both: Array[ArrayMesh] = []
	for side: String in ["left", "right"]:
		both.append(OutfitBuilder.make_mesh(item, {"icon": true, "part": side}))
	var pair := WingPair.new()
	pair.showing = true
	mi.add_child(pair)
	pair.setup(null, both, Vector3(0.14, 0.08, -0.1))
	# A soft glow behind them.
	var halo := MeshInstance3D.new()
	_glow = halo
	var hq := QuadMesh.new()
	hq.size = Vector2(1.9, 1.9)
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.albedo_color = Color(col.lerp(Color(1.0, 0.7, 1.0), 0.4), 0.42)
	hm.render_priority = -1
	FxMat.sprite(hq, hm, "dot")
	halo.mesh = hq
	halo.position.y = 1.5
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	var sparks := CPUParticles3D.new()
	sparks.amount = 14
	sparks.lifetime = 1.6
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.9
	sparks.gravity = Vector3(0, 0.7, 0)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.1
	var qm := QuadMesh.new()
	qm.size = Vector2(0.14, 0.14)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.0, 0.92, 1.0)
	FxMat.sprite(qm, sm, "sparkle")
	sparks.mesh = qm
	sparks.position.y = 1.0
	add_child(sparks)


func _process(delta: float) -> void:
	_t += delta
	if _ring:
		_ring.rotation.y += delta * 1.4
	if _wings:
		# Rocking rather than spinning, so their pretty side always shows.
		_wings.rotation.y = -0.5 + sin(_t * 0.9) * 0.5
		_wings.position.y = 1.25 + sin(_t * 1.8) * 0.08


func _on_body(b: Node) -> void:
	var p := b as KittenPlayer
	if p == null or _taken or (p.ai_active and not for_bots):
		return
	_taken = true
	RewardPop.spawn(get_parent(), global_position + Vector3.UP * 0.6, item_id, p)
	Sfx.play("chime", global_position, 1.2, -3.0)
	var tw := create_tween()
	tw.tween_property(_wings, "scale", Vector3.ONE * 0.01, 0.15)
	tw.parallel().tween_property(_glow, "scale", Vector3.ONE * 0.01, 0.15)
	tw.tween_interval(1.6)
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
