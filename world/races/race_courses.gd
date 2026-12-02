class_name RaceCourses
extends RefCounted
## Data-driven 3D Sky Arena builders for all 9 Whisker Isles Paw Prix events
## plus the shared festive 3-Step Royal Podium!
## Reuses MeshKit, ClimbPlatform, Slide (zipline), LampPost, and RaceObstacles.

const PODIUM_OFFSET := Vector3(48.0, 2.0, -20.0)


static func build_course(arena: Node3D, course_id: String) -> Dictionary:
	var course := RaceDefs.get_course(course_id)
	var data: Dictionary = {
		"start_positions": [] as Array[Vector3],
		"waypoints": [] as Array[Vector3],
		"course_len": 88.0,
		"doors": [] as Array,
		"rings": [] as Array,
		"tip_grid": null,
		"hex_grid": null,
		"petal_stage": null,
		"showdown_sweeper": null,
		"top_spawn": Vector3(0, 0.25, 0),
		"podium_origin": PODIUM_OFFSET,
		"fall_y": -10.0,
		"checkpoints": [] as Array,
		"finish_zone": null,
	}

	match course_id:
		"home_meadow":
			_build_home_meadow(arena, data)
		"beach_bay":
			_build_beach_bay(arena, data)
		"mushroom_forest":
			_build_mushroom_forest(arena, data)
		"candy_clouds":
			_build_candy_clouds(arena, data)
		"snowy_peaks":
			_build_snowy_peaks(arena, data)
		"wizards_tower":
			_build_wizards_tower(arena, data)
		"fairy_ballet":
			_build_fairy_ballet(arena, data)
		"jungle_forest":
			_build_jungle_forest(arena, data)
		"sky_castle":
			_build_sky_castle(arena, data)
		_:
			_build_home_meadow(arena, data)

	_build_podium(arena, course, PODIUM_OFFSET)
	return data


# ---------------------------------------------------------------------------
# Shared geometry helpers
# ---------------------------------------------------------------------------

static func _add_deck(parent: Node3D, pos: Vector3, sz: Vector3, top_col: Color, side_col: Color,
		tilt_x := 0.0, with_rails := false, rail_col := Color.WHITE) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.x = tilt_x
	parent.add_child(n)
	var mk := MeshKit.new()
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -sz.y * 0.5, 0)), sz, side_col, top_col)
	if with_rails:
		for sx: float in [-1.0, 1.0]:
			mk.box(Transform3D(Basis.IDENTITY, Vector3(sx * (sz.x * 0.5 - 0.16), 0.45, 0)), Vector3(0.24, 0.9, sz.z), rail_col)
	mk.make_instance(n, "DeckMesh")

	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = sz
	cs.shape = b
	cs.position = Vector3(0, -sz.y * 0.5, 0)
	body.add_child(cs)
	if with_rails:
		for sx: float in [-1.0, 1.0]:
			var rcs := CollisionShape3D.new()
			var rb := BoxShape3D.new()
			rb.size = Vector3(0.32, 1.6, sz.z)
			rcs.shape = rb
			rcs.position = Vector3(sx * (sz.x * 0.5 - 0.16), 0.8, 0)
			body.add_child(rcs)
	n.add_child(body)


static func _add_clouds(parent: Node3D, centers: Array[Vector3]) -> void:
	var mk := MeshKit.new()
	for i in centers.size():
		mk.sphere(Transform3D(Basis.IDENTITY, centers[i]), 3.8 + float(i % 3) * 0.7, Color.WHITE, 5, 10, 0.08, float(i) * 4.0, 0.55, Color(0.86, 0.90, 0.98))
	mk.make_instance(parent, "ArenaClouds")


static func _add_start_grid(data: Dictionary, y := 0.22, z0 := 3.0) -> void:
	var pts: Array[Vector3] = []
	for i in 8:
		var row := i / 4
		var col := i % 4
		var lx := -3.3 + float(col) * 2.2
		var lz := z0 + float(row) * 2.1
		pts.append(Vector3(lx, y, lz))
	data["start_positions"] = pts


static func _add_checkpoint(parent: Node3D, data: Dictionary, pos: Vector3, w: float, col_a: Color, col_b: Color) -> void:
	var cp := RaceObstacles.RaceZone.new()
	cp.kind = RaceObstacles.RaceZone.Kind.CHECKPOINT_ARCH
	cp.position = pos
	cp.zone_size = Vector3(w, 4.0, 2.5)
	cp.color_a = col_a
	cp.color_b = col_b
	parent.add_child(cp)
	(data["checkpoints"] as Array).append(cp)


static func _add_finish(parent: Node3D, data: Dictionary, pos: Vector3, w: float, col_a: Color, crown := false) -> void:
	var fz := RaceObstacles.RaceZone.new()
	fz.kind = RaceObstacles.RaceZone.Kind.FLOATING_CROWN if crown else RaceObstacles.RaceZone.Kind.FINISH_RIBBON
	fz.position = pos
	fz.zone_size = Vector3(w, 5.0, 3.0)
	fz.color_a = col_a
	parent.add_child(fz)
	data["finish_zone"] = fz


static func _add_spinner(parent: Node3D, pos: Vector3, r: float, look: ClimbPlatform.Look, seed_v: int) -> void:
	var sp := ClimbPlatform.new()
	sp.style = ClimbPlatform.Style.SPINNER
	sp.look = look
	sp.radius = r
	sp.color_seed = seed_v
	sp.position = pos
	parent.add_child(sp)


static func _add_conveyor(parent: Node3D, pos: Vector3, r: float, push: Vector3, look: ClimbPlatform.Look) -> void:
	var cv := ClimbPlatform.new()
	cv.style = ClimbPlatform.Style.CONVEYOR
	cv.look = look
	cv.radius = r
	cv.push = push
	cv.position = pos
	parent.add_child(cv)


