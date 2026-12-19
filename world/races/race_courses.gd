class_name RaceCourses
extends RefCounted
## Data-driven 3D Sky Arena builders for all 9 Whisker Isles Paw Prix events
## plus the shared festive 3-Step Royal Podium!
##
## Rules every course keeps (checked by `-- --racebot=all`):
##  - every checkpoint stands on its own slab of solid ground (RaceZone builds it);
##  - every gap can be jumped with base run + jump;
##  - `waypoints` is the rivals' racing line and `lane_scale` (one per waypoint)
##    how far they may spread out sideways on the way there.

const PODIUM_OFFSET := Vector3(48.0, 2.0, -20.0)

## Glossy inflatable-toy plastic, painted by vertex colour: the whole Sky Arena
## is made of it, so it reads as a bouncy play park and not as more island.
static func toy_material() -> Material:
	return Text3D.toy(0.12, 0.40)


## Puts every plain MeshKit mesh under `root` into the toy plastic.
static func toyify(root: Node) -> void:
	var world := MeshKit.material()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override == null and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() == 1 \
				and mi.mesh.surface_get_material(0) == world and not mi.has_meta("keep_mat"):
			mi.material_override = toy_material()


static func build_course(arena: Node3D, course_id: String) -> Dictionary:
	var course := RaceDefs.get_course(course_id)
	var data: Dictionary = {
		"start_positions": [] as Array[Vector3],
		"waypoints": [] as Array[Vector3],
		"lane_scale": [] as Array[float],
		"safe_spots": [Vector3(0.0, 0.3, 3.0)] as Array[Vector3],
		"course_len": 88.0,
		"doors": [] as Array,
		"rings": [] as Array,
		"bumpers": [] as Array,
		"rollers": [] as Array,
		"gates": [] as Array,
		"boosts": [] as Array,
		"tip_grid": null,
		"hex_grid": null,
		"petal_stage": null,
		"showdown_sweeper": null,
		"top_spawn": Vector3(0, 0.25, 0),
		"podium_origin": PODIUM_OFFSET,
		"fall_y": -10.0,
		"checkpoints": [] as Array,
		"bogs": [] as Array,
		"finish_zone": null,
	}

	match course_id:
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

	# What the rivals look out for (including nested obstacles on spinners/wheels).
	for n in arena.find_children("*", "", true, false):
		if n is RaceObstacles.RaceBumper:
			(data["bumpers"] as Array).append(n)
		elif n is RaceObstacles.RaceRollerSpawner:
			(data["rollers"] as Array).append(n)
		elif n is RaceObstacles.RaceGateWall:
			(data["gates"] as Array).append(n)
		elif n is RaceObstacles.RaceZone and (n as RaceObstacles.RaceZone).kind == RaceObstacles.RaceZone.Kind.SPEED_BOOST:
			(data["boosts"] as Array).append(n)
	_build_podium(arena, course, PODIUM_OFFSET)
	toyify(arena)
	return data


# ---------------------------------------------------------------------------
# Shared geometry helpers
# ---------------------------------------------------------------------------

## An inflatable runway: a chunky slab with a rounded, striped tube down each
## side, soft chevrons pointing the way, and (with rails) fat bumper rails.
## `pos` is the middle of the walking surface; tilt_x > 0 climbs toward -Z.
static func _add_deck(parent: Node3D, pos: Vector3, sz: Vector3, top_col: Color, side_col: Color,
		tilt_x := 0.0, with_rails := false, rail_col := Color.WHITE, chevrons := true) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.x = tilt_x
	parent.add_child(n)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var hx := sz.x * 0.5
	var hz := sz.z * 0.5
	# Lip, body and a tucked-in belly, so the side view isn't one flat wall.
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.14, 0)), Vector3(sz.x, 0.28, sz.z), top_col.darkened(0.06), top_col)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.28 - (sz.y - 0.28) * 0.5, 0)), Vector3(sz.x - 0.3, sz.y - 0.28, sz.z - 0.2), side_col)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -sz.y - 0.18, 0)), Vector3(sz.x * 0.80, 0.4, sz.z * 0.94), side_col.darkened(0.16))
	# Two-tone bands across the runway.
	var band := top_col.lightened(0.10)
	var z := -hz + 1.5
	while z < hz - 1.6:
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.004, z)), Vector3(sz.x - 0.5, 0.008, 1.5), band)
		z += 3.0
	if chevrons and sz.z > 7.0:
		var ch := top_col.lerp(Color.WHITE, 0.42)
		z = hz - 3.0
		while z > -hz + 2.0:
			for sx: float in [-1.0, 1.0]:
				mk.box(Transform3D(Basis(Vector3.UP, sx * 0.62), Vector3(sx * 0.62, 0.012, z)), Vector3(1.65, 0.012, 0.36), ch)
			z -= 5.0
	# Striped tubes down both sides.
	var lay := Basis(Vector3.RIGHT, PI * 0.5)
	var tube := 0.20
	var segs := maxi(2, int(sz.z / 1.25))
	var alt := rail_col if with_rails else side_col.lerp(Color.WHITE, 0.72)
	var main := side_col.lightened(0.12) if not with_rails else rail_col.lerp(top_col, 0.55)
	for sx: float in [-1.0, 1.0]:
		for i in segs:
			var z0 := -hz + sz.z * float(i) / segs
			mk.cylinder(Transform3D(lay, Vector3(sx * hx, -0.06, z0)), tube, tube, sz.z / segs, 10, alt if i % 2 == 0 else main, false)
		for e: float in [-1.0, 1.0]:
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * hx, -0.06, e * hz)), tube * 1.25, alt, 6, 10)
	# Front and back lips.
	var across := Basis(Vector3.BACK, -PI * 0.5)
	for e: float in [-1.0, 1.0]:
		# (Where two decks meet, their lips are not quite the same size: lying in exactly
		# the same place they'd shimmer.)
		var lip := 0.16 if e < 0.0 else 0.145
		mk.cylinder(Transform3D(across, Vector3(-hx, -0.12, e * hz)), lip, lip, sz.x, 8, alt, false)
	if with_rails:
		for sx: float in [-1.0, 1.0]:
			var rx := sx * (hx - 0.30)
			for i in segs:
				var z0 := -hz + 0.3 + (sz.z - 0.6) * float(i) / segs
				mk.cylinder(Transform3D(lay, Vector3(rx, 0.48, z0)), 0.34, 0.34, (sz.z - 0.6) / segs, 14, rail_col if i % 2 == 0 else main, false)
			for e: float in [-1.0, 1.0]:
				mk.sphere(Transform3D(Basis.IDENTITY, Vector3(rx, 0.48, e * (hz - 0.3))), 0.34, rail_col, 8, 14)
			for i in maxi(2, int(sz.z / 3.4)):
				var pz := lerpf(-hz + 0.8, hz - 0.8, float(i) / maxf(float(maxi(2, int(sz.z / 3.4)) - 1), 1.0))
				mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(rx, 0.0, pz)), 0.20, 0.16, 0.4, 8, side_col)
	mk.make_instance(n, "DeckMesh").set_meta("ground", true)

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
			rb.size = Vector3(0.66, 1.9, sz.z)
			rcs.shape = rb
			rcs.position = Vector3(sx * (hx - 0.30), 0.9, 0)
			body.add_child(rcs)
	n.add_child(body)


## Where a tilted deck of `_add_deck` goes when its surface has to run from one edge to
## another (each as (z, y), the first one nearer the start): [its middle, tilt, length].
## Let it start exactly where a mat ends: it would cover a part of it otherwise.
static func _slope(from: Vector2, to: Vector2) -> Array:
	var run := from.x - to.x
	var rise := to.y - from.y
	return [Vector3(0, (from.y + to.y) * 0.5, (from.x + to.x) * 0.5), atan2(rise, run), sqrt(run * run + rise * rise)]


## Height of a tilted deck's surface at course z.
static func _ramp_y(pos: Vector3, tilt: float, z: float) -> float:
	return pos.y + (pos.z - z) * tan(tilt)


## Fluffy clouds under and beside the course.
static func _add_clouds(parent: Node3D, centers: Array[Vector3]) -> void:
	var mk := MeshKit.new()
	for i in centers.size():
		for k in 4:
			var a := TAU * float(k) / 4.0 + float(i)
			var r := 2.7 + MeshKit.hash3(Vector3(i, k, 2.0)) * 1.5
			mk.sphere(Transform3D(Basis.IDENTITY, centers[i] + Vector3(cos(a) * 2.6, float(k % 2) * 0.5, sin(a) * 2.2)), r, Color.WHITE, 7, 12, 0.03, float(i) * 4.0 + k, 0.62, Color(0.84, 0.89, 0.99))
	var mi := mk.make_instance(parent, "ArenaClouds")
	mi.set_meta("keep_mat", true)


