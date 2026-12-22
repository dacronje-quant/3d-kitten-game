class_name RaceBot
extends Node
## Plays a whole Paw Prix event with the real player controller and physics, the
## way a kid would: run, hop the gaps, try another door, step round the bumpers.
## `-- --racebot=beach_bay` (or `=all`) uses it to prove every course can really
## be finished, and reports every fall so a broken spot shows up by position.

signal finished(report: Dictionary)

var player: KittenPlayer
var arena: RaceArena
var time_limit := 150.0
## 1 = plays perfectly. Lower: a young player, who runs slower, stops to look
## round and doesn't see everything coming (`--racebot-kid`).
var skill := 1.0
var elapsed := 0.0
var done := false
var _dawdle := 0.0
var _rng := RandomNumberGenerator.new()
## Falls by 10 m stretch of the course (a pile-up in one place = a broken spot).
var falls_at: Dictionary = {}
var knocks := 0

var _best_z := 0.0
var _stuck_t := 0.0
var _side := 1.0
var _wiggle_t := 0.0
var _door_try: Dictionary = {}
var _jump_hold := 0.0
var _last_falls := 0
var _last_pos := Vector3.ZERO
var _was_invuln := 0.0


func start(p: KittenPlayer, a: RaceArena) -> void:
	player = p
	arena = a
	player.ai_active = true
	player.ai_move = Vector3.ZERO
	player.ai_jump = false
	_last_falls = player.falls
	_best_z = 99.0


func _local() -> Vector3:
	return player.global_position - arena.global_position


func _physics_process(delta: float) -> void:
	if done or player == null or not is_instance_valid(arena):
		return
	if arena.phase == "podium":
		_finish(true)
		return
	if arena.phase != "racing":
		player.ai_move = Vector3.ZERO
		return
	elapsed += delta
	if elapsed > time_limit:
		_finish(false)
		return
	if player._knockback_invuln > _was_invuln:
		knocks += 1
	_was_invuln = player._knockback_invuln
	if player.falls > _last_falls:
		_last_falls = player.falls
		var seg := int(-_last_pos.z / 10.0) * 10
		falls_at[seg] = int(falls_at.get(seg, 0)) + 1
	_last_pos = _local()
	if player.activity:
		player.ai_move = Vector3.ZERO
		player.ai_jump = false
		return
	if skill < 1.0:
		if _dawdle > 0.0:
			_dawdle -= delta
			player.ai_move = Vector3.ZERO
			player.ai_jump = false
			return
		if player.is_on_floor() and _rng.randf() < delta * 0.11:
			_dawdle = _rng.randf_range(0.5, 1.8)
	match int(arena.course.get("format", 0)):
		RaceDefs.Format.SURVIVAL:
			if arena._course_data.get("hex_grid", null):
				_play_hex()
			else:
				_play_showdown()
		_:
			_play_run(delta)


func _ground_ahead(p: Vector3, dir: Vector3, dist: float, depth := 1.4) -> bool:
	var a := p + dir * dist + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(a, a + Vector3.DOWN * (depth + 0.5), Layers.WORLD | Layers.PLATFORM, [player.get_rid()])
	return not player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _wall_ahead(p: Vector3, dir: Vector3, dist: float) -> bool:
	for h: float in [0.35, 0.9]:
		var a := p + Vector3.UP * h
		var q := PhysicsRayQueryParameters3D.create(a, a + dir * dist, Layers.WORLD, [player.get_rid()])
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and (hit.normal as Vector3).y < 0.5:
			return true
	return false