static func _add_bounce(parent: Node3D, pos: Vector3, r: float, h: float, fwd: float, col_a: Color, col_b: Color) -> void:
	var bp := RaceObstacles.RaceZone.new()
	bp.kind = RaceObstacles.RaceZone.Kind.BOUNCE_PAD
	bp.position = pos
	bp.pad_radius = r
	bp.bounce_height = h
	bp.forward_boost = fwd
	bp.color_a = col_a
	bp.color_b = col_b
	parent.add_child(bp)


static func _add_lamps(parent: Node3D, pts: Array[Vector3]) -> void:
	for p in pts:
		var lp := LampPost.new()
		lp.position = p
		parent.add_child(lp)


# ---------------------------------------------------------------------------
# 1. Home Meadow — "Acorn Dash" (Obstacle Run)
# ---------------------------------------------------------------------------
static func _build_home_meadow(arena: Node3D, data: Dictionary) -> void:
	var grass := Color(0.46, 0.80, 0.38)
	var earth := Color(0.68, 0.54, 0.38)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 12.0), grass, earth, 0.0, true, Color(0.98, 0.95, 0.88))

	# Zone 1: Picnic Door Dash (3 rows of picket-fence cat doors).
	_add_deck(arena, Vector3(0, 0, -14.0), Vector3(11.6, 1.0, 22.0), grass.lightened(0.05), earth)
	for k in 3:
		var row := RaceObstacles.RaceDoorRow.new()
		row.position = Vector3(0, 0, -7.5 - float(k) * 6.2)
		row.door_count = 4
		row.real_count = 2
		row.total_width = 10.6
		arena.add_child(row)
		(data["doors"] as Array).append(row)
	_add_checkpoint(arena, data, Vector3(0, 0, -24.5), 11.0, UiTheme.MINT, UiTheme.GOLD)

	# Zone 2: Daisy Turntables + Yarn-Ball Bumpers.
	for k in 3:
		var z := -30.5 - float(k) * 8.2
		_add_spinner(arena, Vector3(0, 0, z), 4.1, ClimbPlatform.Look.OAK, k)
		for sx: float in [-1.8, 1.8]:
			var bmp := RaceObstacles.RaceBumper.new()
			bmp.mode = RaceObstacles.RaceBumper.Mode.POST
			bmp.position = Vector3(sx, 0, z)
			bmp.radius = 0.72
			bmp.primary_color = UiTheme.CORAL if k % 2 == 0 else UiTheme.GOLD
			bmp.secondary_color = Color.WHITE
			arena.add_child(bmp)
	_add_checkpoint(arena, data, Vector3(0, 0, -52.5), 11.0, UiTheme.MINT, UiTheme.GOLD)

	# Zone 3: Acorn Roll Lawn (uphill grass ramp + rolling acorns + clover boosts).
	_add_deck(arena, Vector3(0, 1.8, -64.5), Vector3(11.4, 1.0, 24.0), grass, earth, 0.145)
	var rollers := RaceObstacles.RaceRollerSpawner.new()
	rollers.kind = "acorn"
	rollers.count = 4
	rollers.lanes = [-3.2, 0.0, 3.2]
	rollers.start_local = Vector3(0, 3.5, -75.0)
	rollers.end_local = Vector3(0, 0.2, -53.5)
	rollers.speed = 8.4
	arena.add_child(rollers)
	for sx: float in [-4.2, 4.2]:
		var bz := RaceObstacles.RaceZone.new()
		bz.kind = RaceObstacles.RaceZone.Kind.SPEED_BOOST
		bz.position = Vector3(sx, 1.85, -64.5)
		bz.rotation.x = 0.145
		bz.zone_size = Vector3(2.2, 1.8, 7.0)
		bz.boost_dir = Vector3(0, 0.15, -1)
		arena.add_child(bz)

	# Zone 4: Play-Park Sprint (twin trampolines -> elevated finish deck!).
	_add_deck(arena, Vector3(0, 3.6, -80.0), Vector3(11.0, 1.0, 8.0), grass, earth)
	for sx: float in [-2.6, 2.6]:
		_add_bounce(arena, Vector3(sx, 3.6, -81.5), 2.1, 4.8, 5.2, UiTheme.CORAL, Color.WHITE)
	_add_deck(arena, Vector3(0, 5.4, -92.5), Vector3(12.0, 1.2, 13.0), grass.lightened(0.08), earth)
	_add_finish(arena, data, Vector3(0, 5.4, -93.0), 11.0, UiTheme.MINT, false)

	_add_lamps(arena, [Vector3(-5.2, 0, -4), Vector3(5.2, 0, -24), Vector3(-5.2, 0, -52), Vector3(5.2, 5.4, -91)])
	_add_clouds(arena, [Vector3(-12, -3, -15), Vector3(12, -3, -38), Vector3(-13, -1, -65), Vector3(13, 1, -88)])
	data["course_len"] = 93.0
	data["waypoints"] = [
		Vector3(0, 0, -8), Vector3(0, 0, -20), Vector3(0, 0, -30), Vector3(0, 0, -46),
		Vector3(0, 0.2, -54), Vector3(0, 3.6, -78), Vector3(0, 5.4, -94),
	] as Array[Vector3]


