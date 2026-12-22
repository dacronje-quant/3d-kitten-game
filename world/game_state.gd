extends Node
## Autoload "Game": coins, Golden Yarn Balls, collected items and flags, with a
## crash-safe save (written via a temp file plus a .bak copy).
##
## Three saved games sit side by side (user://save_1.json .. save_3.json, picked on
## the title menu); user://slots.json remembers the one played last. A save.json
## from before there were three becomes game 1 (a copy: save.json is never changed).
## Run with `-- --fresh` to start without loading or writing a save, or with
## `-- --saves=<dir>` to keep the saves in user://<dir>/ instead (tests).

signal coins_changed(total: int)
signal yarn_changed(total: int)
signal toast(icon: String, text: String)
signal island_changed(island: String)
signal outfit_changed
## A new outfit item was won (the HUD shows it).
signal item_unlocked(id: String)
signal xp_changed(total_xp: int, level: int, in_level: int, need: int)
signal level_up(new_level: int)
signal badge_unlocked(badge_id: String, title: String, subtitle: String)
signal ride_changed
signal input_mode_changed(is_gamepad: bool)
signal settings_changed
## A hidden critter was found for the first time (see Critter).
signal critter_found(id: String)

## How many saved games there are room for.
const SLOTS := 3
## The one save there was before (now game 1).
const OLD_SAVE := "save.json"
const DEFAULT_BREED := "res://kittens/breeds/ginger_tabby.tres"
const DEFAULT_SETTINGS := {
	"easy_mode": false,
	"fps_120": false,
	"music_vol": 1.0,
	"sfx_vol": 1.0,
	"haptics": true,
	"cam_sens": 1.0,
	"left_handed": false,
}

var coins := 0
var yarn := 0
var xp := 0
var level := 1
var collected: Dictionary = {}
var flags: Dictionary = {}
var yarn_ids: Dictionary = {}
## Outfit items she owns (id -> true) and what she's wearing (slot name -> id).
var owned: Dictionary = {}
var equipped: Dictionary = {}
## Rescued hidden kittens & Roblox-style badges.
var badges: Dictionary = {}
var rescued: Dictionary = {}
## Hidden critters she has found: id -> when (unix seconds). See CritterCatalog.
var critters: Dictionary = {}
## Legendary quests: critter id -> the tokens touched so far (a bit each).
var critter_steps: Dictionary = {}
## Sea rides and skins she has unlocked + currently chosen ride.
var unlocked_rides: Dictionary = {"dolphin": true}
var unlocked_ride_skins: Dictionary = {"classic": true}
var selected_ride := "dolphin"
var selected_ride_skin := "classic"
## The island she is on (scene name, e.g. "beach_bay"); the HUD counts its yarn.
var current_island := "home_meadow":
	set(v):
		if v != current_island:
			current_island = v
			island_changed.emit(v)
var player_breed := DEFAULT_BREED
## Customised kitten currently active (KittenBreed.to_dict()).
var custom_breed: Dictionary = {}
## Her saved Cat Creator kitten, never overwritten by Morph Pads.
var saved_my_cat: Dictionary = {}
## Her look and clothes from before Kittycorn's magic ({} = she isn't under it).
var before_magic: Dictionary = {}
var fresh := false
## The saved game being played: 1 to SLOTS, or 0 before one is picked (then
## nothing is loaded; the first save goes into the first free one).
var slot := 0
## Where the saves live.
var save_dir := "user://"
## A game was just picked on the title menu and the world rebuilt for it, so the
## menu doesn't come up again.
var skip_title := false
var gamepad_mode := false
var active_joypad := 0
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()

var _cli_breed := false
## The save.json from before there were three games is done with (see _move_old_save).
var _old_done := false
var _dirty := false
var _save_timer := 0.0
var _hit_stop_active := false
var _hit_stop_count := 0


