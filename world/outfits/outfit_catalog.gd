class_name OutfitCatalog
extends RefCounted
## Every outfit item she can win: hats, glasses and eye patches, scarves and
## collars, wings and capes, plus special coats. Items are generated from a
## list of shapes times colourways, so the catalog is big (130+) but tiny on
## disk, and the same id always means the same item.
##
## An item is a Dictionary: {id, name, slot, shape, colors: [a, b], rarity}.

enum Slot { HAT, FACE, MOUTH, NECK, BACK, PAWS, COAT }
enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

const SLOT_NAMES := ["hat", "face", "mouth", "neck", "back", "paws", "coat"]
const RARITY_COLORS: Array[Color] = [Color(0.75, 0.85, 1.0), Color(0.45, 0.75, 1.0), Color(0.75, 0.45, 1.0), Color(1.0, 0.8, 0.3)]
## Chance weights when a chest rolls an item.
const RARITY_WEIGHTS := [10.0, 5.0, 2.0, 0.7]

const COLORWAYS := {
	"Cherry": [Color(0.92, 0.3, 0.35), Color(1, 1, 1)],
	"Bubblegum": [Color(1.0, 0.6, 0.78), Color(1.0, 0.95, 0.98)],
	"Sky": [Color(0.45, 0.7, 1.0), Color(1, 1, 1)],
	"Mint": [Color(0.55, 0.9, 0.75), Color(1.0, 0.98, 0.9)],
	"Lavender": [Color(0.72, 0.6, 1.0), Color(1.0, 0.92, 0.6)],
	"Sunny": [Color(1.0, 0.82, 0.3), Color(0.95, 0.5, 0.3)],
	"Midnight": [Color(0.2, 0.22, 0.35), Color(0.95, 0.85, 0.4)],
	"Leafy": [Color(0.4, 0.72, 0.38), Color(0.95, 0.85, 0.5)],
	"Peach": [Color(1.0, 0.72, 0.55), Color(1, 1, 1)],
	"Golden": [Color(1.0, 0.8, 0.3), Color(1.0, 0.95, 0.7)],
	"Silver": [Color(0.82, 0.84, 0.9), Color(0.6, 0.75, 1.0)],
	"Rose": [Color(0.95, 0.55, 0.6), Color(1.0, 0.85, 0.75)],
	"Ocean": [Color(0.2, 0.55, 0.75), Color(0.8, 0.95, 1.0)],
	"Coal": [Color(0.15, 0.14, 0.16), Color(0.85, 0.2, 0.25)],
	"Pumpkin": [Color(0.96, 0.48, 0.12), Color(0.24, 0.62, 0.24)],
	"Spooky": [Color(0.48, 0.20, 0.78), Color(1.0, 0.56, 0.14)],
	"Pastel": [Color(1.0, 0.78, 0.90), Color(0.70, 0.95, 0.88)],
	"Rainbow": [Color(1.0, 0.45, 0.60), Color(0.45, 0.82, 1.0)],
}

