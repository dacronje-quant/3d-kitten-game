class_name RaceDefs
extends RefCounted
## Single source of truth for all 9 Whisker Isles Paw Prix events, the 3-Round
## Whisker Cup, AI rival roster, and Game.flags persistence.

enum Format { RUN, SURVIVAL, POINTS }

const CUP_REWARD_ITEM := "jetpack_silver"
const CUP_BADGE_ID := "race_whisker_cup"
const CUP_BADGE_TITLE := "Whisker Cup Champion"
const CUP_POINTS: Array[int] = [8, 7, 6, 5, 4, 3, 2, 1]
const FINISH_COINS: Array[int] = [28, 22, 16, 12, 10, 9, 8, 7]
const FINISH_XP: Array[int] = [65, 50, 40, 30, 24, 20, 18, 15]

const COURSES: Array[Dictionary] = [
	{
		"id": "home_meadow",
		"island_title": "Home Meadow",
		"event_title": "Acorn Dash",
		"format": Format.RUN,
		"format_label": "Obstacle Run",
		"accent": Color(0.30, 0.78, 0.44),
		"secondary": Color(1.0, 0.78, 0.26),
		"launch_color": Color(0.72, 1.0, 0.76),
		"sky_y": 220.0,
		"arch_title": "Paw Prix Pavilion",
		"reward_item": "sneakers_cherry",
		"badge_id": "race_home_meadow",
		"badge_title": "Meadow Sprinter",
		"star_rivals": ["Mochi", "Biscuit"],
		"duration": 180.0,
		"target_points": 0,
		"gate_ang": 0.0,
		"gate_frac": 0.0,
		"tips": [["door", "Pick Doors"], ["spin", "Daisy Spins"], ["bounce", "Park Finish"]],
	},
	{
		"id": "beach_bay",
		"island_title": "Beach Bay",
		"event_title": "Tidepool Tumble",
		"format": Format.RUN,
		"format_label": "Obstacle Run",
		"accent": Color(0.18, 0.76, 0.94),
		"secondary": Color(1.0, 0.70, 0.32),
		"launch_color": Color(0.68, 0.96, 1.0),
		"sky_y": 220.0,
		"arch_title": "Boardwalk Arch",
		"reward_item": "shark_fin_ocean",
		"badge_id": "race_beach_bay",
		"badge_title": "Wave Runner",
		"star_rivals": ["Pebble"],
		"duration": 180.0,
		"target_points": 0,
		"gate_ang": -20.0,
		"gate_frac": 0.68,
		"tips": [["bounce", "Umbrella Hop"], ["hop", "Foam Bars"], ["slide", "Star Slide"]],
	},
	{
		"id": "mushroom_forest",
		"island_title": "Mushroom Forest",
		"event_title": "Toadstool Bounce-Off",
		"format": Format.RUN,
		"format_label": "Obstacle Run",
		"accent": Color(0.76, 0.40, 0.94),
		"secondary": Color(0.28, 0.90, 0.80),
		"launch_color": Color(0.84, 0.68, 1.0),
		"sky_y": 220.0,
		"arch_title": "Toadstool Gate",
		"reward_item": "mushroom_hat_lavender",
		"badge_id": "race_mushroom_forest",
		"badge_title": "Spore Hopper",
		"star_rivals": ["Mint"],
		"duration": 180.0,
		"target_points": 0,
		"gate_ang": -18.0,
		"gate_frac": 0.66,
		"tips": [["bounce", "Bounce Caps"], ["tile", "Glow Tip-Toe"], ["hop", "Lantern Bridge"]],
	},
	{
		"id": "candy_clouds",
		"island_title": "Candy Clouds",
		"event_title": "Sugar Rush Speedway",
		"format": Format.RUN,
		"format_label": "Obstacle Run",
		"accent": Color(0.98, 0.46, 0.72),
		"secondary": Color(1.0, 0.84, 0.34),
		"launch_color": Color(1.0, 0.76, 0.90),
		"sky_y": 220.0,
		"arch_title": "Candy-Cane Arch",
		"reward_item": "roller_skates_rainbow",
		"badge_id": "race_candy_clouds",
		"badge_title": "Sugar Zoomer",
		"star_rivals": ["Choco"],
		"duration": 180.0,
		"target_points": 0,
		"gate_ang": -16.0,
		"gate_frac": 0.68,
		"tips": [["gate", "Wafer Gates"], ["boing", "Gumdrop Boing"], ["spin", "Donut Wheels"]],
	},
	{
		"id": "snowy_peaks",
		"island_title": "Snowy Peaks",
		"event_title": "Avalanche Ski Fall",
		"format": Format.POINTS,
		"format_label": "Points Race",
		"accent": Color(0.30, 0.74, 0.98),
		"secondary": Color(1.0, 0.80, 0.28),
		"launch_color": Color(0.86, 0.96, 1.0),
		"sky_y": 220.0,
		"arch_title": "Alpine Ski-Gate",
		"reward_item": "goggles_sky",
		"badge_id": "race_snowy_peaks",
		"badge_title": "Ski Ring Star",
		"star_rivals": ["Powder"],
		"duration": 60.0,
		"target_points": 15,
		"gate_ang": -18.0,
		"gate_frac": 0.70,
		"tips": [["ring", "Bronze 1 / Silver 2"], ["gold_ring", "Gold Center 5!"], ["trophy", "First to 15!"]],
	},
	{
		"id": "wizards_tower",
		"island_title": "Wizard's Tower",
		"event_title": "Arcane Hex-A-Gone",
		"format": Format.SURVIVAL,
		"format_label": "Survival",
		"accent": Color(0.56, 0.44, 0.98),
		"secondary": Color(1.0, 0.80, 0.28),
		"launch_color": Color(0.76, 0.66, 1.0),
		"sky_y": 220.0,
		"arch_title": "Runic Star-Arch",
		"reward_item": "cape_midnight",
		"badge_id": "race_wizards_tower",
		"badge_title": "Hex Master",
		"star_rivals": ["Merlin"],
		"duration": 80.0,
		"target_points": 0,
		"gate_ang": -50.0,
		"gate_frac": 0.62,
		"tips": [["hex", "Tiles Vanish!"], ["layers", "5 Magic Decks"], ["trophy", "Stay Aloft!"]],
	},
	{
		"id": "fairy_ballet",
		"island_title": "Fairy Ballet Isle",
		"event_title": "Music-Box Jump Showdown",
		"format": Format.SURVIVAL,
		"format_label": "Survival",
		"accent": Color(0.98, 0.50, 0.78),
		"secondary": Color(1.0, 0.84, 0.36),
		"launch_color": Color(1.0, 0.80, 0.94),
		"sky_y": 220.0,
		"arch_title": "Ribbon Stage-Arch",
		"reward_item": "fairy_slippers_golden",
		"badge_id": "race_fairy_ballet",
		"badge_title": "Ribbon Hopper",
		"star_rivals": ["Prima"],
		"duration": 50.0,
		"target_points": 0,
		"gate_ang": -16.0,
		"gate_frac": 0.68,
		"tips": [["hop", "Hop Pink Bar"], ["watch", "Dodge Gold Bar"], ["trophy", "Stay on Stage!"]],
	},
	{
		"id": "jungle_forest",
		"island_title": "Jungle Forest",
		"event_title": "Temple Vine Scramble",
		"format": Format.RUN,
		"format_label": "Obstacle Run",
		"accent": Color(0.24, 0.74, 0.42),
		"secondary": Color(0.98, 0.74, 0.24),
		"launch_color": Color(0.68, 0.98, 0.72),
		"sky_y": 220.0,
		"arch_title": "Temple Vine Gate",
		"reward_item": "butterfly_wings_sunny",
		"badge_id": "race_jungle_forest",
		"badge_title": "Jungle Champion",
		"star_rivals": ["Mango"],
		"duration": 180.0,
		"target_points": 0,
		"gate_ang": -20.0,
		"gate_frac": 0.66,
		"tips": [["spin", "Bamboo Logs"], ["split", "High or Ruins"], ["slide", "Vine Zip Finish"]],
	},
	{
		"id": "sky_castle",
		"island_title": "Sky Castle",
		"event_title": "Crown of the Clouds",
		"format": Format.RUN,
		"format_label": "Obstacle Run",
		"accent": Color(1.0, 0.76, 0.24),
		"secondary": Color(0.46, 0.80, 1.0),
		"launch_color": Color(1.0, 0.94, 0.68),
		"sky_y": 260.0,
		"arch_title": "Golden Cloud-Gate",
		"reward_item": "rainbow_cloud_rainbow",
		"badge_id": "race_sky_castle",
		"badge_title": "Grand Whisker Champion",
		"star_rivals": ["Aurum"],
		"duration": 180.0,
		"target_points": 0,
		"gate_ang": -20.0,
		"gate_frac": 0.62,
		"tips": [["wind", "Wind & Gates"], ["bounce", "Cloud Pinball"], ["crown", "Grab the Crown!"]],
	},
]

