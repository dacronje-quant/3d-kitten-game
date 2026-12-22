class_name RaceKittenAI
extends Node3D
## A rival cat for the Paw Prix. She has no physics body (so seven of them stay
## cheap on the tablet), but she really runs the course: a few rays find the
## ground, walls and gaps, so she hops ditches, bounces on the pads, waits at the
## sliding walls, gets bonked by the same bumpers as the player, tumbles off the
## edge and pops back at the last checkpoint.
##
## Three skill tiers (0 = contender, 1 = mid-pack, 2 = goofy) with gentle
## rubber-banding, and one brain per kind of event:
##   RUN       tick_run       the six obstacle runs
##   POINTS    tick_points    Ski Fall: pick rings, ride the teleporter back up
##   SURVIVAL  tick_hex / tick_showdown

const GRAV := 26.0
const BODY_R := 0.32
## Chance of dodging (or hopping) a hazard she sees coming.
const DODGE: Array[float] = [0.94, 0.76, 0.48]
const GROUND := Layers.WORLD | Layers.PLATFORM

var racer_name := "Mochi"
var dot_color := Color(0.95, 0.72, 0.50)
var tier := 1  # 0 = contender, 1 = mid-pack, 2 = goofy
var is_star := false
var lane_offset := 0.0

var kitten: Kitten
var tag: Label3D
var finished := false
var finish_time := 0.0
var eliminated := false
var elim_time := 0.0
var score := 0
var progress := 0.0
## Times she fell off and popped back (shown by RaceBot).
var falls := 0

var _speed_base := 5.0
## Where she likes to be relative to the player (share of the course, + = ahead):
## contenders a little in front, goofy cats a little behind, whoever is playing.
var _hold := 0.0
var _wp_idx := 0
var _vel := Vector3.ZERO
var _vy := 0.0
var _grounded := true
var _ground: Object
var _blocked := false
var _tumble_t := 0.0
var _invuln := 0.0
var _hop_cd := 0.0
var _wait_t := 0.0
## Hazards she's decided about: instance id -> true if she'll dodge it.
var _dodge: Dictionary = {}
var _lost_t := 0.0
var _stall_t := 0.0
var _stall_z := 0.0
## Falling out of the same spot again and again: glide past it on the racing line.
var _ghost_t := 0.0
var _falls_here := 0
var _spot_z := 999.0
var _side := 1.0
var _pop := 1.0
var _hex_target: Dictionary = {}
var _hex_pause := 0.0
var _bar_plan := -1
var _bar_near := false
var _finish_spot := Vector3.INF
var _ring_plan: Dictionary = {}
var _ring_luck := 1.0
var _rng := RandomNumberGenerator.new()
var _q := PhysicsRayQueryParameters3D.new()


func setup(spec: Dictionary, start_pos: Vector3, start_lane: float, seed_val: int) -> void:
	_rng.seed = seed_val
	racer_name = str(spec.get("name", "Mochi"))
	dot_color = spec.get("dot", Color(0.95, 0.72, 0.50))
	tier = int(spec.get("tier", 1))
	is_star = bool(spec.get("is_star", false))
	lane_offset = start_lane
	position = start_pos
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	match tier:
		0: _speed_base = _rng.randf_range(5.30, 5.65)
		1: _speed_base = _rng.randf_range(4.55, 4.95)
		_: _speed_base = _rng.randf_range(4.10, 4.50)

	_hold = [0.03, -0.055, -0.12][tier] + _rng.randf_range(-0.04, 0.04) - (0.04 if Game.is_easy_mode() else 0.0)

	kitten = Kitten.new()
	var br := load("res://kittens/breeds/%s.tres" % str(spec.get("breed", "siamese"))) as KittenBreed
	kitten.breed = br if br else KittenBreed.random()
	kitten.fur_quality = 1
	kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 0.94
	kitten.rotation.y = PI
	add_child(kitten)
	OutfitBuilder.dress(kitten, spec.get("outfit", {}) as Dictionary)

	tag = Label3D.new()
	tag.text = ("★ " + racer_name) if is_star else racer_name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font = UiTheme.font_bold()
	tag.font_size = 44
	tag.outline_size = 14
	tag.modulate = Color(1.0, 0.92, 0.42) if is_star else Color.WHITE
	tag.outline_modulate = Color(0.24, 0.16, 0.40)
	tag.pixel_size = 0.0046
	tag.position = Vector3(0, 1.38, 0)
	# Far-away names shrink to a blur and clutter the track: fade them out.
	tag.visibility_range_end = 26.0
	tag.visibility_range_end_margin = 6.0
	tag.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(tag)