static func _add_start_grid(data: Dictionary, y := 0.22, z0 := 3.0) -> void:
	# The player starts in the back row, in the middle: every rival is in sight
	# ahead of her and nobody's tail blocks the camera.
	var pts: Array[Vector3] = [Vector3(0.0, y, z0 + 2.1)]
	for lx: float in [-1.2, 1.2, -3.6, 3.6]:
		pts.append(Vector3(lx, y, z0 - 0.4))
	for lx: float in [-2.6, 2.6, -4.6]:
		pts.append(Vector3(lx, y, z0 + 1.7))
	data["start_positions"] = pts
	data["safe_spots"] = [Vector3(0.0, y + 0.1, z0)] as Array[Vector3]


## The gantry over the start line: checkered flags and the event's name in 3D.
static func _add_start_gate(parent: Node3D, course_id: String, z: float, w: float) -> void:
	var c := RaceDefs.get_course(course_id)
	var accent: Color = c.accent
	var second: Color = c.secondary
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var hw := w * 0.5
	var lay := Basis(Vector3.BACK, -PI * 0.5)
	for sx: float in [-1.0, 1.0]:
		for k in 7:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * hw, float(k) * 0.72, 0)), 0.40, 0.40, 0.72, 14, accent if k % 2 == 0 else Color.WHITE, k == 0)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * hw, 5.15, 0)), 0.62, second, 10, 16)
	var cells := 12
	for i in cells:
		mk.cylinder(Transform3D(lay, Vector3(-hw + w * float(i) / cells, 5.05, 0)), 0.42, 0.42, w / cells, 14, accent if i % 2 == 0 else Color.WHITE, false)
	for i in 18:
		var x := lerpf(-hw + 0.5, hw - 0.5, (float(i) + 0.5) / 18.0)
		mk.prism(Transform3D(Basis(Vector3.BACK, PI), Vector3(x, 4.66, 0)), Vector3((w - 1.0) / 18.0 * 0.95, 0.62, 0.08), Color(0.17, 0.14, 0.26) if i % 2 == 0 else Color.WHITE)
	# Checkered start line.
	var line := MeshKit.new()
	line.jitter = 0.0
	var cw := (w - 1.2) / 16.0
	for i in 16:
		for j in 2:
			line.box(Transform3D(Basis.IDENTITY, Vector3(-hw + 0.6 + (float(i) + 0.5) * cw, 0.02, -0.5 + float(j) * 0.5)), Vector3(cw, 0.02, 0.5), Color(0.17, 0.14, 0.26) if (i + j) % 2 == 0 else Color.WHITE)
	var gate := Node3D.new()
	gate.name = "StartGate"
	gate.position = Vector3(0, 0, z)
	parent.add_child(gate)
	mk.make_instance(gate, "StartGateMesh")
	line.make_instance(gate, "StartLine").set_meta("ground", true)
	var sign3 := Text3D.make(str(c.event_title), 1.15, Color.WHITE, accent.darkened(0.45), 0.24, w - 1.2, 0.3)
	# It hangs from the beam, clear of the track bar on the screen, while everyone
	# waits; at GO it swings up out of the way (RaceArena lifts it).
	var hang := Node3D.new()
	hang.name = "Title"
	hang.position = Vector3(0, 3.72, 0.42)
	gate.add_child(hang)
	hang.add_child(sign3)
	var ropes := MeshKit.new()
	ropes.jitter = 0.0
	for sx: float in [-1.0, 1.0]:
		ropes.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * w * 0.20, 0.45, -0.08)), 0.05, 0.05, 1.0, 8, Color(1.0, 0.86, 0.48))
	ropes.make_instance(hang, "Ropes", false)


static func _add_checkpoint(parent: Node3D, data: Dictionary, pos: Vector3, w: float, col_a: Color, col_b: Color) -> void:
	var cp := RaceObstacles.RaceZone.new()
	cp.kind = RaceObstacles.RaceZone.Kind.CHECKPOINT_ARCH
	cp.position = pos
	cp.zone_size = Vector3(w, 4.0, 2.5)
	cp.color_a = col_a
	cp.color_b = col_b
	parent.add_child(cp)
	(data["checkpoints"] as Array).append(cp)
	(data["safe_spots"] as Array).append(pos + Vector3.UP * 0.3)


static func _add_finish(parent: Node3D, data: Dictionary, pos: Vector3, w: float, col_a: Color, crown := false) -> void:
	var fz := RaceObstacles.RaceZone.new()
	fz.kind = RaceObstacles.RaceZone.Kind.FLOATING_CROWN if crown else RaceObstacles.RaceZone.Kind.FINISH_RIBBON
	fz.position = pos
	fz.zone_size = Vector3(w, 5.0, 3.0)
	fz.color_a = col_a
	parent.add_child(fz)
	data["finish_zone"] = fz


static func _add_spinner(parent: Node3D, pos: Vector3, r: float, look: ClimbPlatform.Look, seed_v: int) -> ClimbPlatform:
	var sp := ClimbPlatform.new()
	sp.style = ClimbPlatform.Style.SPINNER
	sp.look = look
	sp.radius = r
	sp.color_seed = seed_v
	sp.position = pos
	parent.add_child(sp)
	return sp


## A glowing strip that whooshes her along (`push` metres a second on top of her run).
static func _add_boost(parent: Node3D, pos: Vector3, size: Vector2, push: float, col_a: Color, col_b: Color, tilt := 0.0) -> void:
	var bz := RaceObstacles.RaceZone.new()
	bz.kind = RaceObstacles.RaceZone.Kind.SPEED_BOOST
	bz.position = pos
	bz.rotation.x = tilt
	bz.zone_size = Vector3(size.x, 1.8, size.y)
	bz.boost_power = push
	bz.color_a = col_a
	bz.color_b = col_b
	parent.add_child(bz)


static func _add_wading(parent: Node3D, pos: Vector3, sz: Vector3, col_a: Color, col_b: Color, mult := 0.56) -> void:
	var wz := RaceObstacles.RaceZone.new()
	wz.kind = RaceObstacles.RaceZone.Kind.WADING_WATER
	wz.position = pos
	wz.zone_size = sz
	wz.color_a = col_a
	wz.color_b = col_b
	wz.slow_mult = mult
	parent.add_child(wz)


static func _add_seesaw(parent: Node3D, pos: Vector3, w: float, l: float, col: Color) -> RaceObstacles.RaceTilter:
	var ss := RaceObstacles.RaceTilter.new()
	ss.mode = RaceObstacles.RaceTilter.Mode.SEESAW
	ss.position = pos
	ss.width = w
	ss.length = l
	ss.color = col
	parent.add_child(ss)
	return ss


static func _add_speed_ring(parent: Node3D, pos: Vector3, r: float, kick: float, col: Color, tilt := 0.0) -> RaceObstacles.RaceZone:
	var rg := RaceObstacles.RaceZone.new()
	rg.kind = RaceObstacles.RaceZone.Kind.SCORE_RING
	rg.position = pos
	rg.rotation.x = tilt
	rg.points = 0
	rg.ring_radius = r
	rg.speed_kick = kick
	rg.ring_tier = "Boost"
	rg.ring_color = col
	parent.add_child(rg)
	return rg


static func _add_bounce(parent: Node3D, pos: Vector3, r: float, h: float, fwd: float, col_a: Color, col_b: Color, tilt := 0.0) -> void:
	var bp := RaceObstacles.RaceZone.new()
	bp.kind = RaceObstacles.RaceZone.Kind.BOUNCE_PAD
	bp.position = pos
	bp.rotation.x = tilt
	bp.pad_radius = r
	bp.bounce_height = h
	bp.forward_boost = fwd
	bp.color_a = col_a
	bp.color_b = col_b
	parent.add_child(bp)


static func _add_post(parent: Node3D, pos: Vector3, r: float, col_a: Color, col_b: Color, pinball_boost := false) -> void:
	var b := RaceObstacles.RaceBumper.new()
	b.mode = RaceObstacles.RaceBumper.Mode.POST
	b.position = pos
	b.radius = r
	b.primary_color = col_a
	b.secondary_color = col_b
	b.pinball_boost = pinball_boost
	parent.add_child(b)


static func _add_pendulum(parent: Node3D, pos: Vector3, arm: float, phase: float, col_a: Color, col_b: Color) -> void:
	var p := RaceObstacles.RaceBumper.new()
	p.mode = RaceObstacles.RaceBumper.Mode.PENDULUM
	p.position = pos
	p.arm_length = arm
	p.radius = 0.85
	p.phase = phase
	p.primary_color = col_a
	p.secondary_color = col_b
	parent.add_child(p)


static func _add_rollers(parent: Node3D, kind: String, count: int, lanes: Array[float], from: Vector3, to: Vector3, speed: float, r: float) -> RaceObstacles.RaceRollerSpawner:
	var rs := RaceObstacles.RaceRollerSpawner.new()
	rs.kind = kind
	rs.count = count
	rs.lanes = lanes
	rs.start_local = from
	rs.end_local = to
	rs.speed = speed
	rs.ball_radius = r
	parent.add_child(rs)
	return rs


