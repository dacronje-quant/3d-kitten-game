class_name KittycornTest
extends Node
## --kittycorntest: up on the Sky Castle's roof, into a kittycorn and back again, with the real
## controller (PASS/FAIL), see KittycornGarden and KittycornMagic.
## --kittycornfilm=DIR: the same as a series of pictures (windowed).

var meadow: Node3D
var player: KittenPlayer
var streamer: IslandStreamer

var _home: KittycornGarden
var _results: Array = []
var _dir := ""
var _n := 0
var _tick := 0


func _note(what: String, ok: bool, how: String) -> void:
	_results.append(ok)
	print("KITTYCORN %-14s %s  (%s)" % [what, "PASS" if ok else "FAIL", how])


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		_tick += 1
		if _dir != "" and _tick % 15 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/f%02d.png" % [_dir, _n])
			_n += 1


func _secs(s: float) -> void:
	await _ticks(roundi(s * 60.0))


func _where() -> Vector3:
	return _home.to_local(player.global_position)


## Ends once she does nothing in particular any more; how long that took.
func _until_done(most := 12.0) -> float:
	var t := 0.0
	while player.activity and t < most:
		await _ticks(1)
		t += 1.0 / 60.0
	return t


## Runs to a spot in the garden (true if she gets there).
func _run_to(p: Vector2, most := 5.0) -> bool:
	var t := 0.0
	while t < most:
		var to := _home.to_global(Vector3(p.x, 0.0, p.y)) - player.global_position
		to.y = 0.0
		if to.length() < 0.3:
			break
		player.ai_move = to.normalized() * clampf(to.length() / 1.2, 0.35, 1.0)
		await _ticks(1)
		t += 1.0 / 60.0
	player.ai_move = Vector3.ZERO
	await _secs(0.3)
	return t < most


func _go() -> void:
	player.ai_active = true
	var island := streamer.ensure_loaded("sky_castle")
	_home = island.find_children("*", "KittycornGarden", true, false)[0] as KittycornGarden
	# At the gap in the railing, where the climb ends.
	player.place_at(_home.to_global(Vector3(sin(0.56) * 4.6, 0.1, cos(0.56) * 4.6)))
	if player.camera:
		player.camera.snap_to_target()


func _look() -> String:
	return "%s %s" % [player.breed.display_name, JSON.stringify(player.breed.to_dict()).md5_text().left(6)]