func set_countdown_pose(t: float) -> void:
	if kitten == null:
		return
	kitten.anim = Kitten.Anim.WAVE if (int(t * 2.0) + tier) % 3 == 0 else Kitten.Anim.IDLE
	kitten.rotation.y = PI


func set_podium_pose(place: int) -> void:
	if kitten == null:
		return
	visible = true
	_pop = 1.0
	kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 0.94
	kitten.rotation = Vector3.ZERO
	kitten.position = Vector3.ZERO
	kitten.anim = Kitten.Anim.DANCE if place <= 2 else Kitten.Anim.WAVE
	kitten.set_face(Kitten.Face.HAPPY, 10.0)
	reset_physics_interpolation()


## Bonked by a foam bumper, bar or ball.
func apply_knockback(impulse: Vector3) -> void:
	if _tumble_t > 0.0 or _invuln > 0.0 or finished:
		return
	_tumble_t = 0.62
	_invuln = 1.35
	_vel = Vector3(impulse.x, 0.0, impulse.z)
	_vy = clampf(impulse.y, 4.0, 7.0)
	_grounded = false
	if kitten:
		kitten.set_face(Kitten.Face.SURPRISED, 0.8)


# ---------------------------------------------------------------------------
# Body: rays instead of a physics body
# ---------------------------------------------------------------------------

func _ray(from: Vector3, to: Vector3, mask := GROUND) -> Dictionary:
	_q.from = from
	_q.to = to
	_q.collision_mask = mask
	return get_world_3d().direct_space_state.intersect_ray(_q)


## Moves her by `wish` (horizontal m/s), following the ground or falling.
func _drive(delta: float, wish: Vector3) -> void:
	var gp := global_position
	var flat := Vector3(wish.x, 0.0, wish.z)
	_blocked = false
	if flat.length() > 0.05:
		var d := flat.normalized()
		var a := gp + Vector3.UP * 0.5
		var hit := _ray(a, a + d * (BODY_R + flat.length() * delta + 0.06))
		if not hit.is_empty() and (hit.normal as Vector3).y < 0.55:
			var n: Vector3 = hit.normal
			n.y = 0.0
			flat = flat.slide(n.normalized()) if n.length() > 0.05 else Vector3.ZERO
			_blocked = true
	var prev_y := gp.y
	gp += flat * delta
	if _grounded:
		var hit := _ray(gp + Vector3.UP * 0.75, gp + Vector3.DOWN * 0.55)
		if hit.is_empty():
			_grounded = false
			_vy = 0.0
			_ground = null
		else:
			gp.y = lerpf(gp.y, (hit.position as Vector3).y, clampf(delta * 18.0, 0.0, 1.0))
			_ground = hit.collider
			var plat := _ground as ClimbPlatform
			if plat and plat.style == ClimbPlatform.Style.CONVEYOR:
				gp += plat.global_basis * Vector3(plat.push.x, 0.0, plat.push.z) * delta
			elif plat and plat.style == ClimbPlatform.Style.SPINNER:
				var rel := Vector2(gp.x - plat.global_position.x, gp.z - plat.global_position.z)
				var spin_dir := 1.0 if plat.color_seed % 2 == 0 else -1.0
				var rot := rel.rotated(spin_dir * 0.9 * delta)
				gp.x = plat.global_position.x + rot.x
				gp.z = plat.global_position.z + rot.y
	if not _grounded:
		_vy = maxf(_vy - GRAV * delta, -24.0)
		gp.y += _vy * delta
		if _vy <= 0.0:
			var hit := _ray(Vector3(gp.x, maxf(prev_y, gp.y) + 0.4, gp.z), gp + Vector3.DOWN * 0.03)
			if not hit.is_empty() and (hit.normal as Vector3).y > 0.4:
				gp.y = (hit.position as Vector3).y
				_ground = hit.collider
				if _ground.has_method("bounce_rival"):
					_vy = sqrt(2.0 * GRAV * float(_ground.call("bounce_rival")))
				else:
					_vy = 0.0
					_grounded = true
	if not finished and not eliminated:
		var sep := _separate_from_rivals(delta, gp)
		gp.x += sep.x
		gp.z += sep.z
	global_position = gp