func _ready() -> void:
	fresh = "--fresh" in OS.get_cmdline_user_args() or Engine.is_editor_hint()
	if not Engine.is_editor_hint():
		UiPictures.open()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--breed="):
			player_breed = KittenBreed.path_of(a.substr(8))
			_cli_breed = true
			if a.ends_with("kittycorn"):
				flags["kittycorn"] = true
		elif a.begins_with("--saves="):
			save_dir = "user://%s/" % a.substr(8).trim_suffix("/")
			DirAccess.make_dir_recursive_absolute(save_dir)
	if not fresh:
		_move_old_save()
		slot = _last_slot()
		if slot > 0:
			load_game()
	if fresh and "--allitems" in OS.get_cmdline_user_args():
		# Screenshots and icon checks: own every outfit (never saved, --fresh only).
		for it in OutfitCatalog.items():
			owned[it.id] = true
	if fresh and "--allcritters" in OS.get_cmdline_user_args():
		# The full Critter Book, for looking at it (never saved, --fresh only).
		for c in CritterCatalog.ALL:
			critters[c.id] = 0
	apply_settings.call_deferred()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Background.finish()


func _process(delta: float) -> void:
	if _dirty:
		_save_timer -= delta
		if _save_timer <= 0.0:
			save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _dirty:
			save_game()


func set_gamepad_mode(on: bool, device := -1) -> void:
	if device >= 0:
		active_joypad = device
	if on != gamepad_mode:
		gamepad_mode = on
		input_mode_changed.emit(on)


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventJoypadButton and event.pressed:
		set_gamepad_mode(true, event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.30:
		set_gamepad_mode(true, event.device)
	elif (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		set_gamepad_mode(false)


## Gentle vibration for both gamepad controllers and Android touch devices.
func rumble(weak := 0.3, strong := 0.5, duration := 0.12) -> void:
	if Engine.is_editor_hint() or not bool(settings.get("haptics", true)):
		return
	if gamepad_mode:
		if Input.get_connected_joypads().is_empty():
			return
		Input.start_joy_vibration(active_joypad, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), clampf(duration, 0.02, 0.8))
	elif OS.has_feature("mobile"):
		var ms := clampi(int(duration * 180.0), 10, 45)
		var amp := clampf(maxf(weak, strong) * 0.55, 0.15, 0.75)
		Input.vibrate_handheld(ms, amp)


func is_easy_mode() -> bool:
	return bool(settings.get("easy_mode", false))


func get_setting(key: String, default: Variant = null) -> Variant:
	if settings.has(key):
		return settings[key]
	return DEFAULT_SETTINGS.get(key, default)


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	apply_settings()
	settings_changed.emit()
	_mark_dirty(0.25)


func apply_settings() -> void:
	if not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		# Locked 60 by default (the design plan: cool, long battery sessions on the
		# plane); 120 is the opt-in Smooth setting. --perf measures uncapped.
		Engine.max_fps = 0 if "--perf" in OS.get_cmdline_user_args() else (120 if bool(settings.get("fps_120", false)) else 60)
	if is_instance_valid(Music) and Music.has_method("set_user_volume"):
		Music.set_user_volume(float(settings.get("music_vol", 1.0)))
	if is_instance_valid(Sfx) and Sfx.has_method("set_user_volume"):
		Sfx.set_user_volume(float(settings.get("sfx_vol", 1.0)))


## Brief impact freeze for chests, cannons, goals, and big trampoline tricks.
func hit_stop(duration := 0.04, scale := 0.14) -> void:
	_hit_stop_count += 1
	if Engine.is_editor_hint() or DisplayServer.get_name() == "headless" or _hit_stop_active:
		return
	var tree := get_tree()
	if tree == null:
		return
	var p := tree.get_first_node_in_group("player")
	if p and p.get("ai_active"):
		return
	_hit_stop_active = true
	Engine.time_scale = clampf(scale, 0.06, 0.5)
	await tree.create_timer(clampf(duration, 0.015, 0.08), true, false, true).timeout
	Engine.time_scale = 1.0
	_hit_stop_active = false


## Unique id for a collectible node: scene file plus node path. Nodes made at
## runtime (a chest's yarn, sea coins) use the nearest saved ancestor's scene.
func id_for(node: Node) -> String:
	var n := node
	while n.owner == null and n.scene_file_path.is_empty() and n.get_parent() != null:
		n = n.get_parent()
	var root: Node = n.owner if n.owner else n
	return "%s:%s" % [root.scene_file_path.get_file().get_basename(), root.get_path_to(node)]


## Golden Yarn collected on one island (ids start with the island's scene name).
func island_yarn(island: String) -> int:
	var n := 0
	for id in yarn_ids:
		if (id as String).begins_with(island + ":"):
			n += 1
	return n


func is_collected(id: String) -> bool:
	return collected.has(id)


func collect_coin(id: String, amount := 1) -> void:
	collected[id] = true
	coins += amount
	coins_changed.emit(coins)
	add_xp(5 * amount)
	_mark_dirty(1.5)


## Coins that aren't tied to a pickup (goals scored, minigames).
func add_coins(amount: int, play_sfx := true) -> void:
	coins += amount
	coins_changed.emit(coins)
	if play_sfx:
		Sfx.play("coin")
	add_xp(5 * clampi(amount, 1, 4))
	_mark_dirty(1.5)


## Pays for something (the capsule machine). False if she can't afford it.
func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins)
	_mark_dirty(0.5)
	return true