func _play_run(delta: float) -> void:
	var p := player.global_position
	var l := _local()
	var wps: Array = arena._course_data.get("waypoints", [])
	var tgt := Vector3(0, 0, l.z - 6.0)
	for w: Vector3 in wps:
		if w.z < l.z - 1.5:
			tgt = w
			break
	if arena.course_id == "sky_castle" and l.z < -92.0:
		tgt = Vector3(0.0, 8.2, -98.5)
	if arena.course_id == "snowy_peaks":
		# Aim for the best ring just ahead (world-relative for BullseyeWheel rings).
		var best := 0
		for rg in arena._course_data.get("rings", []):
			var r := rg as Node3D
			if r == null or not is_instance_valid(r):
				continue
			var rl := r.global_position - arena.global_position
			var dz: float = l.z - rl.z
			if dz > 0.5 and dz < 14.0 and int(rg.points) > best:
				best = int(rg.points)
				tgt = rl
	# Doors: head for one we haven't bounced off yet.
	for dr in arena._course_data.get("doors", []):
		var row := dr as RaceObstacles.RaceDoorRow
		var dz := l.z - row.position.z
		if dz > 0.1 and dz < 6.0:
			var key := row.get_instance_id()
			if not _door_try.has(key):
				_door_try[key] = []
			var tried: Array = _door_try[key]
			var best_i := -1
			var best_d := INF
			for i in row.doors.size():
				var d: Dictionary = row.doors[i]
				if float(d.wobble) > 0.5 and not tried.has(i):
					tried.append(i)
				if tried.has(i):
					continue
				var dd := absf(float(d.x) - l.x)
				if dd < best_d:
					best_d = dd
					best_i = i
			if best_i >= 0:
				tgt = Vector3(float(row.doors[best_i].x), 0, row.position.z - 2.0)
				if absf(tgt.x - l.x) > 0.5 and dz < 1.6:
					tgt.z = l.z
	# Tip-Toe: from tile to tile, the lit ones first, never one that has gone.
	var grid := arena._course_data.get("tip_grid", null) as RaceObstacles.RaceTileGrid
	if grid and l.z < grid.position.z + 3.5 and l.z > grid.position.z - float(grid.rows - 1) * 2.32 + 0.6:
		var row := clampi(grid.row_at(l.z - 1.25), 0, grid.rows - 1)
		var best_t := INF
		for i in grid.cols:
			var t: Dictionary = grid.tiles[row * grid.cols + i]
			var tp: Vector3 = t.pos
			var cost := absf(grid.position.x + tp.x - l.x) - (9.0 if int(t.state) == 3 else 0.0)
			if int(t.state) != 2 and cost < best_t:
				best_t = cost
				tgt = grid.position + tp
		# Sideways along this row first, then on: no cutting corners.
		if absf(tgt.x - l.x) > 0.7:
			tgt.z = l.z
	var dir := Vector3(tgt.x - l.x, 0.0, tgt.z - l.z)
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	# Step round posts and rolling things (world-relative for spinner-mounted bumpers).
	var sees := skill >= 1.0 or int(elapsed * 0.7) % 2 == 0
	for n in arena._course_data.get("bumpers", []):
		var b := n as RaceObstacles.RaceBumper
		if sees and b and is_instance_valid(b) and b.mode == RaceObstacles.RaceBumper.Mode.POST:
			var bl := b.global_position - arena.global_position
			var dz := l.z - bl.z
			var dx := l.x - bl.x
			if dz > -0.6 and dz < 3.4 and absf(dx) < b.radius + 0.8:
				var s := signf(dx) if absf(dx) > 0.05 else _side
				dir = (dir + Vector3(s * 1.3, 0, 0)).normalized()
	for n in arena._course_data.get("rollers", []):
		var rs := n as RaceObstacles.RaceRollerSpawner
		if rs and is_instance_valid(rs) and sees:
			for r in rs._rollers:
				var rn := r.node as Node3D
				var rp := rn.global_position - arena.global_position
				var dz := l.z - rp.z
				var dx := l.x - rp.x
				if dz > 0.0 and dz < 7.0 and absf(dx) < 1.5:
					var s := signf(dx) if absf(dx) > 0.05 else _side
					if absf(l.x) > 4.2:
						s = -signf(l.x)
					dir = (dir + Vector3(s * 1.6, 0, 0)).normalized()
	_jump_hold = maxf(0.0, _jump_hold - delta)
	var on_floor := player.is_on_floor()
	if on_floor:
		player.ai_jump = false
		if _wall_ahead(p, dir, 0.9) or _wiggle_t > 0.0:
			_wiggle_t = maxf(0.0, _wiggle_t - delta)
			if absf(l.x) > 4.6:
				_side = -signf(l.x)
			dir = Vector3(_side, 0, -0.25).normalized()
		if not _ground_ahead(p, dir, 0.55):
			player.ai_jump = true
			_jump_hold = 0.12 if grid and absf(l.z - grid.position.z + 6.0) < 9.0 else 0.5
		if arena.course_id == "sky_castle" and l.z < -92.0 and Vector2(l.x, l.z + 98.5).length() < 3.6:
			player.ai_jump = true
			_jump_hold = 0.55
		# Hop the sweeper bars.
		for n in arena._course_data.get("bumpers", []):
			var b := n as RaceObstacles.RaceBumper
			if b and is_instance_valid(b) and b.mode == RaceObstacles.RaceBumper.Mode.SWEEPER:
				var dl := b.to_local(p)
				var rho := Vector2(dl.x, dl.z).length()
				if rho < b.arm_length + 1.0 and absf(wrapf(b.lower_angle() - atan2(dl.z, dl.x), -PI, PI)) * rho < 1.5:
					player.ai_jump = true
					_jump_hold = 0.5
	else:
		player.ai_jump = player.velocity.y > 0.0 and (_jump_hold > 0.0 or player.velocity.y > 1.0)
	player.ai_move = dir
	if skill < 1.0:
		player.ai_move = dir * lerpf(0.45, 1.0, skill)
	# No progress for a while: try the other side with a hop.
	if l.z < _best_z - 0.4 or l.z > _best_z + 3.0:
		_best_z = l.z
		_stuck_t = 0.0
	else:
		_stuck_t += delta
		if _stuck_t > 3.0:
			_stuck_t = 0.0
			_side = -_side
			_wiggle_t = 0.8
			player.ai_jump = on_floor