func _separate_from_rivals(delta: float, gp: Vector3) -> Vector3:
	var parent := get_parent()
	if parent == null:
		return Vector3.ZERO
	var push := Vector3.ZERO
	for ch in parent.get_children():
		if ch == self or not (ch is RaceKittenAI):
			continue
		var other := ch as RaceKittenAI
		if other.eliminated or not other.visible:
			continue
		var diff := gp - other.global_position
		if absf(diff.y) > 0.85:
			continue
		diff.y = 0.0
		var d := diff.length()
		if d > 0.001 and d < 0.62:
			push += (diff / d) * (0.62 - d) * 1.8
	return push * delta


func _jump(v: float) -> void:
	_vy = v
	_grounded = false
	_hop_cd = _rng.randf_range(0.5, 1.0)


## Hops up a step in front of her, or over a gap.
func _mind_the_gap(dir: Vector3, speed: float) -> void:
	if not _grounded or dir == Vector3.ZERO:
		return
	var gp := global_position
	if _blocked:
		var over := gp + dir * (BODY_R + 0.5)
		var top := _ray(over + Vector3.UP * 2.5, over + Vector3.UP * 0.2)
		if not top.is_empty() and (top.normal as Vector3).y > 0.6:
			var rise := (top.position as Vector3).y - gp.y
			if rise > 0.2 and rise < 2.3:
				_jump(sqrt(2.0 * GRAV * (rise + 0.55)))
		return
	var ahead := gp + dir * 0.7
	if not _ray(ahead + Vector3.UP * 0.7, ahead + Vector3.DOWN * 1.1).is_empty():
		return
	# Nothing underfoot just ahead: jump as far as the next bit of ground.
	var need := 4.2
	for k in 6:
		var dist := 1.3 + 0.55 * float(k)
		var at := gp + dir * dist
		if not _ray(at + Vector3.UP * 1.9, at + Vector3.DOWN * 1.6).is_empty():
			need = dist + 0.6
			break
	_jump(clampf(GRAV * 0.5 * need / maxf(speed, 2.0), 6.4, 10.6))


## The tumbling part of a knock. Returns true while it lasts.
func _tumbling(delta: float) -> bool:
	_invuln = maxf(0.0, _invuln - delta)
	if _tumble_t <= 0.0:
		return false
	_tumble_t -= delta
	_drive(delta, _vel)
	_vel = _vel.move_toward(Vector3.ZERO, delta * 5.0)
	if kitten:
		kitten.anim = Kitten.Anim.ROLL
		# Spin round her middle, not her paws.
		kitten.rotation.x += delta * 10.0
		var c := Vector3(0, 0.45, 0)
		kitten.position = c - Basis.from_euler(kitten.rotation) * c
		if _tumble_t <= 0.0:
			kitten.rotation.x = 0.0
			kitten.position = Vector3.ZERO
	return true


func _pose(delta: float, dir: Vector3, speed: float) -> void:
	if kitten == null:
		return
	_pop = minf(1.0, _pop + delta * 3.2)
	kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * 0.94 * UiTheme.ease_out_back(_pop)
	if dir.length() > 0.05:
		kitten.rotation.y = lerp_angle(kitten.rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))
	if not _grounded:
		kitten.anim = Kitten.Anim.JUMP
	elif speed < 0.4:
		kitten.anim = Kitten.Anim.IDLE
	elif speed < 3.2:
		kitten.anim = Kitten.Anim.WALK
		kitten.gait_speed = speed / (0.35 * MoveMetrics.KITTEN_SCALE)
	else:
		kitten.anim = Kitten.Anim.RUN
		kitten.gait_speed = speed / 3.4


## Does she see this hazard coming? Decided once per hazard, not every frame.
func _will_dodge(key: int) -> bool:
	if not _dodge.has(key):
		_dodge[key] = _rng.randf() < DODGE[tier]
	return _dodge[key]


# ---------------------------------------------------------------------------
# RUN: the obstacle courses
# ---------------------------------------------------------------------------

func _eff_speed(player_prog: float, race_time: float) -> float:
	var easy := 0.84 if Game.is_easy_mode() else 1.0
	var gap := progress - player_prog - _hold
	var rubber := 1.0
	if gap > 0.0:
		# Well in front: she dawdles so the pack stays together. (Not for ever:
		# if the player has wandered off, they do get home in the end.)
		var slow := lerpf(0.30, 0.85, smoothstep(55.0, 95.0, race_time))
		rubber = lerpf(1.0, slow, smoothstep(0.0, 0.12, gap))
	elif tier < 2:
		rubber = lerpf(1.0, 1.18, smoothstep(0.04, 0.25, -gap))
	return _speed_base * easy * rubber


