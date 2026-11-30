extends Node
## Autoload "Game": coins, Golden Yarn Balls, collected items and flags, with a
## crash-safe save (user://save.json, written via a temp file plus a .bak copy).
## Run with `-- --fresh` to start without loading or writing a save.

signal coins_changed(total: int)
signal yarn_changed(total: int)
signal toast(icon: String, text: String)
signal island_changed(island: String)
signal outfit_changed
## A new outfit item was won (the HUD shows it).
signal item_unlocked(id: String)

const SAVE_PATH := "user://save.json"

var coins := 0
var yarn := 0
var collected: Dictionary = {}
var flags: Dictionary = {}
var yarn_ids: Dictionary = {}
## Outfit items she owns (id -> true) and what she's wearing (slot name -> id).
var owned: Dictionary = {}
var equipped: Dictionary = {}
## The island she is on (scene name, e.g. "beach_bay"); the HUD counts its yarn.
var current_island := "home_meadow":
	set(v):
		if v != current_island:
			current_island = v
			island_changed.emit(v)
var player_breed := "res://kittens/breeds/ginger_tabby.tres"
## Customised kitten saved from the Cat Creator (KittenBreed.to_dict()).
var custom_breed: Dictionary = {}
var fresh := false

var _cli_breed := false
var _dirty := false
var _save_timer := 0.0


func _ready() -> void:
	fresh = "--fresh" in OS.get_cmdline_user_args() or Engine.is_editor_hint()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--breed="):
			player_breed = "res://kittens/breeds/%s.tres" % a.substr(8)
			_cli_breed = true
	if not fresh:
		load_game()


func _process(delta: float) -> void:
	if _dirty:
		_save_timer -= delta
		if _save_timer <= 0.0:
			save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _dirty:
			save_game()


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
	_mark_dirty(1.5)


## Coins that aren't tied to a pickup (goals scored, minigames).
func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)
	Sfx.play("coin")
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
	custom_breed = {}
	player_breed = path
	_mark_dirty(0.5)


func set_custom_breed(b: KittenBreed) -> void:
	if b == null:
		return
	custom_breed = b.to_dict()
	_mark_dirty(0.0)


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
	_mark_dirty(0.0)


func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


func _mark_dirty(delay: float) -> void:
	_dirty = true
	_save_timer = delay if _save_timer <= 0.0 else minf(_save_timer, delay)


func save_game() -> void:
	_dirty = false
	if fresh:
		return
	var data := {
		"version": 1,
		"coins": coins,
		"yarn": yarn,
		"collected": collected,
		"flags": flags,
		"yarn_ids": yarn_ids,
		"owned": owned,
		"equipped": equipped,
		"player_breed": player_breed,
		"custom_breed": custom_breed,
	}
	var tmp := SAVE_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data))
	f.close()
	var dir := DirAccess.open("user://")
	if dir.file_exists(SAVE_PATH.get_file()):
		dir.copy(SAVE_PATH, SAVE_PATH + ".bak")
	dir.rename(tmp, SAVE_PATH)


func load_game() -> void:
	for path in [SAVE_PATH, SAVE_PATH + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			coins = int(data.get("coins", 0))
			yarn = int(data.get("yarn", 0))
			collected = data.get("collected", {})
			flags = data.get("flags", {})
			yarn_ids = data.get("yarn_ids", {})
			owned = data.get("owned", {})
			equipped = data.get("equipped", {})
			player_breed = data.get("player_breed", player_breed)
			var cb: Variant = data.get("custom_breed", {})
			custom_breed = cb if cb is Dictionary else {}
			return
