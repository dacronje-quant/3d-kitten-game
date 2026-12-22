class_name RaceArena
extends Node3D
## Floating Sky Arena for Whisker Isles Paw Prix (all 9 island events + 3-Round
## Whisker Cup). Spawns directly above the island (y = 220m, or 260m over Sky
## Castle), pins the island in IslandStreamer so the ocean & island stay visible
## below with zero streaming churn, pauses island abilities for pure base run +
## jump fairness, and celebrates every finish on a joyful 3-Step Royal Podium!

static var active: RaceArena = null


static func is_active() -> bool:
	return active != null and is_instance_valid(active)


static func is_podium_open() -> bool:
	return active != null and is_instance_valid(active) and active.phase == "podium"


static func is_countdown_locked() -> bool:
	return active != null and is_instance_valid(active) and active.phase == "countdown"


var player: KittenPlayer
var origin_gate: Node3D
var course_id := "home_meadow"
var course: Dictionary = {}
var hud: RaceHud

var cup_mode := false
var cup_playlist: Array[String] = []
var cup_round := 0
var cup_points: Dictionary = {}   # racer_name -> cumulative cup pts

var phase := "countdown"   # countdown | racing | podium
var _course_root: Node3D
var _course_data: Dictionary = {}
var _rivals: Array[RaceKittenAI] = []
var _cup_rivals: Array[Dictionary] = []
var _hud_layer: CanvasLayer
var _flash_layer: CanvasLayer
var _podium_cam: Camera3D
var _podium_t := 0.0
var _fireworks: CPUParticles3D
var _cloud_sea: CloudSea
var _fade: CamFade
var _saved_far := 1400.0

var _return_xf := Transform3D.IDENTITY
var _saved_void_level := -INF
var _saved_pinned := ""
var _checkpoint_xf := Transform3D.IDENTITY
var _countdown_t := 0.0
var _countdown_stage := -1
var _race_time := 0.0
var _player_score := 0
var _ski_combo := 0
var _ski_deep := false
var _player_rank := 1
var _showdown_tempo := 0
## When she reached the points target (Ski Fall).
var _player_done_t := INF


static func enter(p: KittenPlayer, from_gate: Node3D, cid: String, is_cup := false) -> RaceArena:
	if p == null:
		return null
	if active != null and is_instance_valid(active):
		active.return_to_island(true)
	var arena := RaceArena.new()
	arena.name = "RaceArena"
	arena.player = p
	arena.origin_gate = from_gate
	arena.cup_mode = is_cup
	if is_cup:
		arena.cup_playlist = RaceDefs.cup_playlist()
		arena._cup_rivals = arena._build_cup_rivals()
		arena.cup_round = 0
		arena.course_id = arena.cup_playlist[0]
		arena.cup_points = {"You": 0}
	else:
		arena.course_id = cid if RaceDefs.has_course(cid) else "home_meadow"
	arena._saved_void_level = p.void_level
	if from_gate and is_instance_valid(from_gate):
		arena._return_xf = Transform3D(Basis.IDENTITY, from_gate.global_position + from_gate.global_transform.basis.z * 3.0 + Vector3.UP * 0.25)
	else:
		arena._return_xf = p.global_transform
	active = arena
	p.get_tree().current_scene.add_child(arena)
	return arena


func _ready() -> void:
	var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
	if streamer:
		_saved_pinned = streamer.pinned
		streamer.hold = true
	_build_hud()
	_build_fireworks()
	_cloud_sea = CloudSea.new()
	add_child(_cloud_sea)
	_fade = CamFade.new()
	add_child(_fade)
	if player:
		if player.activity:
			player.end_activity()
		if player.camera and player.camera.camera:
			# From this high up the sea reaches much further than at home.
			_saved_far = player.camera.camera.far
			player.camera.camera.far = 5200.0
			player.camera.open_air = true
		player.race_base_moves_only = true
		player.return_offer = 0.0
		player.close_emote_wheel()
		player.close_world_map()
		player.close_settings()
		player.clear_emote()
		if absf(player._scale - 1.0) > 0.05:
			player.set_size_effect(1.0, 0.0)
		if player.controls:
			player.controls.hide_dock = true
	_load_round(course_id)