const RIVAL_POOL: Array[Dictionary] = [
	{"name": "Mochi", "breed": "siamese", "dot": Color(0.94, 0.86, 0.78), "outfit": {"hat": "bow_bubblegum", "neck": "bell_collar_sky"}},
	{"name": "Biscuit", "breed": "tuxedo", "dot": Color(0.28, 0.30, 0.40), "outfit": {"hat": "top_hat_midnight", "neck": "bow_tie_cherry"}},
	{"name": "Pebble", "breed": "calico", "dot": Color(0.98, 0.72, 0.44), "outfit": {"face": "sunglasses_coal", "hat": "sun_hat_bubblegum"}},
	{"name": "Mint", "breed": "russian_blue", "dot": Color(0.56, 0.68, 0.82), "outfit": {"hat": "flower_crown_lavender"}},
	{"name": "Choco", "breed": "bengal", "dot": Color(0.84, 0.56, 0.30), "outfit": {"hat": "party_hat_bubblegum", "neck": "bow_tie_sky"}},
	{"name": "Powder", "breed": "snowy", "dot": Color(0.94, 0.97, 1.0), "outfit": {"hat": "beanie_cherry", "neck": "scarf_cherry"}},
	{"name": "Merlin", "breed": "midnight", "dot": Color(0.32, 0.28, 0.52), "outfit": {"hat": "wizard_hat_lavender", "face": "round_glasses_golden"}},
	{"name": "Prima", "breed": "super_fluffy", "dot": Color(1.0, 0.84, 0.92), "outfit": {"hat": "tiara_silver", "back": "tutu_bubblegum"}},
	{"name": "Mango", "breed": "ginger_tabby", "dot": Color(1.0, 0.64, 0.26), "outfit": {"neck": "bandana_leafy", "hat": "cap_leafy"}},
	{"name": "Aurum", "breed": "galaxy_kitty", "dot": Color(0.56, 0.42, 0.96), "outfit": {"hat": "crown_golden", "back": "cape_golden"}},
	{"name": "Clover", "breed": "scottish_fold", "dot": Color(0.76, 0.80, 0.88), "outfit": {"neck": "bow_tie_mint", "hat": "beanie_sunny"}},
	{"name": "Nutmeg", "breed": "patches", "dot": Color(0.88, 0.66, 0.46), "outfit": {"hat": "propeller_sunny", "back": "backpack_sky"}},
	{"name": "Juniper", "breed": "birman", "dot": Color(0.95, 0.90, 0.84), "outfit": {"hat": "sun_hat_sunny", "neck": "scarf_mint"}},
	{"name": "Pip", "breed": "ginger_tabby", "dot": Color(0.98, 0.76, 0.40), "outfit": {"hat": "beanie_sky", "paws": "sneakers_sky"}},
]

