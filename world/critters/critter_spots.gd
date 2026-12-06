class_name CritterSpots
extends RefCounted
## Where each critter hides, what she has to do to find it, the sound it makes and the
## steps of the ten legendary quests. The book's picture hints are worked out from this
## too, so the rules and the hints never disagree.
##
## "at": where it stands. Home Meadow and the sea use fixed places in the world; the
## other islands are made when she arrives, so their spots are found then:
##   "ground:A:F"   on flat ground, A degrees round from +X, F of the way out to the rim
##   "climb:F"      on a still platform of the landmark's climb, F of the way up
##   "pillar:F"     the same, on a mini climb (the palm, the sea stack, the lollipop...)
##   "near:Class"   beside the first thing of that class (Trampoline, Slide, SwingSet...)
##   "shore:A"      on the beach where the ground meets the sea, A degrees round
##   "water:A"      on the sea just off that beach
##   "landing"      a few steps from where she arrives
##   "sky"          circling high over the island
##   "at:X:Y:Z"     exactly there (Y is where to look down for the ground from)
##   "node:Path:X:Y:Z"  the same, in that node's own space (Home Meadow only)
## "when": "day", "sunset" or "night": the only time it's out (else it sleeps: Zzz).
## "need": what she does nearby to bring it out:
##   ""        nothing: it's out in the open, walk up to it (it must be on screen)
##   "meow"    meow near it          "sit"   sit on a seat near it
##   "nap"     nap in the bed        "play"  play on the slide, swing, trampoline... near it
##   "emote:X" do that emote near it "ride"  come by on a sea friend
##   "quest"   its legendary quest (QUESTS)
## "r": how close she has to be (else worked out from where it is and its size).
## "swim": it swims (or flies) round in a circle this wide.
## "prop": something it sits on that isn't there yet ("flower", "rock", "mound").

