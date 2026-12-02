class_name RaceDiorama
extends Node3D
## A toy-sized slice of each Paw Prix course, built from the very same obstacles,
## for the menus (see UiStage): a floating chunk of track with its sweepers,
## pendulums and rings gently moving, and the island's star rival trotting on it.
## Nothing here runs any game logic: the obstacles are switched off and posed.

var course_id := "home_meadow"
## The star rival costs a whole kitten to build, so thumbnails go without.
var with_kitten := false

var _movers: Array = []   # [Node3D, what, speed, phase]
var _kitten: Kitten
var _kit_path := Vector3.ZERO
var _t := 0.0


func _ready() -> void:
	var c := RaceDefs.get_course(course_id)
	var accent: Color = c.accent
	match course_id:
		"home_meadow":
			_meadow()
		"beach_bay":
			_beach()
		"mushroom_forest":
			_mushroom()
		"candy_clouds":
			_candy()
		"snowy_peaks":
			_snow()
		"wizards_tower":
			_wizard()
		"fairy_ballet":
			_ballet()
		"jungle_forest":
			_jungle()
		"sky_castle":
			_sky()
		_:
			_cup()
	if course_id != "whisker_cup":
		var mk := MeshKit.new()
		for k in 7:
			var a := TAU * float(k) / 7.0
			mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 3.3, -2.2 + 0.25 * float(k % 2), sin(a) * 3.0)), 1.55, Color.WHITE, 8, 14, 0.02, float(k), 0.66, accent.lerp(Color.WHITE, 0.72))
		var cl := mk.make_instance(self, "Cloud", false)
		cl.material_override = _cloud_mat()
		cl.set_meta("keep_mat", true)
	RaceCourses.toyify(self)
	for n in find_children("*", "", true, false):
		if n is RaceObstacles.RaceBumper or n is RaceObstacles.RaceZone or n is RaceObstacles.RaceTileGrid \
				or n is RaceObstacles.RaceGateWall or n is RaceObstacles.RaceTilter or n is RaceObstacles.RaceDoorRow or n is ClimbPlatform:
			(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if with_kitten and course_id != "whisker_cup":
		_add_kitten(c)
	pose(0.0)


static func _cloud_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(0.35, 0.38, 0.46)
	return m


func _add_kitten(c: Dictionary) -> void:
	var r := RaceDefs.get_rival(str((c.star_rivals as Array)[0]))
	_kitten = Kitten.new()
	var br := load("res://kittens/breeds/%s.tres" % str(r.breed)) as KittenBreed
	_kitten.breed = br if br else KittenBreed.random()
	_kitten.fur_quality = 1
	_kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 1.75
	_kitten.position = _kit_path
	add_child(_kitten)
	OutfitBuilder.dress(_kitten, r.get("outfit", {}) as Dictionary)


func _process(delta: float) -> void:
	_t += delta
	pose(_t)


## Moves everything to where it is `t` seconds in.
func pose(t: float) -> void:
	for m in _movers:
		var n := m[0] as Node3D
		match str(m[1]):
			"spin":
				n.rotation.y = t * float(m[2]) + float(m[3])
			"roll":
				n.rotation.z = t * float(m[2]) + float(m[3])
			"swing":
				n.rotation.z = sin(t * float(m[2]) + float(m[3])) * 0.75
			"bob":
				n.position.y = float(m[3]) + sin(t * float(m[2])) * 0.16
			"tumble":
				n.rotation.x = t * float(m[2])
				n.position.y = float(m[3]) + absf(sin(t * 2.4)) * 0.4
			"gate":
				n.position.y = lerpf(-2.2, 0.0, smoothstep(0.2, 0.8, 0.5 + 0.5 * sin(t * float(m[2]) + float(m[3]))))
	if _kitten:
		# She trots on the spot, with a hop now and then.
		var cyc := fmod(t, 3.2)
		var hop := sin(clampf((cyc - 2.3) / 0.7, 0.0, 1.0) * PI) * 1.1
		_kitten.position = _kit_path + Vector3(sin(t * 0.8) * 0.25, hop, 0)
		_kitten.rotation.y = PI * 0.12 + sin(t * 0.8) * 0.25
		_kitten.anim = Kitten.Anim.JUMP if hop > 0.05 else (Kitten.Anim.WAVE if cyc < 1.1 else Kitten.Anim.RUN)
		_kitten.gait_speed = 1.2


func _slab(sz: Vector3, top: Color, side: Color, pos := Vector3.ZERO) -> void:
	RaceCourses._add_deck(self, pos, sz, top, side, 0.0, false, Color.WHITE, false)


func _ball(kind: String, pos: Vector3, r: float) -> void:
	var rs := RaceObstacles.RaceRollerSpawner.new()
	rs.kind = kind
	rs.count = 1
	rs.ball_radius = r
	rs.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(rs)
	var n := rs._rollers[0].node as Node3D
	n.position = pos
	_movers.append([n, "tumble", 2.2, pos.y])


func _post(pos: Vector3, r: float, a: Color, b: Color) -> void:
	RaceCourses._add_post(self, pos, r, a, b)


func _meadow() -> void:
	_slab(Vector3(7.4, 1.2, 6.0), Color(0.46, 0.82, 0.40), Color(0.74, 0.54, 0.34))
	var row := RaceObstacles.RaceDoorRow.new()
	row.door_count = 3
	row.real_count = 1
	row.total_width = 6.2
	row.door_height = 2.3
	row.position = Vector3(0, 0, -1.9)
	add_child(row)
	_post(Vector3(-2.4, 0, 1.0), 0.62, UiTheme.CORAL, Color.WHITE)
	_ball("acorn", Vector3(2.3, 0.75, 0.9), 0.72)
	_kit_path = Vector3(0, 0, 1.2)


func _beach() -> void:
	_slab(Vector3(7.4, 1.2, 6.0), Color(1.0, 0.89, 0.62), Color(0.94, 0.70, 0.42))
	RaceCourses._add_bounce(self, Vector3(-2.0, 0, 1.3), 1.25, 4.0, 4.0, UiTheme.CORAL, Color.WHITE)
	RaceCourses._add_bounce(self, Vector3(2.2, 0, -1.7), 1.15, 4.0, 4.0, Color(1.0, 0.72, 0.26), Color.WHITE)
	var sw := RaceObstacles.RaceBumper.new()
	sw.mode = RaceObstacles.RaceBumper.Mode.SWEEPER
	sw.arm_length = 2.7
	sw.position = Vector3(-0.2, 0, -0.8)
	sw.primary_color = Color(1.0, 0.44, 0.56)
	sw.secondary_color = Color(1.0, 0.84, 0.28)
	add_child(sw)
	_movers.append([sw._lower_arm, "spin", -1.1, 0.4])
	_ball("beach_ball", Vector3(2.4, 0.95, 1.5), 0.72)
	_kit_path = Vector3(0.5, 0, 1.6)


func _mushroom() -> void:
	_slab(Vector3(7.4, 1.0, 6.0), Color(0.42, 0.26, 0.66), Color(0.52, 0.38, 0.46), Vector3(0, -0.5, 0))
	var grid := RaceObstacles.RaceTileGrid.new()
	grid.mode = RaceObstacles.RaceTileGrid.Mode.TIP_TOE
	grid.cols = 3
	grid.rows = 2
	grid.tile_size = 2.0
	grid.position = Vector3(0, 0.25, 1.2)
	add_child(grid)
	for i in [1, 4]:
		(grid.tiles[i].mesh as MeshInstance3D).material_override = grid._tile_mat("lit", Color(0.26, 0.96, 0.90), 1.0)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	for s in [[-2.7, -2.0, 2.4, 1.35, Color(0.92, 0.32, 0.44)], [2.7, -2.1, 1.7, 1.05, UiTheme.LAVENDER]]:
		var at := Vector3(s[0], -0.5, s[1])
		mk.cylinder(Transform3D(Basis.IDENTITY, at), 0.42, 0.30, s[2], 14, Color(1.0, 0.96, 0.88))
		mk.dome(Transform3D(Basis.IDENTITY, at + Vector3.UP * (s[2] - 0.1)), s[3], s[3] * 0.72, s[4], 8, 22, (s[4] as Color).darkened(0.12))
		for k in 5:
			var a := TAU * float(k) / 5.0
			mk.sphere(Transform3D(Basis.IDENTITY, at + Vector3(cos(a) * s[3] * 0.62, s[2] - 0.1 + s[3] * 0.50, sin(a) * s[3] * 0.62)), s[3] * 0.17, Color.WHITE, 6, 10)
	mk.make_instance(self, "Caps")
	_kit_path = Vector3(0, 0.27, 1.2)


func _candy() -> void:
	_slab(Vector3(7.4, 1.2, 6.0), Color(1.0, 0.72, 0.86), Color(0.70, 0.95, 0.86))
	var gw := RaceObstacles.RaceGateWall.new()
	gw.count = 3
	gw.total_width = 6.6
	gw.wall_height = 2.1
	gw.position = Vector3(0, 0, -1.9)
	add_child(gw)
	for i in gw._walls.size():
		_movers.append([gw._walls[i].body, "gate", 1.5, TAU * float(i) / 3.0])
	_post(Vector3(-2.4, 0, 1.2), 0.66, UiTheme.AQUA, Color.WHITE)
	_post(Vector3(2.4, 0, 0.6), 0.66, UiTheme.GOLD, Color.WHITE)
	_kit_path = Vector3(0, 0, 1.3)


func _snow() -> void:
	RaceCourses._add_deck(self, Vector3(0, 0.1, 0), Vector3(7.4, 1.2, 6.4), Color(0.92, 0.97, 1.0), Color(0.60, 0.86, 1.0), 0.16, true, Color(0.94, 0.46, 0.44))
	for s in [[-1.9, 1.9, 1.15, 1], [1.9, 1.9, 1.15, 2], [0.0, 2.9, 1.35, 5]]:
		var rg := RaceObstacles.RaceZone.new()
		rg.kind = RaceObstacles.RaceZone.Kind.SCORE_RING
		rg.points = s[3]
		rg.ring_radius = s[2]
		rg.ring_color = RaceUiArt.GOLD_MID if s[3] >= 5 else (RaceUiArt.SILVER_LIGHT if s[3] >= 2 else RaceUiArt.BRONZE_MID)
		rg.position = Vector3(s[0], s[1], -2.0 if s[3] >= 5 else -0.6)
		add_child(rg)
		_movers.append([rg._spin_node, "roll", 0.9, 0.0])
	_ball("snowball", Vector3(-2.0, 0.6, 1.5), 0.6)
	_kit_path = Vector3(0.6, -0.15, 1.5)


func _wizard() -> void:
	var grid := RaceObstacles.RaceTileGrid.new()
	grid.mode = RaceObstacles.RaceTileGrid.Mode.HEX_A_GONE
	grid.layer_count = 3
	grid.layer_spacing = 1.35
	grid.hex_rings = 1
	grid.hex_radius = 1.18
	grid.position = Vector3(0, 1.1, 0)
	add_child(grid)
	for i in [0, 9]:
		(grid.tiles[i].mesh as MeshInstance3D).material_override = grid._tile_mat("flash", Color.WHITE, 1.5)
	var mk := MeshKit.new()
	mk.jitter = 0.0
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.5
		mk.cylinder(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 3.7, -1.8, sin(a) * 3.7)), 0.24, 0.20, 4.4, 12, Color(0.46, 0.36, 0.82))
		mk.sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 3.7, 2.8, sin(a) * 3.7)), 0.42, UiTheme.GOLD, 10, 16)
	mk.make_instance(self, "Pillars")
	_kit_path = Vector3(0, 1.12, 0.2)


