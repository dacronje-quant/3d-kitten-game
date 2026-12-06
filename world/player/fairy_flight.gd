class_name FairyFlight
extends Node3D
## Flying on wings. Any pair of wings in the wardrobe will do (fairy, butterfly, angel,
## bat or dragon), with nothing to unlock and nothing to learn:
##
##   hold the big button   she flies up
##   let go                she floats gently down and lands by herself
##   the stick             she goes where it points, like on the ground
##
## A quick tap on the ground is still her ordinary jump, so climbs feel the same with
## wings on; keep holding and the wings open. Taps in the air each give a flap, so
## tapping works just as well as holding. If she falls a long way the wings open on
## their own. She can't come to harm: over the sea she floats down into the water and a
## sea friend comes up under her, at the edge of the world the wind turns her back, and
## there is only so high to go.
## Races and classes are run on paws.

const SPEED := 8.6
const RISE := 6.2
## Floating down: quicker while the ground is still far away, soft for the last bit.
const SINK_FAR := 6.5
const SINK_NEAR := 1.7
## High up in the sky (above the islands' tops) she comes down much faster still, so
## getting back down from way up never takes long.
const SINK_HIGH := 24.0
## How high she can go (a bit above the star on the Wizard's Tower), and how far above
## the ground of a floating island.
const TOP := 66.0
const TOP_FLOATING := 44.0
const EDGE := 430.0
## How long one tap lifts her, and how long she holds jump before the wings open.
const TAP := 0.42
const OPEN_AFTER := 0.22
## Falling this fast opens them too.
const CATCH := 19.0
## The game shows her how (a hand on the button) until she has flown up this long.
const LEARNED := 4.0

## The wings are open and carry her.
var on := false
## She is going up just now.
var rising := false
var player: KittenPlayer

var _wings := ""
var _held_t := 0.0
var _flap := 0.0
var _drift := 0.0
var _height := 0.0
var _over_water := false
var _top := TOP
var _look := 0.0
var _beat := 0.0
var _up_time := 0.0
var _trail: CPUParticles3D


static func is_wings(item_id: String) -> bool:
	return str(OutfitCatalog.get_item(item_id).get("shape", "")).ends_with("_wings")


func _ready() -> void:
	player = get_parent() as KittenPlayer
	_up_time = float(Game.flags.get("flown", 0.0))
	Game.outfit_changed.connect(_look_for_wings)
	_look_for_wings()


func _look_for_wings() -> void:
	var id := str(Game.equipped.get("back", ""))
	_wings = id if is_wings(id) else ""
	# With wings on she can get to places that are too high for paws, so those are solid.
	player.collision_mask = ground_mask()
	if _wings != "" and _trail:
		_tint_trail()


func has_wings() -> bool:
	return _wings != ""


## What she can stand on.
func ground_mask() -> int:
	return Layers.WORLD | Layers.PLATFORM | (Layers.HIGH if _wings != "" else 0)


## Wings on, and nothing going on that has to be done on paws.
func can_fly() -> bool:
	return _wings != "" and player.activity == null and not player.race_base_moves_only \
		and not RaceArena.is_active() and SchoolArena.active == null


## She hasn't got the hang of it yet.
func wants_hint() -> bool:
	return _up_time < LEARNED


## Every physics frame: does she fly? `pressed` is a fresh press that wasn't a jump.
func update(delta: float, held: bool, pressed: bool, on_floor: bool, vy: float) -> bool:
	if not can_fly():
		stop()
		return false
	if on:
		if pressed:
			_flap = TAP
		_flap = maxf(0.0, _flap - delta)
		rising = held or _flap > 0.0
		if on_floor and not rising:
			stop()
	elif on_floor:
		_held_t = 0.0
	else:
		_held_t = _held_t + delta if held else 0.0
		if pressed or (_held_t > OPEN_AFTER and vy < RISE) or vy < -CATCH:
			_start(pressed)
	if on:
		_feel_below(delta)
		if rising:
			_drift = 0.0
			_up_time += delta
		else:
			_drift += delta
		_flap_sound(delta)
	return on


func _start(flap: bool) -> void:
	on = true
	_flap = TAP if flap else 0.0
	_drift = 0.0
	_look = 0.0
	_beat = 0.0
	_show_trail()
	Sfx.play("sparkle", player.global_position, 1.35, -7.0)
	Sfx.play("flap", player.global_position, 0.9, -5.0)
	Game.rumble(0.18, 0.0, 0.08)


func stop() -> void:
	if not on:
		return
	on = false
	rising = false
	_held_t = 0.0
	_flap = 0.0
	if _trail:
		_trail.emitting = false
	if float(Game.flags.get("flown", 0.0)) < LEARNED:
		Game.set_flag("flown", minf(_up_time, LEARNED))


