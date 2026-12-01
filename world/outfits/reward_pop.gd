class_name RewardPop
extends Node3D
## A won outfit item popping out of a chest: it rises in a burst of
## rarity-coloured sparkles, spins so she can see it, then zips onto her and
## she puts it on (with a big gift icon on the HUD).

var item_id := ""
var target: KittenPlayer
var preview_only := false
var _t := 0.0
var _mesh: MeshInstance3D
var _start := Vector3.ZERO


## Spawns the pop at `from`. With `preview_only` it just floats and fades
## (the chests she didn't pick show what was inside).
static func spawn(parent: Node, from: Vector3, id: String, player: KittenPlayer, preview := false) -> RewardPop:
	var r := RewardPop.new()
	r.item_id = id
	r.target = player
	r.preview_only = preview
	r._start = from
	# Credit it now (saved straight away) so closing the app or leaving the
	# island mid-animation never loses it; she puts it on when it reaches her.
	if not preview:
		Game.unlock_item(id, false, false)
	parent.add_child(r)
	return r


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = _start
	var item := OutfitCatalog.get_item(item_id)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = OutfitBuilder.make_mesh(item, {"eye_dx": 0.42, "eye_r": 0.3})
	_mesh.scale = Vector3.ONE * 0.45
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	if preview_only:
		_mesh.transparency = 0.45
		return
	var rarity: int = item.get("rarity", 0)
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.amount = 30 + rarity * 20
	sparks.lifetime = 1.2
	sparks.explosiveness = 0.9
	sparks.spread = 180.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 4.0 + rarity
	sparks.gravity = Vector3(0, -2, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.12, 0.12)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = OutfitCatalog.RARITY_COLORS[rarity]
	FxMat.sprite(qm, sm, "sparkle")
	sparks.mesh = qm
	add_child(sparks)
	sparks.emitting = true
	var light := OmniLight3D.new()
	# Mobile renders at most 8 omni lights per mesh: fade small lights out
	# with distance so only nearby ones count against the big terrain/sea meshes.
	light.distance_fade_enabled = true
	light.distance_fade_begin = 24.0
	light.distance_fade_length = 6.0
	light.light_color = OutfitCatalog.RARITY_COLORS[rarity]
	light.light_energy = 1.5
	light.omni_range = 4.0
	add_child(light)
	Sfx.play("sparkle", global_position)


func _process(delta: float) -> void:
	_t += delta
	_mesh.rotation.y += delta * 3.0
	if preview_only:
		global_position = _start + Vector3.UP * minf(_t * 1.5, 1.2)
		if _t > 2.6:
			queue_free()
		return
	if _t < 1.4:
		global_position = _start + Vector3.UP * (2.0 * smoothstep(0.0, 0.6, _t))
		_mesh.scale = Vector3.ONE * (0.45 + 0.25 * sin(minf(_t / 0.6, 1.0) * PI * 0.5))
	elif target and is_instance_valid(target):
		var k := clampf((_t - 1.4) / 0.4, 0.0, 1.0)
		var top := _start + Vector3.UP * 2.0
		global_position = top.lerp(target.global_position + Vector3.UP * 0.9, k)
		_mesh.scale = Vector3.ONE * lerpf(0.7, 0.15, k)
		if k >= 1.0:
			_arrive()
			target.celebrate()
			queue_free()
	else:
		_arrive()
		queue_free()


func _arrive() -> void:
	Game.equip(item_id)
	Game.item_unlocked.emit(item_id)
