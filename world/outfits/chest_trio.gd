@tool
class_name ChestTrio
extends Node3D
## Three treasure chests in a row at the top of the Wizard's Tower: she picks
## ONE by walking into it. It bursts open with an outfit item for her, then the
## other two pop open to show what she could have had, and all three vanish.
## The very first time it also gives the island's Golden Yarn Ball.

signal opened

## Save flag for "the first pick" (which also gives a Golden Yarn Ball).
@export var flag := "trio_chest"
@export var spacing := 1.7
## > 0: the chests curve round a circle this far behind the node (local -Z),
## so on a round tower balcony all three stay on the deck.
@export var arc_radius := 0.0

var items: Array[String] = []
## The chest she picks holds this while she doesn't own it yet.
var signature := ""
var _chests: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _picked := -1


func _ready() -> void:
	var colors: Array[Color] = [Color(0.95, 0.45, 0.5), Color(0.45, 0.7, 1.0), Color(0.6, 0.85, 0.45)]
	for i in 3:
		var c := Node3D.new()
		c.name = "Chest%d" % i
		if arc_radius > 0.0:
			var a := (i - 1) * spacing / arc_radius
			c.position = Vector3(sin(a) * arc_radius, 0, cos(a) * arc_radius - arc_radius)
			c.rotation.y = a
		else:
			c.position = Vector3((i - 1) * spacing, 0, -absf(i - 1) * 0.5)
			c.rotation.y = -(i - 1) * 0.35
		add_child(c, false, Node.INTERNAL_MODE_BACK)
		_chests.append(c)
		var mk := MeshKit.new()
		var wood := colors[i]
		var band := Color(1.0, 0.82, 0.35)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)), Vector3(1.0, 0.6, 0.7), wood)
		for x: float in [-0.35, 0.35]:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.3, 0)), Vector3(0.1, 0.62, 0.72), band)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.48, 0.36)), Vector3(0.2, 0.22, 0.05), band)
		var mi := MeshInstance3D.new()
		mi.mesh = mk.commit()
		c.add_child(mi)
		var lid := Node3D.new()
		lid.position = Vector3(0, 0.6, -0.35)
		c.add_child(lid)
		var lk := MeshKit.new()
		lk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0.35)), Vector3(1.02, 0.24, 0.72), wood.lightened(0.1))
		lk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0.35)), Vector3(0.12, 0.02, 0.74), band)
		var li := MeshInstance3D.new()
		li.mesh = lk.commit()
		lid.add_child(li)
		_lids.append(lid)
		var body := StaticBody3D.new()
		body.collision_layer = Layers.PLATFORM
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.0, 0.85, 0.7)
		cs.shape = bs
		cs.position.y = 0.42
		body.add_child(cs)
		c.add_child(body)
		if Engine.is_editor_hint():
			continue
		var glow := OmniLight3D.new()
		# Mobile renders at most 8 omni lights per mesh: fade small lights out
		# with distance so only nearby ones count against the big terrain/sea meshes.
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 24.0
		glow.distance_fade_length = 6.0
		glow.light_color = band
		glow.light_energy = 0.8
		glow.omni_range = 2.5
		glow.position.y = 1.0
		c.add_child(glow)
		var area := Area3D.new()
		area.collision_layer = 0
		area.collision_mask = Layers.PLAYER
		area.monitorable = false
		var acs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 0.95
		acs.shape = sp
		acs.position.y = 0.5
		area.add_child(acs)
		c.add_child(area)
		var idx := i
		area.body_entered.connect(func(b: Node) -> void:
			if b is KittenPlayer:
				# Deferred: adding the yarn's Area3D inside a physics callback is refused.
				pick.call_deferred(idx, b as KittenPlayer))
	if not Engine.is_editor_hint():
		items = OutfitCatalog.roll(3, Game.owned)


func is_open() -> bool:
	return _picked >= 0


func pick(i: int, player: KittenPlayer) -> void:
	if _picked >= 0 or items.size() < 3:
		return
	_picked = i
	if signature != "" and not Game.owned.has(signature) and not OutfitCatalog.get_item(signature).is_empty():
		var other := items.find(signature)
		if other >= 0:
			items[other] = items[i]
		items[i] = signature
	_open_lid(i)
	RewardPop.spawn(get_tree().current_scene, _chests[i].global_position + Vector3.UP * 0.8, items[i], player)
	if not Game.has_flag(flag):
		Game.set_flag(flag)
		var yarn := GoldenYarn.new()
		yarn.pickable = false
		_chests[i].add_child(yarn)
		yarn.position = Vector3(0, 1.0, 0)
		yarn.credit()
		get_tree().create_timer(2.2).timeout.connect(func() -> void:
			if is_instance_valid(yarn) and is_instance_valid(player):
				yarn.take(player))
	player.celebrate()
	opened.emit()
	# Then peek inside the other two.
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		for k in 3:
			if k != i:
				_open_lid(k)
				RewardPop.spawn(get_tree().current_scene, _chests[k].global_position + Vector3.UP * 0.8, items[k], player, true))
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void: visible = false))


func _open_lid(i: int) -> void:
	var tw := create_tween()
	tw.tween_property(_lids[i], "rotation:x", -1.9, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("pop", _chests[i].global_position, 0.8 + i * 0.1)
