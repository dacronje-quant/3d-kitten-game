class_name CritterTest
extends Node
## --crittertest: all 100 hidden critters, for real (PASS/FAIL). Place by place (the hub
## last, so the Phoenix can want the other 99), it puts her next to each critter, sets
## its time of day and does what it wants (meow, sit, nap, play, an emote, a sea ride,
## its quest's tokens), then checks it's found exactly once, the counts go up, a second
## visit doesn't count it again, and the save keeps it. Also checks the data and the
## Critter Book's numbers. --crittertest=beach_bay tries one place.
## --critterscan: every critter and quest token stands on something (not in the air, not
## inside a wall, not on a moving or zapping platform) and no two share a spot (PASS/FAIL).

const ORDER := ["beach_bay", "mushroom_forest", "candy_clouds", "snowy_peaks", "wizards_tower",
	"fairy_ballet", "jungle_forest", "sky_castle", "whisker_sea", "home_meadow"]

var meadow: Node3D
var player: KittenPlayer
var streamer: IslandStreamer
var only := ""

var _fails: Array[String] = []
var _passes := 0
var _dn: DayNight


func _ok(what: String, ok: bool, how := "") -> void:
	if ok:
		_passes += 1
	else:
		_fails.append("%s (%s)" % [what, how])
	print("CRITTER %-34s %s  %s" % [what, "PASS" if ok else "FAIL", how])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _places() -> Array:
	return [only] if only != "" else ORDER


## The critters of one place, in the scene, in number order (the Phoenix last).
func _critters_of(place: String) -> Array[Critter]:
	var root: Node = null
	if place == "home_meadow" or place == "whisker_sea":
		root = meadow.get_node_or_null("Critters")
	else:
		var isl := streamer.ensure_loaded(place)
		if isl:
			# She stands on it, so it isn't sent away again for being far from her.
			_place(isl.landing_transform().origin + Vector3.UP * 0.3)
			for _i in 8:
				await get_tree().physics_frame
			root = isl.get_node_or_null("Critters") if is_instance_valid(isl) else null
	var out: Array[Critter] = []
	if root:
		for c in root.get_children():
			var cr := c as Critter
			if cr and str(CritterCatalog.by_id(cr.critter_id).get("place", "")) == place:
				out.append(cr)
	out.sort_custom(func(a: Critter, b: Critter) -> bool: return int(a.info.n) < int(b.info.n))
	return out


# ---------------------------------------------------------------------------
# --crittertest
# ---------------------------------------------------------------------------

func run() -> bool:
	player.ai_active = true
	# (Run with --fresh.) Standing still where she starts finds nothing: even
	# the first critter wants a little walk.
	_ok("nothing found at the start", Game.critters.is_empty(), ", ".join(PackedStringArray(Game.critters.keys())))
	Game.critters.clear()
	Game.critter_steps.clear()
	_dn = get_tree().get_first_node_in_group("day_night") as DayNight
	_check_data()
	var found_events: Array[String] = []
	Game.critter_found.connect(func(id: String) -> void: found_events.append(id))
	for place in _places():
		var list := await _critters_of(place)
		var want := CritterCatalog.in_place(place).size()
		_ok("%s: all %d are there" % [place, want], list.size() == want, "%d spawned" % list.size())
		if place == "wizards_tower":
			# (A child climbs it floor by floor; here every floor at once.)
			await _conjure_tower(list)
		for c in list:
			await _find(c)
		var n := Game.critter_count(place)
		_ok("%s: book count" % place, n.x == n.y and n.y == want, "%d/%d" % [n.x, n.y])
	# Each one counted once, however often she meets it.
	var dupes := found_events.size() - _unique(found_events)
	_ok("found once each", dupes == 0, "%d events, %d critters" % [found_events.size(), Game.critters.size()])
	if only == "":
		_ok("all 100", Game.critters.size() == CritterCatalog.ALL.size(), str(Game.critters.size()))
		_ok("Keeper badge", Game.badges.has("critters_all"), "")
	# What the save writes comes back.
	var back: Variant = JSON.parse_string(JSON.stringify({"critters": Game.critters, "critter_steps": Game.critter_steps}))
	var ok_save := back is Dictionary and (back.critters as Dictionary).size() == Game.critters.size()
	if ok_save:
		for id in Game.critters:
			ok_save = ok_save and (back.critters as Dictionary).has(id)
	_ok("save keeps them", ok_save, "")
	# The book shows the same numbers.
	await _check_book()
	print("CRITTER %d passed, %d failed" % [_passes, _fails.size()])
	for f in _fails:
		print("  FAIL ", f)
	return _fails.is_empty()


