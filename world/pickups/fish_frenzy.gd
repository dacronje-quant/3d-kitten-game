class_name FishFrenzy
extends Node
## Catch golden fish quickly one after another and they add up: x3, x4, x5... At x8 it's a
## FISH FRENZY: for a few seconds rainbow stars stream off her paws, fish from all round come
## flying to her, and each one counts double. More fish keep it going.
##
## There is nothing to lose: when she is slow the count simply fades. HudFx shows it.

const START_AT := 8
## So long she has for the next fish.
const PATIENCE := 2.6
const LENGTH := 7.0
const PER_FISH := 0.6
const LONGEST := 11.0
const REACH := 6.0

static var live: FishFrenzy
static var combo := 0
static var left := 0.0           # of the count
static var frenzy := 0.0         # of the frenzy

var player: KittenPlayer
var _look := 0.0


func _enter_tree() -> void:
	live = self
	stop()


func _exit_tree() -> void:
	if live == self:
		live = null
		stop()


static func stop() -> void:
	combo = 0
	left = 0.0
	frenzy = 0.0


static func on() -> bool:
	return frenzy > 0.0


## She caught a fish at `at`. Returns how many it counts for, and sends them to the counter.
static func caught(at: Vector3) -> int:
	if live == null:
		return 1
	combo += 1
	left = PATIENCE
	var worth := 2 if on() else 1
	if on():
		frenzy = minf(frenzy + PER_FISH, LONGEST)
	elif combo >= START_AT:
		frenzy = LENGTH
		live._begin()
	HudFx.fly(at, worth)
	return worth


func _begin() -> void:
	Sfx.play("ring_score", null, 1.0, -3.0)
	Sfx.play("whee", null, 1.15, -6.0)
	Game.rumble(0.3, 0.5, 0.2)
	if player:
		player.kitten.set_face(Kitten.Face.HAPPY, 4.0)
		var b := KittycornMagic.make_burst(40, 0.2)
		player.add_child(b)
		b.position = Vector3.UP * 0.6
		b.finished.connect(b.queue_free)
		b.emitting = true


func _process(delta: float) -> void:
	if combo == 0:
		return
	if frenzy > 0.0:
		frenzy -= delta
		left = PATIENCE
		if frenzy <= 0.0:
			stop()
			return
		_look -= delta
		if _look <= 0.0:
			_look = 0.15
			_call_fish()
	else:
		left -= delta
		if left <= 0.0:
			stop()


func _call_fish() -> void:
	if player == null:
		return
	var at := player.global_position + Vector3.UP * 0.55
	for n in get_tree().get_nodes_in_group("fish_coins"):
		var f := n as FishCoin
		if f and f.global_position.distance_squared_to(at) < REACH * REACH:
			f.come_to(player)