func _ballet() -> void:
	var stage := RaceObstacles.RaceTileGrid.new()
	stage.mode = RaceObstacles.RaceTileGrid.Mode.PETAL_STAGE
	stage.petal_radius = 4.0
	add_child(stage)
	var sw := RaceObstacles.RaceBumper.new()
	sw.mode = RaceObstacles.RaceBumper.Mode.SWEEPER
	sw.arm_length = 3.2
	sw.has_upper_bar = true
	sw.primary_color = Color(1.0, 0.38, 0.72)
	sw.secondary_color = Color(1.0, 0.82, 0.28)
	add_child(sw)
	_movers.append([sw._lower_arm, "spin", -1.1, 0.0])
	_movers.append([sw._upper_arm, "spin", 0.6, 2.0])
	_kit_path = Vector3(0.4, 0.02, 2.4)


func _jungle() -> void:
	_slab(Vector3(7.4, 1.0, 6.0), Color(0.26, 0.78, 0.80), Color(0.78, 0.72, 0.56), Vector3(0, -0.7, 0))
	var log_r := RaceObstacles.RaceTilter.new()
	log_r.length = 5.2
	log_r.radius = 0.95
	log_r.position = Vector3(0, -0.2, 0.3)
	add_child(log_r)
	log_r.sync_to_physics = false
	_movers.append([log_r, "roll", 0.8, 0.0])
	var p := RaceObstacles.RaceBumper.new()
	p.mode = RaceObstacles.RaceBumper.Mode.PENDULUM
	p.arm_length = 2.6
	p.radius = 0.6
	p.position = Vector3(0, -0.7, -1.6)
	p.scale = Vector3(0.72, 1, 1)
	p.primary_color = Color(0.86, 0.52, 0.24)
	p.secondary_color = UiTheme.GOLD
	add_child(p)
	_movers.append([p._pendulum_piv, "swing", 2.0, 0.0])
	_ball("boulder", Vector3(2.5, 0.3, 1.6), 0.66)
	_kit_path = Vector3(0, 0.78, 1.5)