func set_breed(path: String) -> void:
	before_magic = {}
	custom_breed = {}
	player_breed = path
	_mark_dirty(0.5)


func set_custom_breed(b: KittenBreed, save_as_my_cat := true) -> void:
	if b == null:
		return
	before_magic = {}
	custom_breed = b.to_dict()
	if save_as_my_cat:
		saved_my_cat = custom_breed.duplicate()
	_mark_dirty(0.0)


func set_morph_breed(b: KittenBreed) -> void:
	if b == null:
		return
	before_magic = {}
	custom_breed = b.to_dict()
	_mark_dirty(0.5)


func restore_my_cat() -> KittenBreed:
	if saved_my_cat.is_empty():
		return null
	return KittenBreed.from_dict(saved_my_cat)


## What she looks like without Kittycorn's magic.
func look_before_magic() -> KittenBreed:
	var old: Dictionary = before_magic.get("custom", {})
	if old.is_empty() and not before_magic.has("breed") and not saved_my_cat.get("kittycorn", false):
		old = saved_my_cat
	if not old.is_empty():
		return KittenBreed.from_dict(old)
	for path: String in [str(before_magic.get("breed", "")), player_breed, "res://kittens/breeds/ginger_tabby.tres"]:
		if path != "" and ResourceLoader.exists(path):
			var b := load(path) as KittenBreed
			if b and not b.kittycorn:
				return b.duplicate() as KittenBreed
	return KittenBreed.new()


func load_player_breed() -> KittenBreed:
	if not _cli_breed and not custom_breed.is_empty():
		return KittenBreed.from_dict(custom_breed)
	var b := load(player_breed) as KittenBreed
	return (b.duplicate() as KittenBreed) if b else KittenBreed.new()


func collect_yarn(id: String, notify := true) -> void:
	if yarn_ids.has(id):
		if notify:
			toast.emit("yarn", "Golden Yarn Ball!")
		return
	collected[id] = true
	yarn_ids[id] = true
	yarn += 1
	yarn_changed.emit(yarn)
	if notify:
		toast.emit("yarn", "Golden Yarn Ball!")
	add_xp(50)
	if yarn >= 15:
		unlock_ride("narwhal", true)
	_mark_dirty(0.0)


## Gives her an outfit item and puts it on. Returns false if she had it already.
func unlock_item(id: String, wear := true, notify := true) -> bool:
	var fresh_item := not owned.has(id)
	owned[id] = true
	if wear:
		equip(id)
	if fresh_item:
		if notify:
			item_unlocked.emit(id)
		add_xp(25)
		_mark_dirty(0.0)
	return fresh_item


func equip(id: String) -> void:
	var item := OutfitCatalog.get_item(id)
	if item.is_empty():
		return
	equipped[OutfitCatalog.SLOT_NAMES[item.slot]] = id
	outfit_changed.emit()
	_mark_dirty(0.5)


func unequip(slot: String) -> void:
	equipped.erase(slot)
	outfit_changed.emit()
	_mark_dirty(0.5)


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value
	if value:
		match flag:
			"ride_turtle":
				unlock_ride("turtle", false)
			"ability_wallclimb":
				unlock_ride("seahorse", true)
			"ability_glide":
				unlock_ride("orca", true)
			"ability_dash":
				unlock_ride_skin("candy", true)
	_mark_dirty(0.0)


