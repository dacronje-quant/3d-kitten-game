@tool
class_name NpcKitten
extends Node3D
## A friendly kitten who lives on the island, for a cosy "other kittens are
## here too" feel.
##
## Hand-placed friends use a fixed mode (sit by the fire, swing, wander a loop,
## dance). Kittens spawned by a KittenCrowd use ROAM, a little brain that picks
## what to do next: stroll, nap, groom-sit, zoom about with hops, play chase
## with another kitten, or come and sit by her when she meows.
##
## Every kitten turns to look when she comes close, meows back when she meows,
## and can be petted (tap the heart): it purrs with hearts and, if it's a
## roaming kitten, follows her around for a while.

signal was_petted(p: KittenPlayer)

enum Mode { SPOT, WANDER, SWING, BOUNCE, DANCE, ROAM }
enum Act { REST, WALK, ZOOM, CHASE, FLEE, COME, PET, HOP, FOLLOW, EMOTE }

@export var breed: KittenBreed
@export var display_name := "Mochi"
@export var mode: Mode = Mode.SPOT
## SPOT pose (Kitten.Anim): 3 = sit, 4 = loaf, 5 = sleep.
@export var pose := 3
@export var size := 1.0
## WANDER: spots to stroll between (world positions).
@export var wander_points: PackedVector3Array = PackedVector3Array()
## SWING: a SwingSet and which seat.
@export var swing_set: SwingSet
@export var swing_index := 0
@export var show_name := true
## Outfit item ids to wear (see OutfitCatalog), e.g. ["wizard_hat_lavender"].
@export var outfit: PackedStringArray = PackedStringArray()
## Can she pet this kitten?
@export var pettable := true

