class_name RaceKittenAI
extends Node3D
## Mobile-safe kinematic AI rival cat (fur_quality = 1) for Paw Prix events.
## Supports 3 skill tiers (0 = Contender, 1 = Mid-Pack, 2 = Goofy) with gentle
## rubber-banding and brains for all 3 formats:
##   - RUN (6 islands): waypoint spline + lane offset + obstacle hops + tumbles
##   - POINTS (Snowy Peaks Ski Fall): downhill ring steering + teleporter loop
##   - SURVIVAL (Wizard's Tower Hex-A-Gone & Fairy Ballet Jump Showdown)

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

var _speed_base := 5.4
var _wp_idx := 0
var _vel := Vector3.ZERO
var _y := 0.0
var _vy := 0.0
var _grounded := true
var _tumble_t := 0.0
var _hop_cd := 0.0
var _hex_target := Vector3.ZERO
var _hex_has_target := false
var _hex_layer := 0
var _showdown_angle := 0.0
var _showdown_r := 5.6
var _rng := RandomNumberGenerator.new()


func setup(spec: Dictionary, start_pos: Vector3, start_lane: float, seed_val: int) -> void:
	_rng.seed = seed_val
	racer_name = str(spec.get("name", "Mochi"))
	dot_color = spec.get("dot", Color(0.95, 0.72, 0.50))
	tier = int(spec.get("tier", 1))
	is_star = bool(spec.get("is_star", false))
	lane_offset = start_lane
	position = start_pos
	_y = start_pos.y
	match tier:
		0: _speed_base = _rng.randf_range(5.65, 6.05)
		1: _speed_base = _rng.randf_range(4.95, 5.45)
		_: _speed_base = _rng.randf_range(4.35, 4.85)
	_showdown_angle = atan2(start_pos.z, start_pos.x)
	_showdown_r = clampf(Vector2(start_pos.x, start_pos.z).length(), 3.8, 7.6)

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
	tag.font_size = 38
	tag.outline_size = 10
	tag.modulate = Color(1.0, 0.92, 0.42) if is_star else Color.WHITE
	tag.outline_modulate = Color(0.24, 0.16, 0.40)
	tag.pixel_size = 0.0055
	tag.position = Vector3(0, 1.38, 0)
	add_child(tag)


func set_countdown_pose(t: float) -> void:
	if kitten == null:
		return
	kitten.anim = Kitten.Anim.WAVE if (int(t * 2.0) + tier) % 3 == 0 else Kitten.Anim.IDLE
	kitten.rotation.y = PI


func set_podium_pose(place: int) -> void:
	if kitten == null:
		return
	kitten.rotation.x = 0.0
	kitten.rotation.z = 0.0
	kitten.rotation.y = 0.0
	kitten.anim = Kitten.Anim.DANCE if place <= 2 else Kitten.Anim.WAVE
	kitten.set_face(Kitten.Face.HAPPY, 10.0)


func apply_knockback(impulse: Vector3) -> void:
	if _tumble_t > 0.0:
		return
	_tumble_t = 0.65
	_vel = Vector3(impulse.x, 0.0, impulse.z)
	_vy = maxf(impulse.y, 4.0)
	_grounded = false
	if kitten:
		kitten.set_face(Kitten.Face.SURPRISED, 0.8)


func _eff_speed(player_prog: float) -> float:
	var easy := 0.86 if Game.is_easy_mode() else 1.0
	var rubber := 1.0
	if progress > player_prog + 0.14:
		rubber = 0.85
	elif progress < player_prog - 0.18 and tier == 0:
		rubber = 1.08
	return _speed_base * easy * rubber


