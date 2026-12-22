class_name KittenPlayer
extends CharacterBody3D
## The player kitten: a forgiving, kid-friendly platformer controller.
##
## - Moves relative to the camera with a floating thumbstick, keys or a gamepad.
## - Jump arcs come from MoveMetrics (the same numbers ClimbPath builds with):
##   coyote time, jump buffering, short hops on release, heavier falls.
## - Gentle ledge assist pops her up onto ledges she only just misses.
## - Bouncy mushrooms launch her; moving leaves carry her.
## - With wings on she flies (see FairyFlight).
## - No game over: deep water brings a sea friend to ride (or sparkles her back
##   to shore), and after a big drop below a lit lantern the action button
##   offers a trip back up (never forced).

signal respawned
signal meowed
signal emoted(emote_id: String)
## She walked into deep water (the world can offer a ride instead of a respawn).
signal deep_water

@export var metrics: MoveMetrics
@export var breed: KittenBreed
@export var controls: TouchControls
@export var camera: FollowCamera
@export var sea_level := 0.0

var kitten: Kitten
## When true, `ai_move` (world direction * 0..1) and `ai_jump` drive her instead of input.
var ai_active := false
var ai_move := Vector3.ZERO
var ai_jump := false
## One-shot "tap the action button" for tests and bots.
var ai_action := false

## The activity she is doing (swing, slide, bed...), or null for normal play.
var activity: Interactable
## Falls below this height respawn her too (floating islands set it).
var void_level := -INF
## Returns true if it took care of her in deep water (a dolphin ride).
var water_rescue: Callable

var checkpoint: Checkpoint
var last_safe := Transform3D.IDENTITY
var falls := 0
## Seconds left on the "back to the lantern?" offer after a big drop below a
## lit lantern. She is never sent back on her own: the action button shows
## a lantern and she can tap it, or just walk away (a few metres from where
## she landed, or starting something else, gives the button back to Dash).
var return_offer := 0.0
const RETURN_OFFER_TIME := 10.0
const RETURN_OFFER_WALK := 5.0
var _offer_from := Vector3.ZERO
## When she last bounced on a trampoline or pushed a roundabout: critters that
## want to see her play count that.
var played_at := -10.0

var _coyote := 0.0
# Island abilities (unlocked by island chests; see Island.reward_flag).
const DASH_SPEED := 11.0
const DASH_TIME := 0.22
const GLIDE_FALL := 1.8
## Leaf Glide opens on its own (jump still held, or always in Easy Mode) only once
## she has dropped this far below the top of her jump: a hop from one platform to
## the next never floats. A fresh tap of jump in the air opens it any time.
const GLIDE_AUTO_DROP := 3.2
var _flutters := 0
## Tapped jump again in the air (not the jump itself, nor a flutter): the leaf
## opens while she falls and keeps jump held.
var _glide_armed := false
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_used := false
var _dash_dir := Vector3.ZERO
var _gliding := false
## When true (during Paw Prix obstacle courses), island unlock powers
## (Pounce Dash, Fairy Flutter, Leaf Glide) are temporarily paused.
var race_base_moves_only := false
var flight: FairyFlight
## How far she is in her flying pose, for tilting round her middle (not her paws).
var _fly_k := 0.0
var _knockback_invuln := 0.0
var _leaf: Node3D
var _buffer := 0.0
var _jump_held := false
var _jumping := false
var _was_on_floor := true
var _air_peak_y := 0.0
var _idle := 0.0
var _safe_timer := 0.0
## Seconds she has been pinned: trying to move, yet not moving at all (see _unwedge).
var _wedge_t := 0.0
## How many times she has been popped free (tests read this).
var unwedges := 0
var _land_squash := 0.0
var _jump_stretch := 0.0
var _bank := 0.0
var _slope_pitch := 0.0
var _last_step_half := -1
var _rainbow: CPUParticles3D       # behind a galloping kittycorn
## What Kittycorn's magic takes off.
const MAGIC_SLOTS: Array[String] = ["hat", "coat", "neck", "paws"]
var _skid_cd := 0.0
var _yaw := 0.0
var _shadow: MeshInstance3D
var _ring := 0.0
var _wade_ripple: MeshInstance3D
var _sparkle: CPUParticles3D
var _dust: CPUParticles3D
var _celebrate := 0.0
var _nearby: Array[Interactable] = []
var _prompt: MeshInstance3D
var _flip_t := 0.0
var _flip_len := 0.0
var _activity_cooldown := 0.0
var _overlay_block_t := 0.0
## Frames to ignore the stale floor state after an activity launched her.
var _air_frames := 0
## Seconds a launch (swing, slide, cannon) keeps its speed in the air.
var _momentum := 0.0
## Velocity-based race zone state (latch timers prevent 1-frame flickers from physics order).
var _ice_t := 0.0
var _slow_t := 0.0
var _slow_mult := 1.0
var _zone_speed_cap := 0.0
var _zone_boost_t := 0.0
var _scale := 1.0
var _size_timer := 0.0
var _size_tween: Tween
var active_emote := ""
var _emote_layer: CanvasLayer
var _emote_wheel: EmoteWheel
var _map_layer: CanvasLayer
var _map_ui: WorldMapUI
var _settings_layer: CanvasLayer
var _settings_ui: SettingsUI
var _book_layer: CanvasLayer
var _book_ui: CritterBookUI
var _emote_hearts: CPUParticles3D


func _ready() -> void:
	add_to_group("player")
	if metrics == null:
		metrics = MoveMetrics.new()
	setup_input_actions()
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD | Layers.PLATFORM
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.35
	floor_constant_speed = true
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_ADD_UPWARD_VELOCITY
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = metrics.capsule_radius
	cap.height = metrics.capsule_height
	cs.shape = cap
	cs.position.y = metrics.capsule_height * 0.5
	add_child(cs)

	kitten = Kitten.new()
	kitten.name = "Kitten"
	if breed == null:
		breed = Game.load_player_breed()
	kitten.breed = breed
	kitten.fur_quality = 1 if OS.has_feature("mobile") else 2
	kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE
	add_child(kitten)
	kitten.rebuilt.connect(_dress)
	Game.outfit_changed.connect(_on_outfit_changed)
	set_meta("coat", str(Game.equipped.get("coat", "")))
	if not _apply_coat():
		_dress()
	_yaw = rotation.y
	rotation = Vector3.ZERO
	kitten.rotation.y = _yaw

	_build_shadow()
	_build_wade_ripple()
	_build_sparkle()
	_build_dust()
	_build_prompt()
	_emote_hearts = Seat.make_hearts()
	add_child(_emote_hearts)
	flight = FairyFlight.new()
	flight.name = "Flight"
	add_child(flight)
	last_safe = global_transform


## Adds the keyboard and gamepad actions if the project doesn't define them.
static func setup_input_actions() -> void:
	# Keys are plain ints; gamepad sticks are [axis, dir]; gamepad buttons are
	# {"pad": button} (Space, M and F are small ints too, so they can't be
	# told apart from button numbers by value).
	var defs := {
		"move_left": [KEY_A, KEY_LEFT, [JOY_AXIS_LEFT_X, -1.0]],
		"move_right": [KEY_D, KEY_RIGHT, [JOY_AXIS_LEFT_X, 1.0]],
		"move_forward": [KEY_W, KEY_UP, [JOY_AXIS_LEFT_Y, -1.0]],
		"move_back": [KEY_S, KEY_DOWN, [JOY_AXIS_LEFT_Y, 1.0]],
		"cam_left": [KEY_Q, [JOY_AXIS_RIGHT_X, -1.0]],
		"cam_right": [KEY_E, [JOY_AXIS_RIGHT_X, 1.0]],
		"cam_up": [[JOY_AXIS_RIGHT_Y, -1.0]],
		"cam_down": [[JOY_AXIS_RIGHT_Y, 1.0]],
		"cam_zoom_out": [[JOY_AXIS_TRIGGER_LEFT, 1.0]],
		"cam_zoom_in": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]],
		"cam_reset": [KEY_R, {"pad": JOY_BUTTON_RIGHT_STICK}],
		"jump": [KEY_SPACE, {"pad": JOY_BUTTON_A}],
		"cancel": [KEY_ESCAPE, {"pad": JOY_BUTTON_B}],
		"dash": [{"pad": JOY_BUTTON_B}, {"pad": JOY_BUTTON_RIGHT_SHOULDER}],
		"meow": [KEY_M, {"pad": JOY_BUTTON_Y}],
		"interact": [KEY_F, KEY_ENTER, {"pad": JOY_BUTTON_X}],
		"wardrobe": [KEY_TAB, KEY_B, {"pad": JOY_BUTTON_DPAD_DOWN}],
		"emote": [KEY_G, {"pad": JOY_BUTTON_LEFT_SHOULDER}],
		"map": [KEY_I, {"pad": JOY_BUTTON_DPAD_UP}, {"pad": JOY_BUTTON_START}],
		"critters": [KEY_C],
		"day_night": [KEY_T, {"pad": JOY_BUTTON_DPAD_LEFT}],
		"settings": [KEY_O, {"pad": JOY_BUTTON_BACK}],
		"help": [KEY_H, KEY_F1, {"pad": JOY_BUTTON_DPAD_RIGHT}],
		"walk": [KEY_SHIFT, {"pad": JOY_BUTTON_LEFT_STICK}],
	}
	for action in defs:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for d in defs[action]:
			var ev: InputEvent
			if d is Array:
				var j := InputEventJoypadMotion.new()
				j.axis = d[0]
				j.axis_value = d[1]
				ev = j
			elif d is Dictionary:
				var b := InputEventJoypadButton.new()
				b.button_index = d.pad
				ev = b
			else:
				var k := InputEventKey.new()
				k.physical_keycode = d
				ev = k
			InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------------------
