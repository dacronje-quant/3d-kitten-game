class_name FollowCamera
extends Node3D
## Third-person camera for a touch screen.
##
## - Drag on the right side of the screen (or hold the right mouse button, or
##   Q/E) to orbit, pinch (or scroll) to zoom. Double-tap the right side (or R)
##   to swing straight back behind her.
## - When she runs away from the camera it drifts round behind her after a
##   short pause. Running sideways or toward it never turns it, so "left"
##   stays left instead of sending her round in circles.
## - Near a Landmark it swings to look from the outside in, so a trunk or tower
##   never hides the kitten while she climbs round it.
## - It ignores the small hops of a jump and only follows big height changes. When she
##   flies it goes up and down with her, a little further back.
## - It slides in front of solid world geometry (not platforms). It never snaps: it
##   looks a third of a second ahead, glides in before a wall gets in the way, takes no
##   notice of a post that only slips past behind her, and drifts back out when there
##   is room again.

@export var target: KittenPlayer
@export var controls: TouchControls
@export var distance := 7.5
@export var min_distance := 3.5
@export var max_distance := 15.0
@export var height := 1.1

const BASE_FOV := 62.0
const SHOWCASE_FOV := 50.0

var yaw := 0.0
var pitch := -0.3
var camera: Camera3D
## Inside a room (the cottage): the camera tucks in close.
var indoor := 0
## Extra distance while riding (the dolphin pulls the camera back).
var ride_distance := 0.0
## Optional camera pitch override while inside a Paw Prix race (NAN = default).
var race_pitch := NAN
## Extra camera distance while inside a Paw Prix race.
var race_distance := 0.0
## Extra FOV applied during rides, boosts, or cannon flights.
var fov_boost := 0.0
## The wardrobe (outdoors): swing round to her front, close up, with her a
## little right of centre so the wardrobe panel on the left doesn't cover her.
var showcase := false:
	set(v):
		showcase = v
		# (No name tags behind her on that stage.)
		if camera:
			camera.set_cull_mask_value(UiTheme.TAG_LAYER, not v)
		_showcase_free = false
var showcase_distance := 3.8
var showcase_h_offset := -0.75
## Moves her up (negative) or down on screen while on show (the title menu's
## cards sit under her).
var showcase_v_offset := 0.0
var _base_h_offset := 0.0
var _base_v_offset := 0.0
## 0 = on her paws, 1 = flying.
var _fly := 0.0
var _trauma := 0.0
var _shake_t := 0.0
var _showcase_free := false
var _recenter_t := 0.0

## High up in an arena there is nothing to keep clear of: the camera never comes in.
var open_air := false

var _arm: Node3D
## How long the arm would like to be, how long it may be, how long it is and how fast
## that changes.
var _want_len := 7.5
var _goal_len := 7.5
var _len := 7.5
var _len_speed := 0.0
var _room := 0.0
## Squeezed right up to her (her back to a trunk) it looks over her head instead of
## into her fur: how far it has gone up.
var _over := 0.0
const OVER := 1.15
var _probe: PhysicsShapeQueryParameters3D
## Where the arm was pointing a frame ago, and how fast that changes (to look ahead).
var _was_at := Vector3.ZERO
var _was_rot := Vector2.ZERO
var _move := Vector3.ZERO
var _turn := Vector2.ZERO
## How far ahead it looks (seconds), in how many steps; in the way for fewer steps than
## this is just a post slipping past.
const LOOK_AHEAD := 0.32
const STEPS := 4
const SLIPS_PAST := 2
const PROBE := 0.28
## How much of the way from her to the spot it looks at is free (1 = all of it). The
## spot runs ahead of her, so near a wall it would end up on the far side.
var _reach := 1.0
var _free := 1.0
var _focus := Vector3.ZERO
var _lead := Vector3.ZERO
var _was_p := Vector3.ZERO
var _was_doing: Node
var _popping := 0.0
var _pop := Vector3.ZERO
## How fast it is turning by itself.
var _swing := 0.0
var _pop_speed := Vector3.ZERO
var _floor_y := 0.0
var _manual_timer := 0.0
var _vista_timer := 0.0
var _vista_yaw := 0.0
var _vista_back := 2.5
var _vista_look := Vector3.INF
## Inside a hollow tower: which way round she's been heading (+1 / -1).
var _spin := 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arm = Node3D.new()
	add_child(_arm)
	_probe = PhysicsShapeQueryParameters3D.new()
	_probe.collision_mask = Layers.WORLD
	var s := SphereShape3D.new()
	# (Slimmer than she is, so there is always room for it where she stands.)
	s.radius = PROBE
	_probe.shape = s
	_want_len = distance
	_len = distance
	camera = Camera3D.new()
	camera.fov = 62.0
	# As far out as the probe's size allows: the tablet's depth buffer is coarse, and
	# every centimetre here keeps distant shores and painted lines from shimmering.
	camera.near = 0.18
	camera.far = 1400.0
	_arm.add_child(camera)
	camera.current = true
	if target:
		_probe.exclude = [target.get_rid()]
		yaw = target.kitten.rotation.y + PI if target.kitten else 0.0
	snap_to_target()