const SPOTS := {
	# Home Meadow (world space)
	"ladybug": {"at": "node:Cottage:2.9:1.5:4.2", "prop": "flower", "r": 1.6},
	"bunny": {"at": "at:27.5:8:2.5"},
	"duck": {"at": "at:6.5:-0.32:36.5", "when": "day", "water": true, "r": 4.0},
	"red_squirrel": {"at": "climb:0.25"},
	"house_mouse": {"at": "node:Cottage:0.31:1.5:-2.5", "need": "sit", "r": 5.0},
	"garden_snail": {"at": "node:Extras/RainBarrel:0.3:0.8:0.25"},
	"robin": {"at": "at:-12:15:6.4"},
	"hedgehog": {"at": "node:Campfire:2.55:1.2:1.4", "need": "sit"},
	"barn_owl": {"at": "climb:0.5", "when": "night"},
	"frog": {"at": "node:Extras/StepStone2:0.3:0.8:0.25"},
	"baku": {"at": "node:Cottage:-1.2:1.5:-1.9", "need": "nap", "r": 5.0},
	"phoenix": {"at": "climb:1.0", "when": "sunset", "need": "quest"},
	# Beach Bay
	"hermit_crab": {"at": "landing"},
	"turtle_hatchlings": {"at": "near:Trampoline", "when": "night", "prop": "mound"},
	"pelican": {"at": "near:Lighthouse"},
	"octopus": {"at": "shore:200"},
	"coconut_crab": {"at": "pillar:1.0"},
	"sandpiper": {"at": "shore:30"},
	"pufferfish": {"at": "near:Slide", "need": "play"},
	"merkitten": {"at": "water:150", "when": "sunset", "need": "ride"},
	"kappa": {"at": "ground:300:0.5", "need": "emote:wave"},
	"sphinx": {"at": "ground:120:0.55", "need": "quest"},
	# Mushroom Forest
	"fawn": {"at": "ground:60:0.5", "when": "day"},
	"firefly": {"at": "ground:160:0.45", "when": "night"},
	"white_stag": {"at": "ground:250:0.6", "when": "sunset"},
	"woodpecker": {"at": "climb:0.35"},
	"mole": {"at": "near:Trampoline", "need": "play"},
	"cu_sith": {"at": "ground:320:0.55", "need": "meow"},
	"cait_sith": {"at": "ground:20:0.65", "when": "night", "need": "meow"},
	"tanuki": {"at": "ground:110:0.35"},
	"dormouse": {"at": "climb:0.7", "need": "meow"},
	"kitsune": {"at": "climb:1.0", "when": "night", "need": "quest"},
	# Candy Clouds
	"honeybee": {"at": "ground:40:0.5", "when": "day", "prop": "flower"},
	"sugar_glider": {"at": "climb:0.6"},
	"marshmallow_sheep": {"at": "near:Roundabout", "need": "play"},
	"jelly_bear": {"at": "near:Trampoline", "need": "play"},
	"ant": {"at": "ground:200:0.45"},
	"tamarin": {"at": "climb:0.35"},
	"chameleon": {"at": "near:Slide", "need": "play"},
	"gummy_worm": {"at": "pillar:0.8"},
	"cloud_whale": {"at": "sky", "when": "sunset", "need": "quest", "swim": 24.0, "r": 32.0},
	# Snowy Peaks
	"penguin": {"at": "near:Slide", "need": "play"},
	"arctic_fox": {"at": "ground:300:0.6"},
	"snowy_owl": {"at": "climb:0.5", "when": "day"},
	"snow_leopard": {"at": "climb:0.85"},
	"red_panda": {"at": "climb:0.25", "need": "meow"},
	"mountain_goat": {"at": "pillar:0.7"},
	"seal_pup": {"at": "shore:230"},
	"ratatoskr": {"at": "pillar:0.4", "need": "meow"},
	"wolpertinger": {"at": "near:Campfire", "when": "night", "need": "sit"},
	"yeti": {"at": "ground:180:0.55", "need": "quest"},
	# Wizard's Tower (its climb is new every visit: perches move with it)
	"potion_slime": {"at": "climb:0.15"},
	"raven": {"at": "climb:0.5"},
	"fruit_bat": {"at": "climb:0.3"},
	"fire_salamander": {"at": "ground:100:0.5", "when": "night"},
	"clockwork_mouse": {"at": "climb:0.6"},
	"bookworm": {"at": "climb:0.75"},
	"moon_rabbit": {"at": "climb:0.9", "when": "night"},
	"glowworm": {"at": "climb:0.4"},
	"baby_dragon": {"at": "climb:1.0", "need": "quest"},
	# Fairy Ballet Isle
	"swan": {"at": "water:40"},
	"flamingo": {"at": "shore:120"},
	"blue_morpho": {"at": "near:SwingSet", "need": "play"},
	"hummingbird": {"at": "climb:0.5"},
	"peacock": {"at": "near:DanceStage", "need": "emote:dance"},
	"nightingale": {"at": "climb:0.8", "when": "night"},
	"unicorn_foal": {"at": "near:Roundabout", "when": "sunset", "need": "play"},
	"dragonfly": {"at": "ground:250:0.5", "need": "emote:sit"},
	"firebird": {"at": "near:DanceStage", "when": "sunset", "need": "quest"},
	# Jungle Forest
	"toucan": {"at": "climb:0.6"},
	"tree_frog": {"at": "ground:70:0.45"},
	"sloth": {"at": "near:Slide", "need": "play"},
	"spider_monkey": {"at": "near:SwingSet", "need": "play"},
	"jaguar": {"at": "ground:200:0.6", "need": "emote:roll"},
	"scarlet_macaw": {"at": "climb:0.85"},
	"okapi": {"at": "ground:250:0.55"},
	"elephant_calf": {"at": "ground:320:0.5"},
	"shisa": {"at": "ground:90:0.3", "need": "meow"},
	"pangolin": {"at": "ground:140:0.5", "need": "emote:purr"},
	"qilin": {"at": "ground:80:0.7", "when": "sunset", "need": "quest"},
	# Sky Castle
	"golden_hen": {"at": "ground:60:0.4", "need": "emote:sit"},
	"griffin": {"at": "climb:0.7"},
	"raiju": {"at": "near:Trampoline", "need": "play"},
	"golden_eagle": {"at": "climb:0.95"},
	"swift": {"at": "pillar:0.9"},
	"cloud_puppy": {"at": "ground:200:0.5"},
	"luna_moth": {"at": "ground:300:0.5", "when": "night"},
	"pegasus": {"at": "ground:120:0.5", "need": "quest"},
	# Whisker Sea (world space, on the water)
	"sea_otter": {"at": "at:46:-0.32:22", "need": "ride"},
	"puffin": {"at": "at:-120:0.9:-60", "need": "ride", "prop": "rock"},
	"manta_ray": {"at": "at:120:-0.32:-65", "need": "ride", "swim": 10.0},
	"whale_shark": {"at": "at:-55:-0.32:-262", "need": "ride", "swim": 24.0},
	"humpback_calf": {"at": "at:-62:-0.32:150", "need": "meow", "swim": 14.0},
	"flying_fish": {"at": "at:-122:-0.32:18", "need": "ride", "swim": 8.0},
	"albatross": {"at": "at:-104:-0.32:-103", "when": "sunset", "need": "ride"},
	"nessie": {"at": "at:-292:-0.32:-178", "when": "sunset", "need": "ride"},
	"hippocampus": {"at": "at:165:-0.32:175", "when": "night", "need": "ride", "swim": 12.0},
	"selkie": {"at": "at:-103.2:0.3:86.6", "when": "night", "r": 5.0},
	"baby_kraken": {"at": "at:80:-0.32:-300", "need": "ride"},
	"zaratan": {"at": "at:142:-0.32:148", "when": "sunset", "need": "quest"},
}

