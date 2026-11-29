@tool
class_name RoundaboutPush
extends Interactable
## Tap to give the roundabout a push (a one-tap activity: it ends at once).

var roundabout: Roundabout


func _init() -> void:
	icon = Icon.SPIN
	active_icon = Icon.SPIN


func begin(p: KittenPlayer) -> void:
	roundabout.push()
	p.end_activity()


func _physics_process(_delta: float) -> void:
	if roundabout and not Engine.is_editor_hint():
		global_position = roundabout.global_position
