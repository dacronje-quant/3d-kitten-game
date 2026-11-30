@tool
class_name Landmark
extends Node3D
## Base class for an island's tall landmark (Home Meadow's giant oak, Beach Bay's
## sandcastle, Mushroom Forest's giant mushroom, ...). A ClimbPath spirals up
## around any Landmark, so each island only has to describe its solid shape:
##
##   climb_radius(h)  how far the solid core reaches out at local height h
##   climb_top        local height of the top deck where the treasure waits
##
## The follow camera also uses landmarks: near one it swings round to look
## from the outside in, so the trunk or tower never hides the kitten.

@export var climb_top := 18.0
## Radius of the top deck, measured from the axis.
@export var deck_radius := 5.0
## The camera's "look from outside" helper is active within this radius.
@export var camera_radius := 14.0


func _enter_tree() -> void:
	add_to_group("landmarks")


## Solid radius of the landmark at local height `h` (override per landmark).
func climb_radius(_h: float) -> float:
	return 1.5


## The wall's radius right at deck height (the deck ring's inner edge):
## climb_radius() looks a little above and below, which would catch an
## overhang above the deck and leave a gap she can fall through.
func deck_inner_radius() -> float:
	return climb_radius(climb_top)


## World-space point on the axis at the height of `world_pos`.
func axis_point(world_pos: Vector3) -> Vector3:
	return Vector3(global_position.x, world_pos.y, global_position.z)


func local_height(world_pos: Vector3) -> float:
	return world_pos.y - global_position.y