func tick_run(delta: float, waypoints: Array[Vector3], course_len: float, player_prog: float,
		race_time: float, doors: Array, tip_grid: RaceObstacles.RaceTileGrid) -> void:
	if finished:
		if kitten:
			kitten.anim = Kitten.Anim.DANCE
		return
	_hop_cd = maxf(0.0, _hop_cd - delta)
	if _tumble_t > 0.0:
		_tumble_t -= delta
		position += _vel * delta
		_vy -= 22.0 * delta
		_y = maxf(_y + _vy * delta, _sample_wp_y(waypoints))
		position.y = _y
		if kitten:
			kitten.anim = Kitten.Anim.ROLL
			kitten.rotation.x += delta * 9.0
		if _tumble_t <= 0.0 and kitten:
			kitten.rotation.x = 0.0
		return

	if _wp_idx >= waypoints.size():
		finished = true
		finish_time = race_time
		progress = 1.0
		return

	var wp: Vector3 = waypoints[_wp_idx]
	var tgt := Vector3(wp.x + lane_offset * (0.45 if _wp_idx >= waypoints.size() - 2 else 1.0), wp.y, wp.z)
	# If approaching a breakaway door row, steer toward an open door (goofy cats sometimes bonk!).
	for dr in doors:
		if is_instance_valid(dr):
			var d_row := dr as RaceObstacles.RaceDoorRow
			var dz := position.z - d_row.position.z
			if dz > 0.5 and dz < 5.5:
				if tier < 2 or _rng.randf() < 0.45:
					tgt.x = d_row.get_open_door_x()
			elif absf(dz) < 0.9:
				for di in d_row.doors.size():
					var info: Dictionary = d_row.doors[di]
					if absf(position.x - float(info.x)) < float(info.width) * 0.55:
						if bool(info.is_real):
							d_row.break_door(di)
						else:
							apply_knockback(Vector3(0, 3.2, 4.5))
						break

	var to := Vector3(tgt.x - position.x, 0.0, tgt.z - position.z)
	var dist := to.length()
	var spd := _eff_speed(player_prog)
	if dist < 1.35:
		_wp_idx += 1
		if _wp_idx >= waypoints.size():
			finished = true
			finish_time = race_time
			progress = 1.0
			return
	else:
		var dir := to / dist
		position.x += dir.x * spd * delta
		position.z += dir.z * spd * delta
		if kitten:
			kitten.rotation.y = lerp_angle(kitten.rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))

	# Smooth vertical tracking + occasional cheerful jumps over gaps/hurdles!
	var ground_y := _sample_wp_y(waypoints)
	if _grounded and (wp.y > position.y + 0.5 or (_hop_cd <= 0.0 and _rng.randf() < (0.025 if tier == 2 else 0.012))):
		_vy = 8.8
		_grounded = false
		_hop_cd = _rng.randf_range(1.4, 2.8)
	if not _grounded:
		_vy -= 24.0 * delta
		_y += _vy * delta
		if _y <= ground_y:
			_y = ground_y
			_vy = 0.0
			_grounded = true
	else:
		_y = lerpf(_y, ground_y, clampf(delta * 10.0, 0.0, 1.0))
	position.y = _y

	if tip_grid and is_instance_valid(tip_grid) and _grounded:
		tip_grid.touch_at(global_position, false)

	progress = clampf(-position.z / maxf(course_len, 1.0), 0.0, 0.99)
	if kitten:
		kitten.anim = Kitten.Anim.JUMP if not _grounded else Kitten.Anim.RUN
		kitten.gait_speed = spd / 3.5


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


func tick_points(delta: float, waypoints: Array[Vector3], rings: Array, top_spawn: Vector3,
		target_pts: int, race_time: float) -> void:
	if finished:
		if kitten:
			kitten.anim = Kitten.Anim.DANCE
		return
	if _wp_idx >= waypoints.size():
		# Loop smoothly via top teleporter!
		position = top_spawn + Vector3(lane_offset * 0.7, 0.0, 0.0)
		_y = position.y
		_wp_idx = 0
		return

	var wp: Vector3 = waypoints[_wp_idx]
	var aim_x := wp.x + lane_offset * (0.25 if tier == 0 else (0.55 if tier == 1 else 0.9))
	# Steer toward nearest ring ahead!
	for rg in rings:
		if is_instance_valid(rg):
			var rz := rg as RaceObstacles.RaceZone
			var dz := position.z - rz.position.z
			if dz > 0.0 and dz < 8.0:
				var want := (tier == 0 and rz.points >= 2) or (tier == 1 and rz.points <= 2) or (tier == 2 and rz.points == 1)
				if want:
					aim_x = lerpf(aim_x, rz.position.x, 0.75)
			var pts := rz.try_ai_score(self)
			if pts > 0:
				score += pts
				if score >= target_pts:
					finished = true
					finish_time = race_time
					return

	var tgt := Vector3(aim_x, wp.y, wp.z)
	var to := Vector3(tgt.x - position.x, 0.0, tgt.z - position.z)
	var dist := to.length()
	var easy := 0.85 if Game.is_easy_mode() else 1.0
	var spd := (_speed_base + 2.4) * easy
	if dist < 1.6:
		_wp_idx += 1
	else:
		var dir := to / dist
		position.x += dir.x * spd * delta
		position.z += dir.z * spd * delta
		if kitten:
			kitten.rotation.y = lerp_angle(kitten.rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))
	_y = lerpf(_y, _sample_wp_y(waypoints), clampf(delta * 10.0, 0.0, 1.0))
	position.y = _y
	progress = float(score) / maxf(float(target_pts), 1.0)
	if kitten:
		kitten.anim = Kitten.Anim.RUN
		kitten.gait_speed = 1.45


