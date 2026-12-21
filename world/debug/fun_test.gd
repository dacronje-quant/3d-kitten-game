class_name FunTest
extends Node
## --funtest: the things that are only there for fun do what they should. PASS/FAIL.
## --fun=balloon,gold,wish:pet,combo,frenzy   puts them in front of the camera (for --shot).

var meadow: Node3D
## What to show; empty = run the test.
var show := ""
var _results: Array = []


func _ready() -> void:
	if show != "":
		_show()
	else:
		_run()


func _show() -> void:
	await get_tree().process_frame
	var p: KittenPlayer = meadow.player
	var cam := get_viewport().get_camera_3d()
	var ahead := -cam.global_basis.z * Vector3(1, 0, 1)
	ahead = ahead.normalized()
	var side := ahead.cross(Vector3.UP)
	for what in show.split(","):
		match what.get_slice(":", 0):
			"balloon", "gold":
				var b := BalloonGift.new()
				b.golden = what == "gold"
				b.color = BalloonGift.COLORS[2 if b.golden else 0]
				b.position = p.global_position + ahead * 2.2 + side * (-1.7 if b.golden else 1.7) + Vector3.UP * BalloonGift.HANG
				meadow.add_child(b)
			"wish":
				var near: NpcKitten = null
				for n in get_tree().get_nodes_in_group("npc_kittens"):
					var k := n as NpcKitten
					if k and k.can_wish() and (near == null or k.global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position)):
						near = k
				if near:
					near.global_position = p.global_position + ahead * 1.2 + side * 1.6
					var y := BalloonDrift.ground_at(p.get_world_3d(), near.global_position, p.global_position.y)
					if not is_nan(y):
						near.global_position.y = y + 0.05
					meadow.wishes.player = p
					meadow.wishes.make_wish(near, what.trim_prefix("wish:") if ":" in what else "meow")
			"combo", "frenzy":
				for k in 5 if what == "combo" else FishFrenzy.START_AT + 1:
					var f := FishCoin.new()
					f.persistent = false
					f.position = p.global_position + ahead * (1.0 + 0.3 * k) + side * (0.25 * k - 1.0) + Vector3.UP * (0.5 + 0.1 * k)
					meadow.add_child(f)
					f._collect()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _note(what: String, ok: bool, more: String) -> void:
	_results.append(ok)
	print("FUN %-14s %s  (%s)" % [what, "PASS" if ok else "FAIL", more])