# ---------------------------------------------------------------------------
# 2. Beach Bay — "Tidepool Tumble" (Obstacle Run)
# ---------------------------------------------------------------------------
static func _build_beach_bay(arena: Node3D, data: Dictionary) -> void:
	var sand := Color(0.98, 0.88, 0.64)
	var aqua := Color(0.24, 0.78, 0.90)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 11.0), sand, sand.darkened(0.18), 0.0, true, Color.WHITE)

	# Zone 1: Umbrella Bounce Reef over splash pads.
	_add_deck(arena, Vector3(0, -0.5, -14.0), Vector3(13.0, 0.8, 22.0), aqua, aqua.darkened(0.22))
	for row_i in 3:
		var z := -7.0 - float(row_i) * 6.5
		for sx: float in [-3.4, 0.0, 3.4]:
			_add_bounce(arena, Vector3(sx, 0.0, z), 2.1, 4.2, 4.6, UiTheme.CORAL if (row_i % 2 == 0) else UiTheme.AQUA, Color.WHITE)
	_add_checkpoint(arena, data, Vector3(0, 0, -26.5), 11.0, UiTheme.AQUA, UiTheme.GOLD)

	# Zone 2: Surf-Belt Sweepers (conveyors + foam pool-noodle sweepers).
	_add_deck(arena, Vector3(0, 0, -39.0), Vector3(12.0, 1.0, 24.0), sand, sand.darkened(0.2))
	for k in 3:
		var z := -31.5 - float(k) * 7.2
		_add_conveyor(arena, Vector3(-2.6 if k % 2 == 0 else 2.6, 0.05, z), 2.8, Vector3(0, 0, -3.2), ClimbPlatform.Look.BEACH)
		var sw := RaceObstacles.RaceBumper.new()
		sw.mode = RaceObstacles.RaceBumper.Mode.SWEEPER
		sw.position = Vector3(0, 0.05, z)
		sw.arm_length = 4.6
		sw.spin_speed = 1.35 if k % 2 == 0 else -1.35
		sw.primary_color = Color(1.0, 0.44, 0.56)
		sw.secondary_color = Color(1.0, 0.84, 0.28)
		arena.add_child(sw)
	_add_checkpoint(arena, data, Vector3(0, 0, -52.5), 11.0, UiTheme.AQUA, UiTheme.GOLD)

	# Zone 3: Sandcastle Beach-Ball Ramp + cover pillars.
	_add_deck(arena, Vector3(0, 1.8, -64.5), Vector3(11.6, 1.0, 23.0), sand, sand.darkened(0.18), 0.15)
	var balls := RaceObstacles.RaceRollerSpawner.new()
	balls.kind = "beach_ball"
	balls.count = 4
	balls.lanes = [-3.0, 0.0, 3.0]
	balls.start_local = Vector3(0, 3.6, -75.0)
	balls.end_local = Vector3(0, 0.2, -53.5)
	balls.speed = 8.8
	balls.ball_radius = 0.95
	arena.add_child(balls)

	# Zone 4: Tidal Slip-n-Slide downhill chute -> shell finish!
	_add_deck(arena, Vector3(0, 2.0, -85.0), Vector3(10.6, 1.0, 20.0), aqua.lightened(0.1), aqua.darkened(0.15), -0.15, true, Color.WHITE)
	for k in 2:
		var bz := RaceObstacles.RaceZone.new()
		bz.kind = RaceObstacles.RaceZone.Kind.SPEED_BOOST
		bz.position = Vector3(0, 2.6 - float(k) * 1.2, -80.0 - float(k) * 8.0)
		bz.rotation.x = -0.15
		bz.zone_size = Vector3(6.5, 2.0, 5.0)
		bz.boost_power = 6.2
		bz.color_a = UiTheme.AQUA
		bz.color_b = UiTheme.GOLD
		arena.add_child(bz)
	_add_deck(arena, Vector3(0, 0.4, -99.0), Vector3(12.0, 1.0, 10.0), sand, sand.darkened(0.16))
	_add_finish(arena, data, Vector3(0, 0.4, -98.5), 11.0, UiTheme.AQUA, false)

	_add_lamps(arena, [Vector3(-5.2, 0, -2), Vector3(5.2, 0, -26), Vector3(-5.2, 0, -52), Vector3(5.2, 0.4, -96)])
	_add_clouds(arena, [Vector3(-13, -3, -18), Vector3(13, -3, -44), Vector3(-13, -1, -72), Vector3(13, -2, -96)])
	data["course_len"] = 98.5
	data["waypoints"] = [
		Vector3(0, 0, -7), Vector3(0, 0, -20), Vector3(0, 0, -32), Vector3(0, 0, -48),
		Vector3(0, 0.2, -54), Vector3(0, 3.6, -75), Vector3(0, 0.4, -99),
	] as Array[Vector3]