# Movement
# ---------------------------------------------------------------------------

func _wish() -> Vector3:
	if ai_active:
		return ai_move.limit_length(1.0)
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if controls and controls.move.length() > v.length():
		v = controls.move
	if Input.is_action_pressed("walk"):
		v *= 0.45
	var yaw := camera.yaw if camera else 0.0
	return Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, yaw)


func _jump_input() -> bool:
	if ai_active:
		return ai_jump
	return Input.is_action_pressed("jump") or (controls != null and controls.jump_held)


func has_overlay_open() -> bool:
	return (_emote_wheel != null and is_instance_valid(_emote_wheel)) \
		or (_map_ui != null and is_instance_valid(_map_ui)) \
		or (_settings_ui != null and is_instance_valid(_settings_ui)) \
		or (_book_ui != null and is_instance_valid(_book_ui)) \
		or SchoolArena.is_victory_open() \
		or RaceArena.is_podium_open()


func _cancel_input() -> bool:
	return not ai_active and InputMap.has_action("cancel") and Input.is_action_just_pressed("cancel")


func _dash_input() -> bool:
	return not ai_active and InputMap.has_action("dash") and Input.is_action_just_pressed("dash")


func _physics_process(delta: float) -> void:
	var m := metrics
	MeshKit.foliage_material().set_shader_parameter("player_pos", global_position)
	_activity_cooldown = maxf(0.0, _activity_cooldown - delta)
	_overlay_block_t = maxf(0.0, _overlay_block_t - delta)
	_knockback_invuln = maxf(0.0, _knockback_invuln - delta)
	_ice_t = maxf(0.0, _ice_t - delta)
	_slow_t = maxf(0.0, _slow_t - delta)
	if _slow_t <= 0.0:
		_slow_mult = 1.0
	_zone_boost_t = maxf(0.0, _zone_boost_t - delta)
	if _zone_boost_t <= 0.0:
		_zone_speed_cap = move_toward(_zone_speed_cap, 0.0, 14.0 * delta)
	if _size_timer > 0.0:
		_size_timer -= delta
		if _size_timer <= 0.0 and absf(_scale - 1.0) > 0.02:
			set_size_effect(1.0, 0.0)
	if has_overlay_open():
		_jump_held = false
		if activity is Dolphin:
			# Out at sea on a sea friend: it waits, bobbing, with her on its back.
			(activity as Dolphin).idle(self, delta)
			_update_shadow()
			return
		velocity.x = move_toward(velocity.x, 0.0, m.ground_decel * delta)
		velocity.z = move_toward(velocity.z, 0.0, m.ground_decel * delta)
		if flight.on:
			# She waits in the air.
			velocity.y = move_toward(velocity.y, 0.0, 20.0 * delta)
			move_and_slide()
		elif not is_on_floor():
			velocity.y = maxf(velocity.y - m.gravity_fall() * delta, -m.terminal_speed)
			move_and_slide()
		_animate(delta, Vector3.ZERO)
		_update_shadow()
		return
	var blocked := _overlay_block_t > 0.0
	var copy_game := SchoolArena.is_copy_game_active()
	var race_lock := RaceArena.is_countdown_locked()
	var in_race := RaceArena.is_active()
	var wish := Vector3.ZERO if race_lock else _wish()
	var held := false if (blocked or copy_game or race_lock) else _jump_input()
	var pressed := held and not _jump_held
	_jump_held = held
	var action := false if (blocked or copy_game or race_lock) else _action_input()
	var cancel := false if (blocked or copy_game or race_lock) else _cancel_input()
	var dash := false if (blocked or copy_game or race_lock) else _dash_input()
	if not blocked and not copy_game and not in_race and _wardrobe_input():
		close_emote_wheel()
		close_world_map()
		close_settings()
		close_critter_book()
		if activity is WardrobeSpot:
			end_activity()
		else:
			open_wardrobe()
	if not blocked and not copy_game and not in_race and _emote_input() and activity == null:
		close_world_map()
		close_settings()
		close_critter_book()
		toggle_emote_wheel()
	if not blocked and not copy_game and not in_race and _map_input() and _menus_ok():
		close_emote_wheel()
		close_settings()
		close_critter_book()
		toggle_world_map()
	if not blocked and not copy_game and not in_race and _settings_input() and _menus_ok():
		close_emote_wheel()
		close_world_map()
		close_critter_book()
		toggle_settings()
	if not blocked and not copy_game and not in_race and _book_input() and _menus_ok():
		close_emote_wheel()
		close_world_map()
		close_settings()
		toggle_critter_book()
	if not blocked and _day_night_input() and not (activity != null and activity.is_menu):
		var dn := get_tree().get_first_node_in_group("day_night") as DayNight
		if dn:
			dn.cycle()
			Sfx.play("chime", global_position, 1.25, -4.0)
			if controls:
				controls.queue_redraw()
	if activity:
		_drive_activity(delta, pressed, action, cancel)
		return
	if active_emote != "" and (wish.length() > 0.15 or pressed or action or dash):
		clear_emote()
	if action:
		var it := best_interactable()
		if it and start_activity(it):
			_drive_activity(0.0, false, false, false)
			return
		if it == null and can_return_to_lantern():
			return_to_lantern()
			return
		if it == null and can_dash():
			_start_dash()
	elif dash and can_dash():
		_start_dash()
	var easy := Game.is_easy_mode()
	if pressed:
		_buffer = 0.22 if easy else m.jump_buffer
	_buffer = maxf(0.0, _buffer - delta)

	var on_floor := is_on_floor() and _air_frames <= 0
	_air_frames -= 1
	_coyote = (0.26 if easy else m.coyote_time) if on_floor else maxf(0.0, _coyote - delta)
	_momentum = 0.0 if on_floor else maxf(0.0, _momentum - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	if on_floor:
		_flutters = 0
		_dash_used = false
		_glide_armed = false

	# Horizontal: speed scales with how far the stick is pushed.
	var mag := wish.length()
	var top := m.ground_run_speed if on_floor else m.run_speed
	if _slow_t > 0.0:
		top *= _slow_mult
	if _zone_boost_t > 0.0 or _momentum > 0.0:
		top += _zone_speed_cap
	var target := wish.normalized() * lerpf(0.0, top, smoothstep(0.0, 1.0, mag)) if mag > 0.05 else Vector3.ZERO
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var accel := m.ground_accel if on_floor else m.air_accel
	if on_floor:
		if _ice_t > 0.0:
			accel = 5.0 if target.length() < hv.length() else 7.5
		elif target.length() < hv.length():
			accel = m.ground_decel
	if _momentum > 0.0:
		# Flying off a swing or a slide: keep the speed, the stick only steers.
		target = hv if mag < 0.05 else wish.normalized() * maxf(hv.length(), (m.run_speed + _zone_speed_cap) * mag)
		accel = m.air_accel * 0.4
	hv = hv.move_toward(target, accel * delta)
	if _dash_t > 0.0:
		_dash_t -= delta
		hv = _dash_dir * DASH_SPEED
		if _dash_t <= 0.0:
			_momentum = 0.35

	# Vertical.
	var vy := velocity.y
	if not on_floor:
		var g := m.gravity_up() if (vy > 0.0) else m.gravity_fall()
		if absf(vy) < m.apex_vel and not _gliding:
			g *= m.apex_gravity_mult
		vy = maxf(vy - g * delta, -m.terminal_speed)
		if _jumping and vy > 0.0 and not held:
			vy *= m.jump_cut
			_jumping = false
	var hop := false
	if _buffer > 0.0 and _coyote > 0.0 and vy < m.jump_velocity():
		hop = true
		vy = m.jump_velocity()
		_buffer = 0.0
		_coyote = 0.0
		_jumping = true
		_jump_stretch = 1.0
		on_floor = false
		_emit_dust(0.65, _detect_surface())
	elif pressed and not on_floor and _coyote <= 0.0 and _flutters < 1 and not flight.can_fly() and Game.has_flag("ability_flutter") and not race_base_moves_only:
		# Fairy Flutter: one sparkly extra hop in the air.
		vy = m.jump_velocity() * 0.85
		_flutters += 1
		_buffer = 0.0
		_jumping = true
		_jump_stretch = 0.85
		_sparkle.global_position = global_position + Vector3.UP * 0.4
		_sparkle.restart()
		Sfx.play("sparkle", global_position, 1.5, -4.0)
		Game.rumble(0.22, 0.0, 0.08)
	if _dash_t > 0.0:
		vy = maxf(vy, 0.6)
	# Leaf Glide: tap jump again in the air (a flutter counts) and keep it held to
	# float gently down. Holding jump from the take-off doesn't open it, so a hop
	# onto the next platform keeps its normal arc; only a long drop opens it by
	# itself (and in Easy Mode with jump let go too).
	if pressed and not on_floor and not hop:
		# (Not a tap just before landing: that's the next jump, buffered.)
		_glide_armed = not _ground_below(1.3)
	var dropped := _air_peak_y - global_position.y > GLIDE_AUTO_DROP
	var auto_glide := easy and dropped and vy < -2.2
	var flying := flight.update(delta, held, pressed and not hop, on_floor, vy)
	if flying:
		_jumping = false
		_buffer = 0.0
		_dash_used = false
		if _dash_t <= 0.0:
			hv = flight.steer(Vector3(velocity.x, 0.0, velocity.z), wish, delta)
		vy = flight.lift(velocity.y, mag, delta)
	var glide := not flying and not on_floor and ((held and (_glide_armed or dropped)) or auto_glide) and vy < 0.0 and _dash_t <= 0.0 and Game.has_flag("ability_glide") and not race_base_moves_only
	if glide:
		vy = maxf(vy, -GLIDE_FALL)
	_set_gliding(glide)
	velocity = Vector3(hv.x, vy, hv.z)

	move_and_slide()
	_check_wedged(delta)
	_push_bodies(hv)
	var under := floor_collider()
	if under and under.has_method("on_stood"):
		under.on_stood(self)

	if flying and flight.rising:
		# (Brushing the ground on her way up isn't landing.)
		_was_on_floor = false
		_air_peak_y = global_position.y
		_after_move(delta, wish)
		return
	if not is_on_floor():
		_ledge_assist(hv)
		_air_peak_y = global_position.y + 0.5 if flying else maxf(_air_peak_y, global_position.y)

	if is_on_floor() and not _was_on_floor:
		_on_landed()
	_was_on_floor = is_on_floor()
	if is_on_floor():
		_jumping = false
		_air_peak_y = global_position.y
	_after_move(delta, wish)


func _after_move(delta: float, wish: Vector3) -> void:
	_safety(delta)
	_animate(delta, wish)
	_update_shadow()
	_update_wade_ripple()
	_update_prompt()
	_auto_start()


## Pounce Dash (Action with nothing to use): a quick forward burst, once per
## jump, with a short cooldown on the ground.
func can_dash() -> bool:
	return not race_base_moves_only and Game.has_flag("ability_dash") and activity == null and not _dash_used and _dash_cd <= 0.0


## Soft foam boing! knockback used by Paw Prix bumpers, sweepers, and rollers.
func apply_knockback(impulse: Vector3, tumble := true) -> void:
	if activity != null or _knockback_invuln > 0.0:
		return
	_knockback_invuln = 0.45
	velocity = impulse
	_momentum = 0.42
	_air_frames = 2
	_jumping = false
	_land_squash = 0.85
	if tumble and impulse.y > 2.5:
		flip(0.42)
	if kitten:
		kitten.set_face(Kitten.Face.SURPRISED, 0.85)
	if _sparkle:
		_sparkle.global_position = global_position + Vector3.UP * 0.45
		_sparkle.restart()
	Sfx.play("boing", global_position, randf_range(0.92, 1.14))
	Game.rumble(0.26, 0.34, 0.10)
	if camera:
		camera.add_trauma(0.20)


## Smoothly accelerates along `dir` from RaceObstacles.RaceZone boost pads.
func apply_zone_boost(dir: Vector3, power: float, preserve_momentum := 0.40) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() <= 0.001:
		return
	d = d.normalized()
	var delta := get_physics_process_delta_time()
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var cur_along := hv.dot(d)
	var target_along := maxf(cur_along, metrics.run_speed + power)
	var next_along := move_toward(cur_along, target_along, 36.0 * delta)
	hv += d * (next_along - cur_along)
	velocity.x = hv.x
	velocity.z = hv.z
	_zone_speed_cap = maxf(_zone_speed_cap, maxf(0.0, power))
	_zone_boost_t = 0.14
	_momentum = maxf(_momentum, preserve_momentum)


## Low-friction icy surface with downhill push from RaceObstacles.RaceZone.
func apply_zone_ice(slope_dir: Vector3, push: float) -> void:
	var d := Vector3(slope_dir.x, 0.0, slope_dir.z)
	if d.length() <= 0.001:
		return
	d = d.normalized()
	_ice_t = 0.12
	_zone_speed_cap = maxf(_zone_speed_cap, maxf(0.0, push))
	_zone_boost_t = 0.14
	_momentum = maxf(_momentum, 0.45)
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	hv += d * push * 1.35 * get_physics_process_delta_time()
	hv = hv.limit_length(metrics.run_speed + maxf(0.0, push))
	velocity.x = hv.x
	velocity.z = hv.z


## Continuous horizontal push from RaceObstacles.RaceZone wind fans.
func apply_zone_wind(dir: Vector3, power: float) -> void:
	if activity != null:
		return
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() <= 0.001:
		return
	d = d.normalized()
	var push := d * power * 2.4 * get_physics_process_delta_time()
	velocity.x += push.x
	velocity.z += push.z


## Temporary speed multiplier from RaceObstacles.RaceZone wading water or bog.
func apply_zone_slow(mult: float) -> void:
	_slow_t = 0.12
	_slow_mult = minf(_slow_mult, clampf(mult, 0.3, 1.0))


func _start_dash() -> void:
	_dash_dir = facing()
	_dash_t = DASH_TIME
	_dash_cd = 0.5
	_jump_stretch = 0.75
	if not is_on_floor():
		_dash_used = true
	_sparkle.global_position = global_position + Vector3.UP * 0.4
	_sparkle.restart()
	Sfx.play("swoosh", global_position, 1.6, -2.0)
	Game.rumble(0.35, 0.25, 0.11)
	if camera:
		camera.add_trauma(0.18)


## True if there's something to land on within `depth` metres under her paws.
func _ground_below(depth: float) -> bool:
	var from := global_position + Vector3.UP * 0.1
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (depth + 0.1), Layers.WORLD | Layers.PLATFORM, [get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _set_gliding(on: bool) -> void:
	if on == _gliding:
		return
	_gliding = on
	if on and _leaf == null:
		_leaf = Node3D.new()
		var mk := MeshKit.new()
		var green := Color(0.45, 0.78, 0.35)
		mk.sphere(Transform3D(Basis.from_scale(Vector3(1.0, 0.12, 1.4)), Vector3.ZERO), 0.55, green, 4, 10)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.35, 0)), Vector3(0.05, 0.7, 0.05), Color(0.4, 0.3, 0.2))
		var mi := MeshInstance3D.new()
		mi.mesh = mk.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_leaf.add_child(mi)
		_leaf.position = Vector3(0, 1.45, 0)
		add_child(_leaf)
	if _leaf:
		_leaf.visible = on
	if on:
		Sfx.play("swoosh", global_position, 0.7, -10.0)