func tick_hex_survival(delta: float, grid: RaceObstacles.RaceTileGrid, race_time: float, fall_y: float) -> void:
	if eliminated or grid == null:
		return
	var easy := 0.88 if Game.is_easy_mode() else 1.0
	var spd := _speed_base * 0.88 * easy
	_hop_cd = maxf(0.0, _hop_cd - delta)

	# Trigger any tile we stand on!
	if _grounded:
		grid.touch_at(global_position, false)
	var layer := grid.layer_for_world_y(global_position.y)
	_hex_layer = layer
	var layer_y := grid.position.y - float(layer) * grid.layer_spacing

	# Check if current tile is still solid; if not, pick nearest solid hex or drop!
	var nearest := grid.find_nearest_solid_hex(global_position, layer)
	if nearest.is_empty():
		# Layer is depleted — fall to the next layer below!
		_grounded = false
		_vy -= 20.0 * delta
		_y += _vy * delta
		position.y = _y
		if _y < fall_y:
			eliminated = true
			elim_time = race_time
			visible = false
		if kitten:
			kitten.anim = Kitten.Anim.JUMP
		return

	var target_pos: Vector3 = grid.position + (nearest.pos as Vector3)
	if not _hex_has_target or Vector2(position.x - _hex_target.x, position.z - _hex_target.z).length() < 0.75:
		_hex_target = target_pos
		_hex_has_target = true

	var to := Vector3(_hex_target.x - position.x, 0.0, _hex_target.z - position.z)
	var d := to.length()
	if d > 0.15:
		var dir := to / d
		position.x += dir.x * spd * delta
		position.z += dir.z * spd * delta
		if kitten:
			kitten.rotation.y = lerp_angle(kitten.rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))

	if _grounded:
		_y = lerpf(_y, layer_y, clampf(delta * 12.0, 0.0, 1.0))
		if _hop_cd <= 0.0 and d > 1.4:
			_vy = 6.2
			_grounded = false
			_hop_cd = _rng.randf_range(0.65, 1.25)
	else:
		_vy -= 22.0 * delta
		_y += _vy * delta
		if _y <= layer_y and d < 1.35:
			_y = layer_y
			_vy = 0.0
			_grounded = true
	position.y = _y
	if _y < fall_y:
		eliminated = true
		elim_time = race_time
		visible = false
	if kitten:
		kitten.anim = Kitten.Anim.JUMP if not _grounded else Kitten.Anim.RUN
		kitten.gait_speed = 1.15


func tick_jump_showdown(delta: float, stage: RaceObstacles.RaceTileGrid,
		sweeper: RaceObstacles.RaceBumper, race_time: float, fall_y: float) -> void:
	if eliminated:
		return
	if _tumble_t > 0.0:
		_tumble_t -= delta
		position += _vel * delta
		_vy -= 22.0 * delta
		_y += _vy * delta
		position.y = _y
		if kitten:
			kitten.anim = Kitten.Anim.ROLL
			kitten.rotation.x += delta * 10.0
		if _y < fall_y:
			eliminated = true
			elim_time = race_time
			visible = false
		return

	# Stay on a safe standing petal wedge!
	if stage:
		var safe_world := stage.get_safe_petal_world(global_position)
		var par := get_parent() as Node3D
		var safe_local: Vector3 = par.to_local(safe_world) if par else safe_world
		var to := Vector3(safe_local.x - position.x, 0.0, safe_local.z - position.z)
		if to.length() > 1.2:
			var dir := to.normalized()
			position.x += dir.x * _speed_base * 0.85 * delta
			position.z += dir.z * _speed_base * 0.85 * delta
			if kitten:
				kitten.rotation.y = lerp_angle(kitten.rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))

	# Hop over the lower pink bar when it approaches (goofy cats mistime sooner as tempo rises!).
	if sweeper and _grounded:
		var phi := atan2(position.z, position.x)
		var ang_diff := absf(wrapf(sweeper.lower_angle() - phi, -PI, PI))
		if ang_diff < 0.42:
			var miss_chance := (0.04 if tier == 0 else (0.12 if tier == 1 else 0.26)) * clampf(race_time / 35.0, 0.3, 1.6)
			if _rng.randf() > miss_chance:
				_vy = 10.2
				_grounded = false
		var res := sweeper.check_bar_hit(global_position)
		if bool(res.hit):
			apply_knockback(res.impulse as Vector3)

	if not _grounded:
		_vy -= 24.0 * delta
		_y += _vy * delta
		if _y <= 0.0:
			_y = 0.0
			_vy = 0.0
			_grounded = true
	position.y = _y
	if _y < fall_y:
		eliminated = true
		elim_time = race_time
		visible = false
	if kitten:
		kitten.anim = Kitten.Anim.JUMP if not _grounded else Kitten.Anim.IDLE
