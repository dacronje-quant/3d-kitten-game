@tool
class_name TreasureChest
extends Node3D
## The reward at the top of a climb. Walking up to it opens it (no button
## needed): the lid flips, confetti pops and a Golden Yarn Ball flies to her.

signal opened

## Save flag that remembers this chest was opened.
@export var flag := "chest"
## Given instead of a random item while she doesn't own it yet.
var signature := ""

var _lid: Node3D
var _area: Area3D
var _yarn: GoldenYarn
var _confetti: CPUParticles3D
var _open := false


func _ready() -> void:
	var wood := Color(0.72, 0.42, 0.24)
	var band := Color(1.0, 0.8, 0.3)
	var base := MeshKit.new()
	base.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0)), Vector3(1.3, 0.7, 0.85), wood)
	for x in [-0.45, 0.45]:
		base.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.35, 0)), Vector3(0.12, 0.72, 0.88), band)
	base.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0.44)), Vector3(0.22, 0.26, 0.06), band)
	base.make_instance(self, "Base")

	_lid = Node3D.new()
	_lid.name = "Lid"
	_lid.position = Vector3(0, 0.7, -0.42)
	add_child(_lid, false, Node.INTERNAL_MODE_BACK)
	var lid := MeshKit.new()
	_half_round(lid, -0.65, 0.65, 0.43, wood.lightened(0.05))
	for x in [-0.45, 0.45]:
		_half_round(lid, x - 0.06, x + 0.06, 0.45, band)
	var lid_mi := MeshInstance3D.new()
	lid_mi.mesh = lid.commit()
	_lid.add_child(lid_mi)

	var body := StaticBody3D.new()
	body.collision_layer = Layers.PLATFORM
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.3, 0.9, 0.85)
	cs.shape = bs
	cs.position.y = 0.45
	body.add_child(cs)
	add_child(body, false, Node.INTERNAL_MODE_BACK)

	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = Layers.PLAYER
	var acs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.9
	acs.shape = sp
	acs.position.y = 0.6
	_area.add_child(acs)
	add_child(_area, false, Node.INTERNAL_MODE_BACK)

	_confetti = CPUParticles3D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 60
	_confetti.lifetime = 1.6
	_confetti.explosiveness = 0.95
	_confetti.position.y = 0.9
	_confetti.direction = Vector3.UP
	_confetti.spread = 50.0
	_confetti.initial_velocity_min = 4.0
	_confetti.initial_velocity_max = 7.0
	_confetti.gravity = Vector3(0, -6, 0)
	_confetti.angular_velocity_min = -360.0
	_confetti.angular_velocity_max = 360.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.14, 0.09)
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.vertex_color_use_as_albedo = true
	cm.vertex_color_is_srgb = true
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.material = cm
	_confetti.mesh = qm
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	grad.colors = PackedColorArray([Color(1, 0.4, 0.5), Color(1, 0.85, 0.3), Color(0.4, 0.85, 1), Color(0.6, 1, 0.5), Color(0.85, 0.55, 1)])
	_confetti.color_initial_ramp = grad
	add_child(_confetti, false, Node.INTERNAL_MODE_BACK)

	if Engine.is_editor_hint():
		return
	if Game.has_flag(flag):
		_open = true
		_lid.rotation.x = -1.9
		return
	_yarn = GoldenYarn.new()
	_yarn.name = "Yarn"
	_yarn.pickable = false
	_yarn.position = Vector3(0, 0.3, 0)
	_yarn.visible = false
	add_child(_yarn, false, Node.INTERNAL_MODE_BACK)
	_area.body_entered.connect(_on_body)


## A rounded lid (half a cylinder along X) hinged at the back edge (lid origin).
func _half_round(mk: MeshKit, x0: float, x1: float, r: float, col: Color) -> void:
	var segs := 10
	var c := Vector3(0, 0, 0.425)
	for i in segs:
		var a0 := PI * float(i) / segs
		var a1 := PI * float(i + 1) / segs
		var p0 := c + Vector3(0, sin(a0) * r, cos(a0) * r)
		var p1 := c + Vector3(0, sin(a1) * r, cos(a1) * r)
		var n := Vector3(0, sin((a0 + a1) * 0.5), cos((a0 + a1) * 0.5))
		mk.quad(Vector3(x0, p0.y, p0.z), Vector3(x1, p0.y, p0.z), Vector3(x1, p1.y, p1.z), Vector3(x0, p1.y, p1.z), col, n)
		mk.tri(c + Vector3(x0, 0, 0), Vector3(x0, p0.y, p0.z), Vector3(x0, p1.y, p1.z), col.darkened(0.1), Vector3.LEFT)
		mk.tri(c + Vector3(x1, 0, 0), Vector3(x1, p1.y, p1.z), Vector3(x1, p0.y, p0.z), col.darkened(0.1), Vector3.RIGHT)
	mk.quad(Vector3(x0, 0, c.z - r), Vector3(x1, 0, c.z - r), Vector3(x1, 0, c.z + r), Vector3(x0, 0, c.z + r), col.darkened(0.35), Vector3.DOWN)


func is_open() -> bool:
	return _open


func _on_body(body: Node) -> void:
	if _open or not body is KittenPlayer:
		return
	open(body as KittenPlayer)


func open(player: KittenPlayer) -> void:
	_open = true
	_yarn.credit()
	Game.set_flag(flag)
	Sfx.play("sparkle", global_position)
	Game.rumble(0.35, 0.65, 0.24)
	Game.hit_stop(0.045, 0.14)
	if player.kitten:
		player.kitten.set_face(Kitten.Face.HAPPY, 3.0)
	if player.camera:
		player.camera.add_trauma(0.36)
	var tw := create_tween()
	tw.tween_property(_lid, "rotation:x", -1.9, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _confetti.emitting = true)
	_yarn.visible = true
	tw.tween_property(_yarn, "position:y", 2.4, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		if is_instance_valid(player):
			_yarn.take(player))
	# Every treasure chest also has an outfit item inside.
	var won := OutfitCatalog.roll(1, Game.owned)
	if signature != "" and not Game.owned.has(signature) and not OutfitCatalog.get_item(signature).is_empty():
		won = [signature]
	if not won.is_empty():
		tw.tween_interval(0.6)
		Game.unlock_item(won[0], false, false)
		tw.tween_callback(func() -> void:
			if is_instance_valid(player):
				RewardPop.spawn(get_tree().current_scene, global_position + Vector3.UP * 0.8, won[0], player))
	opened.emit()
	player.celebrate()