# ---------------------------------------------------------------------------
# 3. Mushroom Forest — "Toadstool Bounce-Off" (Obstacle Run)
# ---------------------------------------------------------------------------
static func _build_mushroom_forest(arena: Node3D, data: Dictionary) -> void:
	var moss := Color(0.32, 0.56, 0.42)
	var bark := Color(0.46, 0.36, 0.32)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 11.0), moss, bark, 0.0, true, UiTheme.LAVENDER)

	# Zone 1: Spore-Cap Canyon bounce caps.
	_add_deck(arena, Vector3(0, -1.6, -13.0), Vector3(12.6, 0.8, 22.0), moss.darkened(0.25), bark)
	for row_i in 3:
		var z := -6.5 - float(row_i) * 6.2
		for sx: float in [-3.2, 0.0, 3.2]:
			_add_bounce(arena, Vector3(sx, -0.4 + float(row_i) * 0.45, z), 2.15, 4.5, 4.8,
				Color(0.90, 0.32, 0.42) if (row_i % 2 == 0) else UiTheme.LAVENDER, Color(0.98, 0.94, 0.88))
	_add_checkpoint(arena, data, Vector3(0, 0.6, -26.0), 11.4, UiTheme.LAVENDER, Color(0.28, 0.92, 0.82))

	# Zone 2: Glow-Tip-Toe Bog (with safe bounce rescue deck underneath!).
	_add_deck(arena, Vector3(0, 0.6, -26.0), Vector3(12.0, 1.0, 6.0), moss, bark)
	_add_deck(arena, Vector3(0, -2.6, -37.0), Vector3(13.0, 0.8, 18.0), Color(0.26, 0.20, 0.42), bark)
	for sx: float in [-3.0, 0.0, 3.0]:
		_add_bounce(arena, Vector3(sx, -2.2, -37.0), 2.0, 4.6, 3.5, UiTheme.LAVENDER, Color.WHITE)
	var tip := RaceObstacles.RaceTileGrid.new()
	tip.mode = RaceObstacles.RaceTileGrid.Mode.TIP_TOE
	tip.cols = 5
	tip.rows = 6
	tip.tile_size = 2.1
	tip.position = Vector3(0, 0.6, -31.0)
	arena.add_child(tip)
	data["tip_grid"] = tip
	_add_deck(arena, Vector3(0, 0.6, -47.0), Vector3(12.0, 1.0, 6.0), moss, bark)
	_add_checkpoint(arena, data, Vector3(0, 0.6, -47.0), 11.4, UiTheme.LAVENDER, Color(0.28, 0.92, 0.82))

	# Zone 3: Lantern Vine Bridge (swinging mushroom-lantern pendulums).
	_add_deck(arena, Vector3(0, 0.6, -61.0), Vector3(10.0, 1.0, 24.0), bark.lightened(0.15), bark)
	for k in 3:
		var pend := RaceObstacles.RaceBumper.new()
		pend.mode = RaceObstacles.RaceBumper.Mode.PENDULUM
		pend.position = Vector3(0, 0.6, -54.0 - float(k) * 6.5)
		pend.arm_length = 4.2
		pend.radius = 0.85
		pend.phase = float(k) * 1.4
		pend.primary_color = Color(0.32, 0.94, 0.84)
		pend.secondary_color = UiTheme.LAVENDER
		arena.add_child(pend)

	# Zone 4: 3-Tier Mega-Cap Climb -> Fairy-Ring Finish!
	for k in 3:
		_add_bounce(arena, Vector3(0, 0.6 + float(k) * 1.6, -76.0 - float(k) * 5.2), 2.6, 4.6, 4.2,
			UiTheme.LAVENDER if k % 2 == 0 else Color(0.92, 0.34, 0.56), Color.WHITE)
	_add_deck(arena, Vector3(0, 5.2, -94.0), Vector3(12.0, 1.2, 11.0), moss.lightened(0.1), bark)
	_add_finish(arena, data, Vector3(0, 5.2, -94.5), 11.0, UiTheme.LAVENDER, false)

	_add_lamps(arena, [Vector3(-5.2, 0, -2), Vector3(5.2, 0.6, -26), Vector3(-5.2, 0.6, -47), Vector3(5.2, 5.2, -93)])
	_add_clouds(arena, [Vector3(-13, -3, -18), Vector3(13, -3, -46), Vector3(-13, -1, -72), Vector3(13, 1, -93)])
	data["course_len"] = 94.5
	data["waypoints"] = [
		Vector3(0, 0, -7), Vector3(0, 0.6, -26), Vector3(0, 0.6, -38), Vector3(0, 0.6, -47),
		Vector3(0, 0.6, -66), Vector3(0, 3.0, -82), Vector3(0, 5.2, -95),
	] as Array[Vector3]


# ---------------------------------------------------------------------------
# 4. Candy Clouds — "Sugar Rush Speedway" (Obstacle Run)
# ---------------------------------------------------------------------------
static func _build_candy_clouds(arena: Node3D, data: Dictionary) -> void:
	var frost := Color(1.0, 0.76, 0.88)
	var mint := Color(0.76, 0.96, 0.88)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 11.0), frost, mint, 0.0, true, Color.WHITE)

	# Zone 1: Wafer Gate Crash (3 rows of sliding chocolate-wafer walls).
	_add_deck(arena, Vector3(0, 0, -14.0), Vector3(11.6, 1.0, 22.0), frost, mint)
	for k in 3:
		var gw := RaceObstacles.RaceGateWall.new()
		gw.position = Vector3(0, 0, -7.5 - float(k) * 6.2)
		gw.count = 3
		gw.total_width = 10.6
		gw.period = 3.6 + float(k) * 0.4
		arena.add_child(gw)
	_add_checkpoint(arena, data, Vector3(0, 0, -25.0), 11.0, UiTheme.CORAL, UiTheme.GOLD)

	# Zone 2: Gumdrop Pinball Plinko + Cotton-Candy Side Lanes.
	_add_deck(arena, Vector3(0, -1.2, -37.5), Vector3(12.4, 1.0, 24.0), mint, frost, -0.10, true, Color.WHITE)
	var gcols := [UiTheme.CORAL, UiTheme.AQUA, UiTheme.GOLD, UiTheme.LAVENDER]
	for r_i in 4:
		var z := -30.0 - float(r_i) * 4.8
		var y := -0.3 - float(r_i) * 0.48
		var xs: Array = [-3.0, 0.0, 3.0] if r_i % 2 == 0 else [-1.6, 1.6]
		for x_i in xs.size():
			var bmp := RaceObstacles.RaceBumper.new()
			bmp.mode = RaceObstacles.RaceBumper.Mode.POST
			bmp.position = Vector3(float(xs[x_i]), y, z)
			bmp.radius = 0.82
			bmp.primary_color = gcols[(r_i + x_i) % gcols.size()]
			bmp.secondary_color = Color.WHITE
			arena.add_child(bmp)
	_add_checkpoint(arena, data, Vector3(0, -2.4, -50.5), 11.4, UiTheme.CORAL, UiTheme.GOLD)

	# Zone 3: Counter-Rotating Frosted Donut Wheels.
	for k in 3:
		_add_spinner(arena, Vector3(0, -2.4, -57.0 - float(k) * 8.2), 4.1, ClimbPlatform.Look.CANDY, k)
	_add_checkpoint(arena, data, Vector3(0, -2.4, -78.5), 11.0, UiTheme.CORAL, UiTheme.GOLD)

	# Zone 4: Rainbow Sprinkle Conveyor + Marshmallow Rollers -> Cake Finish!
	_add_deck(arena, Vector3(0, -2.4, -89.0), Vector3(11.4, 1.0, 18.0), frost, mint)
	for k in 3:
		_add_conveyor(arena, Vector3(0, -2.35, -83.0 - float(k) * 4.8), 3.4, Vector3(0, 0, -3.5), ClimbPlatform.Look.CANDY)
	var marsh := RaceObstacles.RaceRollerSpawner.new()
	marsh.kind = "marshmallow"
	marsh.count = 3
	marsh.lanes = [-2.8, 0.0, 2.8]
	marsh.start_local = Vector3(0, -2.2, -96.5)
	marsh.end_local = Vector3(0, -2.2, -80.0)
	marsh.speed = 7.6
	arena.add_child(marsh)
	_add_finish(arena, data, Vector3(0, -2.4, -97.0), 11.0, Color(0.98, 0.46, 0.72), false)

	_add_lamps(arena, [Vector3(-5.2, 0, -2), Vector3(5.2, 0, -25), Vector3(-5.2, -2.4, -50), Vector3(5.2, -2.4, -95)])
	_add_clouds(arena, [Vector3(-13, -3, -18), Vector3(13, -4, -48), Vector3(-13, -4, -76), Vector3(13, -4, -96)])
	data["course_len"] = 97.0
	data["waypoints"] = [
		Vector3(0, 0, -8), Vector3(0, 0, -24), Vector3(0, -1.2, -38), Vector3(0, -2.4, -52),
		Vector3(0, -2.4, -68), Vector3(0, -2.4, -84), Vector3(0, -2.4, -98),
	] as Array[Vector3]


