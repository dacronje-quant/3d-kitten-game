class_name IslandStreamer
extends Node
## Streams the full islands in and out around the hub. Every DistantIsland
## on the horizon with an `island_scene` becomes the real island (terrain,
## landmark, climb, activities) when she comes within `load_radius`, and goes
## back to the cheap silhouette beyond `unload_radius`.

@export var load_radius := 200.0
@export var unload_radius := 290.0
## An island that must stay loaded whatever the distance (a cannon's target).
var pinned := ""

var distant: Array[DistantIsland] = []
var loaded: Dictionary = {}       # island id -> Island
var _pending: Dictionary = {}     # island id -> scene path
var _timer := 0.0


func _ready() -> void:
	add_to_group("island_streamer")
	for n in get_tree().get_nodes_in_group("distant_islands"):
		if n is DistantIsland and (n as DistantIsland).island_scene != "":
			distant.append(n)


func find(id: String) -> DistantIsland:
	for d in distant:
		if d.island_id() == id:
			return d
	return null


## Starts loading an island in the background (e.g. while aiming a cannon).
func preload_island(id: String) -> void:
	if loaded.has(id) or _pending.has(id):
		return
	var d := find(id)
	if d and ResourceLoader.load_threaded_request(d.island_scene) == OK:
		_pending[id] = d.island_scene


## Loads an island right now (cannons and tests). Returns it, or null.
func ensure_loaded(id: String) -> Island:
	if loaded.has(id):
		return loaded[id]
	var d := find(id)
	if d == null:
		return null
	var packed: PackedScene = null
	if _pending.has(id):
		var path: String = _pending[id]
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			packed = ResourceLoader.load_threaded_get(path) as PackedScene
		_pending.erase(id)
	if packed == null:
		packed = load(d.island_scene) as PackedScene
	return _attach(d, packed)


func _attach(d: DistantIsland, packed: PackedScene) -> Island:
	var isl := packed.instantiate() as Island
	d.add_child(isl)
	d.show_silhouette(false)
	loaded[d.island_id()] = isl
	var dn := get_tree().get_first_node_in_group("day_night") as DayNight
	if dn:
		dn.refresh()
	return isl


func _process(delta: float) -> void:
	_timer -= delta
	for id in _pending.keys():
		var path: String = _pending[id]
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_pending.erase(id)
			var d := find(id)
			if d and not loaded.has(id):
				_attach(d, ResourceLoader.load_threaded_get(path))
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_pending.erase(id)
	if _timer > 0.0:
		return
	_timer = 0.5
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var p := player.global_position
	for d in distant:
		var id := d.island_id()
		var dist := Vector2(p.x - d.global_position.x, p.z - d.global_position.z).length()
		if dist < load_radius and not loaded.has(id) and not _pending.has(id):
			if ResourceLoader.load_threaded_request(d.island_scene) == OK:
				_pending[id] = d.island_scene
		elif dist > unload_radius and loaded.has(id):
			var isl: Island = loaded[id]
			var kp := player as KittenPlayer
			if id == pinned or (kp and kp.activity and isl.is_ancestor_of(kp.activity)):
				continue
			if kp:
				# Don't leave her holding a checkpoint on a freed island.
				if kp.checkpoint and isl.is_ancestor_of(kp.checkpoint):
					kp.clear_checkpoint()
				if isl.floating:
					kp.void_level = -INF
			loaded.erase(id)
			isl.queue_free()
			d.show_silhouette(true)