func snap_to_target() -> void:
	if target == null:
		return
	_floor_y = target.global_position.y
	_lead = Vector3.ZERO
	_was_p = target.global_position
	_pop = Vector3.ZERO
	_pop_speed = Vector3.ZERO
	_swing = 0.0
	_focus = target.global_position + Vector3.UP * height
	_reach = 1.0
	_free = 1.0
	global_position = _focus
	_trauma = 0.0
	if camera:
		camera.h_offset = _base_h_offset
		camera.v_offset = 0.0
	_apply()
	# Somewhere new: be at the right distance at once.
	_was_at = global_position
	_was_rot = Vector2(pitch, yaw)
	_move = Vector3.ZERO
	_turn = Vector2.ZERO
	_goal_len = minf(_want_len, _clear_length(global_position, global_basis.z))
	_len = _goal_len
	_len_speed = 0.0
	_over = 0.0
	_place()


## Adds micro camera shake (0..1) that decays smoothly with quadratic falloff.
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


## Swing straight back behind her (double-tap the right side, or R).
func recenter() -> void:
	_recenter_t = 0.45
	_vista_timer = 0.0
	_manual_timer = 0.0


## Swing round to look out over the sea for a few seconds (after a treasure chest). `back`:
## how much further away than usual; `look`: what to look at instead of her.
func vista(look_yaw: float, seconds := 4.0, back := 2.5, look := Vector3.INF) -> void:
	_vista_yaw = look_yaw
	_vista_timer = seconds
	_vista_back = back
	_vista_look = look