# ---------------------------------------------------------------------------
# 5. Snowy Peaks — "Avalanche Ski Fall" (Points Race — First to 15 pts!)
# ---------------------------------------------------------------------------
static func _build_snowy_peaks(arena: Node3D, data: Dictionary) -> void:
	var snow := Color(0.94, 0.98, 1.0)
	var ice := Color(0.68, 0.88, 1.0)
	_add_start_grid(data, 0.25, 2.5)
	data["top_spawn"] = Vector3(0, 0.35, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(13.0, 1.0, 10.0), snow, ice, 0.0, true, Color(0.72, 0.48, 0.30))

	# Tier 1 downhill ice slope.
	_add_deck(arena, Vector3(0, -3.5, -15.5), Vector3(13.0, 1.0, 26.0), ice, snow, -0.26, true, Color(0.72, 0.48, 0.30))
	var ice1 := RaceObstacles.RaceZone.new()
	ice1.kind = RaceObstacles.RaceZone.Kind.SLIPPERY_ICE
	ice1.position = Vector3(0, -3.4, -15.5)
	ice1.rotation.x = -0.26
	ice1.zone_size = Vector3(11.0, 1.5, 24.0)
	ice1.boost_dir = Vector3(0, -0.26, -1)
	ice1.boost_power = 4.2
	arena.add_child(ice1)
	_add_ring(arena, data, Vector3(-3.2, -1.2, -11.0), 1, 2.3, "Bronze", RaceUiArt.BRONZE_MID)
	_add_ring(arena, data, Vector3(3.2, -1.2, -11.0), 1, 2.3, "Bronze", RaceUiArt.BRONZE_MID)
	_add_ring(arena, data, Vector3(0.0, -3.8, -21.0), 2, 1.9, "Silver", RaceUiArt.SILVER_LIGHT)

	# Tier 2 downhill ice slope + rolling mini-snowballs + Silver rings.
	_add_deck(arena, Vector3(0, -10.5, -41.5), Vector3(13.0, 1.0, 26.0), ice.lightened(0.06), snow, -0.26, true, Color(0.72, 0.48, 0.30))
	var ice2 := RaceObstacles.RaceZone.new()
	ice2.kind = RaceObstacles.RaceZone.Kind.SLIPPERY_ICE
	ice2.position = Vector3(0, -10.4, -41.5)
	ice2.rotation.x = -0.26
	ice2.zone_size = Vector3(11.0, 1.5, 24.0)
	ice2.boost_dir = Vector3(0, -0.26, -1)
	ice2.boost_power = 4.8
	arena.add_child(ice2)
	var snowballs := RaceObstacles.RaceRollerSpawner.new()
	snowballs.kind = "snowball"
	snowballs.count = 3
	snowballs.lanes = [-3.2, 0.0, 3.2]
	snowballs.start_local = Vector3(0, -7.2, -30.0)
	snowballs.end_local = Vector3(0, -13.8, -52.0)
	snowballs.speed = 9.2
	snowballs.ball_radius = 0.72
	arena.add_child(snowballs)
	_add_ring(arena, data, Vector3(-3.4, -9.2, -38.0), 2, 1.9, "Silver", RaceUiArt.SILVER_LIGHT)
	_add_ring(arena, data, Vector3(3.4, -9.2, -38.0), 2, 1.9, "Silver", RaceUiArt.SILVER_LIGHT)
	_add_ring(arena, data, Vector3(0.0, -11.8, -48.0), 1, 2.4, "Bronze", RaceUiArt.BRONZE_MID)

	# Tier 3: Giant Ski Jump Ramp -> Spinning Bullseye (1pt / 2pt / 5pt Gold Center!) + Teleporter!
	_add_deck(arena, Vector3(0, -15.5, -60.0), Vector3(12.0, 1.0, 13.0), snow, ice, -0.10, true, Color(0.72, 0.48, 0.30))
	_add_bounce(arena, Vector3(0, -16.0, -64.5), 3.4, 5.2, 7.6, UiTheme.AQUA, Color.WHITE)
	_add_ring(arena, data, Vector3(0, -12.6, -73.0), 5, 1.75, "Gold", RaceUiArt.GOLD_MID)
	_add_ring(arena, data, Vector3(-3.6, -13.2, -73.0), 2, 2.1, "Silver", RaceUiArt.SILVER_LIGHT)
	_add_ring(arena, data, Vector3(3.6, -13.2, -73.0), 2, 2.1, "Silver", RaceUiArt.SILVER_LIGHT)

	# Bottom Catch Deck + Snow-Swirl Teleporter right back to top!
	_add_deck(arena, Vector3(0, -19.5, -81.0), Vector3(16.0, 1.2, 16.0), snow, ice)
	var tp := RaceObstacles.RaceZone.new()
	tp.kind = RaceObstacles.RaceZone.Kind.TELEPORTER
	tp.position = Vector3(0, -19.4, -81.0)
	tp.dest_local = Vector3(0, 0.4, 3.0)
	arena.add_child(tp)

	_add_lamps(arena, [Vector3(-6, 0, 0), Vector3(6, -3.5, -16), Vector3(-6, -10.5, -42), Vector3(6, -19.5, -80)])
	_add_clouds(arena, [Vector3(-15, -6, -16), Vector3(15, -12, -44), Vector3(-15, -20, -78), Vector3(15, -20, -78)])
	data["fall_y"] = -26.0
	data["course_len"] = 82.0
	data["waypoints"] = [
		Vector3(0, -1.5, -11), Vector3(0, -4.5, -22), Vector3(0, -9.5, -38),
		Vector3(0, -12.5, -49), Vector3(0, -15.8, -64), Vector3(0, -13.0, -73), Vector3(0, -19.2, -81),
	] as Array[Vector3]


