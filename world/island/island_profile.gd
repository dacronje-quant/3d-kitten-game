@tool
class_name IslandProfile
extends Resource
## The shape and colours of one island, as data (like KittenBreed for kittens).
## IslandTerrain turns this into a mesh plus collision.

@export var radius := 42.0
## Squash the island into an oval (x, z).
@export var stretch := Vector2(1.0, 0.85)
@export var plateau_height := 3.0
@export var hill_height := 1.2
@export var hill_scale := 0.035
@export var coast_noise := 0.14
@export var sea_depth := -7.0
@export var seed := 7

@export_group("Colours")
@export var grass_color := Color(0.42, 0.68, 0.32)
@export var grass_color_2 := Color(0.6, 0.78, 0.36)
@export var sand_color := Color(0.96, 0.86, 0.62)
@export var rock_color := Color(0.62, 0.58, 0.55)
@export var path_color := Color(0.82, 0.68, 0.48)
@export var seabed_color := Color(0.5, 0.72, 0.66)

@export_group("Shaping")
## Spots flattened to the plateau height: (x, z, radius, height offset).
@export var flat_zones: Array[Vector4] = []
## Dirt paths as polylines of (x, z) points.
@export var paths: Array[PackedVector2Array] = []
@export var path_width := 1.6
