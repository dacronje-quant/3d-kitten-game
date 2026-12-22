class_name MenuTapTest
extends Node
## `--menutaptest`: uses every menu the way she does, with real finger taps at the
## places where things are drawn, and checks that each tap did what it shows.
## (Catches a button that moved while the area that listens for it did not, or
## something invisible lying on top of it.)

var meadow: Node3D
var player: KittenPlayer
var controls: TouchControls
var results: Array = []


func run() -> bool:
	await _wait(0.6)
	await _settings()
	await _emotes()
	await _wardrobe()
	await _map()
	await _rides()
	await _races()
	await _school()
	await _creator()
	var ok := true
	for r in results:
		print("MENUTAP %-22s %s  %s" % [r[0], "PASS" if r[1] else "FAIL", r[2]])
		ok = ok and bool(r[1])
	print("MENUTAPTEST ", "PASS" if ok else "FAIL")
	return ok


func _note(what: String, ok: bool, info := "") -> void:
	results.append([what, ok, info])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## A quick tap at `p` (in the menus' own 1600-wide coordinates).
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


func _tap_button(b: Control) -> void:
	await _tap(b.get_global_rect().get_center() if b.scale == Vector2.ONE else b.get_global_transform() * (b.size * 0.5))


func _button(root: Node, text: String) -> Button:
	if root == null:
		return null
	for n in root.find_children("*", "Button", true, false):
		var pill := n.get_node_or_null("Pill")
		var word := str(pill.get("short_text")) if pill else (n as Button).text
		if word == text and (n as Button).is_visible_in_tree():
			return n
	return null


func _settings() -> void:
	await _tap(controls.settings_center())
	await _wait(0.6)
	var ui := player._settings_ui
	_note("settings opens", ui != null)
	if ui == null:
		return
	await _tap(ui.more_rect().get_center())
	await _wait(0.4)
	_note("settings drawer", ui._more)
	var wrong := ""
	for i in SettingsUI.ITEMS.size():
		var key := str(SettingsUI.ITEMS[i].id)
		if SettingsUI.ITEMS[i].kind == "action":
			continue
		var old: Variant = Game.get_setting(key, null)
		var cr := ui.control_rect(i)
		# The left end of the volume beans, the last of the three speeds.
		var x := 0.1 if SettingsUI.ITEMS[i].kind == "slider" else (0.9 if SettingsUI.ITEMS[i].kind == "sens" else 0.3)
		await _tap(cr.position + cr.size * Vector2(x, 0.5))
		if Game.get_setting(key, null) == old:
			wrong += key + " "
		Game.set_setting(key, old)
	_note("settings switches", wrong == "", wrong)
	await _tap(ui._close_center())
	await _wait(0.4)
	_note("settings closes", player._settings_ui == null)


func _emotes() -> void:
	await _tap(controls.emote_center())
	await _wait(0.6)
	var w := player._emote_wheel
	_note("emotes open", w != null)
	if w == null:
		return
	await _tap(w._petal_center(3))
	await _wait(0.2)
	_note("emote plays", player._emote_wheel == null and player.active_emote == "wave", "emote=%s" % player.active_emote)
	player.clear_emote()
	await _wait(0.3)


func _wardrobe() -> void:
	for it in OutfitCatalog.items().slice(0, 60):
		Game.unlock_item(str(it.id), false, true)
	await _tap(controls.wardrobe_center())
	await _wait(0.8)
	var ui := meadow.find_children("*", "WardrobeUI", true, false)
	_note("wardrobe opens", ui.size() == 1)
	if ui.is_empty():
		return
	var w := ui[0] as WardrobeUI

	await _tap(w._tab_center(2))
	_note("wardrobe tabs", w.slot == 2, "slot=%d" % w.slot)
	await _tap(w._tab_center(0))
	var items := w._slot_items()
	if items.size() > 1:
		var id := items[1]
		var was: bool = Game.equipped.values().has(id)
		await _tap(w._grid_rect().position + w._chip_local_rect(1).get_center())
		_note("wardrobe wears", Game.equipped.values().has(id) != was, id)
	await _tap(w._close_center())
	await _wait(0.6)
	_note("wardrobe closes", player.activity == null)