func _exit_tree() -> void:
	if active == self:
		active = null
	_hand_back_player()
	var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer if is_inside_tree() else null
	if streamer:
		streamer.pinned = _saved_pinned
		streamer.hold = false
	if _flash_layer and is_instance_valid(_flash_layer):
		_flash_layer.queue_free()


## Undoes everything the event borrowed from her: powers, controls, camera.
func _hand_back_player() -> void:
	if player == null or not is_instance_valid(player):
		return
	player.race_base_moves_only = false
	player.void_level = _saved_void_level
	if player.controls:
		player.controls.hide_dock = false
		player.controls.visible = true
		player.controls.extra_block_rects.clear()
		player.controls.block_rect = Rect2()
	if player.camera:
		player.camera.race_pitch = NAN
		player.camera.race_distance = 0.0
		player.camera.open_air = false
		if player.camera.camera:
			player.camera.camera.far = _saved_far
			player.camera.camera.current = true


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 6
	add_child(_hud_layer)
	hud = RaceHud.new()
	hud.controls = player.controls if player else null
	_hud_layer.add_child(hud)
	hud.leave_requested.connect(func() -> void: return_to_island(false))
	hud.play_again_requested.connect(_on_play_again)
	hud.next_cup_round_requested.connect(_on_next_cup_round)


func _build_fireworks() -> void:
	_fireworks = CPUParticles3D.new()
	_fireworks.emitting = false
	_fireworks.one_shot = true
	_fireworks.amount = 85
	_fireworks.lifetime = 2.2
	_fireworks.explosiveness = 0.88
	_fireworks.direction = Vector3.UP
	_fireworks.spread = 70.0
	_fireworks.initial_velocity_min = 5.5
	_fireworks.initial_velocity_max = 10.5
	_fireworks.gravity = Vector3(0, -6.2, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.22, 0.22)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	FxMat.sprite(qm, mat, "sparkle")
	_fireworks.mesh = qm
	var grad := Gradient.new()
	grad.colors = PackedColorArray([UiTheme.CORAL, RaceUiArt.GOLD_MID, UiTheme.AQUA, UiTheme.MINT, UiTheme.LAVENDER])
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	_fireworks.color_initial_ramp = grad
	add_child(_fireworks)