func _process(delta: float) -> void:
	if target == null:
		return
	_handle_input(delta)
	var p := _steady(target.get_global_transform_interpolated().origin, delta)
	# Only follow height once she lands, falls below the last floor, or climbs far above it.
	var flying := target.flight != null and target.flight.on
	_probe.collision_mask = Layers.WORLD | (Layers.HIGH if flying else 0)
	_fly = lerpf(_fly, 1.0 if flying else 0.0, 1.0 - exp(-delta * (2.2 if flying else 3.2)))
	if flying:
		_floor_y = lerpf(_floor_y, p.y, 1.0 - exp(-delta * 7.0))
	elif target.is_on_floor():
		_floor_y = p.y
	elif p.y < _floor_y - 0.2:
		_floor_y = p.y
	elif p.y > _floor_y + 3.0:
		_floor_y = p.y - 3.0
	var hv := Vector3(target.velocity.x, 0.0, target.velocity.z)
	var want_lead := Vector3.ZERO
	if not showcase and indoor <= 0 and _vista_timer <= 0.0 and hv.length() > 1.2:
		want_lead = hv.limit_length(14.0) * 0.14
	_lead = _lead.lerp(want_lead, 1.0 - exp(-delta * 3.5))
	var goal := Vector3(p.x, _floor_y, p.z) + Vector3.UP * height + _lead
	var kh := 1.0 - exp(-delta * 10.0)
	var kv := 1.0 - exp(-delta * lerpf(4.0, 8.0, _fly))
	if _vista_timer > 0.0 and _vista_look != Vector3.INF:
		goal = _vista_look
		kh = 1.0 - exp(-delta * 2.5)
		kv = kh
	_focus = Vector3(lerpf(_focus.x, goal.x, kh), lerpf(_focus.y, goal.y, kv), lerpf(_focus.z, goal.z, kh))

	_manual_timer = maxf(0.0, _manual_timer - delta)
	_vista_timer = maxf(0.0, _vista_timer - delta)
	_recenter_t = maxf(0.0, _recenter_t - delta)
	_base_h_offset = lerpf(_base_h_offset, showcase_h_offset if showcase else 0.0, 1.0 - exp(-delta * 4.0))
	var sx := 0.0
	var sy := 0.0
	if _trauma > 0.0:
		_shake_t += delta
		var sh := _trauma * _trauma
		sx = (sin(_shake_t * 53.0) * 0.65 + cos(_shake_t * 31.0) * 0.35) * 0.18 * sh
		sy = (cos(_shake_t * 47.0) * 0.65 + sin(_shake_t * 29.0) * 0.35) * 0.14 * sh
		_trauma = maxf(0.0, _trauma - delta * 1.9)
	camera.h_offset = _base_h_offset + sx
	_base_v_offset = lerpf(_base_v_offset, showcase_v_offset if showcase else 0.0, 1.0 - exp(-delta * 4.0))
	camera.v_offset = _base_v_offset + sy
	var want_fov := SHOWCASE_FOV if showcase else (BASE_FOV + fov_boost + 3.0 * _fly + (7.0 if target._dash_t > 0.0 else 0.0) + clampf((hv.length() - 6.8) * 0.7, 0.0, 5.5))
	camera.fov = lerpf(camera.fov, want_fov, 1.0 - exp(-delta * 6.0))
	if showcase:
		if not _showcase_free and target.kitten:
			# Look at her face (the camera sits on her facing side).
			yaw = lerp_angle(yaw, target.kitten.rotation.y + 0.35, 1.0 - exp(-delta * 3.0))
			pitch = lerpf(pitch, -0.16, 1.0 - exp(-delta * 3.0))
	elif _recenter_t > 0.0 and target.kitten:
		yaw = lerp_angle(yaw, target.kitten.rotation.y + PI, 1.0 - exp(-delta * 8.0))
		pitch = lerpf(pitch, -0.3, 1.0 - exp(-delta * 6.0))
	elif _vista_timer > 0.0:
		yaw = lerp_angle(yaw, _vista_yaw, 1.0 - exp(-delta * 1.5))
		pitch = lerpf(pitch, -0.2, 1.0 - exp(-delta * 1.5))
		_want_len = lerpf(_want_len, distance + _vista_back, 1.0 - exp(-delta * 1.5))
	elif indoor > 0:
		if _manual_timer <= 0.0:
			pitch = lerpf(pitch, -0.42, 1.0 - exp(-delta * 2.0))
	elif _manual_timer <= 0.0:
		var hint := _landmark_yaw(p, hv)
		var swing := 0.0
		if not is_nan(hint):
			# It picks the swing up gently, however far round it has to go.
			swing = clampf(angle_difference(yaw, hint) * 2.2, -2.6, 2.6)
			pitch = lerpf(pitch, -0.32, 1.0 - exp(-delta * 1.5))
		elif hv.length() > 1.0:
			# Only follow when she's heading away from the camera.
			var cam_fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
			var away := clampf((hv.normalized().dot(cam_fwd) - 0.3) / 0.7, 0.0, 1.0)
			var behind := atan2(-hv.x, -hv.z)
			var rate := 0.9 * clampf(hv.length() / 6.5, 0.0, 1.0) * away
			if rate > 0.0:
				swing = angle_difference(yaw, behind) * rate
		if flying:
			# Up: a little more sky. Down: the spot she is coming down to.
			var tilt := -0.24 if target.velocity.y > 1.0 else lerpf(-0.30, -0.50, clampf(-target.velocity.y / 4.0, 0.0, 1.0))
			pitch = lerpf(pitch, tilt, 1.0 - exp(-delta * 0.9))
		elif not is_nan(race_pitch) and is_nan(hint):
			pitch = lerpf(pitch, race_pitch, 1.0 - exp(-delta * 2.5))
		_swing = lerpf(_swing, swing, 1.0 - exp(-delta * 9.0))
		yaw += _swing * delta
	if _manual_timer > 0.0 or showcase or indoor > 0 or _recenter_t > 0.0 or _vista_timer > 0.0:
		_swing = 0.0
	_reach_focus(p, delta)
	_apply()
	_keep_clear(delta)