func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


# ---------------------------------------------------------------------------
# XP, Levels, Badges, Rescues & Sea Rides
# ---------------------------------------------------------------------------

static func xp_for_level(lv: int) -> int:
	return 40 + (maxi(lv, 1) - 1) * 20


func xp_progress() -> Vector2i:
	var spent := 0
	for l in range(1, level):
		spent += xp_for_level(l)
	var need := xp_for_level(level)
	return Vector2i(clampi(xp - spent, 0, need), need)


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var prog := xp_progress()
	while prog.x >= prog.y:
		level += 1
		_on_level_reached(level)
		level_up.emit(level)
		prog = xp_progress()
	xp_changed.emit(xp, level, prog.x, prog.y)
	_mark_dirty(1.0)


func _on_level_reached(lv: int) -> void:
	Sfx.play("badge", null, 1.15, -4.0)
	match lv:
		2:
			flags["emote_tier_1"] = true
			toast.emit("level", "Level 2 · Cozy Emotes!")
		3:
			flags["emote_dance"] = true
			toast.emit("level", "Level 3 · Happy Dance!")
		4:
			unlock_ride("duck", false)
			toast.emit("level", "Level 4 · Rubber Duck Ride!")
		5:
			flags["emote_trumpet"] = true
			unlock_ride_skin("sapphire", false)
			toast.emit("level", "Level 5 · Trumpet & Sapphire!")
		8:
			for id in ["antlers_cherry", "antlers_sky", "antlers_mint", "antlers_sunny"]:
				owned[id] = true
			unlock_ride_skin("emerald", false)
			toast.emit("level", "Level 8 · Neon Antlers & Emerald!")
		12:
			unlock_ride_skin("ruby", false)
			unlock_ride_skin("amethyst", false)
			unlock_ride_skin("rainbow", false)
			toast.emit("level", "Level 12 · Ruby, Amethyst & Rainbow!")
		16:
			unlock_ride_skin("galaxy", false)
			unlock_ride_skin("golden", false)
			unlock_ride_skin("starlight", false)
			toast.emit("level", "Level 16 · Starlight Dolphin!")
		20:
			owned["crown_golden"] = true
			owned["coat_sparkle"] = true
			toast.emit("level", "Level 20 · Grand Royal Crown!")
		_:
			toast.emit("level", "Level %d!" % lv)


func unlock_ride(kind: String, notify := true) -> bool:
	var fresh_r := not unlocked_rides.has(kind)
	unlocked_rides[kind] = true
	if fresh_r:
		ride_changed.emit()
		if notify:
			var titles := {"dolphin": "Dolphin", "turtle": "Sea Turtle", "orca": "Orca",
				"seahorse": "Seahorse", "narwhal": "Narwhal", "duck": "Giant Rubber Duck"}
			toast.emit("ride:%s:classic" % kind, "%s Unlocked!" % titles.get(kind, kind.capitalize()))
		_mark_dirty(0.0)
	return fresh_r


func unlock_ride_skin(skin_id: String, notify := true) -> bool:
	var fresh_s := not unlocked_ride_skins.has(skin_id)
	unlocked_ride_skins[skin_id] = true
	if fresh_s:
		ride_changed.emit()
		if notify:
			toast.emit("ride:%s:%s" % [selected_ride, skin_id], "%s Ride Skin!" % skin_id.capitalize())
		_mark_dirty(0.0)
	return fresh_s


func select_ride(kind: String, skin_id := "") -> void:
	if unlocked_rides.has(kind):
		selected_ride = kind
	if skin_id != "" and unlocked_ride_skins.has(skin_id):
		selected_ride_skin = skin_id
	ride_changed.emit()
	_mark_dirty(0.5)


func unlock_badge(badge_id: String, title: String, subtitle := "") -> bool:
	var fresh_b := not badges.has(badge_id)
	badges[badge_id] = true
	if fresh_b:
		badge_unlocked.emit(badge_id, title, subtitle)
		var label := title if subtitle.is_empty() else "%s · %s" % [title, subtitle]
		toast.emit("badge", label)
		_mark_dirty(0.0)
	return fresh_b