func _on_landed() -> void:
	_cancel_flip()
	_jump_stretch = 0.0
	# A big drop from up by a lit lantern: offer (never force) a trip back up.
	if checkpoint and is_instance_valid(checkpoint):
		var cp_y := checkpoint.global_position.y
		if _air_peak_y > cp_y - 1.5 and global_position.y < cp_y - 6.0:
			return_offer = RETURN_OFFER_TIME
			_offer_from = global_position
	var plat := floor_collider()
	if plat and plat.has_method("is_bouncy") and plat.is_bouncy():
		var h: float = plat.bounce_for(self) if plat.has_method("bounce_for") else plat.bounce()
		if h > 0.0:
			velocity.y = metrics.velocity_for_height(h)
			played_at = Time.get_ticks_msec() / 1000.0
			_jumping = false
			global_position.y += 0.05
			_land_squash = 1.0
			if not plat.has_method("bounce_for"):
				Sfx.play("boing", global_position, randf_range(0.95, 1.1))
				Game.rumble(0.25, 0.35, 0.10)
				if camera:
					camera.add_trauma(0.24)
			return
	var fall := _air_peak_y - global_position.y
	_land_squash = clampf(fall / 4.0, 0.25, 1.0)
	GrassCarpet.thump(global_position, clampf(fall / 3.0, 0.3, 1.0))
	var surf := _detect_surface()
	Sfx.play("land_soft", global_position, randf_range(0.92, 1.08), clampf(-16.0 + fall * 1.4, -16.0, -5.0))
	Sfx.play("step_" + surf, global_position, 0.85, -13.0)
	_emit_dust(clampf(fall / 3.5, 0.5, 1.25), surf)
	if fall > 3.5:
		Game.rumble(0.18, 0.25, 0.07)
	if fall > 4.0 and camera:
		camera.add_trauma(clampf((fall - 3.5) / 14.0, 0.12, 0.24))