static func _add_ring(parent: Node3D, data: Dictionary, pos: Vector3, pts: int, r: float, tier_name: String, col: Color) -> void:
	var rg := RaceObstacles.RaceZone.new()
	rg.kind = RaceObstacles.RaceZone.Kind.SCORE_RING
	rg.position = pos
	rg.points = pts
	rg.ring_radius = r
	rg.ring_tier = tier_name
	rg.ring_color = col
	parent.add_child(rg)
	(data["rings"] as Array).append(rg)


# ---------------------------------------------------------------------------
# 6. Wizard's Tower — "Arcane Hex-A-Gone" (5-Layer Survival!)
# ---------------------------------------------------------------------------
static func _build_wizards_tower(arena: Node3D, data: Dictionary) -> void:
	var grid := RaceObstacles.RaceTileGrid.new()
	grid.mode = RaceObstacles.RaceTileGrid.Mode.HEX_A_GONE
	grid.layer_count = 5
	grid.layer_spacing = 4.8
	grid.hex_radius = 1.18
	grid.hex_rings = 3
	grid.position = Vector3.ZERO
	arena.add_child(grid)
	data["hex_grid"] = grid

	# 8 starting spots arranged in a circle on Layer 1 (Top: Library Gold).
	var pts: Array[Vector3] = []
	for i in 8:
		var a := TAU * float(i) / 8.0
		pts.append(Vector3(cos(a) * 3.8, 0.25, sin(a) * 3.8))
	data["start_positions"] = pts

	# Perimeter floating arcane lantern pillars so all 5 layers read cleanly!
	var mk := MeshKit.new()
	for k in 6:
		var a := TAU * float(k) / 6.0
		var px := cos(a) * 10.6
		var pz := sin(a) * 10.6
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(px, -21.0, pz)), 0.42, 0.36, 24.0, 8, Color(0.36, 0.28, 0.62))
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(px, 3.4, pz)), 0.58, UiTheme.GOLD, 6, 10)
	# Swirling starry magic mist ring far below Layer 5.
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -24.5, 0)), 14.0, 14.0, 0.3, 24, Color(0.24, 0.16, 0.48))
	mk.make_instance(arena, "ArcaneFrame")

	_add_lamps(arena, [Vector3(-9.5, 0.5, 0), Vector3(9.5, 0.5, 0), Vector3(0, -9.6, -9.5), Vector3(0, -19.2, 9.5)])
	_add_clouds(arena, [Vector3(-15, -12, -10), Vector3(15, -14, 10), Vector3(0, -26, 0)])
	data["fall_y"] = -23.0


# ---------------------------------------------------------------------------
# 7. Fairy Ballet Isle — "Music-Box Jump Showdown" (Rhythm Survival!)
# ---------------------------------------------------------------------------
static func _build_fairy_ballet(arena: Node3D, data: Dictionary) -> void:
	var stage := RaceObstacles.RaceTileGrid.new()
	stage.mode = RaceObstacles.RaceTileGrid.Mode.PETAL_STAGE
	stage.petal_radius = 9.5
	stage.position = Vector3.ZERO
	arena.add_child(stage)
	data["petal_stage"] = stage

	var sw := RaceObstacles.RaceBumper.new()
	sw.mode = RaceObstacles.RaceBumper.Mode.SWEEPER
	sw.position = Vector3.ZERO
	sw.arm_length = 9.2
	sw.bar_height = 0.42
	sw.upper_bar_height = 1.62
	sw.has_upper_bar = true
	sw.spin_speed = 1.28
	sw.upper_spin_speed = -0.68
	sw.primary_color = Color(1.0, 0.38, 0.72)
	sw.secondary_color = Color(1.0, 0.82, 0.28)
	arena.add_child(sw)
	data["showdown_sweeper"] = sw

	var pts: Array[Vector3] = []
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.38
		pts.append(Vector3(cos(a) * 5.6, 0.22, sin(a) * 5.6))
	data["start_positions"] = pts

	_add_lamps(arena, [Vector3(-10.5, 0, 0), Vector3(10.5, 0, 0), Vector3(0, 0, -10.5), Vector3(0, 0, 10.5)])
	_add_clouds(arena, [Vector3(-13, -4, -10), Vector3(13, -4, 10), Vector3(-12, -4, 11), Vector3(12, -4, -11)])
	data["fall_y"] = -6.0


