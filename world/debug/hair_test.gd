class_name HairTest
extends Node
## --hairtest: up Rapunzel's hair, the golden wings, off her balcony and down again, with
## the real controller (PASS/FAIL), see Rapunzel and HairRide.
## --hairfilm=DIR: the same as a series of pictures (windowed).

var meadow: Node3D
var player: KittenPlayer
var streamer: IslandStreamer

var _home: Rapunzel
var _results: Array = []
var _dir := ""
var _n := 0
var _tick := 0


func _note(what: String, ok: bool, how: String) -> void:
	_results.append(ok)
	print("HAIR %-12s %s  (%s)" % [what, "PASS" if ok else "FAIL", how])


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		_tick += 1
		if _dir != "" and _tick % 22 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/f%02d.png" % [_dir, _n])
			_n += 1


func _secs(s: float) -> void:
	await _ticks(roundi(s * 60.0))


func _hands_off() -> void:
	player.ai_jump = false
	player.ai_move = Vector3.ZERO


func _where() -> Vector3:
	return _home.to_local(player.global_position)


## Ends once she does nothing in particular any more; how long that took.
func _until_done(most := 15.0) -> float:
	var t := 0.0
	while player.activity and t < most:
		await _ticks(1)
		t += 1.0 / 60.0
	return t


func _until_down(most := 12.0) -> float:
	var t := 0.0
	while not player.is_on_floor() and not player.activity is Dolphin and t < most:
		await _ticks(1)
		t += 1.0 / 60.0
	return t


func _find_her() -> void:
	player.ai_active = true
	var island := streamer.ensure_loaded("wizards_tower")
	_home = island.find_children("*", "Rapunzel", true, false)[0] as Rapunzel
	Game.unequip("back")
	Game.owned.erase(Rapunzel.GIFT)
	player.place_at(_home.to_global(Rapunzel.COIL + Vector3(0.6, 0.3, 7.5)), atan2(-_home.outward().x, -_home.outward().z))
	if player.camera:
		(player.camera as FollowCamera).yaw = atan2(_home.outward().x, _home.outward().z)
		player.camera.snap_to_target()