## The body she is standing on (null in the air).
func floor_collider() -> Object:
	if not is_on_floor():
		return null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().dot(up_direction) > 0.6:
			return c.get_collider()
	return null


func _ledge_assist(hv: Vector3) -> void:
	if not is_on_wall() or velocity.y > 2.0 or hv.length() < 0.5:
		return
	var fwd := hv.normalized()
	var space := get_world_3d().direct_space_state
	var assist_h := metrics.ledge_assist_height * (1.45 if Game.is_easy_mode() else 1.0)
	var top := global_position + fwd * (metrics.capsule_radius + 0.25) + Vector3.UP * (assist_h + 0.2)
	var q := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * (assist_h + 0.25), collision_mask, [get_rid()])
	var hit := space.intersect_ray(q)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
		return
	var land: Vector3 = hit.position
	if land.y <= global_position.y + 0.05:
		return
	# Room for her body on top?
	var shape := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = metrics.capsule_radius * 0.9
	shape.shape = s
	shape.transform = Transform3D(Basis.IDENTITY, land + Vector3.UP * (metrics.capsule_radius + 0.05))
	shape.collision_mask = collision_mask
	shape.exclude = [get_rid()]
	if not space.intersect_shape(shape, 1).is_empty():
		return
	global_position = Vector3(land.x, land.y + 0.02, land.z) - fwd * 0.05
	velocity = Vector3(hv.x * 0.5, 0.0, hv.z * 0.5)


# ---------------------------------------------------------------------------
# Safety net
# ---------------------------------------------------------------------------

func set_checkpoint(cp: Checkpoint) -> void:
	checkpoint = cp


func clear_checkpoint() -> void:
	checkpoint = null
	return_offer = 0.0


## True while the "back to the lantern" button is on offer.
func can_return_to_lantern() -> bool:
	return return_offer > 0.0 and activity == null and checkpoint != null and is_instance_valid(checkpoint)


## Sparkle back up to the last lantern she lit (only when she asks).
func return_to_lantern() -> void:
	if not can_return_to_lantern():
		return
	return_offer = 0.0
	falls -= 1  # Her choice, not a fall (respawn() counts one back).
	respawn(checkpoint.respawn_transform())
	Sfx.play("chime", global_position, 1.3, -4.0)


func _safety(delta: float) -> void:
	return_offer = maxf(0.0, return_offer - delta)
	if return_offer > 0.0 and Vector2(global_position.x - _offer_from.x, global_position.z - _offer_from.z).length() > RETURN_OFFER_WALK:
		return_offer = 0.0  # She walked off to do something else.
	if is_on_floor():
		_safe_timer -= delta
		var col := floor_collider()
		var plat := col as ClimbPlatform
		# Not on movers, nor pads that crumble or blink away under her.
		var still := plat == null or (plat.travel == Vector3.ZERO and plat.style != ClimbPlatform.Style.CRUMBLE and plat.style != ClimbPlatform.Style.BLINK)
		if _safe_timer <= 0.0 and still and global_position.y > sea_level + 0.25:
			last_safe = Transform3D(Basis.IDENTITY, global_position)
			_safe_timer = 0.4
	if global_position.y < sea_level - 0.5 and water_rescue.is_valid() and water_rescue.call(self):
		return
	if global_position.y < sea_level - 0.9:
		deep_water.emit()
		respawn(last_safe)
		Sfx.play("splash", global_position)
		return
	if global_position.y < void_level and not flight.on:
		respawn(last_safe)
		return
	if checkpoint and not is_instance_valid(checkpoint):
		checkpoint = null
		return_offer = 0.0
	# (No automatic trip back to the lantern: jumping off a climb to go and do
	# something else is allowed. See return_offer.)


## Pinned in a crease of collision (a physics snag): the body still "wants" to
## move fast, but its real motion is zero. Pushing into a wall does not count,
## because move_and_slide already strips the blocked part of the velocity.
func _check_wedged(delta: float) -> void:
	if activity == null and velocity.length() > 2.0 and get_real_velocity().length() < 0.05:
		_wedge_t += delta
		if _wedge_t > 0.45:
			_wedge_t = 0.0
			_unwedge()
	else:
		_wedge_t = 0.0


## True when her capsule (a touch smaller, lifted off the floor) fits at `feet`.
func _clear_at(feet: Vector3) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = metrics.capsule_radius * 0.9
	cap.height = maxf(metrics.capsule_height * 0.9, cap.radius * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (metrics.capsule_height * 0.5 + 0.06))
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Pops her free: the nearest clear spot a little up and out, else her last safe spot.
func _unwedge() -> void:
	unwedges += 1
	var out := get_floor_normal() if is_on_floor() else Vector3.UP
	out.y = 0.0
	out = out.normalized() if out.length() > 0.05 else Vector3.ZERO
	for off: Vector3 in [Vector3.UP * 0.35, Vector3.UP * 0.35 + out * 0.45, Vector3.UP * 0.7 + out * 0.8,
			Vector3.UP * 1.1, Vector3.UP * 0.9 + out * 1.4]:
		if _clear_at(global_position + off):
			global_position += off
			velocity = Vector3(0.0, 2.0, 0.0) + out * 1.5
			_sparkle.global_position = global_position + Vector3.UP * 0.3
			_sparkle.restart()
			Sfx.play("boing", global_position, 1.3, -6.0)
			return
	respawn(last_safe)