# ---------------------------------------------------------------------------
# 8. Jungle Forest — "Temple Vine Scramble" (Obstacle Run + Split Path + Zipline)
# ---------------------------------------------------------------------------
static func _build_jungle_forest(arena: Node3D, data: Dictionary) -> void:
	var stone := Color(0.58, 0.56, 0.46)
	var moss := Color(0.28, 0.58, 0.30)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 11.0), moss, stone, 0.0, true, Color(0.46, 0.34, 0.22))

	# Zone 1: Bamboo Log Rollers over turquoise splash pool.
	_add_deck(arena, Vector3(0, -1.6, -13.0), Vector3(12.6, 0.8, 22.0), Color(0.24, 0.74, 0.76), stone)
	for k in 3:
		var log_r := RaceObstacles.RaceTilter.new()
		log_r.mode = RaceObstacles.RaceTilter.Mode.LOG_ROLLER
		log_r.position = Vector3(0, -0.5, -6.5 - float(k) * 6.5)
		log_r.length = 6.2
		log_r.radius = 1.2
		log_r.spin_speed = 1.2 if k % 2 == 0 else -1.2
		arena.add_child(log_r)
	_add_checkpoint(arena, data, Vector3(0, 0, -25.0), 11.4, UiTheme.MINT, UiTheme.GOLD)

	# Zone 2: Split Canopy (High flower bounce -> leaf bridge) vs Lower Temple Ruins (Tiki pendulums).
	_add_deck(arena, Vector3(0, 0, -39.0), Vector3(12.0, 1.0, 26.0), stone, stone.darkened(0.2))
	# Lower ruins tiki pendulums.
	for k in 2:
		var tp := RaceObstacles.RaceBumper.new()
		tp.mode = RaceObstacles.RaceBumper.Mode.PENDULUM
		tp.position = Vector3(0, 0, -33.0 - float(k) * 9.5)
		tp.arm_length = 4.0
		tp.radius = 0.85
		tp.phase = float(k) * 1.5
		tp.primary_color = Color(0.76, 0.48, 0.22)
		tp.secondary_color = UiTheme.GOLD
		arena.add_child(tp)
	# High canopy side route on right (+X = 5.5).
	_add_bounce(arena, Vector3(4.5, 0.0, -28.0), 1.9, 4.6, 3.6, Color(1.0, 0.72, 0.22), Color(0.92, 0.32, 0.28))
	_add_deck(arena, Vector3(5.2, 3.4, -39.0), Vector3(3.4, 0.6, 17.0), moss.lightened(0.15), moss)
	_add_checkpoint(arena, data, Vector3(0, 0, -53.0), 11.4, UiTheme.MINT, UiTheme.GOLD)

	# Zone 3: Rolling Boulder Temple Stairs + side alcoves.
	_add_deck(arena, Vector3(0, 2.0, -66.0), Vector3(12.4, 1.0, 24.0), stone, stone.darkened(0.22), 0.16)
	var boulders := RaceObstacles.RaceRollerSpawner.new()
	boulders.kind = "boulder"
	boulders.count = 4
	boulders.lanes = [-3.0, 0.0, 3.0]
	boulders.start_local = Vector3(0, 3.8, -77.0)
	boulders.end_local = Vector3(0, 0.2, -55.0)
	boulders.speed = 8.6
	boulders.ball_radius = 0.92
	arena.add_child(boulders)

	# Zone 4: Vine Zip-Finish (reusing Slide zipline) + Bamboo Sprint -> Golden Idol Finish!
	_add_deck(arena, Vector3(0, 4.0, -82.0), Vector3(11.0, 1.0, 8.0), moss, stone)
	_add_deck(arena, Vector3(-2.6, 2.5, -91.5), Vector3(4.2, 0.8, 16.0), Color(0.56, 0.78, 0.34), stone, -0.16)
	var zip := Slide.new()
	zip.tower = false
	zip.zipline = true
	zip.points = PackedVector3Array([Vector3(2.8, 6.2, -83.5), Vector3(2.8, 4.4, -90.5), Vector3(2.8, 2.8, -97.5)])
	zip.tower_color = Color(0.45, 0.33, 0.24)
	zip.roof_color = Color(1.0, 0.78, 0.24)
	arena.add_child(zip)
	_add_deck(arena, Vector3(0, 1.0, -101.0), Vector3(12.0, 1.2, 10.0), stone.lightened(0.1), moss)
	_add_finish(arena, data, Vector3(0, 1.0, -100.5), 11.0, UiTheme.GOLD, false)

	_add_lamps(arena, [Vector3(-5.2, 0, -2), Vector3(5.2, 0, -25), Vector3(-5.2, 0, -53), Vector3(5.2, 1.0, -99)])
	_add_clouds(arena, [Vector3(-14, -3, -20), Vector3(14, -3, -52), Vector3(-14, -1, -78), Vector3(14, -2, -100)])
	data["course_len"] = 100.5
	data["waypoints"] = [
		Vector3(0, 0, -7), Vector3(0, 0, -25), Vector3(0, 0, -40), Vector3(0, 0, -53),
		Vector3(0, 4.0, -79), Vector3(-2.6, 2.5, -91), Vector3(0, 1.0, -101),
	] as Array[Vector3]