## [shape, title, slot, rarity, colourways]
const SHAPES := [
	["beanie", "Beanie", Slot.HAT, Rarity.COMMON, ["Cherry", "Sky", "Mint", "Bubblegum", "Sunny"]],
	["cap", "Cap", Slot.HAT, Rarity.COMMON, ["Cherry", "Sky", "Leafy", "Midnight"]],
	["party_hat", "Party Hat", Slot.HAT, Rarity.COMMON, ["Bubblegum", "Sky", "Sunny", "Mint"]],
	["beret", "Beret", Slot.HAT, Rarity.COMMON, ["Cherry", "Lavender", "Midnight"]],
	["bow", "Bow", Slot.HAT, Rarity.COMMON, ["Bubblegum", "Cherry", "Sky", "Lavender", "Golden"]],
	["flower_crown", "Flower Crown", Slot.HAT, Rarity.RARE, ["Bubblegum", "Sunny", "Lavender", "Mint"]],
	["top_hat", "Top Hat", Slot.HAT, Rarity.RARE, ["Midnight", "Cherry", "Lavender"]],
	["chef_hat", "Chef Hat", Slot.HAT, Rarity.COMMON, ["Silver"]],
	["cowboy_hat", "Cowboy Hat", Slot.HAT, Rarity.RARE, ["Peach", "Midnight", "Bubblegum"]],
	["sun_hat", "Sun Hat", Slot.HAT, Rarity.COMMON, ["Sunny", "Bubblegum", "Mint"]],
	["pirate_hat", "Pirate Hat", Slot.HAT, Rarity.RARE, ["Coal", "Midnight", "Cherry"]],
	["wizard_hat", "Wizard Hat", Slot.HAT, Rarity.EPIC, ["Lavender", "Midnight", "Sky"]],
	["witch_hat", "Witch Hat", Slot.HAT, Rarity.EPIC, ["Midnight", "Lavender", "Leafy"]],
	["crown", "Crown", Slot.HAT, Rarity.EPIC, ["Golden", "Silver", "Rose"]],
	["tiara", "Tiara", Slot.HAT, Rarity.RARE, ["Silver", "Golden", "Bubblegum"]],
	["bunny_ears", "Bunny Ears", Slot.HAT, Rarity.RARE, ["Bubblegum", "Silver", "Coal", "Pastel", "Sunny"]],
	["antlers", "Antlers", Slot.HAT, Rarity.EPIC, ["Peach", "Cherry", "Sky", "Mint", "Sunny"]],
	["halo", "Halo", Slot.HAT, Rarity.LEGENDARY, ["Golden", "Sky"]],
	["propeller", "Propeller Cap", Slot.HAT, Rarity.RARE, ["Sunny", "Sky", "Cherry"]],
	["viking", "Viking Helmet", Slot.HAT, Rarity.EPIC, ["Silver", "Golden"]],
	["headphones", "Headphones", Slot.HAT, Rarity.RARE, ["Bubblegum", "Midnight", "Mint"]],
	["santa_hat", "Santa Hat", Slot.HAT, Rarity.RARE, ["Cherry", "Mint"]],
	["pumpkin_hat", "Pumpkin Hat", Slot.HAT, Rarity.RARE, ["Pumpkin", "Spooky", "Golden"]],
	["ghost_hood", "Little Ghost", Slot.HAT, Rarity.RARE, ["Silver", "Lavender", "Spooky"]],
	["devil_horns", "Imp Horns", Slot.HAT, Rarity.EPIC, ["Cherry", "Spooky", "Coal"]],
	["easter_bonnet", "Easter Bonnet", Slot.HAT, Rarity.RARE, ["Pastel", "Sunny", "Bubblegum"]],
	["frog_hat", "Frog Hat", Slot.HAT, Rarity.COMMON, ["Leafy", "Mint", "Bubblegum"]],
	["mushroom_hat", "Toadstool Hat", Slot.HAT, Rarity.RARE, ["Cherry", "Lavender", "Sunny", "Sky"]],
	["astronaut_helmet", "Space Bubble", Slot.HAT, Rarity.LEGENDARY, ["Silver", "Sky", "Bubblegum"]],
	["unicorn_horn", "Unicorn Horn", Slot.HAT, Rarity.EPIC, ["Pastel", "Golden", "Lavender", "Bubblegum"]],
	["sushi_hat", "Sushi Roll", Slot.HAT, Rarity.RARE, ["Peach", "Sunny", "Cherry"]],
	["ducky_hat", "Rubber Ducky", Slot.HAT, Rarity.RARE, ["Sunny", "Bubblegum", "Sky"]],
	["cat_ear_beanie", "Double Cat Ears", Slot.HAT, Rarity.COMMON, ["Bubblegum", "Midnight", "Mint", "Peach"]],
	["round_glasses", "Round Glasses", Slot.FACE, Rarity.COMMON, ["Midnight", "Golden", "Cherry"]],
	["star_glasses", "Star Glasses", Slot.FACE, Rarity.RARE, ["Bubblegum", "Sunny", "Sky"]],
	["heart_glasses", "Heart Glasses", Slot.FACE, Rarity.RARE, ["Cherry", "Bubblegum", "Lavender"]],
	["sunglasses", "Sunglasses", Slot.FACE, Rarity.COMMON, ["Coal", "Sky", "Golden"]],
	["monocle", "Monocle", Slot.FACE, Rarity.EPIC, ["Golden", "Silver"]],
	["eye_patch", "Pirate Patch", Slot.FACE, Rarity.RARE, ["Coal", "Cherry", "Midnight"]],
	["goggles", "Goggles", Slot.FACE, Rarity.RARE, ["Peach", "Sky"]],
	["mask", "Hero Mask", Slot.FACE, Rarity.EPIC, ["Cherry", "Midnight", "Lavender"]],
	["cat_eye_glasses", "Cat-Eye Glasses", Slot.FACE, Rarity.RARE, ["Cherry", "Bubblegum", "Midnight", "Golden"]],
	["pumpkin_shades", "Pumpkin Shades", Slot.FACE, Rarity.RARE, ["Pumpkin", "Spooky"]],
	["mustache", "Dapper Mustache", Slot.FACE, Rarity.COMMON, ["Coal", "Golden", "Peach", "Silver"]],
	["blush_stickers", "Star Stickers", Slot.FACE, Rarity.COMMON, ["Bubblegum", "Sunny", "Lavender", "Rainbow"]],
	["butterfly_mask", "Masquerade Mask", Slot.FACE, Rarity.EPIC, ["Lavender", "Golden", "Midnight", "Rose"]],
	["rose", "Rose", Slot.MOUTH, Rarity.RARE, ["Cherry", "Bubblegum", "Golden", "Midnight"]],
	["fish_snack", "Fish Treat", Slot.MOUTH, Rarity.COMMON, ["Sky", "Sunny", "Peach", "Golden"]],
	["lollipop", "Swirl Lollipop", Slot.MOUTH, Rarity.COMMON, ["Rainbow", "Bubblegum", "Mint", "Spooky"]],
	["pumpkin_bucket", "Candy Bucket", Slot.MOUTH, Rarity.EPIC, ["Pumpkin", "Spooky"]],
	["carrot", "Easter Carrot", Slot.MOUTH, Rarity.COMMON, ["Pumpkin", "Pastel"]],
	["love_letter", "Love Letter", Slot.MOUTH, Rarity.RARE, ["Cherry", "Bubblegum", "Lavender", "Golden"]],
	["clover", "Lucky Clover", Slot.MOUTH, Rarity.COMMON, ["Leafy", "Mint", "Golden"]],
	["candy_cane", "Candy Cane", Slot.MOUTH, Rarity.RARE, ["Cherry", "Mint", "Bubblegum"]],
	["mini_wand", "Fairy Wand", Slot.MOUTH, Rarity.EPIC, ["Golden", "Bubblegum", "Sky", "Lavender"]],
	["yarn_mouth", "Mini Yarn", Slot.MOUTH, Rarity.COMMON, ["Sunny", "Bubblegum", "Sky", "Mint"]],
	["scarf", "Scarf", Slot.NECK, Rarity.COMMON, ["Cherry", "Sky", "Mint", "Sunny", "Lavender"]],
	["bow_tie", "Bow Tie", Slot.NECK, Rarity.COMMON, ["Cherry", "Midnight", "Sky", "Bubblegum"]],
	["bell_collar", "Bell Collar", Slot.NECK, Rarity.COMMON, ["Cherry", "Sky", "Bubblegum", "Mint"]],
	["bandana", "Bandana", Slot.NECK, Rarity.COMMON, ["Cherry", "Ocean", "Leafy"]],
	["pearls", "Pearl Necklace", Slot.NECK, Rarity.EPIC, ["Silver", "Bubblegum"]],
	["ruff", "Fancy Ruff", Slot.NECK, Rarity.RARE, ["Silver", "Lavender"]],
	["lei", "Flower Lei", Slot.NECK, Rarity.RARE, ["Bubblegum", "Sunny", "Lavender"]],
	["heart_locket", "Heart Locket", Slot.NECK, Rarity.RARE, ["Golden", "Rose", "Silver", "Bubblegum"]],
	["star_pendant", "Star Necklace", Slot.NECK, Rarity.RARE, ["Golden", "Lavender", "Sky", "Midnight"]],
	["gem_necklace", "Royal Gems", Slot.NECK, Rarity.EPIC, ["Rose", "Sky", "Lavender", "Golden"]],
	["bat_collar", "Spooky Collar", Slot.NECK, Rarity.RARE, ["Spooky", "Coal", "Cherry"]],
	["gold_chain", "Bling Chain", Slot.NECK, Rarity.EPIC, ["Golden", "Silver"]],
	["easter_collar", "Egg Garland", Slot.NECK, Rarity.RARE, ["Pastel", "Sunny", "Mint"]],
	["rainbow_collar", "Rainbow Collar", Slot.NECK, Rarity.LEGENDARY, ["Rainbow"]],
	["fairy_wings", "Fairy Wings", Slot.BACK, Rarity.EPIC, ["Bubblegum", "Sky", "Mint", "Lavender", "Golden", "Rainbow"]],
	["angel_wings", "Angel Wings", Slot.BACK, Rarity.LEGENDARY, ["Silver", "Golden"]],
	["bat_wings", "Bat Wings", Slot.BACK, Rarity.EPIC, ["Midnight", "Lavender"]],
	["butterfly_wings", "Butterfly Wings", Slot.BACK, Rarity.EPIC, ["Sunny", "Sky", "Bubblegum"]],
	["cape", "Cape", Slot.BACK, Rarity.RARE, ["Cherry", "Midnight", "Lavender", "Golden"]],
	["backpack", "Backpack", Slot.BACK, Rarity.COMMON, ["Cherry", "Sky", "Mint", "Sunny"]],
	["tutu", "Tutu", Slot.BACK, Rarity.RARE, ["Bubblegum", "Lavender", "Sky"]],
	["sweater", "Cozy Sweater", Slot.BACK, Rarity.COMMON, ["Cherry", "Sky", "Mint", "Sunny", "Lavender"]],
	["jetpack", "Toy Jetpack", Slot.BACK, Rarity.EPIC, ["Silver", "Cherry"]],
	["shell", "Turtle Shell", Slot.BACK, Rarity.RARE, ["Leafy", "Ocean"]],
	["pumpkin_cape", "Pumpkin Cloak", Slot.BACK, Rarity.EPIC, ["Pumpkin", "Spooky"]],
	["easter_basket", "Easter Basket", Slot.BACK, Rarity.RARE, ["Pastel", "Sunny", "Peach"]],
	["dragon_wings", "Dragon Wings", Slot.BACK, Rarity.LEGENDARY, ["Cherry", "Midnight", "Leafy", "Golden", "Spooky"]],
	["hoodie", "Cozy Hoodie", Slot.BACK, Rarity.COMMON, ["Sky", "Bubblegum", "Mint", "Lavender", "Coal"]],
	["sundress", "Fairy Sundress", Slot.BACK, Rarity.RARE, ["Bubblegum", "Pastel", "Sunny", "Sky", "Lavender"]],
	["rainbow_cloud", "Rainbow Cloud", Slot.BACK, Rarity.LEGENDARY, ["Rainbow", "Pastel", "Sky"]],
	["guitar", "Star Guitar", Slot.BACK, Rarity.EPIC, ["Cherry", "Sky", "Sunny", "Bubblegum", "Midnight"]],
	["shark_fin", "Shark Fin", Slot.BACK, Rarity.RARE, ["Ocean", "Sky", "Bubblegum", "Midnight"]],
	["sneakers", "Paw Sneakers", Slot.PAWS, Rarity.COMMON, ["Cherry", "Sky", "Mint", "Bubblegum", "Sunny", "Coal"]],
	["rain_boots", "Rain Boots", Slot.PAWS, Rarity.COMMON, ["Sunny", "Cherry", "Sky", "Mint", "Bubblegum"]],
	["fairy_slippers", "Fairy Slippers", Slot.PAWS, Rarity.RARE, ["Bubblegum", "Lavender", "Sky", "Golden", "Pastel"]],
	["cowboy_boots", "Cowboy Boots", Slot.PAWS, Rarity.RARE, ["Peach", "Cherry", "Midnight", "Bubblegum"]],
	["roller_skates", "Roller Skates", Slot.PAWS, Rarity.EPIC, ["Bubblegum", "Sky", "Sunny", "Mint", "Rainbow"]],
	["pumpkin_booties", "Pumpkin Booties", Slot.PAWS, Rarity.RARE, ["Pumpkin", "Spooky"]],
	["bunny_slippers", "Bunny Slippers", Slot.PAWS, Rarity.RARE, ["Pastel", "Silver", "Bubblegum", "Sunny"]],
	["snow_boots", "Snow Boots", Slot.PAWS, Rarity.COMMON, ["Cherry", "Sky", "Peach", "Lavender", "Coal"]],
]

