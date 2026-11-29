class_name PetSpot
extends Interactable
## Walk up to a kitten and tap the heart to pet it: she sits down facing it,
## it purrs with hearts (and roaming kittens follow her for a while).

var npc: NpcKitten
var _t := 0.0


func _init() -> void:
	icon = Icon.HEART
	active_icon = Icon.HEART
	zone_radius = 1.3
	zone_height = 1.8
	prompt_height = 1.7


func can_use(_p: KittenPlayer) -> bool:
	return rider == null and npc != null and npc.visible


func begin(p: KittenPlayer) -> void:
	_t = 0.0
	npc.petted(p)
	p.face_toward(npc.global_position)
	p.kitten.anim = Kitten.Anim.SIT


func drive(p: KittenPlayer, delta: float) -> void:
	_t += delta
	p.face_toward(npc.global_position)
	p.kitten.anim = Kitten.Anim.SIT
	if _t > 2.4:
		p.celebrate()
		p.end_activity()