## She pops onto a seat, a swing or a slide in an instant. Seen from here she glides there.
func _steady(p: Vector3, delta: float) -> Vector3:
	if target.activity != _was_doing:
		_was_doing = target.activity
		_popping = 0.12
	_popping -= delta
	var pop := p - _was_p
	_was_p = p
	if _popping > 0.0 and pop.length() > 0.6 and pop.length() < 6.0:
		_pop -= pop
	# (A critically damped spring back to nothing.)
	var w := 11.0
	var step := (_pop_speed + w * _pop) * delta
	var decay := exp(-w * delta)
	_pop_speed = (_pop_speed - w * step) * decay
	_pop = (_pop + step) * decay
	return p + _pop


func _reach_focus(p: Vector3, delta: float) -> void:
	var body := p + Vector3.UP * 0.62
	var free := 1.0
	if not open_air and is_inside_tree():
		_probe.transform = Transform3D(Basis.IDENTITY, body)
		_probe.motion = _focus - body
		free = get_world_3d().direct_space_state.cast_motion(_probe)[0]
	# (Twice over, so it neither starts nor stops with a jolt.)
	_free = lerpf(_free, free, 1.0 - exp(-delta * (17.0 if free < _free else 6.0)))
	_reach = lerpf(_reach, _free, 1.0 - exp(-delta * (17.0 if _free < _reach else 6.0)))
	global_position = body.lerp(_focus, _reach)


## How far the camera can go out from `at` towards `out` before it meets something solid.
func _clear_length(at: Vector3, out: Vector3) -> float:
	if open_air or not is_inside_tree():
		return INF
	var far := _want_len + 0.2
	_probe.transform = Transform3D(Basis.IDENTITY, at)
	_probe.motion = out * far
	var r := get_world_3d().direct_space_state.cast_motion(_probe)
	return INF if r[0] >= 0.999 else maxf(r[0] * far - 0.12, 0.3)


## How far the camera could stand back from her towards `out` (up to `most`) before
## it meets something solid. (The title menu looks for open ground with it.)
func room_towards(out: Vector3, most: float) -> float:
	if open_air or not is_inside_tree():
		return most
	_probe.transform = Transform3D(Basis.IDENTITY, global_position)
	_probe.motion = out * most
	return get_world_3d().direct_space_state.cast_motion(_probe)[0] * most


