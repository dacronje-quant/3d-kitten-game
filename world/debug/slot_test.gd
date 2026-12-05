class_name SlotTest
extends Node
## --slottest (with --saves=<dir>, never the real saves): the three saved games and
## the title menu, for real (PASS/FAIL).
##   1. The saves: an old save.json becomes game 1 (and is left as it was), a new game in
##      game 2 doesn't touch game 1, switching back loads game 1 again, settings carry
##      into a new game, the last one played is remembered, and deleting works.
##   2. The menu, with real touches: its cards, the bin, "keep", a tap on the red button
##      (not enough), holding it (deletes), the pad's focus. Then Play on another game:
##      the world is built again for it.
##   3. (After that rebuild) it's that game, with no menu. The menu again: Play on the same
##      game just closes it. Deleting this world's game, then a new game: built again.
##   4. (After that) the new game starts in the Cat Creator; the others are still there.
## Each step after a rebuild picks up from Game's metadata.

const META := "slottest"

var meadow: Node3D
var player: KittenPlayer


func _ok(what: String, ok: bool, how := "") -> void:
	var st: Dictionary = Game.get_meta(META, {"stage": 1, "passes": 0, "fails": []})
	if ok:
		st.passes = int(st.passes) + 1
	else:
		(st.fails as Array).append("%s (%s)" % [what, how])
	Game.set_meta(META, st)
	print("SLOT %-40s %s  %s" % [what, "PASS" if ok else "FAIL", how])


func _stage() -> int:
	return int((Game.get_meta(META, {"stage": 1}) as Dictionary).stage)


func _set_stage(n: int) -> void:
	var st: Dictionary = Game.get_meta(META, {"stage": 1, "passes": 0, "fails": []})
	st.stage = n
	Game.set_meta(META, st)


func _finish() -> void:
	var st: Dictionary = Game.get_meta(META, {"passes": 0, "fails": []})
	var fails: Array = st.fails
	print("SLOTTEST %d passed, %d failed" % [int(st.passes), fails.size()])
	for f in fails:
		print("  FAILED: ", f)
	print("SLOTTEST ", "PASS" if fails.is_empty() else "FAIL")
	get_tree().quit(0 if fails.is_empty() else 1)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## A touch at `p` (in the menu's own coordinates), held `hold` seconds.
func _tap(p: Vector2, hold := 0.07) -> void:
	var at := get_viewport().get_final_transform() * p
	for down: bool in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = at
		ev.pressed = down
		Input.parse_input_event(ev)
		await _wait(hold)
	await _wait(0.12)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await get_tree().process_frame
	await _wait(0.05)


func _menu() -> TitleMenu:
	var spot := player.activity as TitleSpot
	return spot.ui if spot else null


## The centre of menu button `what` for game `n` (INF if it isn't there).
func _where(what: String, n: int) -> Vector2:
	var ui := _menu()
	if ui == null:
		return Vector2.INF
	for t in ui.targets():
		if t.do == what and int(t.arg) == n:
			return (t.r as Rect2).get_center()
	return Vector2.INF


func _has(what: String, n: int) -> bool:
	return _where(what, n) != Vector2.INF