## Sideways: easy to steer, with a soft glide out when she lets go of the stick.
func steer(hv: Vector3, wish: Vector3, delta: float) -> Vector3:
	var mag := wish.length()
	var to := wish.normalized() * SPEED * smoothstep(0.0, 1.0, mag) if mag > 0.05 else Vector3.ZERO
	hv = hv.move_toward(to, (17.0 if mag > 0.05 else 10.0) * delta)
	# Out at sea a breeze turns her round.
	var out := Vector3(player.global_position.x, 0.0, player.global_position.z)
	var far := smoothstep(EDGE - 40.0, EDGE, out.length())
	if far > 0.0:
		var away := hv.dot(out.normalized())
		hv -= out.normalized() * (maxf(away, 0.0) * far + maxf(out.length() - EDGE, 0.0) * 0.4)
	return hv


## Up and down.
func lift(vy: float, push: float, delta: float) -> float:
	var y := player.global_position.y
	var want := 0.0
	if rising:
		want = RISE * clampf((_top - y) / 5.0, 0.0, 1.0)
	else:
		# She hangs in the air for a moment, then drifts down. On her way somewhere she
		# sinks more slowly, so pointing the stick means "go" and letting go "down here".
		# High up both are quick: steering only slows the way down a little there.
		var high := smoothstep(18.0, 42.0, _height)
		var fall := lerpf(lerpf(SINK_NEAR, SINK_FAR, smoothstep(1.0, 8.0, _height)), SINK_HIGH, high)
		want = -fall * smoothstep(0.0, 0.9, _drift) * lerpf(1.0, lerpf(0.5, 0.8, high), clampf(push, 0.0, 1.0))
	# (Over the sea there's no hovering: she floats down into the water, where a sea
	# friend pops up under her. Flapping still carries her across.)
	var rate := 30.0 if want > vy else 13.0
	if vy < -CATCH * 0.5:
		rate = 55.0
	return move_toward(vy, want, rate * delta)


## What is under her: how far down, and is it the sea?
func _feel_below(delta: float) -> void:
	var from := player.global_position + Vector3.UP * 0.3
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 90.0, ground_mask(), [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	var ground: float = (hit.position as Vector3).y if not hit.is_empty() else -INF
	_over_water = ground < player.sea_level - 0.15
	_height = player.global_position.y - maxf(ground, player.sea_level)
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_top = TOP
		var here := Vector2(player.global_position.x, player.global_position.z)
		var sea := get_tree().get_first_node_in_group("island_streamer") as IslandStreamer
		for isl: Island in (sea.loaded.values() if sea else []):
			if isl.floating and here.distance_to(Vector2(isl.global_position.x, isl.global_position.z)) < isl.radius + 70.0:
				_top = maxf(_top, isl.global_position.y + isl.ground_y + TOP_FLOATING)


## A soft beat each time the wings come down.
func _flap_sound(delta: float) -> void:
	if not rising:
		_beat = minf(_beat, 0.1)
		return
	_beat -= delta
	if _beat <= 0.0:
		_beat = 0.36
		Sfx.play("flap", player.global_position, randf_range(0.95, 1.12), -13.0)


func over_water() -> bool:
	return _over_water


# ---------------------------------------------------------------------------
# Fairy dust
# ---------------------------------------------------------------------------

func _show_trail() -> void:
	if _trail == null:
		_trail = CPUParticles3D.new()
		_trail.name = "FairyDust"
		_trail.amount = 70
		_trail.lifetime = 1.7
		_trail.local_coords = false
		_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_trail.emission_box_extents = Vector3(0.62, 0.16, 0.2)
		_trail.direction = Vector3.DOWN
		_trail.spread = 60.0
		_trail.initial_velocity_min = 0.2
		_trail.initial_velocity_max = 0.7
		_trail.gravity = Vector3(0.0, -0.5, 0.0)
		_trail.angle_max = 90.0
		_trail.scale_amount_min = 0.45
		_trail.scale_amount_max = 1.15
		var grow := Curve.new()
		grow.add_point(Vector2(0.0, 0.35))
		grow.add_point(Vector2(0.18, 1.0))
		grow.add_point(Vector2(1.0, 0.0))
		_trail.scale_amount_curve = grow
		var qm := QuadMesh.new()
		qm.size = Vector2(0.2, 0.2)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		sm.billboard_keep_scale = true
		sm.vertex_color_use_as_albedo = true
		sm.vertex_color_is_srgb = true
		FxMat.sprite(qm, sm, "sparkle")
		_trail.mesh = qm
		_trail.position = Vector3(0.0, 0.75, -0.3)
		player.kitten.add_child(_trail)
		_trail.scale = Vector3.ONE / MoveMetrics.KITTEN_SCALE
		_trail.position /= MoveMetrics.KITTEN_SCALE
		_tint_trail()
	_trail.emitting = true


## In the colours of the wings.
func _tint_trail() -> void:
	var cols: Array = OutfitCatalog.get_item(_wings).colors
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 0.75, 1.0])
	ramp.colors = PackedColorArray([(cols[0] as Color).lerp(Color.WHITE, 0.1), Color(1.0, 0.88, 0.5), (cols[0] as Color).lerp(cols[1], 0.5).lerp(Color.WHITE, 0.25), (cols[1] as Color)])
	_trail.color_initial_ramp = ramp