func rescue_kitten(rescue_id: String, badge_id: String, badge_title: String, kitten_name: String) -> bool:
	if rescued.has(rescue_id):
		return false
	rescued[rescue_id] = true
	unlock_badge(badge_id, badge_title, kitten_name)
	add_coins(15)
	add_xp(75)
	if rescued.size() >= 3:
		unlock_ride("narwhal", true)
	_mark_dirty(0.0)
	return true


## Coins and XP for finding a critter, by its stars (see docs/CRITTERS_PLAN.md).
const CRITTER_COINS := [0, 2, 4, 8, 20]
const CRITTER_XP := [0, 15, 30, 50, 120]
const CRITTER_SET_BADGES := [["critters_real", "Nature Explorer"], ["critters_legend", "Legend Keeper"], ["critters_wonder", "Wonder Finder"]]


func has_critter(id: String) -> bool:
	return critters.has(id)


## Counts her into the Critter Book (once): coins, XP and any set badge. True if new.
## The pop, the photo and outfit rewards are the Critter's and the HUD's to show.
func find_critter(id: String) -> bool:
	var info := CritterCatalog.by_id(id)
	if info.is_empty() or critters.has(id):
		return false
	critters[id] = int(Time.get_unix_time_from_system())
	var stars := clampi(int(info.stars), 1, 4)
	add_coins(CRITTER_COINS[stars])
	add_xp(CRITTER_XP[stars])
	critter_found.emit(id)
	var kind := int(info.kind)
	var of_kind := critter_count("", kind)
	if of_kind.x == of_kind.y:
		unlock_badge(CRITTER_SET_BADGES[kind][0], CRITTER_SET_BADGES[kind][1], "Every %s critter!" % CritterCatalog.KIND_NAMES[kind])
	if critters.size() >= CritterCatalog.ALL.size():
		unlock_badge("critters_all", "Keeper of the Isles", "All 100 friends!")
	_mark_dirty(0.0)
	return true


## How many critters she has found and how many there are: in one place (or "" for
## everywhere) and of one kind (or -1 for every kind).
func critter_count(place := "", kind := -1) -> Vector2i:
	var got := 0
	var all := 0
	for c in CritterCatalog.ALL:
		if (place != "" and c.place != place) or (kind >= 0 and int(c.kind) != kind):
			continue
		all += 1
		if critters.has(c.id):
			got += 1
	return Vector2i(got, all)


## Marks token `k` of a legendary's quest as touched. True if it wasn't yet.
func touch_critter_token(id: String, k: int) -> bool:
	var bits := int(critter_steps.get(id, 0))
	if bits & (1 << k):
		return false
	critter_steps[id] = bits | (1 << k)
	_mark_dirty(0.0)
	return true


func _mark_dirty(delay: float) -> void:
	_dirty = true
	_save_timer = delay if _save_timer <= 0.0 else minf(_save_timer, delay)


func save_game() -> void:
	_dirty = false
	if fresh:
		return
	if slot <= 0:
		# Playing before a game was picked (tests, --skip-creator): the first free one.
		slot = maxi(1, free_slot())
		_write_slots()
	var path := slot_path(slot)
	var data := {
		"version": 2,
		"played": int(Time.get_unix_time_from_system()),
		"coins": coins,
		"yarn": yarn,
		"xp": xp,
		"level": level,
		"collected": collected,
		"flags": flags,
		"yarn_ids": yarn_ids,
		"owned": owned,
		"equipped": equipped,
		"badges": badges,
		"rescued": rescued,
		"critters": critters,
		"critter_steps": critter_steps,
		"unlocked_rides": unlocked_rides,
		"unlocked_ride_skins": unlocked_ride_skins,
		"selected_ride": selected_ride,
		"selected_ride_skin": selected_ride_skin,
		"player_breed": player_breed,
		"custom_breed": custom_breed,
		"saved_my_cat": saved_my_cat,
		"before_magic": before_magic,
		"settings": settings,
	}
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data))
	f.close()
	var dir := DirAccess.open(save_dir)
	if dir == null:
		return
	if dir.file_exists(path.get_file()):
		dir.copy(path, path + ".bak")
	dir.rename(tmp, path)