## How far the swimmers sit down in the water (a share of their height).
const SINK := {"duck": 0.15, "swan": 0.15, "sea_otter": 0.3, "manta_ray": 0.5, "whale_shark": 0.6,
	"humpback_calf": 0.55, "flying_fish": 0.3, "albatross": 0.15, "nessie": 0.4, "hippocampus": 0.35,
	"baby_kraken": 0.45, "zaratan": 0.4, "merkitten": 0.35}

## The legendaries' quests. "tokens" are glowing things to touch first (each one is
## saved as it's touched; spots as in SPOTS); "then" is what brings it out after that.
## "look" is what the tokens are; "item" what it gives her.
const QUESTS := {
	"sphinx": {"name": "The Sphinx's riddle", "tokens": ["near:Trampoline", "near:Lighthouse", "pillar:0.55"],
		"look": "shell", "item": "tiara_golden"},
	"kitsune": {"name": "Fox-fire", "tokens": ["landing", "near:SwingSet", "near:Trampoline", "climb:0.45", "climb:0.8"],
		"look": "foxfire", "when": "night", "item": "butterfly_mask_golden"},
	"cloud_whale": {"name": "Ride the cloud whale", "tokens": [], "item": "rainbow_cloud_sky"},
	"yeti": {"name": "Big footprints", "tokens": ["ground:200:0.32", "ground:225:0.42", "ground:250:0.5", "ground:280:0.45", "ground:310:0.36"],
		"look": "paw", "item": "snow_boots_sky"},
	"baby_dragon": {"name": "The dragon egg", "tokens": ["climb:0.33", "climb:0.66", "climb:0.9"],
		"look": "egg", "item": "dragon_wings_leafy"},
	"firebird": {"name": "The Firebird's dance", "tokens": ["near:DanceStage"], "look": "feather",
		"when": "sunset", "then": "emote:dance", "item": "fairy_wings_golden"},
	"qilin": {"name": "Where the qilin walks", "tokens": ["ground:30:0.6", "ground:55:0.66", "ground:105:0.62"],
		"look": "flower", "when": "sunset", "item": "flower_crown_lavender"},
	"pegasus": {"name": "Fly with Pegasus", "tokens": ["climb:0.5", "climb:0.75", "pillar:1.0"],
		"look": "cloud", "item": "unicorn_horn_pastel"},
	"zaratan": {"name": "The island that wasn't there", "tokens": [], "then": "meow", "item": "shell_ocean"},
	"phoenix": {"name": "The 100th friend", "tokens": [], "then": "all", "item": "angel_wings_golden"},
}