## ROAM: the crowd it belongs to (it asks the crowd for places to go and friends to chase).
var crowd: KittenCrowd
var kitten: Kitten
var act: Act = Act.REST
var _tag: Label3D
var _hearts: CPUParticles3D
var _target := 0
var _pause := 2.0
var _t := 0.0
var _reply := -1.0
var _look_timer := 0.0
var _swing: Swing
var _home := Vector3.ZERO
var _yaw := 0.0
var _act_t := 2.0
var _goal := Vector3.ZERO
var _speed := 1.5
var _rest_anim: Kitten.Anim = Kitten.Anim.SIT
var _friend: NpcKitten
var _probe_t := 0.0
var _lod_t := 0.0
var _far := false
var _player: KittenPlayer
var _copy_anim: Kitten.Anim = Kitten.Anim.SIT


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	kitten = Kitten.new()
	kitten.breed = breed if breed else load("res://kittens/breeds/calico.tres")
	kitten.fur_quality = _full_fur()
	kitten.scale = Vector3.ONE * MoveMetrics.KITTEN_SCALE * size
	add_child(kitten, false, Node.INTERNAL_MODE_BACK)
	if not outfit.is_empty():
		var eq := {}
		for id in outfit:
			var it := OutfitCatalog.get_item(id)
			if not it.is_empty():
				eq[OutfitCatalog.SLOT_NAMES[it.slot]] = id
		OutfitBuilder.dress(kitten, eq)
	_yaw = rotation.y
	rotation = Vector3.ZERO
	kitten.rotation.y = _yaw
	_home = global_position
	if show_name:
		_tag = Label3D.new()
		_tag.text = display_name
		_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tag.modulate = Color(1, 1, 1)
		_tag.outline_modulate = Color(0.35, 0.25, 0.45)
		_tag.position = Vector3(0, 1.35 * size, 0)
		_tag.no_depth_test = false
		UiTheme.tag3d(_tag, 0.24, 34.0)
		add_child(_tag, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		kitten.anim = pose as Kitten.Anim
		return
	add_to_group("npc_kittens")
	_hearts = Seat.make_hearts()
	add_child(_hearts, false, Node.INTERNAL_MODE_BACK)
	if mode == Mode.SWING and swing_set:
		_swing = swing_set.get_swing(swing_index)
		if _swing:
			_swing.npc = self
			_swing.omega = 1.0
	if pettable and mode in [Mode.SPOT, Mode.WANDER, Mode.ROAM]:
		var pet := PetSpot.new()
		pet.npc = self
		pet.prompt_height *= maxf(1.0, size)
		add_child(pet, false, Node.INTERNAL_MODE_BACK)
	# Kittens earlier in the scene than the player (Pip in the cottage) are
	# ready before she joins the "player" group, so look again next frame.
	_find_player()
	if _player == null:
		_find_player.call_deferred()
	_act_t = randf_range(0.5, 4.0)
	_rest_anim = [Kitten.Anim.SIT, Kitten.Anim.LOAF, Kitten.Anim.IDLE][randi() % 3]


func _full_fur() -> int:
	return 1 if (OS.has_feature("mobile") or Engine.is_editor_hint()) else 2


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _update_lod(delta):
		return
	match mode:
		Mode.SPOT:
			if act == Act.EMOTE:
				kitten.anim = _copy_anim
				_act_t -= delta
				if _act_t <= 0.0:
					act = Act.REST
					kitten.set_emote_prop("")
			else:
				kitten.anim = pose as Kitten.Anim if act != Act.PET else Kitten.Anim.LOAF
				if act == Act.PET:
					_act_t -= delta
					if _act_t <= 0.0:
						act = Act.REST
		Mode.WANDER:
			_wander(delta)
		Mode.SWING:
			if _swing:
				global_position = _swing.seat_position()
				kitten.rotation = Vector3(_swing.theta, _swing.seat_yaw(), 0.0)
				kitten.anim = Kitten.Anim.SIT
		Mode.DANCE:
			# A ballerina twirl, a little hop, a pause, and again.
			var cycle := fmod(_t, 4.0)
			if cycle < 2.2:
				_yaw += delta * TAU * 1.2 * sin(cycle / 2.2 * PI)
				kitten.anim = Kitten.Anim.IDLE
			else:
				kitten.anim = Kitten.Anim.SIT
			kitten.rotation.y = _yaw
			kitten.position.y = absf(sin(cycle * 2.8)) * 0.15 if cycle < 2.2 else 0.0
		Mode.BOUNCE:
			var hop := absf(sin(_t * 2.3))
			global_position = _home + Vector3.UP * hop * 1.8
			kitten.anim = Kitten.Anim.JUMP if hop > 0.25 else Kitten.Anim.IDLE
		Mode.ROAM:
			_roam(delta)
	if _tag:
		var low := (mode == Mode.SPOT and pose != 3) or kitten.anim == Kitten.Anim.LOAF or kitten.anim == Kitten.Anim.SLEEP
		_tag.position.y = ((1.0 if low else 1.35) + (0.5 if kitten.info.has("horn_tip") else 0.0)) * size
	# Look at her when she comes close (or just meowed).
	_look_timer = maxf(0.0, _look_timer - delta)
	if _player:
		var d := global_position.distance_to(_player.global_position)
		var sleeping := kitten.anim == Kitten.Anim.SLEEP
		if (d < 4.5 or _look_timer > 0.0 or act in [Act.COME, Act.PET, Act.FOLLOW]) and not sleeping:
			kitten.look_at_point(_player.global_position + Vector3.UP * 0.7)
		else:
			kitten.clear_look()
	if _reply > 0.0:
		_reply -= delta
		if _reply <= 0.0:
			kitten.meow()
			Sfx.play("meow", global_position + Vector3.UP, randf_range(1.15, 1.4) / size, -3.0)
			if _player and global_position.distance_to(_player.global_position) < 3.5:
				_show_hearts()


## Far away: hidden and frozen. Returns true when frozen.
func _update_lod(delta: float) -> bool:
	_lod_t -= delta
	if _lod_t <= 0.0:
		_lod_t = 0.4
		var cam := get_viewport().get_camera_3d()
		if cam:
			var d := cam.global_position.distance_to(global_position)
			var far := d > 75.0
			if far != _far:
				_far = far
				visible = not far
				kitten.process_mode = Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
			if _tag:
				_tag.visible = d < 26.0
	return _far


# ---------------------------------------------------------------------------
# Roaming brain
# ---------------------------------------------------------------------------

func _roam(delta: float) -> void:
	_act_t -= delta
	kitten.position.y = 0.0
	match act:
		Act.REST, Act.PET:
			kitten.anim = _rest_anim if act == Act.REST else Kitten.Anim.LOAF
			if act == Act.PET and _player:
				_face(_player.global_position, delta)
			if _act_t <= 0.0:
				if act == Act.PET:
					_follow_player()
				else:
					_choose_next()
		Act.WALK, Act.ZOOM, Act.COME:
			var arrived := _move_to(_goal, _speed, delta)
			if act == Act.ZOOM:
				kitten.position.y = absf(sin(_t * 9.0)) * 0.22
			if arrived or _act_t <= 0.0:
				if act == Act.COME and _player:
					_face(_player.global_position, 1.0)
					_rest(Kitten.Anim.SIT, randf_range(5.0, 8.0))
				else:
					_rest(_pick_rest(), randf_range(3.0, 9.0))
		Act.CHASE:
			if _friend == null or not is_instance_valid(_friend) or _act_t <= 0.0:
				_rest(Kitten.Anim.SIT, 3.0)
			else:
				_goal = _friend.global_position
				if _move_to(_goal, _speed, delta) or global_position.distance_to(_friend.global_position) < 1.2:
					# Tag! Both sit down for a breather and say hello.
					_rest(Kitten.Anim.SIT, 4.0)
					_friend._rest(Kitten.Anim.SIT, 4.0)
					_friend._face(global_position, 1.0)
					kitten.meow()
					_show_hearts()
		Act.FLEE:
			if _friend and is_instance_valid(_friend):
				var away := global_position - _friend.global_position
				away.y = 0.0
				_goal = global_position + away.normalized() * 3.0
			if _move_to(_goal, _speed, delta) or _act_t <= 0.0:
				_rest(Kitten.Anim.IDLE, 2.0)
		Act.HOP:
			kitten.position.y = absf(sin(_t * 7.0)) * 0.45
			kitten.anim = Kitten.Anim.JUMP if kitten.position.y > 0.1 else Kitten.Anim.IDLE
			if _act_t <= 0.0:
				_rest(Kitten.Anim.SIT, 3.0)
		Act.EMOTE:
			kitten.anim = _copy_anim
			if _player:
				_face(_player.global_position, delta)
			if _act_t <= 0.0:
				kitten.set_emote_prop("")
				_rest(Kitten.Anim.SIT, 2.5)
		Act.FOLLOW:
			if _player == null or _act_t <= 0.0:
				_rest(Kitten.Anim.SIT, 3.0)
				return
			var pp := _player.global_position
			if absf(pp.y - global_position.y) > 1.6:
				# She climbed somewhere high: wait below, looking up.
				kitten.anim = Kitten.Anim.SIT
				_face(pp, delta)
				return
			var behind := pp - _player.facing() * 1.8 + _player.facing().cross(Vector3.UP) * (0.9 if get_index() % 2 == 0 else -0.9)
			var dist := Vector2(behind.x - global_position.x, behind.z - global_position.z).length()
			if dist > 0.6:
				_move_to(behind, 6.2 if dist > 3.0 else 2.2, delta, true)
			else:
				kitten.anim = Kitten.Anim.SIT
				_face(pp, delta)


func _choose_next() -> void:
	if crowd == null:
		_rest(_pick_rest(), 5.0)
		return
	if crowd.in_a_bush(global_position):
		_go(Act.WALK, crowd.random_point(global_position, 10.0), 1.8, 14.0)
		return
	var r := randf()
	if r < 0.42:
		_go(Act.WALK, crowd.random_point(global_position, 10.0), randf_range(1.2, 1.8), 14.0)
	elif r < 0.56:
		_go(Act.ZOOM, crowd.random_point(global_position, 18.0), randf_range(4.0, 5.2), 8.0)
	elif r < 0.68:
		var f := crowd.pick_friend(self)
		if f:
			_friend = f
			act = Act.CHASE
			_speed = 3.8
			_act_t = 6.0
			f._friend = self
			f.act = Act.FLEE
			f._speed = 3.4
			f._act_t = 5.0
			Sfx.play("meow", global_position + Vector3.UP, 1.5, -8.0)
		else:
			_rest(_pick_rest(), 4.0)
	elif r < 0.76:
		act = Act.HOP
		_act_t = randf_range(1.2, 2.2)
	else:
		_rest(_pick_rest(), randf_range(4.0, 12.0))


func _go(a: Act, goal: Vector3, speed: float, max_time: float) -> void:
	if goal == Vector3.INF:
		_rest(_pick_rest(), 3.0)
		return
	act = a
	_goal = goal
	_speed = speed
	_act_t = max_time


func _rest(anim: Kitten.Anim, seconds: float) -> void:
	act = Act.REST
	_rest_anim = anim
	# (She can't be seen in a bush: she walks on.)
	_act_t = minf(seconds, 0.4) if crowd and crowd.in_a_bush(global_position) else seconds
	kitten.position.y = 0.0


func _pick_rest() -> Kitten.Anim:
	var r := randf()
	if r < 0.4:
		return Kitten.Anim.SIT
	if r < 0.65:
		return Kitten.Anim.LOAF
	if r < 0.85:
		return Kitten.Anim.IDLE
	return Kitten.Anim.SLEEP


## Steps towards `goal` on the ground. Returns true on arrival; picks a new
## plan if a wall, the sea or a cliff is in the way.
func _move_to(goal: Vector3, speed: float, delta: float, following := false) -> bool:
	var to := Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	if to.length() < 0.35:
		return true
	var dir := to.normalized()
	# Don't walk into her.
	if _player and not following:
		var pd := _player.global_position - global_position
		pd.y = 0.0
		if pd.length() < 1.0 and pd.dot(dir) > 0.0:
			_rest(Kitten.Anim.SIT, 1.5)
			_face(_player.global_position, 1.0)
			return false
	_probe_t -= delta
	if _probe_t <= 0.0:
		_probe_t = 0.25
		var from := global_position + Vector3.UP * 0.45
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 0.9, Layers.WORLD | Layers.PLATFORM)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			if not following:
				_rest(_pick_rest(), randf_range(0.5, 1.5))
			return false
	var next := global_position + dir * minf(speed * delta, to.length())
	var gy := _ground(next)
	var floor_min := crowd.min_y if crowd else -INF
	if is_nan(gy) or gy < floor_min or absf(gy - global_position.y) > 0.9:
		if not following:
			_rest(_pick_rest(), randf_range(0.5, 1.5))
		return false
	global_position = Vector3(next.x, gy, next.z)
	_face(global_position + dir, delta * 1.5)
	kitten.anim = Kitten.Anim.RUN if speed > 3.0 else Kitten.Anim.WALK
	kitten.gait_speed = speed / (3.4 if speed > 3.0 else 0.35 * MoveMetrics.KITTEN_SCALE) / size
	return false