func run() -> bool:
	_find_her()
	await _secs(1.0)
	# She walks up to the coil: the braid is what there is to do.
	player.ai_move = -_home.outward()
	await _secs(0.9)
	_hands_off()
	await _secs(0.3)
	var best := player.best_interactable()
	_note("at the coil", best is HairRide and not (best as HairRide).down and player.is_on_floor(), "%s at %s" % [best.name if best else "nothing", _where().snappedf(0.1)])
	# Up.
	var falls := player.falls
	player.ai_action = true
	await _ticks(3)
	var going := player.activity is HairRide
	var off := 0.0
	var t := 0.0
	var high := 0.0
	while player.activity and t < 15.0:
		await _ticks(1)
		t += 1.0 / 60.0
		var y := _where().y
		high = maxf(high, y)
		if t > 0.5 and high < Rapunzel.RAIL_TOP - 1.0:
			off = maxf(off, player.global_position.distance_to(_home.braid_at(y)))
	await _secs(0.4)
	_note("up the hair", going and t < 8.0 and off < 0.75 and player.is_on_floor() and absf(_where().y - Rapunzel.DECK) < 0.3, "%.1f s, at most %.2f m off it, at %s" % [t, off, _where().snappedf(0.1)])
	# The golden wings.
	await _secs(3.0)
	_note("golden wings", Game.owned.has(Rapunzel.GIFT) and player.flight.has_wings() and player.is_on_floor(), str(Game.equipped.get("back", "-")))
	# The railing holds her, wherever she runs to.
	var lowest := INF
	for k in 12:
		player.place_at(_home.to_global(Rapunzel.WELCOME))
		player.ai_move = Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 12.0)
		await _secs(1.0)
		lowest = minf(lowest, _where().y)
	_hands_off()
	_note("railing", lowest > Rapunzel.DECK - 0.1, "lowest %.2f m, floor %.1f m" % [lowest, Rapunzel.DECK])
	# Petting her lights up her hair.
	player.place_at(_home.to_global(Vector3(0.65, Rapunzel.DECK + 0.1, 1.3)))
	await _secs(0.4)
	best = player.best_interactable()
	var name_of := best.get_script().get_global_name() as String if best else "nothing"
	player.ai_action = true
	await _secs(0.3)
	_note("pet her", best is PetSpot and float(_home.get("_magic")) > 0.5, name_of)
	await _until_done()
	await _secs(0.6)
	# Off the balcony on her wings, and down softly.
	player.ai_jump = true
	player.ai_move = _home.outward()
	await _secs(2.0)
	_hands_off()
	var flew := player.flight.on and _where().z > 5.0
	t = await _until_down(30.0)
	# (Out over the sea she floats down into the water and a sea friend picks her up.)
	_note("fly off", flew and player.falls == falls and _where().y < 6.0 and t < 20.0, "down after %.1f s at %s%s" % [t, _where().snappedf(0.1), ", on a sea friend" if player.activity is Dolphin else ""])
	if player.activity:
		player.end_activity()
	# And back on to it from the air.
	player.place_at(_home.to_global(Vector3(1.3, Rapunzel.DECK + 7.0, 1.6)))
	await _until_down()
	_note("land there", absf(_where().y - Rapunzel.DECK) < 0.3, "at %s" % _where().snappedf(0.1))
	# Down along the braid.
	player.place_at(_home.to_global(Vector3(0.3, Rapunzel.DECK + 0.1, 2.5)))
	await _secs(0.4)
	best = player.best_interactable()
	player.ai_action = true
	await _ticks(3)
	going = player.activity is HairRide and (player.activity as HairRide).down
	t = await _until_done()
	var low := _where().y
	await _ticks(3)
	await _until_down()
	await _secs(0.3)
	_note("slide down", going and t < 8.0 and low < 2.5 and player.is_on_floor() and _where().y < 1.0 and player.falls == falls, "%s, %.1f s, lands at %s, on %s%s" % [best.name if best else "nothing", t, _where().snappedf(0.1), player.get_last_slide_collision().get_collider() if player.is_on_floor() and player.get_last_slide_collision() else "nothing", ", flying" if player.flight.on else ""])
	# Letting go half way.
	player.place_at(_home.to_global(Rapunzel.COIL + Vector3(0.6, 0.3, 2.4)))
	await _secs(0.7)
	player.ai_action = true
	await _secs(2.0)
	high = _where().y
	player.ai_jump = true
	await _ticks(4)
	player.ai_jump = false
	var let_go := player.activity == null
	await _until_down(20.0)
	_note("let go", let_go and high > 6.0 and player.is_on_floor() and player.falls == falls, "at %.0f m up, then at %s" % [high, _where().snappedf(0.1)])
	var ok := not _results.has(false)
	print("HAIRTEST ", "PASS" if ok else "FAIL")
	return ok


func film(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	_find_her()
	await _secs(1.2)
	_dir = dir
	player.ai_move = -_home.outward()
	await _secs(0.85)
	_hands_off()
	await _secs(0.5)
	player.ai_action = true
	await _ticks(3)
	await _until_done()
	await _secs(3.4)
	player.ai_jump = true
	player.ai_move = _home.outward()
	if player.controls:
		player.controls.jump_held = true
	await _secs(1.6)
	_hands_off()
	if player.controls:
		player.controls.jump_held = false
	await _secs(0.8)
	player.place_at(_home.to_global(Vector3(0.3, Rapunzel.DECK + 0.1, 2.5)), atan2(_home.outward().x, _home.outward().z))
	await _secs(0.5)
	player.ai_action = true
	await _ticks(3)
	await _until_done()
	await _secs(1.2)
	print("HAIRFILM ", _n, " pictures")