func tick_run(delta: float, data: Dictionary, course_len: float, player_prog: float, race_time: float) -> void:
	if finished:
		_celebrate(delta)
		return
	_hop_cd = maxf(0.0, _hop_cd - delta)
	_wait_t = maxf(0.0, _wait_t - delta)
	if _tumbling(delta):
		_check_lost(delta, data)
		return
	var wps: Array[Vector3] = data.waypoints
	while _wp_idx < wps.size() and position.z < wps[_wp_idx].z + 0.8:
		_wp_idx += 1
	if _wp_idx >= wps.size():
		finished = true
		finish_time = race_time
		progress = 1.0
		_finish_spot = wps[wps.size() - 1] + Vector3(clampf(lane_offset * 1.35, -4.8, 4.8), 0.0, -2.2 - absf(lane_offset) * 0.3)
		return
	if _ghost_t > 0.0:
		_ghost(delta, wps)
		progress = clampf(-position.z / maxf(course_len, 1.0), 0.0, 0.99)
		return

	var wp := wps[_wp_idx]
	var scales: Array = data.get("lane_scale", [])
	var lane := lane_offset * (float(scales[_wp_idx]) if _wp_idx < scales.size() else 1.0)
	var spd := _eff_speed(player_prog, race_time)
	for bz_n in data.get("boosts", []):
		var bz := bz_n as RaceObstacles.RaceZone
		if bz == null or not is_instance_valid(bz):
			continue
		var bl := bz.to_local(global_position)
		if absf(bl.x) <= bz.zone_size.x * 0.5 and absf(bl.z) <= bz.zone_size.z * 0.5 and bl.y >= -0.4 and bl.y <= 1.8:
			spd += bz.boost_power * 0.7
	# Aim a few metres ahead on her lane, so she weaves back after a dodge.
	var prev := wps[_wp_idx - 1] if _wp_idx > 0 else Vector3(0.0, 0.0, 3.0)
	var look := clampf((position.z - 4.5 - prev.z) / minf(wp.z - prev.z, -0.1), 0.0, 1.0)
	var aim_x := lerpf(prev.x, wp.x, look) + lane
	aim_x = _steer_doors(data, aim_x)
	aim_x = _steer_tiles(data, aim_x)
	var dir := Vector3(aim_x - position.x, 0.0, -4.5).normalized()
	var held := _mind_gates(data)
	dir = _dodge_hazards(data, dir)
	if held or _wait_t > 0.0:
		spd = 0.0
	if _blocked and _hop_cd <= 0.0 and _grounded:
		# A wall she can't hop: feel her way along it.
		dir = Vector3(_side, 0.0, -0.3).normalized()
		if absf(position.x) > 4.8:
			_side = -signf(position.x)
	_drive(delta, dir * spd)
	if spd > 0.1:
		_mind_the_gap(dir, spd)
		if _grounded and tier == 2 and _hop_cd <= 0.0 and _rng.randf() < delta * 0.5:
			_jump(7.0)
	if _grounded:
		var grid := data.get("tip_grid") as RaceObstacles.RaceTileGrid
		if grid and is_instance_valid(grid):
			grid.touch_at(global_position, false)
	_check_stall(delta, spd)
	_check_lost(delta, data)
	progress = clampf(-position.z / maxf(course_len, 1.0), 0.0, 0.99)
	_pose(delta, dir if spd > 0.1 else Vector3.FORWARD, spd)


func _steer_doors(data: Dictionary, aim_x: float) -> float:
	for dr in data.get("doors", []):
		var row := dr as RaceObstacles.RaceDoorRow
		if row == null:
			continue
		var dz := position.z - row.position.z
		if dz > 0.5 and dz < 6.5:
			var key := row.get_instance_id()
			return row.pick_door_x_honest(position.x + lane_offset * 0.4, tier == 0 and dz < 4.0 and _will_dodge(key))
		if absf(dz) <= 0.5:
			var i := row.door_at(position.x)
			if i >= 0:
				if bool(row.doors[i].is_real):
					row.break_door(i)
				elif _tumble_t <= 0.0:
					row.doors[i]["known"] = true
					_dodge[row.get_instance_id()] = true
					row.doors[i].wobble = 1.0
					apply_knockback(Vector3(0.0, 4.0, 4.5))
	return aim_x