## A solid pillar to duck behind (sandcastle turrets, temple stones).
static func _add_cover(parent: Node3D, pos: Vector3, r: float, h: float, col: Color, top: Color) -> void:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	var mk := MeshKit.new()
	mk.jitter = 0.02
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0)), r, r * 0.9, h + 0.4, 18, col)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h, 0)), r * 1.08, r * 1.08, 0.22, 18, col.lightened(0.1))
	for k in 6:
		var a := TAU * float(k) / 6.0
		mk.box(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * r * 0.86, h + 0.36, sin(a) * r * 0.86)), Vector3(0.30, 0.30, 0.34), col.lightened(0.1))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, h + 0.2, 0)), r * 0.55, 0.02, 0.8, 14, top)
	mk.make_instance(n, "Cover")
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h + 0.8
	cs.shape = cyl
	cs.position = Vector3(0, h * 0.5, 0)
	body.add_child(cs)
	n.add_child(body)


static func _add_lamps(parent: Node3D, pts: Array[Vector3]) -> void:
	for p in pts:
		var lp := LampPost.new()
		lp.position = p
		parent.add_child(lp)


static func _path(data: Dictionary, length: float, pts: Array, scales: Array) -> void:
	data["course_len"] = length
	var wps: Array[Vector3] = []
	var ls: Array[float] = []
	for p in pts:
		wps.append(p)
	for s in scales:
		ls.append(float(s))
	data["waypoints"] = wps
	data["lane_scale"] = ls


# ---------------------------------------------------------------------------
# 1. Home Meadow — "Acorn Dash" (Obstacle Run)
# ---------------------------------------------------------------------------
static func _build_home_meadow(arena: Node3D, data: Dictionary) -> void:
	var grass := Color(0.46, 0.82, 0.40)
	var earth := Color(0.74, 0.54, 0.34)
	var fence := Color(1.0, 0.97, 0.90)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 12.0), grass, earth, 0.0, true, fence)
	_add_start_gate(arena, "home_meadow", -1.6, 12.0)

	# Zone 1: Funnel Door Dash (5->3, 4->2, 3->2 picket-fence cat doors).
	var door_specs := [[5, 3], [4, 2], [3, 2]]
	_add_deck(arena, Vector3(0, 0, -14.5), Vector3(11.6, 1.0, 21.0), grass.lightened(0.05), earth)
	for k in 3:
		var row := RaceObstacles.RaceDoorRow.new()
		row.position = Vector3(0, 0, -7.5 - float(k) * 6.2)
		row.door_count = door_specs[k][0]
		row.real_count = door_specs[k][1]
		row.total_width = 10.6
		arena.add_child(row)
		(data["doors"] as Array).append(row)
	_add_checkpoint(arena, data, Vector3(0, 0, -24.3), 11.4, UiTheme.MINT, UiTheme.GOLD)

	# Zone 2: Daisy Turntables with yarn-ball bumpers spinning on each turntable.
	for k in 3:
		var z := -30.5 - float(k) * 8.2
		var sp := _add_spinner(arena, Vector3(0, 0, z), 4.1, ClimbPlatform.Look.OAK, k)
		for sx: float in [-1.8, 1.8]:
			_add_post(sp, Vector3(sx, 0, 0), 0.72, UiTheme.CORAL if k % 2 == 0 else UiTheme.GOLD, Color.WHITE)
	_add_checkpoint(arena, data, Vector3(0, 0, -52.2), 11.4, UiTheme.MINT, UiTheme.GOLD)

	# Zone 3: Acorn Roll Lawn (wide lanes + staggered risky center clover boosts).
	var hill := _slope(Vector2(-53.7, 0.02), Vector2(-76.37, 3.53))
	var lawn: Vector3 = hill[0]
	_add_deck(arena, lawn, Vector3(11.4, 1.0, hill[2]), grass, earth, hill[1])
	_add_rollers(arena, "acorn", 5, [-4.0, -1.3, 1.3, 4.0], Vector3(0, 3.5, -75.0), Vector3(0, 0.3, -53.8), 8.4, 0.85)
	_add_boost(arena, Vector3(-1.6, _ramp_y(lawn, hill[1], -61.0), -61.0), Vector2(2.2, 6.0), 3.6, Color(0.24, 0.72, 0.46), UiTheme.GOLD, hill[1])
	_add_boost(arena, Vector3(1.6, _ramp_y(lawn, hill[1], -68.0), -68.0), Vector2(2.2, 6.0), 3.6, Color(0.24, 0.72, 0.46), UiTheme.GOLD, hill[1])

	# Zone 4: Play-Park Sprint (twin trampolines -> elevated finish deck!).
	_add_deck(arena, Vector3(0, 3.6, -80.0), Vector3(11.0, 1.0, 8.0), grass, earth, 0.0, false, Color.WHITE, false)
	_add_checkpoint(arena, data, Vector3(0, 3.6, -77.8), 11.0, UiTheme.MINT, UiTheme.GOLD)
	for sx: float in [-2.7, 2.7]:
		_add_bounce(arena, Vector3(sx, 3.6, -81.8), 2.0, 4.6, 7.0, UiTheme.CORAL, Color.WHITE)
	_add_deck(arena, Vector3(0, 5.4, -93.0), Vector3(12.0, 1.2, 14.0), grass.lightened(0.08), earth, 0.0, false, Color.WHITE, false)
	_add_finish(arena, data, Vector3(0, 5.4, -92.5), 11.0, UiTheme.MINT, false)

	_add_lamps(arena, [Vector3(-5.3, 0, -4.6), Vector3(5.3, 0, -22.4), Vector3(-5.0, 5.4, -88), Vector3(5.0, 5.4, -88)])
	_add_clouds(arena, [Vector3(-13, -4, -15), Vector3(13, -5, -38), Vector3(-14, -3, -65), Vector3(14, -1, -88)])
	_path(data, 92.5,
		[Vector3(0, 0, -24), Vector3(0, 0, -27), Vector3(0, 0, -50), Vector3(0, 0, -53), Vector3(0, 3.5, -76), Vector3(0, 3.6, -81), Vector3(0, 5.4, -92.5)],
		[1.0, 0.16, 0.16, 0.8, 1.0, 0.8, 0.8])


# ---------------------------------------------------------------------------
# 2. Beach Bay — "Tidepool Tumble" (Obstacle Run)
# ---------------------------------------------------------------------------
static func _build_beach_bay(arena: Node3D, data: Dictionary) -> void:
	var sand := Color(1.0, 0.89, 0.62)
	var sand_side := Color(0.94, 0.70, 0.42)
	var aqua := Color(0.26, 0.80, 0.92)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 11.0), sand, sand_side, 0.0, true, Color.WHITE)
	_add_start_gate(arena, "beach_bay", -1.4, 12.0)

	# Zone 1: Umbrella Bounce Reef over wading tidepool water.
	_add_deck(arena, Vector3(0, -0.5, -14.2), Vector3(13.0, 0.8, 21.6), aqua, aqua.darkened(0.25), 0.0, false, Color.WHITE, false)
	_add_wading(arena, Vector3(0, -0.5, -14.2), Vector3(13.0, 1.6, 21.6), aqua.darkened(0.1), aqua.lightened(0.25), 0.56)
	for row_i in 3:
		var z := -7.0 - float(row_i) * 6.5
		for sx: float in [-4.2, 0.0, 4.2]:
			_add_bounce(arena, Vector3(sx, 0.0, z), 1.95, 4.2, 6.8, UiTheme.CORAL if (row_i % 2 == 0) else Color(1.0, 0.72, 0.26), Color.WHITE)
	_add_checkpoint(arena, data, Vector3(0, 0, -26.2), 11.6, UiTheme.AQUA, UiTheme.GOLD)

	# Zone 2: Surf-Belt Sweepers (inside surf boosts + longer foam pool-noodle sweepers).
	_add_deck(arena, Vector3(0, 0, -39.0), Vector3(12.0, 1.0, 24.0), sand, sand_side)
	for k in 3:
		var z := -31.5 - float(k) * 7.2
		_add_boost(arena, Vector3(-2.6 if k % 2 == 0 else 2.6, 0.0, z - 0.6), Vector2(2.2, 5.4), 3.2, Color(0.22, 0.72, 0.90), Color.WHITE)
		var sw := RaceObstacles.RaceBumper.new()
		sw.mode = RaceObstacles.RaceBumper.Mode.SWEEPER
		sw.position = Vector3(0, 0.02, z)
		sw.arm_length = 5.4
		sw.dual_arms = (k == 1)
		sw.spin_speed = 1.35 if k % 2 == 0 else -1.35
		sw.primary_color = Color(1.0, 0.44, 0.56)
		sw.secondary_color = Color(1.0, 0.84, 0.28)
		arena.add_child(sw)
	_add_checkpoint(arena, data, Vector3(0, 0, -52.1), 11.6, UiTheme.AQUA, UiTheme.GOLD)

	# Zone 3: Sandcastle Beach-Ball Ramp with turrets blocking roller lanes.
	var hill := _slope(Vector2(-53.6, 0.02), Vector2(-75.87, 3.52))
	var ramp: Vector3 = hill[0]
	_add_deck(arena, ramp, Vector3(11.6, 1.0, hill[2]), sand, sand_side, hill[1])
	var rs := _add_rollers(arena, "beach_ball", 5, [-3.8, -1.2, 1.2, 3.8], Vector3(0, 3.5, -74.5), Vector3(0, 0.3, -54.0), 8.4, 0.95)
	var covers: Array[Vector3] = []
	for t in [[-3.8, -59.5], [1.2, -64.5], [-1.2, -69.5]]:
		var cp := Vector3(t[0], _ramp_y(ramp, hill[1], t[1]), t[1])
		_add_cover(arena, cp, 0.55, 1.1, Color(0.98, 0.82, 0.52), UiTheme.CORAL)
		covers.append(cp)
	rs.cover_positions = covers

	# Zone 4: Tidal Slip-n-Slide downhill chute with sea-star speed rings & buoy posts!
	var chute := Vector3(0, 2.0, -85.0)
	_add_deck(arena, chute, Vector3(10.6, 1.0, 20.0), aqua.lightened(0.1), aqua.darkened(0.2), -0.15, true, Color.WHITE)
	for k in 2:
		var z := -80.0 - float(k) * 8.0
		_add_boost(arena, Vector3(0, _ramp_y(chute, -0.15, z), z), Vector2(6.5, 5.0), 6.0, Color(0.18, 0.66, 0.94), UiTheme.GOLD, -0.15)
	for sr in [[-2.0, -78.5], [2.0, -84.5], [0.0, -90.5]]:
		_add_speed_ring(arena, Vector3(sr[0], _ramp_y(chute, -0.15, sr[1]) + 1.15, sr[1]), 1.8, 6.2, UiTheme.GOLD, -0.15)
	for bp in [[2.2, -80.0], [-2.2, -86.8]]:
		_add_post(arena, Vector3(bp[0], _ramp_y(chute, -0.15, bp[1]), bp[1]), 0.58, UiTheme.CORAL, Color.WHITE)
	_add_deck(arena, Vector3(0, 0.4, -100.0), Vector3(12.0, 1.0, 12.0), sand, sand_side, 0.0, false, Color.WHITE, false)
	_add_finish(arena, data, Vector3(0, 0.4, -98.5), 11.0, UiTheme.AQUA, false)

	_add_lamps(arena, [Vector3(-5.3, 0, -27.0), Vector3(5.3, 0, -50.6), Vector3(-5.2, 0.4, -95.5), Vector3(5.2, 0.4, -95.5)])
	_add_clouds(arena, [Vector3(-14, -4, -18), Vector3(14, -4, -44), Vector3(-14, -3, -72), Vector3(14, -4, -96)])
	_path(data, 98.5,
		[Vector3(0, 0, -4), Vector3(0, 0, -25), Vector3(0, 0, -28), Vector3(0, 0, -50), Vector3(0, 0, -53), Vector3(0, 3.5, -75.5), Vector3(0, 0.5, -95), Vector3(0, 0.4, -98.5)],
		[1.0, 1.15, 1.0, 1.0, 1.0, 1.0, 0.8, 0.9])