func _face(p: Vector3, k: float) -> void:
	# (Which way that is for her: what she lives on may be turned.)
	var d := global_basis.inverse() * (p - global_position)
	if Vector2(d.x, d.z).length() < 0.05:
		return
	_yaw = lerp_angle(_yaw, atan2(d.x, d.z), clampf(1.0 - exp(-k * 6.0), 0.0, 1.0))
	kitten.rotation.y = _yaw


func _follow_player() -> void:
	act = Act.FOLLOW
	_act_t = 30.0


func _find_player() -> void:
	if _player or not is_inside_tree():
		return
	_player = get_tree().get_first_node_in_group("player") as KittenPlayer
	if _player:
		_player.meowed.connect(_on_player_meow)
		_player.emoted.connect(_on_player_emote)


func _show_hearts() -> void:
	_hearts.global_position = global_position + Vector3.UP * 1.2 * size
	# A single puff (a looping emitter would stream hearts forever).
	_hearts.one_shot = true
	_hearts.restart()
	_hearts.emitting = true


## She tapped the heart: purr, hearts, then (roaming kittens) tag along.
func petted(p: KittenPlayer) -> void:
	act = Act.PET
	_act_t = 2.8
	was_petted.emit(p)
	kitten.slow_blink()
	kitten.set_face(Kitten.Face.HAPPY, 3.2)
	if p and p.kitten:
		p.kitten.set_face(Kitten.Face.HAPPY, 2.5)
	_show_hearts()
	Sfx.play("purr", global_position, 1.1 / size)
	Game.add_xp(10)
	_face(p.global_position, 1.0)