## The course name swings up onto the beam of the start gate.
func _lift_title() -> void:
	var t := _course_root.find_child("Title", true, false) as Node3D if _course_root else null
	if t:
		var tw := t.create_tween().set_parallel(true)
		tw.tween_property(t, "position", Vector3(0, 5.12, 0.62), 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(t.get_node("Ropes"), "scale", Vector3(1, 0.01, 1), 0.2)
		tw.tween_property(t, "rotation:x", -TAU, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _arena_origin_for(cid: String) -> Vector3:
	var c := RaceDefs.get_course(cid)
	var sky_y := float(c.get("sky_y", 220.0))
	if cid == "home_meadow":
		return Vector3(0.0, sky_y, 0.0)
	var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
	if streamer:
		var d := streamer.find(cid)
		if d:
			return Vector3(d.global_position.x, sky_y, d.global_position.z)
	return Vector3(0.0, sky_y, 0.0)


func _build_cup_rivals() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var used: Dictionary = {}
	for cid in cup_playlist:
		var c := RaceDefs.get_course(cid)
		for sname in (c.get("star_rivals", []) as Array):
			if out.size() >= 7:
				break
			var nm := str(sname)
			if used.has(nm):
				continue
			used[nm] = true
			var r := RaceDefs.get_rival(nm).duplicate(true)
			r["tier"] = 0 if out.size() < 2 else (1 if out.size() < 5 else 2)
			r["is_star"] = true
			out.append(r)
	var seed_offset := absi(",".join(cup_playlist).hash()) % RaceDefs.RIVAL_POOL.size()
	for k in RaceDefs.RIVAL_POOL.size():
		if out.size() >= 7:
			break
		var cand: Dictionary = RaceDefs.RIVAL_POOL[(seed_offset + k) % RaceDefs.RIVAL_POOL.size()]
		var nm := str(cand.name)
		if used.has(nm):
			continue
		used[nm] = true
		var copy := cand.duplicate(true)
		copy["tier"] = 0 if out.size() < 2 else (1 if out.size() < 5 else 2)
		copy["is_star"] = false
		out.append(copy)
	return out


func _load_round(cid: String) -> void:
	course_id = cid
	course = RaceDefs.get_course(cid)
	if _course_root and is_instance_valid(_course_root):
		_course_root.queue_free()
	if _podium_cam and is_instance_valid(_podium_cam):
		_podium_cam.queue_free()
		_podium_cam = null
	_rivals.clear()

	# Pin the island below so it stays rendered in full detail while we race in the sky!
	var streamer := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
	if streamer:
		streamer.pinned = cid if cid != "home_meadow" else ""
	global_position = _arena_origin_for(cid)
	_cloud_sea.position = Vector3(0.0, -52.0 if cid in ["snowy_peaks", "wizards_tower"] else -34.0, -45.0)
	_cloud_sea.wash = course.get("launch_color", Color.WHITE)
	_cloud_sea.tint()

	_course_root = Node3D.new()
	_course_root.name = "Course_" + cid
	add_child(_course_root)
	_course_data = RaceCourses.build_course(_course_root, cid)
	_fade.watch(_course_root)

	# Wire course signals (checkpoints, scoring rings, teleporters, finish line / crown).
	for cp in (_course_data.get("checkpoints", []) as Array):
		var cz := cp as RaceObstacles.RaceZone
		cz.checkpoint_reached.connect(func(racer: Node, cp_xf: Transform3D) -> void:
			if racer == player and phase == "racing":
				_checkpoint_xf = cp_xf
				hud.show_flash("CHECKPOINT!", UiTheme.MINT, 1.15))
	for bg in (_course_data.get("bogs", []) as Array):
		(bg as RaceObstacles.RaceZone).bogged.connect(func(racer: Node) -> void:
			if racer == player and phase == "racing":
				var grid := _course_data.get("tip_grid", null) as RaceObstacles.RaceTileGrid
				if grid:
					grid.splashed()
				_back_to_checkpoint("SPLOOSH!"))
	for zn in _course_root.find_children("*", "Node3D", true, false):
		if zn is RaceObstacles.RaceZone and (zn as RaceObstacles.RaceZone).kind == RaceObstacles.RaceZone.Kind.TELEPORTER:
			(zn as RaceObstacles.RaceZone).teleported.connect(func(racer: Node) -> void:
				if racer == player:
					_ski_combo = 0
					_ski_deep = false)
	for rg in (_course_data.get("rings", []) as Array):
		var rz := rg as RaceObstacles.RaceZone
		rz.scored.connect(func(racer: Node, pts: int, _tier_name: String) -> void:
			if racer == player and phase == "racing":
				if pts <= 0:
					return
				_player_score += pts
				_ski_combo += 1
				if _ski_combo == 3:
					_player_score += 1
					_ski_combo = 0
					Sfx.play("chime", null, 1.3, -4.0)
					hud.show_flash("3x COMBO! +1", RaceUiArt.GOLD_MID, 1.2)
				else:
					var col := RaceUiArt.GOLD_MID if pts >= 5 else (UiTheme.AQUA if pts >= 2 else UiTheme.CORAL)
					hud.show_flash("+%d!" % pts, col, 1.05)
				hud.score = _player_score
				if _player_score >= int(course.get("target_points", 15)):
					_player_done_t = _race_time
					_finish_event())
	var fz := _course_data.get("finish_zone", null) as RaceObstacles.RaceZone
	if fz:
		fz.finish_crossed.connect(func(racer: Node) -> void:
			if racer == player and phase == "racing":
				if course_id == "sky_castle":
					Game.hit_stop(0.08, 0.25)
					Sfx.play("chime", player.global_position, 1.25)
				_finish_event())

	# Spawn player & 7 AI rivals on the start grid!
	var starts: Array[Vector3] = _course_data.get("start_positions", [])
	var p_start := global_position + (starts[0] if not starts.is_empty() else Vector3(0, 0.25, 3.0))
	_checkpoint_xf = Transform3D(Basis.IDENTITY, p_start)
	if player:
		player.void_level = global_position.y + float(_course_data.get("fall_y", -10.0)) - 12.0
		player.place_at(p_start, PI)
		if player.controls:
			player.controls.visible = true
		if player.camera:
			player.camera.yaw = 0.0
			if cid == "wizards_tower":
				player.camera.race_pitch = -0.58
				player.camera.race_distance = 2.6
				player.camera.pitch = -0.58
			elif cid == "fairy_ballet":
				player.camera.race_pitch = -0.46
				player.camera.race_distance = 2.2
				player.camera.pitch = -0.46
			else:
				player.camera.race_pitch = NAN
				player.camera.race_distance = 0.0
				player.camera.pitch = -0.32
			player.camera.camera.current = true
			player.camera.snap_to_target()

	var rival_specs := _cup_rivals if (cup_mode and not _cup_rivals.is_empty()) else RaceDefs.build_rivals_for(cid)
	var lanes: Array[float] = [-3.6, -2.4, -1.2, 0.0, 1.2, 2.4, 3.6]
	for i in rival_specs.size():
		var ai := RaceKittenAI.new()
		ai.name = "Rival_" + str(rival_specs[i].name)
		var sp: Vector3 = starts[i + 1] if (i + 1) < starts.size() else Vector3(lanes[i], 0.25, 4.5)
		ai.setup(rival_specs[i], sp, lanes[i % lanes.size()], 700 + i * 31 + absi(cid.hash()) % 997)
		_course_root.add_child(ai)
		_rivals.append(ai)
		if cup_mode and not cup_points.has(ai.racer_name):
			cup_points[ai.racer_name] = 0

	var dn := get_tree().get_first_node_in_group("day_night") as DayNight
	if dn:
		dn.refresh()
	# The whole arena just jumped into place: no sliding in from the old spot.
	reset_physics_interpolation()

	# Start countdown!
	phase = "countdown"
	_countdown_t = 2.8
	_countdown_stage = -1
	_race_time = 0.0
	_player_score = 0
	_ski_combo = 0
	_ski_deep = false
	_player_rank = 8
	_showdown_tempo = 0
	_player_done_t = INF
	hud.set_course(cid, cup_mode, cup_round + 1, int(cup_points.get("You", 0)))
	var names: Array[String] = []
	for ai in _rivals:
		names.append(ai.racer_name)
	hud.rehearse(names)
	_warp_flash(course.get("launch_color", Color.WHITE))
	Sfx.play("sparkle", null, 1.15, -4.0)


func skip_countdown() -> void:
	if phase == "countdown":
		_countdown_t = 0.0
		phase = "racing"
		hud.show_countdown("GO!", UiTheme.MINT, 0.5)
		_lift_title()


func _physics_process(delta: float) -> void:
	if phase == "countdown":
		_tick_countdown(delta)
	elif phase == "racing":
		_tick_racing(delta)
	elif phase == "podium":
		_tick_podium(delta)


func _tick_countdown(delta: float) -> void:
	_countdown_t -= delta
	for ai in _rivals:
		ai.set_countdown_pose(_countdown_t)
	var stage := 3 if _countdown_t > 2.0 else (2 if _countdown_t > 1.2 else (1 if _countdown_t > 0.4 else 0))
	if stage != _countdown_stage:
		_countdown_stage = stage
		match stage:
			3:
				hud.show_countdown("3", UiTheme.CORAL, 0.78)
				Sfx.play("race_beep", null, 0.92)
			2:
				hud.show_countdown("2", RaceUiArt.GOLD_MID, 0.78)
				Sfx.play("race_beep", null, 1.04)
			1:
				hud.show_countdown("1", UiTheme.AQUA, 0.78)
				Sfx.play("race_beep", null, 1.18)
			0:
				hud.show_countdown("GO!", UiTheme.MINT, 0.75)
				_lift_title()
				Sfx.play("race_go", null, 1.0)
				phase = "racing"
	if _countdown_t <= 0.0 and phase == "countdown":
		phase = "racing"


func _back_to_checkpoint(words: String) -> void:
	player.respawn(_checkpoint_xf)
	player.set_facing(PI)
	hud.show_flash(words, UiTheme.AQUA, 0.95)


func _tick_racing(delta: float) -> void:
	_race_time += delta
	hud.elapsed = _race_time
	var fmt := int(course.get("format", RaceDefs.Format.RUN))
	var fall_y := global_position.y + float(_course_data.get("fall_y", -10.0))

	match fmt:
		RaceDefs.Format.RUN:
			var course_len := float(_course_data.get("course_len", 90.0))
			# Not clamped at the start line, so the pack sorts itself out from GO.
			var raw := -(player.global_position.z - global_position.z) / maxf(course_len, 1.0) if player else 0.0
			var p_prog := clampf(raw, 0.0, 0.99)
			hud.progress = p_prog
			var dots: Array[Dictionary] = []
			var ahead := 0
			for ai in _rivals:
				ai.tick_run(delta, _course_data, course_len, p_prog, _race_time)
				dots.append({"prog": ai.progress, "col": ai.dot_color})
				if ai.finished or -ai.position.z / maxf(course_len, 1.0) > raw:
					ahead += 1
			hud.rival_dots = dots
			_player_rank = ahead + 1
			hud.set_rank(_player_rank)
			if player and player.global_position.y < fall_y:
				_back_to_checkpoint("TRY AGAIN!")
		RaceDefs.Format.POINTS:
			var dur := float(course.get("duration", 60.0))
			var tgt := int(course.get("target_points", 15))
			hud.time_left = maxf(0.0, dur - _race_time)
			if player:
				var local_z := player.global_position.z - global_position.z
				if local_z < -50.0:
					_ski_deep = true
				elif _ski_deep and local_z > -5.0:
					_ski_combo = 0
					_ski_deep = false
			var top_sp: Vector3 = _course_data.get("top_spawn", Vector3(0, 0.35, 3.0))
			var ahead := 0
			var max_ai_score := 0
			for ai in _rivals:
				var was_done := ai.finished
				ai.tick_points(delta, _course_data, tgt, _race_time, _player_score)
				if ai.finished and not was_done:
					hud.show_flash("%s got %d!" % [ai.racer_name, tgt], UiTheme.LAVENDER, 1.1)
				if ai.score > max_ai_score:
					max_ai_score = ai.score
				if ai.finished or ai.score > _player_score:
					ahead += 1
			hud.leader_score = max_ai_score
			_player_rank = ahead + 1
			hud.set_rank(_player_rank)
			if player and player.global_position.y < fall_y:
				player.place_at(global_position + top_sp, PI)
			if _race_time >= dur:
				_finish_event()
		RaceDefs.Format.SURVIVAL:
			var dur := float(course.get("duration", 60.0))
			hud.time_left = maxf(0.0, dur - _race_time)
			var grid := _course_data.get("hex_grid", null) as RaceObstacles.RaceTileGrid
			var stage := _course_data.get("petal_stage", null) as RaceObstacles.RaceTileGrid
			var sw := _course_data.get("showdown_sweeper", null) as RaceObstacles.RaceBumper
			if grid and player:
				hud.current_layer = grid.layer_for_world_y(player.global_position.y) + 1
			if sw:
				# Eases in over the first seconds, then keeps speeding up.
				sw.speed_mult = lerpf(1.0, 1.85, clampf(_race_time / maxf(dur, 1.0), 0.0, 1.0)) * lerpf(0.35, 1.0, smoothstep(0.0, 3.0, _race_time))
				var tempo_step := int(_race_time / 15.0)
				if tempo_step > _showdown_tempo and tempo_step > 0:
					_showdown_tempo = tempo_step
					Sfx.note(4 + tempo_step, null, false, -6.0)
					hud.show_flash("SPEED UP! ♪", Color(0.98, 0.50, 0.78), 1.05)
			var alive_ai := 0
			for ai in _rivals:
				if grid:
					ai.tick_hex(delta, grid, _race_time, float(_course_data.get("fall_y", -23.0)))
				else:
					ai.tick_showdown(delta, stage, sw, _race_time, dur, float(_course_data.get("fall_y", -6.0)))
				if not ai.eliminated:
					alive_ai += 1
			hud.survivors = alive_ai + 1
			# What she'd get if she fell right now: it climbs as others drop out.
			_player_rank = alive_ai + 1
			hud.set_rank(_player_rank)
			# Instant placement finish: fall out, outlast everyone, or survive timer!
			if player and player.global_position.y < fall_y:
				_player_rank = alive_ai + 1
				_finish_event()
			elif alive_ai == 0:
				_player_rank = 1
				_finish_event()
			elif _race_time >= dur:
				if grid != null and player != null:
					var p_layer := grid.layer_for_world_y(player.global_position.y)
					var higher_ai := 0
					for ai in _rivals:
						if not ai.eliminated and grid.layer_for_world_y(ai.global_position.y) < p_layer:
							higher_ai += 1
					_player_rank = higher_ai + 1
				else:
					_player_rank = 1
				_finish_event()

	# Soft player-AI pack jostling during active racing.
	if phase == "racing" and player and not player.activity:
		var p_pos := player.global_position
		var p_nudge := Vector3.ZERO
		for ai in _rivals:
			if not is_instance_valid(ai) or ai.eliminated or not ai.visible:
				continue
			var diff := ai.global_position - p_pos
			if absf(diff.y) > 0.85:
				continue
			diff.y = 0.0
			var d := diff.length()
			if d < 0.58:
				var out := diff / d if d > 0.001 else Vector3(cos(float(ai.get_instance_id())), 0.0, sin(float(ai.get_instance_id())))
				ai.global_position += out * 2.0 * delta
				if player.is_on_floor():
					p_nudge -= out * 0.65 * delta
		if p_nudge != Vector3.ZERO:
			player.global_position += p_nudge


func _tick_podium(delta: float) -> void:
	_podium_t += delta
	_aim_podium_cam()


## The ceremony plays on the left; the results card sits on the right. The shot
## is framed so all three steps fit in the open part, whatever the screen shape.
func _aim_podium_cam() -> void:
	if _podium_cam == null or not is_instance_valid(_podium_cam):
		return
	var pod_world := global_position + (_course_data.get("podium_origin", RaceCourses.PODIUM_OFFSET) as Vector3)
	var vp := get_viewport().get_visible_rect().size
	var open := clampf(hud.podium_open_fraction(), 0.35, 1.0)
	var aspect := vp.x / maxf(vp.y, 1.0)
	var half_h := tan(deg_to_rad(_podium_cam.fov * 0.5))
	# Room for the steps (about 9.4 m across) and the shell with its trophy (8.6 m high).
	var dist := maxf(9.8 / (2.0 * half_h * aspect * open), 9.3 / (2.0 * half_h)) + 1.2
	var ang := sin(_podium_t * 0.5) * 0.13
	var intro := 1.0 - UiTheme.ease_out_back(clampf(_podium_t / 1.1, 0.0, 1.0))
	dist += intro * 5.0
	var mid := pod_world + Vector3(0.0, 3.35, 0.0)
	_podium_cam.global_position = mid + Vector3(sin(ang) * dist, 1.0 + intro * 2.5, cos(ang) * dist)
	_podium_cam.look_at(mid)
	# Shift the picture sideways so the podium sits in the middle of the open part.
	_podium_cam.h_offset = (1.0 - open) * half_h * aspect * dist


## Immediately transitions into the joyful 3-Step Podium Ceremony!
func _finish_event() -> void:
	if phase == "podium":
		return
	phase = "podium"
	_podium_t = 0.0
	if player and player.activity:
		player.end_activity()
	var fmt := int(course.get("format", RaceDefs.Format.RUN))

	# Build sorted 8-cat standings!
	var entries: Array[Dictionary] = []
	var player_metric := _race_time if fmt != RaceDefs.Format.POINTS else float(_player_score)
	var player_detail := RaceDefs.format_record(course_id, player_metric)
	entries.append({
		"name": "You",
		"is_player": true,
		"dot": UiTheme.CORAL,
		"sort_key": _sort_key_for(true, fmt, _player_rank, player_metric),
		"detail": player_detail,
		"node": player,
	})
	for ai in _rivals:
		var m := ai.finish_time if ai.finished else (float(ai.score) if fmt == RaceDefs.Format.POINTS else (ai.elim_time if ai.eliminated else _race_time))
		var det := ""
		if fmt == RaceDefs.Format.POINTS:
			det = "%d pts" % ai.score
		elif fmt == RaceDefs.Format.SURVIVAL:
			det = "Out %.0fs" % ai.elim_time if ai.eliminated else "Safe!"
		else:
			det = "%.1fs" % ai.finish_time if ai.finished else "Running"
		entries.append({
			"name": ai.racer_name,
			"is_player": false,
			"dot": ai.dot_color,
			"sort_key": _sort_key_for(false, fmt, 0, m, ai),
			"detail": det,
			"node": ai,
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.sort_key) > float(b.sort_key))

	var final_rank := 1
	for i in entries.size():
		entries[i]["rank"] = i + 1
		if bool(entries[i].is_player):
			final_rank = i + 1
	# For survival fall-outs, lock exact survival rank cleanly!
	if fmt == RaceDefs.Format.SURVIVAL:
		if player != null and player.global_position.y >= global_position.y + float(_course_data.get("fall_y", -10.0)) and _race_time < 0.05:
			_player_rank = 1
		final_rank = clampi(_player_rank, 1, 8)
		for i in entries.size():
			if bool(entries[i].is_player):
				var p_entry: Dictionary = entries[i]
				entries.remove_at(i)
				entries.insert(final_rank - 1, p_entry)
				break
		for i in entries.size():
			entries[i]["rank"] = i + 1

	_player_rank = final_rank
	var rew := RaceDefs.award_finish(course_id, final_rank, player_metric)

	# Whisker Cup cumulative scoring!
	var cup_mid := false
	var cup_final := false
	var display_rank := final_rank
	if cup_mode:
		for e in entries:
			var nm := str(e.name)
			var pts: int = RaceDefs.CUP_POINTS[clampi(int(e.rank) - 1, 0, 7)]
			cup_points[nm] = int(cup_points.get(nm, 0)) + pts
			e["detail"] = "%d pts" % int(cup_points[nm])
		if cup_round < cup_playlist.size() - 1:
			cup_mid = true
		else:
			cup_final = true
			entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return int(cup_points.get(str(a.name), 0)) > int(cup_points.get(str(b.name), 0)))
			for i in entries.size():
				entries[i]["rank"] = i + 1
				if bool(entries[i].is_player):
					display_rank = i + 1
			var cup_rew := RaceDefs.award_cup_finish(display_rank)
			rew["coins"] = int(rew.coins) + int(cup_rew.bonus_coins)
			rew["xp"] = int(rew.xp) + int(cup_rew.bonus_xp)
			if str(cup_rew.unlocked_item) != "":
				rew["unlocked_item"] = str(cup_rew.unlocked_item)
			if str(cup_rew.unlocked_badge) != "":
				rew["unlocked_badge"] = str(cup_rew.unlocked_badge)

	# Place Top-3 cats on the 3D Royal Podium! In a cup, the final shows the
	# overall champions (the entries are already sorted by cup points).
	var pod_world := global_position + (_course_data.get("podium_origin", RaceCourses.PODIUM_OFFSET) as Vector3)
	for ai in _rivals:
		ai.visible = false
	var player_placed := false
	for i in mini(3, entries.size()):
		var n: Node = entries[i].node
		var spot := pod_world + RaceCourses.PODIUM_STEPS[i] + Vector3.UP * 0.03
		if n == player and player:
			player.place_at(spot, 0.0)
			player_placed = true
		elif n is RaceKittenAI:
			var ai := n as RaceKittenAI
			ai.global_position = spot
			ai.set_podium_pose(i + 1)
	if player:
		if not player_placed:
			player.place_at(pod_world + Vector3(0.0, 0.1, 3.0), 0.0)
		player.celebrate()
		if player.controls:
			player.controls.visible = false

	# Dedicated Podium Camera & celebratory fireworks!
	_podium_cam = Camera3D.new()
	_podium_cam.fov = 46.0
	_podium_cam.far = 5200.0
	_podium_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_podium_cam)
	_podium_cam.current = true
	if _fireworks:
		_fireworks.global_position = pod_world + Vector3(0, 2.5, -1.2)
		_fireworks.restart()
	Sfx.play("badge", null, 1.05, -2.0)

	# Refresh crown topper on the island gate!
	if origin_gate and is_instance_valid(origin_gate) and origin_gate.has_method("refresh_crown"):
		origin_gate.refresh_crown()

	hud.show_podium({
		"rank": display_rank,
		"standings": entries,
		"coins": rew.coins,
		"xp": rew.xp,
		"unlocked_item": rew.unlocked_item,
		"unlocked_badge": rew.unlocked_badge,
		"first_gold": rew.first_gold,
		"cup_mid": cup_mid,
		"cup_final": cup_final,
		"is_new_best": rew.is_new_best,
		"record": RaceDefs.format_record(course_id, player_metric),
	})
	_aim_podium_cam()


