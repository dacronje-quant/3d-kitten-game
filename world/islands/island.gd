@tool
class_name Island
extends Node3D
## The root of one island scene (Beach Bay, Mushroom Forest...). The hub
## streams it in when she swims or flies close and frees it again far away.
##
## It marks the island as visited (so cannons can fly back to it), tells the
## HUD which island's yarn to count, unlocks the island's reward when its
## chest opens, and for floating islands (Sky Castle) catches falls.

@export var island_id := "beach_bay"
@export var title := "Beach Bay"
## Save flag set when the island's treasure chest opens (an ability or a ride).
@export var reward_flag := ""
## Rough size, for "she's on this island".
@export var radius := 40.0
## Floating island: falling this far below its ground respawns her.
@export var floating := false
## Local height of the ground (floating islands sit high up).
@export var ground_y := 0.0
@export var void_depth := 14.0

var _on := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var land := landing()
	var terrain := get_node_or_null("Terrain") as IslandTerrain
	if terrain:
		if land:
			land.position.y = _ground(terrain, land.position) + 0.1
		# Props marked "snap" stand on the ground wherever the terrain put it.
		for c in get_children():
			if c is Node3D and c.get_meta("snap", false):
				(c as Node3D).position.y = _ground(terrain, (c as Node3D).position)
	for climb in find_children("*", "ClimbPath", true, false):
		var chest := (climb as ClimbPath).chest()
		if chest:
			chest.opened.connect(_on_chest_opened)
		var trio := (climb as ClimbPath).trio()
		if trio:
			trio.opened.connect(_on_chest_opened)


func _ground(terrain: IslandTerrain, p: Vector3) -> float:
	return terrain.position.y + terrain.height_at(p.x - terrain.position.x, p.z - terrain.position.z)


## Where dolphins and cannons drop her off (faces inland).
func landing() -> Node3D:
	return get_node_or_null("Landing") as Node3D


func landing_transform() -> Transform3D:
	var l := landing()
	return l.global_transform if l else global_transform


func main_climb() -> ClimbPath:
	for climb in find_children("*", "ClimbPath", true, false):
		if (climb as ClimbPath).reward != 1:
			return climb
	return null


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	if p == null:
		return
	var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
	var on := d < radius * 1.25 and p.global_position.y > global_position.y - 30.0
	if on and not _on:
		Game.current_island = island_id
		if not Game.has_flag("visited_" + island_id):
			Game.set_flag("visited_" + island_id)
	elif not on and _on and Game.current_island == island_id:
		Game.current_island = "sea"
	_on = on
	if floating:
		p.void_level = global_position.y + ground_y - void_depth if on else -INF


func _on_chest_opened() -> void:
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	if p:
		p.clear_checkpoint()
	if reward_flag != "":
		Game.set_flag(reward_flag)