## Writes saved game `n` straight to its file: her cat's name, yarn and level.
func _write(n: int, cat_name: String, yarn: int, level: int) -> void:
	var data := {
		"version": 2, "played": int(Time.get_unix_time_from_system()),
		"yarn": yarn, "level": level, "flags": {"created_cat": true},
		"critters": {"ladybug": 0},
		"custom_breed": {"display_name": cat_name, "base_color": "ffd2a0ff"},
	}
	var f := FileAccess.open(Game.slot_path(n), FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


func _clear_dir() -> void:
	var dir := DirAccess.open(Game.save_dir)
	if dir == null:
		return
	for file in dir.get_files():
		if file.ends_with(".json") or file.ends_with(".bak") or file.ends_with(".tmp"):
			dir.remove(file)


func run() -> void:
	if Game.save_dir == "user://" or Game.fresh:
		print("SLOTTEST needs --saves=<dir> and no --fresh (it deletes saves): FAIL")
		get_tree().quit(1)
		return
	match _stage():
		1:
			await _stage_saves()
			await _stage_menu()
		2:
			await _stage_after_switch()
		3:
			await _stage_new_game()
			_finish()


# ---------------------------------------------------------------------------
# 1. The saves themselves
# ---------------------------------------------------------------------------

func _stage_saves() -> void:
	await _wait(0.4)
	_clear_dir()
	# An old save.json, from before there were three.
	var old := {"version": 2, "yarn": 1, "coins": 12, "level": 2, "flags": {"created_cat": true},
		"custom_breed": {"display_name": "Biscuit"}}
	_write_old(old)
	var old_text := FileAccess.get_file_as_string(Game.save_dir + Game.OLD_SAVE)
	Game._move_old_save()
	_ok("old save becomes game 1", Game.has_slot(1) and Game.slot == 1, "has=%s slot=%d" % [Game.has_slot(1), Game.slot])
	_ok("old save.json left as it was", FileAccess.get_file_as_string(Game.save_dir + Game.OLD_SAVE) == old_text)
	_ok("game 1's card", int(Game.slot_info(1).get("yarn", -1)) == 1, str(Game.slot_info(1)))
	Game._move_old_save()
	_ok("not copied again while it's the same", int(Game.slot_info(1).get("yarn", -1)) == 1)
	# An older build of the game still playing on save.json: game 1 follows it.
	await _wait(1.1)
	old.yarn = 3
	_write_old(old)
	Game._move_old_save()
	var info := Game.slot_info(1)
	_ok("a newer save.json is copied again", info.get("name") == "Biscuit" and int(info.get("yarn", -1)) == 3 and int(info.get("level", -1)) == 2,
		str(info))
	_ok("empty games have no card", Game.slot_info(2).is_empty() and Game.slot_info(3).is_empty())
	_ok("first free game is 2", Game.free_slot() == 2, str(Game.free_slot()))
	Game.slot = 0
	Game.use_slot(1)
	_ok("game 1 loads", Game.slot == 1 and Game.yarn == 3 and Game.coins == 12, "slot=%d yarn=%d" % [Game.slot, Game.yarn])

	# A new game in game 2, with the music turned down first.
	Game.settings.music_vol = 0.4
	Game.use_slot(2)
	_ok("new game starts empty", Game.slot == 2 and Game.yarn == 0 and Game.coins == 0 and not Game.has_flag("created_cat"),
		"slot=%d yarn=%d" % [Game.slot, Game.yarn])
	_ok("settings carry into a new game", is_equal_approx(float(Game.settings.music_vol), 0.4))
	_ok("nothing written until it's saved", not Game.has_slot(2))
	Game.yarn = 5
	Game.set_flag("created_cat", true)
	Game.save_game()
	_ok("new game saved as game 2", Game.has_slot(2) and int(Game.slot_info(2).yarn) == 5)
	_ok("game 1 untouched", int(Game.slot_info(1).yarn) == 3 and Game.slot_info(1).name == "Biscuit")
	_ok("last played is game 2", Game._last_slot() == 2, str(Game._last_slot()))
	Game.use_slot(1)
	_ok("back to game 1", Game.slot == 1 and Game.yarn == 3, "yarn=%d" % Game.yarn)
	_ok("last played is game 1", Game._last_slot() == 1)
	_ok("game 2 kept", int(Game.slot_info(2).yarn) == 5)
	# Played (saved) on this version: an old save.json never comes over it again.
	Game.yarn = 4
	Game.save_game()
	await _wait(1.1)
	old.yarn = 50
	_write_old(old)
	Game._move_old_save()
	_ok("game 1 is its own once played here", int(Game.slot_info(1).yarn) == 4, str(Game.slot_info(1).yarn))
	Game.yarn = 3
	Game.save_game()

	# Deleting: another game, then the one being played.
	Game.delete_slot(2)
	_ok("delete game 2", not Game.has_slot(2) and Game.slot_info(2).is_empty() and Game.slot == 1)
	_ok("game 1 survives it", Game.has_slot(1) and Game.yarn == 3)
	Game.delete_slot(1)
	_ok("delete the game being played", not Game.has_slot(1) and Game.slot == 0 and Game.yarn == 0,
		"slot=%d yarn=%d" % [Game.slot, Game.yarn])
	_ok("nothing is last now", Game._last_slot() == 0)
	Game.yarn = 1
	Game.save_game()
	_ok("a save then goes to a free game (1)", Game.slot == 1 and Game.has_slot(1))
	Game.settings.music_vol = 1.0

	# The old save copied in, then deleted before it was played: it doesn't come back.
	_clear_dir()
	Game.slot = 0
	old.yarn = 2
	_write_old(old)
	Game._move_old_save()
	_ok("copied in again (new device)", Game.has_slot(1))
	Game.delete_slot(1)
	Game._move_old_save()
	_ok("a deleted old game stays deleted", not Game.has_slot(1))


func _write_old(data: Dictionary) -> void:
	var f := FileAccess.open(Game.save_dir + Game.OLD_SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


# ---------------------------------------------------------------------------
# 2. The title menu
# ---------------------------------------------------------------------------

func _stage_menu() -> void:
	_clear_dir()
	_write(1, "Biscuit", 3, 2)
	_write(2, "Pepper", 9, 4)
	Game.slot = 0
	Game.use_slot(1)
	# (The world was built before this; the menu treats it as game 1's.)
	var opened := player.open_title_menu()
	await _wait(1.2)
	var ui := _menu()
	var hud := meadow.get("hud") as Control
	_ok("menu opens", opened and ui != null and ui.is_visible_in_tree(), "opened=%s" % opened)
	if ui == null:
		_finish()
		return
	_ok("hud and controls hidden", hud != null and not hud.visible and not player.controls.visible)
	_ok("two games and a new one", _has("play", 1) and _has("play", 2) and _has("new", 3) and not _has("new", 1))
	_ok("bins on the games only", _has("bin", 1) and _has("bin", 2) and not _has("bin", 3))
	var spot := player.activity as TitleSpot
	_ok("rebuild only for another game", not spot.needs_rebuild(1) and spot.needs_rebuild(2) and spot.needs_rebuild(3))
	spot.on_cancel(player)
	_ok("player can't walk away", player.activity == spot)

	# The pad / keys: focus starts on the game played last; X asks, Esc keeps it.
	var t: Dictionary = ui.targets()[ui._focus]
	_ok("focus on the last game", t.do == "play" and int(t.arg) == 1, str(t.do) + str(t.arg))
	await _key(KEY_RIGHT)
	t = ui.targets()[ui._focus]
	_ok("right moves to game 2", int(t.arg) == 2, "%s %s" % [t.do, t.arg])
	await _key(KEY_X)
	_ok("X asks to delete", ui.asking() == 2)
	await _key(KEY_ESCAPE)
	_ok("Esc keeps it", ui.asking() == 0 and Game.has_slot(2))

	# Touch: the bin, then the little x.
	await _tap(_where("bin", 2))
	_ok("bin asks", ui.asking() == 2, str(ui.asking()))
	await _tap(_keep_x(2))
	_ok("x keeps it", ui.asking() == 0 and Game.has_slot(2))
	await _tap(_where("bin", 2))
	await _tap(_where("hold", 2))
	_ok("a tap on the red button isn't enough", Game.has_slot(2) and ui.asking() == 2)
	await _tap(_where("hold", 2), TitleMenu.HOLD_TIME * 0.5)
	await _wait(0.4)
	_ok("letting go early isn't either", Game.has_slot(2) and ui.asking() == 2)
	await _tap(_where("hold", 2), TitleMenu.HOLD_TIME + 0.3)
	_ok("holding deletes it", not Game.has_slot(2) and ui.asking() == 0, "has=%s asking=%d" % [Game.has_slot(2), ui.asking()])
	_ok("its card is a new game now", _has("new", 2) and not _has("bin", 2))
	_ok("the other game is still there", Game.has_slot(1) and Game.slot == 1)

	# Play another game: the world is built again for it.
	_write(2, "Pepper", 9, 4)
	ui.refresh()
	await _wait(0.2)
	_set_stage(2)
	await _tap_and_rebuild(_where("play", 2), "the world was built again")


## The little x (keep it) at the corner of game `n`'s card.
func _keep_x(n: int) -> Vector2:
	# (The whole card also keeps it; the x is the small one.)
	for t in _menu().targets():
		if t.do == "keep" and int(t.arg) == n and (t.r as Rect2).size.x < 100.0:
			return (t.r as Rect2).get_center()
	return Vector2.INF


## Taps `p`, which rebuilds the world: this node goes with the old scene and the
## next step runs in the new one. (Only a timer of its own is awaited meanwhile, so
## nothing is left waiting on it when it goes.)
func _tap_and_rebuild(p: Vector2, what: String) -> void:
	for down: bool in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = get_viewport().get_final_transform() * p
		ev.pressed = down
		Input.parse_input_event(ev)
	var t := Timer.new()
	t.one_shot = true
	add_child(t)
	t.start(0.1)
	await t.timeout
	var ui := _menu()
	_ok("covering for the rebuild", ui != null and ui._covering)
	t.start(6.0)
	await t.timeout
	_ok(what, false, "still here after 6 s")
	_finish()


# ---------------------------------------------------------------------------
# 3. After switching
# ---------------------------------------------------------------------------

func _stage_after_switch() -> void:
	await _wait(0.8)
	_ok("rebuilt into game 2", Game.slot == 2 and Game.yarn == 9 and Game.level == 4, "slot=%d yarn=%d" % [Game.slot, Game.yarn])
	_ok("no menu after the rebuild", player.activity == null and not Game.skip_title, str(player.activity))
	_ok("game 2 is last played", Game._last_slot() == 2)
	_ok("game 1 untouched", int(Game.slot_info(1).yarn) == 3)
	var hud := meadow.get("hud") as Control
	_ok("hud back", hud != null and hud.visible and player.controls.visible)

	# The same game again: the menu just closes.
	player.open_title_menu()
	await _wait(1.2)
	var scene := get_tree().current_scene
	await _tap(_where("play", 2))
	await _wait(0.5)
	_ok("same game: just closes", player.activity == null and get_tree().current_scene == scene and Game.slot == 2)

	# Delete this world's game, then start a new game: built again (it would show Pepper).
	player.open_title_menu()
	await _wait(1.2)
	await _tap(_where("bin", 2))
	await _tap(_where("hold", 2), TitleMenu.HOLD_TIME + 0.3)
	_ok("deleted the game being played", not Game.has_slot(2) and Game.slot == 0)
	var spot := player.activity as TitleSpot
	_ok("its world needs a rebuild", spot != null and spot.needs_rebuild(2) and spot.needs_rebuild(3))
	_set_stage(3)
	await _tap_and_rebuild(_where("new", 3), "the world was built again (new game)")


# ---------------------------------------------------------------------------
# 4. A new game
# ---------------------------------------------------------------------------

func _stage_new_game() -> void:
	await _wait(0.8)
	_ok("new game is game 3", Game.slot == 3 and Game.yarn == 0 and not Game.has_flag("created_cat"))
	_ok("new game opens the Cat Creator", player.activity is CatCreatorSpot, str(player.activity))
	_ok("game 1 still there", Game.has_slot(1) and int(Game.slot_info(1).yarn) == 3)
	_ok("game 3 not written yet", not Game.has_slot(3))
	# A world built from no game: a new game there needs no rebuild.
	var spot := TitleSpot.new()
	spot._world_slot = 0
	_ok("no game loaded: new game needs no rebuild", not spot.needs_rebuild(2) and spot.needs_rebuild(1))
	spot.free()
