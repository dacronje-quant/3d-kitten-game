@tool
class_name MusicPath
extends Node3D
## Rainbow stepping tiles that play a marimba note each time she steps on one,
## so running along the path plays a tune. The tiles follow `points` (local
## x, z); each sits on the terrain.

@export var terrain: IslandTerrain
@export var points: PackedVector3Array = PackedVector3Array():
	set(v):
		points = v
		_queue()
@export var tile_radius := 0.72
@export var colors: Array[Color] = [Color(1.0, 0.45, 0.5), Color(1.0, 0.65, 0.35), Color(1.0, 0.88, 0.35), Color(0.55, 0.88, 0.45), Color(0.4, 0.8, 0.95), Color(0.45, 0.6, 1.0), Color(0.72, 0.55, 1.0), Color(1.0, 0.6, 0.85)]

## How many notes have been played (for tests).
var notes_played := 0
var _tiles: Array[Node3D] = []
var _bump: PackedFloat32Array = PackedFloat32Array()
var _current := -1
var _pending := false


func _ready() -> void:
	if terrain and not terrain.is_node_ready():
		await terrain.ready
	_build()


func _queue() -> void:
	if not is_inside_tree() or _pending:
		return
	_pending = true
	(func() -> void:
		_pending = false
		_build()).call_deferred()


func _ground(p: Vector3) -> float:
	if terrain == null:
		return p.y
	var w := global_transform * Vector3(p.x, 0, p.z)
	var local := terrain.global_transform.affine_inverse() * w
	var h := terrain.height_at(local.x, local.z)
	return (global_transform.affine_inverse() * (terrain.global_transform * Vector3(local.x, h, local.z))).y


func _build() -> void:
	for t in _tiles:
		if is_instance_valid(t):
			t.queue_free()
	_tiles.clear()
	_bump = PackedFloat32Array()
	for i in points.size():
		var p := points[i]
		var mk := MeshKit.new()
		mk.jitter = 0.02
		var col: Color = colors[i % colors.size()]
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.25, 0)), tile_radius, tile_radius * 0.96, 0.32, 18, col.darkened(0.25), true, 1, col)
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0)), tile_radius * 0.55, tile_radius * 0.55, 0.01, 14, col.lightened(0.35), false)
		var mi := MeshInstance3D.new()
		mi.mesh = mk.commit()
		# It lies along the slope, so that no edge of it is under the ground.
		var r := tile_radius * 0.8
		var west := _ground(p + Vector3.LEFT * r)
		var east := _ground(p + Vector3.RIGHT * r)
		var north := _ground(p + Vector3.FORWARD * r)
		var south := _ground(p + Vector3.BACK * r)
		mi.basis = Basis(Quaternion(Vector3.UP, Vector3(west - east, r * 2.0, north - south).normalized()))
		mi.position = Vector3(p.x, (west + east + north + south) * 0.25, p.z)
		add_child(mi, false, Node.INTERNAL_MODE_BACK)
		_tiles.append(mi)
		_bump.append(0.0)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for i in _tiles.size():
		if _bump[i] > 0.0:
			_bump[i] = maxf(0.0, _bump[i] - delta * 3.0)
			var s := sin(_bump[i] * PI)
			_tiles[i].scale = Vector3(1.0 + s * 0.15, 1.0 + s * 0.8, 1.0 + s * 0.15)
	var player := get_tree().get_first_node_in_group("player") as KittenPlayer
	if player == null or not player.is_on_floor():
		return
	var here := -1
	for i in _tiles.size():
		var t := _tiles[i].global_position
		var d := Vector2(player.global_position.x - t.x, player.global_position.z - t.z).length()
		if d < tile_radius and absf(player.global_position.y - t.y) < 0.6:
			here = i
			break
	if here != _current:
		_current = here
		if here >= 0:
			Sfx.note(here, _tiles[here].global_position)
			notes_played += 1
			_bump[here] = 1.0