func run() -> bool:
	_go()
	Game.owned.erase(KittycornMagic.GIFT)
	Game.flags.erase("kittycorn")
	# A cat of her own, in a hat, a coat and shoes.
	var mine := (load("res://kittens/breeds/siamese.tres") as KittenBreed).duplicate() as KittenBreed
	mine.head_size = 1.11
	player.set_custom_breed(mine)
	for id: String in ["beanie_sky", "coat_golden", "sneakers_mint", "scarf_cherry", "fairy_wings_sky"]:
		Game.unlock_item(id, true, false)
	var look := _look()
	var clothes := Game.equipped.duplicate()
	await _secs(1.2)
	# Up the edge of the meadow and on to the heart.
	var there := await _run_to(KittycornGarden.HEART)
	var best := player.best_interactable()
	_note("on the heart", there and best is KittycornMagic and best.icon == Interactable.Icon.HORN and player.is_on_floor() and absf(_where().y - KittycornGarden.lawn(KittycornGarden.HEART.length()) - 0.1) < 0.12,
		"%s at %s" % [best.name if best else "nothing", _where().snappedf(0.01)])
	# Abracadabra.
	player.ai_action = true
	await _ticks(3)
	var going := player.activity is KittycornMagic
	var t := await _until_done()
	_note("a kittycorn", going and t < 5.0 and player.is_kittycorn() and player.kitten.breed.kittycorn and player.kitten.info.has("horn_tip") and not Game.equipped.has("hat")
		and not Game.equipped.has("coat") and not Game.equipped.has("paws") and Game.equipped.get("back", "") == "fairy_wings_sky", "%.1f s, wears %s" % [t, Game.equipped])
	await _secs(3.2)
	_note("her collar", Game.owned.has(KittycornMagic.GIFT) and Game.equipped.get("neck", "") == KittycornMagic.GIFT, str(Game.equipped.get("neck", "-")))
	_note("in the mirror", MagicMirror.choices().has("res://kittens/npc/kittycorn.tres") and not MagicMirror.breed_paths().has("res://kittens/npc/kittycorn.tres"), "%d cats" % MagicMirror.choices().size())
	# The game is closed and opened again.
	var kept: Dictionary = JSON.parse_string(JSON.stringify({"c": Game.custom_breed, "b": Game.before_magic, "e": Game.equipped}))
	Game.custom_breed = kept.c
	Game.before_magic = kept.b
	Game.equipped = kept.e
	_note("saved", Game.load_player_breed().kittycorn and not Game.look_before_magic().kittycorn, Game.look_before_magic().display_name)
	# On wings she flies, horn and all.
	player.ai_jump = true
	await _secs(1.2)
	var flew := player.flight.on
	player.ai_jump = false
	t = 0.0
	while not player.is_on_floor() and t < 20.0:
		await _ticks(1)
		t += 1.0 / 60.0
	_note("flies", flew and _where().length() < 9.0, "down at %s" % _where().snappedf(0.1))
	# And back again.
	player.place_at(_home.to_global(Vector3(0.6, 0.8, 1.4)))
	await _secs(0.6)
	await _run_to(KittycornGarden.HEART)
	best = player.best_interactable()
	var cat_icon := best is KittycornMagic and best.icon == Interactable.Icon.CAT
	player.ai_action = true
	await _ticks(3)
	await _until_done()
	_note("back again", cat_icon and _look() == look and Game.equipped == clothes and player.kitten.breed.skin == KittenBreed.SkinType.GOLDEN, "%s, was %s; wears %s" % [_look(), look, Game.equipped])
	# Once more: the collar is put on at once now. What she takes off and puts on stays so.
	await _secs(0.8)
	player.ai_action = true
	await _ticks(3)
	await _until_done()
	var collar := str(Game.equipped.get("neck", ""))
	Game.equip("crown_golden")
	await _secs(0.8)
	player.ai_action = true
	await _ticks(3)
	await _until_done()
	_note("a new hat", collar == KittycornMagic.GIFT and Game.equipped.get("hat", "") == "crown_golden" and Game.equipped.get("neck", "") == "scarf_cherry" and _look() == look, str(Game.equipped))
	# Pulled away in the middle of it: she is one or the other.
	await _secs(0.8)
	player.ai_action = true
	await _secs(2.1)
	var mid := player.activity is KittycornMagic
	player.end_activity()
	await _secs(1.0)
	_note("stopped", mid and player.is_kittycorn() == player.kitten.breed.kittycorn and _home.magic.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D and c.visible).is_empty(), "kittycorn: %s" % player.is_kittycorn())
	# A kittycorn out of the cat maker has something to turn back into too.
	player.set_custom_breed(KittenPlayer.kittycorn_breed())
	_note("maker", not Game.look_before_magic().kittycorn, Game.look_before_magic().display_name)
	# Petting her.
	player.place_at(_home.to_global(Vector3(KittycornGarden.SEAT.x + 0.1, 0.8, KittycornGarden.SEAT.y + 1.25)))
	await _secs(0.5)
	best = player.best_interactable()
	var name_of := best.get_script().get_global_name() as String if best else "nothing"
	player.ai_action = true
	await _secs(0.4)
	_note("pet her", best is PetSpot and _home.cat.kitten.horn_glow > 0.4, "%s, horn %.2f" % [name_of, _home.cat.kitten.horn_glow])
	await _until_done()
	# Wherever she runs she stays up here (but for the gap where the climb ends).
	var falls := player.falls
	var lowest := INF
	for k in 12:
		var d := TAU * k / 12.0
		if absf(angle_difference(d, 0.56)) < 0.5:
			continue
		player.place_at(_home.to_global(Vector3(0.1, 0.9, 1.0)))
		player.ai_move = _home.global_basis * Vector3(sin(d), 0.0, cos(d))
		await _secs(1.3)
		lowest = minf(lowest, _where().y)
	player.ai_move = Vector3.ZERO
	_note("the edge", lowest > -0.1 and player.falls == falls, "lowest %.2f m" % lowest)
	var ok := not _results.has(false)
	print("KITTYCORNTEST ", "PASS" if ok else "FAIL")
	return ok


func film(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	_go()
	Game.owned.erase(KittycornMagic.GIFT)
	Game.equip("beanie_sky")
	_dir = dir
	await _secs(1.0)
	await _run_to(KittycornGarden.HEART)
	await _secs(0.6)
	player.ai_action = true
	await _ticks(3)
	await _until_done()
	await _secs(3.6)
	await _run_to(Vector2(1.0, 2.6))
	await _run_to(Vector2(-1.4, 4.3))
	await _run_to(Vector2(-4.3, 0.5))
	await _run_to(Vector2(-3.0, -3.3))
	await _secs(0.5)
	print("KITTYCORNFILM ", _n, " pictures")