## Tip-Toe tiles: follow revealed safe tiles, otherwise hesitate & guess honestly.
func _steer_tiles(data: Dictionary, aim_x: float) -> float:
	var grid := data.get("tip_grid") as RaceObstacles.RaceTileGrid
	if grid == null or not is_instance_valid(grid):
		return aim_x
	var tz := position.z - 1.3
	var r := grid.row_at(tz)
	if r < 0 or r >= grid.rows:
		return aim_x
	var rx := grid.revealed_x_at(tz)
	if not is_nan(rx):
		return rx
	var path_x := grid.path_x_at(tz)
	if is_nan(path_x):
		return aim_x
	var key := grid.get_instance_id() + r
	if not _dodge.has(key):
		var guess_real: float = [0.60, 0.48, 0.35][tier]
		_dodge[key] = _rng.randf() < guess_real
		if tier == 0 and _wait_t <= 0.0:
			_wait_t = _rng.randf_range(0.08, 0.22)
	if bool(_dodge[key]):
		return path_x
	var cands: Array[float] = []
	for t in grid.tiles:
		if int(t.get("row", -1)) == r and int(t.state) == 0:
			cands.append(grid.position.x + (t.pos as Vector3).x)
	if not cands.is_empty():
		return cands[absi(key + int(get_instance_id())) % cands.size()]
	return grid.position.x + lane_offset


## Sliding walls: go for a gap, and wait for it to sink. True while she waits.
func _mind_gates(data: Dictionary) -> bool:
	for g in data.get("gates", []):
		var gate := g as RaceObstacles.RaceGateWall
		if gate == null:
			continue
		var dz := position.z - gate.position.z
		if dz > 0.4 and dz < 1.5 and not gate.lane_open(position.x):
			if tier == 2 and not _will_dodge(gate.get_instance_id()):
				if _blocked:
					_dodge[gate.get_instance_id()] = true
					apply_knockback(Vector3(0.0, 4.0, 3.6))
				return false
			return true
	return false


func _dodge_hazards(data: Dictionary, dir: Vector3) -> Vector3:
	var gp := global_position
	var parent_pos := (get_parent() as Node3D).global_position if get_parent() is Node3D else Vector3.ZERO
	for b in data.get("bumpers", []):
		var bump := b as RaceObstacles.RaceBumper
		if bump == null or not is_instance_valid(bump):
			continue
		var bp := bump.global_position
		var dz := gp.z - bp.z
		if dz < -1.5 or dz > 7.0:
			continue
		var key := bump.get_instance_id()
		match bump.mode:
			RaceObstacles.RaceBumper.Mode.POST:
				var dx := gp.x - bp.x
				if dz > -0.4 and dz < 3.4 and absf(dx) < bump.radius + 0.75 and _will_dodge(key):
					dir = (dir + Vector3((signf(dx) if absf(dx) > 0.05 else _side) * 1.5, 0.0, 0.0)).normalized()
				if Vector2(dx, dz).length() < bump.radius + 0.42 and gp.y < bp.y + bump.height:
					bump.poke()
					apply_knockback(Vector3(dx, 0.0, dz).normalized() * 6.0 + Vector3.UP * 4.0)
			RaceObstacles.RaceBumper.Mode.PENDULUM:
				var bob := bump.bob_world()
				if dz > 0.8 and dz < 2.6 and _will_dodge(key) and bump.bob_near(gp.x, 0.45):
					_wait_t = 0.12
				if gp.distance_to(bob) < bump.radius + 0.5 or (gp + Vector3.UP * 0.6).distance_to(bob) < bump.radius + 0.4:
					apply_knockback(Vector3(signf(gp.x - bob.x) * 6.2, 4.2, 1.2))
			RaceObstacles.RaceBumper.Mode.SWEEPER:
				var t := bump.time_to_bar(gp)
				if t < 0.26 and _grounded and _will_dodge(key + int(Time.get_ticks_msec() / 1600)):
					_jump(8.8)
				var res := bump.check_bar_hit(gp)
				if bool(res.hit):
					apply_knockback(bump.global_basis * (res.impulse as Vector3))
	for r in data.get("rollers", []):
		var rs := r as RaceObstacles.RaceRollerSpawner
		if rs == null or not is_instance_valid(rs):
			continue
		for i in rs.count:
			var rp := parent_pos + rs.ball_position(i)
			var dx := gp.x - rp.x
			var dz := gp.z - rp.z
			if dz > 0.0 and dz < 6.0 and absf(dx) < rs.ball_radius + 0.7 and _will_dodge(rs.get_instance_id() + i + rs.trips(i) * 16):
				var s := signf(dx) if absf(dx) > 0.05 else _side
				if absf(position.x) > 4.0:
					s = -signf(position.x)
				dir = (dir + Vector3(s * 1.7, 0.0, 0.0)).normalized()
			if (gp + Vector3.UP * 0.45).distance_to(rp) < rs.ball_radius + 0.36:
				apply_knockback(Vector3((1.0 if dx >= 0.0 else -1.0) * 4.6, 4.4, 2.6))
	return dir