## Loads the saved game in `slot` (nothing happens if there's none).
func load_game() -> void:
	if slot <= 0:
		return
	var data: Variant = _read_slot(slot)
	if data is Dictionary:
		coins = int(data.get("coins", 0))
		yarn = int(data.get("yarn", 0))
		xp = int(data.get("xp", 0))
		level = maxi(1, int(data.get("level", 1)))
		collected = data.get("collected", {})
		flags = data.get("flags", {})
		yarn_ids = data.get("yarn_ids", {})
		owned = data.get("owned", {})
		equipped = data.get("equipped", {})
		var bg: Variant = data.get("badges", {})
		badges = bg if bg is Dictionary else {}
		var rs: Variant = data.get("rescued", {})
		rescued = rs if rs is Dictionary else {}
		var cr: Variant = data.get("critters", {})
		critters = cr if cr is Dictionary else {}
		var cs: Variant = data.get("critter_steps", {})
		critter_steps = cs if cs is Dictionary else {}
		var ur: Variant = data.get("unlocked_rides", {"dolphin": true})
		unlocked_rides = ur if ur is Dictionary else {"dolphin": true}
		unlocked_rides["dolphin"] = true
		var us: Variant = data.get("unlocked_ride_skins", {"classic": true})
		unlocked_ride_skins = us if us is Dictionary else {"classic": true}
		unlocked_ride_skins["classic"] = true
		selected_ride = str(data.get("selected_ride", "dolphin"))
		if not unlocked_rides.has(selected_ride):
			selected_ride = "dolphin"
		selected_ride_skin = str(data.get("selected_ride_skin", "classic"))
		if not unlocked_ride_skins.has(selected_ride_skin):
			selected_ride_skin = "classic"
		player_breed = data.get("player_breed", player_breed)
		var cb: Variant = data.get("custom_breed", {})
		custom_breed = cb if cb is Dictionary else {}
		var smc: Variant = data.get("saved_my_cat", {})
		saved_my_cat = smc if smc is Dictionary else {}
		var bm: Variant = data.get("before_magic", {})
		before_magic = bm if bm is Dictionary else {}
		settings = DEFAULT_SETTINGS.duplicate()
		var st: Variant = data.get("settings", {})
		if st is Dictionary:
			for k in DEFAULT_SETTINGS:
				if (st as Dictionary).has(k):
					settings[k] = (st as Dictionary)[k]


# ---------------------------------------------------------------------------
# Saved games
# ---------------------------------------------------------------------------

func slot_path(n: int) -> String:
	return save_dir + "save_%d.json" % n


func has_slot(n: int) -> bool:
	return FileAccess.file_exists(slot_path(n)) or FileAccess.file_exists(slot_path(n) + ".bak")


## The first saved game that's still empty (0 = all of them are taken).
func free_slot() -> int:
	for n in range(1, SLOTS + 1):
		if not has_slot(n):
			return n
	return 0


## What the title menu shows for saved game `n` ({} when it's empty): her cat's
## name and look, and how far she has got.
func slot_info(n: int) -> Dictionary:
	var data: Variant = _read_slot(n)
	if not data is Dictionary:
		return {}
	var d := data as Dictionary
	var look: Variant = d.get("custom_breed", {})
	var nm := ""
	if look is Dictionary and not (look as Dictionary).is_empty():
		nm = str((look as Dictionary).get("display_name", ""))
	else:
		look = str(d.get("player_breed", DEFAULT_BREED))
		var b: KittenBreed = load(str(look)) as KittenBreed if ResourceLoader.exists(str(look)) else null
		nm = b.display_name if b else ""
	var fl: Variant = d.get("flags", {})
	var count := func(key: String) -> int:
		var v: Variant = d.get(key, {})
		return (v as Dictionary).size() if v is Dictionary else 0
	return {
		"name": nm if nm != "" else "Kitty",
		"look": look,
		"yarn": int(d.get("yarn", 0)),
		"level": maxi(1, int(d.get("level", 1))),
		"coins": int(d.get("coins", 0)),
		"critters": count.call("critters"),
		"rescued": count.call("rescued"),
		"played": int(d.get("played", 0)),
		"made_cat": fl is Dictionary and (fl as Dictionary).has("created_cat"),
	}


