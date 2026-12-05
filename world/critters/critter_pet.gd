class_name CritterPet
extends Interactable
## A found critter's heart bubble: tap it and she sits down facing her friend and pets
## it; it wiggles, calls and puffs hearts.

var critter: Critter
var _t := 0.0


func _init() -> void:
	icon = Icon.HEART
	active_icon = Icon.HEART
	zone_height = 2.0
	prompt_label = "Pet"


func can_use(_p: KittenPlayer) -> bool:
	return rider == null and critter != null and critter.found()


func begin(p: KittenPlayer) -> void:
	_t = 0.0
	critter.petted()
	p.face_toward(critter.global_position)
	p.kitten.anim = Kitten.Anim.SIT
	p.kitten.set_face(Kitten.Face.HAPPY, 2.6)


func drive(p: KittenPlayer, delta: float) -> void:
	_t += delta
	p.face_toward(critter.global_position)
	p.kitten.anim = Kitten.Anim.SIT
	if _t > 2.2:
		p.end_activity()