func _run() -> void:
	await _wait(0.6)
	var p: KittenPlayer = meadow.player
	var hud: Hud = meadow.hud
	var home := p.global_position

	# Fish caught in a row: count, frenzy, double worth, and what the counter shows.
	var had := Game.coins
	var row: Array[FishCoin] = []
	for k in 12:
		var f := FishCoin.new()
		f.persistent = false
		f.position = Vector3(300.0 + k * 4.0, 50.0, 0.0)   # out of her way, and out of sight
		meadow.add_child(f)
		row.append(f)
	var frenzy_at := -1
	for k in 10:
		row[k]._collect()
		if FishFrenzy.on() and frenzy_at < 0:
			frenzy_at = k + 1
		await _wait(0.05)
	var got := Game.coins - had
	# (Eight that count once, two that count twice.)
	_note("frenzy", frenzy_at == FishFrenzy.START_AT and got == 12, "at=%d coins=+%d" % [frenzy_at, got])
	await get_tree().physics_frame
	_note("rainbow", p._rainbow != null and p._rainbow.emitting, "stars off her paws")
	# One near her comes by itself, one far away doesn't.
	row[10].global_position = p.global_position + Vector3(4.5, 0.6, 0.0)
	row[11].global_position = p.global_position + Vector3(12.0, 0.6, 0.0)
	await _wait(1.2)
	_note("fish_come", not is_instance_valid(row[10]) and is_instance_valid(row[11]), "near=%s far=%s" % [not is_instance_valid(row[10]), is_instance_valid(row[11])])
	row[11].queue_free()
	FishFrenzy.frenzy = 0.1
	await _wait(0.4)
	_note("frenzy_ends", FishFrenzy.combo == 0 and not FishFrenzy.on() and not p._rainbow.emitting, "combo=%d" % FishFrenzy.combo)

	# Fish fly to the counter, which shows them when they land.
	var cam := get_viewport().get_camera_3d()
	var seen := cam.global_position - cam.global_basis.z * 6.0
	HudFx.fly(seen, 3)
	Game.add_coins(3, false)
	var before := hud._coins.text
	var flying := HudFx.in_air()
	await _wait(HudFx.FLY + 0.4)
	_note("counter", flying == 3 and before == str(Game.coins - 3) and hud._coins.text == str(Game.coins) and HudFx.in_air() == 0,
		"flying=%d shown=%s then %s of %d" % [flying, before, hud._coins.text, Game.coins])
	await _wait(0.8)
	_note("hud_rests", not HudFx.live._busy, "nothing drawn when nothing happens")

	# Balloons: one can be sent, hangs over the ground within a hop, and pops.
	var drift: BalloonDrift = meadow.balloons
	drift.player = p
	drift._wait = 999.0
	var b: BalloonGift = null
	for tries in 60:
		b = drift.send()
		if b:
			break
	var hang := NAN
	if b:
		await _wait(1.5)
		hang = b.global_position.y - BalloonDrift.ground_at(p.get_world_3d(), b.global_position, p.global_position.y)
	_note("balloon", b != null and absf(hang - BalloonGift.HANG) < 0.5, "hangs at %.2f m" % hang)
	if b:
		had = Game.coins
		b.drift = Vector3.ZERO
		var gives := b.fish
		var pops := [0]
		b.popped.connect(func(_g: BalloonGift) -> void: pops[0] += 1)
		p.place_at(Vector3(b.global_position.x, b.global_position.y - BalloonGift.HANG + 0.05, b.global_position.z))
		await _wait(0.4)
		var early: bool = pops[0] > 0
		p.ai_active = true
		p.ai_jump = true
		await _wait(0.5)
		p.ai_jump = false
		await _wait(0.4)
		p.ai_active = false
		_note("balloon_pop", not early and pops[0] == 1 and Game.coins >= had + gives, "standing under it=%s coins=+%d of %d" % [early, Game.coins - had, gives])
	had = Game.coins
	var owned := Game.owned.size()
	var g: BalloonGift = null
	for tries in 60:
		g = drift.send(true)
		if g:
			break
	if g:
		g.pop(p)
	_note("balloon_gold", g != null and Game.owned.size() == owned + 1 and Game.coins == had + 8, "items=+%d" % (Game.owned.size() - owned))
	p.place_at(home)
	await _wait(0.3)

	# Wishes: every kind can come true, and only by doing the right thing.
	var w: KittenWishes = meadow.wishes
	w.player = p
	w._wait = 999.0
	var kit: NpcKitten = null
	for n in get_tree().get_nodes_in_group("npc_kittens"):
		var k := n as NpcKitten
		if k and k.can_wish() and (kit == null or k.global_position.distance_to(home) < kit.global_position.distance_to(home)):
			kit = k
	# (On open ground: wherever it is just now may be a swing or a slide, which she'd get onto.)
	if kit:
		kit.global_position = home + Vector3(1.5, 0.3, 1.5)
	var names: Array[String] = []
	var ok := kit != null
	for what: String in ["meow", "pet", "emote:wave", "emote:dance", "emote:roll", "emote:sit"]:
		if kit == null:
			break
		p.place_at(home)
		await _wait(0.2)
		w.make_wish(kit, what)
		w._wait = 999.0
		had = Game.coins
		var n0 := w.granted
		# The wrong thing first.
		if what == "meow":
			p.play_emote("loaf")
		else:
			p.meow()
		await get_tree().process_frame
		var wrong := w.granted == n0 and w.wish != null
		match what:
			"meow":
				p.meow()
			"pet":
				kit.petted(p)
			_:
				p.play_emote(what.trim_prefix("emote:"))
		await _wait(0.2)
		var right := w.granted == n0 + 1 and w.wish == null and Game.coins == had + 3 and kit.act == NpcKitten.Act.EMOTE
		p.clear_emote()
		w._wait = 999.0
		if not (wrong and right):
			ok = false
			names.append("%s wrong=%s right=%s" % [what, wrong, right])
		kit.act = NpcKitten.Act.REST
	_note("wishes", ok, "granted=%d %s" % [w.granted, names])
	if kit:
		w.make_wish(kit, "meow")
		var bubble := get_tree().get_nodes_in_group("wishes").size()
		w.wish.left = 0.05
		await _wait(0.4)
		_note("wish_fades", bubble == 1 and w.wish == null and get_tree().get_nodes_in_group("wishes").is_empty(), "bubbles=%d" % bubble)
	p.place_at(home)

	# The lawn is there, has felt out what stands on it, and grows on some of it only.
	await _wait(1.5)
	var lawn := meadow.find_children("GrassCarpet", "GrassCarpet", true, false)
	var free := 0
	var taken := 0
	if not lawn.is_empty():
		var l := lawn[0] as GrassCarpet
		for i in l._free.size():
			if l._felt[(i / l._cells / GrassCarpet.CHUNK) * l._chunks + (i % l._cells) / GrassCarpet.CHUNK]:
				if l._free[i]:
					free += 1
				else:
					taken += 1
	_note("lawn", lawn.size() == 1 and (lawn[0] as GrassCarpet).visible and free > 300 and taken > 100, "grass=%d bare=%d" % [free, taken])

	# Kittens that are far off or out of the picture take a new pose less often.
	var lazy := 0
	var every := 0
	for n in get_tree().get_nodes_in_group("npc_kittens"):
		if (n as NpcKitten).kitten._pose_every > 0.0:
			lazy += 1
		else:
			every += 1
	# (Without a real window the picture is tiny, and so is she in it: hence not quite 0.)
	_note("pose_lod", lazy > 3 and p.kitten._pose_every < 0.1, "lazy=%d busy=%d she=%.3f" % [lazy, every, p.kitten._pose_every])
	print("FUNTEST ", "PASS" if not _results.has(false) else "FAIL")
	get_tree().quit(0 if not _results.has(false) else 1)