## Special coats (KittenBreed.SkinType values) with distinct icon palettes.
const COATS := [
	["galaxy", "Galaxy Coat", 1, Rarity.LEGENDARY, [Color(0.18, 0.14, 0.42), Color(1.0, 0.92, 0.55)]],
	["rainbow", "Rainbow Coat", 2, Rarity.LEGENDARY, [Color(1.0, 0.45, 0.5), Color(0.45, 0.65, 1.0)]],
	["golden", "Golden Coat", 3, Rarity.EPIC, [Color(1.0, 0.8, 0.25), Color(1.0, 0.97, 0.78)]],
	["glow", "Glow Coat", 4, Rarity.EPIC, [Color(0.2, 0.95, 0.85), Color(0.8, 1.0, 0.98)]],
	["candy", "Candy Coat", 5, Rarity.RARE, [Color(1.0, 0.62, 0.82), Color(0.58, 0.95, 0.85)]],
	["snowflake", "Snowflake Coat", 6, Rarity.RARE, [Color(0.52, 0.8, 1.0), Color(0.96, 0.99, 1.0)]],
	["sparkle", "Magic Sparkle Coat", 7, Rarity.LEGENDARY, [Color(0.75, 0.52, 1.0), Color(1.0, 0.92, 0.55)]],
]