func _map() -> void:
	await _tap(controls.map_center())
	await _wait(0.8)
	var m := player._map_ui
	_note("map opens", m != null)
	if m == null:
		return
	var wrong := ""
	var spots := m.island_screen_positions()
	for id in spots:
		if id == "home_meadow":
			continue
		await _tap(spots[id])
		if str(m._selected) != str(id):
			wrong += "%s->%s " % [id, m._selected]
	_note("map islands", wrong == "", wrong)
	await _tap(m._close_center())
	await _wait(0.4)
	_note("map closes", player._map_ui == null)


func _rides() -> void:
	var rp := meadow.get_node_or_null("Wave1Props/RidePicker") as RidePicker
	player.start_activity(rp, true)
	await _wait(0.8)
	var root := rp.root_ctrl
	var n := 0
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and not (b as Button).disabled:
			n += 1
	_note("sea friends opens", n > 2, "%d buttons" % n)
	var close := root.find_child("Close", true, false) as Button
	if close:
		await _tap_button(close)
	await _wait(0.4)
	_note("sea friends closes", player.activity == null)


func _races() -> void:
	var gate := meadow.get_node_or_null("Wave1Props/PawPrixGate") as RaceGate
	player.start_activity(gate, true)
	await _wait(0.9)
	await _tap_button(gate._tab_btns[1])
	var cup := gate._active_tab == 1
	await _tap_button(gate._tab_btns[0])
	_note("paw prix tabs", cup and gate._active_tab == 0)
	await _tap_button(gate._go_btn)
	await _wait(0.8)
	var arena := RaceArena.active
	_note("paw prix GO", arena != null and player.activity == null)
	if arena == null:
		return
	await _wait(3.2)
	_note("race starts", arena.phase == "racing", arena.phase)
	await _tap_button(arena.hud._leave_btn)
	await _wait(0.6)
	_note("race Leave", RaceArena.active == null)


func _school() -> void:
	var t: TeacherNpc
	for n in meadow.find_children("*", "", true, false):
		if n is TeacherNpc:
			t = n
	player.start_activity(t, true)
	await _wait(0.9)
	_note("school opens", t._class_buttons.size() == 3)
	await _tap_button(t._class_buttons[1])
	await _wait(0.8)
	var a := SchoolArena.active
	_note("class starts", a != null and a.game_id == "copy_teacher")
	if a == null:
		return
	var h := a.hud
	var intro := h.intro_visible()
	await _tap(Vector2(h._intro_rect().get_center().x, h._intro_rect().end.y - 70.0))
	_note("class GO! button", intro and not h.intro_visible())
	var limit := 8.0
	while a.phase != "turn" and limit > 0.0:
		await _wait(0.1)
		limit -= 0.1
	await _tap(h._copy_centers[h._move_index(a.copy_target_id)])
	_note("copy a move", a._stars == 1, "stars=%d" % a._stars)
	a._complete_class(4, 5, 5, 5, false)
	await _wait(1.0)
	# (The card ignores taps at first, so a last hurried tap in class doesn't close it.)
	limit = 4.0
	while h._victory_lock > 0.0 and limit > 0.0:
		await _wait(0.1)
		limit -= 0.1
	var again := _button(h._victory_root, "AGAIN")
	var found := again != null
	if found:
		await _tap_button(again)
	await _wait(0.4)
	_note("class Play Again", found and h._victory_root == null and not a._victory)
	a.skip_intro()
	await _tap_button(h._leave_btn)
	await _wait(0.6)
	_note("Back to School", SchoolArena.active == null)


func _creator() -> void:
	player.open_cat_creator(false)
	await _wait(1.0)
	var found := meadow.find_children("*", "CatCreatorUI", true, false)
	_note("cat creator opens", found.size() == 1)
	if found.is_empty():
		return
	var ui := found[0] as CatCreatorUI
	var wrong := ""
	for i in [1, 2, 3, 0]:
		await _tap_button(ui._tab_buttons[i])
		await _wait(0.15)
		if ui._tab != i:
			wrong += "%d->%d " % [i, ui._tab]
	_note("cat creator tabs", wrong == "", wrong)
	await _tap_button(ui._play_btn)
	await _wait(1.0)
	_note("cat creator done", player.activity == null)
