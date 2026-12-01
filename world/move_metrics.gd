@tool
class_name MoveMetrics
extends Resource
## The kitten's movement numbers. This is the single ruler shared by the player
## controller and the level generators: ClimbPath spaces every jump from these
## values, so changing them here re-tunes both the feel and the levels.
##
## Units are metres and seconds at game scale (the player kitten is drawn
## KITTEN_SCALE times real size, so she stands about 1 m tall).

const KITTEN_SCALE := 2.5

@export_group("Ground")
@export var walk_speed := 3.0
@export var run_speed := 6.5
## Top running speed on the ground, a little under run_speed so she's calmer to
## steer. In the air she still reaches run_speed (in about 0.03 s), so every jump
## ClimbPath spaced with run_speed stays exactly as long as before.
@export var ground_run_speed := 5.9
@export var ground_accel := 32.0
@export var ground_decel := 40.0
@export var turn_rate := 14.0

@export_group("Air")
@export var jump_height := 2.4
@export var time_to_apex := 0.4
@export var fall_gravity_mult := 1.5
@export var terminal_speed := 26.0
@export var air_accel := 20.0
## Releasing jump while rising keeps this fraction of the upward speed (short hop).
@export var jump_cut := 0.5
@export var coyote_time := 0.18
@export var jump_buffer := 0.15
## Near the jump peak (|vy| < apex_vel), gravity softens for extra steering hang time.
@export var apex_vel := 1.35
@export var apex_gravity_mult := 0.58

@export_group("Assists")
## Gentle ledge grab: if she reaches a ledge this far below her paws' jump arc, she pops up.
@export var ledge_assist_height := 0.55
@export var bounce_height := 4.6

@export_group("Body")
@export var capsule_radius := 0.3
@export var capsule_height := 0.95


func gravity_up() -> float:
	return 2.0 * jump_height / (time_to_apex * time_to_apex)


func gravity_fall() -> float:
	return gravity_up() * fall_gravity_mult


func jump_velocity() -> float:
	return 2.0 * jump_height / time_to_apex


func velocity_for_height(h: float) -> float:
	return sqrt(2.0 * gravity_up() * h)


## Seconds in the air for a full jump that lands `rise` metres higher (or lower
## when negative). Returns -1 if that height can't be reached.
func air_time(rise: float, peak := -1.0) -> float:
	var h := jump_height if peak < 0.0 else peak
	if rise > h:
		return -1.0
	var v0 := sqrt(2.0 * gravity_up() * h)
	var t_up := v0 / gravity_up()
	return t_up + sqrt(2.0 * (h - rise) / gravity_fall())


## Furthest horizontal distance (takeoff edge to landing point) at full run.
func reach(rise: float, peak := -1.0) -> float:
	var t := air_time(rise, peak)
	return -1.0 if t < 0.0 else t * run_speed


## Position along a full-speed jump, `t` seconds after takeoff, relative to the takeoff point.
func arc_point(dir: Vector3, t: float, speed := -1.0, peak := -1.0) -> Vector3:
	var s := run_speed if speed < 0.0 else speed
	var h := jump_height if peak < 0.0 else peak
	var v0 := sqrt(2.0 * gravity_up() * h)
	var t_up := v0 / gravity_up()
	var y := 0.0
	if t <= t_up:
		y = v0 * t - 0.5 * gravity_up() * t * t
	else:
		var td := t - t_up
		y = h - 0.5 * gravity_fall() * td * td
	return dir * s * t + Vector3.UP * y