func _keep_clear(delta: float) -> void:
	if delta <= 0.0:
		return
	# How she and the view are moving just now.
	var ease := 1.0 - exp(-delta * 14.0)
	_move = _move.lerp((global_position - _was_at) / delta, ease)
	_turn = _turn.lerp(Vector2(pitch - _was_rot.x, angle_difference(_was_rot.y, yaw)) / delta, ease)
	_was_at = global_position
	_was_rot = Vector2(pitch, yaw)
	# The room there is now and in a moment, if it goes on like this.
	var goal := _want_len
	var run := 0
	var run_len := INF
	# (Standing still, the moment ahead looks like now: one look does.)
	var still := _move.length_squared() < 0.0025 and _turn.length_squared() < 0.0004
	var free := INF
	for k in STEPS + 1:
		var t := LOOK_AHEAD * float(k) / STEPS
		var dir := Basis.from_euler(Vector3(clampf(pitch + clampf(_turn.x * t, -0.4, 0.4), -1.2, 0.35), yaw + clampf(_turn.y * t, -0.7, 0.7), 0.0)).z
		if k == 0 or not still:
			free = _clear_length(global_position + _move * t, dir)
		if free < _want_len:
			run += 1
			run_len = minf(run_len, free)
			# (In the way at the far end of the look ahead: it may well stay.)
			if run > SLIPS_PAST or k == STEPS:
				goal = minf(goal, run_len)
		else:
			run = 0
			run_len = INF
	if goal < _goal_len - 0.01 or goal < _len:
		_room = 0.0
		_goal_len = goal
	else:
		# Room again: wait a moment (there may be another wall coming), then drift out.
		_room += delta
		if _room > 0.25:
			_goal_len = goal
	# A critically damped spring: quick on the way in, lazy on the way out.
	var w := 2.0 / (0.15 if _goal_len < _len else 0.55)
	var x := w * delta
	var decay := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var off := _len - _goal_len
	var tmp := (_len_speed + w * off) * delta
	var to := _goal_len + (off + tmp) * decay
	var quick := (_len_speed - w * tmp) * decay
	# (Never off like a shot, however sudden the wall.)
	if quick < _len_speed - 700.0 * delta:
		quick = _len_speed - 700.0 * delta
		to = _len + quick * delta
	_len_speed = quick
	_len = maxf(to, 0.3)
	var over := 0.0 if showcase or open_air else OVER * (1.0 - smoothstep(0.7, 2.2, _len))
	if over > 0.01:
		_probe.transform = Transform3D(Basis.IDENTITY, global_position + global_basis.z * _len)
		_probe.motion = Vector3.UP * over
		over *= get_world_3d().direct_space_state.cast_motion(_probe)[0]
	_over = lerpf(_over, over, 1.0 - exp(-delta * (14.0 if over < _over else 9.0)))
	_place()


func _place() -> void:
	if camera:
		camera.position = Vector3(0, 0, _len) + Vector3.UP.rotated(Vector3.RIGHT, -pitch) * _over
		camera.rotation.x = -0.42 * _over


func _apply() -> void:
	rotation = Vector3(pitch, yaw, 0.0)
	if _vista_timer <= 0.0:
		var want := minf(distance, 2.85) if indoor > 0 else distance + ride_distance + race_distance + 0.8 * _fly
		if showcase:
			want = showcase_distance
		var dt := get_physics_process_delta_time() if Engine.is_in_physics_frame() else get_process_delta_time()
		# Frame-rate independent (same feel at 60 and 120 Hz).
		_want_len = lerpf(_want_len, want, 1.0 - exp(-dt * 9.75))