func _play_hex() -> void:
	var grid := arena._course_data.hex_grid as RaceObstacles.RaceTileGrid
	var l := grid.to_local(player.global_position)
	var layer := grid.layer_for_world_y(player.global_position.y)
	var best := Vector3.ZERO
	var best_s := INF
	for t in grid.tiles_in_layer(layer):
		if int(t.state) != 0:
			continue
		var tp: Vector3 = t.pos
		var d := Vector2(tp.x - l.x, tp.z - l.z).length()
		if d < 0.5:
			continue
		var s := d + Vector2(tp.x, tp.z).length() * 0.08
		if s < best_s:
			best_s = s
			best = tp
	var dir := Vector3(best.x - l.x, 0, best.z - l.z)
	player.ai_move = dir.normalized() if best_s < INF else Vector3.ZERO
	if player.is_on_floor():
		player.ai_jump = not _ground_ahead(player.global_position, player.ai_move, 0.7, 0.8)
	else:
		player.ai_jump = player.velocity.y > 0.0


func _play_showdown() -> void:
	var sw := arena._course_data.showdown_sweeper as RaceObstacles.RaceBumper
	var stage := arena._course_data.petal_stage as RaceObstacles.RaceTileGrid
	var l := sw.to_local(player.global_position)
	var safe := sw.to_local(stage.get_safe_petal_world(player.global_position))
	var to := Vector3(safe.x - l.x, 0, safe.z - l.z)
	player.ai_move = to.normalized() if to.length() > 0.8 else Vector3.ZERO
	var rho := Vector2(l.x, l.z).length()
	var phi := atan2(l.z, l.x)
	var gap := wrapf(phi - sw.lower_angle(), -PI, PI) * signf(sw.spin_speed)
	var rate := absf(sw.spin_speed) * sw.speed_mult
	var lower_t := gap / maxf(rate, 0.1) if gap > 0.0 else 99.0
	var lower_soon := gap > 0.0 and lower_t < 0.24 + 0.4 / maxf(rho, 1.0)
	var upper_danger := sw.has_upper_bar and absf(wrapf(phi - sw.upper_angle(), -PI, PI)) < 0.48
	if upper_danger and lower_t < 0.7:
		var tang := Vector3(-sin(phi), 0.0, cos(phi)) * signf(sw.spin_speed)
		player.ai_move = (player.ai_move * 0.4 + tang).normalized()
	if player.is_on_floor():
		player.ai_jump = lower_soon and (not upper_danger or lower_t < 0.14)
	else:
		player.ai_jump = player.velocity.y > 0.0


func _finish(ok: bool) -> void:
	done = true
	player.ai_move = Vector3.ZERO
	player.ai_jump = false
	var rivals: Array = []
	for ai in arena._rivals:
		if is_instance_valid(ai):
			var st := "%d%%" % int(ai.progress * 100.0)
			if ai.finished:
				st = "%.0fs" % ai.finish_time
			elif ai.eliminated:
				st = "out %.0fs" % ai.elim_time
			rivals.append("%s(t%d) %s%s" % [ai.racer_name, ai.tier, st, " %dpt" % ai.score if ai.score > 0 else ""])
	# (The caller prints it: printing in the middle of the finish would itself cost a frame.)
	var said := "RACEBOT %-16s %s  time=%.1fs rank=%d falls=%d %s knocks=%d pos=(%.1f,%.1f,%.1f)" % [arena.course_id, "OK  " if ok else "STUCK",
		elapsed, arena._player_rank, player.falls, falls_at, knocks, _last_pos.x, _last_pos.y, _last_pos.z] + "
        rivals: " + "  ".join(rivals)
	finished.emit({"ok": ok, "said": said, "time": elapsed, "falls": falls_at, "rank": arena._player_rank, "knocks": knocks})
