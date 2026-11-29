@tool
class_name SlideRide
extends Interactable
## The mouth of a Slide's chute: walking in starts the ride.

var slide: Slide
var _state := {}


func _init() -> void:
	icon = Icon.SLIDE
	active_icon = Icon.SLIDE
	auto_start = true
	prompt_height = 1.4


func begin(p: KittenPlayer) -> void:
	_state = {"s": 0.0, "v": 3.0}
	Sfx.play("whee", global_position)


func drive(p: KittenPlayer, delta: float) -> void:
	slide.ride_step(p, _state, delta)


## No hopping off mid-slide: jump and tap just do nothing.
func on_jump(_p: KittenPlayer) -> void:
	pass


func on_action(_p: KittenPlayer) -> void:
	pass