func _unique(a: Array[String]) -> int:
	var d := {}
	for s in a:
		d[s] = true
	return d.size()


func _check_data() -> void:
	var ids := CritterCatalog.ids()
	_ok("100 in the catalog", ids.size() == 100, str(ids.size()))
	var missing: Array[String] = []
	for id in ids:
		if CritterSpots.spot(id).is_empty():
			missing.append(id)
	_ok("every critter has a spot", missing.is_empty(), ", ".join(missing))
	var extra: Array[String] = []
	for id: String in CritterSpots.SPOTS:
		if CritterCatalog.by_id(id).is_empty():
			extra.append(id)
	_ok("no spot without a critter", extra.is_empty(), ", ".join(extra))
	var bad_q: Array[String] = []
	for id: String in CritterSpots.QUESTS:
		if str(CritterSpots.spot(id).get("need", "")) != "quest":
			bad_q.append(id)
	_ok("quests match their spots", bad_q.is_empty(), ", ".join(bad_q))
	var silent: Array[String] = []
	for id in ids:
		var call := CritterSpots.call_of(id)
		if not Sfx._streams.has(str(call[0])):
			silent.append(id)
	_ok("every critter has a call", silent.is_empty(), ", ".join(silent))


func _phase_for(when: String) -> DayNight.Phase:
	match when:
		"sunset":
			return DayNight.Phase.SUNSET
		"night":
			return DayNight.Phase.NIGHT
	return DayNight.Phase.DAY


## Meets one critter, the way a child would, and checks it's found.
func _find(c: Critter) -> void:
	var id := c.critter_id
	if player.activity:
		player.end_activity()
	player.clear_emote()
	# (Not the last one's meow or play: this one has to show what it wants first.)
	player.played_at = -100.0
	c._meow_at = -100.0
	await _wait(0.1)
	var need := c.need_of()
	var when := str(c.rule.get("when", ""))
	if _dn:
		_dn.set_phase(_phase_for(when), 0.0)
	var count := Game.critters.size()
	# Not yet: the wrong time of day keeps it asleep.
	if when != "" and _dn:
		var wrong := DayNight.Phase.NIGHT if when != "night" else DayNight.Phase.DAY
		_dn.set_phase(wrong, 0.0)
		_stand_by(c)
		await _wait(0.5)
		_ok_quiet(id + " sleeps at the wrong time", not c.found())
		_ok_quiet(id + " shows when it comes out (got \"" + c.hint + "\")", c.hint == "time:" + when or (need == "quest" and not c.quest_ready()))
		_dn.set_phase(_phase_for(when), 0.0)
	# A legend's tokens first.
	var then := need
	if need == "quest":
		var q := CritterSpots.quest(id)
		then = str(q.get("then", ""))
		for t in get_tree().get_nodes_in_group("critter_tokens"):
			var tk := t as CritterToken
			if tk and tk.critter_id == id and not tk.lit():
				if tk.when != "" and _dn:
					_dn.set_phase(_phase_for(tk.when), 0.0)
				_place(tk.global_position + Vector3.UP * 0.3)
				await _wait(0.3)
		if _dn:
			_dn.set_phase(_phase_for(when), 0.0)
		if not c.quest_ready():
			_ok(id, false, "tokens %s" % CritterSpots.quest_progress(id))
			return
	# Then go to it, and do what it wants.
	var how := then if then != "" else "walk up"
	var spec := str(c.rule.get("at", ""))
	if spec == "sky":
		_stand_on_top(c)
	elif need == "ride":
		await _ride_by(c)
	elif _at_sea(c):
		var land := _land_near(c)
		if land != Vector3.INF:
			_place(land)
			_aim(c)
		else:
			await _ride_by(c)
			how += " riding"
	else:
		_stand_by(c)
	if need != "ride":
		await _wait(0.2)
		# Its picture bubble shows what to do (CritterHints).
		if then in ["meow", "sit", "nap", "play"] or then.begins_with("emote:"):
			_ok_quiet(id + " shows " + then + " (got \"" + c.hint + "\")", c.hint == then or c.found())
		match then:
			"meow":
				player.meow()
			"sit", "nap", "play":
				var it := _nearest_activity(c, then)
				if it == null:
					_ok(id, false, "no %s nearby" % then)
					return
				if it is Trampoline:
					# Bounce: drop her onto the mat and let it throw her up.
					_place(it.global_position + Vector3.UP * ((it as Trampoline).mat_height + 1.2))
					how = "bounce on %s" % it.name
				else:
					_place(it.global_position + Vector3.UP * 0.3)
					await _wait(0.1)
					# (A slide starts by itself as she walks into its mouth.)
					if player.activity != it and not player.start_activity(it as Interactable, true):
						_ok(id, false, "couldn't %s on %s" % [then, it.name])
						return
					how = "%s on %s" % [then, it.name]
			"all":
				pass
			_:
				if then.begins_with("emote:"):
					player.play_emote(then.substr(6))
	var t := 0.0
	while not c.found() and t < 4.0:
		await _wait(0.1)
		t += 0.1
		if player.activity == null or player.activity is Dolphin:
			_aim(c)
		if then == "meow" and int(t * 10.0) % 20 == 0:
			player.meow()
	var once := Game.critters.size() == count + 1 and Game.has_critter(id)
	_ok("#%d %s" % [int(c.info.n), id], c.found() and once, how + ("" if c.found() else " (d %.1f, r %.1f)" % [c.middle().distance_to(player.global_position), c.find_radius()]))
	if player.activity:
		player.end_activity()
	player.clear_emote()
	# Meeting it again doesn't count twice.
	await _wait(0.2)
	_stand_by(c)
	await _wait(0.3)
	_ok_quiet(id + " counted once", Game.critters.size() == count + 1)