# ---------------------------------------------------------------------------
# 3. Mushroom Forest — "Toadstool Bounce-Off" (Obstacle Run)
# ---------------------------------------------------------------------------
static func _build_mushroom_forest(arena: Node3D, data: Dictionary) -> void:
	var moss := Color(0.34, 0.66, 0.50)
	var bark := Color(0.52, 0.38, 0.46)
	var glow := Color(0.28, 0.92, 0.82)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 11.0), moss, bark, 0.0, true, UiTheme.LAVENDER.lightened(0.3))
	_add_start_gate(arena, "mushroom_forest", -1.4, 12.0)

	# Zone 1: Spore-Cap Canyon bounce caps over sticky purple-moss wading water.
	_add_deck(arena, Vector3(0, -1.6, -13.0), Vector3(12.6, 0.8, 22.0), moss.darkened(0.22), bark, 0.0, false, Color.WHITE, false)
	_add_wading(arena, Vector3(0, -1.6, -13.0), Vector3(12.6, 1.6, 22.0), Color(0.46, 0.24, 0.62), Color(0.76, 0.44, 0.92), 0.56)
	_add_deck(arena, Vector3(0, -0.5, -22.1), Vector3(12.6, 1.0, 2.6), moss.darkened(0.08), bark, 0.0, false, Color.WHITE, false)
	for row_i in 3:
		var z := -6.5 - float(row_i) * 5.9
		for sx: float in [-4.2, 0.0, 4.2]:
			_add_bounce(arena, Vector3(sx, -0.5 + float(row_i) * 0.35, z), 2.0, 4.0, 6.6,
				Color(0.92, 0.32, 0.44) if (row_i % 2 == 0) else UiTheme.LAVENDER, Color(0.98, 0.94, 0.88))
	_add_deck(arena, Vector3(0, 0.6, -26.2), Vector3(12.0, 1.0, 6.4), moss, bark, 0.0, false, Color.WHITE, false)
	_add_checkpoint(arena, data, Vector3(0, 0.6, -26.2), 11.4, UiTheme.LAVENDER, glow)

	# Zone 2: Glow-Tip-Toe Bog. A wrong tile drops her in the goo: straight back
	# to the checkpoint (the tiles she already found stay lit).
	var bog := RaceObstacles.RaceZone.new()
	bog.kind = RaceObstacles.RaceZone.Kind.BOG
	bog.position = Vector3(0, -2.2, -37.0)
	bog.zone_size = Vector3(17.0, 2.0, 15.4)
	bog.color_a = Color(0.42, 0.26, 0.66)
	bog.color_b = Color(0.66, 0.46, 0.92)
	arena.add_child(bog)
	(data["bogs"] as Array).append(bog)
	var tip := RaceObstacles.RaceTileGrid.new()
	tip.mode = RaceObstacles.RaceTileGrid.Mode.TIP_TOE
	tip.cols = 5
	tip.rows = 6
	tip.tile_size = 2.1
	tip.position = Vector3(0, 0.6, -31.0)
	arena.add_child(tip)
	data["tip_grid"] = tip
	_add_deck(arena, Vector3(0, 0.6, -47.0), Vector3(12.0, 1.0, 6.0), moss, bark, 0.0, false, Color.WHITE, false)
	_add_checkpoint(arena, data, Vector3(0, 0.6, -46.6), 11.4, UiTheme.LAVENDER, glow)

	# Zone 3: Narrow Lantern Vine Bridge (swinging mushroom-lantern pendulums cover full width).
	_add_deck(arena, Vector3(0, 0.6, -61.5), Vector3(7.8, 1.0, 23.0), bark.lightened(0.22), bark)
	for k in 3:
		_add_pendulum(arena, Vector3(0, 0.6, -54.0 - float(k) * 6.2), 4.2, float(k) * 1.4, Color(0.32, 0.94, 0.84), UiTheme.LAVENDER)
	_add_checkpoint(arena, data, Vector3(0, 0.6, -71.3), 8.5, UiTheme.LAVENDER, glow)

	# Zone 4: Diamond-split Mega-Cap Climb -> wide summit cap -> Fairy-Ring Finish!
	_add_bounce(arena, Vector3(0.0, 0.7, -76.0), 2.6, 4.2, 6.2, UiTheme.LAVENDER, Color.WHITE)
	_add_bounce(arena, Vector3(-2.35, 2.2, -81.8), 2.2, 4.4, 6.4, Color(0.92, 0.34, 0.56), Color.WHITE)
	_add_bounce(arena, Vector3(2.35, 2.2, -81.8), 2.2, 4.4, 6.4, UiTheme.LAVENDER, Color.WHITE)
	_add_bounce(arena, Vector3(0.0, 3.7, -87.4), 2.9, 4.4, 6.2, UiTheme.LAVENDER, Color.WHITE)
	_add_deck(arena, Vector3(0, 5.2, -95.0), Vector3(12.0, 1.2, 13.0), moss.lightened(0.1), bark, 0.0, false, Color.WHITE, false)
	_add_finish(arena, data, Vector3(0, 5.2, -94.5), 11.0, UiTheme.LAVENDER, false)

	_add_lamps(arena, [Vector3(-5.2, 0.6, -24.0), Vector3(5.2, 0.6, -49.0), Vector3(-5.2, 5.2, -90), Vector3(5.2, 5.2, -90)])
	_add_clouds(arena, [Vector3(-14, -5, -18), Vector3(14, -5, -46), Vector3(-14, -3, -72), Vector3(14, -1, -93)])
	_path(data, 94.5,
		[Vector3(0, 0, -3), Vector3(0, -0.8, -18), Vector3(0, 0.6, -25), Vector3(0, 0.6, -29), Vector3(0, 0.6, -44), Vector3(0, 0.6, -50), Vector3(0, 0.6, -71), Vector3(0, 0.7, -76.0), Vector3(-2.35, 2.2, -81.8), Vector3(0, 3.7, -87.4), Vector3(0, 5.2, -94.5)],
		[1.0, 1.15, 1.0, 0.8, 0.2, 0.8, 0.6, 0.25, 0.45, 0.25, 0.8])