## Yaw that puts the camera outside the nearest landmark, a little behind her motion.
func _landmark_yaw(p: Vector3, hv: Vector3) -> float:
	# The closest landmark she's climbing (a mini climb beside a big tower
	# mustn't be framed from the tower).
	var best: Landmark = null
	var best_d := INF
	var off := Vector3.ZERO
	for lm in get_tree().get_nodes_in_group("landmarks"):
		var l := lm as Landmark
		var o := Vector3(p.x - l.global_position.x, 0.0, p.z - l.global_position.z)
		# Height of the floor she last stood on, not of her jump: an ordinary hop
		# on the grass near the oak or a tower mustn't swing the camera round.
		var h := _floor_y - l.global_position.y
		if o.length() > l.camera_radius or h < 1.2 or h > l.climb_top + 3.0:
			continue
		if o.length() < best_d:
			best_d = o.length()
			best = l
			off = o
	if best and off.length() < best.roof_radius and _floor_y > best.global_position.y + best.climb_top:
		return best.roof_yaw
	if best:
		var out := off.normalized()
		var tangent := Vector3.UP.cross(out)
		var lead := clampf(hv.dot(tangent) / 4.0, -1.0, 1.0)
		if best.interior:
			# Climbing inside a hollow tower: follow from behind her along the
			# wall and a little in from it, so the view looks ahead up the
			# spiral (the next platforms) with the open middle off to one side.
			if not best.is_inside(p):
				return NAN
			var around := Vector3(-out.z, 0.0, out.x)
			if _spin == 0.0:
				var climb := best.get_node_or_null("ClimbPath") as ClimbPath
				_spin = float(climb.direction) if climb else 1.0
			# Out over the middle (a bridge, the last hops), or running across
			# rather than round: just follow behind her like anywhere else.
			if off.length() < best.wall_radius(0.0) * 0.55 or absf(hv.dot(out)) > absf(hv.dot(around)) + 1.0:
				return NAN
			# The path can turn back the other way round after a bridge.
			if absf(hv.dot(around)) > 2.0:
				_spin = signf(hv.dot(around))
			var fwd := around * _spin
			var chase := (-fwd * 0.77 - out * 0.64).normalized()
			return atan2(chase.x, chase.z)
		var dir := (out - tangent * lead * 0.45).normalized()
		return atan2(dir.x, dir.z)
	return NAN


func _handle_input(delta: float) -> void:
	var look := Vector2.ZERO
	var zoom := 1.0
	if controls:
		look = controls.consume_look()
		zoom = controls.consume_zoom()
		if controls.consume_recenter():
			recenter()
	if target != null and target.has_overlay_open():
		return
	if Input.is_action_just_pressed("cam_reset"):
		recenter()
	var keys_x := Input.get_axis("cam_left", "cam_right")
	if absf(keys_x) > 0.1:
		look.x += keys_x * 900.0 * delta
	if InputMap.has_action("cam_up") and InputMap.has_action("cam_down"):
		var keys_y := Input.get_axis("cam_up", "cam_down")
		if absf(keys_y) > 0.1:
			look.y += keys_y * 650.0 * delta
	var z_in := Input.get_action_strength("cam_zoom_in") if InputMap.has_action("cam_zoom_in") else 0.0
	var z_out := Input.get_action_strength("cam_zoom_out") if InputMap.has_action("cam_zoom_out") else 0.0
	var z_axis := z_out - z_in
	if absf(z_axis) > 0.1:
		zoom *= exp(z_axis * 1.1 * delta)
	if look != Vector2.ZERO:
		var sens := float(Game.get_setting("cam_sens", 1.0))
		yaw -= look.x * 0.0055 * sens
		pitch = clampf(pitch - look.y * 0.004 * sens, -1.15, 0.3)
		_manual_timer = 2.0
		_recenter_t = 0.0
		_showcase_free = showcase
	if zoom != 1.0:
		if showcase:
			showcase_distance = clampf(showcase_distance * zoom, 2.0, 5.5)
		else:
			distance = clampf(distance * zoom, min_distance, max_distance)


## Manual orbit and zoom used by full-screen overlays (e.g. Cat Creator) when
## TouchControls input is paused.
func orbit_manual(delta_px: Vector2, zoom_mult := 1.0) -> void:
	if delta_px != Vector2.ZERO:
		yaw -= delta_px.x * 0.0055
		pitch = clampf(pitch - delta_px.y * 0.004, -1.15, 0.3)
		_manual_timer = 2.0
		_recenter_t = 0.0
		_showcase_free = showcase
	if zoom_mult != 1.0:
		if showcase:
			showcase_distance = clampf(showcase_distance * zoom_mult, 2.0, 5.5)
		else:
			distance = clampf(distance * zoom_mult, min_distance, max_distance)
