@tool
class_name LadderClimb
extends Interactable
## The foot of a Wizard's Tower ladder. Walk into it and she climbs up the
## truss by herself (no button needed), then hops forward onto the ledge at
## the top. Jump lets go and drops her back down.

const CLIMB_SPEED := 2.6

## How far up the ladder goes.
@export var height := 3.5
## Which way she faces while climbing (horizontal, toward the ledge).
@export var face := Vector3.FORWARD

var _y := 0.0


func _init() -> void:
	auto_start = true
	icon = Icon.PAW
	active_icon = Icon.PAW
	zone_radius = 0.6
	zone_height = 1.4
	prompt_height = 1.2


func begin(p: KittenPlayer) -> void:
	_y = clampf(p.global_position.y - global_position.y, 0.0, height)
	Sfx.play("click", global_position, 1.2)


func drive(p: KittenPlayer, delta: float) -> void:
	_y += CLIMB_SPEED * delta
	var f := Vector3(face.x, 0.0, face.z).normalized()
	p.global_position = global_position - f * 0.36 + Vector3.UP * _y
	p.velocity = Vector3.ZERO
	p.set_facing(atan2(f.x, f.z))
	# Paws up the rungs: lean back a little and keep walking.
	p.kitten.rotation = Vector3(-0.85, atan2(f.x, f.z), 0.0)
	p.kitten.anim = Kitten.Anim.WALK
	if _y >= height + 0.15:
		# Over the top and onto the ledge.
		p.end_activity(f * 3.2 + Vector3.UP * 4.2)


func on_jump(p: KittenPlayer) -> void:
	var f := Vector3(face.x, 0.0, face.z).normalized()
	p.end_activity(-f * 2.5 + Vector3.UP * 3.0)


func on_action(_p: KittenPlayer) -> void:
	pass


func on_cancel(p: KittenPlayer) -> void:
	on_jump(p)