static var _by_id: Dictionary = {}
static var _rival_by_name: Dictionary = {}


static func get_course(island_id: String) -> Dictionary:
	if _by_id.is_empty():
		for c in COURSES:
			_by_id[str(c.id)] = c
	return _by_id.get(island_id, COURSES[0])


static func has_course(island_id: String) -> bool:
	if _by_id.is_empty():
		for c in COURSES:
			_by_id[str(c.id)] = c
	return _by_id.has(island_id)


static func get_rival(rname: String) -> Dictionary:
	if _rival_by_name.is_empty():
		for r in RIVAL_POOL:
			_rival_by_name[str(r.name)] = r
	return _rival_by_name.get(rname, RIVAL_POOL[0])


## Returns 7 distinct rival specs: [0..1] Contenders (starting with the island's
## Star Rivals), [2..4] Mid-Pack, [5..6] Goofy cats.
static func build_rivals_for(course_id: String) -> Array[Dictionary]:
	var c := get_course(course_id)
	var out: Array[Dictionary] = []
	var used: Dictionary = {}
	var stars: Array = c.get("star_rivals", ["Mochi"])
	for sname in stars:
		var r := get_rival(str(sname)).duplicate(true)
		r["tier"] = 0
		r["is_star"] = true
		out.append(r)
		used[str(r.name)] = true
	var seed_offset := absi(course_id.hash()) % RIVAL_POOL.size()
	for k in RIVAL_POOL.size():
		if out.size() >= 7:
			break
		var cand: Dictionary = RIVAL_POOL[(seed_offset + k) % RIVAL_POOL.size()]
		var nm := str(cand.name)
		if used.has(nm):
			continue
		used[nm] = true
		var copy := cand.duplicate(true)
		copy["tier"] = 0 if out.size() < 2 else (1 if out.size() < 5 else 2)
		copy["is_star"] = false
		out.append(copy)
	return out