func _ok_quiet(what: String, ok: bool) -> void:
	if not ok:
		_ok(what, false)


## Teleports her, off whatever she's on first. (Dropped in deep water, a sea friend
## comes for her by itself, and while she rides it, it holds her where it is: a plain
## teleport wouldn't stick and she'd stay by the last critter.)
func _place(p: Vector3, face_yaw := NAN) -> void:
	if player.activity:
		player.end_activity()
	player.place_at(p, face_yaw)


## Puts her just in front of it, the camera behind her looking at it.
func _stand_by(c: Critter) -> void:
	var out := c.global_transform.basis.z
	out.y = 0.0
	out = out.normalized() if out.length() > 0.01 else Vector3.BACK
	if c.perched:
		out = -out
	var at := c.global_position + out * minf(1.4, c.find_radius() * 0.5) + Vector3.UP * (c._lift + 0.3)
	if c.swim_radius > 0.0 or c.sink > 0.0:
		at = c.middle() + Vector3.UP * 0.6
	_place(at, atan2(-out.x, -out.z))
	_aim(c)


## The camera behind her, looking past her at it.
func _aim(c: Critter) -> void:
	var follow := player.camera
	if follow == null:
		return
	var out := player.global_position - c.middle()
	out.y = 0.0
	out = out.normalized() if out.length() > 0.05 else Vector3.BACK
	follow.yaw = atan2(out.x, out.z)
	follow.pitch = -0.25 if c.middle().y < player.global_position.y + 3.0 else 0.05
	follow._manual_timer = 999.0
	follow.snap_to_target()


func _at_sea(c: Critter) -> bool:
	var spec := str(c.rule.get("at", ""))
	return c.swim_radius > 0.0 or c.sink > 0.0 or bool(c.rule.get("water", false)) or spec.begins_with("water")


## Somewhere she can stand (a beach, a dock, a sandbank) close enough to it.
func _land_near(c: Critter) -> Vector3:
	var m := c.middle()
	for r: float in [2.0, 3.5, 5.0]:
		if r > c.find_radius() * 0.8:
			break
		for k in 16:
			var a := TAU * float(k) / 16.0
			var p := m + Vector3(cos(a), 0.0, sin(a)) * r
			var hit := _down(Vector3(p.x, m.y + 4.0, p.z), 8.0)
			if not hit.is_empty() and (hit.position as Vector3).y > -0.5:
				return hit.position + Vector3.UP * 0.3
	return Vector3.INF