func respawn(xf: Transform3D) -> void:
	if activity:
		end_activity()
	flight.stop()
	falls += 1
	_sparkle.global_position = global_position + Vector3.UP * 0.5
	_sparkle.restart()
	global_position = xf.origin
	reset_physics_interpolation()
	if _shadow:
		_shadow.reset_physics_interpolation()
	velocity = Vector3.ZERO
	_ice_t = 0.0
	_slow_t = 0.0
	_slow_mult = 1.0
	_zone_boost_t = 0.0
	_zone_speed_cap = 0.0
	_air_peak_y = xf.origin.y
	if camera:
		camera.snap_to_target()
	kitten.scale = Vector3.ONE * 0.01
	var tw := create_tween()
	tw.tween_property(kitten, "scale", Vector3.ONE * MoveMetrics.KITTEN_SCALE * _scale, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	respawned.emit()


## Teleports without counting a fall (used by tests and screenshots).
func place_at(p: Vector3, face_yaw := NAN) -> void:
	global_position = p
	reset_physics_interpolation()
	if _shadow:
		_shadow.reset_physics_interpolation()
	velocity = Vector3.ZERO
	_ice_t = 0.0
	_slow_t = 0.0
	_slow_mult = 1.0
	_zone_boost_t = 0.0
	_zone_speed_cap = 0.0
	flight.stop()
	_air_peak_y = p.y
	last_safe = Transform3D(Basis.IDENTITY, p)
	if not is_nan(face_yaw):
		_yaw = face_yaw
		kitten.rotation.y = _yaw
	if camera:
		camera.snap_to_target()


## Swap her coat (the mirror). Saves the choice.
func set_breed(path: String) -> void:
	var b := load(path) as KittenBreed
	if b == null:
		return
	breed = b.duplicate() as KittenBreed
	Game.set_breed(path)
	_apply_coat()


## Applies a customised KittenBreed from the Cat Creator and saves it.
func set_custom_breed(b: KittenBreed, save_as_my_cat := true) -> void:
	if b == null:
		return
	breed = b.duplicate() as KittenBreed
	Game.set_custom_breed(breed, save_as_my_cat)
	if not _apply_coat():
		kitten.breed = breed


## Temporary breed morph (Morph Pads): never overwrites her saved custom cat.
func set_morph_breed(b: KittenBreed) -> void:
	if b == null:
		return
	breed = b.duplicate() as KittenBreed
	Game.set_morph_breed(breed)
	if not _apply_coat():
		kitten.breed = breed


static func kittycorn_breed() -> KittenBreed:
	return load("res://kittens/npc/kittycorn.tres") as KittenBreed


func is_kittycorn() -> bool:
	return breed != null and breed.kittycorn


## Kittycorn's magic (see KittycornMagic): she is one now. Her old look and clothes are kept
## for later; the hat makes room for her horn and the shoes for her hooves.
func become_kittycorn() -> void:
	var old := {"breed": Game.player_breed, "custom": Game.custom_breed.duplicate(), "clothes": Game.equipped.duplicate()}
	for slot: String in MAGIC_SLOTS:
		Game.equipped.erase(slot)
	if Game.owned.has(KittycornMagic.GIFT):
		Game.equipped["neck"] = KittycornMagic.GIFT
	set_morph_breed(kittycorn_breed())
	Game.before_magic = old
	Game.set_flag("kittycorn")
	Game.outfit_changed.emit()


## ...and the way she was before.
func turn_back() -> void:
	var clothes: Dictionary = Game.before_magic.get("clothes", {})
	for slot: String in MAGIC_SLOTS:
		# (What she put on since then stays on.)
		if not Game.equipped.has(slot) or Game.equipped[slot] == KittycornMagic.GIFT:
			Game.equipped.erase(slot)
			if clothes.has(slot):
				Game.equipped[slot] = clothes[slot]
	if Game.before_magic.get("custom", {}).is_empty() and Game.before_magic.has("breed"):
		set_breed(str(Game.before_magic.breed))
	else:
		set_morph_breed(Game.look_before_magic())
	Game.outfit_changed.emit()


## Her breed, with a special coat (galaxy, rainbow...) if she's wearing one.
## Returns true if `kitten.breed` changed (which already triggers `rebuilt` -> `_dress()`).
func _apply_coat() -> bool:
	var coat := OutfitCatalog.get_item(str(Game.equipped.get("coat", "")))
	var b := breed
	if not coat.is_empty():
		b = breed.duplicate() as KittenBreed
		b.skin = coat.skin
	if kitten.breed != b:
		kitten.breed = b
		return true
	return false


func _on_outfit_changed() -> void:
	var coat_id := str(Game.equipped.get("coat", ""))
	var rebuilt := false
	if coat_id != str(get_meta("coat", "")):
		set_meta("coat", coat_id)
		rebuilt = _apply_coat()
	if not rebuilt:
		_dress()


func _dress() -> void:
	OutfitBuilder.dress(kitten, Game.equipped)


func celebrate() -> void:
	_celebrate = 3.0
	kitten.meow()
	kitten.slow_blink()
	kitten.set_face(Kitten.Face.HAPPY, 3.0)


# ---------------------------------------------------------------------------
# Animation and visuals
# ---------------------------------------------------------------------------

func _animate(delta: float, wish: Vector3) -> void:
	if _overlay_block_t <= 0.0 and not has_overlay_open() and not SchoolArena.is_copy_game_active():
		if Input.is_action_just_pressed("meow") or (controls and controls.consume_meow()):
			meow()
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var speed := hv.length()
	var want_bank := 0.0
	if hv.length() > 0.3:
		var target := atan2(hv.x, hv.z)
		var diff := wrapf(target - _yaw, -PI, PI)
		# (In the air she swings round in a wide, leaning turn.)
		_yaw = lerp_angle(_yaw, target, 1.0 - exp(-(6.0 if flight.on else metrics.turn_rate) * delta))
		if flight.on:
			want_bank = clampf(-diff * 1.3 * clampf(speed / FairyFlight.SPEED, 0.0, 1.0), -0.6, 0.6)
		elif is_on_floor() and speed > 2.5 and _flip_t <= 0.0:
			want_bank = clampf(-diff * 0.35 * clampf(speed / metrics.run_speed, 0.0, 1.0), -0.22, 0.22)
	_bank = lerpf(_bank, want_bank, 1.0 - exp(-delta * (5.0 if flight.on else 10.0)))
	var want_pitch := 0.0
	if flight.on:
		want_pitch = clampf(-velocity.y * 0.06, -0.36, 0.26) * clampf(speed / FairyFlight.SPEED, 0.0, 1.0)
	elif is_on_floor() and _flip_t <= 0.0:
		want_pitch = clampf(asin(clampf(get_floor_normal().dot(facing()), -0.5, 0.5)), -0.34, 0.34)
	_slope_pitch = lerpf(_slope_pitch, want_pitch, 1.0 - exp(-delta * 10.0))
	kitten.rotation.y = _yaw
	if _flip_t <= 0.0:
		kitten.rotation.x = _slope_pitch
		kitten.rotation.z = _bank
		if flight.on or _fly_k > 0.0:
			_fly_k = move_toward(_fly_k, 1.0 if flight.on else 0.0, delta * 5.0)
			var mid := Vector3(0.0, 0.5, 0.0) * _scale
			kitten.position = (mid - kitten.basis.orthonormalized() * mid) * _fly_k
	kitten.air_vy = velocity.y
	kitten.air_gliding = _gliding
	kitten.air_dashing = _dash_t > 0.0
	kitten.air_flying = flight.on
	kitten.fly_up = 1.0 if flight.rising else 0.0
	kitten.fly_speed = clampf(speed / FairyFlight.SPEED, 0.0, 1.0)
	_celebrate = maxf(0.0, _celebrate - delta)
	_skid_cd = maxf(0.0, _skid_cd - delta)
	_update_flip(delta)

	if is_on_floor() and not flight.on and speed > 0.45:
		var step_half := int(floor(kitten._phase / PI))
		if step_half != _last_step_half:
			_last_step_half = step_half
			var surf := _detect_surface()
			var vol := -14.0 if speed > 3.6 else -19.0
			if is_kittycorn():
				# Clip, clop.
				Sfx.play("step_wood", global_position, 1.72 if step_half % 2 == 0 else 1.46, vol + 2.0)
			else:
				Sfx.play("step_" + surf, global_position, randf_range(0.90, 1.14), vol)
			if speed > 3.6:
				_emit_dust(0.45, surf)
		if speed > 3.2 and wish.length() > 0.35 and wish.normalized().dot(hv.normalized()) < -0.45 and _skid_cd <= 0.0:
			_skid_cd = 0.28
			var surf := _detect_surface()
			_emit_dust(0.85, surf)
			Sfx.play("step_" + surf, global_position, 0.82, -12.0)
	else:
		_last_step_half = -1

	if is_kittycorn() or _rainbow or FishFrenzy.on():
		_trail_rainbow(FishFrenzy.on() or is_kittycorn() and (speed > 4.2 or flight.on))
	if flight.on:
		kitten.anim = Kitten.Anim.FLY
		_idle = 0.0
	elif not is_on_floor():
		kitten.anim = Kitten.Anim.JUMP
		_idle = 0.0
	elif speed > 3.6:
		kitten.anim = Kitten.Anim.RUN
		kitten.gait_speed = speed / 3.4
		_idle = 0.0
	elif speed > 0.25:
		kitten.anim = Kitten.Anim.WALK
		kitten.gait_speed = speed / (0.35 * MoveMetrics.KITTEN_SCALE)
		_idle = 0.0
	else:
		_idle += delta
		if active_emote != "":
			kitten.anim = _anim_for_emote(active_emote)
		elif _celebrate > 0.0 or _idle > 6.0:
			kitten.anim = Kitten.Anim.SIT
		else:
			kitten.anim = Kitten.Anim.IDLE
		if active_emote == "" and _idle > 25.0:
			kitten.anim = Kitten.Anim.LOAF

	# A quick squash on landing, or stretch on takeoff.
	if _land_squash > 0.0:
		_land_squash = maxf(0.0, _land_squash - delta * 5.0)
		var s := sin(_land_squash * PI) * 0.16 * _land_squash
		kitten.scale = Vector3(1.0 + s, 1.0 - s, 1.0 + s) * MoveMetrics.KITTEN_SCALE * _scale
	elif _jump_stretch > 0.0:
		_jump_stretch = maxf(0.0, _jump_stretch - delta * 6.5)
		var st := sin(_jump_stretch * PI) * 0.17 * _jump_stretch
		kitten.scale = Vector3(1.0 - st * 0.65, 1.0 + st, 1.0 - st * 0.65) * MoveMetrics.KITTEN_SCALE * _scale
	elif _size_tween == null or not _size_tween.is_running():
		kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * _scale


func _build_shadow() -> void:
	_shadow = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.4, 2.4)
	_shadow.mesh = pm
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float strength = 0.45;
uniform float arrow = 1.0;
uniform float ring = 0.0;
void fragment() {
	// The quad is 2.4 m across; the shadow itself is the middle 1.3 m.
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p) * (2.4 / 1.3);
	float shade = (1.0 - smoothstep(0.35, 1.0, d)) * strength;
	// A soft chevron just in front of her nose (local -Z = the way she faces),
	// so which way is "forward" is always easy to see.
	vec2 q = vec2(abs(p.x), -p.y - 0.8);
	float chev = 1.0 - smoothstep(0.022, 0.045, abs(q.y + q.x * 0.85));
	chev *= step(q.x, 0.2) * step(-0.2, q.y) * step(q.y, 0.04);
	chev *= arrow;
	float halo = (1.0 - smoothstep(0.05, 0.11, abs(d - 0.92))) * ring;
	halo = max(halo, chev);
	ALBEDO = mix(vec3(0.05, 0.04, 0.08), vec3(1.0, 0.95, 0.97), halo);
	ALPHA = max(shade, halo * 0.75);
}
"""
	sm.shader = sh
	_shadow.material_override = sm
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.top_level = true
	add_child(_shadow)


func _update_shadow() -> void:
	var from := global_position + Vector3.UP * 0.2
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (90.0 if flight.on else 40.0), flight.ground_mask(), [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if flight.on and flight.over_water():
		hit = {"position": Vector3(global_position.x, sea_level + 0.06, global_position.z), "normal": Vector3.UP}
	if hit.is_empty():
		_shadow.visible = false
		return
	var was_vis := _shadow.visible
	_shadow.visible = true
	var n: Vector3 = hit.normal
	var h := global_position.y - (hit.position as Vector3).y
	var k := clampf(1.0 - h / 14.0, 0.35, 1.0)
	# Local -Z points the way she faces (the shader draws its arrow there).
	var f := facing()
	var fz := (f - n * f.dot(n))
	fz = fz.normalized() if fz.length() > 0.01 else Vector3.FORWARD
	var bz := -fz
	var b := Basis(n.cross(bz).normalized(), n, bz)
	# Flying or airborne in a race, it grows with height into a ring showing where she'd land.
	var ring_target := 0.0
	if flight.on:
		ring_target = smoothstep(2.0, 5.0, h)
	elif RaceArena.is_active() and not is_on_floor() and h > 1.8:
		ring_target = smoothstep(1.8, 4.5, h)
	_ring = move_toward(_ring, ring_target, get_physics_process_delta_time() * 3.0)
	var big := lerpf(lerpf(0.6, 1.0, k), 1.0 + clampf(h / 22.0, 0.0, 2.2), _ring)
	_shadow.global_transform = Transform3D(b.orthonormalized().scaled(Vector3.ONE * big), hit.position + n * 0.03)
	if not was_vis:
		_shadow.reset_physics_interpolation()
	var sm := _shadow.material_override as ShaderMaterial
	sm.set_shader_parameter("strength", 0.5 * k)
	sm.set_shader_parameter("ring", _ring)
	# The arrow only while she's on her own feet (not riding or sitting).
	sm.set_shader_parameter("arrow", 1.0 if activity == null else 0.0)


func _build_wade_ripple() -> void:
	_wade_ripple = MeshInstance3D.new()
	_wade_ripple.name = "WadeRipple"
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.2, 2.2)
	_wade_ripple.mesh = pm
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float ring1 = 1.0 - smoothstep(0.03, 0.08, abs(d - fract(TIME * 0.85)));
	float ring2 = 1.0 - smoothstep(0.03, 0.08, abs(d - fract(TIME * 0.85 + 0.5)));
	float mask = (1.0 - smoothstep(0.65, 1.0, d)) * smoothstep(0.12, 0.25, d);
	ALBEDO = vec3(0.95, 0.99, 1.0);
	ALPHA = clamp((ring1 + ring2) * mask * 0.65, 0.0, 0.7);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	_wade_ripple.material_override = sm
	_wade_ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wade_ripple.top_level = true
	_wade_ripple.visible = false
	add_child(_wade_ripple)


func _update_wade_ripple() -> void:
	if _wade_ripple == null:
		return
	var was_vis := _wade_ripple.visible
	var wading := activity == null and global_position.y < sea_level + 0.22 and global_position.y > sea_level - 0.65
	_wade_ripple.visible = wading
	if wading:
		_wade_ripple.global_position = Vector3(global_position.x, sea_level + 0.04, global_position.z)
		if not was_vis:
			_wade_ripple.reset_physics_interpolation()


func _build_sparkle() -> void:
	_sparkle = CPUParticles3D.new()
	_sparkle.emitting = false
	_sparkle.one_shot = true
	_sparkle.amount = 40
	_sparkle.lifetime = 0.9
	_sparkle.explosiveness = 0.9
	_sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparkle.emission_sphere_radius = 0.5
	_sparkle.spread = 180.0
	_sparkle.initial_velocity_min = 1.5
	_sparkle.initial_velocity_max = 3.0
	_sparkle.gravity = Vector3(0, 1.0, 0)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.15, 0.15)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.0, 0.95, 0.7)
	FxMat.sprite(qm, sm, "sparkle")
	_sparkle.mesh = qm
	_sparkle.top_level = true
	add_child(_sparkle)


func _build_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.emitting = false
	_dust.one_shot = true
	_dust.amount = 10
	_dust.lifetime = 0.42
	_dust.explosiveness = 0.9
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 0.24
	_dust.direction = Vector3.UP
	_dust.spread = 78.0
	_dust.initial_velocity_min = 0.55
	_dust.initial_velocity_max = 1.65
	_dust.gravity = Vector3(0, 0.6, 0)
	_dust.scale_amount_min = 0.55
	_dust.scale_amount_max = 1.15
	# A soft round puff, tinted per surface by the particles' colour.
	var qm := QuadMesh.new()
	qm.size = Vector2(0.2, 0.2)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	FxMat.sprite(qm, sm, "dot")
	_dust.mesh = qm
	_dust.top_level = true
	add_child(_dust)


func _detect_surface() -> String:
	if global_position.y < sea_level + 0.25:
		return "water"
	var under := floor_collider()
	if under is ClimbPlatform:
		var cp := under as ClimbPlatform
		match cp.style:
			ClimbPlatform.Style.BRANCH, ClimbPlatform.Style.STUMP, ClimbPlatform.Style.DECK:
				return "wood"
			ClimbPlatform.Style.LEAF, ClimbPlatform.Style.MUSHROOM:
				return "grass"
			_:
				return "stone" if Game.current_island in ["wizards_tower", "jungle_forest", "sky_castle"] else "wood"
	if camera != null and camera.indoor > 0:
		return "wood"
	match Game.current_island:
		"beach_bay":
			return "sand" if global_position.y < 3.5 else "grass"
		"snowy_peaks", "candy_clouds":
			return "snow"
		"wizards_tower", "sky_castle":
			return "stone"
		_:
			return "grass"


func _surface_dust_color(surf: String) -> Color:
	match surf:
		"water":
			return Color(0.75, 0.94, 1.0, 0.78)
		"sand":
			return Color(0.98, 0.88, 0.64, 0.72)
		"snow":
			return Color(1.0, 0.92, 0.97, 0.80) if Game.current_island == "candy_clouds" else Color(0.94, 0.98, 1.0, 0.82)
		"stone":
			return Color(1.0, 0.94, 0.72, 0.72) if Game.current_island == "sky_castle" else Color(0.84, 0.82, 0.88, 0.65)
		"wood":
			return Color(0.88, 0.78, 0.62, 0.65)
		_:
			return Color(0.88, 0.94, 0.78, 0.65)


## Stars in all colours come off her hooves (and off any kitten's paws in a FishFrenzy).
func _trail_rainbow(on: bool) -> void:
	if _rainbow == null:
		_rainbow = KittycornMagic.make_burst(34, 0.15)
		_rainbow.one_shot = false
		_rainbow.explosiveness = 0.0
		_rainbow.lifetime = 0.95
		_rainbow.emission_sphere_radius = 0.28
		_rainbow.initial_velocity_min = 0.1
		_rainbow.initial_velocity_max = 0.6
		_rainbow.gravity = Vector3(0, 0.5, 0)
		_rainbow.local_coords = false
		_rainbow.position = Vector3.UP * 0.32
		add_child(_rainbow)
	if _rainbow.emitting != on:
		_rainbow.emitting = on


func _emit_dust(amount_scale := 1.0, surf := "") -> void:
	if _dust == null:
		return
	var s := surf if surf != "" else _detect_surface()
	_dust.color = _surface_dust_color(s)
	_dust.global_position = global_position + Vector3.UP * 0.08
	_dust.initial_velocity_max = lerpf(0.9, 2.2, clampf(amount_scale, 0.0, 1.4))
	_dust.restart()


# ---------------------------------------------------------------------------
# Activities (swings, slides, beds...) and the action button
# ---------------------------------------------------------------------------

func _wardrobe_input() -> bool:
	if ai_active:
		return false
	var pressed := Input.is_action_just_pressed("wardrobe")
	if controls and controls.consume_wardrobe():
		pressed = true
	return pressed


## Opens the wardrobe right where she stands (the hanger button / Tab), so
## she can change her look any time, not only at the cottage.
func open_wardrobe() -> bool:
	if activity or not is_on_floor():
		return false
	var w := WardrobeSpot.new()
	w.name = "PocketWardrobe"
	w.portable = true
	get_tree().current_scene.add_child(w)
	w.global_position = global_position
	if not start_activity(w, true):
		w.queue_free()
		return false
	return true


## Opens the full Cat Creator (at game startup or whenever she taps Edit Cat).
func open_cat_creator(startup := false) -> bool:
	if activity or (not startup and not is_on_floor()):
		return false
	var spot := CatCreatorSpot.new()
	spot.name = "CatCreator"
	spot.startup = startup
	get_tree().current_scene.add_child(spot)
	spot.global_position = global_position
	if not start_activity(spot, true):
		spot.queue_free()
		return false
	return true


## The title menu (three saved games) over the live meadow, when the game starts.
func open_title_menu() -> bool:
	if activity:
		return false
	var spot := TitleSpot.new()
	spot.name = "TitleMenu"
	get_tree().current_scene.add_child(spot)
	spot.global_position = global_position
	if not start_activity(spot, true):
		spot.queue_free()
		return false
	return true


func _action_input() -> bool:
	if ai_active:
		var a := ai_action
		ai_action = false
		return a
	var pressed := Input.is_action_just_pressed("interact")
	if controls and controls.consume_action():
		pressed = true
	return pressed


func _drive_activity(delta: float, pressed: bool, action: bool, cancel := false) -> void:
	var a := activity
	if a and cancel:
		a.on_cancel(self)
	elif a and pressed:
		a.on_jump(self)
	elif a and action:
		a.on_action(self)
	if a and activity == a and delta > 0.0:
		a.drive(self, delta)
	if _overlay_block_t <= 0.0 and not SchoolArena.is_copy_game_active():
		if Input.is_action_just_pressed("meow") or (controls and controls.consume_meow()):
			meow()
	if controls:
		controls.wings = false
		controls.flying = false
		controls.action_icon = activity.active_icon if activity else -1
	_prompt.visible = false
	_update_shadow()


## Hands control to an activity. Returns false if it's busy.
## `force` skips the short cooldown after the last one (the dolphin catching
## her when she drops back into the sea right after hopping off).
func _emote_input() -> bool:
	if ai_active:
		return false
	var pressed := Input.is_action_just_pressed("emote")
	if controls and controls.consume_emote():
		pressed = true
	return pressed


func toggle_emote_wheel() -> void:
	if _emote_layer and is_instance_valid(_emote_layer):
		close_emote_wheel()
		return
	if activity != null:
		return
	_emote_layer = CanvasLayer.new()
	_emote_layer.layer = 5
	get_tree().current_scene.add_child(_emote_layer)
	_emote_wheel = EmoteWheel.new()
	_emote_wheel.opened_via_hold = Game.gamepad_mode and Input.is_action_pressed("emote")
	_emote_layer.add_child(_emote_wheel)
	_emote_wheel.closed.connect(close_emote_wheel)
	_emote_wheel.emote_chosen.connect(func(id: String) -> void:
		close_emote_wheel()
		play_emote(id))
	if controls:
		controls.block_rect = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	Sfx.play("click")


func close_emote_wheel() -> void:
	if _emote_layer and is_instance_valid(_emote_layer):
		UiTheme.dismiss(_emote_layer, _emote_wheel)
		_overlay_block_t = 0.16
	_emote_layer = null
	_emote_wheel = null
	if controls and activity == null and _map_ui == null and _settings_ui == null and _book_ui == null:
		controls.block_rect = Rect2()


## The map, the menu and the Critter Book open when she's free, and also while she
## rides a sea friend out on the water (it just bobs in place until she closes them).
func _menus_ok() -> bool:
	return activity == null or activity is Dolphin


func _map_input() -> bool:
	if ai_active:
		return false
	var pressed := Input.is_action_just_pressed("map")
	if controls and controls.consume_map():
		pressed = true
	return pressed


func _day_night_input() -> bool:
	if ai_active:
		return false
	var pressed := Input.is_action_just_pressed("day_night")
	if controls and controls.consume_day_night():
		pressed = true
	return pressed


func _settings_input() -> bool:
	if ai_active:
		return false
	var pressed := InputMap.has_action("settings") and Input.is_action_just_pressed("settings")
	if controls and controls.consume_settings():
		pressed = true
	return pressed


func toggle_settings() -> void:
	if _settings_layer and is_instance_valid(_settings_layer):
		close_settings()
		return
	if not _menus_ok():
		return
	_settings_layer = CanvasLayer.new()
	_settings_layer.layer = 5
	get_tree().current_scene.add_child(_settings_layer)
	_settings_ui = SettingsUI.new()
	_settings_layer.add_child(_settings_ui)
	_settings_ui.closed.connect(close_settings)
	_settings_ui.warp_home_requested.connect(warp_home)
	if controls:
		controls.block_rect = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	Sfx.play("click")


func close_settings() -> void:
	if _settings_layer and is_instance_valid(_settings_layer):
		UiTheme.dismiss(_settings_layer, _settings_ui)
		_overlay_block_t = 0.16
	_settings_layer = null
	_settings_ui = null
	if controls and _menus_ok() and _emote_wheel == null and _map_ui == null and _book_ui == null:
		controls.block_rect = Rect2()


func warp_home() -> void:
	close_settings()
	close_emote_wheel()
	close_world_map()
	if activity != null:
		end_activity()
	var hub := get_tree().get_first_node_in_group("hub_landing") as Node3D
	var dest := (hub.global_position + Vector3.UP * 0.25) if hub else Vector3(0.0, 2.5, 0.0)
	place_at(dest)
	Game.current_island = "home_meadow"
	_sparkle.global_position = dest + Vector3.UP * 0.5
	_sparkle.restart()
	Sfx.play("sparkle", dest)
	Sfx.play("chime", dest, 1.15)


func toggle_world_map() -> void:
	if _map_layer and is_instance_valid(_map_layer):
		close_world_map()
		return
	if not _menus_ok():
		return
	_map_layer = CanvasLayer.new()
	_map_layer.layer = 5
	get_tree().current_scene.add_child(_map_layer)
	_map_ui = WorldMapUI.new()
	_map_layer.add_child(_map_ui)
	_map_ui.closed.connect(close_world_map)
	_map_ui.book_wanted.connect(_book_from_map)
	if controls:
		controls.block_rect = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	Sfx.play("click")


func close_world_map() -> void:
	if _map_layer and is_instance_valid(_map_layer):
		UiTheme.dismiss(_map_layer, _map_ui)
		_overlay_block_t = 0.16
	_map_layer = null
	_map_ui = null
	if controls and _menus_ok() and _emote_wheel == null and _settings_ui == null and _book_ui == null:
		controls.block_rect = Rect2()


## The map's paw counters (and Y on the pad) turn to that island's page of the book.
func _book_from_map(place: String) -> void:
	close_world_map()
	if not Game.critters.is_empty():
		toggle_critter_book(place)


func _book_input() -> bool:
	if ai_active or Game.critters.is_empty():
		return false
	var pressed := InputMap.has_action("critters") and Input.is_action_just_pressed("critters")
	if controls and controls.consume_book():
		pressed = true
	return pressed


## The Critter Book (it's there once she has found her first critter). `place` opens
## it at that place's page; "" opens the cover.
func toggle_critter_book(place := "") -> void:
	if _book_layer and is_instance_valid(_book_layer):
		close_critter_book()
		return
	if not _menus_ok():
		return
	_book_layer = CanvasLayer.new()
	_book_layer.layer = 5
	get_tree().current_scene.add_child(_book_layer)
	_book_ui = CritterBookUI.new()
	if place != "":
		_book_ui.open_at(place)
	_book_layer.add_child(_book_ui)
	_book_ui.closed.connect(close_critter_book)
	if controls:
		controls.block_rect = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	Sfx.play("click")


func close_critter_book() -> void:
	if _book_layer and is_instance_valid(_book_layer):
		UiTheme.dismiss(_book_layer, _book_ui)
		_overlay_block_t = 0.16
	_book_layer = null
	_book_ui = null
	if controls and _menus_ok() and _emote_wheel == null and _map_ui == null and _settings_ui == null:
		controls.block_rect = Rect2()
		controls.queue_redraw()


func play_emote(id: String) -> void:
	if activity != null:
		return
	active_emote = id
	kitten.anim = _anim_for_emote(id)
	kitten.set_emote_prop("trumpet" if id == "trumpet" else ("wand" if id == "magic" else ""))
	match id:
		"purr":
			Sfx.play("purr", global_position)
			kitten.slow_blink()
			kitten.set_face(Kitten.Face.HAPPY, 3.5)
			_burst_hearts()
		"follow":
			Sfx.play("meow", global_position + Vector3.UP, 1.3)
			kitten.meow()
			kitten.set_face(Kitten.Face.HAPPY, 3.5)
			_burst_hearts()
		"trumpet":
			Sfx.play("trumpet", global_position + Vector3.UP)
		"magic":
			Sfx.play("sparkle", global_position + Vector3.UP)
			_sparkle.global_position = global_position + Vector3.UP * 0.7
			_sparkle.restart()
		"dance", "wave", "roll":
			Sfx.play("meow", global_position + Vector3.UP, 1.2)
			kitten.meow()
			kitten.set_face(Kitten.Face.HAPPY, 3.5)
		_:
			Sfx.play("click", global_position, 1.1)
	emoted.emit(id)


func clear_emote() -> void:
	if active_emote == "":
		return
	active_emote = ""
	if kitten:
		kitten.set_emote_prop("")


static func _anim_for_emote(id: String) -> Kitten.Anim:
	match id:
		"sit": return Kitten.Anim.SIT
		"loaf", "purr": return Kitten.Anim.LOAF
		"stretch": return Kitten.Anim.STRETCH
		"wave", "follow": return Kitten.Anim.WAVE
		"roll": return Kitten.Anim.ROLL
		"groom": return Kitten.Anim.GROOM
		"dance": return Kitten.Anim.DANCE
		"trumpet": return Kitten.Anim.TRUMPET
		"magic": return Kitten.Anim.ROYAL_BOW if Game.has_flag("outfit_crown") else Kitten.Anim.MAGIC_SPELL
		_: return Kitten.Anim.SIT


func _burst_hearts() -> void:
	if _emote_hearts:
		_emote_hearts.global_position = global_position + Vector3.UP * 1.2 * _scale
		_emote_hearts.one_shot = true
		_emote_hearts.restart()
		_emote_hearts.emitting = true


## Magic Milk (mult > 1) or Tiny Berry (mult < 1) temporary size effect.
func set_size_effect(mult: float, duration := 45.0) -> void:
	var target := 1.0 if (absf(_scale - mult) < 0.08 and absf(mult - 1.0) > 0.05) else mult
	_size_timer = duration if absf(target - 1.0) > 0.05 else 0.0
	if _size_tween and _size_tween.is_valid():
		_size_tween.kill()
	_size_tween = create_tween()
	_size_tween.tween_method(func(v: float) -> void:
		_scale = v
		if kitten:
			kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * _scale,
		_scale, target, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sparkle.global_position = global_position + Vector3.UP * 0.6
	_sparkle.restart()


func start_activity(a: Interactable, force := false) -> bool:
	if activity or a == null or not a.can_use(self) or (_activity_cooldown > 0.0 and not force):
		return false
	close_emote_wheel()
	close_world_map()
	close_settings()
	close_critter_book()
	clear_emote()
	activity = a
	a.rider = self
	return_offer = 0.0
	flight.stop()
	_fly_k = 0.0
	kitten.position = Vector3.ZERO
	kitten.air_flying = false
	velocity = Vector3.ZERO
	_bank = 0.0
	_slope_pitch = 0.0
	_jump_stretch = 0.0
	kitten.rotation.x = 0.0
	kitten.rotation.z = 0.0
	_cancel_flip()
	a.begin(self)
	return true


## Takes control back, launching her with `launch` (world velocity).
## `cuttable`: releasing jump shortens the hop, like a normal jump.
func end_activity(launch := Vector3.ZERO, cuttable := false) -> void:
	var a := activity
	if a == null:
		return
	activity = null
	a.rider = null
	a.finish(self)
	if a is WardrobeSpot or a is RidePicker or a is TeacherNpc or a is CatCreatorSpot or a is TitleSpot or a is RaceGate:
		_overlay_block_t = 0.16
	_bank = 0.0
	_slope_pitch = 0.0
	_jump_stretch = 0.0
	kitten.rotation = Vector3(0.0, _yaw, 0.0)
	kitten.position = Vector3.ZERO
	velocity = launch
	_jumping = cuttable and launch.y > 0.0
	_buffer = 0.0
	_coyote = 0.0
	_air_peak_y = global_position.y
	_was_on_floor = false
	_activity_cooldown = 0.5
	_air_frames = 2 if launch.y > 0.5 else 0
	_momentum = 2.5 if Vector2(launch.x, launch.z).length() > metrics.run_speed * 0.6 else 0.0
	if controls:
		controls.action_icon = -1


func add_nearby(it: Interactable) -> void:
	if not _nearby.has(it):
		_nearby.append(it)


func remove_nearby(it: Interactable) -> void:
	_nearby.erase(it)


## The closest thing she can do right now (null if none).
func best_interactable() -> Interactable:
	if activity or not is_on_floor():
		return null
	var best: Interactable = null
	var best_d := INF
	for it in _nearby:
		if not is_instance_valid(it) or not it.can_use(self):
			continue
		# Measure to the zone (a swing's node is up at its top bar).
		var d := global_position.distance_squared_to(it.zone_center())
		if d < best_d:
			best_d = d
			best = it
	return best


func _auto_start() -> void:
	if activity or _activity_cooldown > 0.0 or not is_on_floor():
		return
	for it in _nearby:
		if is_instance_valid(it) and it.auto_start and it.can_use(self):
			start_activity(it)
			return


## The direction she faces (world, horizontal).
func facing() -> Vector3:
	return Vector3(sin(_yaw), 0.0, cos(_yaw))


func set_facing(yaw: float) -> void:
	_yaw = yaw
	kitten.rotation.y = yaw


func face_toward(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.01:
		set_facing(atan2(d.x, d.z))


## The stick (or keys) as a world direction, 0..1 long.
func stick() -> Vector3:
	return _wish()


func jump_is_held() -> bool:
	return _jump_held


func meow() -> void:
	kitten.meow()
	var pitch := randf_range(0.95, 1.12) / sqrt(maxf(_scale, 0.35))
	Sfx.play("meow", global_position + Vector3.UP, pitch)
	meowed.emit()


## A somersault over `duration` seconds (trampoline tricks).
func flip(duration: float) -> void:
	_flip_len = maxf(duration, 0.2)
	_flip_t = _flip_len


func _update_flip(delta: float) -> void:
	if _flip_t <= 0.0:
		return
	_flip_t = maxf(0.0, _flip_t - delta)
	var k := 1.0 - _flip_t / _flip_len
	var ang := -TAU * smoothstep(0.0, 1.0, k) if _flip_t > 0.0 else 0.0
	kitten.rotation = Vector3(ang, _yaw, 0.0)
	var c := Vector3(0, 0.45, 0) * _scale
	kitten.position = c - Basis.from_euler(kitten.rotation) * c


func _cancel_flip() -> void:
	if _flip_t > 0.0:
		_flip_t = 0.0
		_bank = 0.0
		_slope_pitch = 0.0
		kitten.rotation = Vector3(0.0, _yaw, 0.0)
		kitten.position = Vector3.ZERO


## Nudges balls and other rigid bodies she runs into.
func _push_bodies(hv: Vector3) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var rb := c.get_collider() as RigidBody3D
		if rb == null:
			continue
		var n := c.get_normal()
		var dir := -Vector3(n.x, 0.0, n.z)
		if dir.length() < 0.1:
			continue
		dir = dir.normalized()
		if rb.has_method("kick"):
			rb.kick(dir, hv.length(), self)
		else:
			rb.apply_central_impulse(dir * 0.08 * rb.mass * maxf(hv.length(), 1.0))


func _build_prompt() -> void:
	_prompt = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.75, 0.75)
	_prompt.mesh = qm
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, cull_disabled, shadows_disabled;
uniform float pulse = 0.0;
float disc(vec2 p, vec2 c, float r) { return 1.0 - smoothstep(r - 0.015, r + 0.015, length(p - c)); }
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float d = length(p);
	float body = 1.0 - smoothstep(0.86, 0.9, d);
	float ring = smoothstep(0.7, 0.74, d) * body;
	float paw = disc(p, vec2(0.0, -0.18), 0.26);
	paw = max(paw, disc(p, vec2(-0.34, 0.12), 0.11));
	paw = max(paw, disc(p, vec2(-0.13, 0.32), 0.12));
	paw = max(paw, disc(p, vec2(0.13, 0.32), 0.12));
	paw = max(paw, disc(p, vec2(0.34, 0.12), 0.11));
	vec3 col = mix(vec3(1.0), vec3(1.0, 0.55, 0.68), ring);
	col = mix(col, vec3(1.0, 0.5, 0.64), paw * (1.0 - ring));
	ALBEDO = col;
	ALPHA = body * (0.82 + 0.18 * pulse);
}
"""
	sm.shader = sh
	sm.render_priority = 2
	_prompt.material_override = sm
	_prompt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prompt.top_level = true
	_prompt.visible = false
	add_child(_prompt)


func _update_prompt() -> void:
	var it := best_interactable()
	if controls:
		controls.wings = flight.can_fly()
		controls.flying = flight.on
		controls.fly_hint = controls.wings and flight.wants_hint() and not has_overlay_open()
		if it:
			controls.action_icon = it.icon
		elif can_return_to_lantern():
			controls.action_icon = Interactable.Icon.LANTERN
		else:
			controls.action_icon = Interactable.Icon.DASH if can_dash() else -1
	if it == null:
		_prompt.visible = false
		return
	_prompt.visible = true
	var t := Time.get_ticks_msec() * 0.001
	_prompt.global_position = it.prompt_position() + Vector3.UP * sin(t * 3.0) * 0.12
	var s := 1.0 + sin(t * 6.0) * 0.06
	_prompt.scale = Vector3.ONE * s
	(_prompt.material_override as ShaderMaterial).set_shader_parameter("pulse", 0.5 + 0.5 * sin(t * 6.0))
