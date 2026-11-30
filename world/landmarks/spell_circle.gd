class_name SpellCircle
extends Interactable
## The rune circle on the Wizard's Tower's ground floor. Standing in it shows
## the spell-book button; tapping it asks the wizard for a brand-new tower.

var wizard: TowerWizard


func _init() -> void:
	icon = Icon.BOOK
	active_icon = Icon.BOOK
	prompt_label = "Merlin's New Tower"
	zone_radius = 2.4
	zone_height = 2.0
	prompt_height = 2.2


func can_use(p: KittenPlayer) -> bool:
	return rider == null and wizard != null and p.is_on_floor() and not (p.floor_collider() is ClimbPlatform)


func begin(p: KittenPlayer) -> void:
	wizard.reroll()
	p.celebrate()
	(func() -> void:
		if p.activity == self:
			p.end_activity()).call_deferred()