# ---------------------------------------------------------------------------
# 4. Candy Clouds — "Sugar Rush Speedway" (Obstacle Run)
# ---------------------------------------------------------------------------
static func _build_candy_clouds(arena: Node3D, data: Dictionary) -> void:
	var frost := Color(1.0, 0.72, 0.86)
	var mint := Color(0.70, 0.95, 0.86)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 11.0), frost, mint, 0.0, true, Color.WHITE)
	_add_start_gate(arena, "candy_clouds", -1.4, 12.0)

	# Zone 1: Wafer Gate Crash (3 rows of sliding chocolate-wafer walls).
	_add_deck(arena, Vector3(0, 0, -14.2), Vector3(11.6, 1.0, 21.6), frost, mint)
	for k in 3:
		var gw := RaceObstacles.RaceGateWall.new()
		gw.position = Vector3(0, 0, -7.5 - float(k) * 6.2)
		gw.count = 3
		gw.total_width = 10.6
		gw.period = 3.6 + float(k) * 0.4
		arena.add_child(gw)
	_add_checkpoint(arena, data, Vector3(0, 0, -24.5), 11.4, UiTheme.CORAL, UiTheme.GOLD)

	# Zone 2: Gumdrop Pinball Plinko down a jelly slope (full-width staggered boost pegs).
	var jelly := Vector3(0, -1.2, -37.5)
	_add_deck(arena, jelly, Vector3(12.4, 1.0, 24.0), mint, frost, -0.10, true, Color.WHITE)
	var gcols := [UiTheme.CORAL, UiTheme.AQUA, UiTheme.GOLD, UiTheme.LAVENDER]
	for r_i in 4:
		var z := -30.0 - float(r_i) * 4.8
		var xs: Array = [-4.4, -2.2, 0.0, 2.2, 4.4] if r_i % 2 == 0 else [-3.3, -1.1, 1.1, 3.3]
		for x_i in xs.size():
			_add_post(arena, Vector3(float(xs[x_i]), _ramp_y(jelly, -0.10, z) - 0.05, z), 0.68, gcols[(r_i + x_i) % gcols.size()], Color.WHITE, true)
	_add_checkpoint(arena, data, Vector3(0, -2.4, -50.7), 11.8, UiTheme.CORAL, UiTheme.GOLD)

	# Zone 3: Counter-Rotating Frosted Donut Wheels with peppermint candy-cane jump hurdles.
	for k in 3:
		var z := -57.0 - float(k) * 8.2
		_add_spinner(arena, Vector3(0, -2.4, z), 4.1, ClimbPlatform.Look.CANDY, k)
		var sw := RaceObstacles.RaceBumper.new()
		sw.mode = RaceObstacles.RaceBumper.Mode.SWEEPER
		sw.position = Vector3(0, -2.38, z)
		sw.dual_arms = true
		sw.arm_length = 3.9
		sw.bar_height = 0.42
		sw.spin_speed = 0.9 if k % 2 == 0 else -0.9
		sw.primary_color = Color(0.96, 0.20, 0.28)
		sw.secondary_color = Color.WHITE
		arena.add_child(sw)
	_add_checkpoint(arena, data, Vector3(0, -2.4, -78.9), 11.4, UiTheme.CORAL, UiTheme.GOLD)

	# Zone 4: Full-width Rainbow Sprinkle Boosts + 4 Bouncing Marshmallow Rollers -> Cake Finish!
	_add_deck(arena, Vector3(0, -2.4, -91.0), Vector3(11.4, 1.0, 22.0), frost, mint)
	for k in 3:
		_add_boost(arena, Vector3(0.0, -2.4, -84.0 - float(k) * 5.0), Vector2(10.4, 3.2), 3.6, gcols[k], Color.WHITE)
	_add_rollers(arena, "marshmallow", 4, [-3.8, -1.2, 1.2, 3.8], Vector3(0, -2.35, -95.0), Vector3(0, -2.35, -81.0), 7.2, 0.85)
	_add_finish(arena, data, Vector3(0, -2.4, -97.0), 11.0, Color(0.98, 0.46, 0.72), false)

	_add_lamps(arena, [Vector3(-5.2, 0, -22.6), Vector3(5.2, 0, -5.0), Vector3(-5.2, -2.4, -100), Vector3(5.2, -2.4, -100)])
	_add_clouds(arena, [Vector3(-14, -4, -18), Vector3(14, -6, -48), Vector3(-14, -6, -76), Vector3(14, -6, -96)])
	_path(data, 97.0,
		[Vector3(0, 0, -24), Vector3(0, 0, -26), Vector3(0, -2.4, -49.5), Vector3(0, -2.4, -52.5), Vector3(0, -2.4, -77.5), Vector3(0, -2.4, -80), Vector3(0, -2.4, -97)],
		[1.0, 1.0, 1.0, 0.3, 0.3, 1.0, 1.0])


# ---------------------------------------------------------------------------
# 5. Snowy Peaks — "Avalanche Ski Fall" (Points Race — First to 15 pts!)
# ---------------------------------------------------------------------------
static func _build_snowy_peaks(arena: Node3D, data: Dictionary) -> void:
	var snow := Color(0.95, 0.98, 1.0)
	var ice := Color(0.60, 0.86, 1.0)
	var wood := Color(0.94, 0.46, 0.44)
	_add_start_grid(data, 0.25, 2.5)
	data["top_spawn"] = Vector3(0, 0.35, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(13.0, 1.0, 10.0), snow, ice, 0.0, true, wood, false)
	_add_start_gate(arena, "snowy_peaks", -1.4, 13.0)

	# Tiers 1 and 2: downhill ice slopes with rings, the second with snowballs.
	var slopes: Array[Vector3] = [Vector3(0, -3.5, -15.5), Vector3(0, -10.5, -41.5)]
	for i in 2:
		_add_deck(arena, slopes[i], Vector3(13.0, 1.0, 26.0), ice.lightened(0.06 * i), snow, -0.26, true, wood)
		var iz := RaceObstacles.RaceZone.new()
		iz.kind = RaceObstacles.RaceZone.Kind.SLIPPERY_ICE
		iz.position = slopes[i]
		iz.rotation.x = -0.26
		iz.zone_size = Vector3(11.0, 1.5, 24.0)
		iz.boost_dir = Vector3(0, 0, -1)
		iz.boost_power = 4.2 + 0.6 * i
		arena.add_child(iz)
	for r in [[-3.2, -11.0, 1, 2.3], [3.2, -11.0, 1, 2.3]]:
		_add_ring(arena, data, Vector3(r[0], _ramp_y(slopes[0], -0.26, r[1]) + 1.15, r[1]), r[2], r[3])
	var rg_t1_mid := _add_ring(arena, data, Vector3(0.0, _ramp_y(slopes[0], -0.26, -21.0) + 1.15, -21.0), 2, 1.9)
	rg_t1_mid.sway_amp = 2.0
	rg_t1_mid.sway_speed = 1.3
	rg_t1_mid.sway_phase = 1.2
	_add_rollers(arena, "snowball", 3, [-3.2, 0.0, 3.2], Vector3(0, _ramp_y(slopes[1], -0.26, -30.0), -30.0), Vector3(0, _ramp_y(slopes[1], -0.26, -53.0), -53.0), 9.2, 0.72)
	var rg_t2_l := _add_ring(arena, data, Vector3(-3.4, _ramp_y(slopes[1], -0.26, -38.0) + 1.15, -38.0), 2, 1.9)
	rg_t2_l.sway_amp = 1.6
	rg_t2_l.sway_speed = 1.1
	rg_t2_l.sway_phase = 0.4
	var rg_t2_r := _add_ring(arena, data, Vector3(3.4, _ramp_y(slopes[1], -0.26, -38.0) + 1.15, -38.0), 2, 1.9)
	rg_t2_r.sway_amp = 1.8
	rg_t2_r.sway_speed = 1.4
	rg_t2_r.sway_phase = 3.5
	_add_ring(arena, data, Vector3(0.0, _ramp_y(slopes[1], -0.26, -48.0) + 1.15, -48.0), 1, 2.4)

	# Tier 3: Giant Ski Jump -> spinning BullseyeWheel hangs right on the jump's arc!
	var jump := Vector3(0, -15.5, -60.0)
	_add_deck(arena, jump, Vector3(12.0, 1.0, 13.0), snow, ice, -0.10, true, wood, false)
	_add_bounce(arena, Vector3(0, _ramp_y(jump, -0.10, -64.0) + 0.05, -64.0), 3.4, 5.4, 8.4, UiTheme.AQUA, Color.WHITE, -0.10)
	var wheel := RaceObstacles.BullseyeWheel.new()
	wheel.name = "BullseyeWheel"
	wheel.position = Vector3(0, -11.8, -70.2)
	wheel.spin_speed = 0.55
	arena.add_child(wheel)
	_add_ring(wheel, data, Vector3.ZERO, 5, 1.85)
	for k in 4:
		var a := TAU * float(k) / 4.0
		_add_ring(wheel, data, Vector3(cos(a) * 3.7, sin(a) * 3.7, 0.0), 2, 1.55)
	for k in 2:
		var a := PI * 0.25 + PI * float(k)
		_add_ring(wheel, data, Vector3(cos(a) * 5.4, sin(a) * 5.4, 0.0), 1, 1.45)

	# Bottom Catch Deck + inward guide rails + Snow-Swirl Teleporter right back to the top!
	_add_deck(arena, Vector3(0, -19.5, -79.0), Vector3(19.0, 1.2, 20.0), snow, ice, 0.0, true, wood, false)
	for sx: float in [-1.0, 1.0]:
		var rail := Node3D.new()
		rail.position = Vector3(sx * 7.1, -19.0, -83.5)
		rail.rotation.y = sx * 0.60
		arena.add_child(rail)
		var rmk := MeshKit.new()
		rmk.jitter = 0.0
		rmk.box(Transform3D.IDENTITY, Vector3(0.7, 1.2, 6.2), wood, Color.WHITE)
		rmk.make_instance(rail, "GuideRail")
		var rbody := StaticBody3D.new()
		rbody.collision_layer = Layers.WORLD
		rbody.collision_mask = 0
		var rcs := CollisionShape3D.new()
		var rb := BoxShape3D.new()
		rb.size = Vector3(0.7, 1.2, 6.2)
		rcs.shape = rb
		rbody.add_child(rcs)
		rail.add_child(rbody)
	var tp := RaceObstacles.RaceZone.new()
	tp.kind = RaceObstacles.RaceZone.Kind.TELEPORTER
	tp.position = Vector3(0, -19.45, -81.0)
	tp.dest_local = Vector3(0, 0.4, 3.0)
	arena.add_child(tp)

	_add_lamps(arena, [Vector3(-5.2, 0, 5), Vector3(5.2, 0, 5), Vector3(-7.5, -19.5, -72), Vector3(7.5, -19.5, -72)])
	_add_clouds(arena, [Vector3(-16, -8, -16), Vector3(16, -15, -44), Vector3(-17, -24, -78), Vector3(17, -24, -78)])
	data["fall_y"] = -26.0
	_path(data, 82.0,
		[Vector3(0, 0, -3), Vector3(0, -6.8, -28), Vector3(0, -13.8, -54), Vector3(0, -16.0, -64), Vector3(0, -19.5, -78)],
		[1.0, 1.0, 1.0, 0.5, 0.6])


