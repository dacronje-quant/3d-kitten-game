@tool
class_name Interactable
extends Area3D
## Something cosy to do: sit on a swing, sleep in bed, change coat at the mirror.
##
## Walking into its area shows a bobbing paw bubble above it and turns the big
## action button into its icon (no reading needed). Tapping that button (or F /
## gamepad X) starts it. While it runs, the player hands over control: the
## activity's `drive()` places and poses her every physics frame until it calls
## `player.end_activity()`.
##
## Subclasses override begin / drive / finish and, optionally, on_jump / on_action.

enum Icon { PAW, SWING, SLIDE, SLEEP, SIT, EAT, MIRROR, SPIN, CANNON, MUSIC, WAKE, BALL, PUSH, BOOK, GIFT, HANGER, LEVER, HEART, DASH, LANTERN, TROPHY, BRAID, HORN, CAT }

@export var icon: Icon = Icon.PAW
## Words on the gamepad prompt ("X  Re-roll Tower"); empty = a name from the icon.
@export var prompt_label := ""
## Icon on the action button while the activity runs (tap it to stop / push).
@export var active_icon: Icon = Icon.PAW
## Height of the paw bubble above the node.
@export var prompt_height := 1.8
## Size of the "walk in here" zone.
@export var zone_radius := 1.3:
	set(v):
		zone_radius = v
		_update_shape()
@export var zone_height := 2.0:
	set(v):
		zone_height = v
		_update_shape()
## Where the zone sits relative to the node (e.g. down at a swing's seat).
@export var zone_offset := Vector3.ZERO:
	set(v):
		zone_offset = v
		_update_shape()
## Starts as soon as she walks in (slides), instead of waiting for a tap.
@export var auto_start := false

## The player using it right now.
var rider: KittenPlayer
## A full-screen picker (Cat School classes, sea friends): while it's open the
## D-pad steers its buttons instead of flipping day / night.
var is_menu := false
var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	_shape = CollisionShape3D.new()
	_shape.set_meta("_zone", true)
	add_child(_shape, false, Node.INTERNAL_MODE_BACK)
	_update_shape()
	if Engine.is_editor_hint():
		return
	body_entered.connect(func(b: Node) -> void:
		if b is KittenPlayer:
			(b as KittenPlayer).add_nearby(self))
	body_exited.connect(func(b: Node) -> void:
		if b is KittenPlayer:
			(b as KittenPlayer).remove_nearby(self))


func _exit_tree() -> void:
	# Freed while she stands in it (island unloading): forget it.
	if Engine.is_editor_hint():
		return
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer if is_inside_tree() else null
	if p:
		p.remove_nearby(self)


## Middle of the walk-in zone (world space), for picking the closest one.
func zone_center() -> Vector3:
	return global_transform * zone_offset


func _update_shape() -> void:
	if _shape == null:
		return
	var c := CylinderShape3D.new()
	c.radius = zone_radius
	c.height = zone_height
	_shape.shape = c
	_shape.position = zone_offset + Vector3(0, zone_height * 0.5 - 0.3, 0)


## World position of the paw bubble.
func prompt_position() -> Vector3:
	return global_transform * zone_offset + Vector3.UP * prompt_height


func can_use(_p: KittenPlayer) -> bool:
	return rider == null


## Called once when she starts (rider is already set).
func begin(_p: KittenPlayer) -> void:
	pass


## Called every physics frame while it runs: place and pose her here.
func drive(_p: KittenPlayer, _delta: float) -> void:
	pass


## Called once when it ends (before her own physics resumes).
func finish(_p: KittenPlayer) -> void:
	pass


## Jump pressed while active: by default she hops off forward.
func on_jump(p: KittenPlayer) -> void:
	p.end_activity(p.facing() * 2.5 + Vector3.UP * p.metrics.jump_velocity() * 0.8)


## Action button tapped while active: by default it stops.
func on_action(p: KittenPlayer) -> void:
	p.end_activity(p.facing() * 1.5 + Vector3.UP * 4.0)


## Cancel button (B / Esc) tapped while active: by default behaves like stopping.
func on_cancel(p: KittenPlayer) -> void:
	on_action(p)