static func medal_for(course_id: String) -> int:
	return int(Game.flags.get("race_medal_" + course_id, 0))


static func best_record(course_id: String) -> float:
	return float(Game.flags.get("race_best_" + course_id, 0.0))


static func format_record(course_id: String, val: float) -> String:
	if val <= 0.0:
		return "No Record Yet"
	var c := get_course(course_id)
	match int(c.format):
		Format.POINTS:
			return "%d pts" % int(roundf(val))
		Format.SURVIVAL:
			return "%.1fs" % val
		_:
			return "%.1fs" % val


static func is_course_unlocked(course_id: String) -> bool:
	if course_id == "home_meadow":
		return true
	return Game.has_flag("visited_" + course_id)


static func visited_outer_count() -> int:
	var n := 0
	for c in COURSES:
		var cid := str(c.id)
		if cid != "home_meadow" and Game.has_flag("visited_" + cid):
			n += 1
	return n


static func is_cup_unlocked() -> bool:
	return visited_outer_count() >= 2


static func total_medals() -> int:
	var n := 0
	for c in COURSES:
		var m := medal_for(str(c.id))
		if m >= 1 and m <= 3:
			n += 1
	return n


static func cup_playlist(rng: RandomNumberGenerator = null) -> Array[String]:
	var r := rng if rng else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var runs: Array[String] = []
	var specials: Array[String] = []
	for c in COURSES:
		var cid := str(c.id)
		if not is_course_unlocked(cid):
			continue
		if int(c.format) == Format.RUN:
			if cid != "sky_castle":
				runs.append(cid)
		else:
			specials.append(cid)
	var finale := "sky_castle" if is_course_unlocked("sky_castle") else ""
	if finale == "":
		var finale_pool: Array[String] = []
		for cid in ["wizards_tower", "fairy_ballet", "home_meadow"]:
			if is_course_unlocked(cid):
				finale_pool.append(cid)
		if runs.size() <= 1 and finale_pool.size() > 1:
			finale_pool.erase("home_meadow")
		finale = finale_pool[r.randi() % finale_pool.size()] if not finale_pool.is_empty() else "home_meadow"
	var r1_pool: Array[String] = []
	for cid in runs:
		if cid != finale:
			r1_pool.append(cid)
	if r1_pool.is_empty():
		r1_pool.append("home_meadow")
	var r1: String = r1_pool[r.randi() % r1_pool.size()]
	var r2_pool: Array[String] = []
	for cid in specials:
		if cid != r1 and cid != finale:
			r2_pool.append(cid)
	if r2_pool.is_empty():
		for cid in runs:
			if cid != r1 and cid != finale:
				r2_pool.append(cid)
	if r2_pool.is_empty():
		for cid in specials:
			if cid != r1:
				r2_pool.append(cid)
	if r2_pool.is_empty():
		r2_pool.append("beach_bay" if r1 != "beach_bay" else "home_meadow")
	var r2: String = r2_pool[r.randi() % r2_pool.size()]
	return [r1, r2, finale]