static func _add_ring(parent: Node3D, data: Dictionary, pos: Vector3, pts: int, r: float) -> RaceObstacles.RaceZone:
	var rg := RaceObstacles.RaceZone.new()
	rg.kind = RaceObstacles.RaceZone.Kind.SCORE_RING
	rg.position = pos
	rg.points = pts
	rg.ring_radius = r
	rg.ring_tier = "Gold" if pts >= 5 else ("Silver" if pts >= 2 else "Bronze")
	rg.ring_color = RaceUiArt.GOLD_MID if pts >= 5 else (RaceUiArt.SILVER_LIGHT if pts >= 2 else RaceUiArt.BRONZE_MID)
	parent.add_child(rg)
	(data["rings"] as Array).append(rg)
	return rg


# ---------------------------------------------------------------------------
# 6. Wizard's Tower — "Arcane Hex-A-Gone" (5-Layer Survival!)
# ---------------------------------------------------------------------------
static func _build_wizards_tower(arena: Node3D, data: Dictionary) -> void:
	var grid := RaceObstacles.RaceTileGrid.new()
	grid.mode = RaceObstacles.RaceTileGrid.Mode.HEX_A_GONE
	grid.layer_count = 5
	grid.layer_spacing = 4.8
	grid.hex_radius = 1.18
	grid.hex_rings = 4
	grid.layer_rings.assign([6, 6, 5, 5, 4])
	grid.position = Vector3.ZERO
	arena.add_child(grid)
	data["hex_grid"] = grid

	# 8 starting spots in a wider circle (r=7.4) on Layer 1, snapped directly to
	# the nearest axial hex tile center so every spawn has solid ground below it.
	var dx := grid.hex_radius * 1.76
	var dz := grid.hex_radius * 1.52
	var l1_rings := 6
	var hex_centers: Array[Vector2] = []
	for q in range(-l1_rings, l1_rings + 1):
		var r1 := maxi(-l1_rings, -q - l1_rings)
		var r2 := mini(l1_rings, -q + l1_rings)
		for rr in range(r1, r2 + 1):
			hex_centers.append(Vector2(dx * (float(q) + float(rr) * 0.5), dz * float(rr)))
	var pts: Array[Vector3] = []
	for i in 8:
		var a := TAU * float(i) / 8.0 + PI * 0.5
		var target := Vector2(cos(a) * 7.4, sin(a) * 7.4)
		var best := hex_centers[0]
		var best_d := target.distance_squared_to(best)
		for hc in hex_centers:
			var d := target.distance_squared_to(hc)
			if d < best_d:
				best_d = d
				best = hc
		pts.append(Vector3(best.x, 0.25, best.y))
	data["start_positions"] = pts

	# Perimeter floating arcane lantern pillars so all 5 layers read cleanly!
	for k in 6:
		var mk := MeshKit.new()
		mk.jitter = 0.0
		var a := TAU * (float(k) + 0.5) / 6.0
		var px := cos(a) * 17.5
		var pz := sin(a) * 17.5
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(px, -21.0, pz)), 0.50, 0.42, 23.6, 12, Color(0.40, 0.32, 0.72))
		for j in 5:
			var ly := -4.8 * float(j)
			var lc: Color = RaceObstacles.RaceTileGrid.HEX_LAYER_COLORS[j]
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(px, ly - 0.35, pz)), 0.66, 0.66, 0.7, 12, lc)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(px, 3.1, pz)), 0.70, UiTheme.GOLD, 10, 16)
		mk.make_instance(arena, "ArcanePillar%d" % k)
	# Swirling starry magic mist far below Layer 5.
	var mist := MeshKit.new()
	mist.jitter = 0.0
	mist.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -27.0, 0)), 21.0, 20.0, 0.6, 36, Color(0.24, 0.16, 0.48), true, 1, Color(0.46, 0.34, 0.82))
	mist.make_instance(arena, "ArcaneMist").set_meta("ground", true)

	_add_clouds(arena, [Vector3(-22, -14, -12), Vector3(22, -16, 12), Vector3(0, -30, 0)])
	data["fall_y"] = -24.0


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
	sw.arm_length = 8.8
	sw.bar_height = 0.42
	sw.upper_bar_height = 1.62
	sw.has_upper_bar = true
	sw.spin_speed = 1.28
	sw.upper_spin_speed = -0.68
	sw.primary_color = Color(1.0, 0.38, 0.72)
	sw.secondary_color = Color(1.0, 0.82, 0.28)
	arena.add_child(sw)
	data["showdown_sweeper"] = sw

	# Her spot is nearest the camera. Both bars start just past her, so she gets
	# almost a whole turn to find her feet.
	var pts: Array[Vector3] = []
	for i in 8:
		# The middle of a petal, not the seam between two.
		var a := TAU * float(i) / 8.0 + PI * 0.5 + PI / 8.0
		pts.append(Vector3(cos(a) * 5.8, 0.22, sin(a) * 5.8))
	data["start_positions"] = pts
	sw.set_angles(PI * 0.5 + PI / 4.0 + 0.02, PI * 0.5)

	_add_lamps(arena, [Vector3(-11.5, -1.5, 0), Vector3(11.5, -1.5, 0), Vector3(0, -1.5, -11.5)])
	_add_clouds(arena, [Vector3(-14, -6, -10), Vector3(14, -6, 10), Vector3(-13, -6, 11), Vector3(13, -6, -11)])
	data["fall_y"] = -6.0