## Up on the top of its island's big climb, under the sky.
func _stand_on_top(c: Critter) -> void:
	var isl: Island = null
	var n: Node = c
	while n and isl == null:
		isl = n as Island
		n = n.get_parent()
	var plats := CritterPlaces.platforms([isl.main_climb()] if isl and isl.main_climb() else [])
	if plats.is_empty():
		_place(c.global_position + Vector3.DOWN * 20.0)
	else:
		_place(plats[-1].global_position + Vector3.UP * 0.3)
	_aim(c)


## Out at sea on a sea friend, right beside it.
func _ride_by(c: Critter) -> void:
	var m := c.middle()
	var side := Vector3(1, 0, 0.4).normalized() * minf(3.0, c.find_radius() * 0.4)
	_place(Vector3(m.x, -1.2, m.z) + side)
	await get_tree().physics_frame
	# (In deep water one may have come for her by itself already, right here.)
	if not player.activity is Dolphin and not Dolphin.summon(player):
		_place(Vector3(m.x, -1.2, m.z) + side * 2.0)
		await get_tree().physics_frame
		Dolphin.summon(player)
	await _wait(0.6)


## The nearest thing to sit on / nap in / play on near it (seats and slides
## are often internal children, so those are searched too).
func _nearest_activity(c: Critter, need: String) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var slack := 3.0 if need == "play" else 0.0
	var root: Node = c
	while root != null and not (root is Island):
		root = root.get_parent()
	var stack: Array[Node] = [root if root != null else get_tree().current_scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children(true))
		var n3 := n as Node3D
		if n3 == null or not n3.is_visible_in_tree():
			continue
		var fits := false
		match need:
			"sit":
				fits = n is Seat and not (n is Bed)
			"nap":
				fits = n is Bed
			"play":
				fits = n is SlideRide or n is Swing or n is RoundaboutPush or n is DanceStage or n is Trampoline
		if not fits:
			continue
		var d := n3.global_position.distance_to(c.middle())
		if d < best_d and d < c._reach() + slack:
			best_d = d
			best = n3
	return best


func _check_book() -> void:
	var book := CritterBookUI.new()
	add_child(book)
	await get_tree().process_frame
	var tiles := 0
	for t in book._targets:
		if t.do == "place":
			tiles += 1
	_ok("book: ten places", tiles == 10, str(tiles))
	book.open_at("beach_bay")
	await get_tree().process_frame
	var cards := 0
	for t in book._targets:
		if t.do == "critter":
			cards += 1
	_ok("book: a card per Beach Bay critter", cards == CritterCatalog.in_place("beach_bay").size(), str(cards))
	book._filter = 2
	book._layout()
	cards = 0
	for t in book._targets:
		if t.do == "critter":
			cards += 1
	var hiding := Game.critter_count("beach_bay")
	_ok("book: hiding filter", cards == hiding.y - hiding.x, "%d cards, %d hiding" % [cards, hiding.y - hiding.x])
	book.queue_free()


# ---------------------------------------------------------------------------
# --critterscan
# ---------------------------------------------------------------------------

func scan() -> bool:
	var spots: Array = []   # [id, position]
	for place in _places():
		var list := await _critters_of(place)
		_ok("%s: all there" % place, list.size() == CritterCatalog.in_place(place).size(), str(list.size()))
		if place == "wizards_tower":
			await _conjure_tower(list)
		for c in list:
			_scan_one(c)
			spots.append([c.critter_id, c.middle()])
	for t in get_tree().get_nodes_in_group("critter_tokens"):
		var tk := t as CritterToken
		var hit := _down(tk.global_position + Vector3.UP * 1.0, 5.0)
		var on_sea := tk.global_position.y < 3.0 and hit.is_empty()
		_ok_quiet("token %s %d over something" % [tk.critter_id, tk.index], not hit.is_empty() or on_sea or str(CritterSpots.spot(tk.critter_id).get("at")) == "sky")
	for i in spots.size():
		for j in range(i + 1, spots.size()):
			if (spots[i][1] as Vector3).distance_to(spots[j][1]) < 0.9:
				_ok("%s and %s apart" % [spots[i][0], spots[j][0]], false, "%.2f m" % (spots[i][1] as Vector3).distance_to(spots[j][1]))
	print("CRITTERSCAN %d passed, %d failed" % [_passes, _fails.size()])
	for f in _fails:
		print("  FAIL ", f)
	return _fails.is_empty()


