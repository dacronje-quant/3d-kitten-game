class_name FlyTest
extends Node
## --flytest: flying on wings, with the real controller (PASS/FAIL), see FairyFlight.
## --flyfilm=DIR[,x,y,z,yaw]: fly a little round and save a picture every few frames (windowed).

var meadow: Node3D
var player: KittenPlayer
var streamer: IslandStreamer

var _results: Array = []


func _note(what: String, ok: bool, how: String) -> void:
	_results.append(ok)
	print("FLY %-12s %s  (%s)" % [what, "PASS" if ok else "FAIL", how])


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _secs(s: float) -> void:
	await _ticks(roundi(s * Engine.physics_ticks_per_second))


func _hands_off() -> void:
	player.ai_jump = false
	player.ai_move = Vector3.ZERO


func _until_down(most: float) -> float:
	var t := 0.0
	while not player.is_on_floor() and t < most:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return t


func run() -> bool:
	player.ai_active = true
	var f := player.flight
	var spot := (meadow.get_node("HubLanding") as Node3D).global_position
	# Without wings she only jumps.
	Game.unequip("back")
	player.place_at(spot)
	await _secs(0.5)
	var y0 := player.global_position.y
	player.ai_jump = true
	var top := y0
	for i in 90:
		await get_tree().physics_frame
		top = maxf(top, player.global_position.y)
	_hands_off()
	_note("no wings", top - y0 < 2.8 and not f.can_fly() and player.is_on_floor(), "peak %.1f m" % (top - y0))
	# Which things count as wings.
	var which := {}
	for it: Dictionary in OutfitCatalog.items():
		if int(it.slot) == OutfitCatalog.Slot.BACK and FairyFlight.is_wings(it.id):
			which[it.shape] = true
	_note("which wings", which.size() == 5 and which.has("fairy_wings") and not FairyFlight.is_wings("") and not FairyFlight.is_wings("jetpack_silver"), ", ".join(which.keys()))
	# A quick tap is the ordinary jump.
	Game.unlock_item("fairy_wings_bubblegum", true, false)
	player.place_at(spot)
	await _secs(0.5)
	player.ai_jump = true
	await _secs(0.12)
	player.ai_jump = false
	var flew := false
	for i in 60:
		await get_tree().physics_frame
		flew = flew or f.on
	_note("tap", not flew and player.is_on_floor(), "flew=%s" % flew)
	# Hold: up she goes. Let go: she floats down and lands softly, all by herself.
	player.place_at(spot)
	player.checkpoint = null
	await _secs(0.5)
	var falls := player.falls
	y0 = player.global_position.y
	player.ai_jump = true
	await _secs(3.0)
	var up := player.global_position.y - y0
	var was_on := f.on and f.rising
	_hands_off()
	var t := 0.0
	var last_vy := 0.0
	while not player.is_on_floor() and t < 20.0:
		last_vy = player.velocity.y
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	await _secs(0.2)
	_note("hold", was_on and up > 12.0, "%.1f m up in 3 s" % up)
	_note("let go", player.is_on_floor() and not f.on and t < 10.0 and last_vy > -2.6 and player.falls == falls, "down in %.1f s, landing at %.1f m/s" % [t, last_vy])
	# Tapping works as well as holding, and the stick steers.
	player.place_at(spot + Vector3.UP * 12.0)
	var p0 := player.global_position
	for i in 12:
		player.ai_move = Vector3(1, 0, 0)
		player.ai_jump = true
		await _secs(0.1)
		player.ai_jump = false
		await _secs(0.3)
	var gone := player.global_position - p0
	_note("taps", f.on and gone.y > 2.0 and gone.x > 25.0, "%.0f m along, %.1f m up" % [gone.x, gone.y])
	# She waits in the air while a menu is open.
	_hands_off()
	var y1 := player.global_position.y
	player.toggle_emote_wheel()
	await _secs(1.5)
	var waited := absf(player.global_position.y - y1) < 1.5 and f.on
	player.close_emote_wheel()
	_note("menu", waited, "moved %.1f m" % (player.global_position.y - y1))
	# The wings open by themselves when she drops a long way.
	player.place_at(spot + Vector3.UP * 40.0)
	await _secs(1.2)
	# (High up she still comes down quickly, but well under the speed that opened them.)
	_note("falling", f.on and player.velocity.y > -FairyFlight.CATCH * 0.8, "%.1f m/s" % player.velocity.y)
	# Take them off in the air: no more flying.
	Game.unequip("back")
	await _ticks(3)
	var off := not f.on and not f.can_fly()
	Game.equip("fairy_wings_bubblegum")
	_note("take off", off, "")
	# Only so high.
	player.place_at(spot + Vector3.UP * 55.0)
	player.ai_jump = true
	await _secs(8.0)
	_note("top", f.on and player.global_position.y < FairyFlight.TOP + 0.5 and player.global_position.y > FairyFlight.TOP - 4.0, "%.1f m" % player.global_position.y)
	_hands_off()
	# She can come down on top of the Giant Oak; without wings there's nothing to stand on.
	var oak := meadow.get_node("Oak") as Landmark
	player.place_at(oak.global_position + Vector3(1.0, oak.climb_top + 24.0, 0.5))
	await _secs(6.0)
	var on_tree := player.is_on_floor() and oak.local_height(player.global_position) > oak.climb_top + 11.0
	var tree_h := oak.local_height(player.global_position)
	Game.unequip("back")
	await _secs(1.5)
	var through := oak.local_height(player.global_position) < oak.climb_top + 9.0
	Game.equip("fairy_wings_bubblegum")
	_note("treetop", on_tree and through, "stands at %.1f m, without wings %.1f m" % [tree_h, oak.local_height(player.global_position)])
	# Over the sea there's no hovering: she floats down into the water and a sea friend
	# comes up under her (not a fall, and no trip back to land).
	falls = player.falls
	player.place_at(Vector3(120.0, 9.0, 20.0))
	player.ai_jump = true
	await _secs(0.3)
	_hands_off()
	var sea_on := f.on
	t = 0.0
	while not (player.activity is Dolphin) and t < 14.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	var at := player.global_position
	_note("sea", sea_on and player.activity is Dolphin and not f.on and player.falls == falls and Vector2(at.x - 120.0, at.z - 20.0).length() < 12.0, "sea friend after %.1f s" % t)
	# On her sea friend the map, the menu and the Critter Book still open; it waits,
	# bobbing, with her on its back, and she rides on once they're closed.
	await _secs(2.0)
	var ride := player.activity as Dolphin
	var menus_ok := ride != null
	var how := ""
	for overlay: String in ["map", "menu", "book"]:
		if overlay == "map":
			player.toggle_world_map()
		elif overlay == "menu":
			player.toggle_settings()
		else:
			player.toggle_critter_book()
		var open := player.has_overlay_open()
		await _secs(1.5)
		var held := ride != null and player.activity == ride and player.global_position.distance_to(ride.global_position) < 2.5
		if overlay == "map":
			player.close_world_map()
		elif overlay == "menu":
			player.close_settings()
		else:
			player.close_critter_book()
		await _secs(0.4)
		var freed := not player.has_overlay_open() and (player.controls == null or not player.controls.block_rect.has_area())
		menus_ok = menus_ok and open and held and freed
		how += "%s %s  " % [overlay, "ok" if open and held and freed else "NO (open %s, on board %s, closed %s)" % [open, held, freed]]
	_note("menus at sea", menus_ok and player.activity == ride, how.strip_edges())
	player.end_activity()
	# At the edge of the world the wind turns her back.
	player.place_at(Vector3(390.0, 20.0, 20.0))
	player.ai_jump = true
	player.ai_move = Vector3(1, 0, 0)
	await _secs(12.0)
	var r := Vector2(player.global_position.x, player.global_position.z).length()
	_note("edge", f.on and r < FairyFlight.EDGE + 6.0, "%.0f m out" % r)
	_hands_off()
	# Up to Sky Castle from below, and off it again.
	var castle := streamer.ensure_loaded("sky_castle")
	var c := castle.global_position
	var ground := c.y + castle.ground_y
	var edge_of := c + Vector3(-castle.radius - 14.0, ground - 34.0 - c.y, 0.0)
	player.place_at(edge_of)
	await _ticks(2)
	falls = player.falls
	player.ai_jump = true
	await _secs(8.0)
	var high := player.global_position.y
	player.ai_jump = false
	player.ai_move = Vector3(1, 0, 0)
	await _secs(3.2)
	_hands_off()
	t = 0.0
	while not player.is_on_floor() and t < 15.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_note("sky castle", high > ground + 4.0 and player.is_on_floor() and player.global_position.y > ground - 2.0 and player.falls == falls, "up at %.0f m, landed at %.0f m (falls %d)" % [high, player.global_position.y, player.falls - falls])
	player.place_at(c + Vector3(-castle.radius - 14.0, ground + 3.0 - c.y, 0.0))
	player.ai_move = Vector3(-1, 0, 0)
	await _secs(9.0)
	_note("off the rim", f.on and player.falls == falls and player.global_position.y < ground - 10.0, "at %.0f m, falls %d" % [player.global_position.y, player.falls - falls])
	_hands_off()
	# Down on top of every landmark, and off again: she comes to stand somewhere, always.
	for far in streamer.distant:
		var id := far.island_id()
		var isle := streamer.ensure_loaded(id)
		var mark := isle.main_climb().get_parent() as Landmark if isle.main_climb() else null
		if mark == null:
			continue
		falls = player.falls
		player.place_at(mark.global_position + Vector3(1.6, mark.climb_top + 26.0, 1.1))
		var took := await _until_down(60.0)
		await _secs(0.5)
		var stood := player.is_on_floor()
		var stand := mark.local_height(player.global_position)
		# Off again, outwards.
		player.ai_jump = true
		player.ai_move = Vector3(1, 0, 0)
		await _secs(2.5)
		_hands_off()
		var left := f.on and player.global_position.distance_to(mark.global_position) > 4.0
		await _ticks(2)
		_note("on " + id, stood and left and player.falls == falls, "stands at %.1f m of %.1f after %.0f s" % [stand, mark.climb_top, took])
	# Inside the Wizard's Tower: up to the ceiling and no further, and down again.
	var tower := streamer.ensure_loaded("wizards_tower").main_climb().get_parent() as WizardTower
	falls = player.falls
	player.place_at(tower.global_position + Vector3(0.0, 0.6, 6.0))
	await _secs(0.6)
	player.ai_jump = true
	high = 0.0
	var wide := 0.0
	for i in 12 * 60:
		player.ai_move = Vector3.RIGHT.rotated(Vector3.UP, i * 0.01)
		await get_tree().physics_frame
		high = maxf(high, tower.local_height(player.global_position))
		wide = maxf(wide, Vector2(player.global_position.x - tower.global_position.x, player.global_position.z - tower.global_position.z).length())
	_hands_off()
	t = await _until_down(40.0)
	_note("in the tower", wide < WizardTower.WALL and player.falls == falls and player.is_on_floor(), "up to %.1f m, %.1f m from the middle, down after %.1f s at %.1f m" % [high, wide, t, tower.local_height(player.global_position)])
	# The gift by her house: she walks in, and has wings.
	var gift := meadow.find_child("WingGift", true, false) as WingGift
	if gift:
		WingGift.for_bots = true
		Game.unequip("back")
		var from := gift.global_position + Vector3(0.0, 0.2, 3.0)
		player.place_at(from)
		await _secs(0.4)
		player.ai_move = Vector3(0, 0, -1)
		await _secs(0.8)
		_hands_off()
		await _secs(3.5)
		_note("the gift", Game.owned.has("fairy_wings_lavender") and f.has_wings() and player.is_on_floor(), str(Game.equipped.get("back", "-")))
		WingGift.for_bots = false
	else:
		_note("the gift", false, "not there")
	# On paws in a race.
	player.place_at(spot)
	await _secs(0.4)
	var gate := meadow.get_node_or_null("Wave1Props/PawPrixGate") as Node3D
	var arena := RaceArena.enter(player, gate, "home_meadow", false)
	await _secs(0.4)
	arena.skip_countdown()
	await _secs(0.3)
	y0 = player.global_position.y
	player.ai_jump = true
	flew = false
	top = y0
	for i in 80:
		await get_tree().physics_frame
		flew = flew or f.on
		top = maxf(top, player.global_position.y)
	_hands_off()
	arena.return_to_island(true)
	await _secs(0.5)
	_note("race", not flew and top - y0 < 3.2 and f.can_fly(), "peak %.1f m, after it can fly: %s" % [top - y0, f.can_fly()])
	var ok := not _results.has(false)
	print("FLYTEST ", "PASS" if ok else "FAIL")
	return ok


