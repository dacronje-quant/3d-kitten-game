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
## - It ignores the small hops of a jump and only follows big height changes.
## - A spring arm pulls it in front of solid world geometry (not platforms).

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
## Extra FOV applied during rides, boosts, or cannon flights.
var fov_boost := 0.0
## The wardrobe (outdoors): swing round to her front, close up, with her a
## little right of centre so the wardrobe panel on the left doesn't cover her.
var showcase := false:
	set(v):
		showcase = v
		_showcase_free = false
var showcase_distance := 3.8
var showcase_h_offset := -0.75
var _base_h_offset := 0.0
var _trauma := 0.0
var _shake_t := 0.0
var _showcase_free := false
var _recenter_t := 0.0

var _arm: SpringArm3D
var _focus := Vector3.ZERO
var _lead := Vector3.ZERO
var _floor_y := 0.0
var _manual_timer := 0.0
var _vista_timer := 0.0
var _vista_yaw := 0.0
## Inside a hollow tower: which way round she's been heading (+1 / -1).
var _spin := 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arm = SpringArm3D.new()
	_arm.collision_mask = Layers.WORLD
	var s := SphereShape3D.new()
	s.radius = 0.35
	_arm.shape = s
	_arm.spring_length = distance
	_arm.margin = 0.2
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.08
	camera.far = 1400.0
	_arm.add_child(camera)
	camera.current = true
	if target:
		_arm.add_excluded_object(target.get_rid())
		yaw = target.kitten.rotation.y + PI if target.kitten else 0.0
	snap_to_target()


func snap_to_target() -> void:
	if target == null:
		return
	_floor_y = target.global_position.y
	_lead = Vector3.ZERO
	_focus = target.global_position + Vector3.UP * height
	global_position = _focus
	_trauma = 0.0
	if camera:
		camera.h_offset = _base_h_offset
		camera.v_offset = 0.0
	_apply()


## Adds micro camera shake (0..1) that decays smoothly with quadratic falloff.
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


## Swing straight back behind her (double-tap the right side, or R).
func recenter() -> void:
	_recenter_t = 0.45
	_vista_timer = 0.0
	_manual_timer = 0.0


## Swing round to look out over the sea for a few seconds (after a treasure chest).
func vista(look_yaw: float, seconds := 4.0) -> void:
	_vista_yaw = look_yaw
	_vista_timer = seconds


func _process(delta: float) -> void:
	if target == null:
		return
	_handle_input(delta)
	var p := target.get_global_transform_interpolated().origin
	# Only follow height once she lands, falls below the last floor, or climbs far above it.
	if target.is_on_floor():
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
	var kv := 1.0 - exp(-delta * 4.0)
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
	camera.v_offset = sy
	var want_fov := SHOWCASE_FOV if showcase else (BASE_FOV + fov_boost + (7.0 if target._dash_t > 0.0 else 0.0) + clampf((hv.length() - 6.8) * 0.7, 0.0, 5.5))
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
		_arm.spring_length = lerpf(_arm.spring_length, distance + 2.5, 1.0 - exp(-delta * 1.5))
	elif indoor > 0:
		if _manual_timer <= 0.0:
			pitch = lerpf(pitch, -0.42, 1.0 - exp(-delta * 2.0))
	elif _manual_timer <= 0.0:
		var hint := _landmark_yaw(p, hv)
		if not is_nan(hint):
			yaw = lerp_angle(yaw, hint, 1.0 - exp(-delta * 2.2))
			pitch = lerpf(pitch, -0.32, 1.0 - exp(-delta * 1.5))
		elif hv.length() > 1.0:
			# Only follow when she's heading away from the camera.
			var cam_fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
			var away := clampf((hv.normalized().dot(cam_fwd) - 0.3) / 0.7, 0.0, 1.0)
			var behind := atan2(-hv.x, -hv.z)
			var rate := 0.9 * clampf(hv.length() / 6.5, 0.0, 1.0) * away
			if rate > 0.0:
				yaw = lerp_angle(yaw, behind, 1.0 - exp(-delta * rate))
	global_position = _focus
	_apply()


func _apply() -> void:
	rotation = Vector3(pitch, yaw, 0.0)
	if _vista_timer <= 0.0:
		var want := minf(distance, 2.85) if indoor > 0 else distance + ride_distance
		if showcase:
			want = showcase_distance
		var dt := get_physics_process_delta_time() if Engine.is_in_physics_frame() else get_process_delta_time()
		# Frame-rate independent (same feel at 60 and 120 Hz).
		_arm.spring_length = lerpf(_arm.spring_length, want, 1.0 - exp(-dt * 9.75))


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
