class_name CritterRewards
extends RefCounted
## What finding critters gives her besides coins and XP (those are Game.find_critter's):
## a legendary's own item, the milestone items, and a cheer for a whole place found.
## The items pop out of the critter and fly onto her (RewardPop).

## Found this many: this outfit item.
const MILESTONES := {
	5: "cowboy_hat_peach", 10: "goggles_peach", 20: "backpack_mint", 30: "lei_sunny",
	40: "butterfly_wings_sky", 50: "frog_hat_leafy", 75: "heart_locket_golden",
	90: "monocle_golden", 100: "halo_golden",
}
## Found this many: a sea friend.
const RIDES := {60: "seahorse"}
## Bonus coins for every critter of one place.
const PLACE_COINS := 10


## Called a moment after a find, once the pop is on screen.
static func after_find(c: Critter, p: KittenPlayer) -> void:
	var id := c.critter_id
	var n := Game.critters.size()
	var items: Array[String] = []
	var q := CritterSpots.quest(id)
	if q.has("item"):
		items.append(str(q.item))
	if MILESTONES.has(n):
		items.append(str(MILESTONES[n]))
	if RIDES.has(n):
		Game.unlock_ride(str(RIDES[n]), true)
	var place := str(c.info.get("place", ""))
	var here := Game.critter_count(place)
	if here.x == here.y and here.y > 0:
		Game.add_coins(PLACE_COINS)
		Game.toast.emit("badge", "%s: every critter found!" % CritterCatalog.place_name(place))
		Sfx.play("badge", null, 1.0, -3.0)
	var scene := c.get_tree().current_scene
	var from := c.middle() + Vector3.UP * (c.height() * 0.6 + 0.6)
	for i in items.size():
		var item := items[i]
		if Game.owned.has(item) or OutfitCatalog.get_item(item).is_empty():
			continue
		if i == 0:
			RewardPop.spawn(scene, from, item, p)
		else:
			c.get_tree().create_timer(1.8 * i).timeout.connect(func() -> void:
				if is_instance_valid(p) and is_instance_valid(scene):
					RewardPop.spawn(scene, p.global_position + Vector3.UP * 1.6, item, p))