func _sky() -> void:
	_slab(Vector3(6.6, 1.2, 5.6), Color(0.98, 0.96, 0.92), Color(0.62, 0.78, 1.0))
	var cr := Text3D.crown()
	cr.scale = Vector3.ONE * 1.25
	cr.position = Vector3(0, 2.5, -0.9)
	add_child(cr)
	_movers.append([cr, "spin", 0.9, 0.0])
	_movers.append([cr, "bob", 2.4, 2.5])
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var cols := [UiTheme.CORAL, RaceUiArt.GOLD_MID, UiTheme.MINT, UiTheme.AQUA, UiTheme.LAVENDER]
	for i in cols.size():
		var r := 3.5 - float(i) * 0.26
		var last := Vector3(-r, -0.1, -2.2)
		for k in range(1, 19):
			var a := PI - PI * float(k) / 18.0
			var q := Vector3(cos(a) * r, sin(a) * r * 1.12 - 0.1, -2.2)
			mk.cylinder(Transform3D(BuiltLandmark.basis_y(q - last), last), 0.14, 0.14, last.distance_to(q) * 1.1, 8, cols[i], false)
			last = q
	mk.make_instance(self, "Rainbow")
	_post(Vector3(-2.2, 0, 1.2), 0.55, RaceUiArt.GOLD_MID, UiTheme.AQUA)
	_ball("gold_star", Vector3(2.2, 0.7, 1.2), 0.58)
	_kit_path = Vector3(0, 0, 1.4)


func _cup() -> void:
	var cup := Text3D.trophy()
	cup.scale = Vector3.ONE * 2.1
	add_child(cup)
	_movers.append([cup, "spin", 0.7, 0.0])
	_movers.append([cup, "bob", 1.8, 0.1])
	for i in 3:
		var piv := Node3D.new()
		add_child(piv)
		_movers.append([piv, "spin", 0.45, TAU * float(i) / 3.0])
		var m := Text3D.medal(i + 1)
		m.scale = Vector3.ONE * 0.85
		m.position = Vector3(0, -1.2 + 0.5 * float(i), 2.35)
		piv.add_child(m)