func _sort_key_for(is_player: bool, fmt: int, p_rank: int, metric: float, ai: RaceKittenAI = null) -> float:
	match fmt:
		RaceDefs.Format.POINTS:
			# First to the target wins: those who got there rank by when they did,
			# everyone else by their score.
			var t := _player_done_t if is_player else (ai.finish_time if ai.finished else INF)
			if t < INF:
				return 100000.0 - t
			return metric * 100.0 + (10.0 if is_player else 0.0)
		RaceDefs.Format.SURVIVAL:
			if is_player:
				return 1000.0 - float(p_rank) * 10.0
			return 900.0 if not ai.eliminated else ai.elim_time
		_:
			if is_player:
				return 10000.0 - metric
			if ai and ai.finished:
				return 10000.0 - ai.finish_time
			return ai.progress * 500.0 if ai else 0.0


func _on_play_again() -> void:
	if cup_mode:
		cup_playlist = RaceDefs.cup_playlist()
		_cup_rivals = _build_cup_rivals()
		cup_round = 0
		cup_points = {"You": 0}
		_load_round(cup_playlist[0])
	else:
		_load_round(course_id)


func _on_next_cup_round() -> void:
	cup_round += 1
	if cup_round < cup_playlist.size():
		_load_round(cup_playlist[cup_round])
	else:
		return_to_island(false)


func return_to_island(immediate := false) -> void:
	if player and is_instance_valid(player):
		if player.activity:
			player.end_activity()
		_hand_back_player()
		player.place_at(_return_xf.origin)
		if not immediate:
			Sfx.play("sparkle", _return_xf.origin, 1.15)
	if origin_gate and is_instance_valid(origin_gate) and origin_gate.has_method("refresh_crown"):
		origin_gate.refresh_crown()
	if active == self:
		active = null
	queue_free()


func _warp_flash(col: Color) -> void:
	if _flash_layer and is_instance_valid(_flash_layer):
		_flash_layer.queue_free()
	_flash_layer = CanvasLayer.new()
	_flash_layer.layer = 9
	get_tree().current_scene.add_child(_flash_layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(col.r, col.g, col.b, 0.72)
	_flash_layer.add_child(rect)
	var fl := _flash_layer
	var tw := rect.create_tween()
	tw.tween_property(rect, "color:a", 0.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(fl):
			fl.queue_free())