## Its call: [sound, pitch]. Everything else peeps, by its size.
const CALLS := {
	"duck": ["quack", 1.0], "barn_owl": ["hoot", 1.0], "snowy_owl": ["hoot", 1.1], "frog": ["ribbit", 1.0],
	"tree_frog": ["ribbit", 1.3], "ladybug": ["buzz", 1.4], "honeybee": ["buzz", 1.1], "firefly": ["buzz", 1.6],
	"dragonfly": ["buzz", 1.2], "blue_morpho": ["buzz", 1.5], "luna_moth": ["buzz", 1.3], "ant": ["buzz", 1.8],
	"glowworm": ["sparkle", 1.2], "hummingbird": ["buzz", 0.9], "cait_sith": ["meow", 0.8], "merkitten": ["meow", 1.2],
	"kitsune": ["chime", 1.0], "phoenix": ["chime", 0.8], "firebird": ["chime", 1.1], "unicorn_foal": ["sparkle", 1.0],
	"qilin": ["chime", 0.9], "pegasus": ["sparkle", 0.8], "baby_dragon": ["grunt", 1.4], "elephant_calf": ["trumpet", 0.8],
	"humpback_calf": ["hoot", 0.45], "whale_shark": ["bubble", 0.6], "manta_ray": ["bubble", 0.9],
	"octopus": ["bubble", 1.1], "pufferfish": ["bubble", 1.3], "baby_kraken": ["bubble", 0.8], "flying_fish": ["splash", 1.3],
	"zaratan": ["hoot", 0.35], "nessie": ["hoot", 0.55], "cloud_whale": ["hoot", 0.5], "seal_pup": ["grunt", 1.3],
	"selkie": ["grunt", 1.2], "sea_otter": ["squeak", 0.9], "potion_slime": ["boing", 1.2], "jelly_bear": ["boing", 1.0],
	"marshmallow_sheep": ["grunt", 1.5], "clockwork_mouse": ["click", 0.8], "raiju": ["zap", 1.2], "gummy_worm": ["boing", 1.5],
	"penguin": ["squeak", 0.8], "tanuki": ["grunt", 1.2], "okapi": ["grunt", 1.0], "jaguar": ["purr", 0.9],
	"snow_leopard": ["purr", 1.0], "wolpertinger": ["squeak", 1.0], "shisa": ["grunt", 0.9], "griffin": ["chirp", 0.6],
	"woodpecker": ["click", 1.4], "yeti": ["grunt", 0.9], "sphinx": ["purr", 0.8], "cu_sith": ["grunt", 0.8],
	"cloud_puppy": ["squeak", 1.2], "mole": ["squeak", 0.9], "hedgehog": ["squeak", 1.1], "baku": ["purr", 1.2],
	"white_stag": ["chime", 0.7], "fawn": ["squeak", 0.8], "mountain_goat": ["grunt", 1.1], "pangolin": ["squeak", 0.85],
}

## The pictures under a hiding critter's card in the book, from its rules.
const TIME_ICONS := {"day": "sun", "sunset": "sunset", "night": "moon"}


static func spot(id: String) -> Dictionary:
	return SPOTS.get(id, {})


static func quest(id: String) -> Dictionary:
	return QUESTS.get(id, {})


## The ids that live on one island (or "home_meadow" / "whisker_sea"), in number order.
static func ids_on(place: String) -> PackedStringArray:
	var out := PackedStringArray()
	for c in CritterCatalog.in_place(place):
		out.append(c.id)
	return out


static func call_of(id: String) -> Array:
	if CALLS.has(id):
		return CALLS[id]
	var info := CritterCatalog.by_id(id)
	var size := float(info.get("size", 0.5))
	var at := str(spot(id).get("at", ""))
	# Birds up high chirp, small things squeak.
	var birdish := at.begins_with("climb") or at.begins_with("pillar")
	return ["chirp" if birdish else "squeak", clampf(1.5 - size * 0.6, 0.7, 1.5)]


## The tokens she has touched for a quest (a bit each), and how many there are.
static func quest_progress(id: String) -> Vector2i:
	var q := quest(id)
	var n: int = (q.get("tokens", []) as Array).size()
	var bits := int(Game.critter_steps.get(id, 0))
	var got := 0
	for k in n:
		if bits & (1 << k):
			got += 1
	return Vector2i(got, n)


## The book's hint chips for a hiding critter: up to three picture words.
static func hints(id: String) -> PackedStringArray:
	var s := spot(id)
	var out := PackedStringArray()
	var at := str(s.get("at", ""))
	var need := str(s.get("need", ""))
	if need == "quest":
		var q := quest(id)
		var pr := quest_progress(id)
		if pr.y > 0 and pr.x < pr.y:
			out.append("token:" + str(q.get("look", "")))
		var then := str(q.get("then", ""))
		if then == "all":
			out.append("all")
		elif then != "":
			out.append(then)
	elif need != "":
		out.append(need)
	if s.has("when"):
		out.append(str(TIME_ICONS[s.when]))
	if at.begins_with("climb") or at.begins_with("pillar"):
		out.append("climb")
	elif at.begins_with("near:"):
		out.append("near:" + at.substr(5))
	elif at.begins_with("water") or at.begins_with("shore"):
		out.append("shore")
	if out.size() > 3:
		out.resize(3)
	return out