## The Wizard's Tower starts empty: its critters must wait out of sight till Merlin
## conjures their floor. Then every floor, so the rest can be checked.
func _conjure_tower(list: Array[Critter]) -> void:
	for _i in 4:
		await get_tree().process_frame
	var waiting := 0
	var showing := 0
	for c in list:
		if c.perch_on and not c.perch_on.is_visible_in_tree():
			waiting += 1
			if c.is_visible_in_tree():
				showing += 1
	_ok("tower critters wait for their floor", showing == 0, "%d waiting, %d showing in the air" % [waiting, showing])
	var isl: Island = streamer.loaded.get("wizards_tower")
	if isl == null:
		return
	for n in isl.find_children("*", "", true, false):
		var w := n as TowerWizard
		if w and w.climb:
			for g in w.climb.spell_groups():
				w._conjure(g, true)
	for _i in 6:
		await get_tree().physics_frame


func _down(from: Vector3, depth: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * depth, Layers.WORLD | Layers.PLATFORM | Layers.HIGH)
	return get_viewport().get_world_3d().direct_space_state.intersect_ray(q)


func _scan_one(c: Critter) -> void:
	var id := c.critter_id
	var spec := str(c.rule.get("at", ""))
	var m := c.middle()
	var foot := c.global_position + Vector3.UP * c._lift
	var how := "%s at %.1f,%.1f,%.1f" % [spec, foot.x, foot.y, foot.z]
	if spec == "sky":
		_ok(id, m.y > 6.0, how)
		return
	# (The puffin's rock and the sandbanks are scenery out at sea: she rides up to those.)
	var sea_level := foot.y < 1.5 and _down(foot + Vector3.UP * 0.4, 3.0).is_empty()
	if c.swim_radius > 0.0 or c.sink > 0.0 or spec.begins_with("water") or sea_level:
		# In the sea: water under it, not land.
		var under := _down(Vector3(m.x, 0.5, m.z), 1.0)
		var lift := 2.2 if c.rule.has("prop") else 0.8
		_ok(id, under.is_empty() and absf(c.global_position.y - Dolphin.SEA_Y) < lift, how + (" (land under it)" if not under.is_empty() else ""))
		return
	# Something solid right under its feet...
	var hit := _down(foot + Vector3.UP * 0.4, 1.2)
	var ok := not hit.is_empty()
	var why := "" if ok else " (nothing under it)"
	if not ok and c.perched:
		# Which platform it meant to sit on, and where that is now.
		var best: ClimbPlatform = null
		var bd := INF
		for n in get_tree().current_scene.find_children("*", "", true, false):
			var pl := n as ClimbPlatform
			if pl and pl.global_position.distance_to(foot) < bd:
				bd = pl.global_position.distance_to(foot)
				best = pl
		if best:
			why += " nearest platform %s %.1f m away at %s, in tree %s, freed %s" % [ClimbPlatform.Style.keys()[best.style], bd, best.global_position, best.is_inside_tree(), best.is_queued_for_deletion()]
	if ok:
		var col := hit.collider as Node
		var plat: ClimbPlatform = null
		while col and plat == null:
			plat = col as ClimbPlatform
			col = col.get_parent()
		if plat and not CritterPlaces.STILL.has(plat.style):
			ok = false
			why = " (on a %s platform)" % ClimbPlatform.Style.keys()[plat.style]
	# ...and nothing it's stuck inside (its middle and its top in a solid shape).
	if ok:
		for y: float in [0.5, 0.85]:
			var q := PhysicsPointQueryParameters3D.new()
			q.position = foot + Vector3.UP * c.height() * y
			q.collision_mask = Layers.WORLD | Layers.PLATFORM | Layers.HIGH
			var inside := get_viewport().get_world_3d().direct_space_state.intersect_point(q, 1)
			if not inside.is_empty():
				ok = false
				why = " (inside %s of %s)" % [(inside[0].collider as Node).name, (inside[0].collider as Node).get_parent().name]
				break
	_ok(id, ok, how + why)
