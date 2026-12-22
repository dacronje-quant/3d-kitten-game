class_name BalloonDrift
extends Node3D
## Sends BalloonGifts drifting past wherever she is on foot: never more than a few, never
## right at her, and every sixth one she pops is followed by a golden one.

const MOST := 3
const FIRST := 9.0
const EVERY := 8.0
const NEAR := 8.0
const FAR := 19.0
const LOSE := 42.0
const GOLD_AFTER := 6

var player: KittenPlayer
var popped := 0
var _wait := FIRST
var _balloons: Array[BalloonGift] = []


## The ground under `at` if a balloon can hang there: dry, and about as high as `like`.
## (NAN if not.)
static func ground_at(world: World3D, at: Vector3, like: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, like + 3.4, at.z), Vector3(at.x, like - 2.0, at.z), Layers.WORLD)
	var hit := world.direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.8 or absf((hit.position as Vector3).y - like) > 1.8:
		return NAN
	# (Only over open ground: not on roofs, tables or towers, and nothing to float into.)
	if (hit.collider as Node).name != "GroundBody":
		return NAN
	return (hit.position as Vector3).y


func _physics_process(delta: float) -> void:
	if player == null:
		return
	for i in range(_balloons.size() - 1, -1, -1):
		var b := _balloons[i]
		if not is_instance_valid(b):
			_balloons.remove_at(i)
		elif not b._leaving and (b._t > 10.0 + BalloonGift.STAY or b.global_position.distance_to(player.global_position) > LOSE):
			b.leave()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	if _balloons.size() >= MOST or not _free():
		return
	if send() != null:
		_wait = EVERY + randf() * 5.0


## She is walking about, not busy with something.
func _free() -> bool:
	return player.is_on_floor() and player.activity == null and not player.has_overlay_open() \
		and not RaceArena.is_active() and SchoolArena.active == null


## One more, somewhere near her. (null: no good spot this time.)
func send(golden := false) -> BalloonGift:
	var from := player.global_position
	var a := randf() * TAU
	if player.camera and randf() < 0.75:
		# Mostly where she can see it.
		var f := -player.camera.global_basis.z
		a = atan2(f.z, f.x) + randf_range(-0.6, 0.6)
	var at := from + Vector3(cos(a), 0.0, sin(a)) * randf_range(NEAR, FAR)
	var y := ground_at(get_world_3d(), at, from.y)
	if is_nan(y):
		return null
	var b := BalloonGift.new()
	b.golden = golden or (popped > 0 and popped % GOLD_AFTER == 0 and not _balloons.any(func(o: BalloonGift) -> bool: return is_instance_valid(o) and o.golden))
	b.color = BalloonGift.COLORS[randi() % BalloonGift.COLORS.size()]
	b.fish = 8 if b.golden else randi_range(3, 5)
	b.drift = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.25, 0.5)
	b.popped.connect(func(_g: BalloonGift) -> void:
		popped += 1
		_wait = minf(_wait, 4.0))
	add_child(b)
	b.global_position = Vector3(at.x, y + BalloonGift.HANG, at.z)
	b._ground = y
	_balloons.append(b)
	return b