# ---------------------------------------------------------------------------
# Wishes (see KittenWishes)
# ---------------------------------------------------------------------------

func can_wish() -> bool:
	if _far or not visible or _player == null or not mode in [Mode.SPOT, Mode.WANDER, Mode.ROAM]:
		return false
	return pettable and act in [Act.REST, Act.WALK] and kitten.anim != Kitten.Anim.SLEEP


## She has a wish: she stays where she is and looks.
func wait_for_her() -> void:
	_look_timer = maxf(_look_timer, 0.5)
	if mode == Mode.ROAM and act in [Act.REST, Act.WALK]:
		if act == Act.WALK or _rest_anim != Kitten.Anim.SIT:
			_rest(Kitten.Anim.SIT, 2.0)
		_act_t = maxf(_act_t, 1.0)
		if _player:
			_face(_player.global_position, get_process_delta_time())
	elif mode == Mode.WANDER:
		_pause = maxf(_pause, 1.5)


## Wish granted: hearts and a little dance.
func rejoice(seconds: float) -> void:
	_copy_anim = Kitten.Anim.DANCE
	act = Act.EMOTE
	_act_t = seconds
	kitten.set_face(Kitten.Face.HAPPY, seconds + 1.0)
	_show_hearts()
	_reply = 0.2


# ---------------------------------------------------------------------------
# Hand-placed modes
# ---------------------------------------------------------------------------