## Plays saved game `n` from now on: loads it, or starts a new game there if it's
## empty (keeping the sound and screen settings). The world is built from this
## state, so the caller rebuilds the scene unless `n` was already the one loaded.
func use_slot(n: int) -> void:
	if n == slot and has_slot(n):
		return
	if _dirty and slot > 0:
		save_game()
	var keep := settings.duplicate()
	_reset()
	slot = n
	if has_slot(n):
		load_game()
	else:
		settings = keep
	_write_slots()
	apply_settings()
	coins_changed.emit(coins)
	yarn_changed.emit(yarn)


## Deletes saved game `n` for good (the title menu asks first). If it was the
## one loaded, nothing is loaded now until she picks one.
func delete_slot(n: int) -> void:
	if fresh:
		return
	var dir := DirAccess.open(save_dir)
	if dir:
		for ext in ["", ".bak", ".tmp"]:
			if dir.file_exists(slot_path(n).get_file() + ext):
				dir.remove(slot_path(n).get_file() + ext)
	if n == slot:
		var keep := settings.duplicate()
		_reset()
		settings = keep
		slot = 0
	if n == 1:
		# (So an old save.json doesn't bring it back.)
		_old_done = true
	_write_slots()


## Everything a saved game holds, back to how a new game starts.
func _reset() -> void:
	_dirty = false
	_save_timer = 0.0
	coins = 0
	yarn = 0
	xp = 0
	level = 1
	collected = {}
	flags = {}
	yarn_ids = {}
	owned = {}
	equipped = {}
	badges = {}
	rescued = {}
	critters = {}
	critter_steps = {}
	unlocked_rides = {"dolphin": true}
	unlocked_ride_skins = {"classic": true}
	selected_ride = "dolphin"
	selected_ride_skin = "classic"
	if not _cli_breed:
		player_breed = DEFAULT_BREED
	custom_breed = {}
	saved_my_cat = {}
	before_magic = {}
	settings = DEFAULT_SETTINGS.duplicate()
	current_island = "home_meadow"


## The saved game's data (its .bak if the main file is broken), or null.
func _read_slot(n: int) -> Variant:
	if n <= 0:
		return null
	for path in [slot_path(n), slot_path(n) + ".bak"]:
		if FileAccess.file_exists(path):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data is Dictionary:
				return data
	return null


## slots.json: {"last": the game played last, "old_done": see _move_old_save}.
func _meta() -> Dictionary:
	if FileAccess.file_exists(save_dir + "slots.json"):
		var m: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_dir + "slots.json"))
		if m is Dictionary:
			return m
	return {}


## The game played last, if it's still there; else the first one there is; else 0.
func _last_slot() -> int:
	var last := int(_meta().get("last", 0))
	if last >= 1 and last <= SLOTS and has_slot(last):
		return last
	for n in range(1, SLOTS + 1):
		if has_slot(n):
			return n
	return 0


func _write_slots() -> void:
	if fresh:
		return
	var f := FileAccess.open(save_dir + "slots.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"last": slot, "old_done": _old_done}))
		f.close()


## From before there were three saved games: the one save.json becomes game 1.
## save.json itself is never changed. Until game 1 has been played on this version
## (or deleted), a save.json newer than game 1 is copied in again, so nothing is lost
## on a computer where an older build of the game is still played on it too.
func _move_old_save() -> void:
	var meta := _meta()
	_old_done = bool(meta.get("old_done", false))
	var old := save_dir + OLD_SAVE
	if _old_done or not FileAccess.file_exists(old):
		return
	var one: Variant = _read_slot(1)
	if one is Dictionary and (one as Dictionary).has("played"):
		# Game 1 is this version's own now (only it writes "played").
		_old_done = true
		_write_slots()
		return
	if FileAccess.file_exists(slot_path(1)) and FileAccess.get_modified_time(slot_path(1)) >= FileAccess.get_modified_time(old):
		return
	var dir := DirAccess.open(save_dir)
	if dir == null:
		return
	for ext in ["", ".bak"]:
		if dir.file_exists(OLD_SAVE + ext):
			dir.copy(old + ext, slot_path(1) + ext)
	if meta.is_empty():
		slot = 1
		_write_slots()