# ---------------------------------------------------------------------------
# 8. Jungle Forest — "Temple Vine Scramble" (Obstacle Run + Split Path + Zipline)
# ---------------------------------------------------------------------------
static func _build_jungle_forest(arena: Node3D, data: Dictionary) -> void:
	var stone := Color(0.78, 0.72, 0.56)
	var moss := Color(0.34, 0.70, 0.36)
	var wood := Color(0.62, 0.44, 0.28)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.0, 1.0, 11.0), moss, stone, 0.0, true, Color(0.96, 0.78, 0.36))
	_add_start_gate(arena, "jungle_forest", -1.4, 12.0)

	# Zone 1: Bamboo Log Rollers over a turquoise wading splash pool (two logs abreast).
	_add_deck(arena, Vector3(0, -1.6, -13.2), Vector3(12.6, 0.8, 21.6), Color(0.26, 0.78, 0.80), stone, 0.0, false, Color.WHITE, false)
	_add_wading(arena, Vector3(0, -1.6, -13.2), Vector3(12.6, 1.6, 21.6), Color(0.18, 0.72, 0.86), Color(0.62, 0.96, 1.0), 0.56)
	for k in 3:
		for side: float in [-1.0, 1.0]:
			var log_r := RaceObstacles.RaceTilter.new()
			log_r.mode = RaceObstacles.RaceTilter.Mode.LOG_ROLLER
			log_r.position = Vector3(side * 2.7, -0.75, -6.5 - float(k) * 6.1)
			log_r.length = 5.8
			log_r.radius = 1.2
			log_r.spin_speed = (1.1 if k % 2 == 0 else -1.1) * side
			arena.add_child(log_r)
	# A mossy step out of the pool, right up against the checkpoint.
	_add_deck(arena, Vector3(0, -0.75, -22.9), Vector3(12.6, 1.2, 2.2), moss.darkened(0.08), stone, 0.0, false, Color.WHITE, false)
	_add_checkpoint(arena, data, Vector3(0, 0, -25.2), 11.6, UiTheme.MINT, UiTheme.GOLD)

	# Zone 2: Split Canopy (aligned flower bounce -> leaf bridge with a boost) vs
	# Lower Temple Ruins (Tiki pendulums).
	_add_deck(arena, Vector3(0, 0, -39.2), Vector3(12.0, 1.0, 25.6), stone, stone.darkened(0.2), 0.0, false)
	for k in 2:
		_add_pendulum(arena, Vector3(0, 0, -33.5 - float(k) * 9.5), 4.0, float(k) * 1.5, Color(0.86, 0.52, 0.24), UiTheme.GOLD)
	_add_bounce(arena, Vector3(5.6, 0.16, -28.4), 1.7, 4.9, 6.2, Color(1.0, 0.72, 0.22), Color(0.92, 0.32, 0.28))
	_add_deck(arena, Vector3(5.8, 3.2, -40.4), Vector3(3.6, 0.6, 21.0), moss.lightened(0.15), moss.darkened(0.1), 0.0, false, Color.WHITE, false)
	_add_boost(arena, Vector3(5.8, 3.2, -42.0), Vector2(2.2, 8.0), 4.0, UiTheme.MINT, UiTheme.GOLD)
	_add_checkpoint(arena, data, Vector3(0, 0, -53.1), 11.6, UiTheme.MINT, UiTheme.GOLD)

	# Zone 3: Temple Seesaws (2 rows of wide balanced stone seesaws bridging y=0 -> y=4.0).
	_add_deck(arena, Vector3(0, 0.0, -55.3), Vector3(11.6, 1.0, 1.6), stone, stone.darkened(0.22), 0.0, false, Color.WHITE, false)
	var ss_len := 9.5
	var ss_w := 4.6
	var tilt1 := asin(1.95 / ss_len)
	var hr1 := sqrt(ss_len * ss_len - 1.95 * 1.95)
	var z1 := -56.1 - hr1 * 0.5
	var y1 := 0.975 - 0.21 * cos(tilt1)
	for sx: float in [-2.45, 2.45]:
		var ss1 := _add_seesaw(arena, Vector3(sx, y1, z1), ss_w, ss_len, stone.lightened(0.06))
		ss1.rotation.x = tilt1
	var mid_slab_z := -67.05
	_add_deck(arena, Vector3(0, 1.95, mid_slab_z), Vector3(11.6, 1.0, 3.3), stone.lightened(0.04), stone.darkened(0.2), 0.0, false, Color.WHITE, false)
	for sx: float in [-5.2, 5.2]:
		_add_cover(arena, Vector3(sx, 1.95, mid_slab_z), 0.58, 1.6, stone.darkened(0.08), moss)
	var tilt2 := asin(2.05 / ss_len)
	var hr2 := sqrt(ss_len * ss_len - 2.05 * 2.05)
	var z2 := -68.70 - hr2 * 0.5
	var y2 := 1.95 + 1.025 - 0.21 * cos(tilt2)
	for sx: float in [-2.45, 2.45]:
		var ss2 := _add_seesaw(arena, Vector3(sx, y2, z2), ss_w, ss_len, stone.lightened(0.06))
		ss2.rotation.x = tilt2

	# Zone 4: Auto-grab fast Vine Zip-Finish or the bamboo sprint down the left -> Golden Idol Finish!
	_add_deck(arena, Vector3(0, 4.0, -82.0), Vector3(11.0, 1.0, 8.0), moss, stone, 0.0, false, Color.WHITE, false)
	_add_checkpoint(arena, data, Vector3(0, 4.0, -80.0), 11.0, UiTheme.MINT, UiTheme.GOLD)
	var sprint := _slope(Vector2(-86.0, 3.98), Vector2(-97.9, 1.04))
	_add_deck(arena, sprint[0] + Vector3(-2.6, 0, 0), Vector3(5.2, 0.8, sprint[2]), Color(0.62, 0.84, 0.38), wood, sprint[1])
	var zip := Slide.new()
	zip.tower = false
	zip.zipline = true
	zip.auto_grab = true
	zip.grab_radius = 1.6
	zip.gravity = 32.0
	zip.launch_boost = 3.2
	zip.points = PackedVector3Array([Vector3(2.8, 6.0, -84.0), Vector3(2.8, 4.2, -91.0), Vector3(2.8, 2.8, -97.5)])
	zip.tower_color = wood
	zip.roof_color = Color(1.0, 0.78, 0.24)
	arena.add_child(zip)
	_add_deck(arena, Vector3(0, 1.0, -102.0), Vector3(12.0, 1.2, 12.0), stone.lightened(0.1), moss, 0.0, false, Color.WHITE, false)
	_add_finish(arena, data, Vector3(0, 1.0, -100.5), 11.0, UiTheme.GOLD, false)

	_add_lamps(arena, [Vector3(-5.2, 0, -27.4), Vector3(5.2, 0, -51.6), Vector3(-5.2, 1.0, -97.2), Vector3(5.2, 1.0, -97.2)])
	_add_clouds(arena, [Vector3(-15, -5, -20), Vector3(16, -5, -52), Vector3(-15, -3, -78), Vector3(15, -4, -100)])
	_path(data, 100.5,
		[Vector3(0, 0, -3), Vector3(0, 0, -24), Vector3(0, 0, -27), Vector3(0, 0, -51), Vector3(0, 0, -55.3), Vector3(0, 1.95, mid_slab_z), Vector3(0, 4.0, -78.0), Vector3(-2.6, 4.0, -85), Vector3(-2.6, 1.0, -98), Vector3(0, 1.0, -100.5)],
		[1.0, 0.75, 1.0, 0.8, 0.75, 0.75, 0.75, 0.4, 0.4, 0.8])