static func ordinal(rank: int) -> String:
	match rank:
		1: return "1st"
		2: return "2nd"
		3: return "3rd"
		_: return "%dth" % rank


## Records finish results into Game.flags, grants Coins, XP, Medal, and first
## Top-3 Badge + Outfit item. Returns a summary Dictionary for the Podium Card.
static func award_finish(course_id: String, rank: int, metric: float) -> Dictionary:
	var c := get_course(course_id)
	var idx := clampi(rank - 1, 0, 7)
	var coins_won: int = FINISH_COINS[idx]
	var xp_won: int = FINISH_XP[idx]
	Game.add_coins(coins_won, false)
	Game.add_xp(xp_won)

	var prev_medal := medal_for(course_id)
	var earned_medal := rank if rank <= 3 else 0
	var first_gold := earned_medal == 1 and prev_medal != 1
	if earned_medal > 0 and (prev_medal == 0 or earned_medal < prev_medal):
		Game.set_flag("race_medal_" + course_id, earned_medal)

	var prev_best := best_record(course_id)
	var is_new_best := false
	if metric > 0.0:
		if prev_best <= 0.0:
			is_new_best = true
		elif int(c.format) == Format.RUN:
			is_new_best = metric < prev_best
		else:
			is_new_best = metric > prev_best
		if is_new_best:
			Game.set_flag("race_best_" + course_id, snappedf(metric, 0.01))

	var unlocked_item := ""
	var unlocked_badge := ""
	if rank <= 3:
		var bid := str(c.badge_id)
		if not Game.badges.has(bid):
			Game.badges[bid] = true
			Game.badge_unlocked.emit(bid, str(c.badge_title), str(c.event_title))
			unlocked_badge = str(c.badge_title)
		var rid := str(c.reward_item)
		if rid != "" and not Game.owned.has(rid):
			Game.unlock_item(rid, false, false)
			unlocked_item = rid
			OutfitIcons.request(rid, true)

	return {
		"coins": coins_won,
		"xp": xp_won,
		"medal": earned_medal,
		"best_medal": medal_for(course_id),
		"is_new_best": is_new_best,
		"unlocked_item": unlocked_item,
		"unlocked_badge": unlocked_badge,
		"first_gold": first_gold,
	}


static func award_cup_finish(overall_rank: int) -> Dictionary:
	var bonus_coins := 40 if overall_rank == 1 else (25 if overall_rank == 2 else (18 if overall_rank == 3 else 12))
	var bonus_xp := 90 if overall_rank == 1 else (60 if overall_rank == 2 else (45 if overall_rank == 3 else 30))
	Game.add_coins(bonus_coins, false)
	Game.add_xp(bonus_xp)
	var unlocked_item := ""
	var unlocked_badge := ""
	if overall_rank == 1:
		Game.set_flag("whisker_cup_won", true)
		if not Game.badges.has(CUP_BADGE_ID):
			Game.badges[CUP_BADGE_ID] = true
			Game.badge_unlocked.emit(CUP_BADGE_ID, CUP_BADGE_TITLE, "3-Round Grand Prix")
			unlocked_badge = CUP_BADGE_TITLE
		if not Game.owned.has(CUP_REWARD_ITEM):
			Game.unlock_item(CUP_REWARD_ITEM, false, false)
			unlocked_item = CUP_REWARD_ITEM
			OutfitIcons.request(CUP_REWARD_ITEM, true)
	return {
		"bonus_coins": bonus_coins,
		"bonus_xp": bonus_xp,
		"unlocked_item": unlocked_item,
		"unlocked_badge": unlocked_badge,
	}