# ---------------------------------------------------------------------------
# 9. Sky Castle (Finale) — "Crown of the Clouds" (All-Star Fall Mountain!)
# ---------------------------------------------------------------------------
static func _build_sky_castle(arena: Node3D, data: Dictionary) -> void:
	var marble := Color(0.98, 0.96, 0.90)
	var gold := Color(1.0, 0.82, 0.28)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.4, 1.0, 11.0), marble, gold, 0.0, true, gold)

	# Zone 1: Rainbow Gate & Windway (conveyors + golden Gate-Crash + cloud fan crosswind).
	_add_deck(arena, Vector3(0, 0, -14.0), Vector3(12.0, 1.0, 22.0), marble, Color(0.84, 0.86, 0.96))
	for k in 2:
		var gw := RaceObstacles.RaceGateWall.new()
		gw.position = Vector3(0, 0, -8.5 - float(k) * 8.0)
		gw.count = 3
		gw.total_width = 10.8
		gw.wall_color = gold
		gw.trim_color = Color.WHITE
		arena.add_child(gw)
	var wf := RaceObstacles.RaceZone.new()
	wf.kind = RaceObstacles.RaceZone.Kind.WIND_FAN
	wf.position = Vector3(0, 0, -13.0)
	wf.zone_size = Vector3(11.0, 3.0, 8.0)
	wf.boost_dir = Vector3(1, 0, 0)
	wf.boost_power = 2.6
	arena.add_child(wf)
	_add_checkpoint(arena, data, Vector3(0, 0, -25.5), 11.4, gold, UiTheme.AQUA)

	# Zone 2: Celestial Pinball Ascent (cloud pads, star bumpers, sun-dial turntables).
	for k in 3:
		var z := -32.0 - float(k) * 8.2
		_add_spinner(arena, Vector3(0, float(k) * 0.8, z), 4.2, ClimbPlatform.Look.SKY, k)
		var sb := RaceObstacles.RaceBumper.new()
		sb.mode = RaceObstacles.RaceBumper.Mode.POST
		sb.position = Vector3(0, float(k) * 0.8, z)
		sb.radius = 0.85
		sb.primary_color = gold
		sb.secondary_color = UiTheme.AQUA
		arena.add_child(sb)
	_add_checkpoint(arena, data, Vector3(0, 2.0, -54.0), 11.4, gold, UiTheme.AQUA)

	# Zone 3: Grand Star-Staircase Ascent + rolling golden star-spheres!
	_add_deck(arena, Vector3(0, 4.2, -68.0), Vector3(12.0, 1.0, 26.0), marble, gold, 0.165)
	var stars := RaceObstacles.RaceRollerSpawner.new()
	stars.kind = "gold_star"
	stars.count = 4
	stars.lanes = [-3.2, 0.0, 3.2]
	stars.start_local = Vector3(0, 6.2, -80.0)
	stars.end_local = Vector3(0, 2.2, -56.0)
	stars.speed = 9.0
	stars.ball_radius = 0.88
	arena.add_child(stars)

	# Zone 4: Grab the Crown Finale (royal bounce pad -> Floating Golden Crown!).
	_add_deck(arena, Vector3(0, 6.4, -85.5), Vector3(11.4, 1.0, 10.0), marble, gold)
	_add_bounce(arena, Vector3(0, 6.4, -88.0), 2.8, 5.2, 4.6, gold, Color.WHITE)
	_add_deck(arena, Vector3(0, 8.2, -98.5), Vector3(12.4, 1.2, 12.0), marble, gold)
	_add_finish(arena, data, Vector3(0, 8.2, -98.5), 11.4, gold, true)

	_add_lamps(arena, [Vector3(-5.5, 0, -2), Vector3(5.5, 0, -25), Vector3(-5.5, 2.0, -54), Vector3(5.5, 8.2, -97)])
	_add_clouds(arena, [Vector3(-14, -3, -18), Vector3(14, -2, -46), Vector3(-14, 1, -74), Vector3(14, 4, -98)])
	data["course_len"] = 98.5
	data["waypoints"] = [
		Vector3(0, 0, -9), Vector3(0, 0, -25), Vector3(0, 1.2, -40), Vector3(0, 2.0, -54),
		Vector3(0, 6.4, -83), Vector3(0, 8.2, -99),
	] as Array[Vector3]


# ---------------------------------------------------------------------------
# Festive 3-Step Royal Podium Stage (shared across all 9 arenas!)
# ---------------------------------------------------------------------------
static func _build_podium(arena: Node3D, course: Dictionary, origin: Vector3) -> void:
	var pod := Node3D.new()
	pod.name = "RoyalPodium"
	pod.position = origin
	arena.add_child(pod)

	var accent: Color = course.accent
	var secondary: Color = course.secondary
	var marble := Color(0.98, 0.96, 0.92)
	var mk := MeshKit.new()
	# Broad floating stage platform + fluffy clouds beneath.
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -1.0, 0)), 8.5, 8.8, 1.0, 24, marble, true, 1, accent.lerp(Color.WHITE, 0.72))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -1.8, 0)), 6.8, 8.2, 0.8, 20, accent.darkened(0.18))
	# 3-Step Pedestals: 1st (center, h=1.8), 2nd (left, h=1.2), 3rd (right, h=0.75).
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.9, -0.4)), Vector3(2.3, 1.8, 2.2), RaceUiArt.GOLD_MID, RaceUiArt.GOLD_LIGHT)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(-2.6, 0.6, -0.4)), Vector3(2.1, 1.2, 2.0), RaceUiArt.SILVER_MID, RaceUiArt.SILVER_LIGHT)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(2.6, 0.375, -0.4)), Vector3(2.1, 0.75, 2.0), RaceUiArt.BRONZE_MID, RaceUiArt.BRONZE_LIGHT)
	# Celebratory arch & bunting flags behind the podium!
	for sx: float in [-1.0, 1.0]:
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * 5.2, 0, -2.6)), 0.32, 0.26, 5.4, 10, Color.WHITE)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 5.2, 5.6, -2.6)), 0.44, RaceUiArt.GOLD_MID, 6, 10)
	var bcols := [UiTheme.CORAL, RaceUiArt.GOLD_MID, UiTheme.MINT, UiTheme.AQUA, UiTheme.LAVENDER]
	for i in 9:
		var u := (float(i) + 0.5) / 9.0
		var x := lerpf(-4.6, 4.6, u)
		mk.prism(Transform3D(Basis(Vector3.BACK, PI), Vector3(x, 5.0 - sin(u * PI) * 0.55, -2.6)), Vector3(0.75, 0.58, 0.08), bcols[i % bcols.size()])
	# Clouds beneath podium.
	for k in 6:
		var a := TAU * float(k) / 6.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 6.5, -2.2, sin(a) * 6.5)), 2.8, Color.WHITE, 5, 8, 0.08, float(k) * 3.0, 0.55, secondary.lerp(Color.WHITE, 0.72))
	mk.make_instance(pod, "PodiumMesh")

	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 8.8
	cyl.height = 1.0
	cs.shape = cyl
	cs.position = Vector3(0, -0.5, 0)
	body.add_child(cs)
	pod.add_child(body)

	# Embossed 1 / 2 / 3 front labels.
	var labels := [["1", Vector3(0, 1.0, 0.75)], ["2", Vector3(-2.6, 0.68, 0.65)], ["3", Vector3(2.6, 0.42, 0.65)]]
	for lb in labels:
		var l3 := Label3D.new()
		l3.text = str(lb[0])
		l3.font_size = 72
		l3.outline_size = 14
		l3.modulate = Color.WHITE
		l3.outline_modulate = Color(0.24, 0.14, 0.36)
		l3.pixel_size = 0.0085
		l3.position = lb[1] as Vector3
		pod.add_child(l3)

	_add_lamps(pod, [Vector3(-5.8, 0, 2.2), Vector3(5.8, 0, 2.2)])