func _wander(delta: float) -> void:
	if act == Act.PET:
		_act_t -= delta
		kitten.anim = Kitten.Anim.LOAF
		if _act_t <= 0.0:
			act = Act.REST
		return
	if act == Act.EMOTE:
		kitten.anim = _copy_anim
		if _player:
			_face(_player.global_position, delta)
		_act_t -= delta
		if _act_t <= 0.0:
			act = Act.REST
			kitten.set_emote_prop("")
		return
	if wander_points.is_empty():
		kitten.anim = Kitten.Anim.IDLE
		return
	if _pause > 0.0:
		_pause -= delta
		kitten.anim = Kitten.Anim.SIT if _pause > 1.0 else Kitten.Anim.IDLE
		return
	var goal := wander_points[_target]
	var to := Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	if to.length() < 0.3:
		_target = (_target + 1) % wander_points.size()
		_pause = randf_range(3.0, 7.0)
		return
	var speed := 1.5
	var step := to.normalized() * minf(speed * delta, to.length())
	var p := global_position + step
	var gy := _ground(p)
	p.y = gy if not is_nan(gy) else p.y
	global_position = p
	_yaw = lerp_angle(_yaw, atan2(to.x, to.z), 1.0 - exp(-delta * 6.0))
	kitten.rotation.y = _yaw
	kitten.anim = Kitten.Anim.WALK
	kitten.gait_speed = speed / (0.35 * MoveMetrics.KITTEN_SCALE)


## Ground height under `p` (NAN if there's none).
func _ground(p: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 4.0, Layers.WORLD)
	var hit := space.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else NAN


func _on_player_meow() -> void:
	if _player == null or global_position.distance_to(_player.global_position) > 14.0 or _far:
		return
	_look_timer = 2.5
	var sleeping := (mode == Mode.SPOT and pose == 5) or (act == Act.REST and _rest_anim == Kitten.Anim.SLEEP)
	if sleeping:
		# Sleepy kittens just flick an ear: no reply.
		return
	_reply = randf_range(0.35, 0.9)
	# Roaming kittens often trot over to see her.
	if mode == Mode.ROAM and act in [Act.REST, Act.WALK] and randf() < 0.6:
		var a := randf() * TAU
		var spot := _player.global_position + Vector3(cos(a), 0.0, sin(a)) * randf_range(1.6, 2.6)
		_go(Act.COME, spot, 2.6, 8.0)


func _on_player_emote(emote_id: String) -> void:
	if _player == null or _far:
		return
	var d := global_position.distance_to(_player.global_position)
	var sleeping := (mode == Mode.SPOT and pose == 5) or (act == Act.REST and _rest_anim == Kitten.Anim.SLEEP)
	if sleeping:
		return
	if emote_id == "follow":
		if mode == Mode.ROAM and d < 22.0:
			var following_n := 0
			if crowd:
				for k in crowd.kittens:
					if is_instance_valid(k) and k.act == Act.FOLLOW:
						following_n += 1
			if following_n < 4 or act == Act.FOLLOW:
				_follow_player()
				_show_hearts()
				_reply = randf_range(0.15, 0.55)
		return
	if d < 12.0 and mode in [Mode.ROAM, Mode.SPOT, Mode.WANDER]:
		_copy_anim = KittenPlayer._anim_for_emote(emote_id)
		act = Act.EMOTE
		_act_t = 4.5
		_face(_player.global_position, 1.0)
		kitten.set_emote_prop("trumpet" if emote_id == "trumpet" else ("wand" if emote_id == "magic" else ""))
		_show_hearts()