# ---------------------------------------------------------------------------
# 9. Sky Castle (Finale) — "Crown of the Clouds" (All-Star Fall Mountain!)
# ---------------------------------------------------------------------------
static func _build_sky_castle(arena: Node3D, data: Dictionary) -> void:
	var marble := Color(0.98, 0.96, 0.92)
	var gold := Color(1.0, 0.82, 0.28)
	var sky_side := Color(0.62, 0.78, 1.0)
	_add_start_grid(data, 0.22, 3.0)
	_add_deck(arena, Vector3(0, 0, 2.0), Vector3(12.4, 1.0, 11.0), marble, sky_side, 0.0, true, gold)
	_add_start_gate(arena, "sky_castle", -1.4, 12.4)

	# Zone 1: Rainbow Gate & Alternating Windway (golden Gate-Crash + rhythmic crosswinds).
	_add_deck(arena, Vector3(0, 0, -14.0), Vector3(12.0, 1.0, 21.0), marble, sky_side)
	for k in 2:
		var gw := RaceObstacles.RaceGateWall.new()
		gw.position = Vector3(0, 0, -8.5 - float(k) * 9.0)
		gw.count = 3
		gw.total_width = 10.8
		gw.wall_color = gold
		gw.trim_color = Color.WHITE
		arena.add_child(gw)
	for f_i in 2:
		var wf := RaceObstacles.RaceZone.new()
		wf.kind = RaceObstacles.RaceZone.Kind.WIND_FAN
		wf.position = Vector3(0, 0, -11.5 - float(f_i) * 9.0)
		wf.zone_size = Vector3(11.0, 3.0, 6.0)
		wf.boost_dir = Vector3(1.0 if f_i == 0 else -1.0, 0, 0)
		wf.boost_power = 2.6
		wf.gust_period = 4.2
		wf.gust_phase = 0.0 if f_i == 0 else PI
		arena.add_child(wf)
	_add_checkpoint(arena, data, Vector3(0, 0, -25.9), 11.8, gold, UiTheme.AQUA)

	# Zone 2: Cloud Seesaws + Rising Cloud Bounce Pads (y=0.0 -> y=1.94).
	_add_bounce(arena, Vector3(0.0, 0.0, -29.8), 2.3, 4.2, 5.6, gold, Color.WHITE)
	_add_seesaw(arena, Vector3(0.0, 0.85 - 0.21, -35.8), 5.4, 6.6, marble)
	_add_bounce(arena, Vector3(0.0, 0.85, -41.8), 2.4, 4.2, 5.6, UiTheme.AQUA, Color.WHITE)
	_add_seesaw(arena, Vector3(0.0, 1.85 - 0.21, -48.4), 5.8, 7.6, marble)
	_add_checkpoint(arena, data, Vector3(0, 1.94, -54.0), 11.8, gold, UiTheme.AQUA)

	# Zone 3: Tapered Grand Star-Staircase Ascent (11.4 -> 8.8) + 5 rolling golden stars!
	var stairs_lo := _slope(Vector2(-55.5, 1.96), Vector2(-68.16, 4.15))
	var stairs_hi := _slope(Vector2(-68.16, 4.15), Vector2(-80.82, 6.34))
	var lo_pos: Vector3 = stairs_lo[0]
	var hi_pos: Vector3 = stairs_hi[0]
	var tilt: float = stairs_lo[1]
	_add_deck(arena, lo_pos, Vector3(11.4, 1.0, stairs_lo[2]), marble, sky_side, tilt)
	_add_deck(arena, hi_pos, Vector3(8.8, 1.0, stairs_hi[2]), marble, sky_side, stairs_hi[1])
	_add_rollers(arena, "gold_star", 5, [-3.6, -1.2, 1.2, 3.6], Vector3(0, _ramp_y(lo_pos, tilt, -79.5), -79.5), Vector3(0, _ramp_y(lo_pos, tilt, -56.5), -56.5), 8.6, 0.88)
	_add_boost(arena, Vector3(-1.4, _ramp_y(lo_pos, tilt, -62.5), -62.5), Vector2(2.1, 6.0), 3.4, UiTheme.AQUA, gold, tilt)
	_add_boost(arena, Vector3(1.4, _ramp_y(hi_pos, stairs_hi[1], -73.0), -73.0), Vector2(2.1, 6.0), 3.4, UiTheme.AQUA, gold, stairs_hi[1])

	# Zone 4: Grab the Crown Finale (royal bounce pad + low golden jump step -> Floating Crown!).
	_add_deck(arena, Vector3(0, 6.4, -85.5), Vector3(11.4, 1.0, 10.0), marble, sky_side, 0.0, false, Color.WHITE, false)
	_add_checkpoint(arena, data, Vector3(0, 6.4, -82.6), 11.2, gold, UiTheme.AQUA)
	_add_bounce(arena, Vector3(0, 6.4, -87.6), 2.8, 4.6, 5.6, gold, Color.WHITE)
	_add_deck(arena, Vector3(0, 8.2, -98.5), Vector3(12.4, 1.2, 12.0), marble, sky_side, 0.0, false, Color.WHITE, false)
	_add_deck(arena, Vector3(0, 8.9, -95.8), Vector3(5.6, 0.7, 2.2), gold, Color.WHITE, 0.0, false, Color.WHITE, false)
	_add_finish(arena, data, Vector3(0, 8.2, -98.5), 11.4, gold, true)

	_add_lamps(arena, [Vector3(-5.3, 0, -5.0), Vector3(5.3, 0, -23.0), Vector3(-5.5, 8.2, -94), Vector3(5.5, 8.2, -94)])
	_add_clouds(arena, [Vector3(-15, -4, -18), Vector3(15, -3, -46), Vector3(-15, 0, -74), Vector3(15, 3, -98)])
	_path(data, 98.5,
		[Vector3(0, 0, -25.9), Vector3(0, 0, -29.5), Vector3(0, 0.85, -36.0), Vector3(0, 1.85, -48.0), Vector3(0, 1.94, -54.0), Vector3(0, 4.15, -68.16), Vector3(0, 6.34, -80.8), Vector3(0, 6.4, -87.6), Vector3(0, 8.2, -98.5)],
		[1.0, 0.35, 0.45, 0.45, 0.8, 0.8, 0.6, 0.3, 0.3])


# ---------------------------------------------------------------------------
# Festive 3-Step Royal Podium Stage (shared across all 9 arenas!)
# ---------------------------------------------------------------------------

## Where 1st, 2nd and 3rd stand (podium space, on top of the steps).
const PODIUM_STEPS: Array[Vector3] = [Vector3(0.0, 1.80, -0.3), Vector3(-2.7, 1.20, -0.3), Vector3(2.7, 0.80, -0.3)]


static func _build_podium(arena: Node3D, course: Dictionary, origin: Vector3) -> void:
	var pod := Node3D.new()
	pod.name = "RoyalPodium"
	pod.position = origin
	arena.add_child(pod)

	var accent: Color = course.accent
	var secondary: Color = course.secondary
	var mk := MeshKit.new()
	mk.jitter = 0.0
	# Round stage: a red-carpet disc with a tasselled edge on a fluffy cloud.
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -1.0, 0)), 8.5, 8.8, 0.9, 48, accent.darkened(0.12), true, 1, accent)
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, -0.1, 0)), 8.8, 8.7, 0.1, 48, Color(1.0, 0.97, 0.92))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), 7.6, 7.6, 0.012, 48, accent.lerp(Color.WHITE, 0.62))
	mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(0, 0.012, 0)), 5.6, 5.6, 0.012, 48, Color(0.95, 0.36, 0.46))
	for k in 40:
		var a := TAU * float(k) / 40.0
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 8.75, -0.06, sin(a) * 8.75)), 0.24, secondary if k % 2 == 0 else Color.WHITE, 6, 10)
	# Pedestals: round drums with a glossy trim.
	# A warmer gold than the menus': the blue sky would turn that one green.
	var metals := [Color(1.0, 0.66, 0.14), RaceUiArt.SILVER_MID, RaceUiArt.BRONZE_MID]
	var lights := [Color(1.0, 0.82, 0.34), RaceUiArt.SILVER_LIGHT, RaceUiArt.BRONZE_LIGHT]
	for i in 3:
		var s := PODIUM_STEPS[i]
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(s.x, 0, s.z)), 1.36, 1.30, s.y - 0.14, 36, (metals[i] as Color).darkened(0.08), true, 1, metals[i])
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(s.x, s.y - 0.16, s.z)), 1.42, 1.42, 0.16, 36, lights[i])
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(s.x, 0, s.z)), 1.46, 1.46, 0.14 + 0.012 * i, 36, lights[i])
	# A big scallop shell of rays behind the winners.
	var rays := 15
	for k in rays:
		var a0 := PI * float(k) / rays
		var a1 := PI * float(k + 1) / rays
		var col: Color = accent.lerp(Color.WHITE, 0.15) if k % 2 == 0 else secondary.lerp(Color.WHITE, 0.25)
		var c0 := Vector3(0, 0.2, -3.6)
		var r := 6.4
		var p0 := c0 + Vector3(cos(a0) * r, sin(a0) * r, -0.5)
		var p1 := c0 + Vector3(cos(a1) * r, sin(a1) * r, -0.5)
		mk.tri(c0, p0, p1, col, Vector3.BACK)
		mk.tri(c0, p0, p1, col.darkened(0.3), Vector3.FORWARD)
		var am := (a0 + a1) * 0.5
		mk.sphere(Transform3D(Basis.IDENTITY, c0 + Vector3(cos(am) * r, sin(am) * r, -0.5)), 0.70, col.lightened(0.1), 8, 12, 0.0, 0.0, 1.0)
	for sx: float in [-1.0, 1.0]:
		for k in 6:
			mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(sx * 6.9, float(k) * 0.85, -2.0)), 0.30, 0.30, 0.85, 14, Color.WHITE if k % 2 == 0 else accent, false)
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(sx * 6.9, 5.4, -2.0)), 0.50, RaceUiArt.GOLD_MID, 10, 16)
	mk.make_instance(pod, "PodiumMesh")
	var cup := Text3D.trophy()
	cup.position = Vector3(0, 7.9, -4.0)
	cup.scale = Vector3.ONE * 1.5
	pod.add_child(cup)

	var ck := MeshKit.new()
	for k in 9:
		var a := TAU * float(k) / 9.0
		ck.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 7.0, -2.0, sin(a) * 7.0)), 2.8, Color.WHITE, 7, 12, 0.03, float(k) * 3.0, 0.6, secondary.lerp(Color.WHITE, 0.72))
	ck.make_instance(pod, "PodiumClouds").set_meta("keep_mat", true)

	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shapes := [[8.8, 1.0, Vector3(0, -0.5, 0)]]
	for s in PODIUM_STEPS:
		# The steps are solid too: the winner stands on hers, not inside it.
		shapes.append([1.38, s.y, Vector3(s.x, s.y * 0.5, s.z)])
	for sh in shapes:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = sh[0]
		cyl.height = sh[1]
		cs.shape = cyl
		cs.position = sh[2]
		body.add_child(cs)
	pod.add_child(body)

	for i in 3:
		var s := PODIUM_STEPS[i]
		var num := Text3D.make(str(i + 1), 0.62 if i > 0 else 0.86, Color.WHITE, (metals[i] as Color).darkened(0.5), 0.20, 0.0, 0.2)
		num.position = Vector3(s.x, s.y * 0.5 + 0.02, s.z + 1.40)
		pod.add_child(num)

	_add_lamps(pod, [Vector3(-6.4, 0, 2.8), Vector3(6.4, 0, 2.8)])