func _check_stall(delta: float, spd: float) -> void:
	if spd < 0.1 or position.z < _stall_z - 0.5 or position.z > _stall_z + 2.5:
		if spd > 0.1:
			_stall_t = 0.0
			_stall_z = position.z
		return
	_stall_t += delta
	if _stall_t > 1.2 and _grounded and _hop_cd <= 0.0:
		_side = -_side
		_jump(9.4)
	if _stall_t > 4.0:
		_stall_t = 0.0
		_ghost_t = 1.6


## Off the course: pop back at the last checkpoint, like the player does.
func _check_lost(delta: float, data: Dictionary) -> void:
	var wps: Array[Vector3] = data.waypoints
	var way_y := _sample_wp_y(wps)
	_lost_t = _lost_t + delta if position.y < way_y - 2.4 else 0.0
	if position.y > float(data.get("fall_y", -10.0)) and _lost_t < 0.9:
		return
	falls += 1
	var spot := Vector3(0.0, 0.3, 3.0)
	for s: Vector3 in data.get("safe_spots", []):
		if s.z >= position.z - 0.5:
			spot = s
	if absf(spot.z - _spot_z) < 0.5:
		_falls_here += 1
	else:
		_falls_here = 0
		_spot_z = spot.z
	position = spot + Vector3(clampf(lane_offset, -3.2, 3.2), 0.0, 0.0)
	reset_physics_interpolation()
	_wp_idx = 0
	_vy = 0.0
	_vel = Vector3.ZERO
	_grounded = false
	_tumble_t = 0.0
	_lost_t = 0.0
	_stall_t = 0.0
	_stall_z = position.z
	_wait_t = _rng.randf_range(0.35, 0.9)
	_pop = 0.0
	_dodge.clear()
	if kitten:
		kitten.rotation = Vector3(0.0, PI, 0.0)
		kitten.position = Vector3.ZERO
	if _falls_here >= 2:
		_falls_here = 0
		_ghost_t = 5.0


## Last resort, so a cat can never get stuck for good: along the racing line.
func _ghost(delta: float, wps: Array[Vector3]) -> void:
	_ghost_t -= delta
	var wp := wps[_wp_idx]
	var to := Vector3(wp.x - position.x, 0.0, wp.z - position.z)
	var dir := to.normalized() if to.length() > 0.05 else Vector3.FORWARD
	var spd := _speed_base * 0.9
	position += dir * spd * delta
	var line_y := _sample_wp_y(wps)
	_vy -= GRAV * delta
	position.y += _vy * delta
	if position.y <= line_y + 0.02:
		position.y = line_y
		_vy = 6.8
	_grounded = false
	_pose(delta, dir, spd)


func _sample_wp_y(waypoints: Array[Vector3]) -> float:
	if waypoints.is_empty():
		return 0.0
	var i1 := clampi(_wp_idx, 0, waypoints.size() - 1)
	var i0 := maxi(i1 - 1, 0)
	var z0 := waypoints[i0].z
	var z1 := waypoints[i1].z
	if absf(z1 - z0) < 0.01:
		return waypoints[i1].y
	var u := clampf((position.z - z0) / (z1 - z0), 0.0, 1.0)
	return lerpf(waypoints[i0].y, waypoints[i1].y, u)