static var _items: Array[Dictionary] = []
static var _by_id: Dictionary = {}


static func items() -> Array[Dictionary]:
	if _items.is_empty():
		for sh in SHAPES:
			for cw: String in sh[4]:
				var label: String = sh[1]
				var item_name: String = label if label.begins_with(cw + " ") else "%s %s" % [cw, label]
				var item := {"id": "%s_%s" % [sh[0], cw.to_lower()], "name": item_name, "slot": sh[2],
					"shape": sh[0], "colors": COLORWAYS[cw], "rarity": sh[3]}
				_items.append(item)
		for c in COATS:
			_items.append({"id": "coat_" + c[0], "name": c[1], "slot": Slot.COAT, "shape": "coat_" + c[0], "skin": c[2],
				"colors": c[4], "rarity": c[3]})
		for it in _items:
			_by_id[it.id] = it
	return _items


static func get_item(id: String) -> Dictionary:
	items()
	return _by_id.get(id, {})


static func count() -> int:
	return items().size()


## Picks `n` different items she doesn't own yet (rarer ones are rarer).
static func roll(n: int, owned: Dictionary, rng: RandomNumberGenerator = null) -> Array[String]:
	var pool: Array[Dictionary] = []
	for it in items():
		if not owned.has(it.id):
			pool.append(it)
	if pool.is_empty():
		pool = items().duplicate()
	var out: Array[String] = []
	var r := rng if rng else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	if pool.size() < n:
		# Nearly everything owned: top up with owned items so a pick-one
		# chest always has its three.
		for it in items():
			if owned.has(it.id) and pool.size() < n + 4:
				pool.append(it)
	for k in n:
		if pool.is_empty():
			break
		var total := 0.0
		for it in pool:
			total += RARITY_WEIGHTS[it.rarity]
		var pick := r.randf() * total
		for i in pool.size():
			pick -= RARITY_WEIGHTS[pool[i].rarity]
			if pick <= 0.0 or i == pool.size() - 1:
				out.append(pool[i].id)
				pool.remove_at(i)
				break
	return out