# ---------------------------------------------------------------------------

func film(what: String) -> void:
	var v := what.split(",")
	DirAccess.make_dir_recursive_absolute(v[0])
	player.ai_active = true
	if v.size() > 4:
		player.place_at(Vector3(float(v[1]), float(v[2]), float(v[3])), deg_to_rad(float(v[4])))
		(player.camera as FollowCamera).yaw = deg_to_rad(float(v[4])) + PI
		player.camera.snap_to_target()
	await _secs(1.2)
	var fwd := player.facing()
	var side := Vector3(fwd.z, 0.0, -fwd.x)
	# [seconds, hold, stick]
	var plan := [[0.6, false, Vector3.ZERO], [2.6, true, Vector3.ZERO], [1.6, true, fwd], [1.6, false, fwd], [1.8, false, (fwd + side).normalized()],
		[1.6, true, (side - fwd * 0.3).normalized()], [2.0, false, Vector3.ZERO], [5.0, false, Vector3.ZERO]]
	var n := 0
	var tick := 0
	for p: Array in plan:
		player.ai_jump = p[1]
		player.ai_move = p[2]
		if player.controls:
			player.controls.jump_held = p[1]
		for i in roundi(float(p[0]) * 60.0):
			await get_tree().physics_frame
			tick += 1
			if tick % 24 == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/f%02d.png" % [v[0], n])
				n += 1
	print("FLYFILM ", n, " pictures")