## Home! Trot to a spot past the ribbon, turn round and dance.
func _celebrate(delta: float) -> void:
	var to := Vector3.ZERO
	if _finish_spot != Vector3.INF:
		to = Vector3(_finish_spot.x - position.x, 0.0, _finish_spot.z - position.z)
	if to.length() > 0.5:
		_drive(delta, to.normalized() * 4.2)
		_pose(delta, to.normalized(), 4.2)
		return
	if not _grounded:
		_drive(delta, Vector3.ZERO)
	if kitten:
		kitten.rotation.y = lerp_angle(kitten.rotation.y, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		kitten.anim = Kitten.Anim.DANCE


# ---------------------------------------------------------------------------
# POINTS: Avalanche Ski Fall
# ---------------------------------------------------------------------------

func tick_points(delta: float, data: Dictionary, target_pts: int, race_time: float, player_score: int) -> void:
	_ring_luck = 0.35 if score > player_score + 3 else (0.7 if score > player_score else 1.0)
	if finished:
		if kitten:
			kitten.anim = Kitten.Anim.DANCE
		if not _grounded:
			_drive(delta, Vector3.ZERO)
		return
	_hop_cd = maxf(0.0, _hop_cd - delta)
	_wait_t = maxf(0.0, _wait_t - delta)
	if _tumbling(delta):
		return
	var wps: Array[Vector3] = data.waypoints
	while _wp_idx < wps.size() and position.z < wps[_wp_idx].z + 1.0:
		_wp_idx += 1
	if _wp_idx >= wps.size() or position.y < float(data.get("fall_y", -26.0)):
		# The snow-swirl teleporter takes her back up for another go.
		position = (data.top_spawn as Vector3) + Vector3(clampf(lane_offset, -3.4, 3.4), 0.0, 0.0)
		reset_physics_interpolation()
		_wp_idx = 0
		_vy = 0.0
		_grounded = false
		_pop = 0.0
		_ring_plan.clear()
		_dodge.clear()
		_wait_t = _rng.randf_range(0.5, 1.3) + float(tier) * 0.4
		return
	var wp := wps[_wp_idx]
	var aim_x := wp.x + lane_offset * 0.7
	var parent_x := (get_parent() as Node3D).global_position.x if get_parent() is Node3D else 0.0
	var rings: Array = data.get("rings", [])
	for rg in rings:
		var rz := rg as RaceObstacles.RaceZone
		if rz == null or not is_instance_valid(rz):
			continue
		var dz := global_position.z - rz.global_position.z
		if dz > 0.0 and dz < 10.0 and _wants_ring(rz, rings):
			aim_x = rz.global_position.x - parent_x
		var pts := rz.try_ai_score(self, _wants_ring(rz, rings))
		if pts > 0:
			score += pts
			if score >= target_pts:
				finished = true
				finish_time = race_time
				progress = 1.0
				return
	var easy := 0.85 if Game.is_easy_mode() else 1.0
	var spd := (_speed_base + 1.2) * easy if _wait_t <= 0.0 else 0.0
	var dir := Vector3(aim_x - position.x, 0.0, -5.0).normalized()
	dir = _dodge_hazards(data, dir)
	_drive(delta, dir * spd)
	if spd > 0.1:
		_mind_the_gap(dir, spd)
	progress = clampf(float(score) / maxf(float(target_pts), 1.0), 0.0, 0.99)
	_pose(delta, dir if spd > 0.1 else Vector3.FORWARD, spd)


## One ring per gate row, picked afresh each lap: contenders try the gold.
func _wants_ring(rz: RaceObstacles.RaceZone, rings: Array) -> bool:
	var row := int(roundf(rz.global_position.z))
	if not _ring_plan.has(row):
		var picks: Array = []
		for r in rings:
			if r is Node3D and int(roundf((r as Node3D).global_position.z)) == row:
				picks.append(r)
		var want: Object = null
		if not picks.is_empty() and _rng.randf() < [0.56, 0.42, 0.28][tier] * _ring_luck:
			want = picks[_rng.randi() % picks.size()]
			if (want as RaceObstacles.RaceZone).points >= 5 and _rng.randf() > [0.75, 0.4, 0.2][tier]:
				want = null
		_ring_plan[row] = want.get_instance_id() if want else 0
	return int(_ring_plan[row]) == rz.get_instance_id()


# ---------------------------------------------------------------------------
# SURVIVAL: Arcane Hex-A-Gone
# ---------------------------------------------------------------------------

func tick_hex(delta: float, grid: RaceObstacles.RaceTileGrid, race_time: float, fall_y: float) -> void:
	if eliminated or grid == null:
		return
	_hop_cd = maxf(0.0, _hop_cd - delta)
	if _grounded:
		grid.touch_at(global_position, false)
	var easy := 0.86 if Game.is_easy_mode() else 1.0
	var spd := (_speed_base - 0.2) * easy
	var layer := grid.layer_for_world_y(global_position.y + 0.4)
	_hex_pause = maxf(0.0, _hex_pause - delta)
	var here := Vector2(position.x, position.z)
	var stale := _hex_target.is_empty() or int(_hex_target.state) != 0 or int(_hex_target.layer) != layer
	if not stale:
		var tp: Vector3 = _hex_target.pos
		if here.distance_to(Vector2(tp.x, tp.z)) < 0.45:
			stale = true
			if tier == 0:
				_hex_pause = _rng.randf_range(0.20, 0.34)
			elif tier == 1:
				_hex_pause = _rng.randf_range(0.10, 0.24)
			else:
				_hex_pause = _rng.randf_range(0.0, 0.08)
	if stale:
		_hex_target = _pick_hex(grid, layer, here)
	var dir := Vector3.ZERO
	if not _hex_target.is_empty() and _hex_pause <= 0.0:
		var tp: Vector3 = _hex_target.pos
		dir = Vector3(tp.x - position.x, 0.0, tp.z - position.z)
		dir = dir.normalized() if dir.length() > 0.12 else Vector3.ZERO
	_drive(delta, dir * spd)
	if dir != Vector3.ZERO:
		_mind_the_gap(dir, spd)
	if position.y < fall_y:
		eliminated = true
		elim_time = race_time
		visible = false
	_pose(delta, dir, spd if dir != Vector3.ZERO else 0.0)


func _pick_hex(grid: RaceObstacles.RaceTileGrid, layer: int, here: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_s := -INF
	var max_d := 9.5 if tier == 0 else 7.0
	for t in grid.tiles_in_layer(layer):
		if int(t.state) != 0:
			continue
		var tp: Vector3 = t.pos
		var d := here.distance_to(Vector2(tp.x, tp.z))
		if d > max_d:
			continue
		# Close by, with plenty of floor left round it. Goofy cats hardly look.
		var s := -d * 1.5 + _rng.randf() * (1.0 + float(tier) * 1.8)
		if tier < 2:
			s += float(grid.solid_neighbours(t)) * (0.5 if tier == 0 else 0.3)
		if s > best_s:
			best_s = s
			best = t
	return best


# ---------------------------------------------------------------------------
# SURVIVAL: Music-Box Jump Showdown
# ---------------------------------------------------------------------------

func tick_showdown(delta: float, stage: RaceObstacles.RaceTileGrid,
		sweeper: RaceObstacles.RaceBumper, race_time: float, duration: float, fall_y: float) -> void:
	if eliminated:
		return
	_hop_cd = maxf(0.0, _hop_cd - delta)
	if position.y < fall_y:
		eliminated = true
		elim_time = race_time
		visible = false
		return
	if _tumbling(delta):
		return
	var dir := Vector3.ZERO
	var spd := _speed_base * 0.8
	if stage:
		# Stay on a petal that isn't folding away; goofy cats are slow to notice.
		var safe := stage.safe_petal_local(position, _showdown_angle_bias(), tier == 2)
		var to := Vector3(safe.x - position.x, 0.0, safe.z - position.z)
		if to.length() > 1.1:
			dir = to.normalized()
	if sweeper:
		# One decision per pass of the bar; the faster it spins, the more slip up.
		var t := sweeper.time_to_bar(global_position)
		if sweeper.has_upper_bar and tier < 2 and t < 0.6:
			var sl := sweeper.to_local(global_position)
			var phi := atan2(sl.z, sl.x)
			if absf(wrapf(sweeper.upper_angle() - phi, -PI, PI)) < 0.55:
				var tang := Vector3(-sin(phi), 0.0, cos(phi)) * signf(sweeper.spin_speed)
				dir = (dir * 0.4 + tang).normalized()
		var near := t < 0.75
		if near and not _bar_near:
			var miss: float = [0.035, 0.085, 0.17][tier]
			miss *= lerpf(0.7, 2.4, clampf(race_time / maxf(duration, 1.0), 0.0, 1.0))
			if Game.is_easy_mode():
				miss *= 1.3
			_bar_plan = 0 if _rng.randf() < miss else 1
		_bar_near = near
		if near and _grounded and _bar_plan == 1 and t < 0.30:
			_jump(9.6)
		if _invuln <= 0.0:
			var res := sweeper.check_bar_hit(global_position)
			if bool(res.hit):
				apply_knockback(res.impulse as Vector3)
				return
	_drive(delta, dir * spd)
	_pose(delta, dir, spd if dir != Vector3.ZERO else 0.0)


func _showdown_angle_bias() -> float:
	return lane_offset * 0.35
